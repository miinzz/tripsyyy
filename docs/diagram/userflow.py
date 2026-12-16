"""User flow tiap fitur TRIPSY (PNG). Dipanggil dari generate.py."""
import textwrap
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Polygon

OUT = Path(__file__).parent
INK = "#1f2937"
ACCENT = "#0f766e"

# Langkah: ("start"|"end"|"proc", teks) atau
# ("dec", teks, (label_cabang, teks_cabang, tujuan), label_lanjut)
# tujuan: "next" = gabung lagi ke alur utama, int = kembali ke langkah ke-i, None = selesai.
FLOWS = {
    "0_beranda": ("Beranda", [
        ("start", "Buka aplikasi (halaman Beranda)"),
        ("proc", "Navbar menampilkan tombol Masuk / Daftar, atau foto profil bila sudah login"),
        ("proc", "Sistem memuat destinasi pilihan dari Wikipedia, tampil sebagai carousel"),
        ("dec", "Pilih destinasi di carousel?",
         ("Ya", "Buka halaman detail destinasi (lanjut ke alur Jelajahi)", None), "Tidak"),
        ("dec", "Tekan Plan Your Trip?",
         ("Ya", "Buka halaman Itinerary (diminta login bila belum)", None), "Tidak"),
        ("dec", "Pindah menu?",
         ("Ya", "Pilih Jelajahi / Itinerary / Profil di navbar atau menu bawah", None), "Tidak"),
        ("end", "Selesai"),
    ]),
    "1_daftar_masuk": ("Daftar & Masuk", [
        ("start", "Buka halaman Masuk / Daftar"),
        ("dec", "Sudah punya akun?",
         ("Tidak", "Pilih Daftar, isi data akun, lalu klik link konfirmasi di email", "next"), "Ya"),
        ("dec", "Lupa kata sandi?",
         ("Ya", "Tekan Lupa kata sandi, link atur ulang dikirim ke email", "next"), "Tidak"),
        ("proc", "Isi email & kata sandi, tekan Masuk"),
        ("dec", "Email & kata sandi benar?", ("Tidak", "Tampil pesan kesalahan", 3), "Ya"),
        ("proc", "Login berhasil, diarahkan ke halaman tujuan"),
        ("end", "Selesai"),
    ]),
    "2_jelajahi_destinasi": ("Menjelajahi & Mencari Destinasi", [
        ("start", "Buka menu Jelajahi"),
        ("proc", "Sistem memuat destinasi pilihan dari Wikipedia"),
        ("dec", "Ingin mencari destinasi?",
         ("Ya", "Ketik kata kunci, sistem mencari di Wikipedia & menyaring tempat wisata", "next"), "Tidak"),
        ("proc", "Pilih kategori (opsional): Alam, Bahari, Gunung, Budaya, Kota"),
        ("proc", "Pilih kartu destinasi"),
        ("proc", "Lihat detail: deskripsi, galeri foto, koordinat, rating"),
        ("dec", "Ingin melihat lokasi?", ("Ya", "Tekan Buka di Google Maps, peta terbuka", None), "Tidak"),
        ("end", "Selesai"),
    ]),
    "3_rating": ("Memberi Rating Destinasi", [
        ("start", "Buka halaman detail destinasi"),
        ("dec", "Sudah login?", ("Tidak", "Tekan Masuk untuk memberi rating, lalu login", "next"), "Ya"),
        ("dec", "Sudah pernah memberi rating?",
         ("Ya", "Tampil: Anda sudah pernah memberi rating (tidak bisa diubah)", None), "Belum"),
        ("proc", "Pilih bintang 1-5, tekan Kirim Rating"),
        ("proc", "Rating disimpan, rata-rata rating diperbarui"),
        ("proc", "Tampil: Terima kasih atas rating Anda!"),
        ("end", "Selesai"),
    ]),
    "4_bookmark": ("Bookmark Destinasi", [
        ("start", "Lihat kartu / detail destinasi"),
        ("proc", "Tekan ikon bookmark"),
        ("dec", "Sudah login?", ("Tidak", "Tampil: Masuk dulu untuk menyimpan destinasi, lalu login", 1), "Ya"),
        ("proc", "Destinasi tersimpan (tekan lagi untuk menghapus, ada tombol Urungkan)"),
        ("proc", "Lihat daftar destinasi di mode Tersimpan pada Jelajahi"),
        ("end", "Selesai"),
    ]),
    "5_itinerary_manual": ("Membuat & Mengelola Itinerary", [
        ("start", "Buka menu Itinerary"),
        ("dec", "Sudah login?", ("Tidak", "Diarahkan ke halaman Masuk, lalu login", "next"), "Ya"),
        ("proc", "Tekan Buat"),
        ("proc", "Isi lokasi tujuan, tanggal, peserta, kategori, budget, lalu simpan"),
        ("proc", "Sistem membuat hari sesuai rentang tanggal & menyimpan ke Supabase"),
        ("proc", "Buka detail itinerary (ringkasan anggaran), pilih salah satu hari"),
        ("proc", "Tambah / ubah / hapus / atur urutan aktivitas (jam, lokasi, biaya)"),
        ("proc", "Perubahan tersimpan otomatis"),
        ("end", "Selesai"),
    ]),
    "6_itinerary_ai": ("Membuat Itinerary dengan AI", [
        ("start", "Buka Itinerary, tekan Susun dengan AI"),
        ("proc", "Isi destinasi, tanggal, peserta, tujuan, budget, minat"),
        ("proc", "Tekan Susun Itinerary (tampil pop-up AI sedang menyusun)"),
        ("proc", "Server mengecek login & input (maks. 14 hari)"),
        ("proc", "Server mengirim instruksi ke Gemini, AI membalas JSON"),
        ("dec", "Berhasil?", ("Tidak", "Coba ulang / model cadangan; bila tetap gagal tampil pesan error", 2), "Ya"),
        ("proc", "Itinerary disimpan ke database (save_itinerary)"),
        ("proc", "Halaman detail itinerary hasil AI terbuka (bisa diedit)"),
        ("end", "Selesai"),
    ]),
    "7_profil": ("Mengelola Profil", [
        ("start", "Buka menu Profil"),
        ("dec", "Ubah data profil?", ("Ya", "Edit nama, telepon, kota, lalu simpan", "next"), "Tidak"),
        ("dec", "Ganti foto profil?", ("Ya", "Pilih foto (maks. 2 MB), foto diunggah", "next"), "Tidak"),
        ("dec", "Ubah kata sandi?",
         ("Ya", "Isi kata sandi lama & baru (min. 6 karakter), simpan", "next"), "Tidak"),
        ("dec", "Keluar dari akun?", ("Ya", "Konfirmasi Keluar, sesi login diakhiri", None), "Tidak"),
        ("end", "Selesai"),
    ]),
}

