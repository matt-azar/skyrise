"""The Moon's veiled women. The big ones are only seen as reliefs, which tools/finale/d87_faces.py makes from them."""
import numpy as np
import trimesh

from body import _WEIGHTS, triangles

STAND = {"leg_l": ((0.1, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.14), (-0.02, -1, -0.12))}
PRAY = {"arm_l": ((0.16, -1, 0.3), (-0.42, 0.75, 0.62)), "arm_r": ((-0.16, -1, 0.3), (0.42, 0.75, 0.62)), "hand_l": (-0.12, 1, 0.3), "hand_r": (0.12, 1, 0.3), "curl_l": 0.05, "curl_r": 0.05}
CROSSED = {"arm_l": ((0.2, -1, 0.2), (-0.85, 0.42, 0.55)), "arm_r": ((-0.2, -1, 0.2), (0.85, 0.36, 0.62)), "hand_l": (-0.9, 0.5, 0.1), "hand_r": (0.9, 0.5, 0.1), "curl_l": 0.08, "curl_r": 0.08}


def face(shut, smile, **more):
    """Lids lowered by `shut`, a little warmth about the mouth, and what else makes one unlike the next."""
    unit = "expression/units/caucasian/"
    return {unit + "eye-left-closure": shut, unit + "eye-right-closure": shut, unit + "mouth-corner-puller": smile, "head/head-oval": 0.7, "head/head-age-decr": 0.35,
            "mouth/mouth-scale-vert-incr": 0.35, "nose/nose-scale-horiz-decr": 0.45, **{k.replace("__", "/").replace("_", "-"): v for k, v in more.items()}}


def she(shut, smile, height=1.68, old=0.0, **more):
    return {"sex": "female", "height": height, "old": old, "weight": -0.1, "face": face(shut, smile, **more)}


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rounds(v, rows, columns):
    """The faces of rings of points, each ring above the one before."""
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(columns), indexing="ij")
    a, b = i * columns + j, i * columns + (j + 1) % columns
    made = trimesh.Trimesh(v.reshape(-1, 3), np.concatenate([np.stack([a, a + columns, b], -1).reshape(-1, 3), np.stack([b, a + columns, b + columns], -1).reshape(-1, 3)]), process=False)
    if made.volume < 0:
        made.invert()
    return made


def pleats(phase, sharp=0.62):
    """Round folds with narrow valleys between them, from 0 to 1. One for each turn of the phase."""
    return np.abs(np.sin(phase / 2)) ** sharp


def around(points, turn_):
    """How far the outline round some points of a plan reaches from the middle, each way."""
    from scipy.spatial import ConvexHull
    p = points[ConvexHull(points).vertices]
    a, b = p, np.roll(p, -1, 0)
    way = np.stack([np.sin(turn_), np.cos(turn_)], 1)
    edge = b - a
    out = np.stack([edge[:, 1], -edge[:, 0]], 1)
    far = (a * out).sum(1)
    return np.where(way @ out.T > 1e-9, far / np.maximum(way @ out.T, 1e-9), 9.0).min(1)


BELT = 0.665 # Of her height.


def _trunk(body, turn_, ys):
    """Middle and radii of her body without the arms, at some heights."""
    arms = np.zeros(len(body.posed))
    for bone, rows in _WEIGHTS.items():
        if bone.startswith(("upperarm", "lowerarm", "wrist", "finger", "metacarpal")) and rows:
            arms[[int(r[0]) for r in rows]] += [r[1] for r in rows]
    ids = np.unique(triangles("body"))
    p = body.posed[ids[arms[ids] < 0.3]]
    middle, reach = [], []
    for y in ys:
        slice_ = p[np.abs(p[:, 1] - y) < 0.022][:, [0, 2]]
        c = (slice_.min(0) + slice_.max(0)) / 2
        middle.append(c)
    from scipy.ndimage import gaussian_filter, gaussian_filter1d
    middle = gaussian_filter1d(np.array(middle), 14, axis=0)
    for y, c in zip(ys, middle):
        reach.append(around(p[np.abs(p[:, 1] - y) < 0.022][:, [0, 2]] - c, turn_))
    return middle, gaussian_filter(np.array(reach), (4, 5), mode=("nearest", "wrap"))


