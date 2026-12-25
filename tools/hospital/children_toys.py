#!/usr/bin/env python3
"""Models the toys of the hospital's children's ward: tools/hospital/children_toys.py [NAME...]

Writes art/models/hospital_children/*.glb. Every point carries a color, and its alpha says
what it is made of (plush, wool, felt, painted wood, metal or gloss), which
game/props/hospital/children_toy.gdshader reads. Parts that move are nodes of their own,
turning about their own origin. Meters, +Y up, facing +Z, standing at the origin.

Uses the sculptor's kit in tools/pier_carousel/sculpt.py. Needs numpy, scipy, scikit-image
and fast-simplification. `--look FOLDER` also saves a quick picture of each.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/pier_carousel"))
from sculpt import Clay, Mesh, curve, rgb, sketch, unit

OUT = ROOT / "art/models/hospital_children"
PLUSH, WOOL, FELT, WOOD, METAL, GLOSS = 0.0, 0.2, 0.4, 0.6, 0.8, 1.0
BLACK, CREAM, COBALT, OXBLOOD, BUTTER = (rgb(c) for c in ("1a1512", "efe4c8", "1f3f94", "7a221a", "e6b84a"))


# --- Helpers

def egg_field(clay, at, radii):
    q = (clay.points() - np.array(at, np.float32)) / np.array(radii, np.float32)
    n = np.sqrt((q * q).sum(-1))
    return (n - 1) * min(radii)


def patch(mesh, clay, at, radii, color, kind=FELT, thick=0.0033, faces=260):
    """A piece of cloth sewn on: whatever of the skin lies inside an egg, a little thicker."""
    mesh.surface(clay, color, kind, faces, field=np.maximum(clay.field - thick, egg_field(clay, at, radii)), under=clay.field + 0.0015)


def seam(mesh, clay, path, color, radius=0.0013, dash=0.009, space=0.006, out=0.0006):
    """A line of running stitches over the skin, along points near it."""
    line = curve(path, 24)
    for _ in range(8):
        line = line - clay.slope(line) * clay.at(line)[:, None]
    line += clay.slope(line) * out
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    at = 0.0
    while at + dash < far[-1]:
        spots = np.linspace(at, at + dash, 4) if dash else [at]
        mesh.tube([[np.interp(s, far, line[:, k]) for k in range(3)] for s in spots], [radius * .5, radius, radius, radius * .5], color, FELT, 4)
        at += dash + space


def drawn(mesh, clay, path, color, radius=0.0016, out=0.0004, kind=FELT, steps=6):
    """An embroidered line that hugs the skin."""
    line = curve(path, steps)
    for _ in range(8):
        line = line - clay.slope(line) * clay.at(line)[:, None]
    mesh.tube(line + clay.slope(line) * out, radius, color, kind, 5, caps=True)


def button(mesh, at, way, radius, color, holes=4, thread=None, kind=GLOSS):
    """A flat button with a rim, looking along `way`."""
    way = unit(way)
    across = unit(np.cross([0, 1, 0], way)) if abs(way[1]) < 0.95 else np.array([1.0, 0, 0])
    up = np.cross(way, across)
    turn = np.stack([across, way, up], 1)
    part = Mesh()
    r = radius
    part.turned([(0, 0), (r * .96, 0), (r, r * .1), (r, r * .24), (r * .9, r * .34), (r * .76, r * .3), (r * .66, r * .2), (0, r * .2)], color, kind, 20)
    spots = [(-.2, -.2), (.2, -.2), (.2, .2), (-.2, .2)] if holes == 4 else [(-.2, 0), (.2, 0)]
    for x, z in spots:
        part.turned([(r * .11, r * .205), (0, r * .205)], BLACK, FELT, 8, at=(x * r, 0, z * r))
    if thread is not None:
        for a, b in ([(0, 2), (1, 3)] if holes == 4 else [(0, 1)]):
            p, q = spots[a], spots[b]
            part.tube([[p[0] * r, r * .2, p[1] * r], [0, r * .3, 0], [q[0] * r, r * .2, q[1] * r]], r * .06, thread, FELT, 5)
    p, n, c, u, f = part.all()
    mesh.add(p @ turn.T + np.array(at), n @ turn.T, c, u, f if np.linalg.det(turn) > 0 else f[:, ::-1])


def oval(at, radii, k=0.0, step=0.004, margin=0.02):
    """A clay with one egg in it."""
    r = np.array(radii) + margin
    clay = Clay(np.array(at) - r, np.array(at) + r, step)
    clay.egg(at, radii, k)
    return clay


def mirrored(points):
    return [[-q[0], *q[1:]] for q in points]


def write(name, parts):
    """parts: {node: (mesh, pivot)}. Points are given where they stand; the node sits on its pivot."""
    data, views, readers, nodes, made = bytearray(), [], [], [], []

    def put(array, kind, type_, target, normalized=False, bounds=False):
        while len(data) % 4:
            data.append(0)
        raw = array.tobytes()
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), "target": target})
        data.extend(raw)
        reader = {"bufferView": len(views) - 1, "componentType": kind, "count": len(array) if array.ndim > 1 else array.size, "type": type_}
        if normalized:
            reader["normalized"] = True
        if bounds:
            reader |= {"min": array.min(0).tolist(), "max": array.max(0).tolist()}
        readers.append(reader)
        return len(readers) - 1

    total = 0
    for id, (mesh, pivot) in parts.items():
        p, n, c, u, f = mesh.all()
        p = (p - np.array(pivot)).astype("<f4")
        total += len(f)
        made.append({"name": id, "primitives": [{"material": 0, "attributes": {
            "POSITION": put(p, 5126, "VEC3", 34962, bounds=True), "NORMAL": put(unit(n).astype("<f4"), 5126, "VEC3", 34962),
            "TEXCOORD_0": put(u.astype("<f4"), 5126, "VEC2", 34962),
            "COLOR_0": put((np.clip(c, 0, 1) * 255 + 0.5).astype("u1"), 5121, "VEC4", 34962, normalized=True)},
            "indices": put(f.reshape(-1).astype("<u2" if len(p) < 65536 else "<u4"), 5123 if len(p) < 65536 else 5125, "SCALAR", 34963)}]})
        nodes.append({"name": id, "mesh": len(made) - 1, "translation": [float(v) for v in pivot]})
    while len(data) % 4:
        data.append(0)
    about = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise tools/hospital/children_toys.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": made, "materials": [{"name": "toy", "pbrMetallicRoughness": {"metallicFactor": 0}}],
        "buffers": [{"byteLength": len(data)}], "bufferViews": views, "accessors": readers}, separators=(",", ":")).encode()
    about += b" " * (-len(about) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(about) + len(data)) + struct.pack("<I4s", len(about), b"JSON") + about
                                      + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    print(f"{name}: {total} triangles in {len(parts)} parts")


def head_parts(clay, color, faces, kind=PLUSH):
    mesh = Mesh()
    mesh.surface(clay, color, kind, faces)
    return mesh


# --- The eight patients

def bear():
    honey, pale = rgb("a8682c"), rgb("e8cf9c")
    c = Clay((-.2, -.01, -.13), (.2, .24, .22), .006)
    c.egg((0, .108, 0), (.088, .105, .078))
    c.egg((0, .08, .02), (.082, .072, .075), .03)
    for s in (-1, 1):
        c.chain([[s * .07, .175, .0, .034], [s * .115, .13, .035, .03], [s * .128, .08, .08, .032]], .015)
        c.chain([[s * .05, .045, .03, .046], [s * .078, .042, .1, .043], [s * .088, .05, .145, .046]], .015)
    body = head_parts(c, honey, 2600)
    patch(body, c, (0, .1, .09), (.05, .062, .05), pale)
    for s in (-1, 1):
        patch(body, c, (s * .09, .052, .195), (.032, .034, .03), pale)
    seam(body, c, [(0, .2, .06), (0, .17, .075), (0, .163, .08)], rgb("6a3c18"))
    # A ribbon round his neck, tied at the side.
    body.tube([[math.sin(a) * .055, .192 + .004 * math.cos(a), math.cos(a) * .052] for a in np.linspace(0, math.tau, 21)], .0095, COBALT, FELT, 6)
    for s in (-1, 1):
        body.lock([(.02, .19, .056), (.02 + s * .025, .2, .068), (.02 + s * .042, .192, .062)], .03, .01, COBALT, (0, .2, 1), FELT, root=.3)
        body.lock([(.02, .19, .056), (.02 + s * .012, .165, .074), (.02 + s * .02, .14, .078)], .016, .005, COBALT, (0, .2, 1), FELT, root=.6)
    h = Clay((-.13, .17, -.1), (.13, .38, .13), .005)
    h.egg((0, .262, .008), (.084, .074, .075))
    h.egg((0, .24, .04), (.066, .05, .06), .03)
    for s in (-1, 1):
        h.ball((s * .066, .325, -.004), .031, .018, .62, (0, 0, 1))
    head = head_parts(h, honey, 2200)
    for s in (-1, 1):
        patch(head, h, (s * .066, .325, .022), (.021, .021, .02), pale)
    m = oval((0, .238, .082), (.04, .032, .034))
    head.surface(m, pale, PLUSH, 420)
    head.ball((0, .252, .113), .0125, BLACK, GLOSS, 10, (1.25, .8, .7))
    drawn(head, m, [(0, .243, .12), (0, .232, .122), (0, .226, .12)], BLACK)
    drawn(head, m, [(-.02, .222, .105), (-.01, .216, .11), (0, .225, .117), (.01, .216, .11), (.02, .222, .105)], BLACK)
    seam(head, h, [(0, .336, .02), (0, .315, .06), (0, .285, .078)], rgb("6a3c18"))
    for s in (-1, 1): # Brows, a little worried.
        drawn(head, h, [(s * .022, .302, .07), (s * .034, .306, .066), (s * .046, .3, .06)], rgb("6a3c18"), .0018)
    eye = Mesh()
    button(eye, (-.032, .275, .079), (-.25, .12, 1), .0125, rgb("4a2410"), 4, CREAM)
    write("bear", {"body": (body, (0, 0, 0)), "head": (head, (0, .19, 0)), "eye": (eye, (0, .19, 0))})
    return [body, head, eye]


def rabbit():
    fur, pale, pink = rgb("d9c3a6"), rgb("f6ecd6"), rgb("d98a80")
    c = Clay((-.18, -.01, -.13), (.18, .23, .24), .006)
    c.egg((0, .105, 0), (.078, .103, .074))
    c.egg((0, .072, .012), (.086, .068, .078), .03)
    c.ball((0, .055, -.09), .033, .006)
    for s in (-1, 1):
        c.chain([[s * .062, .172, .005, .027], [s * .1, .13, .04, .024], [s * .1, .085, .085, .026]], .012)
        c.chain([[s * .055, .045, .02, .046], [s * .072, .034, .1, .032], [s * .078, .034, .185, .03]], .015)
    body = head_parts(c, fur, 2600)
    patch(body, c, (0, .1, .09), (.055, .075, .06), pale, faces=420)
    for s in (-1, 1):
        for dx, dy in ((0, 0), (-.014, .018), (.0, .024), (.014, .018)):
            big = (dx, dy) == (0, 0)
            patch(body, c, (s * .078 + dx, .028 + dy * .8, .214), (.014, .011, .014) if big else (.006, .006, .012), pink, faces=90)
    h = Clay((-.13, .16, -.1), (.13, .47, .14), .005)
    h.egg((0, .25, .012), (.066, .062, .07))
    h.egg((0, .232, .05), (.05, .036, .04), .025)
    h.chain([[-.03, .295, -.01, .018], [-.04, .35, -.014, .029], [-.042, .41, -.012, .026], [-.04, .45, -.006, .012]], .012, .5, (0, 0, 1))
    h.chain([[.03, .295, -.01, .018], [.05, .345, -.012, .028], [.085, .37, .0, .028], [.112, .335, .02, .025], [.12, .3, .03, .013]], .012, .55, (0, .3, 1))
    head = head_parts(h, fur, 2600)
    patch(head, h, (-.041, .385, .008), (.017, .05, .02), pink, faces=200)
    patch(head, h, (.066, .358, .018), (.03, .018, .016), pink, faces=160)
    for s in (-1, 1): # Cheeks and whiskers.
        head.ball((s * .02, .222, .08), .02, pale, PLUSH, 14, (1, .85, .8))
        for k in (-1, 0, 1):
            head.tube([[s * .03, .222 + k * .004, .092], [s * .06, .222 + k * .012, .094], [s * .085, .218 + k * .02, .086]], [.0009, .0008, .0004], pale, FELT, 4)
        head.ball((s * .036, .262, .066), .0115, BLACK, GLOSS, 12, (.85, 1.1, .7))
        head.ball((s * .034, .267, .0735), .003, CREAM, GLOSS, 6)
    head.ball((0, .236, .096), .009, pink, FELT, 10, (1.2, .8, .7))
    drawn(head, h, [(0, .23, .1), (0, .222, .1)], pink, .0012)
    # A bonnet ribbon under the chin.
    body.tube([[math.sin(a) * .046, .19, math.cos(a) * .044 + .004] for a in np.linspace(0, math.tau, 21)], .007, OXBLOOD, FELT, 6)
    for s in (-1, 1):
        body.lock([(0, .188, .05), (s * .022, .197, .06), (s * .036, .186, .056)], .024, .008, OXBLOOD, (0, .2, 1), FELT, root=.3)
    stuffing = Mesh()
    w = Clay((-.05, .03, .04), (.05, .16, .13), .004)
    rng = np.random.default_rng(3)
    for i in range(16):
        t = i / 15
        w.ball((.003 * math.sin(i * 2.1), .05 + .095 * t, .078 + .012 * math.sin(t * math.pi) + rng.uniform(-.003, .006)), .008 + .008 * math.sin(t * math.pi), .008)
    stuffing.surface(w, rgb("fbf6ea"), PLUSH, 700)
    write("rabbit", {"body": (body, (0, 0, 0)), "head": (head, (0, .19, 0)), "stuffing": (stuffing, (0, .1, .075))})
    return [body, head, stuffing]


def giraffe():
    gold, brown = rgb("dda94a"), rgb("7a3a1c")
    c = Clay((-.18, -.01, -.13), (.18, .27, .24), .006)
    c.egg((0, .1, 0), (.078, .1, .072))
    c.bone((0, .17, .0), (0, .235, .0), .05, .036, .03)
    for s in (-1, 1):
        c.chain([[s * .06, .16, .01, .026], [s * .09, .115, .05, .022], [s * .085, .07, .1, .022]], .012)
        c.chain([[s * .05, .045, .02, .042], [s * .075, .032, .1, .028], [s * .085, .032, .18, .026]], .015)
    body = head_parts(c, gold, 2300)
    for at, r in (((.04, .15, .06), .024), ((-.045, .12, .06), .026), ((.01, .09, .08), .022), ((-.06, .07, .05), .02), ((.065, .1, .04), .02), ((-.02, .2, .035), .017), ((.0, .15, -.07), .03), ((.05, .1, -.06), .026), ((-.05, .1, -.06), .026)):
        patch(body, c, at, (r, r * .9, r), brown, faces=130)
    for s in (-1, 1):
        patch(body, c, (s * .085, .032, .2), (.03, .03, .016), brown, WOOD, faces=120)
        patch(body, c, (s * .085, .066, .118), (.026, .024, .016), brown, WOOD, faces=120)
    n = Clay((-.1, .2, -.09), (.1, .56, .16), .005)
    n.chain([[0, .225, 0, .037], [0, .32, .002, .031], [0, .43, .006, .028]], .02)
    n.egg((0, .45, .015), (.036, .036, .044), .02)
    n.egg((0, .435, .065), (.027, .022, .034), .025)
    for s in (-1, 1):
        n.chain([[s * .028, .47, 0, .009], [s * .055, .478, 0, .014], [s * .078, .468, .0, .005]], .008, .5, (0, 0, 1))
        n.bone((s * .014, .475, .005), (s * .017, .515, .0), .0055, .005, .006)
    neck = head_parts(n, gold, 2300)
    for at, r in (((.02, .27, .02), .02), ((-.024, .305, .018), .02), ((.024, .34, .014), .018), ((-.02, .375, .02), .018), ((.022, .405, .012), .016), ((0, .29, -.03), .02), ((.01, .37, -.028), .02)):
        patch(neck, n, at, (r, r, r), brown, faces=110)
    for s in (-1, 1):
        neck.ball((s * .017, .52, -.001), .0095, brown, PLUSH, 10)
        neck.ball((s * .0315, .458, .036), .009, BLACK, GLOSS, 12, (.7, 1.15, .9))
        neck.ball((s * .034, .462, .043), .0022, CREAM, GLOSS, 6)
        drawn(neck, n, [(s * .026, .475, .036), (s * .034, .474, .03), (s * .04, .467, .024)], brown, .0016)
        neck.ball((s * .01, .444, .097), .0028, brown, FELT, 6)
    drawn(neck, n, [(-.018, .427, .085), (0, .422, .097), (.018, .427, .085)], brown, .0014)
    for i in range(13): # A mane of wool.
        t = i / 12
        neck.lock([(0, .24 + .235 * t, -.028 + .006 * t), (0, .25 + .235 * t, -.045 + .006 * t), (.004 * (-1) ** i, .245 + .235 * t, -.058 + .006 * t)], .014, .012, brown, (1, 0, 0), WOOL, root=.8)
    write("giraffe", {"body": (body, (0, 0, 0)), "neck": (neck, (0, .215, 0))})
    return [body, neck]


def elephant():
    gray, inner = rgb("7d8aa6"), rgb("c98f86")
    c = Clay((-.19, -.01, -.14), (.19, .23, .21), .006)
    c.egg((0, .1, 0), (.095, .1, .085))
    for s in (-1, 1):
        c.chain([[s * .08, .16, .01, .032], [s * .12, .115, .04, .032], [s * .125, .065, .075, .036]], .015)
        c.chain([[s * .055, .045, .03, .046], [s * .08, .045, .1, .044], [s * .088, .05, .135, .048]], .015)
    body = head_parts(c, gray, 2300)
    for s in (-1, 1):
        for k in (-1, 0, 1):
            patch(body, c, (s * .088 + k * .019, .024 + .006 * abs(k), .18), (.0085, .009, .014), CREAM, faces=80)
    # A little blanket with gold edging across the tummy: he was in a parade.
    patch(body, c, (0, .1, .09), (.055, .06, .06), OXBLOOD, FELT, .003, 380)
    for a in np.linspace(0, math.tau, 26, endpoint=False):
        at = np.array([[math.cos(a) * .05, .1 + math.sin(a) * .055, .085]])
        for _ in range(8):
            at -= c.slope(at) * (c.at(at) - .004)[:, None]
        body.ball(at[0], .0032, BUTTER, METAL, 6)
    h = Clay((-.1, .1, -.09), (.1, .34, .23), .005)
    h.egg((0, .25, .01), (.076, .074, .072))
    h.egg((0, .28, .02), (.06, .05, .055), .02)
    h.chain([[0, .245, .07, .034], [0, .215, .115, .026], [0, .165, .135, .021], [0, .13, .155, .018], [0, .135, .187, .0165], [0, .155, .195, .017]], .02)
    head = head_parts(h, gray, 2400)
    patch(head, h, (0, .172, .197), (.012, .012, .012), inner, faces=70)
    for k in range(5): # Creases across the trunk.
        y, z = [(.232, .128), (.212, .143), (.19, .1535), (.17, .1565), (.15, .153)][k]
        drawn(head, h, [(-.018, y - .004, z - .012), (0, y, z), (.018, y - .004, z - .012)], rgb("59647e"), .0013)
    for s in (-1, 1):
        head.lock([(s * .03, .215, .07), (s * .038, .195, .098), (s * .036, .19, .125)], .014, .014, CREAM, (0, 1, 0), WOOD, root=1.0)
        head.ball((s * .043, .268, .066), .0095, BLACK, GLOSS, 12, (.8, 1.1, .8))
        head.ball((s * .043, .272, .073), .0026, CREAM, GLOSS, 6)
        drawn(head, h, [(s * .032, .292, .064), (s * .045, .294, .058), (s * .055, .287, .05)], rgb("59647e"), .0018)
    parts = {"body": (body, (0, 0, 0)), "head": (head, (0, .18, 0))}
    for s, name in ((-1, "ear_l"), (1, "ear_r")):
        e = Clay((min(s * .04, s * .2), .13, -.07), (max(s * .04, s * .2), .36, .06), .005)
        e.egg((s * .115, .262, -.012), (.062, .068, .011), .01)
        e.egg((s * .1, .215, -.012), (.04, .045, .01), .02)
        ear = head_parts(e, gray, 700)
        patch(ear, e, (s * .115, .25, .012), (.048, .062, .025), inner, faces=220)
        parts[name] = (ear, (s * .062, .26, -.005))
    write("elephant", parts)
    return [q[0] for q in parts.values()]


def duck():
    """Pressed tin, printed, with a key in its side and a round window over the works."""
    yellow, orange, blue = rgb("e9b52c"), rgb("d8661e"), COBALT
    c = Clay((-.13, .03, -.2), (.13, .27, .17), .005)
    c.egg((0, .1, 0), (.082, .062, .12))
    c.chain([[0, .12, -.09, .045], [0, .15, -.13, .028], [0, .175, -.158, .008]], .03, 1.4, (1, 0, 0))
    c.chain([[0, .12, .06, .058], [0, .16, .072, .045], [0, .19, .078, .042]], .03)
    body = head_parts(c, yellow, 2400, GLOSS)
    for s in (-1, 1): # Printed wings, in three rows of feathers.
        for row in range(3):
            patch(body, c, (s * .08, .112 - row * .004, -.012 - row * .026), (.03, .036 - row * .006, .05 - row * .007), [blue, CREAM, blue][row], GLOSS, .001 + row * .0006, 240)
    # The seam where the two halves of tin meet, with tabs.
    for t in np.linspace(0, 1, 11):
        at = np.array([[0, .03, -.1 + .2 * t]])
        for _ in range(8):
            at -= c.slope(at) * c.at(at)[:, None]
        body.box((.006, .003, .008), at[0], rgb("c79a24"), METAL)
    h = Clay((-.08, .16, .0), (.08, .32, .2), .004)
    h.egg((0, .235, .085), (.052, .05, .054))
    head = head_parts(h, yellow, 1100, GLOSS)
    b = Clay((-.05, .18, .1), (.05, .27, .22), .004)
    b.egg((0, .236, .145), (.027, .012, .04), .006)
    b.egg((0, .222, .14), (.022, .007, .03), .002)
    head.surface(b, orange, GLOSS, 500)
    drawn(head, b, [(-.026, .226, .13), (-.02, .226, .165), (0, .227, .178), (.02, .226, .165), (.026, .226, .13)], rgb("8a3410"), .001, kind=GLOSS)
    for s in (-1, 1):
        patch(head, h, (s * .042, .25, .112), (.017, .019, .02), CREAM, GLOSS, .0012, 140)
        patch(head, h, (s * .044, .25, .118), (.009, .011, .02), BLACK, GLOSS, .002, 90)
    body.turned([(.05, 0), (.056, .004), (.05, .012), (.044, .008)], blue, GLOSS, 20, at=(0, .186, .078), sharp=False)
    for k in range(3): # A tuft.
        head.lock([(0, .28, .08), (.004 * (k - 1), .3, .07 - k * .006), (.01 * (k - 1), .312, .056 - k * .008)], .012, .006, yellow, (1, 0, 0), GLOSS, root=.8)
    feet = {}
    for s, name in ((-1, "foot_l"), (1, "foot_r")):
        f = Mesh()
        f.tube([[s * .035, .055, .0], [s * .035, .012, .005]], .007, rgb("9a9890"), METAL, 8)
        for toe in (-1, 0, 1):
            f.lock([(s * .035, .006, -.02), (s * .035 + toe * .012, .007, .025), (s * .035 + toe * .024, .005, .062 - abs(toe) * .008)], .03, .01, orange, (0, 1, 0), GLOSS, root=.7)
        feet[name] = (f, (s * .035, .055, 0))
    window = Mesh() # The brass ring round the window over the heart.
    window.turned([(.026, 0), (.032, .002), (.032, .007), (.027, .009), (.024, .004)], rgb("c99a3c"), METAL, 24, sharp=False)
    window.turned([(.026, .001), (0, .001)], rgb("2a1712"), FELT, 24)
    key = Mesh()
    key.tube([[0, 0, 0], [.045, 0, 0]], .0042, rgb("c99a3c"), METAL, 8)
    for s in (-1, 1):
        ring = [[.058 + math.cos(a) * .012, s * .016 + math.sin(a) * .0135, 0] for a in np.linspace(0, math.tau, 15)]
        key.tube(ring, .0036, rgb("c99a3c"), METAL, 6)
    write("duck", {"body": (body, (0, 0, 0)), "head": (head, (0, .195, .08)), **feet, "window": (window, (0, 0, 0)), "key": (key, (0, 0, 0))})
    return [body, head] + [f[0] for f in feet.values()]


def owl():
    brown, dark, pale = rgb("84552e"), rgb("4c2e1c"), rgb("ead7ae")
    c = Clay((-.14, -.01, -.13), (.14, .36, .15), .005)
    c.egg((0, .125, 0), (.092, .12, .08))
    c.egg((0, .235, .006), (.088, .075, .075), .04)
    for s in (-1, 1):
        c.chain([[s * .045, .285, .02, .02], [s * .07, .315, .012, .013], [s * .082, .34, .004, .004]], .02)
        c.chain([[s * .035, .02, .05, .017], [s * .04, .014, .085, .012]], .012)
    c.chain([[0, .06, -.06, .04], [0, .025, -.1, .022]], .02, 1.5)
    body = head_parts(c, brown, 3000)
    patch(body, c, (0, .11, .085), (.06, .09, .07), pale, FELT, .002, 380)
    for row in range(4): # Breast feathers, cut from felt.
        for k in range(4 - row % 2):
            x = (k - (3 - row % 2) / 2) * .026
            at = np.array([[x, .165 - row * .03, .09]])
            for _ in range(8):
                at -= c.slope(at) * (c.at(at) - .003)[:, None]
            n = c.slope(at)[0]
            body.lock([at[0] + (0, .012, 0) - n * .002, at[0] + n * .002, at[0] + (0, -.014, 0) + n * .0005], .02, .003, rgb("b07a3c"), n, FELT, root=.6)
    for s in (-1, 1):
        patch(body, c, (s * .04, .243, .075), (.042, .044, .05), pale, FELT, .003, 260)
        for a in np.linspace(0, math.tau, 14, endpoint=False):
            seam(body, c, [(s * .04 + math.cos(a) * .023, .243 + math.sin(a) * .024, .08), (s * .04 + math.cos(a) * .037, .243 + math.sin(a) * .038, .078)], dark, .0009, .008, .02, .0035)
        button(body, (s * .038, .245, .0795), (s * .22, .05, 1), .02, BUTTER, 2, None)
        body.ball((s * .0395, .2455, .086), .0095, BLACK, GLOSS, 10, (1, 1, .5))
        for toe in (-1, 0, 1):
            body.lock([(s * .04 + toe * .008, .016, .08), (s * .04 + toe * .014, .013, .1), (s * .04 + toe * .018, .004, .112)], .011, .01, BUTTER, (0, 1, 0), WOOD, root=.8)
    body.lock([(0, .238, .074), (0, .226, .096), (0, .205, .094)], .024, .018, BUTTER, (0, .3, 1), WOOD, root=.8)
    parts = {"body": (body, (0, 0, 0))}
    for s, name in ((-1, "wing_l"), (1, "wing_r")):
        w = Mesh()
        for row, (n, length) in enumerate(((5, .105), (4, .075), (3, .05))):
            for k in range(n):
                z = .035 - k * .024 + row * -.006
                w.lock([(s * (.088 + row * .004), .185 - row * .002, z * .7), (s * (.104 + row * .005), .185 - length * .5, z), (s * (.098 + row * .004), .185 - length + k * .006, z * 1.1 - .01)],
                       .034, .008, [dark, brown, rgb("b07a3c")][row], (s, .1, 0), FELT, root=.6)
        parts[name] = (w, (s * .088, .185, 0))
    write("owl", parts)
    return [q[0] for q in parts.values()]


def soldier():
    red, navy, skin, gold = rgb("8e2018"), rgb("1c3578"), rgb("e3b98c"), rgb("d8a83c")
    body = Mesh()
    body.turned([(0, 0), (.056, 0), (.058, .004), (.058, .014), (.054, .018), (0, .018)], rgb("2a4a86"), WOOD, 28)
    for s in (-1, 1):
        body.turned([(0, .018), (.02, .018), (.021, .03), (.017, .045), (.0165, .09), (.019, .13), (0, .13)], CREAM, WOOD, 16, at=(s * .021, 0, 0), sharp=False)
        body.turned([(.0215, .018), (.0225, .03), (.0185, .05), (.0, .05)], BLACK, GLOSS, 16, at=(s * .021, 0, .001), sharp=False)
        body.ball((s * .021, .024, .016), .0135, BLACK, GLOSS, 10, (1, .6, 1.3))
    body.turned([(0, .12), (.043, .12), (.044, .125), (.037, .16), (.041, .2), (.046, .222), (.036, .236), (.014, .243), (0, .243)], red, WOOD, 28, sharp=False)
    body.turned([(.0445, .121), (.046, .1235), (.0445, .128)], gold, METAL, 28, sharp=False)
    body.turned([(.039, .153), (.0405, .1555), (.0405, .1635), (.039, .166)], CREAM, WOOD, 28, sharp=False)
    body.box((.013, .012, .004), (0, .1597, .0405), gold, METAL, .002)
    for s in (-1, 1): # Crossed belts and buttons.
        body.tube([[s * .036, .226, .026], [s * .01, .196, .0425], [-s * .018, .17, .0365]], .0032, CREAM, WOOD, 6)
        for k in range(3):
            body.ball((s * .009, .178 + k * .017, .0405 + k * .0012), .0028, gold, METAL, 6)
        body.turned([(0, .0), (.017, .0), (.018, .004), (.013, .009), (0, .011)], gold, METAL, 16, at=(s * .046, .222, 0))
        for a in np.linspace(0, math.tau, 12, endpoint=False):
            body.tube([[s * .046 + math.cos(a) * .0165, .222, math.sin(a) * .0165], [s * .046 + math.cos(a) * .0175, .211, math.sin(a) * .0175]], .0015, gold, METAL, 4)
    head = Mesh()
    head.turned([(0, .24), (.022, .243), (.03, .256), (.031, .272), (.029, .29), (.02, .3), (0, .302)], skin, WOOD, 28, sharp=False)
    for s in (-1, 1):
        head.ball((s * .0115, .275, .0285), .0042, BLACK, GLOSS, 8, (.8, 1.2, .5))
        head.ball((s * .018, .262, .0245), .0062, rgb("cf6a56"), WOOD, 10, (1, 1, .35))
        head.tube([[s * .006, .284, .0295], [s * .012, .2865, .028], [s * .0175, .284, .025]], .0012, BLACK, WOOD, 5)
        head.lock([(0, .2615, .032), (s * .008, .2595, .034), (s * .017, .2645, .0285)], .0065, .004, BLACK, (0, 0, 1), WOOD, root=1.0)
    head.ball((0, .269, .0325), .0042, rgb("d49a70"), WOOD, 8)
    head.tube([[-.006, .2535, .031], [0, .2525, .0318], [.006, .2535, .031]], .0012, rgb("8a2a20"), WOOD, 5)
    head.tube([[math.sin(a) * .0318, .287 - .036 * (.5 + .5 * math.cos(a)), math.cos(a) * .0305] for a in np.linspace(-2.6, 2.6, 23)], .0018, gold, METAL, 5)
    t = Clay((-.06, .27, -.06), (.06, .4, .06), .004)
    t.bone((0, .305, -.002), (0, .355, -.004), .036, .034, .02)
    t.field = np.maximum(t.field, .288 - t.points()[..., 1])
    head.surface(t, rgb("16120f"), PLUSH, 900)
    head.lock([(.03, .3, .012), (.042, .325, .008), (.044, .365, .0), (.036, .385, -.004)], .013, .012, OXBLOOD, (1, 0, 0), PLUSH)
    parts = {"body": (body, (0, 0, 0)), "head": (head, (0, .24, 0))}
    for s, name in ((-1, "arm_l"), (1, "arm_r")):
        a = Mesh()
        a.turned([(.0135, .143), (.0125, .17), (.0145, .205), (.008, .218), (0, .22)], red, WOOD, 14, at=(s * .058, 0, 0), sharp=False)
        a.turned([(0, .143), (.0145, .143), (.0145, .152), (.0125, .153)], gold, METAL, 14, at=(s * .058, 0, 0))
        a.ball((s * .058, .134, 0), .0115, CREAM, WOOD, 10, (.8, 1.15, 1))
        parts[name] = (a, (s * .056, .214, 0))
    write("soldier", parts)
    return [q[0] for q in parts.values()]


def draft_dog():
    """A draft stopper: a very long knitted dachshund, lying along +X with his head at -X."""
    rust, dark, pale = rgb("8c4a26"), rgb("3c2016"), rgb("d8b482")
    c = Clay((-.36, -.005, -.09), (.4, .13, .1), .006)
    c.chain([[-.27, .05, 0, .044], [-.15, .046, 0, .046], [0, .045, 0, .045], [.15, .045, 0, .045], [.27, .044, 0, .04], [.31, .044, 0, .025]], .01)
    for x in (-.2, .23):
        for s in (-1, 1):
            c.chain([[x, .03, s * .035, .02], [x - .015, .018, s * .06, .016], [x - .035, .016, s * .068, .015]], .012)
    c.chain([[.3, .055, 0, .014], [.34, .075, .004, .009], [.375, .1, .01, .004]], .012)
    body = Mesh()
    body.surface(c, rust, WOOL, 3000)
    for x in (-.2, .23):
        for s in (-1, 1):
            patch(body, c, (x - .045, .016, s * .07), (.018, .018, .018), pale, WOOL, faces=90)
    seam(body, c, [(-.24, .1, 0), (-.1, .1, 0), (.1, .1, 0), (.28, .09, 0)], dark, .0012, .01, .012)
    h = Clay((-.43, .02, -.09), (-.22, .17, .09), .005)
    h.egg((-.3, .095, 0), (.046, .042, .042))
    h.chain([[-.32, .09, 0, .034], [-.36, .08, 0, .024], [-.395, .076, 0, .018]], .02)
    head = head_parts(h, rust, 1700, WOOL)
    patch(head, h, (-.385, .066, 0), (.05, .016, .03), pale, WOOL, faces=180)
    head.ball((-.412, .084, 0), .0095, BLACK, GLOSS, 10, (.8, .85, 1.1))
    for s in (-1, 1):
        head.ball((-.325, .112, s * .029), .0075, BLACK, GLOSS, 10, (1, 1.1, .7))
        head.ball((-.329, .1155, s * .033), .002, CREAM, GLOSS, 5)
        patch(head, h, (-.315, .13, s * .026), (.011, .007, .012), pale, WOOL, faces=70)
        e = Clay((-.34, .03, min(s * .02, s * .08)), (-.24, .14, max(s * .02, s * .08)), .0045)
        e.chain([[-.29, .118, s * .034, .014], [-.288, .09, s * .052, .024], [-.292, .06, s * .054, .018]], .01, .45, (0, 0, 1))
        head.surface(e, dark, WOOL, 420)
    drawn(head, h, [(-.41, .068, .008), (-.385, .063, .02), (-.36, .067, .027)], dark, .0012)
    drawn(head, h, [(-.41, .068, -.008), (-.385, .063, -.02), (-.36, .067, -.027)], dark, .0012)
    coats = {}
    for i, (name, reach) in enumerate((("coat_0", .09), ("coat_1", .17), ("coat_2", .275))):
        coat = Mesh()
        f = np.maximum(c.field - .006, np.abs(c.points()[..., 0] - (reach - .26) / 2.0 - .01) - (reach + .235) / 2.0)
        f = np.maximum(f, .022 - c.points()[..., 1])
        color = [rgb("b8892a"), OXBLOOD, COBALT][i]
        coat.surface(c, color, WOOL, 1100, field=f, under=c.field + .001)
        for x in np.arange(-.22, reach - .02, .058):
            coat.surface(c, CREAM, WOOL, 120, field=np.maximum(f - .0035, np.abs(c.points()[..., 0] - x) - .007), under=f + .001)
        coats[name] = (coat, (0, 0, 0))
    write("draft_dog", {"body": (body, (0, 0, 0)), "head": (head, (-.27, .06, 0)), **coats})
    return [body, head, coats["coat_2"][0]]


# --- Smaller things

def buttons():
    """The tray of eyes. The first is the bear's."""
    parts = {}
    for i, (color, radius, holes) in enumerate(((rgb("4a2410"), .0125, 4), (rgb("4a2410"), .0125, 2), (COBALT, .0125, 4), (rgb("4a2410"), .019, 4), (rgb("c9b48a"), .0125, 4), (OXBLOOD, .015, 2), (rgb("b9bcbc"), .011, 4), (BLACK, .009, 2))):
        m = Mesh()
        button(m, (0, 0, 0), (0, 0, 1), radius, color, holes, None, METAL if i == 6 else GLOSS)
        parts[f"button_{i}"] = (m, (0, 0, 0))
    write("buttons", parts)
    return [q[0] for q in parts.values()]


