#!/usr/bin/env python3
"""Makes the ice of B18: the ribs of the giant's wings, the slabs heaved up round him, and icicles.

  tools/inferno/b18_ice.py    Run b18_giant.py first. Needs scikit-image, scipy, trimesh, fast-simplification and bpy

Writes art/models/inferno_b18_ice/*.glb. In the points' colors red is how open a place is and blue how thin the
ice is there, for game/props/inferno/b18_ice.gdshader.
"""
import sys
from pathlib import Path

import fast_simplification
import numpy as np
import trimesh
from scipy.ndimage import map_coordinates
from scipy.spatial import ConvexHull
from skimage.measure import marching_cubes

sys.path.insert(0, str(Path(__file__).parent))
from b18_giant import OUT as GIANT, lumps, openness, step

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/models/inferno_b18_ice"
rng = np.random.default_rng(18)


def write(name, p, f, thin, light=None, rays=48):
    mesh = trimesh.Trimesh(p, f, process=False)
    n = np.asarray(mesh.vertex_normals)
    light = openness(p, f, n, rays, 2.0) if light is None else light
    color = np.stack([light, light, thin, np.ones(len(p))], 1).clip(0, 1) * 255
    mesh.visual = trimesh.visual.ColorVisuals(mesh, vertex_colors=color.astype(np.uint8))
    OUT.mkdir(parents=True, exist_ok=True)
    mesh.export(OUT / f"{name}.glb", include_normals=True)
    print(name, len(f), "triangles", p.min(0).round(2), p.max(0).round(2))


def curve(points, n=14):
    """A smooth path through the points: x, y, z and thickness."""
    points = np.array(points, float)
    k = np.arange(len(points))
    from scipy.interpolate import CubicSpline
    return CubicSpline(k, points, bc_type="natural")(np.linspace(0, len(points) - 1, (len(points) - 1) * n + 1))


# The giant stands at 0, 0 with the ice at height 0 and faces +z. East is +x, where the last flights are in the way:
# that wing is broken low. The other still stands high in the shaft.
BONES = {
    "west": [
        [(-1.1, 3.7, -1.2, .62), (-2.3, 5.6, -2.6, .52), (-3.6, 8.1, -3.7, .46), (-4.3, 9.6, -4.1, .50)],
        [(-4.3, 9.6, -4.1, .46), (-4.5, 10.9, -4.2, .24), (-4.2, 12.3, -4.0, .09)],
        [(-4.3, 9.5, -4.1, .36), (-5.9, 8.3, -2.9, .27), (-6.6, 4.8, -1.2, .21), (-6.0, -.4, .3, .20)],
        [(-4.2, 9.4, -4.1, .36), (-5.9, 7.7, -4.5, .27), (-6.7, 4.0, -4.1, .21), (-6.5, -.4, -3.2, .20)],
        [(-4.1, 9.3, -4.1, .36), (-4.9, 7.3, -5.6, .27), (-5.3, 3.7, -6.4, .21), (-4.9, -.4, -6.3, .20)],
        [(-3.6, 8.2, -3.8, .34), (-3.2, 6.2, -5.1, .26), (-3.0, 4.2, -5.7, .17), (-2.95, 3.0, -5.9, .10)]],
    "east": [
        [(1.1, 3.7, -1.2, .60), (2.2, 5.2, -2.5, .50), (3.2, 6.3, -3.5, .46), (3.7, 6.6, -3.9, .48)],
        [(3.7, 6.6, -3.9, .42), (4.0, 7.6, -3.8, .28), (4.0, 8.5, -3.6, .14)],
        [(3.7, 6.5, -3.9, .36), (4.9, 5.2, -2.6, .27), (6.0, 2.8, -1.2, .21), (6.1, -.4, .0, .20)],
        [(3.7, 6.4, -3.9, .34), (4.5, 4.4, -4.5, .27), (5.9, 2.4, -4.4, .21), (6.4, -.4, -3.6, .20)],
        [(3.5, 6.4, -3.8, .34), (3.6, 4.9, -5.4, .26), (3.9, 2.4, -6.3, .21), (3.6, -.4, -6.3, .20)]]}