def gown(body):
    """A long closed gown, gathered by a cord and falling in deep folds to the floor, with wide sleeves."""
    tall, seed = body.height, body.height * 100
    columns, turn_ = 420, np.arange(420) / 420 * 2 * np.pi
    ys = np.concatenate([np.linspace(0.004, 0.07, 14)[:-1], np.linspace(0.07, tall * 0.862, 190)])
    belt = tall * BELT
    middle, skin = _trunk(body, turn_, ys)
    skin = skin + 0.010
    r = skin.copy()
    first = np.searchsorted(ys, belt)
    for i in range(first - 1, -1, -1): # Below the cord it hangs from whatever stands out most.
        drop = ys[i + 1] - ys[i]
        r[i] = np.maximum(skin[i], r[i + 1] + drop * np.interp(belt - ys[i], [0, 0.12, 0.5, 1.2], [0.42, 0.16, 0.10, 0.10]))
    from scipy.ndimage import gaussian_filter1d
    r[:first] = np.maximum(gaussian_filter1d(r[:first], 6, axis=1, mode="wrap"), skin[:first])
    Y, A = ys[:, None], turn_[None]
    down = np.clip((belt - Y) / belt, 0, 1)
    loose = step(0.0, 0.035, r - skin) * 0.7 + 0.3 # Over a knee the cloth lies smooth.
    wander = 0.55 * np.sin(A * 3 + seed) + 0.4 * np.sin(A * 5 + seed * 2.3 + down * 0.5) + 0.2 * np.sin(A * 2 + down * 0.8)
    deep = 0.66 + 0.24 * np.sin(A * 4 + seed * 1.7 + down * 0.6) + 0.10 * np.sin(A * 9 + seed * 3.1)
    broad = pleats(A * 14 + wander * 3.0) * deep
    small = pleats(A * 34 + wander * 4.4 + 1.0, 0.8)
    between = pleats(A * 28 + wander * 6.0 + 0.8, 0.9) * step(0.45, 0.75, np.sin(A * 4 + seed * 1.7 + 2.6) * 0.5 + 0.5) # Where two folds share the room of one.
    broad = broad + (between * 0.7 - broad * 0.35) * step(0.95, 0.55, deep) * 0.6
    fold = broad * (0.052 * step(0.03, 0.75, down) * loose + 0.004) + small * (0.007 * step(0.35, 0.0, down) + 0.002)
    fold = fold - 0.35 * (0.05 * step(0.03, 0.75, down) * loose) * step(0.02, 0.05, r - skin)
    fold = np.where(Y > belt, small * 0.0045 * step(0.16, 0.0, Y - belt) + broad * 0.003, fold)
    puff = 0.020 * np.exp(-((Y - belt - 0.045) / 0.035) ** 2) + 0.010 * np.exp(-((Y - belt + 0.045) / 0.04) ** 2) - 0.004 * np.exp(-((Y - belt) / 0.012) ** 2)
    pool = step(0.075, 0.0, Y) ** 1.5 * (0.020 + 0.030 * broad) # It lies on the floor for a hand's breadth.
    r = np.maximum(r + fold + puff + pool, skin)
    body.gown = ys, middle, r
    v = np.stack([middle[:, :1] + np.sin(A) * r, np.broadcast_to(Y, r.shape), middle[:, 1:] + np.cos(A) * r], -1)
    closing = [v[-1] * [t, 0, t] + np.array([middle[-1, 0], 0, middle[-1, 1]]) * [1 - t, 0, 1 - t] + [0, ys[-1] + 0.05 * (1 - t), 0] for t in (0.93, 0.8, 0.6, 0.4, 0.3)]
    parts = [rounds(np.concatenate([v, closing]), len(ys) + 5, columns)]
    body.trunk = parts[0]
    shown = parts[0].copy() # The veil hides the rest.
    middle_ = shown.triangles_center
    shown.update_faces(~((middle_[:, 1] > 0.25) & (np.abs(np.arctan2(middle_[:, 0], middle_[:, 2] - middle[first, 1])) > 2.1)))
    parts[0] = shown
    parts += _cord(body, belt, middle[first], r[first] + 0.004, turn_, lambda a, y: _on(a, y, ys, middle, r))
    sleeves = [_sleeve(body, mark, seed) for mark in (".L", ".R")]
    body.upper = np.concatenate([m.vertices[:96 * 74] for m in sleeves]) # As far as the elbow, which the veil covers.
    parts += sleeves
    return trimesh.util.concatenate(parts)