def knits():
    """Newborns, knitted, asleep on their tummies. Each looks along +Z."""
    parts = {}

    def asleep(mesh, clay, at, wide, color):
        x, y, z = at
        for s in (-1, 1):
            drawn(mesh, clay, [(s * x - wide, y + wide * .3, z), (s * x, y - wide * .5, z), (s * x + wide, y + wide * .3, z)], color, .0014)

    c = Clay((-.09, -.01, -.13), (.09, .12, .14), .005) # Lamb
    c.egg((0, .04, -.03), (.055, .042, .075))
    for i in range(46):
        a, t = i * 2.399, 1 - 2 * (i + .5) / 46
        r = math.sqrt(1 - t * t)
        c.ball((.05 * r * math.cos(a), max(.045 + .036 * t, .012), -.03 + .07 * r * math.sin(a)), .0145, .006)
    lamb = head_parts(c, rgb("f1ead8"), 1900, WOOL)
    f = Clay((-.09, 0, .02), (.09, .11, .13), .004)
    f.egg((0, .045, .072), (.03, .028, .038))
    for s in (-1, 1):
        f.chain([[s * .025, .056, .062, .009], [s * .05, .05, .064, .011], [s * .062, .036, .066, .006]], .008, .5, (0, 1, 0))
    lamb.surface(f, rgb("4a3a34"), WOOL, 700)
    asleep(lamb, f, (.016, .052, .1), .007, CREAM)
    for k in range(5):
        lamb.ball(((k - 2) * .012, .072 - .003 * abs(k - 2), .062), .0105, rgb("f1ead8"), WOOL, 10)
    parts["lamb"] = (lamb, (0, 0, 0))

    c = Clay((-.09, -.01, -.12), (.09, .12, .13), .005) # Hedgehog
    c.egg((0, .045, -.015), (.06, .05, .075))
    hog = head_parts(c, rgb("6a4630"), 900, WOOL)
    for i in range(70):
        a, t = i * 2.399, 1 - 1.15 * (i + .5) / 70
        r = math.sqrt(max(1 - t * t, 0))
        way = unit([r * math.cos(a) / .06, t / .05, r * math.sin(a) / .075 - 2.0])
        at = np.array([.06 * r * math.cos(a), .045 + .05 * t, -.015 + .075 * r * math.sin(a)])
        if at[2] < .036 and at[1] > .012:
            hog.lock([at - way * .004, at + way * .009, at + way * .02], .011, .01, rgb("8a6240"), (1, 0, 0) if abs(way[0]) < .7 else (0, 1, 0), WOOL, sides=5, steps=2)
    f = Clay((-.06, 0, .02), (.06, .1, .13), .004)
    f.egg((0, .038, .05), (.038, .032, .03))
    f.chain([[0, .034, .065, .02], [0, .032, .092, .01]], .015)
    hog.surface(f, rgb("dcb98a"), WOOL, 600)
    hog.ball((0, .035, .104), .007, BLACK, GLOSS, 8)
    asleep(hog, f, (.018, .046, .072), .006, rgb("3a2418"))
    parts["hedgehog"] = (hog, (0, 0, 0))

    c = Clay((-.1, -.01, -.16), (.1, .13, .13), .005) # Whale
    c.egg((0, .05, .02), (.062, .05, .085))
    c.chain([[0, .045, -.05, .036], [0, .05, -.1, .018], [0, .07, -.125, .012]], .02)
    for s in (-1, 1):
        c.chain([[0, .075, -.125, .012], [s * .03, .085, -.14, .013], [s * .052, .088, -.15, .005]], .01, .5, (0, 1, 0))
        c.chain([[s * .055, .03, .03, .013], [s * .082, .015, .015, .011], [s * .092, .012, -.005, .005]], .01, .5, (0, 1, 0))
    whale = head_parts(c, rgb("2f55a8"), 1500, WOOL)
    patch(whale, c, (0, .012, .05), (.054, .026, .075), rgb("ece6d6"), WOOL, .002, 300)
    for s in (-1, 1):
        drawn(whale, c, [(s * .046, .062, .075), (s * .05, .056, .068), (s * .055, .061, .058)], rgb("0e1a3a"), .0015)
    drawn(whale, c, [(-.05, .036, .07), (0, .034, .105), (.05, .036, .07)], rgb("0e1a3a"), .0013)
    for s in (-1, 0, 1):
        whale.tube([[0, .096, .03], [s * .006, .112, .03], [s * .02, .118, .03]], [.0022, .002, .0012], CREAM, WOOL, 5)
    parts["whale"] = (whale, (0, 0, 0))

    c = Clay((-.09, -.01, -.11), (.09, .12, .13), .005) # Mouse
    c.egg((0, .038, -.01), (.045, .038, .06))
    c.chain([[0, .036, .035, .032], [0, .028, .075, .016], [0, .026, .092, .008]], .02)
    for s in (-1, 1):
        c.ball((s * .034, .07, .025), .024, .008, .4, (0, 0, 1))
        c.ball((s * .02, .01, .06), .011, .008)
    mouse = head_parts(c, rgb("a89f96"), 1500, WOOL)
    for s in (-1, 1):
        patch(mouse, c, (s * .034, .07, .036), (.016, .016, .012), rgb("d99a90"), WOOL, .0015, 120)
    asleep(mouse, c, (.014, .044, .07), .006, BLACK)
    mouse.ball((0, .029, .101), .006, rgb("c8685e"), WOOL, 8)
    mouse.tube(curve([[0, .025, -.065], [.03, .012, -.085], [.06, .008, -.06], [.062, .008, -.02]], 5), .0035, rgb("d99a90"), WOOL, 6)
    parts["mouse"] = (mouse, (0, 0, 0))
    write("knits", parts)
    out, x = [], 0
    for i, (m, _) in enumerate(parts.values()):
        q = Mesh(); q.place(m, ((i - 1.5) * .2, 0, 0)); out.append(q)
    return out


