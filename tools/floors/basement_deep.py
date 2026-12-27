#!/usr/bin/env python3
"""Lays out the waterworks (B8) and the footings (B9), and what lies under them.

  tools/floors/basement_deep.py && scripts/generate --floor=basement_deep

Plan. B8 is storey 1: vaulted corridors that hold a canal 0.95 m deep and a towpath,
the great cistern in the north-east, the pump hall in the west, the lodge and boathouse
south of the Long Canal, a lock down to the sump, and a hidden pool behind a low arch.
B9 is storey 0: three rings of older foundations round the elevator, the dig, the pile
room, and a stair down to the chamber. The chamber, the cistern's depths and the lock
are not rooms in the data. They are made of props, below the lowest storey's floor.

The boat and the water read data/basement/deep_waters.json, which this script writes
from the same rectangles. basement_deep_props.py makes the props.
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from basement_kit import *
import basement_deep_props as kit

BED, SUMP, WET = .95, 2.0, -.35          # Canal bed, how far the sump lies lower, the water.
HIGH = 4.45
BRICK, VAULT, STONE, FLAGS, DRY, ROCK = "deep_brick", "deep_vault", "deep_ashlar", "deep_flags", "deep_dry", "deep_rock"
FLAME = "#ffcb94"
GLOW = 1.9                               # Dark brick and stone soak up most of a lamp's light.
rooms, walls, props, lights, wells, flights, rails = [], [], [], [], [], [], []
lamps, waters, solids, circles = [], [], [], []
openings = []                            # Holes in walls: axis the wall runs along (0 is x), where, from, to, storey.
BESIDE = {"deep_lamp_wall": .2, "deep_waters": 0, "deep_bench": .75, "deep_crate": .55}  # Half the width of things a pillar must miss.


# ---- helpers

def hall(id, r, h=HIGH, floor=FLAGS, ceiling=VAULT, storey=1, slope=None):
    """A room. slope is (side, drop): the side whose wall hides the step down."""
    o = room(id, r, floor, ceiling, h)
    if slope:
        side, drop = slope
        axis, start, step = {"w": ("x", r[0], .02), "e": ("x", r[2], -.02), "n": ("z", r[1], .02), "s": ("z", r[3], -.02)}[side]
        o["slope"] = {"axis": axis, "from": rn(start), "to": rn(start + step), "drop": drop}
    rooms.append(on(storey, o)[0])


def water(id, r, side, level="main", h=HIGH, box=None, clear=.9, make=True):
    """A canal: a sunken room and the water in it. box is the space its reflections show."""
    low = level == "low"
    if make:
        hall(id, r, h, "deep_bed", slope=(side, BED + SUMP if low else BED))
    y = WET - (SUMP if low else 0)
    waters.append({"id": id, "rect": r, "level": level, "y": y, "depth": BED + WET, "clear": clear, "box": box or [r[0], r[1], r[2], r[3], h]})


def run(id, a, c, gaps=(), h=HIGH, bottom=0, mat=BRICK, thick=.3, storey=1):
    """A wall with holes that go all the way down and up. Portals fill them."""
    along = 0 if a[1] == c[1] else 1
    spots, cuts = [a[along]], sorted(gaps)
    openings.extend((along, a[1 - along], *g, storey) for g in gaps)
    for g in cuts: spots += [g[0], g[1]]
    spots.append(c[along])
    for i in range(0, len(spots), 2):
        if spots[i + 1] - spots[i] < .02: continue
        p, q = list(a), list(a)
        p[along], q[along] = spots[i], spots[i + 1]
        # The generator runs walls past their ends. At a hole that would narrow it.
        if i > 0: p[along] += thick / 2
        if i < len(spots) - 2: q[along] -= thick / 2
        o = wall(f"{id}_{i // 2}", [rn(v) for v in p], [rn(v) for v in q], mat, thickness=thick, height=rn(h))
        if bottom: o["bottom"] = bottom
        walls.append(on(storey, o)[0])


def put(id, kind, x, z, yaw=0, y=0.0, storey=1, scale=None, **st):
    """A prop at a height above its storey, whatever the ground does there."""
    props.append(on(storey, {**P(id, kind, x, z, yaw, None, None, scale, None, **st), "y": y})[0])


def portal(id, at, width, yaw, h=HIGH, wet=False, spring=1.35, rise=1.0, storey=1, thick=.3, mat=BRICK, y=0):
    put(id, kit.portal(width, h, spring, rise, wet, thick, mat), at[0], at[1], yaw, y, storey)


vaults = []


def barrel(id, axis, r, spring, rise, step=4.0, ribs=True, mat=VAULT, y=0, storey=1, foot=-1.0):
    """A vault over a hall. raise_vaults() makes it once the walls' openings are known."""
    vaults.append((id, axis, r, spring, rise, step, ribs, mat, y, storey, foot))


