"""The walls of the thirteenth floor, and which of them can move.

A slot is a gap in a wall that a panel exactly fills. Every panel has two or three slots,
stands in one of them, and leaves the others open as doorways. `write()` works out which
regions each slot joins, so the game can refuse any move that would cut one off, and saves
what the scripts need in data/yellow/plan.json. tools/floors/yellow.py calls it.
"""
import json
from collections import deque
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
HEIGHT = 2.7
THICK = 0.2
SLOT = 1.4
E, S, N = 19.9, 14.9, -14.9 # The outer walls' centre lines.
LOOP = 6.0 # Length of one turn of the corridor that does not end.

walls = [] # id, from, to, [(kind, id, at, width, height)]
slots = {} # name: (x, z, "x" or "z" along the wall)
panels = {} # name: slots, the first being where it starts
columns = [] # x, z, size
low = [] # Half walls: x0, z0, x1, z1


def wall(id, a, b, *openings):
    walls.append((id, a, b, list(openings)))


def slot(name, at):
    return ("slot", name, at, SLOT, HEIGHT)


def gap(name, at, width=1.1, height=2.15):
    return ("gap", name, at, width, height)


# --- The outside, and the shaft
wall("outer_north", [-E, N], [E, N])
wall("outer_south", [-E, S], [E, S])
wall("outer_west", [-E, N], [-E, S])
wall("outer_east", [E, N], [E, S])
wall("core_south", [-2, 1.3], [2, 1.3], ("gap", "elevator", 2, 1.2, 2.2))
wall("core_west", [-2, -3], [-2, 1.3])
wall("core_east", [2, -3], [2, 1.3])

# --- The corridor that does not end: four turns of 6 m, in two lanes
wall("loop_south", [-12, -11.9], [14.6, -11.9])
MID = -13.4
for k in range(4):
    x = -12 + LOOP * k
    if k == 0:
        wall("loop_mid_0", [x, MID], [x + 1.5, MID])
    wall(f"loop_mid_{k}b", [x + 3, MID], [x + 4.5, MID])
    if k:
        wall(f"loop_mid_{k}", [x, MID], [x + 1.5, MID])
    wall(f"loop_a_{k}", [x + 1.5, MID], [x + 1.5, -11.9])
    wall(f"loop_b_{k}", [x + 3, N], [x + 3, MID])
    wall(f"loop_c_{k}", [x + 4.5, N], [x + 4.5, MID])
    if k:
        wall(f"loop_d_{k}", [x, MID], [x, -11.9])
wall("loop_mid_4", [12, MID], [14.6, MID])
wall("loop_d_4", [12, MID], [12, -11.9])

# --- North west
wall("nw_east", [-12, MID], [-12, -7.5], slot("b1", 3.6))
wall("nw_stub", [-16, N], [-16, -11.4])
wall("nw_south", [-E, -7.5], [-12, -7.5], slot("a1", 2.0), slot("a2", 6.4))
wall("west_east", [-12, -7.5], [-12, -3], slot("b2", 2.3))
wall("west_box_n", [-18, -4.8], [-14.6, -4.8])
wall("west_box_s", [-18, -1.8], [-14.6, -1.8], ("shut", "brick_door", 1.7, 0.9, 2.05))
wall("west_box_w", [-18, -4.8], [-18, -1.8])
wall("west_box_e", [-14.6, -4.8], [-14.6, -1.8])
wall("field_north", [-E, 1], [-7, 1], slot("k1", 2.6), slot("k2", 10.6))

# --- North, two rows of rooms
wall("row_mid", [-12, -7.5], [12, -7.5], gap("u1", 1.9), slot("e1", 5.6), slot("e2", 11.0), slot("f2", 16.4), slot("f3", 19.0), slot("f1", 22.2))
wall("u1_u2", [-8, -11.9], [-8, -7.5], slot("c1", 1.0), slot("c2", 3.3))
wall("u2_u3", [-3, -11.9], [-3, -7.5], slot("d1", 2.2))
wall("u3_u4", [3, -11.9], [3, -7.5], slot("d2", 2.2))
wall("u4_u5", [8, -11.9], [8, -7.5], gap("u4", 1.3))
wall("l1_stub", [-9, -5], [-7, -5])
wall("l1_l2", [-5, -7.5], [-5, -3], slot("g1", 2.2))
wall("l2_l3", [1, -7.5], [1, -3], slot("g2", 2.2))
wall("l3_l4", [6, -7.5], [6, -3], gap("l3", 2.6, 2.0, 2.3))
wall("row_south", [-12, -3], [13, -3], slot("j1", 2.0), slot("h1", 6.2), slot("h2", 8.6), slot("i1", 16.0), slot("i2", 21.4))
wall("u5_east", [12, -11.9], [12, -7.5])
wall("l4_east", [12, -7.5], [12, -3], slot("q1", 2.4))