def goose():
    """The rocking goose, big enough to ride. Her rockers touch the ground at y 0."""
    white, orange = rgb("f0ead9"), rgb("cf6a22")
    c = Clay((-.34, .2, -.75), (.34, 1.3, .62), .014)
    c.egg((0, .56, -.05), (.2, .19, .38), .05)
    c.chain([[0, .6, -.36, .13], [0, .69, -.52, .07], [0, .76, -.64, .02]], .08, 1.5)
    c.chain([[0, .6, .2, .15], [0, .78, .32, .095], [0, .95, .335, .068], [0, 1.07, .33, .07]], .08)
    c.egg((0, 1.12, .35), (.075, .072, .09), .04)
    goose_ = head_parts(c, white, 4200, WOOD)
    for s in (-1, 1): # Wings carved in long feathers.
        for row, (n, long) in enumerate(((6, .42), (5, .3), (4, .19))):
            for k in range(n):
                y = .66 - k * .042 - row * .012
                x = s * (.165 + .035 * math.sin((k + 1) / n * 2.4) + row * .008)
                goose_.lock([(x * .93, y, .2 - row * .02), (x + s * .012, y - .01, .06 - row * .02), (x * .96, y + .02, .2 - long)], .075, .022, [rgb("dcd4c0"), white, rgb("f8f4e8")][row], (s, .25, 0), WOOD, root=.7)
        at = np.array([[s * .06, 1.14, .385]])
        for _ in range(8):
            at -= c.slope(at) * c.at(at)[:, None]
        goose_.ball(at[0], .0135, BLACK, GLOSS, 12, (.6, 1, 1))
        # Rockers and the board between them.
        goose_.tube([[s * .2, .03 + .2 * (abs(z) / .72) ** 2.2, z] for z in np.linspace(-.72, .72, 23)], .02, COBALT, GLOSS, 8, caps=True)
        for z in (-.3, .28):
            goose_.tube([[s * .19, .075, z * 1.02], [s * .13, .45, z * .7]], [.018, .024], COBALT, GLOSS, 10, caps=True)
        goose_.tube([[s * .0, .93, .3], [s * .17, .93, .29]], .016, OXBLOOD, WOOD, 10, caps=True)
        goose_.tube([[0, .27, .19], [s * .26, .27, .19]], .016, OXBLOOD, WOOD, 10, caps=True)
    for z in (-.3, .3):
        goose_.box((.4, .025, .08), (0, .07, z), COBALT, GLOSS, .006)
    b = Clay((-.08, 1.02, .38), (.08, 1.2, .6), .009)
    b.chain([[0, 1.115, .42, .04], [0, 1.1, .48, .03], [0, 1.09, .535, .016]], .02, 1.25)
    goose_.surface(b, orange, WOOD, 420)
    s_ = Clay((-.24, .6, -.32), (.24, .86, .16), .012) # A saddle, dished.
    s_.egg((0, .74, -.09), (.16, .035, .17), .03)
    s_.egg((0, .775, -.23), (.12, .045, .035), .04)
    goose_.surface(s_, OXBLOOD, FELT, 700)
    goose_.tube([[math.cos(a) * .205, .56 + math.sin(a) * .197, -.05] for a in np.linspace(0, math.tau, 25)], .008, OXBLOOD, FELT, 6)
    # A blue bow at her neck.
    goose_.tube([[math.sin(a) * .073, .985 + .0 * a, .333 + math.cos(a) * .073] for a in np.linspace(0, math.tau, 21)], .013, COBALT, FELT, 6)
    for s in (-1, 1):
        goose_.lock([(0, .985, .41), (s * .06, 1.01, .425), (s * .1, .98, .41)], .06, .018, COBALT, (0, .2, 1), FELT, root=.3)
        goose_.lock([(0, .985, .41), (s * .03, .92, .425), (s * .045, .86, .415)], .035, .008, COBALT, (0, .2, 1), FELT, root=.6)
    write("goose", {"goose": (goose_, (0, 0, 0))})
    return [goose_]


