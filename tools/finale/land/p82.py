#!/usr/bin/env python3
"""82, the smoke: a terrace at the corner of a spur, a hollow under a brow of rock where the knot
hangs, and across a bay the whole mountain, from its beach to the garden. See docs/divine_comedy.md.

  p82.py [near] [doors] [floor] [far] [shore] [surf] [plants]
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

SUN = (0.74, 0.60, 0.40)
KNOT = (-2.5, 3.5, -16.0) # Also in p82_release.gd.
HOLLOW = (-3.2, -16.0, 8.6) # x, z and how wide.
BACK = ((0.0, 28.6), 180)
ON = ((-12.0, -30.0), 68)
ON_HIGH = 0.72
PEAK = (-260.0, -420.0)
SEA = -120.0
OLIVES = [(5.7, -41.6, 1.0, 20), (-7.6, -40.2, 1.12, 150), (4.05, 25.2, 1.05, 250)] # x, z, size and turn. Also in p82_view.gd.
CROWN = ((-0.2, 2.9, -0.25), (2.0, 1.3, 1.6)) # Of an olive tree: its middle and how far it reaches.
KEYS = [Key(SUN, 200, 0.05, True), Key(KNOT, 24, 0.12)]


def meld(a, b, k):
    """The larger of two, with a rounded edge."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.maximum(a, b) + h * h * k * 0.25


def edge(x, z):
    """How far beyond the edge of the terrace, in plan."""
    strip = np.maximum(x - 5.0 - 0.4 * np.sin(z * 0.21), -45.0 - z)
    corner = np.hypot(x + 0.5, z + 36.0) - 11.0 # The bastion at the corner.
    return np.minimum(strip, corner)


def wall(x, y, z):
    """How far from the cliff, in plan."""
    lean = np.interp(y, [-2, 4, 9, 16, 30, 40], [0.0, 0.1, -0.2, -0.9, -3.4, -6.0])
    # Over the hollow it leans out far, and the knot hangs from there.
    lean = lean + np.interp(y, [8.6, 10.4, 13, 17, 23, 29], [0, 7.4, 8.4, 7.6, 3.4, 0]) * np.exp(-((z - HOLLOW[1] + 0.12 * (y - 10)) / 9.5) ** 4)
    way = 0.5 * np.sin(z * 0.33 + 1) + 0.3 * np.sin(z * 0.8 + y * 0.2)
    # North of the hollow it falls back to the left, along the line of sight to the peak.
    back = (x + 9.0) * 0.85 - (z + 22.0) * 0.53
    return meld(x + 5.4 - lean - way, back - lean + 0.5 * np.sin(z * 0.4), 5.0)


def ledges(p, d, high=1.7, deep=0.34):
    """Beds that stick out here and there, where the marble's shader draws them."""
    near = np.abs(d) < 2
    if near.any():
        q = p[near]
        layer = (q[:, 1] + q[:, 0] * 0.05 - q[:, 2] * 0.03) / high + noise(q, 7, 81, 2) * 0.25
        which = np.floor(layer)
        out = np.modf(np.abs(np.sin(which * 12.9898)) * 437.585)[0] - 0.5
        some = np.clip(noise(q * [1, 0.35, 1], 5.0, 83, 2) * 1.8 + 0.45, 0, 1)
        d = d.copy()
        d[near] -= deep * some * (out + 0.5 * np.clip((layer - which - 0.8) * 5, 0, 1))
    return d


def rock_near(p):
    x, y, z = p.T
    cliff = wall(x, y, z)
    # The hollow.
    r = np.hypot(x - HOLLOW[0], z - HOLLOW[1])
    dome = np.hypot(r, np.maximum(y - 3.5, 0) * 1.12) - HOLLOW[2]
    solid = np.maximum(cliff * 0.8, -dome)
    # The rock that ends the terrace in the south, and the fall of stones in the northwest.
    south = np.maximum(np.maximum(31.2 - z + 0.12 * y, x - 6.5 + y * 0.35), y - 13 + (x + 4) * 0.5)
    west = np.maximum(x + 20.5 + y * 0.8 + (z + 45) * 0.2, y - 6.0)
    solid = np.minimum(solid, np.minimum(south, west))
    d = ledges(p, rough(p, solid, 1.15, 5.2, 3, 5))
    d = np.where(r < HOLLOW[2] + 3, np.maximum(d, -(dome + 0.7)), d)
    # Below the edge the cliff goes on down.
    under_ = np.maximum(edge(x, z) + np.minimum(y, 0) * 0.32 + 0.5, y + 0.35)
    d = np.minimum(d, ledges(p, rough(p, under_, 0.9, 4.4, 7, 4)) + np.where(y > -1.2, 0.35, 0))
    d = gate_rock(p, d, *BACK, 0, wide=3.6, tall=5.2, deep=4.0, seed=4)
    d = gate_rock(p, d, *ON, ON_HIGH, wide=3.4, tall=5.6, deep=4.6, seed=8)
    return np.maximum(d, -panels(p))


