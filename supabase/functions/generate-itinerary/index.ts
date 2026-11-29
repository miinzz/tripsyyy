// =====================================================================
// TRIPSY - Edge Function: generate-itinerary
//
// Menyusun itinerary dengan OpenAI lalu menyimpannya lewat RPC
// save_itinerary SEBAGAI USER yang memanggil (RLS tetap berlaku).
//
// Bisa memakai OpenAI ATAU provider lain yang kompatibel dengan format
// OpenAI Chat Completions (Gemini, Groq, OpenRouter, ...).
//
// Secret yang dibutuhkan (Dashboard -> Edge Functions -> Secrets, atau
// `supabase secrets set ...`):
//   OPENAI_API_KEY   wajib. API key provider yang dipakai.
//   OPENAI_BASE_URL  opsional. Kosong = OpenAI (https://api.openai.com/v1).
//                    Gemini: https://generativelanguage.googleapis.com/v1beta/openai
//   OPENAI_MODEL     wajib bila OPENAI_BASE_URL diisi (nama model provider
//                    tsb, mis. model Gemini "flash"). Untuk OpenAI default
//                    "gpt-4o-mini".
//   OPENAI_FALLBACK_MODEL    opsional. Dipakai bila model utama sedang
//                    sibuk (503 "high demand") / error server.
//   OPENAI_REASONING_EFFORT  opsional. "none"/"low"/"medium"/"high", atau
//                    "off" agar parameter tidak dikirim. Default "low"
//                    untuk non-OpenAI.
//
// Body (JSON):
//   { destination, start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD",
//     people_count, travel_purpose?, budget?, notes? }
// Respons sukses: { id: "<uuid itinerary>" }
// =====================================================================

import { createClient } from "npm:@supabase/supabase-js@2";

const MAX_DAYS = 14;
const CATEGORIES = ["transport", "accommodation", "food", "activity"] as const;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

class BadRequest extends Error {}

// ---------------------------------------------------------------------
// Validasi masukan
// ---------------------------------------------------------------------
interface TripInput {
  destination: string;
  startDate: string;
  endDate: string;
  dayCount: number;
  peopleCount: number;
  travelPurpose: string;
  budget: number | null;
  notes: string;
}

function parseDate(v: unknown, name: string): Date {
  if (typeof v !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(v)) {
    throw new BadRequest(`${name} harus berformat YYYY-MM-DD`);
  }
  const d = new Date(`${v}T00:00:00Z`);
  if (isNaN(d.getTime())) throw new BadRequest(`${name} tidak valid`);
  return d;
}

function validate(body: Record<string, unknown>): TripInput {
  const destination = String(body.destination ?? "").trim();
  if (destination.length < 2 || destination.length > 100) {
    throw new BadRequest("Destinasi wajib diisi (2-100 karakter)");
  }
  const start = parseDate(body.start_date, "start_date");
  const end = parseDate(body.end_date, "end_date");
  const dayCount = Math.round((end.getTime() - start.getTime()) / 86400000) + 1;
  if (dayCount < 1) throw new BadRequest("Tanggal pulang sebelum berangkat");
  if (dayCount > MAX_DAYS) {
    throw new BadRequest(`Maksimal ${MAX_DAYS} hari untuk itinerary AI`);
  }
  const peopleCount = Math.trunc(Number(body.people_count ?? 1));
  if (!(peopleCount >= 1 && peopleCount <= 50)) {
    throw new BadRequest("Jumlah peserta harus 1-50");
  }
  const budgetNum = Number(body.budget ?? 0);
  return {
    destination,
    startDate: body.start_date as string,
    endDate: body.end_date as string,
    dayCount,
    peopleCount,
    travelPurpose: String(body.travel_purpose ?? "Liburan").slice(0, 40),
    budget: Number.isFinite(budgetNum) && budgetNum > 0 ? budgetNum : null,
    notes: String(body.notes ?? "").trim().slice(0, 500),
  };
}

