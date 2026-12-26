#!/usr/bin/env python3
"""The eagle of 92, made of feathers of light, as it moves from the letter M to a bird that lowers its wing.

  tools/finale/land/p92_eagle.py [--look PICTURE]

Every feather is a bent blade with a place in a skeleton. The skeleton goes through FRAMES poses, and for each
the points of all feathers are written down, and where each of BIRDS lights sits on them. A shader reads the
poses from a picture. tools/finale/p92_pack.gd turns what this writes in out/p92/ into art/models/finale_p92/*.res.
Coordinates are the level's own.
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from rock import ROOT

FRAMES = 18
OPEN = 9 # The pose with both wings spread. Before it the M opens, after it one wing comes down.
BIRDS = 12288
ALONG, WIDTH = 8, 3 # Points of a feather.
HOME = np.array([0.0, 53.0, -92.0])
CREST = np.array([0.0, 16.45, -43.4]) # The upper end of the wing one walks on, and its lower end.
FOOT = np.array([3.0, 0.05, -1.2])
OUT = ROOT / "out/p92"
own = np.random.default_rng(1892)


def ease(a, b, x):
    x = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def way_height(z):
    """How high the wing that can be walked on is, by how far down the page: a soft S."""
    t = np.clip((np.asarray(z, float) - CREST[2]) / (FOOT[2] - CREST[2]), 0, 1)
    s = 0.72 * t + 0.28 * t * t * (3 - 2 * t)
    return CREST[1] + (FOOT[1] - CREST[1]) * s


def way_middle(z):
    t = np.clip((np.asarray(z, float) - CREST[2]) / (FOOT[2] - CREST[2]), 0, 1)
    return CREST[0] + (FOOT[0] - CREST[0]) * t + 2.6 * np.sin(t * np.pi)


# A pose: the plane of the wing (three turns in degrees: about y, x and z), the angles of upper arm, forearm and hand
# in it, the ways the feathers point at the shoulder, the wrist and the tip, and how long arms and feathers are.
FOLDED = dict(turn=(0, 0, 0), arm=(74, 12, -62), fan=(-92, -93, -96), long=0.80, blade=(0.72, 0.62), lift=0.0)
SPREAD = dict(turn=(-12, 0, 0), arm=(44, 12, 10), fan=(-98, -58, 34), long=1.16, blade=(1.12, 1.28), lift=0.0)
RAISED = dict(turn=(-18, 0, 0), arm=(56, 34, 26), fan=(-86, -30, 58), long=1.12, blade=(1.10, 1.26), lift=0.0)


def mix(a, b, k):
    return {name: tuple(np.array(a[name], float) * (1 - k) + np.array(b[name], float) * k) if isinstance(a[name], tuple) else a[name] * (1 - k) + b[name] * k for name in a}


def rotation(turn):
    y, x, z = np.radians(turn)
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz


BONES = (15.0, 19.0, 15.0)
# The rows of a wing: name, how many, from where to where along the arm, how long, how wide, how far below the bone, in front.
ROWS = [("flight", 26, 0.10, 1.0, 1.0, 2.3, 0.0, 0.0), ("greater", 30, 0.06, 0.97, 0.52, 1.75, 0.0, 0.5), ("median", 34, 0.04, 0.95, 0.31, 1.45, 0.02, 0.9),
        ("lesser", 38, 0.02, 0.93, 0.19, 1.15, 0.03, 1.25), ("edge", 42, 0.0, 0.92, 0.10, 0.85, -0.02, 1.5)]


def wing(side, pose, chest):
    """Feathers of one wing: roots, ways, sides, lengths, widths, bends. side 1 is the viewer's right."""
    basis = rotation((pose["turn"][0] * side, pose["turn"][1], pose["turn"][2] * side))
    basis = basis @ np.diag([side, 1, 1])
    a = np.radians(pose["arm"])
    joints = [np.zeros(2)]
    for bone, angle in zip(BONES, a):
        joints.append(joints[-1] + bone * pose["long"] * np.array([np.cos(angle), np.sin(angle)]))
    joints = np.array(joints)
    marks = np.concatenate([[0], np.cumsum(BONES)]) / sum(BONES)
    made = []
    for name, count, q0, q1, long, wide, drop, front in ROWS:
        q = np.linspace(q0, q1, count)
        at = np.column_stack([np.interp(q, marks, joints[:, 0]), np.interp(q, marks, joints[:, 1])])
        # Round the wrist and the elbow the row does not break.
        smooth = ndimage.gaussian_filter1d(at, 1.6, axis=0, mode="nearest")
        fan = np.radians(np.interp(q, [0, 0.62, 1.0], pose["fan"]) if name == "flight" else np.interp(q, [0, 0.62, 1.0], [pose["fan"][0], pose["fan"][1] - 4, pose["fan"][2] * 0.75 - 8]))
        # The flight feathers of the hand are the longest, but not the very last.
        size = np.interp(q, [0, 0.35, 0.62, 0.86, 1.0], [15, 17.5, 22, 31, 25]) * np.interp(q, [0, 0.55, 0.7, 1], [pose["blade"][0], pose["blade"][0], pose["blade"][1], pose["blade"][1]])
        way = np.column_stack([np.cos(fan), np.sin(fan)])
        root = smooth + way * drop * 10
        flat = np.column_stack([root, np.full(count, front)])
        ways = np.column_stack([way, np.full(count, -0.02)])
        across = np.column_stack([-way[:, 1], way[:, 0], np.zeros(count)]) # Toward the front edge.
        bend = np.interp(q, [0, 0.6, 1], [-0.05, -0.10, -0.16]) * (1.0 if name == "flight" else 0.6)
        made.append((chest + (flat + [6.0, 0, 0]) @ basis.T, ways @ basis.T, across @ basis.T, size * long, np.full(count, wide) * (1.25 if name == "flight" else 1.0) * np.interp(q, [0, 0.7, 1], [1.15, 1.0, 0.85]), bend * np.ones(count), {"row": name, "q": q, "side": side}))
    return made