# Shallow niches in the cliff for the reliefs: z of the middle, and half as wide. Also in p82_visions.gd.
PANELS = [(17.6, 1.5), (13.4, 1.5), (9.2, 1.5), (5.0, 1.5), (0.8, 1.5), (-3.4, 1.5)]


def olives(p):
    """Where the crowns of the olive trees are, with gaps in them, for the shade they give."""
    d = np.full(len(p), 9.0)
    for at_x, at_z, size, _turn in OLIVES:
        q = (p - [at_x, 0, at_z]) / size
        crown = (np.linalg.norm((q - CROWN[0]) / CROWN[1], axis=1) - 1) * 1.2
        crown = np.maximum(crown, 0.05 - noise(p, 0.55, 91, 2) * 1.1)
        trunk = np.hypot(q[:, 0], q[:, 2]) - 0.17 + np.where(q[:, 1] > 2.4, 9, 0)
        d = np.minimum(d, np.minimum(crown, trunk) * size)
    return d


def over_floor(p):
    return np.minimum(rock_near(p), olives(p))


def panels(p):
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for at, half in PANELS:
        q = np.column_stack([x + 6.3, y - 1.95, z - at])
        d = np.minimum(d, box(q, (-0.55, -1.2, -half), (2.2, 1.25, half), 0.05))
    return d


def ground(p):
    """The floor of the terrace, with its steps and the parapet, at a finer grain."""
    x, y, z = p.T
    e = edge(x, z)
    r = np.hypot(x - HOLLOW[0], z - HOLLOW[1])
    worn = noise(p * [1, 0, 1], 5.0, 5, 3) * 0.10 + noise(p * [1, 0, 1], 0.9, 6, 2) * 0.022
    worn *= np.clip((r - 6.2) / 1.5, 0.0, 1)
    for at, _yaw in (BACK, ON):
        worn *= np.clip((np.hypot(x - at[0], z - at[1]) - 3.2) / 1.5, 0, 1)
    d = np.maximum(np.maximum(y - worn, e), -1.2 - y)
    # Steps up to the gate, round, as if poured.
    a = np.radians(ON[1])
    side, ahead = (x - ON[0][0]) * np.cos(a) - (z - ON[0][1]) * np.sin(a), (x - ON[0][0]) * np.sin(a) + (z - ON[0][1]) * np.cos(a)
    away = np.where(ahead > -2, np.hypot(np.maximum(np.abs(side) - 1.9, 0), np.maximum(ahead - 1.9, 0)), 9)
    for n in range(4):
        d = np.minimum(d, np.maximum(np.maximum(away - 0.35 * (3 - n) - 0.02, y - ON_HIGH + 0.18 * (3 - n)), -0.5 - y))
    # A parapet with a cap and a foot, worn round, and broken down in places.
    along = np.arctan2(z + 20, x + 30) * 30
    worn_off = 0.10 * noise(np.column_stack([x, z * 0, z]), 1.7, 31, 3) - 0.42 * np.clip(noise(np.column_stack([x, z * 0, z]), 6.0, 33, 1) * 2.4 - 0.9, 0, 1)
    top = 0.96 + worn_off
    m = np.abs(e + 0.62)
    body = np.maximum(m - 0.17, y - top)
    cap = np.maximum(m - 0.27, np.abs(y - top + 0.07) - 0.085)
    foot = np.maximum(m - 0.27, y - 0.17)
    wall_ = np.minimum(np.minimum(body, cap), foot) - 0.02
    # Panels sunk between its posts.
    post = np.abs((along / 1.55) % 1.0 - 0.5) * 1.55
    sunk = np.maximum(np.maximum(post - 0.56, np.abs(y - 0.5) - 0.23), 0.11 - m)
    wall_ = np.maximum(wall_, -sunk)
    wall_ = np.maximum(np.maximum(wall_, z - 30.5), -0.4 - y)
    return np.minimum(d, wall_)


