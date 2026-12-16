"""Diagram alur kerja sistem per fitur (file, layanan, panah bernomor). Dipanggil dari generate.py."""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Ellipse, FancyBboxPatch, Polygon, Rectangle

OUT = Path(__file__).parent
INK = "#1f2937"
LABEL = "#7c2d12"

UI, DATA, BE = 2.7, 8.6, 14.5  # tengah kolom: Tampilan, Logika & Data, Backend
NW, NH = 3.8, 1.0              # ukuran kotak bawaan


def lanes(h, ui="Tampilan (lib/pages & widgets)", data="Logika & Data (lib/data)",
          be="Supabase & Layanan Luar"):
    return [(ui, 0.3, 0.2, 5.1, h), (data, 6.1, 0.2, 11.1, h), (be, 12.1, 0.2, 16.9, h)]


# node: id -> (jenis, teks, cx, cy[, w, h]); jenis: box, db, dec, ext
# edge: (titik-titik, label[, posisi label (x, y, ha)])
DIAGRAMS = {
    "0_beranda": dict(
        title="Alur Sistem: Beranda",
        h=9.8,
        groups=lanes(9.8, be="Layanan Luar & Supabase"),
        nodes={
            "home": ("box", "home_page.dart\nHero, Destinasi, Fitur, Footer", UI, 1.5, NW, 1.2),
            "dest": ("box", "destinations_section.dart\ncarousel destinasi pilihan", UI, 4.3),
            "navbar": ("box", "navbar.dart\n+ bottom_menu_bar.dart\nMasuk / Daftar atau foto profil", UI, 7.0,
                       NW, 1.2),
            "main": ("box", "main.dart\nonGenerateRoute (pindah halaman)", DATA, 1.5),
            "estore": ("box", "explore_store.dart\nload()", DATA, 4.3),
            "pstore": ("box", "profile_store.dart\nensureLoaded()", DATA, 7.0),
            "wapi": ("ext", "Wikipedia API", BE, 3.4, NW, 0.9),
            "rpc": ("db", "RPC place_ratings", BE, 5.2, NW, 1.2),
            "profiles": ("db", "Tabel profiles", BE, 7.0, NW, 1.2),
            "auth": ("db", "Supabase Auth", BE, 9.0, NW, 1.2),
        },
        edges=[
            ([(UI, 2.1), (UI, 3.8)], "1. Tampilkan bagian\nBeranda"),
            ([(4.6, 4.5), (6.7, 4.5)], "2. load()", (5.65, 4.65, "center", "top")),
            ([(10.5, 4.05), (11.6, 4.05), (11.6, 3.4), (12.6, 3.4)], "3. fetchFeatured()",
             (11.7, 3.05, "left", "bottom")),
            ([(10.5, 4.55), (11.6, 4.55), (11.6, 5.2), (12.6, 5.2)], "4. rata-rata\nrating",
             (11.7, 5.55, "left", "top")),
            ([(4.6, 3.95), (5.6, 3.95), (5.6, 1.75), (6.7, 1.75)], "5. Klik kartu →\n/explore/<judul>",
             (5.7, 2.85, "left", "center")),
            ([(4.6, 1.3), (6.7, 1.3)], "6. Plan Your Trip\n→ /itinerary"),
            ([(UI, 7.5), (UI, 9.0), (12.6, 9.0)], "7. onAuthStateChange: cek status login"),
            ([(4.6, 7.0), (6.7, 7.0)], "8. Sudah login:\nensureLoaded()"),
            ([(10.5, 7.0), (12.6, 7.0)], "9. select nama\n& foto profil"),
            ([(0.8, 7.0), (0.5, 7.0), (0.5, 0.6), (DATA, 0.6), (DATA, 1.0)],
             "10. Pindah menu: Jelajahi,\nItinerary, Profil", (0.6, 5.65, "left", "center")),
        ],
    ),
    "1_autentikasi": dict(
        title="Alur Sistem: Daftar, Masuk & Reset Kata Sandi",
        h=9.4,
        groups=[("Root & Routing", 0.3, 0.2, 16.9, 2.5),
                ("Tampilan (lib/pages)", 0.3, 2.9, 5.1, 9.4),
                ("Supabase Auth", 12.1, 2.9, 16.9, 9.4)],
        nodes={
            "main": ("box", "main.dart\nSupabase.initialize\n& onGenerateRoute", UI, 1.4, NW, 1.3),
            "dec": ("dec", "Rute butuh login &\nbelum ada session?", DATA, 1.4, 3.4, 1.4),
            "target": ("box", "Halaman tujuan\n(beranda / itinerary / profil)", BE, 1.4),
            "auth": ("box", "auth_page.dart\nform Masuk / Daftar", UI, 4.6, NW, 1.6),
            "confirm": ("box", "auth_page.dart\ntampilan \"Cek email Anda\"", UI, 8.1),
            "db": ("db", "Supabase Auth\nsignInWithPassword\nresetPasswordForEmail\nsignUp", BE, 6.0, 3.6, 5.6),
        },
        edges=[
            ([(4.6, 1.4), (6.9, 1.4)], "1. Start app /\nbuka rute"),
            ([(10.3, 1.4), (12.6, 1.4)], "2a. Tidak:\ntampilkan halaman"),
            ([(DATA, 2.1), (DATA, 2.7), (UI, 2.7), (UI, 3.8)], "2b. Ya: AuthPage(redirectTo)",
             (5.6, 2.62, "center", "bottom")),
            ([(4.6, 4.1), (12.7, 4.1)], "3. Masuk: email & kata sandi"),
            ([(12.7, 4.6), (4.6, 4.6)], "4. Gagal: pesan kesalahan"),
            ([(4.6, 5.1), (12.7, 5.1)], "5. Lupa kata sandi: link atur ulang dikirim ke email",
             (8.6, 5.25, "center", "top")),
            ([(UI, 5.4), (UI, 6.6), (12.7, 6.6)], "6. Daftar: nama, email, kata sandi"),
            ([(12.7, 8.1), (4.6, 8.1)], "7. Perlu konfirmasi:\nlink dikirim ke email"),
            ([(0.8, 8.1), (0.5, 8.1), (0.5, 4.6), (0.8, 4.6)], "8. Klik link,\nlalu Masuk",
             (0.6, 6.35, "left", "center")),
            ([(BE, 3.2), (BE, 1.9)], "9. Sukses: session disimpan,\npushNamedAndRemoveUntil",
             (14.35, 2.55, "right", "center")),
        ],
    ),
    "2_jelajahi_destinasi": dict(
        title="Alur Sistem: Menjelajahi & Mencari Destinasi",
        h=9.8,
        groups=lanes(9.8, be="Layanan Luar & Supabase"),
        nodes={
            "page": ("box", "explore_page.dart\nJelajahi + pencarian", UI, 1.6),
            "detail": ("box", "explore_detail_page.dart\nhalaman detail", UI, 6.6),
            "store": ("box", "explore_store.dart\nExploreStore (state & cache)", DATA, 1.6),
            "wiki": ("box", "explore_repository.dart\nWikipediaRepository", 9.2, 4.1, 3.0, 1.0),
            "rate": ("box", "explore_repository.dart\nPlaceRatingsRepository", DATA, 6.6),
            "wapi": ("ext", "Wikipedia API\nid.wikipedia.org", BE, 4.1),
            "rpc": ("db", "Supabase RPC\nplace_ratings", BE, 6.6, NW, 1.4),
            "maps": ("ext", "Google Maps", BE, 9.0),
        },
        edges=[
            ([(4.6, 1.6), (6.7, 1.6)], "1. load() /\nsetQuery()"),
            ([(9.2, 2.1), (9.2, 3.6)], "2. fetchFeatured() /\nsearch() / fetchDetail()"),
            ([(10.7, 3.85), (12.6, 3.85)], "3. HTTP GET"),
            ([(12.6, 4.35), (10.7, 4.35)], "4. JSON artikel\n(disaring: tempat wisata)",
             (11.65, 4.5, "center", "top")),
            ([(7.2, 2.1), (7.2, 6.1)], "5. fetch(pageIds)", (7.3, 5.2, "left", "center")),
            ([(10.5, 6.6), (12.6, 6.6)], "6. rpc()\nrata-rata rating"),
            ([(UI, 2.1), (UI, 6.1)], "7. Klik kartu\n(/explore/<judul>)"),
            ([(4.6, 6.4), (5.6, 6.4), (5.6, 1.9), (6.7, 1.9)], "8. detail(judul):\ndeskripsi & galeri",
             (5.7, 4.2, "left", "center")),
            ([(UI, 7.1), (UI, 9.0), (12.6, 9.0)], "9. Buka di Google Maps (url_launcher)"),
        ],
    ),
    "3_rating": dict(
        title="Alur Sistem: Memberi Rating Destinasi",
        h=8.0,
        groups=lanes(8.0, be="Supabase"),
        nodes={
            "detail": ("box", "explore_detail_page.dart\n_RatingSection", UI, 1.4),
            "dec": ("dec", "Sudah login?", UI, 3.8, 2.6, 1.2),
            "auth": ("box", "auth_page.dart\n(login)", UI, 6.6),
            "repo": ("box", "explore_repository.dart\nPlaceRatingsRepository", DATA, 1.4),
            "store": ("box", "explore_store.dart\nrefreshRating()", DATA, 6.6),
            "reviews": ("db", "Tabel place_reviews\n(RLS, 1 rating per user)", BE, 1.4, NW, 1.6),
            "rpc": ("db", "RPC place_ratings", BE, 6.6, NW, 1.4),
        },
        edges=[
            ([(UI, 1.9), (UI, 3.2)], "1. Cek login"),
            ([(UI, 4.4), (UI, 6.1)], "2a. Tidak: tombol\n\"Masuk untuk memberi rating\""),
            ([(0.8, 6.6), (0.5, 6.6), (0.5, 1.4), (0.8, 1.4)], "Kembali\nsetelah\nlogin",
             (0.6, 4.9, "left", "center")),
            ([(4.0, 3.8), (7.6, 3.8), (7.6, 1.9)], "2b. Ya: fetchUserRating()"),
            ([(10.5, 1.15), (12.6, 1.15)], "3. select rating user\n5. insert rating"),
            ([(12.6, 1.7), (10.5, 1.7)], "sudah ada → \"Anda sudah\npernah memberi rating\"",
             (11.55, 1.85, "center", "top")),
            ([(4.6, 1.15), (6.7, 1.15)], "4. Pilih bintang,\nKirim Rating"),
            ([(4.6, 1.7), (5.6, 1.7), (5.6, 6.6), (6.7, 6.6)], "6. Sukses:\nrefreshRating()",
             (5.7, 5.4, "left", "center")),
            ([(10.5, 6.6), (12.6, 6.6)], "7. rpc():\nrata-rata baru"),
        ],
    ),
    "4_bookmark": dict(
        title="Alur Sistem: Bookmark Destinasi",
        h=9.2,
        groups=lanes(9.2, be="Supabase"),
        nodes={
            "button": ("box", "bookmark_button.dart\nikon bookmark", UI, 1.6),
            "auth": ("box", "auth_page.dart\n(login)", UI, 5.4),
            "explore": ("box", "explore_page.dart\nmode \"Tersimpan\"", UI, 8.2),
            "store": ("box", "bookmark_store.dart\ntoggle(destinasi)", DATA, 1.6),
            "dec": ("dec", "currentUser ada?", DATA, 3.9, 2.8, 1.2),
            "load": ("box", "bookmark_store.dart\n_load() daftar tersimpan", DATA, 8.2),
            "db": ("db", "Tabel place_bookmarks\n(RLS)", BE, 3.9, NW, 1.6),
        },
        edges=[
            ([(4.6, 1.6), (6.7, 1.6)], "1. Tekan ikon"),
            ([(DATA, 2.1), (DATA, 3.3)], "2. Cek login"),
            ([(7.2, 3.9), (5.6, 3.9), (5.6, 5.4), (4.6, 5.4)], "Tidak: snackbar\n\"Masuk dulu ...\"",
             (5.7, 4.6, "left", "center")),
            ([(0.8, 5.4), (0.5, 5.4), (0.5, 1.6), (0.8, 1.6)], "Setelah\nlogin",
             (0.6, 3.5, "left", "center")),
            ([(10.0, 3.9), (12.6, 3.9)], "3. Ya: insert /\ndelete"),
            ([(BE, 3.1), (BE, 1.6), (10.5, 1.6)], "4. Berhasil: ikon berubah\n+ snackbar Urungkan"),
            ([(4.6, 8.2), (6.7, 8.2)], "5. Buka mode\nTersimpan"),
            ([(10.5, 8.2), (BE, 8.2), (BE, 4.7)], "6. select daftar bookmark user"),
        ],
    ),
    "5_itinerary_manual": dict(
        title="Alur Sistem: Membuat & Mengelola Itinerary",
        h=9.4,
        groups=lanes(9.4, be="Supabase"),
        nodes={
            "list": ("box", "itinerary_list_page.dart\n(rute wajib login, main.dart)", UI, 1.6),
            "form": ("box", "itinerary_form_page.dart\nisi data trip", UI, 3.9),
            "detail": ("box", "itinerary_detail_page.dart\nringkasan anggaran", UI, 6.2),
            "day": ("box", "day_detail_page.dart\n+ stop_editor_sheet.dart", UI, 8.5),
            "store": ("box", "itinerary_store.dart\nadd() / update() / addStop() ...", DATA, 3.9),
            "conv": ("box", "itinerary_db.dart\nitineraryToRpc()", DATA, 6.6),
            "tables": ("db", "Tabel itineraries,\nitinerary_preferences,\nitinerary_days,\nitinerary_day_items",
                       BE, 3.9, NW, 2.0),
            "rpc": ("db", "RPC save_itinerary\n(1 transaksi)", BE, 6.6, NW, 1.4),
        },
        edges=[
            ([(12.6, 3.6), (10.5, 3.6)], "0. ensureLoaded():\nselect itineraries"),
            ([(UI, 2.1), (UI, 3.4)], "1. Tekan Buat"),
            ([(4.6, 3.7), (6.7, 3.7)], "2. Simpan:\nadd(trip)"),
            ([(UI, 4.4), (UI, 5.7)], "3. Buka detail trip"),
            ([(UI, 6.7), (UI, 8.0)], "4. Pilih hari"),
            ([(4.6, 8.5), (5.6, 8.5), (5.6, 4.2), (6.7, 4.2)], "5. Tambah / ubah /\nhapus / geser stop",
             (5.7, 6.6, "left", "center")),
            ([(DATA, 4.4), (DATA, 6.1)], "6. Simpan otomatis\n(jeda 700 ms)"),
            ([(10.5, 6.6), (12.6, 6.6)], "7. rpc()"),
            ([(BE, 5.9), (BE, 4.9)], "8. insert / update"),
        ],
    ),
    "6_itinerary_ai": dict(
        title="Alur Sistem: Membuat Itinerary dengan AI",
        h=8.6,
        groups=lanes(8.6, be="Supabase Edge Function & Layanan AI"),
        nodes={
            "page": ("box", "itinerary_ai_page.dart\nform + Susun Itinerary", UI, 1.4),
            "detail": ("box", "itinerary_detail_page.dart\nhasil AI (bisa diedit)", UI, 7.6),
            "store": ("box", "itinerary_store.dart\nreload()", DATA, 7.6),
            "ef": ("box", "Edge Function\ngenerate-itinerary (index.ts)", BE, 1.4),
            "dec": ("dec", "Login & input\nvalid?", BE, 3.4, 2.6, 1.3),
            "ai": ("ext", "Gemini API (Google AI)", BE, 5.4),
            "rpc": ("db", "RPC save_itinerary\n(itineraries, days, items)", BE, 7.6, NW, 1.4),
        },
        edges=[
            ([(4.6, 1.4), (12.6, 1.4)], "1. functions.invoke('generate-itinerary') + data form\n(pop-up \"AI sedang menyusun\")",
             (8.6, 1.55, "center", "top")),
            ([(BE, 1.9), (BE, 2.75)], "2. getUser() &\nvalidate() (maks. 14 hari)"),
            ([(13.2, 3.4), (3.6, 3.4), (3.6, 1.9)], "Tidak: error 401 / 400, pesan tampil di form"),
            ([(BE, 4.05), (BE, 4.9)], "3. Ya: prompt +\nJSON schema"),
            ([(BE, 5.9), (BE, 6.9)], "4. JSON itinerary, dirapikan server\n(retry / model cadangan)"),
            ([(16.4, 7.6), (16.9, 7.6), (16.9, 0.55), (UI, 0.55), (UI, 0.9)], "5. respons { id }",
             (8.6, 0.68, "center", "top")),
            ([(1.6, 1.9), (1.6, 5.6), (DATA, 5.6), (DATA, 7.1)], "6. ItineraryStore.reload()"),
            ([(6.7, 7.6), (4.6, 7.6)], "7. Buka\n/itinerary/<id>"),
        ],
    ),
    "7_profil": dict(
        title="Alur Sistem: Mengelola Profil",
        h=8.4,
        groups=lanes(8.4, be="Supabase"),
        nodes={
            "page": ("box", "profile_page.dart\n(+ image_picker untuk foto)", UI, 1.6),
            "sheets": ("box", "profile_edit_sheet.dart\nchange_password_sheet.dart", UI, 5.0),
            "repo": ("box", "profile_repository.dart\nSupabaseProfileRepository", DATA, 3.3),
            "pstore": ("box", "profile_store.dart\n(nama & foto di navbar)", DATA, 7.4),
            "profiles": ("db", "Tabel profiles", BE, 1.4, NW, 1.2),
            "storage": ("db", "Storage bucket avatars", BE, 3.6, NW, 1.2),
            "auth": ("db", "Supabase Auth", BE, 6.0, NW, 1.2),
        },
        edges=[
            ([(UI, 2.1), (UI, 4.5)], "1. Edit profil /\nubah kata sandi"),
            ([(4.6, 1.4), (6.0, 1.4), (6.0, 3.0), (6.7, 3.0)],
             "2. getProfile() / updateProfile()\nuploadAvatar() (maks. 2 MB) / signOut()", (4.7, 0.95, "left", "bottom")),
            ([(4.6, 5.0), (5.6, 5.0), (5.6, 3.6), (6.7, 3.6)], "3. updateProfile() /\nchangePassword()",
             (5.7, 4.3, "left", "center")),
            ([(10.5, 2.9), (11.6, 2.9), (11.6, 1.4), (12.6, 1.4)], "4. select /\nupdate", (11.7, 2.1, "left", "center")),
            ([(10.5, 3.6), (12.6, 3.6)], "5. upload\nfoto"),
            ([(10.5, 3.9), (11.6, 3.9), (11.6, 6.0), (12.6, 6.0)],
             "6. cek sandi lama,\nupdateUser(sandi baru)\n/ signOut()", (11.7, 5.0, "left", "center")),
            ([(0.8, 1.6), (0.5, 1.6), (0.5, 7.4), (6.7, 7.4)], "7. setProfile(): navbar ikut diperbarui\n(keluar → kembali ke Beranda)"),
        ],
    ),
}