def goldfish():
    gold = rgb("dd5a16")
    c = Clay((-.03, -.035, -.06), (.03, .035, .05), .0025)
    c.egg((0, 0, .01), (.0125, .0165, .026), .006)
    c.chain([[0, 0, -.008, .009], [0, .001, -.024, .003]], .008, .6)
    fish = head_parts(c, gold, 700, GLOSS)
    patch(fish, c, (0, -.014, .012), (.012, .008, .022), rgb("f4c890"), GLOSS, .0006, 120)
    for s in (-1, 1):
        fish.ball((s * .0105, .004, .027), .0032, CREAM, GLOSS, 8, (.5, 1, 1))
        fish.ball((s * .0118, .004, .0275), .0019, BLACK, GLOSS, 6, (.5, 1, 1))
        fish.lock([(s * .01, -.005, .014), (s * .019, -.01, .005), (s * .022, -.014, -.006)], .012, .0015, rgb("f08a3a"), (0, 1, .3), GLOSS, root=.5)
    fish.lock([(0, .013, .014), (0, .022, .0), (0, .021, -.014)], .016, .0015, rgb("f08a3a"), (1, 0, 0), GLOSS, root=.8)
    tail = Mesh()
    for s in (-1, 1):
        tail.lock([(0, 0, -.022), (0, s * .011, -.036), (0, s * .017, -.056)], .02, .0015, rgb("f08a3a"), (1, 0, 0), GLOSS, root=.4)
    write("goldfish", {"fish": (fish, (0, 0, 0)), "tail": (tail, (0, 0, -.022))})
    return [fish, tail]


