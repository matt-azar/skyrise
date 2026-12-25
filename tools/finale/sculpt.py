"""What figures.py does to a posed body to make it a sculpture: skin with muscles, ribs, veins and wrinkles, eyes, hair and
beards of carved locks, points that know how much light they get, and thinning that spares the face and hands."""
import functools

import numba
import numpy as np
import trimesh
from scipy.sparse import coo_matrix, csr_matrix, diags
from scipy.spatial import cKDTree

from body import _WEIGHTS, BASE, _target, triangles


# ---- Surfaces

@functools.cache
def finer(*groups):
    """How to divide the body's triangles once more: a matrix that makes the new points of the old ones, and the new triangles."""
    f = triangles(*groups)
    used = np.unique(f)
    f = np.searchsorted(used, f)
    n = len(used)
    edges = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1)
    across = np.concatenate([f[:, 2], f[:, 0], f[:, 1]])
    each, which, count = np.unique(edges, axis=0, return_inverse=True, return_counts=True)
    which = which.ravel()
    rim = count == 1
    m = len(each)
    rows, columns, values = [], [], []
    def put(r, c, v):
        rows.append(np.asarray(r)); columns.append(np.asarray(c)); values.append(np.broadcast_to(v, len(rows[-1])).astype(float))
    for k in (0, 1):
        put(n + np.arange(m), each[:, k], np.where(rim, 0.5, 0.375))
    inner = ~rim[which]
    put(n + which[inner], across[inner], 0.125)
    # The old points move toward their neighbors, on a rim only along it.
    around = np.bincount(each.ravel(), minlength=n)
    on_rim = np.zeros(n, bool)
    on_rim[each[rim].ravel()] = True
    beta = (0.625 - (0.375 + 0.25 * np.cos(2 * np.pi / np.maximum(around, 3))) ** 2) / np.maximum(around, 1)
    put(np.arange(n), np.arange(n), np.where(on_rim, 0.75, 1 - beta * around))
    for a, b in ((0, 1), (1, 0)):
        mine, other = each[:, a], each[:, b]
        put(mine, other, np.where(on_rim[mine], np.where(rim, 0.125, 0.0), beta[mine]))
    grow = csr_matrix((np.concatenate(values), (np.concatenate(rows), np.concatenate(columns))), (n + m, n))
    e = which.reshape(3, -1).T + n
    faces = np.concatenate([np.stack([f[:, 0], e[:, 0], e[:, 2]], 1), np.stack([f[:, 1], e[:, 1], e[:, 0]], 1), np.stack([f[:, 2], e[:, 2], e[:, 1]], 1), e])
    return used, grow, faces


def _neighbors(faces, n):
    i = faces[:, [0, 1, 1, 2, 2, 0]].ravel()
    j = faces[:, [1, 0, 2, 1, 0, 2]].ravel()
    a = coo_matrix((np.ones(len(i)), (i, j)), (n, n)).tocsr()
    a.data[:] = 1
    return diags(1 / np.maximum(np.asarray(a.sum(1)).ravel(), 1)) @ a


def normals_of(p, faces):
    n = np.cross(p[faces[:, 1]] - p[faces[:, 0]], p[faces[:, 2]] - p[faces[:, 0]])
    total = np.stack([np.bincount(faces.ravel(), np.repeat(n[:, k], 3), len(p)) for k in range(3)], 1)
    return total / np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-12)


def sharpen(p, faces, amounts, most=0.004):
    """Makes every form a little stronger than it is, as a sculptor does. `amounts` holds pairs: over how many rounds of
    smoothing, and how strongly, as a number or one for each point."""
    near = _neighbors(faces, len(p))
    normal = normals_of(p, faces)
    soft, done, push = p.copy(), 0, np.zeros(len(p))
    for rounds, strong in amounts:
        for _ in range(rounds - done):
            soft += 0.6 * (near @ soft - soft)
        done = rounds
        push = push + ((p - soft) * normal).sum(1) * strong
    return p + normal * (np.tanh(push / most) * most)[:, None]


@functools.cache
def _noise(seed, size=48):
    return np.random.default_rng(seed).random((size, size, size))


def noise(p, seed=0):
    """Soft noise from -1 to 1."""
    v = _noise(seed)
    n = len(v)
    i = np.floor(p).astype(int)
    f = p - i
    f = f * f * (3 - 2 * f)
    total = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                total = total + w * v[(i[:, 0] + dx) % n, (i[:, 1] + dy) % n, (i[:, 2] + dz) % n]
    return total * 2 - 1


def lump(x, at, wide):
    return np.exp(-((x - at) / wide) ** 2)


