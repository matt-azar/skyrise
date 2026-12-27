"""Plate armor, crowns, helms and shields for the people of figures.py.

armor(pose) goes in a figure's "under", so that a cloak hangs over it and not through it. Every plate is a piece of its
own with a rolled lip and an edge that has thickness: the body's own skin is smoothed, cut where one plate ends and the
next begins, and each part is lifted off a little. knees, shoulders, crown, helm and the shields are shapes set on it.
Lengths are in meters of the figure, which stands about 1.75 m tall.
"""
import numpy as np
import trimesh

import body as bodies


def _bones(*starts):
    """How much each point of the base mesh belongs to bones whose names start so."""
    share = np.zeros(len(bodies.BASE))
    for bone, rows in bodies._WEIGHTS.items():
        if bone.startswith(starts):
            for i, w in rows:
                share[int(i)] += w
    return share


TRUNK = ("spine", "root", "pelvis", "breast", "clavicle", "shoulder")
LEGS = ("upperleg", "lowerleg")
ARMS = ("upperarm", "lowerarm")
FEET = ("foot", "toe")


def _cut(v, f, along, level, near=0.0008):
    """Cuts triangles in two where column `along` of their points passes `level`. The points can have any number of
    columns. A point as good as on the line is taken to be on it, or there would be slivers beside it."""
    off = v[:, along] - level
    side = np.sign(np.where(np.abs(off) < near, 0, off)).astype(int)
    of = side[f]
    crossed = (of.min(1) < 0) & (of.max(1) > 0)
    if not crossed.any():
        return v, f
    some, of = f[crossed], of[crossed]
    touched = (of == 0).any(1)
    # The point that is alone on its side comes first. Where one is on the line, that one does.
    first = np.where(touched, np.argmax(of == 0, 1), np.argmax(of == -np.sign(of.sum(1))[:, None], 1))
    some = np.stack([some[np.arange(len(some)), (first + k) % 3] for k in range(3)], 1)
    a, b = some[~touched], some[touched]
    edges = np.sort(np.concatenate([a[:, [0, 1]], a[:, [0, 2]], b[:, [1, 2]]]), 1)
    edges, back = np.unique(edges, axis=0, return_inverse=True)
    one, two = v[edges[:, 0]], v[edges[:, 1]]
    t = (level - one[:, along]) / (two[:, along] - one[:, along])
    new = one + (two - one) * t[:, None]
    new[:, along] = level
    back = back.ravel() + len(v)
    p, q, m = back[:len(a)], back[len(a):2 * len(a)], back[2 * len(a):]
    return np.concatenate([v, new]), np.concatenate([f[~crossed], np.stack([a[:, 0], p, q], 1), np.stack([p, a[:, 1], a[:, 2]], 1), np.stack([p, a[:, 2], q], 1),
                                                     np.stack([b[:, 0], b[:, 1], m], 1), np.stack([b[:, 0], m, b[:, 2]], 1)])


def _border(f):
    """The edges that only one face has, in the direction of that face."""
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    _, back, count = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
    return e[count[back.ravel()] == 1]


