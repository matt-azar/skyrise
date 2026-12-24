#!/usr/bin/env python3
"""Draws the Topsy-Turvy House's wallpapers, painted sea, rug and pictures.

  tools/assets/pier_fun_house.py && tools/assets/compress.py art/textures/pier_fun_house_paper ... after an import
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2] / "art"
PICTURES = ROOT / "fun_house"
rng = np.random.default_rng(1924)


def noise(w, h, across, down):
    """Soft noise that repeats."""
    small = np.tile((rng.random((down, across)) * 255).astype(np.uint8), (3, 3))
    big = np.asarray(Image.fromarray(small).resize((w * 3, h * 3), Image.BICUBIC), np.float32) / 255
    return big[h:2 * h, w:2 * w]


def aged(image, stain=0.35, tone=(0.62, 0.5, 0.34), scratch=0.12):
    """Yellows a picture, darkens it in patches and lets the paper show through."""
    a = np.asarray(image.convert("RGB"), np.float32) / 255
    h, w = a.shape[:2]
    patch = 0.6 * noise(w, h, 4, 4) + 0.4 * noise(w, h, 13, 13)
    a *= 1 - (np.clip(patch - 0.45, 0, 1) * 2 * stain)[..., None] * (1 - np.array(tone))
    fine = noise(w, h, 150, 150) * 0.6 + noise(w, h, 40, 40) * 0.4
    worn = np.clip((fine - 0.72) * 9, 0, 1)[..., None] * scratch * 4
    a = a * (1 - worn) + np.array((0.72, 0.66, 0.53)) * worn
    a *= (0.92 + 0.16 * rng.random((h, w)))[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def store(image, name, folder=PICTURES):
    folder.mkdir(parents=True, exist_ok=True)
    image.save(folder / f"{name}.jpg", quality=87)


def paper(name, ground, stripe, ink, flip):
    """Striped wallpaper 1 m across. `flip` hangs its flowers upside down."""
    big = Image.new("RGB", (2048, 2048), ground)
    d = ImageDraw.Draw(big)
    for i in range(8):
        x = i * 256
        if i % 2 == 0:
            d.rectangle([x, 0, x + 255, 2048], fill=stripe)
        for e in (x, x + 14):
            d.rectangle([e, 0, e + 5, 2048], fill=ink)
        for j in range(8):
            y = j * 256 + (128 if i % 2 else 0)
            for k in (-2048, 0, 2048):
                flower(d, x + 134, y + k, ink, ground if i % 2 == 0 else stripe, flip)
    store(aged(big.resize((1024, 1024), Image.LANCZOS), 0.55), "color", ROOT / "textures" / name)


def flower(d, x, y, ink, heart, flip):
    s = -1 if flip else 1
    p = lambda a, b: (x + a, y + b * s)
    d.line([p(0, -10), p(0, 74)], fill=ink, width=6)
    for side in (-1, 1):
        d.polygon([p(0, 60), p(side * 40, 22), p(side * 34, 52), p(0, 74)], fill=ink)
        d.polygon([p(0, 0), p(side * 48, -30), p(side * 30, -58), p(side * 12, -30)], fill=ink)
    d.polygon([p(0, 6), p(-19, -40), p(0, -82), p(19, -40)], fill=ink)
    d.ellipse([x - 8, y - 34 * s - 8, x + 8, y - 34 * s + 8], fill=heart)


paper("pier_fun_house_paper", "#8f5a4e", "#9f6a5a", "#5f3230", True)
paper("pier_fun_house_lean_paper", "#a8a07c", "#8fa08c", "#4f6a60", False)

for name, texture, rough in (("pier_fun_house_paper", "pier_fun_house_paper", 0.85),):
    (ROOT / "materials" / f"{name}.tres").write_text(f'''[gd_resource type="StandardMaterial3D" format=3]

[ext_resource type="Texture2D" path="res://art/textures/{texture}/color.jpg" id="1"]

[resource]
resource_name = "{name}"
albedo_texture = ExtResource("1")
roughness = {rough}
uv1_scale = Vector3(1, 1, 1)
uv1_triplanar = true
uv1_triplanar_sharpness = 8.0
uv1_world_triplanar = true
''')
# The tilted room's surfaces lean with it, or their lines would give away which way is up.
for name, texture, scale, tint in (("pier_fun_house_lean_paper", "pier_fun_house_lean_paper", 1.0, "1, 1, 1"),
                                   ("pier_fun_house_lean_boards", "pier_boards", 0.5, "0.86, 0.74, 0.62"),
                                   ("pier_fun_house_lean_panel", "pier_beadboard", 0.5, "0.4, 0.52, 0.48"),
                                   ("pier_fun_house_lean_plaster", "pier_beadboard", 0.5, "0.86, 0.79, 0.66")):
    (ROOT / "materials" / f"{name}.tres").write_text(f'''[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://game/props/pier/fun_house_lean.gdshader" id="1"]
[ext_resource type="Texture2D" path="res://art/textures/{texture}/color.jpg" id="2"]

[resource]
resource_name = "{name}"
shader = ExtResource("1")
shader_parameter/picture = ExtResource("2")
shader_parameter/size = {scale}
shader_parameter/tint = Color({tint}, 1)
''')


def sea():
    """The backcloth behind the swaying bridge: a painted evening sea with a leaning ship."""
    w, h = 1536, 768
    d = ImageDraw.Draw(im := Image.new("RGB", (w, h)))
    for y in range(h):
        t = y / h
        a, b = ((58, 74, 104), (214, 168, 124)) if t < 0.52 else ((66, 104, 108), (30, 52, 66))
        f = (t / 0.52) ** 1.6 if t < 0.52 else (t - 0.52) / 0.48
        d.line([0, y, w, y], fill=tuple(int(p + (q - p) * f) for p, q in zip(a, b)))
    d.ellipse([1080, 300, 1230, 450], fill="#e6b783")
    d.rectangle([0, 400, w, h], fill=None)
    for y in range(400, h, 1):
        f = (y - 400) / (h - 400)
        d.line([0, y, w, y], fill=tuple(int(p + (q - p) * f) for p, q in zip((92, 128, 126), (28, 50, 64))))
    for cx, cy, s in ((240, 120, 1.0), (700, 200, 0.8), (1320, 90, 1.2), (980, 130, 0.6)): # Clouds with a hard painted edge
        for k in range(6):
            r = (34 + 22 * math.sin(k * 1.9 + cx)) * s
            x = cx + (k - 2.5) * 46 * s
            d.ellipse([x - r * 1.5, cy - r, x + r * 1.5, cy + r], fill="#c79f86" if k % 2 else "#d6b397")
    for row in range(12): # Brush strokes for waves
        y = 418 + row * row * 2.6
        for k in range(int(26 - row)):
            x = (k * w / (26 - row) + row * 37) % w
            n = 18 + row * 7
            d.arc([x, y, x + n * 2, y + n * 0.7], 200, 340, fill="#a9c0b4" if (k + row) % 3 else "#d9d3b8", width=2 + row // 3)
    ship = Image.new("RGBA", (420, 420))
    s = ImageDraw.Draw(ship)
    s.polygon([(60, 270), (370, 270), (330, 330), (110, 330)], fill="#3a2a2c")
    s.rectangle([60, 262, 372, 274], fill="#a8503f")
    for x, y in ((130, 60), (215, 36), (300, 76)):
        s.line([x, y, x, 270], fill="#2c2222", width=6)
        for k in range(2):
            s.polygon([(x - 34, y + 20 + k * 84), (x + 32, y + 20 + k * 84), (x + 42, y + 92 + k * 84), (x - 42, y + 92 + k * 84)], fill="#cfc0a0")
            s.line([(x - 42, y + 92 + k * 84), (x + 42, y + 92 + k * 84)], fill="#8a7a62", width=3)
    im.paste(r := ship.rotate(-9, Image.BICUBIC), (300, 118), r)
    for x in range(0, w, 256): # Seams of the cloth
        d.line([x, 0, x + 3, h], fill="#4a4a50", width=1)
    store(aged(im, 0.45, scratch=0.18), "sea")


def rug():
    w, h = 1024, 683
    d = ImageDraw.Draw(im := Image.new("RGB", (w, h), "#5b2a2a"))
    for inset, color in ((16, "#b08d57"), (24, "#2c3a48"), (78, "#b08d57"), (86, "#6b3230")):
        d.rectangle([inset, inset, w - inset, h - inset], fill=color)
    for x in range(52, w - 30, 38):
        for y in (51, h - 51):
            d.polygon([(x - 14, y), (x, y - 18), (x + 14, y), (x, y + 18)], fill="#c09a68")
    for y in range(90, h - 60, 38):
        for x in (51, w - 51):
            d.polygon([(x - 14, y), (x, y - 18), (x + 14, y), (x, y + 18)], fill="#c09a68")
    for ring, color in ((190, "#2c3a48"), (172, "#b08d57"), (160, "#7a3a34"), (96, "#c09a68"), (84, "#2c3a48"), (40, "#b08d57")):
        points = [(w / 2 + ring * 1.7 * (1 + 0.09 * math.cos(12 * a)) * math.cos(a), h / 2 + ring * (1 + 0.09 * math.cos(12 * a)) * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 240)]
        d.polygon(points, fill=color)
    for sx in (0, 1):
        for sy in (0, 1):
            x, y = (150, 150)
            x, y = (w - x if sx else x), (h - y if sy else y)
            d.ellipse([x - 34, y - 34, x + 34, y + 34], fill="#c09a68")
            d.ellipse([x - 20, y - 20, x + 20, y + 20], fill="#2c3a48")
    store(aged(im, 0.4, scratch=0.25), "rug")


def silhouette(name, draw):
    """A cut-paper portrait in an oval, as pier artists sold them for a quarter."""
    big = Image.new("RGB", (1200, 1500), "#b9a27a")
    d = ImageDraw.Draw(big)
    d.ellipse([90, 90, 1110, 1410], fill="#8a734f")
    d.ellipse([104, 104, 1096, 1396], fill="#dccfae")
    draw(d, "#1c1816")
    store(aged(big.resize((512, 640), Image.LANCZOS), 0.35), name)


def sailor(d, k):
    d.polygon([(300, 1300), (330, 1120), (470, 1010), (500, 900), (700, 900), (720, 1010), (880, 1110), (920, 1290), (760, 1370), (480, 1375)], fill=k)
    d.ellipse([410, 470, 770, 960], fill=k)
    d.polygon([(420, 640), (350, 740), (372, 770), (410, 776), (398, 830), (420, 900), (500, 960), (560, 700)], fill=k) # Nose and chin, looking left
    d.polygon([(380, 860), (470, 1050), (660, 1010), (720, 760), (600, 800)], fill=k) # Beard
    d.polygon([(392, 560), (370, 430), (470, 360), (760, 380), (830, 470), (790, 570)], fill=k) # Cap
    d.polygon([(395, 545), (300, 585), (310, 602), (440, 590)], fill=k)
    d.line([(390, 838), (270, 850)], fill=k, width=18)
    d.polygon([(225, 790), (290, 790), (282, 872), (236, 872)], fill=k)


def cat(d, k):
    d.ellipse([380, 760, 860, 1380], fill=k)
    d.ellipse([400, 420, 790, 780], fill=k)
    d.polygon([(420, 540), (410, 330), (540, 450)], fill=k)
    d.polygon([(650, 450), (780, 330), (775, 550)], fill=k)
    d.arc([700, 940, 1010, 1330], 250, 100, fill=k, width=60)
    d.polygon([(470, 780), (596, 830), (720, 780), (690, 880), (596, 840), (500, 880)], fill="#a8503f")
    for s in (-1, 1):
        for a in (-30, 0, 30):
            d.line([(596 + s * 90, 650), (596 + s * 290, 640 + a)], fill=k, width=5)


def girl(d, k):
    d.ellipse([470, 480, 720, 780], fill=k)
    d.polygon([(480, 640), (440, 690), (456, 712), (476, 716), (500, 780), (600, 790)], fill=k)
    d.polygon([(620, 480), (760, 560), (800, 760), (740, 850), (680, 700)], fill=k) # Hair
    d.polygon([(680, 470), (790, 420), (780, 520), (700, 520)], fill="#a8503f") # Ribbon
    d.polygon([(560, 760), (650, 760), (680, 860), (820, 1370), (440, 1370), (540, 860)], fill=k)
    d.line([(570, 900), (430, 960), (380, 860)], fill=k, width=34)
    d.line([(382, 870), (360, 430)], fill=k, width=4)
    d.ellipse([260, 210, 460, 450], fill="#a8503f")


def window():
    """What the parlor's window looks out on: a painted lawn with a pier behind it."""
    w, h = 640, 768
    d = ImageDraw.Draw(im := Image.new("RGB", (w, h)))
    for y in range(h):
        t = y / h
        d.line([0, y, w, y], fill=tuple(int(p + (q - p) * t) for p, q in zip((118, 150, 168), (222, 200, 160))))
    d.rectangle([0, 470, w, h], fill="#5d8a86")
    d.rectangle([250, 440, w, 456], fill="#4a3c34")
    for x in range(262, w, 34):
        d.line([x, 456, x, 520], fill="#4a3c34", width=5)
    d.ellipse([420, 300, 560, 440], outline="#7a4038", width=6)
    for a in range(0, 180, 30):
        c, s = math.cos(math.radians(a)) * 70, math.sin(math.radians(a)) * 70
        d.line([490 - c, 370 - s, 490 + c, 370 + s], fill="#7a4038", width=3)
    d.polygon([(0, 540), (w, 510), (w, h), (0, h)], fill="#6f8450")
    d.polygon([(280, h), (360, 540), (380, 540), (470, h)], fill="#c9b48a")
    for x, y, r in ((90, 420, 110), (30, 500, 90), (170, 520, 70)):
        d.ellipse([x - r, y - r, x + r, y + r], fill="#43603f")
    for k in range(60):
        x, y = rng.integers(0, w), rng.integers(600, h)
        d.ellipse([x, y, x + 7, y + 7], fill=["#c9a05a", "#a8503f", "#e2d2aa"][k % 3])
    store(aged(im, 0.35, scratch=0.15), "window")