@functools.cache
def _parts():
    """How much each point of the body belongs to its brows, ears, lips and so on, found from the shapes that move them."""
    result = {}
    for name, targets in {"brow": ("eyebrows/eyebrows-trans-up",), "ear": ("ears/l-ear-scale-incr", "ears/r-ear-scale-incr"), "lip": ("mouth/mouth-lowerlip-volume-incr", "mouth/mouth-upperlip-volume-incr")}.items():
        much = np.zeros(len(BASE))
        for target in targets:
            which, move = _target(target)
            much[which] = np.maximum(much[which], np.linalg.norm(move, axis=1))
        result[name] = much / much.max()
    # An ear is whatever moves with it, close to its middle.
    side = (result["ear"] > 0) & (BASE[:, 0] > 0)
    middle = BASE[side].mean(0)
    result["ear"] = np.where(np.linalg.norm(np.abs(BASE * [1, 0, 0]) + BASE * [0, 1, 1] - middle, axis=1) < 0.36, 1.0, 0.0)
    return result


def skin(body, posed, how):
    """The body's skin, divided once more and worked over. It keeps the place each point has on the standing body in .rest."""
    used, grow, faces = finer("body")
    p, rest = grow @ posed[used], grow @ body.rest[used]
    y = rest[:, 1] / body.height * 1.76
    x, z = rest[:, 0], rest[:, 2]
    eye = body.head("eye.L")
    is_head = np.clip((rest[:, 1] - body.head("neck03")[1]) / 0.03, 0, 1) * (np.abs(x) < 0.12)
    digits = np.zeros(len(posed))
    for bone, rows in _WEIGHTS.items():
        if bone.startswith(("finger", "toe", "metacarpal")) and rows:
            digits[[int(r[0]) for r in rows]] += [r[1] for r in rows]
    digits = grow @ digits[used]
    firm = 0.55 + 0.6 * body.muscle + 0.4 * max(-body.weight, 0)
    lips = np.clip((grow @ _parts()["lip"][used]) * 4, 0, 1)
    soft = is_head * (0.2 if body.sex == "male" else 0.65)
    soft = np.maximum(soft, lips)
    p = sharpen(p, faces, ((4, 0.5 * (1 - soft)), (14, 0.9 * firm * (1 - 0.6 * np.maximum(is_head, lips)) * (1 - 0.6 * soft) * (1 - 0.7 * digits)), (50, 1.0 * firm * (1 - is_head) * (1 - digits))), 0.011)
    normal = normals_of(p, faces)
    out = np.zeros(len(p))
    lean = np.clip(0.35 - body.weight, 0, 1.2) * (1 if body.sex == "male" else 0.6)
    # Ribs fall forward from the spine, below the breast.
    trunk = (np.abs(x) < 0.19) & (y > 0.98) & (y < 1.42)
    around = np.abs(np.arctan2(x, z - 0.01))
    slope = y + 0.075 * np.clip(around / np.pi, 0, 1) * -1 + 0.03 * np.cos(around)
    ribs = np.sin((slope - 1.0) * 2 * np.pi / 0.034) * lump(y, 1.17, 0.085) * np.clip((around - 0.35) / 0.3, 0, 1) * np.clip((2.7 - around) / 0.4, 0, 1)
    out += trunk * ribs * 0.0030 * lean
    # Veins and cords on the arms, hands, feet and neck.
    limb = np.clip((np.abs(x) - 0.24) / 0.1, 0, 1) + np.clip((0.45 - y) / 0.2, 0, 1) * 0.8 + lump(y, 1.5, 0.05) * (np.abs(x) < 0.09) * 0.5
    drawn = noise(rest * [26, 26, 26] + 5, 3) * 0.7 + noise(rest * 58 + 9, 4) * 0.3
    vein = np.exp(-(drawn / 0.055) ** 2) * np.clip(noise(rest * 9, 5) * 1.6 + 0.35, 0, 1)
    out += limb * vein * 0.0011 * np.clip(body.muscle * 0.8 + body.old * 0.6 - 0.1 - max(body.weight, 0) * 0.6, 0, 1)
    # Wrinkles of the forehead, and loose skin in old age.
    brow_up = 1.0 if how.get("face") in ("fear", "grief", "weeping") else 0.35
    front = np.clip((z - eye[2] + 0.055) / 0.03, 0, 1) * is_head
    lines = np.sin((rest[:, 1] - eye[1] + 0.006 * np.cos(x * 55)) * 2 * np.pi / 0.0095 + noise(rest * 30, 6) * 0.9)
    out += front * lump(rest[:, 1], eye[1] + 0.052, 0.017) * lump(x, 0, 0.042) * np.minimum(lines, 0.3) * 0.0011 * np.clip(body.old * 1.1 + brow_up * 0.5 - 0.1, 0, 1)
    out += noise(rest * [70, 110, 70], 7) * 0.0009 * np.clip(body.old - 0.45, 0, 1) * (1 - digits)
    # Brows are combed ridges.
    brow = np.clip(((grow @ _parts()["brow"][used]) - 0.55) / 0.35, 0, 1) * front * np.clip((np.abs(x) - 0.006) / 0.006, 0, 1)
    hairs = np.sin(np.abs(x) * 900 + (rest[:, 1] - eye[1]) * 700 + noise(rest * 60, 8) * 2)
    thick = lump(rest[:, 1] - eye[1], 0.0225 - 0.10 * np.clip(np.abs(x) - 0.035, 0, 1), 0.0055)
    out += brow * thick * (0.0022 + 0.0011 * hairs) * (1.1 if body.sex == "male" else 0.6)
    p = p + normal * out[:, None]
    made = trimesh.Trimesh(p, faces, process=False)
    made.rest = rest
    return made


