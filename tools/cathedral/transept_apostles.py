#!/usr/bin/env python3
"""Carves the people of the astronomical clock: the twelve apostles, Christ and the rooster.

  tools/cathedral/transept_apostles.py            All of them, into art/models/cathedral_transept_apostles/
  tools/cathedral/transept_apostles.py peter      Only these (or rooster), kept in out/transept_apostles, and packs what is there
  tools/cathedral/transept_apostles.py --look DIR Also a picture of each, in DIR

They are sculpted by the finale's tool (tools/finale/figures.py), in the gown and mantle of an old carved saint, and
each carries what he is known by. They are painted here: the paint is in the points of the mesh, with the folds darkened.
Each stands on y = 0, faces +Z and is 1.68 m tall. The clock shows them at a fifth of that.
"""
import importlib.util
import json
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale"))
import figures as F
import sculpt

spec = importlib.util.spec_from_file_location("d87", ROOT / "tools/finale/figures/d87.py")
D = importlib.util.module_from_spec(spec)
spec.loader.exec_module(D)
_around, _last = D.around, []


def around(points, turn):
    """The outline of a slice of the trunk. One with too few points, as at a raised shoulder, takes the last one's."""
    if len(points) > 4:
        _last[:] = [_around(points, turn)]
    return _last[0]


D.around = around
KEPT = ROOT / "out/transept_apostles"
OUT = ROOT / "art/models/cathedral_transept_apostles"
GOLD, SILVER, WOOD, DARK, IRON, PAPER = "c9983f", "b9bcc0", "7a5230", "4a2f1e", "5d6166", "e6dcc2"


def rod(a, b, r=0.014, sides=8):
    return trimesh.creation.cylinder(r, segment=[a, b], sections=sides)


def block(size, at, way=None):
    """A box. `way` is the direction its height points."""
    m = trimesh.creation.box(size)
    if way is not None:
        m.apply_transform(trimesh.geometry.align_vectors([0, 1, 0], np.asarray(way, float) / np.linalg.norm(way)))
    m.apply_translation(at)
    return m


def flat(outline, thick, at, turn=(0, 0, 0)):
    """A cut-out plate standing upright, facing +Z."""
    from shapely.geometry import Polygon
    m = trimesh.creation.extrude_polygon(outline if not isinstance(outline, list) else Polygon(outline), thick)
    m.apply_translation([0, 0, -thick / 2])
    m.apply_transform(trimesh.transformations.euler_matrix(*np.radians(turn)))
    m.apply_translation(at)
    return m


def ring(r, thick, at, turn=(0, 0, 0), sides=18):
    m = trimesh.creation.torus(r, thick, major_sections=sides, minor_sections=6)
    m.apply_transform(trimesh.transformations.euler_matrix(*np.radians(turn)))
    m.apply_translation(at)
    return m


def palm(body, side="R"):
    return body.at["wrist." + side] * 0.35 + body.at["finger3-1." + side] * 0.65


def halo(body):
    head = body.at["head"] + [0, 0.10, -0.115]
    return [(ring(0.165, 0.011, head, sides=22), GOLD), (flat(_disc(0.16, 22), 0.006, head), "d8b058")]


def _disc(r, n=28):
    return [(r * np.cos(a), r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n, endpoint=False)]


def cross_halo(body):
    head = body.at["head"] + [0, 0.10, -0.115]
    return halo(body) + [(flat([(-0.022, 0), (0.022, 0), (0.034, 0.16), (-0.034, 0.16)], 0.014, head + [0, 0, 0.004], (0, 0, a)), "8a2a26") for a in (0, 90, -90)]


def book(side="L", cover="7a2430"):
    def add(body):
        p = palm(body, side) + [-0.03 if side == "L" else 0.03, 0.10, 0.0]
        return [(block((0.15, 0.21, 0.05), p), cover), (block((0.142, 0.198, 0.052), p + [0.006, 0, 0]), PAPER)] + [(block((0.156, 0.012, 0.056), p + [0, y, 0]), GOLD) for y in (-0.07, 0.07)]
    return add


