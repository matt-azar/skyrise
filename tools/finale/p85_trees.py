#!/usr/bin/env python3
"""Grows the trees of 85: four kinds of fruit tree and an old hollow one, Dante's tree that tapers downward,
and the great tree that grows from the planted fruit, whose boughs are a stair.

  tools/finale/p85_trees.py [KIND ...]

Trunks and boughs go to art/models/finale_p85/<kind>.glb. Leaves, blossom and fruit are only places (out/p85/),
which tools/finale/p85_pack.gd packs into art/models/finale_p85/<kind>_leaves.res and so on, twelve numbers for
where each is and four more: which picture, how deep in the crown, a tone, and when it comes out.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import p85 as land


ROOT = HERE.parents[1]
MODELS = ROOT / "art/models/finale_p85"
RAW = ROOT / "out/p85"


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Mesh:
    def __init__(self):
        self.parts = []
        self.count = 0

    def add(self, p, n, uv, uv2, c, f):
        self.parts.append((p, n, uv, uv2, c, f + self.count))
        self.count += len(p)

    def arrays(self):
        return [np.concatenate(a) for a in zip(*self.parts)]


def write(name, meshes, folder=MODELS):
    """A .glb with points, normals, two sets of UV and colors. `meshes` maps names to arrays or a Mesh."""
    blob, views, accessors, nodes, out = b"", [], [], [], []

    def add(data, kind, component, target, normalized=False):
        nonlocal blob
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind, **({"normalized": True} if normalized else {})})
        blob += raw
        return len(accessors) - 1

    for id_, mesh in meshes.items():
        p, n, uv, uv2, c, f = mesh.arrays() if isinstance(mesh, Mesh) else mesh
        p = p.astype("<f4")
        attributes = {"POSITION": add(p, "VEC3", 5126, 34962)}
        accessors[-1].update(min=p.min(0).tolist(), max=p.max(0).tolist())
        if n is not None:
            attributes["NORMAL"] = add(n.astype("<f4"), "VEC3", 5126, 34962)
        if uv is not None:
            attributes["TEXCOORD_0"] = add(uv.astype("<f4"), "VEC2", 5126, 34962)
        if uv2 is not None:
            attributes["TEXCOORD_1"] = add(uv2.astype("<f4"), "VEC2", 5126, 34962)
        if c is not None:
            attributes["COLOR_0"] = add(np.round(np.clip(c, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, 34962, True)
        index = add(f.astype("<u4").reshape(-1), "SCALAR", 5125, 34963)
        nodes.append({"mesh": len(out), "name": id_})
        out.append({"name": id_, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": out, "materials": [{"name": "plain"}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


# Skeletons: points with a parent and a radius.

class Bones:
    def __init__(self):
        self.p, self.up, self.r, self.birth = [], [], [], []

    def add(self, p, parent, r=0.0, birth=0.0):
        self.p.append(np.asarray(p, float))
        self.up.append(parent)
        self.r.append(r)
        self.birth.append(birth)
        return len(self.p) - 1

    def line(self, points, radii, parent=-1, births=None):
        ids = []
        for i, q in enumerate(points):
            parent = self.add(q, parent, radii[i], 0 if births is None else births[i])
            ids.append(parent)
        return ids

    def children(self):
        kids = [[] for _ in self.p]
        for i, u in enumerate(self.up):
            if u >= 0:
                kids[u].append(i)
        return kids


def colonize(bones, starts, goals, step=0.17, sees=1.6, takes=0.34, rounds=120, sag=0.0):
    """Boughs that reach for the points in `goals`, as real ones reach for light."""
    ids = list(starts)
    dice = np.random.default_rng(5)
    for _ in range(rounds):
        if not len(goals):
            break
        points = np.array([bones.p[i] for i in ids])
        far, near = cKDTree(points).query(goals)
        ok = far < sees
        if not ok.any():
            sees *= 1.4
            continue
        pulls = {}
        for g, k in zip(goals[ok], near[ok]):
            pulls.setdefault(k, []).append(unit(g - points[k]))
        fresh = 0
        for k, ways in pulls.items():
            parent = ids[k]
            before = unit(bones.p[parent] - bones.p[bones.up[parent]]) if bones.up[parent] >= 0 else np.array([0, 1, 0])
            way = unit(unit(np.mean(ways, 0)) + before * 0.55 + dice.normal(0, 0.16, 3) + [0, -sag, 0])
            q = bones.p[parent] + way * step
            if cKDTree(points).query(q)[0] < step * 0.45:
                continue
            ids.append(bones.add(q, parent))
            fresh += 1
        points = np.array([bones.p[i] for i in ids])
        goals = goals[cKDTree(points).query(goals)[0] > takes]
        if not fresh:
            break
    return ids


def thicken(bones, tip=0.0055, power=2.25, most=None):
    kids = bones.children()
    for i in reversed(range(len(bones.p))):
        if bones.r[i] == 0:
            bones.r[i] = (sum(bones.r[k] ** power for k in kids[i]) ** (1 / power) if kids[i] else tip) + 0.0004
            if most:
                bones.r[i] = min(bones.r[i], most)


def chains(bones):
    kids = bones.children()
    result, todo = [], [i for i, u in enumerate(bones.up) if u < 0]
    while todo:
        i = todo.pop()
        run = [bones.up[i]] if bones.up[i] >= 0 else []
        run.append(i)
        while kids[i]:
            order = sorted(kids[i], key=lambda k: -bones.r[k])
            todo += order[1:]
            i = order[0]
            run.append(i)
        result.append(run)
    return result


def tube(mesh, points, radii, births, sides, bark=1.0, open_=1.0, flare=0.0, gnarl=0.0, fine=None):
    p, r, b = np.array(points, float), np.array(radii, float), np.array(births, float)
    # A soft line through them.
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    if len(p) > 2:
        want = max(2, int(far[-1] / (fine or np.clip(r.max() * 2.4, 0.15, 0.32))))
        t = np.linspace(0, far[-1], min(want, len(p) * 3) + 1)
        from scipy.interpolate import CubicSpline
        keep = np.concatenate([[True], np.diff(far) > 1e-5])
        p = CubicSpline(far[keep], p[keep])(t)
        r, b, far = np.interp(t, far, r), np.interp(t, far, b), t
    way = unit(np.gradient(p, axis=0))
    side = unit(np.cross(way[0], [0.31, 0.2, 0.93]))
    frames = []
    for w in way:
        side = unit(side - w * (side @ w))
        frames.append((side, np.cross(w, side)))
    a = np.linspace(0, 2 * np.pi, sides + 1)
    rows = len(p)
    u, v = np.meshgrid(np.arange(sides + 1) / sides, far / bark, indexing="xy")
    laps = max(1, round(2 * np.pi * r.max() / bark))
    around = np.stack([np.cos(a)[None, :, None] * f[0] + np.sin(a)[None, :, None] * f[1] for f in frames])[:, 0]
    rr = np.repeat(r[:, None], sides + 1, 1)
    if gnarl:
        q = (p[:, None] + around * r[:, None, None]).reshape(-1, 3)
        rr = rr * (1 + gnarl * land.noise(q * [1, 0.35, 1], max(r.max() * 1.3, 0.12), 5, 3).reshape(rr.shape))
    if flare: # Feet of the roots.
        rr = rr * (1 + flare * np.exp(-far / (r[0] * 2.2))[:, None] * (0.75 + 0.5 * np.cos(a * 5 + 1.0)[None]))
    out = p[:, None] + around * rr[..., None]
    grid = np.arange(rows * (sides + 1)).reshape(rows, sides + 1)
    f = np.concatenate([np.stack([grid[:-1, :-1], grid[1:, :-1], grid[1:, 1:]], -1).reshape(-1, 3), np.stack([grid[:-1, :-1], grid[1:, 1:], grid[:-1, 1:]], -1).reshape(-1, 3)])
    normal = around.copy()
    if gnarl or flare:
        du, dv = np.gradient(out, axis=1), np.gradient(out, axis=0)
        du[:, 0] = du[:, -1] = (out[:, 1] - out[:, -2]) / 2
        normal = unit(np.cross(du, dv))
        normal *= np.sign((normal * around).sum(-1, keepdims=True))
    c = np.ones((rows * (sides + 1), 4))
    c[:, 0] = open_ if np.isscalar(open_) else np.repeat(np.interp(far, np.linspace(0, far[-1], len(open_)), open_), sides + 1)
    c[:, 1] = np.repeat(np.clip(r, 0, 0.5) * 2, sides + 1)
    n1 = np.cross(out[1, 0] - out[0, 0], out[1, 1] - out[0, 0]) @ around[0, 0]
    if n1 < 0:
        f = f[:, ::-1]
    f = f[:, ::-1] # glTF is counterclockwise seen from outside.
    check = np.cross(out.reshape(-1, 3)[f[:, 1]] - out.reshape(-1, 3)[f[:, 0]], out.reshape(-1, 3)[f[:, 2]] - out.reshape(-1, 3)[f[:, 0]])
    if ((check * normal.reshape(-1, 3)[f[:, 0]]).sum(1) < 0).mean() > 0.5:
        f = f[:, ::-1]
    mesh.add(out.reshape(-1, 3), normal.reshape(-1, 3), np.stack([u.reshape(-1) * laps, v.reshape(-1)], -1), np.stack([np.repeat(b, sides + 1), rr.reshape(-1)], -1), c, f)


def bark(bones, thinnest=0.006, open_at=None, flare=0.0, gnarl=0.10, many=1.0, bark_=0.9):
    mesh = Mesh()
    bones.drawn = set()
    kids = bones.children()
    for run in chains(bones):
        r = np.array([bones.r[i] for i in run])
        if len(run) < 2 or r[1:].max() < thinnest:
            continue
        bones.drawn.update(run)
        if bones.up[run[1]] == run[0] and bones.up[run[0]] >= -1 and len(run) > 1 and r[0] > r[1] * 1.15:
            r[0] = r[1] * 1.12
        if not kids[run[-1]]: # A bough ends in a point.
            r[-1] *= 0.3
        sides = int(np.clip(round((3.2 + 42 * r.max()) * many), 3, 18))
        p = np.array([bones.p[i] for i in run])
        open_ = np.ones(len(run)) if open_at is None else open_at(p)
        tube(mesh, p, r, [bones.birth[i] for i in run], sides, bark=bark_, open_=open_, flare=flare if bones.up[run[0]] < 0 else 0, gnarl=gnarl if r.max() > 0.035 else 0)
    return mesh


# Leaves and fruit: places only.

def frame(way, face):
    """Columns: across, along the twig, and out of the face of the leaves."""
    y = unit(way)
    z = unit(face - y * (face * y).sum(-1, keepdims=True))
    return np.stack([np.cross(y, z), y, z], -1)


def rows(at, turned, size, custom):
    """What MultiMesh keeps: three rows of the basis with the place, and four numbers."""
    m = turned * np.asarray(size)[:, None, None]
    return np.concatenate([np.concatenate([m, at[:, :, None]], 2).reshape(len(at), 12), custom], 1).astype("<f4")


def sprays(bones, cells, size, per_meter, dice, thick=0.02, middle=None, up=0.35, outward=0.5, late=0.03, only=None, flat=0.6, radii=(1, 1, 1)):
    at, way, face, birth = [], [], [], []
    kids = bones.children()
    middle = np.array(middle, float)
    for i, u in enumerate(bones.up):
        if u < 0 or bones.r[i] > thick or (only is not None and not only(bones.p[i])):
            continue
        a, b = bones.p[u], bones.p[i]
        long = np.linalg.norm(b - a)
        count = long * per_meter * (1.0 if kids[i] else 1.6) + dice.random()
        for _ in range(int(count) + (0 if kids[i] else 1)):
            t = dice.random()
            along = unit(b - a)
            q = a + (b - a) * t
            side = unit(np.cross(along, dice.normal(0, 1, 3)))
            w = unit(along * 0.75 + side * dice.uniform(0.4, 1.1) + np.array([0, up, 0]) + outward * unit(q - middle) * 0.6)
            at.append(q)
            way.append(w)
            face.append(unit(np.array([0, flat, 0]) + 0.5 * unit(q - middle) + dice.normal(0, 0.33, 3)))
            birth.append(bones.birth[i] + late + dice.uniform(0, 0.03))
    at, way, face = np.array(at), np.array(way), np.array(face)
    order = dice.permutation(len(at)) # So that any first part of them is spread over the tree.
    at, way, face, birth = at[order], way[order], face[order], np.array(birth)[order]
    sizes = size * dice.uniform(0.72, 1.18, len(at))
    # How deep a spray sits among the others.
    tree = cKDTree(at + way * size * 0.5)
    ahead = at + way * size * 0.5 + unit((at - middle) / np.array(radii)) * 0.45 + [0, 0.25, 0]
    crowd = np.array([len(k) for k in tree.query_ball_point(ahead, 0.55)], float)
    deep = np.clip(1.12 - crowd / max(np.percentile(crowd, 96), 1) * 0.72, 0.25, 1)
    custom = np.stack([dice.choice(cells, len(at)).astype(float), deep, dice.random(len(at)), birth], 1)
    return rows(at, frame(way, face), sizes, custom)


def hang(bones, count, dice, size, drop, apart, thick=0.018, only=None, late=0.12):
    """Fruit on thin wood, hanging, some way from one another."""
    good = [i for i, u in enumerate(bones.up) if u >= 0 and 0.004 < bones.r[i] < thick and (only is None or only(bones.p[i]))]
    dice.shuffle(good)
    taken, at, held = [], [], []
    for i in good:
        q = bones.p[i] - [0, drop, 0]
        if len(taken) >= count:
            break
        if taken and np.linalg.norm(np.array(taken) - q, axis=1).min() < apart * (0.45 if dice.random() < 0.25 else 1):
            continue
        taken.append(q)
        held.append(i)
        at.append(bones.birth[i] + late)
    at_ = np.array(taken)
    a, lean = dice.uniform(0, 6.3, len(at_)), dice.normal(0, 0.16, (len(at_), 2))
    y = unit(np.stack([lean[:, 0], np.ones(len(at_)), lean[:, 1]], 1))
    x = unit(np.cross(y, np.stack([np.sin(a), np.zeros(len(a)), np.cos(a)], 1)))
    turned = np.stack([x, y, np.cross(x, y)], -1)
    fruit = rows(at_, turned, size * dice.uniform(0.82, 1.12, len(at_)), np.stack([dice.random(len(at_)), np.ones(len(at_)), dice.random(len(at_)), np.array(at)], 1))
    bones.held = getattr(bones, "held", []) + [(i, *one) for i, one in zip(held, fruit)]
    return fruit


STEM = {"orange": 0.045, "fig": 0.050} # How high over the middle of a fruit its stalk begins, or 0.058.


def stalks(mesh, bones, stem=0.058, larger=1.0):
    """The twig each fruit hangs from. Wood too thin to be drawn is drawn where it carries one."""
    for i, *one in bones.held:
        m = np.array(one[:12]).reshape(3, 4)
        foot, up = m[:, 3], m[:, 1] * larger
        path = [i]
        while path[-1] not in bones.drawn and bones.up[path[-1]] >= 0:
            path.append(bones.up[path[-1]])
        thick = 0.0042 * np.linalg.norm(up) ** 0.5
        if len(path) > 1:
            bones.drawn.update(path)
            run = path[::-1]
            tube(mesh, [bones.p[j] for j in run], np.linspace(max(thick * 1.9, 0.0075), thick * 1.1, len(run)), [bones.birth[j] for j in run], 3, bark=0.9, open_=0.8)
        twig, top = bones.p[i], foot + up * stem
        # Out of the wood, over, and down to the fruit.
        aside = unit((top - twig) * [1, 0, 1] + [1e-4, 0, 0]) * 0.012
        middle = (twig + top) / 2 + aside + [0, 0.10 * np.linalg.norm(top - twig), 0]
        line = np.array([twig - aside * 0.3, middle, top, foot + up * (stem - 0.030)])
        tube(mesh, line, np.array([1.25, 0.8, 0.62, 0.62]) * thick, [bones.birth[i]] * 4, 3, bark=0.9, open_=0.8)


def ball_goals(dice, count, middle, radii, inner=0.35, low=-0.75):
    p = dice.normal(0, 1, (count * 3, 3))
    p = unit(p) * (inner + (1 - inner) * dice.random((len(p), 1)) ** 0.55)
    p = p[p[:, 1] > low][:count]
    p = p * np.array(radii) * (1 + 0.16 * land.noise(p * 2.3, 1.0, 3, 2))[:, None] + middle
    return p


def save(kind, **arrays):
    RAW.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    for name, a in arrays.items():
        a.astype("<f4").tofile(RAW / f"{kind}_{name}.bin")


def orchard(kind, seed, trunk, forks, middle, radii, goals, size, cells, per_meter, fruit, drop, apart, leaf_up=0.35, sag=0.0, lean=0.12, blossoms=None):
    dice = np.random.default_rng(seed)
    bones = Bones()
    a = dice.uniform(0, 6.3)
    tip = np.array([np.cos(a), 0, np.sin(a)]) * lean
    low = 1.75 if kind == "old" else -0.12 # The old one's hollow trunk is carved, in tools/finale/p85_things.py.
    line = [tip * t ** 1.5 + [0.035 * np.sin(t * 5 + seed), low + (trunk - low) * t, 0.03 * np.cos(t * 6)] for t in np.linspace(0, 1, 7)]
    ids = bones.line(line, [0] * 7)
    ends = [ids[-1]]
    for i in range(forks): # A few strong limbs first.
        b = a + 2 * np.pi * (i + dice.uniform(-0.2, 0.2)) / forks
        q, parent = bones.p[ids[-1]].copy(), ids[-1 - (i % 2)]
        way = unit([np.cos(b), 0.75, np.sin(b)])
        for k in range(5):
            q = q + way * 0.2 + dice.normal(0, 0.02, 3)
            way = unit(way + [0, 0.10, 0] + dice.normal(0, 0.12, 3))
            parent = bones.add(q, parent)
            ends.append(parent)
    colonize(bones, ends, ball_goals(dice, goals, np.array(middle), radii), sag=sag)
    thicken(bones, 0.0058, 1.78, 0.17)
    if kind == "old":
        for i, r in zip(ids, np.linspace(0.30, 0.19, 7)):
            bones.r[i] = r
    inside = lambda p: np.clip(0.45 + 0.6 * np.linalg.norm((p - middle) / radii, axis=1) ** 1.5, 0.35, 1)
    mesh = bark(bones, 0.0075, inside, flare=0 if kind == "old" else 0.55)
    leaves = sprays(bones, cells, size, per_meter, dice, middle=np.array(middle) - [0, radii[1] * 0.6, 0], up=leaf_up, radii=radii)
    if blossoms:
        some = sprays(bones, blossoms, size * 0.9, per_meter * 0.10, dice, middle=np.array(middle) - [0, radii[1] * 0.6, 0], up=leaf_up, radii=radii)
        leaves = np.concatenate([leaves, some])[dice.permutation(len(leaves) + len(some))]
    fruits = hang(bones, fruit, dice, 1.0, drop, apart)
    stalks(mesh, bones, STEM.get(kind, 0.058))
    write(kind, {"bark": mesh})
    save(kind, leaves=leaves, fruit=fruits)
    print(kind, len(bones.p), "bones,", sum(len(p[5]) for p in mesh.parts), "triangles of bark,", len(leaves), "sprays,", len(fruits), "fruit, trunk", round(bones.r[0], 3))


def dante():
    """As a fir tapers upward from bough to bough, so this one does downward."""
    dice = np.random.default_rng(22)
    bones = Bones()
    top = 10.6
    heights = np.linspace(-0.2, top, 30)
    trunk = bones.line([[0.24 * np.sin(y * 0.62), y, 0.17 * np.sin(y * 0.8 + 1)] for y in heights], np.interp(heights, [0, 2, 7, 9.5, top], [0.22, 0.19, 0.31, 0.26, 0.10]))
    tiers = [3.05, 4.15, 5.3, 6.5, 7.75, 9.05, 10.3]
    for n, y in enumerate(tiers):
        long = 1.15 + (y - 3.05) * 0.70
        count = 5 + n
        for i in range(count):
            a = 2 * np.pi * (i + 0.5 * (n % 2) + dice.uniform(-0.16, 0.16)) / count
            foot = int(np.argmin(abs(heights - (y - 0.35 + dice.uniform(-0.12, 0.12)))))
            q, parent = bones.p[trunk[foot]].copy(), trunk[foot]
            reach = long * dice.uniform(0.88, 1.1)
            steps = max(5, int(reach / 0.24))
            ids = []
            for k in range(1, steps + 1):
                t = k / steps
                out = reach * t
                b = a + 0.12 * np.sin(t * 5 + i)
                # Up first, then out, and down a little at the end under the fruit.
                q = bones.p[trunk[foot]] + np.array([np.cos(b) * out, 0.55 * np.sin(t * 2.2) * min(1.0, reach / 3) + 0.28 * reach * t * (1 - t), np.sin(b) * out])
                parent = bones.add(q, parent)
                ids.append(parent)
            for k, j in enumerate(ids): # Side twigs lie flat, like those of a fir.
                t = (k + 1) / steps
                if t < 0.22:
                    continue
                for side in (-1, 1):
                    if dice.random() > 0.93:
                        continue
                    twig = min(0.95, 0.25 + reach * 0.34 * (1 - t) ** 0.7 + 0.12) * dice.uniform(0.7, 1.1)
                    way = unit([np.cos(a + side * 0.95), 0.10 + dice.uniform(-0.1, 0.15), np.sin(a + side * 0.95)])
                    w, u = bones.p[j].copy(), j
                    for m in range(max(1, int(twig / 0.2))):
                        w = w + way * 0.2 + [0, -0.018 * m, 0] + dice.normal(0, 0.012, 3)
                        u = bones.add(w, u)
    thicken(bones, 0.006, 2.4, 0.085)
    mesh = bark(bones, 0.0095, lambda p: np.clip(0.5 + 0.5 * np.hypot(p[:, 0], p[:, 2]) / (0.8 + 0.62 * np.clip(p[:, 1] - 2.4, 0, 9)), 0.4, 1), flare=0.9, gnarl=0.16)
    # Roots that go down into the pool.
    for i in range(8):
        a = 2 * np.pi * (i + dice.uniform(-0.25, 0.25)) / 8
        t = np.linspace(0, 1, 8)[:, None]
        run = np.concatenate([np.cos(a + 0.5 * t * (-1) ** i) * (0.12 + 1.75 * t), 0.55 * (1 - t) ** 2.2 - 0.16 - 0.35 * t ** 2, np.sin(a + 0.5 * t * (-1) ** i) * (0.12 + 1.75 * t)], 1)
        tube(mesh, run, np.linspace(0.15, 0.035, 8), np.zeros(8), 7, bark=0.9, open_=0.7, gnarl=0.2)
    leaves = sprays(bones, [11, 14, 15], 0.50, 4.6, dice, thick=0.022, middle=[0, 4, 0], up=0.42, outward=0.9, flat=0.9, radii=(5, 4, 5))
    fruits = hang(bones, 150, dice, 1.1, 0.10, 0.75, only=lambda p: np.hypot(p[0], p[2]) > 0.55 * (0.8 + 0.62 * (p[1] - 2.6)))
    stalks(mesh, bones)
    write("dante", {"bark": mesh})
    save("dante", leaves=leaves, fruit=fruits)
    bough()
    print("dante", len(bones.p), "bones,", sum(len(p[5]) for p in mesh.parts), "triangles of bark,", len(leaves), "sprays,", len(fruits), "fruit")


def bough():
    """The bough that bends down with one ripe fruit: from its hinge along +Z, and to be bent by p85_bend.gdshaderinc,
    which keeps lengths. It ends at (0, 0, LONG), where the fruit hangs by a stalk of its own."""
    dice = np.random.default_rng(23)
    bones, LONG = Bones(), 2.4
    n = 22
    t = np.linspace(0, 1, n + 1)
    ease = np.sin(np.pi * t) # Straight at both ends.
    stem = np.stack([0.075 * np.sin(t * 8.5) * ease ** 0.6, 0.050 * np.sin(t * 11 + 1.2) * ease, LONG * t], 1)
    ids = bones.line(stem, list(0.050 * (1 - t) ** 0.85 + 0.0042))
    side = 1
    for k in range(4, n + 1): # Side boughs in turn, the longest in the middle, each with twigs that part again.
        along = unit(stem[min(k + 1, n)] - stem[k - 1])
        for one in ((side,) if k < n - 5 else (1, -1)):
            far = t[k]
            reach = (0.22 + 0.62 * np.sin(np.pi * min(far * 0.92 + 0.06, 1)) ** 0.8) * dice.uniform(0.72, 1.08) * (1 - 0.72 * far ** 3)
            way = unit([one * dice.uniform(0.75, 1.0), dice.uniform(-0.12, 0.34), 0.62 - 0.25 * far])
            way = unit(way + along * 0.25)
            steps = max(2, int(reach / 0.105))
            q, u = stem[k].copy(), ids[k]
            thick = 0.40 * bones.r[ids[k]] + 0.0028
            for m in range(steps):
                way = unit(way + [0, 0.055, 0.075 * (1 - far)] + dice.normal(0, 0.085, 3))
                q = q + way * reach / steps
                u = bones.add(q, u, max(thick * (1 - 0.8 * (m + 1) / steps), 0.0024))
                if m in (1, 3, 5) and m < steps - 1:
                    off = unit(way + unit(np.cross(way, [0, 1, 0])) * (-1) ** (m // 2 + k) * 0.95 + [0, dice.uniform(-0.1, 0.3), 0])
                    w, v = q.copy(), u
                    for _ in range(2 if reach > 0.4 else 1):
                        w = w + off * 0.085
                        off = unit(off + dice.normal(0, 0.12, 3) + way * 0.2)
                        v = bones.add(w, v, 0.0028)
        side = -side
    for i, r in enumerate(bones.r): # The game shows it 1.6 times as large.
        bones.r[i] = r * 0.95
    mesh = Mesh()
    for run in chains(bones):
        r = np.array([bones.r[i] for i in run])
        if run[1] != ids[1]:
            r[0] = min(r[0], r[1] * 1.35)
        r[-1] *= 0.35
        tube(mesh, [bones.p[i] for i in run], r, np.zeros(len(run)), int(np.clip(3 + 170 * r.max(), 3, 11)), bark=0.62, open_=np.linspace(0.55, 1, 4) if run[0] == ids[0] else 0.95, gnarl=0.16 if r.max() > 0.03 else 0, fine=0.075)
    # A stalk to hang the fruit by, from (0, 0, 0) down to its foot, in the game's own meters.
    stalk = Mesh()
    k = np.linspace(0, 1, 9)
    line = np.stack([0.016 * np.sin(k * 3.0) * (1 - k), -STALK * k, 0.020 * np.sin(k * 2.4 + 0.4) * (1 - k)], 1)
    line -= line[0] * (1 - k)[:, None]
    tube(stalk, line, 0.0052 - 0.0026 * k + 0.0022 * np.exp(-k * 14) + 0.0012 * np.exp(-(1 - k) * 18), np.zeros(9), 7, bark=0.4, open_=0.95, fine=0.016)
    write("bough", {"bark": mesh, "stalk": stalk})
    leaves = sprays(bones, [11, 14, 15], 0.42, 9.5, dice, thick=0.019, middle=[0, -1, 1], up=0.30, flat=0.95, only=lambda p: p[2] > 0.45)
    # Smaller toward the end, and none before the fruit.
    z = leaves[:, 11]
    leaves[:, [0, 1, 2, 4, 5, 6, 8, 9, 10]] *= (1 - 0.45 * np.clip((z - 0.9) / 1.3, 0, 1))[:, None]
    ends = leaves[:, [3, 7, 11]] + leaves[:, [1, 5, 9]] * 0.62
    leaves = leaves[~((ends[:, 2] > LONG - 0.03) | (ends[:, 2] > LONG - 0.34) & (np.abs(ends[:, 0]) < 0.16) & (ends[:, 1] < -0.04))]
    # A few leaves close over the fruit, which leave it free.
    low = []
    for a in (0.5, 2.2, 3.7, 5.3):
        way = np.array([np.sin(a) * 0.9, 0.30, np.cos(a) * 0.5 + 0.1])
        low.append((np.array([0, 0.0, LONG - 0.02]), unit(way), unit([0.2 * np.sin(a), 1, 0.1]), 14 if a > 3 else 15))
    more = rows(np.array([o[0] for o in low]), frame(np.array([o[1] for o in low]), np.array([o[2] for o in low])), np.full(4, 0.16), np.array([[o[3], 1.0, 0.3 + 0.12 * j, 0.0] for j, o in enumerate(low)]))
    save("bough", leaves=np.concatenate([leaves, more]))
    print("bough", sum(len(p[5]) for p in mesh.parts), "triangles of bark,", len(leaves) + 4, "sprays")


STALK = 0.13
HELIX_R, HELIX_TURNS, WALK = 2.4, 1.4, 0.80 # The stair round the trunk: how far out, how often round, and half its width.


def stair(n=130):
    """The middle of the way up, from the ground to the ledge, seen from the ring."""
    (lx, lz), _ = land.ledge()
    rx, rz = land.on(*land.RING)
    way = np.array([lx - rx, lz - rz])
    far = np.linalg.norm(way)
    end = np.arctan2(way[1], way[0])
    a = np.linspace(end - HELIX_TURNS * 2 * np.pi, end, n)
    h = np.linspace(0.16, land.LEDGE_Y + 0.02, n)
    round_ = np.stack([np.cos(a) * HELIX_R, h, np.sin(a) * HELIX_R], 1)
    # It begins outside the ring and ends on the ledge.
    first = round_[0] + np.outer(np.linspace(1.5, 0.15, 7), [np.sin(a[0]), 0, -np.cos(a[0])])
    first[:, 1] = np.linspace(-0.12, 0.13, 7)
    w = np.append(way / far, 0)[[0, 2, 1]]
    out = np.linspace(HELIX_R + 0.35, far - land.LEDGE_R + 0.9, 10)
    last = np.outer(out, w)
    last[:, 1] = land.LEDGE_Y + 0.03
    # Round the corner from going about to going out.
    line = np.concatenate([first, round_[:-7], last])
    from scipy.ndimage import gaussian_filter1d
    soft = gaussian_filter1d(line, 2.2, axis=0, mode="nearest")
    soft[:, 1] = gaussian_filter1d(line[:, 1], 3.0, mode="nearest")
    return soft


def strip(points, half, lift=0.0):
    way = unit(np.gradient(points, axis=0) * [1, 0, 1])
    side = np.stack([-way[:, 2], np.zeros(len(way)), way[:, 0]], 1) # To the right of whoever goes up.
    return points - side * half + [0, lift, 0], points + side * half + [0, lift, 0], side


def quads(a, b, both=True):
    n = len(a)
    p = np.concatenate([a, b])
    i = np.arange(n - 1)
    f = np.concatenate([np.stack([i, i + 1, i + n], 1), np.stack([i + 1, i + n + 1, i + n], 1)])
    return p, np.concatenate([f, f[:, ::-1]]) if both else f


def grown():
    dice = np.random.default_rng(85)
    way = stair()
    bones = Bones()
    t = np.linspace(0, 1, 26)
    trunk = bones.line([[0.10 * np.sin(k * 7), -0.3 + 11.3 * k, 0.12 * np.sin(k * 5 + 2)] for k in t], np.interp(t, [0, 0.08, 0.3, 0.75, 1], [0.95, 0.78, 0.64, 0.56, 0.44]), births=list(0.02 + 0.52 * t))
    # Great limbs, then boughs that reach for the light, but not down onto the stair.
    ends = [trunk[-1]]
    end = np.arctan2(way[-1, 2], way[-1, 0]) # Where the stair leaves for the ledge.
    for i in range(7):
        a = 2 * np.pi * (i + dice.uniform(-0.2, 0.2)) / 7
        q, parent = bones.p[trunk[-1 - i % 4]].copy(), trunk[-1 - i % 4]
        w = unit([np.cos(a), 0.62, np.sin(a)])
        for k in range(9):
            q = q + w * 0.3 + dice.normal(0, 0.02, 3)
            w = unit(w + [0, 0.05, 0] + dice.normal(0, 0.10, 3))
            parent = bones.add(q, parent)
            ends.append(parent)
    goals = ball_goals(dice, 3300, np.array([0, 13.2, 0]), (7.2, 4.4, 7.2), 0.42, -0.95)
    # The crown hangs lower outside the stair, but not where the stair goes over to the ledge.
    r = np.hypot(goals[:, 0], goals[:, 2])
    aside = np.abs((np.arctan2(goals[:, 2], goals[:, 0]) - end + np.pi) % (2 * np.pi) - np.pi)
    goals = goals[goals[:, 1] > 11.2 - 2.7 * np.clip((r - 3.9) / 2.2, 0, 1) * np.clip((aside - 0.55) / 0.4, 0, 1)]
    colonize(bones, ends, goals, step=0.27, sees=2.6, takes=0.55)
    thicken(bones, 0.008, 2.35, 0.34)
    # A bough comes out when the one it stands on has.
    long = np.zeros(len(bones.p))
    for i, u in enumerate(bones.up):
        if u >= 0:
            long[i] = long[u] + np.linalg.norm(bones.p[i] - bones.p[u])
    first = set(trunk)
    most = long.max()
    for i in range(len(bones.p)):
        if i not in first:
            bones.birth[i] = 0.44 + 0.30 * (long[i] - 9) / (most - 9)
    crown = len(bones.p)
    # Shoots all the way up the stem, in leaf from its first days. They stay inside the turns of the stair.
    shoots = Bones()
    for i in range(76):
        up = 0.35 + 10.2 * (i + dice.uniform(0, 0.8)) / 76
        a = i * 2.4 + dice.uniform(-0.3, 0.3)
        birth = 0.02 + 0.52 * (up + 0.3) / 11.3
        q = np.array([np.interp(up, [bones.p[j][1] for j in trunk], [bones.p[j][k] for j in trunk]) if k != 1 else up for k in range(3)])
        w = unit([np.cos(a), 0.55, np.sin(a)])
        u = shoots.add(q, -1, 0.026, birth)
        reach = dice.uniform(0.95, 1.38) if up < 9.4 else dice.uniform(1.2, 2.0)
        for k in range(6):
            q = q + w * reach / 6
            w = unit(w + [0, -0.06, 0] + dice.normal(0, 0.14, 3))
            u = shoots.add(q, u, 0.022 - 0.003 * k, birth + 0.012 * k)
    mesh = bark(bones, 0.0135, lambda p: np.clip(0.55 + 0.07 * np.hypot(p[:, 0], p[:, 2]) + 0.03 * np.clip(3 - p[:, 1], 0, 3), 0.45, 1), flare=0.35, gnarl=0.12, bark_=1.3)
    for run in chains(shoots):
        tube(mesh, [shoots.p[j] for j in run], [shoots.r[j] for j in run], [shoots.birth[j] for j in run], 4, bark=0.9, open_=0.8)
    for i in range(9): # Roots over the marble curb.
        a = 2 * np.pi * (i + dice.uniform(-0.2, 0.2)) / 9
        k = np.linspace(0, 1, 9)[:, None]
        far = dice.uniform(2.2, 3.3)
        b = a + 0.35 * np.sin(k * 3 + i)
        run = np.concatenate([np.cos(b) * (0.45 + far * k), 1.1 * (1 - k) ** 2.6 + 0.12 * np.exp(-((0.45 + far * k - 2.4) / 0.35) ** 2) - 0.12 * k - 0.02, np.sin(b) * (0.45 + far * k)], 1)
        tube(mesh, run, np.linspace(0.26, 0.05, 9), 0.18 + 0.32 * k[:, 0], 9, bark=1.3, open_=0.8, gnarl=0.2)
    # The stair: three stems wound together, with side stems for a rail.
    n = len(way)
    k = np.linspace(0, 1, n)
    births = 0.60 + 0.36 * k # When the crown is already in leaf.
    left, right, side = strip(way, 1.0)
    for j, (off, thick) in enumerate([(-0.52, 0.24), (0.0, 0.28), (0.52, 0.24)]):
        turn_ = k * 15 + j * 2.1
        run = way + side * (off + 0.10 * np.sin(turn_))[:, None] + np.stack([np.zeros(n), -thick - 0.03 + 0.05 * np.cos(turn_), np.zeros(n)], 1)
        tube(mesh, run, thick * (0.75 + 0.25 * np.sin(np.pi * np.clip(k * 1.05, 0, 1)) + 0.1 * np.sin(turn_ * 1.7)), births, 10, bark=1.3, open_=0.8, gnarl=0.16)
    leafy = Bones()
    for which, sign in ((right, 1), (left, -1)): # The outer side is that away from the trunk.
        outer = np.hypot(which[:, 0], which[:, 2]) > np.hypot(way[:, 0], way[:, 2])
        for high, thick, wave in ((0.98, 0.045, 0.05), (0.52, 0.026, 0.09)):
            if high < 0.6 and not outer[n // 2]:
                continue
            q = way + side * sign * (WALK + 0.13 + 0.04 * np.sin(k * 40 + high))[:, None] + np.stack([np.zeros(n), high * np.clip(k * 14, 0.05, 1) * np.clip((1 - k) * 16, 0.05, 1) + wave * np.sin(k * 55 + high * 9), np.zeros(n)], 1)
            tube(mesh, q[2:-1], thick * (1 + 0.25 * np.sin(k[2:-1] * 90)), births[2:-1] + 0.05, 6, bark=1.3, open_=0.95)
            rail = leafy.line(q[4:-3], [0.01] * (n - 7), births=list(births[4:-3] + 0.08)) if outer[n // 2] else []
        for m in range(8, n - 5, 4 if outer[n // 2] else 7): # What holds the rail up grows out of the stair.
            post = np.array([way[m] + side[m] * sign * 0.6 + [0, -0.25, 0], way[m] + side[m] * sign * (WALK + 0.17) + [0, 0.25, 0], way[m + 1] + side[m] * sign * (WALK + 0.13) + [0, 0.95, 0], way[m + 1] + side[m] * sign * (WALK + 0.05) + [0, 1.12, 0]])
            tube(mesh, post, [0.075, 0.05, 0.035, 0.012], [births[m], births[m] + 0.02, births[m] + 0.05, births[m] + 0.07], 6, bark=1.3, open_=0.9)
    for m in range(14, n - 14, 13): # Arms from the trunk that carry it.
        foot = np.array([0.45 * way[m, 0] / HELIX_R, way[m, 1] - 1.5, 0.45 * way[m, 2] / HELIX_R])
        run = np.array([foot, foot * [2.2, 1, 2.2] + [0, 0.42, 0], way[m] * [0.86, 1, 0.86] + [0, -0.42, 0], way[m] * [1.12, 1, 1.12] + [0, -0.34, 0]])
        if foot[1] > 0.2:
            tube(mesh, run, [0.26, 0.19, 0.16, 0.10], births[m] + np.array([-0.05, -0.02, 0.0, 0.02]), 9, bark=1.3, open_=0.7, gnarl=0.15)
    # Steps: burls that flatten under the foot.
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(way, axis=0), axis=1))])
    count = int(far[-1] / 0.50)
    at = np.linspace(0.35, far[-1] - 0.2, count)
    spot = np.stack([np.interp(at, far, way[:, i]) for i in range(3)], 1)
    ahead = unit(np.stack([np.interp(at, far, np.gradient(way[:, i])) for i in range(3)], 1) * [1, 0, 1])
    a = dice.uniform(-0.10, 0.10, count)
    ahead = np.stack([ahead[:, 0] * np.cos(a) - ahead[:, 2] * np.sin(a), np.zeros(count), ahead[:, 0] * np.sin(a) + ahead[:, 2] * np.cos(a)], 1)
    turned = np.stack([np.cross([0, 1, 0], ahead), np.broadcast_to([0.0, 1, 0], ahead.shape), ahead], -1)
    steps = rows(spot + [0, 0.012, 0], turned, dice.uniform(0.95, 1.05, count), np.stack([dice.random(count), np.full(count, 0.9), dice.random(count), (0.60 + 0.36 * at / far[-1]) / 1.32 + 0.10], 1))
    middle = np.array([0, 10.5, 0])
    leaves = sprays(bones, [0, 1, 2], 0.68, 6.2, dice, thick=0.036, middle=middle, up=0.3, radii=(6, 4, 6), flat=0.6)
    leaves[:, 15] = (leaves[:, 15] + 0.05) / 1.32 + 0.02 # The wood's time runs a third faster than the leaves'.
    along = sprays(leafy, [0, 1, 2], 0.36, 4.6, dice, middle=[0, 5, 0], up=0.3, late=0.0)
    # And under it, where they hang.
    beneath = Bones()
    for off in (-0.74, 0.70):
        beneath.line((way + side * off + [0, -0.22, 0])[8:-10], [0.01] * (n - 18), births=list(births[8:-10] + 0.05))
    hanging = sprays(beneath, [0, 1, 2], 0.42, 5.0, dice, middle=[0, 5, 0], up=-1.5, late=0.0)
    young = sprays(shoots, [0, 1, 2], 0.54, 6.5, dice, thick=0.0225, middle=[0, 5, 0], up=0.35, late=0.0)
    young[:, 15] = (young[:, 15] + 0.05) / 1.32 + 0.03
    buds = sprays(shoots, [3], 0.34, 1.1, dice, thick=0.0195, middle=[0, 5, 0], up=0.35, late=0.0)
    buds[:, 15] = (buds[:, 15] + 0.05) / 1.32 + 0.09
    bloom = sprays(bones, [3], 0.55, 1.6, dice, thick=0.034, middle=middle, up=0.3, radii=(6, 4, 6), flat=0.3, late=0.0)
    bloom2 = np.concatenate([sprays(leafy, [3], 0.34, 1.5, dice, middle=[0, 5, 0], up=0.3, late=0.0), sprays(beneath, [3], 0.36, 1.6, dice, middle=[0, 5, 0], up=-1.0, late=0.0)])
    leaves, bloom = np.concatenate([leaves, along, hanging, young]), np.concatenate([bloom, bloom2])
    leaves, bloom = leaves[dice.permutation(len(leaves))], bloom[dice.permutation(len(bloom))]
    bloom[:, 15] = dice.uniform(0.78, 0.92, len(bloom))
    bloom = np.concatenate([bloom, buds])[dice.permutation(len(bloom) + len(buds))]
    fruits = hang(bones, 260, dice, 1.7, 0.15, 0.75, thick=0.03)
    low = hang(leafy, 34, dice, 1.0, 0.08, 1.1, thick=0.03)
    stalks(mesh, bones, larger=1.45)
    leafy.drawn = set(range(len(leafy.p))) # The rail.
    stalks(mesh, leafy, larger=1.45)
    fruits = np.concatenate([fruits, low])
    fruits[:, 15] = dice.uniform(0.92, 0.97, len(fruits))
    a, b, _ = strip(way, WALK + 0.1)
    floor_, f0 = quads(a, b)
    walls = [quads(q - [0, 0.3, 0], q + [0, 1.15, 0]) for q in (a[5:-4], b[5:-4])]
    wall, f1 = np.concatenate([w[0] for w in walls]), np.concatenate([walls[0][1], walls[1][1] + len(walls[0][0])])
    write("grown", {"bark": mesh, "solid": (floor_, None, None, None, None, f0), "rail": (wall, None, None, None, None, f1)})
    save("grown", leaves=leaves, blossom=bloom, fruit=fruits, steps=steps)
    (ROOT / "data/finale/p85_stair.json").write_text(json.dumps([[round(float(c), 3) for c in q] for q in way[::6]] + [[round(float(c), 3) for c in way[-1]]]) + "\n")
    print("grown", crown, "bones,", sum(len(p[5]) for p in mesh.parts), "triangles of bark,", len(leaves), "sprays,", len(bloom), "blossom,", len(fruits), "fruit; the way up is", round(float(far[-1]), 1), "m")


KINDS = {
    "apple": lambda: orchard("apple", 3, 1.25, 4, (0, 3.35, 0), (2.75, 1.75, 2.65), 900, 0.40, [0, 1, 2], 14.5, 62, 0.09, 0.30, sag=0.05),
    "orange": lambda: orchard("orange", 8, 1.15, 4, (0, 2.75, 0), (1.95, 1.65, 1.95), 720, 0.40, [4, 5, 6], 15.0, 58, 0.08, 0.26, blossoms=[7]),
    "pomegranate": lambda: orchard("pomegranate", 5, 0.75, 5, (0, 2.6, 0), (2.15, 1.85, 2.1), 760, 0.40, [8, 9, 10], 15.0, 38, 0.10, 0.34, sag=0.10),
    "fig": lambda: orchard("fig", 12, 0.95, 5, (0, 2.8, 0), (2.9, 1.75, 2.8), 520, 0.58, [12, 13], 8.5, 52, 0.05, 0.26, leaf_up=0.5),
    "old": lambda: orchard("old", 14, 2.35, 3, (0.2, 4.0, 0), (2.6, 1.5, 2.5), 560, 0.40, [0, 1, 2], 13.0, 26, 0.09, 0.4, sag=0.12, lean=0.35),
    "dante": dante, "bough": bough, "grown": grown,
}

if __name__ == "__main__":
    for kind in sys.argv[1:] or KINDS:
        KINDS[kind]()