def eyes(body, posed):
    """Balls with a ring for the iris and a hole for the pupil, as Bernini drilled them."""
    parts = []
    for group in ("helper-l-eye", "helper-r-eye"):
        used, grow, faces = finer(group)
        rest = body.rest[used]
        middle = (rest.min(0) + rest.max(0)) / 2
        size = (rest.max(0) - rest.min(0))[1] / 2
        p, first = posed[used], rest
        ids = faces
        p, first = grow @ p, grow @ first
        for _ in range(1):
            first, more = trimesh.remesh.subdivide(first, ids)
            p, ids = trimesh.remesh.subdivide(p, ids)
        off = np.hypot(first[:, 0] - middle[0], first[:, 1] - middle[1]) / size
        front = first[:, 2] > middle[2]
        deep = front * (0.0021 * np.clip(1 - (off / 0.2) ** 4, 0, 1) + 0.0009 * lump(off, 0.47, 0.05))
        p = p - normals_of(p, ids) * deep[:, None]
        parts.append(trimesh.Trimesh(p, ids, process=False))
    return trimesh.util.concatenate(parts)


# ---- Hair

@numba.njit(cache=True)
def _fill(field, low, step, a, b, ra, rb, soft):
    """The union of many tapering bars, each melted a little into the next."""
    nx, ny, nz = field.shape
    for n in range(len(a)):
        reach = max(ra[n], rb[n]) + soft * 2 + step
        lo = np.minimum(a[n], b[n]) - reach
        hi = np.maximum(a[n], b[n]) + reach
        i0, i1 = max(0, int((lo[0] - low[0]) / step)), min(nx, int((hi[0] - low[0]) / step) + 2)
        j0, j1 = max(0, int((lo[1] - low[1]) / step)), min(ny, int((hi[1] - low[1]) / step) + 2)
        k0, k1 = max(0, int((lo[2] - low[2]) / step)), min(nz, int((hi[2] - low[2]) / step) + 2)
        d0, d1, d2 = b[n, 0] - a[n, 0], b[n, 1] - a[n, 1], b[n, 2] - a[n, 2]
        size = d0 * d0 + d1 * d1 + d2 * d2 + 1e-12
        for i in range(i0, i1):
            x = low[0] + i * step - a[n, 0]
            for j in range(j0, j1):
                y = low[1] + j * step - a[n, 1]
                for k in range(k0, k1):
                    z = low[2] + k * step - a[n, 2]
                    t = min(1.0, max(0.0, (x * d0 + y * d1 + z * d2) / size))
                    ex, ey, ez = x - t * d0, y - t * d1, z - t * d2
                    d = np.sqrt(ex * ex + ey * ey + ez * ez) - (ra[n] + (rb[n] - ra[n]) * t)
                    was = field[i, j, k]
                    h = max(soft - abs(was - d), 0.0) / soft
                    field[i, j, k] = min(was, d) - h * h * soft * 0.25


# How long the locks are, how thick, how they wave, how much they fall and stand off, and how many there are.
STYLES = {
    "short": {"long": 0.055, "thick": 0.0068, "wave": 0.25, "fall": 0.25, "many": 330},
    "cropped": {"long": 0.024, "thick": 0.0050, "wave": 0.2, "fall": 0.1, "many": 520},
    "curly": {"long": 0.062, "thick": 0.0062, "wave": 1.5, "fall": 0.1, "many": 380},
    "long": {"long": 0.25, "thick": 0.0064, "wave": 0.5, "fall": 0.8, "many": 400},
    "loose": {"long": 0.34, "thick": 0.0062, "wave": 0.75, "fall": 0.8, "many": 430},
    "wild": {"long": 0.13, "thick": 0.0082, "wave": 1.3, "fall": 0.3, "many": 260},
    "bun": {"long": 0.15, "thick": 0.0068, "wave": 0.15, "fall": 0.0, "many": 300},
    "bald": {"long": 0.05, "thick": 0.0058, "wave": 0.4, "fall": 0.35, "many": 230},
    "tonsure": {"long": 0.045, "thick": 0.0062, "wave": 0.4, "fall": 0.35, "many": 330},
}


