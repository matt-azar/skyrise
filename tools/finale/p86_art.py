#!/usr/bin/env python3
"""Puts together the leaves and flowers of the garden of 86, from scans of real ones.

  tools/finale/p86_art.py

art/textures/p86_leaves/leaves.png: four sprays, each of 512 dots: broad leaves, small leaves,
pine needles and blossom. art/textures/p86_leaves/flowers.png: eight flowers of 256 dots, seen from
above, and their leaves. The scans are from Poly Haven, CC0.
"""
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path.home() / ".cache/skyrise-tools/polyhaven"


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def scan(asset, color, alpha):
    CACHE.mkdir(parents=True, exist_ok=True)
    result = []
    for kind in (color, alpha):
        path = CACHE / f"{asset}_{kind}.png"
        if not path.exists():
            path.write_bytes(get(json.loads(get(f"https://api.polyhaven.com/files/{asset}"))[kind]["1k"]["png"]["url"]))
        result.append(Image.open(path).resize((1024, 1024)))
    whole = result[0].convert("RGB")
    whole.putalpha(result[1].convert("L"))
    return whole


def cut(sheet, box, turn=0):
    """One leaf, by its place on the 400-dot picture of the sheet."""
    return sheet.crop([int(v * 2.56) for v in box]).rotate(turn, expand=True, resample=Image.BICUBIC)


def lay(on, leaf, at, size, turn, light=1.0, root=(0.5, 0.98)):
    """Lays a leaf with its root at a place."""
    k = size / leaf.height
    small = leaf.resize((max(2, int(leaf.width * k)), max(2, int(size))), Image.LANCZOS)
    pad = Image.new("RGBA", (int(size * 2.6), int(size * 2.6)))
    pad.paste(small, (int(pad.width / 2 - small.width * root[0]), int(pad.height / 2 - small.height * root[1])))
    pad = pad.rotate(turn, resample=Image.BICUBIC)
    r, g, b, a = pad.split()
    pad = Image.merge("RGBA", [c.point(lambda v: min(255, int(v * light))) for c in (r, g, b)] + [a])
    x, y = int(at[0] - pad.width / 2), int(at[1] - pad.height / 2)
    whole = Image.new("RGBA", on.size)
    whole.paste(pad, (x, y))
    on.alpha_composite(whole)