def _on(a, y, ys, middle, r):
    """A place on the front of the gown."""
    i = min(int(np.searchsorted(ys, y)), len(ys) - 1)
    k = int(round(a / (2 * np.pi) * r.shape[1])) % r.shape[1]
    far = r[i, [(k + d) % r.shape[1] for d in range(-9, 10)]].max()
    return np.array([middle[i, 0] + np.sin(a) * far, y, middle[i, 1] + np.cos(a) * far])


def _rope(path, thick, sides=12, twist=70.0):
    """A twisted cord along some points."""
    path = np.array(path, float)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    way = np.gradient(path, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    side = np.cross(way, np.where(np.abs(way[:, 1:2]) > 0.8, [[0, 0, 1.0]], [[0, 1.0, 0]]))
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
    up = np.cross(side, way)
    a = np.arange(sides) / sides * 2 * np.pi
    r = thick[:, None] * (0.86 + 0.2 * np.abs(np.sin(a[None] * 1.5 + long[:, None] * twist)))
    return rounds(path[:, None] + (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None]) * r[..., None], len(path), sides)


def _cord(body, belt, middle, r, turn_, on):
    from scipy.ndimage import gaussian_filter1d
    r = gaussian_filter1d(r, 6, mode="wrap")
    ring = np.stack([middle[0] + np.sin(turn_) * r, belt + 0.012 * np.sin(turn_ + 0.6), middle[1] + np.cos(turn_) * r], 1)
    ring = np.concatenate([ring, ring[:2]])
    parts = [_rope(ring, np.full(len(ring), 0.0085))]
    knot = 0.32
    for turned, long, slip in ((knot, 0.47, 0.05), (knot - 0.06, 0.58, -0.05)): # Two ends, each with three knots.
        path, thick = [], []
        for t in np.linspace(0, 1, 90):
            p = on(turned + slip * t, belt - 0.004 - long * t)
            path.append(p + np.array([np.sin(turned), 0, np.cos(turned)]) * 0.008)
            thick.append(0.0062 + sum(0.0075 * np.exp(-((t - at) * long / 0.010) ** 2) for at in (0.62, 0.78, 0.94)))
        path = gaussian_filter1d(np.array(path), 7, axis=0, mode="nearest")
        parts.append(_rope(path, np.array(thick)))
    ball = trimesh.creation.icosphere(3, 0.017)
    ball.vertices = ball.vertices * [1.1, 0.9, 0.8] + on(knot, belt) + [0, 0, 0.004]
    parts.append(ball)
    return parts