LEVELS = [-108.0, -60.0, 0.0, 60.0, 120.0, 180.0, 240.0] # The seven terraces.


def massif(p):
    """The whole mountain, seen across the bay, and the spur the player stands on."""
    x, y, z = p.T
    a = np.arctan2(z - PEAK[1], x - PEAK[0])
    r = np.hypot(x - PEAK[0], z - PEAK[1])
    wander = 1 + 0.07 * np.sin(a * 3 + 0.8) + 0.045 * np.sin(a * 7 + 2 + y * 0.004) + 0.02 * np.sin(a * 17 + y * 0.01)
    at = [-128, -108.1, -108, -60.1, -60, -0.1, 0, 59.9, 60, 119.9, 120, 179.9, 180, 239.9, 240, 262]
    out = [310, 292, 276, 256, 240, 218, 203, 181, 166, 146, 132, 113, 100, 84, 74, 66]
    main = (r - np.interp(y, at, out) * wander) * 0.93
    main = np.maximum(main, y - 242 - 22 * np.clip(1 - (r / 78) ** 2, 0, 1))
    # Gullies run down between the terraces.
    gully = np.abs(((a * 9 + 0.7 * np.sin(y * 0.03 + a * 5)) / np.pi) % 1.0 - 0.5)
    crag = 0.5 - np.abs(noise(p * [1, 0.32, 1], 62, 23, 4))
    main -= 11.0 * crag * np.clip(np.abs(((y + 0.0) % 60) - 30) / -30 + 1.25, 0, 1)
    main += 6.0 * np.clip(1 - gully / 0.16, 0, 1) * np.clip(np.abs(((y + 0.0) % 60) - 30) / -30 + 1, 0, 1)
    spur_edge = [-128, 0, 0.1, 59.9, 60, 90]
    off = np.interp(y, spur_edge, [34, 0, -12, -30, -46, -66])
    # The box from the corner southward, cut off toward the bay.
    spur = meld(np.abs(x + 82.5) - 87.5, np.abs(z - 175) - 220, 14.0) - off
    spur = np.maximum(np.maximum(spur, np.where(y < 0, -99.0, (x + 9.0) * 0.85 - (z + 22.0) * 0.53 - off - 12)), y - 74)
    neck = np.maximum(tube(p * [1, 0, 1], [(-130, 0, 110), (-290, 0, -20), (-330, 0, -260)], 70) - off, y - 90)
    d = np.minimum(main, np.minimum(spur, neck))
    d = rough(p, d, 5.0, 30.0, 21, 5)
    # Keep each terrace open and level, like a road.
    for level in LEVELS[:-1]:
        near = np.abs(y - level - 4) < 4
        d = np.where(near & (main < 14) & (main > -1), np.maximum(d, np.minimum(main, 2)), d)
    # Clear of what is carved finer.
    inside = np.maximum(np.maximum(np.abs(x + 8) - 26, np.abs(z + 5) - 48), np.abs(y - 8) - 26)
    if (inside < 6).any():
        own = np.where(y < 0, edge(x, z) + y * 0.32, wall(x, y, z)) + 3.4
        own = np.maximum(own, HOLLOW[2] + 3.0 - np.hypot(np.hypot(x - HOLLOW[0], z - HOLLOW[1]), np.maximum(y - 3.5, 0) * 1.12))
        d = np.where(inside < 0, own, d)
    return np.maximum(d, -130 - y)


def green(p, n):
    """Paint: 0 is grass."""
    lush = np.clip(noise(p, 26, 41, 3) * 1.6 + 0.5, 0, 1)
    flat = np.clip((n[:, 1] - 0.45) / 0.3, 0, 1)
    top = np.clip((p[:, 1] - 236) / 6, 0, 1)
    ledge = np.clip(noise(p, 9, 44, 2) * 2 - 0.1, 0, 1) * np.clip((n[:, 1] - 0.1) / 0.3, 0, 1) * 0.85
    return 1 - np.maximum(np.maximum(flat * (0.35 + 0.65 * lush), ledge), top)


