"""Small modeling kit for tools/moby/deep_models.py: shapes as numpy arrays, written to one GLB.

A shape is a Shape(points, normals, colors, faces). Faces wind counterclockwise from outside.
Colors are linear, with a fourth number the shaders use as they like.
"""
import json
import struct
from pathlib import Path

import numpy as np

rng = np.random.default_rng(1851)


def linear(hex_color, a=1.0):
    c = np.array([int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return np.append(c, a)


class Shape:
    def __init__(self, p, n, c, f):
        self.p, self.n, self.f = np.asarray(p, float), np.asarray(n, float), np.asarray(f, int).reshape(-1, 3)
        c = linear(c) if isinstance(c, str) else np.asarray(c, float)
        self.c = np.broadcast_to(c, (len(self.p), 4)).copy()

    def move(self, x=0, y=0, z=0):
        return Shape(self.p + [x, y, z], self.n, self.c, self.f)

    def turn(self, m):
        """Turns by a matrix, or by (axis, degrees)."""
        m = around(*m) if isinstance(m, tuple) else m
        return Shape(self.p @ m.T, self.n @ m.T, self.c, self.f)

    def size(self, x, y=None, z=None):
        s = np.array([x, x if y is None else y, x if z is None else z], float)
        n = self.n / s
        return Shape(self.p * s, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9), self.c, self.f)

    def shade(self, how):
        """how(points, normals) gives what to multiply the color by."""
        k = np.asarray(how(self.p, self.n))
        self.c[:, :3] *= k.reshape(len(self.p), -1)
        return self

    def alpha(self, how):
        self.c[:, 3] = how(self.p) if callable(how) else how
        return self

    def __add__(self, other):
        return join([self, other])


def join(shapes):
    p, n, c, f, k = [], [], [], [], 0
    for s in shapes:
        p.append(s.p); n.append(s.n); c.append(s.c); f.append(s.f + k); k += len(s.p)
    return Shape(np.concatenate(p), np.concatenate(n), np.concatenate(c), np.concatenate(f))


def around(axis, degrees):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]),
            "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


def soft(p, c, f):
    """Smooth normals for points and faces."""
    p, f = np.asarray(p, float), np.asarray(f, int).reshape(-1, 3)
    face = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    n = np.zeros_like(p)
    for i in range(3):
        np.add.at(n, f[:, i], face)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    return Shape(p, n, c, f)


def flat(p, c, f):
    """Hard edges: every face has its own corners."""
    p, f = np.asarray(p, float), np.asarray(f, int).reshape(-1, 3)
    q = p[f].reshape(-1, 3)
    n = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    n = np.repeat(n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12), 3, axis=0)
    return Shape(q, n, c, np.arange(len(q)).reshape(-1, 3))


def box(w, h, d, c, wear=0.0):
    """Stands on y = 0. `wear` pushes the corners about."""
    x, z = w / 2, d / 2
    p = np.array([[-x, 0, -z], [x, 0, -z], [x, 0, z], [-x, 0, z], [-x, h, -z], [x, h, -z], [x, h, z], [-x, h, z]], float)
    p += rng.uniform(-wear, wear, p.shape)
    f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]]
    return flat(p, c, f)


def beam(a, b, w, h, c, wear=0.0, up=(0, 1, 0)):
    """A squared timber between two points."""
    a, b = np.array(a, float), np.array(b, float)
    long = b - a
    z = long / np.linalg.norm(long)
    if abs(z.dot(up)) > 0.9:
        up = (0, 0, 1)
    x = np.cross(up, z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    s = box(w, h, np.linalg.norm(long), c, wear).move(0, -h / 2, 0)
    return s.turn(np.stack([x, y, z], 1)).move(*((a + b) / 2))


def sweep(path, radius, c, sides=8, flatten=1.0, close=True, up=(0, 1, 0)):
    """A round bar along a path. `radius` may differ at each point, `flatten` squeezes it."""
    path = np.asarray(path, float)
    k = len(path)
    radius = np.broadcast_to(np.asarray(radius, float), (k,))
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-12
    across = np.cross(way[0], up)
    if np.linalg.norm(across) < 0.1:
        across = np.cross(way[0], (1, 0, 0))
    across /= np.linalg.norm(across)
    turn = np.arange(sides) * 2 * np.pi / sides
    p = []
    for i in range(k):
        across = across - way[i] * across.dot(way[i])
        across /= np.linalg.norm(across)
        over = np.cross(across, way[i])
        p.append(path[i] + radius[i] * (np.outer(np.cos(turn), across) + flatten * np.outer(np.sin(turn), over)))
    p = np.concatenate(p)
    f = []
    for i in range(k - 1):
        for j in range(sides):
            a, b = i * sides + j, i * sides + (j + 1) % sides
            f += [[a, b, a + sides], [b, b + sides, a + sides]]
    if close:
        p = np.concatenate([p, path[[0, -1]]])
        for j in range(sides):
            f += [[k * sides, (j + 1) % sides, j], [k * sides + 1, (k - 1) * sides + j, (k - 1) * sides + (j + 1) % sides]]
    return outward(soft(p, c, f), path)


def outward(s, path=None):
    """Turns a closed shape right side out."""
    q = s.p[s.f]
    q = q - s.p.mean(0)
    if np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, 1], q[:, 2])).sum() < 0:
        s.f = s.f[:, ::-1]
        s.n = -s.n
    return s


