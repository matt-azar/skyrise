#!/usr/bin/env python3
"""Makes game/props/moby/inn_models.glb: the whale's jaw over the bar of the Spouter-Inn, Yojo,
Queequeg's things, the clubs and lances in the entry, coats, boots and bedding. Our own arithmetic.

  tools/assets/moby_inn_models.py

Uses the distance fields of pier_story_models.py, and needs what that needs.
"""
import json
import struct
from pathlib import Path

import numpy as np

import pier_story_models as kit
from pier_story_models import ball, bar, bend, chain, cut, linear, skin, smin, speckle

OUT = Path(__file__).resolve().parents[2] / "game/props/moby/inn_models.glb"
meshes = kit.meshes
wraps = {} # Texture coordinates, for the few that have any


def mixed(p, dark, light, scale=30, seed=0, sharp=0.5):
    k = np.clip(0.5 + sharp * speckle(p, scale, seed), 0, 1)[:, None]
    return linear(dark) * (1 - k) + linear(light) * k


def box(p, at, half, r):
    q = np.abs(p - np.array(at, float)) - (np.array(half, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def turned(p, at, angle, axis=1):
    """Points as seen from a frame turned by `angle` around an axis through `at`."""
    c, s = np.cos(angle), np.sin(angle)
    q = p - np.array(at, float)
    a, b = [(1, 2), (2, 0), (0, 1)][axis]
    out = q.copy()
    out[..., a], out[..., b] = c * q[..., a] + s * q[..., b], -s * q[..., a] + c * q[..., b]
    return out


class Made:
    """Several swept or flat pieces in one mesh."""
    def __init__(self):
        self.p, self.n, self.c, self.i, self.count = [], [], [], [], 0

    def add(self, p, n, c, i):
        self.p.append(p); self.n.append(n); self.c.append(np.broadcast_to(c, p.shape)); self.i.append(np.array(i) + self.count)
        self.count += len(p)

    def sweep(self, points, radii, color, sides=8, flat=(1, 1), smooth=5, twist=0.0, up=(0, 1, 0)):
        path = np.array(bend(points, smooth) if smooth else points, float)
        rad = np.interp(np.linspace(0, 1, len(path)), np.linspace(0, 1, len(radii)), radii)
        way = np.gradient(path, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-9
        across = np.cross(way[0], up)
        if np.linalg.norm(across) < 0.1:
            across = np.cross(way[0], (1, 0, 0))
        p, n = [], []
        for k in range(len(path)):
            across = across - way[k] * (across @ way[k])
            across /= np.linalg.norm(across)
            other = np.cross(way[k], across)
            for s in range(sides):
                a = 2 * np.pi * s / sides + twist * k
                p.append(path[k] + (across * np.cos(a) * flat[0] + other * np.sin(a) * flat[1]) * rad[k])
                n.append(across * np.cos(a) / flat[0] + other * np.sin(a) / flat[1])
        i = []
        for k in range(len(path) - 1):
            for s in range(sides):
                a, b, c, d = k * sides + s, k * sides + (s + 1) % sides, (k + 1) * sides + s, (k + 1) * sides + (s + 1) % sides
                i += [(a, b, c), (b, d, c)]
        first, last = len(p), len(p) + 1
        p += [path[0], path[-1]]; n += [-way[0], way[-1]]
        for s in range(sides):
            i += [(first, (s + 1) % sides, s), (last, (len(path) - 1) * sides + s, (len(path) - 1) * sides + (s + 1) % sides)]
        p, n = np.array(p), np.array(n)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        self.add(p, n, color(p) if callable(color) else linear(color), i)

    def plate(self, outline, depth, color, at=np.eye(4)):
        """A convex flat outline in x and y with a little thickness along z."""
        q = np.array(outline, float)
        if np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]) < 0:
            q = q[::-1]
        m, p, n, i = len(q), [], [], []
        for side in (1, -1):
            base = len(p)
            p += [(x, y, side * depth / 2) for x, y in q]; n += [(0, 0, side)] * m
            i += [(base, base + k, base + k + 1) if side > 0 else (base, base + k + 1, base + k) for k in range(1, m - 1)]
        for k in range(m):
            a, b = q[k], q[(k + 1) % m]
            out = np.array([b[1] - a[1], a[0] - b[0], 0]); out = out / (np.linalg.norm(out) + 1e-9)
            base = len(p)
            p += [(*a, depth / 2), (*a, -depth / 2), (*b, -depth / 2), (*b, depth / 2)]; n += [out] * 4
            i += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
        p, n = np.array(p, float) @ at[:3, :3].T + at[:3, 3], np.array(n, float) @ at[:3, :3].T
        self.add(p, n, color(p) if callable(color) else linear(color), i)

    def take(self, name, at=np.eye(4), tint=1.0):
        p, n, c, i = meshes[name]
        self.add(p @ at[:3, :3].T + at[:3, 3], n @ at[:3, :3].T, np.clip(c * tint, 0, 1), i)

    def done(self, name):
        i = np.concatenate(self.i).astype(np.uint32)
        p, n = np.concatenate(self.p), np.concatenate(self.n)
        face = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]])
        wrong = np.sum(face * n[i].sum(1), axis=1) < 0
        i[wrong] = i[wrong][:, ::-1]
        meshes[name] = (p, n, np.concatenate(self.c), i)
        print(f"{name:14}{len(i):7} triangles")


