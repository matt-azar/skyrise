#!/usr/bin/env python3
"""The paper and the ceiling of B12: tools/inferno/b12_ceiling.py [papers] [ceiling]

The paper has sheaves of wheat in a lattice, with the water of years run down it. The ceiling is one sheet of
plaster for each coffer, hanging lower where the water stands on it. b12.py reads COFFERS and sag() from here.
"""
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve()
sys.path.insert(0, str(HERE.parent))
HIGH = 4.7
BEAM = .5
_dice = np.random.default_rng(12)


def _coffers():
    """x0, z0, x1, z1 of each."""
    found = []
    half = BEAM / 2
    for side in (-1, 1):
        for i in range(5):
            z0, z1 = 1.4 + 5.52 * i, 1.4 + 5.52 * (i + 1)
            for a, c in ((7.45, 12.7), (12.7, 17.95)):
                x0, x1 = sorted((side * a, side * c))
                found.append((x0 + half, z0 + half, x1 - half, z1 - half))
    for z0, z1 in ((1.4, 7.6), (22.4, 29.0)):
        for i in range(3):
            found.append((-7.45 + 4.967 * i + half, z0 + half, -7.45 + 4.967 * (i + 1) - half, z1 - half))
    return [tuple(round(v, 3) for v in one) for one in found]


COFFERS = _coffers()
_SAGS = [[(float(_dice.uniform(.3, .7)), float(_dice.uniform(.3, .7)), float(deep), float(_dice.uniform(.16, .3))),
          (float(_dice.uniform(.15, .85)), float(_dice.uniform(.15, .85)), float(_dice.uniform(.03, .1)), .12)]
         for deep in np.array([.14, .3, .1, .24, .4, .12, .2, .34, .16, .28])[np.arange(len(COFFERS)) * 7 % 10]]


def sag(i, u, v):
    """How far the sheet of coffer `i` hangs down, `u` and `v` from 0 to 1 across it."""
    edge = (np.clip(4 * u * (1 - u), 0, 1) * np.clip(4 * v * (1 - v), 0, 1)) ** .45
    down = sum(deep * np.exp(-((u - a) ** 2 + (v - c) ** 2) / (2 * wide * wide)) for a, c, deep, wide in _SAGS[i])
    return edge * (down + .012 * np.sin(u * 13 + i) * np.sin(v * 11 + 2 * i))


def ceiling():
    points, normals, faces, count = [], [], [], 0
    n = 22
    for i, (x0, z0, x1, z1) in enumerate(COFFERS):
        u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, n))
        e = 1e-3
        w, d = x1 - x0, z1 - z0
        slope_x, slope_z = (sag(i, u + e, v) - sag(i, u - e, v)) / (2 * e * w), (sag(i, u, v + e) - sag(i, u, v - e)) / (2 * e * d)
        way = np.stack([-slope_x, -np.ones_like(u), -slope_z], -1).reshape(-1, 3)
        points.append(np.stack([x0 + u * w, HIGH - .05 - sag(i, u, v), z0 + v * d], -1).reshape(-1, 3))
        normals.append(way / np.linalg.norm(way, axis=1, keepdims=True))
        a = (np.arange(n - 1)[:, None] * n + np.arange(n - 1)[None]).ravel() + count
        faces += [np.stack([a, a + 1, a + n], 1), np.stack([a + 1, a + n + 1, a + n], 1)]
        count += n * n
    from b12_feast import write
    points, normals, faces = map(np.concatenate, (points, normals, faces))
    a, b, c = points[faces[0]]
    if np.cross(b - a, c - a)[1] > 0: # They are seen from below.
        faces = faces[:, ::-1]
    write(HERE.parents[2] / "art/models/inferno_b12_ceiling/inferno_b12_ceiling.glb", "Plaster", "inferno_b12_plaster", points, normals, np.ones((len(points), 3)), faces)
    print("ceiling", len(faces), "triangles")