def raise_vaults():
    """Every length of vault has an arch on two pillars. They stand clear of openings, of what is
    fixed to the walls and of what stands beside them, as near to the middle of the length as they can."""
    for id, axis, r, spring, rise, step, ribs, mat, y, storey, foot in vaults:
        long_, across = (0, 1) if axis == "x" else (1, 0)
        long, wide = r[long_ + 2] - r[long_], r[across + 2] - r[across]
        n = max(1, round(long / step)); part = long / n
        taken = []
        for side in (r[across], r[across + 2]):
            taken += [(lo - .58, hi + .58) for ax, at, lo, hi, st in openings if ax == long_ and abs(at - side) < .01 and st == storey]
            for p in props:
                reach = BESIDE.get(p["kind"], .5)
                if p.get("storey", 0) == storey and p["y"] < spring and reach and abs(p["at"][across] - side) < .85 and r[across] - .01 < p["at"][across] < r[across + 2] + .01:
                    taken.append((p["at"][long_] - reach - .3, p["at"][long_] + reach + .3))
        before = -99
        for i in range(n):
            mid = r[long_] + (i + .5) * part
            free = [v for k in range(int(part / .05)) for v in [round(mid + (k + 1) // 2 * .05 * (-1) ** k, 2)]
                if abs(v - mid) < part / 2 - .36 and v - before > 1.6 and not any(lo < v < hi for lo, hi in taken)] if ribs else []
            if free: before = free[0]
            kind = kit.barrel(wide, spring, rise, part, bool(free), mat, foot, rn(free[0] - mid) if free else 0)
            put(f"{id}_{i + 1}", kind, mid if axis == "x" else (r[0] + r[2]) / 2, (r[1] + r[3]) / 2 if axis == "x" else mid, 90 if axis == "x" else 0, y, storey)


def lamp(id, x, z, yaw=None, y=1.95, e=.8, r=9, storey=1, kind=None, c=FLAME):
    """An oil lamp on the wall, or hanging if it has no yaw, with its baked light."""
    if yaw is None:
        put(f"lamp_{id}", kind or "deep_lamp_hanging", x, z, 0, y, storey)
        lx, lz, up = x, z, -.3  # Below the brass, or the lamp's own flame would shut the baked light in.
    else:
        put(f"lamp_{id}", kind or "deep_lamp_wall", x, z, yaw, y, storey)
        a = math.radians(yaw); lx, lz = x + math.sin(a) * .42, z + math.cos(a) * .42; up = .12
    lights.append(on(storey, Lt(f"light_{id}", lx, lz, y + up, (.1, .1), e * GLOW, r, c, panel=False))[0])
    lamps.append([rn(lx), rn(y + .1 + (0 if storey else -4)), rn(lz), rn(e)])


# ---- B8, the waterworks

LONG, WEST, NORTHC, MID, EAST = [-47, 8.4, 51.6, 15.6], [-47, -18.8, -41.8, 8.4], [-47, -24, 20.5, -18.8], [-20, -18.8, -14.8, 8.4], [38.4, 4.4, 43.6, 8.4]
CISTERN, POOL = [20.5, -26, 52.5, 4.4], [22.5, -24, 50.5, 2.4]
SUMPR = [22, 23.6, 48, 34]
boxed = lambda r, h=4.2: [*r, h]

for n, r in {"long_n1": [-43.4, 8.4, -20, 10], "long_n2": [-16.4, 8.4, 40, 10], "long_n3": [43.6, 8.4, 51.6, 10], "long_end": [50, 10, 51.6, 14],
             "long_s0": [-47, 14, -32, 15.6], "long_s1": [-29, 14, 9, 15.6], "long_s2": [12.4, 14, 22, 15.6], "long_s3": [25.2, 14, 35, 15.6], "long_s4": [38, 14, 51.6, 15.6],
             "west_path": [-43.4, -18.8, -41.8, 8.4], "north_path1": [-43.4, -20.4, -20, -18.8], "north_path2": [-16.4, -20.4, 20.5, -18.8],
             "mid_path": [-16.4, -18.8, -14.8, 8.4], "east_path": [38.4, 4.4, 40, 8.4]}.items(): hall(n, r)
water("long_1", [-47, 10, -29, 14], "w", box=boxed(LONG)); water("long_2", [-29, 10, 9, 14], "s", box=boxed(LONG))
water("long_3", [9, 10, 38, 14], "n", box=boxed(LONG)); water("long_4", [38, 10, 50, 14], "s", box=boxed(LONG))
water("west_cut", [-47, -20.4, -43.4, 10], "w", box=boxed(WEST)); water("north_1", [-47, -24, -20, -20.4], "n", box=boxed(NORTHC)); water("north_2", [-20, -24, 20.5, -20.4], "n", box=boxed(NORTHC)); water("north_mouth", [20.5, -24, 22.5, -20.4], "n", h=5.1, box=[*CISTERN, 5.0])
water("mid_cut", [-20, -20.4, -16.4, 10], "w", box=boxed(MID)); water("east_cut", [40, 4.4, 43.6, 10], "e", box=boxed(EAST)); water("east_mouth", [40, 2.4, 43.6, 4.4], "e", h=5.1, box=[*CISTERN, 5.0])
barrel("v_long", "x", LONG, 2.4, 1.95); barrel("v_west", "z", WEST, 2.4, 1.8); barrel("v_north", "x", NORTHC, 2.4, 1.8); barrel("v_mid", "z", MID, 2.4, 1.8); barrel("v_east", "z", EAST, 2.4, 1.8)

run("long_n", [-47, 8.4], [51.6, 8.4], [(-47, -41.8), (-33, -29.5), (-20, -14.8), (-7.4, -3.2), (-2.1, 2.1), (3.2, 7.4), (38.4, 43.6)], bottom=-1)
for i, (x, w, wet) in enumerate([(-44.4, 5.2, 1), (-31.25, 3.5, 0), (-17.4, 5.2, 1), (-5.3, 4.2, 0), (0, 4.2, 0), (5.3, 4.2, 0), (41, 5.2, 1)]): portal(f"p_long_n{i}", (x, 8.4), w, 0, wet=wet)
run("long_s", [-47, 15.6], [51.6, 15.6], [(-32, -29), (-8.1, -3.9), (-3.4, .8), (5, 6.6), (9, 12.4), (14, 15.6), (22, 29), (35, 38), (45.2, 47.8)], bottom=-1)
for i, (x, w, wet) in enumerate([(-6, 4.2, 0), (-1.3, 4.2, 0), (5.8, 1.6, 0), (10.7, 3.4, 1), (14.8, 1.6, 0), (25.5, 7, 1), (36.5, 3, 1), (46.5, 2.6, 0)]): portal(f"p_long_s{i}", (x, 15.6), w, 0, wet=wet, rise=min(1.0, w / 2))
run("long_w", [-47, -24], [-47, 15.6], bottom=-1); run("long_e", [51.6, 8.4], [51.6, 15.6], bottom=-1)
run("west_e", [-41.8, -18.8], [-41.8, 8.4], [(-3, 0)], bottom=-1); portal("p_west", (-41.8, -1.5), 3, 90)
run("north_n", [-47, -24], [20.5, -24], bottom=-1)
run("north_s", [-47, -18.8], [20.5, -18.8], [(-47, -41.8), (-28, -25), (-20, -14.8), (9, 12)], bottom=-1)
for i, (x, w, wet) in enumerate([(-44.4, 5.2, 1), (-26.5, 3, 0), (-17.4, 5.2, 1), (10.5, 3, 0)]): portal(f"p_north{i}", (x, -18.8), w, 0, wet=wet)
run("mid_w", [-20, -18.8], [-20, 8.4], bottom=-1); run("mid_e", [-14.8, -18.8], [-14.8, 8.4], [(-12, -9.2)], bottom=-1); portal("p_mid", (-14.8, -10.6), 2.8, 90)
run("east_w", [38.4, 4.4], [38.4, 8.4], bottom=-1); run("east_e", [43.6, 4.4], [43.6, 8.4], bottom=-1)

# The quay, where the elevator and the near stair arrive.
hall("quay", [-8, 1.3, 8, 8.4])
walls += basement_core(-8, BRICK, HIGH, 1)
run("quay_w", [-8, 1.3], [-8, 8.4]); run("quay_e", [8, 1.3], [8, 8.4])
for i in range(3): put(f"v_quay_{i}", kit.barrel(16 / 3, 2.4, 1.8, 7.1, False, VAULT, 0), -16 / 3 + i * 16 / 3, 4.85, 0)
for i, x in enumerate((-8 / 3, 8 / 3)): put(f"quay_beam_{i}", "deep_quay_beam", x, 4.85)

# Pump hall
hall("pump_hall", [-39.5, -15, -22, 5.2], 8.1)
barrel("v_pump", "z", [-39.5, -15, -22, 5.2], 4.6, 3.3, 5.05, foot=0)
run("pump_w", [-39.5, -15], [-39.5, 5.2], [(-3, 0)], 8); run("pump_e", [-22, -15], [-22, 5.2], h=8)
run("pump_n", [-39.5, -15], [-22, -15], [(-28, -25)], 8); run("pump_s", [-39.5, 5.2], [-22, 5.2], [(-33, -29.5)], 8)
portal("p_pump_w", (-39.5, -1.5), 3, 90, 8); portal("p_pump_n", (-26.5, -15), 3, 0, 8); portal("p_pump_s", (-31.25, 5.2), 3.5, 0, 8)
for n, r, ax in [("link_w", [-41.8, -3, -39.5, 0], "x"), ("link_n", [-28, -18.8, -25, -15], "z"), ("link_s", [-33, 5.2, -29.5, 8.4], "z")]:
    hall(n, r, 2.7); barrel("v_" + n, ax, r, 1.5, 1.1, 5, False)
    if ax == "x": run(n + "a", [r[0], r[1]], [r[2], r[1]], h=2.7); run(n + "b", [r[0], r[3]], [r[2], r[3]], h=2.7)
    else: run(n + "a", [r[0], r[1]], [r[0], r[3]], h=2.7); run(n + "b", [r[2], r[1]], [r[2], r[3]], h=2.7)

# The brick passage north of the elevator, and three rooms on it.
hall("passage", [-14.8, -12, 20.5, -9.2], 2.7); barrel("v_passage", "x", [-14.8, -12, 20.5, -9.2], 1.5, 1.1, 4.4, foot=0)
run("passage_s", [-14.8, -9.2], [20.5, -9.2], h=2.7)
run("passage_n", [-14.8, -12], [20.5, -12], [(-12.6, -11), (-8.4, -6.2), (8.6, 11.2)], h=3.6)
portal("p_lamps", (-11.8, -12), 1.6, 0, 3.6, rise=.8); portal("p_well", (-7.3, -12), 2.2, 0, 3.6, rise=.9); portal("p_fallen", (9.9, -12), 2.6, 0, 3.6)
hall("lamp_store", [-14.8, -18.8, -9, -12], 3.0, "deep_wood", "deep_wood"); hall("stairwell", [-9, -18.8, 3, -12], 3.6); hall("fallen", [3, -18.8, 20.5, -12], 3.6)
run("store_e", [-9, -18.8], [-9, -12], h=3.6); run("fallen_w", [3, -18.8], [3, -12], h=3.6)

# The great cistern
for n, r in {"rim_w": [20.5, -20.4, 22.5, 2.4], "rim_n": [20.5, -26, 52.5, -24], "rim_e": [50.5, -24, 52.5, 2.4], "rim_s1": [20.5, 2.4, 40, 4.4], "rim_s2": [43.6, 2.4, 52.5, 4.4]}.items(): hall(n, r, 5.1)
waters.append({"id": "cistern", "rect": POOL, "level": "main", "y": WET, "depth": 7.6, "clear": .33, "box": [*CISTERN, 5.0], "columns": [22.5 + 14 / 3, -19.6, 14 / 3, 4.4, .42]})
run("cis_w", [20.5, -26], [20.5, 4.4], [(-24, -18.8), (-12, -9.2)], 5, -1); portal("p_cis_w", (20.5, -21.4), 5.2, 90, 5, True); portal("p_cis_passage", (20.5, -10.6), 2.8, 90, 5)
run("cis_n", [20.5, -26], [52.5, -26], [(32.6, 36.6), (37, 41), (41.4, 45.4)], 5)
for i, x in enumerate((34.6, 39, 43.4)): portal(f"p_far{i}", (x, -26), 4, 0, 5)
run("cis_e", [52.5, -26], [52.5, 4.4], h=5); run("cis_s", [20.5, 4.4], [52.5, 4.4], [(38.4, 43.6)], 5, -1); portal("p_cis_s", (41, 4.4), 5.2, 0, 5, True)
hall("far_landing", [32, -30, 46, -26], 3.7); barrel("v_far", "x", [32, -30, 46, -26], 2.4, 1.2, 4.67, foot=0)
run("far_w", [32, -30], [32, -26], h=3.7); run("far_e", [46, -30], [46, -26], h=3.7)
walls += on(1, wall("far_n", [32, NORTH], [46, NORTH], BRICK, far_gaps(-8, 32), height=3.7, thickness=.2))
put("cistern_shell", "deep_cistern_shell", 36.5, -10.8)
put("cistern_shell_port", "deep_cistern_port_wall", 22.3, -10.8)
cols, rows_ = [22.5 + 14 / 3 * i for i in range(7)], [-24 + 4.4 * j for j in range(7)]
for i in range(1, 6):
    for j in range(1, 6):
        put(f"column_{i}_{j}", "deep_column", cols[i], rows_[j]); circles.append([rn(cols[i]), rn(rows_[j]), .46])
# The last arch of each row reaches over the rim to the wall, whose face is .15 m inside the cistern's edge.
for i in range(1, 6):
    for j in range(1, 5): put(f"arch_z_{i}_{j}", "deep_arch_z", cols[i], rows_[j] + 2.2, 90)
    put(f"arch_z_{i}_0", "deep_arch_wall_z", cols[i], (rows_[1] - 25.85) / 2, 90); put(f"arch_z_{i}_5", "deep_arch_wall_z", cols[i], (rows_[5] + 4.25) / 2, -90)
for j in range(1, 6):
    for i in range(1, 5): put(f"arch_x_{i}_{j}", "deep_arch_x", cols[i] + 7 / 3, rows_[j])
    put(f"arch_x_0_{j}", "deep_arch_wall_x", (cols[1] + 20.65) / 2, rows_[j], 180); put(f"arch_x_5_{j}", "deep_arch_wall_x", (cols[5] + 52.35) / 2, rows_[j])
put("island", "deep_island", 36.5, -10.8); solids.append([34.9, -12.4, 38.1, -9.2])

# Porch, lodge and boathouse
hall("porch", [-12, 15.6, 1, 18.4], 3.6); barrel("v_porch", "x", [-12, 15.6, 1, 18.4], 2.4, 1.0, 4.33, foot=0)
hall("lodge", [-12, 18.4, 1, 27], 3.0, "deep_wood", "deep_wood")
run("porch_w", [-12, 15.6], [-12, 27], h=3.6); run("porch_e", [1, 15.6], [1, 27], h=3.6); run("lodge_s", [-12, 27], [1, 27], h=3.6)
walls += on(1, wall("lodge_front", [-12, 18.4], [1, 18.4], BRICK, [{"id": "pane_a", "kind": "window", "at": 3, "width": 1.6, "height": 1.2, "sill": .95}, {**door("lodge_door", 6), "material": "#2f4a3c r0.6"}, {"id": "pane_b", "kind": "window", "at": 9.6, "width": 2.2, "height": 1.2, "sill": .95}], height=3.6, thickness=.3))
hall("boathouse_w", [3, 15.6, 9, 28], 4.6, FLAGS, "deep_wood"); hall("boathouse_e", [12.4, 15.6, 20, 28], 4.6, FLAGS, "deep_wood"); hall("boathouse_s", [9, 23, 12.4, 28], 4.6, FLAGS, "deep_wood")
water("inlet", [9, 14, 12.4, 23], "w", h=4.6, box=[3, 14, 20, 28, 4.5])
run("boat_w", [3, 15.6], [3, 28], h=4.6); run("boat_e", [20, 15.6], [20, 28], h=4.6); run("boat_s", [3, 28], [20, 28], h=4.6)
for i in range(4): put(f"truss_{i}", "deep_truss", 11.5, 17.2 + i * 3.1)

# The lock, the overflow and the sump
water("lock_top", [22, 14, 25.2, 16.2], "w", box=boxed([22, 14, 29, 23.6]))
waters.append({"id": "lock", "rect": [22, 16.2, 25.2, 22.6], "level": "lock", "y": WET, "depth": 2.6, "clear": .9, "box": [22, 15.6, 29, 23.6, 4.2]})
waters.append({"id": "lock_foot", "rect": [22, 22.6, 25.2, 23.6], "level": "low", "y": WET - SUMP, "depth": .6, "clear": .9, "box": [22, 15.6, 29, 23.6, 4.2]})
hall("lock_side", [25.2, 15.6, 29, 23.6]); barrel("v_lock", "z", [22, 15.6, 29, 23.6], 2.4, 1.9, foot=-3)
run("lock_w", [22, 15.6], [22, 34], bottom=-3); run("lock_e", [29, 15.6], [29, 23.6], bottom=-3)
put("lock", "deep_lock", 23.6, 19.4)
hall("incline", [45, 15.6, 48, 23.6]); rooms[-1]["slope"] = {"axis": "z", "from": 16.4, "to": 22.6, "drop": SUMP}
barrel("v_incline", "z", [45, 15.6, 48, 23.6], 1.9, 1.4, foot=-2)
run("incline_w", [45, 15.6], [45, 23.6], bottom=-3); run("incline_e", [48, 15.6], [48, 34], bottom=-3)
run("sump_n", [22, 23.6], [48, 23.6], [(22, 29), (34, 39), (45.2, 47.8)], bottom=-3); run("sump_s", [22, 34], [48, 34], bottom=-3)
portal("p_sump_lock", (25.5, 23.6), 7, 0, wet=3); portal("p_sump_cove", (36.5, 23.6), 5, 0, wet=3, spring=.6, rise=1.6); portal("p_sump_incline", (46.5, 23.6), 2.6, 0, wet=3, spring=.3)
water("sump_pool", [22, 23.6, 45, 32], "w", "low", box=[*SUMPR, 4.2]); water("cove", [34, 17.2, 39, 23.6], "w", "low", 3.6, box=[34, 17.2, 39, 23.6, 3.4])
hall("sump_s_path", [22, 32, 48, 34], slope=("s", SUMP)); hall("sump_e_path", [45, 23.6, 48, 32], slope=("e", SUMP))
barrel("v_sump", "x", SUMPR, .8, 3.5, 4.33, foot=-3); barrel("v_cove", "z", [34, 17.2, 39, 23.6], 1.6, 1.8, 3.2, foot=-3)
run("cove_w", [34, 17.2], [34, 23.6], bottom=-3); run("cove_e", [39, 17.2], [39, 23.6], bottom=-3); run("cove_n", [34, 17.2], [39, 17.2], [(35, 38)], bottom=-3)
put("weir", "deep_weir", 36.5, 14)
waters.append({"id": "spill", "rect": [35, 14, 38, 17.2], "level": "main", "y": WET, "depth": .25, "clear": 1.4, "box": [35, 14, 38, 17.2, 2.2]})

# The low arch and the lost pool behind it
water("low_arch", [-32, 14, -29, 19], "w", h=2.6, box=[-32, 14, -29, 19, 2.3]); barrel("v_arch", "z", [-32, 15.6, -29, 19], 1.3, 1.1, 3.4, False)
run("arch_w", [-32, 15.6], [-32, 19], h=2.6, bottom=-1); run("arch_e", [-29, 15.6], [-29, 19], h=2.6, bottom=-1)
put("low_arch", "deep_low_arch", -30.5, 17.0); portal("p_arch", (-30.5, 15.6), 3, 0, wet=True)
LOST = [-40, 19, -24, 33]
water("lost_pool", [-40, 19, -24, 29], "w", h=4.2, box=[*LOST, 4.0], clear=.7); hall("lost_ledge", [-40, 29, -24, 33], 4.2, ROCK, ROCK); rooms[-2]["ceiling"] = ROCK
barrel("v_lost", "x", LOST, 1.7, 2.3, 4, False, mat=ROCK)
run("lost_w", [-40, 19], [-40, 33], h=4.2, bottom=-1, mat=ROCK); run("lost_e", [-24, 19], [-24, 33], h=4.2, bottom=-1, mat=ROCK)
run("lost_n", [-40, 19], [-24, 19], [(-32, -29)], 4.2, -1, ROCK); run("lost_s", [-40, 33], [-24, 33], h=4.2, mat=ROCK); portal("p_lost", (-30.5, 19), 3, 0, 4.2, True, 1.3, 1.0)

# Bridges and slips. A slip is a ramp out of the water.
for n, x, z, yaw, span in [("mid_s", -18.2, 9.2, 0, 3.6), ("mid_n", -18.2, -19.6, 0, 3.6), ("long", -6, 12, 90, 4), ("lock", 23.6, 14.8, 0, 3.2), ("cistern", 21.5, -22.2, 90, 3.6)]:
    put("bridge_" + n, kit.bridge(span), x, z, yaw)
def slip(id, x, z, yaw, y=0, kind="deep_slip", long=2.6, wide=1.2):
    put("slip_" + id, kind, x, z, yaw, y)
    dx, dz = (long / 2, wide / 2) if yaw in (0, 180) else (wide / 2, long / 2)
    solids.append([rn(x - dx), rn(z - dz), rn(x + dx), rn(z + dz)])
slip("long", -38, 13.4, 0); slip("north", 6, -21.0, 0); slip("quay", 11.5, 10.6, 180); slip("sump", 40, 31.4, 0, -SUMP); slip("lost", -28, 28.4, 0)
slip("cistern", 47, -23.35, 0, 0, "deep_slip_deep", 4.2, 1.3); slip("inlet", 9.6, 21.7, 90)

props += basement_stairs(-8, 1)

# Lamps
for i, x in enumerate([-38, -26.3, -11.5, 12, 21, 31.5, 46.5]): lamp(f"long_n{i}", x, 8.56, 0)
for i, x in enumerate([-44.5, -20.3, 2.9, 19.1, 32, 40.7]): lamp(f"long_s{i}", x, 15.44, 180)
for i, z in enumerate([-13.95, 4.6]): lamp(f"west{i}", -41.96, z, -90)
for i, x in enumerate([-35, -10, 2, 15.5]): lamp(f"north{i}", x, -18.96, 180)
for i, z in enumerate([-15, -4, 4.5]): lamp(f"mid{i}", -14.96, z, -90)
lamp("east", 38.56, 7.45, 90)
lamp("quay_a", -5.4, 4.6, None, 2.9, .7); lamp("quay_b", 5.4, 4.6, None, 2.9, .7); lamp("quay_c", 0, 6.2, None, 2.9, .5)
for i, (x, z, y, e) in enumerate([(-36, -10, 4.4, 1.1), (-26, -10, 4.4, 1.1), (-36, 0, 4.4, 1.0), (-26, 0, 4.4, 1.0)]): lamp(f"pump{i}", x, z, None, y, e, 13, kind="deep_lamp_long")
lamp("pump_low", -22.16, -4, -90, 2.1, .6); lamp("link_s", -31.25, 6.8, None, 2.0, .3, 5); lamp("link_n", -26.5, -17, None, 2.0, .3, 5)
for i, x in enumerate([-12, 0, 14.5]): lamp(f"passage{i}", x, -9.36, 180, 1.75, .42, 7)
lamp("passage_end", 18.3, -11.84, 0, 1.75, .3, 6)  # The end at the cistern lies beyond the others.
lamp("store", -12, -15.4, None, 2.1, .55, 7); lamp("stairwell", -8.84, -14, 90, 2.0, .6); lamp("fallen", 3.16, -15.4, 90, 2.0, .5, 8); lamp("fallen_b", 14, -15.6, None, 2.2, .45, 9)
for i, z in enumerate([-15.5, -4.5]): lamp(f"cis_w{i}", 20.66, z, 90, 2.1, .7, 11)
for i, x in enumerate([26.5, 49]): lamp(f"cis_n{i}", x, -25.84, 0, 2.1, .7, 11)
for i, z in enumerate([-17.5, -4]): lamp(f"cis_e{i}", 52.34, z, -90, 2.1, .7, 11)
for i, x in enumerate([28, 47.5]): lamp(f"cis_s{i}", x, 4.24, 180, 2.1, .7, 11)
for i, (c, r) in enumerate([(1, 4), (4, 1), (2, 2), (5, 4)]): lamp(f"col{i}", cols[c], rows_[r] + .42, 0, 1.6, .75, 11)
lamp("far_a", 36.4, -27.9, None, 2.4, .6); lamp("far_b", 43, -27.9, None, 2.4, .6)
lamp("porch", -7.2, 18.24, 180, 1.95, .55, 7); lamp("porch_b", .1, 18.24, 180, 1.95, .5, 7); lamp("lodge_a", -9.2, 22.6, None, 2.05, .6, 8); lamp("lodge_b", -2.6, 23, None, 2.05, .6, 8)
lamp("boat_a", 5.6, 21.5, None, 2.9, .7); lamp("boat_b", 16, 21.5, None, 2.9, .7)
lamp("patching", 17.4, 27.84, 180, 1.95, .7, 7); lamp("lock_a", 28.84, 19.6, -90, 1.95, .7); lamp("incline", 47.84, 19.5, -90, .9, .5, 7)
lamp("sump_a", 30, 33.84, 180, -.1, .7, 11); lamp("sump_b", 47.84, 28, -90, -.1, .7, 10); lamp("cove", 34.16, 20.5, 90, .2, .9, 8); lamp("sump_c", 27, 23.76, 0, .1, .8, 9); lamp("sump_d", 22.16, 28, 90, -.2, .7, 9)
lamp("lost_a", -39, 32.8, 180, 1.8, .55, 9, c="#ffb877"); lamp("lost_c", -24.16, 23, -90, 1.6, .6, 9); lamp("lost_b", -27, 32.8, 180, 1.8, .7, 9, c="#ffb877")

# ---- B9, the footings

S0 = dict(storey=0)
SOIL = "deep_ground"  # Earth, stones, mud and rock, as tools/assets/deep_ground.py maps them.
hall("oldest_s", [-11, 1.3, 11, 5.2], 3.6, "deep_flags", "deep_wood", 0)
hall("oldest_w", [-11, -8.6, -8, 1.3], 3.6, "deep_flags", "deep_wood", 0); hall("oldest_e", [8, -8.6, 11, 1.3], 3.6, "deep_flags", "deep_wood", 0); hall("oldest_n", [-8, -8.6, 8, -5.5], 3.6, "deep_flags", "deep_wood", 0)
for n, r in {"second_s": [-15, 5.2, 15, 9], "second_n": [-15, -12.2, 15, -8.6], "second_w": [-15, -8.6, -11, 5.2], "second_e": [11, -8.6, 15, 5.2]}.items(): hall(n, r, 3.2, SOIL, VAULT, 0)
for n, r in {"third_s": [-20, 9, 20, 15], "third_n": [-20, -15, 20, -12.2], "third_w": [-20, -12.2, -15, 9], "third_e": [15, -12.2, 20, 9]}.items(): hall(n, r, 2.7, SOIL, STONE, 0)
walls += basement_core(-9, DRY, 3.6)
run("ring1_s", [-11, 5.2], [11, 5.2], [(5.2, 6.8)], 3.6, mat=DRY, thick=.9, **S0); run("ring1_n", [-11, -8.6], [11, -8.6], h=3.6, mat=DRY, thick=.9, **S0)
run("ring1_w", [-11, -8.6], [-11, 5.2], [(-6.8, -5.2)], 3.6, mat=DRY, thick=.9, **S0); run("ring1_e", [11, -8.6], [11, 5.2], h=3.6, mat=DRY, thick=.9, **S0)
run("ring2_s", [-15, 9], [15, 9], [(-7.8, -6.2)], 3.2, mat=BRICK, thick=.7, **S0); run("ring2_n", [-15, -12.2], [15, -12.2], h=3.2, mat=BRICK, thick=.7, **S0)
run("ring2_w", [-15, -12.2], [-15, 9], h=3.2, mat=BRICK, thick=.7, **S0); run("ring2_e", [15, -12.2], [15, 9], [(-7.8, -6.2)], 3.2, mat=BRICK, thick=.7, **S0)
run("ring3_s", [-20, 15], [20, 15], [(17.2, 18.8)], 2.8, mat=STONE, thick=.8, **S0); run("ring3_n", [-20, -15], [20, -15], [(-3.8, -2.2)], 2.8, mat=STONE, thick=.8, **S0)
run("ring3_w", [-20, -15], [-20, 15], [(-3.6, -2), (11.2, 12.8)], 2.8, mat=STONE, thick=.8, **S0); run("ring3_e", [20, -15], [20, 15], [(-2.8, -1.2)], 2.8, mat=STONE, thick=.8, **S0)
for i, (at, w, yaw, h, t, m) in enumerate([((6, 5.2), 1.6, 0, 3.6, .9, DRY), ((-11, -6), 1.6, 90, 3.6, .9, DRY), ((-7, 9), 1.6, 0, 3.2, .7, BRICK), ((15, -7), 1.6, 90, 3.2, .7, BRICK), ((18, 15), 1.6, 0, 2.8, .8, STONE), ((-3, -15), 1.6, 0, 2.8, .8, STONE), ((-20, -2.8), 1.6, 90, 2.8, .8, STONE), ((-20, 12), 1.6, 90, 2.8, .8, STONE), ((20, -2), 1.6, 90, 2.8, .8, STONE)]):
    portal(f"q_ring{i}", at, w, yaw, h, False, 1.45, .7, 0, t, m)
hall("stair_foot", [-9, -18.8, 3, -15], 3.7, SOIL, STONE, 0)
run("foot_w", [-9, -18.8], [-9, -15], h=3.7, mat=STONE, **S0); run("foot_e", [3, -18.8], [3, -15], h=3.7, mat=STONE, **S0); run("foot_n", [-9, -18.8], [3, -18.8], h=3.7, mat=STONE, thick=.304, **S0)
# Glass into the cistern
hall("glass_room", [20, -7, 22.05, 3], 2.8, "deep_flags", VAULT, 0)
run("glass_n", [20, -7], [22.05, -7], h=2.8, **S0); run("glass_s", [20, 3], [22.05, 3], h=2.8, **S0)
put("glass", "deep_porthole", 22.05, -2, -90, 0, 0)
# West: the dig, the long low passage, the piles
hall("squeeze", [-26, -3.8, -20, -1.8], 2.4, SOIL, ROCK, 0); run("squeeze_n", [-26, -3.8], [-20, -3.8], h=2.4, mat=ROCK, **S0); run("squeeze_s", [-26, -1.8], [-20, -1.8], h=2.4, mat=ROCK, **S0)
hall("dig", [-41, -9, -26, 6], 3.7, SOIL, STONE, 0)
run("dig_e", [-26, -9], [-26, 6], [(-3.8, -1.8)], 3.7, mat=ROCK, **S0); run("dig_n", [-41, -9], [-26, -9], h=3.7, mat=ROCK, **S0); run("dig_w", [-41, -9], [-41, 6], h=3.7, mat=ROCK, **S0)
run("dig_s", [-41, 6], [-26, 6], [(-37.5, -35.9)], 3.7, mat=ROCK, **S0)
put("q_dig_e", kit.shore(2.0, 2.4, 3.7), -26, -2.8, 90, 0, 0); put("q_dig_s", kit.shore(1.6, 2.2, 3.7), -36.7, 6, 0, 0, 0)
hall("long_low", [-38, 6, -35.4, 27], 2.3, SOIL, ROCK, 0)
run("low_w", [-38, 6], [-38, 27], h=2.4, mat=ROCK, **S0); run("low_e", [-35.4, 6], [-35.4, 27], [(12.2, 13.8), (18.2, 19.8)], 2.8, mat=ROCK, **S0)
put("q_low_a", kit.shore(1.6, 2.1, 2.8), -35.4, 13, 90, 0, 0); put("q_low_b", kit.shore(1.6, 2.1, 2.8), -35.4, 19, 90, 0, 0)
for i, z in enumerate((8.4, 11.5, 14.6, 17.5, 20.6, 24.4)): put(f"shore_{i}", "deep_shoring", -36.7, z, 0, 0, 0)  # Clear of the two ways east.
hall("piles", [-35.4, 9, -20, 22], 2.7, SOIL, "deep_wood", 0)
run("piles_n", [-35.4, 9], [-20, 9], h=2.8, mat=DRY, **S0); run("piles_s", [-35.4, 22], [-20, 22], h=2.8, mat=DRY, **S0); run("piles_e", [-20, 15], [-20, 22], h=2.8, mat=DRY, **S0)
for i in range(7):
    for j in range(6):
        if (i, j) in ((3, 2), (3, 3), (6, 1), (0, 1), (0, 4)): continue
        put(f"pile_{i}_{j}", "deep_pile" if (i * 7 + j * 3) % 5 else "deep_pile_b", -34 + i * 2.15 + ((i * 13 + j * 7) % 5 - 2) * .12, 10.3 + j * 2.1 + ((i * 5 + j * 11) % 5 - 2) * .1, (i * 47 + j * 83) % 360, 0, 0)
hall("lost_foot", [-41, 27, -30, 34], 2.75, SOIL, ROCK, 0)
run("foot2_n", [-41, 27], [-30, 27], [(-37.5, -35.9)], 2.8, mat=ROCK, **S0); run("foot2_s", [-41, 34], [-30, 34], h=2.8, mat=ROCK, **S0); run("foot2_w", [-41, 27], [-41, 34], h=2.8, mat=ROCK, **S0); run("foot2_e", [-30, 27], [-30, 34], h=2.8, mat=ROCK, **S0)
put("q_lost", kit.shore(1.6, 2.1, 2.8), -36.7, 27, 0, 0, 0)
# The last room, and the stair out of it
hall("last_room", [12, 15, 20, 21], 2.7, "deep_flags", STONE, 0)
run("last_w", [12, 15], [12, 21], [(16.0, 18.2)], 2.7, mat=STONE, **S0); run("last_s", [12, 21], [20, 21], h=2.7, mat=STONE, **S0); run("last_e", [20, 15], [20, 21], h=2.7, mat=STONE, **S0)
portal("q_last", (12, 17.1), 2.2, 90, 2.7, False, 1.4, .9, 0, .3, STONE)

# Stairs between the storeys, and to the chamber
for n, x, z, yaw, w_, r in [("north", 1, -17.75, 90, 1.7, [-5.4, -18.65, 1.2, -16.85]), ("pump", -38.5, 3.6, -90, 2, [-38.7, 2.5, -32.1, 4.7]), ("lost", -38.5, 31.3, -90, 2, [-38.7, 30.2, -32.1, 32.4])]:
    wells.append(well("well_" + n, r, 0, 1, STONE)); flights.append(stairs("stair_" + n, x, z, yaw, w_, 4, 6.4, STONE, rail="metal_dark"))
    foot = r[2] if yaw == 90 else r[0]
    rails += on(1, rail(f"rail_{n}_a", [r[0], r[1]], [r[2], r[1]], "metal_dark"), rail(f"rail_{n}_b", [r[0], r[3]], [r[2], r[3]], "metal_dark"), rail(f"rail_{n}_c", [foot, r[1]], [foot, r[3]], "metal_dark"))
DEEP = -6.0
flights.append(stairs("stair_last", 2.597, 17.1, -90, 2.2, 6, 9.4, STONE, DEEP, rails="none"))
landings = [landing("last_landing", [-2.4, 14.6, 2.62, 18.4], DEEP + .002, STONE)]  # Just above the chamber's floor.
put("last_shaft", "deep_shaft", 0, 0, 0, 0, 0)

# Lamps on B9 are small and far apart.
for i, (x, z, yaw) in enumerate([(-3, 4.75, 180), (9, 4.75, 180), (-10.55, -3, 90), (10.55, -4, -90), (0, -8.15, 0)]): lamp(f"old{i}", x, z, yaw, 1.7, .5, 7, 0)
for i, (x, z, yaw) in enumerate([(-10, 5.65, 0), (8, 8.65, 180), (-14.65, -1, 90), (14.65, 1, -90), (0, -11.85, 0), (12, -11.85, 0)]): lamp(f"second{i}", x, z, yaw, 1.7, .5, 7, 0)
for i, (x, z, yaw) in enumerate([(-14, 9.35, 0), (2, 9.35, 0), (14, 9.35, 0), (-19.6, 2, 90), (19.6, 3, -90), (-10, -14.6, 0), (10, -14.6, 0)]): lamp(f"third{i}", x, z, yaw, 1.7, .5, 7, 0)
lamp("foot", 2.84, -16.2, -90, 1.7, .5, 7, 0); lamp("dig_a", -33.5, -1.5, None, 2.3, .8, 9, 0); lamp("dig_b", -28.5, 3.4, None, 2.3, .5, 7, 0); lamp("dig_c", -39, -6, None, 2.3, .5, 7, 0); lamp("finds", -27.6, -7.2, None, 2.1, .7, 7, 0)
for i, z in enumerate([10, 23.5]): lamp(f"low{i}", -37.84, z, 90, 1.6, .4, 6, 0)
lamp("piles_a", -27.6, 15.4, None, 1.9, .7, 9, 0); lamp("piles_b", -21.5, 11, None, 1.9, .4, 6, 0); lamp("piles_c", -22.9, 21.85, 180, 1.6, .5, 6, 0); lamp("piles_d", -32.2, 17.6, None, 1.9, .5, 8, 0); lamp("foot2", -33, 27.2, 0, 1.6, .45, 7, 0)
lamp("last", 19.8, 18.6, -90, 1.6, .55, 7, 0); lamp("glass", 21, 2.8, 180, 1.6, .25, 5, 0)
lamp("last_way", 8, 16.0, 0, -.8, .5, 7, 0); lamp("last_down", -2.24, 17.2, 90, DEEP + 1.9, .8, 13, 0)
for i, x in enumerate((-1.5, 1.5)): lamp(f"chamber{i}", x, 1.56, 0, DEEP + 1.8, .75, 18, 0)
for i, x in enumerate((-13, 13)): lights.append(on(0, Lt(f"light_harbor{i}", x, -11.5, DEEP + 2.4, (.1, .1), .3, 11, "#a9b3a8", panel=False))[0])  # A trace of light behind the block, in every year.

# ---- What stands in it all
import basement_deep_things
basement_deep_things.fill(globals())
raise_vaults()

# ---- The chamber
put("chamber", "deep_hall_shell", 0, 0, 0, DEEP, 0); put("chamber_trim", "deep_hall_trim", 0, 0, 0, DEEP, 0); put("chamber_roof", "deep_hall_roof", 0, 0, 0, DEEP, 0); put("chamber_doorway", "deep_chamber", 0, 0, 0, DEEP, 0)

# ---- Heights, quays and water

def ground(p):
    for r in rooms:
        q = r["rect"]
        if "slope" in r and r.get("storey", 0) == p.get("storey", 0) and q[0] <= p["at"][0] <= q[2] and q[1] <= p["at"][1] <= q[3]:
            sl = r["slope"]; v = p["at"][0 if sl["axis"] == "x" else 1]
            return -sl["drop"] * max(0, min(1, (v - sl["from"]) / (sl["to"] - sl["from"])))
    return 0.0

def shared(a, c):
    """Edges two rectangles have in common: (axis, at, start, end, side of a)."""
    out = []
    for ax in (0, 1):
        for sa, sc in ((0, 2), (2, 0)):
            if abs(a[sa + ax] - c[sc + ax]) < .001:
                lo, hi = max(a[1 - ax], c[1 - ax]), min(a[3 - ax], c[3 - ax])
                if hi - lo > .05: out.append((ax, a[sa + ax], lo, hi, -1 if sa == 0 else 1))
    return out

def cut(span, holes):
    left = [span]
    for h0, h1 in holes: left = [p for a, c in left for p in ((a, min(c, h0)), (max(a, h1), c)) if p[1] - p[0] > .02]
    return left

wet_ids = {w["id"] for w in waters}
paths = [r for r in rooms if r.get("storey") == 1 and r["id"] not in wet_ids]
n = 0
for w in waters:
    if w["id"] in ("spill", "lock"): continue
    for p in paths:
        low = w["level"] == "low"
        drop = p.get("slope", {}).get("drop", 0) if p["id"].startswith("sump") else 0
        if low != (drop > 0): continue
        for ax, at, lo, hi, side in shared(w["rect"], p["rect"]):
            n += 1; mid = (lo + hi) / 2
            # Its front faces the water, its back is under the path.
            yaw = {(0, -1): 90, (0, 1): -90, (1, -1): 0, (1, 1): 180}[(ax, side)]
            at += .02 * side # So that it takes its height from the path.
            put(f"quay_{n}", kit.quay(hi - lo), at if ax == 0 else mid, mid if ax == 0 else at, yaw, -drop)
edges = []
for w in waters:
    r = w["rect"]
    if w["id"] == "spill": continue
    for ax in (0, 1):
        for sa in (0, 2):
            holes = [(lo, hi) for o in waters if o is not w and o["id"] != "spill" for a_, at, lo, hi, sd in shared(r, o["rect"]) if a_ == ax and abs(at - r[sa + ax]) < .001]
            for lo, hi in cut((r[1 - ax], r[3 - ax]), holes):
                edges.append([rn(r[sa + ax]), rn(lo), rn(r[sa + ax]), rn(hi)] if ax == 0 else [rn(lo), rn(r[sa + ax]), rn(hi), rn(r[sa + ax])])
for x0, z0, x1, z1 in solids: edges += [[x0, z0, x1, z0], [x1, z0, x1, z1], [x1, z1, x0, z1], [x0, z1, x0, z0]]
LANDINGS = [
    {"id": "quay", "name": "Elevator quay", "at": [4.6, 10.9], "yaw": 90, "out": [4.6, 9.2]},
    {"id": "boathouse", "name": "Boathouse", "at": [11.5, 18.6], "yaw": 180, "out": [13.4, 18.6]},
    {"id": "pumps", "name": "Pump hall", "at": [-44.3, -1.5], "yaw": 0, "out": [-42.6, -1.5]},
    {"id": "island", "name": "The island", "at": [36.5, -8.2], "yaw": 90, "out": [37.6, -9.75]},
    {"id": "far", "name": "Far stair", "at": [39, -23.1], "yaw": 90, "out": [39, -25]},
    {"id": "lost", "name": "The lost pool", "at": [-31.5, 28.1], "yaw": 90, "out": [-31.5, 29.7]},
    {"id": "sump", "name": "The sump", "at": [34, 31.1], "yaw": 90, "out": [34, 33]},
]
for l in LANDINGS:
    put(f"mooring_{l['id']}", "deep_mooring", *l["out"], 0, -SUMP if l["id"] == "sump" else (.3 if l["id"] == "island" else 0), landing=l["id"])
for p in props:
    p["y"] = rn(p["y"] - ground(p))
    if not p["y"]: del p["y"]
gates = {"sluice": [-20, -8, -16.4, -8], "lock_top": [22, 16.2, 25.2, 16.2], "lock_low": [22, 22.6, 25.2, 22.6], "low_arch": [-32, 16.4, -29, 16.4], "low_arch_far": [-32, 17.6, -29, 17.6]}
(R / "data/basement").mkdir(exist_ok=True)
rows_out = lambda l: "[\n" + ",\n".join("    " + json.dumps(v) for v in l) + "\n  ]"
(R / "data/basement/deep_waters.json").write_text("{\n" + ",\n".join(f'  "{k}": {rows_out(v) if isinstance(v, list) else json.dumps(v)}' for k, v in dict(
    waters=waters, banks=edges, columns=circles, gates=gates, landings=LANDINGS, lamps=lamps,
    rooms=[{"id": r["id"], "rect": r["rect"], "storey": r.get("storey", 0), **({"wet": True} if r["id"] in wet_ids else {})} for r in rooms]).items()) + "\n}\n")

kit.write()
basement_floor("basement_deep", 3.75, rooms, walls, props, lights, wells=wells, stairs=flights, landings=landings, rails=rails, light_detail=0.8)
basement_deep_things.shots()
print(len(rooms), "rooms", len(walls), "walls", len(props), "props", len(lights), "lights")
