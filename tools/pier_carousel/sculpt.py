"""A small sculptor's kit for the Grand Carousel: soft shapes that melt together, carved
locks and fins, and a writer for .glb files. Meters, +Y up, facing -Z.

Shapes are fields of distances on a grid. `surface` turns one into a light mesh whose
normals come from the full field, so it keeps its curves with few triangles.

Each point of a mesh carries a color, and in its alpha what it is: PAINT, GILT, LEATHER or
GLASS. Its texture coordinates hold how open it is to the light, and how much hands and
elbows would rub it. game/props/pier/carousel_paint.gdshader reads them.

Needs numpy, scipy, scikit-image and fast-simplification.
"""
import json
import math
import struct
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[2] / "art/models/pier_carousel"
PAINT, LEATHER, GILT, GLASS = 0.0, 0.33, 0.67, 1.0


def rgb(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def curve(points, steps):
    """A smooth line through points, each a list of any numbers."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for t in np.arange(steps) / steps:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


def melt(a, b, k):
    """The smaller of two distances, with a fillet of size k where they meet."""
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4


class Clay:
    """A field over a box, in which shapes can be added and carved."""

    def __init__(self, low, high, step=0.008):
        self.low, self.step = np.array(low, np.float32), step
        self.size = np.ceil((np.array(high) - low) / step).astype(int) + 1
        self.field = np.full(self.size, 0.6, np.float32)
        self.axes = [self.low[i] + step * np.arange(self.size[i], dtype=np.float32) for i in range(3)]

    def near(self, low, high, margin=0.09):
        a = np.clip(np.floor((np.min([low, high], 0) - margin - self.low) / self.step).astype(int), 0, self.size - 1)
        b = np.clip(np.ceil((np.max([low, high], 0) + margin - self.low) / self.step).astype(int) + 1, 1, self.size)
        cut = tuple(slice(i, max(j, i + 1)) for i, j in zip(a, b))
        return cut, np.stack(np.meshgrid(*[axis[c] for axis, c in zip(self.axes, cut)], indexing="ij"), -1)

    def _put(self, cut, d, k, carve):
        self.field[cut] = -melt(-self.field[cut], d, k) if carve else melt(self.field[cut], d, k)

    def bone(self, a, b, ra, rb, k=0.03, squash=1.0, side=(1, 0, 0), carve=False):
        """A bar from a to b whose radius goes from ra to rb. `squash` thins it toward `side`."""
        a, b, side = np.array(a, np.float32), np.array(b, np.float32), np.array(side, np.float32)
        most = max(ra, rb) * max(squash, 1)
        cut, p = self.near(np.minimum(a, b) - most, np.maximum(a, b) + most)
        q, along = p - a, b - a
        t = np.clip(q @ along / max(float(along @ along), 1e-9), 0, 1)
        q = q - t[..., None] * along
        if squash != 1:
            q = q + side * ((q @ side) * (1 / squash - 1))[..., None]
        self._put(cut, (np.sqrt((q * q).sum(-1)) - (ra + (rb - ra) * t)) * min(squash, 1), k, carve)

    def ball(self, at, r, k=0.03, squash=1.0, side=(1, 0, 0), carve=False):
        self.bone(at, np.array(at) + (0, 1e-5, 0), r, r, k, squash, side, carve)

    def egg(self, at, radii, k=0.03, axes=None, carve=False):
        """An ellipsoid. `axes` are three rows, for one that leans."""
        r = np.array(radii, np.float32)
        cut, p = self.near(np.array(at) - r.max(), np.array(at) + r.max())
        q = p - np.array(at, np.float32)
        if axes is not None:
            q = q @ np.array(axes, np.float32).T
        n = np.sqrt(((q / r) ** 2).sum(-1))
        self._put(cut, n * (n - 1) / (np.sqrt(((q / (r * r)) ** 2).sum(-1)) + 1e-6), k, carve)

    def chain(self, points, k=0.03, squash=1.0, side=(1, 0, 0), steps=3):
        """Bones through [x, y, z, radius] points, smoothly."""
        line = curve(points, steps)
        for a, b in zip(line, line[1:]):
            self.bone(a[:3], b[:3], a[3], b[3], k, squash, side)

    def points(self):
        return np.stack(np.meshgrid(*self.axes, indexing="ij"), -1)

    def at(self, points, field=None):
        from scipy.ndimage import map_coordinates
        where = (np.asarray(points) - self.low) / self.step
        return map_coordinates(self.field if field is None else field, where.T, order=1, mode="nearest")

    def slope(self, points, field=None, e=0.006):
        return unit(np.stack([self.at(points + d, field) - self.at(points - d, field) for d in np.eye(3) * e], -1))

    def hug(self, points, out):
        """Moves points that are too deep up to `out` above the surface."""
        points = np.array(points, float)
        for _ in range(6):
            d = self.at(points)
            points += self.slope(points) * np.maximum(out - d, 0)[:, None]
        return points

    def light(self, points, normals):
        """How open each point is to the light, and how much it sticks out."""
        open_ = np.ones(len(points))
        for h, w in ((0.012, 0.25), (0.03, 0.3), (0.06, 0.35)):
            open_ -= w * np.clip(1 - self.at(points + normals * h) / h, 0, 1)
        out = np.clip((self.at(points - normals * 0.012) + 0.012) / 0.012 * 1.6, 0, 1)
        return np.stack([np.clip(open_, 0, 1), out], -1)


class Mesh:
    detail = 1.0 # Share of the triangles that carved surfaces ask for.

    def __init__(self):
        self.p, self.n, self.c, self.u, self.f, self.count = [], [], [], [], [], 0

    def add(self, points, normals, colors, uv, faces):
        self.p.append(np.asarray(points, float)); self.n.append(np.asarray(normals, float))
        self.c.append(np.asarray(colors, float)); self.u.append(np.asarray(uv, float))
        self.f.append(np.asarray(faces, int).reshape(-1, 3) + self.count)
        self.count += len(points)

    def all(self):
        return [np.concatenate(x) for x in (self.p, self.n, self.c, self.u, self.f)]

    def triangles(self):
        return sum(len(f) for f in self.f)

    def place(self, other, at=(0, 0, 0), yaw=0.0, scale=1.0):
        """Adds a copy of another mesh, turned `yaw` degrees around the upright axis."""
        s, c = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        turn = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        p, n, col, u, f = other.all()
        self.add(p @ turn.T * scale + np.array(at), n @ turn.T, col, u, f)

    # Smooth shapes

    def surface(self, clay, color, kind=PAINT, faces=3000, field=None, over=None, shade=None, under=None):
        """The skin of a field. `over` drops what lies on that field and `under`
        what lies inside that one, where nobody sees it.
        `shade` gives colors for points and normals instead of one color."""
        import fast_simplification
        from skimage.measure import marching_cubes
        f = clay.field if field is None else field
        points, tris, _, _ = marching_cubes(f, 0.0, spacing=(clay.step,) * 3)
        points = points + clay.low
        if over is not None:
            low = clay.at(points, over) < 0.0045
            tris = tris[~low[tris].all(1)]
        if under is not None:
            deep = clay.at(points, under) < 0
            tris = tris[~deep[tris].all(1)]
        share = 1 - self.detail * faces / max(len(tris), 1)
        if share > 0:
            points, tris = fast_simplification.simplify(points.astype(np.float32), tris.astype(np.int32), share, agg=4)
        used, tris = np.unique(tris, return_inverse=True)
        points, tris = points[used].astype(float), tris.reshape(-1, 3)
        normals = clay.slope(points, f)
        a, b, c = (points[tris[:, i]] for i in range(3))
        wrong = (np.cross(b - a, c - a) * normals[tris].sum(1)).sum(1) < 0
        if wrong.mean() > 0.5:
            tris = tris[:, ::-1]
        colors = shade(points, normals) if shade else np.tile(color, (len(points), 1))
        if colors.shape[1] == 3:
            colors = np.hstack([colors, np.full((len(points), 1), kind)])
        self.add(points, normals, colors, clay.light(points, normals), tris)

    def grid(self, rows, color, kind=PAINT, ring=False, clay=None, uv=None, flip=False, open_=1.0, rub=0.3):
        """A skin over rows of points."""
        rows = np.asarray(rows, float)
        n, m = rows.shape[:2]
        points = rows.reshape(-1, 3)
        i, j = np.meshgrid(np.arange(n - 1), np.arange(m if ring else m - 1), indexing="ij")
        a, b = (i * m + j).ravel(), (i * m + (j + 1) % m).ravel()
        faces = np.concatenate([np.stack([a, b, a + m], 1), np.stack([b, b + m, a + m], 1)])
        if flip:
            faces = faces[:, ::-1]
        normals = np.zeros_like(points)
        x, y, z = (points[faces[:, q]] for q in range(3))
        face = np.cross(y - x, z - x)
        faces = faces[np.linalg.norm(face, axis=1) > 1e-10]
        for q in range(3):
            np.add.at(normals, faces[:, q], np.cross(points[faces[:, 1]] - points[faces[:, 0]], points[faces[:, 2]] - points[faces[:, 0]]))
        normals = unit(normals)
        color = np.asarray(color, float)
        colors = np.tile(color, (len(points), 1)) if color.ndim == 1 else color.reshape(-1, color.shape[-1])
        if colors.shape[1] == 3:
            colors = np.hstack([colors, np.full((len(points), 1), kind)])
        if uv is None:
            uv = np.tile([open_, rub], (len(points), 1)) if clay is None else clay.light(points, normals)
        self.add(points, normals, colors, uv, faces)

    def lock(self, path, width, thick, color, out, kind=PAINT, sides=6, steps=3, clay=None, root=0.7, streak=0.75, swell=0.35):
        """A carved lock of hair, or a feather: flat, swelling and then tapering to a point.
        `out` is the way its broad face looks, one for all of it or one for each point."""
        line = curve(path, steps)
        n = len(line)
        out = np.broadcast_to(np.asarray(out, float), (len(path), 3)) if np.ndim(out) == 1 else np.asarray(out, float)
        faces_ = curve(out, steps)
        rows, colors = [], []
        for i, at in enumerate(line):
            t = i / (n - 1)
            size = min(1.0, root + (1 - root) * t / swell) if t < swell else max(math.cos((t - swell) / (1 - swell) * math.pi / 2), 0.0) ** 0.8
            along = unit(line[min(i + 1, n - 1)] - line[max(i - 1, 0)])
            face = unit(faces_[i] - along * faces_[i].dot(along))
            across = np.cross(along, face)
            row, tone = [], []
            for a in np.arange(sides) / sides * math.tau:
                row.append(at + (across * math.cos(a) * width / 2 + face * math.sin(a) * thick / 2) * size)
                tone.append(np.asarray(color)[:3] * (streak + (1.08 - streak) * max(math.sin(a), 0)) * (0.8 + 0.3 * t))
            rows.append(row)
            colors.append(tone)
        self.grid(rows, np.clip(np.array(colors), 0, 1), kind, ring=True, clay=clay)

    def tube(self, path, radius, color, kind=GILT, sides=6, steps=1, clay=None, open_=1.0, caps=False):
        line = curve([list(p) for p in path], steps) if steps > 1 else np.array(path, float)
        radius = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(np.atleast_1d(radius))), np.atleast_1d(radius))
        rows, across = [], None
        for i, at in enumerate(line):
            along = unit(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)])
            if across is None:
                across = np.cross(along, [0, 0, 1] if abs(along[2]) < 0.9 else [0, 1, 0])
            across = unit(across - along * across.dot(along))
            up = np.cross(along, across)
            rows.append([at + (across * math.cos(a) + up * math.sin(a)) * radius[i] for a in np.arange(sides) / sides * math.tau])
        if caps:
            rows = [[line[0]] * sides] + rows + [[line[-1]] * sides]
        self.grid(rows, color, kind, ring=True, clay=clay, open_=open_)

    def turned(self, outline, color, kind=PAINT, sides=16, at=(0, 0, 0), sharp=True, open_=1.0, colors=None, rub=0.3):
        """Spins [radius, height] points around the upright axis. `sharp` keeps every corner."""
        ways = np.arange(sides) / sides * math.tau
        row = lambda r, h: [(r * math.sin(a) + at[0], h + at[1], r * math.cos(a) + at[2]) for a in ways]
        if not sharp:
            self.grid([row(*q) for q in outline], color, kind, ring=True, open_=open_, rub=rub)
            return
        for i, (a, b) in enumerate(zip(outline, outline[1:])):
            self.grid([row(*a), row(*b)], colors[i] if colors else color, kind, ring=True, open_=open_, rub=rub)

    def ball(self, at, r, color, kind=PAINT, sides=8, squash=(1, 1, 1), open_=1.0):
        rows = [[(at[0] + math.sin(a) * math.sin(t) * r * squash[0], at[1] - math.cos(t) * r * squash[1], at[2] + math.cos(a) * math.sin(t) * r * squash[2])
                 for a in np.arange(sides) / sides * math.tau] for t in np.linspace(0.02, math.pi - 0.02, max(sides // 2, 3) + 1)]
        self.grid(rows, color, kind, ring=True, open_=open_)

    def fan(self, base, tips, color, edge, pleats=0.012, thick=0.012, clay=None, kind=PAINT, notch=0.12, across=4):
        """A fin or a wing: ribs from points on `base` to points on `tips`, pleated between them."""
        base, tips = np.array(base, float), np.array(tips, float)
        m = len(base)
        q = np.linspace(0, m - 1, (m - 1) * 2 + 1)
        lerp = lambda v: np.stack([np.interp(q, np.arange(m), v[:, k]) for k in range(3)], -1)
        a, b = lerp(base), lerp(tips)
        valley = (np.arange(len(q)) % 2)[:, None]
        b = b + (a - b) * valley * notch
        middle = unit(np.cross(b[-1] - a[0], b[0] - a[-1])) if m > 1 else np.array([1, 0, 0])
        for side in (1, -1):
            rows, tones = [], []
            for t in np.linspace(0, 1, across + 1):
                bulge = thick * (1 - t) * 0.5 + 0.002
                rows.append(a + (b - a) * t + middle * side * (bulge - valley * pleats * side * 0.0) + middle * pleats * (0.5 - valley) * min(t * 2, 1))
                tones.append(np.array([np.clip((np.array(color) * (1 - t) + np.array(edge) * t) * (1.0 - 0.25 * v[0]), 0, 1) for v in valley]))
            self.grid(rows, np.array(tones), kind, clay=clay, flip=side < 0)

    # Joinery

    def box(self, size, at, color, kind=PAINT, bevel=0.0, turn=None, open_=1.0, rub=0.3):
        """A box with cut edges. `at` is its middle and `turn` a 3x3 matrix."""
        h, faces, points, normals = np.array(size, float) / 2, [], [], []
        e = min(bevel, h.min() * 0.9)
        turn = np.eye(3) if turn is None else np.array(turn)

        def quad(corners):
            corners = np.array(corners, float)
            n = np.cross(corners[1] - corners[0], corners[2] - corners[0])
            if n.dot(corners.mean(0)) < 0:
                corners, n = corners[::-1], -n
            k = len(points)
            points.extend(corners); normals.extend([unit(n)] * len(corners))
            faces.extend([(k, k + i, k + i + 1) for i in range(1, len(corners) - 1)])

        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            for s in (-1, 1):
                q = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    v = np.zeros(3); v[i] = s * h[i]; v[j] = a * (h[j] - e); v[k] = b * (h[k] - e)
                    q.append(v)
                quad(q)
                if e > 0:
                    for t in (-1, 1): # Edges along k
                        q = []
                        for w, first in ((-1, True), (1, True), (1, False), (-1, False)):
                            v = np.zeros(3); v[k] = w * (h[k] - e)
                            v[i], v[j] = (s * h[i], t * (h[j] - e)) if first else (s * (h[i] - e), t * h[j])
                            q.append(v)
                        quad(q)
        if e > 0:
            for s in np.array(np.meshgrid((-1, 1), (-1, 1), (-1, 1))).T.reshape(-1, 3):
                quad([s * (h - e) + s * e * np.eye(3)[i] for i in range(3)])
        points, normals = np.array(points) @ turn.T + np.array(at), np.array(normals) @ turn.T
        self.add(points, normals, np.tile([*color[:3], kind], (len(points), 1)), np.tile([open_, rub], (len(points), 1)), faces)

    def quad(self, corners, color, kind=PAINT, uv=None, open_=1.0, rub=0.2, normal=None):
        """A flat piece, counterclockwise seen from its front. `uv` is for pictures."""
        corners = np.array(corners, float)
        n = unit(np.cross(corners[1] - corners[0], corners[2] - corners[0])) if normal is None else np.array(normal)
        self.add(corners, np.tile(n, (len(corners), 1)), np.tile([*color[:3], kind], (len(corners), 1)),
                 np.tile([open_, rub], (len(corners), 1)) if uv is None else uv, [(0, i, i + 1) for i in range(1, len(corners) - 1)])


def write(name, meshes):
    """Saves a .glb with a node for each named mesh. Alpha says what a point is made of."""
    OUT.mkdir(parents=True, exist_ok=True)
    data, views, readers, nodes, made, looks = bytearray(), [], [], [], [], []

    def put(array, kind, type_, target, normalized=False, bounds=False):
        while len(data) % 4:
            data.append(0)
        raw = array.tobytes()
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), "target": target})
        data.extend(raw)
        reader = {"bufferView": len(views) - 1, "componentType": kind, "count": len(array) if array.ndim > 1 else array.size, "type": type_}
        if normalized:
            reader["normalized"] = True
        if bounds:
            reader |= {"min": array.min(0).tolist(), "max": array.max(0).tolist()}
        readers.append(reader)
        return len(readers) - 1

    for id, mesh in meshes.items():
        p, n, c, u, f = mesh.all()
        look = id.rsplit("-", 1)[-1] if "-" in id else "paint"
        if look not in looks:
            looks.append(look)
        made.append({"name": id, "primitives": [{"material": looks.index(look), "attributes": {
            "POSITION": put(p.astype("<f4"), 5126, "VEC3", 34962, bounds=True), "NORMAL": put(unit(n).astype("<f4"), 5126, "VEC3", 34962),
            "TEXCOORD_0": put(u.astype("<f4"), 5126, "VEC2", 34962),
            "COLOR_0": put((np.clip(c, 0, 1) * 255 + 0.5).astype("u1"), 5121, "VEC4", 34962, normalized=True)},
            "indices": put(f.reshape(-1).astype("<u2" if len(p) < 65536 else "<u4"), 5123 if len(p) < 65536 else 5125, "SCALAR", 34963)}]})
        nodes.append({"name": id.rsplit("-", 1)[0], "mesh": len(made) - 1})
        print(f"{name}/{id}: {len(f)} triangles")
    while len(data) % 4:
        data.append(0)
    about = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise tools/pier_carousel"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": made, "materials": [{"name": look, "pbrMetallicRoughness": {"metallicFactor": 0}} for look in looks],
        "buffers": [{"byteLength": len(data)}], "bufferViews": views, "accessors": readers}, separators=(",", ":")).encode()
    about += b" " * (-len(about) % 4)
    (OUT / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(about) + len(data)) + struct.pack("<I4s", len(about), b"JSON") + about
                                      + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))


def sketch(meshes, path, yaw=60, pitch=10, size=700, half=1.0, center=(0, 0, 0)):
    """A quick picture, to look at while carving."""
    from PIL import Image, ImageDraw
    s, c, e, g = math.sin(math.radians(yaw)), math.cos(math.radians(yaw)), math.sin(math.radians(pitch)), math.cos(math.radians(pitch))
    right, back = np.array([c, 0, -s]), np.array([s * g, e, c * g])
    up = np.cross(back, right)
    picture = Image.new("RGB", (size, size), (120, 126, 132))
    draw = ImageDraw.Draw(picture)
    shapes = []
    for mesh in meshes:
        p, n, col, u, f = mesh.all()
        q = p - np.array(center)
        x, y, z = q @ right, q @ up, q @ back
        facing = (np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) @ back) > 0
        light = unit([0.5, 0.8, 0.5]) @ np.stack([right, up, back])
        bright = (0.35 + 0.75 * np.clip(n @ light, 0, 1)) * (0.35 + 0.65 * u[:, 0])
        shown = np.clip(col[:, :3] * bright[:, None], 0, 1)
        for tri in f[facing]:
            shapes.append((z[tri].mean(), [(size / 2 + x[i] / half * size / 2, size / 2 - y[i] / half * size / 2) for i in tri], tuple((shown[tri].mean(0) * 255).astype(int))))
    for _, poly, color in sorted(shapes, key=lambda q: q[0]):
        draw.polygon(poly, fill=color)
    picture.save(path)
