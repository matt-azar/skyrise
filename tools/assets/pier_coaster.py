#!/usr/bin/env python3
"""Draws what The Nor'easter needs: peeling timber, laminated track, its chain, the train's face and the height chart.

  tools/assets/pier_coaster.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ART = Path(__file__).resolve().parents[2] / "art"
OUT = ART / "textures"
rng = np.random.default_rng(1961)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def noise(size, across, down):
    """Soft noise that repeats, `size` = (high, wide)."""
    small = np.tile((rng.random((down, across)) * 255).astype(np.uint8), (3, 3))
    big = np.asarray(Image.fromarray(small).resize((size[1] * 3, size[0] * 3), Image.BICUBIC), np.float32) / 255
    return big[size[0]:2 * size[0], size[1]:2 * size[1]]


def save(folder, color, height=None, depth=3.0):
    where = OUT / folder
    where.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(where / "color.jpg", quality=86)
    if height is not None:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
        n = np.stack([-dx, dy, np.ones_like(dx)], -1)
        n = n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5
        Image.fromarray((n * 255).astype(np.uint8)).save(where / "normal.jpg", quality=88)


def material(name, folder, scale, tint, rough, triplanar=True, cull=True):
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', "",
             f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/color.jpg" id="1"]',
             f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/normal.jpg" id="2"]', "", "[resource]",
             f'resource_name = "{name}"', "albedo_color = Color(%s, %s, %s, 1)" % tint, 'albedo_texture = ExtResource("1")', f"roughness = {rough}",
             "normal_enabled = true", 'normal_texture = ExtResource("2")']
    if triplanar:
        lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0", "uv1_world_triplanar = true"]
    (ART / "materials" / f"{name}.tres").write_text("\n".join(lines) + "\n")


def timber():
    """White lead paint coming off old fir, grain running up the picture. 1.25 m across."""
    s = (1024, 1024)
    grain = noise(s, 260, 7) * 0.6 + noise(s, 420, 20) * 0.4
    flakes = noise(s, 40, 7) * 0.42 + noise(s, 90, 26) * 0.33 + noise(s, 230, 70) * 0.25
    bare = np.clip((flakes - 0.56) * 22, 0, 1)
    lip = np.clip((flakes - 0.525) * 22, 0, 1) - bare
    crack = np.clip((noise(s, 300, 5) - 0.86) * 12, 0, 1)
    dirt = np.clip(noise(s, 9, 5) * 0.6 + noise(s, 60, 3) * 0.4 - 0.45, 0, 1) * 1.5
    paint = np.repeat((0.9 + 0.1 * grain + 0.05 * lip)[..., None], 3, -1) * (1 - dirt[..., None] * (1 - rgb("8a7455")))
    wood = rgb("8d8172") * (0.62 + 0.6 * grain[..., None])
    color = (paint * (1 - bare[..., None]) + wood * bare[..., None]) * (1 - 0.6 * crack[..., None])
    height = -0.35 * bare + 0.25 * lip + 0.1 * grain - 0.4 * crack
    save("pier_coaster_paint", color, height, 2.5)
    save("pier_coaster_paint_flat", np.rot90(color).copy(), np.rot90(height).copy(), 2.5)
    cream = (0.92, 0.87, 0.74)
    material("pier_coaster_paint", "pier_coaster_paint", 0.8, cream, 0.75)
    material("pier_coaster_paint_flat", "pier_coaster_paint_flat", 0.8, cream, 0.75)


def track():
    """The side of the laminated track: five planks deep, 2 m long. Grain runs across."""
    s = (320, 1280)
    grain = noise(s, 8, 150) * 0.6 + noise(s, 26, 220) * 0.4
    layer = np.arange(s[0])[:, None] * 5 // s[0]
    own = rng.random(5)[layer] * np.ones(s, np.float32)
    at = (np.arange(s[0])[:, None] * 5 / s[0]) % 1
    gap = np.exp(-(np.minimum(at, 1 - at) / 0.05) ** 2) * np.ones(s, np.float32)
    joint = np.zeros(s, np.float32)
    for i in range(5): # Where two planks meet, and the nails beside it.
        x = int(rng.integers(40, s[1] - 40))
        joint[i * 64:(i + 1) * 64, x:x + 5] = 1
        for nail in (x - 22, x + 26):
            joint[i * 64 + 22:i * 64 + 30, nail:nail + 8] = 0.8
    tones = np.stack([rgb("83725c"), rgb("94836c"), rgb("77685a"), rgb("a08a64"), rgb("80735f")])[layer[:, 0]][:, None, :]
    dark = np.clip(noise(s, 14, 6) - 0.5, 0, 1)[..., None]
    color = tones * (0.6 + 0.62 * grain[..., None]) * (1 - 0.75 * gap[..., None]) * (1 - 0.7 * joint[..., None]) * (1 - 0.6 * dark)
    save("pier_coaster_track", color * (0.92 + 0.16 * own[..., None]), 0.2 * grain - gap - joint * 0.6, 2.0)
    material("pier_coaster_track", "pier_coaster_track", 1, (1, 1, 1), 0.85, triplanar=False)


def chain():
    """Two links of lift chain lying in a greasy trough, 0.32 m long and 0.14 wide."""
    picture = Image.new("RGB", (256, 112), "#191512")
    d = ImageDraw.Draw(picture)
    for x in (-128, 0, 128):
        d.rounded_rectangle([x + 10, 26, x + 130, 86], 28, fill="#6b5e50", outline="#2c2620", width=4)
        d.rounded_rectangle([x + 34, 42, x + 106, 70], 14, fill="#1d1814")
        d.ellipse([x + 116, 40, x + 150, 72], fill="#8b7d6b", outline="#2c2620", width=3)
    (OUT / "pier_coaster_chain").mkdir(exist_ok=True)
    picture.filter(ImageFilter.GaussianBlur(0.8)).save(OUT / "pier_coaster_chain/color.jpg", quality=88)


def worn(picture, amount=0.5, wood="6b5c4c"):
    """Scratches and flakes a painted picture."""
    a = np.asarray(picture.convert("RGB"), np.float32) / 255
    s = a.shape[:2]
    chips = noise(s, 24, 14) * 0.45 + noise(s, 70, 50) * 0.35 + noise(s, 220, 160) * 0.2
    bare = np.clip((chips - 0.72 + amount * 0.18) * 20, 0, 1)[..., None]
    dirt = np.clip(noise(s, 6, 4) - 0.35, 0, 1)[..., None] * 0.7
    return Image.fromarray((np.clip((a * (1 - bare) + rgb(wood) * bare) * (1 - dirt * (1 - rgb("8a7455"))), 0, 1) * 255).astype(np.uint8))


def face():
    """The old northeast wind, blowing, for the front of the first car: 1.04 by 0.42 m."""
    w, h, k = 1248, 504, 2
    p = Image.new("RGB", (w * k, h * k), "#2f5a5c")
    d = ImageDraw.Draw(p)
    e = lambda x, y, rx, ry, **a: d.ellipse([(x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k], **a)
    def curl(x, y, r, way, width, color):
        pts = []
        for i in range(60):
            t = i / 59
            a = way * t * 7.2 + (0 if way > 0 else np.pi)
            q = r * (1 - 0.82 * t)
            pts.append(((x + q * np.cos(a)) * k, (y + q * np.sin(a)) * k))
        d.line(pts, fill=color, width=width * k, joint="curve")
    for i in range(7): # Wind streaming away on both sides
        y = 60 + i * 64
        for side in (-1, 1):
            x0 = 624 + side * 250
            pts = [((x0 + side * t * 370) * k, (y + 22 * np.sin(t * 6 + i)) * k) for t in np.linspace(0, 1, 40)]
            d.line(pts, fill="#7fa7a0" if i % 2 else "#4c7f7d", width=(12 if i % 2 else 20) * k, joint="curve")
    for side in (-1, 1): # Hair of cloud
        for x, y, r in ((250, 90, 95), (300, 220, 110), (240, 360, 90), (170, 200, 70), (150, 330, 60), (140, 80, 60), (60, 60, 70)):
            e(624 + side * x, y, r, r * 0.86, fill="#d9d2bd")
        for x, y, r in ((285, 120, 58), (330, 255, 62), (265, 385, 50)):
            curl(624 + side * x, y, r, side, 11, "#8aa39d")
    e(624, 262, 262, 236, fill="#c9b79a")
    e(624, 40, 200, 92, fill="#d9d2bd")
    for x in (520, 624, 730):
        curl(x, 62, 40, 1, 10, "#8aa39d")
    for side in (-1, 1):
        e(624 + side * 170, 330, 112, 100, fill="#c4735a") # Cheeks full of wind
        e(624 + side * 178, 318, 80, 70, fill="#cf8a6c")
        e(624 + side * 196, 290, 24, 18, fill="#e2b79a")
        e(624 + side * 92, 196, 52, 34, fill="#efe6cf")
        e(624 + side * 84, 204, 21, 23, fill="#25383c")
        e(624 + side * 78, 196, 7, 7, fill="#efe6cf")
        d.line([((624 + side * 30) * k, 168 * k), ((624 + side * 90) * k, 132 * k), ((624 + side * 165) * k, 152 * k)], fill="#eee7d4", width=30 * k, joint="curve")
        d.arc([(624 + side * 92 - 54) * k, 158 * k, (624 + side * 92 + 54) * k, 232 * k], 190, 350, fill="#5d4636", width=9 * k)
    d.polygon([(596 * k, 200 * k), (652 * k, 200 * k), (676 * k, 292 * k), (572 * k, 292 * k)], fill="#bb9f80")
    e(624, 290, 56, 34, fill="#c98f74")
    e(624, 392, 62, 52, fill="#6e2f28") # The blowing mouth
    e(624, 394, 38, 32, fill="#23100e")
    d.rectangle([0, 0, w * k - 1, h * k - 1], outline="#b08f4e", width=16 * k)
    p = worn(p.resize((w, h), Image.LANCZOS), 0.5)
    p.save(OUT / "pier_coaster_face/color.jpg", quality=88) if (OUT / "pier_coaster_face").mkdir(exist_ok=True) is None else None


def chart():
    """The height chart: a sailor holding out an arm at 42 inches, and Ivy's name at 44. 0.6 by 1.8 m, foot at the bottom."""
    w, h = 600, 1800
    inch = 1800 / (1.8 / 0.0254)
    p = Image.new("RGB", (w, h), "#d3c4a2")
    d = ImageDraw.Draw(p)
    font = lambda name, size: ImageFont.truetype(str(ART / f"fonts/{name}.ttf"), size)
    d.rectangle([0, 0, w, 330], fill="#8f4336")
    for y, text, size in ((30, "YOU MUST BE", 72), (118, "THIS TALL", 100)):
        d.text((w / 2, y), text, font=font("sign", size), fill="#ead9b0", anchor="ma")
    for i in range(1, 58): # A ruler up the left side
        y = h - i * inch
        if y < 340:
            break
        long = 70 if i % 12 == 0 else 44 if i % 6 == 0 else 24
        d.line([0, y, long, y], fill="#40352b", width=4 if i % 6 == 0 else 2)
        if i % 6 == 0:
            d.text((long + 8, y), str(i), font=font("sign", 30), fill="#40352b", anchor="lm")
    line = h - 42 * inch
    # The sailor, flat as a stencil
    navy, skin = "#33506a", "#c99b78"
    d.rectangle([392, 1180, 446, 1690], fill=navy); d.rectangle([468, 1180, 522, 1690], fill=navy)
    d.polygon([(380, 1690), (450, 1690), (450, 1740), (352, 1740)], fill="#2a2420"); d.polygon([(466, 1690), (536, 1690), (536, 1740), (440, 1740)], fill="#2a2420")
    d.polygon([(384, 840), (530, 840), (524, 1200), (390, 1200)], fill="#e6dcc4")
    d.polygon([(384, 840), (530, 840), (500, 940), (457, 990), (414, 940)], fill=navy)
    d.rectangle([190, line - 34, 420, line + 6], fill="#e6dcc4"); d.ellipse([136, line - 40, 206, line + 12], fill=skin)
    d.polygon([(400, 850), (440, 850), (440, line + 6), (392, line + 6)], fill="#e6dcc4")
    d.rectangle([512, 860, 548, 1130], fill="#e6dcc4"); d.ellipse([508, 1110, 552, 1160], fill=skin)
    d.rectangle([436, 790, 478, 850], fill=skin); d.ellipse([398, 650, 516, 810], fill=skin)
    d.ellipse([386, 610, 528, 700], fill="#e6dcc4"); d.rectangle([396, 662, 518, 700], fill=navy)
    for x in (434, 480):
        d.ellipse([x - 6, 722, x + 6, 736], fill="#2a2420")
    d.arc([424, 730, 490, 786], 25, 155, fill="#7a2f28", width=5)
    d.line([100, line + 10, 600, line + 10], fill="#8f4336", width=8)
    d.text((250, line + 20), "42 INCHES", font=font("sign", 44), fill="#8f4336")
    p = worn(p, 0.35)
    d = ImageDraw.Draw(p)
    d.text((w / 2, 246), "TO RIDE THE NOR'EASTER", font=font("sign", 42), fill="#e2cfa4", anchor="ma")
    ivy = h - 44 * inch
    pencil = Image.new("RGBA", p.size, (0, 0, 0, 0))
    q = ImageDraw.Draw(pencil)
    # 38 summers will not fit on one line, so they crowd up around it.
    for i, year in enumerate(range(1924, 1962)):
        x = 92 + (i * 97) % 440 + rng.integers(-10, 10)
        y = ivy - 10 - (i // 5) * 25 + rng.integers(-4, 4)
        shade = int(rng.integers(120, 215))
        q.text((x, y), f"Ivy '{year % 100}", font=font("hand", 27), fill=(58, 54, 60, shade), anchor="ls")
    for i in range(9):
        y = ivy + rng.integers(-3, 4)
        q.line([72 + i * 4, y, 300 + rng.integers(0, 250), y + rng.integers(-2, 3)], fill=(58, 54, 60, 150), width=2)
    for text, inches, x in (("Leo", 46.5, 80), ("Walt 1931", 38, 88), ("Ruth", 49.3, 420), ("Bobby '52", 33.5, 90), ("Sam, almost", 41.2, 330)):
        y = h - inches * inch
        q.line([x - 14, y, x + 60, y], fill=(70, 60, 58, 170), width=3)
        q.text((x + 4, y - 4), text, font=font("hand", 34), fill=(70, 60, 58, 170), anchor="ls")
    p.paste(pencil, (0, 0), pencil)
    (OUT / "pier_coaster_chart").mkdir(exist_ok=True)
    p.save(OUT / "pier_coaster_chart/color.jpg", quality=90)


timber(), track(), chain(), face(), chart()