def keys(body):
    p, made = palm(body), []
    for lean, color in ((-16, GOLD), (16, SILVER)):
        a = np.radians(lean)
        up = np.array([np.sin(a), np.cos(a), 0])
        side = np.array([np.cos(a), -np.sin(a), 0])
        q = p + [0, 0, 0.012 * np.sign(lean)]
        made += [(rod(q - up * 0.09, q + up * 0.24, 0.0125), color), (ring(0.042, 0.012, q - up * 0.13), color)]
        made += [(block((0.075, 0.085, 0.016), q + up * 0.195 + side * 0.045 * np.sign(lean), up), color), (block((0.04, 0.022, 0.018), q + up * 0.195 + side * 0.07 * np.sign(lean), up), DARK)]
    return made


def staff(top, color=WOOD, r=0.016, low=0.02):
    """Something long held upright in the right hand, down to the ground."""
    def add(body):
        p = palm(body)
        foot, head = np.array([p[0] - 0.02, low, p[2] + 0.02]), np.array([p[0] + 0.02, top, p[2] - 0.02])
        return [(rod(foot, head, r), color)] + (add.more(head) if add.more else [])
    add.more = None
    return add


def cross_staff():
    s = staff(1.95)
    s.more = lambda h: [(block((0.34, 0.034, 0.034), h - [0, 0.12, 0]), WOOD)]
    return s


def pilgrim():
    s = staff(1.74)
    def more(h):
        shell = [(0, -0.05)] + [(0.052 * np.sin(a) * (1 + 0.06 * np.cos(9 * a)), 0.052 * np.cos(a) * (1 + 0.06 * np.cos(9 * a))) for a in np.linspace(-2.2, 2.2, 28)]
        return [(trimesh.creation.icosphere(1, 0.034).apply_translation(h), WOOD), (flat(shell, 0.018, h + [0, -0.14, 0.024]), "e2cfa8"), (rod(h - [0, 0.24, 0], h - [0, 0.21, 0], 0.024), GOLD)]
    s.more = more
    return s


def club():
    s = staff(1.22, WOOD, 0.021)
    s.more = lambda h: [(trimesh.creation.capsule(0.22, 0.045, (8, 10)).apply_translation(h - [0, 0.1, 0]), WOOD)]
    return s


def axe():
    s = staff(1.5)
    s.more = lambda h: [(flat([(-0.02, -0.045), (0.13, -0.12), (0.155, 0.0), (0.13, 0.10), (-0.02, 0.045)], 0.022, h - [0, 0.12, 0]), IRON)]
    return s


def saw(body):
    p = palm(body)
    teeth = [(0.0, 0.0)] + [q for i in range(22) for q in ((0.012, i * 0.045 + 0.01), (0.0, i * 0.045 + 0.045))]
    blade = [(-0.12, 0.0)] + teeth + [(-0.09, 0.99)]
    at = np.array([p[0] + 0.05, 0.36, p[2] + 0.01])
    return [(flat(blade, 0.01, at, (0, 90, 0)), IRON), (rod(at + [0, -0.05, -0.05 + 0.1], at + [0, -0.05, 0.13], 0.015), WOOD), (rod(at + [0, 1.02, 0.02], at + [0, 1.02, 0.12], 0.015), WOOD)]


def square(body):
    p = palm(body)
    return [(flat([(0, -0.10), (0.036, -0.10), (0.036, 0.34), (0.27, 0.34), (0.27, 0.376), (0, 0.376)], 0.016, p - [0.018, 0, 0], (0, 14, 0)), WOOD)]


def saltire(body):
    p = body.at["pelvis"] if "pelvis" in body.at else body.at["spine05"]
    at = np.array([palm(body)[0] - 0.05, 0.78, palm(body)[2] - 0.02])
    return [(block((0.06, 1.5, 0.045), at, (np.sin(a), np.cos(a), 0)), c) for a, c in ((0.5, WOOD), (-0.5, "6d4829"))]


def chalice(body):
    p = palm(body) + [0.0, 0.03, 0.02]
    cup = trimesh.creation.revolve([(0, -0.09), (0.05, -0.09), (0.045, -0.078), (0.012, -0.06), (0.012, -0.03), (0.022, -0.015), (0.012, 0), (0.016, 0.02), (0.05, 0.05), (0.058, 0.12), (0.05, 0.12), (0.04, 0.06), (0, 0.045)], sections=18)
    cup.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2, [1, 0, 0]))
    return [(cup.apply_translation(p), GOLD)]