def _sleeve(body, mark, seed):
    """From the shoulder to the wrist, wide at the hand and hanging a little below it."""
    from scipy.ndimage import gaussian_filter1d
    shoulder, elbow, wrist = (body.at[name + mark] for name in ("upperarm01", "lowerarm01", "wrist"))
    ahead = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    first = shoulder + (shoulder - elbow) * 0.12
    points = np.array([first, shoulder, elbow, wrist + ahead * 0.012])
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    t = np.linspace(0, long[-1], 120)
    path = gaussian_filter1d(np.stack([np.interp(t, long, points[:, k]) for k in range(3)], 1), 6, axis=0, mode="nearest")
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    sides = 96
    a = np.arange(sides) / sides * 2 * np.pi
    # `low` is the side that hangs.
    low = np.array([0, -1.0, 0]) - way * (way @ [0, -1.0, 0])[:, None]
    low += (np.array([np.sign(shoulder[0]) * 0.0, 0, -1.0]) - way * (way @ [0, 0, -1.0])[:, None]) * 0.35
    low = gaussian_filter1d(low, 8, axis=0, mode="nearest")
    low /= np.linalg.norm(low, axis=1, keepdims=True)
    side = np.cross(way, low)
    share, bend = t / t[-1], (long[2]) / t[-1]
    wide = np.interp(share, [0, 0.03, 0.09, 0.2, bend, 0.85, 1], [0.012, 0.040, 0.054, 0.060, 0.055, 0.052, 0.054])
    hang = np.interp(share, [0, 0.15, bend, 0.8, 1], [0.0, 0.006, 0.022, 0.060, 0.085])
    T, A = share[:, None], a[None]
    under = (0.5 + 0.5 * np.cos(A)) ** 2
    rings = np.sin(T * 52 + 1.6 * np.sin(A + seed) + np.sin(A * 2 + T * 9)) * (0.0045 * np.exp(-((T - bend) / 0.16) ** 2) + 0.0015)
    along = (pleats(A * 9 + np.sin(A * 2 + seed) * 1.5 + T * 2, 0.8) - 0.4) * 0.012 * step(bend, 1.0, T)
    r = wide[:, None] + hang[:, None] * under + rings + along
    v = path[:, None] + (np.cos(A)[..., None] * low[:, None] + np.sin(A)[..., None] * side[:, None]) * r[..., None]
    return rounds(v, len(t), sides)


def wimple(body, hem=0.006, edge=0.0125, bib=0.0):
    """Linen over the head, the neck and the breast, close about the face. `hem` is its rim, and `edge` how thick it is there.
    With `bib` it ends in a curve that far below the crown, and lies over a gown."""
    ids = triangles("body")
    rest, high = body.rest * 1.68 / body.height, 1.68
    x, y, z = rest.T
    keep = (y > high - 0.5) & (np.abs(x) < 0.2)
    ids = ids[keep[ids].all(1)]
    used, back = np.unique(ids, return_inverse=True)
    mesh = trimesh.Trimesh(body.posed[used], back.reshape(-1, 3), process=False)
    first = rest[used]
    for _ in range(2):
        first = trimesh.remesh.subdivide(first, mesh.faces)[0]
        mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=False)
    bare = mesh.vertices.copy()
    trimesh.smoothing.filter_laplacian(mesh, lamb=0.6, iterations=30) # No ears.
    x, y, z = first.T
    looser = mesh.copy()
    trimesh.smoothing.filter_laplacian(looser, lamb=0.7, iterations=160) # And no sinews.
    share = np.clip((high - 0.21 - y) / 0.05, 0, 1)[:, None]
    mesh.vertices = mesh.vertices * (1 - share) + (looser.vertices + [0, 0, 0.012]) * share
    oval = np.hypot(x / 0.057, (y - high + 0.142) / 0.079)
    if bib: # Its rim lies on her skin all round the face.
        close = (step(1.45, 1.1, oval) * step(-0.01, 0.03, z))[:, None]
        mesh.vertices = mesh.vertices * (1 - close) + bare * close
    around = np.arctan2(x, y - high + 0.142)
    low = np.clip((high - 0.2 - y) / 0.1, 0, 1)
    fold = 0.0035 * np.sin(around * 24 + np.sin(y * 60)) * low + 0.0012 * np.sin(y * 210 + x * 30) * (1 - low)
    if bib: # What the veil lies on has to be round.
        hang = high - y + 2.4 * x ** 2 # It falls in curves from side to side.
        waves = pleats((hang + 0.006 * np.sin(x * 21 + 1)) * 2 * np.pi / 0.034, 0.7) - 0.4
        fold = 0.010 * waves * step(0.215, 0.27, hang) * (0.55 + 0.45 * np.sin(x * 17 + hang * 40)) + 0.006 * step(bib - 0.012, bib - 0.004, hang)
        hem = hem * (z > 0)
    rim = hem * np.exp(-((oval - 1.08) / 0.07) ** 2)
    mesh.vertices = mesh.vertices + mesh.vertex_normals * (edge + (0.0125 - edge) * np.clip((oval - 1) / 0.6, 0, 1) + fold * np.clip((oval - 1) / 0.5, 0, 1) + rim)[:, None]
    if bib:
        mesh.vertices = mesh.vertices + mesh.vertex_normals * (0.014 * step(0.24, 0.32, high - y))[:, None]
        mesh.update_faces((high - y + 2.4 * x ** 2 < bib)[mesh.faces].all(1))
    mesh.update_faces(~((oval < 1) & (z > 0.02))[mesh.faces].any(1))
    mesh.remove_unreferenced_vertices()
    return mesh