def papers():
    from scipy.ndimage import gaussian_filter, gaussian_filter1d
    import b11_papers as p
    n, m = 2048, 4.0
    y, x = np.mgrid[0:n, 0:n] * m / n
    y = m - y
    wide, high = .5, 1.0
    gold, deep = np.zeros((n, n)), np.zeros((n, n))
    dot = .0028
    for half in (0, 1): # Every other column stands half a lattice higher.
        a = (x + half * wide / 2) % wide - wide / 2
        c = (y + half * high / 2) % high - high / 2
        # The lattice: two bands that part and meet.
        reach = wide / 2 * np.cos(np.pi * c / high) ** 1.0
        for off, thick in ((0, 2.2), (.013, .8), (-.013, .8)):
            gold = np.maximum(gold, 1 - p.step(thick, thick + 1.2, np.abs(np.abs(a) - reach - off) / dot))
        inside = np.abs(a) < reach - .02
        deep = np.where(inside, 1.0, deep) if half == 0 else deep
        # A sheaf: stems that spread from a tie, and ears of grain at their ends.
        for bend in (-1, -.62, -.3, 0, .3, .62, 1):
            t = np.clip((c + .30) / .5, 0, 1)
            stem = bend * .115 * t ** 1.7
            line = (1 - p.step(.7, 1.7, np.abs(a - stem) / dot)) * (c > -.30) * (c < .17 - abs(bend) * .07)
            foot = (1 - p.step(.7, 1.7, np.abs(a - bend * .055 * np.clip((-.24 - c) / .12, 0, 1)) / dot)) * (c > -.37) * (c < -.24)
            gold = np.maximum(gold, np.maximum(line, foot) * .8)
            for k in range(6):
                for side in (-1, 1):
                    yy = .10 - abs(bend) * .07 + k * .026
                    xx = bend * .115 * ((yy + .30) / .5) ** 1.7
                    tilt = bend * .9 + side * .5
                    dx, dy = a - xx - side * .008, c - yy
                    along, across = dx * math.sin(tilt) + dy * math.cos(tilt), dx * math.cos(tilt) - dy * math.sin(tilt)
                    gold = np.maximum(gold, 1 - p.step(.8, 1.15, np.hypot(along / .017, across / .0062)))
        gold = np.maximum(gold, (np.abs(c + .245) < .011) * (np.abs(a) < .032))
    fine = p.cloud(n, 1.4, 31) - .5
    # Water that has run down: streaks that begin at the top and die out.
    own = np.random.default_rng(5)
    streak = np.zeros(n)
    run = np.zeros((n, n))
    for _ in range(46):
        at, width, long, strong = own.integers(0, n), own.uniform(4, 34), own.uniform(.35, 1.0), own.uniform(.35, 1)
        away = np.minimum((np.arange(n) - at) % n, (at - np.arange(n)) % n)
        down = np.arange(n) / n
        fade = np.clip(1 - down / long, 0, 1) ** .6
        wander = gaussian_filter1d(own.normal(size=n), 60, mode="wrap") * 60
        rows = away[None] + np.zeros((n, 1))
        shift = np.rint(wander).astype(int)
        body = np.exp(-(rows / width) ** 4)
        index = (np.arange(n)[None] - shift[:, None]) % n
        run = np.maximum(run, np.take_along_axis(body, index, 1) * fade[:, None] * strong)
    blot = p.step(.5, .68, p.cloud(n, 90, 32) * .6 + p.cloud(n, 30, 33) * .4)
    wet = np.clip(run * .85 + blot * .6, 0, 1)
    rim = np.clip(np.abs(gaussian_filter(run, 3) - gaussian_filter(run, 7)) * 9, 0, 1)
    color = p.rgb("4a3524")[None, None] * (1 - .35 * deep[..., None]) + p.rgb("3a2417")[None, None] * .35 * deep[..., None]
    worn = .5 + .5 * p.step(.3, .56, p.cloud(n, 11, 34))
    metal = (gold * worn * (1 - .55 * wet))[..., None]
    color = color * (1 - metal) + p.rgb("a77f45")[None, None] * metal
    color *= (1 + .16 * fine)[..., None]
    color = color * (1 - .5 * wet[..., None]) * (1 - .3 * rim[..., None])
    p.write("inferno_b12_paper", color, gold * .0006 + fine * .0004, .72 - .3 * gold - .3 * wet, m)
    p.plaster("inferno_b12_plaster", "9c8668", "6a4a30", .55, 41, 16)


if __name__ == "__main__":
    asked = sys.argv[1:] or ["papers", "ceiling"]
    for name in ("paper", "plaster"):
        (HERE.parents[2] / f"art/textures/inferno_b12_{name}").mkdir(exist_ok=True)
    for one in asked:
        {"papers": papers, "ceiling": ceiling}[one]()
