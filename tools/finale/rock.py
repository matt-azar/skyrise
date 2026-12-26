"""Carves the land of the finale: caves, cliffs, shafts and shells, with their light painted in.

A place is written as a function that takes points (n, 3) and gives how far each is from the nearest rock:
positive in the open, negative inside the rock. Put such functions together with the helpers here,
and call `carve()`. It makes art/models/finale_rock/<name>.glb, in the same coordinates as the
floor (x east, y up from the floor's 0, z south), for the prop kind `finale_ground`.

  def place(p):
      cave = -tube(p, [(0, 3, 0), (20, 3, -6)], 5)        # Open inside, so turned round.
      return rough(p, cave, 0.6, 3.0)                       # Lumps of 0.6 m, about 3 m wide.

  carve("b11", place, ((-30, -2, -30), (30, 25, 30)), cell=0.3,
        keys=[Key((0, 20, 0), 40), Key((12, 2, 5), 14)], faces=60000)

The light is worked out here and kept in the points' colors, so these levels need no bake: red is how
open a point is, green and blue how much of the first and second key light reaches it, with soft
shadows. The colors and strengths belong to the level (`finale_ground`'s `set`) and can change
while the game runs. Live lamps come on top.

Needs numpy, scipy, scikit-image, trimesh and fast-simplification, and land/d88.py also meshoptimizer.
"""
import json
import struct
from dataclasses import dataclass
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]


# Shapes. All give distances: negative inside, positive outside.

def sphere(p, at, r):
    return np.linalg.norm(p - np.array(at, float), axis=1) - r


def box(p, low, high, soft=0.0):
    low, high = np.array(low, float), np.array(high, float)
    d = np.abs(p - (low + high) / 2) - (high - low) / 2 + soft
    return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - soft


def tube(p, path, r):
    """A round bar along a path. `r` is one radius, or one for each point."""
    path = np.array(path, float)
    r = np.broadcast_to(np.array(r, float), len(path))
    best = np.full(len(p), 1e9)
    for a, b, ra, rb in zip(path[:-1], path[1:], r[:-1], r[1:]):
        ab = b - a
        t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
        best = np.minimum(best, np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t))
    return best


def column(p, x, z, r, low=-1e3, high=1e3):
    flat = np.hypot(p[:, 0] - x, p[:, 2] - z) - r
    return np.maximum(flat, np.maximum(low - p[:, 1], p[:, 1] - high))


def under(p, height):
    """The ground below a height, which may be a number or an array worked out from p."""
    return p[:, 1] - height


def join(*parts, k=0.0):
    """All of them together, melted into one another by k meters."""
    result = parts[0]
    for other in parts[1:]:
        if k > 0:
            h = np.clip(0.5 + 0.5 * (other - result) / k, 0, 1)
            result = other + (result - other) * h - k * h * (1 - h)
        else:
            result = np.minimum(result, other)
    return result


def cut(a, b, k=0.0):
    """a without b."""
    return -join(-a, b, k=k)


def meet(a, b):
    return np.maximum(a, b)