# --- North east: the quiet room, and the way back from it
wall("quiet_west", [14.6, N], [14.6, -9], gap("quiet_in", 0.75, 0.95, 2.1))
wall("quiet_south", [14.6, -9], [E, -9], ("shut", "quiet_out", 3.9, 0.95, 2.1))
wall("back_north", [12, -9], [14.6, -9])
wall("back_south", [13, -3], [E, -3], slot("q2", 4.4))

# --- East
wall("hall_east", [7, -3], [7, 9], slot("m1", 2.0), slot("m2", 9.4))
wall("e1_e2", [13, -3], [13, 3], gap("e1", 3.0, 1.1, 2.15))
wall("e_mid", [7, 3], [E, 3], slot("n1", 3.4), slot("n2", 10.0))
wall("e3_e4", [13.6, 3], [13.6, 9], gap("e3", 1.6, 1.4, 2.3))

# --- West of the hall
wall("hall_west", [-7, -3], [-7, 14.9], slot("j2", 2.0), ("gap", "field", 8.2, 3.2, 2.3), gap("s0", 15.0))

# --- South: five rooms with their doorways in line
wall("south_north", [-7, 9], [E, 9], slot("l1", 2.4), slot("l2", 7.0), slot("l3", 11.8), slot("o1", 18.6), slot("o2", 23.6))
for i, x in enumerate((-2, 3.2, 8.4, 13.6)):
    wall(f"s{i + 1}_east", [x, 9], [x, S], gap(f"s{i + 1}", 3.0))
wall("s2_stub", [-0.4, S], [-0.4, 13.2])
wall("s4_box_n", [10.2, 13.4], [11.9, 13.4])
wall("s4_box_w", [10.2, 13.4], [10.2, S])
wall("s4_box_e", [11.9, 13.4], [11.9, S])

panels.update({
    "a": ["a2", "a1"], "b": ["b2", "b1"], "c": ["c2", "c1"], "d": ["d2", "d1"], "e": ["e2", "e1"],
    "f": ["f3", "f1", "f2"], "g": ["g2", "g1"], "h": ["h2", "h1"], "i": ["i2", "i1"], "j": ["j1", "j2"],
    "k": ["k1", "k2"], "l": ["l1", "l2", "l3"], "l_too": ["l3", "l1", "l2"], "m": ["m1", "m2"],
    "n": ["n2", "n1"], "o": ["o2", "o1"], "q": ["q1", "q2"],
})

columns += [(x, z, 0.5) for x in (-4.2, 4.2) for z in (3.9, 7.0)] + [(1.5, 5.4, 0.5), (5.0, -0.9, 0.5)]
columns += [(x, z, 0.5) for x in (-17.1, -13.5, -9.9) for z in (4.5, 8.1, 11.7)]
columns += [(10.8, 6.0, 0.5), (16.8, 6.0, 0.5), (-9.6, -0.9, 0.5), (16.2, -6.0, 0.5), (17.4, -6.0, 0.5)]
low += [(-19.8, 9.6, -17.6, 9.6), (-12.0, 6.2, -12.0, 9.2), (-15.4, 12.6, -11.6, 12.6), (8.0, 5.0, 9.6, 5.0), (3.2, 7.9, 3.2, 8.9)]


def pieces():
    """What stands between the openings: x0, z0, x1, z1 along the centre line."""
    for id, a, b, openings in walls:
        along = np.subtract(b, a)
        length = float(np.hypot(*along))
        way = along / length
        cursor = 0.0
        for _, _, at, width, _ in sorted(openings, key=lambda o: o[2]) + [("", "", length, 0, 0)]:
            end = at - width / 2
            if end - cursor > 0.001:
                p, q = np.add(a, way * cursor), np.add(a, way * end)
                yield id, [round(float(v), 3) for v in (*p, *q)]
            cursor = at + width / 2


def find_slots():
    for _, a, b, openings in walls:
        way = "x" if a[1] == b[1] else "z"
        for kind, name, at, *_ in openings:
            if kind == "slot":
                slots[name] = (round(a[0] + at, 3), a[1], "x") if way == "x" else (a[0], round(a[1] + at, 3), "z")