def choose(how, body, seed):
    """The hair and beard of somebody, where the entry leaves them open."""
    dice = np.random.default_rng(seed + 77)
    hair, beard = how.get("hair"), how.get("beard")
    man = body.sex == "male"
    if hair is None:
        hair = dice.choice(["bald", "cropped", "short", "curly", "wild", False], p=[0.24, 0.22, 0.22, 0.12, 0.08, 0.12]) if man else dice.choice(["loose", "long", "wild", "bun", "cropped"], p=[0.35, 0.25, 0.2, 0.1, 0.1])
    elif hair is True:
        hair = dice.choice(["short", "curly", "long", "cropped", "wild"], p=[0.34, 0.27, 0.2, 0.09, 0.1]) if man else dice.choice(["loose", "bun", "long"], p=[0.45, 0.3, 0.25])
    hair = False if hair in (False, "False", "shorn") else str(hair)
    if beard is None:
        beard = bool(man and dice.random() < 0.3 + 0.55 * body.old)
    if beard is True:
        beard = dice.uniform(0.012, 0.03) if body.old < 0.45 else dice.uniform(0.03, 0.11)
    return hair, beard


def locks(body, surface, style, beard, seed, wall=None, wind=None, rest=None, step=0.0021):
    """Hair and beard as one carved mass. `surface` is the skin with .rest, and `wall` what the locks lie on besides."""
    dice = np.random.default_rng(seed + 5)
    p, rest = surface.vertices, surface.rest
    normal = normals_of(p, surface.faces)
    used, grow, _ = finer("body")
    ear, lip = grow @ _parts()["ear"][used], grow @ _parts()["lip"][used]
    head = body.turned["head"]
    left = body.head("eye.L")
    top = rest[np.abs(rest[:, 0]) < 0.1][:, 1].max()
    unit = (top - left[1]) / 0.115 # Of this head.
    q = (rest - [0, left[1], left[2] - 0.085 * unit]) / unit # From between the ears.
    around = np.degrees(np.arctan2(np.abs(q[:, 0]), q[:, 2]))
    of_head = (np.abs(q[:, 0]) < 0.105) & (q[:, 1] > -0.13)
    starts, kinds = [], []
    low_line = np.interp(around, [0, 25, 42, 56, 68, 80, 92, 108, 125, 180], [0.064, 0.066, 0.058, 0.032, -0.004, -0.014, -0.004, -0.030, -0.050, -0.070])
    crown = np.array([0, 0.112, -0.035])
    if style:
        look = STYLES[style]
        if style == "bald":
            low_line = np.maximum(low_line, np.interp(around, [0, 60, 75], [1, 1, -1]))
        scalp = of_head & (q[:, 1] > low_line + 0.004 * np.sin(around * 0.5 + seed)) & (ear < 0.5)
        if style == "bald":
            scalp &= q[:, 1] < 0.045 + 0.012 * np.sin(around * 0.2)
        if style == "tonsure":
            scalp &= np.linalg.norm(q - [0, 0.112, -0.02], axis=1) > 0.075
        starts.append(_spread(p, np.flatnonzero(scalp), look["many"], dice))
        kinds.append(np.zeros(len(starts[-1]), int))
    if beard:
        mouth = body.rest[_target("mouth/mouth-lowerlip-volume-incr")[0]].mean(0)
        m = (rest - mouth) / unit
        line = np.interp(around, [0, 25, 50, 70, 85], [-0.004, 0.0, 0.012, 0.045, 0.06]) # From the corner of the mouth to the ear.
        chin = of_head & (around < 86) & (m[:, 1] < line) & (m[:, 1] > -0.085) & (lip < 0.03) & (normal @ head.T[1] < 2) & (ear < 0.5) & (q[:, 2] > -0.03)
        chin &= ~((np.abs(m[:, 0]) < 0.026) & (m[:, 1] > -0.009))
        chin &= rest[:, 1] > mouth[1] - 0.058 * unit
        above = of_head & (np.abs(m[:, 0]) < 0.036) & (m[:, 1] > 0.010) & (m[:, 1] < 0.022) & (lip < 0.05) & (q[:, 2] > 0.05)
        starts.append(_spread(p, np.flatnonzero(chin), 210, dice))
        kinds.append(np.ones(len(starts[-1]), int))
        starts.append(_spread(p, np.flatnonzero(above), 34, dice))
        kinds.append(np.full(len(starts[-1]), 2))
    starts, kinds = np.concatenate(starts), np.concatenate(kinds)
    if len(starts) == 0:
        return None
    n = len(starts)
    base = p[starts]
    out0, home = normal[starts], q[starts]
    solid = np.concatenate([p] + ([wall.vertices, wall.triangles_center] if wall is not None else []))
    solid_n = np.concatenate([normal] + ([wall.vertex_normals, wall.face_normals] if wall is not None else []))
    tree = cKDTree(solid)
    long, thick, wave, fall = np.zeros(n), np.zeros(n), np.zeros(n), np.zeros(n)
    hair = kinds == 0
    if style:
        long[hair], thick[hair], wave[hair], fall[hair] = look["long"], look["thick"], look["wave"], look["fall"]
        if style in ("long", "loose"): # What starts high falls as far down as the rest.
            long[hair] += np.clip(home[hair][:, 1], 0, 1) * 0.6
    chin, above = kinds == 1, kinds == 2
    if beard:
        long[chin] = 0.010 + beard * (0.45 + 0.55 * np.clip((30 - around[starts][chin]) / 30, 0, 1))
        long[above] = 0.026 + min(beard, 0.05) * 0.3
        thick[chin], thick[above] = 0.0050 + min(beard, 0.08) * 0.03, 0.0044
        wave[chin], wave[above] = 0.5, 0.2
        fall[chin], fall[above] = 0.7, 0.15
    long = long * dice.uniform(0.75, 1.15, n)
    thick = thick * dice.uniform(0.8, 1.2, n)
    down = np.array([0, -1.0, 0]) + (np.array(wind, float) * 0.12 if wind is not None else 0)
    # Which way they are combed: away from the crown, or from the parting, or back to a knot.
    away = home - crown
    away = away - out0 @ head * (away * (out0 @ head)).sum(1, keepdims=True)
    away /= np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6)
    side = np.sign(home[:, 0] + 0.012 * (1 if seed % 2 else -1))
    if style in ("long", "loose"):
        away = away * 0.35 + np.stack([side * 0.9, -0.1 + 0 * side, -0.55 + 0 * side], 1)
    if style == "short":
        away = away + np.stack([side * 0.55 * (home[:, 2] > 0.02), 0 * side, -0.25 * (home[:, 2] > 0.02)], 1)
    if style == "bun":
        away = np.array([0, 0.02, -0.125]) - home
    if style == "wild":
        away = away * 0.9 + out0 @ head * 0.4
    away[chin] = np.stack([home[chin][:, 0] * -2.0, np.full(chin.sum(), -0.8), np.full(chin.sum(), 0.35)], 1)
    away[above] = np.stack([np.sign(home[above][:, 0] + 1e-6) * 1.0, np.full(above.sum(), -0.55), np.full(above.sum(), 0.12)], 1)
    away /= np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6)
    comb = away @ head.T
    count = 14 if not style or STYLES[style]["long"] < 0.1 else 30
    turnover = dice.uniform(0, 2 * np.pi, n)
    if style in ("long", "loose", "short", "bun"): # Neighbors wave together.
        turnover = noise(home * 22 + seed % 13, 10) * 5 + dice.uniform(-0.5, 0.5, n)
    at, way = base + out0 * (thick * 0.2)[:, None], comb + out0 * (0.25 + 0.3 * (fall < 0.5) + 0.4 * (wave > 1))[:, None]
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    path = [at.copy()]
    lift = thick * dice.uniform(0.15, 1.0, n) # Some lie over others.
    for i in range(1, count):
        t = i / (count - 1)
        s = long / (count - 1)
        near, which = tree.query(at)
        o = solid_n[which]
        height = ((at - solid[which]) * o).sum(1)
        curl = np.cross(way, o)
        swing = np.cos(turnover + path_phase(i, s, wave, thick))
        bend = curl * (swing * wave * 0.55)[:, None] + o * (np.sin(turnover * 1.7 + path_phase(i, s, wave, thick) * 1.0) * np.maximum(wave - 0.6, 0) * 0.35)[:, None]
        pull = down * (fall * (0.25 + t))[:, None]
        way = way * 0.72 + comb * (0.34 * (1 - fall * t))[:, None] + pull * 0.5 + bend * 0.45 + noise(at * 38 + seed % 17, 9)[:, None] * curl * 0.12
        if style == "bun":
            knot = body.at["head"] + (head @ (np.array([0, 0.02, -0.125]) * unit + [0, left[1], left[2] - 0.085 * unit] - body.head("head")))
            way[hair] = way[hair] * 0.3 + (knot - at[hair]) / np.maximum(np.linalg.norm(knot - at[hair], axis=1, keepdims=True), 0.01) * 0.7
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
        at = at + way * s[:, None]
        near, which = tree.query(at)
        o = solid_n[which]
        height = ((at - solid[which]) * o).sum(1)
        want = lift + thick * 0.25
        low = (height < want) & (near < 0.05)
        at[low] += o[low] * (want - height)[low][:, None]
        # Short hair keeps to the head.
        high = (height > want + 0.012) & (near < 0.05) & (wave < 0.9) & ((fall < 0.5) | (which < len(p)))
        at[high] -= o[high] * ((height - want - 0.012)[high] * 0.5)[:, None]
        path.append(at.copy())
    path = np.stack(path, 1)
    # Each lock is three strands turned round one another, thin at the end.
    t = np.linspace(0, 1, count)
    body_r = np.interp(t, [0, 0.15, 0.55, 0.85, 1], [0.7, 1.0, 0.9, 0.5, 0.10])
    along = np.gradient(path, axis=1)
    along /= np.maximum(np.linalg.norm(along, axis=2, keepdims=True), 1e-9)
    a1 = np.cross(along, np.array([0.31, 0.2, 0.93]))
    a1 /= np.maximum(np.linalg.norm(a1, axis=2, keepdims=True), 1e-9)
    a2 = np.cross(along, a1)
    first, second, r1, r2 = [], [], [], []
    for strand in range(3):
        a = strand * 2 * np.pi / 3 + turnover[:, None] + t[None] * (long / 0.05)[:, None]
        r = thick[:, None] * body_r[None]
        line = path + (a1 * np.cos(a)[..., None] + a2 * np.sin(a)[..., None]) * (r * 0.62)[..., None]
        first.append(line[:, :-1].reshape(-1, 3)); second.append(line[:, 1:].reshape(-1, 3))
        r1.append((r[:, :-1] * 0.52).ravel()); r2.append((r[:, 1:] * 0.52).ravel())
    # What lies under them, so that no skin shows between.
    if style and style != "cropped":
        under = np.flatnonzero(scalp)
        first.append(p[under]); second.append(p[under] + normal[under] * 0.001); r1.append(np.full(len(under), 0.0036)); r2.append(np.full(len(under), 0.0036))
    if style == "bun":
        ring = np.linspace(0, 2 * np.pi, 25)
        for turn_, (r, off, fat) in enumerate(((0.026, 0.0, 0.0125), (0.015, 0.014, 0.012), (0.006, 0.024, 0.011))):
            loop = np.stack([np.cos(ring) * r, np.sin(ring) * r + 0.02, np.full(25, -0.125 - off) + 0.004 * np.sin(ring * 2 + turn_)], 1)
            for k in range(3):
                b = loop + np.stack([np.cos(ring * 4 + k * 2.1) * np.cos(ring), np.cos(ring * 4 + k * 2.1) * np.sin(ring), np.sin(ring * 4 + k * 2.1)], 1) * fat * 0.45
                b = body.at["head"] + (b * unit + [0, left[1], left[2] - 0.085 * unit] - body.head("head")) @ head.T
                first.append(b[:-1]); second.append(b[1:]); r1.append(np.full(24, fat * 0.62)); r2.append(np.full(24, fat * 0.62))
    first, second, r1, r2 = np.concatenate(first), np.concatenate(second), np.concatenate(r1), np.concatenate(r2)
    low = np.minimum(first, second).min(0) - 0.02
    size = np.maximum(first, second).max(0) + 0.02 - low
    step = max(step, (size.prod() / 9e6) ** (1 / 3))
    field = np.full(np.ceil(size / step).astype(int) + 1, 0.05, np.float32)
    _fill(field, low, step, first, second, r1, r2, 0.0016)
    from skimage.measure import marching_cubes
    v, f, _, _ = marching_cubes(field, 0.0, spacing=(step,) * 3)
    v = v + low
    f = f[:, ::-1]
    made = trimesh.Trimesh(v, f, process=False)
    if (made.triangles_center[:2000] * made.face_normals[:2000]).size and made.volume < 0:
        made.invert()
    # Leave out what is inside the head.
    dist, which = cKDTree(p).query(made.vertices)
    inside = ((made.vertices - p[which]) * normal[which]).sum(1) < -0.0015
    inside &= dist < 0.03
    made.update_faces(~inside[made.faces].all(1))
    parts = trimesh.graph.connected_components(made.face_adjacency, min_len=1, nodes=np.arange(len(made.faces)))
    keep = np.concatenate([c for c in parts if len(c) > 150]) if len(parts) else np.arange(len(made.faces))
    made.update_faces(np.isin(np.arange(len(made.faces)), keep))
    made.remove_unreferenced_vertices()
    if len(made.faces) > 60000:
        made = made.simplify_quadric_decimation(face_count=60000)
    return made