def bib(body):
    mesh = wimple(body, 0.004, 0.005, bib=0.40)
    ys, middle, r = body.gown
    p = mesh.vertices.copy()
    i = np.clip(np.searchsorted(ys, p[:, 1]), 0, len(ys) - 1)
    off = p[:, [0, 2]] - middle[i]
    far = np.hypot(*off.T)
    k = np.round(np.arctan2(off[:, 0], off[:, 1]) / (2 * np.pi) * r.shape[1]).astype(int) % r.shape[1]
    least = np.max([r[i, (k + d) % r.shape[1]] for d in (-6, -3, 0, 3, 6)], 0) + 0.006
    lift = np.maximum(least - far, 0) * step(ys[-1] - 0.005, ys[-1] - 0.06, p[:, 1])
    # Evenly, so that the linen doesn't show every gather below it.
    from sculpt import _neighbors
    near = _neighbors(mesh.faces, len(p))
    for _ in range(14):
        lift = np.maximum(near @ lift, lift * 0.985)
    p[:, [0, 2]] += off / np.maximum(far, 1e-6)[:, None] * lift[:, None]
    mesh.vertices = p
    skull = body.posed[np.unique(triangles("body"))]
    skull = skull[skull[:, 1] > body.at["head"][1] + 0.02]
    from scipy.spatial import ConvexHull
    hull = ConvexHull(skull)
    behind = (p - body.at["head"]) @ body.turned["head"][:, 2] < 0.035 # No ears, and nothing of her head comes through.
    behind &= p[:, 1] > body.at["head"][1] + 0.03
    for _ in range(3):
        depth = p @ hull.equations[:, :3].T + hull.equations[:, 3]
        most = depth.argmax(1)
        push = np.maximum(0.006 - depth[np.arange(len(p)), most], 0) * behind
        p = p + hull.equations[most, :3] * push[:, None]
    mesh.vertices = p
    body.worn = [body.trunk, mesh]
    shown = mesh.copy()
    shown.update_faces(shown.triangles_center[:, 2] > body.at["head"][2] - 0.10)
    return shown