WEBS = {"west": [(2, 3, .02, .66), (3, 4, .02, .92), (4, 5, .02, .75)], "east": [(2, 3, .02, .60), (3, 4, .02, .88)]} # Between which bones, from where to where.


def wings(name):
    cell = 0.085
    bones = [curve(q) for q in BONES[name]]
    everything = np.concatenate(bones)
    lo, hi = everything[:, :3].min(0) - 1.0, everything[:, :3].max(0) + 1.0
    lo[1] = -0.6
    shape = np.ceil((hi - lo) / cell).astype(int)
    grid = np.stack(np.meshgrid(*[lo[k] + np.arange(shape[k]) * cell for k in range(3)], indexing="ij"), -1).reshape(-1, 3)
    warped = grid + 0.07 * np.stack([lumps(grid, 1.3, s) for s in (1, 2, 3)], 1)
    from scipy.spatial import cKDTree
    field = np.full(len(grid), 9.0)
    for path in bones:
        fine = np.stack([np.interp(np.linspace(0, len(path) - 1, len(path) * 5), np.arange(len(path)), path[:, k]) for k in range(4)], 1)
        far, near = cKDTree(fine[:, :3]).query(warped, distance_upper_bound=2.0)
        good = np.isfinite(far)
        d = np.full(len(grid), 9.0)
        r = fine[near[good], 3]
        # Knuckles every meter or so, as on a finger's bones.
        along = near[good] / len(fine) * len(path)
        d[good] = far[good] - r * 0.78 * (1.0 + 0.10 * np.cos(along * 0.45) ** 8)
        field = -np.log(np.exp(-9 * np.clip(field, -2, 9)) + np.exp(-9 * np.clip(d, -2, 9)) + 1e-30) / 9
    for a, c, begin, end in WEBS[name]: # What is left of the skin between them: thin and torn.
        t = np.linspace(begin, end, 70)
        pa = np.stack([np.interp(t * (len(bones[a]) - 1), np.arange(len(bones[a])), bones[a][:, k]) for k in range(3)], 1)
        pc = np.stack([np.interp(t * (len(bones[c]) - 1), np.arange(len(bones[c])), bones[c][:, k]) for k in range(3)], 1)
        u = np.linspace(0, 1, 40)
        sheet = pa[:, None] * (1 - u)[None, :, None] + pc[:, None] * u[None, :, None]
        sheet[:, :, 1] += 0.0
        inward = (sheet.reshape(-1, 3) * [1, 0, 1]).copy()
        inward /= np.maximum(np.linalg.norm(inward, axis=1, keepdims=True), 1e-6)
        points = sheet.reshape(-1, 3) - inward * (np.sin(np.pi * np.tile(u, len(t))) * 0.35)[:, None]
        torn = (np.repeat((t - begin) / (end - begin), len(u)) + 0.55 * np.abs(np.tile(u, len(t)) - .5) * -1 + 0.16 * lumps(points * [1, .3, 1], .38, 9)) < 0.60
        far, _ = cKDTree(points[torn]).query(grid, distance_upper_bound=0.6)
        d = np.where(np.isfinite(far), far - 0.075, 9.0)
        field = -np.log(np.exp(-14 * np.clip(field, -2, 9)) + np.exp(-14 * np.clip(d, -2, 9)) + 1e-30) / 14
    field += 0.03 * lumps(grid * [1, .28, 1], .22, 4) + 0.012 * lumps(grid, .16, 6)
    v, f, _, _ = marching_cubes(field.reshape(shape), 0.0, spacing=(cell,) * 3)
    p = v + lo
    mesh = trimesh.Trimesh(p, f[:, ::-1], process=False)
    if mesh.volume < 0:
        mesh.invert()
    mesh = trimesh.util.concatenate([q for q in mesh.split(only_watertight=False) if len(q.faces) > 400])
    q, g = fast_simplification.simplify(np.asarray(mesh.vertices, np.float32), np.asarray(mesh.faces, np.int32), target_count=min(26000, len(mesh.faces) - 1), agg=4)
    q, g = np.asarray(q, float), np.asarray(g)
    # How thick it is: the field at a point a little way in.
    n = np.asarray(trimesh.Trimesh(q, g, process=False).vertex_normals)
    deep = map_coordinates(field.reshape(shape), ((q - n * 0.22 - lo) / cell).T, order=1, mode="nearest")
    thin = np.clip(1.0 + deep / 0.16, 0, 1)
    # Icicles hang from whatever is above the ice.
    n = np.asarray(trimesh.Trimesh(q, g, process=False).vertex_normals)
    under = np.flatnonzero((n[:, 1] < -0.55) & (q[:, 1] > 1.6))
    r = np.random.default_rng(5)
    for at in q[r.choice(under, 90, replace=False)]:
        long = min(at[1] - .4, 0.25 + 1.7 * r.uniform() ** 3)
        rr = .025 + .035 * long
        ring = [(at[0] + rr * k * np.cos(a), at[1] + .08 - long * t, at[2] + rr * k * np.sin(a)) for t, k in ((0, 1.6), (.12, 1.), (.45, .62), (.75, .3)) for a in np.arange(5) * 1.2566]
        f = [t for k in range(3) for a in range(5) for t in ((k*5+a, k*5+(a+1)%5, k*5+5+a), (k*5+(a+1)%5, k*5+5+(a+1)%5, k*5+5+a))] + [(15 + a, 15 + (a + 1) % 5, 20) for a in range(5)]
        g = np.concatenate([g, np.array(f) + len(q)])
        q = np.concatenate([q, ring, [(at[0], at[1] + .08 - long, at[2])]])
        thin = np.concatenate([thin, np.repeat([.4, .6, .8, .95], 5), [1.0]])
    write("wing_" + name, q, g, thin)


