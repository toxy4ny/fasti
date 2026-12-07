#!/usr/bin/env python3
"""Иконка MenuBarCalendar: тёмный squircle, сетка дней 4x4, синяя ячейка «6»."""
import os
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 1024
ART = 824
OFF = (S - ART) // 2
RADIUS = 186

# --- squircle-маска ---
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle(
    [OFF, OFF, OFF + ART, OFF + ART], radius=RADIUS, fill=255)

# --- фон: вертикальный градиент графит ---
top = np.array([56, 56, 60], dtype=float)
bot = np.array([22, 22, 25], dtype=float)
t = np.linspace(0, 1, S)[:, None, None]
grad = (top[None, None, :] * (1 - t) + bot[None, None, :] * t).astype(np.uint8)
img = Image.fromarray(np.repeat(grad, S, axis=1), "RGB").convert("RGBA")

# свечение сверху
glow = Image.new("L", (S, S), 0)
ImageDraw.Draw(glow).rounded_rectangle(
    [OFF, OFF, OFF + ART, OFF + ART // 2], radius=RADIUS, fill=40)
glow = glow.filter(ImageFilter.GaussianBlur(60))
img = Image.composite(Image.new("RGBA", (S, S), (255, 255, 255, 255)), img,
                      glow.point(lambda v: v // 3))

# --- шапка календаря ---
header_h = 150
shade = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shade).rounded_rectangle(
    [OFF, OFF, OFF + ART, OFF + header_h], radius=RADIUS, fill=(255, 255, 255, 24))
img = Image.alpha_composite(img, shade)

dr = ImageDraw.Draw(img)  # один контекст на всё

# --- сетка 4x4 ---
cells, gap = 4, 30
cell = (ART - 290 - gap * (cells - 1)) // cells  # боковые поля ~145
grid_w = cells * cell + (cells - 1) * gap
gx = OFF + (ART - grid_w) // 2
gy = OFF + header_h + 70

accent = (10, 132, 255, 255)
plain = (255, 255, 255, 38)
accent_rc = (1, 2)

for r in range(cells):
    for c in range(cells):
        x0 = gx + c * (cell + gap)
        y0 = gy + r * (cell + gap)
        if (r, c) == accent_rc:
            dr.rounded_rectangle([x0, y0, x0 + cell, y0 + cell],
                                 radius=cell // 3, fill=accent)
        else:
            dr.rounded_rectangle([x0, y0, x0 + cell, y0 + cell],
                                 radius=cell // 4, fill=plain)

# --- цифра «6» в акцентной ячейке ---
font = None
for path in ["/System/Library/Fonts/SFNS.ttf",
             "/System/Library/Fonts/Helvetica.ttc",
             "/System/Library/Fonts/Supplemental/Arial Bold.ttf"]:
    if os.path.exists(path):
        font = ImageFont.truetype(path, int(cell * 0.62))
        break

ax = gx + accent_rc[1] * (cell + gap)
ay = gy + accent_rc[0] * (cell + gap)
if font:
    bbox = dr.textbbox((0, 0), "6", font=font)
    w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
    dr.text((ax + (cell - w) / 2 - bbox[0], ay + (cell - h) / 2 - bbox[1]),
            "6", font=font, fill=(255, 255, 255, 255))

img.putalpha(mask)

# --- экспорт ---
base = "/Users/test/Documents/kimi/tasks/2026-12-06/00-36-48-1702fe8b"
iconset = os.path.join(base, "AppIcon.iconset")
os.makedirs(iconset, exist_ok=True)
img.save(os.path.join(base, "icon_preview.png"))

sizes = {16: ["16x16"], 32: ["16x16@2x", "32x32"], 64: ["32x32@2x"],
         128: ["128x128"], 256: ["128x128@2x", "256x256"],
         512: ["256x256@2x", "512x512"], 1024: ["512x512@2x"]}
for px, names in sizes.items():
    im = img.resize((px, px), Image.LANCZOS)
    for n in names:
        im.save(os.path.join(iconset, f"icon_{n}.png"))

subprocess.run(["iconutil", "-c", "icns", iconset, "-o",
                os.path.join(base, "AppIcon.icns")], check=True)
print("OK")
