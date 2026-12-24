#!/usr/bin/env python3
"""Works out the knots on the sail loft's board: data/moby_dick/masthead_knots.json

  python3 tools/moby/masthead_knots.py [PICTURE.png]

A knot is a line drawn from the standing part to the working end, with a list of what happens
at each crossing: O the end goes over, U it goes under. Behind the pin (points marked "b") it
always goes under. Sizes are in rope widths' worth of 1 = about 4 cm. Needs numpy; Pillow draws it.
"""
import json
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
STEP = 0.1
RISE = 0.17  # Half the height between two ropes that cross.

SHEET_A = [(-3.4, 0.36), (-2, 0.38), (-1.1, 0.46), (-0.2, 0.58), (0.7, 0.62), (1.25, 0.0), (0.7, -0.62), (-0.1, -0.56), (-1.1, -0.46), (-2, -0.38), (-3.4, -0.36)]
SHEET_B = [(3.4, 0), (1.9, 0.0), (1.2, 0.02), (0.55, 0.1), (0.0, 0.5), (-0.45, 1.1), (-1.0, 0.95), (-1.25, 0.0), (-1.0, -0.95), (-0.45, -1.05), (0.0, -0.5), (0.4, 0.15), (0.75, 0.7), (1.25, 1.5), (1.7, 2.1)]
turned = lambda line: [(-y, x) for x, y in line]
KNOTS = {
    "figure_eight": dict(name="Figure-eight", line=[(-3.4, 0.1), (-2.0, 0.12), (-1.0, 0.3), (0, 0), (0.9, -0.85), (1.75, -0.6), (2.0, 0.1), (1.6, 0.85), (0.8, 0.75), (0, 0), (-0.9, -0.85), (-1.75, -0.6), (-2.0, 0.1), (-1.6, 0.95), (-0.5, 1.1), (0.55, 0.6), (1.2, 0.05), (2.0, -0.05), (3.4, 0.1)], signs="OUOU", first=1),
    "reef": dict(name="Reef knot", still=[(-3.4, 0.3), (-1.6, 0.32), (-0.7, 0.4), (0.3, 0.85), (1.0, 0.75), (1.25, 0), (1.0, -0.75), (0.3, -0.85), (-0.7, -0.4), (-1.6, -0.32), (-3.4, -0.3)],
                 line=[(3.4, 0.3), (1.6, 0.32), (0.7, 0.4), (-0.3, 0.85), (-1.0, 0.75), (-1.25, 0), (-1.0, -0.75), (-0.3, -0.85), (0.7, -0.4), (1.6, -0.32), (3.0, -0.3)], signs="OUOOUO"),
    "sheet_bend": dict(name="Sheet bend", still=SHEET_A, line=SHEET_B, signs="UOUUOUO"),
    "bowline": dict(name="Bowline", line=turned(SHEET_B[:-1] + [(1.1, 2.3), (-0.4, 2.5), (-2.4, 2.1), (-3.3, 0.8), (-3.0, -0.5), (-2, -0.62), (-1.1, -0.46), (-0.1, -0.56), (0.7, -0.62), (1.25, 0.0), (0.7, 0.62), (-0.2, 0.58), (-1.1, 0.46), (-2.0, 0.4)]), signs="UOUOUUO"),
    "clove": dict(name="Clove hitch", pin=True, line=[(-0.5, -3), (-0.5, -1.2), (-0.5, 0), (-0.55, 0.75), (-0.85, 1.0, "b"), (-1.2, 0.5, "b"), (-1.3, -0.5, "b"), (-1.15, -0.95), (-0.8, -0.75), (0, 0.02), (0.75, 0.75), (1.1, 0.95), (1.35, 0.5, "b"), (1.3, -0.5, "b"), (0.95, -1.0, "b"), (0.6, -0.8), (0.5, 0), (0.5, 1.2), (0.5, 2.4)], signs="OU"),
    "rolling": dict(name="Rolling hitch", pin=True, line=[(-0.1, -3), (-0.1, -1.2), (-0.1, 0), (-0.15, 0.8), (-0.5, 1.05, "b"), (-1.5, 0.5, "b"), (-1.75, -0.5, "b"), (-1.6, -0.95), (-1.2, -0.8), (-0.3, -0.02), (0.35, 0.8), (0.3, 1.1, "b"), (-0.4, 0.6, "b"), (-1.05, -0.5, "b"), (-1.0, -1.05), (-0.6, -0.95), (0.3, -0.02), (1.05, 0.8), (1.35, 1.0), (1.65, 0.5, "b"), (1.6, -0.5, "b"), (1.3, -1.0, "b"), (0.95, -0.8), (0.85, 0), (0.85, 1.2), (0.85, 2.4)], signs="OOU"),
}