def train():
    """A wooden train on brass wheels. Each piece looks along +Z and is about 0.12 long."""
    parts = {}

    def wheels(m, spots, r=.013):
        for z in spots:
            m.tube([[-.026, r, z], [.026, r, z]], .0025, rgb("9a9890"), METAL, 6)
            for s in (-1, 1):
                w = Mesh()
                w.turned([(0, 0), (r, 0), (r, .005), (r * .6, .006), (r * .55, .004), (0, .004)], OXBLOOD, WOOD, 16)
                p, n, c, u, f = w.all()
                turn = np.array([[0, s, 0], [1, 0, 0], [0, 0, 1]], float)
                q = p @ turn.T + (s * .022, r, z)
                m.add(q, n @ turn.T, c, u, f if np.linalg.det(turn) > 0 else f[:, ::-1])

    e = Mesh()
    e.box((.04, .01, .125), (0, .02, 0), COBALT, GLOSS, .002)
    e.tube([[0, .044, -.02], [0, .044, .055]], .0185, COBALT, GLOSS, 18, caps=True)
    e.tube([[0, .044, .05], [0, .044, .058]], .0195, rgb("d8a83c"), METAL, 18, caps=True)
    e.box((.044, .044, .04), (0, .046, -.038), COBALT, GLOSS, .002)
    e.box((.052, .006, .052), (0, .071, -.038), OXBLOOD, GLOSS, .002)
    for s in (-1, 1):
        e.box((.002, .018, .018), (s * .0222, .054, -.038), CREAM, WOOD)
    e.turned([(0, .058), (.006, .058), (.0055, .075), (.0095, .088), (.0095, .091), (0, .091)], rgb("23211f"), WOOD, 14, at=(0, 0, .04))
    e.turned([(0, .058), (.008, .058), (.008, .066), (.004, .072), (0, .073)], rgb("d8a83c"), METAL, 14, at=(0, 0, .012), sharp=False)
    e.lock([(0, .014, .06), (0, .01, .072), (0, .006, .082)], .042, .012, OXBLOOD, (0, 1, 0), GLOSS, root=1.0)
    wheels(e, (-.04, -.002, .036), .0145)
    parts["engine"] = (e, (0, 0, 0))
    for i, (name, color) in enumerate((("car_0", rgb("d9a53a")), ("car_1", OXBLOOD), ("car_2", CREAM))):
        m = Mesh()
        m.box((.04, .008, .1), (0, .022, 0), COBALT, GLOSS, .002)
        if i < 2:
            for s in (-1, 1):
                m.box((.003, .024, .096), (s * .0185, .038, 0), color, WOOD)
                m.box((.034, .024, .003), (0, .038, s * .0465), color, WOOD)
        else:
            m.box((.04, .04, .09), (0, .046, 0), color, WOOD, .003)
            m.box((.048, .006, .1), (0, .069, 0), COBALT, GLOSS, .002)
            for s in (-1, 1):
                m.box((.002, .018, .006), (s * .0202, .046, 0), OXBLOOD, WOOD)
                m.box((.002, .006, .018), (s * .0202, .046, 0), OXBLOOD, WOOD)
        m.tube([[0, .02, .05], [0, .02, .064]], .0025, rgb("9a9890"), METAL, 6)
        wheels(m, (-.03, .03))
        parts[name] = (m, (0, 0, 0))
    write("train", parts)
    out = []
    for i, (m, _) in enumerate(parts.values()):
        q = Mesh(); q.place(m, (0, 0, -.13 * i + .2)); out.append(q)
    return out