def path_phase(i, s, wave, thick):
    return i * s / np.maximum(0.012 + 0.03 / (0.4 + wave), 0.004) * 1.0


def _spread(p, ids, many, dice):
    """Points of a surface, evenly apart."""
    if len(ids) <= many:
        return ids
    picked = [ids[dice.integers(len(ids))]]
    far = np.linalg.norm(p[ids] - p[picked[0]], axis=1)
    order = dice.uniform(0.8, 1.2, len(ids))
    for _ in range(many - 1):
        k = (far * order).argmax()
        picked.append(ids[k])
        far = np.minimum(far, np.linalg.norm(p[ids] - p[ids[k]], axis=1))
    return np.array(picked)


# ---- Light

@numba.njit(cache=True)
def _depths(x, y, z, faces, size):
    seen = np.full((size, size), -1e9, np.float32)
    for n in range(len(faces)):
        a, b, c = faces[n]
        x0, x1, x2, y0, y1, y2 = x[a], x[b], x[c], y[a], y[b], y[c]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for j in range(max(0, int(np.ceil(min(y0, y1, y2)))), min(size - 1, int(max(y0, y1, y2))) + 1):
            for i in range(max(0, int(np.ceil(min(x0, x1, x2)))), min(size - 1, int(max(x0, x1, x2))) + 1):
                u = ((i - x0) * (y2 - y0) - (x2 - x0) * (j - y0)) / area
                v = ((x1 - x0) * (j - y0) - (i - x0) * (y1 - y0)) / area
                if u >= -0.001 and v >= -0.001 and u + v <= 1.001:
                    d = z[a] + u * (z[b] - z[a]) + v * (z[c] - z[a])
                    if d > seen[j, i]:
                        seen[j, i] = d
    return seen


