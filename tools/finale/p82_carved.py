#!/usr/bin/env python3
"""The bench and the bell's frame of level 82, cut in marble and worn round by hands and weather.

    python3 tools/finale/p82_carved.py

It writes art/models/finale_rock/p82_bench.glb and p82_bell.glb. Red in the points' colors is how open a place is."""
import numpy as np
from rock import box, join, noise, tube, write


def scroll(u, v, at, size, turns=2.2):
    """How deep the groove of a spiral is on the side of a scroll."""
    a, r = np.arctan2(v - at[1], u - at[0]), np.hypot(u - at[0], v - at[1])
    into = np.abs(((r / size * turns - a / (2 * np.pi)) % 1.0) - 0.5) * 2
    return np.clip((0.45 - into) / 0.45, 0, 1) * (r < size * 0.92) * (r > size * 0.14)


def worn(p, d, seed, chip=0.02):
    d = d + noise(p, 0.5, seed, 3) * 0.006 + noise(p, 0.07, seed + 1, 2) * 0.0016
    return np.maximum(d, -(d + chip * (0.35 - 3.4 * np.clip(noise(p, 0.34, seed + 2, 3) - 0.22, 0, 1))) - 0.03 - 0.2)


def bench(p):
    x, y, z = p.T
    dip = 0.022 * (np.exp(-((np.abs(x) - 0.40) / 0.24) ** 2)) * np.clip(1 - (z / 0.30) ** 2, 0, 1) # Where people sat.
    seat = box(p + np.column_stack([0 * x, dip, 0 * x]), (-0.88, 0.395, -0.27), (0.88, 0.485, 0.27), 0.022)
    under = box(p, (-0.82, 0.355, -0.225), (0.82, 0.41, 0.225), 0.02) # The molding beneath it, a hollow and a round.
    rail = box(p, (-0.60, 0.275, -0.045), (0.60, 0.37, 0.045), 0.015)
    # A wave runs along its edge.
    wave = np.abs(y - 0.437 - 0.016 * np.sin(x * 36)) - 0.007
    seat += 0.010 * np.clip(1 - wave / 0.006, 0, 1) * (np.abs(z) > 0.245) * (np.abs(x) < 0.83)
    legs = np.full(len(p), 9.0)
    for side in (-1, 1):
        half = 0.150 + 0.075 * np.cos((y - 0.02) / 0.34 * 2 * np.pi)
        slab = np.maximum(np.maximum(np.abs(z) - half, np.abs(x - side * 0.62) - 0.075), np.maximum(y - 0.37, -0.05 - y))
        rolls = np.minimum(np.hypot(np.abs(z) - 0.165, y - 0.30), np.hypot(np.abs(z) - 0.175, y - 0.075)) - 0.070
        rolls = np.maximum(rolls, np.abs(x - side * 0.62) - 0.088)
        leg = join(slab, rolls, k=0.03)
        flank = np.abs(np.abs(x - side * 0.62) - 0.088) < 0.03
        leg = leg + flank * 0.013 * (scroll(np.abs(z), y, (0.165, 0.30), 0.070) + scroll(np.abs(z), y, (0.175, 0.075), 0.070))
        # A leaf on its end.
        leg = leg + 0.010 * (np.abs(x - side * 0.62) < 0.06) * np.clip(np.cos((x - side * 0.62) * 105) * 0.5 + 0.2, 0, 1) * (np.abs(y - 0.185) < 0.09)
        legs = np.minimum(legs, np.minimum(leg, box(p, (side * 0.62 - 0.13, -0.05, -0.27), (side * 0.62 + 0.13, 0.035, 0.27), 0.012)))
    return worn(p, join(seat, under, rail, legs, k=0.018), 3)