def mantle(open_=0.95, edge=0.62):
    """A long veil from the crown to the floor, open in front, laid over what is worn already. `open_` is how far to each
    side of her front it begins, below the arms, and `edge` the same beside her face."""
    from scipy.ndimage import gaussian_filter, gaussian_filter1d

    def made(body):
        tall, seed, head = body.height, body.height * 100, body.at["head"]
        ids = np.unique(triangles("body"))
        p = body.posed[ids]
        p = np.concatenate([p[p[:, 1] > head[1] - 0.05], *[m.vertices for m in body.worn], body.upper])
        high = p[:, 1].max() + 0.016
        round_ = head[1] + 0.085 # Above here it is as round as her head.
        rows, columns = 260, 360
        ys, turn_ = np.linspace(0.004, round_ + 0.8 * (high - round_), rows), np.arange(columns) / columns * 2 * np.pi
        order = np.argsort(p[:, 1])
        p, highs = p[order], p[order][:, 1]
        near = [p[np.searchsorted(highs, y - 0.02):np.searchsorted(highs, y + 0.02)][:, [0, 2]] for y in ys]
        middle = gaussian_filter1d(np.array([(q.min(0) + q.max(0)) / 2 for q in near]), 12, axis=0, mode="nearest")
        skin = np.array([around(q - c, turn_) for q, c in zip(near, middle)]) + 0.012
        skin = gaussian_filter(np.maximum(skin, gaussian_filter(skin, (3, 6), mode=("nearest", "wrap"))), (1.5, 3), mode=("nearest", "wrap"))
        r, shoulder = skin.copy(), np.searchsorted(ys, tall * 0.80)
        for i in range(rows - 2, -1, -1):
            r[i] = np.maximum(skin[i], r[i + 1] + (ys[i + 1] - ys[i]) * (0.10 if i > shoulder else 0.055))
        # From her temples it goes to the shoulders nearly straight.
        first, last = np.searchsorted(ys, tall * 0.79), np.searchsorted(ys, head[1] + 0.075)
        t = ((ys[first:last] - ys[first]) / (ys[last] - ys[first]))[:, None]
        r[first:last] = np.maximum(r[first:last], 0.55 * r[first:last] + 0.45 * (r[first] * (1 - t) + r[last] * t))
        r = np.maximum(gaussian_filter(r, (5, 4), mode=("nearest", "wrap")), skin)

        bend = np.searchsorted(ys, round_)
        r[bend:] = r[bend] * np.sqrt(1 - ((ys[bend:] - round_) / (high - round_)) ** 2)[:, None]
        middle[bend:] = middle[bend]
        soft = np.exp(-((np.arange(rows) - bend) / 14.0) ** 2)[:, None] # Without a ring where the two meet.
        r = r * (1 - soft) + gaussian_filter1d(r, 8, axis=0, mode="nearest") * soft

        steps, across = 250, 300
        Y0 = np.linspace(0, 1, steps)[:, None]
        k = np.linspace(0, 1, across)[None]
        hem = 0.035 + 0.13 * (1 - np.sin(np.pi * k)) ** 2 # Longer behind.
        crown = 14 # Rows that close it over her head.
        Y = hem + (ys[-1] - hem) * (1 - (1 - Y0) ** 1.25)
        ahead = body.turned["head"][:, 2]
        yaw = np.arctan2(ahead[0], ahead[2]) * step(tall * 0.80, head[1], Y)
        brow = head[1] + 0.128 + 0.05 * ahead[1]
        arch = np.sqrt(np.clip(1 - np.clip((Y - brow + 0.075) / 0.075, 0, 1) ** 2, 0, 1))
        begin = arch * (edge + (open_ - edge) * step(tall * 0.83, tall * 0.70, Y))
        A = yaw + begin + (2 * np.pi - 2 * begin) * k
        down = step(tall * 0.86, tall * 0.35, Y)
        wander = 0.6 * np.sin(k * 9 + seed) + 0.35 * np.sin(k * 21 + seed * 1.9 + down * 0.7)
        deep = 0.62 + 0.38 * np.sin(k * 25 + seed * 2.7) ** 2
        folds = pleats(k * 2 * np.pi * 15 + wander * 2.6, 0.7) * deep * (0.005 * step(tall * 0.93, tall * 0.82, Y) + 0.046 * down)
        rim = np.minimum(k, 1 - k)
        folds *= 1 - 0.55 * step(0.30, 0.42, rim) # Behind is the wall.
        folds += 0.020 * pleats(rim * 95, 0.8) * step(0.10, 0.02, rim) * step(tall * 0.86, tall * 0.70, Y) # Its two edges fall in folds of their own.
        far = _read(r, (Y - ys[0]) / (ys[1] - ys[0]), A / (2 * np.pi) * columns)
        far = far + folds + 0.004 - 0.011 * np.exp(-rim * across / 2.2) * step(0.0, 0.5, arch) # The rim turns in.
        cx, cz = np.interp(Y, ys, middle[:, 0]), np.interp(Y, ys, middle[:, 1])
        v = np.stack([cx + np.sin(A) * far, np.broadcast_to(Y, A.shape), cz + np.cos(A) * far], -1)
        dome = []
        for t in np.linspace(np.arcsin(0.8), np.pi / 2, crown + 1)[1:]:
            ring = v[-1].copy()
            ring[:, [0, 2]] = middle[-1] + (ring[:, [0, 2]] - middle[-1]) * np.cos(t) / 0.6
            ring[:, 1] = round_ + (high - round_) * np.sin(t)
            dome.append(ring)
        v = np.concatenate([v, dome])
        i, j = np.meshgrid(np.arange(len(v) - 1), np.arange(across - 1), indexing="ij")
        a, c = i * across + j, (i + 1) * across + j
        cloth = trimesh.Trimesh(v.reshape(-1, 3), np.concatenate([np.stack([a, a + 1, c], -1).reshape(-1, 3), np.stack([a + 1, c + 1, c], -1).reshape(-1, 3)]), process=False)
        cloth.merge_vertices(digits_vertex=4) # Both edges are one above her brow.
        cloth.update_faces(cloth.nondegenerate_faces())
        return cloth
    return made