def bedding():
    """Blankets for a toy's bed, 0.42 wide: made up flat, and tucked over somebody's legs."""
    parts = {}
    for name in ("flat", "tucked", "small"):
        c = Clay((-.26, -.12, -.3), (.26, .16, .34), .0075)
        wide, near, far = (.205, -.1, .305) if name != "small" else (.15, -.06, .27)
        q = np.abs(c.points() - np.array([0, .004, (near + far) / 2], np.float32)) - np.array([wide - .02, .001, (far - near) / 2 - .02], np.float32)
        slab = np.sqrt((np.maximum(q, 0) ** 2).sum(-1)) + np.minimum(q.max(-1), 0) - .013
        c.field = slab
        if name == "tucked": # Knees, and folds running down from them.
            c.chain([[-.075, .03, -.07, .062], [-.085, .035, .04, .05], [-.09, .01, .16, .03]], .08)
            c.chain([[.075, .03, -.07, .062], [.085, .035, .04, .05], [.09, .01, .16, .03]], .08)
        elif name == "small":
            c.egg((0, .02, .1), (.09, .05, .14), .1)
        c.field = c.field + .0022 * np.sin(c.points()[..., 0] * 46 + 3 * np.sin(c.points()[..., 2] * 9))
        m = Mesh()
        body = CREAM if name != "small" else rgb("e8d9b4")
        m.surface(c, body, WOOL, 1500)
        z = c.points()[..., 2]
        for at, half in ((far - .055, .012), (far - .087, .006)) if name != "small" else ((far - .04, .012), (near + .05, .012), ((near + far) / 2, .012)):
            m.surface(c, COBALT, WOOL, 260, field=np.maximum(c.field - .004, np.abs(z - at) - half), under=c.field + .001)
        if name != "small": # The sheet, turned down.
            m.surface(c, rgb("f7f3e8"), FELT, 360, field=np.maximum(c.field - .006, np.abs(z - near - .022) - .03), under=c.field + .001)
        parts[name] = (m, (0, 0, 0))
    write("bedding", parts)
    return [q[0] for q in parts.values()]