def bell(p):
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for side in (-1, 1):
        u, w = x, z - side * 0.62
        q = np.column_stack([u, y, w])
        base = np.minimum(box(q, (-0.20, -0.1, -0.23), (0.20, 0.16, 0.23), 0.012), box(q, (-0.165, 0.1, -0.19), (0.165, 0.21, 0.19), 0.03))
        r, a = np.hypot(u, w), np.arctan2(w, u)
        swell = 0.128 - 0.022 * np.clip((y - 0.2) / 1.9, 0, 1) ** 1.6
        shaft = r - swell + 0.0085 * np.abs(np.sin(a * 8)) ** 0.7 * np.clip((y - 0.36) * 14, 0, 1) * np.clip((2.02 - y) * 14, 0, 1)
        shaft = np.maximum(shaft, np.maximum(y - 2.16, 0.1 - y))
        rings = np.minimum(np.hypot(r - 0.125, y - 0.245), np.hypot(r - 0.112, y - 2.055) + 0.012) - 0.030
        cap = np.maximum(np.maximum(np.abs(w) - 0.17, np.abs(u) - 0.125), np.abs(y - 2.175) - 0.05)
        rolls = np.maximum(np.hypot(np.abs(w) - 0.165, y - 2.155) - 0.070, np.abs(u) - 0.135)
        rolls += 0.013 * scroll(np.abs(w), y, (0.165, 2.155), 0.070) * (np.abs(u) > 0.10)
        top = box(q, (-0.165, 2.225, -0.20), (0.165, 2.285, 0.20), 0.012)
        d = np.minimum(d, join(base, shaft, rings, cap, rolls, top, k=0.012))
    beam = box(p, (-0.135, 2.28, -0.92), (0.135, 2.50, 0.92), 0.012)
    # Three steps in its face, and a row of teeth under the cornice.
    beam += 0.012 * ((y > 2.28) & (y < 2.35)) * (np.abs(x) > 0.10)
    teeth = np.maximum(np.maximum(np.abs(((z / 0.075) % 1.0) - 0.5) * 0.075 - 0.024, np.abs(x) - 0.165), np.maximum(np.abs(y - 2.525) - 0.03, np.abs(z) - 0.93))
    cornice = np.minimum(box(p, (-0.21, 2.55, -1.02), (0.21, 2.60, 1.02), 0.012), box(p, (-0.13, 2.49, -0.93), (0.13, 2.56, 0.93)))
    high = 2.60 + 0.30 * (1 - np.abs(z) / 1.02)
    gable = np.maximum(np.maximum(y - high, 2.58 - y) * 0.95, np.abs(x) - 0.12)
    edge = np.maximum(np.maximum(np.abs(y - high) - 0.028, np.abs(x) - 0.20), np.abs(z) - 1.03) * 0.95
    # In the gable a dove's branch in a round shield.
    r = np.hypot(z, y - 2.70)
    shield = np.maximum(np.abs(r - 0.085) - 0.010, np.abs(x) - 0.138)
    leaves = np.maximum(np.maximum(np.abs(y - 2.70 - 0.4 * z) - 0.022 * np.abs(np.sin(z * 75)) - 0.004, r - 0.07), np.abs(x) - 0.133)
    d = join(d, beam, teeth, cornice, gable, edge, shield, leaves, k=0.008)
    return worn(p, d, 11)


def cut(name, place, low, high, cell, faces):
    import fast_simplification
    from skimage.measure import marching_cubes
    axes = [np.arange(a, b + cell, cell) for a, b in zip(low, high)]
    shape = [len(a) for a in axes]
    field = np.empty(shape, np.float32)
    for i, at in enumerate(axes[0]):
        yy, zz = np.meshgrid(axes[1], axes[2], indexing="ij")
        field[i] = place(np.column_stack([np.full(yy.size, at), yy.ravel(), zz.ravel()])).reshape(yy.shape)
    v, f, _, _ = marching_cubes(field, 0.0, spacing=(cell,) * 3)
    v = v + np.array(low)
    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=faces, agg=4)
    n = np.column_stack([place(v + e) - place(v - e) for e in np.eye(3) * cell * 0.8])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    turned = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (np.sum(turned * n[f[:, 0]], axis=1) > 0).mean() < 0.5:
        f = f[:, ::-1]
    open_ = np.ones(len(v))
    for reach in (0.015, 0.04, 0.10, 0.2):
        open_ *= 0.45 + 0.55 * np.clip(place(v + n * reach) / reach, 0, 1)
    c = np.ones((len(v), 4))
    c[:, 0] = np.clip(open_ * (0.55 + 0.45 * np.clip(v[:, 1] / 0.25, 0, 1)), 0.05, 1)
    print(name, len(f), "triangles,", write(name, [(name, v, n, c, f)]) // 1024, "KB")


if __name__ == "__main__":
    cut("p82_bench", bench, (-0.95, -0.02, -0.33), (0.95, 0.53, 0.33), 0.008, 16000)
    cut("p82_bell", bell, (-0.26, -0.02, -1.1), (0.26, 2.98, 1.1), 0.010, 22000)
