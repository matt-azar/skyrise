"""Lucifer, in the parts that b18_titans.py makes: head, body, wing, legs and shaft."""
import sys

import numpy as np
import trimesh
from scipy.interpolate import CubicSpline

from __main__ import BREAST, LARGE, LUCIFER, Flesh, Head, V, _hairy, _unit, locks, posed, scowl
from body import Body
from b18_places import CAVE_A, CAVE_B, DEEP, LEGS_AT
from rock import noise, write

BODY = {"muscle": 2.1, "weight": 0.15}
POSE = {"bend": (3, 0, 0), "head": (6, 0, 0), "mouth": 1.0, "arm_l": ((0.70, -0.545, 0.42), (-0.50, -0.02, 0.86)), "arm_r": ((-0.70, -0.545, 0.42), (0.50, -0.02, 0.86)),
        "hand_l": (-0.42, -0.16, 0.9), "hand_r": (0.42, -0.16, 0.9), "curl_l": 0.42, "curl_r": 0.42}
BASE = V(0, BREAST, 0)
NECK = 10.6 # Above the ice, where the head is put on the body.
SIDE = 98.0 # How far the other two faces are turned.
# The shaft: its mouths are at 0 and -DEEP, the hip is halfway. The hide is at +Z of whoever climbs.
LEGS = 26.0


def _hide(p):
    """Down the body, a little toward the middle."""
    return _unit(np.column_stack([-p[:, 0] * 0.012, -np.ones(len(p)), p[:, 2] * 0.01]))


def body(look=False):
    how = Body(**BODY)
    c = Flesh((-25, -2.0, -12), (25, 13.5, 28), 0.16)
    mesh = posed(how, POSE, LARGE, BASE)
    c.skin(mesh)
    for j in ("head", "neck01", "spine01", "wrist.L", "lowerarm01.L", "finger3-1.L", "finger3-3.L", "upperarm01.L"):
        print(j, ((how.at[j] - BASE) * LARGE).round(1).tolist())
    c.push(lambda p: 0.13 * noise(p, 4.5, 4, 3) + 0.10 * (0.5 - np.abs(noise(p, 1.7, 5, 4))), 1.0)
    # Sinews and veins along the arms.
    for m, mark in ((1, ".L"), (-1, ".R")):
        a, b, e = ((how.at[j + mark] - BASE) * LARGE for j in ("lowerarm01", "wrist", "finger3-1"))
        dice = np.random.default_rng(4)
        c.true()
        for k in range(7):
            t = np.linspace(0, 1, 16)
            line = a + (b - a) * t[:, None] + V(np.sin(k * 2.1), 1.0, np.cos(k * 1.3)) * 1.4 + np.column_stack([np.sin(t * 5 + k) * 0.7, t * 0, np.cos(t * 4 + k * 2) * 0.7])
            for _ in range(9):
                line = line - c.out(line, 0.4) * c.at(line)[:, None]
            c.bar(line, 0.13 * np.sin(t * np.pi) + 0.02, 0.3)
        # Claws.
        for finger in range(1, 6):
            p, q = ((how.at[f"finger{finger}-{i}{mark}"] - BASE) * LARGE for i in (2, 3))
            way = _unit((q - p)[None])[0]
            tip = q + way * 0.9
            c.bar([tip, tip + way * 1.3 + V(0, 0.12, 0), tip + way * 2.5 + V(0, -0.5, 0), tip + way * 3.2 + V(0, -1.5, 0)], V(0.62, 0.55, 0.32, 0.05), 0.1, Flesh.TOOTH)
    cut = c.points()[..., 1] - NECK - 0.5
    c.d = np.maximum(c.d, cut).astype(np.float32)

    def size(p):
        x, y, z = p.T
        trunk = np.hypot(x / 11.0, (z + 1) / 8.5) < 1
        side = np.clip((np.abs(x) - 3.2) / 3.0, 0, 1)
        flank = trunk * np.clip((3.2 + 3.0 * side - y) / 2.0, 0, 1)
        back = (z < -2.5) * (np.abs(x) < 12) * 0.9
        nape = np.clip((y - NECK + 2.6) / 1.5, 0, 1) * (np.abs(x) < 6) * (z < -0.5) * 1.0
        return np.maximum(np.maximum(flank, back), nape) * (np.abs(x) < 13)

    c.fur(_hide, size, 3.4, 0.42, 3, curl=0.55, lift=0.9, steps=10, apart=1.35, order=lambda p: -p[:, 1])
    c.finish("lucifer_body", 130000, LUCIFER, lambda v: size(v) * 1.5, look, low=-1.2)