def knife(body):
    p = palm(body)
    return [(rod(p - [0, 0.06, 0], p + [0, 0.05, 0], 0.014), DARK), (flat([(-0.018, 0), (0.018, 0), (0.016, 0.15), (-0.018, 0.21)], 0.008, p + [0, 0.05, 0], (0, 60, 0)), SILVER)]


def boat(body):
    """A small ship, such as Jude carries for his journeys."""
    p = (palm(body) + palm(body, "L")) / 2 + [0, 0.055, 0.03]
    rows = []
    for t in np.linspace(-1, 1, 11):
        wide, deep = 0.052 * max(1 - abs(t) ** 2.4, 0.03), 0.06
        lift = 0.05 * t * t
        rows.append([(t * 0.16, lift - deep * np.cos(a), wide * np.sin(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, 9)])
    v = np.array(rows).reshape(-1, 3)
    f = [q for i in range(10) for j in range(8) for q in ((i * 9 + j, i * 9 + j + 1, i * 9 + 10 + j), (i * 9 + j, i * 9 + 10 + j, i * 9 + 9 + j))] + [(i * 9, i * 9 + 9, i * 9 + 17) for i in range(10)] + [(i * 9, i * 9 + 17, i * 9 + 8) for i in range(10)]
    hull = trimesh.Trimesh(v, f, process=False)
    return [(hull.apply_translation(p), WOOD), (rod(p, p + [0, 0.26, 0], 0.007), DARK), (flat([(-0.075, 0.05), (0.085, 0.05), (0.075, 0.22), (-0.065, 0.22)], 0.006, p + [0, 0, 0.012]), PAPER), (block((0.17, 0.01, 0.01), p + [0, 0.225, 0.01]), DARK)]


def two(*all_):
    return lambda body: [q for one in all_ for q in one(body)]


# Arms: the right one holds something upright, the left one a book or the mantle. The body faces +Z, so its right hand is at -X.
HOLD = {"arm_r": ((-0.30, -1, 0.12), (-0.18, 0.22, 1)), "curl_r": 0.95}
LOW = {"arm_r": ((-0.30, -1, 0.10), (-0.22, -0.28, 1)), "curl_r": 0.95}
BOOK = {"arm_l": ((0.24, -1, 0.10), (-0.30, 0.12, 1)), "curl_l": 0.55}
BREAST = {"arm_l": ((0.24, -1, 0.12), (-0.75, 0.42, 0.62)), "curl_l": 0.12}
SIDE = {"arm_l": ((0.24, -1, 0.05), (0.05, -0.75, 0.6)), "curl_l": 0.3}
BLESS = {"arm_r": ((-0.30, -1, 0.14), (-0.16, 0.95, 0.42)), "hand_r": (0.0, 1, 0.12), "curl_r": 0.12, "arm_l": ((0.24, -1, 0.12), (-0.45, 0.2, 0.9)), "curl_l": 0.2}

# name: (seed, years, weight, hair, its color, beard, arms, things, gown, mantle)
WHO = {
    "peter": (3, 0.85, 0.2, "short", "b9b4aa", 0.045, {**HOLD, **BOOK}, two(keys, book("L")), "35558f", "c79a3c"),
    "andrew": (11, 0.9, -0.1, "long", "a8a196", 0.10, {**HOLD, **BREAST}, saltire, "7d2f2a", "4c7050"),
    "james": (17, 0.45, 0.0, "long", "4a2f1e", 0.07, {**HOLD, **BOOK}, two(pilgrim(), book("L", "35558f")), "cdbf9c", "8a4a2c"),
    "john": (23, 0.05, -0.3, "long", "a5773c", False, {**HOLD, "arm_r": ((-0.26, -1, 0.15), (0.22, 0.22, 1)), "curl_r": 0.7, **SIDE}, chalice, "4c7050", "a8322d"),
    "philip": (29, 0.4, -0.2, "short", "5d3c22", 0.03, {**HOLD, **BREAST}, cross_staff(), "c79a3c", "4b3a78"),
    "bartholomew": (31, 0.55, 0.1, "curly", "2f2018", 0.06, {**HOLD, **BOOK}, two(knife, book("L", "4c7050")), "e2d9c2", "8a2f45"),
    "thomas": (37, 0.25, -0.1, "short", "6b4526", 0.025, {**HOLD, **SIDE}, square, "8a5a2c", "3d6a86"),
    "matthew": (41, 0.7, 0.1, "long", "8d857a", 0.09, {**HOLD, **BOOK, "curl_r": 0.8}, book("L", "a8322d"), "3f5d3c", "b5662c"),
    "james_less": (43, 0.35, 0.0, "long", "7a5230", 0.05, {**LOW, **BOOK}, two(club(), book("L", "35558f")), "8a2f45", "cdbf9c"),
    "jude": (47, 0.5, 0.0, "curly", "4a2f1e", 0.05, {**HOLD, "arm_r": ((-0.26, -1, 0.15), (0.22, 0.1, 1)), "curl_r": 0.4, **BOOK, "curl_l": 0.4}, boat, "c9b48a", "3f6b4c"),
    "simon": (53, 0.8, -0.2, "short", "9b948a", 0.08, {**HOLD, **SIDE}, saw, "4b3a78", "c08a3a"),
    "matthias": (59, 0.6, 0.0, "short", "5f5a52", 0.06, {**HOLD, **BREAST}, axe(), "35558f", "9c3a2c"),
    "christ": (61, 0.25, -0.1, "long", "5d3c22", 0.045, BLESS, None, "efe6d2", "a3262c"),
}
FLESH = "c98f6c"


def linear(color):
    c = np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def carve(name):
    """The figure's corners, with paint. Edges between two paints stay sharp."""
    seed, old, weight, hair, tint, beard, arms, things, gown, mantle = WHO[name]
    points = [] # (where, color)
    note = lambda mesh, color: points.append((np.asarray(mesh.vertices).copy(), color)) or mesh
    kept = {k: getattr(sculpt, k) for k in ("skin", "eyes", "locks")}, F.crisp
    late = [] # The body is moved down to the ground after these two are made.
    sculpt.skin = lambda *a: late.append((kept[0]["skin"](*a), FLESH)) or late[-1][0]
    sculpt.eyes = lambda *a: late.append((kept[0]["eyes"](*a), "e8e0d4")) or late[-1][0]
    F.crisp = lambda m: note(kept[1](m), mantle)
    def locks(*a):
        made = kept[0]["locks"](*a)
        for mesh, color in late:
            note(mesh, color)
        return None if made is None else note(made, tint)
    sculpt.locks = locks
    def worn(body):
        return note(D.gown(body), gown)
    def held(body):
        parts = (cross_halo if name == "christ" else halo)(body) + (things(body) if things else [])
        for mesh, color in parts:
            fine = mesh.copy().subdivide_to_size(0.02) if len(mesh.faces) else mesh
            note(fine, color)
        made = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for m, _ in parts])
        held.mesh, held.color = parts, None
        held.hands = [palm(body, "L"), palm(body, "R")]
        return made
    legs = D.STAND
    how = {"seed": seed, "body": {"old": old, "weight": weight, "height": 1.68}, "hair": hair, "beard": beard, "face": "calm", "faces": 1500,
           "pose": {**legs, **arms, "head": (6, 0, 0)}, "under": [worn], "cloth": [{"kind": "cloak", "length": 1.3, "open": 0.45, "neck": 0.1}], "add": [held]}
    try:
        whole, tone, lens = F.carve(name, how)
    finally:
        for k, v in kept[0].items():
            setattr(sculpt, k, v)
        F.crisp = kept[1]
    # Things held are left as they were made, and the rest is thinned.
    own = cKDTree(np.concatenate([np.asarray(m.vertices) for m, _ in held.mesh]))
    of_thing = (own.query(whole.vertices)[0] < 1e-6)[whole.faces].all(1)
    lens.of_hair = lens.of_hair[~of_thing]
    rest = whole.submesh([np.flatnonzero(~of_thing)], append=True, repair=False)
    ids = cKDTree(whole.vertices).query(rest.vertices)[1]
    thin, gray = F.thinned(rest, F.Tone(np.asarray(tone)[ids]), lens, how["faces"])
    # Skin shows only at the head, the hands and the feet. Elsewhere it is close under the cloth and would come through.
    for i, (p, color) in enumerate(points):
        if color == FLESH:
            shows = (p[:, 1] > 1.405) & (abs(p[:, 0]) < 0.12) | (p[:, 1] < 0.09) | (np.min([np.linalg.norm(p - h, axis=1) for h in held.hands], 0) < 0.125)
            points[i] = (p[shows], color)
    tree, colors = cKDTree(np.concatenate([p for p, _ in points])), np.concatenate([np.tile(linear(c), (len(p), 1)) for p, c in points])
    middle = thin.triangles_center
    paint = colors[tree.query(middle)[1]]
    shade = np.clip(F.gray_of(gray), 0.05, 1)[thin.faces] ** 0.6
    v = thin.vertices[thin.faces].reshape(-1, 3)
    n = thin.vertex_normals[thin.faces].reshape(-1, 3)
    c = (paint[:, None] * (0.30 + 0.75 * shade[:, :, None])).reshape(-1, 3)
    for mesh, color in held.mesh:
        flat_ = np.repeat(mesh.face_normals, 3, 0)
        soft = mesh.vertex_normals[mesh.faces].reshape(-1, 3)
        smooth = (flat_ * soft).sum(1, keepdims=True) > 0.8
        v, n, c = np.vstack([v, mesh.vertices[mesh.faces].reshape(-1, 3)]), np.vstack([n, np.where(smooth, soft, flat_)]), np.vstack([c, np.tile(linear(color), (len(flat_), 1))])
    return v.astype("f4"), n.astype("f4"), np.clip(c, 0, 1).astype("f4")