def _plates(posed, rest, f, along, levels, thick, smooth, ridge=None, first=None, last=None):
    """The patch as plates. `along` says for each point how far down the limb it is, and `levels` where a plate ends.
    Nothing is left before `first` or after `last`, so that the opening at a neck or a wrist is even."""
    used, back = np.unique(f, return_inverse=True)
    mesh = trimesh.Trimesh(posed[used], back.reshape(-1, 3), process=False)
    trimesh.smoothing.filter_taubin(mesh, iterations=smooth)
    v, f = np.column_stack([mesh.vertices, along[used], rest[used]]), mesh.faces
    v, f = trimesh.remesh.subdivide(v, f)[:2]
    mesh = trimesh.Trimesh(v[:, :3], f, process=False)
    trimesh.smoothing.filter_taubin(mesh, iterations=12)
    v = np.column_stack([mesh.vertices, mesh.vertex_normals, v[:, 3:]])
    a = 6
    for edge, side in ((first, 1), (last, -1)):
        if edge is not None:
            v, f = _cut(v, f, a, edge)
            f = f[(v[:, a][f].mean(1) - edge) * side > 0]
            v, f = (lambda some, back: (v[some], back.reshape(-1, 3)))(*np.unique(f, return_inverse=True))
    ends = [e for e in levels if v[:, a].min() + 0.015 < e < v[:, a].max() - 0.01] + [v[:, a].max()]
    for end in ends:
        for back_ in (0.0, 0.010):
            v, f = _cut(v, f, a, end - back_)
    middle = v[:, a][f].mean(1)
    which = np.searchsorted(np.array(ends[:-1]), middle)
    parts, low = [], v[:, a].min()
    for i, end in enumerate(ends):
        some, back = np.unique(f[which == i], return_inverse=True)
        if len(some) < 12:
            continue
        faces, w = back.reshape(-1, 3), v[some]
        t = np.clip((w[:, a] - low) / max(end - low, 1e-6), 0, 1)
        off = end - w[:, a]
        lift = thick * (0.55 + 0.6 * t) + thick * 0.3 * np.clip(1 - off / 0.009, 0, 1)
        if ridge is not None:
            lift = lift + ridge(w[:, 7:])
        n = w[:, 3:6] / np.maximum(np.linalg.norm(w[:, 3:6], axis=1, keepdims=True), 1e-9)
        top = w[:, :3] + n * lift[:, None]
        edge = _border(faces)
        round_, back = np.unique(edge, return_inverse=True)
        inner = back.reshape(-1, 2) + len(top)
        wall = np.concatenate([np.stack([edge[:, 1], edge[:, 0], inner[:, 0]], 1), np.stack([edge[:, 1], inner[:, 0], inner[:, 1]], 1)])
        parts.append(trimesh.Trimesh(np.concatenate([top, w[round_, :3] - n[round_] * 0.004]), np.concatenate([faces, wall]), process=False))
        low = end
    return parts


def _sabaton(posed, rest, share):
    """A shoe of plates: a hull round each length of the foot."""
    parts = []
    for side in (1, -1):
        mine = (share > 0.5) & (rest[:, 0] * side > 0)
        p, z = posed[mine], rest[mine][:, 2]
        z = (z - z.min()) / (z.max() - z.min())
        for low, high, out in ((-0.1, 0.45, 0.012), (0.36, 0.62, 0.0105), (0.55, 0.78, 0.009), (0.71, 1.1, 0.0075)):
            hull = trimesh.convex.convex_hull(p[(z > low) & (z < high)])
            for _ in range(3):
                hull = hull.subdivide()
            trimesh.smoothing.filter_taubin(hull, iterations=20)
            hull.vertices = hull.vertices + hull.vertex_normals * out
            parts.append(hull)
    return parts


def spun(outline, n=96, wide=(1, 1)):
    """An outline of (radius, height), upward on the outside, turned round the Y axis."""
    outline = np.array(outline, float)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    p = np.stack([np.outer(np.sin(a), outline[:, 0]) * wide[0], np.tile(outline[:, 1], (n, 1)), np.outer(np.cos(a), outline[:, 0]) * wide[1]], -1).reshape(-1, 3)
    m = len(outline)
    i, k = (g.ravel() for g in np.meshgrid(np.arange(n), np.arange(m - 1), indexing="ij"))
    a_, b, c, d = i * m + k, (i + 1) % n * m + k, (i + 1) % n * m + k + 1, i * m + k + 1
    mesh = trimesh.Trimesh(p, np.concatenate([np.stack([a_, b, c], 1), np.stack([a_, c, d], 1)]), process=True)
    mesh.update_faces(mesh.nondegenerate_faces())
    return mesh


def _dome(high=1.0, lip=0.05):
    """A cup with a rolled rim, one wide at the bottom."""
    t = np.linspace(0, np.pi / 2, 14)
    outside = [(np.cos(x), np.sin(x) * high) for x in t]
    outside[-1] = (0.0, high)
    return [(0.90, -0.05), (0.98, -0.065), (1.0 + lip, -0.045), (1.0 + lip * 1.3, 0.0), (1.0 + lip, 0.045)] + [(c, s + 0.06) for c, s in outside[1:]]


def _along(y):
    """Turns +Y to a way."""
    return bodies._onto(np.array([0.0, 1, 0]), np.asarray(y, float) / np.linalg.norm(y))


