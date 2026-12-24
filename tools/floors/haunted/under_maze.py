"""The Merrow House's catacombs, in the cellar: a small maze that always lets you out.

Cells are 1.98 by 1.99 m between walls 0.6 m thick, 11 across and 4 deep. The
bones and skulls on the walls are written to data/haunted_under_maze.json, and
bones.gd draws them.
"""
import json
import math
import random

from floor_kit import *

RUBBLE, STONE, CARVED, BONE, IRON, BRASS, WOOD, BOARDS = "haunted_under_rubble", "haunted_stone", "haunted_under_carved", "haunted_bone", "haunted_iron", "haunted_brass", "haunted_wood", "haunted_boards"
SCRIPTS = "haunted/under/"
WEST, EAST, NORTH, SOUTH = -19.85, 7.925, -14.85, -5.075
COLS, ROWS, T = 11, 4, 0.6
CW, CH = (EAST - WEST - (COLS - 1) * T) / COLS, (SOUTH - NORTH - (ROWS - 1) * T) / ROWS
HIGH = 2.6
SKIN = 0.15
dice = random.Random(65)

# Open ways: between a cell and the next one east, and between a cell and the next one south.
ACROSS = {0: [0, 1, 2, 3, 4, 5, 6, 8, 9], 1: [0, 3, 4, 5, 7, 8], 2: [1, 2, 3, 4, 5, 6, 8, 9], 3: [0, 1, 2, 3, 4, 6, 7, 8, 9]}
DOWN = {0: [0, 1, 4, 7, 9, 10], 1: [0, 2, 7, 10], 2: [0, 5, 8]}
PUSH = (3, 5) # Closed, but this wall sinks when pushed.


def left(c): return WEST + c * (CW + T)
def top(r): return NORTH + r * (CH + T)
def mid(r, c): return left(c) + CW / 2, top(r) + CH / 2


BONES = {}


class Chunk:
    """Part of the maze that is drawn as one piece."""
    def __init__(self, name, x, z):
        self.name, self.x, self.z, self.boxes, self.skulls, self.ends = name, x, z, [], [], []

    def box(self, w, h, d, x, y, z, mat, **k): self.boxes.append(b(w, h, d, x - self.x, y, z - self.z, mat, **k))


WATCHERS = []
TEXTS = []


def face(chunk, x, z, yaw, wide, kind):
    """Dresses one side of a wall. (x, z) is the middle of its core's surface and yaw the way it looks."""
    a = math.radians(yaw)
    out, side = (math.sin(a), math.cos(a)), (math.cos(a), -math.sin(a))
    at = lambda s_, o: (x + side[0] * s_ + out[0] * o, z + side[1] * s_ + out[1] * o)
    flip = abs(out[0]) > 0.5

    def put(w, h, d, s_, y, o, mat, **k):
        px, pz = at(s_, o)
        chunk.box(d if flip else w, h, w if flip else d, px, y, pz, mat, **k)

    if kind == "plain":
        put(wide, HIGH, SKIN, 0, 0, SKIN / 2, RUBBLE)
        return
    low, high = (0.42, 1.92) if kind == "stack" else (0.95, 1.65)
    put(wide, low, SKIN, 0, 0, SKIN / 2, RUBBLE)
    put(wide, HIGH - high, SKIN, 0, high, SKIN / 2, RUBBLE)
    jamb = 0.16
    for e in (-1, 1):
        put(jamb, high - low, SKIN, e * (wide - jamb) / 2, low, SKIN / 2, RUBBLE)
    put(wide - 0.1, 0.05, SKIN + 0.04, 0, low - 0.03, SKIN / 2 + 0.02, CARVED)
    room_ = wide - 2 * jamb
    if kind == "stack": # Long bones in rows with skulls between, as in Paris, but smaller and politer.
        y = low + 0.02
        for row in ("bones", "skulls", "bones", "skulls", "bones"):
            if row == "skulls":
                n = int(room_ / 0.158)
                for i in range(n):
                    px, pz = at((i - (n - 1) / 2) * room_ / n, 0.085)
                    chunk.skulls.append([px - chunk.x, y, pz - chunk.z, yaw + dice.uniform(-7, 7)])
                y += 0.205
            else:
                rows, pitch = 5, 0.0625
                n = int(room_ / 0.072)
                for j in range(rows):
                    for i in range(n - j % 2):
                        px, pz = at((i - (n - 1 - j % 2) / 2) * room_ / n, 0.095 + dice.uniform(-0.012, 0.008))
                        chunk.ends.append([px - chunk.x, y + 0.03 + j * pitch, pz - chunk.z, yaw + dice.uniform(-9, 9)])
                y += rows * pitch + 0.03
        put(room_, high - low, 0.02, 0, low, 0.012, "#17110d r1")
    elif kind == "niches":
        put(room_, high - low, 0.012, 0, low, 0.006, "#17110d r1")
        for e in (-0.5, 0.5):
            put(0.12, high - low, SKIN, e * room_ * 0.62, low, SKIN / 2, CARVED)
        for i in (-1, 0, 1):
            px, pz = at(i * room_ * 0.345 if i else 0, 0.075)
            if i == 0:
                put(room_ * 0.4, 0.07, SKIN + 0.02, 0, low, SKIN / 2, CARVED)
                WATCHERS.append((px, low + 0.07, pz, yaw))
            else:
                chunk.skulls.append([px - chunk.x, low + 0.02, pz - chunk.z, yaw])
                for j in range(3):
                    chunk.ends.append([px - chunk.x + (j - 1) * 0.05 * side[0], low + 0.33, pz - chunk.z + (j - 1) * 0.05 * side[1], yaw])
    elif kind == "sealed": # Two graves closed with slabs.
        for y, h in ((low + 0.02, 0.3), (low + 0.37, 0.3)):
            put(room_ - 0.02, h, 0.09, 0, y, 0.05, CARVED, r=0.01)
        TEXTS.append((*at(0, 0.098), yaw, low + 0.17))