def _read(field, i, k):
    """A table by row and by a column that goes round."""
    i, k = np.broadcast_arrays(np.clip(i, 0, len(field) - 1.001), k)
    a, b = np.floor(i).astype(int), np.floor(k).astype(int)
    s, t, n = i - a, k - b, field.shape[1]
    return (field[a, b % n] * (1 - t) + field[a, (b + 1) % n] * t) * (1 - s) + (field[a + 1, b % n] * (1 - t) + field[a + 1, (b + 1) % n] * t) * s


def sheer(body):
    """The same, but it goes over into the face without a rim."""
    return wimple(body, 0.0, 0.0015)


# The veil over these is drawn by d87_faces.py.
BUST = {"under": [sheer], "cloth": [], "faces": 90000}
WHOLE = {"cloth": [], "hair": False, "beard": False, "faces": 16000, "favor": 2.0}

FIGURES = {
    # Large, in the shell. Heads a little turned and bowed.
    "d87_piccarda": {"body": she(0.9, 0.36), "pose": {**STAND, "head": (9, 0, 7)}, **BUST},
    "d87_constance": {"body": she(1.0, 0.24, nose__nose_hump_incr=0.3), "pose": {**STAND, "head": (15, 13, 7)}, **BUST},
    "d87_veiled_a": {"body": she(1.0, 0.25), "pose": {**STAND, "head": (18, -8, -11)}, **BUST},
    "d87_veiled_b": {"body": she(1.0, 0.2, old=0.35), "pose": {**STAND, "head": (7, 14, 10)}, **BUST},
    "d87_veiled_c": {"body": she(1.0, 0.3), "pose": {**STAND, "head": (-9, -8, -8)}, **BUST},
    "d87_veiled_d": {"body": she(1.0, 0.28), "pose": {**STAND, "head": (13, -17, 6)}, **BUST},
    # As large as the player, along the gallery.
    "d87_sister": {"seed": 6, "face": "calm", "body": she(0.4, 0.36, 1.7), "pose": {**STAND, **CROSSED, "head": (8, 0, 4)}, "under": [gown, bib, mantle()], **WHOLE, "faces": 24000},
    "d87_sister_b": {"seed": 17, "face": "calm", "body": she(0.9, 0.15, 1.66), "pose": {**STAND, **PRAY, "head": (14, 8, 3)}, "under": [gown, bib, mantle()], **WHOLE},
    "d87_sister_c": {"seed": 1, "face": "calm", "body": she(0.6, 0.3, 1.72), "pose": {**STAND, "arm_l": ((0.3, -1, 0.25), (0.55, -0.1, 0.9)), "arm_r": ((-0.3, -1, 0.25), (-0.55, -0.1, 0.9)), "head": (-8, -10, -4)}, "under": [gown, bib, mantle(1.15)], **WHOLE},
}