def near_green(p, n):
    x, y, z = p.T
    e = edge(x, z)
    r = np.hypot(x - HOLLOW[0], z - HOLLOW[1])
    tufts = noise(p, 2.4, 51, 3)
    by_wall = np.clip(1.4 - np.abs(wall(x, np.zeros_like(y), z)) * 0.7, 0, 1)
    by_edge = np.clip(1.3 - np.abs(e + 1.2) * 0.9, 0, 1)
    grow = np.clip(tufts * 1.7 + np.maximum(by_wall, by_edge) * 0.75 - 0.05, 0, 1) * np.clip((n[:, 1] - 0.4) / 0.3, 0, 1)
    grow *= np.clip(rock_near(p) / 0.25 - 0.3, 0, 1) # Not up the rock.
    return 1 - grow * np.clip((r - 6.6) / 1.2, 0, 1) * (y < 0.3) - 0.8 * np.clip(noise(p, 1.6, 52, 2) * 2 - 0.9, 0, 1) * (n[:, 1] > 0.55) * (y > 2)


def shore():
    """Beach and surf at the foot of the mountain, and where the trees stand."""
    def beach(p):
        x, y, z = p.T
        d = massif_bare(p)
        return np.maximum(y - (-117.2 - np.clip(d, 0, 60) * 0.11), np.maximum(d - 44, -126 - y))
    return beach


def massif_bare(p):
    q = p.copy()
    q[:, 1] = -112
    return massif(q)


def plants():
    """Trees of the garden and of the terraces, by dropping points on the far land."""
    import trimesh
    scene = trimesh.load(ROOT / "art/models/finale_rock/p82_far.glb")
    land = trimesh.util.concatenate([g for name, g in scene.geometry.items() if name != "solid"])
    dice = np.random.default_rng(82)
    spots, faces = trimesh.sample.sample_surface(land, 60000, seed=82)
    n = land.face_normals[faces]
    y = spots[:, 1]
    r = np.hypot(spots[:, 0] - PEAK[0], spots[:, 2] - PEAK[1])
    toward = (spots[:, 0] - PEAK[0]) * 0.56 + (spots[:, 2] - PEAK[1]) * 0.83 > -60 # Those on the far side are never seen.
    close = (np.abs(spots[:, 0]) < 40) & (np.abs(spots[:, 2]) < 60)
    top = (y > 238) & (n[:, 1] > 0.3) & toward
    ledge = (n[:, 1] > 0.75) & (y < 238) & (y > -114) & toward & ~close & (noise(spots, 30, 61, 2) > 0.0)
    rows = []
    for which, most, low, high, kind in ((top, 700, 8.0, 15.0, 0), (ledge, 1000, 5.0, 12.0, 1)):
        ids = np.flatnonzero(which)
        ids = dice.permutation(ids)[:most]
        for i in ids:
            rows.append([*spots[i].round(1).tolist(), round(float(dice.uniform(low, high)), 1), kind if dice.random() < 0.75 else 1 - kind])
    # Grass and flowers at hand, where the ground is painted green.
    scene = trimesh.load(ROOT / "art/models/finale_rock/p82_floor.glb")
    grass = []
    for name, mesh in scene.geometry.items():
        if name == "solid":
            continue
        spots, faces = trimesh.sample.sample_surface(mesh, max(int(mesh.area * 60), 1), seed=5)
        paint = near_green(spots, mesh.face_normals[faces])
        for i in np.flatnonzero((paint < 0.34) & (mesh.face_normals[faces][:, 1] > 0.8) & (spots[:, 1] < 0.4)):
            grass.append([*spots[i].round(2).tolist(), int(dice.integers(0, 4))])
    grass = [grass[i] for i in dice.permutation(len(grass))[:2800]]
    text = "{\n\"trees\": [\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows) + "],\n\"grass\": [\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in grass) + "]\n}\n"
    (ROOT / "data/finale/p82_plants.json").write_text(text)
    print(len(rows), "trees,", len(grass), "tufts")


