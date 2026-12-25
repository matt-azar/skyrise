#!/usr/bin/env python3
"""B12's hound: Cerberus in black stone, in parts that b12_hound.gd moves.

  tools/finale/land/b12_hound.py [PART ...] [--look]     --look also draws each part, in out/figures/

Each part is a block of clay: a grid of distances that shapes are added to and cut from, one after
another, so that locks of fur can lie over each other like tiles. Models are `b12_<part>.glb`:

  body            trunk, haunches, hind paws and tail. Its chest is at the origin and it looks to +Z
  mane            the breast, from the shoulders forward. Hung from its back edge
  leg             the left foreleg, flat on the ground. The right one is its mirror
  neck            straight, along +Z from 0 to 1 (5 m). A shader bends it
  over            what is walked on when it lies, over breast and back
  head_a, b, c    a hound with tall ears, a mastiff with cropped ones and a bloodhound with hanging ones
  jaw_a, b, c     their lower jaws, from the hinge

The points' colors: red is how open a place is, green how much it is tooth or claw, blue how much it
is tongue and gum. 
"""
import sys
from pathlib import Path

import numba
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import ROOT, noise, write

V = lambda *a: np.array(a, float)


@numba.njit(cache=True)
def _capsules(field, kind, low, cell, path, radii, flat, side, k, mark):
    """Joins a tapering bar along a path to the clay. `flat` squeezes it along `side`, which has one
    direction for each point of the path. It tells `kind` what it is made of."""
    nx, ny, nz = field.shape
    reach = radii.max() / flat + 3 * cell + k
    a0, a1 = np.zeros(3), np.zeros(3)
    for i in range(3):
        a0[i], a1[i] = path[:, i].min() - reach, path[:, i].max() + reach
    x0, x1 = max(0, int((a0[0] - low[0]) / cell)), min(nx, int((a1[0] - low[0]) / cell) + 2)
    y0, y1 = max(0, int((a0[1] - low[1]) / cell)), min(ny, int((a1[1] - low[1]) / cell) + 2)
    z0, z1 = max(0, int((a0[2] - low[2]) / cell)), min(nz, int((a1[2] - low[2]) / cell) + 2)
    for ix in range(x0, x1):
        for iy in range(y0, y1):
            for iz in range(z0, z1):
                px, py, pz = low[0] + ix * cell, low[1] + iy * cell, low[2] + iz * cell
                best = 1e9
                for s in range(len(path) - 1):
                    ax, ay, az = path[s]
                    bx, by, bz = path[s + 1, 0] - ax, path[s + 1, 1] - ay, path[s + 1, 2] - az
                    qx, qy, qz = px - ax, py - ay, pz - az
                    t = (qx * bx + qy * by + qz * bz) / (bx * bx + by * by + bz * bz + 1e-12)
                    t = min(1.0, max(0.0, t))
                    dx, dy, dz = qx - t * bx, qy - t * by, qz - t * bz
                    if flat != 1.0:
                        sx, sy, sz = side[s]
                        along = dx * sx + dy * sy + dz * sz
                        more = along * (1 / flat - 1)
                        dx, dy, dz = dx + sx * more, dy + sy * more, dz + sz * more
                    d = np.sqrt(dx * dx + dy * dy + dz * dz) - (radii[s] + (radii[s + 1] - radii[s]) * t)
                    if flat != 1.0:
                        d *= 0.5 + 0.5 * flat
                    best = min(best, d)
                was = field[ix, iy, iz]
                if best < was and mark >= 0:
                    kind[ix, iy, iz] = mark
                if k > 0:
                    h = max(k - abs(was - best), 0.0) / k
                    field[ix, iy, iz] = min(was, best) - h * h * k * 0.25
                else:
                    field[ix, iy, iz] = min(was, best)


