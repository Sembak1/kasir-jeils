"""Menghasilkan ikon launcher dan logo in-app Kasir Jeil's.

Jalankan dari folder proyek:  python tool/generate_icons.py
Perlu Pillow (pip install pillow).

Motif: mangkuk soto dari atas miring, kuah emas, setengah telur, irisan daun
bawang, dan tiga uap yang bergelombang. Uap dan mangkuk ada di zona aman
adaptive icon Android (lingkaran 66/108 dari kanvas).
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
ASSETS = os.path.join(ROOT, "assets", "icon")

S = 1024
SS = 2

BLUE = (30, 58, 138, 255)
BLUE_INNER = (30, 64, 175, 255)
ORANGE = (249, 115, 22, 255)
ORANGE_DARK = (234, 88, 12, 255)
CREAM = (255, 237, 213, 255)
BROTH = (251, 191, 36, 255)
BROTH_SHADE = (245, 158, 11, 255)
WHITE = (255, 255, 255, 255)
YOLK = (249, 115, 22, 255)
GREEN = (34, 197, 94, 255)


def draw_art():
    w = S * SS
    im = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def sc(v):
        return int(round(v * SS))

    def rrect(x0, y0, x1, y1, r, fill):
        d.rounded_rectangle([sc(x0), sc(y0), sc(x1), sc(y1)], radius=sc(r), fill=fill)

    def ell(x0, y0, x1, y1, fill):
        d.ellipse([sc(x0), sc(y0), sc(x1), sc(y1)], fill=fill)

    def wave(cx, y_bottom, height, amp, width, phase, fill):
        steps = 120
        r = width / 2
        for i in range(steps + 1):
            t = i / steps
            y = y_bottom - t * height
            x = cx + amp * math.sin(t * 2 * math.pi * 1.1 + phase)
            ell(x - r, y - r, x + r, y + r, fill)

    # Kaki mangkuk
    rrect(424, 712, 600, 756, 20, ORANGE_DARK)

    # Badan mangkuk (setengah elips bawah)
    d.pieslice([sc(252), sc(270), sc(772), sc(730)], 0, 180, fill=ORANGE)

    # Pita krem di badan mangkuk sebagai ciri khas
    d.arc([sc(282), sc(300), sc(742), sc(690)], 28, 152, fill=CREAM, width=sc(14))

    # Bibir dan kuah
    ell(252, 452, 772, 548, CREAM)
    ell(274, 464, 750, 536, BROTH)
    ell(274, 476, 750, 536, BROTH_SHADE)
    ell(274, 464, 750, 528, BROTH)

    # Setengah telur
    ell(546, 478, 652, 524, WHITE)
    ell(578, 486, 622, 520, YOLK)

    # Irisan daun bawang
    for (x, y, r) in [(388, 496, 11), (432, 510, 10), (472, 488, 9), (508, 512, 10)]:
        ell(x - r, y - r, x + r, y + r, GREEN)

    # Uap
    wave(430, 430, 150, 16, 24, 0.0, CREAM)
    wave(512, 424, 190, 18, 26, 1.2, WHITE)
    wave(594, 430, 150, 16, 24, 2.4, CREAM)

    return im.resize((S, S), Image.LANCZOS)


def legacy_icon(art, size, circle=False):
    scale = 1.22
    bg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(bg)
    radius = size // 2 if circle else int(size * 0.22)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=BLUE)
    inset = int(size * 0.045)
    d.rounded_rectangle(
        [inset, inset, size - 1 - inset, size - 1 - inset],
        radius=max(radius - inset, 1),
        fill=BLUE_INNER,
    )
    big = int(size * scale)
    scaled = art.resize((big, big), Image.LANCZOS)
    off = (big - size) // 2
    bg.alpha_composite(scaled.crop((off, off, off + size, off + size)))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1], radius=radius, fill=255
    )
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    return out


def main():
    art = draw_art()

    densities = {
        "mdpi": (108, 48),
        "hdpi": (162, 72),
        "xhdpi": (216, 96),
        "xxhdpi": (324, 144),
        "xxxhdpi": (432, 192),
    }
    for name, (fg, legacy) in densities.items():
        folder = os.path.join(RES, "mipmap-" + name)
        os.makedirs(folder, exist_ok=True)
        art.resize((fg, fg), Image.LANCZOS).save(
            os.path.join(folder, "ic_launcher_foreground.png")
        )
        legacy_icon(art, legacy * 4).resize((legacy, legacy), Image.LANCZOS).save(
            os.path.join(folder, "ic_launcher.png")
        )
        legacy_icon(art, legacy * 4, circle=True).resize(
            (legacy, legacy), Image.LANCZOS
        ).save(os.path.join(folder, "ic_launcher_round.png"))

    os.makedirs(ASSETS, exist_ok=True)
    legacy_icon(art, 1024).resize((512, 512), Image.LANCZOS).save(
        os.path.join(ASSETS, "icon-512.png")
    )
    legacy_icon(art, 1024).resize((192, 192), Image.LANCZOS).save(
        os.path.join(ASSETS, "logo.png")
    )
    print("Ikon selesai dibuat.")


if __name__ == "__main__":
    main()