def rooster():
    """Saint Peter's cockerel, crowing. Half a meter tall on y = 0, and facing -X."""
    from skimage import measure
    step = 0.0065
    x, y, z = np.meshgrid(np.arange(-0.27, 0.36, step), np.arange(-0.02, 0.56, step), np.arange(-0.12, 0.12, step), indexing="ij")
    p = np.stack([x, y, z], -1).astype("f4")
    def limb(path, radii, flat=1.0):
        """A round bar along a path, whose thickness changes. `flat` thins it from side to side."""
        q, out = p * [1, 1, 1 / flat], np.full(x.shape, 9.0, "f4")
        for a, b, ra, rb in zip(path, path[1:], radii, radii[1:]):
            a, b = np.array(a) * [1, 1, 1 / flat], np.array(b) * [1, 1, 1 / flat]
            t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            out = np.minimum(out, np.linalg.norm(q - a - t[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * t))
        return out
    def curve(a, b, c, n=9):
        t = np.linspace(0, 1, n)[:, None]
        return list((1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t ** 2 * np.array(c))
    def join(a, b, k):
        h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
        return b * (1 - h) + a * h - k * h * (1 - h)
    # The breast, the neck and the lifted head
    body = join(limb([(-0.055, 0.215, 0), (0.05, 0.2, 0), (0.12, 0.225, 0)], [0.082, 0.074, 0.04]), limb(curve((-0.075, 0.25, 0), (-0.125, 0.33, 0), (-0.105, 0.42, 0)), np.linspace(0.066, 0.03, 9)), 0.03)
    body = join(body, limb([(-0.105, 0.425, 0), (-0.13, 0.437, 0)], [0.032, 0.026]), 0.012)
    for side in (-1, 1): # Hackles down the neck, the wing in three rows of feathers, and the thigh
        for i in range(5):
            body = join(body, limb(curve((-0.1 + i * 0.012, 0.39, side * 0.018), (-0.1 + i * 0.028, 0.33, side * 0.05), (-0.105 + i * 0.036, 0.262 - i * 0.004, side * (0.062 - i * 0.002))), np.linspace(0.008, 0.012, 9)), 0.006)
        for i in range(5):
            body = join(body, limb(curve((-0.055 + i * 0.008, 0.248 - i * 0.017, side * 0.072), (0.03, 0.245 - i * 0.022, side * 0.092), (0.125 - i * 0.012, 0.222 - i * 0.02, side * 0.058)), np.linspace(0.012, 0.007, 9)), 0.004)
        body = join(body, limb([(0.0, 0.17, side * 0.034), (0.012, 0.105, side * 0.036)], [0.044, 0.017]), 0.02)
    # The tail: long plumes that rise and fall over, in two sides that nearly touch
    for i, (up, out, end) in enumerate([(0.52, 0.17, (0.3, 0.33)), (0.49, 0.2, (0.315, 0.25)), (0.44, 0.2, (0.3, 0.185)), (0.38, 0.2, (0.265, 0.14)), (0.31, 0.19, (0.225, 0.12)), (0.55, 0.12, (0.25, 0.42))]):
        for side in (-1, 1):
            lean = side * (0.008 + 0.006 * (i % 3))
            body = join(body, limb(curve((0.1, 0.235, lean * 0.6), (out, up + 0.06, lean * 1.6), (*end, lean * 2.2)), [0.017, 0.018, 0.018, 0.018, 0.018, 0.017, 0.016, 0.012, 0.005], 0.42), 0.005)
    beak = np.minimum(limb([(-0.148, 0.447, 0), (-0.196, 0.468, 0)], [0.013, 0.003]), limb([(-0.148, 0.432, 0), (-0.184, 0.433, 0)], [0.009, 0.003]))
    legs = np.full(x.shape, 9.0, "f4")
    for side in (-1, 1):
        ankle = (0.01, 0.02, side * 0.036)
        legs = np.minimum(legs, limb([(0.012, 0.11, side * 0.036), ankle], [0.0095, 0.0085]))
        for toe in ((-0.055, 0.008, side * 0.036), (-0.042, 0.008, side * 0.036 + 0.03), (-0.042, 0.008, side * 0.036 - 0.03), (0.05, 0.008, side * 0.036)):
            legs = np.minimum(legs, limb([ankle, toe], [0.009, 0.0055]))
    red = np.minimum(limb([(-0.128, 0.418, 0), (-0.13, 0.39, 0)], [0.009, 0.013], 0.7), limb([(-0.14, 0.45, 0), (-0.11, 0.462, 0), (-0.08, 0.448, 0)], [0.012, 0.014, 0.01], 0.6))
    for a, b in (((-0.138, 0.455, 0), (-0.147, 0.487, 0)), ((-0.12, 0.46, 0), (-0.122, 0.5, 0)), ((-0.1, 0.458, 0), (-0.095, 0.496, 0)), ((-0.083, 0.45, 0), (-0.07, 0.478, 0))):
        red = np.minimum(red, limb([a, b], [0.012, 0.006], 0.6))
    eyes = np.minimum(*[limb([(-0.125, 0.446, s * 0.024), (-0.126, 0.446, s * 0.0245)], [0.0062, 0.0062]) for s in (-1, 1)])
    layers = [body, beak, legs, red, eyes]
    v, f, _, _ = measure.marching_cubes(np.minimum.reduce(layers), 0, spacing=(step,) * 3)
    v += [x[0, 0, 0], y[0, 0, 0], z[0, 0, 0]]
    mesh = trimesh.Trimesh(v, f)
    if mesh.volume < 0:
        mesh.invert()
    trimesh.smoothing.filter_taubin(mesh, iterations=4)
    mesh = mesh.simplify_quadric_decimation(face_count=5200)
    from scipy.interpolate import RegularGridInterpolator
    axes = (x[:, 0, 0], y[0, :, 0], z[0, 0, :])
    middle = mesh.triangles_center
    near = np.stack([RegularGridInterpolator(axes, one, bounds_error=False, fill_value=9.0)(middle) for one in layers], 1)
    near[:, 1:] -= 0.0015
    paint = np.array([linear(c) for c in (GOLD, "d8a53a", "b98a35", "b03324", DARK)])[near.argmin(1)]
    corners = mesh.faces.reshape(-1)
    return mesh.vertices[corners].astype("f4"), mesh.vertex_normals[corners].astype("f4"), np.repeat(paint, 3, 0).astype("f4")


def pack():
    """Every figure that was carved, in one file."""
    blob, views, accessors, meshes, nodes = b"", [], [], [], []
    def put(data, kind, component, target, more={}):
        nonlocal blob
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind, **more})
        blob += raw
        return len(accessors) - 1
    for name in [*WHO, "rooster"]:
        path = KEPT / f"{name}.npz"
        if not path.exists():
            continue
        v, n, c = (np.load(path)[k] for k in "vnc")
        key = np.column_stack([np.round(v * 20000), np.round(n * 60), np.round(c * 255)]).astype("i4")
        _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
        v, n, c, f = v[first], n[first] / np.maximum(np.linalg.norm(n[first], axis=1, keepdims=True), 1e-9), c[first], back.reshape(-1)
        f = f.reshape(-1, 3)
        f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])].reshape(-1)
        rgba = np.column_stack([np.round(c * 65535), np.full(len(c), 65535)]).astype("<u2")
        attributes = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, 34962, {"min": v.min(0).tolist(), "max": v.max(0).tolist()}), "NORMAL": put(n.astype("<f4"), "VEC3", 5126, 34962),
                      "COLOR_0": put(rgba, "VEC4", 5123, 34962, {"normalized": True})}
        nodes.append({"mesh": len(meshes), "name": name})
        meshes.append({"name": name, "primitives": [{"attributes": attributes, "indices": put(f.astype("<u2" if len(v) < 65535 else "<u4"), "SCALAR", 5123 if len(v) < 65535 else 5125, 34963), "material": 0}]})
        print(name, len(f) // 3, "triangles")
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
                       "materials": [{"name": "painted_wood", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.6}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "cathedral_transept_apostles.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(len(blob) // 1024, "KB")


def picture(name, folder, size=420):
    from PIL import Image
    v, n, c = (np.load(KEPT / f"{name}.npz")[k] for k in "vnc")
    mesh = trimesh.Trimesh(v, np.arange(len(v)).reshape(-1, 3), process=False)
    shots = []
    for yaw in (-15, 60):
        a = np.radians(yaw)
        turn = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]]).T
        p, q = v @ turn, n @ turn
        light = np.clip(q @ (np.array([-0.5, 0.6, 0.7]) / 1.05), 0, 1) * 0.8 + 0.25
        color = np.clip(c * light[:, None], 0, 1) ** (1 / 2.2) * 255
        k = size / (0.62 if name == "rooster" else 2.05)
        x, y = size / 2 + p[:, 0] * k, size - 10 - p[:, 1] * k
        image, deep = np.full((size, size, 3), 34.0), np.full((size, size), -9.0)
        for i in range(0, len(p), 3):
            xs, ys = x[i:i + 3], y[i:i + 3]
            x0, x1, y0, y1 = int(max(xs.min(), 0)), int(min(xs.max() + 1, size - 1)), int(max(ys.min(), 0)), int(min(ys.max() + 1, size - 1))
            if x1 < x0 or y1 < y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
            if abs(d) < 1e-9:
                continue
            a_ = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / d
            b_ = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / d
            c_ = 1 - a_ - b_
            z = a_ * p[i, 2] + b_ * p[i + 1, 2] + c_ * p[i + 2, 2]
            hit = (a_ >= -1e-6) & (b_ >= -1e-6) & (c_ >= -1e-6) & (z > deep[gy, gx])
            deep[gy[hit], gx[hit]] = z[hit]
            image[gy[hit], gx[hit]] = color[i]
        shots.append(image)
    Image.fromarray(np.concatenate(shots, 1).astype("u1")).save(Path(folder) / f"apostle_{name}.png")


if __name__ == "__main__":
    args = sys.argv[1:]
    folder = args.pop(args.index("--look") + 1) if "--look" in args else None
    names = [a for a in args if a in WHO or a == "rooster"] or ([] if "pack" in args else [*WHO, "rooster"])
    KEPT.mkdir(parents=True, exist_ok=True)
    for name in names:
        v, n, c = rooster() if name == "rooster" else carve(name)
        np.savez_compressed(KEPT / f"{name}.npz", v=v, n=n, c=c)
        print(name, "carved", flush=True)
        if folder:
            picture(name, folder)
    pack()