class Clay:
    STONE, TOOTH, FLESH = 0, 1, 2

    def __init__(self, low, high, cell):
        self.low, self.cell = np.array(low, float), cell
        self.count = np.ceil((np.array(high, float) - self.low) / cell).astype(int) + 1
        self.d = np.full(self.count, 9.0, np.float32)
        self.kind = np.zeros(self.count, np.int8)

    def _box(self, at, reach):
        a = np.clip(((np.asarray(at) - reach - self.low) / self.cell).astype(int), 0, self.count)
        b = np.clip(((np.asarray(at) + reach - self.low) / self.cell).astype(int) + 2, 0, self.count)
        return tuple(slice(i, j) for i, j in zip(a, b))

    def points(self, where=None):
        where = where or tuple(slice(0, n) for n in self.count)
        return np.stack(np.meshgrid(*[self.low[i] + np.arange(s.start, s.stop) * self.cell for i, s in enumerate(where)], indexing="ij"), -1)

    def put(self, d, where, k=0.0, mark=0, cut=False):
        was = self.d[where]
        if cut:
            h = np.maximum(k - np.abs(was + d), 0) / k if k else 0
            self.kind[where] = np.where(-d > was, mark, self.kind[where]) if mark >= 0 else self.kind[where]
            self.d[where] = np.maximum(was, -d) + h * h * k * 0.25
        else:
            h = np.maximum(k - np.abs(was - d), 0) / k if k else 0
            self.kind[where] = np.where(d < was, mark, self.kind[where]) if mark >= 0 else self.kind[where]
            self.d[where] = np.minimum(was, d) - h * h * k * 0.25

    def egg(self, at, r, k=0.1, turn=(0, 0, 0), cut=False, mark=0, both=False):
        """An ellipsoid, turned about x, y and z in degrees. `both` makes its mirror too."""
        r = np.broadcast_to(np.array(r, float), 3)
        where = self._box(at, r.max() + k + 2 * self.cell)
        q = (self.points(where) - at) @ _turn(*turn)
        far = np.linalg.norm(q / r, axis=-1)
        d = far * (far - 1) / np.maximum(np.linalg.norm(q / r ** 2, axis=-1), 1e-6)
        self.put(np.where(far < 0.05, -r.min(), d), where, k, mark, cut)
        if both:
            self.egg(V(-at[0], at[1], at[2]), r, k, (turn[0], -turn[1], -turn[2]), cut, mark)

    def bar(self, path, radii, k=0.05, mark=0, both=False, flat=1.0, side=None):
        path = np.array(path, float)
        radii = np.broadcast_to(np.array(radii, float), len(path)).copy()
        side = np.broadcast_to(np.array(side if side is not None else (0, 1, 0), float), path.shape).copy()
        _capsules(self.d, self.kind, self.low, self.cell, path, radii, float(flat), side, float(k), mark)
        if both:
            self.bar(path * [-1, 1, 1], radii, k, mark, False, flat, side * [-1, 1, 1])

    def groove(self, path, radii, k=0.05, both=False, mark=-1):
        """Cuts a bar out."""
        other = Clay.__new__(Clay)
        other.low, other.cell, other.count = self.low, self.cell, self.count
        other.d, other.kind = np.full(self.count, 9.0, np.float32), np.zeros(self.count, np.int8)
        other.bar(path, radii, 0.02, 0, both)
        near = other.d < 1
        if not near.any():
            return
        a = np.argwhere(near)
        where = tuple(slice(i, j + 1) for i, j in zip(a.min(0), a.max(0)))
        self.put(other.d[where], where, k, mark, cut=True)

    def push(self, how, near=0.6):
        """Moves the surface out by how(points), for wrinkles and lumps."""
        where = np.abs(self.d) < near
        p = np.argwhere(where) * self.cell + self.low
        self.d[where] -= how(p).astype(np.float32)

    def at(self, p):
        return map_coordinates(self.d, ((np.atleast_2d(p) - self.low) / self.cell).T, order=1, mode="nearest")

    def out(self, p, e=None):
        """Which way is out of the clay."""
        e = e or self.cell
        n = np.column_stack([self.at(p + e * i) - self.at(p - e * i) for i in np.eye(3)])
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def true(self):
        """Makes the distances right again after much adding, as fur and shading need."""
        inside = self.d < 0
        far = distance_transform_edt(~inside) - distance_transform_edt(inside) + np.where(inside, 0.5, -0.5)
        far *= self.cell
        self.d = np.where(np.abs(self.d) < 1.5 * self.cell, self.d, far).astype(np.float32)

    def fur(self, flow, size, long, thick, seed=0, where=None, lift=0.5, curl=0.35, steps=9, k=0.0, flat=0.55, order=None, apart=1.25):
        """Lays locks over the surface, each tapering along `flow(points)`. `size(points)` says how large there, and none
        where it is 0. `long` and `thick` are in meters at size 1. The first laid are farthest along the flow."""
        from skimage.measure import marching_cubes
        self.true()
        dice = np.random.default_rng(seed)
        points = marching_cubes(self.d[::2, ::2, ::2], 0.0)[0] * self.cell * 2 + self.low
        points = points[dice.permutation(len(points))]
        if where is not None:
            points = points[where(points)]
        big = size(points)
        points, big = points[big > 0.05], big[big > 0.05]
        # Spread out evenly: none too near another.
        from scipy.spatial import cKDTree
        tree, gone, keep = cKDTree(points), np.zeros(len(points), bool), []
        for i in range(len(points)):
            if gone[i]:
                continue
            keep.append(i)
            gone[tree.query_ball_point(points[i], thick * apart * big[i])] = True
        points, big = points[keep], big[keep]
        base = Clay.__new__(Clay)
        base.low, base.cell, base.count, base.d = self.low, self.cell, self.count, gaussian_filter(self.d, 1.2)
        way = flow(points)
        rank = np.argsort(-(points * way).sum(1)) if order is None else np.argsort(-order(points))
        step = long * big / steps
        phase, amount, height = dice.uniform(0, 6.28, len(points)), dice.uniform(0.4, 1.3, len(points)) * curl, dice.uniform(0.75, 1.3, len(points))
        p, paths, sides = points.copy(), [], []
        for t in range(steps + 1):
            n = base.out(p, self.cell * 2)
            p = p - n * base.at(p)[:, None]
            share = t / steps
            up = thick * big * height * (0.05 + lift * share ** 1.4)
            paths.append(p + n * up[:, None])
            sides.append(n)
            w = flow(p)
            w = w - (w * n).sum(1)[:, None] * n
            w /= np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-6)
            across = np.cross(n, w)
            w = w + across * (np.sin(phase + share * 4.2) * amount)[:, None]
            p = p + w * step[:, None]
        paths, sides = np.stack(paths, 1), np.stack(sides, 1)
        t = np.linspace(0, 1, steps + 1)
        shape = np.minimum(1, 0.55 + t * 2.2) * (1 - t ** 2.2) + 0.04
        # A body of three strands for every lock, so that it looks combed and not like a leaf.
        for i in rank:
            r = thick * big[i] * 0.62 * shape
            across = np.cross(sides[i], np.gradient(paths[i], axis=0))
            across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-6)
            for s, up in ((-0.62, 0.0), (0.62, 0.0), (0.0, 0.22)):
                self.bar(paths[i] + across * (s * r)[:, None] + sides[i] * (up * r)[:, None], r * 0.62, k, -1, flat=flat, side=sides[i])
        return len(rank)

    def model(self, name, faces, look=False):
        """Writes the part, thinned and shaded."""
        import fast_simplification
        from skimage.measure import marching_cubes
        self.true()
        self.d[[0, -1]] = np.maximum(self.d[[0, -1]], self.cell)
        self.d[:, [0, -1]] = np.maximum(self.d[:, [0, -1]], self.cell)
        self.d[:, :, [0, -1]] = np.maximum(self.d[:, :, [0, -1]], self.cell)
        v, f, _, _ = marching_cubes(self.d, 0.0)
        v = (v * self.cell + self.low).astype(np.float32)
        f = _biggest(v, f[:, ::-1].astype(np.int32))
        v, f = fast_simplification.simplify(v, f, target_reduction=max(0, 1 - faces / len(f)), agg=5)
        n = self.out(v, self.cell * 0.9)
        # Turned the right way round.
        a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if (np.cross(b - a, c - a) * n[f[:, 0]]).sum(1).mean() < 0:
            f = f[:, ::-1]
        open_ = np.ones(len(v))
        for reach, amount in ((1.5, 0.2), (3.5, 0.24), (9, 0.24), (22, 0.24)):
            far = reach * self.cell
            open_ -= amount * np.clip(1 - self.at(v + n * far) / far, 0, 1)
        c = np.zeros((len(v), 4))
        c[:, 0] = np.clip(open_, 0.03, 1)
        spots = ((v - n * self.cell * 0.5 - self.low) / self.cell).T
        c[:, 1], c[:, 2] = (map_coordinates(gaussian_filter((self.kind == kind).astype(np.float32), 0.8), spots, order=1, mode="nearest") for kind in (self.TOOTH, self.FLESH))
        c[:, 3] = 1
        size = write("b12_" + name, [("part", v, n, c, f)])
        print(f"b12_{name}: {len(f)} triangles, {size // 1024} KB, {v.min(0).round(2)} to {v.max(0).round(2)}", flush=True)
        if look:
            draw(name, v, n, c, f)


