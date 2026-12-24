#!/usr/bin/env python3
"""The parcel conveyor of basement_freight: its path, for FreightBelts, and its frame, as props.

Run basement_freight.py, which imports this. Points are plan coordinates with a height.
"""
import json, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

WIDE, LOW, HIGH = 0.6, 0.8, 2.42
STEEL, DARK, ORANGE = "#66735f r0.5 m0.2", "#2b2f2d r0.6 m0.3", "#c2862a r0.5 m0.1"
# West, north, east and south sides of the ring, and where its slopes start and end.
W, N, E, S = -4.9, -26.2, 4.9, -9.2
SLOPE_LOW, SLOPE_HIGH = -16.2, -22.0
CROSS = -23.6 # Where branches cross the corridors.


def rounded(points, radius=0.75, steps=6, closed=False):
    """Rounds the corners of a path seen from above. Points must be level at corners."""
    made, n = [], len(points)
    for i, p in enumerate(points):
        if not closed and i in (0, n - 1):
            made.append(list(p)); continue
        a, c = points[i - 1], points[(i + 1) % n]
        da = [a[k] - p[k] for k in (0, 2)]; dc = [c[k] - p[k] for k in (0, 2)]
        la, lc = math.hypot(*da), math.hypot(*dc)
        da, dc = [v / la for v in da], [v / lc for v in dc]
        if abs(da[0] * dc[0] + da[1] * dc[1]) > 0.99:
            made.append(list(p)); continue
        middle = [p[0] + (da[0] + dc[0]) * radius, p[2] + (da[1] + dc[1]) * radius]
        a0 = math.atan2(p[2] + da[1] * radius - middle[1], p[0] + da[0] * radius - middle[0])
        a1 = math.atan2(p[2] + dc[1] * radius - middle[1], p[0] + dc[0] * radius - middle[0])
        turn = (a1 - a0 + math.pi) % math.tau - math.pi
        for s_ in range(steps + 1):
            angle = a0 + turn * s_ / steps
            made.append([middle[0] + math.cos(angle) * radius, p[1], middle[1] + math.sin(angle) * radius])
    return [[round(v, 4) for v in p] for p in made]


def far(points):
    total = [0]
    for a, c in zip(points, points[1:]):
        total.append(total[-1] + math.dist(a, c))
    return total


ring = rounded([[E, LOW, S], [W, LOW, S], [W, LOW, SLOPE_LOW], [W, HIGH, SLOPE_HIGH], [W, HIGH, N], [E, HIGH, N], [E, HIGH, SLOPE_HIGH], [E, LOW, SLOPE_LOW]], closed=True)
ring.append(ring[0])


def leaves(x, z):
    """How far along the ring the point nearest to x, z is."""
    along, best = far(ring), (1e9, 0)
    for i, (a, c) in enumerate(zip(ring, ring[1:])):
        d = [c[0] - a[0], c[2] - a[2]]; l2 = d[0] ** 2 + d[1] ** 2
        if l2 < 1e-9: continue
        t = max(0, min(1, ((x - a[0]) * d[0] + (z - a[2]) * d[1]) / l2))
        off = math.hypot(a[0] + d[0] * t - x, a[2] + d[1] * t - z)
        best = min(best, (off, along[i] + (along[i + 1] - along[i]) * t))
    return round(best[1], 4)


lost = rounded([[W, HIGH, CROSS], [-13.2, HIGH, CROSS], [-17.4, LOW, CROSS], [-19.6, LOW, CROSS]])
ware = rounded([[E, HIGH, CROSS], [14.2, HIGH, CROSS], [14.2, HIGH, -21.6], [14.2, LOW, -17.4], [14.2, LOW, -14.8]])
nowhere = [[0, LOW, S], [0, LOW, -6.6]]
branches = [
    dict(name="lost and found", **{"from": leaves(W, CROSS)}, points=lost, end="table"),
    dict(name="warehouse", **{"from": leaves(E, CROSS)}, points=ware, end="table"),
    dict(name="no such floor", **{"from": leaves(0, S)}, points=nowhere, end="drop"),
]