def node(ax, kind, text, cx, cy, w=NW, h=NH):
    x0, y0 = cx - w / 2, cy - h / 2
    if kind == "dec":
        ax.add_patch(Polygon([(cx, y0), (cx + w / 2, cy), (cx, y0 + h), (x0, cy)],
                             facecolor="white", edgecolor=INK, lw=1.3))
    elif kind == "db":
        e = 0.32
        ax.add_patch(Rectangle((x0, y0 + e / 2), w, h - e, facecolor="white", edgecolor="none"))
        ax.plot([x0, x0], [y0 + e / 2, y0 + h - e / 2], color=INK, lw=1.3)
        ax.plot([x0 + w, x0 + w], [y0 + e / 2, y0 + h - e / 2], color=INK, lw=1.3)
        ax.add_patch(Ellipse((cx, y0 + h - e / 2), w, e, facecolor="white", edgecolor=INK, lw=1.3))
        ax.add_patch(Ellipse((cx, y0 + e / 2), w, e, facecolor="white", edgecolor=INK, lw=1.3))
        cy += e / 4
    else:
        ax.add_patch(FancyBboxPatch((x0, y0), w, h, boxstyle="round,pad=0,rounding_size=0.15",
                                    facecolor="#f3f4f6" if kind == "ext" else "white",
                                    edgecolor=INK, lw=1.3, ls="--" if kind == "ext" else "-"))
    lines = text.split("\n")
    lh = 0.27
    for i, line in enumerate(lines):  # baris pertama tebal (nama file / layanan)
        ax.text(cx, cy + (i - (len(lines) - 1) / 2) * lh, line, ha="center", va="center",
                fontsize=9 if i == 0 else 8.5, fontweight="bold" if i == 0 else "normal", color=INK)