@numba.njit(cache=True)
def _reached(x, y, z, seen, bias):
    size = len(seen)
    result = np.zeros(len(x), np.float32)
    for n in range(len(x)):
        i, j = int(x[n] + 0.5), int(y[n] + 0.5)
        if 0 <= i < size and 0 <= j < size:
            result[n] = 1.0 if z[n] > seen[j, i] - bias else 0.0
        else:
            result[n] = 1.0
    return result


def _ways(count):
    i = np.arange(count) + 0.5
    y = 1 - 2 * i / count
    a = i * np.pi * (3 - np.sqrt(5))
    r = np.sqrt(1 - y * y)
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], 1)


def daylight(points, normals, p, faces, size=560, count=72):
    """How much of its surroundings each point sees, from 0 to 1, and which way it is open."""
    low, high = p.min(0), p.max(0)
    middle, scale = (low + high) / 2, size * 0.98 / np.linalg.norm(high - low)
    total, share, way = np.zeros(len(points)), np.zeros(len(points)), np.zeros((len(points), 3))
    bias = 1.6 / scale + 0.002
    lifted = points + normals * (0.7 / scale + 0.0015)
    for d in _ways(count):
        a = np.cross(d, [0.3, 0.9, 0.2])
        a /= np.linalg.norm(a)
        b = np.cross(d, a)
        turn = np.stack([a, b, d], 1)
        q, m = (p - middle) @ turn, (lifted - middle) @ turn
        seen = _depths(q[:, 0] * scale + size / 2, q[:, 1] * scale + size / 2, q[:, 2], faces, size)
        see = _reached(m[:, 0] * scale + size / 2, m[:, 1] * scale + size / 2, m[:, 2], seen, bias)
        straight = np.maximum(normals @ d, 0)
        total += straight
        share += straight * see
        way += (see * np.clip(normals @ d + 0.15, 0, 1))[:, None] * d
    way = way / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    return share / np.maximum(total, 1e-6), way