def block(size, at, turned, seed, chips=9):
    """A broken slab: a box with corners knocked off."""
    r = np.random.default_rng(seed)
    points = r.uniform(-1, 1, (60, 3))
    k = np.abs(points).max(1, keepdims=True)
    points = points / k * r.uniform(0.82, 1.0, (60, 1)) * np.array(size) / 2
    points[:, 1] += points[:, 0] * r.uniform(-.25, .25)
    hull = ConvexHull(points)
    faces = hull.simplices.copy()
    tri = points[faces]
    out = np.einsum("ij,ij->i", np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), tri.mean(1))
    faces[out < 0] = faces[out < 0][:, ::-1]
    p = points[faces].reshape(-1, 3) # Every face flat.
    m = trimesh.transformations.euler_matrix(*np.radians(turned))[:3, :3]
    return p @ m.T + at, np.arange(len(p)).reshape(-1, 3)


def heap(name, blocks):
    ps, fs, n = [], [], 0
    for p, f in blocks:
        ps.append(p); fs.append(f + n); n += len(p)
    p, f = np.concatenate(ps), np.concatenate(fs)
    keep = p[f][:, :, 1].max(1) > -0.3
    f = f[keep]
    used, back = np.unique(f, return_inverse=True)
    p, f = p[used], back.reshape(-1, 3)
    height = np.clip(p[:, 1] / 1.6, 0, 1)
    write(name, p, f, 0.25 + 0.6 * height, rays=32)