def clock():
    """A face whose numbers run the other way round."""
    im = Image.new("RGB", (1024, 1024), "#d9c9a0")
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(str(ROOT / "fonts/serif_bold.ttf"), 92)
    d.ellipse([12, 12, 1012, 1012], outline="#5a4630", width=10)
    d.ellipse([60, 60, 964, 964], outline="#5a4630", width=4)
    for i in range(60):
        a = i / 60 * 2 * math.pi
        r = 430 if i % 5 else 416
        d.line([512 + r * math.sin(a), 512 - r * math.cos(a), 512 + 450 * math.sin(a), 512 - 450 * math.cos(a)], fill="#2a211b", width=5 if i % 5 else 12)
    for i, name in enumerate(("XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        a = -i / 12 * 2 * math.pi
        t = Image.new("L", (300, 300))
        ImageDraw.Draw(t).text((150, 150), name, fill=255, font=font, anchor="mm")
        t = t.rotate(-math.degrees(a), Image.BICUBIC)
        im.paste("#2a211b", (int(512 + 350 * math.sin(a)) - 150, int(512 - 350 * math.cos(a)) - 150), t)
    d.text((512, 660), "O. MARCHBANKS", fill="#6a543a", font=ImageFont.truetype(str(ROOT / "fonts/serif.ttf"), 38), anchor="mm")
    store(aged(im.resize((512, 512), Image.LANCZOS), 0.4), "clock")


sea()
rug()
window()
clock()
silhouette("sailor", sailor)
silhouette("cat", cat)
silhouette("girl", girl)
