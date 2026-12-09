#!/usr/bin/env python3
"""Draws the DMG window's background: a soft Duskbloom gradient, the instruction
and an arrow from the app to Applications. Writes Packaging/DMGBackground.tiff
(1x and 2x in one file). Run it only to change the design; the result is
committed, so building a DMG needs nothing but macOS's own tools.

Needs Pillow."""
import math, os, subprocess, tempfile
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
W, H = 660, 420                      # window content size, in points
APP_X, APPS_X, ICON_Y = 180, 480, 235  # icon centres, matching dmg.sh

def hexrgb(h): return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
def mix(a, b, t): return [x + (y - x) * t for x, y in zip(a, b)]

# Wisteria Disco, kept in the mid-tones so Finder's icon labels read in
# both light mode (black) and dark mode (white).
LIGHT, MID, DARK = hexrgb("#E0A07F"), hexrgb("#7D52C4"), hexrgb("#140B2E")

def draw(scale):
    w, h = W * scale, H * scale
    # The gradient is smooth, so work it out small and scale it up.
    gw, gh = W // 6, H // 6
    small = Image.new("RGB", (gw, gh))
    px = small.load()
    for j in range(gh):
        for i in range(gw):
            x, y = i / (gw - 1), j / (gh - 1)
            # A warm glow upper left, deepening towards the lower right.
            warm = math.exp(-(((x - 0.22) / 0.42) ** 2 + ((y - 0.05) / 0.55) ** 2))
            deep = max(0.0, min(1.0, x * 0.7 + y * 0.6 - 0.35)) ** 1.4
            c = mix(mix(MID, DARK, deep), LIGHT, 0.55 * warm)
            px[i, j] = tuple(int(max(0, min(1, v * 0.86)) * 255) for v in c)  # a touch darker, for white text
    img = small.resize((w, h), Image.BICUBIC)
    # Film grain.
    noise = Image.effect_noise((w, h), 10).convert("RGB")
    img = ImageChops.add(img, ImageChops.subtract(noise, Image.new("RGB", (w, h), (128, 128, 128))), 1, 0)

    # Text and arrow are drawn at 4x and scaled down, which smooths them
    # (Pillow doesn't antialias lines).
    ss = 4
    k = scale * ss
    over = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    serif = ImageFont.truetype(os.path.join(ROOT, "Resources/Fonts/InstrumentSerif-Regular.ttf"), 34 * k)
    italic = ImageFont.truetype(os.path.join(ROOT, "Resources/Fonts/InstrumentSerif-Italic.ttf"), 34 * k)

    # "Drag Duskbloom into Applications", with Duskbloom in italic like the wordmark.
    parts = [("Drag ", serif), ("Duskbloom", italic), (" into Applications", serif)]
    widths = [d.textlength(t, font=f) for t, f in parts]
    cx = (w * ss - sum(widths)) / 2
    for (t, f), tw in zip(parts, widths):
        d.text((cx, 62 * k), t, font=f, fill=(255, 255, 255, 245))
        cx += tw

    # A gentle arc from the app to Applications, with an open arrowhead,
    # every stroke with round ends.
    ink, stroke = (255, 255, 255, 225), 2.5 * k
    def line(points):
        d.line(points, fill=ink, width=round(stroke), joint="curve")
        for x, y in (points[0], points[-1]):
            r = stroke / 2
            d.ellipse((x - r, y - r, x + r, y + r), fill=ink)
    x0, x1, yb = (APP_X + 84) * k, (APPS_X - 84) * k, ICON_Y * k
    arc = [(x0 + (x1 - x0) * u, yb - math.sin(math.pi * u) * 24 * k) for u in [i / 199 for i in range(200)]]
    line(arc)
    ex, ey = arc[-1]; px, py = arc[-12]
    ang = math.atan2(ey - py, ex - px)
    for da in (2.55, -2.55):
        line([(ex, ey), (ex + math.cos(ang + da) * 13 * k, ey + math.sin(ang + da) * 13 * k)])
    over = over.resize((w, h), Image.LANCZOS)

    shadow = over.filter(ImageFilter.GaussianBlur(6 * scale))
    shadow = Image.merge("RGBA", (*Image.new("RGB", img.size, (0, 0, 0)).split(), shadow.split()[3].point(lambda a: a * 0.35)))
    img = img.convert("RGBA")
    img.alpha_composite(shadow)
    img.alpha_composite(over)
    return img.convert("RGB")

with tempfile.TemporaryDirectory() as tmp:
    a, b = os.path.join(tmp, "bg.png"), os.path.join(tmp, "bg@2x.png")
    draw(1).save(a, dpi=(72, 72))
    draw(2).save(b, dpi=(144, 144))
    out = os.path.join(ROOT, "Packaging/DMGBackground.tiff")
    subprocess.run(["tiffutil", "-cathidpicheck", a, b, "-out", out], check=True)
    draw(2).save(os.path.join(tmp, "preview.png"))
    print("✓", os.path.relpath(out, ROOT))