def frame(points, closed=False):
    """Rails, rollers, legs or hangers, and something solid, for one path."""
    parts, n = [], len(points)
    for side in (-1, 1):
        line = []
        for i, p in enumerate(points):
            a = points[i - 1] if i else (points[-2] if closed else p)
            c = points[i + 1] if i < n - 1 else (points[1] if closed else p)
            d = [c[0] - a[0], c[2] - a[2]]; l = math.hypot(*d)
            off = side * (WIDE / 2 + 0.035)
            line.append([p[0] - d[1] / l * off, p[1] + 0.015, p[2] + d[0] / l * off])
        parts.append(tube(line, 0.035, STEEL, sides=6))
        parts.append(tube([[x, y - 0.13, z] for x, y, z in line], 0.022, STEEL, sides=5))
    along, total = far(points), far(points)[-1]
    def at(d):
        for i in range(n - 1):
            if along[i + 1] >= d:
                t = (d - along[i]) / max(along[i + 1] - along[i], 1e-6)
                p = [points[i][k] + (points[i + 1][k] - points[i][k]) * t for k in range(3)]
                return p, math.degrees(math.atan2(-(points[i + 1][2] - points[i][2]), points[i + 1][0] - points[i][0]))
        return points[-1], 0
    d = 0.5
    while d < total - 0.2:
        (x, y, z), angle = at(d)
        if y < 1.4: # On legs.
            parts.append(b(0.05, 0.05, WIDE + 0.1, x, y - 0.2, z, DARK, turn=[0, angle, 0]))
            r = math.radians(angle)
            for side in (-1, 1):
                ox, oz = math.sin(r) * side * (WIDE / 2 + 0.03), math.cos(r) * side * (WIDE / 2 + 0.03)
                parts.append(b(0.05, y - 0.05, 0.05, x + ox, 0, z + oz, STEEL))
        d += 2.05
    # The way back of the belt, under the rollers.
    parts.append(tube([[x, y - 0.11, z] for x, y, z in points], 0.03, DARK, sides=4))
    for i in range(n - 1):
        a, c = points[i], points[i + 1]
        long = math.dist(a, c)
        if long < 0.05: continue
        mid = [(a[k] + c[k]) / 2 for k in range(3)]
        flat = math.hypot(c[0] - a[0], c[2] - a[2])
        yaw = math.degrees(math.atan2(-(c[2] - a[2]), c[0] - a[0]))
        parts.append(b(long, 0.012, WIDE - 0.02, mid[0], mid[1] - 0.03, mid[2], DARK, turn=[0, yaw, math.degrees(math.atan2(c[1] - a[1], flat))]))
        if a[1] == c[1] or flat < 0.5:
            tall = 0.85 if mid[1] < 1.3 else 0.2
            parts.append({**hit(long + 0.02, tall, WIDE + 0.1, mid[0], mid[1] - tall + 0.02, mid[2]), "turn": [0, round(yaw, 2), 0]})
        else: # A slope is solid down to the floor until it is high enough to walk under.
            steps = max(2, round(flat / 0.7))
            for s_ in range(steps):
                t = (s_ + 0.5) / steps
                x, y, z = (a[k] + (c[k] - a[k]) * t for k in range(3))
                low = 0 if y < 2.1 else y - 0.25
                parts.append({**hit(flat / steps, y - low, WIDE + 0.1, x, low, z), "turn": [0, round(yaw, 2), 0]})
    return parts


def hangers(points, ceiling, step=2.6):
    parts = []
    for d in (step * (i + 0.5) for i in range(int(far(points)[-1] / step))):
        along = far(points)
        i = max(k for k in range(len(points) - 1) if along[k] <= d)
        t = (d - along[i]) / max(along[i + 1] - along[i], 1e-6)
        x, y, z = (points[i][k] + (points[i + 1][k] - points[i][k]) * t for k in range(3))
        if y < 2.0: continue
        dx, dz = points[i + 1][0] - points[i][0], points[i + 1][2] - points[i][2]
        l = math.hypot(dx, dz) or 1
        top = ceiling(x)
        for side in (-1, 1):
            ox, oz = -dz / l * side * 0.36, dx / l * side * 0.36
            parts.append(b(0.018, top - y, 0.018, x + ox, y, z + oz, STEEL))
        parts.append(b(0.04 if abs(dx) > abs(dz) else 0.76, 0.04, 0.76 if abs(dx) > abs(dz) else 0.04, x, y - 0.18, z, STEEL))
    return parts


def tall(x):
    return 2.8 if 8 < abs(x) < 12 else 3.75 if x < -12 else 4.4 if abs(x) < 8 else 7.6


def write():
    start = [("voss", 2.0), ("temp", 9.5), ("garden", 15.0), ("theater", 22.0), ("evenholm", 30.5)]
    loose = json.loads((R / "data/basement_freight/mail.json").read_text())["loose"]
    out = dict(width=WIDE, ring=ring, branches=branches, start=[dict(goods=loose[k], at=d) for k, d in start])
    (R / "data/basement_freight/belts.json").write_text(json.dumps(out, separators=(",", ":")) + "\n")
    chute = [b(0.94, 0.14, 0.2, 0, 1.3, -5.72, ORANGE), b(0.12, 1.44, 0.2, -0.41, 0, -5.72, ORANGE), b(0.12, 1.44, 0.2, 0.41, 0, -5.72, ORANGE),
             b(0.7, 0.6, 0.02, 0, 0.72, -5.63, "#050505 r1"), b(0.7, 0.74, 0.03, 0, 0, -5.8, STEEL), {**b(0.66, 0.02, 1.0, 0, 0.64, -6.12, STEEL), "turn": [14, 0, 0]}] \
        + [b(0.085, 0.3, 0.008, -0.3 + i * 0.1, 1.0, -5.84, "#1b1b1a r0.9") for i in range(7)]
    return {
        "freight_belt_ring": prop(frame(ring, True) + hangers(ring, tall), merge=True),
        "freight_belt_lost": prop(frame(lost) + hangers(lost, tall), merge=True),
        "freight_belt_ware": prop(frame(ware) + hangers(ware, tall), merge=True),
        "freight_belt_nowhere": prop(frame(nowhere[:1] + [[0, LOW, -5.9]]) + chute, merge=True),
        "freight_belts": prop([], script="basement/freight/belts"),
    }