def placed(at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    m = np.eye(4)
    for axis, angle in enumerate(turn):
        a, b = [(1, 2), (2, 0), (0, 1)][axis]
        r, c, s = np.eye(4), np.cos(angle), np.sin(angle)
        r[a, a], r[a, b], r[b, a], r[b, b] = c, -s, s, c
        m = r @ m
    m[:3, :3] *= scale
    m[:3, 3] = at
    return m


# --- The bar's front: the lower jaw of a right whale, stood on its ends, with some of the baleen

ARCH = [(2.18, 0.0, 0.0), (2.34, 0.55, 0.05), (2.30, 1.25, 0.10), (2.02, 2.05, 0.16), (1.48, 2.78, 0.22), (0.78, 3.24, 0.26), (0.0, 3.42, 0.28)]


def jaw():
    path = bend(ARCH, 10)
    radii = np.interp(np.linspace(0, 1, len(path)), [0, 0.08, 0.3, 0.6, 0.9, 1], [0.185, 0.15, 0.165, 0.145, 0.10, 0.085])

    def field(p):
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        d = chain(q, path, radii, 0.02, (1, 1, 0.8))
        d = smin(d, ball(q, (2.19, 0.10, 0.02), (0.25, 0.17, 0.2)), 0.08) # The joint it swung on
        d = smin(d, ball(q, (2.40, 0.62, 0.04), (0.10, 0.24, 0.09)), 0.08)
        d = cut(d, chain(q, [(a - 0.14, b - 0.02, c + 0.09) for a, b, c in path], [0.03] * len(path), 0.02), 0.05) # Groove along the inside
        d = cut(d, box(q, (0, 3.42, 0.28), (0.007, 0.2, 0.2), 0.004), 0.01) # Two bones, which never quite meet
        return d + 0.004 * speckle(p, 26, 3) + 0.0016 * speckle(p * [1, 0.3, 1], 120, 4)

    def paint(p, n):
        c = mixed(p * [1, 0.35, 1], "#a8946a", "#ded1b0", 22, 5, 0.6)
        crack = np.clip(np.abs(speckle(p * [1.4, 0.18, 1.4], 60, 9)) * 9, 0, 1)[:, None]
        c = c * (0.62 + 0.38 * crack)
        smoke = np.clip((p[:, 1] - 2.2) / 1.6, 0, 1)[:, None] * 0.55 # Of forty years of pipes
        worn = np.exp(-((p[:, 1] - 1.12) / 0.22) ** 2)[:, None] # Where everyone leans
        return c * (1 - smoke) * (1 + 0.12 * worn)
    skin("jaw", field, (-2.65, -0.06, -0.3), (2.65, 3.7, 0.6), 0.03, 11000, paint)
    made, line = Made(), np.array(path)
    r = np.random.default_rng(4)
    for side in (-1, 1):
        for k in range(30):
            t = 0.42 + 0.575 * k / 29
            x, y, z = [np.interp(t, np.linspace(0, 1, len(line)), line[:, a]) for a in range(3)]
            long, wide = 0.34 + 0.30 * np.sin(np.pi * min(1, (k + 4) / 30)) + r.uniform(-0.03, 0.03), 0.15
            shape = [(-wide / 2, 0.05), (wide / 2, 0.05), (wide * 0.32, -long * 0.6), (-wide * 0.34, -long), (-wide * 0.5, -long * 0.55)]
            tone = r.uniform(0.75, 1.15)
            made.plate(shape, 0.008, lambda p: linear("#2b2a26") * tone, placed((side * x, y - 0.1, z), (r.normal() * 0.05, np.pi / 2 + r.normal() * 0.12, 0)))
            for _ in range(7): # The hair along its edge
                h = r.uniform(0.15, 1.0)
                s, d = r.uniform(-0.05, 0.05), r.uniform(0.05, 0.13)
                a = np.array([side * x + r.normal() * 0.004, y - 0.1 - long * h, z + wide * (0.42 - 0.08 * h) * (1 if s > 0 else 0.6)])
                made.sweep([a, a + [s * 0.3, -d * 0.6, 0.02], a + [s, -d, 0.02]], [0.0022, 0.001], "#6b6350", 3, smooth=0)
    made.done("baleen")


# --- Yojo, "a curious little deformed image with a hunch on its back"

def yojo():
    def field(p):
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        d = ball(p, (0, 0.058, 0.0), (0.050, 0.056, 0.044)) # Belly
        d = smin(d, ball(p, (0, 0.108, -0.030), (0.047, 0.040, 0.040)), 0.018) # Hunch
        head = smin(ball(p, (0, 0.142, 0.022), (0.036, 0.040, 0.035)), ball(p, (0, 0.122, 0.036), (0.030, 0.020, 0.026)), 0.012)
        d = smin(d, head, 0.008)
        d = smin(d, bar(q, (0.030, 0.022, 0.0), (0.046, 0.066, 0.046), 0.019, 0.015), 0.006) # Thighs, knees up
        d = smin(d, bar(q, (0.046, 0.066, 0.046), (0.034, 0.014, 0.052), 0.0135, 0.010), 0.004)
        d = smin(d, bar(q, (0.034, 0.008, 0.050), (0.036, 0.007, 0.072), 0.010, 0.008), 0.004)
        d = smin(d, chain(q, [(0.047, 0.110, -0.008), (0.064, 0.075, 0.010), (0.026, 0.058, 0.045)], [0.013, 0.010, 0.009], 0.004), 0.004) # Hands folded on it
        for k in range(3):
            d = cut(d, bar(q, (0.010 + k * 0.007, 0.061 - k * 0.002, 0.056), (0.026, 0.057, 0.058), 0.0011, 0.0011), 0.001)
        brow = bar(q, (0.0, 0.153, 0.057), (0.026, 0.158, 0.044), 0.0075, 0.006)
        d = smin(d, brow, 0.004)
        d = cut(d, ball(q, (0.0145, 0.1445, 0.058), (0.0088, 0.0062, 0.007)), 0.002)
        d = smin(d, ball(q, (0.0145, 0.1440, 0.0525), (0.0068, 0.0042, 0.006)), 0.0008) # Eyes half shut
        d = smin(d, bar(p, (0, 0.150, 0.058), (0, 0.130, 0.064), 0.0045, 0.0085), 0.003)
        d = cut(d, box(turned(p, (0.004, 0.131, 0.0735), 0.35, 0), (0, 0, 0.004), (0.02, 0.014, 0.005), 0.001), 0.0008) # Lately whittled
        d = cut(d, bar(q, (0.0, 0.1125, 0.066), (0.021, 0.1165, 0.056), 0.0022, 0.0016), 0.002)
        d = smin(d, bar(q, (0.036, 0.150, 0.018), (0.040, 0.126, 0.014), 0.007, 0.010), 0.002) # Long ears
        for k in range(4):
            d = cut(d, bar(p, (-0.03 + k * 0.004, 0.100 + k * 0.012, -0.072 + k * 0.003), (0.03 - k * 0.004, 0.100 + k * 0.012, -0.072 + k * 0.003), 0.0012, 0.0012), 0.0015) # Rings on his back
        d = smin(d, box(p, (0, 0.004, 0.012), (0.056, 0.005, 0.062), 0.003), 0.002)
        return d

    def paint(p, n):
        c = mixed(p, "#0d0806", "#2a1a11", 160, 2, 0.4)
        rub = np.clip(n[:, 1] * 0.5 + 0.2 + 0.3 * n[:, 2], 0, 1)[:, None]
        c = c * (1 + 1.2 * rub)
        fresh = np.exp(-np.linalg.norm((p - [0.002, 0.130, 0.070]) / [0.012, 0.012, 0.006], axis=1) ** 2)[:, None]
        return c * (1 - fresh) + linear("#7a5a3a") * fresh
    skin("yojo", field, (-0.085, -0.004, -0.085), (0.085, 0.195, 0.09), 0.0024, 9000, paint)


# --- Things to wear

def boots():
    def boot(p):
        lean = 0.02 * np.sin(p[:, 1] * 9)
        q = p - np.stack([0 * lean, 0 * lean, lean], -1)
        leg = bar(q, (0, 0.10, -0.03), (0, 0.40, -0.05), 0.052, 0.074, (0.92, 1, 1.0))
        d = smin(leg, chain(q, [(0, 0.075, -0.035), (0, 0.06, 0.06), (0, 0.045, 0.15)], [0.052, 0.050, 0.042], 0.03, (0.9, 0.9, 1)), 0.03)
        d = np.maximum(d, -(p[:, 1] - 0.012))
        d = np.maximum(d, p[:, 1] - 0.41 - 0.02 * np.sin(p[:, 0] * 30 + p[:, 2] * 14))
        d = cut(d, bar(q, (0, 0.20, -0.04), (0, 0.6, -0.055), 0.040, 0.066, (0.92, 1, 1.0)), 0.004)
        for y in (0.115, 0.145, 0.178, 0.23): # Folds of a boot that has been wet for three years
            d = d + 0.005 * np.exp(-((p[:, 1] - y - 0.12 * (p[:, 2] + 0.03) * (1 if y < 0.17 else -0.6)) / 0.008) ** 2)
        d = smin(d, box(p, (0, 0.010, 0.055), (0.043, 0.010, 0.150), 0.009), 0.003)
        d = smin(d, box(p, (0, 0.012, -0.052), (0.036, 0.013, 0.040), 0.006), 0.003)
        return d + 0.0014 * speckle(p, 70, 1)
    skin("boot", boot, (-0.09, -0.004, -0.14), (0.09, 0.44, 0.21), 0.0065, 3200, lambda p, n: mixed(p, "#120d0a", "#3a2a1e", 40, 3) * (1 + 0.8 * np.exp(-((p[:, 1] - 0.05) / 0.05) ** 2) * (p[:, 2] > 0.08))[:, None])

    def slipper(p):
        d = chain(p, [(0, 0.022, -0.085), (0, 0.022, 0.0), (0.006, 0.026, 0.09)], [0.034, 0.036, 0.036], 0.03, (1.05, 0.72, 1))
        d = np.maximum(d, -p[:, 1])
        d = cut(d, box(p, (0, 0.05, -0.05), (0.026, 0.036, 0.075), 0.02), 0.006)
        return d + 0.0012 * speckle(p, 90, 4)
    skin("slipper", slipper, (-0.06, -0.004, -0.14), (0.06, 0.07, 0.14), 0.005, 1300, lambda p, n: mixed(p, "#3a2030", "#6d3a3a", 60, 1))

    def hat(p):
        r = np.hypot(p[:, 0] * 1.06, p[:, 2])
        lean = p[:, 1]
        tall = 0.082 + 0.018 * ((lean - 0.08) / 0.1) ** 2
        d = np.maximum(r - tall, np.maximum(lean - 0.205, -lean + 0.004)) - 0.003
        brim = np.maximum(r - 0.148, np.abs(lean - 0.008 - 1.4 * np.clip(np.abs(p[:, 0]) - 0.09, 0, 1) ** 1.3) - 0.003) - 0.002
        d = smin(d, brim, 0.012)
        d = cut(d, ball(p, (0.095, 0.155, 0.05), (0.052, 0.045, 0.06)), 0.03) # From getting under the bed in it
        d = cut(d, ball(p, (-0.02, 0.222, 0.02), (0.07, 0.03, 0.06)), 0.025)
        return d + 0.0012 * speckle(p * [1, 4, 1], 90, 2)

    def nap(p, n):
        c = mixed(p * [1, 3, 1], "#1c1512", "#4a3a2e", 80, 6, 0.4)
        band = (np.abs(p[:, 1] - 0.032) < 0.014) & (np.hypot(p[:, 0], p[:, 2]) < 0.115)
        c[band] = linear("#0c0a0a")
        return c
    skin("hat", hat, (-0.16, -0.006, -0.16), (0.16, 0.225, 0.16), 0.0055, 4200, nap)

    def coat(p): # Hung on a peg by its collar, which is at the top and against the wall at z = 0
        y = p[:, 1]
        wide = np.interp(y, [-1.0, -0.6, -0.25, -0.08, 0.0], [0.245, 0.215, 0.19, 0.13, 0.055])
        deep = np.interp(y, [-1.0, -0.5, -0.1, 0.0], [0.085, 0.075, 0.062, 0.03])
        fold = 1 + (0.24 * np.sin(p[:, 0] * 44 + 1.0 + 2.5 * y) + 0.12 * np.sin(p[:, 0] * 71 + 3)) * np.clip(-y, 0, 1)
        q = np.stack([p[:, 0] / wide, (p[:, 2] - 0.075) / (deep * fold)], -1)
        d = (np.linalg.norm(q, axis=1) - 1) * np.minimum(wide, deep) * 0.7
        d = np.maximum(d, np.maximum(y - 0.0, -(y + 0.99 + 0.012 * np.sin(p[:, 0] * 25))))
        for side in (-1, 1):
            arm = chain(p, bend([(side * 0.13, -0.09, 0.075), (side * 0.215, -0.24, 0.09), (side * 0.232, -0.46, 0.105), (side * 0.215, -0.66, 0.12)], 3), np.linspace(0.062, 0.050, 10), 0.02, (0.9, 1, 0.9))
            d = smin(d, arm + 0.0022 * np.sin(y * 47 + p[:, 2] * 40 + side), 0.012)
        d = cut(d, bar(p, (0.0, -0.10, 0.155), (0.012, -1.0, 0.185), 0.008, 0.016), 0.02) # Open down the front
        collar = chain(p, [(-0.085, -0.075, 0.11), (-0.05, -0.01, 0.06), (0.05, -0.01, 0.06), (0.085, -0.075, 0.11)], [0.034, 0.030, 0.030, 0.034], 0.02, (1, 0.9, 0.8))
        d = smin(d, collar, 0.006)
        for x, at in ((0.13, -0.62), (-0.13, -0.62)):
            d = smin(d, box(p, (x, at, 0.142), (0.062, 0.030, 0.014), 0.008), 0.006)
        return d + 0.0016 * speckle(p, 60, 8)

    def cloth(p, n): # Pale, so that a tint can color it
        c = mixed(p, "#8f8f8f", "#c6c6c6", 90, 3, 0.5)
        for k in range(4):
            c[np.linalg.norm(p - [0.045, -0.2 - k * 0.14, 0.15 + k * 0.006], axis=1) < 0.018] = linear("#4a4540")
        return c
    skin("coat", coat, (-0.32, -1.04, -0.02), (0.32, 0.05, 0.24), 0.0105, 6500, cloth)

    def scarf(p):
        d = None
        for x, z, low in ((-0.05, 0.05, -0.72), (0.045, 0.065, -0.56)):
            one = chain(p, bend([(x * 0.4, 0.01, 0.04), (x, -0.2, z), (x * 1.15, low, z + 0.01)], 3), [0.055] * 7, 0.02, (1, 1, 0.42))
            d = one if d is None else smin(d, one, 0.01)
        return d + 0.004 * np.sin(p[:, 0] * 160) * 0.6 + 0.003 * speckle(p, 40, 2)
    skin("scarf", scarf, (-0.14, -0.82, -0.02), (0.14, 0.08, 0.14), 0.009, 2600, lambda p, n: mixed(p, "#8a8a8a", "#cccccc", 70, 5) * np.where(np.sin(p[:, 1] * 38)[:, None] > 0.55, [0.45, 0.5, 0.6], 1.0))

    def mat(p): # "a large door mat, ornamented at the edges with little tinkling tags"
        sag = 0.016 * np.sin(p[:, 0] * 8 + 1) * np.cos(p[:, 2] * 9)
        hair = speckle(p * [1, 0.3, 1], 210, 3)
        d = box(p, (0, 0.034, 0), (0.46, 0.022, 0.34), 0.02) + sag * 0.8
        d = cut(d, box(p, (0, 0.03, 0), (0.13, 0.08, 0.014), 0.01), 0.01)
        return (d - 0.007 * hair) * 0.75
    skin("mat", mat, (-0.52, -0.02, -0.4), (0.52, 0.1, 0.4), 0.0115, 9000, lambda p, n: mixed(p, "#2e2519", "#7a6847", 170, 3, 0.7))
    made, r = Made(), np.random.default_rng(2)
    made.take("mat")
    for k in range(64): # The tags: quills, stained
        t = k / 64 * 4
        side, f = int(t), (t % 1) * 2 - 1
        x, z, a = [(f * 0.45, 0.335, 0), (0.455, f * 0.33, np.pi / 2), (f * 0.45, -0.335, np.pi), (-0.455, f * 0.33, -np.pi / 2)][side]
        c, s = np.sin(a), np.cos(a)
        made.sweep([(x, 0.03, z), (x + c * 0.03, 0.022, z + s * 0.03), (x + c * 0.062 + r.normal() * 0.006, 0.009, z + s * 0.062 + r.normal() * 0.006)], [0.0026, 0.0038, 0.0012], ["#8e2f22", "#c9b88c", "#39536a"][k % 3], 5, smooth=0)
    made.done("mat")


# --- Queequeg's pipe, which is also a tomahawk, his harpoon's head, his bag and hammock

def pipe():
    made = Made()
    wood = lambda p: mixed(p * [0.3, 1, 1], "#3b2213", "#7a4a27", 120, 2, 0.6)
    made.sweep([(-0.25, 0, 0), (-0.235, 0, 0), (-0.1, 0.002, 0), (0.12, -0.002, 0), (0.20, 0, 0)], [0.0055, 0.0075, 0.0105, 0.012, 0.0125], wood, 12)
    made.sweep([(-0.272, 0, 0), (-0.248, 0, 0)], [0.005, 0.0065], "#d2c6a4", 10, smooth=0)
    for x in (-0.17, -0.155, -0.02, 0.0, 0.02, 0.115): # Bindings and brass
        made.sweep([(x, 0, 0), (x + 0.006, 0, 0)], [0.0135, 0.0135], "#9a7a3e" if x in (-0.02, 0.0, 0.02) else "#7e2f25", 12, smooth=0)
    r = np.random.default_rng(1)
    for k in range(9): # A tuft of horsehair, dyed
        a = r.uniform(0, 6.28)
        made.sweep([(-0.16, -0.008, 0), (-0.16 + r.normal() * 0.01, -0.05, np.cos(a) * 0.012), (-0.155 + r.normal() * 0.02, -0.105 - r.uniform(0, 0.03), np.cos(a) * 0.02)], [0.002, 0.0016, 0.0006], "#7e2f25", 4)

    def head(p):
        d = bar(p, (0.165, 0.0, 0), (0.200, 0.0, 0), 0.0195, 0.0195)

        wide = 0.013 + 0.30 * np.clip(-p[:, 1] - 0.02, 0, 0.12) ** 1.15
        thick = np.interp(-p[:, 1], [0.0, 0.03, 0.118], [0.012, 0.0085, 0.0012])
        blade = np.maximum(np.maximum(np.abs(p[:, 0] - 0.1825) - wide, np.abs(p[:, 2]) - thick), np.abs(p[:, 1] + 0.062) - 0.060 + 6 * (p[:, 0] - 0.1825) ** 2)
        d = smin(d, blade * 0.8, 0.006)
        d = smin(d, bar(p, (0.1825, 0.015, 0), (0.1825, 0.040, 0), 0.009, 0.0085), 0.004)
        bowl = chain(p, [(0.1825, 0.045, 0), (0.1825, 0.075, 0), (0.1825, 0.088, 0)], [0.012, 0.0165, 0.0145], 0.004)
        d = smin(d, bowl, 0.004)
        d = np.maximum(d, p[:, 1] - 0.094)
        d = cut(d, bar(p, (0.1825, 0.070, 0), (0.1825, 0.12, 0), 0.0105, 0.0115), 0.001)
        for y in (0.047, 0.052):
            d = cut(d, np.hypot(np.hypot(p[:, 0] - 0.1825, p[:, 2]) - 0.0145, p[:, 1] - y) - 0.0012, 0.001)
        return cut(d, bar(p, (0.1, 0, 0), (0.25, 0, 0), 0.0115, 0.0115), 0.001)

    def iron(p, n):
        c = mixed(p, "#2b2a2a", "#54504a", 130, 7)
        edge = np.clip((-p[:, 1] - 0.095) / 0.02, 0, 1)[:, None]
        ash = ((p[:, 1] > 0.066) & (np.hypot(p[:, 0] - 0.1825, p[:, 2]) < 0.0105))[:, None]
        return np.where(ash, linear("#5a4a40"), c * (1 - edge) + linear("#a8a49a") * edge)
    skin("pipe_head", head, (0.13, -0.135, -0.03), (0.235, 0.10, 0.03), 0.0028, 4200, iron)
    made.take("pipe_head")
    del meshes["pipe_head"]
    made.done("pipe")


BLADE = [(0.0, 0.15), (0.026, 0.045), (0.034, 0.0), (0.012, 0.022), (0.006, 0.0), (-0.006, 0.0), (-0.012, 0.022), (-0.034, 0.0), (-0.026, 0.045)]


def iron_head(made, at, edge="#b9b6ac", scale=1.0):
    """The head of a harpoon: an arrow with long, straight, sharp edges."""
    for part in ([(0, 0.15), (0.026, 0.045), (0.034, 0.0), (0.010, 0.024), (0, 0.03)], [(0, 0.15), (-0.026, 0.045), (-0.034, 0.0), (-0.010, 0.024), (0, 0.03)]):
        made.plate([(x * scale, y * scale) for x, y in part], 0.007 * scale, edge, at)
        made.plate([(x * scale * 0.72, (0.03 + (y - 0.03) * 0.72) * scale) for x, y in part], 0.0115 * scale, "#4a4844", at)


def harpoon():
    """Upright, on the butt of its pole."""
    made = Made()
    pole = lambda p: mixed(p * [1, 0.12, 1], "#4a3018", "#8a6238", 160, 2, 0.6)
    made.sweep([(0, 0, 0), (0.004, 0.6, 0), (-0.003, 1.2, 0.002), (0, 1.62, 0)], [0.017, 0.0185, 0.018, 0.016], pole, 10, smooth=3)
    made.sweep([(0, 1.50, 0), (0, 1.60, 0), (0, 1.66, 0), (0, 2.12, 0), (0, 2.29, 0)], [0.0215, 0.0215, 0.012, 0.0085, 0.0085], lambda p: mixed(p, "#2a2826", "#56524c", 60, 1), 10, smooth=0)
    for k in range(9): # Tarred line, wound on where the iron joins the pole
        made.sweep([(np.cos(a) * 0.0215, 1.40 + k * 0.011 + a / 6.283 * 0.011, np.sin(a) * 0.0215) for a in np.linspace(0, 6.283, 10)], [0.0052, 0.0052], "#3a2f20", 5, smooth=0)
    iron_head(made, placed((0, 2.27, 0)))
    made.done("harpoon")
    made = Made()
    made.sweep([(0, -0.24, 0), (0, 0.03, 0)], [0.0095, 0.0085], "#3f3c38", 9, smooth=0)
    iron_head(made, placed())
    made.done("harpoon_iron")
    made = Made()
    leather = "#4a2f1c" # The sheath
    made.plate([(0.0, 0.165), (0.034, 0.05), (0.041, -0.012), (-0.041, -0.012), (-0.034, 0.05)], 0.018, leather)
    for k in range(7):
        made.plate([(0.026 - k * 0.0034, 0.02 + k * 0.021), (0.030 - k * 0.0034, 0.022 + k * 0.021), (0.029 - k * 0.0034, 0.031 + k * 0.021), (0.025 - k * 0.0034, 0.029 + k * 0.021)], 0.0195, "#b59a68")
    made.done("sheath")


def bag():
    def sack(p):
        y = p[:, 1]
        wide = np.interp(y, [0, 0.08, 0.3, 0.55, 0.70, 0.76, 0.80, 0.88], [0.17, 0.205, 0.20, 0.19, 0.12, 0.045, 0.050, 0.085])
        a = np.arctan2(p[:, 2], p[:, 0])
        fold = 1 + 0.05 * np.sin(a * 5 + y * 7) + np.clip((y - 0.5) * 0.9, 0, 0.3) * np.sin(a * 11)
        d = (np.hypot(p[:, 0], p[:, 2]) - wide * fold) * 0.75
        d = np.maximum(d, np.maximum(-y + 0.004, y - 0.86))
        d = smin(d, ball(p, (0.13, 0.30, 0.10), (0.10, 0.09, 0.09)), 0.05) # Something with corners
        d = smin(d, ball(p, (-0.13, 0.16, 0.09), (0.09, 0.12, 0.09)), 0.05)
        return d + 0.0025 * speckle(p, 45, 3)

    def paint(p, n):
        c = mixed(p, "#6e6248", "#a39674", 26, 3, 0.5)
        c = c * (0.6 + 0.4 * np.clip(p[:, 1] / 0.25, 0, 1))[:, None]
        c[(np.abs(p[:, 1] - 0.765) < 0.017)] = linear("#8f7a55")
        return c
    skin("bag", sack, (-0.3, -0.01, -0.3), (0.3, 0.9, 0.3), 0.0135, 4500, paint)

    def roll(p):
        d = chain(p, bend([(-0.62, 0.10, 0.02), (-0.3, 0.115, -0.015), (0.05, 0.11, 0.01), (0.34, 0.115, -0.01), (0.62, 0.10, 0.0)], 3), [0.055, 0.092, 0.105, 0.11, 0.115, 0.115, 0.112, 0.115, 0.11, 0.105, 0.105, 0.09, 0.055], 0.04)
        for k in range(7): # Seven turns of lashing, as the navy likes it
            d = d + 0.013 * np.exp(-((p[:, 0] + 0.48 - k * 0.16) / 0.014) ** 2)
        return np.maximum(d + 0.003 * speckle(p, 40, 6), -p[:, 1] + 0.004)
    skin("hammock", roll, (-0.72, -0.01, -0.16), (0.72, 0.26, 0.16), 0.0125, 3200, lambda p, n: mixed(p, "#7d7458", "#b3a888", 40, 3))
    made = Made()
    made.take("hammock")
    for k in range(7):
        x = -0.48 + k * 0.16
        wide = 0.098 if k in (0, 6) else 0.110
        made.sweep([(x + 0.006 * np.sin(a), 0.112 + np.cos(a) * wide * 0.98, np.sin(a) * wide) for a in np.linspace(0, 6.283, 14)], [0.0062, 0.0062], "#8f7a55", 5, smooth=0)
    for s in (-1, 1): # The clews
        for k in range(5):
            made.sweep([(s * 0.60, 0.10, 0), (s * 0.68, 0.09, (k - 2) * 0.012), (s * (0.78 + k * 0.01), 0.012, (k - 2) * 0.035)], [0.004, 0.003], "#8f7a55", 4)
    made.done("hammock")


# --- The trophies of the entry. Each lies along its longest side, flat to a wall at z = 0

def trophies():
    wood = lambda dark, light, seed: lambda p: mixed(p * [0.25, 1, 1], dark, light, 90, seed, 0.6)
    tooth = lambda p: mixed(p, "#b8a67c", "#e3d9bd", 90, 3)
    iron = lambda p: mixed(p, "#2c2320", "#6a4a34", 70, 5, 0.7)

    def lashing(made, x, r, turns, color="#8a7a58"):
        for k in range(turns):
            made.sweep([(x + k * 0.009 + a / 6.283 * 0.009, np.cos(a) * r, 0.045 + np.sin(a) * r) for a in np.linspace(0, 6.283, 9)], [0.0042, 0.0042], color, 4, smooth=0)

    made = Made() # A club edged with sharks' teeth
    made.sweep([(-0.55, 0, 0.045), (-0.3, 0, 0.045), (0.1, 0, 0.045), (0.45, 0, 0.045), (0.62, 0, 0.045)], [0.017, 0.016, 0.030, 0.044, 0.022], wood("#2e1a0e", "#5f3c20", 1), 12, (1, 0.55), up=(0, 0, 1))
    for k in range(17):
        x = -0.02 + k * 0.036
        r = np.interp(x, [-0.05, 0.1, 0.45, 0.62], [0.022, 0.029, 0.043, 0.024])
        for side in (-1, 1):
            made.plate([(x - 0.017, side * (r - 0.006)), (x + 0.017, side * (r - 0.006)), (x + 0.004, side * (r + 0.036))], 0.006, tooth, placed((0, 0, 0.045)))
    lashing(made, -0.50, 0.021, 9); lashing(made, -0.06, 0.026, 4)
    made.sweep([(-0.54, 0, 0.045), (-0.60, -0.03, 0.05), (-0.57, -0.085, 0.05), (-0.52, -0.05, 0.05), (-0.54, 0, 0.05)], [0.004, 0.004], "#8a7a58", 5)
    made.done("club_teeth")

    def paddle(p): # A broad carved club
        x = p[:, 0]
        half = np.interp(x, [-0.6, -0.55, -0.1, 0.12, 0.42, 0.60, 0.66], [0.026, 0.019, 0.022, 0.055, 0.098, 0.105, 0.05])
        thick = np.interp(x, [-0.6, 0.0, 0.3, 0.66], [0.017, 0.018, 0.014, 0.010])
        d = np.maximum(np.maximum(np.abs(p[:, 1]) - half, np.abs(p[:, 2] - 0.03) - thick * np.sqrt(np.clip(1 - (p[:, 1] / (half + 0.004)) ** 2, 0.05, 1))), np.abs(x - 0.03) - 0.63) * 0.7
        carve = np.minimum(np.abs(np.sin(x * 60 + np.abs(p[:, 1]) * 60)), np.abs(np.sin(p[:, 1] * 75)))
        zone = np.clip((x - 0.10) * 12, 0, 1) * np.clip((0.60 - x) * 20, 0, 1)
        return d + 0.0032 * np.exp(-(carve / 0.22) ** 2) * zone - 0.002
    skin("club_carved", paddle, (-0.64, -0.13, -0.0), (0.7, 0.13, 0.065), 0.0062, 8500, lambda p, n: mixed(p * [0.3, 1, 1], "#3a1d10", "#74411f", 70, 8))

    made = Made() # "one was sickle-shaped, with a vast handle sweeping round"
    made.sweep([(-1.15, -0.30, 0.05), (-0.7, -0.24, 0.05), (-0.2, -0.05, 0.05), (0.25, 0.10, 0.05), (0.62, 0.12, 0.05)], [0.021, 0.020, 0.021, 0.024, 0.020], wood("#2c1c10", "#6b4a2a", 4), 12, up=(0, 0, 1))
    arc = [(0.60 + 0.50 * np.sin(a), 0.12 - 0.44 * (1 - np.cos(a)) * 1.25) for a in np.linspace(0, 2.35, 26)]
    for k in range(25):
        (ax, ay), (bx, by) = arc[k], arc[k + 1]
        t0, t1 = k / 25, (k + 1) / 25
        wide = lambda t: 0.066 * (1 - t ** 1.7) + 0.003
        cx, cy = 0.60, -0.30
        inner = lambda x, y, t: (x + (cx - x) * wide(t) / 0.48, y + (cy - y) * wide(t) / 0.48)
        made.plate([(ax, ay), (bx, by), inner(bx, by, t1), inner(ax, ay, t0)], 0.007, iron, placed((0, 0, 0.05)))
        if k > 1:
            inn = inner(ax, ay, t0), inner(bx, by, t1)
            made.plate([inn[0], inn[1], ((inn[1][0] * 0.97 + cx * 0.03), (inn[1][1] * 0.97 + cy * 0.03)), ((inn[0][0] * 0.97 + cx * 0.03), (inn[0][1] * 0.97 + cy * 0.03))], 0.002, "#8d8a80", placed((0, 0, 0.05)))
    for k in range(10):
        made.sweep([(0.50 + k * 0.012 + a / 6.283 * 0.012, 0.115 + np.cos(a) * 0.026, 0.05 + np.sin(a) * 0.026) for a in np.linspace(0, 6.283, 9)], [0.0055, 0.0055], "#8a7a58", 4, smooth=0)
    made.done("sickle")

    made = Made() # A spear with a tuft below its head
    made.sweep([(-1.2, 0, 0.04), (0, 0.006, 0.04), (0.95, 0, 0.04)], [0.013, 0.016, 0.013], wood("#3a2412", "#7c5530", 6), 9)
    made.plate([(0.92, -0.014), (0.98, -0.034), (1.10, -0.030), (1.32, 0.0), (1.10, 0.030), (0.98, 0.034), (0.92, 0.014)], 0.010, lambda p: mixed(p, "#3a2a18", "#94754a", 60, 2), placed((0, 0, 0.04)))
    r = np.random.default_rng(9)
    for k in range(60):
        a, l = r.uniform(0, 6.283), r.uniform(0.10, 0.17)
        x = 0.86 + r.uniform(-0.05, 0.05)
        out = np.array([-0.35, np.cos(a) * 0.55 - 0.35, 0.25 + np.sin(a) * 0.45])
        s = np.array([x, np.cos(a) * 0.012, 0.045 + np.sin(a) * 0.012])
        made.sweep([s, s + out * l * 0.6, s + out * l + [0, -0.03, 0]], [0.0035, 0.0028, 0.0008], ["#1a1310", "#2b1e16", "#54201a"][k % 3], 4, smooth=0)
    lashing(made, 0.80, 0.017, 13, "#a8925e")
    made.done("spear")

    made = Made() # "this once long lance, now wildly elbowed"
    made.sweep([(-0.95, 0.10, 0.04), (-0.25, 0.06, 0.04), (0.05, 0.03, 0.04)], [0.018, 0.019, 0.017], wood("#33241a", "#6e543a", 7), 9)
    made.sweep([(-0.03, 0.033, 0.04), (0.22, 0.02, 0.04), (0.42, 0.14, 0.05), (0.47, 0.30, 0.06), (0.60, 0.33, 0.05), (0.72, 0.18, 0.04), (0.98, 0.10, 0.04)], [0.013, 0.0095, 0.008, 0.008, 0.008, 0.0075, 0.007], iron, 8)
    made.plate([(0, -0.018), (0.05, -0.036), (0.14, -0.018), (0.17, 0), (0.14, 0.018), (0.05, 0.036), (0, 0.018)], 0.008, iron, placed((0.95, 0.108, 0.04), (0, 0, -0.29)))
    made.done("lance")

    made = Made() # "that harpoon—so like a corkscrew now"
    made.sweep([(-0.62, 0, 0.055), (-0.2, 0, 0.055)] , [0.012, 0.010], iron, 8, smooth=0)
    turns = np.linspace(0, 4.1 * 2 * np.pi, 90)
    made.sweep([(-0.2 + 0.013 * a * 1.6, 0.052 * np.sin(a) * min(1, a / 3), 0.055 + 0.030 * (1 - np.cos(a)) * min(1, a / 3) - 0.0) for a in turns], [0.0095, 0.008], iron, 7, smooth=0)
    end = (-0.2 + 0.013 * turns[-1] * 1.6, 0.052 * np.sin(turns[-1]), 0.055 + 0.030 * (1 - np.cos(turns[-1])))
    iron_head(made, placed((end[0] - 0.005, end[1], end[2]), (0, 0, -np.pi / 2 + 0.5)), "#6a5240", 1.1)
    made.sweep([(-0.66, 0, 0.055), (-0.52, 0, 0.055)], [0.021, 0.015], iron, 9, smooth=0)
    made.done("corkscrew")


# --- Beds and the table

def bedding():
    def pillow(p):
        q = np.abs(p - [0, 0.085, 0])
        puff = 0.085 * (np.clip(1 - (q[:, 0] / 0.44) ** 3.4, 0, 1) * np.clip(1 - (q[:, 2] / 0.24) ** 3.2, 0, 1)) ** 0.42
        d = np.maximum((q[:, 1] - puff), np.maximum(q[:, 0] - 0.44, q[:, 2] - 0.24)) * 0.55
        return cut(d, ball(p, (0.03, 0.225, 0.0), (0.24, 0.10, 0.16)), 0.05) + 0.0035 * np.sin(p[:, 0] * 22 + p[:, 2] * 15) * np.sin(p[:, 2] * 26)
    skin("pillow", pillow, (-0.47, -0.02, -0.27), (0.47, 0.2, 0.27), 0.0125, 2600, lambda p, n: mixed(p, "#a39a82", "#cfc6ac", 24, 2, 0.4))

    def spread(slept):
        def field(p): # From x = 0 (the pillows) to 1.9 (the foot), 2.16 wide
            x, y, z = p[:, 0], p[:, 1], p[:, 2]
            lump = 0.018 * speckle(p * [1, 0, 1], 5, 4) + 0.010 * speckle(p * [1, 0, 1], 13, 6)
            for side in (-1, 1): # Two hollows, worn by every pair of harpooneers since
                lump = lump - 0.055 * np.exp(-((z - side * 0.44) / 0.27) ** 2) * np.exp(-((x - 0.85) / 0.85) ** 4)
            if slept:
                lump = lump + 0.085 * np.exp(-((z - 0.44 + 0.12 * np.sin(x * 4)) / 0.16) ** 2) * np.exp(-((x - 1.15) / 0.5) ** 4) + 0.02 * np.sin(x * 16 + z * 9) * np.exp(-(z - 0.4) ** 2 / 0.2)
            start = 0.0 if not slept else 0.10 + 0.36 * np.exp(-((z - 0.52) / 0.34) ** 2)
            top = 0.60 + lump
            half = 1.115 + (0.020 * np.sin(x * 21 + 1) + 0.012 * np.sin(x * 37)) * np.clip((0.58 - y) / 0.25, 0, 1)
            foot = 1.96 + (0.018 * np.sin(z * 19) + 0.012 * np.sin(z * 33 + 1)) * np.clip((0.58 - y) / 0.25, 0, 1)
            q = np.stack([np.abs(x - (foot + start) / 2) - (foot - start) / 2 + 0.07, y - top + 0.07, np.abs(z) - half + 0.07], -1)
            outer = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.07
            low = 0.235 + 0.018 * np.sin(x * 5 + z * 7)
            d = np.maximum(outer, low - y)
            inner = np.stack([np.abs(x - (foot + start - 0.4) / 2) - (foot - start + 0.4) / 2 + 0.035 + 0.05, y - top + 0.045 + 0.05, np.abs(z) - half + 0.035 + 0.05], -1)
            inside = np.linalg.norm(np.maximum(inner, 0), axis=1) + np.minimum(inner.max(1), 0) - 0.05
            d = np.maximum(d, -np.maximum(inside, y - top + 0.05))
            hem = bar(np.stack([x, y, np.clip(z, -9, 9)], -1), (0, 0, 0), (0, 0, 1e-6), 0, 0) * 0 + 1
            fold = np.hypot(x - start - 0.05, (y - top - 0.004) * 1.2) - 0.045 # Turned down along its edge
            fold = np.maximum(fold, np.abs(z) - half + 0.04)
            return smin(d, np.minimum(fold, hem), 0.02) * 0.8
        return field
    for name, slept in (("cover", False), ("cover_slept", True)):
        skin(name, spread(slept), (-0.06, 0.18, -1.24), (2.08, 0.80, 1.24), 0.031, 9000, "#ffffff")

    def arm(p): # A sleeve of the same patchwork, with a hand to it, thrown over whoever is in the bed
        d = chain(p, bend([(0.02, 0.10, -0.62), (0.0, 0.17, -0.36), (0.10, 0.175, -0.10), (0.05, 0.12, 0.16), (0.02, 0.105, 0.30)], 4), np.interp(np.linspace(0, 1, 17), [0, 0.3, 0.55, 0.85, 1], [0.098, 0.088, 0.070, 0.050, 0.047]), 0.05, (1, 0.8, 1))
        palm = ball(p, (0.015, 0.093, 0.375), (0.056, 0.030, 0.062))
        d = smin(d, palm, 0.03)
        for k, (x, long) in enumerate(((-0.045, 0.085), (-0.012, 0.10), (0.022, 0.095), (0.052, 0.075))):
            d = smin(d, chain(p, [(x + 0.012, 0.095, 0.42), (x + 0.010, 0.088, 0.42 + long * 0.55), (x + 0.004, 0.066, 0.42 + long)], [0.0155, 0.0145, 0.012], 0.01), 0.008)
        d = smin(d, chain(p, [(0.055, 0.09, 0.345), (0.088, 0.08, 0.385), (0.098, 0.066, 0.425)], [0.018, 0.016, 0.012], 0.01), 0.01)
        return d + 0.003 * np.sin(p[:, 2] * 50 + p[:, 0] * 20) * np.clip(-p[:, 2] + 0.2, 0, 1)
    skin("arm", arm, (-0.16, 0.02, -0.78), (0.24, 0.30, 0.56), 0.0095, 7000, "#ffffff")

    skin("dumpling", lambda p: ball(p, (0, 0.026, 0), (0.036, 0.027, 0.034)) + 0.0035 * speckle(p, 75, 2), (-0.05, -0.01, -0.05), (0.05, 0.065, 0.05), 0.005, 420, lambda p, n: mixed(p, "#b49a6a", "#ddcfa8", 70, 1))
    skin("steak", lambda p: np.maximum(ball(p, (0.0, 0.008, 0), (0.095, 0.034, 0.062)), np.abs(p[:, 1] - 0.010) - 0.010 - 0.002 * speckle(p, 60, 3)), (-0.11, -0.006, -0.08), (0.11, 0.04, 0.08), 0.005, 900, lambda p, n: mixed(p, "#3a1410", "#7d3a2a", 70, 4) * (1 + 1.8 * (np.hypot(p[:, 0] / 0.095, p[:, 2] / 0.062) > 0.86))[:, None])

    def log(p):
        a = np.arctan2(p[:, 1] - 0.06, p[:, 2])
        bark = 0.004 * np.sin(a * 13 + 3 * np.sin(p[:, 0] * 9)) + 0.004 * speckle(p * [0.4, 1, 1], 60, 2)
        return np.maximum(np.hypot(p[:, 1] - 0.06, p[:, 2] + 0.008 * np.sin(p[:, 0] * 7)) - 0.058 + bark, np.abs(p[:, 0]) - 0.29) * 0.8
    skin("log", log, (-0.31, -0.01, -0.08), (0.31, 0.14, 0.08), 0.0095, 1300, lambda p, n: np.where((np.abs(n[:, 0]) > 0.8)[:, None], mixed(p, "#7a5c3a", "#b08a58", 150, 1), mixed(p * [0.3, 1, 1], "#2a1e16", "#6a5644", 60, 5)))

    r, made = np.random.default_rng(6), Made() # What the plane took off
    for k in range(46):
        x, z = r.normal(0, 0.20), r.normal(0, 0.085)
        lift = 0.035 * np.exp(-(x / 0.16) ** 2 - (z / 0.07) ** 2) * r.uniform(0.2, 1)
        a, turns, rad = r.uniform(0, 6.283), r.uniform(1.2, 2.8), r.uniform(0.010, 0.019)
        pts, long = [], r.uniform(0.02, 0.07)
        for t in np.linspace(0, turns * 6.283, 14):
            u, v, w = np.cos(t) * rad * (1 - 0.03 * t), np.sin(t) * rad * (1 - 0.03 * t) + rad + lift, (t / (turns * 6.283) - 0.5) * long
            pts.append((x + u * np.cos(a) - w * np.sin(a), v + 0.002, z + u * np.sin(a) + w * np.cos(a)))
        made.sweep(pts, [0.0085, 0.0085], ["#c9a86c", "#dcc18c", "#b8935a"][k % 3], 4, (0.12, 1.0), smooth=0, up=(-np.sin(a), 0, np.cos(a)))
    made.done("shavings")


def teeth():
    """A tooth to engrave, with room for a picture on its front. It stands on its root."""
    rows, sides, p, n, uv = 18, 24, [], [], []
    for k in range(rows + 1):
        t = k / rows
        r = 0.031 * (1 - t ** 2.6) ** 0.5 * (0.9 + 0.1 * np.cos(t * 3)) + 0.0004
        mid = np.array([0.030 * t ** 2, 0.15 * t, 0])
        for s in range(sides + 1):
            a = 2 * np.pi * s / sides
            way = np.array([np.sin(a), 0, np.cos(a)])
            p.append(mid + way * r * [1, 1, 0.72]); n.append(way * [1, 1, 1 / 0.72] + [0, 0.25 * t + 0.03, 0])
            across = 0.5 + 0.5 * np.sin(a) if np.cos(a) >= 0 else 0.5 + 0.5 * np.sin(a)
            uv.append((0.05 + across * 0.9 if np.cos(a) >= -0.05 else 0.02, 1.04 - t * 1.12))
    i = []
    for k in range(rows):
        for s in range(sides):
            a, b, c, d = k * (sides + 1) + s, k * (sides + 1) + s + 1, (k + 1) * (sides + 1) + s, (k + 1) * (sides + 1) + s + 1
            i += [(a, b, c), (b, d, c)]
    p, n = np.array(p), np.array(n)
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    meshes["tooth"] = (p, n, np.ones((len(p), 3)), np.array(i, np.uint32))
    wraps["tooth"] = np.clip(np.array(uv), 0.01, 0.99)

    def hull(p):
        x = p[:, 0]
        half = 0.030 * np.clip(1 - np.abs(x / 0.125) ** 2.6, 0, 1) ** 0.6
        keel = 0.030 + 0.012 * (x / 0.125) ** 4 * np.sign(1)
        d = np.maximum(np.abs(p[:, 2]) - half * np.sqrt(np.clip((p[:, 1] - 0.02) / 0.034, 0, 1)), np.maximum(p[:, 1] - 0.052 - 0.010 * (x / 0.12) ** 2, 0.022 - p[:, 1])) * 0.6
        return d - 0.001
    skin("bone_ship", hull, (-0.14, 0.01, -0.04), (0.14, 0.075, 0.04), 0.0036, 1500, lambda p, n: mixed(p, "#b5a37a", "#dfd3b4", 60, 1) * np.where(np.abs(p[:, 1:2] - 0.046) < 0.0035, 0.35, 1.0))
    made = Made()
    made.take("bone_ship")
    ivory = "#d8cba8"
    for x, tall in ((-0.062, 0.15), (0.0, 0.17), (0.062, 0.14)):
        made.sweep([(x, 0.045, 0), (x - 0.004, 0.05 + tall, 0)], [0.0022, 0.0009], ivory, 5, smooth=0)
        for f in (0.35, 0.6, 0.82):
            w = 0.040 * (1.15 - f * 0.6)
            made.sweep([(x, 0.05 + tall * f, -w), (x, 0.05 + tall * f, w)], [0.0011, 0.0011], ivory, 4, smooth=0)
        for s in (-1, 1):
            for e in (-0.014, 0.0, 0.014):
                made.sweep([(x + e, 0.054, s * 0.026), (x - 0.002, 0.05 + tall * 0.6, 0)], [0.0005, 0.0005], "#5a4a34", 3, smooth=0)
    made.sweep([(0.115, 0.055, 0), (0.175, 0.078, 0)], [0.0018, 0.0009], ivory, 5, smooth=0)
    for x in (-0.05, 0.05):
        made.sweep([(x, 0, -0.03), (x, 0.03, -0.012)], [0.0025, 0.0025], "#3a2616", 5, smooth=0); made.sweep([(x, 0, 0.03), (x, 0.03, 0.012)], [0.0025, 0.0025], "#3a2616", 5, smooth=0)
    made.done("bone_ship")


def white():
    """What goes by the bedroom window: a brow like a wall, and one small eye. It faces +x."""
    def field(p):
        d = ball(p, (-1.35, 0.1, -0.5), (1.45, 1.9, 3.6))
        d = smin(d, ball(p, (-0.10, -0.42, 0.55), (0.13, 0.10, 0.16)), 0.16)
        d = cut(d, ball(p, (0.075, -0.44, 0.55), (0.07, 0.028, 0.055)), 0.02)
        d = smin(d, ball(p, (0.0, -0.44, 0.55), (0.045, 0.035, 0.04)), 0.004)
        away = np.linalg.norm((p - [0, -0.44, 0.55]) * [1, 1.7, 1], axis=1)
        d = d + 0.010 * np.sin(away * 62) * np.exp(-(away / 0.30) ** 2) # Old wrinkles
        long = p[:, 1] * 1.0 + 0.22 * p[:, 2]
        d = d + 0.0035 * np.sin(long * 30 + 2 * np.sin(p[:, 2] * 3)) * np.clip(1 - np.exp(-(away / 0.45) ** 2), 0, 1)
        for a, b in (((0.2, 0.75, -0.7), (0.15, -0.1, 0.05)), ((0.2, 0.5, 0.6), (0.15, 0.15, 1.2)), ((0.2, -0.9, -0.5), (0.1, -0.75, 0.5))):
            d = cut(d, bar(p, a, b, 0.012, 0.006), 0.03)
        return d

    def paint(p, n):
        c = mixed(p, "#b9bcb6", "#e6e6dc", 9, 3, 0.4)
        eye = np.linalg.norm(p - [0.03, -0.44, 0.55], axis=1) < 0.040
        c[eye] = linear("#15100c")
        return c
    skin("white", field, (-0.75, -1.5, -1.9), (0.25, 1.7, 1.9), 0.033, 11000, paint)


def write():
    blob, views, accessors, nodes, shapes = b"", [], [], [], []

    def put(data, kind, component, target=34962, box=False, normal=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob += raw
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind}
        if normal:
            entry["normalized"] = True
        if box:
            entry["min"], entry["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    for name, (p, n, c, i) in meshes.items():
        parts = {"POSITION": put(p.astype("<f4"), "VEC3", 5126, box=True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126)}
        if name in wraps:
            parts["TEXCOORD_0"] = put(wraps[name].astype("<f4"), "VEC2", 5126)
        parts["COLOR_0"] = put((np.hstack([np.clip(c, 0, 1), np.ones((len(c), 1))]) * 65535 + 0.5).astype("<u2"), "VEC4", 5123, normal=True)
        shapes.append({"name": name, "primitives": [{"attributes": parts, "indices": put(i.reshape(-1).astype("<u4"), "SCALAR", 5125, 34963)}]})
        nodes.append({"name": name, "mesh": len(shapes) - 1})
    blob += b"\0" * (-len(blob) % 4)
    head = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                       "nodes": nodes, "meshes": shapes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"{OUT.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    for make in (jaw, yojo, boots, pipe, harpoon, bag, trophies, bedding, teeth, white):
        make()
    write()