def _knees(at):
    parts = []
    for mark in (".L", ".R"):
        knee, hip, ankle = at["lowerleg01" + mark], at["upperleg01" + mark], at["foot" + mark]
        up, down = (hip - knee) / np.linalg.norm(hip - knee), (ankle - knee) / np.linalg.norm(ankle - knee)
        ahead = -(up + down)
        if np.linalg.norm(ahead) < 0.2:
            continue
        ahead /= np.linalg.norm(ahead)
        cap = spun([(r, h) for r, h in _dome(0.75, 0.06)], 64)
        cap.vertices = cap.vertices * [0.068, 0.052, 0.074] @ _along(ahead).T + knee + ahead * 0.032
        parts.append(cap)
    return parts


def armor(pose, legs=True):
    """The whole harness on the posed body, for "under"."""
    def make(body):
        was, turns = {name: at.copy() for name, at in body.at.items()}, body.turned
        posed = body.pose(pose)
        posed = posed + (was["root"] - body.at["root"])
        body.at, body.turned = was, turns
        rest, ids, parts = body.rest, bodies.triangles("body"), []
        patch = lambda share: ids[(share[ids] > 0.3).all(1)] # They lap where the limbs begin.
        hip, shoulder = body.head("upperleg01.L")[1], body.head("upperarm01.L")[1]
        waist = hip + 0.36 * (shoulder - hip)
        chest = lambda r: 0.012 * np.exp(-(r[:, 0] / 0.022) ** 2) * (r[:, 2] > 0.03) * np.clip((r[:, 1] - waist) / 0.05, 0, 1)
        parts += _plates(posed, rest, patch(_bones(*TRUNK)), -rest[:, 1], [-waist, -waist + 0.055, -waist + 0.11, -waist + 0.165], 0.014, 60, chest, -body.head("neck01")[1] - 0.012)
        limbs = _bones(*TRUNK)
        if legs:
            share, feet = _bones(*LEGS), _bones(*FEET)
            limbs = limbs + share + feet
            knee = body.head("lowerleg01.L")[1]
            parts += _plates(posed, rest, patch(share), -rest[:, 1], [-hip + 0.10, -hip + 0.15, -knee - 0.075, -knee - 0.03, -knee + 0.03, -knee + 0.075], 0.011, 25, last=-body.head("foot.L")[1] - 0.004)
            parts += _sabaton(posed, rest, feet) + _knees(was)
        share = _bones(*ARMS)
        limbs = limbs + share
        start, elbow, wrist = (body.head(bone + ".L") for bone in ("upperarm01", "lowerarm01", "wrist"))
        way = (wrist - start) / np.linalg.norm(wrist - start)
        far = (rest * np.where(rest[:, :1] < 0, [-1, 1, 1], [1, 1, 1]) - start) @ way
        bend = (elbow - start) @ way
        parts += _plates(posed, rest, patch(share), far, [bend - 0.12, bend - 0.055, bend - 0.018, bend + 0.018, bend + 0.055], 0.0095, 25, last=(wrist - start) @ way - 0.012)
        whole = trimesh.util.concatenate(parts)
        whole.vertices[:, 1] = np.maximum(whole.vertices[:, 1], 0.003)
        whole.metadata["plate"] = limbs > 0.6 # Which points of the body it hides.
        smooth = trimesh.Trimesh(posed, ids, process=False)
        smooth.remove_unreferenced_vertices()
        trimesh.smoothing.filter_taubin(smooth, iterations=10)
        smooth.vertices = smooth.vertices + smooth.vertex_normals * 0.017
        whole.metadata["bears"] = smooth # Cloth lies on this. Between plates it would be caught.
        return whole
    return make


def shoulders(body):
    """A domed plate on each shoulder, in three laps."""
    parts = []
    for mark, side in ((".L", 1), (".R", -1)):
        head, tail = body.head("upperarm01" + mark), body.head("lowerarm01" + mark)
        way = (tail - head) / np.linalg.norm(tail - head)
        for r, low in ((0.080, 0.088), (0.089, 0.047), (0.097, 0.0)):
            cup = spun(_dome(0.95), 80)
            p = cup.vertices * [r * 1.02, r * 0.95, r * 1.2]
            p = p @ _along([side * 0.55, 0.85, 0.0]).T
            cup.vertices = placed(body, "upperarm01" + mark, head + way * (0.02 + low) + p + [0, 0.004, 0])
            parts.append(cup)
    whole = trimesh.util.concatenate(parts)
    whole.metadata["plate"] = None
    whole.metadata["bears"] = trimesh.util.concatenate([trimesh.convex.convex_hull(trimesh.util.concatenate(parts[n:n + 3])).subdivide().subdivide() for n in (0, 3)])
    return whole