def _hash(i, seed):
    h = (i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise(p, wide=1.0, seed=0, octaves=3):
    """Smooth lumps from -1 to 1, about `wide` meters across, with finer ones on them."""
    total, strength, whole = np.zeros(len(p)), 1.0, 0.0
    for o in range(octaves):
        q = p / wide * 2 ** o + o * 17.3
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        value = np.zeros(len(p))
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    value += w * _hash(i + [dx, dy, dz], seed + o)
        total += (value * 2 - 1) * strength
        whole += strength
        strength *= 0.5
    return total / whole


def rough(p, d, high, wide, seed=0, octaves=4, beds=0.0):
    """Breaks a smooth surface up into lumps. `beds` adds level layers, as in sandstone or slate."""
    near = np.abs(d) < high * 3 + 1
    if near.any():
        q = p[near]
        lump = noise(q, wide, seed, octaves)
        # Ridges read as broken rock, where plain noise reads as clay.
        lump = lump * 0.45 + (0.5 - np.abs(noise(q, wide * 0.7, seed + 9, octaves))) * 0.9
        if beds:
            layer = (q[:, 1] + noise(q, wide * 2, seed + 5, 2) * 0.8) / beds
            lump = lump + (np.abs(layer - np.floor(layer) - 0.5) * 2 - 0.5) * 0.35
        d = d.copy()
        d[near] += lump * high
    return d


def flat_floor(p, d, open_, y, soft=0.5):
    """Levels the ground at y wherever open_ (a distance, negative inside) says, so that it can be walked on."""
    ground = p[:, 1] - y
    amount = np.clip(0.5 - open_ / soft, 0, 1) * (np.abs(p[:, 1] - y) < 2.2)
    return d * (1 - amount) + np.minimum(ground, np.maximum(d, ground)) * amount


def gate_rock(p, d, at, yaw, y=0.0, wide=2.8, tall=4.8, deep=3.4, seed=0):
    """Rock for a gate to stand in, so that it is a doorway and not a piece of scenery. The same `at`,
    `yaw` and `y` as in `gate()` of finale_kit.py, and its `guards` need `wide` 3.4 to stand before it."""
    a = np.radians(yaw)
    x, z = p[:, 0] - at[0], p[:, 2] - at[1]
    q = np.column_stack([x * np.cos(a) - z * np.sin(a), p[:, 1] - y, x * np.sin(a) + z * np.cos(a)])
    mass = rough(q, box(q, (-wide, -1.0, -deep), (wide, tall, -0.1), 0.5), 0.5, 2.2, seed + 3, 4)
    hole = np.maximum(np.where(q[:, 1] > 1.7, np.hypot(q[:, 0], q[:, 1] - 1.7), np.abs(q[:, 0])) - 1.42, np.maximum(-1.5 - q[:, 2], -q[:, 1]))
    front = box(q, (-1.75, 0.0, -0.15), (1.75, 3.4, 2.2)) # Nothing in the way of it.
    return np.maximum(np.minimum(d, np.maximum(mass, -hole)), -np.minimum(front, np.maximum(hole, q[:, 2] - 2.0)))


@dataclass
class Key:
    """A light worked out ahead. `at` is where it is, or with sun=True the way to it. `reach` is where it ends.
    `at` may be a function that gives a way for each of the points (n, 3), for a sun that moves as the player does."""
    at: tuple
    reach: float = 30.0
    size: float = 0.12 # Softness of its shadows: its width for each meter away.
    sun: bool = False


def _march(place, start, way, far, size):
    """How much of a light can be seen, by walking toward it."""
    seen, went = np.ones(len(start)), np.full(len(start), 0.12)
    for _ in range(40):
        go = (went < far) & (seen > 0.01)
        if not go.any():
            break
        d = place(start[go] + way[go] * went[go, None])
        seen[go] = np.minimum(seen[go], np.clip(0.5 + 0.5 * d / (size * went[go]), 0, 1))
        went[go] += np.clip(d, 0.12, 4.0)
    return seen * seen * (3 - 2 * seen)


def split_long(v, f, longest):
    """Halves edges that are too long, so that large flat places also have points to keep their light in."""
    for _ in range(8):
        edges = np.sort(f[:, [[0, 1], [1, 2], [2, 0]]].reshape(-1, 2), axis=1)
        all_, back = np.unique(edges, axis=0, return_inverse=True)
        long = np.linalg.norm(v[all_[:, 0]] - v[all_[:, 1]], axis=1) > longest
        if not long.any():
            break
        new = np.full(len(all_), -1)
        new[long] = len(v) + np.arange(long.sum())
        v = np.concatenate([v, (v[all_[long, 0]] + v[all_[long, 1]]) / 2]).astype(np.float32)
        middle, count = new[back.reshape(-1, 3)], (new[back.reshape(-1, 3)] >= 0).sum(1)
        made = [f[count == 0]]
        for turn in range(3):
            a, b, c = (np.roll(f, -turn, 1)[:, i] for i in range(3))
            ab, bc, ca = (np.roll(middle, -turn, 1)[:, i] for i in range(3))
            one = (count == 1) & (ab >= 0)
            made += [np.column_stack([a, ab, c])[one], np.column_stack([ab, b, c])[one]]
            two = (count == 2) & (ca < 0)
            made += [np.column_stack([ab, b, bc])[two], np.column_stack([a, ab, bc])[two], np.column_stack([a, bc, c])[two]]
            if turn == 0:
                three = count == 3
                made += [np.column_stack(t)[three] for t in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))]
        f = np.concatenate(made).astype(np.int32)
    return v, f


