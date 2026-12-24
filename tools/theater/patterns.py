#!/usr/bin/env python3
"""Draws the theater's carpet and wall covering. Both repeat without a seam.

Needs ImageMagick with SVG support. Run it from the repository's top folder.
"""
import math
import subprocess

GOLD, DULL, RED, DARK = "#a9843f", "#6d4f24", "#4d0f18", "#1c0709"


def save(name, size, body, ground):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 {size[0]} {size[1]}" '
           f'preserveAspectRatio="none"><rect width="100%" height="100%" fill="{ground}"/>{"".join(body)}</svg>')
    subprocess.run(["magick", "svg:-", "-quality", "92", f"art/textures/{name}/color.jpg"], input=svg.encode(), check=True)


def fan(x, y, radius):
    """An overlapping scallop with rays, drawn over the row behind it."""
    parts = [f'<circle cx="{x}" cy="{y}" r="{radius}" fill="{RED}" stroke="{GOLD}" stroke-width="5"/>',
             f'<circle cx="{x}" cy="{y}" r="{radius * 0.88}" fill="none" stroke="{DULL}" stroke-width="2.5"/>']
    for i in range(13):
        turn = math.pi * (i + 0.5) / 13
        inner, outer = radius * 0.3, radius * (0.82 if i % 2 else 0.72)
        half = 0.055
        points = " ".join(f"{x - math.cos(a) * r:.1f},{y - math.sin(a) * r:.1f}"
                          for a, r in ((turn, inner), (turn - half, outer * 0.93), (turn, outer), (turn + half, outer * 0.93)))
        parts.append(f'<polygon points="{points}" fill="{GOLD if i % 2 else DULL}"/>')
    parts.append(f'<circle cx="{x}" cy="{y}" r="{radius * 0.24}" fill="{DARK}" stroke="{GOLD}" stroke-width="4"/>')
    return "".join(parts)


def carpet():
    # Rows run down the picture, each half covering the one above.
    wide, step = 128, 64
    body = []
    for row in range(-2, 512 // step + 3):
        for column in range(-1, 512 // wide + 2):
            body.append(fan(column * wide + (wide / 2 if row % 2 else 0), row * step + step, wide / 2 - 1))
    save("theater_carpet", (512, 512), body, DARK)


def wall():
    # Tall pointed panels, like a stage tower.
    body = []
    for column in range(4):
        x = column * 128 + 64
        for inset, color, width in ((6, DULL, 3), (15, "#7c2a30", 2), (24, DULL, 1.5)):
            w = 64 - inset
            body.append(f'<path d="M {x - w} 512 V {90 + inset} L {x} {20 + inset * 1.6} L {x + w} {90 + inset} V 512" fill="none" '
                        f'stroke="{color}" stroke-width="{width}"/>')
        for y in range(150, 512, 60):
            body.append(f'<path d="M {x} {y - 15} L {x + 7} {y} L {x} {y + 15} L {x - 7} {y} Z" fill="{DULL}"/>')
    save("theater_wall", (512, 512), body, "#3c0d14")


carpet()
wall()
