#!/usr/bin/env python3
"""Finds streets and river water that can be seen from the Pequod's masthead, for the whales there.

  python3 tools/moby/masthead_spots.py

Prints lines for SPOTS in game/props/moby/masthead_whales.gd: where, how far, and which way
the street runs. Needs Pillow and numpy.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
EYE = (0.96, 230.9, 10.1)
CELL, HALF = 2.0, 3000  # Meters.
SILL = math.radians(52)  # The windows show nothing steeper than this.


def heights():
    size = int(HALF * 2 / CELL)
    picture = Image.new("F", (size, size))
    draw = ImageDraw.Draw(picture)
    for one in sorted(json.loads((ROOT / "data/city/buildings.json").read_text())["buildings"], key=lambda q: q[2]):
        flat = one[3]
        draw.polygon([((x / 10 + HALF) / CELL, (z / 10 + HALF) / CELL) for x, z in zip(flat[::2], flat[1::2])], fill=float(one[2]))
    return np.array(picture)


def room(high, x, z, y=1.0):
    """How far above the buildings between the line of sight passes, at its lowest."""
    far = math.hypot(x - EYE[0], z - EYE[2])
    t = np.arange(25 / far, 1.0, CELL / far)
    px, pz = EYE[0] + (x - EYE[0]) * t, EYE[2] + (z - EYE[2]) * t
    i, j = ((px + HALF) / CELL).astype(int), ((pz + HALF) / CELL).astype(int)
    ok = (i >= 0) & (i < high.shape[1]) & (j >= 0) & (j < high.shape[0])
    line = EYE[1] + (y - EYE[1]) * t
    return float(np.min(line[ok] - high[j[ok], i[ok]]))


def glass(x, y, z):
    """How far from the nearest post or beam the line of sight goes through the hall's windows. The
    panes are those of aloft_south, aloft_west and aloft_east in tools/floors/moby_dick.py, and the
    wharf's below them. The walls are 0.3 m thick, so both faces count."""
    dx, dy, dz = x - EYE[0], y - EYE[1], z - EYE[2]
    west = abs(EYE[0] + dx * 5.2 / dz) > 20 if dz > 0 else True
    least = 9.0
    for face in (-0.15, 0.15):
        if west:
            t = (math.copysign(20 + face, dx) - EYE[0]) / dx
            pane = (EYE[2] + dz * t - 2.35) % 3.0
        else:
            t = (15.0 + face - EYE[2]) / dz
            pane = (EYE[0] + dx * t + 19.3) % 3.0
        high = EYE[1] + dy * t - 222.4
        least = min(least, pane, 2.6 - pane, max(min(high - 0.2, 3.7 - high), min(high - 4.4, 8.8 - high)))
    return least


def main():
    high = heights()
    found = []
    for name, _, flat in json.loads((ROOT / "data/city/streets.json").read_text())["streets"]:
        points = [(x / 10, z / 10) for x, z in zip(flat[::2], flat[1::2])]
        for (ax, az), (bx, bz) in zip(points, points[1:]):
            n = max(1, int(math.hypot(bx - ax, bz - az) / 10))
            for k in range(n):
                x, z = ax + (bx - ax) * k / n, az + (bz - az) * k / n
                found.append((name, x, z, math.degrees(math.atan2(bx - ax, bz - az)) % 180))
    for x0, x1, name in ((-2740, -1450, "HUDSON"), (2000, 2700, "EAST RIVER")):
        for x in range(x0, x1, 90):
            for z in range(60, 2900, 90):
                found.append((name, x, z, 0))
    good = []
    for name, x, z, way in found:
        far = math.hypot(x - EYE[0], z - EYE[2])
        side = math.degrees(math.atan2(x - EYE[0], z - EYE[2]))
        if z < 60 or abs(side) > 70 or far < 150 or far > 3300 or math.atan2(EYE[1], far) > SILL:
            continue
        seen = next((y for y in range(1, 30, 3) if room(high, x, z, y) > 1.5 and room(high, x + 6, z, y) > 0), None)
        long = min(max(math.hypot(x, z) * 0.085, 46), 190)
        clear = min(glass(x, 1, z), glass(x, long * 0.32, z))
        if seen is not None and clear > 0.2 and seen < (9 if "RIVER" in name or name == "HUDSON" else 17):
            good.append((side, far, name, x, z, way, seen))
    good.sort()
    kept = []
    for one in sorted(good, key=lambda q: (q[6] > 8, q[6] > 16, q[1])):
        if all(math.hypot(one[3] - k[3], one[4] - k[4]) > 55 + one[1] * 0.12 for k in kept):
            kept.append(one)
    for side, far, name, x, z, way, seen in sorted(kept):
        print(f"{side:6.1f} {far:6.0f} m  {name:22} Vector3({x:.0f}, {way:.0f}, {z:.0f})  seen from {seen} m up")


main()