def arms():
    """Two left arms lying along -Z, palms down: a jointed wooden one to practice on, and
    the visitor's, in a cotton glove and a sleeve."""
    parts = {}
    for name in ("wood", "yours"):
        c = Clay((-.09, -.05, -.24), (.09, .1, .36), .005)
        gap = .004 if name == "wood" else .02
        c.chain([[0, .045, .3, .043], [0, .045, .16, .04], [0, .042, .02, .03], [0, .04, -.03, .028]], .02)
        c.egg((0, .036, -.075), (.042, .019, .05), .02)
        fingers = [(-.031, -.105, .068, .0085), (-.0105, -.115, .078, .009), (.0105, -.113, .072, .0088), (.03, -.104, .055, .0078)]
        for x, z, long, r in fingers:
            c.chain([[x, .036, z, r], [x * 1.12, .043, z - long * .45, r], [x * 1.18, .03, z - long, r * .85]], gap)
        c.chain([[.034, .034, -.05, .012], [.058, .032, -.085, .0105], [.064, .026, -.118, .009]], .016)
        m = Mesh()
        if name == "wood":
            m.surface(c, rgb("d8a868"), WOOD, 3000)
            for x, z, long, r in fingers:
                for at in (.0, .5):
                    m.ball((x * (1 + .2 * at), .037 + .004 * at, z - long * at), r * 1.12, rgb("b07c40"), WOOD, 10)
            m.tube([[-.031, .042, -.03], [.031, .042, -.03]], .0295, rgb("b07c40"), WOOD, 16, caps=True)
            m.tube([[0, .045, .3], [0, .045, .35]], [.044, .044], rgb("b58a3e"), METAL, 20, caps=True)
        else:
            m.surface(c, rgb("b98a5a"), FELT, 3000)
            for x in (-.02, 0, .02):
                drawn(m, c, [(x, .06, -.1), (x * .95, .06, -.075), (x * .9, .06, -.05)], rgb("7e5a36"), .0011)
            s = Clay((-.09, -.04, .2), (.09, .13, .4), .006)
            s.chain([[0, .046, .24, .053], [0, .048, .31, .058], [0, .05, .37, .062]], .02)
            m.surface(s, COBALT, FELT, 700)
            m.tube([[math.cos(a) * .055, .046 + math.sin(a) * .055, .238] for a in np.linspace(0, math.tau, 25)], .008, COBALT, FELT, 6)
        parts[name] = (m, (0, 0, 0))
    write("arms", parts)
    return [q[0] for q in parts.values()]


