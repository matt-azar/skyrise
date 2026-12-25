#!/usr/bin/env python3
"""The great bodies of B18: three giants round the well, and Lucifer above the ice, below it and at his feet.

  tools/finale/b18_titans.py [PART ...] [--look]     --look also draws each part, in out/figures/

They start from the same body as the small figures (body.py), made as large as they are in the poem and set
in clay (Clay in land/b12_hound.py), where brows, horns, beards, hide and chains are added. Each part stands in its own place,
which is also in tools/floors/inferno_b18.py. The points' colors: red is how open a place is, green and blue how much
of the lake's two lights reaches it past the body itself, alpha how much it is hide or hair.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.ndimage import binary_dilation, distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
from body import Body, triangles
from b12_hound import Clay, V, _biggest, _unit, draw
from rock import noise, write

from b18_places import GIANTS, KEY_A, KEY_B
from b18_places import LUCIFER as AT

LUCIFER = V(*AT)
LARGE = 52.0  # How many times a man he is.
BREAST = 1.235 # Where the ice holds him, on a man.
GIANT = 22.0
WAIST = 1.02


class Flesh(Clay):
    def skin(self, mesh, k=0.0, fine=2):
        """Presses a mesh into the clay."""
        for _ in range(fine):
            mesh = trimesh.Trimesh(*trimesh.remesh.subdivide_loop(mesh.vertices, mesh.faces), process=False)
        points = np.concatenate([mesh.vertices, mesh.triangles_center])
        normals = np.concatenate([mesh.vertex_normals, mesh.face_normals])
        inside = ((points > self.low - 3 * self.cell) & (points < self.low + self.count * self.cell + 3 * self.cell)).all(1)
        points, normals = points[inside], normals[inside]
        shell = np.zeros(self.count, bool)
        i = np.round((points - self.low) / self.cell).astype(int)
        i = i[((i >= 0) & (i < self.count)).all(1)]
        shell[tuple(i.T)] = True
        band = binary_dilation(shell, iterations=3)
        where = np.argwhere(band)
        p = where * self.cell + self.low
        far, near = cKDTree(points).query(p, k=3, workers=3)
        out = ((p[:, None] - points[near]) * normals[near]).sum(2)
        sign = np.where(out.mean(1) < 0, -1.0, 1.0)
        d = np.full(self.count, 9.0, np.float32)
        d[band] = sign * np.minimum(far[:, 0], np.abs(out).mean(1) + 0.3 * self.cell)
        steps, back = distance_transform_edt(~band, return_indices=True)
        rest = ~band
        side = np.where(d[tuple(b[rest] for b in back)] < 0, -1.0, 1.0)
        d[rest] = side * (steps[rest] + 3) * self.cell
        d = gaussian_filter(d, 0.8)
        self.put(d, tuple(slice(0, n) for n in self.count), k, 0)

    def finish(self, name, faces, at, hair=None, look=False, yaw=0.0, keys=(KEY_A, KEY_B), low=-1.5, shell=False):
        """Writes the part. `at` and `yaw` are its place on the floor, for its light."""
        import fast_simplification
        from skimage.measure import marching_cubes
        self.true()
        c = self.cell
        for axis in range(3):
            ends = [slice(None)] * 3
            ends[axis] = [0, -1]
            self.d[tuple(ends)] = np.maximum(self.d[tuple(ends)], c)
        v, f, _, _ = marching_cubes(self.d, 0.0)
        v = (v * c + self.low).astype(np.float32)
        f = _biggest(v, f[:, ::-1].astype(np.int32))
        f = f[v[f][:, :, 1].max(1) > low] # What the ground hides.
        if shell: # Seen only from within.
            end = self.low + (self.count - 1) * c
            f = f[~((np.abs(v[f] - self.low) < 1.6 * c).all(1) | (np.abs(v[f] - end) < 1.6 * c).all(1)).any(1)]
        used, back = np.unique(f, return_inverse=True)
        v, f = v[used], back.reshape(-1, 3).astype(np.int32)
        v, f = fast_simplification.simplify(v, f, target_reduction=max(0, 1 - faces / len(f)), agg=4)
        n = self.out(v, c * 0.9)
        a, b, d = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if (np.cross(b - a, d - a) * n[f[:, 0]]).sum(1).mean() < 0:
            f = f[:, ::-1]
        color = np.zeros((len(v), 4))
        open_ = np.ones(len(v))
        for reach, amount in ((1.5, 0.2), (4, 0.25), (10, 0.25), (24, 0.24)):
            open_ -= amount * np.clip(1 - self.at(v + n * reach * c) / (reach * c), 0, 1)
        color[:, 0] = np.clip(open_, 0.03, 1)
        t = np.radians(yaw)
        turn = np.array([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]])
        top = self.low + (self.count - 1) * c
        for i, key in enumerate(keys):
            way = _unit((np.asarray(key) - at) @ turn - v)
            seen, went = np.ones(len(v)), np.full(len(v), 2.5 * c)
            start = v + n * c * 1.2
            for _ in range(46):
                p = start + way * went[:, None]
                go = ((p > self.low) & (p < top)).all(1) & (seen > 0.01)
                if not go.any():
                    break
                d = self.at(p[go])
                seen[go] = np.minimum(seen[go], np.clip(0.5 + 0.5 * d / (0.09 * went[go]), 0, 1))
                went[go] += np.clip(d, 1.2 * c, 14 * c)
            color[:, 1 + i] = seen * seen * (3 - 2 * seen)
        color[:, 3] = np.clip(hair(v), 0, 1) if hair is not None else 0
        # Teeth, wet flesh, ice and eyes are drawn as something else than skin.
        inner = v[f].mean(1) - n[f].mean(1) * c * 0.6
        kind = self.kind[tuple(np.clip(np.round((inner - self.low) / c).astype(int), 0, self.count - 1).T)] if hair is not None else np.zeros(len(f), int)
        parts = []
        for number, what in enumerate(("part", "bone", "flesh", "ice", "eye")):
            mine = f[kind == number]
            if len(mine):
                used, back = np.unique(mine, return_inverse=True)
                parts.append((what, v[used], n[used], color[used], back.reshape(-1, 3)))
        if not shell: # What the player walks against.
            sv, sf = fast_simplification.simplify(v, f, target_reduction=1 - 5000 / len(f), agg=6)
            sf = sf[sv[sf][:, :, 1].min(1) < 7]
            if len(sf):
                parts.append(("solid", sv, None, None, sf))
        size = write("b18_" + name, parts)
        print(f"b18_{name}: {len(f)} triangles, {size // 1024} KB, {v.min(0).round(2)} to {v.max(0).round(2)}", flush=True)
        if look:
            shown = color.copy()
            shown[:, 1:3] = 0
            draw(name, v, n, shown, f, views=((-30, 8), (30, 4), (100, 8)) if name != "shaft" else ((180, 0), (150, 10), (0, 0)), size=900)


def posed(body, how, scale, base):
    """The body's skin and eyes as one mesh, as large as life in hell."""
    points = body.pose(how)
    mesh = trimesh.Trimesh((points - base) * scale, np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")]), process=False)
    mesh.remove_unreferenced_vertices()
    return mesh


class Head:
    """Puts things on a head, by where they are on a man who stands straight. More than one can share a neck."""

    def __init__(self, body, scale, base, turned=np.eye(3), about=None, shift=(0, 0, 0)):
        self.scale, self.joint, self.r = scale, body.head("head"), body.turned["head"]
        self.at = (body.at["head"] - base) * scale
        self.more, self.about, self.shift = turned, self.at if about is None else about, np.array(shift, float)

    def __call__(self, *points):
        q = np.array(points, float) - self.joint
        return self.turn(self.at + q @ self.r.T * self.scale)

    def turn(self, p):
        return (p - self.about) @ self.more.T + self.about + self.shift

    def way(self, w):
        return np.asarray(w, float) @ self.r.T @ self.more.T

    def back(self, p):
        """Where a point of the clay is on the straight man."""
        q = (p - self.shift - self.about) @ self.more + self.about
        return (q - self.at) @ self.r / self.scale + self.joint


def scowl(c, h, fury=1.0):
    """Brows, furrows, cheekbones and hollow cheeks, so that a face reads from far below."""
    s = h.scale
    for m in (-1, 1):
        c.bar(h((m * 0.007, 1.664, 0.157), (m * 0.024, 1.672, 0.158), (m * 0.044, 1.680 + 0.004 * fury, 0.143), (m * 0.06, 1.676, 0.115)), V(0.0085, 0.0095, 0.008, 0.004) * s, 0.012 * s)
        c.groove(h((m * 0.006, 1.668, 0.171), (m * 0.008, 1.695, 0.169)), 0.0022 * s, 0.006 * s)
        c.groove(h((m * 0.017, 1.627, 0.152), (m * 0.031, 1.600, 0.139), (m * 0.036, 1.575, 0.122)), 0.0032 * s, 0.01 * s)
        c.groove(h((m * 0.016, 1.640, 0.150), (m * 0.032, 1.632, 0.146), (m * 0.046, 1.637, 0.130)), 0.0022 * s, 0.006 * s)
        c.bar(h((m * 0.034, 1.634, 0.137), (m * 0.055, 1.638, 0.115), (m * 0.07, 1.645, 0.075)), V(0.010, 0.010, 0.006) * s, 0.018 * s)
        c.groove(h((m * 0.052, 1.617, 0.118), (m * 0.055, 1.592, 0.108)), 0.0055 * s, 0.016 * s)
        c.groove(h((m * 0.012, 1.655, 0.158), (m * 0.03, 1.6605, 0.156), (m * 0.047, 1.656, 0.140)), 0.0042 * s, 0.006 * s)
        c.egg(h((m * 0.0305, 1.6495, 0.139))[0], 0.0128 * s, 0.002 * s) # The eye, with heavy lids.
        c.bar(h((m * 0.016, 1.6555, 0.150), (m * 0.030, 1.6575, 0.1545), (m * 0.045, 1.651, 0.140)), 0.0034 * s, 0.003 * s)
        c.bar(h((m * 0.017, 1.6455, 0.149), (m * 0.030, 1.6415, 0.1505), (m * 0.044, 1.645, 0.139)), 0.0034 * s, 0.005 * s)
        c.bar(h((m * 0.012, 1.624, 0.160), (m * 0.016, 1.619, 0.156)), V(0.007, 0.006) * s, 0.008 * s) # Nostrils.
    for i, y in enumerate((1.694, 1.706, 1.718)):
        c.groove(h((-0.04, y + 0.006, 0.142 - i * 0.004), (-0.015, y, 0.160 - i * 0.005), (0.015, y + 0.001, 0.160 - i * 0.005), (0.04, y + 0.007, 0.142 - i * 0.004)), 0.0018 * s, 0.006 * s)
    c.bar(h((0, 1.665, 0.163), (0, 1.645, 0.170), (0, 1.622, 0.180)), V(0.0075, 0.007, 0.009) * s, 0.012 * s)


def locks(c, h, beard=1.0, hair=1.0, seed=1, long=0.07, thick=0.0085, drop=0.0):
    """Hair and beard in thick locks."""
    s = h.scale

    def size(p):
        q = h.back(p)
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        scalp = np.clip((y - 1.70 + (0.10 - z) * 1.1) / 0.02, 0, 1) * (z < 0.128) * (y > 1.55) * ((z < 0.035) | (y > 1.685)) * hair
        jaw = (x < 0.033) & (z > 0.09)
        chin = np.where(jaw & (y > 1.572 - drop), 0, 1) * np.clip((1.605 - y - np.abs(z - 0.12) * 0.1) / 0.012, 0, 1) * (z > 0.045) * (z < 0.2) * (y > 1.52 - drop) * beard
        lip = ((np.abs(y - 1.606) < 0.007) & (x < 0.034) & (z > 0.14)) * 0.55 * beard * (drop == 0)
        return np.maximum(np.maximum(scalp, chin), lip) * (x < 0.1) * (z < 0.2)

    def flow(p):
        q = h.back(p)
        x, y, z = q.T
        top = np.clip((y - 1.66) / 0.08, 0, 1)
        w = np.column_stack([np.sign(x) * (0.25 + 0.9 * top) + x * 4, -0.9 - 0.2 * (1 - top), np.where(z > 0.06, 0.35, -0.7) * (0.4 + top)])
        return _unit(h.way(w))

    c.fur(flow, size, long * s, thick * s, seed, curl=0.55, lift=1.1, steps=10, apart=1.55, order=lambda p: -h.back(p)[:, 1])


def body_of(name):
    """Each giant, and what he does."""
    how = {
        # He shouts, and holds the horn on its strap.
        "nimrod": ({"muscle": 1.9, "old": 0.1, "weight": 0.3}, {"bend": (8, -6, 4), "head": (-20, -20, 0), "mouth": 1.0, "arm_l": ((0.75, -0.55, 0.45), (-0.15, -0.35, 1.0)), "arm_r": ((-0.55, -0.95, 0.15), (0.45, -0.1, 0.85)), "curl_r": 0.7, "curl_l": 0.35, "hand_l": (0.0, 0.1, 1)}),
        # One arm bound behind him and one before.
        "ephialtes": ({"muscle": 2.0, "weight": 0.1}, {"bend": (-10, 14, 10), "head": (-26, 26, 8), "mouth": 0.85, "arm_l": ((0.28, -1, 0.25), (-0.85, 0.05, 0.5)), "arm_r": ((-0.35, -0.95, -0.3), (0.75, -0.2, -0.55)), "curl_l": 0.95, "curl_r": 0.95}),
        # He stoops, and lays an open hand on the ground.
        "antaeus": ({"muscle": 2.0, "weight": 0.1}, {"bend": (66, 8, 0), "head": (-30, 6, 0), "arm_l": ((0.40, -0.42, 0.9), (0.05, -0.32, 0.9)), "arm_r": ((-0.8, -0.52, 0.35), (-0.1, -0.42, 0.85)), "hand_l": (0.0, -0.02, 1), "curl_l": 0.12, "hand_r": (-0.1, -0.05, 1), "curl_r": 0.2}),
    }[name]
    return Body(**how[0]), how[1]


def giant(name, look=False):
    body, how = body_of(name)
    points = body.pose(how)
    base = V(0, WAIST, 0)
    size = {"nimrod": ((-9.5, -1.6, -7.5), (11, 18.8, 13.5)), "ephialtes": ((-10, -1.6, -8), (9.5, 19, 9)), "antaeus": ((-11.5, -1.6, -5), (12, 13, 21))}[name]
    c = Flesh(*size, 0.08)
    c.skin(posed(body, how, GIANT, base))
    # The hips go on down into the ground.
    c.bar([(0, 0.5, 0), (0, -3, 0)], (3.6, 4.2), 1.2, flat=0.75, side=(0, 0, 1))
    h = Head(body, GIANT, base)
    print(name, {j: ((body.at[j] - base) * GIANT).round(1).tolist() for j in ("head", "neck01", "wrist.L", "wrist.R", "lowerarm01.L", "lowerarm01.R", "finger3-1.L", "spine01", "spine03")})
    scowl(c, h)
    c.push(lambda p: 0.05 * noise(p, 1.6, 4, 3) + 0.028 * (0.5 - np.abs(noise(p, 0.7, 5, 3))), 0.5)
    locks(c, h, 1.0 if name != "antaeus" else 0.7, 1.0, seed=len(name), long=0.085 if name == "nimrod" else 0.06, thick=0.0095, drop=0.035 * how.get("mouth", 0))
    hair = lambda v: _hairy(h, v)
    if name == "nimrod":
        horn(c, body, base)
    if name == "ephialtes":
        chains(c)
    if name == "nimrod":
        # A hide round his hips.
        c.fur(lambda p: _unit(np.column_stack([p[:, 0] * 0.12, -np.ones(len(p)), p[:, 2] * 0.12])), lambda p: (p[:, 1] < 1.7 + 0.5 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3)) * (np.hypot(p[:, 0], p[:, 2]) < 5.2) * 1.0, 2.4, 0.3, 6, curl=0.5, lift=0.8, apart=1.5, order=lambda p: -p[:, 1])
    at, yaw = GIANTS[name]
    c.finish(name, 80000, V(*at), hair, look, yaw)


