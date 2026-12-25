#!/usr/bin/env python3
"""89, Venus: a rose from within, the instrument in the middle of it, and what stands around.

  tools/finale/land/d89.py [petals] [floor] [shell] [lyre] [things] [doves]

Everything here is spun, swept or bent out of a sheet instead of carved, because petals and wings want
exact edges. Each model has points, normals, UVs and a color: red is how open a point is, green how much
gold (1) or copper (0), blue where it is engraved, alpha verdigris. Petals say what theirs mean below.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import ROOT, join

DEG = np.pi / 180


def bowl(r):
    """The height of the floor, by the distance from the middle. Also in d89_strings.gd."""
    return 0.0045 * np.maximum(np.asarray(r, float) - 3.0, 0) ** 2


def write(name, parts):
    """parts: [(node, points, normals, uv, uv2, color, faces)]. All but points and faces may be None."""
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

    count = 0
    for id_, v, n, uv, uv2, c, f in parts:
        v = np.asarray(v).astype("<f4")
        attributes = {"POSITION": add(v, "VEC3", 5126, 34962)}
        accessors[-1].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        for key, data, kind in (("NORMAL", n, "VEC3"), ("TEXCOORD_0", uv, "VEC2"), ("TEXCOORD_1", uv2, "VEC2")):
            if data is not None:
                attributes[key] = add(np.asarray(data).astype("<f4"), kind, 5126, 34962)
        if c is not None:
            attributes["COLOR_0"] = add(np.round(np.clip(c, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, 34962, True)
        index = add(np.asarray(f).astype("<u4").reshape(-1), "SCALAR", 5125, 34963)
        nodes.append({"mesh": len(meshes), "name": id_})
        meshes.append({"name": id_, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
        count += len(f)
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
                       "materials": [{"name": "rock"}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path = ROOT / "art/models/finale_rock" / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"{name}: {count} triangles, {path.stat().st_size // 1024} KB")


def sheet(p, out=None):
    """Faces and smooth normals of a grid of points [rows, columns, 3]. Points at one place share a normal."""
    m, n = p.shape[:2]
    ids = np.arange(m * n).reshape(m, n)
    a, b, c, d = ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]
    f = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
    v = p.reshape(-1, 3)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f, face = f[np.linalg.norm(face, axis=1) > 1e-10], face[np.linalg.norm(face, axis=1) > 1e-10]
    _, same = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    same = same.reshape(-1)
    normal = np.zeros((same.max() + 1, 3))
    for i in range(3):
        np.add.at(normal, same[f[:, i]], face)
    normal = normal[same]
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-12)
    if out is not None and (normal * out(v)).sum() < 0:
        f, normal = f[:, ::-1], -normal
    return v, normal, f


def merged(*parts):
    """Several (v, n, uv, c, f) as one."""
    v, n, uv, c, f, start = [], [], [], [], [], 0
    for part in parts:
        v.append(part[0]); n.append(part[1]); uv.append(part[2]); c.append(part[3]); f.append(part[4] + start)
        start += len(part[0])
    return tuple(np.concatenate(x) for x in (v, n, uv, c, f))


def moved(part, at=(0, 0, 0), yaw=0.0, pitch=0.0, size=1.0, flip=False):
    v, n, uv, c, f = part
    a, b = yaw * DEG, pitch * DEG
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]) @ np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    v, n = v * size, n
    if flip:
        v, n, f = v * [-1, 1, 1], n * [-1, 1, 1], f[:, ::-1]
    return v @ turn.T + np.array(at, float), n @ turn.T, uv, c, f


def curve(points, count):
    """A smooth line through points, evenly spaced."""
    p = np.array(points, float)
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    made = []
    for i in range(len(p) - 1):
        t = np.linspace(0, 1, 24, endpoint=False)[:, None]
        a, b, c, d = q[i], q[i + 1], q[i + 2], q[i + 3]
        made.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.concatenate(made + [p[-1:]])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    want = np.linspace(0, far[-1], count)
    return np.column_stack([np.interp(want, far, line[:, i]) for i in range(3)])


def frames(path, up=(0, 0, 1)):
    t = np.gradient(path, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    side, made = np.array(up, float), []
    for way in t:
        side = side - way * (side @ way)
        side /= np.linalg.norm(side)
        made.append(side)
    side = np.array(made)
    return t, side, np.cross(t, side)


def swept(path, wide, high=None, around=14, up=(0, 0, 1), shape=None, color=(1, 1, 0, 0), closed=False, ends=True):
    """A bar along a path. `wide` lies along `up`. `shape(s, a)` scales its outline."""
    path = np.array(path, float)
    m = len(path)
    wide = np.broadcast_to(np.array(wide, float), m)
    high = wide if high is None else np.broadcast_to(np.array(high, float), m)
    if closed:
        path = np.concatenate([path, path[:1]])
        wide, high = np.append(wide, wide[0]), np.append(high, high[0])
        around_path = np.concatenate([path[-2:-1], path, path[1:2]])
        t, side, other = (x[1:-1] for x in frames(around_path, up))
    else:
        t, side, other = frames(path, up)
    a = np.linspace(0, 2 * np.pi, around + 1)
    s = np.linspace(0, 1, len(path))
    scale = shape(s[:, None], a[None]) if shape else np.ones((len(path), around + 1))
    p = path[:, None] + side[:, None] * (np.cos(a) * scale * wide[:, None])[..., None] + other[:, None] * (np.sin(a) * scale * high[:, None])[..., None]
    if ends and not closed:
        p = np.concatenate([np.repeat(path[:1, None], around + 1, 1), p, np.repeat(path[-1:, None], around + 1, 1)])
        s = np.concatenate([[0], s, [1]])
    middle = np.repeat(np.concatenate([path[:1], path, path[-1:]]) if ends and not closed else path, around + 1, 0)
    v, n, f = sheet(p, lambda q: q - middle)
    length = np.linalg.norm(np.diff(path, axis=0), axis=1).sum()
    uv = np.stack(np.broadcast_arrays(a[None] / (2 * np.pi), s[:, None] * length), -1).reshape(-1, 2)
    return v, n, uv, np.tile(np.array(color, float), (len(v), 1)), f


def spun(outline, sides=64, color=(1, 1, 0, 0), ribs=None, arc=(0.0, 360.0)):
    """An outline [(r, y)] turned round. `ribs(a, k)` scales r, with k from 0 to 1 along the outline."""
    outline = np.array(outline, float)
    a = np.linspace(arc[0], arc[1], sides + 1) * DEG
    r, y = np.repeat(outline[:, :1], sides + 1, 1), np.repeat(outline[:, 1:], sides + 1, 1)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(outline, axis=0), axis=1))])
    if ribs:
        r = r * ribs(a[None], (far / far[-1])[:, None])
    p = np.stack([r * np.sin(a), y, -r * np.cos(a)], -1)
    v, n, f = sheet(p)
    mid = np.array([0, outline[:, 1].mean(), 0])
    if ((v - mid) * n)[:, [0, 2]].sum() + 1e-6 < 0:
        f, n = f[:, ::-1], -n
    uv = np.stack(np.broadcast_arrays((a / (2 * np.pi))[None], far[:, None]), -1).reshape(-1, 2)
    return v, n, uv, np.tile(np.array(color, float), (len(v), 1)), f


def bent_by(k, *stops):
    return np.interp(k, [s[0] for s in stops], [s[1] for s in stops])


# --- Petals -----------------------------------------------------------------------------------------

def petal(wide, tall, out, low, flare, front, roll=0.17, along=84, rows=20, point=0.07, twist=0.7, wave=0.35, flute=0.10, cup=1.2, about=None):
    """One petal of a ring of radius `out` whose foot is at height `low`. It stands north of the middle.

    `wide` is half of its width. `flare` [(height share, meters outward)] is its side view. `front` is how high
    the petals before it hide it. UV: across (-1 to 1) and up (0 to 1). UV2: how far from the edge, and how far along
    it, in meters. Color: red how open, green the shade of the petals in front, blue 1 on the rolled lip."""
    t = np.linspace(0, 1, 1200)
    y = np.concatenate([np.linspace(0, 0.6, 500, endpoint=False), 0.6 + 0.4 * np.sin(np.linspace(0, np.pi / 2, 700))])
    x = np.where(y < 0.6, 0.56 + 0.44 * np.sin(np.clip(y / 0.6, 0, 1) * np.pi / 2), np.maximum(1 - (np.clip(y - 0.6, 0, 0.4) / 0.4) ** 2.15, 0) ** (1 / 2.0))
    y = y * (1 + point * np.exp(-(x / 0.16) ** 1.5))
    side = np.column_stack([x * wide, y * tall])
    outline = np.concatenate([side * [-1, 1], side[-2::-1]])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(outline, axis=0), axis=1))])
    want = np.linspace(0, far[-1], along + 1)
    edge = np.column_stack([np.interp(want, far, outline[:, i]) for i in range(2)])
    spine = np.column_stack([np.zeros(along + 1), np.minimum(edge[:, 1], 0.55 * tall)])
    k = 1 - (1 - np.linspace(0, 1, rows)) ** 1.6
    flat = spine[None] + (edge - spine)[None] * k[:, None, None]
    reach = np.linalg.norm(edge - spine, axis=1)
    inward = np.minimum(np.minimum(1.0, reach[None] / 1.0) * 0 + reach[None] * (1 - k[:, None]), 50)
    # Near the top corner of the outline the way to the spine is not the shortest one.
    from scipy.spatial import cKDTree
    inward = cKDTree(outline).query(flat.reshape(-1, 2))[0].reshape(inward.shape)

    def bend(q, d):
        u, h = q[..., 0] / wide, q[..., 1] / tall
        lip = np.exp(-np.maximum(d, 0) / (0.05 * wide + 0.35)) * np.clip(h * 1.6, 0, 1)
        r = out + bent_by(h, *flare) + twist * u - cup * u * u * np.sin(np.clip(h * 1.15, 0, 1) * np.pi) + 0.085 * wide * lip + wave * lip * np.sin(q[..., 0] * 5.2 / wide + q[..., 1] * 7.0 / tall + out)
        r = r + flute * (np.cos(u * 15) - 3.0 * np.exp(-(u * 14) ** 2)) * np.clip(h * 2.5, 0, 1) * (1 - h * 0.6)
        a = q[..., 0] / (out if about is None else about)
        return np.stack([r * np.sin(a), low + q[..., 1], -r * np.cos(a) + (0 if about is None else out)], -1)

    p = bend(flat, inward)
    last, before = p[-1], p[-3]
    outward = last - before
    outward /= np.maximum(np.linalg.norm(outward, axis=1, keepdims=True), 1e-9)
    along_ = np.gradient(last, axis=0)
    along_ /= np.linalg.norm(along_, axis=1, keepdims=True)
    normal = np.cross(along_, outward)
    toward = last * [-1, 0, -1] if about is None else np.tile([0, 0, 1.0], (len(last), 1))
    normal *= np.sign((normal * toward).sum(1, keepdims=True))
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    thick = roll * (0.55 + 0.45 * np.clip(edge[:, 1:] / tall * 2, 0, 1))
    curls = np.radians([28, 58, 90, 125, 165, 210])
    lips = [last - normal * thick + thick * (np.cos(c) * normal + np.sin(c) * outward) for c in curls]
    p = np.concatenate([p, lips])
    v, n, f = sheet(p, (lambda q: q * [-1, 0, -1]) if about is None else (lambda q: np.tile([0, 0, 1.0], (len(q), 1))))
    d = np.concatenate([inward, [-thick[:, 0] * c for c in curls]])
    flat = np.concatenate([flat, np.repeat(edge[None], len(curls), 0)])
    uv = np.stack([flat[..., 0] / wide, flat[..., 1] / tall], -1).reshape(-1, 2)
    uv2 = np.stack([d, np.broadcast_to(want, d.shape)], -1).reshape(-1, 2)
    height = p[..., 1].reshape(-1)
    shade = np.clip((height - front) / (tall * 0.22), 0, 1)
    c = np.ones((len(v), 4))
    c[:, 0] = 0.32 + 0.68 * shade ** 0.7
    c[:, 1] = 1 - shade
    c[:, 2] = (d < 0).reshape(-1)
    c[:, 3] = np.clip(uv[:, 1], 0, 1)
    return v, n, uv, uv2, c, f


def petals():
    foot = float(bowl(27))
    parts = [("tier_1", *petal(7.7, 8.4, 27.4, foot - 0.7, [(0, 0), (0.45, 0.9), (0.8, 1.4), (1, 2.3)], foot - 0.6, 0.2, twist=0.45)),
             ("tier_2", *petal(8.8, 15.0, 30.0, foot - 1, [(0, 0), (0.45, 1.5), (0.8, 1.7), (1, 2.6)], foot + 5.4, 0.25, twist=0.5, cup=1.5)),
             ("tier_3", *petal(9.9, 22.0, 32.6, foot - 1.5, [(0, 0), (0.5, 2.3), (0.8, 2.3), (1, 3.2)], foot + 11.0, 0.31, twist=0.55, wave=0.45, cup=1.8)),
             ("tier_4", *petal(11.2, 30.0, 35.6, foot - 2, [(0, 0), (0.45, 2.8), (0.8, 2.0), (1, 2.8)], foot + 17.0, 0.4, twist=0.6, wave=0.6, cup=2.2))]
    door = petal(4.3, 8.6, 25.0, -0.9, [(0, 0), (0.5, 0.35), (1, 1.6)], -0.6, 0.15, twist=0.3, wave=0.15, flute=0.05, cup=0.6, about=25.0)
    parts.append(("door", *door))
    write("d89_petals", parts)


# --- The floor ---------------------------------------------------------------------------------------

DAIS = [(3.45, 0.32), (4.35, 0.16)] # Radius and height of its two steps. The instrument stands on the upper.


def floor():
    step = [(0.0, 0.32), (1.2, 0.32), (2.4, 0.32), (3.38, 0.32), (3.44, 0.31), (3.47, 0.28), (3.47, 0.16), (3.6, 0.16), (4.28, 0.16), (4.34, 0.15), (4.37, 0.12), (4.37, 0.0)]
    outline = step + [(r, float(bowl(r)) if r > 4.4 else 0.0) for r in np.concatenate([[4.6], np.linspace(5, 40, 60)])]
    v, n, uv, c, f = spun(outline, 180)
    r = np.hypot(v[:, 0], v[:, 2])
    n = np.where((n[:, 1:2] < -0.01), -n, n)
    out = v * [1, 0, 1] / np.maximum(r, 1e-6)[:, None]
    n = np.where(((np.abs(n[:, 1]) < 0.3) & ((n * out).sum(1) < 0))[:, None], -n, n)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f = np.where((face * n[f].sum(1)).sum(1)[:, None] < 0, f[:, ::-1], f)
    c[:, 0] = np.clip(np.minimum(0.55 + (r - 4.37) / 1.2 * 0.45 + (r < 4.36), 1) - np.clip((r - 24.5) / 6, 0, 0.6), 0.2, 1)
    ramp = [(0.01, 0.32), (3.45, 0.32), (4.9, 0.016)] + [(x, float(bowl(x))) for x in np.linspace(6, 40, 14)]
    sv, _, _, _, sf = spun(ramp, 60)
    up = np.cross(sv[sf[:, 1]] - sv[sf[:, 0]], sv[sf[:, 2]] - sv[sf[:, 0]])[:, 1]
    sf = np.where(up[:, None] < 0, sf[:, ::-1], sf)
    write("d89_floor", [("part_0_0", v, n, uv, None, c, f), ("solid", sv, None, None, None, None, sf)])


# --- The shell a gate stands in ------------------------------------------------------------------------

def shell():
    """A scallop that opens out of the rings of a gate. The gate is at its middle, facing +Z."""
    ribs, m, n = 13, 34, 13 * 14
    a = np.linspace(-128, 128, n + 1) * DEG
    k = np.linspace(0, 1, m)[:, None]
    wave = np.abs(np.cos((a / (256 * DEG) + 0.5) * ribs * np.pi)) # 0 in each furrow, 1 on each rib.
    wave = wave ** 0.7
    inner = 1.62
    outer = 5.3 + 0.38 * wave - 2.3 * (np.abs(a) / (128 * DEG)) ** 3
    r = inner + (outer - inner) * k
    z = -0.35 - 1.15 * np.sin(np.pi * k ** 0.8) + 1.5 * k ** 2.2 + 0.26 * k ** 0.8 * wave
    p = np.stack([r * np.sin(a), 1.55 + r * np.cos(a), np.broadcast_to(z, r.shape)], -1)
    # A rolled lip.
    lip, inward = p[-1], p[-1] - p[-3]
    inward /= np.linalg.norm(inward, axis=1, keepdims=True)
    for c in np.radians([40, 80, 130, 180, 230]):
        p = np.concatenate([p, (lip + inward * 0.1 * np.sin(c) + [0, 0, -0.1] + np.array([0, 0, 0.1]) * np.cos(c))[None]])
    v, nn, f = sheet(p, lambda q: np.tile([0, 0, 1.0], (len(q), 1)))
    rows = len(p)
    kk = np.concatenate([k[:, 0], np.full(5, 1.03)])
    uv = np.stack([np.broadcast_to((a / (256 * DEG) + 0.5) * ribs, (rows, n + 1)), np.broadcast_to(kk[:, None], (rows, n + 1))], -1).reshape(-1, 2)
    c = np.ones((len(v), 4))
    c[:, 0] = np.clip((0.35 + 0.65 * np.broadcast_to(wave, (rows, n + 1))) * np.clip(0.4 + kk[:, None], 0, 1), 0, 1).reshape(-1)
    c[:, 1] = np.broadcast_to((kk > 0.985)[:, None], (rows, n + 1)).reshape(-1)
    write("d89_shell", [("shell", v, nn, uv, None, c, f)])


# --- The instrument ------------------------------------------------------------------------------------

GOLD, COPPER = (1, 1, 0, 0), (1, 0, 0, 0)


def feather(start, angle, length, wide, back, lift=0.25, rows=26, across=9):
    """A long blade that leaves the frame at `angle` over the horizon, in the plane x-y, and curls up at its end."""
    s = np.linspace(0, 1, rows)
    a = (angle + lift * 100 * s ** 1.5) * DEG
    step = np.gradient(s) * length
    x, y = np.cumsum(np.cos(a) * step), np.cumsum(np.sin(a) * step)
    path = np.column_stack([start[0] + x, start[1] + y, start[2] - back * s ** 1.4])
    t = np.gradient(path, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    side = np.column_stack([-t[:, 1], t[:, 0], np.zeros(len(t))])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    out = np.cross(t, side)
    half = wide * np.minimum(np.sin(np.clip(s * 1.25 + 0.12, 0, 1) * np.pi / 2), 1) * np.sqrt(np.clip(1 - np.maximum(s - 0.72, 0) ** 2 / 0.0784, 0, 1))
    u = np.linspace(-1, 1, across)
    front = path[:, None] + side[:, None] * (u * half[:, None])[..., None] + out[:, None] * ((0.035 + 0.02 * wide * 4) * (1 - np.abs(u) ** 1.6) * np.ones((len(s), 1)) * np.clip(half / wide, 0, 1)[:, None])[..., None]
    behind = front - 2 * out[:, None] * ((0.035 + 0.02 * wide * 4) * (1 - np.abs(u) ** 1.6) * np.clip(half / wide, 0, 1)[:, None])[..., None]
    made = []
    for p, way in ((front, 1), (behind, -1)):
        o = np.repeat(out, len(u), 0) * way
        v, n, f = sheet(p, lambda q: o)
        uv = np.stack(np.broadcast_arrays(u[None], s[:, None] * length), -1).reshape(-1, 2)
        c = np.tile(np.array([1, 0.75, 1, 0.0]), (len(v), 1)) # Blue: barbs are engraved on it.
        c[:, 0] = np.clip(0.45 + 1.1 * uv[:, 1] / length, 0, 1)
        made.append((v, n, uv, c, f))
    return merged(*made)


def pillar_line():
    return curve([(1.62, 0.0, 1.14), (1.68, 0.7, 1.16), (2.2, 1.7, 0.95), (2.95, 3.0, 0.55), (3.2, 4.3, 0.22), (2.98, 5.4, 0.04), (2.86, 6.1, 0), (3.02, 6.8, 0), (3.45, 7.12, 0), (3.82, 6.9, 0), (3.83, 6.5, 0), (3.52, 6.33, 0), (3.3, 6.52, 0), (3.38, 6.74, 0), (3.54, 6.72, 0)], 110)


def ring_of(radius, band, thick, around=96, color=GOLD):
    """A flat band bent into a circle about the z axis."""
    a = np.linspace(0, 2 * np.pi, around, endpoint=False)
    path = np.column_stack([np.cos(a) * radius, np.sin(a) * radius, np.zeros(around)])
    return swept(path, band, thick, 12, (0, 0, 1), lambda s, a: 1 / np.maximum(np.abs(np.cos(a)) ** 6 + np.abs(np.sin(a)) ** 6, 1e-6) ** (1 / 6), color, closed=True)


def ball(at, r, color=GOLD, sides=16):
    a = np.linspace(-90, 90, sides // 2 + 1) * DEG
    v, n, uv, c, f = spun(np.column_stack([np.cos(a) * r, np.sin(a) * r]), sides, color)
    return v + np.array(at, float), n, uv, c, f


def lyre():
    # The sounding ring round the player, open to the south.
    section = np.array([(-0.3, 0.0), (-0.3, 0.07), (-0.24, 0.1), (-0.17, 0.2), (-0.17, 0.3), (-0.27, 0.45), (-0.3, 0.58), (-0.26, 0.7), (-0.18, 0.76), (-0.2, 0.8), (-0.14, 0.84), (0, 0.86),
                        (0.14, 0.84), (0.2, 0.8), (0.18, 0.76), (0.26, 0.7), (0.3, 0.58), (0.27, 0.45), (0.17, 0.3), (0.17, 0.2), (0.24, 0.1), (0.3, 0.07), (0.3, 0.0)])
    a = np.linspace(-125, 125, 251) * DEG
    ribs = 1 + 0.16 * (np.abs(np.sin(a * 24)) ** 0.6 - 0.5) * np.interp(section[:, 1], [0.3, 0.42, 0.6, 0.72], [0, 1, 1, 0])[:, None]
    r = 1.95 + section[:, :1] * ribs
    p = np.stack([r * np.sin(a), np.repeat(section[:, 1:], len(a), 1), -r * np.cos(a)], -1)
    middle = np.stack([1.95 * np.sin(a), np.full(len(a), 0.45), -1.95 * np.cos(a)], -1)
    v, n, f = sheet(p, lambda q: q - np.tile(middle, (len(section), 1)))
    uv = np.stack(np.broadcast_arrays((a / DEG / 17.5)[None], section[:, 1:]), -1).reshape(-1, 2)
    c = np.ones((len(v), 4))
    y = uv[:, 1]
    c[:, 1] = np.interp(y, [0, 0.09, 0.11, 0.73, 0.75], [1, 1, 0, 0, 1])
    c[:, 0] = np.interp(y, [0, 0.12, 0.25, 0.5, 0.8], [0.35, 0.5, 0.45, 0.9, 1]) * (0.75 + 0.25 * np.repeat(np.abs(np.sin(a * 24))[None], len(section), 0).reshape(-1))
    c[:, 3] = np.interp(y, [0, 0.1, 0.25, 0.4, 0.6], [0.4, 0.5, 0.9, 0.35, 0])
    parts = [(v, n, uv, c, f)]
    line = pillar_line()
    s = np.linspace(0, 1, len(line))
    thick = np.interp(s, [0, 0.03, 0.08, 0.3, 0.6, 0.8, 0.93, 1], [0.3, 0.26, 0.17, 0.16, 0.115, 0.09, 0.06, 0.05])
    flutes = lambda s, a: 1 + 0.1 * np.cos(a * 8 + s * 30)
    pillar = swept(line, thick, thick, 40, (0, 0, 1), flutes, (1, 0.35, 0, 0.12))
    pillar[3][:, 0] = np.clip(0.7 + 0.3 * np.cos(pillar[2][:, 0] * 2 * np.pi * 8 + pillar[2][:, 1] / pillar[2][:, 1].max() * 30), 0, 1)
    wing = [pillar, ball(line[-1], 0.13), ball(line[0] + [0, 0.0, 0], 0.34)]
    for i in (13, 26, 44): # Collars.
        wing.append(swept(line[i - 1:i + 2], thick[i] * 1.32, thick[i] * 1.32, 24))
    count = 11
    for i in range(count): # Long feathers, the highest the longest.
        k = i / (count - 1)
        at = line[int(12 + 50 * k)]
        wing.append(feather(at, -28 + 82 * k, 1.15 + 2.75 * k ** 0.9, 0.17 + 0.08 * k, 0.9, 0.34 - 0.1 * k))
    for i in range(count - 1): # Shorter ones over their roots.
        k = (i + 0.5) / (count - 1)
        at = line[int(12 + 50 * k)] + [0, 0, 0.07]
        wing.append(feather(at, -24 + 82 * k, 0.65 + 1.35 * k ** 0.9, 0.15 + 0.06 * k, 0.45, 0.34 - 0.1 * k))
    for i in range(count):
        k = i / (count - 1)
        wing.append(ball(line[int(12 + 50 * k)] + [0.02, 0, 0.13], 0.045, GOLD, 10))
    wing = merged(*wing)
    parts += [wing, moved(wing, flip=True)]
    # The ring that the strings run up to, higher in the north.
    a = np.linspace(0, 360, 145)[:-1] * DEG
    path = np.column_stack([np.sin(a) * 2.9, 5.6 + 0.9 * np.cos(a), -np.cos(a) * 2.9])
    parts.append(swept(path, 0.085, 0.085, 18, (0, 1, 0), lambda s, a: 1 + 0.12 * np.cos(a * 3 + s * 2 * np.pi * 60), GOLD, closed=True))
    for i in range(13):
        b = (-105 + 17.5 * i) * DEG
        parts.append(ball((np.sin(b) * 2.9, 5.6 + 0.9 * np.cos(b) - 0.09, -np.cos(b) * 2.9), 0.075, COPPER, 12))
        parts.append(ball((np.sin(b) * 1.95, 0.87, -np.cos(b) * 1.95), 0.05, GOLD, 12))
    whole = merged(*parts)
    made = [("lyre", whole[0], whole[1], whole[2], None, whole[3], whole[4])]
    for name, radius in (("ring_a", 1.55), ("ring_b", 1.3), ("ring_c", 1.07)):
        rim = [ring_of(radius, 0.1, 0.02), ring_of(radius, 0.022, 0.034), ring_of(radius + 0.0, 0.11, 0.012, color=COPPER)]
        for i in range(12):
            b = i * 30 * DEG
            rim.append(ball((np.cos(b) * (radius + 0.03), np.sin(b) * (radius + 0.03), 0), 0.035, GOLD, 8))
        x = merged(*rim)
        made.append((name, x[0], x[1], x[2], None, x[3], x[4]))
    write("d89_lyre", made)


# --- What stands around ---------------------------------------------------------------------------------

def plinth(tall, wide=0.42):
    """A small column on a round foot, like the stem of a goblet, with leaves under its plate."""
    outline = [(0.001, 0), (wide, 0), (wide, 0.05), (wide * 0.92, 0.08), (wide * 0.8, 0.09), (wide * 0.5, 0.15), (0.12, 0.27), (0.085, 0.36), (0.13, 0.4), (0.15, 0.43), (0.13, 0.46), (0.085, 0.5),
               (0.075, tall * 0.6), (0.085, tall - 0.3), (0.13, tall - 0.27), (0.1, tall - 0.23), (0.17, tall - 0.12), (0.3, tall - 0.05), (0.34, tall - 0.035), (0.34, tall), (0.001, tall)]
    made = spun(outline, 48, (1, 0.6, 0, 0.1), lambda a, k: 1 + 0.07 * np.cos(a * 12) * ((k > 0.08) & (k < 0.9)))
    y = made[0][:, 1]
    made[3][:, 1] = np.where((y > 0.38) & (y < 0.48) | (y > tall - 0.05) | (y < 0.085), 1, 0.15)
    made[3][:, 3] = np.where(made[3][:, 1] > 0.5, 0, 0.35)
    return made


def conch():
    """A sea shell of copper, lying on its side with its mouth to the front."""
    turns, m, n = 7.0, 460, 40
    t = np.linspace(0, turns, m)
    grow = 0.64 ** (turns - t)
    a = t * 2 * np.pi + 1.25
    b = np.linspace(0, 2 * np.pi, n + 1)
    knobs = 1 + 0.18 * np.maximum(np.cos(a * 4.5), 0)[:, None] ** 4 * np.exp(-((b[None] - 0.9) / 0.42) ** 2)
    lines = 1 + 0.018 * np.cos(b[None] * 16)
    flare = 1 + 0.75 * np.clip((t - turns + 0.28) / 0.28, 0, 1)[:, None] ** 2
    r = 0.105 * grow[:, None] * knobs * lines * flare
    far = (0.105 * grow)[:, None] + r * np.cos(b[None])
    high = (-0.50 * grow)[:, None] + r * np.sin(b[None]) * 1.45
    p = np.stack([high + 0.2, far * np.cos(a)[:, None], far * np.sin(a)[:, None]], -1)
    v, nn, f = sheet(p)
    middle = np.stack([(-0.50 * grow) + 0.2, 0.105 * grow * np.cos(a), 0.105 * grow * np.sin(a)], -1)
    if ((v - np.repeat(middle, n + 1, 0)) * nn).sum() < 0:
        nn, f = -nn, f[:, ::-1]
    uv = np.stack(np.broadcast_arrays(b[None] / (2 * np.pi), t[:, None]), -1).reshape(-1, 2)
    c = np.tile(np.array([1, 0.25, 0, 0.1]), (len(v), 1))
    c[:, 0] = np.broadcast_to(np.clip(0.65 + 0.35 * np.cos(b[None] - 0.7), 0.3, 1), (m, n + 1)).reshape(-1)
    c[:, 3] = 0.5 * (c[:, 0] < 0.55)
    return v, nn, uv, c, f


# --- The doves ------------------------------------------------------------------------------------------

# The middle of a dove's body from the rump to the crown, and how thick it is there. It stands on y = 0, facing +Z.
SPINE = curve([(0, 0.099, -0.150), (0, 0.100, -0.115), (0, 0.101, -0.06), (0, 0.105, 0.0), (0, 0.120, 0.045), (0, 0.148, 0.076), (0, 0.180, 0.094), (0, 0.206, 0.108)], 160)
THICK = np.interp(np.linspace(0, 1, 160), [0, 0.12, 0.3, 0.5, 0.66, 0.8, 0.92, 1], [0.010, 0.026, 0.047, 0.058, 0.056, 0.043, 0.030, 0.0275])
THICK = np.convolve(np.pad(THICK, 12, mode="edge"), np.hanning(25) / np.hanning(25).sum(), "valid")


def dove_body(p):
    """How far a point is from the skin of a dove without its feathers."""
    q = p * [1.04, 1, 1]
    d = np.full(len(p), 9.0)
    for c, r in zip(SPINE[::2], THICK[::2]):
        d = np.minimum(d, np.linalg.norm(q - c, axis=1) - r)
    head = np.full(len(p), 9.0)
    for k in np.linspace(0, 1, 12):
        head = np.minimum(head, np.linalg.norm(q - [0, 0.211 - 0.004 * k, 0.112 + 0.030 * k], axis=1) - (0.0295 - 0.0125 * k ** 1.6))
    return join(d, head, k=0.014)


def plume(place, length, wide, color, rows=10, across=5, tip=0.26):
    """A whole feather with a round end. `place(s, u)` puts it down: s from root to tip, u from edge to edge, both as grids.
    Its color: how open, how much of the second color (`color(s, u)`), 1 for a feather, half its width in 2 cm."""
    s = 1 - (1 - np.linspace(0, 1, rows)) ** 1.5
    half = wide * (0.55 + 0.45 * np.sin(np.clip(s / 0.5, 0, 1) * np.pi / 2)) * np.sqrt(np.clip(1 - (np.maximum(s - 1 + tip, 0) / tip) ** 2, 0, 1))
    u = np.linspace(-1, 1, across)
    p = place(s[:, None], u[None] * half[:, None], u[None])
    v, n, f = sheet(p)
    uv = np.stack(np.broadcast_arrays(u[None], s[:, None] * length), -1).reshape(-1, 2)
    c = np.ones((len(v), 4))
    c[:, 1] = np.broadcast_to(color(s[:, None], u[None]), (rows, across)).reshape(-1)
    c[:, 0] = np.broadcast_to(np.clip(0.62 + 0.75 * s[:, None], 0, 1), (rows, across)).reshape(-1)
    c[:, 3] = np.repeat(np.clip(half / 0.02, 0, 1), across)
    return v, n, uv, c, f


def facing(part, way):
    """The same feather with its front turned to `way`."""
    v, n, uv, c, f = part
    return (v, n, uv, c, f) if (n @ np.array(way, float)).sum() > 0 else (v, -n, uv, c, f[:, ::-1])


def plain(s, u):
    return 0 * s


def folded_wing():
    """The right wing laid against the flank: five rows of feathers, each over the roots of the row behind it."""
    grid_z, grid_y = np.linspace(-0.26, 0.1, 73), np.linspace(0.04, 0.18, 43)
    z, y = np.meshgrid(grid_z, grid_y, indexing="ij")
    width = np.zeros(z.shape)
    for x in np.linspace(0.001, 0.07, 70):
        width[dove_body(np.column_stack([np.full(z.size, x), y.ravel(), z.ravel()])).reshape(z.shape) < 0] = x
    along = np.interp(z, [-0.24, -0.18, -0.10, 0.0, 0.05, 0.08], [0.012, 0.024, 0.045, 0.058, 0.054, 0.040])
    hull = np.maximum(width, along * np.sqrt(np.clip(1 - ((y - 0.104) / 0.062) ** 2, 0.10, 1)))
    from scipy.ndimage import gaussian_filter, map_coordinates
    hull = np.maximum(gaussian_filter(hull, 1.6), width)

    def on(z, y):
        return map_coordinates(hull, [(z - grid_z[0]) / (grid_z[1] - grid_z[0]), (y - grid_y[0]) / (grid_y[1] - grid_y[0])], order=1, mode="nearest")

    parts = []

    def row(count, roots, tips, wide, layer, color=plain, sag=0.004, under=0.35):
        """`roots` and `tips` are the lowest and the highest, as (z, y)."""
        roots, tips = np.array(roots, float), np.array(tips, float)
        for i in range(count):
            k = i / (count - 1)
            a = np.array([np.interp(k, np.linspace(0, 1, len(roots)), roots[:, j]) for j in range(2)])
            b = np.array([np.interp(k, np.linspace(0, 1, len(tips)), tips[:, j]) for j in range(2)])
            way = b - a
            long = np.linalg.norm(way)
            way = way / long
            down = np.array([-way[1], way[0]]) if way[0] < 0 else np.array([way[1], -way[0]])

            def place(s, w, u, a=a, way=way, down=down, long=long):
                z, y = a[0] + way[0] * long * s + down[0] * w, a[1] + way[1] * long * s + down[1] * w - sag * np.sin(s * np.pi)
                off = -0.005 + (layer + 0.005) * np.clip(s / under, 0, 1) ** 0.6 + 0.0011 * u * np.sign(down[1]) * -1 + 0.0014 * s # Its lower edge lies over the next.
                return np.stack([on(z, y) + off, y, z], -1)
            parts.append(facing(plume(place, long, wide, color, tip=0.34), (1, 0, 0)))

    dark = lambda s, u: 0.85 * np.clip((s - 0.45) / 0.4, 0, 1)
    bar = lambda s, u: np.exp(-((s - 0.80) / 0.085) ** 4)
    row(6, [(-0.035, 0.080), (-0.05, 0.105)], [(-0.165, 0.0865), (-0.232, 0.099)], 0.0092, 0.0035, dark)
    row(8, [(0.005, 0.072), (0.0, 0.10), (-0.02, 0.138)], [(-0.098, 0.074), (-0.135, 0.092), (-0.155, 0.107)], 0.0105, 0.0060, bar)
    row(8, [(0.038, 0.077), (0.035, 0.11), (0.010, 0.147)], [(-0.040, 0.0715), (-0.063, 0.100), (-0.082, 0.128)], 0.0102, 0.0085, bar)
    row(8, [(0.055, 0.083), (0.052, 0.112), (0.032, 0.150)], [(0.000, 0.073), (-0.016, 0.106), (-0.032, 0.142)], 0.0098, 0.0105)
    row(7, [(0.066, 0.089), (0.066, 0.115), (0.050, 0.150)], [(0.026, 0.080), (0.016, 0.112), (0.006, 0.148)], 0.0096, 0.0118, under=0.6)
    return merged(*parts)


def open_wing():
    """The right wing spread: from the shoulder at 0 out along +X, its feathers toward -Z."""
    arm = curve([(-0.012, 0, 0.004), (0.05, 0.010, -0.006), (0.115, 0.014, 0.022), (0.165, 0.010, 0.012), (0.20, 0.004, -0.012)], 60)
    parts = [swept(arm, np.linspace(0.013, 0.0035, 60), np.linspace(0.010, 0.003, 60), 10, (0, 1, 0), None, (1, 0, 0, 1))]

    def dome(x, z):
        return 0.012 * np.sin(np.clip(x / 0.2, 0, 1.4) * np.pi * 0.7) - 0.9 * np.minimum(z, 0) ** 2 # They bend down behind.

    def row(count, start, end, turn, long, wide, layer, color=plain):
        """From `start` to `end` along the arm. `turn` is how far outward they point, in degrees."""
        for i in range(count):
            k = i / (count - 1)
            root = arm[int(round((start + (end - start) * k) * 59))]
            a, length = np.interp(k, *turn) * DEG, np.interp(k, *long)

            def place(s, w, u, a=a, length=length, root=root):
                b = a + 0.10 * s # Each curves a little outward.
                x, z = root[0] + np.sin(b) * length * s + np.cos(a) * w, root[2] - np.cos(b) * length * s + np.sin(a) * w
                y = dome(x, z) + (0.004 + layer * np.clip(s / 0.3, 0, 1) if layer > 0 else layer * np.clip(s / 0.3, 0, 1)) - 0.0011 * u
                return np.stack([x, y, z], -1)
            parts.append(facing(plume(place, length, wide, color, 10, 5, 0.2), (0, 1 if layer >= 0 else -1, 0)))

    dark = lambda s, u: 0.85 * np.clip((s - 0.5) / 0.4, 0, 1)
    bar = lambda s, u: np.exp(-((s - 0.84) / 0.08) ** 4)
    row(11, 0.02, 0.60, ([0, 0.6, 1], [-8, 2, 14]), ([0, 1], [0.100, 0.125]), 0.0125, 0.0, bar)
    row(10, 0.62, 1.0, ([0, 0.5, 1], [17, 40, 76]), ([0, 0.6, 1], [0.135, 0.175, 0.160]), 0.0118, 0.0, dark)
    for layer in (0.0022, -0.0022):
        row(11, 0.02, 0.66, ([0, 0.6, 1], [-8, 2, 18]), ([0, 1], [0.060, 0.072]), 0.0122, layer, bar)
        row(8, 0.68, 1.0, ([0, 0.5, 1], [22, 42, 74]), ([0, 1], [0.074, 0.066]), 0.0108, layer)
        row(13, 0.0, 0.94, ([0, 0.7, 1], [-6, 10, 58]), ([0, 1], [0.034, 0.036]), 0.0112, layer * 1.9)
    return merged(*parts)


def tail():
    """Twelve whole feathers in a fan, the middle ones on top, and short ones over their roots."""
    parts = []

    def fan(count, spread, root, long, wide, layer, slope, color=plain):
        for i in range(count):
            k = i - (count - 1) / 2
            a = k / ((count - 1) / 2) * spread * DEG

            def place(s, w, u, a=a, k=k):
                x, back = np.sin(a) * long * s + np.cos(a) * w + 0.003 * k, np.cos(a) * long * s - np.sin(a) * w
                y = root[1] - slope * back + layer * np.clip(s / 0.25, 0, 1) - np.sign(layer) * 0.0010 * abs(k) - np.sign(layer) * 0.0008 * u * np.sign(k) - 2.2 * x * x
                return np.stack([x, y, root[0] - back], -1)
            parts.append(facing(plume(place, long, wide, color, 11, 5, 0.17), (0, np.sign(layer), 0)))

    band = lambda s, u: 0.9 * np.exp(-((s - 0.82) / 0.07) ** 4)
    fan(12, 25, (-0.105, 0.101), 0.158, 0.0125, 0.001, 0.12, band)
    fan(7, 21, (-0.085, 0.108), 0.085, 0.0118, 0.005, 0.12)
    fan(6, 17, (-0.060, 0.118), 0.075, 0.0115, 0.006, 0.20)
    fan(6, 20, (-0.080, 0.092), 0.090, 0.0118, -0.005, 0.03)
    return merged(*parts)


def doves():
    import fast_simplification
    from skimage.measure import marching_cubes
    cell, low, count = 0.0026, np.array([-0.075, 0.03, -0.175]), (59, 86, 138)
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    p = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    v, f, _, _ = marching_cubes(dove_body(p).reshape(count), 0.0)
    v, f = fast_simplification.simplify((v * cell + low).astype(np.float32), f.astype(np.int32), target_count=5200, agg=2)
    v = v.astype(float)

    def slope(v, e=0.002):
        n = np.column_stack([dove_body(v + e * np.eye(3)[i]) - dove_body(v - e * np.eye(3)[i]) for i in range(3)])
        return n / np.linalg.norm(n, axis=1, keepdims=True)

    for _ in range(3): # Back onto the smooth shape.
        v -= slope(v) * dove_body(v)[:, None]
    n = slope(v)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (face * n[f].sum(1)).sum() < 0:
        f = f[:, ::-1]
    # UV: round from the back (0) to the belly (pi), the same on both sides, and along the spine in meters.
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(SPINE, axis=0), axis=1))])
    way, near = np.gradient(SPINE, axis=0), np.linalg.norm(v[:, None] - SPINE[None], axis=2) - THICK * 0.6
    soft = np.exp(-(near - near.min(1, keepdims=True)) / 0.004)
    soft /= soft.sum(1, keepdims=True)
    centre, t = soft @ SPINE, soft @ way
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    up = np.column_stack([np.zeros(len(v)), t[:, 2], -t[:, 1]])
    uv = np.column_stack([np.arctan2(np.abs(v[:, 0]), ((v - centre) * up).sum(1)), soft @ far])
    c = np.zeros((len(v), 4))
    c[:, 0] = np.clip(0.60 + 0.40 * (n[:, 1] * 0.5 + 0.5) + 0.25 * np.clip((v[:, 1] - 0.13) / 0.05, 0, 1), 0, 1)
    c[:, 3] = np.interp(uv[:, 1], [far[-1] * 0.55, far[-1] * 0.72, far[-1] * 0.93, far[-1]], [0, 1, 1, 0.1]) # The neck shines in colors.
    whole = merged((v, n, uv, c, f), tail())
    parts = [("body", whole[0], whole[1], whole[2], None, whole[3], whole[4])]
    wing = folded_wing()
    x = merged(wing, moved(wing, flip=True))
    parts.append(("shut", x[0], x[1], x[2], None, x[3], x[4]))
    x = open_wing()
    parts.append(("wing", x[0], x[1], x[2], None, x[3], x[4]))
    # Beak, eyes and feet.
    small = [swept(curve([(0, 0.2085, 0.150), (0, 0.2075, 0.166), (0, 0.2030, 0.177), (0, 0.1965, 0.181)], 12), np.interp(np.linspace(0, 1, 12), [0, 0.5, 1], [0.0085, 0.0052, 0.0012]), None, 12, color=(1, 0.2, 0, 0))]
    for side in (-1, 1):
        small.append(ball((side * 0.0035, 0.2125, 0.1605), 0.0042, (1, 0.6, 0, 0), 10))
        eye = np.array([side * 0.0232, 0.2155, 0.1325])
        out = np.array([side * 0.97, 0.12, 0.22]) / np.linalg.norm([0.97, 0.12, 0.22])
        eye -= out * dove_body(eye[None])[0]
        a = np.linspace(0, 2 * np.pi, 20, endpoint=False)
        one, two = np.cross(out, [0, 1, 0]), None
        one /= np.linalg.norm(one)
        two = np.cross(out, one)
        small.append(swept(eye + 0.0056 * (np.cos(a)[:, None] * one + np.sin(a)[:, None] * two), 0.0011, None, 6, out, None, (1, 0.9, 0, 0), closed=True))
        small.append(ball(eye - out * 0.0012, 0.0052, (0.0, 0, 0, 0), 14))
        foot = np.array([side * 0.024, 0.006, 0.004])
        small.append(swept(curve([(side * 0.022, 0.066, -0.004), (side * 0.0235, 0.035, -0.003), foot], 10), np.linspace(0.0075, 0.0042, 10), None, 10, (1, 0, 0), None, (0.9, 0, 0, 0)))
        for turn in (-32, 0, 32, 180):
            b = turn * DEG
            long = 0.030 if turn != 180 else 0.020
            toe = curve([foot, foot + [np.sin(b) * long * 0.45, 0.003, np.cos(b) * long * 0.45], foot + [np.sin(b) * long * 0.85, -0.004, np.cos(b) * long * 0.85], foot + [np.sin(b) * long, -0.014, np.cos(b) * long]], 10)
            small.append(swept(toe, np.interp(np.linspace(0, 1, 10), [0, 0.7, 1], [0.0044, 0.0034, 0.0010]), None, 8, (0, 1, 0), None, (0.9, 0, 0, 0)))
    x = merged(*small)
    parts.append(("small", x[0], x[1], x[2], None, x[3], x[4]))
    write("d89_dove", parts)


def arch(tall=3.7, wide=1.35, point=0.55):
    """The pointed outline of a niche, from its lower left over the top."""
    spring = tall - wide * 1.25
    radius = wide * (1 + point)
    top = np.arccos(wide * point / radius)
    b = np.linspace(0, top, 26)
    side = np.column_stack([np.cos(b) * radius - wide * point, spring + np.sin(b) * radius])
    lower = np.column_stack([np.full(12, wide), np.linspace(0, spring, 12, endpoint=False)])
    right = np.concatenate([lower, side])
    return np.concatenate([right * [-1, 1], right[-2::-1]])


def niche():
    """A frame for a relief, and the field behind it."""
    line = arch()
    path = np.column_stack([line, np.zeros(len(line))])
    size = np.linspace(0, 1, len(line))
    parts = [swept(path, 0.13, 0.1, 16, (0, 0, 1), lambda s, a: 1 + 0.13 * np.cos(a * 4 + s * 2 * np.pi * 34), GOLD),
             swept(np.column_stack([line * [0.9, 0.965], np.full(len(line), -0.02)]), 0.05, 0.05, 10, (0, 0, 1), None, COPPER),
             swept(np.column_stack([line * [1.12, 1.045], np.full(len(line), -0.05)]), 0.09, 0.055, 10, (0, 0, 1), None, COPPER)]
    for i in range(0, len(line), 3): # A row of flames along the outside, as in the canto stones.
        way = line[i] * [1, 0.6] - [0, 0.6]
        if line[i][1] < 1.4:
            continue
        way = way / np.linalg.norm(way)
        at = line[i] * [1.12, 1.045]
        parts.append(swept(curve([(*at, -0.05), (*(at + way * 0.16 + [0.03, 0]), -0.05), (*(at + way * 0.34), -0.05)], 8), np.linspace(0.05, 0.004, 8), np.linspace(0.06, 0.004, 8), 8))
    parts.append(spun([(0.001, 0), (1.72, 0), (1.72, 0.1), (1.66, 0.14), (1.55, 0.16), (1.5, 0.28), (1.56, 0.32), (1.56, 0.4), (0.001, 0.4)], 160, (1, 0.0, 0, 0.3), lambda a, k: 1 + 0.018 * np.cos(a * 72) * ((k > 0.555) & (k < 0.6)), arc=(90, 270)))
    x = merged(*parts)
    rows = np.linspace(0, 1, 12)[:, None, None]
    centre = np.column_stack([np.zeros(len(line)), np.minimum(line[:, 1], 2.0)])
    back = centre[None] + (line - centre)[None] * rows
    deep = -0.34 * (1 - rows[..., 0] ** 4) - 0.02
    v, n, f = sheet(np.concatenate([back, np.broadcast_to(deep[..., None], (*back.shape[:2], 1))], -1), lambda q: np.tile([0, 0, 1.0], (len(q), 1)))
    c = np.ones((len(v), 4))
    c[:, 0] = np.clip(1.1 - 0.75 * np.repeat(rows[:, 0, 0], len(line)) ** 3, 0, 1)
    return [("niche", x[0], x[1], x[2], None, x[3], x[4]), ("field", v, n, v[:, :2], None, c, f)]


def book():
    """An open book, 0.62 m wide, lying at a slope that its stand gives it. The page's top is toward -Z."""
    u = np.linspace(-1, 1, 41)
    y = 0.05 * np.abs(np.sin(np.clip(np.abs(u) * 1.15, 0, 1) * np.pi)) ** 0.7 * (1 - 0.4 * np.abs(u)) + 0.012
    rows = np.linspace(-0.22, 0.22, 3)
    p = np.stack([np.tile(u * 0.3, (3, 1)), np.tile(y, (3, 1)), np.tile(rows[:, None], (1, 41))], -1)
    v, n, f = sheet(p, lambda q: np.tile([0, 1.0, 0], (len(q), 1)))
    uv = np.stack(np.broadcast_arrays(u[None] * 0.5 + 0.5, (rows / 0.44 + 0.5)[:, None]), -1).reshape(-1, 2)
    leaves = (v, n, uv, np.ones((len(v), 4)), f)
    parts = []
    for z in (-0.22, 0.22): # The cut edges of the leaves.
        q = np.stack([np.stack([u * 0.3, y, np.full(41, z)], -1), np.stack([u * 0.3, np.full(41, 0.004), np.full(41, z)], -1)])
        a, b, g = sheet(q, lambda q, z=z: np.tile([0, 0, np.sign(z)], (len(q), 1)))
        parts.append((a, b, np.zeros((len(a), 2)), np.tile(np.array([0.7, 1, 0, 0.0]), (len(a), 1)), g))
    cover = np.array([(-0.325, -0.01), (-0.325, 0.006), (0.325, 0.006), (0.325, -0.01), (-0.325, -0.01)])
    q = np.stack([np.column_stack([cover, np.full(5, z)]) for z in (-0.24, 0.24)])
    a, b, g = sheet(q, lambda q: q * [0.2, 1, 0])
    parts.append((a, b, np.zeros((len(a), 2)), np.tile(np.array([0.8, 0, 0, 0.0]), (len(a), 1)), g))
    x = merged(*parts)
    return [("page", *leaves[:3], None, leaves[3], leaves[4]), ("cover", x[0], x[1], x[2], None, x[3], x[4])]