W, H, DW, DH = 4.4, 0.8, 4.4, 1.15  # kotak proses & belah ketupat
SX, SW, SH = 5.9, 3.8, 1.0           # kotak cabang
STEP = 1.9


def _arrow(ax, pts, label=None, label_at=None):
    xs, ys = zip(*pts)
    ax.plot(xs[:-1] + (xs[-1],), ys, color=INK, lw=1.2)
    ax.annotate("", xy=pts[-1], xytext=pts[-2],
                arrowprops=dict(arrowstyle="-|>", color=INK, lw=1.2))
    if label:
        ax.text(*label_at, label, fontsize=8.5, va="top", color="#b45309", fontweight="bold")


def _box(ax, x, y, w, h, text, kind, width_chars):
    wrapped = textwrap.fill(text, width_chars)
    if kind == "dec":
        ax.add_patch(Polygon([(x, y - h / 2), (x + w / 2, y), (x, y + h / 2), (x - w / 2, y)],
                             facecolor="#fef3c7", edgecolor=INK, lw=1.3))
        wrapped = textwrap.fill(text, 22)
    else:
        pill = kind in ("start", "end")
        ax.add_patch(FancyBboxPatch((x - w / 2, y - h / 2), w, h,
                                    boxstyle="round,pad=0,rounding_size=%s" % (h / 2 if pill else 0.08),
                                    facecolor=ACCENT if pill else "white", edgecolor=INK, lw=1.3))
    ax.text(x, y, wrapped, ha="center", va="center", fontsize=9,
            color="white" if kind in ("start", "end") else INK,
            fontweight="bold" if kind in ("start", "end") else "normal")


def draw(key, title, steps):
    n = len(steps)
    ys = [i * STEP for i in range(n)]
    fig, ax = plt.subplots(figsize=(9.5, 1.0 + n * 1.25))
    ax.set_xlim(-2.8, 8.4)
    ax.set_ylim(ys[-1] + 0.8, -1.3)
    ax.axis("off")
    ax.text(2.8, -0.95, f"User Flow: {title}", ha="center", fontsize=13, fontweight="bold", color=INK)

    # tinggi kotak ikut jumlah baris teks agar teks 3 baris tidak keluar kotak
    height = lambda s: DH if s[0] == "dec" else max(H, 0.3 * textwrap.fill(s[1], 34).count("\n") + 0.55)
    half = lambda s: height(s) / 2
    for i, s in enumerate(steps):
        _box(ax, 0, ys[i], DW if s[0] == "dec" else W, height(s), s[1], s[0], 34)
        if i + 1 < n:  # panah utama ke langkah berikut
            label = s[3] if s[0] == "dec" else None
            _arrow(ax, [(0, ys[i] + half(s)), (0, ys[i + 1] - half(steps[i + 1]))],
                   label, (0.12, ys[i] + half(s) + 0.04))
        if s[0] != "dec":
            continue
        blabel, btext, target = s[2]
        y = ys[i]
        _arrow(ax, [(DW / 2, y), (SX - SW / 2, y)], blabel, (DW / 2 + 0.1, y - 0.3))
        _box(ax, SX, y, SW, SH, btext, "end" if target is None else "proc", 30)
        if target == "next":  # gabung ke panah utama di bawahnya
            top, bot = y + half(s), ys[i + 1] - half(steps[i + 1])
            ym = top + 0.7 * (bot - top)  # di bawah label "Ya"/"Tidak"
            _arrow(ax, [(SX, y + SH / 2), (SX, ym), (0.05, ym)])
        elif isinstance(target, int):  # kembali ke langkah sebelumnya
            ty = ys[target]
            _arrow(ax, [(SX + SW / 2, y), (SX + SW / 2 + 0.35, y), (SX + SW / 2 + 0.35, ty),
                        (W / 2, ty)])

    fig.savefig(OUT / f"userflow_{key}.png", dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)


def main():
    for key, (title, steps) in FLOWS.items():
        draw(key, title, steps)


if __name__ == "__main__":
    main()