def body(chest, breath=0.0):
    """Breast, neck, head, thighs and tail."""
    made = []

    def add(name, root, angle, long, wide, bend, q):
        angle = np.radians(np.asarray(angle, float))
        way = np.column_stack([np.cos(angle), np.sin(angle), np.full(len(angle), -0.05)])
        across = np.column_stack([-np.sin(angle), np.cos(angle), np.zeros(len(angle))])
        made.append((chest + np.asarray(root, float), way, across, np.asarray(long, float) * np.ones(len(angle)), np.asarray(wide, float) * np.ones(len(angle)), np.asarray(bend, float) * np.ones(len(angle)), {"row": name, "q": np.asarray(q, float) * np.ones(len(angle)), "side": 0}))

    # The tail, a fan with a lily's three parts.
    n = 13
    k = np.linspace(-1, 1, n)
    add("tail", np.column_stack([k * 2.4, np.full(n, -15.0) - np.abs(k) * 0.4, -0.6 - np.abs(k) * 0.4]), -90 + k * 34, 21 - 5.5 * np.abs(k) ** 1.5, 2.1, k * 0.16, 0.95)
    n = 9
    k = np.linspace(-1, 1, n)
    add("tail_cover", np.column_stack([k * 2.0, np.full(n, -13.0), np.full(n, 0.3)]), -90 + k * 26, 9 - 2 * np.abs(k), 1.7, k * 0.12, 0.85)
    # Thighs and feet.
    for side in (-1, 1):
        rows = [(r, i) for r in range(6) for i in range(6 - r // 2)]
        r, i = np.array(rows).T
        wide = 3.0 - r * 0.36
        x = side * (5.0 + r * 0.95) + (i / (5 - r // 2) - 0.5) * 2 * wide
        add("thigh", np.column_stack([x, -7.0 - r * 1.75, 1.6 - np.abs(x - side * 6) * 0.2 + r * 0.05]), -90 + side * 22 + (x - side * (5.0 + r * 0.95)) * 5, 3.6, 0.95, 0, 0.6 + r * 0.04)
        toes = np.array([-150, -112, -70, -30.0]) if side > 0 else np.array([-150, -110, -68, -30.0])
        add("claw", np.column_stack([np.full(4, side * 11.0), np.full(4, -18.6), np.full(4, 1.8)]), toes, [4.2, 4.8, 4.8, 4.2], 0.42, [0.32, 0.18, -0.18, -0.32], 0.9)
        add("claw", [[side * 10.4, -15.5, 1.7]], [-90 + side * 16], [4.2], 0.62, 0, 0.88)
    # The breast, in scales that lie over one another.
    for r in range(17):
        y = 10.5 - r * 1.55
        half = 7.6 * np.sqrt(max(1 - ((y + 2.0) / 14.8) ** 2, 0.05))
        n = max(3, int(round(half * 2 / 1.55)))
        k = (np.arange(n) + 0.5 * (r % 2)) / max(n - 1 + 0.5, 1) * 2 - 1
        add("breast", np.column_stack([k * half, np.full(n, y), 2.6 * np.sqrt(np.clip(1 - k * k * 0.9, 0, 1)) - r * 0.03]), -90 + k * 20, 3.3 + 0.03 * r, 1.05, k * 0.1, 0.10 + 0.4 * r / 17)
    # The neck rises and turns, and its feathers are long and pointed.
    t = np.linspace(0, 1, 13)
    spine = np.column_stack([0.6 + 1.5 * np.sin(t * 2.6), 9.5 + 14.5 * t, np.zeros(13)])
    for r in range(13):
        half = 5.6 - 2.3 * t[r] + 0.5 * np.sin(t[r] * 9)
        n = 7 if r < 8 else 6
        k = (np.arange(n) + 0.5 * (r % 2)) / (n - 0.5) * 2 - 1
        add("neck", spine[r] + np.column_stack([k * half, np.zeros(n), 2.4 * np.sqrt(np.clip(1 - k * k, 0, 1)) + 0.4]), -90 + k * 30 + 8 * np.sin(r), 4.6 - 1.1 * t[r], 0.82, k * 0.12 + 0.05, 0.1 + 0.25 * t[r])
    # The head looks to the viewer's left. Rows of short feathers go back from the beak.
    eye = np.array([-2.2, 27.0, 2.2])
    for r in range(7):
        turn = np.linspace(-62, 88, 5 + r)
        d = (1.5 + r * 0.72) * 1.18
        root = eye + np.column_stack([np.cos(np.radians(turn)) * d * 1.02 + 0.3, np.sin(np.radians(turn)) * d * 0.86, -np.full(len(turn), 0.18 * r) - 0.3])
        add("head", root, turn * 0.72 - 14 + 4 * np.sin(np.arange(len(turn))), 2.3 + 0.32 * r, 0.66 + 0.035 * r, 0.12, 0.34 + 0.02 * r)
    add("crest", eye + np.array([[2.6, 3.2, -0.6], [3.7, 2.3, -0.7], [4.4, 1.2, -0.8], [4.8, 0.0, -0.9]]), [34, 20, 4, -12], [5.0, 5.6, 5.4, 4.8], 0.7, [-0.25, -0.25, -0.22, -0.2], 0.45)
    # Beak: upper and lower, a brow over the eye.
    add("beak", eye + np.array([[-0.9, 0.35, 0.5]]), [176], [7.6], 1.75, 0.50, 0.42)
    add("beak", eye + np.array([[-0.9, -1.35, 0.3]]), [188], [4.6], 0.85, 0.10, 0.42)
    add("beak", eye + np.array([[-2.4, 1.35, 0.7]]), [-6], [5.0], 0.42, 0.10, 0.44)
    return made


def pose_of(frame):
    """The whole eagle in one frame: its feathers, all in the same order."""
    if frame <= OPEN:
        k = frame / OPEN
        # The wings are thrown up before they settle.
        p = mix(FOLDED, RAISED, ease(0.0, 0.62, k)) if k < 0.62 else mix(RAISED, SPREAD, ease(0.62, 1.0, k))
        parts = wing(-1, p, HOME + [0, 6.5, 0]) + wing(1, p, HOME + [0, 6.5, 0]) + body(HOME)
        return gather(parts)
    k = (frame - OPEN) / (FRAMES - 1 - OPEN)
    # First a breath upward, then it leans forward and lays its left wing on the page.
    rise = np.sin(np.pi * np.clip(k / 0.35, 0, 1))
    down = ease(0.12, 1.0, k)
    chest = HOME + np.array([-3.0, -8.0, 20.0]) * down + [0, 2.0 * rise, 0]
    other = mix(SPREAD, RAISED, 0.25 * rise + 0.45 * down)
    left = mix(SPREAD, RAISED, 0.5 * rise)
    parts_a = wing(-1, other, chest + [0, 6.5, 0])
    laid = laid_wing(chest + [0, 6.5, 0])
    before = wing(1, left, chest + [0, 6.5, 0])
    lerped = []
    for a, b in zip(before, laid):
        turn = lambda x, y: (x * (1 - down) + y * down)
        way, across = turn(a[1], b[1]), turn(a[2], b[2])
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        across -= way * (across * way).sum(1, keepdims=True)
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        swing = np.array([4.0, 5.0, 14.0]) * np.sin(np.pi * down) * a[6]["q"][:, None] # The tip swings out toward the player.
        lerped.append((turn(a[0], b[0]) + swing, way, across, turn(a[3], b[3]), turn(a[4], b[4]), turn(a[5], b[5]), a[6]))
    made = gather(parts_a + lerped + body(chest))
    made["down"] = down
    return made


def laid_wing(chest):
    """The left wing on the page: the arm comes over the crest beside the gate, the long feathers lie down the slope."""
    made = []
    line = np.array([chest + [5, 1, 0], [14.0, 36.0, -60.0], [9.0, 20.5, -47.0], [5.5, 16.0, -39.0]])
    marks = np.array([0, 0.35, 0.72, 1.0])
    for name, count, q0, q1, long, wide, drop, front in ROWS:
        q = np.linspace(q0, q1, count)
        at = np.column_stack([np.interp(q, marks, line[:, i]) for i in range(3)])
        at = ndimage.gaussian_filter1d(at, 2.0, axis=0, mode="nearest")
        hand = ease(0.5, 0.72, q)[:, None]
        # From the hand they reach the page, spread like fingers. Those of the arm trail behind it.
        spread = np.interp(q, [0.5, 1.0], [-1, 1])
        z = np.full(count, FOOT[2]) - 6.0 * np.abs(spread) ** 2 - (1 - long) * 34
        tip = np.column_stack([way_middle(z) + spread * 6.4, way_height(z) - 0.25, z])
        start = np.column_stack([way_middle(np.full(count, -40.0)) + spread * 2.6, np.full(count, 15.0), np.full(count, -40.0)])
        at = at * (1 - hand) + start * hand
        reach = tip - at
        size = np.linalg.norm(reach, axis=1)
        trail = np.column_stack([np.full(count, -0.30), np.full(count, -0.78), np.full(count, -0.10)])
        way = reach / size[:, None] * hand + trail * (1 - hand)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        n = np.array([0.0, 0.9, 0.43]) * hand + np.array([0.2, 0.2, 0.95]) * (1 - hand)
        across = np.cross(n, way)
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        lengths = size * hand[:, 0] + (18 * long + 3) * (1 - hand[:, 0])
        made.append((at + n * front * 0.12 * 1.0, way, across, lengths, np.full(count, wide) * 1.25, np.zeros(count), None))
    return made


def gather(parts):
    out = {k: np.concatenate([p[i] for p in parts]) for i, k in enumerate(("root", "way", "across", "long", "wide", "bend"))}
    out["horn"] = np.concatenate([np.full(len(p[6]["q"]), p[6]["row"] in ("beak", "claw")) for p in parts])
    out["rows"] = sum([[(p[6]["row"], p[6]["side"], q) for q in p[6]["q"]] for p in parts], [])
    return out


def on_feather(f, i, u, v):
    """A place on feathers i: u from root to tip, v from -1 to 1 across."""
    long, wide = f["long"][i][:, None], f["wide"][i][:, None]
    u, v = np.asarray(u)[:, None], np.asarray(v)[:, None]
    half = wide * np.sin(np.pi * np.clip(0.06 + 0.94 * u, 0, 1) ** 0.72) ** 0.55
    # Beak and claws are broad where they grow and end in a hook.
    horn = f["horn"][i][:, None]
    half = np.where(horn, wide * np.clip(1 - u, 0, 1) ** 0.62 * (1 - 0.15 * u), half)
    normal = np.cross(f["way"][i], f["across"][i])
    curl = f["bend"][i][:, None] * long * np.where(horn, u ** 3.2, u * u)
    p = f["root"][i] + f["way"][i] * long * u + f["across"][i] * (curl + v * half) - normal * (np.abs(v) * half * 0.16)
    return p


def letter(count):
    """The M as Dante's scribe wrote it: two round bows and a stem between them that ends in a lily. In the folded eagle's place."""
    res = 12.0
    x, y = np.meshgrid(np.arange(-40, 40, 1 / res), np.arange(-36, 40, 1 / res))
    a = np.abs(x)
    outer = np.hypot((a - 14.5) / 16.5, (y + 2) / 24.0) - 1
    inner = np.hypot((a - 12.8) / 11.2, (y + 3) / 21.6) - 1
    bow = np.maximum(np.maximum(outer * 16, -inner * 11), -0.2 - y * 0 - a * 0)
    bow = np.maximum(bow, np.where(y < -14, 21 - a, -9)) # Open below, with a foot that turns out.
    foot = np.hypot((a - 29.0) / 4.4, (y + 22.0) / 2.2) - 1
    stem = np.maximum(a - 2.7 - 2.2 * (np.abs(y + 3) / 22) ** 3, np.abs(y + 3) - 21.5)
    base = np.maximum(a - 6.5, np.abs(y + 24.5) - 1.1)
    # The lily on it.
    middle = np.maximum(a - 3.6 * np.sin(np.pi * np.clip((y - 19) / 15.5, 0, 1) ** 0.7), np.abs(y - 26.7) - 7.8)
    side = np.maximum(np.hypot((a - 5.6) / 5.2, (y - 23.5) / 6.4) - 1, -(np.hypot((a - 6.2) / 3.4, (y - 21.0) / 5.6) - 1)) * 4
    side = np.where(y < 20.4, 9, side)
    band = np.maximum(a - 5.8, np.abs(y - 19.4) - 1.0)
    d = np.min([bow, foot * 3, stem, base, middle, side, band], axis=0)
    mask = d < 0
    depth = ndimage.distance_transform_edt(mask) / res
    rim = mask & (depth < 0.16)
    py, px = np.nonzero(rim)
    order = own.permutation(len(px))
    edge = thin(np.column_stack([x[py, px], y[py, px]])[order], 0.21)
    core = np.array([(gx + 0.5 * (int(round(gy / 0.34)) % 2) * 0.39, gy) for gy in np.arange(-36, 40, 0.34) for gx in np.arange(-40, 40, 0.39)])
    k = ndimage.map_coordinates(depth, [(core[:, 1] + 36) * res, (core[:, 0] + 40) * res], order=1)
    core = core[k > 0.3]
    points = np.vstack([edge, core])
    print("letter:", len(edge), "on its edge,", len(core), "inside")
    return points[:count] if len(points) >= count else points


def thin(points, apart):
    tree = cKDTree(points)
    keep = np.ones(len(points), bool)
    for i in range(len(points)):
        if keep[i]:
            for j in tree.query_ball_point(points[i], apart):
                if j > i:
                    keep[j] = False
    return points[keep]


def build():
    frames = [pose_of(i) for i in range(FRAMES)]
    rows = frames[0]["rows"]
    count = len(rows)
    # The mesh.
    u = np.repeat(np.linspace(0, 1, ALONG), WIDTH)
    v = np.tile([-1.0, 0.0, 1.0], ALONG)
    who = np.repeat(np.arange(count), ALONG * WIDTH)
    uu, vv = np.tile(u, count), np.tile(v, count)
    points = np.stack([on_feather(f, who, uu, vv) for f in frames]).astype(np.float32)
    one = []
    for i in range(ALONG - 1):
        for j in range(WIDTH - 1):
            a, b, c, d = i * WIDTH + j, i * WIDTH + j + 1, (i + 1) * WIDTH + j, (i + 1) * WIDTH + j + 1
            one += [a, b, c, b, d, c]
    tris = (np.arange(count)[:, None] * ALONG * WIDTH + np.array(one)[None]).ravel().astype(np.int32)
    kinds = {"flight": 0, "greater": 0, "median": 0, "lesser": 0, "edge": 0, "tail": 0, "tail_cover": 0, "breast": 1, "neck": 1, "thigh": 1, "head": 1, "crest": 1, "beak": 2, "claw": 2}
    layer = {"flight": 0.0, "greater": 0.25, "median": 0.5, "lesser": 0.75, "edge": 1.0, "tail": 0.0, "tail_cover": 0.3}
    when = np.array([(0.30 + 0.62 * q if s else 0.05 + q * 0.5) for _, s, q in rows]) # When each shows: from the heart outward.
    kind = np.array([kinds[r] for r, _, _ in rows], float)
    tone = np.array([layer.get(r, 0.7) for r, _, _ in rows])
    luck = own.random(count)
    laid = np.array([1.0 if s == 1 else 0.0 for _, s, _ in rows])
    tip = np.array([q if s else 0.0 for _, s, q in rows])
    aspect = frames[OPEN]["long"] / frames[OPEN]["wide"]
    each = np.column_stack([uu, vv, when[who], kind[who], tone[who], luck[who], tip[who] * (laid[who] * 2 - 1), aspect[who]]).astype(np.float32)
    # The lights: along the shaft and both edges of every feather, more on the long ones.
    weight = frames[OPEN]["long"] ** 0.9 * np.array([1.5 if r in ("beak", "claw", "head", "crest") else 1.0 for r, _, _ in rows])
    share = np.floor(np.cumsum(weight) / weight.sum() * BIRDS).astype(int)
    host = np.searchsorted(share, np.arange(BIRDS), side="right").clip(0, count - 1)
    order = np.arange(BIRDS) - np.concatenate([[0], share])[host]
    many = np.bincount(host, minlength=count)[host]
    lane = order % 5
    bu = (order + 0.5) / many
    bv = np.choose(lane, [-0.97, 0.97, 0.0, -0.97, 0.97])
    bu = np.clip(bu + own.uniform(-0.01, 0.01, BIRDS), 0.02, 0.995)
    birds = np.stack([on_feather(f, host, bu, bv) for f in frames]).astype(np.float32)
    birds[..., 2] += 0.35
    # Each light's place in the M is the free one nearest to where it is in the folded eagle.
    m = letter(BIRDS)
    if len(m) < BIRDS: # Some places have two.
        m = np.vstack([m, m[own.integers(0, len(m), BIRDS - len(m))] + own.normal(0, 0.12, (BIRDS - len(m), 2))])
    from scipy.optimize import linear_sum_assignment
    size = 1.12
    places = np.column_stack([m[:, 0] * size + HOME[0], m[:, 1] * size + HOME[1] - 2, np.full(len(m), HOME[2] + 2.0)])
    taken = np.empty(BIRDS, int)
    # In strips from left to right, then matched inside each.
    a, b = np.argsort(birds[0][:, 0], kind="stable"), np.argsort(places[:, 0], kind="stable")
    for start in range(0, BIRDS, 768):
        i, j = a[start:start + 768], b[start:start + 768]
        cost = np.abs(birds[0][i][:, None, 1] - places[j][None, :, 1]) + 0.6 * np.abs(birds[0][i][:, None, 0] - places[j][None, :, 0])
        p, q = linear_sum_assignment(cost)
        taken[i[p]] = j[q]
    m_row = places[taken].astype(np.float32)
    OUT.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    points.tofile(OUT / "poses.bin")
    each.tofile(OUT / "each.bin")
    tris.tofile(OUT / "tris.bin")
    birds.tofile(OUT / "birds.bin")
    m_row.tofile(OUT / "letter.bin")
    rest().tofile(OUT / "rest.bin")
    eye = [(HOME + [-2.2, 27.0, 3.2]).tolist()] * (OPEN + 1)
    for i in range(OPEN + 1, FRAMES):
        k = (i - OPEN) / (FRAMES - 1 - OPEN)
        eye.append((HOME + np.array([-3.0, -8.0, 20.0]) * ease(0.12, 1.0, k) + [0, 2.0 * np.sin(np.pi * np.clip(k / 0.35, 0, 1)), 0] + [-2.2, 27.0, 3.2]).tolist())
    (OUT / "eagle.json").write_text(json.dumps({"points": len(uu), "frames": FRAMES, "birds": BIRDS, "tris": len(tris), "eye": eye}))
    print(count, "feathers,", len(uu), "points,", len(tris) // 3, "triangles")
    return points, birds, m_row, tris


def rest():
    """Where birds sit on the page: in rows along its lines, and in small flocks in the margins."""
    import p92_shape as A
    count = BIRDS * 5 // 8
    row = own.integers(0, 24, count)
    t = 24.0 - row * 2.35 + own.normal(0, 0.10, count)
    s = own.uniform(-24, 33, count)
    s = np.round(s / 0.55) * 0.55 + own.normal(0, 0.09, count)
    hearts = np.column_stack([own.uniform(-33, 47, 60), own.uniform(-40, 40, 60)])
    who = own.integers(0, 60, BIRDS - count)
    more = hearts[who] + own.normal(0, 2.2, (BIRDS - count, 2))
    s, t = np.concatenate([s, more[:, 0]]), np.concatenate([t, more[:, 1]])
    off = np.hypot(s, t - 14.6) < 6.0 # Not in the ink.
    s[off] += 13
    at, _, _, out = A.frame(s, t)
    p = at + out * 0.27
    return p[own.permutation(BIRDS)].astype(np.float32)


def way():
    """The wing one walks on, and under it the plain surface that carries."""
    import p92 as land
    parts = []
    points, normals, colors, uvs, tris = [], [], [], [], []
    base = 0
    # Coverts at the root and long primaries over their whole length. Each row lies on what is under it, and what a row covers is flat.
    rows = [(9, 1.0, 1.35, 0.0), (9, 0.46, 1.25, 0.4), (9, 0.27, 1.2, 0.7), (10, 0.13, 1.1, 1.0)]
    long_way = FOOT[2] - CREST[2] + 4.2
    dots = 25 # To a meter, in the picture of how high the rows so far are.
    corner = np.array([-9.0, CREST[2] - 3.6])
    highest = np.zeros((int(50 * dots), int(24 * dots)))
    for number, (count, u1, wide, layer) in enumerate(rows):
        under = ndimage.gaussian_filter(ndimage.maximum_filter(highest, int(0.20 * dots)), 0.07 * dots)
        lies = highest.copy()
        for i in range(count):
            spread = (i / (count - 1)) * 2 - 1
            n = 60 if u1 == 1.0 else int(18 + 50 * u1)
            m = 9
            u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(-1, 1, m), indexing="ij")
            if layer > 0:
                u = 1 - (1 - u) ** 1.7 # Closer together toward the tip, which is round.
            reach = u1 - 0.14 * spread ** 2 * u1 + 0.02 * np.sin(i * 2.4) * (layer > 0)
            z = CREST[2] - 2.6 + long_way * u * reach
            k = np.clip((z - CREST[2]) / (FOOT[2] - CREST[2]), 0, 1.05)
            lane = spread * (3.3 + 4.0 * k ** 1.5)
            half = wide * (0.62 + 0.55 * k) * np.sin(np.pi * np.clip(0.10 + 0.90 * u, 0, 1) ** 1.6) ** 0.42
            if layer > 0:
                half = wide * (0.62 + 0.55 * k) * np.minimum(ease(-0.7, 0.35, u), np.sqrt(np.clip(1 - np.clip((u - 1) * long_way * reach / (wide * 1.5) + 1, 0, 1) ** 1.8, 0.0001, 1)))
            x = way_middle(z) + lane + v * half
            ridge = 0.075 * np.exp(-(v / 0.07) ** 2) + 0.10 * (1 - v * v) * (0.5 + 0.5 * u) - 0.05 * v * np.sign(spread + 0.01)
            if layer > 0:
                ridge = 0.015 + 0.05 * np.exp(-(v / 0.09) ** 2) + 0.07 * (1 - v * v) - 0.02 * v * np.sign(spread + 0.01)
                ridge = 0.012 + (ridge - 0.012) * ease(0.0, 0.9, (1 - u) * long_way * reach) # The tip lies close.
            if number + 1 < len(rows):
                after = rows[number + 1][1]
                ridge = np.where(ridge > 0, ridge * (0.25 + 0.75 * ease(-0.09, -0.03, u * reach - after * (1 - 0.14 * spread ** 2) + 0.02)), ridge)
            on = ndimage.map_coordinates(under, [(z - corner[1]) * dots, (x - corner[0]) * dots], order=1, mode="nearest")
            up = on + ridge - 0.10 * ease(0.9, 1.0, k)
            y = np.where(z < CREST[2], CREST[1] - (CREST[2] - z) * 0.09, way_height(z)) - 0.05 + up
            # Into the picture, by many points on it.
            fine = ndimage.zoom(np.stack([x, z, up]), (1, 12, 14), order=1).reshape(3, -1)
            np.maximum.at(lies, (((fine[1] - corner[1]) * dots + 0.5).astype(int), ((fine[0] - corner[0]) * dots + 0.5).astype(int)), fine[2])
            p = np.stack([x, y, z], -1)
            du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
            normal = np.cross(du, dv)
            normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-9)
            normal *= np.sign(normal[..., 1:2] + 1e-9)
            if layer > 0:
                normal[-1] = normal[-2]
            long = (z.max() - z.min()) * 1.08
            shade = np.clip(1 - 0.45 * np.abs(v) ** 3 * (layer < 1) - 0.25 * (u < 0.1), 0, 1)
            color = np.stack([shade, np.full_like(u, layer), np.full_like(u, own.random()), u], -1)
            points.append(p.reshape(-1, 3)); normals.append(normal.reshape(-1, 3)); colors.append(color.reshape(-1, 4))
            uvs.append(np.column_stack([v.ravel(), (u * long).ravel()]))
            tris.append(land.net(n, m)[:, ::-1] + base)
            base += n * m
        highest = lies
    z = np.linspace(CREST[2] - 3.0, FOOT[2] + 2.0, 40)
    k = np.clip((z - CREST[2]) / (FOOT[2] - CREST[2]), 0, 1)
    side = 4.1 + 4.2 * k ** 1.5
    y = np.where(z < CREST[2], CREST[1] - (CREST[2] - z) * 0.12, way_height(z)) + 0.10 - 0.16 * ease(0.9, 1.0, k)
    flat = np.concatenate([np.column_stack([way_middle(z) + e * side, y, z])[:, None] for e in (-1, 1)], 1).reshape(-1, 3)
    parts = [("way", np.vstack(points), np.vstack(normals), np.vstack(colors), np.vstack(uvs), np.vstack(tris)), ("solid", flat, None, None, None, land.net(40, 2)[:, ::-1])]
    land.write_uv("p92_way", parts)


def look(path, points, birds, m_row, tris):
    from PIL import Image, ImageDraw
    eye = np.array([0, 1.7, 21.5])
    sheet = Image.new("RGB", (1800, 1300), (30, 44, 100))
    draw = ImageDraw.Draw(sheet)

    def seen(p, ox, oy, size):
        d = p - eye
        pitch = np.radians(20)
        y, z = d[:, 1] * np.cos(pitch) + d[:, 2] * np.sin(pitch), -d[:, 1] * np.sin(pitch) + d[:, 2] * np.cos(pitch)
        f = size * 0.62 / np.maximum(-z, 0.1)
        return np.column_stack([ox + d[:, 0] * f, oy - y * f]), z < -1

    for n, frame in enumerate((None, 0, 3, 6, OPEN, 12, 14, 16, FRAMES - 1)):
        ox, oy = 300 + 600 * (n % 3), 230 + 430 * (n // 3)
        at = m_row if frame is None else birds[frame]
        if frame is not None:
            q, ok = seen(points[frame], ox, oy, 600)
            for t in tris.reshape(-1, 3)[::1]:
                if ok[t].all():
                    draw.polygon([tuple(q[i]) for i in t], fill=(120, 110, 90))
        q, ok = seen(at, ox, oy, 600)
        for (a, b), good in zip(q, ok):
            if good:
                draw.point((a, b), (255, 232, 170))
    sheet.save(path)


if __name__ == "__main__":
    way()
    made = build()
    if "--look" in sys.argv:
        look(sys.argv[sys.argv.index("--look") + 1], *made)