def myrtle(length, wide):
    """A thin leaf with a point at each end, folded a little along its middle. It lies along +Z."""
    s, u = np.linspace(0, 1, 9), np.linspace(-1, 1, 5)
    half = wide * np.sin(np.clip(s, 0, 1) ** 0.85 * np.pi) ** 0.9
    x = u[None] * half[:, None]
    p = np.stack([x, 0.35 * np.abs(x) - 0.16 * length * (s[:, None] - 0.3) ** 2, np.broadcast_to(s[:, None] * length, x.shape)], -1)
    v, n, f = sheet(p, lambda q: np.tile([0, 1.0, 0], (len(q), 1)))
    uv = np.stack(np.broadcast_arrays(u[None], s[:, None] * length), -1).reshape(-1, 2)
    c = np.tile(np.array([1, 0.45, 1, 0.98]), (len(v), 1)) # Verdigris, with a gold rib.
    c[:, 0] = np.clip(0.7 + 0.5 * uv[:, 1] / length, 0, 1)
    c[:, 3] -= 0.45 * np.abs(uv[:, 0]) ** 3 # Worn to the copper along its edge.
    return v, n, uv, c, f


def blossom(r):
    """The flower of the myrtle: five round petals and a ring of gold threads. It opens toward +Y."""
    parts = []
    s, u = np.linspace(0, 1, 6), np.linspace(-1, 1, 5)
    half = 0.52 * r * np.sin(np.clip(s * 0.86 + 0.10, 0, 1) * np.pi) ** 0.6
    for i in range(5):
        a = i * 72 * DEG
        x, z = u[None] * half[:, None], np.broadcast_to(s[:, None] * r, (6, 5))
        y = 0.45 * r * s[:, None] ** 1.5 + 0.5 * x ** 2 / r + 0.02 * r * u[None]
        v, n, f = sheet(np.stack([x * np.cos(a) + z * np.sin(a), y, z * np.cos(a) - x * np.sin(a)], -1), lambda q: np.tile([0, 1.0, 0], (len(q), 1)))
        c = np.tile(np.array([1.0, 1, 0, 0]), (len(v), 1))
        c[:, 0] = np.repeat(0.6 + 0.4 * s, 5)
        parts.append((v, n, np.zeros((len(v), 2)), c, f))
    for i in range(9):
        a = i * 40 * DEG
        top = np.array([np.sin(a) * 0.30 * r, 0.62 * r, np.cos(a) * 0.30 * r])
        parts.append(swept([(0, 0, 0), top * [0.5, 0.6, 0.5], top], 0.018 * r, None, 4, (1, 0, 0), None, GOLD))
        parts.append(ball(top, 0.05 * r, GOLD, 6))
    return merged(*parts)