def lathe(outline, c, sides=20):
    """Spins [radius, height] points, going up the outside."""
    o = np.asarray(outline, float)
    k = len(o)
    t = np.arange(sides + 1) * 2 * np.pi / sides
    p = np.stack([np.outer(o[:, 0], np.sin(t)), np.repeat(o[:, 1:2], sides + 1, 1), np.outer(o[:, 0], np.cos(t))], -1).reshape(-1, 3)
    f = []
    for i in range(k - 1):
        for j in range(sides):
            a = i * (sides + 1) + j
            f += [[a, a + 1, a + sides + 1], [a + 1, a + sides + 2, a + sides + 1]]
    way = np.gradient(o, axis=0)
    n = np.stack([way[:, 1], -way[:, 0]], 1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    n = np.stack([np.outer(n[:, 0], np.sin(t)), np.repeat(n[:, 1:2], sides + 1, 1), np.outer(n[:, 0], np.cos(t))], -1).reshape(-1, 3)
    return Shape(p, n, c, f)


def sheet(points, c, normals=None):
    """A grid of points [rows, columns, 3]. Seen from the side where rows x columns points."""
    h, w = points.shape[:2]
    i = np.arange(h * w).reshape(h, w)
    a, b, d, e = i[:-1, :-1], i[:-1, 1:], i[1:, :-1], i[1:, 1:]
    f = np.concatenate([np.stack([a, d, b], -1).reshape(-1, 3), np.stack([b, d, e], -1).reshape(-1, 3)])
    return soft(points.reshape(-1, 3), c, f)


# Clay: a shape as a function that says how far each point is from its surface.

def net(field, low, high, step, c):
    """Surface nets over field(x, y, z), which is below 0 inside."""
    low, high = np.array(low, float), np.array(high, float)
    axes = [np.arange(low[i], high[i] + step, step) for i in range(3)]
    grid = np.meshgrid(*axes, indexing="ij")
    v = field(*grid).astype(np.float32)
    v[[0, -1]] = np.maximum(v[[0, -1]], 1e-3); v[:, [0, -1]] = np.maximum(v[:, [0, -1]], 1e-3); v[:, :, [0, -1]] = np.maximum(v[:, :, [0, -1]], 1e-3)
    inside = v < 0
    shape = np.array(v.shape) - 1
    total, count = np.zeros((*shape, 3)), np.zeros(shape)
    corners = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
    cut = lambda a, o: a[o[0]:o[0] + shape[0], o[1]:o[1] + shape[1], o[2]:o[2] + shape[2]]
    for a in corners:
        for axis in range(3):
            if a[axis]:
                continue
            b = list(a); b[axis] = 1
            va, vb = cut(v, a), cut(v, b)
            cross = (va < 0) != (vb < 0)
            t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            for k in range(3):
                total[..., k] += np.where(cross, a[k] + (t if k == axis else 0), 0)
            count += cross
    used = count > 0
    index = -np.ones(shape, int)
    index[used] = np.arange(used.sum())
    p = low + (np.argwhere(used) + total[used] / count[used][:, None]) * step
    f = []
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        a = inside.take(range(v.shape[axis] - 1), axis)
        b = inside.take(range(1, v.shape[axis]), axis)
        for flip, where in ((False, a & ~b), (True, ~a & b)):
            at = np.argwhere(where)
            at = at[(at[:, u] > 0) & (at[:, w] > 0) & (at[:, u] < shape[u]) & (at[:, w] < shape[w])]
            quad = []
            for du, dw in ((1, 1), (0, 1), (0, 0), (1, 0)):
                q = at.copy(); q[:, u] -= du; q[:, w] -= dw
                quad.append(index[q[:, 0], q[:, 1], q[:, 2]])
            q = np.stack(quad, 1)
            q = q[:, ::-1] if flip else q
            f += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return outward(soft(p, c, np.concatenate(f)))


def blob(a, b, r):
    """Smooth union of two distances."""
    h = np.clip(0.5 + 0.5 * (b - a) / r, 0, 1)
    return b + (a - b) * h - r * h * (1 - h)


def ball(x, y, z, at, size):
    s = np.broadcast_to(np.asarray(size, float), (3,))
    q = np.sqrt(((x - at[0]) / s[0]) ** 2 + ((y - at[1]) / s[1]) ** 2 + ((z - at[2]) / s[2]) ** 2)
    return (q - 1) * s.min()


def rod(x, y, z, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / d.dot(d), 0, 1)
    return np.sqrt((x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + (z - a[2] - t * d[2]) ** 2) - (ra + (rb - ra) * t)


def _lattice(i, j, k, seed):
    q = np.sin(i * 127.1 + j * 311.7 + k * 74.7 + seed * 53.3) * 43758.5453
    return q - np.floor(q)


def noise(x, y, z, seed=0):
    """Smooth noise from -1 to 1."""
    i, j, k = np.floor(x), np.floor(y), np.floor(z)
    a, b, c = x - i, y - j, z - k
    a, b, c = (t * t * (3 - 2 * t) for t in (a, b, c))
    out = 0
    for u in (0, 1):
        for v in (0, 1):
            for w in (0, 1):
                out = out + _lattice(i + u, j + v, k + w, seed) * (a if u else 1 - a) * (b if v else 1 - b) * (c if w else 1 - c)
    return out * 2 - 1


def rough(x, y, z, seed=0, layers=4):
    return sum(noise(x * 2 ** i, y * 2 ** i, z * 2 ** i, seed + i) * 0.5 ** i for i in range(layers)) / 1.6


def curve(points, steps=8):
    """A smooth path through points."""
    p = np.asarray(points, float)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, steps, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


def thin(s, keep):
    """Keeps this share of the triangles. Needs the packages fast-simplification and scipy."""
    import fast_simplification
    from scipy.spatial import cKDTree
    p, f = fast_simplification.simplify(s.p.astype("f4"), s.f.astype("i4"), 1 - keep)
    near = cKDTree(s.p).query(p)[1]
    return Shape(p, s.n[near], s.c[near], f)


def save(path, shapes):
    """Writes named shapes to one GLB."""
    blobs, views, accessors, meshes, nodes = [], [], [], [], []

    def put(data, target, kind, component, count, **more):
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": sum(map(len, blobs)), "byteLength": len(raw), "target": target})
        blobs.append(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": count, "type": kind, **more})
        return len(accessors) - 1

    for name, s in shapes.items():
        p, k = s.p.astype("<f4"), len(s.p)
        color = s.c.clip(0, 1)
        color[:, :3] **= 0.5 # The shaders square it again, which keeps dark colors apart.
        color = (color * 255 + 0.5).astype("u1")
        big = k > 65535
        laid = {"TEXCOORD_0": put(s.uv.astype("<f4"), 34962, "VEC2", 5126, k)} if hasattr(s, "uv") else {}
        meshes.append({"name": name, "primitives": [{"attributes": {**laid,
            "POSITION": put(p, 34962, "VEC3", 5126, k, min=p.min(0).tolist(), max=p.max(0).tolist()),
            "NORMAL": put(s.n.astype("<f4"), 34962, "VEC3", 5126, k),
            "COLOR_0": put(color, 34962, "VEC4", 5121, k, normalized=True)},
            "indices": put(s.f.astype("<u4" if big else "<u2").reshape(-1), 34963, "SCALAR", 5125 if big else 5123, s.f.size)}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1})
    body = b"".join(blobs)
    head = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
        "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(body)}]}).encode()
    head += b" " * (-len(head) % 4)
    Path(path).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(body)) + struct.pack("<II", len(head), 0x4E4F534A) + head
        + struct.pack("<II", len(body), 0x004E4942) + body)
