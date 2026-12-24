#!/usr/bin/env python3
"""Draws the Merrow House's wallpapers and hall runner: a damask of lilies and
moths, faded, stained and in five colors. Writes art/textures/haunted_paper_*/.

  tools/assets/haunted_papers.py

The motif is mirrored, and every blur wraps, so each sheet repeats without a seam.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from get import R, row

SIZE = 1024
dice = np.random.default_rng(1871)
PAPERS = {  # ground, figure
    "green": ((36, 52, 42), (74, 92, 66)),
    "plum": ((52, 30, 44), (96, 62, 78)),
    "ochre": ((104, 82, 48), (142, 116, 72)),
    "blue": ((44, 56, 70), (88, 102, 112)),
    "red": ((66, 20, 22), (108, 42, 36)),
}


def soft(array, radius):
    """A blur that wraps around the edges."""
    f = np.fft.fftfreq(SIZE)
    fall = np.exp(-2 * (np.pi * radius) ** 2 * (f[:, None] ** 2 + f[None] ** 2))
    return np.fft.ifft2(np.fft.fft2(array) * fall).real


def curve(points, steps=40):
    """A smooth line through control points (Bezier)."""
    points = np.array(points, float)
    out = []
    for t in np.linspace(0, 1, steps):
        p = points
        while len(p) > 1:
            p = p[:-1] * (1 - t) + p[1:] * t
        out.append(tuple(p[0]))
    return out


def motif():
    """One damask figure on a 512 x 512 half-drop tile, drawn at double size."""
    w = 1024
    half = Image.new("L", (w, w), 0)
    d = ImageDraw.Draw(half)

    def leaf(a, b, bulge, ink=255):
        ax, ay, bx, by = *a, *b
        nx, ny = (ay - by) * bulge, (bx - ax) * bulge
        mx, my = (ax + bx) / 2, (ay + by) / 2
        d.polygon(curve([a, (mx + nx, my + ny), b]) + curve([b, (mx - nx * 0.4, my - ny * 0.4), a]), fill=ink)

    c = w // 2
    # The lily: petals from a cup, drawn on the right and mirrored after.
    for tip, bulge in (((c, 120), 0.5), ((c + 130, 170), 0.42), ((c + 215, 290), 0.4), ((c + 190, 420), 0.35)):
        leaf((c, 470), tip, bulge)
    d.polygon(curve([(c, 470), (c + 90, 500), (c + 50, 600), (c, 640)]) + [(c, 470)], fill=255)
    # Scrolling stems.
    for path, wide in (([(c, 640), (c + 60, 820), (c + 330, 860), (c + 330, 640)], 16), ([(c + 330, 640), (c + 330, 540), (c + 230, 540), (c + 240, 630)], 13),
                       ([(c, 900), (c + 160, 1000), (c + 380, 960), (c + 430, 820)], 13), ([(c, 640), (c + 10, 800), (c, 1000)], 14)):
        d.line(curve(path), fill=255, width=wide, joint="curve")
    for a, b in (((c + 130, 790), (c + 200, 680)), ((c + 210, 830), (c + 300, 930)), ((c + 320, 720), (c + 430, 640)), ((c + 80, 730), (c + 130, 620)), ((c + 260, 965), (c + 380, 1010))):
        leaf(a, b, 0.4)
    # A moth above, wings half open.
    d.polygon(curve([(c, 60), (c + 60, -30), (c + 190, -10), (c + 150, 70), (c, 90)]) + [(c, 60)], fill=255)
    d.polygon(curve([(c, 80), (c + 110, 90), (c + 90, 160), (c, 105)]) + [(c, 80)], fill=255)
    d.ellipse((c + 78, 18, c + 108, 48), fill=0)
    # Veins cut out of the petals.
    for tip in ((c, 170), (c + 112, 210), (c + 180, 310)):
        d.line(curve([(c, 460), ((c + tip[0]) / 2 + 24, (460 + tip[1]) / 2), tip]), fill=0, width=5)
    a = np.asarray(half, float) / 255
    a = np.maximum(a, a[:, ::-1])
    tile = np.asarray(Image.fromarray(np.uint8(a * 255)).resize((512, 512), Image.LANCZOS), float) / 255
    sheet = np.zeros((SIZE, SIZE))
    for x, y in ((0, 0), (512, 0), (256, 512), (768, 512)): # Half drop.
        for yy in range(512):
            sheet[(y + yy) % SIZE, np.arange(x, x + 512) % SIZE] = np.maximum(sheet[(y + yy) % SIZE, np.arange(x, x + 512) % SIZE], tile[yy])
    return sheet


def cloud(radius):
    """Soft noise from 0 to 1."""
    c = soft(dice.random((SIZE, SIZE)), radius)
    return (c - c.min()) / (c.max() - c.min())


def write(name, color, height, rough):
    folder = R / "art/textures" / f"haunted_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.uint8(np.clip(color, 0, 255))).save(folder / "color.jpg", quality=86)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 3.0
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 3.0
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(np.uint8((n * 0.5 + 0.5) * 255)).save(folder / "normal.jpg", quality=86)
    Image.fromarray(np.uint8(np.clip(rough, 0, 1) * 255)).save(folder / "roughness.jpg", quality=82)
    row(f"art/textures/haunted_{name}/", "Drawn by tools/assets/haunted_papers.py", "Made for Skyrise", "Skyrise")


def main():
    figure = soft(motif(), 1.0)
    grain = dice.random((SIZE, SIZE))
    for name, (ground, ink) in PAPERS.items():
        damp, foxing, wear = cloud(70), cloud(9), cloud(26)
        stripe = (np.sin(np.arange(SIZE) / SIZE * np.pi * 2 * 64) * 0.5 + 0.5)[None, :] * 0.06
        shown = figure * (0.55 + 0.45 * np.clip(wear * 1.6 - 0.1, 0, 1))
        color = np.array(ground)[None, None] * (1 - shown[..., None]) + np.array(ink)[None, None] * shown[..., None]
        color = color * (0.94 + stripe + grain * 0.07)[..., None]
        color *= (0.72 + 0.42 * damp)[..., None] # Damp darkens it in clouds.
        ring = np.exp(-((damp - 0.62) / 0.012) ** 2) # The brown edge a stain leaves.
        color = color * (1 - ring[..., None] * 0.28) + np.array((70, 48, 24)) * ring[..., None] * 0.28
        spots = np.clip((foxing - 0.78) * 6, 0, 1)[..., None]
        color = color * (1 - spots * 0.35) + np.array((92, 64, 34)) * spots * 0.35
        write("paper_" + name, color, figure * 0.5 + grain * 0.08, 0.86 - figure * 0.22 + damp * 0.08)


if __name__ == "__main__":
    main()