def branch():
    """A low tree of copper for the doves, with leaves and flowers of myrtle."""
    own = np.random.default_rng(89)
    parts, perches = [], []
    trunk = curve([(0, 0, 0), (0.04, 0.4, 0.02), (-0.03, 0.8, 0.0), (0.02, 1.15, 0)], 24)
    fine = curve([(0, 0.0, 0), (0.005, 0.1, 0.003), (0.04, 0.4, 0.02), (-0.03, 0.8, 0.0), (0.02, 1.15, 0), (0.06, 1.38, 0.03), (0.03, 1.62, 0.05)], 90)
    high = fine[:, 1]
    # The trunk widens into six roots, which run out over the foot.
    bark = lambda s, a: 1 + 0.13 * np.cos(a * 5 + s * 9) + 0.05 * np.cos(a * 11 - s * 15) + np.interp(s, [0, 0.06, 0.15], [0.42, 0.22, 0]) * np.cos(a * 6)
    parts.append(swept(fine, np.interp(high, [0, 0.05, 0.12, 0.25, 0.8, 1.0, 1.15, 1.62], [0.20, 0.150, 0.105, 0.078, 0.060, 0.045, 0.028, 0.005]), None, 36, (0, 0, 1), bark, (1, 0.1, 0, 0.4)))
    foot = spun([(0.0, -0.03), (0.5, -0.03), (0.5, 0.025), (0.485, 0.04), (0.46, 0.045), (0.44, 0.04), (0.42, 0.045), (0.2, 0.062), (0.001, 0.07)], 72, (1, 0.1, 0, 0.3))
    foot[3][:, 1] = np.where(np.hypot(foot[0][:, 0], foot[0][:, 2]) > 0.43, 1, 0.1)
    parts.append(foot)
    leaves, flowers = [myrtle(1.0, 0.19)], blossom(1.0)
    for k in range(64, 90, 3): # The trunk ends in a twig of its own.
        for side in (0, 180):
            parts.append(moved(moved(leaves[0], size=own.uniform(0.07, 0.10)), fine[k], k * 30 + side, own.uniform(-45, -10)))
    parts.append(moved(flowers, fine[-1], 0, 0, 0.042))
    for i in range(6):
        a = i * 60 * DEG + 0.3
        far, high = 0.5 + 0.22 * (i % 2), 1.2 + 0.24 * ((i * 2) % 5) / 2
        line = curve([trunk[14 + i], (np.cos(a) * far * 0.5, high - 0.12, np.sin(a) * far * 0.5), (np.cos(a) * far, high, np.sin(a) * far), (np.cos(a) * far * 1.4, high + 0.03, np.sin(a) * far * 1.4), (np.cos(a) * far * 1.6, high + 0.2, np.sin(a) * far * 1.6)], 30)
        smooth = np.column_stack([np.interp(np.linspace(0, 29, 58), np.arange(30), line[:, j]) for j in range(3)])
        smooth[1:-1] = (smooth[:-2] + 2 * smooth[1:-1] + smooth[2:]) / 4
        parts.append(swept(smooth, np.interp(np.linspace(0, 1, 58), [0, 0.12, 0.5, 1], [0.046, 0.034, 0.021, 0.005]), None, 12, (0, 0, 1), lambda s, a: 1 + 0.09 * np.cos(a * 3 + s * 14), (1, 0.1, 0, 0.35)))
        perches.append(line[19])
        way = np.gradient(line, axis=0)
        for k in np.arange(5, 30, 1.5): # Pairs, each across the last, as myrtle grows them.
            if 15.5 < k < 23: # Room for the dove.
                continue
            at = np.array([np.interp(k, np.arange(30), line[:, j]) for j in range(3)])
            t = way[int(k)] / np.linalg.norm(way[int(k)])
            course = np.degrees(np.arctan2(t[0], t[2]))
            for side in (-1, 1):
                leaf = moved(leaves[0], (0, 0, 0), 0, 0, own.uniform(0.075, 0.115))
                parts.append(moved(leaf, at, course + side * own.uniform(38, 72), own.uniform(-48, 0) if int(k / 1.5) % 2 else own.uniform(-15, 22)))
        parts.append(moved(leaves[0], line[-1], course, -50, 0.09))
        for k in (9 + i % 3, 25 + i % 2):
            at = line[k]
            b = own.uniform(0, 2 * np.pi)
            top = at + np.array([np.cos(b) * 0.03, 0.055, np.sin(b) * 0.03])
            parts.append(swept([at, (at + top) / 2 + [0, 0.006, 0], top], 0.0028, None, 6, (1, 0, 0), None, (1, 0.1, 0, 0.5)))
            parts.append(moved(flowers, top, own.uniform(0, 360), own.uniform(5, 40), own.uniform(0.032, 0.042)))
    x = merged(*parts)
    print("perches", np.round(perches, 3).tolist())
    return [("branch", x[0], x[1], x[2], None, x[3], x[4])]