def fill(grid, x0, z0, x1, z1, value, cell, grow=THICK / 2):
    i0, i1 = round((min(x0, x1) - grow + 20) / cell), round((max(x0, x1) + grow + 20) / cell)
    j0, j1 = round((min(z0, z1) - grow + 15) / cell), round((max(z0, z1) + grow + 15) / cell)
    grid[max(j0, 0):j1, max(i0, 0):i1] = value


def slot_rect(name):
    x, z, way = slots[name]
    h = SLOT / 2
    return (x - h, z, x + h, z) if way == "x" else (x, z - h, x, z + h)


def regions():
    """Labels every place that is connected with all the slots shut."""
    cell = 0.1
    grid = np.zeros((300, 400), int)
    for _, piece in pieces():
        fill(grid, *piece, -1, cell)
    for name in slots:
        fill(grid, *slot_rect(name), -1, cell)
    for _, a, b, openings in walls: # Doors that do not count as a way through.
        for kind, _, at, width, _ in openings:
            if kind == "shut":
                fill(grid, a[0] + at - width / 2, a[1], a[0] + at + width / 2, a[1], -1, cell)
    count = 0
    for j, i in np.ndindex(grid.shape):
        if grid[j, i]:
            continue
        count += 1
        grid[j, i] = count
        edge = deque([(j, i)])
        while edge:
            y, x = edge.popleft()
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < 300 and 0 <= nx < 400 and grid[ny, nx] == 0:
                    grid[ny, nx] = count
                    edge.append((ny, nx))
    return grid


def region_at(grid, x, z):
    return int(grid[int((z + 15) / 0.1), int((x + 20) / 0.1)])


def write(fixtures, bays, extra):
    find_slots()
    grid = regions()
    start = region_at(grid, 0, 3)
    joins = {}
    for name, (x, z, way) in slots.items():
        d = (0, 0.4) if way == "x" else (0.4, 0)
        joins[name] = [region_at(grid, x - d[0], z - d[1]), region_at(grid, x + d[0], z + d[1])]
        assert min(joins[name]) > 0, name
    seen = [start]
    for r in seen:
        for a, b in joins.values():
            for p, q in ((a, b), (b, a)):
                if p == r and q not in seen:
                    seen.append(q)
    names = {r: i for i, r in enumerate(seen)}
    def next_to(piece):
        x0, z0, x1, z1 = piece
        found = set()
        for t in np.linspace(0.05, 0.95, 9):
            x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
            d = (0, 0.3) if z0 == z1 else (0.3, 0)
            for s in (1, -1):
                px, pz = x + d[0] * s, z + d[1] * s
                if abs(px) < 19.9 and abs(pz) < 14.9:
                    found.add(names.get(region_at(grid, px, pz), -1))
        return sorted(found - {-1})
    data = {
        "height": HEIGHT, "slot": SLOT, "loop": LOOP,
        "walls": [{"id": id, "line": piece, "beside": next_to(piece)} for id, piece in pieces()],
        "slots": {n: {"at": [slots[n][0], slots[n][1]], "along": slots[n][2], "joins": [names[r] for r in joins[n]]} for n in slots},
        "panels": panels, "columns": columns, "low": low, "regions": len(seen),
        "places": rows(grid, names),
        "fixtures": fixtures, "bays": bays, **extra,
    }
    text = json.dumps(data).replace('], "', '],\n "').replace('}, {', '},\n  {').replace('}, "', '},\n "')
    out = ROOT / "data" / "yellow" / "plan.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(text + "\n")
    return grid, names


def rows(grid, names):
    """The region under each half metre, as letters. '.' is none."""
    return ["".join(chr(65 + names[r]) if (r := int(grid[j * 5 + 2, i * 5 + 2])) in names else "." for i in range(80)) for j in range(60)]


def check():
    """How many arrangements there are, and how many keep every region in reach."""
    import itertools
    data = json.loads((ROOT / "data/yellow/plan.json").read_text())
    good = total = 0
    for places in itertools.product(*data["panels"].values()):
        if len(set(places)) < len(places):
            continue
        total += 1
        up = list(range(data["regions"]))
        def top(r):
            while up[r] != r:
                r = up[r]
            return r
        for n, s in data["slots"].items():
            if n not in places:
                a, b = map(top, s["joins"])
                up[a] = b
        good += len({top(r) for r in range(len(up))}) == 1
    return good, total