def heads():
    """The three heads, the one in front first."""
    how = Body(**BODY)
    how.pose(POSE)
    result = [Head(how, LARGE, BASE)]
    up, middle = how.turned["head"] @ V(0, 1, 0), result[0](V(0, 1.65, 0.028))[0]
    for degrees in (-SIDE, SIDE): # On his right, at -X, and on his left.
        a = np.radians(degrees)
        k = np.array([[0, -up[2], up[1]], [up[2], 0, -up[0]], [-up[1], up[0], 0]])
        result.append(Head(how, LARGE, BASE, np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k, middle))
    return result


def _whose(three, v):
    """How hairy a point is, asking only the head whose face it is nearest to."""
    ahead = np.stack([h.back(v)[:, 2] for h in three])
    hairy = np.stack([_hairy(h, v) for h in three])
    return np.where(ahead.max(0) > 0.045, np.take_along_axis(hairy, ahead.argmax(0)[None], 0)[0], hairy.max(0))


def head(look=False):
    how = Body(**BODY)
    mesh = posed(how, POSE, LARGE, BASE)
    c = Flesh((-16.5, 7.5, -13.5), (16.5, 41, 14.5), 0.105)
    three = heads()
    c.skin(mesh)
    only = mesh.copy()
    only.update_faces((three[0].back(only.triangles_center)[:, 1] > 1.525) & (np.abs(only.triangles_center[:, 0]) < 7))
    only.remove_unreferenced_vertices()
    for h in three[1:]:
        turned = trimesh.Trimesh(h.turn(only.vertices), only.faces, process=False)
        c.skin(turned, 0.5)
    for h in three:
        scowl(c, h, 1.6)
        for m in (-1, 1): # Tusks.
            c.bar(h((m * 0.02, 1.560, 0.140), (m * 0.021, 1.574, 0.150), (m * 0.024, 1.592, 0.153)), V(0.0042, 0.0036, 0.0006) * LARGE, 0.03, Flesh.TOOTH)
            for k in range(5):
                x = m * (0.003 + k * 0.0052)
                c.bar(h((x, 1.592, 0.151 - k * 0.0012), (x, 1.578 - 0.003 * (k == 3), 0.151 - k * 0.0012)), V(0.0030, 0.0016) * LARGE, 0.01, Flesh.TOOTH)
    c.push(lambda p: 0.10 * noise(p, 3.2, 4, 3) + 0.07 * (0.5 - np.abs(noise(p, 1.1, 5, 4))) + 0.02 * noise(p, 0.35, 7, 2), 0.6)
    at = three[0]
    # The horns stand between the faces, ringed like a ram's.
    for m in (-1, 1):
        for start, points, thick in (((m * 0.062, 1.722, 0.085), [(m * 0.105, 1.775, 0.105), (m * 0.165, 1.835, 0.075), (m * 0.205, 1.925, 0.035), (m * 0.185, 2.02, 0.045)], 0.0235),
                                     ((m * 0.050, 1.735, -0.035), [(m * 0.085, 1.80, -0.075), (m * 0.125, 1.86, -0.125), (m * 0.135, 1.945, -0.15)], 0.017)):
            knots = at(start, *points)
            t = np.linspace(0, len(knots) - 1, 64)
            line = CubicSpline(range(len(knots)), knots)(t)
            share = t / t[-1]
            c.bar(line, (thick * (1 - share ** 1.5) + 0.0008) * LARGE * (1 + 0.10 * np.sin(share * 95) * (1 - share)), 0.25)
        # Ears.
        ear = at((m * 0.083, 1.655, 0.06), (m * 0.125, 1.69, 0.065), (m * 0.17, 1.745, 0.05))
        c.bar(ear, V(0.016, 0.021, 0.001) * LARGE, 0.2, flat=0.35, side=at.way((m * 0.3, 0, 1)))
        c.groove(at((m * 0.092, 1.665, 0.078), (m * 0.125, 1.693, 0.078), (m * 0.15, 1.72, 0.068)), V(0.007, 0.010, 0.002) * LARGE, 0.2)
    for i in range(7): # The crest where they are joined.
        a = (i - 3) / 3
        p = at((a * 0.05, 1.765 - 0.018 * a * a, 0.055 - 0.03 * abs(a)), (a * 0.066, 1.80 - 0.02 * a * a, 0.05 - 0.04 * abs(a)), (a * 0.085, 1.845 - 0.035 * a * a, 0.03 - 0.05 * abs(a)))
        c.bar(p, V(0.0095, 0.0065, 0.0006) * LARGE, 0.2)
    for i, h in enumerate(three):
        locks(c, h, 1.0, 1.0 if i == 0 else 0.0, seed=5 + i, long=0.10, thick=0.0075, drop=0.034)
    c.d = np.maximum(c.d, NECK - 0.4 - c.points()[..., 1]).astype(np.float32)
    for h, name in zip(three, ("front", "right", "left")):
        print("mouth", name, h((0, 1.572, 0.150), (0, 1.572, 0.20)).round(2).tolist())
    c.finish("lucifer_head", 170000, LUCIFER, lambda v: _whose(three, v), look, low=NECK)