def _hairy(h, v):
    q = h.back(v)
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    scalp = np.clip((y - 1.705 + (0.10 - z) * 1.1) / 0.012, 0, 1) * (z < 0.13) * ((z < 0.035) | (y > 1.685))
    chin = np.clip((1.60 - y) / 0.01, 0, 1) * (z > 0.05) * ((x > 0.028) | (y < 1.568))
    return np.maximum(scalp, chin) * (y > 1.47) * (np.linalg.norm(q - [0, 1.62, 0.06], axis=1) < 0.24)


def horn(c, body, base):
    """Nimrod's horn on its strap. The mouthpiece hangs low enough for a man."""
    from scipy.interpolate import CubicSpline
    t = np.linspace(0, 4, 40)
    path = CubicSpline(range(5), [(4.4, 11.6, 6.4), (3.4, 8.6, 7.0), (1.7, 5.6, 7.8), (0.4, 3.3, 9.0), (0.0, 1.62, 10.6)])(t)
    r = np.interp(t, [0, 0.3, 1, 2.2, 3.4, 4], [1.35, 0.98, 0.72, 0.45, 0.24, 0.13])
    c.bar(path, r, 0.03)
    beyond = path[0] + (path[0] - path[1]) * np.array([14, 7])[:, None]
    c.groove(np.concatenate([beyond, path[:10]]), np.concatenate([[1.7, 1.45], r[:10] * 0.86]), 0.04)
    ring = lambda i, wide, thick: c.bar([path[i] + (u * np.cos(q) + w * np.sin(q)) * wide for q in np.linspace(0, 2 * np.pi, 21)], thick, 0.02)
    for i in (0, 6, 14, 15, 24, 32, 39): # Rolls and bands.
        along = _unit((path[min(i + 1, 39)] - path[max(i - 1, 0)])[None])[0]
        u = _unit(np.cross(along, V(1, 0, 0))[None])[0]
        w = np.cross(along, u)
        ring(i, r[i] * 1.03, 0.11 if i < 39 else 0.07)
    # The strap goes round his neck, and lies on his breast.
    c.true()
    spine = (body.at["neck01"] - base) * GIANT
    for a, m in ((path[8], 1), (path[24], -1)):
        line = CubicSpline(range(4), [a, a * 0.45 + spine * 0.55 + V(m * 1.5, -1.6, 1.6), spine + V(m * 2.6, -0.6, 0.2), spine + V(0, 0.9, -1.8)])(np.linspace(0, 3, 30))
        for _ in range(6):
            line[4:] = (line - c.out(line, 0.3) * np.clip(c.at(line) - 0.12, -9, 1.0)[:, None])[4:]
        c.bar(line, 0.24, 0.04, flat=0.45, side=c.out(line, 0.3))