def things():
    made = []
    for name, part in (("plinth", plinth(1.0)), ("plinth_low", plinth(0.86, 0.5)), ("conch", conch())):
        made.append((name, part[0], part[1], part[2], None, part[3], part[4]))
    hoop, small = merged(ring_of(0.42, 0.028, 0.012), ring_of(0.36, 0.01, 0.008, color=COPPER)), ring_of(0.17, 0.02, 0.01, 64)
    spokes = [swept([(np.cos(b) * 0.05, np.sin(b) * 0.05, 0), (np.cos(b) * 0.2, np.sin(b) * 0.2, 0), (np.cos(b) * 0.42, np.sin(b) * 0.42, 0)], [0.006, 0.011, 0.006], None, 8) for b in np.arange(8) * 45 * DEG]
    hub = [ball((0, 0, 0), 0.055), ball((0, 0, 0.03), 0.035, COPPER)]
    x = merged(hoop, *spokes, *hub)
    made.append(("wheel", x[0], x[1], x[2], None, x[3], x[4]))
    x = merged(small, ball((0, 0, 0), 0.02), *[swept([(np.cos(b) * 0.01, np.sin(b) * 0.01, 0), (np.cos(b) * 0.17, np.sin(b) * 0.17, 0)], 0.005, None, 6) for b in np.arange(5) * 72 * DEG])
    made.append(("little", x[0], x[1], x[2], None, x[3], x[4]))
    fork = merged(swept(curve([(0, 0, 0), (0, 0.2, -0.1), (0, 0.45, -0.12), (0, 0.62, -0.07), (0, 0.62, 0)], 26), np.linspace(0.05, 0.022, 26), None, 12, (1, 0, 0), None, (1, 0.2, 0, 0.2)))
    made.append(("fork", fork[0], fork[1], fork[2], None, fork[3], fork[4]))
    made += niche() + book() + branch()
    write("d89_things", made)


if __name__ == "__main__":
    for make in (petals, floor, shell, lyre, things, doves):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