function addDays(isoDate: string, n: number): string {
  const d = new Date(`${isoDate}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

// ---------------------------------------------------------------------
// OpenAI (Chat Completions + Structured Outputs)
// ---------------------------------------------------------------------
const itinerarySchema = {
  type: "object",
  additionalProperties: false,
  required: ["days"],
  properties: {
    days: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["items"],
        properties: {
          items: {
            type: "array",
            items: {
              type: "object",
              additionalProperties: false,
              required: [
                "time_slot",
                "activity",
                "category",
                "description",
                "estimated_cost",
              ],
              properties: {
                time_slot: {
                  type: "string",
                  description: "Jam mulai format 24 jam HH:MM, mis. 08:30",
                },
                activity: {
                  type: "string",
                  description: "Nama kegiatan/tempat, singkat",
                },
                category: { type: "string", enum: [...CATEGORIES] },
                description: {
                  type: "string",
                  description: "1-2 kalimat penjelasan / tips",
                },
                estimated_cost: {
                  type: "integer",
                  description:
                    "Perkiraan biaya TOTAL untuk seluruh peserta, dalam Rupiah",
                },
              },
            },
          },
        },
      },
    },
  },
} as const;

interface AiItem {
  time_slot: string;
  activity: string;
  category: string;
  description: string;
  estimated_cost: number;
}

/** Ambil objek JSON dari teks (toleran terhadap ```json ... ``` dsb). */
function extractJson(text: string): unknown {
  const cleaned = text.replace(/^\s*```(?:json)?\s*/i, "").replace(/\s*```\s*$/, "");
  try {
    return JSON.parse(cleaned);
  } catch {
    const start = cleaned.indexOf("{");
    const end = cleaned.lastIndexOf("}");
    if (start >= 0 && end > start) return JSON.parse(cleaned.slice(start, end + 1));
    throw new Error("Respons AI bukan JSON yang valid");
  }
}

async function askOpenAI(t: TripInput): Promise<AiItem[][]> {
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (!apiKey) throw new Error("OPENAI_API_KEY belum diset di secrets");
  const baseUrl = (Deno.env.get("OPENAI_BASE_URL") || "https://api.openai.com/v1")
    .replace(/\/+$/, "");
  const isOpenAI = baseUrl.includes("api.openai.com");
  const model = Deno.env.get("OPENAI_MODEL") || (isOpenAI ? "gpt-4o-mini" : "");
  if (!model) {
    throw new Error("OPENAI_MODEL wajib diisi bila memakai OPENAI_BASE_URL");
  }
  // Model "thinking" (mis. Gemini flash terbaru) bisa berpikir sangat lama.
  // "low" mempercepat. Untuk OpenAI tidak dikirim (gpt-4o-mini tidak
  // mendukung). Bisa diatur lewat secret OPENAI_REASONING_EFFORT
  // ("none" / "low" / "medium" / "high"; "off" = jangan kirim parameter).
  const effortSecret = Deno.env.get("OPENAI_REASONING_EFFORT");
  const reasoningEffort = effortSecret === "off"
    ? undefined
    : (effortSecret || (isOpenAI ? undefined : "low"));

  const system =
    "Kamu adalah perencana perjalanan lokal yang ahli tentang Indonesia. " +
    "Susun itinerary yang realistis: urutan jam masuk akal, jarak antar " +
    "tempat wajar, ada waktu makan, dan biaya dalam Rupiah yang masuk akal. " +
    "Tulis semua teks dalam Bahasa Indonesia.";

  const user = [
    `Destinasi: ${t.destination}`,
    `Tanggal: ${t.startDate} s/d ${t.endDate} (${t.dayCount} hari)`,
    `Jumlah peserta: ${t.peopleCount} orang`,
    `Jenis perjalanan: ${t.travelPurpose}`,
    t.budget
      ? `Budget total: Rp ${t.budget.toLocaleString("id-ID")} (usahakan tidak melebihi)`
      : "Budget: bebas, pilih opsi menengah",
    t.notes ? `Catatan / minat peserta: ${t.notes}` : "",
    "",
    `Buat TEPAT ${t.dayCount} hari, urut dari hari pertama. ` +
      "Setiap hari berisi 4-6 kegiatan berurutan menurut jam. " +
      "Deskripsi cukup 1 kalimat singkat. " +
      "Hari pertama mulai dengan transport/kedatangan, malam pertama " +
      "sertakan penginapan (category accommodation).",
  ].filter(Boolean).join("\n");

  const call = (
    modelName: string,
    useSchema: boolean,
    effort: string | undefined,
    timeoutMs: number,
  ) =>
    fetch(`${baseUrl}/chat/completions`, {
      method: "POST",
      signal: AbortSignal.timeout(timeoutMs),
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: modelName,
        ...(effort ? { reasoning_effort: effort } : {}),
        messages: [
          { role: "system", content: system },
          {
            role: "user",
            content: useSchema ? user : `${user}\n\n` +
              "Balas HANYA dengan JSON (tanpa teks lain) yang mengikuti " +
              `JSON Schema berikut:\n${JSON.stringify(itinerarySchema)}`,
          },
        ],
        response_format: useSchema
          ? {
            type: "json_schema",
            json_schema: { name: "itinerary", strict: true, schema: itinerarySchema },
          }
          : { type: "json_object" },
      }),
    });

  // Edge Function dihentikan paksa (546) setelah ~150 detik, jadi setiap
  // percobaan dibatasi waktunya dan total dijaga di bawah batas itu.
  // Untuk setiap model (utama, lalu OPENAI_FALLBACK_MODEL bila ada):
  //   1) json_schema (Structured Outputs)
  //   2) json_object  <- bila (1) ditolak (400/422) atau terlalu lama
  //   3) json_object tanpa reasoning_effort <- bila parameter itu ditolak
  // Error sementara (500/502/503/504, mis. "high demand") diulang otomatis
  // dengan jeda singkat sebelum pindah ke model cadangan.
  const fallbackModel = Deno.env.get("OPENAI_FALLBACK_MODEL");
  const models = [model, ...(fallbackModel && fallbackModel !== model ? [fallbackModel] : [])];
  const variants: Array<{ schema: boolean; effort: string | undefined }> = [
    { schema: true, effort: reasoningEffort },
    { schema: false, effort: reasoningEffort },
    ...(reasoningEffort ? [{ schema: false, effort: undefined }] : []),
  ];
  const isTransient = (s: number) => [500, 502, 503, 504].includes(s);
  const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
  // Batas keras Supabase ~150 dtk; sisakan waktu untuk simpan ke database.
  const deadline = Date.now() + 130_000;
  // Bila ada model cadangan, model utama hanya boleh memakai ~55 dtk agar
  // model cadangan tetap kebagian waktu.
  const perModelBudget = models.length > 1 ? 55_000 : 125_000;

  let res: Response | null = null;
  let timedOut = false;
  let busy = false;
  let rejected = "";

  modelLoop: for (const [mi, m] of models.entries()) {
    let modelBusy = false;
    let modelSlow = false;
    const isLastModel = mi === models.length - 1;
    const modelDeadline = isLastModel
      ? deadline
      : Math.min(deadline, Date.now() + perModelBudget);
    for (const v of variants) {
      // Ulang varian yang sama bila provider sedang sibuk (maks 2x).
      for (const backoff of [0, 1500, 3000]) {
        if (backoff) await sleep(backoff);
        const remaining = modelDeadline - Date.now();
        if (remaining < 10_000) {
          if (isLastModel) break modelLoop;
          continue modelLoop; // waktu model ini habis -> model cadangan
        }
        const tag = `model=${m}, schema=${v.schema}, effort=${v.effort}`;
        try {
          res = await call(m, v.schema, v.effort, remaining);
        } catch (e) {
          if (e instanceof DOMException && e.name === "TimeoutError") {
            console.warn(`AI terlalu lama (${tag})`);
            timedOut = true;
            modelSlow = true;
            res = null;
            break;
          }
          throw e;
        }
        if (isTransient(res.status)) {
          console.warn(`AI sibuk ${res.status} (${tag}):`, await res.text());
          busy = true;
          modelBusy = true;
          res = null;
          continue; // ulang setelah jeda
        }
        if (res.status === 400 || res.status === 422) {
          rejected = `${res.status} ${await res.text()}`;
          console.warn(`Request ditolak (${tag}):`, rejected);
          res = null;
          break; // lanjut ke varian berikutnya
        }
        break modelLoop; // sukses, atau error lain yang ditangani di bawah
      }
      // Model ini sibuk terus / terlalu lambat: mode lain tidak membantu,
      // langsung pindah ke model cadangan.
      if ((modelBusy || modelSlow) && !res) continue modelLoop;
    }
  }

  if (!res) {
    if (busy) {
      throw new BadRequest(
        "AI sedang sibuk (server penuh). Coba lagi beberapa saat lagi.",
      );
    }
    if (timedOut) {
      throw new BadRequest("AI terlalu lama merespons. Coba lagi, atau kurangi jumlah hari.");
    }
    // Semua percobaan ditolak: biasanya OPENAI_MODEL / BASE_URL salah.
    console.error("Semua percobaan ditolak provider AI:", rejected);
    throw new Error("Request ke AI ditolak (cek OPENAI_MODEL & OPENAI_BASE_URL)");
  }

  if (!res.ok) {
    const detail = await res.text();
    console.error("AI provider error", res.status, detail);
    if (res.status === 429) {
      throw new BadRequest("Kuota AI sedang habis/terbatas. Coba lagi beberapa menit lagi.");
    }
    throw new Error(`AI provider error ${res.status}`);
  }

  const data = await res.json();
  const message = data?.choices?.[0]?.message;
  if (message?.refusal) throw new Error(`AI menolak: ${message.refusal}`);
  const parsed = extractJson(message?.content ?? "{}") as { days?: unknown };
  if (!Array.isArray(parsed.days)) throw new Error("Respons AI tanpa 'days'");
  return parsed.days.map((d) =>
    Array.isArray((d as { items?: unknown })?.items)
      ? (d as { items: AiItem[] }).items
      : []
  );
}

// ---------------------------------------------------------------------
// Handler
// ---------------------------------------------------------------------
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    // Klien Supabase atas nama user pemanggil (RLS berlaku).
    const authHeader = req.headers.get("Authorization") ?? "";
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const token = authHeader.replace(/^Bearer\s+/i, "");
    const { data: { user }, error: authError } = await supabase.auth.getUser(token);
    if (authError || !user) return json({ error: "Harus login" }, 401);

    const input = validate(await req.json().catch(() => ({})));
    const aiDays = await askOpenAI(input);

    // Tanggal ditentukan server (bukan AI) agar selalu sesuai rentang.
    const days = Array.from({ length: input.dayCount }, (_, i) => ({
      trip_date: addDays(input.startDate, i),
      // Dibersihkan lagi: hasil mode json_object tidak dijamin rapi.
      items: (aiDays[i] ?? [])
        .filter((it) => it && typeof it === "object")
        .slice(0, 12)
        .map((it) => {
          const time = String(it.time_slot ?? "").trim();
          return {
            time_slot: /^\d{1,2}[:.]\d{2}$/.test(time) ? time : null,
            activity: String(it.activity ?? "").trim().slice(0, 120) || "Aktivitas",
            category: (CATEGORIES as readonly string[]).includes(it.category)
              ? it.category
              : "activity",
            description: String(it.description ?? "").slice(0, 500),
            estimated_cost: Math.max(0, Math.round(Number(it.estimated_cost) || 0)),
          };
        }),
    }));

    const { data: id, error: saveError } = await supabase.rpc("save_itinerary", {
      p: {
        trip_name: input.destination,
        budget: input.budget,
        ai_generated: true,
        preferences: {
          destination: input.destination,
          start_date: input.startDate,
          end_date: input.endDate,
          people_count: input.peopleCount,
          travel_purpose: input.travelPurpose,
          extras: input.notes ? { notes: input.notes } : {},
        },
        days,
      },
    });
    if (saveError) {
      console.error("save_itinerary error", saveError);
      throw new Error("Gagal menyimpan itinerary");
    }

    return json({ id });
  } catch (e) {
    if (e instanceof BadRequest) return json({ error: e.message }, 400);
    console.error(e);
    return json({ error: "Gagal menyusun itinerary. Coba lagi sebentar lagi." }, 500);
  }
});