def edge(ax, pts, label, pos=None):
    xs, ys = zip(*pts)
    ax.plot(xs, ys, color=INK, lw=1.2)
    ax.annotate("", xy=pts[-1], xytext=pts[-2], arrowprops=dict(arrowstyle="-|>", color=INK, lw=1.2))
    if pos is None:  # tengah segmen terpanjang
        segs = list(zip(pts, pts[1:]))
        (a, b) = max(segs, key=lambda s: abs(s[0][0] - s[1][0]) + abs(s[0][1] - s[1][1]))
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        pos = (mx, my - 0.12, "center", "bottom") if a[1] == b[1] else (mx + 0.12, my, "left", "center")
    x, y, ha, va = pos
    ax.text(x, y, label, ha=ha, va=va, fontsize=8, color=LABEL, linespacing=1.3,
            bbox=dict(facecolor="white", edgecolor="none", pad=1.0))


def draw(key, d):
    fig, ax = plt.subplots(figsize=(15, 0.86 * (d["h"] + 1.2)))
    ax.set_xlim(0, 17.2)
    ax.set_ylim(d["h"] + 0.3, -0.9)
    ax.axis("off")
    ax.text(8.6, -0.5, d["title"], ha="center", fontsize=14, fontweight="bold", color=INK)
    for title, x0, y0, x1, y1 in d["groups"]:
        ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fill=False, edgecolor="#6b7280", lw=1.1))
        ax.text((x0 + x1) / 2, y0 + 0.08, title, ha="center", va="top", fontsize=9.5,
                fontweight="bold", color="#374151")
    for spec in d["nodes"].values():
        node(ax, *spec)
    for e in d["edges"]:
        edge(ax, *e)
    fig.savefig(OUT / f"alur_sistem_{key}.png", dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)


def main():
    for key, d in DIAGRAMS.items():
        draw(key, d)


if __name__ == "__main__":
    main()
