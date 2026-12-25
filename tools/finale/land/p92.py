#!/usr/bin/env python3
"""92, Jupiter: an open book as large as a field. See docs/divine_comedy.md.

  tools/finale/land/p92.py [page] [leaves] [frame] [quill] [snail]   everything if nothing is named

Its shape is in p92_shape.py and what is written on it in p92_draw.py. The light is painted into the
points as rock.py does it, but looked for in a grid of distances, as the leaves are too thin to carve.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from numba import njit, prange
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from rock import *
import p92_draw as D
import p92_shape as A

LOW, HIGH, CELL = np.array([-128.0, -12.0, -84.0]), np.array([68.0, 84.0, 72.0]), 0.7
MAPS = ROOT / "art/textures/finale_p92"


# Light.

@njit(cache=True)
def _read(grid, x, y, z):
    x, y, z = (x - -128.0) / 0.7, (y - -12.0) / 0.7, (z - -84.0) / 0.7
    if x < 0 or y < 0 or z < 0 or x >= grid.shape[0] - 1.01 or y >= grid.shape[1] - 1.01 or z >= grid.shape[2] - 1.01:
        return 6.0
    i, j, k = int(x), int(y), int(z)
    f, g, h = x - i, y - j, z - k
    s = 0.0
    for a in range(2):
        for b in range(2):
            for c in range(2):
                s += grid[i + a, j + b, k + c] * (f if a else 1 - f) * (g if b else 1 - g) * (h if c else 1 - h)
    return s


@njit(cache=True)
def _see(grid, x, y, z, dx, dy, dz, far, size):
    seen, went = 1.0, 0.0
    while went < far:
        d = _read(grid, x + dx * went, y + dy * went, z + dz * went) - 0.28
        seen = min(seen, 0.5 + 0.5 * d / (size * (went + 1.5)))
        if seen <= 0:
            return 0.0
        went += min(max(d * 0.9, 0.3), 5.0)
    return seen * seen * (3 - 2 * seen)


@njit(parallel=True, cache=True)
def _shine(grid, p, n, ways, sun, lamp, two_sided):
    out = np.zeros((len(p), 3))
    for q in prange(len(p)):
        nx, ny, nz = n[q]
        x, y, z = p[q, 0] + nx * 1.05, p[q, 1] + ny * 1.05, p[q, 2] + nz * 1.05
        total, got = 0.0, 0.0
        for w in range(len(ways)):
            dx, dy, dz = ways[w]
            c = dx * nx + dy * ny + dz * nz
            if c <= 0.02:
                continue
            total += c
            got += c * _see(grid, x, y, z, dx, dy, dz, 45.0, 0.22)
        out[q, 0] = got / max(total, 1e-6)
        side = 1.0 if not two_sided or sun[0] * nx + sun[1] * ny + sun[2] * nz >= 0 else -1.0
        a, b, c = p[q, 0] + nx * side, p[q, 1] + ny * side, p[q, 2] + nz * side
        out[q, 1] = _see(grid, a, b, c, sun[0], sun[1], sun[2], 160.0, 0.05)
        wx, wy, wz = lamp[0] - x, lamp[1] - y, lamp[2] - z
        far = np.sqrt(wx * wx + wy * wy + wz * wz)
        out[q, 2] = _see(grid, x, y, z, wx / far, wy / far, wz / far, far - 12.0, 0.12)
    return out


def ways_around(count=96):
    i = np.arange(count) + 0.5
    a, y = np.pi * (1 + 5 ** 0.5) * i, 1 - 2 * i / count
    r = np.sqrt(1 - y * y)
    return np.column_stack([r * np.cos(a), y, r * np.sin(a)])


def grid_of(points):
    """How far each place is from the nearest of these points."""
    count = np.ceil((HIGH - LOW) / CELL).astype(int) + 1
    full = np.ones(count, bool)
    i = np.round((points - LOW) / CELL).astype(int)
    i = i[((i >= 0) & (i < count)).all(1)]
    full[i[:, 0], i[:, 1], i[:, 2]] = False
    return (ndimage.distance_transform_edt(full) * CELL).astype(np.float32)


def everything():
    """The points of all large things that give shade."""
    s, t = np.meshgrid(np.arange(A.S[0], A.S[1], 0.4), np.arange(A.T[0], A.T[1], 0.4))
    parts = [A.page(s, t).reshape(-1, 3)] + [A.under(k, s, t).reshape(-1, 3) for k in range(3)]
    u, v = np.meshgrid(np.linspace(0, 1, 210), np.linspace(0, 1, 270))
    return np.vstack(parts + [A.leaf(i, u, v).reshape(-1, 3) for i in range(len(A.LEAVES))])


def lit(grid, p, n, two_sided=False):
    c = np.ones((len(p), 4))
    c[:, :3] = _shine(grid, p.astype(float), n.astype(float), ways_around(), A.SUN, np.array(A.EAGLE), two_sided)
    return c


# Meshes.

def write_uv(name, parts, folder="finale_rock"):
    """rock.write, but each part also has a place on a picture: (name, points, normals, colors, uv, triangles)."""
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

    for id_, v, n, c, uv, f in parts:
        v = np.asarray(v).astype("<f4")
        attributes = {"POSITION": add(v, "VEC3", 5126, 34962)}
        accessors[-1].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        if n is not None:
            attributes["NORMAL"] = add(np.asarray(n).astype("<f4"), "VEC3", 5126, 34962)
        if uv is not None:
            attributes["TEXCOORD_0"] = add(np.asarray(uv).astype("<f4"), "VEC2", 5126, 34962)
        if c is not None:
            attributes["COLOR_0"] = add(np.round(np.clip(c, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, 34962, True)
        index = add(np.asarray(f).astype("<u4").reshape(-1), "SCALAR", 5125, 34963)
        nodes.append({"mesh": len(meshes), "name": id_})
        meshes.append({"name": id_, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
                       "materials": [{"name": "page"}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path = ROOT / "art/models" / folder / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"{name}: {sum(len(p[5]) for p in parts)} triangles in {len(parts)} parts, {path.stat().st_size // 1024} KB")


def net(rows, columns):
    """Triangles of a grid of points [rows, columns], seen from the side of `out` in p92_shape.frame."""
    i = np.arange(rows * columns).reshape(rows, columns)
    a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
    return np.vstack([np.column_stack([a, b, c]), np.column_stack([b, d, c])])


def split(name, v, n, c, uv, f, chunk):
    parts, where = [], np.floor(v[f].mean(1)[:, [0, 2]] / chunk).astype(int)
    for spot in np.unique(where, axis=0):
        mine = f[(where == spot).all(1)]
        used, back = np.unique(mine, return_inverse=True)
        parts.append((f"{name}_{spot[0]}_{spot[1]}".replace("-", "m"), v[used], n[used], c[used], uv[used], back.reshape(-1, 3)))
    return parts


def sheet(place, s, t, grid, uv_of, two_sided=True, colors=None):
    """A grid of a surface with its light."""
    ss, tt = np.meshgrid(s, t)
    p = place(ss, tt)
    e = 0.02 * (s[1] - s[0])
    n = np.cross(place(ss, tt + e) - place(ss, tt - e), place(ss + e, tt) - place(ss - e, tt))
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    p, n = p.reshape(-1, 3), n.reshape(-1, 3)
    c = lit(grid, p, n, two_sided)
    c = ndimage.gaussian_filter(c.reshape(len(t), len(s), 4), (1.3, 1.3, 0)).reshape(-1, 4) # The grid of light is coarse.
    return p, n, c, np.column_stack(uv_of(ss.ravel(), tt.ravel())), net(len(t), len(s))


def on_map(s, t):
    return (s - D.LEFT) / (D.RIGHT - D.LEFT), (t - D.TOP) / (D.FOOT_ - D.TOP)


def relief(height, target, base=-0.03):
    """The raised parts of a picture of heights as a mesh of (s, height, t), its edges smoothed between the dots."""
    import fast_simplification
    mask = height > 0.004
    soft = ndimage.gaussian_filter(mask.astype(np.float32), 0.9)
    smooth = ndimage.gaussian_filter(height, 0.7)
    cells = mask[:-1, :-1] | mask[1:, :-1] | mask[:-1, 1:] | mask[1:, 1:]
    used = np.zeros_like(mask)
    for a in (0, 1):
        for b in (0, 1):
            used[a:mask.shape[0] - 1 + a, b:mask.shape[1] - 1 + b] |= cells
    number = np.full(mask.shape, -1)
    number[used] = np.arange(used.sum())
    y, x = np.nonzero(used)
    gy, gx = np.gradient(soft)
    g = np.maximum(gx[y, x] ** 2 + gy[y, x] ** 2, 1e-3)
    out = ~mask[y, x]
    move = np.where(out, np.clip((0.42 - soft[y, x]), -1, 1) / g, 0)
    dx, dy = np.clip(move * gx[y, x], -0.9, 0.9), np.clip(move * gy[y, x], -0.9, 0.9)
    v = np.column_stack([D.LEFT + (x + dx + 0.5) / D.RES, np.where(out, base, smooth[y, x]), D.TOP + (y + dy + 0.5) / D.RES]).astype(np.float32)
    i, j = np.nonzero(cells)
    a, b, c, d = number[i, j], number[i, j + 1], number[i + 1, j], number[i + 1, j + 1]
    f = np.vstack([np.column_stack([a, b, c]), np.column_stack([b, d, c])]).astype(np.int32)
    v[:, 1] *= 3 # Heights count for more than widths when it is made simpler.
    if len(f) > target:
        v, f = fast_simplification.simplify(v, f, target_reduction=1 - target / len(f), agg=3)
    v[:, 1] /= 3
    gy, gx = np.gradient(ndimage.gaussian_filter(np.where(mask, height, base), 0.8) * D.RES)
    where = [(v[:, 2] - D.TOP) * D.RES - 0.5, (v[:, 0] - D.LEFT) * D.RES - 0.5]
    n = np.column_stack([-ndimage.map_coordinates(gx, where, order=1), np.ones(len(v)), -ndimage.map_coordinates(gy, where, order=1)])
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    return v, n, f


def lay(v, n):
    """Lays such a mesh on the page."""
    at, right, down, out = A.frame(v[:, 0], v[:, 2])
    return at + out * v[:, 1:2], right * n[:, :1] + out * n[:, 1:2] + down * n[:, 2:3]


def shade(height):
    """What the raised parts do to the page round them: how open it is and how much of the sun is left."""
    open_ = 1 - np.clip(ndimage.gaussian_filter(height, 5) * 5.5 + ndimage.gaussian_filter(height, 14) * 3.0, 0, 0.75)
    flat = np.hypot(A.SUN[0], A.SUN[2])
    way, up = np.array([A.SUN[2], A.SUN[0]]) / flat, A.SUN[1] / flat
    sun = np.ones_like(height)
    for k in np.arange(1, 0.36 / up * D.RES, 1.0):
        moved = ndimage.shift(height, -way * k, order=1, mode="constant")
        sun = np.minimum(sun, np.clip(1 - (moved - height - k / D.RES * up) / 0.03, 0, 1))
    return open_, ndimage.gaussian_filter(sun, 0.6)


def make_page(grid):
    drawn = D.draw()
    whole = np.maximum(drawn["gold"], drawn["silver"])
    open_, sun = shade(whole)
    # Scribes drew round every gilded letter in ink.
    wide = ndimage.gaussian_filter((ndimage.distance_transform_edt(whole <= 0.004) < 0.13 * D.RES).astype(np.float32), 0.8)
    drawn["ink"] = np.maximum(drawn["ink"], wide * 0.95)
    rgba = np.stack([drawn["ink"], drawn["lapis"], open_, sun], -1)
    MAPS.mkdir(parents=True, exist_ok=True)
    D.save(rgba, (2048, 2048), MAPS / "page.png")
    if "map" in sys.argv:
        return
    s, t = np.arange(A.S[0], A.S[1] + 0.3, 0.6), np.arange(A.T[0], A.T[1] + 0.3, 0.6)
    p, n, c, uv, f = sheet(A.page, s, t, grid, on_map, False)
    parts = split("page", p, n, c, uv, f, 26.0)
    s, t = np.arange(A.S[0], A.S[1], 1.2), np.arange(A.T[0], A.T[1], 1.2)
    solid = A.page(*np.meshgrid(s, t)).reshape(-1, 3)
    write_uv("p92_page", parts + [("solid", solid, None, None, None, net(len(t), len(s))[:, ::-1])])
    for name, target in (("gold", 230000), ("silver", 70000)):
        v, n, f = relief(drawn[name], target)
        at, facing = lay(v, n)
        flat_at, _, _, out = A.frame(v[:, 0], v[:, 2])
        c = lit(grid, flat_at, out)
        # A raised edge also sees less of what is around it, low down.
        c[:, 0] *= 0.62 + 0.38 * np.clip(v[:, 1] / 0.08, 0, 1)
        uv = np.column_stack(on_map(v[:, 0], v[:, 2]))
        write_uv(f"p92_{name}", split(name, at, facing, c, uv, f, 26.0))


def make_leaves(grid):
    parts = []
    for i in range(len(A.LEAVES)):
        s, t = np.linspace(0, 1, 64), np.linspace(0, 1, 84)
        parts.append((f"leaf_{i}", *sheet(lambda a, b: A.leaf(i, a, b), s, t, grid, lambda a, b: (a, b))))
    s, t = np.arange(A.S[0], A.S[1], 1.5), np.arange(A.T[0], A.T[1], 1.5)
    for k in range(3):
        p, n, c, uv, f = sheet(lambda a, b: A.under(k, a, b), s, t, grid, lambda a, b: ((a - A.S[0]) / 60, (b - A.T[0]) / 97))
        uv_s, uv_t = np.meshgrid(s, t)
        far = np.maximum(np.maximum(uv_s - 30, 0), np.maximum(np.maximum(-24 - uv_t, uv_t - 30), 0)).ravel() # Its middle is never seen.
        parts.append((f"under_{k}", *_only(p, n, c, uv, f[(far[f] > 0).any(1)])))
    write_uv("p92_leaves", parts)


def _only(p, n, c, uv, f):
    used, back = np.unique(f, return_inverse=True)
    return p[used], n[used], c[used], uv[used], back.reshape(-1, 3)


if __name__ == "__main__":
    asked = sys.argv[1:] or ["page", "leaves"]
    grid = grid_of(everything())
    print("grid", grid.shape)
    if "page" in asked or "map" in asked:
        make_page(grid)
    if "leaves" in asked:
        make_leaves(grid)