def surf():
    """A ribbon along the water's edge. Red in its points runs from the sand out to the sea."""
    from skimage.measure import find_contours
    low, step = np.array([-640.0, -780.0]), 3.0
    nx, nz = 254, 371
    gx, gz = np.meshgrid(low[0] + np.arange(nx) * step, low[1] + np.arange(nz) * step, indexing="ij")
    p = np.column_stack([gx.ravel(), np.full(gx.size, SEA), gz.ravel()])
    field = shore()(p).reshape(nx, nz)
    parts = []
    for n, line in enumerate(find_contours(field, 0.0)):
        if len(line) < 30:
            continue
        at = low + line * step
        for _ in range(6):
            at[1:-1] = (at[:-2] + at[1:-1] * 2 + at[2:]) / 4
        along = np.gradient(at, axis=0)
        out = np.column_stack([along[:, 1], -along[:, 0]])
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        probe = at + out * 3
        if np.median(shore()(np.column_stack([probe[:, 0], np.full(len(probe), SEA), probe[:, 1]]))) < 0:
            out = -out
        rows = [at - out * 3, at + out * 3, at + out * 10, at + out * 20]
        v = np.concatenate([np.column_stack([r[:, 0], np.full(len(r), SEA + 0.9 - 0.12 * k), r[:, 1]]) for k, r in enumerate(rows)])
        color = np.ones((len(v), 4))
        color[:, 0] = np.repeat([0.0, 0.26, 0.56, 1.0], len(at))
        m = len(at)
        f = []
        for k in range(3):
            a = np.arange(m - 1) + k * m
            f += [np.column_stack([a, a + 1, a + m]), np.column_stack([a + 1, a + m + 1, a + m])]
        parts.append((f"part_{n}", v, np.tile([0, 1.0, 0], (len(v), 1)), color, np.concatenate(f)))
    print("surf:", write("p82_surf", parts) // 1024, "KB in", len(parts))


def doors():
    """Sinks the rock in the two doorways. Its floor there is as high as the terrace's, but carved much coarser, so that
    it lay over the flagstones in torn sheets and came up before the lowest steps of the stair. Runs after `near`."""
    import struct
    path = ROOT / "art/models/finale_rock/p82.glb"
    blob = bytearray(path.read_bytes())
    size = struct.unpack_from("<I", blob, 12)[0]
    head, start = json.loads(blob[20:20 + size]), 28 + size
    moved = 0
    for mesh in head["meshes"]:
        accessor = head["accessors"][mesh["primitives"][0]["attributes"]["POSITION"]]
        v = np.frombuffer(blob, "<f4", accessor["count"] * 3, start + head["bufferViews"][accessor["bufferView"]]["byteOffset"]).reshape(-1, 3)
        for (at, yaw), high in ((BACK, 0.0), (ON, ON_HIGH)):
            a = np.radians(yaw)
            x, y, z = v[:, 0] - at[0], v[:, 1] - high, v[:, 2] - at[1]
            side, ahead = x * np.cos(a) - z * np.sin(a), x * np.sin(a) + z * np.cos(a)
            floor = (np.abs(side) < 1.45) & (ahead > -1.42) & (ahead < 0.6) & (np.abs(y) < 0.28)
            foot = (np.abs(side) < 1.45) & (ahead > -1.62) & (ahead <= -1.42) & (y > -0.28) & (y < 0.9)
            v[floor, 1] -= 0.4
            v[foot] -= np.array([np.sin(a), 0, np.cos(a)], "<f4") * 0.3 # Back behind the picture of the stair.
            moved += floor.sum() + foot.sum()
        accessor.update(min=v.min(0).tolist(), max=v.max(0).tolist())
    text = json.dumps(head).encode()
    text += b" " * (-len(text) % 4)
    rest = bytes(blob[start:])
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + bytes(blob[start - 8:start]) + rest)
    print("doors:", moved, "points")


if __name__ == "__main__":
    asked = sys.argv[1:] or ["near", "doors", "floor", "far", "shore", "surf", "plants"]
    both = lambda p: np.minimum(rock_near(p), ground(p))
    if "near" in asked:
        carve("p82", rock_near, ((-27, -26, -50), (15, 34, 37)), cell=0.33, keys=KEYS, faces=80000, solid=30000, paint=near_green, stands=lambda p: np.minimum(ground(p), olives(p)))
    if "doors" in asked:
        doors()
    if "floor" in asked:
        carve("p82_floor", ground, ((-20, -1.0, -48.5), (12, 1.6, 34)), cell=0.12, keys=KEYS, faces=60000, solid=26000, paint=near_green, stands=over_floor)
    if "far" in asked:
        carve("p82_far", massif, ((-640, -128, -780), (60, 262, 300)), cell=4.6, keys=[Key(SUN, 400, 0.05, True)], faces=100000, solid=300, chunk=160, paint=green)
    if "shore" in asked:
        carve("p82_shore", shore(), ((-640, -126, -780), (120, -112, 330)), cell=2.6, keys=[Key(SUN, 300, 0.05, True)], faces=26000, solid=300, chunk=250, paint=lambda p, n: 1 - np.clip((p[:, 1] + 118.4) / 0.8, 0, 1) * np.clip(noise(p, 14, 71, 2) * 2 + 0.6, 0, 1))
    if "surf" in asked:
        surf()
    if "plants" in asked:
        plants()
