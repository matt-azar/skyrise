#!/usr/bin/env python3
"""Works out the path of the labyrinth in the nave's floor and writes data/cathedral/nave_labyrinth.json.

  python3 tools/cathedral/nave_labyrinth.py

Five rings in four quarters, each quarter of each ring walked once. It is entered from the west (-x),
and the way out is the way in, turned inside out. Points are [x, z] from the middle, 0.1 m apart.
"""
import json
import math
from pathlib import Path

RINGS, MIDDLE, LANE = 5, 0.6, 0.46
ORDER = "5a 5b 4b 4a 3a 2a 1a 1b 2b 3b 3c 4c 5c 5d 4d 3d 2d 2c 1c 1d".split() # Ring, 1 innermost, and quarter
STEP = 0.1
radius = lambda ring: MIDDLE + (ring - 0.5) * LANE
at = lambda r, turn: [-r * math.cos(turn), -r * math.sin(turn)] # Turns run from the west by way of the north.


def main():
    cells = [(int(q[0]), "abcd".index(q[1])) for q in ORDER]
    points, way = [[-(MIDDLE + RINGS * LANE) - 0.15, -LANE / 2]], 1
    for i, (ring, quarter) in enumerate(cells):
        r, half = radius(ring), LANE / 2
        before, after = cells[i - 1] if i else None, cells[i + 1] if i + 1 < len(cells) else None
        inset = lambda other: math.asin(half / r) if not other else 0.0 if other[0] == ring else math.asin(LANE / min(r, radius(other[0]))) # Room to turn in
        low, high = quarter * math.pi / 2, (quarter + 1) * math.pi / 2
        start = (low + inset(before)) if way > 0 else (high - inset(before))
        end = (high - inset(after)) if way > 0 else (low + inset(after))
        for k in range(25):
            points.append(at(r, start + (end - start) * k / 24))
        if after and after[0] != ring: # A half circle into the next ring
            a, c = at(r, end), at(radius(after[0]), end)
            middle = [(a[0] + c[0]) / 2, (a[1] + c[1]) / 2]
            out = [(a[0] - middle[0]) , (a[1] - middle[1])]
            along = at(1, end + way * math.pi / 2)
            for k in range(1, 12):
                t = math.pi * k / 12
                points.append([middle[j] + out[j] * math.cos(t) + along[j] * half * math.sin(t) for j in (0, 1)])
            way = -way
    points += [[-MIDDLE * 0.8, LANE / 2 * 0.9], [-0.25, 0.08], [0, 0]]
    # Even steps
    even, left = [points[0]], STEP
    for a, c in zip(points, points[1:]):
        long, done = math.dist(a, c), 0.0
        while long - done >= left:
            done += left
            even.append([a[j] + (c[j] - a[j]) * done / long for j in (0, 1)])
            left = STEP
        left -= long - done
    path = Path(__file__).resolve().parents[2] / "data/cathedral/nave_labyrinth.json"
    path.write_text(json.dumps({"radius": MIDDLE + RINGS * LANE, "middle": MIDDLE, "lane": LANE, "step": STEP, "path": [[round(c, 3) for c in p] for p in even]}) + "\n")
    print(len(even), "points,", len(even) * STEP, "m")
    return even


if __name__ == "__main__":
    pts = main()
    try:
        from PIL import Image, ImageDraw
        im = Image.new("RGB", (900, 900), "#223"); d = ImageDraw.Draw(im)
        q = [(450 + p[0] * 150, 450 + p[1] * 150) for p in pts]
        d.line(q, fill="#ddc", width=54, joint="curve"); d.line(q, fill="#a33", width=3); im.save("/tmp/nave_laby.png")
    except ImportError:
        pass
