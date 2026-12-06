
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "index.ts"), "utf8");
const m = src.match(/\/\/ <budget-helpers>([\s\S]*?)\/\/ <\/budget-helpers>/);
assert.ok(m, "blok <budget-helpers> tidak ditemukan di index.ts");

const tmp = mkdtempSync(join(tmpdir(), "bh-"));
const file = join(tmp, "helpers.ts");
writeFileSync(
  file,
  'const CATEGORIES = ["transport", "accommodation", "food", "activity"] as const;\n' +
    m[1] +
    "\nexport { itemCostCap, clampCost, totalCost, rupiah, BUDGET_RETRY_TARGET };\n",
);
const h = await import(pathToFileURL(file).href);

test("batas item = batas per orang x peserta", () => {
  assert.equal(h.itemCostCap("food", 3, null), 4_500_000);
  assert.equal(h.itemCostCap("accommodation", 2, null), 8_000_000);
});

test("batas item tidak melebihi budget total", () => {
  assert.equal(h.itemCostCap("transport", 4, 1_000_000), 1_000_000);
});

test("batas mutlak 100 juta", () => {
  assert.equal(h.itemCostCap("transport", 50, null), 100_000_000);
});

test("kategori tak dikenal memakai batas 'activity'", () => {
  assert.equal(h.itemCostCap("lain", 1, null), 3_000_000);
});

test("nilai tak valid menjadi 0 dan tidak dianggap clamped", () => {
  for (const bad of [undefined, null, "abc", NaN, -500, Infinity]) {
    assert.deepEqual(h.clampCost(bad, "food", 2, null), { value: 0, clamped: false });
  }
});

test("pembulatan nilai pecahan", () => {
  assert.deepEqual(h.clampCost(12345.6, "food", 1, null), { value: 12346, clamped: false });
});

test("nilai berlebihan dibatasi dan ditandai", () => {
  assert.deepEqual(h.clampCost(9_999_999_999, "food", 2, null), {
    value: 3_000_000,
    clamped: true,
  });
});

test("total biaya menjumlah semua hari", () => {
  const days = [
    { items: [{ estimated_cost: 100 }, { estimated_cost: 200 }] },
    { items: [] },
    { items: [{ estimated_cost: 50 }] },
  ];
  assert.equal(h.totalCost(days), 350);
});

test("format rupiah gaya Indonesia", () => {
  assert.match(h.rupiah(1500000), /^Rp 1[.,]500[.,]000$/);
});

test("skenario: total melebihi budget terdeteksi", () => {
  const budget = 1_000_000;
  const days = [{ items: [{ estimated_cost: 700_000 }, { estimated_cost: 600_000 }] }];
  assert.ok(h.totalCost(days) > budget);
  assert.ok(Math.floor(budget * h.BUDGET_RETRY_TARGET) < budget);
});