def ridge():
    """Slabs that the giant pushed up where he goes into the ice."""
    skin = trimesh.load("/tmp/ts/giant_full.ply", process=False).vertices
    ring = np.asarray(skin)[np.abs(np.asarray(skin)[:, 1]) < 0.12][:, [0, 2]]
    blocks = []
    for i in range(74):
        a = 2 * np.pi * (i + rng.uniform(-.4, .4)) / 74
        way = np.array([np.sin(a), np.cos(a)])
        ahead = ring[(ring @ way) > 0]
        off = np.abs(ahead @ [way[1], -way[0]])
        near = ahead[off < 0.3]
        r = (near @ way).max() if len(near) else 2.0
        tall = rng.uniform(.35, 1.15) * (1.25 if abs(way[0]) > .8 else 1.0)
        out = r + rng.uniform(.0, .55)
        blocks.append(block((rng.uniform(.6, 1.5), rng.uniform(.14, .3), tall * 2), (way[0] * out, tall * .18, way[1] * out),
                            (rng.uniform(-75, -35), np.degrees(a) + rng.uniform(-28, 28), 0), 100 + i))
    for i in range(60): # Crumbs before them.
        a = rng.uniform(0, 2 * np.pi)
        way = np.array([np.sin(a), np.cos(a)])
        near = ring[(ring @ way > 0) & (np.abs(ring @ [way[1], -way[0]]) < .35)]
        r = ((near @ way).max() if len(near) else 2.0) + rng.uniform(.6, 1.5)
        s = rng.uniform(.10, .34)
        blocks.append(block((s * 1.4, s * .8, s), (way[0] * r, s * .2, way[1] * r), rng.uniform(-40, 40, 3) * [1, 9, 1], 300 + i))
    heap("ridge", blocks)


def heaps():
    """Smaller heaps for the walls, the pillars and what stands in the ice."""
    for k in range(3):
        blocks = []
        for i in range(16 + 4 * k):
            x, z = rng.normal(0, .55 + .25 * k), abs(rng.normal(0, .35))
            s = rng.uniform(.25, .85) * np.exp(-abs(x) * .5)
            blocks.append(block((s * 1.5, s * .34, s * 1.3), (x, s * .22, z), (rng.uniform(-70, -10), rng.uniform(-60, 60), rng.uniform(-15, 15)), 500 + 40 * k + i))
        heap(f"heap_{k + 1}", blocks)


def icicles(name, wide, count, longest, seed):
    """A row of icicles hanging down from height 0, along x."""
    r = np.random.default_rng(seed)
    ps, fs, thin, n = [], [], [], 0
    sides = 6
    # The ice they hang from.
    xs = np.linspace(-wide / 2, wide / 2, int(wide * 5))
    for x in xs:
        s = r.uniform(.10, .2)
        p, f = block((.34, s, .2), (x, -s * .4, 0), (0, 0, r.uniform(-8, 8)), int(r.integers(1 << 30)))
        ps.append(p); fs.append(f + n); n += len(p); thin.append(np.full(len(p), .35))
    swell = np.convolve(r.uniform(0, 1, 60), np.ones(5) / 5, "same")
    for i in range(count):
        x = r.uniform(-wide / 2, wide / 2)
        long = longest * (0.15 + 0.85 * r.uniform() ** 2) * (0.35 + 1.1 * swell[int((x / wide + .5) * 59)])
        wide_ = 0.018 + 0.05 * long
        z = r.uniform(-.07, .07)
        rows = 5
        t = np.linspace(0, 1, rows)
        ang = np.arange(sides) * 2 * np.pi / sides
        body = []
        for k, tk in enumerate(t[:-1]):
            rr = wide_ * (1 - tk) ** .8 * r.uniform(.85, 1.15) * (1.5 if k == 0 else 1)
            body += [(x + rr * np.cos(a), -long * tk, z + rr * np.sin(a)) for a in ang]
        body.append((x, -long, z))
        f = []
        for k in range(rows - 2):
            for a in range(sides):
                c = (a + 1) % sides
                q = k * sides
                f += [(q + a, q + c, q + sides + a), (q + c, q + sides + c, q + sides + a)]
        q = (rows - 2) * sides
        f += [(q + a, q + (a + 1) % sides, q + sides) for a in range(sides)]
        ps.append(np.array(body)); fs.append(np.array(f) + n); n += len(body)
        thin.append(np.concatenate([np.repeat(.45 + .5 * t[:-1], sides), [1.0]]))
    p, f = np.concatenate(ps), np.concatenate(fs)
    write(name, p, f, np.concatenate(thin), light=np.full(len(p), .95))


if __name__ == "__main__":
    for name in BONES:
        wings(name)
    ridge()
    heaps()
    icicles("icicles_long", 4.0, 46, 1.5, 1)
    icicles("icicles_short", 4.0, 60, .6, 2)
    icicles("icicles_bit", 1.0, 14, .45, 3)