def _pipe(path, radii, sides=9):
    """A bar as a mesh."""
    path, n = np.asarray(path, float), len(path)
    along = _unit(np.gradient(path, axis=0))
    u = _unit(np.cross(along, V(0, 0, 1)))
    w = np.cross(along, u)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    v = (path[:, None] + (u[:, None] * np.cos(a)[:, None] + w[:, None] * np.sin(a)[:, None]) * np.broadcast_to(radii, n)[:, None, None]).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij")
    q = np.stack([i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j], -1).reshape(-1, 4)
    return v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


def wing(look=False):
    """One bat's wing, from the shoulder at the origin out along +X. Colors: green and blue are where on a sail, across
    and along the fingers, and alpha is 1 on the sail and 0 on the bones."""
    curve = lambda *knots: CubicSpline(np.linspace(0, 1, len(knots)), np.array(knots, float))
    t = np.linspace(0, 1, 30)
    arm = curve((0, 0, 0), (4.5, 3.6, 0.6), (9.5, 6.2, 0.4), (14, 9.6, 0.0), (17, 12.6, 0.0))
    tips = [((23, 15.6, -0.6), (30, 15.4, -1.4), (37, 11.0, -2.0)), ((21.5, 9.6, -0.4), (27.0, 4.6, -1.2), (31.5, -3.0, -2.0)),
            ((19.6, 6.2, 0.0), (21.8, -2.0, -0.6), (22.6, -10.4, -1.4)), ((16.4, 6.0, 0.2), (14.6, -2.0, 0.0), (12.4, -10.0, -0.8))]
    fingers = [curve((17, 12.6, 0), *tip) for tip in tips]
    root = curve((17, 12.6, 0), (9.5, 6.2, 0.4), (3.0, 1.6, 0.4), (0, -2.0, 0.2), (0.4, -7.5, 0.0))
    vs, cs, fs, count = [], [], [], 0

    def add(v, f, c):
        nonlocal count
        vs.append(v), cs.append(c), fs.append(f + count)
        count += len(v)

    lines, across, down = fingers + [root], 15, 26
    for i in range(4):
        s, u = np.meshgrid(np.linspace(0, 1, across), np.linspace(0.0, 1, down), indexing="ij")
        dip = 1 - (0.20 if i < 3 else 0.26) * np.sin(np.pi * s) ** 0.8
        w = u * dip
        a, b = lines[i](w.ravel()), lines[i + 1](w.ravel())
        p = a + (b - a) * s.ravel()[:, None]
        p[:, 2] += (np.sin(np.pi * s) * w * 1.5 + 0.10 * np.sin(s * 26) * w * np.sin(np.pi * s)).ravel() # Filled by the air, with folds.
        ids = np.arange(across * down).reshape(across, down)
        q = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
        add(p, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), np.column_stack([np.ones(p.shape[0]), s.ravel(), u.ravel(), np.ones(p.shape[0])]))
    bone = lambda v: np.column_stack([np.ones(len(v)), np.zeros((len(v), 2)), np.zeros(len(v))])
    lump = 1 + 0.16 * np.cos(t * 4 * np.pi) ** 4
    for path, r in [(arm(t), np.interp(t, [0, 0.5, 1], [1.5, 0.95, 0.72]) * lump)] + [(f(t), np.interp(t, [0, 0.33, 0.66, 1], [0.55, 0.42, 0.28, 0.05]) * lump) for f in fingers]:
        v, f = _pipe(path, r)
        v += 0.10 * noise(v, 1.2, 3, 3)[:, None] * _unit(v - np.repeat(path, 9, 0))
        add(v, f, bone(v))
    v, f = _pipe(curve((17, 12.6, 0), (17.4, 15.0, 0.9), (19.4, 16.6, 1.4))(np.linspace(0, 1, 10)), np.linspace(0.6, 0.04, 10))
    add(v, f, bone(v))
    v, c, f = np.concatenate(vs), np.concatenate(cs), np.concatenate(fs)
    n = trimesh.Trimesh(v, f, process=False).vertex_normals
    write("b18_wing", [("part", v, n, c, f)])
    print("b18_wing:", len(f), "triangles")