def smooth(points):
    """A Catmull-Rom curve through the points, cut into even steps, and whether each step is behind the pin."""
    p = np.array([q[:2] for q in points], float)
    back = [len(q) > 2 for q in points]
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out, behind = [], []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for t in np.linspace(0, 1, 40, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
            behind.append(back[i - 1] and back[i] or (back[i - 1] and t < 0.5) or (back[i] and t >= 0.5))
    out.append(p[-2]); behind.append(back[-1])
    out = np.array(out)
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(out, axis=0).T))])
    even = np.linspace(0, far[-1], int(far[-1] / STEP) + 1)
    return np.stack([np.interp(even, far, out[:, k]) for k in (0, 1)], 1), np.interp(even, far, np.array(behind, float)) > 0.5


def crossings(a, b, same):
    """Where line a crosses line b: (place on a, place on b), in a's order."""
    found = []
    for i in range(len(a) - 1):
        for j in range(len(b) - 1):
            if same and j >= i - 3:
                continue
            p, r, q, s = a[i], a[i + 1] - a[i], b[j], b[j + 1] - b[j]
            turn = r[0] * s[1] - r[1] * s[0]
            if abs(turn) < 1e-12:
                continue
            w = q - p
            t, u = (w[0] * s[1] - w[1] * s[0]) / turn, (w[0] * r[1] - w[1] * r[0]) / turn
            if 0 <= t < 1 and 0 <= u < 1:
                found.append((i + t, j + u))
    return sorted(found)


def tighten(points):
    far = np.linalg.norm(points, axis=1, keepdims=True)
    return points * np.where(far < 2.2, 0.62, 1 - 0.38 * 2.2 / np.maximum(far, 1e-6))


def main():
    done = {}
    for id, knot in KNOTS.items():
        line, behind = smooth(knot["line"])
        still = smooth(knot["still"])[0] if "still" in knot else None
        meets = [(i, j, "line") for i, j in crossings(line, line, True)] + ([(i, j, "still") for i, j in crossings(line, still, False)] if still is not None else [])
        signs = list(knot["signs"])
        z = np.zeros(len(line)); z0 = np.zeros(len(still)) if still is not None else None
        asks, marks, other = [], [], []
        for i, j, which in sorted(meets):
            if behind[int(i)] or (which == "line" and behind[int(j)]):
                continue
            assert signs, f"{id}: more crossings than signs, at {line[int(i)]}"
            over = signs.pop(0) == "O"
            marks.append((i, 1 if over else -1))
            (marks if which == "line" else other).append((j, -1 if over else 1))
            asks.append({"at": max(1, int(i) - 5), "over": over})
        assert not signs, f"{id}: {len(signs)} signs left"
        def raise_(z, marks):
            at = np.arange(len(z))
            weight, total = np.full(len(z), 1e-3), np.zeros(len(z))
            for i, sign in marks:
                near = np.exp(-((at - i) / 2.6) ** 2)
                weight += near; total += near * sign * RISE
            return total / weight * np.minimum(1, weight)
        z = raise_(z, marks)
        if knot.get("pin"):
            z = z + 0.42 + np.where(behind, -0.84, 0)
            z = np.convolve(np.pad(z, 3, mode="edge"), np.ones(7) / 7, "valid")
        out = {"name": knot["name"], "pin": bool(knot.get("pin")), "asks": asks}
        pack = lambda xy, z: [[round(float(v), 3) for v in (*p, h)] for p, h in zip(xy, z)]
        out["line"], out["tight"] = pack(line, z), pack(tighten(line) if not knot.get("pin") else line * [0.72, 0.8], z)
        if still is not None:
            z0 = raise_(z0, other)
            out["still"], out["still_tight"] = pack(still, z0), pack(tighten(still), z0)
        done[id] = out
        print(id, len(line), "points", "".join("O" if a["over"] else "U" for a in asks))
    rows = ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in done.items())
    (ROOT / "data/moby_dick/masthead_knots.json").write_text("{" + rows + "}\n")
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw
        sheet = Image.new("RGB", (1500, 1000), (60, 50, 40)); d = ImageDraw.Draw(sheet)
        for n, (id, k) in enumerate(done.items()):
            for tight in (False, True):
                cx, cy, s = 125 + n * 250, 250 + 500 * tight, 34
                parts = []
                for key in ("still", "line"):
                    pts = k.get(key + ("_tight" if tight else "") if key == "still" else ("tight" if tight else "line"))
                    if pts:
                        parts += [((a[2] + b[2]) / 2, a, b, key) for a, b in zip(pts, pts[1:])]
                if k["pin"]: parts.append((0, (-3, 0, 0), (3, 0, 0), "pin"))
                for _, a, b, key in sorted(parts, key=lambda q: q[0]):
                    if key == "pin": d.rectangle((cx - 110, cy - 9, cx + 110, cy + 9), fill=(110, 70, 40)); continue
                    for w, c in ((14, (20, 15, 10)), (9, (200, 175, 130) if key == "line" else (150, 160, 170))):
                        d.line((cx + a[0] * s, cy - a[1] * s, cx + b[0] * s, cy - b[1] * s), fill=c, width=w)
            d.text((60 + n * 250, 20), id)
        sheet.save(sys.argv[1])


main()
