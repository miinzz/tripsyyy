"""Gambar Use Case Diagram & ERD TRIPSY (PNG). Jalankan: python docs/diagram/generate.py"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Ellipse, FancyBboxPatch, Rectangle

OUT = Path(__file__).parent
INK = "#1f2937"
ACCENT = "#0f766e"
LIGHT = "#e6f4f1"


# ---------------------------------------------------------------- use case
def actor(ax, x, y, name, s=0.45):
    # sumbu y terbalik: "ke bawah" = +y
    ax.add_patch(plt.Circle((x, y + s * 0.55), s * 0.35, fill=False, lw=1.6, color=INK))
    ax.plot([x, x], [y + s * 0.9, y + s * 2.0], color=INK, lw=1.6)
    ax.plot([x - s * 0.7, x + s * 0.7], [y + s * 1.25, y + s * 1.25], color=INK, lw=1.6)
    ax.plot([x, x - s * 0.55], [y + s * 2.0, y + s * 2.9], color=INK, lw=1.6)
    ax.plot([x, x + s * 0.55], [y + s * 2.0, y + s * 2.9], color=INK, lw=1.6)
    ax.text(x, y + s * 3.1, name, ha="center", va="top", fontsize=11, fontweight="bold", color=INK)
    return x, y + s * 1.25  # titik sambung (dada)


def use_case_diagram():
    guest_ucs = [
        "Melihat beranda &\ndestinasi pilihan",
        "Menjelajahi destinasi\nper kategori",
        "Mencari destinasi",
        "Melihat detail destinasi\n(deskripsi, galeri, rating)",
        "Membuka lokasi destinasi\ndi Google Maps",
        "Mendaftar akun",
        "Masuk (login)",
        "Reset kata sandi",
    ]
    user_ucs = [
        "Memberi rating & ulasan\ndestinasi",
        "Menyimpan / menghapus\nbookmark destinasi",
        "Membuat & mengelola\nitinerary",
        "Mengelola hari & aktivitas\nitinerary",
        "Membuat itinerary\ndengan AI",
        "Mengelola profil &\nfoto profil",
        "Mengubah kata sandi",
        "Keluar (logout)",
    ]
    step, top = 1.05, 1.6
    ys = [top + i * step for i in range(len(guest_ucs) + len(user_ucs))]
    ys = ys[: len(guest_ucs)] + [y + 0.5 for y in ys[len(guest_ucs):]]  # jeda antar kelompok
    cx, w, h = 9.0, 5.0, 0.86
    bottom = ys[-1] + 1.0

    fig, ax = plt.subplots(figsize=(13, 13.5 * bottom / 18.5))
    ax.set_xlim(0, 17)
    ax.set_ylim(bottom + 0.4, 0)
    ax.axis("off")

    ax.add_patch(Rectangle((5.6, 0.6), 6.8, bottom - 0.6, fill=False, lw=1.6, color=INK))
    ax.text(9.0, 0.95, "Sistem TRIPSY", ha="center", fontsize=13, fontweight="bold", color=INK)

    pos = {}
    for i, (name, y) in enumerate(zip(guest_ucs + user_ucs, ys)):
        ax.add_patch(Ellipse((cx, y), w, h, facecolor=LIGHT if i < len(guest_ucs) else "#eef2ff",
                             edgecolor=INK, lw=1.3))
        ax.text(cx, y, name, ha="center", va="center", fontsize=9.5, color=INK)
        pos[name] = y

    g_mid = (ys[0] + ys[len(guest_ucs) - 1]) / 2
    u_mid = (ys[len(guest_ucs)] + ys[-1]) / 2
    gx, gy = actor(ax, 2.0, g_mid - 0.6, "Pengunjung")
    ux, uy = actor(ax, 2.0, u_mid - 0.6, "Pengguna\nTerdaftar")
    for name in guest_ucs:
        ax.plot([gx + 0.35, cx - w / 2], [gy, pos[name]], color=INK, lw=0.9)
    for name in user_ucs:
        ax.plot([ux + 0.35, cx - w / 2], [uy, pos[name]], color=INK, lw=0.9)

    # generalisasi: Pengguna Terdaftar -> Pengunjung (panah segitiga kosong)
    ax.annotate("", xy=(2.0, g_mid + 1.15), xytext=(2.0, u_mid - 0.7),
                arrowprops=dict(arrowstyle="-|>,head_length=0.8,head_width=0.45",
                                fc="white", ec=INK, lw=1.3))

    # aktor sistem eksternal
    wx, wy = actor(ax, 15.2, pos["Mencari destinasi"] - 0.6, "Wikipedia API")
    for name in guest_ucs[:4]:
        ax.plot([cx + w / 2, wx - 0.35], [pos[name], wy], color=INK, lw=0.9)
    gm = "Membuka lokasi destinasi\ndi Google Maps"
    mx, my = actor(ax, 15.2, pos[gm] - 0.6, "Google Maps")
    ax.plot([cx + w / 2, mx - 0.35], [pos[gm], my], color=INK, lw=0.9)
    sx, sy = actor(ax, 15.2, pos["Memberi rating & ulasan\ndestinasi"] - 0.6, "Supabase Auth")
    for name in ["Mendaftar akun", "Masuk (login)", "Reset kata sandi",
                 "Mengubah kata sandi", "Keluar (logout)"]:
        ax.plot([cx + w / 2, sx - 0.35], [pos[name], sy], color=INK, lw=0.9)
    ai = "Membuat itinerary\ndengan AI"
    aix, aiy = actor(ax, 15.2, pos[ai] - 0.6, "Layanan AI\n(Gemini)")
    ax.plot([cx + w / 2, aix - 0.35], [pos[ai], aiy], color=INK, lw=0.9)

    fig.savefig(OUT / "usecase_tripsy.png", dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)


# --------------------------------------------------------------------- ERD
ROW = 0.36
W = 4.6

TABLES = {
    # nama: (x, y, [(kolom, tipe, kunci)])
    "auth.users": (0.5, 0.5, [("id", "uuid", "PK"), ("email", "text", ""),
                              ("encrypted_password", "text", "")]),
    "profiles": (0.5, 3.0, [("id", "uuid", "PK, FK"), ("username", "text", ""),
                            ("display_name", "text", ""), ("bio", "text", ""),
                            ("avatar_url", "text", ""), ("created_at", "timestamptz", ""),
                            ("updated_at", "timestamptz", "")]),
    "place_reviews": (0.5, 7.0, [("id", "uuid", "PK"), ("user_id", "uuid", "FK"),
                                 ("wiki_lang", "text", "UQ"), ("wiki_page_id", "bigint", "UQ"),
                                 ("wiki_title", "text", ""), ("rating", "smallint (1-5)", ""),
                                 ("comment", "text", ""), ("created_at", "timestamptz", ""),
                                 ("updated_at", "timestamptz", "")]),
    "itineraries": (6.8, 0.5, [("id", "uuid", "PK"), ("user_id", "uuid", "FK"),
                               ("trip_name", "text", ""), ("budget", "numeric", ""),
                               ("currency", "text", ""), ("ai_generated", "boolean", ""),
                               ("created_at", "timestamptz", ""), ("updated_at", "timestamptz", "")]),
    "itinerary_preferences": (6.8, 4.5, [("id", "uuid", "PK"), ("itinerary_id", "uuid", "FK, UQ"),
                                         ("destination", "text", ""), ("start_date", "date", ""),
                                         ("end_date", "date", ""), ("travel_purpose", "text", ""),
                                         ("people_count", "int", ""), ("travel_companion", "text", ""),
                                         ("active_hours", "text", ""), ("extras", "jsonb", ""),
                                         ("created_at", "timestamptz", "")]),
    "place_bookmarks": (6.8, 9.6, [("user_id", "uuid", "PK, FK"), ("wiki_lang", "text", "PK"),
                                   ("wiki_page_id", "bigint", "PK"), ("wiki_title", "text", ""),
                                   ("subtitle", "text", ""), ("image_url", "text", ""),
                                   ("category", "text", ""), ("created_at", "timestamptz", "")]),
    "itinerary_days": (13.1, 0.5, [("id", "uuid", "PK"), ("itinerary_id", "uuid", "FK"),
                                   ("trip_date", "date", ""), ("sort_order", "int", ""),
                                   ("location", "text", ""), ("weather_summary", "text", ""),
                                   ("created_at", "timestamptz", "")]),
    "itinerary_day_items": (13.1, 4.0, [("id", "uuid", "PK"), ("day_id", "uuid", "FK"),
                                        ("time_slot", "text", ""), ("activity", "text", ""),
                                        ("location", "text", ""), ("category", "text", ""),
                                        ("description", "text", ""), ("image_url", "text", ""),
                                        ("rating", "numeric", ""), ("place_id", "text", ""),
                                        ("estimated_cost", "numeric", ""), ("sort_order", "int", ""),
                                        ("status", "text", ""), ("created_at", "timestamptz", ""),
                                        ("updated_at", "timestamptz", "")]),
    "Artikel Wikipedia (API eksternal)": (13.1, 10.6, [("pageid", "bigint", "PK"), ("lang", "text", ""),
                                                       ("title", "text", ""), ("description", "text", ""),
                                                       ("thumbnail", "url", ""), ("coordinates", "lat, lon", "")]),
}


def table(ax, name, x, y, cols):
    external = "eksternal" in name
    h = ROW * (len(cols) + 1)
    ax.add_patch(Rectangle((x, y), W, h, facecolor="white", edgecolor=INK, lw=1.3,
                           ls="--" if external else "-"))
    ax.add_patch(Rectangle((x, y), W, ROW, facecolor="#6b7280" if external else ACCENT,
                           edgecolor=INK, lw=1.3))
    ax.text(x + W / 2, y + ROW / 2, name, ha="center", va="center", color="white",
            fontsize=9.5, fontweight="bold")
    for i, (col, typ, key) in enumerate(cols):
        cy = y + ROW * (i + 1.5)
        bold = "PK" in key
        ax.text(x + 0.12, cy, key, va="center", fontsize=7.5, color=ACCENT, fontweight="bold")
        ax.text(x + 0.95, cy, col, va="center", fontsize=8.5, color=INK,
                fontweight="bold" if bold else "normal")
        ax.text(x + W - 0.12, cy, typ, va="center", ha="right", fontsize=7.5, color="#6b7280")


def row_y(name, col):
    x, y, cols = TABLES[name]
    i = [c[0] for c in cols].index(col)
    return y + ROW * (i + 1.5)


def label(ax, x, y, text):
    ax.text(x, y - 0.05, text, fontsize=9, fontweight="bold", color="#b45309", ha="center", va="bottom")


def link(ax, a, a_col, b, b_col, ca, cb, side="right", off=0.0, dashed=False):
    """Garis siku dari kolom a (sisi 1/induk) ke kolom b (sisi banyak/anak)."""
    ax_, _, _ = TABLES[a]
    bx_, _, _ = TABLES[b]
    ya, yb = row_y(a, a_col), row_y(b, b_col)
    ls = "--" if dashed else "-"
    if side == "rloop":  # tabel satu kolom: lewat sisi kanan
        xa = ax_ + W
        xm = xa + 0.25 + off
        ax.plot([xa, xm, xm, xa], [ya, ya, yb, yb], color=INK, lw=1.1, ls=ls)
        label(ax, xa + 0.12, ya, ca)
        label(ax, xa + 0.12, yb, cb)
        return
    if side == "loop":  # tabel satu kolom: lewat sisi kiri
        xa = ax_
        xm = xa - 0.25 - off
        ax.plot([xa, xm, xm, xa], [ya, ya, yb, yb], color=INK, lw=1.1, ls=ls)
        label(ax, xa - 0.12, ya, ca)
        label(ax, xa - 0.12, yb, cb)
        return
    if ax_ < bx_:
        xa, xb = ax_ + W, bx_
    else:
        xa, xb = ax_, bx_ + W
    xm = (xa + xb) / 2 + off
    ax.plot([xa, xm, xm, xb], [ya, ya, yb, yb], color=INK, lw=1.1, ls=ls)
    sa = 0.2 if xb > xa else -0.2
    label(ax, xa + sa, ya, ca)
    label(ax, xb - sa, yb, cb)


def erd():
    fig, ax = plt.subplots(figsize=(17, 13))
    ax.set_xlim(-0.6, 18.3)
    ax.set_ylim(14.1, -0.3)
    ax.axis("off")
    for name, (x, y, cols) in TABLES.items():
        table(ax, name, x, y, cols)

    link(ax, "auth.users", "id", "profiles", "id", "1", "1", side="loop", off=0.0)
    link(ax, "profiles", "id", "place_reviews", "user_id", "1", "N", side="loop", off=0.3)
    link(ax, "auth.users", "id", "itineraries", "user_id", "1", "N", off=-0.25)
    link(ax, "auth.users", "id", "place_bookmarks", "user_id", "1", "N", off=-0.25)
    link(ax, "itineraries", "id", "itinerary_preferences", "itinerary_id", "", "1", side="rloop")
    link(ax, "itineraries", "id", "itinerary_days", "itinerary_id", "1", "N", off=0.0)
    link(ax, "itinerary_days", "id", "itinerary_day_items", "day_id", "1", "N", side="rloop")
    ext = "Artikel Wikipedia (API eksternal)"
    link(ax, ext, "pageid", "place_bookmarks", "wiki_page_id", "1", "N", dashed=True)

    # ulasan -> artikel Wikipedia (rute bawah)
    xr, yr = 0.5 + W / 2, TABLES["place_reviews"][1] + ROW * 10
    xw = TABLES[ext][0] + W / 2
    yw = TABLES[ext][1] + ROW * (len(TABLES[ext][2]) + 1)
    ax.plot([xr, xr, xw, xw], [yr, 13.3, 13.3, yw], color=INK, lw=1.1, ls="--")
    label(ax, xr + 0.25, yr + 0.35, "N")
    label(ax, xw + 0.25, yw + 0.35, "1")

    ax.text(-0.5, 14.0,
            "PK = primary key, FK = foreign key, UQ = unique.  Garis putus-putus = relasi logis ke data "
            "Wikipedia (tidak disimpan di database, dikaitkan lewat wiki_lang + wiki_page_id).",
            fontsize=8.5, color="#4b5563", va="bottom")

    fig.savefig(OUT / "erd_tripsy.png", dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)


if __name__ == "__main__":
    use_case_diagram()
    erd()
    from userflow import main as userflows  # satu folder dengan file ini
    userflows()
    from systemflow import main as systemflows
    systemflows()
    print("OK:", OUT / "usecase_tripsy.png", OUT / "erd_tripsy.png")