def chains(c):
    """Five turns round him, link by link, laid on whatever they meet."""
    c.true()
    turns, high, low = 5.5, 10.3, 0.6
    a, spots = 0.6, []
    while a < 0.6 + turns * 2 * np.pi:
        y = high + (low - high) * (a - 0.6) / (turns * 2 * np.pi) + 0.35 * np.sin(a * 1.0 + 0.5)
        way = V(np.sin(a), 0, np.cos(a))
        reach = np.linspace(11, 0.5, 220)
        d = c.at(V(0, y, 0) + way * reach[:, None])
        hit = reach[np.argmax(d < 0.12)] if (d < 0.12).any() else 1.0
        spots.append(V(0, y, 0) + way * (hit + 0.1))
        a += 0.95 / max(hit, 2.0) / 1.0
    spots = np.array(spots)
    smooth = spots.copy()
    for i in range(1, len(spots) - 1):
        smooth[i] = (spots[i - 1] + 2 * spots[i] + spots[i + 1]) / 4
    for i in range(len(smooth) - 1):
        m, along = (smooth[i] + smooth[i + 1]) / 2, _unit((smooth[i + 1] - smooth[i])[None])[0]
        out = _unit((m * [1, 0, 1])[None])[0]
        up = np.cross(along, out)
        side = up if i % 2 == 0 else out
        half = np.linalg.norm(smooth[i + 1] - smooth[i]) / 2 + 0.22
        loop = [m + along * np.cos(q) * half + side * np.sin(q) * 0.33 for q in np.linspace(0, 2 * np.pi, 13)]
        c.bar(loop, 0.13, 0.0)


MAKE = {name: (lambda look, name=name: giant(name, look)) for name in GIANTS}

if __name__ == "__main__":
    try:
        import b18_lucifer
    except ImportError:
        b18_lucifer = None
    MAKE.update(b18_lucifer.MAKE if b18_lucifer else {})
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(MAKE)
    for name in names:
        MAKE[name]("--look" in sys.argv)