def shape_of(p, faces, rounds=(3, 12), sizes=(0.0011, 0.0045)):
    """From -1 in hollows to 1 on edges, over a small and a larger distance."""
    near, normal = _neighbors(faces, len(p)), normals_of(p, faces)
    soft, done, result = p.copy(), 0, 0
    for r, size in zip(rounds, sizes):
        for _ in range(r - done):
            soft += 0.7 * (near @ soft - soft)
        done = r
        result = result + np.tanh(((p - soft) * normal).sum(1) / size) * 0.6
    return np.clip(near @ result, -1, 1)


# ---- Thinning

class Lens:
    """Swells the places that matter, so that thinning leaves more there, and shrinks them again."""

    def __init__(self, places):
        self.places = places # Middle, how wide, how many times larger.

    def eased(self, share):
        """The same with less of it."""
        return Lens([(middle, wide, 1 + (much - 1) * share) for middle, wide, much in self.places])

    @staticmethod
    def _bulge(r, wide, much):
        return np.where(r < wide, r * much, r + wide * (much - 1))

    def swell(self, p):
        p = p.copy()
        for middle, wide, much in self.places:
            off = p - middle
            r = np.linalg.norm(off, axis=1)
            p = middle + off * (self._bulge(r, wide, much) / np.maximum(r, 1e-9))[:, None]
        return p

    def shrink(self, p):
        p = p.copy()
        for middle, wide, much in reversed(self.places):
            off = p - middle
            r = np.linalg.norm(off, axis=1)
            back = np.where(r < wide * much, r / much, r - wide * (much - 1))
            p = middle + off * (back / np.maximum(r, 1e-9))[:, None]
        return p