def _biggest(v, f):
    """Leaves out loose crumbs."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(v)
    links = coo_matrix((np.ones(len(f) * 2), (np.concatenate([f[:, 0], f[:, 1]]), np.concatenate([f[:, 1], f[:, 2]]))), (n, n))
    _, label = connected_components(links, directed=False)
    size = np.bincount(label[f[:, 0]])
    return f[size[label[f[:, 0]]] > max(200, size.max() * 0.004)]


def _turn(a, b, c):
    a, b, c = np.radians([a, b, c])
    x = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return y @ x @ z


@numba.njit(cache=True)
def _raster(p, q, shade, f, depth, image):
    """Fills triangles, nearest in front."""
    h, w = depth.shape
    for t in range(len(f)):
        a, b, c = p[f[t, 0]], p[f[t, 1]], p[f[t, 2]]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        for y in range(max(0, int(min(a[1], b[1], c[1]))), min(h, int(max(a[1], b[1], c[1])) + 2)):
            for x in range(max(0, int(min(a[0], b[0], c[0]))), min(w, int(max(a[0], b[0], c[0])) + 2)):
                u = ((b[0] - x) * (c[1] - y) - (b[1] - y) * (c[0] - x)) / area
                v = ((c[0] - x) * (a[1] - y) - (c[1] - y) * (a[0] - x)) / area
                s = 1 - u - v
                if u < 0 or v < 0 or s < 0:
                    continue
                z = u * a[2] + v * b[2] + s * c[2]
                if z > depth[y, x]:
                    depth[y, x] = z
                    image[y, x] = u * shade[f[t, 0]] + v * shade[f[t, 1]] + s * shade[f[t, 2]]


def draw(name, v, n, c, f, views=((25, 8), (90, 5), (155, 12)), size=700):
    """Pictures from some sides, lit from the upper left."""
    from PIL import Image
    sheet = np.zeros((size, size * len(views), 3))
    low, high = v.min(0), v.max(0)
    scale = size * 0.94 / np.linalg.norm(high - low) * 1.25
    for i, (around, up) in enumerate(views):
        spin = _turn(up, 0, 0) @ _turn(0, -around, 0)
        p, m = (v - (low + high) / 2) @ spin.T, n @ spin.T
        light = np.clip(m @ (V(-0.6, 0.7, 0.45) / 1.02), 0, 1) * 0.9 + 0.12 + 0.35 * np.clip(m @ V(0.95, 0.2, -0.2), 0, 1)
        half = V(-0.6, 0.7, 1.45)
        shine = np.clip(m @ (half / np.linalg.norm(half)), 0, 1) ** 30 * 0.35
        base = np.ones((len(v), 3)) * 0.62
        base = np.where(c[:, 1:2] > 0.5, V(0.95, 0.9, 0.75), np.where(c[:, 2:3] > 0.5, V(0.65, 0.3, 0.27), base))
        color = base * (light * c[:, 0] ** 1.2)[:, None] + (shine * c[:, 0])[:, None]
        q = np.column_stack([size / 2 + p[:, 0] * scale, size / 2 - p[:, 1] * scale, p[:, 2]])
        depth, image = np.full((size, size), -1e9), np.full((size, size, 3), 0.1)
        _raster(q, q, color, f.astype(np.int64), depth, image)
        sheet[:, i * size:(i + 1) * size] = image
    folder = ROOT / "out/figures"
    folder.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    Image.fromarray((np.clip(sheet, 0, 1) ** 0.75 * 255).astype(np.uint8)).save(folder / f"b12_{name}.png")


def along(*way):
    way = V(*way) / np.linalg.norm(way)
    return lambda p: np.broadcast_to(way, p.shape).copy()


# --- Heads. The neck joins them at the origin, and they look to +Z. The jaw hangs on HINGE.
HINGE = V(0, -0.18, 0.42)

# How the three differ: muzzle (long, wide, high), skull, ears, brows, how loose the skin is.
DOGS = {
    "a": {"long": 1.2, "wide": 0.92, "high": 0.92, "skull": 0.90, "ears": "tall", "loose": 0.5, "seed": 3, "tusk": 0.95},
    "b": {"long": 0.88, "wide": 1.22, "high": 1.15, "skull": 1.10, "ears": "cropped", "loose": 1.0, "seed": 5, "tusk": 1.1},
    "c": {"long": 1.05, "wide": 1.02, "high": 1.05, "skull": 0.98, "ears": "hanging", "loose": 1.5, "seed": 8, "tusk": 0.85},
}


def head(id_, look=False):
    dog = DOGS[id_]
    long, wide, high, skull, loose = (dog[key] for key in ("long", "wide", "high", "skull", "loose"))
    tip = 0.95 + 1.22 * long # Where the nose ends.
    c = Clay((-1.35, -1.45, -0.75), (1.35, 2.0, tip + 0.45), 0.021)
    z = lambda share: 0.95 + 1.22 * long * share # Along the muzzle, from the eyes to the nose.
    # Skull, cheeks and the root of the neck.
    c.egg(V(0, 0.4, 0.24), V(0.6, 0.55, 0.7) * skull, 0.2)
    c.bar([(0, 0.05, -0.6), (0, 0.12, 0.2)], (0.66, 0.6), 0.25)
    c.egg(V(0.42 * wide, 0.05, 0.42), V(0.28, 0.46, 0.46), 0.14, (0, 0, -12), both=True) # Jaw muscles.
    c.bar([(0, 0.92 * skull, -0.25), (0, 0.98 * skull, 0.15), (0, 0.86 * skull, 0.55)], (0.07, 0.09, 0.05), 0.16) # Crest.
    c.egg(V(0.25, 0.74 * skull, 0.42), V(0.24, 0.24, 0.36), 0.12, both=True) # The forehead, steep above the muzzle.
    c.groove([(0, 0.6, 1.0), (0, 0.86 * skull, 0.7), (0, 1.0 * skull, 0.4)], (0.05, 0.05, 0.01), 0.14)
    # Muzzle: a square box with a hard edge along the bridge.
    c.bar([(0, 0.2, 0.7), (0, 0.15 * high, z(0.5)), (0, 0.13 * high, z(0.86)), (0, 0.2 * high, z(1.0))], (0.42 * wide, 0.33 * wide, 0.28 * wide, 0.17 * wide), 0.16)
    c.bar([(0.17 * wide, 0.33 * high, 0.86), (0.13 * wide, 0.32 * high, z(0.5)), (0.1 * wide, 0.33 * high, z(1.02))], (0.13, 0.1, 0.1), 0.08, both=True) # Bridge.
    c.egg(V(0.15 * wide, 0.09 * high, z(0.9)), V(0.17 * wide, 0.17 * high, 0.24), 0.05, (0, 12, 0), both=True) # Whisker pads.
    # Lips, lifted off the teeth in front and hanging behind.
    lip = [(0.47 * wide, 0.0, 0.55), (0.47 * wide, -0.17 - 0.05 * loose, z(0.12)), (0.41 * wide, -0.15 - 0.08 * loose, z(0.36)), (0.34 * wide, -0.03, z(0.62)), (0.27 * wide, 0.0, z(0.88)), (0.14 * wide, -0.02, z(1.02)), (0.02, 0.05, z(1.06))]
    c.bar(lip, (0.1, 0.12 + 0.02 * loose, 0.11, 0.07, 0.065, 0.065, 0.05), 0.07, both=True)
    # Nose: a broad pad that stands out in front, with slits at its sides.
    c.bar([(-0.12 * wide, 0.34 * high, z(1.06)), (0.12 * wide, 0.34 * high, z(1.06))], 0.105, 0.025)
    c.egg(V(0, 0.29 * high, z(1.11)), V(0.13 * wide, 0.11, 0.085), 0.03)
    c.egg(V(0.15 * wide, 0.3 * high, z(1.07)), V(0.09, 0.085, 0.09), 0.02, both=True)
    c.egg(V(0.1 * wide, 0.3 * high, z(1.17)), V(0.055, 0.05, 0.1), 0.02, (0, 18, 0), cut=True, both=True)
    c.groove([(0.13 * wide, 0.28 * high, z(1.15)), (0.24 * wide, 0.31 * high, z(1.04))], (0.028, 0.012), 0.015, both=True)
    c.groove([(0, 0.24 * high, z(1.18)), (0, 0.1, z(1.13)), (0, -0.06, z(1.08))], (0.016, 0.022, 0.03), 0.04)
    # Brows, heavy and drawn down in the middle, over deep eyes.
    c.bar([(0.11, 0.5, 1.03), (0.27, 0.6, 0.99), (0.46, 0.66, 0.82), (0.57, 0.58, 0.58)], (0.075, 0.12, 0.13, 0.08), 0.13, both=True)
    c.egg(V(0.35, 0.41, 0.99), V(0.165, 0.11, 0.17), 0.04, (0, 28, 20), cut=True, both=True)
    c.bar([(0.19, 0.31, 1.12), (0.33, 0.29, 1.1), (0.49, 0.38, 0.93)], (0.03, 0.045, 0.03), 0.025, both=True) # Lids.
    c.bar([(0.19, 0.39, 1.12), (0.33, 0.49, 1.08), (0.5, 0.52, 0.9)], (0.03, 0.045, 0.03), 0.02, both=True)
    c.bar([(0.34, 0.2, 1.1), (0.46, 0.24, 0.98), (0.56, 0.32, 0.75)], (0.035, 0.055, 0.04), 0.06, both=True) # A bag below the eye.
    c.bar([(0.58 * wide, 0.18, 0.62), (0.5 * wide, 0.12, 0.95), (0.36 * wide, 0.12, z(0.3))], (0.06, 0.08, 0.05), 0.09, both=True) # Cheekbone.
    # The snarl: folds that run back from the nose over the whole muzzle and gather below the eyes.
    def snarl(p):
        q = np.abs(p[:, 0])
        along = (p[:, 2] - 0.95) / (1.22 * long)
        there = np.clip((along + 0.08) / 0.16, 0, 1) * np.clip((0.82 - along) / 0.25, 0, 1) * np.clip((p[:, 1] - 0.02) / 0.15, 0, 1)
        wave = along * 24 / 1.22 * (0.62 + 0.38 * long) + q * 11 * (0.6 + along) - 3.0 * np.clip(0.3 - p[:, 1], 0, 1) + noise(p, 0.5, 3, 2) * 1.1
        frown = np.clip(1 - np.abs(p[:, 2] - 0.92) / 0.2, 0, 1) * np.clip((p[:, 1] - 0.55) / 0.1, 0, 1) * np.clip(1 - q / 0.3, 0, 1)
        return 0.06 * there * (np.abs(np.sin(wave)) ** 0.6 - 0.62) + 0.045 * frown * (np.abs(np.sin(q * 26 + 0.8)) ** 0.6 - 0.6)
    c.push(snarl, 0.2)
    for i in range(int(4 * loose)): # Loose skin over the cheeks.
        c.groove([(0.7 * wide, 0.3 - i * 0.12, 0.35), (0.68 * wide, 0.1 - i * 0.12, 0.6), (0.56 * wide, 0.0 - i * 0.07, 0.92)], (0.02, 0.05, 0.015), 0.08, both=True)
    # Mouth: hollowed from below, with a palate in ridges.
    where = c._box((0, -0.55, 1.2), 1.6)
    p = c.points(where)
    x, y, zz = p[..., 0], p[..., 1], p[..., 2]
    inner = np.interp(zz, [0.2, 0.6, z(0.45), z(0.9), z(1.0)], [0.36, 0.36, 0.28, 0.2, 0.0]) * wide
    roof = 0.06 + 0.05 * np.cos(np.clip(x / 0.35, -1, 1) * 1.57) + 0.007 * np.sin(zz * 27 + x * x * 20)
    throat = np.maximum(np.maximum(np.abs(x) - inner, y - roof), 0.22 - zz)
    c.put(throat * 0.9, where, 0.04, Clay.FLESH, cut=True)
    c.bar([(0.29 * wide, 0.05, z(0.4)), (0.24 * wide, 0.06, z(0.7)), (0.2 * wide, 0.05, z(0.9)), (0.02, 0.05, z(0.98))], 0.055, 0.02, Clay.FLESH, both=True) # Gums.
    # Teeth. The tusks are large, as the canto says.
    size = dog["tusk"]
    tooth = lambda path, r, k=0.012: c.bar(path, r, k, Clay.TOOTH, both=True)
    tooth([(0.21 * wide, 0.08, z(0.9)), (0.235 * wide, -0.14 * size, z(0.94)), (0.225 * wide, -0.36 * size, z(0.92)), (0.21 * wide, -0.5 * size, z(0.86))], (0.075, 0.07, 0.045, 0.008))
    for i in range(3):
        x_ = (0.035 + 0.065 * i) * wide
        tooth([(x_, 0.03, z(1.0) - 0.02 * i), (x_, -0.11 - 0.015 * i, z(1.01) - 0.025 * i)], (0.036, 0.015))
    for i, (s, h) in enumerate(((0.76, 0.11), (0.62, 0.14), (0.47, 0.19), (0.3, 0.22), (0.14, 0.16))):
        x_ = np.interp(s, [0, 0.45, 1], [0.36, 0.3, 0.21]) * wide
        tooth([(x_, 0.0, z(s) + 0.05), (x_, -h * 1.15, z(s))], (0.055, 0.01))
        tooth([(x_, 0.0, z(s) - 0.04), (x_, -h * 0.75, z(s) - 0.07)], (0.05, 0.012))
    # Lumps and pores, so that it is not smooth anywhere.
    c.push(lambda p: 0.014 * noise(p, 0.34, dog["seed"], 3) + 0.0045 * noise(p, 0.07, dog["seed"] + 4, 2), 0.15)
    # Whisker pads.
    for i in range(3):
        for j in range(4):
            c.egg(V((0.325 - 0.02 * j) * wide, 0.04 + 0.055 * i, z(0.78 + 0.06 * j)), 0.017, 0.012, both=True)
    _ears(c, dog)
    # Fur runs back from the eyes, and long over the cheeks and nape.
    def flow(p):
        w = np.column_stack([np.sign(p[:, 0]) * (0.25 + 0.3 * np.clip(0.3 - p[:, 1], 0, 1)), -0.25 - 0.5 * np.clip(0.5 - p[:, 1], 0, 1), np.full(len(p), -1.0)])
        return w / np.linalg.norm(w, axis=1, keepdims=True)
    ear = _near_ears(dog)
    c.fur(flow, lambda p: np.clip((0.62 - p[:, 2]) / 0.6, 0, 1) * np.clip((p[:, 1] + 1) * 3, 0, 1) * (ear(p) > 0.12) * (0.42 + 0.58 * np.clip((0.35 - p[:, 2]) / 0.5, 0, 1)) * (0.6 + 0.4 * np.clip(0.8 - p[:, 1], 0, 1)), 1.0, 0.15, dog["seed"], curl=0.6, lift=0.8,
          where=lambda p: (p[:, 2] > -0.6) & ~((np.abs(p[:, 0]) < 0.42) & (p[:, 1] < -0.05) & (p[:, 2] > 0.1)))
    # Short brows of hair, and a beard that hangs from the lips.
    drop = lambda p: np.column_stack([np.sign(p[:, 0]) * 0.12, np.full(len(p), -1.0), np.full(len(p), -0.45)])
    c.fur(drop, lambda p: 0.75 * (p[:, 1] < -0.13 - 0.03 * loose) * (np.abs(p[:, 0]) > 0.26 * wide) * (p[:, 2] > 0.5) * (p[:, 2] < z(0.5)) * (c.kind[tuple(((p - c.low) / c.cell).astype(int).T)] == 0), 0.42, 0.05, dog["seed"] + 1, curl=0.5, lift=0.3)
    c.model("head_" + id_, 15000, look=look)


def _ears(c, dog):
    for side in (1, -1):
        s = V(side, 1, 1)
        if dog["ears"] == "tall": # Laid back a little, like a jackal's.
            path = [V(0.36, 0.72, 0.05) * s, V(0.5, 1.12, -0.08) * s, V(0.58, 1.5, -0.24) * s, V(0.54, 1.86, -0.42) * s]
            c.bar(path, (0.24, 0.23, 0.15, 0.02), 0.08, flat=0.42, side=V(0.35 * side, 0.15, 1))
            c.groove([V(0.38, 0.84, 0.22) * s, V(0.51, 1.15, 0.06) * s, V(0.58, 1.48, -0.13) * s, V(0.56, 1.7, -0.27) * s], (0.12, 0.13, 0.07, 0.02), 0.04)
        elif dog["ears"] == "cropped": # Two torn stumps, wide and low.
            path = [V(0.52, 0.72, 0.05) * s, V(0.78, 0.92, -0.08) * s, V(1.0, 0.98 if side > 0 else 0.86, -0.22) * s]
            c.bar(path, (0.22, 0.17, 0.07), 0.08, flat=0.5, side=V(0.2 * side, 0.3, 1))
            c.groove([V(0.6, 0.8, 0.2) * s, V(0.82, 0.93, 0.05) * s, V(1.1, 1.02, -0.1) * s], (0.09, 0.1, 0.07), 0.04)
            c.egg(V(0.94, 1.08, -0.12) * s, 0.1, 0.03, cut=True)
        else: # Long leaves of skin, past the jaw.
            path = [V(0.5, 0.66, 0.0) * s, V(0.8, 0.5, 0.02) * s, V(0.92, 0.05, 0.1) * s, V(0.93, -0.45, 0.2) * s, V(0.86, -0.95 if side > 0 else -0.7, 0.28) * s, V(0.8, -1.2 if side > 0 else -0.86, 0.3) * s]
            c.bar(path, (0.17, 0.2, 0.28, 0.33, 0.25, 0.03), 0.06, flat=0.3, side=V(1, 0.12 * side, 0.1))
            for i in range(4):
                c.groove([V(0.98, 0.35, -0.12 + i * 0.09) * s, V(1.06, -0.2, -0.05 + i * 0.12) * s, V(1.0, -0.8, 0.12 + i * 0.09) * s], (0.01, 0.028, 0.01), 0.05)


def _near_ears(dog):
    def far(p):
        q = np.abs(p[:, 0])
        if dog["ears"] == "tall":
            return np.where((p[:, 1] > 0.8) & (q > 0.2) & (p[:, 2] > -0.25), 0, 1)
        if dog["ears"] == "cropped":
            return np.where((q > 0.45) & (p[:, 1] > 0.5) & (p[:, 2] > -0.3), 0, 1)
        return np.where((q > 0.62) & (p[:, 2] > -0.25), 0, 1)
    return far


def jaw(id_, look=False):
    dog = DOGS[id_]
    long, wide, loose = dog["long"], dog["wide"], dog["loose"]
    end = 0.53 + 1.22 * long * 0.9 # As far as the upper teeth, from the hinge.
    c = Clay((-0.8, -1.35, -0.45), (0.8, 0.55, end + 0.35), 0.019)
    side = [(0.38 * wide, 0.02, -0.05), (0.37 * wide, -0.1, 0.3), (0.29 * wide, -0.14, end * 0.62), (0.19 * wide, -0.13, end * 0.92), (0.0, -0.13, end)]
    c.bar(side, (0.13, 0.16, 0.13, 0.13, 0.14), 0.09, both=True)
    c.egg(V(0, -0.2, end - 0.05), V(0.2 * wide, 0.16, 0.16), 0.08) # Chin.
    c.bar([(0, -0.2, -0.1), (0, -0.23, 0.4), (0, -0.2, end * 0.9)], (0.3 * wide, 0.22 * wide, 0.12), 0.14, flat=0.45, side=(0, 1, 0)) # The floor of the mouth.
    where = c._box((0, 0.3, 0.7), 1.2)
    p = c.points(where)
    inner = np.interp(p[..., 2], [-0.4, 0.2, end * 0.6, end * 0.9, end], [0.27, 0.26, 0.19, 0.1, 0.0]) * wide
    c.put(np.maximum(np.abs(p[..., 0]) - inner, -0.12 - p[..., 1]), where, 0.05, Clay.FLESH, cut=True)
    # Lips roll outward, dark and wet, with a jagged edge at the back.
    c.bar([(0.45 * wide, 0.02, 0.05), (0.44 * wide, -0.06, 0.35), (0.35 * wide, -0.06, end * 0.62), (0.24 * wide, -0.05, end * 0.9)], (0.05, 0.075, 0.06, 0.045), 0.06, both=True)
    for i in range(7):
        s = 0.12 + i * 0.09
        c.egg(V((0.46 - 0.1 * s) * wide, -0.02, s * end), V(0.045, 0.045, 0.03), 0.03, both=True)
    # Tongue: thick, grooved, over the teeth at one side.
    lean = {"a": 0.0, "b": 0.05, "c": 0.16}[id_]
    tongue = [(0, -0.12, -0.2), (0, 0.0, 0.2), (0.0, 0.03, end * 0.5), (lean * 0.5, 0.04, end * 0.78), (lean, -0.03, end * 1.0)] + ([(lean * 1.5, -0.24, end * 1.09)] if id_ == "c" else [])
    c.bar(tongue, [0.2, 0.2, 0.17, 0.15, 0.12] + ([0.07] if id_ == "c" else []), 0.03, Clay.FLESH, flat=0.42, side=(0, 1, 0.1))
    c.groove([(0, 0.1, 0.1), (0, 0.12, end * 0.5), (lean * 0.5, 0.11, end * 0.78), (lean * 0.95, 0.03, end * 0.98)], (0.01, 0.022, 0.02, 0.008), 0.05, mark=Clay.FLESH)
    size = dog["tusk"]
    tooth = lambda path, r: c.bar(path, r, 0.012, Clay.TOOTH, both=True)
    tooth([(0.17 * wide, -0.1, end * 0.92), (0.2 * wide, 0.12 * size, end * 0.97), (0.2 * wide, 0.28 * size, end * 0.95), (0.19 * wide, 0.38 * size, end * 0.9)], (0.07, 0.062, 0.04, 0.008))
    for i in range(2):
        tooth([(0.04 + 0.055 * i, -0.06, end * 1.0), (0.04 + 0.055 * i, 0.06, end * 1.02)], (0.032, 0.014))
    for s, h in ((0.78, 0.08), (0.66, 0.1), (0.53, 0.14), (0.38, 0.17), (0.24, 0.12)):
        x_ = np.interp(s, [0, 0.6, 1], [0.35, 0.28, 0.17]) * wide
        tooth([(x_, -0.07, s * end - 0.03), (x_, h, s * end)], (0.05, 0.01))
        tooth([(x_, -0.07, s * end + 0.04), (x_, h * 0.65, s * end + 0.06)], (0.045, 0.012))
    c.push(lambda p: 0.012 * noise(p, 0.3, dog["seed"] + 20, 3) + 0.004 * noise(p, 0.07, dog["seed"] + 24, 2), 0.12)
    # "Unctuous beard and black": long wet locks from the chin.
    def flow(p):
        w = np.column_stack([-0.3 * p[:, 0] / 0.3, np.full(len(p), -1.0), -0.35 - 0.3 * np.clip(0.4 - p[:, 2], 0, 1)])
        return w / np.linalg.norm(w, axis=1, keepdims=True)
    c.fur(flow, lambda p: (p[:, 1] < -0.17) * (0.6 + 0.6 * np.clip(p[:, 2] / end, 0, 1)), 0.62, 0.058, dog["seed"] + 2, curl=0.45, lift=0.9)
    # They run together in points, away from the skin.
    dice = np.random.default_rng(dog["seed"])
    for i in range(46):
        t = dice.uniform(0.1, 1.0)
        x = dice.uniform(-1, 1) * np.interp(t, [0, 1], [0.33, 0.16]) * wide
        start = V(x, -0.24, t * end)
        n = dice.uniform(0.35, 0.95) * (0.55 + 0.45 * t)
        sway, back = dice.uniform(-0.1, 0.1), dice.uniform(0.05, 0.3)
        c.bar([start + V(sway * np.sin(u * 5 + i), -n * u, -back * u * u) + V(-x * 0.5 * u, 0, 0) for u in np.linspace(0, 1, 7)], 0.05 * np.sqrt(1 - np.linspace(0, 0.98, 7)) + 0.004, 0.02, -1)
    c.model("jaw_" + id_, 7000, look=look)


def neck(look=False):
    """Straight along +Z, 5 m, thick where it leaves the shoulders. Rings of loose skin below, a mane above."""
    c = Clay((-1.7, -1.75, -0.6), (1.7, 1.75, 5.5), 0.036)
    zs = np.linspace(-0.4, 5.3, 12)
    c.bar([(0, 0, a) for a in zs], np.interp(zs, [0, 1.2, 3.5, 5], [1.12, 0.92, 0.72, 0.68]), 0.0)
    c.bar([(0.42, -0.45, 0), (0.3, -0.42, 2.5), (0.36, -0.2, 5)], (0.4, 0.3, 0.26), 0.3, both=True) # Sinews.
    c.bar([(0, -0.8, 0), (0, -0.66, 2.5), (0, -0.52, 5)], (0.24, 0.2, 0.2), 0.2) # Windpipe.
    def rings(p):
        below = np.clip(0.35 - p[:, 1], 0, 1)
        wave = p[:, 2] + 0.25 * np.abs(p[:, 0]) + 0.12 * noise(p, 1.1, 5, 2)
        return below * (0.075 * (np.abs(np.sin(wave * 8.2)) ** 0.6 - 0.6)) + 0.03 * noise(p, 0.7, 9, 3) + 0.008 * noise(p, 0.12, 2, 2)
    c.push(rings, 0.4)
    def flow(p):
        w = np.column_stack([p[:, 0] * 0.45, -0.35 - 0.35 * np.abs(p[:, 0]), np.full(len(p), -1.0)])
        return w / np.linalg.norm(w, axis=1, keepdims=True)
    size = lambda p: np.clip((p[:, 1] + 0.5) * 1.6, 0, 1) * (0.55 + 0.6 * np.clip(p[:, 1], 0, 1)) + 0.35 * (p[:, 1] < -0.62)
    c.fur(flow, size, 1.5, 0.2, 4, curl=0.55, lift=0.95, steps=11, where=lambda p: (p[:, 2] > 0.2) & (p[:, 2] < 5.25), order=lambda p: -p[:, 2])
    c.model("neck", 15000, look=look)


# --- The trunk. The ground is y = 0 when it lies, the shoulders are at z = 0 and the rump at z = -9.
def body(look=False):
    c = Clay((-4.9, -0.7, -13.6), (4.9, 4.6, 2.4), 0.052)
    # "Belly large": it lies out on both sides, under a cage of ribs that shows.
    c.bar([(0, 1.35, 0.4), (0, 1.3, -2.2), (0, 1.15, -4.6), (0, 1.35, -7.4), (0, 1.3, -8.6)], (1.75, 1.85, 1.75, 1.6, 1.4), 0.0)
    c.bar([(0.85, 0.75, -1.0), (1.3, 0.55, -3.8), (0.95, 0.7, -6.2)], (1.35, 1.35, 1.1), 0.5, both=True)
    c.bar([(0, 2.55, 0.9), (0, 2.62, -1), (0, 2.3, -4.4), (0, 2.35, -7), (0, 1.95, -8.8)], (0.55, 0.62, 0.62, 0.62, 0.5), 0.5, flat=0.8) # The back, broad enough to walk on.
    c.egg(V(1.7, 1.75, -0.2), V(0.95, 1.35, 1.3), 0.45, (15, 0, -14), both=True) # Shoulder blades.
    c.egg(V(2.35, 1.25, 0.6), V(0.8, 0.95, 1.1), 0.35, both=True)
    # Haunches, drawn up on each side, and hind feet beside them.
    c.egg(V(2.15, 1.5, -7.7), V(1.15, 1.6, 1.95), 0.45, (-14, 0, -12), both=True)
    c.egg(V(2.85, 1.35, -6.2), V(0.72, 0.95, 0.85), 0.35, both=True)
    c.bar([(3.05, 1.2, -5.8), (3.25, 0.6, -7.2), (3.35, 0.38, -8.6)], (0.62, 0.45, 0.36), 0.25, both=True)
    c.bar([(3.35, 0.38, -8.6), (3.45, 0.3, -7.0), (3.5, 0.3, -5.6), (3.5, 0.28, -4.9)], (0.36, 0.38, 0.42, 0.4), 0.2, both=True)
    _toes(c, V(3.5, 0.28, -4.9), 0.92, both=True)
    # The tail lies down behind, thick as a trunk, and curls to one side.
    c.bar([(0, 2.0, -8.4), (0, 1.6, -9.8), (0.1, 1.05, -11.0), (0.5, 0.55, -12.0), (1.4, 0.3, -12.8), (2.5, 0.25, -12.9)], (0.75, 0.6, 0.52, 0.42, 0.32, 0.1), 0.5)
    c.true()
    # Ribs, a knotted spine and folds at the flank.
    def bones(p):
        a = np.abs(p[:, 0])
        s = p[:, 2] + 0.42 * np.clip(2.6 - p[:, 1], 0, 3) * 0.55 # Ribs lean back as they go down.
        rib = np.abs(np.sin(s * np.pi / 0.56)) ** 0.7 - 0.55
        amount = np.clip((a - 0.75) / 0.5, 0, 1) * np.clip((p[:, 1] - 0.45) / 0.6, 0, 1) * np.clip((-1.1 - p[:, 2]) / 0.5, 0, 1) * np.clip((p[:, 2] + 6.0) / 0.9, 0, 1)
        knot = np.clip(1 - a / 0.42, 0, 1) * np.clip((p[:, 1] - 1.9) * 2, 0, 1) * (np.abs(np.sin(p[:, 2] * np.pi / 0.62)) - 0.5) * 0.12 * (p[:, 2] < -0.6)
        fold = 0.07 * (np.abs(np.sin((p[:, 2] * 0.7 + p[:, 1] * 0.8) * 7)) - 0.5) * np.clip(1 - np.abs(p[:, 2] + 5.4) / 0.9, 0, 1) * (a > 1.2)
        return 0.15 * rib * amount + knot + fold + 0.05 * noise(p, 1.0, 3, 3) + 0.012 * noise(p, 0.2, 7, 2)
    c.push(bones, 0.7)
    def flow(p):
        a = np.abs(p[:, 0])
        w = np.column_stack([np.sign(p[:, 0]) * 0.35 * np.clip(a, 0, 1), -0.15 - 0.55 * np.clip(a / 1.6, 0, 1), np.full(len(p), -1.0)])
        return w / np.linalg.norm(w, axis=1, keepdims=True)
    def size(p):
        a = np.abs(p[:, 0])
        shoulders = np.clip((p[:, 2] + 2.6) / 1.6, 0, 1.15)
        crest = 0.62 * np.clip(1 - np.abs(a - 0.95) / 0.65, 0, 1) * (p[:, 1] > 1.7) * (p[:, 2] < -1)
        thigh = 0.75 * np.clip((a - 1.7) / 0.7, 0, 1) * np.clip((-6.3 - p[:, 2]) / 0.8, 0, 1) * (p[:, 1] > 0.75)
        elbow = 0.6 * (a > 2.6) * (p[:, 2] > -7) * (p[:, 1] > 0.8) * (p[:, 2] < -5)
        tail = 0.72 * (p[:, 2] < -9.3) * (a > 0.35)
        fringe = 0.6 * (p[:, 1] < 0.75) * (a > 1.5) * (p[:, 2] > -5.6) * (p[:, 1] > 0.1)
        belly = 0.42 * (noise(p, 0.9, 12, 2) > 0.02) * (a > 1.0) * (p[:, 1] > 0.5) # Tufts between the ribs, as Doré has them.
        middle = np.where((a < 0.95) & (p[:, 1] > 1.6) & (p[:, 2] < 0.8), 0.45, 1) # Short where feet go.
        return np.maximum.reduce([shoulders, crest, thigh, elbow, tail, fringe, belly]) * middle * (p[:, 1] > 0.05)
    c.fur(flow, size, 1.9, 0.3, 6, curl=0.5, lift=0.85, steps=12, apart=1.5, order=lambda p: -p[:, 2] * 1.0 - p[:, 1] * 0.7)
    c.model("body", 42000, look=look)


def _toes(c, at, size, both=False, claws=0.62):
    """Four toes in front of a paw, with claws that dig in."""
    for i, (x, forward) in enumerate(((-0.42, 0.28), (-0.15, 0.48), (0.15, 0.5), (0.42, 0.3))):
        base = at + V(x * 0.9, 0.05, 0.0) * size
        knuckle = at + V(x * 1.15, 0.2, forward * 0.7 + 0.1) * size
        tip = at + V(x * 1.25, -0.02, forward + 0.32) * size
        c.bar([base, knuckle, tip], V(0.2, 0.2, 0.165) * size, 0.06, both=both)
        c.groove([knuckle + V(-0.1, 0.17, 0.02) * size, knuckle + V(0.1, 0.17, 0.02) * size], 0.022 * size, 0.04, both=both)
        c.bar([tip + V(0, 0.07, 0.05) * size, tip + V(0, 0.1, 0.26) * size, tip + V(0, -0.03, 0.46) * size, tip + V(0, -0.26, claws) * size], V(0.1, 0.085, 0.055, 0.012) * size, 0.02, Clay.TOOTH, both=both)


def leg(look=False):
    """The left foreleg, from the elbow at the origin forward along the ground."""
    c = Clay((-1.4, -0.75, -1.6), (1.4, 2.6, 5.6), 0.045)
    c.bar([(0.0, 1.7, -0.5), (0, 0.95, -0.7), (0.0, 0.62, -0.5)], (0.95, 0.75, 0.55), 0.3)
    c.bar([(0, 0.62, -0.5), (0.02, 0.6, 0.7), (0, 0.5, 2.0), (0, 0.42, 2.9), (0, 0.45, 3.5)], (0.58, 0.6, 0.46, 0.4, 0.5), 0.2)
    c.bar([(0.24, 0.85, -0.2), (0.22, 0.72, 1.2), (0.12, 0.6, 2.6)], (0.32, 0.26, 0.12), 0.18) # Muscle, with a sinew beside it.
    c.bar([(-0.28, 0.7, 0), (-0.22, 0.62, 1.4), (-0.12, 0.55, 2.7)], (0.27, 0.2, 0.09), 0.16)
    for x in (-0.22, 0.0, 0.22):
        c.bar([(x * 0.6, 0.78, 2.6), (x * 1.2, 0.8, 3.5)], (0.05, 0.08), 0.1)
    _toes(c, V(0, 0.42, 3.5), 1.28)
    c.bar([(-0.5, 0.75, 2.7), (-0.66, 0.6, 2.95), (-0.68, 0.38, 3.12)], (0.1, 0.07, 0.012), 0.03, Clay.TOOTH) # Dewclaw.
    c.push(lambda p: 0.03 * noise(p, 0.6, 5, 3) + 0.009 * noise(p, 0.13, 6, 2), 0.3)
    flow = lambda p: _unit(np.column_stack([np.sign(p[:, 0]) * 0.2, -0.45 * np.ones(len(p)), -np.ones(len(p))]))
    c.fur(flow, lambda p: np.clip((3.0 - p[:, 2]) / 1.2, 0, 1) * (0.45 + 0.6 * np.clip((1.0 - p[:, 2]) / 1.5, 0, 1)) * (p[:, 1] > 0.15) * (0.4 + 0.6 * ((np.abs(p[:, 0]) > 0.2) | (p[:, 2] < 0.6))), 1.25, 0.2, 8, curl=0.5, lift=0.8, order=lambda p: -p[:, 2])
    c.model("leg", 14000, look=look)


def _unit(w):
    return w / np.linalg.norm(w, axis=1, keepdims=True)


# The breast is hung from the shoulders. Lying, it slopes from there to the ground in front, and is the way up.
SLOPE = 6.2, 2.85 # How far forward and how far down.


def mane(look=False):
    c = Clay((-3.3, -3.9, -1.4), (3.3, 1.2, 7.4), 0.052)
    far, down = SLOPE
    where = tuple(slice(0, n) for n in c.count)
    p = c.points(where)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    t = np.clip(z / far, -0.2, 1.1)
    top = -down * np.sign(t) * np.abs(t) ** 1.1 - 0.05
    half = np.interp(z, [-1.2, 0, 3.5, 5.8, 6.9], [2.6, 2.75, 2.5, 1.9, 0.6])
    round_ = 0.55 * np.clip(np.abs(x) / half, 0, 1) ** 3 # Falls away at both sides.
    slab = np.maximum(np.maximum(y - top + round_, top - 1.15 - y), np.maximum(np.abs(x) - half, np.maximum(-1.2 - z, z - far - 0.75)))
    c.put(slab * 0.85, where, 0, 0)
    c.d = gaussian_filter(c.d, 3.0)
    c.true()
    c.push(lambda p: 0.07 * noise(p, 1.1, 21, 3), 0.4)
    flow = lambda p: _unit(np.column_stack([0.16 * p[:, 0], -0.5 * np.ones(len(p)), np.ones(len(p))]))
    c.fur(flow, lambda p: np.where(np.abs(p[:, 0]) < 9, 0.8 + 0.35 * np.clip((np.abs(p[:, 0]) - 1.2) / 1.2, 0, 1) + 0.25 * np.clip((p[:, 2] - 4.5) / 2, 0, 1), 0) * (c.out(p)[:, 1] > -0.4), 2.2, 0.34, 9, curl=0.7, lift=0.9, steps=12, apart=1.9, order=lambda p: p[:, 2])
    c.model("mane", 16000, look=look)


def feast(look=False):
    """What is left of a table in the mud, all of one stone: a cracked slab with a ham, loaves, grapes, a fish and a jug."""
    c = Clay((-1.35, -0.75, -0.95), (1.35, 0.75, 0.95), 0.0125)
    where = tuple(slice(0, n) for n in c.count)
    p = c.points(where)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    flat = p.reshape(-1, 3)
    torn = noise(flat, 0.35, 3, 3).reshape(x.shape) * 0.07
    edge = np.maximum(np.abs(x) - 1.12 + torn, np.abs(z) - 0.62)
    slab = np.maximum(np.maximum(edge, np.abs(y + 0.09) - 0.075), -(np.abs(x - 0.42 + z * 0.35 + torn * 1.4) - 0.012)) # Broken across.
    c.put(slab, where, 0)
    c.bar([(-1.1, 0.0, -0.62), (1.1, 0.0, -0.62), (1.1, 0, 0.62), (-1.1, 0, 0.62), (-1.1, 0, -0.62)], 0.022, 0.01)
    for a, b in ((-0.75, -0.4), (0.8, 0.4), (-0.75, 0.4)): # Turned legs.
        for t, r in ((-0.16, 0.09), (-0.26, 0.05), (-0.36, 0.085), (-0.5, 0.06), (-0.62, 0.08)):
            c.egg(V(a, t, b), V(r, 0.07, r), 0.03)
    # A platter with a ham, cut open.
    c.egg(V(-0.42, 0.005, 0.02), V(0.42, 0.03, 0.31), 0.01)
    c.egg(V(-0.42, 0.05, 0.02), V(0.36, 0.035, 0.25), 0.01, cut=True)
    c.egg(V(-0.47, 0.12, 0.02), V(0.24, 0.13, 0.15), 0.03, (0, 14, 6))
    c.bar([(-0.28, 0.12, 0.0), (-0.08, 0.13, -0.05)], (0.05, 0.03), 0.04)
    c.egg(V(-0.05, 0.14, -0.035), 0.035, 0.01)
    c.egg(V(-0.06, 0.14, -0.075), 0.033, 0.01)
    for i in range(4):
        c.groove([(-0.56 + i * 0.075, 0.24, -0.16), (-0.6 + i * 0.075, 0.28, 0.02), (-0.58 + i * 0.075, 0.2, 0.2)], 0.008, 0.012)
    # Loaves, one broken.
    for at, r, a in (((0.16, 0.05, 0.36), (0.17, 0.09, 0.12), 20), ((-0.9, 0.05, 0.34), (0.15, 0.085, 0.13), -30)):
        c.egg(V(*at), V(*r), 0.01, (0, a, 0))
        for k in (-0.06, 0.0, 0.06):
            c.groove([V(at[0] + k - 0.03, at[1] + 0.09, at[2] - 0.08), V(at[0] + k + 0.03, at[1] + 0.095, at[2] + 0.08)], 0.011, 0.015)
    # A fish, with scales.
    c.bar([(-0.95, 0.03, -0.3), (-0.75, 0.05, -0.38), (-0.5, 0.045, -0.43), (-0.3, 0.02, -0.44)], (0.03, 0.06, 0.05, 0.015), 0.01)
    c.bar([(-0.31, 0.02, -0.44), (-0.2, 0.025, -0.5)], (0.012, 0.04), 0.01, flat=0.35, side=(0, 1, 0))
    c.bar([(-0.31, 0.02, -0.44), (-0.2, 0.025, -0.39)], (0.012, 0.04), 0.01, flat=0.35, side=(0, 1, 0))
    c.push(lambda q: np.where((q[:, 2] < -0.25) & (q[:, 0] < -0.35) & (q[:, 1] > 0.01), 0.005 * np.sin(q[:, 0] * 130) * np.sin(q[:, 2] * 150 + np.round(q[:, 0] * 41) * 1.57), 0), 0.05)
    # Grapes that hang over the edge.
    dice = np.random.default_rng(3)
    for i in range(46):
        t = dice.uniform(0, 1)
        c.egg(V(0.72 + dice.normal(0, 0.07) * (1.2 - t), 0.05 + 0.05 * dice.random() - max(0, t - 0.55) * 0.5, 0.3 + 0.42 * t + dice.normal(0, 0.03)), 0.036, 0.004)
    # A jug on its side.
    c.bar([(0.62, 0.115, -0.32), (0.82, 0.115, -0.36), (0.95, 0.1, -0.385), (1.02, 0.1, -0.4)], (0.11, 0.125, 0.06, 0.075), 0.03)
    c.groove([(0.98, 0.1, -0.39), (1.12, 0.1, -0.42)], 0.055, 0.01)
    c.bar([(0.7, 0.23, -0.35), (0.83, 0.29, -0.38), (0.96, 0.2, -0.4), (0.99, 0.15, -0.395)], 0.018, 0.02)
    c.push(lambda q: 0.006 * noise(q, 0.2, 5, 3) + 0.0025 * noise(q, 0.05, 6, 2), 0.05)
    c.model("feast", 12000, look=look)


BREAST = V(0, 2.72, 0.35) # Also in b12_hound.gd.


def over(look=False):
    """What the player walks on: the tops of the breast and the trunk as they lie, without the locks and steps."""
    import trimesh
    size = 0.25
    xs, zs = np.arange(-3.75, 3.76, size), np.arange(-12.5, 7.3, size)
    high = np.full((len(xs), len(zs)), -1.0)
    for name, at in (("body", V(0, 0, 0)), ("mane", BREAST)):
        mesh = trimesh.load(ROOT / f"art/models/finale_rock/b12_{name}.glb").geometry["part"]
        p = np.concatenate([mesh.vertices, mesh.triangles_center]) + at
        i, j = np.round((p[:, 0] - xs[0]) / size).astype(int), np.round((p[:, 2] - zs[0]) / size).astype(int)
        ok = (i >= 0) & (j >= 0) & (i < len(xs)) & (j < len(zs))
        np.maximum.at(high, (i[ok], j[ok]), p[ok, 1])
    high = gaussian_filter(high, 2.2, mode="nearest") - 0.04
    for j in range(1, len(zs)): # Nowhere steeper than 30 degrees on the way up.
        high[:, j] = np.maximum(high[:, j], high[:, j - 1] - 0.58 * size)
    v = np.stack([np.repeat(xs, len(zs)), high.ravel(), np.tile(zs, len(xs))], 1)
    n = len(zs)
    a = (np.arange(len(xs) - 1)[:, None] * n + np.arange(n - 1)).ravel()
    f = np.concatenate([np.stack([a, a + 1, a + n], 1), np.stack([a + 1, a + n + 1, a + n], 1)])
    write("b12_over", [("solid", v.astype(np.float32), None, None, f)])
    print("b12_over: heights along the middle", high[len(xs) // 2, ::6].round(1).tolist())


MAKE = {"feast": feast, "body": body, "mane": mane, "leg": leg, "neck": neck, **{f"head_{i}": (lambda look, i=i: head(i, look)) for i in "abc"}, **{f"jaw_{i}": (lambda look, i=i: jaw(i, look)) for i in "abc"}, "over": over}

if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(MAKE)
    for name in names:
        MAKE[name]("--look" in sys.argv)