def placed(body, joint, points):
    """Points of the unposed body, moved along with a joint."""
    return (points - body.head(joint)) @ body.turned[joint].T + body.at[joint]


def skull(body):
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    some = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    return top, (some.min(0) + some.max(0)) / 2


_ring = None


def _crown():
    """A band with pearls and stones, and eight leaves of three lobes. Round the Y axis, its foot at 0 and 1 wide."""
    global _ring
    if _ring is not None:
        return _ring
    from skimage.measure import marching_cubes
    cell, period = 0.0011, 0.080
    x, y, z = np.meshgrid(np.arange(-period / 2 - 2 * cell, period / 2 + 2 * cell, cell), np.arange(-0.005, 0.105, cell), np.arange(-0.007, 0.013, cell), indexing="ij")
    def lump(cx, cy, rx, ry, rz, cz=0.0):
        k = np.sqrt(((np.abs(x) - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2)
        return (k - 1) * min(rx, ry, rz)
    def bar(cy, half, deep):
        return np.maximum(np.abs(y - cy) - half, np.abs(z) - deep)
    join = lambda a, b, k=0.003: np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
    solid = bar(0.017, 0.015, 0.0025)
    for cy in (0.003, 0.031): # Rolled edges.
        solid = join(solid, np.hypot(y - cy, z) - 0.0042)
    stem = np.maximum(np.maximum(np.abs(x) - 0.0065 - 0.02 * np.clip(0.045 - y, 0, 1), np.abs(z) - 0.0022), np.maximum(0.03 - y, y - 0.075))
    leaf = join(stem, lump(0, 0.081, 0.0095, 0.018, 0.0042))
    leaf = join(leaf, lump(0.0145, 0.066, 0.0105, 0.0085, 0.0038))
    small = join(np.maximum(np.maximum(np.abs(period / 2 - np.abs(x)) - 0.0025, np.abs(z) - 0.002), np.maximum(0.03 - y, y - 0.048)), lump(period / 2, 0.052, 0.0065, 0.0065, 0.0055))
    solid = join(join(solid, leaf), small)
    solid = join(solid, lump(0, 0.017, 0.0085, 0.0085, 0.0055, 0.003), 0.0015) # A stone,
    for c in (0.0165, 0.0275): # and pearls beside it.
        solid = join(solid, lump(c, 0.017, 0.0036, 0.0036, 0.0036, 0.003), 0.001)
    v, f, _, _ = marching_cubes(solid, 0.0)
    v = v * cell + [x[0, 0, 0], y[0, 0, 0], z[0, 0, 0]]
    whole = []
    for i in range(8):
        a = (i + v[:, 0] / period) * np.pi / 4
        out = 1 + v[:, 2] / 0.1 + 0.9 * np.clip(v[:, 1] - 0.03, 0, 1) ** 1.2
        whole.append(trimesh.Trimesh(np.stack([np.sin(a) * out, v[:, 1], np.cos(a) * out], 1), f[:, ::-1], process=False))
    _ring = trimesh.util.concatenate(whole)
    if trimesh.triangles.mass_properties(_ring.triangles).volume < 0:
        _ring.invert()
    # Thinned as if it were unrolled, once for all who wear one.
    _ring = _ring.simplify_quadric_decimation(face_count=15000)
    return _ring


def crown(body):
    """On the head, a little too large."""
    top, middle = skull(body)
    ring = _crown().copy()
    return trimesh.Trimesh(placed(body, "head", ring.vertices * [0.102, 1.0, 0.123] + [middle[0], top - 0.092, middle[2]]), ring.faces, process=False)


def crown_held(at, tilt=0.0):
    a = np.radians(tilt)
    lean = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    def make(body):
        ring = _crown().copy()
        return trimesh.Trimesh(ring.vertices * [0.1, 1.05, 0.112] @ lean.T + at(body), ring.faces, process=False)
    return make


def helm(body):
    """A pointed helm with a band, four ribs and a plate over the nose."""
    top, middle = skull(body)
    outline = [(1.05, -0.118), (1.12, -0.119), (1.17, -0.115), (1.18, -0.108), (1.18, -0.090), (1.16, -0.084), (1.10, -0.082), (1.095, -0.065), (1.075, -0.045), (1.04, -0.022), (0.985, 0.0), (0.90, 0.020),
               (0.79, 0.037), (0.65, 0.053), (0.49, 0.067), (0.33, 0.079), (0.18, 0.090), (0.075, 0.099), (0.05, 0.106), (0.062, 0.114), (0.05, 0.122), (0.0, 0.126)]
    dome = spun(outline, 160, (0.088, 0.108))
    a = np.arctan2(dome.vertices[:, 0] / 0.088, dome.vertices[:, 2] / 0.108)
    rib = np.clip((np.abs(np.cos(a * 2)) - 0.985) / 0.012, 0, 1) * (dome.vertices[:, 1] > -0.083)
    dome.vertices[:, [0, 2]] *= (1 + 0.055 * rib)[:, None]
    parts = [dome]
    for i in range(24): # Rivets round the band.
        stud = trimesh.creation.icosphere(1, 0.0042)
        w = 2 * np.pi * (i + 0.5) / 24
        stud.vertices += [np.sin(w) * 0.088 * 1.185, -0.099, np.cos(w) * 0.108 * 1.185]
        parts.append(stud)
    nose = spun([(0.0, -0.105), (0.6, -0.103), (0.95, -0.09), (0.8, -0.05), (0.72, 0.0), (0.0, 0.004)], 24, (0.016, 0.006))
    nose.vertices += [0, -0.09, 0.129]
    whole = trimesh.util.concatenate(parts + [nose])
    whole.vertices = placed(body, "head", whole.vertices + [middle[0], top, middle[2]])
    return whole


def shield(round_=True):
    """Face along +Z, its middle at 0. The points lie along its ribs and rim, so that these stay sharp."""
    n = 192
    r = np.array([0, 0.04, 0.08, 0.12, 0.155, 0.19, 0.23, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.86, 0.885, 0.90, 0.92, 0.945, 0.97, 0.99, 1.0])
    a = np.arange(n) * 2 * np.pi / n
    x, y = np.outer(r, np.cos(a)).ravel(), np.outer(r, np.sin(a)).ravel()
    far = np.repeat(r, n)
    bulge = np.sqrt(np.clip(1 - far ** 2, 0, 1))
    rim = np.clip(1 - np.abs(far - 0.945) / 0.05, 0, 1) ** 0.5
    if round_:
        rib = np.clip((np.abs(np.cos(np.tile(a, len(r)) * 4)) - 0.975) / 0.02, 0, 1) * (far < 0.885) * (far > 0.15)
        boss = np.sqrt(np.clip(1 - (far / 0.17) ** 2, 0, 1))
        front = np.column_stack([x * 0.36, y * 0.36, 0.085 * bulge + 0.045 * boss + 0.016 * rim + 0.007 * rib])
    else:
        taper = np.where(y < 0, np.sqrt(np.clip(1 + y * 0.92, 0, 1)), 1)
        ridge = 0.016 * np.clip(1.3 - np.abs(x) / 0.05, 0, 1) + 0.014 * np.clip(1.3 - np.abs(y) / 0.05, 0, 1)
        front = np.column_stack([x * 0.27 * taper, np.where(y < 0, y * 0.72, y * 0.3), 0.1 * bulge * (1 - x * x) + ridge * (far < 0.9) + 0.016 * rim])
    count = len(front)
    back = front * [0.985, 0.985, 1] - [0, 0, 0.022]
    k, i = (g.ravel() for g in np.meshgrid(np.arange(len(r) - 1), np.arange(n), indexing="ij"))
    p, q, s, t = k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i
    faces = np.concatenate([np.stack([p, t, s], 1), np.stack([p, s, q], 1)])
    last = (len(r) - 1) * n + np.arange(n)
    after = (len(r) - 1) * n + (np.arange(n) + 1) % n
    faces = np.concatenate([faces, faces[:, ::-1] + count, np.stack([last, last + count, after + count], 1), np.stack([last, after + count, after], 1)])
    mesh = trimesh.Trimesh(np.concatenate([front, back]), faces, process=True)
    mesh.update_faces(mesh.nondegenerate_faces())
    return mesh