# ---- Pictures

@numba.njit(cache=True)
def _paint(x, y, z, faces, size):
    seen = np.full((size, size), -1e9)
    which = np.full((size, size), -1, np.int64)
    share = np.zeros((size, size, 2))
    for n in range(len(faces)):
        a, b, c = faces[n]
        x0, x1, x2, y0, y1, y2 = x[a], x[b], x[c], y[a], y[b], y[c]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for j in range(max(0, int(np.ceil(min(y0, y1, y2)))), min(size - 1, int(max(y0, y1, y2))) + 1):
            for i in range(max(0, int(np.ceil(min(x0, x1, x2)))), min(size - 1, int(max(x0, x1, x2))) + 1):
                u = ((i - x0) * (y2 - y0) - (x2 - x0) * (j - y0)) / area
                v = ((x1 - x0) * (j - y0) - (i - x0) * (y1 - y0)) / area
                if u >= 0 and v >= 0 and u + v <= 1:
                    d = z[a] + u * (z[b] - z[a]) + v * (z[c] - z[a])
                    if d > seen[j, i]:
                        seen[j, i], which[j, i], share[j, i, 0], share[j, i, 1] = d, n, u, v
    return which, share


def picture(mesh, tone, size, degrees, middle, scale):
    """One view with a strong light from the side, twice as fine as it is shown."""
    big = size * 2
    a = np.radians(degrees)
    spin = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
    p = (mesh.vertices - middle) @ spin.T * scale * 2
    which, share = _paint(big / 2 + p[:, 0], big / 2 - p[:, 1], p[:, 2], mesh.faces, big)
    ok = which >= 0
    corners = mesh.faces[which[ok]]
    w = np.stack([1 - share[ok].sum(1), share[ok][:, 0], share[ok][:, 1]], 1)
    mix = lambda v: (v[corners] * w[:, :, None]).sum(1)
    n = mix(mesh.vertex_normals @ spin.T)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    n = np.where(n[:, 2:3] < 0, -n, n)
    many = tone if tone.ndim == 2 else np.column_stack([tone, mesh.vertex_normals, np.zeros(len(tone))])
    values = mix(many)
    openness, way, raised = values[:, 0], values[:, 1:4] @ spin.T, values[:, 4]
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    way = way - 2 * n * np.minimum((way * n).sum(1, keepdims=True), 0) # Of cloth, the side that is seen.
    lit = np.zeros(len(n))
    for light, strong in ((np.array([-0.80, 0.52, 0.30]), 1.05), (np.array([0.75, 0.1, -0.65]), 0.35)):
        light = light / np.linalg.norm(light)
        edge = np.sqrt(1 - np.clip(openness, 0, 1))
        reach = np.clip(((way @ light) - edge + 0.55) / 0.8, 0, 1)
        lit += strong * np.clip(n @ light, 0, 1) * reach * reach * (3 - 2 * reach)
        lit += strong * 0.25 * np.clip(n @ ((light + [0, 0, 1]) / np.linalg.norm(light + [0, 0, 1])), 0, 1) ** 30 * reach
    lit += (0.07 + 0.07 * n[:, 1]) * openness ** 2
    lit *= 1 + 0.35 * raised
    sheet = np.full((big, big), 0.012)
    sheet[ok] = np.clip(lit, 0, 1)
    sheet = sheet.reshape(size, 2, size, 2).mean((1, 3))
    return (np.clip(sheet, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)
