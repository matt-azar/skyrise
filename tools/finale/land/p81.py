#!/usr/bin/env python3
"""81, the terrace of the envious: a bare ledge under a wall of folded stone, broken in the middle into
slabs that stand on stumps over the drop. The plan is in tools/finale/p81_plan.py.

  tools/finale/land/p81.py [near low far slabs places]
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from p81_plan import *
from rock import *
from rock import _march

KEYS = [Key(SUN, 90, 0.10, True), Key(FILL, 24, 0.6, True)]
SEA = -60.0
SLABS = Slabs()
POOLS = [(0.6, 15.6, 2.1, 1.3, 1.571), (5.0, 21.6, 1.3, 0.8, -0.5), (1.2, 32.6, 0.8, 0.5, 1.0), (0.4, -43.6, 1.4, 0.85, 0.2)] # x, z, half length, half width, turn.
STONE = (2.6, -40.0) # Aglaurus is in it. Also in p81_voices.gd.
CANTOS = [(0.3, 38.0), (6.9, 9.2), (2.5, -35.2)] # Level places for the canto stones. Also in purgatorio_81.py.


def floor(x, z):
    """The ground of the terrace. It is level at the break."""
    p = np.column_stack([x, x * 0, z])
    calm = np.clip(np.maximum(z - 5.5, -31.5 - z) / 6, 0, 1)
    y = calm * (0.16 * noise(p, 7.0, 81, 2) + 0.05 * noise(p, 1.4, 82, 2)) + 0.012 * noise(p, 0.5, 83, 2)
    for px, pz, long, wide, turn_ in POOLS:
        y = y - (0.34 if long > 2 else 0.22) * np.clip(1.25 - _pool(x, z, px, pz, long, wide, turn_), 0, 1) ** 0.7
    for gx, gz, way in ((*GATE_BACK, -1), (*GATE_ON, 1), *((a, b, 0) for a, b in CANTOS)): # Level before the gates.
        near = np.clip(1.6 - np.hypot(x - gx, z - gz - way) / 3, 0, 1)
        y = y * (1 - near)
    return y


def _pool(x, z, px, pz, long, wide, turn_):
    a, b = x - px, z - pz
    u, v = a * np.cos(turn_) + b * np.sin(turn_), b * np.cos(turn_) - a * np.sin(turn_)
    around = np.arctan2(v, u)
    return np.hypot(u / long, v / wide) + 0.12 * np.sin(around * 3 + px) + 0.07 * np.sin(around * 5 + pz)


def beds(x, y, z):
    """Which bed of the stone a point is in, and how far up in it, from 0 to 1. The same as in p81_stone.gdshader."""
    layer = (y + x * 0.06 + 0.75 * np.sin(z * 0.16 + y * 0.05) + 0.25 * np.sin(z * 0.47 + 1.0)) / 1.9
    return np.floor(layer), layer - np.floor(layer)


def mountain(p, fine=True):
    x, y, z = p.T
    foot, edge = cliff(z), rim(z)
    up, down = np.maximum(y, 0), np.maximum(-y, 0)
    # The wall leans back in great steps, with folds that sweep through it.
    fold = 1.5 * np.sin(z * 0.16 + y * 0.10 + 1.2 * np.sin(z * 0.07)) + 0.8 * np.sin(z * 0.37 - y * 0.21 + 2)
    lean = 0.17 * up + 2.4 * np.maximum(np.floor((up + 1.2 * noise(np.column_stack([z * 0, z * 0, z]), 16, 7, 2)) / 13), 0) + np.clip((up - 1.8) / 5, 0, 1) * (fold - 0.6)
    if fine: # Each bed stands out by its own amount, with a worn edge above and a shadow below.
        which, into = beds(x, y, z)
        out = np.sin(which * 12.9898) * 43758.55
        out = 0.62 * (out - np.floor(out) - 0.5) + 0.16 * np.sin(z * 0.9 + which * 2.0)
        split = np.abs(((z + which * 1.7 + 0.3 * np.sin(y * 3)) / 2.7) % 1 - 0.5) # Upright joints, not in line from bed to bed.
        lean = lean - out * np.clip((y - 0.9) / 2.0, 0.25, 1) + 0.30 * np.clip((into - 0.78) / 0.22, 0, 1) ** 2 + 0.24 * np.clip((0.12 - into) / 0.12, 0, 1) + 0.2 * np.clip((0.045 - split) / 0.045, 0, 1) * np.clip((y - 0.5) / 2, 0, 1)
    wall = (x - (foot - lean)) * 0.94
    land = SLABS.into_land(np.column_stack([x, z])) if fine else np.where((z < BREAK[0]) & (z > BREAK[1]), -3.0, 3.0)
    # The drop: steep, then a slope of fallen stone, down into the sea.
    out = edge + 0.30 * down + 0.012 * down ** 2 + 1.6 * np.sin(z * 0.2 + down * 0.09) * np.clip(down / 10, 0, 1)
    side = np.maximum((x - out) * 0.9, -land - 0.55 * np.maximum(down - 1.2, 0))
    if fine:
        side = np.where((z < BREAK[0] + 3) & (z > BREAK[1] - 3), np.maximum(side, -land + 0.13 + 0.08 * noise(p, 0.7, 55, 2)), side)
    if not fine:
        return np.minimum(rough(p, wall, 2.2, 11, 3, 4, beds=6), rough(p, np.maximum(y - 0.0, side), 2.0, 9, 5, 4))
    amount = 0.30 + 0.6 * np.clip((y - 1.7) / 3, 0, 1)
    wall = wall + (rough(p, wall, 0.75, 3.4, 3, 5) - wall) * amount
    rims = rough(p, side, 0.55, 2.6, 11, 4, beds=1.2)
    top = y - floor(x, z)
    d = np.minimum(wall, np.maximum(top, rims))
    # A stump of the old wall, about as tall as a person.
    sx, sz = STONE
    near = (np.abs(x - sx) < 3) & (np.abs(z - sz) < 3) & (y < 4)
    q = p[near]
    d[near] = np.minimum(d[near], rough(q, np.maximum(box(np.column_stack([(q[:, 0] - sx) * 0.94 + (q[:, 2] - sz) * 0.34 - 0.10 * q[:, 1], q[:, 1], (q[:, 2] - sz) * 0.94 - (q[:, 0] - sx) * 0.34]), (-0.66, -0.6, -0.48), (0.66, 2.6, 0.48), 0.12), (q[:, 1] - 2.15 + 0.55 * (q[:, 0] - sx)) * 0.85), 0.22, 0.9, 71, 4, beds=0.7))
    # Stones that came down, along the foot of the wall and on the rim.
    for i in range(46):
        own = np.random.default_rng(500 + i)
        sz = own.uniform(5.5, 38) if i % 3 else own.uniform(-46, -31.5)
        r = own.uniform(0.26, 0.42) if i % 7 else own.uniform(0.45, 0.8)
        sx = float(rim(sz)) - own.uniform(0.2, 1.6) if i % 7 == 0 else own.uniform(float(cliff(sz)) + 2.4, float(rim(sz)) - 0.4)
        if i % 7 and np.min(np.hypot(SLABS.line[:, 0] - sx, SLABS.line[:, 1] - sz)) < 1.1 or any(np.hypot(sx - a, sz - b) < 1.6 for a, b in CANTOS) or any(np.hypot(sx - q[0], sz - q[1]) < q[2] + 0.5 for q in POOLS):
            continue
        near = (np.abs(x - sx) < 2) & (np.abs(z - sz) < 2) & (np.abs(y) < 2)
        if near.any():
            q = p[near] - [sx, float(floor(np.array([sx]), np.array([sz]))[0]) + r * 0.25, sz]
            a = own.uniform(0, 6)
            q = np.column_stack([q[:, 0] * np.cos(a) - q[:, 2] * np.sin(a), q[:, 1] - q[:, 0] * own.uniform(-0.3, 0.3), q[:, 0] * np.sin(a) + q[:, 2] * np.cos(a)])
            d[near] = np.minimum(d[near], rough(q, box(q, (-r, -r * 0.7, -r * 0.75), (r, r * 0.6, r * 0.75), r * 0.25), r * 0.35, r * 1.6, i, 3))
    return d


def ends(p, d):
    """The spurs of the mountain that close the terrace at both ends, with a gate in each."""
    x, y, z = p.T
    for (gx, gz), way, seed in ((GATE_BACK, 1, 61), (GATE_ON, -1, 62)):
        deep = (z - gz) * way # Behind the face of the spur, away from the terrace.
        up = np.maximum(y, 0)
        spur = np.maximum(-(deep - 0.4 - 0.22 * up), (x - (rim(np.array([gz]))[0] + 1.4 - 0.62 * up)) * 0.85)
        spur = np.maximum(spur, -8 - y)
        d = np.minimum(d, rough(p, spur, 0.9, 3.8, seed, 4, beds=1.9))
        d = gate_rock(p, d, (gx, gz), 180 if way > 0 else 0, 0.0, wide=3.6, tall=5.2, seed=seed)
    return d


def stumps(p):
    """What the slabs stand on: thin worn pillars that go down into the mist."""
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for n, i in enumerate(np.flatnonzero(SLABS.present)):
        sx, sz = SLABS.seeds[i]
        own = np.random.default_rng(900 + n)
        lean = own.uniform(-0.05, 0.05, 2)
        near = np.hypot(x - sx, z - sz) < 4.2
        q = p[near]
        down = np.maximum(-q[:, 1], 0)
        thin, r = own.uniform(0.34, 0.6), own.uniform(0.85, 1.05)
        size = np.interp(down, [0.5, 1.6, 5, 12, 34], [r, thin + 0.18, thin, thin + 0.45, thin + 1.7])
        pillar = np.maximum((np.hypot(q[:, 0] - sx - lean[0] * down, q[:, 2] - sz - lean[1] * down) - size) * 0.9, q[:, 1] + 0.62)
        d[near] = join(d[near], pillar, k=0.7)
    return rough(p, d, 0.42, 1.9, 21, 4, beds=0.9)


def soften(name, reach=0.30):
    """Evens out the painted light and the normals of a carved model. On long thin triangles they would show as fur along the ledges."""
    from scipy.spatial import cKDTree
    path = ROOT / f"art/models/finale_rock/{name}.glb"
    raw = bytearray(path.read_bytes())
    size = int.from_bytes(raw[12:16], "little")
    head, start = json.loads(raw[20:20 + size]), 28 + size
    read = lambda i, kind, n: np.ndarray((head["accessors"][i]["count"], n), kind, raw, start + head["bufferViews"][head["accessors"][i]["bufferView"]]["byteOffset"])
    parts = [m["primitives"][0]["attributes"] for m in head["meshes"] if "COLOR_0" in m["primitives"][0]["attributes"]]
    v, n = (np.concatenate([read(q[id_], "<f4", 3) for q in parts]) for id_ in ("POSITION", "NORMAL"))
    paint = [read(q["COLOR_0"], "<u2", 4) for q in parts]
    old = np.concatenate(paint)[:, :3].astype(float)
    total, weight = old.copy(), np.ones(len(v))
    pairs = cKDTree(v).query_pairs(reach, output_type="ndarray")
    a, b = pairs.T
    w = np.exp(-((v[a] - v[b]) ** 2).sum(1) / (reach * 0.55) ** 2) * np.clip((n[a] * n[b]).sum(1) * 1.5, 0.05, 1)
    for i, j in ((a, b), (b, a)):
        weight += np.bincount(i, w, len(v))
        for k in range(3):
            total[:, k] += np.bincount(i, w * old[j, k], len(v))
    near = np.exp(-((v[a] - v[b]) ** 2).sum(1) / (reach * 0.35) ** 2) * ((n[a] * n[b]).sum(1) > 0.2)
    smooth = n + np.column_stack([np.bincount(a, near * n[b, k], len(v)) + np.bincount(b, near * n[a, k], len(v)) for k in range(3)])
    smooth = (smooth / np.linalg.norm(smooth, axis=1, keepdims=True)).astype("<f4")
    new, at = np.round(total / weight[:, None]).astype("<u2"), 0
    for part, q in zip(parts, paint):
        q[:, :3] = new[at:at + len(q)]
        read(part["NORMAL"], "<f4", 3)[:] = smooth[at:at + len(q)]
        at += len(q)
    path.write_bytes(raw)
    print(name, "softened,", len(v), "points")


def slab_shape(p, i):
    """One slab: the top is level, the edges are broken, and it is thicker in the middle."""
    x, y, z = p.T
    edge = SLABS.inside(i, np.column_stack([x, z])) + 0.12
    own = np.random.default_rng(i)
    edge = edge + own.uniform(-0.04, 0.10) + 0.13 * noise(p, 0.9, i, 3) + 0.10 * np.maximum(-y - 0.12, 0)
    under_ = -y - 0.52 - own.uniform(0, 0.2) - 0.22 * np.clip(-edge, 0, 1) + 0.12 * noise(p, 0.5, i + 5, 2)
    a = own.uniform(0, 6.28)
    across = (x - SLABS.seeds[i][0]) * np.cos(a) + (z - SLABS.seeds[i][1]) * np.sin(a) + 0.18 * noise(p, 0.8, i + 3, 3)
    crack = np.clip(1 - np.abs(across - own.uniform(-0.5, 0.5)) / 0.035, 0, 1) * 0.07 * (own.random() < 0.6)
    step = 0.05 * np.clip((np.abs(across + own.uniform(0.2, 0.7)) - 0.62) / 0.05, 0, 1) # Where a thin layer has come off.
    top = y + own.uniform(0, 0.015) - 0.028 * noise(p, 0.8, i + 7, 3) + crack + step
    side = rough(p, np.maximum(edge, under_), 0.10, 0.5, i + 9, 3, beds=0.35)
    return -join(-top, -side, k=0.07)


def place(p, fine=True):
    d = ends(p, mountain(p, fine))
    if fine:
        near = (p[:, 2] < BREAK[0] + 4) & (p[:, 2] > BREAK[1] - 4) & (p[:, 1] < 0.6)
        if near.any():
            d[near] = np.minimum(d[near], stumps(p[near]))
    return d


def with_slabs(p):
    """Everything, for the light."""
    d = place(p)
    near = (p[:, 1] > -1.6) & (p[:, 1] < 0.8) & (p[:, 2] < BREAK[0] + 3) & (p[:, 2] > BREAK[1] - 3)
    if near.any():
        q = p[near]
        xz = q[:, [0, 2]]
        which = SLABS.tree.query(xz)[1]
        top = np.where(SLABS.present[which], np.maximum(np.abs(q[:, 1] + 0.35) - 0.35, 0), 9.0)
        d[near] = np.minimum(d[near], top)
    return d


def far(p):
    """The rest of the mountain, for the distance. Where the near pieces are, it is sunk behind them."""
    x, y, z = p.T
    d = mountain(p, False)
    # It goes on past the spurs, and other buttresses go down to the sea.
    for bx, bz, wide, high in ((8, -112, 15, 34), (-10, -165, 22, 62), (4, 118, 17, 26)):
        ridge = np.maximum(np.hypot((z - bz) * 1.0, np.maximum(x - bx, 0) * 0.55) - wide * np.clip(1 - (y - SEA) / (high - SEA), 0, 1.0) ** 0.8, y - high)
        d = join(d, rough(p, ridge * 0.8, 2.6, 13, int(wide), 4, beds=6), k=4)
    # The terrace below, where the proud go.
    below = np.maximum(y + 47.5, x - (rim(z) + 40))
    d = join(d, rough(p, below, 1.6, 8, 77, 4), k=1.5)
    inside = box(p, (-20, -31, -54), (31, 12.5, 46), 1.0)
    return d + np.clip(-inside * 1.6, 0, 5.0)


def slabs(faces=800, cell=0.085):
    """A mesh for each slab, about its own middle, because they can fall."""
    import fast_simplification
    from skimage.measure import marching_cubes
    parts = []
    for i in np.flatnonzero(SLABS.present):
        corners, middle = SLABS.cell(i), SLABS.seeds[i]
        low = np.array([corners[:, 0].min() - 0.3, -1.35, corners[:, 1].min() - 0.3])
        count = np.ceil((np.array([corners[:, 0].max() + 0.3, 0.2, corners[:, 1].max() + 0.3]) - low) / cell).astype(int) + 1
        grid = np.stack(np.meshgrid(*[low[k] + np.arange(count[k]) * cell for k in range(3)], indexing="ij"), -1).reshape(-1, 3)
        shape = lambda p: slab_shape(p, i)
        v, f, _, _ = marching_cubes(shape(grid).reshape(count), 0.0)
        v, f = (v * cell + low).astype(np.float32), f[:, ::-1].astype(np.int32)
        a, b, c = (v[f[:, k]] for k in range(3))
        out = np.cross(b - a, c - a)
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
        if (shape((a + b + c) / 3 + out * 0.03) < shape((a + b + c) / 3 - out * 0.03)).mean() > 0.5:
            f = f[:, ::-1]
        v, f = fast_simplification.simplify(v, f, target_reduction=max(0, 1 - faces / len(f)), agg=4)
        v, f = split_long(v, f, 0.45)
        e = 0.04
        n = np.column_stack([shape(v + np.eye(3)[k] * e) - shape(v - np.eye(3)[k] * e) for k in range(3)])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        open_ = np.ones(len(v))
        for reach, amount in ((0.25, 0.22), (0.7, 0.26), (1.8, 0.28)):
            open_ -= amount * np.clip(1 - np.minimum(place(v + n * reach), SLABS_ONLY(v + n * reach, i)) / reach, 0, 1)
        color = np.ones((len(v), 4))
        color[:, 0] = np.clip(open_, 0.05, 1)
        for k, key in enumerate(KEYS):
            way = np.broadcast_to(np.array(key.at) / np.linalg.norm(key.at), v.shape)
            seen = np.zeros(len(v))
            on = (n * way).sum(1) > -0.25
            seen[on] = _march(lambda p: np.minimum(place(p), SLABS_ONLY(p, i)), v[on] + n[on] * 0.08, way[on], np.full(on.sum(), key.reach), key.size)
            color[:, 1 + k] = seen
        color[:, 3] = grass(v, n)
        parts.append((f"slab_{i}", v - [middle[0], 0, middle[1]], n, color, f))
    print("p81_slabs:", len(parts), "slabs,", sum(len(q[4]) for q in parts), "triangles,", write("p81_slabs", parts) // 1024, "KB")


def SLABS_ONLY(p, but):
    """The other slabs as plain plates, to shade this one."""
    d = np.full(len(p), 9.0)
    near = (p[:, 1] > -1.8) & (p[:, 1] < 1.0)
    if near.any():
        q = p[near]
        which = SLABS.tree.query(q[:, [0, 2]])[1]
        d[near] = np.where(SLABS.present[which] & (which != but), np.maximum(np.abs(q[:, 1] + 0.35) - 0.35, 0.0), 9.0)
    return d


def grass(p, n):
    """0 where thin grass has found earth: in hollows, along the foot of the wall and under ledges."""
    x, y, z = p.T
    much = 0.55 * noise(p, 3.6, 91, 3) + 0.35 * noise(p, 0.9, 92, 2) + 0.25 * np.exp(-np.abs(x - cliff(z) - 1.2)) * (np.abs(y) < 1) - 0.12
    for q in POOLS:
        much += 0.35 * np.exp(-((_pool(x, z, *q) - 1.25) / 0.25) ** 2) * (np.abs(y) < 1)
        much -= 1.0 * (_pool(x, z, *q) < 1.02) * (np.abs(y) < 1)
    much -= 0.25 * ((z < BREAK[0]) & (z > BREAK[1]))
    return 1 - np.clip(much * 3, 0, 1) * np.clip((n[:, 1] - 0.55) * 4, 0, 1)


# The people. Each is [figure, x, y, z, yaw, size], seated with the back to the wall.
ROW = ["bowed", "leans_l", "holds_r", "prays", "back", "leans_r", "holds_l", "turns", "sapia", "leans_l", "holds_l", "begs", "leans_r", "holds_r", "bowed", "back", "prays", "leans_l", "turns", "holds_r", "begs"]


def people():
    made, own = [], np.random.default_rng(13)
    runs = [(35.6, 4.9, 0), (-32.4, -45.6, 5)]
    for start, stop, first in runs:
        z, k = start, first
        while z > stop:
            kind = ROW[k % len(ROW)]
            made.append([kind, z])
            # Leaning ones sit close to whoever holds them, and small gaps part the groups.
            z -= own.uniform(0.60, 0.72) if k % 6 != 5 else own.uniform(0.95, 1.5)
            k += 1
    sapia = min((m for m in made if m[1] > 0 and m[0] != "sapia"), key=lambda m: abs(m[1] - 14.6))
    for m in made:
        if m[0] == "sapia":
            m[0] = "holds_l"
    sapia[0] = "sapia"
    reaches = min((m for m in made if m[1] > 0), key=lambda m: abs(m[1] - 9.2))
    reaches[0] = "reaches"
    result = []
    for kind, z in made:
        tries = float(cliff(z)) + np.arange(1.7, -4, -0.04) # Not from farther out, where the fallen stones are.
        p = np.column_stack([tries, np.full(len(tries), 0.75), np.full(len(tries), z)])
        x = max(tries[np.argmax(ends(p, mountain(p)) < 0)], tries[np.argmax(ends(p + [0, -0.4, 0], mountain(p + [0, -0.4, 0])) < 0)] - 0.12)
        if x > cliff(z) + 0.9:
            continue # The wall bulges, and nobody can lean on it.
        ahead = 0.62 if kind == "sapia" else 0.40
        slope = float(cliff(z - 0.6) - cliff(z + 0.6)) / 1.2
        yaw = 90 - np.degrees(np.arctan(slope)) * 0.7 + own.uniform(-9, 9)
        x += ahead + own.uniform(-0.04, 0.05)
        y = float(floor(np.array([x]), np.array([z]))[0])
        result.append([kind, round(float(x), 3), round(y - 0.02, 3), round(float(z), 3), round(yaw, 1), round(own.uniform(0.95, 1.05), 3)])
    return result


def shades(p):
    """The people as plain shapes, so that the ground and wall are darker about them."""
    d = np.full(len(p), 9.0)
    low = p[:, 1] < 2
    for kind, x, y, z, yaw, size in PEOPLE:
        near = low & (np.abs(p[:, 0] - x) < 3) & (np.abs(p[:, 2] - z) < 3)
        if near.any():
            q = p[near] - [x, y, z]
            d[near] = np.minimum(d[near], np.linalg.norm(q * [1, 0.62, 1] - [0, 0.2, 0], axis=1) - 0.36)
    return d


PEOPLE = []


def pool_level(px, pz, long, wide, turn_):
    """A little under the lowest place of its rim."""
    a = np.linspace(0, 6.28, 40)
    x, z = px + 1.3 * (long * np.cos(a) * np.cos(turn_) - wide * np.sin(a) * np.sin(turn_)), pz + 1.3 * (long * np.cos(a) * np.sin(turn_) + wide * np.sin(a) * np.cos(turn_))
    return round(float(np.percentile(floor(x, z), 12)) - 0.045, 3)


def places():
    """Where things stand, for the floor's Python and the game."""
    own = np.random.default_rng(3)
    tufts = []
    x, z = own.uniform(-10, 13, 60000), own.uniform(-47, 39, 60000)
    ok = (x > cliff(z) + 0.4) & (x < rim(z) - 0.15) & (SLABS.into_land(np.column_stack([x, z])) > 0.4)
    x, z = x[ok], z[ok]
    y = floor(x, z)
    p = np.column_stack([x, y, z])
    g = 1 - grass(p, np.tile([0, 1.0, 0], (len(p), 1)))
    keep = (own.random(len(p)) < g * 0.9) & (np.array([np.min([_pool(np.array([a]), np.array([b]), *q)[0] for q in POOLS]) for a, b in zip(x, z)]) > 1.15)
    p = p[keep]
    d = place(p + [0, 0.12, 0])
    p = p[d > 0.03][:3400]
    line = np.min(np.hypot(p[:, None, 0] - SLABS.line[None, :, 0], p[:, None, 2] - SLABS.line[None, :, 1]), axis=1)
    p = p[line > 0.35]
    data = {"people": PEOPLE, "tufts": np.round(p, 2).tolist(), "line": np.round(SLABS.line, 3).tolist(),
            "slabs": [{"id": int(i), "at": np.round(SLABS.seeds[i], 3).tolist(), "safe": bool(SLABS.safe[i]), "cell": np.round(SLABS.cell(i) - SLABS.seeds[i], 3).tolist(),
                       **({"edge": np.round(SLABS.edge(i), 3).tolist()} if SLABS.safe[i] else {})} for i in np.flatnonzero(SLABS.present)],
            "pools": [[*q, pool_level(*q)] for q in POOLS], "break": list(BREAK), "shore": [np.round(c, 3).tolist() for c in SLABS.shore()]}
    path = ROOT / "data/finale/p81.json"
    path.write_text(json.dumps(data) + "\n")
    print(len(PEOPLE), "people,", len(p), "tufts,", len(data["slabs"]), "slabs")


if __name__ == "__main__":
    asked = sys.argv[1:]
    want = lambda name: not asked or name in asked
    PEOPLE = people()
    if want("places"):
        places()
    if want("near"):
        carve("p81", place, ((-17, -6.5, -56), (16.5, 13, 46.5)), cell=0.22, keys=KEYS, faces=230000, solid=52000, paint=grass, stands=shades, longest=0.55, crumbs=400)
        soften("p81")
    if want("low"):
        carve("p81_low", place, ((-17, -32, -55), (32, -6.3, 47)), cell=0.5, keys=KEYS, faces=22000, solid=300, crumbs=300)
    if want("far"):
        carve("p81_far", far, ((-95, SEA - 3, -190), (62, 120, 150)), cell=1.7, keys=KEYS, faces=34000, solid=300, chunk=60, paint=grass, crumbs=300)
    if want("slabs"):
        slabs()