def green(leaf, hue=(1.0, 1.0, 1.0), lift=1.0):
    a = np.asarray(leaf).astype(float)
    a[..., :3] = np.clip(a[..., :3] * np.array(hue) * lift, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def spray(leaves, seed, twigs, per, size, reach, hues):
    """A bough's end seen from the side: twigs from the middle, leaves along each, those behind darker."""
    dice = np.random.default_rng(seed)
    page = Image.new("RGBA", (512, 512))
    draw = ImageDraw.Draw(page)
    ways = []
    for i in range(twigs):
        a = 2 * np.pi * (i + dice.uniform(-0.3, 0.3)) / twigs
        long = reach * dice.uniform(0.6, 1.0)
        end = np.array([256 + np.cos(a) * long, 256 + np.sin(a) * long])
        ways.append((a, long, end))
        draw.line([256, 256, *end], fill=(74, 58, 38, 255), width=5)
    order = [(k, i) for k in range(per) for i in range(twigs)]
    for n, (k, i) in enumerate(order):
        a, long, end = ways[i]
        t = (k + dice.uniform(0.2, 1.0)) / per
        at = np.array([256.0, 256.0]) * (1 - t) + end * t
        lean = a + dice.choice([-1, 1]) * dice.uniform(0.25, 1.1)
        light = (0.55 + 0.6 * n / len(order)) * dice.uniform(0.88, 1.12)
        lay(page, green(leaves[dice.integers(len(leaves))], hues[dice.integers(len(hues))]), at, size * dice.uniform(0.75, 1.15), -np.degrees(lean) - 90, light)
    return page


def needles(seed, tufts, per):
    """Tufts of long needles, each bright toward its tip."""
    dice = np.random.default_rng(seed)
    big = Image.new("RGBA", (1024, 1024))
    draw = ImageDraw.Draw(big)
    for n in range(tufts):
        a, r = dice.uniform(0, 2 * np.pi), 330 * np.sqrt(dice.uniform(0, 1))
        middle = np.array([512 + np.cos(a) * r, 560 + np.sin(a) * r * 0.8])
        draw.line([512, 700, *middle], fill=(66, 50, 34, 255), width=9)
    for n in range(tufts):
        a, r = dice.uniform(0, 2 * np.pi), 330 * np.sqrt(dice.uniform(0, 1))
        middle = np.array([512 + np.cos(a) * r, 560 + np.sin(a) * r * 0.8])
        light = 0.5 + 0.6 * n / tufts
        for k in range(per):
            way = np.radians(-90) + dice.normal(0, 0.95) + (a + np.pi / 2) * 0.0
            long = dice.uniform(90, 165)
            bow = dice.normal(0, 0.12)
            p = [middle + long * t * np.array([np.cos(way + bow * t), np.sin(way + bow * t)]) for t in (0, 0.5, 1)]
            tone = np.array([72, 104, 44]) * light * dice.uniform(0.75, 1.25)
            draw.line([*p[0], *p[1]], fill=(*[int(v) for v in np.clip(tone * 0.8, 0, 255)], 255), width=5)
            draw.line([*p[1], *p[2]], fill=(*[int(v) for v in np.clip(tone * 1.25, 0, 255)], 255), width=4)
    return big.resize((512, 512), Image.LANCZOS)


def petals(count, shape, color, deep, heart, layers=1, size=256, seed=0, notch=0.0):
    """A flower painted petal by petal, from above."""
    s = size * 3
    y, x = np.mgrid[0:s, 0:s]
    x, y = (x - s / 2) / (s / 2), (y - s / 2) / (s / 2)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    page = np.zeros((s, s, 4))
    dice = np.random.default_rng(seed)
    for layer in range(layers):
        far = 0.95 * (1 - 0.2 * layer)
        order = np.argsort(np.arange(count) % 2)
        for i in order:
            middle = 2 * np.pi * (i + 0.5 * layer) / count + dice.normal(0, 0.05)
            off = (a - middle + np.pi) % (2 * np.pi) - np.pi
            t = r / (far * dice.uniform(0.92, 1.0))
            wide = shape * np.sin(np.pi * np.clip(t, 0, 1) ** 0.75) ** 0.65 * (1 - 0.0 * t)
            across = off * np.maximum(r, 0.02) / np.maximum(wide * 0.5, 1e-3)
            inside = (np.abs(across) < 1) & (t < 1 - notch * np.exp(-(across / 0.3) ** 2)) & (np.abs(off) < np.pi / 2)
            vein = 0.92 + 0.08 * np.cos(across * 16)
            tone = np.array(deep) * (1 - np.clip(t, 0, 1)[..., None]) + np.array(color) * np.clip(t, 0, 1)[..., None]
            tone = tone * (vein * (1.0 - 0.35 * np.abs(across) ** 3) * (0.85 + 0.15 * layer) * dice.uniform(0.92, 1.05))[..., None]
            page[inside, :3], page[inside, 3] = tone[inside], 255
    if heart:
        core = r < heart[0] * (1 + 0.08 * np.sin(a * 13))
        grain = 0.75 + 0.35 * dice.random((s, s))
        page[core, :3], page[core, 3] = (np.array(heart[1]) * grain[..., None])[core], 255
    return Image.fromarray(np.clip(page, 0, 255).astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)


def bleed(page):
    """Colors run out past the edges, or a pale rim shows where the picture is cut."""
    a = np.asarray(page).copy()
    solid = a[..., 3] > 128
    near = distance_transform_edt(~solid, return_distances=False, return_indices=True)
    a[..., :3] = a[near[0], near[1], :3]
    return Image.fromarray(a, "RGBA")


if __name__ == "__main__":
    folder = ROOT / "art/textures/p86_leaves"
    folder.mkdir(parents=True, exist_ok=True)
    island = scan("island_tree_01", "leaves_diff", "leaves_alpha")
    lucida = scan("searsia_lucida", "Diffuse", "Alpha")
    broad = [cut(island, box) for box in ((12, 5, 64, 160), (66, 5, 134, 160), (140, 5, 192, 148), (276, 5, 330, 166))]
    small = [cut(lucida, box, turn) for box, turn in (((20, 30, 75, 83), 48), ((12, 84, 64, 153), 28), ((72, 92, 130, 158), 38), ((195, 10, 238, 80), -22), ((143, 90, 200, 152), -42))]
    page = Image.new("RGBA", (1024, 1024))
    page.paste(spray(broad, 1, 7, 7, 112, 185, [(0.85, 1.12, 0.75), (0.95, 1.1, 0.7), (0.75, 1.05, 0.72)]), (0, 0))
    page.paste(spray(small, 2, 9, 7, 86, 200, [(0.8, 1.05, 0.62), (0.95, 1.12, 0.6), (0.7, 0.95, 0.6)]), (512, 0))
    page.paste(needles(3, 34, 30), (0, 512))
    rosy = [petals(5, 0.62, c, d, (0.13, (235, 200, 90)), seed=i, size=128) for i, (c, d) in enumerate([((226, 120, 196), (150, 40, 140)), ((196, 96, 214), (110, 30, 150)), ((244, 170, 214), (190, 70, 160)), ((214, 84, 170), (120, 20, 110))])]
    dice = np.random.default_rng(4)
    bloom = Image.new("RGBA", (512, 512))
    draw = ImageDraw.Draw(bloom)
    for i in range(6):
        a = i * 1.05 + 0.3
        draw.line([256, 256, 256 + np.cos(a) * 190, 256 + np.sin(a) * 190], fill=(70, 52, 48, 255), width=6)
    for i in range(95):
        a, r = dice.uniform(0, 2 * np.pi), 215 * np.sqrt(dice.uniform())
        lay(bloom, rosy[dice.integers(4)], (256 + np.cos(a) * r, 256 + np.sin(a) * r), dice.uniform(48, 78), dice.uniform(0, 360), 0.62 + 0.5 * i / 95, (0.5, 0.5))
    page.paste(bloom, (512, 512))
    bleed(page).save(folder / "leaves.png")
    gazania, dandelion, celandine = scan("flower_gazania", "Diffuse", "Alpha"), scan("dandelion_01", "Diffuse", "Alpha"), scan("celandine_01", "Diffuse", "Alpha")
    kinds = [petals(4, 1.25, (236, 44, 26), (150, 10, 12), (0.17, (30, 22, 30)), layers=2, seed=1), petals(5, 0.62, (92, 78, 214), (190, 180, 250), (0.10, (250, 210, 80)), seed=2, notch=0.12),
             petals(13, 0.26, (252, 250, 246), (244, 238, 226), (0.24, (242, 188, 40)), seed=3), petals(6, 0.46, (255, 252, 248), (214, 226, 170), (0.10, (236, 170, 40)), seed=4),
             petals(5, 0.66, (242, 116, 176), (252, 214, 226), (0.09, (246, 214, 110)), seed=5, notch=0.1), cut(dandelion, (232, 5, 312, 100)), cut(celandine, (110, 292, 168, 350)), cut(gazania, (8, 262, 138, 392))]
    sheet = Image.new("RGBA", (1024, 512))
    for i, k in enumerate(kinds):
        k = k.resize((248, 248), Image.LANCZOS)
        y, x = np.mgrid[0:248, 0:248] - 124.0
        k.putalpha(Image.fromarray(np.where(np.hypot(x, y) < 123, np.asarray(k)[..., 3], 0).astype(np.uint8))) # Its neighbors on the scan stay out.
        sheet.paste(k, (i % 4 * 256 + 4, i // 4 * 256 + 4))
    bleed(sheet).save(folder / "flowers.png")