def night_light():
    """A tin lamb full of holes, with a lamp inside."""
    white = rgb("e9e2cf")
    c = Clay((-.12, 0, -.16), (.12, .27, .17), .006)
    c.egg((0, .12, -.01), (.082, .076, .105))
    for i in range(40):
        a, t = i * 2.399, 1 - 1.5 * (i + .5) / 40
        r = math.sqrt(max(1 - t * t, 0))
        c.ball((.075 * r * math.cos(a), .12 + .07 * t, -.01 + .1 * r * math.sin(a)), .021, .01)
    m = head_parts(c, white, 2200, GLOSS)
    h = Clay((-.09, .1, .05), (.09, .27, .2), .005)
    h.egg((0, .195, .115), (.036, .036, .046), .01)
    for s in (-1, 1):
        h.chain([[s * .03, .212, .1, .01], [s * .06, .204, .1, .013], [s * .074, .188, .102, .006]], .01, .5, (0, 1, 0))
    m.surface(h, rgb("33405f"), GLOSS, 900)
    for s in (-1, 1):
        drawn(m, h, [(s * .012, .208, .15), (s * .018, .203, .15), (s * .025, .208, .145)], CREAM, .0016, kind=GLOSS)
        for z in (-.065, .055):
            m.turned([(0, 0), (.013, 0), (.013, .008), (.0095, .012), (.0095, .07), (0, .07)], rgb("33405f"), GLOSS, 12, at=(s * .042, 0, z))
    glow = Mesh()
    for i in range(34): # Where the light gets out.
        a, t = i * 2.399, .92 - 1.25 * (i + .5) / 34
        r = math.sqrt(max(1 - t * t, 0))
        at = np.array([[.095 * r * math.cos(a), .12 + .09 * t, -.01 + .12 * r * math.sin(a)]])
        for _ in range(10):
            at -= c.slope(at) * c.at(at)[:, None]
        if h.at(at)[0] < .004:
            continue
        n = c.slope(at)[0]
        x = unit(np.cross(n, (0, 1, .01))); y = np.cross(n, x)
        q = [at[0] + n * .004 + (x * math.sin(k * math.pi / 5) + y * math.cos(k * math.pi / 5)) * (.0085 if k % 2 == 0 else .0038) for k in range(10)]
        glow.quad(q, BUTTER, GLOSS, normal=n)
    write("night_light", {"lamb": (m, (0, 0, 0)), "glow": (glow, (0, 0, 0))})
    return [m, glow]


ALL = {f.__name__: f for f in (bear, rabbit, giraffe, elephant, duck, owl, soldier, draft_dog, buttons, knits, goose, goldfish, train, bedding, arms, night_light)}

if __name__ == "__main__":
    Mesh.detail = 0.7
    args = sys.argv[1:]
    look = args[args.index("--look") + 1] if "--look" in args else None
    names = [a for a in args if a in ALL] or list(ALL)
    for name in names:
        meshes = ALL[name]()
        if look:
            p = np.concatenate([m.all()[0] for m in meshes])
            middle, half = (p.min(0) + p.max(0)) / 2, np.linalg.norm(p.max(0) - p.min(0)) / 2 * .85
            for yaw in (25, 200):
                sketch(meshes, Path(look) / f"{name}_{yaw}.png", yaw, 12, 420, half, middle)