def without_crumbs(f, least):
    """Leaves out pieces of fewer triangles than this, which hang in the air."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = f.max() + 1
    _, which = connected_components(coo_matrix((np.ones(len(f) * 2), (f[:, [0, 1]].ravel(), f[:, [1, 2]].ravel())), (n, n)), directed=False)
    return f[np.bincount(which[f[:, 0]], minlength=n)[which[f[:, 0]]] >= least]


def carve(name, place, bounds, cell=0.25, keys=(), faces=60000, solid=None, chunk=14.0, paint=None, stands=None, longest=None, crumbs=0, without=None):
    """Makes the model. `solid` is the number of triangles the player stands on, a third of `faces` if left out.
    `paint(p, normal)` can give the points' alpha from 0 to 1, for a second material: moss, snow, gilding.
    `stands(p)` is how far the things are that stand there, such as figures: they are not carved, but give shade.
    `longest` is how long an edge may be in meters, which large flat places need, and `crumbs` how small a loose piece is left out.
    `without` is a box, (low, high), that another model fills with the same place, finer: nothing is made wholly inside it. Let the
    other reach about a cell of this one past the box, so that no gap shows."""
    import fast_simplification
    from skimage.measure import marching_cubes
    low, high = np.array(bounds[0], float), np.array(bounds[1], float)
    count = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    field = np.empty(count, np.float32)
    flat = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
    for i, x in enumerate(axes[0]):
        field[i] = place(np.column_stack([np.full(len(flat), x), flat])).reshape(count[1], count[2])
    points, tris, _, _ = marching_cubes(field, 0.0)
    points = points * cell + low
    # Marching cubes turns outward from high to low values, and the open side is the high one.
    a, b, c = (points[tris[:, i]] for i in range(3))
    middle, normal = (a + b + c) / 3, np.cross(b - a, c - a)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    some = np.random.default_rng(1).choice(len(tris), min(4000, len(tris)), replace=False)
    if (place(middle[some] + normal[some] * cell * 0.4) < place(middle[some] - normal[some] * cell * 0.4)).mean() > 0.5:
        tris = tris[:, ::-1]
    points, tris = points.astype(np.float32), tris.astype(np.int32)
    if crumbs:
        tris = without_crumbs(tris, crumbs)
    if without is not None:
        hidden = ((points > np.array(without[0])) & (points < np.array(without[1]))).all(1)
        tris = tris[~hidden[tris].all(1)]
        used, back = np.unique(tris, return_inverse=True)
        points, tris = points[used], back.reshape(-1, 3).astype(np.int32)

    def thin(target):
        if len(tris) <= target:
            return points, tris
        return fast_simplification.simplify(points, tris, target_reduction=1 - target / len(tris), agg=4)

    v, f = thin(faces)
    if longest:
        v, f = split_long(v, f, longest)
    bare = place
    if stands is not None:
        place = lambda p: np.minimum(bare(p), stands(p))
    e = cell * 0.8
    n = np.column_stack([bare(v + [e * (i == 0), e * (i == 1), e * (i == 2)]) - bare(v - [e * (i == 0), e * (i == 1), e * (i == 2)]) for i in range(3)])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    open_ = np.ones(len(v))
    for reach, amount in ((0.25, 0.22), (0.7, 0.26), (1.8, 0.28), (4.5, 0.24)):
        open_ -= amount * np.clip(1 - place(v + n * reach) / reach, 0, 1)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(open_, 0.02, 1)
    color[:, 1:3] = 0
    for i, key in enumerate(keys[:2]):
        at = key.at(v) if callable(key.at) else np.array(key.at, float)
        way = np.broadcast_to(at / np.linalg.norm(at, axis=-1, keepdims=True), v.shape) if key.sun else at - v
        far = np.full(len(v), key.reach) if key.sun else np.linalg.norm(way, axis=1)
        way = way if key.sun else way / np.maximum(far, 1e-6)[:, None]
        toward = (n * way).sum(1) > -0.25
        near = toward & (True if key.sun else far < key.reach)
        seen = np.zeros(len(v))
        seen[near] = _march(place, v[near] + n[near] * cell * 0.5, way[near], far[near] - 0.3, key.size)
        color[:, 1 + i] = seen
    if paint is not None:
        color[:, 3] = np.clip(paint(v, n), 0, 1)
    parts = []
    where = np.floor(v[f].mean(1)[:, [0, 2]] / chunk + (0.5 if chunk >= 1000 else 0)).astype(int) # 1000 keeps a small thing whole.
    for spot in np.unique(where, axis=0):
        mine = f[(where == spot).all(1)]
        used, back = np.unique(mine, return_inverse=True)
        parts.append((f"part_{spot[0]}_{spot[1]}".replace("-", "m"), v[used], n[used], color[used], back.reshape(-1, 3)))
    sv, sf = thin(solid or faces // 3)
    parts.append(("solid", sv, None, None, sf))
    size = write(name, parts)
    print(f"{name}: {len(f)} triangles in {len(parts) - 1} parts, {size // 1024} KB")


def write(name, parts, folder="finale_rock"):
    blob, views, accessors, nodes, meshes = b"", [], [], [], []

    def add(data, kind, component, target, normalized=False):
        nonlocal blob
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind,
                          **({"normalized": True} if normalized else {})})
        blob += raw
        return len(accessors) - 1

    for id_, v, n, c, f, *uv in parts: # A sixth value is places in a picture.
        v = v.astype("<f4")
        attributes = {"POSITION": add(v, "VEC3", 5126, 34962)}
        accessors[-1].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        if n is not None:
            attributes["NORMAL"] = add(n.astype("<f4"), "VEC3", 5126, 34962)
        if c is not None:
            attributes["COLOR_0"] = add(np.round(np.clip(c, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, 34962, True)
        if uv:
            attributes["TEXCOORD_0"] = add(uv[0].astype("<f4"), "VEC2", 5126, 34962)
        index = add(f.astype("<u4").reshape(-1), "SCALAR", 5125, 34963)
        nodes.append({"mesh": len(meshes), "name": id_})
        meshes.append({"name": id_, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
                       "materials": [{"name": "rock"}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path = ROOT / "art/models" / folder / f"{name}.glb"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    return path.stat().st_size
