#!/usr/bin/env python3
"""Draws the arcade's carpet: bright squiggles on black that repeat without a seam.

Needs ImageMagick with SVG support. Run it from the repository's top folder.
"""
import math
import random
import subprocess

SIZE = 1024
COLORS = ["#ff3fa4", "#27d9e8", "#ffd02e", "#8a4dff", "#ff7a2e", "#45e06f"]
random.seed(11)


def shape(kind, color):
    if kind == "squiggle":
        points = " ".join(f"{x},{22 * math.sin(x / 14):.1f}" for x in range(-70, 71, 5))
        return f'<polyline points="{points}" fill="none" stroke="{color}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>'
    if kind == "ring":
        return f'<circle r="34" fill="none" stroke="{color}" stroke-width="10"/>'
    if kind == "triangle":
        return f'<polygon points="0,-42 38,26 -38,26" fill="none" stroke="{color}" stroke-width="9" stroke-linejoin="round"/>'
    if kind == "bolt":
        return f'<polygon points="-8,-52 26,-52 6,-10 30,-10 -18,54 -4,8 -26,8" fill="{color}"/>'
    if kind == "planet":
        return (f'<circle r="25" fill="{color}"/><ellipse rx="52" ry="13" fill="none" stroke="#f4f1e4" '
                f'stroke-width="6" transform="rotate(-20)"/>')
    dots = [(x, y) for x in (-24, 0, 24) for y in (-24, 0, 24)]
    return "".join(f'<circle cx="{x}" cy="{y}" r="6" fill="{color}"/>' for x, y in dots)


places = []
for attempt in range(6000):
    spot = (random.random() * SIZE, random.random() * SIZE)
    def gap(other):
        dx, dy = (abs(a - b) for a, b in zip(spot, other))
        return math.hypot(min(dx, SIZE - dx), min(dy, SIZE - dy))
    if all(gap(other) > 142 for other in places):
        places.append(spot)

kinds = ["squiggle", "ring", "triangle", "bolt", "planet", "dots"]
body = []
for i, (x, y) in enumerate(places):
    drawing = shape(kinds[i % len(kinds)], COLORS[(i * 5 + i // 6) % len(COLORS)])
    turn = random.randrange(360)
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            body.append(f'<g transform="translate({x + dx:.1f} {y + dy:.1f}) rotate({turn})">{drawing}</g>')
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">'
       f'<rect width="{SIZE}" height="{SIZE}" fill="#0b0a18"/>{"".join(body)}</svg>')
subprocess.run(["magick", "svg:-", "-quality", "92", "art/textures/arcade_carpet/color.jpg"], input=svg.encode(), check=True)