def legs(look=False):
    """What is on the other side: he holds his legs up. The floor there is at 0, and he looks north, -Z."""
    how = Body(muscle=2.1, weight=0.1)
    pose = {"tilt": (0, 0, 180), "bend": (0, 0, 0), "leg_l": ((-0.30, 1, -0.30), (-0.05, 1, 0.42)), "leg_r": ((0.26, 1, -0.10), (0.16, 1, 0.52)), "foot_l": (-0.12, 0.22, -1), "foot_r": (0.2, 0.42, -1)}
    how.pose(pose)
    base = how.at["root"] - V(0, 0.10, 0)
    c = Flesh((-10, -2.0, -11), (12, 30, 11), 0.115)
    c.skin(posed(how, pose, LEGS, base))
    print({j: ((how.at[j] - base) * LEGS).round(1).tolist() for j in ("root", "upperleg01.L", "upperleg01.R", "lowerleg01.L", "lowerleg01.R", "foot.L", "foot.R", "toe2-1.L")})
    c.push(lambda p: 0.10 * noise(p, 3.0, 4, 3) + 0.07 * (0.5 - np.abs(noise(p, 1.2, 5, 3))), 0.6)
    for mark in (".L", ".R"):
        heel = (how.at["foot" + mark] - base) * LEGS
        c.egg(heel + V(0, -0.1, -0.1), V(1.0, 1.25, 1.3), 0.5) # The skin folds too sharply there.
        for toe in range(1, 6):
            p, q = ((how.at[f"toe{toe}-{i}{mark}"] - base) * LEGS for i in (1, 2))
            way = _unit((q - p)[None])[0]
            tip = q + way * 0.5
            c.bar([tip, tip + way * 0.8, tip + way * 1.5 + V(0, -0.3, 0), tip + way * 1.9 + V(0, -0.9, 0)], V(0.34, 0.3, 0.17, 0.03) * (1.4 if toe == 1 else 1), 0.05, Flesh.TOOTH)
    knee = [(how.at["lowerleg01" + m] - base) * LEGS for m in (".L", ".R")]
    size = lambda p: np.clip((21.0 - p[:, 1]) / 5.0, 0, 1) * (0.75 + 0.25 * (p[:, 1] < 12)) * (1 - 0.6 * np.max([np.exp(-np.linalg.norm(p - k - V(0, 0, -1.5), axis=1) ** 2 / 3) for k in knee], 0))
    # The hair grows toward his feet, which is up.
    c.fur(lambda p: _unit(np.column_stack([p[:, 0] * 0.01, np.ones(len(p)), np.full(len(p), 0.1)])), size, 3.0, 0.40, 11, curl=0.5, lift=0.95, steps=9, apart=1.35, order=lambda p: p[:, 1])
    c.finish("legs", 110000, V(*LEGS_AT), lambda v: size(v) * 1.5, look, keys=(CAVE_A, CAVE_B), low=-1.2)