def build():
    chunks = {}
    def chunk(c):
        k = min(int(c // 2), 5)
        if k not in chunks:
            chunks[k] = Chunk(f"maze_{k}", rn(left(k * 2) + CW + T / 2), rn((NORTH + SOUTH) / 2))
        return chunks[k]

    kinds = ["stack", "niches", "sealed", "stack", "plain", "niches", "stack", "plain", "sealed"]
    turn = 0
    def next_kind():
        nonlocal turn
        turn += 1
        return kinds[(turn * 5) % len(kinds)]

    plain = {(1, 6, "a"), (2, 9, "v"), (2, 10, "v")} # The tiled wall and the lane have their own fronts.
    for r in range(ROWS):
        for c in range(COLS - 1):
            if c in ACROSS[r] or (r, c) == PUSH:
                continue
            k = chunk(c)
            x, z = left(c) + CW + T / 2, top(r) + CH / 2
            k.box(T - 2 * SKIN, HIGH, CH, x, 0, z, RUBBLE)
            k.boxes.append(hit(T, HIGH, CH + 0.02, x - k.x, 0, z - k.z))
            for side in (-1, 1):
                face(k, x + side * (T / 2 - SKIN), z, 90 * side, CH, "plain" if (r, c) == (1, 6) and side < 0 else next_kind())
    for r in range(ROWS - 1):
        for c in range(COLS):
            if c in DOWN[r]:
                continue
            k = chunk(c)
            x, z = left(c) + CW / 2, top(r) + CH + T / 2
            k.box(CW, HIGH, T - 2 * SKIN, x, 0, z, RUBBLE)
            k.boxes.append(hit(CW + 0.02, HIGH, T, x - k.x, 0, z - k.z))
            for side in (-1, 1):
                face(k, x, z + side * (T / 2 - SKIN), 0 if side > 0 else 180, CW, "plain" if (r, c) in ((2, 9), (2, 10)) and side > 0 else next_kind())
    for r in range(ROWS - 1):
        for c in range(COLS - 1):
            if r == 0 and c == 0:
                continue # The chapel is open in the middle.
            k = chunk(c)
            x, z = left(c) + CW + T / 2, top(r) + CH + T / 2
            k.boxes += [s(T, HIGH, T, x - k.x, 0, z - k.z, RUBBLE)]
            k.box(T + 0.06, 0.09, T + 0.06, x, 0, z, CARVED, r=0.01)
            k.box(T + 0.1, 0.1, T + 0.1, x, 2.22, z, CARVED, r=0.015)
    for r, c in ((3, 3), (3, 1), (2, 5), (1, 4), (0, 5), (0, 9), (2, 3), (3, 7), (0, 2), (2, 9), (1, 8)): # Low arches over some ways.
        k = chunk(c)
        x, z = left(c) + CW + T / 2, top(r) + CH / 2
        n = 9
        for i in range(n):
            u = (i + 0.5) / n * 2 - 1
            low = 2.08 + 0.34 * math.sqrt(max(1 - u * u, 0))
            k.box(0.34, HIGH - low, CH / n + 0.002, x, low, z + u * CH / 2, CARVED if i % 2 == 0 else RUBBLE)
    return list(chunks.values())


CHUNKS = build()


def altar():
    p = [s(1.7, 0.1, 0.7, 0, 0, 0.35, CARVED), s(1.36, 0.72, 0.42, 0, 0.1, 0.25, "#17110d r1"), s(1.72, 0.09, 0.72, 0, 0.86, 0.36, CARVED, r=0.02), b(1.6, 0.05, 0.64, 0, 0.815, 0.34, CARVED, r=0.012)]
    p += [b(0.13, 0.72, 0.5, x, 0.1, 0.32, CARVED, r=0.012) for x in (-0.72, 0.72)]
    p += [b(1.7, 0.012, 0.3, 0, 0.951, 0.36, "haunted_velvet_plum"), b(0.012, 0.3, 0.3, 0.862, 0.66, 0.36, "haunted_velvet_plum"), b(0.012, 0.3, 0.3, -0.862, 0.66, 0.36, "haunted_velvet_plum")]
    return p


def chandelier():
    """Hangs from the ceiling at y = 2.6. Long bones for arms, skulls for cups."""
    p = [tube([[0, 2.6, 0], [0, 2.3, 0]], 0.012, IRON), sph(0.1, 0.1, 0.1, 0, 2.24, 0, BONE), cyl(0.2, 0.02, 0, 2.585, 0, IRON)]
    for i in range(8):
        a = i * math.pi / 4
        x, z = math.cos(a), math.sin(a)
        r = 0.66
        p.append(tube([[x * 0.05, 2.27, z * 0.05], [x * 0.3, 2.14, z * 0.3], [x * 0.52, 2.1, z * 0.52], [x * r, 2.15, z * r]], 0.013, BONE, sides=6))
        p += [sph(0.05, 0.045, 0.05, x * 0.3, 2.12, z * 0.3, BONE, sides=8), tube([[x * r, 2.15, z * r], [x * 0.3, 2.42, z * 0.3], [0, 2.52, 0]], 0.005, BONE, sides=5)]
        a2 = a + math.pi / 8
        p.append(tube([[math.cos(a) * r, 2.14, math.sin(a) * r], [math.cos(a2) * r * 0.9, 2.05, math.sin(a2) * r * 0.9], [math.cos(a + math.pi / 4) * r, 2.14, math.sin(a + math.pi / 4) * r]], 0.008, BONE, sides=5))
    return p


def pillar():
    """A stack of the faithful in the chapel's corner."""
    return [cyl(0.62, 0.1, 0, 0, 0, CARVED), cyl(0.3, 1.9, 0, 0.1, 0, "#17110d r1"), cyl(0.6, 0.1, 0, 1.98, 0, CARVED), cyl(0.42, 0.52, 0, 2.08, 0, CARVED), hit(0.5, 2.6, 0.5, 0, 0, 0)]


def kneeler():
    p = [s(1.3, 0.05, 0.34, 0, 0.2, 0.3, "haunted_velvet_plum", r=0.02), b(1.34, 0.05, 0.38, 0, 0.16, 0.3, WOOD), b(1.34, 0.05, 0.2, 0, 0.84, -0.02, WOOD, r=0.01)]
    p += [b(0.05, 0.86, 0.12, x, 0, -0.02, WOOD) for x in (-0.62, 0.62)] + [b(0.05, 0.18, 0.4, x, 0, 0.3, WOOD) for x in (-0.62, 0.62)]
    return p


def lane_front():
    """The front of a house that is still at its address. The wall is at z = 0."""
    p = [b(1.96, 2.6, 0.06, 0, 0, 0.03, "haunted_siding"), s(1.24, 0.17, 0.62, 0.2, 0, 0.37, STONE), s(1.1, 0.17, 0.34, 0.2, 0.17, 0.23, STONE)]
    p += [b(0.13, 2.06, 0.13, x, 0.34, 0.11, "#d8d0bc r0.7") for x in (-0.33, 0.73)]
    p += [b(1.32, 0.13, 0.2, 0.2, 2.36, 0.14, "#d8d0bc r0.7"), b(1.44, 0.05, 0.28, 0.2, 2.48, 0.17, "#d8d0bc r0.7")]
    p += [b(0.94, 2.0, 0.05, 0.2, 0.34, 0.085, "#2c4a38 r0.45")]
    for x in (0.0, 0.4):
        for y, h in ((0.46, 0.55), (1.12, 0.55)):
            p += [b(0.3, h, 0.02, x, y, 0.115, "#2c4a38 r0.45"), b(0.22, h - 0.09, 0.022, x, y + 0.045, 0.122, "#355a44 r0.45", r=0.006)]
    p += [b(0.72, 0.28, 0.015, 0.2, 1.95, 0.115, "#e8b060 r0.4 g0.8"), sph(0.06, 0.06, 0.06, 0.6, 1.16, 0.15, BRASS), b(0.2, 0.05, 0.01, 0.2, 1.72, 0.118, BRASS)]
    p += [b(0.42, 0.06, 0.12, -0.72, 0.9, 0.1, "#d8d0bc r0.7"), b(0.34, 0.9, 0.03, -0.72, 0.96, 0.07, "#9a7038 r0.6 g0.5"), b(0.02, 0.9, 0.05, -0.72, 0.96, 0.08, "#d8d0bc r0.7"), b(0.34, 0.02, 0.05, -0.72, 1.4, 0.08, "#d8d0bc r0.7")]
    p += [b(0.05, 1.02, 0.08, x, 0.9, 0.08, "#d8d0bc r0.7") for x in (-0.91, -0.53)]
    return p


def lane_ground():
    p = [b(4.5, 0.02, 1.96, 0, 0, 0, "haunted_cobbles"), b(1.9, 0.1, 0.16, -1.1, 0, 0.84, CARVED, r=0.01)]
    # The street sign, and earth heaped where the lamp comes up out of the ground.
    p += [cyl(0.05, 2.12, 0.2, 0, 0.86, IRON), b(0.92, 0.2, 0.025, 0.2, 2.14, 0.86, "#1c3a64 r0.35"), b(0.96, 0.24, 0.015, 0.2, 2.12, 0.86, "#e8e0cc r0.4"), hit(0.12, 2.3, 0.12, 0.2, 0, 0.86)]
    p += [sph(0.9, 0.34, 0.6, -1.5, -0.17, 0.72, "haunted_earth"), sph(0.5, 0.2, 0.4, 0.2, -0.1, 0.78, "haunted_earth"), hit(0.3, 2.6, 0.3, -1.5, 0, 0.72)]
    return p


def tiles():
    """A stretch of underground station that was never opened. The wall is at z = 0."""
    p = [b(1.9, 2.3, 0.03, 0, 0, 0.015, "#8a8478 r0.9")]
    for j in range(17):
        for i in range(-7, 8):
            x, y = i * 0.128 + (0.064 if j % 2 else 0), 0.05 + j * 0.128
            gone = math.hypot(x - 0.55, y - 0.55) < 0.3 + 0.1 * math.sin(i * 3 + j) or (j > 15 and i % 3 == 0) or (x < -0.7 and y > 1.9)
            band = 1.2 < y < 1.72
            if gone or band or abs(x) > 0.9:
                continue
            p.append(b(0.122, 0.122, 0.016, x, y, 0.036, "#c4beaa r0.18" if (i * 7 + j * 3) % 11 else "#a39b84 r0.25"))
    p += [b(1.84, 0.5, 0.02, 0, 1.21, 0.034, "#23486a r0.25")]
    for i in range(28):
        for y in (1.225, 1.665):
            p.append(b(0.05, 0.034, 0.024, (i - 13.5) * 0.066, y, 0.036, "#c8963a r0.3" if i % 2 else "#7a2c26 r0.3"))
    p += [b(0.5, 0.42, 0.012, 0.55, 0.33, 0.03, "#050505 r1")]
    for dx, dy, w in ((0.42, 0.2, 0.1), (0.7, 0.12, 0.08), (0.55, 0.03, 0.13), (0.3, 0.02, 0.09), (0.8, 0.02, 0.07)): # What fell off.
        p.append(b(w, 0.018, w * 0.8, dx, 0.0 if dy < 0.05 else 0.018, 0.2 + dy, "#e6e2d2 r0.2", turn=[0, dx * 200, 0]))
    return p


def ledge(): return [s(0.44, 0.85, 0.34, 0, 0, 0.17, RUBBLE), b(0.52, 0.07, 0.4, 0, 0.85, 0.19, CARVED, r=0.012)]
def sconce(): return [b(0.24, 0.05, 0.17, 0, 0, 0.085, CARVED, r=0.01), prism([[-0.08, 0], [0.08, 0], [0.11, 0.11], [-0.11, 0.11]], 0.12, 0, -0.11, 0.06, CARVED)]
def push_frame(): return [b(0.1, HIGH, CH, side * 0.24, 0, 0, "#0e0c0b r1") for side in ()] + [b(0.62, 0.32, CH, 0, 2.28, 0, CARVED), s(0.6, HIGH, 0.09, 0, 0, CH / 2 - 0.045, CARVED), s(0.6, HIGH, 0.09, 0, 0, 0.045 - CH / 2, CARVED)]


def niche_seat():
    p = [s(1.5, 0.42, 0.4, 0, 0, 0.2, RUBBLE), b(1.56, 0.06, 0.46, 0, 0.42, 0.22, CARVED, r=0.012)]
    return prop(p, seats=[{"at": [0, 0.49, 0.24], "size": [1.4, 0.9, 0.5]}], merge=True)


PROPS = {
    **{"haunted_under_" + k.name: prop(k.boxes, script=SCRIPTS + "bones", merge=True) for k in CHUNKS},
    "haunted_under_maze_watcher": prop([], script=SCRIPTS + "watcher"),
    "haunted_under_maze_whispers": prop([], script=SCRIPTS + "whispers"),
    "haunted_under_maze_chalk": prop(ledge(), script=SCRIPTS + "chalk"),
    "haunted_under_maze_push": prop(push_frame(), script=SCRIPTS + "push_wall"),
    "haunted_under_maze_altar": prop(altar(), script=SCRIPTS + "offering", merge=True),
    "haunted_under_maze_chandelier": prop(chandelier(), script=SCRIPTS + "bone_chandelier", merge=True),
    "haunted_under_maze_pillar": prop(pillar(), script=SCRIPTS + "bones", merge=True),
    "haunted_under_maze_kneeler": prop(kneeler(), seats=[{"at": [0, 0.26, 0.34], "yaw": 180, "size": [1.3, 0.8, 0.5]}]),
    "haunted_under_maze_front": prop(lane_front(), script=SCRIPTS + "lane_door", merge=True),
    "haunted_under_maze_lane": prop(lane_ground(), script=SCRIPTS + "lane_lamp", models=[{**model("street_lamp_01", -1.5, -1.42, 0.72), "turn": [4, 25, -5]}]),
    "haunted_under_maze_tiles": prop(tiles(), script=SCRIPTS + "subway", merge=True),
    "haunted_under_maze_sconce": prop(sconce()),
    "haunted_under_maze_seat": niche_seat(),
    "haunted_under_maze_case": prop([hit(0.5, 0.4, 0.2, 0, 0, 0)], models=[model("vintage_suitcase")]),
}

BONES = {k.name: {"skulls": [[rn(v) for v in q] for q in k.skulls], "ends": [[rn(v) for v in q] for q in k.ends]} for k in CHUNKS}
ring = []
rods = []
for j in range(9):
    for i in range(9):
        a = i / 9 * 360 + j * 20
        r = 0.205
        spot = [rn(math.sin(math.radians(a)) * r), rn(0.12 + j * 0.205), rn(math.cos(math.radians(a)) * r), rn(a)]
        if j % 3 == 1:
            ring.append(spot)
        else:
            for up in (0.03, 0.095, 0.16):
                for d in (-11, 11):
                    rods.append([rn(math.sin(math.radians(a + d)) * r), rn(spot[1] + up), rn(math.cos(math.radians(a + d)) * r), rn(a + d)])
BONES["pillar"] = {"skulls": ring, "ends": rods}
BONES["altar"] = {"skulls": [[rn((i - 3) * 0.17), rn(0.12 + j * 0.42), 0.5, 0] for j in range(2) for i in range(7)], "ends": [[rn((i - 8.5) * 0.071), rn(0.36 + j * 0.063), 0.49, 0] for j in range(3) for i in range(18)]}
(R / "data/haunted_under_maze.json").write_text("{\n" + ",\n".join(f'  "{k}": {json.dumps(v)}' for k, v in BONES.items()) + "\n}\n")

CX, CZ = left(0) + CW + T / 2, top(0) + CH + T / 2 # The middle of the chapel.
DOOR = left(4) - T / 2
PLACED = [P("under_" + k.name, "haunted_under_" + k.name, k.x, k.z, chunk=k.name) for k in CHUNKS]
for i, (x, y, z, yaw) in enumerate(WATCHERS):
    PLACED.append(P(f"under_maze_watcher_{i}", "haunted_under_maze_watcher", x, z, yaw, y=y))
NAMES = ["GONE AHEAD", "KNEW A SHORTCUT", "1701", "SEE OVER", "THE SURVEYOR", "BOTH OF THEM", "1688, OR SO", "LEFT, THEN LEFT", "NO ONE YOU KNOW", "ASKED THE WAY", "1790", "STILL LOOKING"]
for i, (x, z, yaw, y) in enumerate(TEXTS):
    for j, up in enumerate((0, 0.35)):
        PLACED.append(P(f"under_maze_name_{i}_{j}", "haunted_under_mark", x, z, yaw, y=y + up - 0.02, text=NAMES[(i * 2 + j) % len(NAMES)], letter=0.09, font="serif", color="3a342c"))
PLACED += [
    P("under_maze_whispers", "haunted_under_maze_whispers", -6, -10),
    P("under_maze_chalk", "haunted_under_maze_chalk", -11.6, SOUTH, 180),
    P("under_maze_push", "haunted_under_maze_push", left(PUSH[1]) + CW + T / 2, top(3) + CH / 2),
    P("under_maze_altar", "haunted_under_maze_altar", CX, NORTH, 0, chunk="altar"),
    P("under_maze_chandelier", "haunted_under_maze_chandelier", CX, CZ),
    P("under_maze_kneeler", "haunted_under_maze_kneeler", CX, CZ + 0.35, 0),
    P("under_maze_altar_moth", "haunted_under_mark", CX, NORTH, 0, y=1.85, picture="moth", wide=1.15, high=1.15, color="b8a888"),
    P("under_maze_front", "haunted_under_maze_front", EAST, top(3) + CH / 2, -90),
    P("under_maze_lane", "haunted_under_maze_lane", left(9) + 2.27, top(3) + CH / 2),
    P("under_maze_sign", "haunted_under_mark", left(9) + 2.47, top(3) + CH / 2 + 0.845, 180, y=2.24, text="MERROW LANE", letter=0.115, font="sign", color="f0e8d4"),
    P("under_maze_tiles", "haunted_under_maze_tiles", left(6) + CW, top(1) + CH / 2, -90),
    P("under_maze_seat", "haunted_under_maze_seat", mid(1, 2)[0], top(1), 0),
    P("under_maze_case", "haunted_under_maze_case", left(3) + 0.45, top(1) + 0.4, 20),
    P("under_maze_lost", "document", left(3) + 1.0, top(1) + 0.42, -12, y=0.006, text="haunted_under/lost"),
    P("under_maze_moth_1", "haunted_under_mark", mid(3, 4)[0], top(3), 0, y=1.5, picture="moth", tilt=90, color="8affc0", veiled=True),
    P("under_maze_moth_2", "haunted_under_mark", mid(2, 5)[0], top(2), 0, y=1.5, picture="moth", tilt=90, color="8affc0", veiled=True),
    P("under_maze_moth_3", "haunted_under_mark", left(7) + CW, mid(2, 7)[1], -90, y=1.5, picture="moth", tilt=-90, color="8affc0", veiled=True),
    P("under_maze_moth_4", "haunted_under_mark", mid(1, 8)[0], top(1) + CH, 180, y=1.5, picture="moth", tilt=-90, color="8affc0", veiled=True),
    P("under_maze_moth_5", "haunted_under_mark", left(9) + CW, mid(1, 9)[1], -90, y=1.5, picture="moth", tilt=-90, color="8affc0", veiled=True),
    P("under_maze_moth_6", "haunted_under_mark", mid(0, 9)[0], NORTH, 0, y=1.5, picture="moth", tilt=90, color="8affc0", veiled=True),
    P("under_maze_moth_word", "haunted_under_mark", mid(3, 4)[0], top(3), 0, y=1.18, text="follow the moths out", letter=0.1, color="8affc0", veiled=True),
    P("under_maze_word_west", "haunted_under_mark", WEST, mid(3, 0)[1], 90, y=1.5, text="north, to the chapel.\nbring them something", letter=0.12, color="8affc0", veiled=True),
    P("under_maze_word_push", "haunted_under_mark", mid(3, 5)[0], SOUTH, 180, y=1.5, text="this wall is tired.\nlean on it", letter=0.12, color="8affc0", veiled=True),
    P("under_maze_word_alcove", "haunted_under_mark", left(2), mid(1, 2)[1], 90, y=1.45, text="we moved the wall\nwhile you sat", letter=0.12, color="8affc0", veiled=True),
]
for i, (dx, dz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
    if (dx, dz) != (1, -1) and (dx, dz) != (-1, 1): # Clear of both ways in.
        PLACED.append(P(f"under_maze_pillar_{i}", "haunted_under_maze_pillar", CX + dx * 1.88, CZ + dz * 1.9, chunk="pillar"))
WARM = "#ffb469"
LIGHTS = []
SCONCES = [(mid(3, 3)[0] + 0.3, top(3), 0), (left(5) - T, 0, 0), (mid(2, 6)[0], top(2) + CH, 180), (mid(2, 2)[0], top(2) + CH, 180), (mid(1, 9)[0], top(1) + CH, 180), (mid(0, 3)[0], NORTH, 0), (left(8) + CW + T, 0, 0), (mid(2, 9)[0], top(2), 0), (WEST, mid(2, 0)[1], 90), (mid(0, 6)[0], NORTH, 0)]
for i, (x, z, yaw) in enumerate(q for q in SCONCES if q[1]):
    a = math.radians(yaw)
    PLACED += [P(f"under_maze_sconce_{i}", "haunted_under_maze_sconce", x, z, yaw, y=1.72),
               P(f"under_maze_candle_{i}", "haunted_house_candle", x + math.sin(a) * 0.09, z + math.cos(a) * 0.09, y=1.77)]
    LIGHTS.append(Lt(f"under_maze_light_{i}", x + math.sin(a) * 0.3, z + math.cos(a) * 0.3, 1.98, e=0.34, r=3.6, c=WARM, panel=False))
LIGHTS += [Lt("under_maze_light_chapel", CX, CZ, 2.0, e=0.5, r=5, c=WARM, panel=False), Lt("under_maze_light_lane", left(9) + 1.1, top(3) + 1.2, 2.1, e=0.45, r=5, c="#ffd08a", panel=False)]
VIEWS = [
    {"name": "haunted_catacombs", "level": 65, "at": [rn(mid(3, 3)[0]), 1.67, rn(mid(3, 3)[1])], "yaw": 90, "pitch": -3, "fov": 80},
    {"name": "haunted_bone_chapel", "level": 65, "at": [rn(CX), 1.67, rn(CZ + 1.9)], "yaw": 0, "pitch": -2, "fov": 78},
    {"name": "haunted_merrow_lane", "level": 65, "at": [rn(left(9) + 0.2), 1.67, rn(mid(3, 9)[1])], "yaw": -90, "pitch": 0, "fov": 75},
]