def shaft(look=False):
    """Between hide and ice, from breast to thigh. It is used twice: once as it stands, by the lake, and once upside down."""
    c = Flesh((-2.5, -DEEP - 5.4, -2.7), (2.5, 5.4, 2.3), 0.05)
    p = c.points()
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    flat = p.reshape(-1, 3)
    lump = lambda wide, seed, octaves=3: noise(flat, wide, seed, octaves).reshape(x.shape)
    # Ice all round, cut away in shells as it breaks, with wider mouths.
    mouth = np.clip(1 - np.minimum(-y, y + DEEP) / 2.2, 0, 1)
    bore = np.hypot(x / (1.18 + 0.75 * mouth ** 2), (z + 0.42) / (1.12 + 0.55 * mouth ** 2)) - 1
    ice = -bore * 1.0 - 0.16 * (0.5 - np.abs(lump(1.5, 3, 4))) - 0.10 * lump(0.6, 4)
    ice = np.maximum(ice, np.maximum(y + 0.05 - 0.15 * lump(1.2, 9), -DEEP + 0.05 - y))
    c.put(ice, tuple(slice(0, n) for n in c.count), 0, 0)
    wall = 0.70 - z + 0.10 * lump(1.6, 7) + 0.10 * x * x - 0.12 * np.abs(x)
    ends = np.maximum(y - 4.9, -DEEP - 4.9 - y)
    wall = np.maximum(np.maximum(wall, ends), np.abs(x) - 2.3)
    c.put(wall, tuple(slice(0, n) for n in c.count), 0.08, 0)
    c.true()
    is_hide = lambda q: q[:, 2] > 0.42 + 0.10 * noise(q, 0.8, 2, 2)
    c.fur(_hide, lambda q: is_hide(q) * (c.out(q, 0.1)[:, 2] < 0.2) * 1.0, 1.15, 0.125, 5, curl=0.6, lift=1.0, steps=9, apart=1.15, order=lambda q: -q[:, 1])
    # Thicker ones to hold on to, left and right in turn.
    n = int((DEEP + 8) / 0.42)
    for i in range(n):
        m = 1 if i % 2 else -1
        a = V(m * 0.36, 3.6 - i * 0.42, 0.52)
        c.bar([a + V(-0.24 * m, 0.10, 0.1), a + V(0.02 * m, 0.02, -0.04), a + V(0.20 * m, -0.06, -0.02), a + V(0.32 * m, -0.24, 0.06), a + V(0.30 * m, -0.52, 0.12)], (0.05, 0.075, 0.075, 0.06, 0.02), 0.03, -1)
    c.finish("shaft", 90000, V(0, 0, 0), lambda q: is_hide(q) * 1.0, look, keys=(), low=-99, shell=True)


def tears(look=False):
    """The frozen tears of the one who lies on his back, as a thing of their own that can be broken off."""
    import figures
    how = figures.figures()["b18_reversed"]
    man = Body(**how["body"])
    man.pose(how["pose"])
    sys.path.insert(0, str(figures.HERE / "figures"))
    from b18 import visor
    mesh = visor(man)
    mesh.vertices[:, 1] -= how["sink"]
    figures.write("b18_visor", mesh, np.ones(len(mesh.vertices)))
    print("b18_visor", mesh.bounds.round(2).tolist())


MAKE = {"tears": tears, "head": head, "body": body, "wing": wing, "legs": legs, "shaft": shaft}
