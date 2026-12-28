"""The camp near Sardis, on level 33: Brutus's tent, the drill yard, the watch and the soldiers' fires.
Scenes 4.2 and 4.3. The cloth is made by tools/rome/camp_cloth.py and what moves is in
game/props/rome/camp_*.gd. The wall to the east is hidden by a painted night behind a stockade.
"""
import random

from rome_kit import *

ON = 2 # The storey.
TX, TZ = -14.8, -9.2 # The middle of Brutus's tent. Its door faces south.
HIDE, LEATHER, ROPE, BARK = "#5a4030 r0.9", "#4a2f1e r0.7", "#8a7550 r1", LOG
MUD, WATER, HAY = "#5e4330 r0.55", "#22262e r0.05 m0.1", "#6e5d38 r1"
WOOL, UNDYED = "#77705f r1", "#8f836b r1"
PARCHMENT, LINEN = "#c9b68c r0.95", "#a89672 r1"


def cloth(name, x=0, y=0, z=0, yaw=0, **k):
    return {"scene": f"res://art/models/rome_camp/{name}.glb", "at": [rn(x), rn(y), rn(z)], **({"turn": [0, yaw, 0]} if yaw else {}), **k}


def rope(a, c, sag=0.0, r=0.009, mat=ROPE):
    mid = [(p + q) / 2 for p, q in zip(a, c)]
    return tube([a, [mid[0], mid[1] - sag, mid[2]], c], r, mat, sides=5)


def peg(x, z, lean=0):
    return cyl(0.035, 0.2, x, -0.02, z, BARK, turn=[0, 0, lean])


def stake(x, z, h, r, mat=BARK, y=0):
    return lathe([[r, 0], [r * 0.95, h - r * 3.4], [0, h]], x, y, z, mat, sides=7)


# --- Brutus's tent

def great_tent():
    half, deep, door = 3.9, 4.0, 0.95
    parts = [tube([[0, 3.53, -deep - 0.15], [0, 3.4, -deep / 2], [0, 3.53, 0], [0, 3.4, deep / 2], [0, 3.53, deep + 0.15]], 0.045, WOOD)]
    parts += [cyl(0.13, 3.55, 0, 0, z, WOOD) for z in (-deep + 0.12, 0)] + [cyl(0.1, 1.25, 0, 2.36, deep - 0.05, WOOD)]
    parts += [cyl(0.13, 2.42, x, 0, deep - 0.06, WOOD) for x in (-door - 0.06, door + 0.06)] + [b(2.3, 0.12, 0.12, 0, 2.32, deep - 0.06, WOOD, r=0.02)]
    for z in (-4, -2, 0, 2, 4):
        for i in (-1, 1):
            parts += [cyl(0.075, 2.12, i * (half - 0.07), 0, z * 0.985, WOOD), rope([i * (half + 0.1), 2.08, z], [i * (half + 0.56), 0.05, z * 1.04], 0.02), peg(i * (half + 0.57), z * 1.04, i * -25)]
            if abs(z) < 4: # Rafters
                parts.append(tube([[0, 3.46 if z else 3.52, z], [i * 2.0, 2.66, z], [i * (half - 0.05), 2.09, z]], 0.028, WOOD, sides=6))
    parts += [lathe([[0.05, 0], [0.09, 0.05], [0.02, 0.12], [0.05, 0.2], [0, 0.3]], 0, 3.45, z, GOLD, sides=10) for z in (-deep - 0.1,)]
    # The porch
    parts += [cyl(0.075, 2.5, x, 0, deep + 1.5, WOOD) for x in (-1.55, 1.55)] + [rope([x, 2.42, deep + 1.5], [x * 1.45, 0.04, deep + 1.95], 0.03) for x in (-1.55, 1.55)] + [peg(x * 1.46, deep + 1.97) for x in (-1.55, 1.55)]
    # Its floor: boards laid on the mud, and a red rug
    dice = random.Random(3)
    for i in range(17):
        x = -3.68 + i * 0.46
        parts += [b(0.44, 0.02, 3.86, x, 0, z, DARKWOOD) for z in (-1.96, 1.96)]
    parts.append(b(half * 2 - 0.06, 0.012, deep * 2 - 0.06, 0, 0, 0, "#17100b r1")) # Dark between the boards
    parts += [hit(0.1, 2.1, deep * 2, i * half, 0, 0) for i in (-1, 1)] + [hit(half * 2, 2.6, 0.1, 0, 0, -deep)] + [hit(half - door, 2.6, 0.12, i * (half + door) / 2, 0, deep) for i in (-1, 1)]
    parts += [hit(0.14, 2.5, 0.14, 0, 0, 0)] + [hit(0.1, 2.4, 0.1, x, 0, deep + 1.5) for x in (-1.55, 1.55)]
    return prop(parts, models=[cloth("great_tent")])


def soldiers_tent(kind):
    parts = [tube([[0, 2.36, -1.72], [0, 2.32, 0], [0, 2.36, 1.75]], 0.032, WOOD), cyl(0.075, 2.36, 0, 0, -1.44, WOOD)]
    parts += [cyl(0.075, 2.36, 0, 0, 1.56, WOOD)] if kind == "shut" else [tube([[x, 0, 1.5], [0, 2.38, 1.55]], 0.03, WOOD) for x in (-0.86, 0.86)]
    for z in (-1.5, 0, 1.5):
        for i in (-1, 1):
            parts += [cyl(0.05, 0.98, i * 1.66, 0, z, WOOD), rope([i * 1.72, 0.98, z], [i * 2.0, 0.04, z * 1.1], 0.01), peg(i * 2.0, z * 1.1, i * -20)]
    parts += [rope([0, 2.36, 1.72], [0.95 if kind == "shut" else 1.5, 0.05, 2.15], 0.05), peg(0.95 if kind == "shut" else 1.5, 2.16)]
    if kind == "open":
        parts += [hit(0.12, 1.2, 3.0, i * 1.68, 0, 0) for i in (-1, 1)] + [hit(3.4, 2.2, 0.1, 0, 0, -1.5)] + [hit(0.9, 2.0, 0.1, i * 1.22, 0, 1.5) for i in (-1, 1)]
        parts += [b(1.3, 0.012, 2.6, 0.1, 0, 0, HAY), b(1.1, 0.02, 2.2, 0.1, 0, 0, "#4f4433 r1", r=0.008)]
        # The blanket's stripes and fringe, and straw that has worked out from under it.
        parts += [b(1.104, 0.004, w, 0.1, 0.017, z, m) for z, w, m in ((-0.92, 0.09, "#7a3a2c r1"), (-0.78, 0.025, "#b09a6a r1"), (0.78, 0.025, "#b09a6a r1"), (0.92, 0.09, "#7a3a2c r1"))]
        parts += [b(0.008, 0.006, 0.07, -0.43 + 0.035 * i, 0.012, end * 1.13, "#8a7a58 r1", turn=[0, (i * 37 % 13) - 6, 0]) for i in range(31) for end in (-1, 1)]
        dice = random.Random(17)
        parts += [b(0.006, 0.004, dice.uniform(0.06, 0.16), 0.1 + dice.choice((-1, 1)) * dice.uniform(0.55, 0.68), 0.011 + 0.004 * (i % 3), dice.uniform(-1.3, 1.3), "#a89058 r1", turn=[0, dice.uniform(0, 180), 0]) for i in range(70)]
        return prop(parts, models=[cloth("tent_open")])
    parts += [hit(3.3, 2.0, 3.0, 0, 0, 0)]
    # Two pairs of sandals and a wet cloak outside
    for x, t in ((-0.75, 12), (-0.6, -4), (0.42, 5), (0.58, 20)):
        parts += [b(0.085, 0.018, 0.25, x, 0.005, 1.72, LEATHER, turn=[0, t, 0], r=0.008), tube([[-0.03, 0.02, 0.03], [0, 0.06, 0.04], [0.03, 0.02, 0.03]], 0.006, LEATHER, x=x, z=1.74, sides=5)]
    return prop(parts, models=[cloth("tent_shut")], script="rome/camp_shut_tent")


PROPS = {"rome_camp_great_tent": great_tent(), "rome_camp_tent_open": soldiers_tent("open"), "rome_camp_tent_shut": soldiers_tent("shut")}
PROPS["rome_camp_flap"] = prop([], script="rome/camp_flap")
PROPS["rome_camp_rug"] = prop([b(2.0, 0.012, 3.0, 0, 0.018, 0, "#4c1716 r1"), b(1.8, 0.013, 2.8, 0, 0.018, 0, "#8a6a3a r1"), b(1.72, 0.014, 2.72, 0, 0.018, 0, "#421213 r1"),
                             *[b(0.5, 0.0145, 0.5, 0, 0.018, z, "#8a6a3a r1", turn=[0, 45, 0]) for z in (-0.85, 0, 0.85)], *[b(0.4, 0.0155, 0.4, 0, 0.018, z, "#421213 r1", turn=[0, 45, 0]) for z in (-0.85, 0, 0.85)],
                             *[b(0.02, 0.01, 0.07, -0.95 + i * 0.1, 0.018, z, UNDYED) for i in range(20) for z in (-1.53, 1.53)]])


def table(w, d, mat=WOOD, high=0.74):
    parts = [s(w, 0.045, d, 0, high - 0.045, 0, mat, r=0.01)]
    for x in (-w / 2 + 0.14, w / 2 - 0.14): # Folding legs, for the march
        parts += [tube([[x, 0, -d / 2 + 0.08], [x, high - 0.04, d / 2 - 0.08]], 0.022, DARKWOOD, sides=6), tube([[x, 0, d / 2 - 0.08], [x, high - 0.04, -d / 2 + 0.08]], 0.022, DARKWOOD, sides=6)]
    return parts + [tube([[-w / 2 + 0.14, high / 2, 0], [w / 2 - 0.14, high / 2, 0]], 0.014, IRON, sides=6)]


def camp_stool(x=0, z=0, seat="#5c1a18 r0.95"):
    return [b(0.44, 0.02, 0.36, x, 0.43, z, seat, r=0.008), *[tube([[x + i * 0.2, 0, z + j * 0.15], [x - i * 0.2, 0.43, z + j * 0.15]], 0.016, DARKWOOD, sides=6) for i in (-1, 1) for j in (-1, 1)],
            *[tube([[x + i * 0.2, 0.43, z - 0.19], [x + i * 0.2, 0.43, z + 0.19]], 0.014, DARKWOOD, sides=6) for i in (-1, 1)], hit(0.44, 0.43, 0.36, x, 0, z)]


PROPS["rome_camp_quarrel"] = prop([*table(1.3, 0.75), # Letters, a purse and a candle's old wax
                                   b(0.2, 0.004, 0.27, -0.5, 0.741, 0.16, PARCHMENT, turn=[0, 24, 0]), b(0.2, 0.004, 0.26, -0.48, 0.745, 0.1, PARCHMENT, turn=[0, -12, 0]),
                                   lathe([[0.001, 0], [0.045, 0.004], [0.052, 0.03], [0.03, 0.06], [0.018, 0.07], [0.026, 0.085], [0, 0.082]], 0.52, 0.74, -0.2, LEATHER, sides=14)], script="rome/camp_quarrel")
PROPS["rome_camp_stool"] = prop(camp_stool(), seats=[{"at": [0, 0.45, 0], "size": [0.46, 0.1, 0.4]}])
PROPS["rome_camp_map"] = prop([*table(1.62, 1.08, high=0.8), *[lathe([[0, 0], [0.035, 0], [0.035, 0.012], [0.012, 0.03], [0.014, 0.05], [0, 0.056]], x, 0.8, z, IRON, sides=12) for x, z in ((-0.72, -0.44), (0.72, -0.44), (-0.72, 0.45), (0.72, 0.45))]], script="rome/camp_map")
PROPS["rome_camp_book"] = prop([*table(0.86, 0.5, DARKWOOD, 0.72), *camp_stool(0, -0.68)], script="rome/camp_book")
PROPS["rome_camp_gown"] = prop([tube([[0, 1.96, 0.05], [0, 1.94, 0.13], [0, 1.99, 0.15]], 0.01, IRON, sides=6)], models=[cloth("gown", 0, 1.95, 0.2)], script="rome/camp_gown")
PROPS["rome_camp_lute"] = prop([*camp_stool(0, -0.45, "#56482f r0.95"), hit(0.62, 0.16, 0.6, 0.55, 0.02, 0.05), *soft("cushion_tan", 0.55, 0.02, 0.05, 10), *soft("cushion_red", 0.58, 0.16, -0.02, -14),
                                *soft("mat_roll", -0.72, 0.02, -0.1, 90)], script="rome/camp_lute")


def camp_bed():
    parts = [*[s(0.06, 0.4, 0.06, x, 0, z, DARKWOOD) for x in (-0.42, 0.42) for z in (-0.95, 0.95)], b(0.9, 0.07, 2.0, 0, 0.32, 0, DARKWOOD), hit(0.84, 0.14, 1.94, 0, 0.38, 0), *soft("camp_bed", 0, 0.38, 0, 90),
             tube([[-0.46, 0.4, -1.0], [-0.46, 0.62, -1.02], [0, 0.72, -1.03], [0.46, 0.62, -1.02], [0.46, 0.4, -1.0]], 0.022, DARKWOOD), hit(0.92, 0.5, 2.0, 0, 0, 0)]
    return prop(parts, seats=[{"at": [0.1, 0.55, z], "yaw": 90, "size": [0.95, 0.12, 0.6]} for z in (0.0, 0.65)])


PROPS["rome_camp_bed"] = camp_bed()
PROPS["rome_camp_cushions"] = prop([hit(0.7, 0.09, 1.7, 0, 0.02, 0), *soft("bedroll", 0, 0.02, 0, 90)],
                                   seats=[{"at": [0, 0.16, 0.1], "size": [0.7, 0.2, 1.0]}])
PROPS["rome_camp_trunk"] = prop([s(0.95, 0.42, 0.5, 0, 0.04, 0, WOOD, r=0.01), b(0.99, 0.1, 0.54, 0, 0.44, 0, WOOD, r=0.03), *[b(0.05, 0.5, 0.545, x, 0.04, 0, IRON) for x in (-0.36, 0.36)], b(0.1, 0.12, 0.02, 0, 0.36, 0.26, BRONZE),
                                *[b(0.09, 0.04, 0.09, x, 0, z, DARKWOOD) for x in (-0.4, 0.4) for z in (-0.18, 0.18)], tube([[-0.49, 0.3, -0.07], [-0.55, 0.25, 0], [-0.49, 0.3, 0.07]], 0.01, IRON, sides=6),
                                # A folded tunic and scrolls on the lid
                                b(0.36, 0.05, 0.28, -0.22, 0.54, 0, UNDYED, r=0.02), *[tube([[0.12, 0.565 + 0.042 * (i == 2), -0.12 + 0.05 * i], [0.42, 0.565 + 0.042 * (i == 2), -0.1 + 0.045 * i]], 0.022, PARCHMENT) for i in range(3)]],
                               seats=[{"at": [0, 0.56, 0], "size": [0.95, 0.1, 0.5]}])


def helmet(x, y, z, mat=BRONZE):
    """An empty helmet with a crimson crest. The hollow under it is dark."""
    return [lathe([[0.112, 0], [0.12, 0.03], [0.118, 0.08], [0.095, 0.15], [0.05, 0.19], [0, 0.2]], x, y, z, mat, sides=18), lathe([[0.16, 0], [0.165, 0.008], [0.118, 0.035]], x, y, z - 0.012, mat, sides=18), sph(0.2, 0.2, 0.2, x, y - 0.06, z, "#0b0908 r1", sides=12),
            *[prism([[-0.045, 0], [0.04, 0], [0.05, -0.05], [0.02, -0.13], [-0.03, -0.1]], 0.008, x + i * 0.105, y + 0.01, z + 0.035, mat, turn=[0, i * 80, 0]) for i in (-1, 1)],
            prism([[-0.15, 0.03], [-0.13, 0.17], [-0.03, 0.25], [0.08, 0.23], [0.15, 0.12], [0.1, 0.12], [0.02, 0.17], [-0.07, 0.14], [-0.11, 0.03]], 0.035, x, y + 0.03, z, "#5a1014 r1", turn=[0, 90, 0])]


PROPS["rome_camp_armor"] = prop([cyl(0.06, 1.62, 0, 0, 0, WOOD), b(0.5, 0.05, 0.05, 0, 1.36, 0, WOOD), *[b(0.5, 0.05, 0.07, 0, 0, 0, WOOD, turn=[0, t, 0]) for t in (45, -45)],
                                # A bronze breastplate, plain: two halves, straps and a skirt of leather
                                lathe([[0.0, 0], [0.155, 0], [0.165, 0.08], [0.19, 0.26], [0.205, 0.4], [0.17, 0.48], [0.09, 0.52], [0, 0.52]], 0, 0.88, 0, BRONZE, sides=20), *[sph(0.17, 0.15, 0.1, x, 1.16, 0.15, BRONZE, sides=12) for x in (-0.085, 0.085)],
                                *[b(0.055, 0.3, 0.01, 0.17 * math.sin(a / 12 * math.tau), 0.6, 0.17 * math.cos(a / 12 * math.tau), LEATHER, turn=[0, a * 30, 0]) for a in range(12)], tube([[-0.16, 1.4, 0.03], [0, 1.0, 0.19], [0.17, 0.92, 0.1]], 0.016, "#6a1418 r0.9", sides=6),
                                *helmet(0, 1.62, 0), hit(0.44, 1.8, 0.44, 0, 0, 0)])


# --- Outside

def stockade(length, seed, low=1.5, high=1.85, step=0.17, bank=True):
    """Sharpened stakes along x, with rails behind. The gaps let the far fires through."""
    dice = random.Random(seed)
    parts, x = [], -length / 2 + step / 2
    while x < length / 2:
        r = dice.uniform(0.048, 0.064)
        parts.append(lathe([[r, 0], [r * 0.93, 1], [0, 1.12]], x, 0, dice.uniform(-0.015, 0.015), BARK, sides=7, turn=[dice.uniform(-1.5, 1.5), 0, dice.uniform(-2, 2)]))
        h = dice.uniform(low, high)
        parts[-1]["points"] = [[rn(r), 0], [rn(r * 0.93), rn(h - 0.16)], [0, rn(h)]]
        parts[-1]["size"][1] = rn(h)
        x += step * dice.uniform(0.86, 1.14)
    parts += [b(length, 0.07, 0.05, 0, y, -0.07, BARK, turn=[0, 0, dice.uniform(-0.3, 0.3)]) for y in (0.5, low - 0.35)]
    if bank:
        parts.append({**prism([[-0.42, 0], [0.38, 0], [0.1, 0.2], [-0.14, 0.24]], length, 0, 0, 0, EARTH, turn=[0, 90, 0])})
    return prop(parts + [hit(length, 2.6, 0.5, 0, 0, 0)])


for long in (2, 3, 5):
    PROPS[f"rome_camp_stockade_{long}"] = stockade(long, long)
PROPS["rome_camp_stockade_tall"] = stockade(3, 11, 2.35, 2.75, 0.145)
PROPS["rome_camp_stockade_tall_short"] = stockade(1.9, 12, 2.35, 2.75, 0.145)


def night(z0, z1, y0=0.0, y1=3.75):
    """The painted night, in front of the stone at x = -8."""
    return prop([b(0.02, y1 - y0, z1 - z0, 0, y0, 0, HORIZON)])


NIGHTS = [("north", -14.85, 1.9, 0, 3.75), ("middle", 4.1, 10.4, 0, 3.75), ("south", 12.6, 14.85, 0, 3.75), ("over_road", 1.9, 4.1, 2.9, 3.75), ("over_lane", 10.4, 12.6, 2.9, 3.75)]
PROPS |= {f"rome_camp_night_{id}": night(*k) for id, *k in NIGHTS}
PROPS["rome_camp_gateway"] = prop([*[s(0.25, 3.3, 0.26, x, 0, 0.02, BARK, r=0.03) for x in (-1.22, 1.22)], b(3.1, 0.22, 0.24, 0, 2.86, 0.02, BARK, r=0.03, turn=[0, 0, 1]), b(2.9, 0.12, 0.1, 0, 3.12, 0.02, BARK, turn=[0, 0, -1.2]),
                                  *[tube([[x, 2.35, 0.03], [x * 0.62, 2.9, 0.03]], 0.05, BARK, sides=6) for x in (-1.16, 1.16)], *[tube([[x + 0.14 * math.cos(a), 2.88 + 0.13 * math.sin(a), 0.1 - 0.06 * math.cos(a * 2)] for a in (0, 1.2, 2.4, 3.6, 4.8, 6.0)], 0.014, ROPE, sides=5) for x in (-1.22, 1.22)]])


def gate():
    """The gate to the plain, barred for the night."""
    parts = [*[s(0.26, 3.3, 0.26, x, 0, 0, BARK, r=0.03) for x in (-1.4, 1.4)], b(3.4, 0.2, 0.22, 0, 3.0, 0, BARK, r=0.03), hit(2.8, 2.6, 0.3, 0, 0, 0)]
    for i in (-1, 1):
        for k in range(7):
            parts.append(cyl(0.075, 1.75 + 0.05 * (k % 2), i * (0.14 + k * 0.175), 0.08, 0, BARK))
        parts += [b(1.25, 0.09, 0.05, i * 0.66, y, 0.06, BARK) for y in (0.35, 1.55)] + [b(1.5, 0.08, 0.05, i * 0.66, 0.92, 0.055, BARK, turn=[0, 0, i * 42])]
    return prop(parts + [b(2.5, 0.12, 0.09, 0, 1.12, 0.14, WOOD, r=0.01), *[b(0.1, 0.24, 0.16, x, 1.05, 0.12, IRON) for x in (-0.7, 0.7)]], script="rome/camp_remark")


PROPS["rome_camp_gate"] = gate()


def boards(length, wide, seed):
    dice = random.Random(seed)
    parts, x = [], -length / 2
    while x < length / 2:
        w = dice.uniform(0.17, 0.26)
        if dice.random() > 0.07: # One is missing now and then.
            parts.append(b(w, 0.035, wide * dice.uniform(0.88, 1.04), x + w / 2, 0.012, dice.uniform(-0.06, 0.06), DARKWOOD, turn=[dice.uniform(-0.4, 0.4), dice.uniform(-3, 3), 0]))
        x += w + dice.uniform(0.02, 0.07)
    return prop(parts + [b(length, 0.02, 0.1, 0, 0, z, BARK) for z in (-wide * 0.32, wide * 0.32)])


PROPS["rome_camp_road"] = boards(5.2, 1.9, 5)
PROPS["rome_camp_path"] = boards(4.6, 1.15, 6)


def blob(rx, rz, seed, mat, h):
    dice = random.Random(seed)
    k = [dice.uniform(0.75, 1.15) for _ in range(9)]
    pts = []
    for i in range(27):
        a, q = math.tau * i / 27, i / 3
        w = k[int(q) % 9] * (1 - q % 1) + k[(int(q) + 1) % 9] * (q % 1)
        w *= 1 + 0.11 * math.sin(5 * a + seed) + 0.07 * math.sin(8 * a + 2 * seed)
        pts.append([rx * w * math.cos(a), rz * w * math.sin(a)])
    m = max(abs(c) for p in pts for c in p)
    # Lying flat: a cut-out turned onto its back about its middle.
    top = max(p[1] for p in pts)
    low = min(p[1] for p in pts)
    pts = [[p[0], p[1] - low] for p in pts]
    return prism(pts, h, 0, h / 2 - (top - low) / 2, 0, mat, turn=[90, 0, 0])


for i, (rx, rz) in enumerate(((1.1, 0.6), (0.6, 0.45), (1.6, 0.9))):
    PROPS[f"rome_camp_puddle_{i}"] = prop([blob(rx * 1.25, rz * 1.3, i + 3, MUD, 0.006), blob(rx, rz, i + 3, WATER, 0.01),
                                      # Stones and clods round the edge, and straw afloat.
                                      *[sph(dice.uniform(0.04, 0.11), dice.uniform(0.02, 0.05), dice.uniform(0.04, 0.1), rx * 1.05 * dice.uniform(0.95, 1.2) * math.cos(a), -0.008, rz * 1.08 * dice.uniform(0.95, 1.2) * math.sin(a), dice.choice((MUD, "#77685a r0.9", "#4a382a r0.8")), sides=7) for dice in [random.Random(31 + i)] for a in [dice.uniform(0, math.tau) for _ in range(34)]],
                                      *[b(0.006, 0.003, 0.12, rx * 0.55 * math.cos(k * 2.4), 0.0085, rz * 0.55 * math.sin(k * 2.4), HAY, turn=[0, k * 67, 0]) for k in range(6)]], merge=True)

PROPS["rome_camp_heap_long"] = prop([b(0.72, 0.5, 0.5, -0.6, 0, 0, WOOD), hit(2.2, 1.1, 0.8, 0, 0, 0), rope([-1.3, 0.05, 0.3], [0.2, 1.17, 0.1], -0.1), rope([0.1, 1.17, -0.2], [1.3, 0.05, 0.4], -0.12)], models=[cloth("heap_long")])
PROPS["rome_camp_heap_square"] = prop([hit(1.1, 0.9, 0.9, 0, 0, 0), rope([-0.78, 0.05, 0.1], [0.0, 0.99, 0.0], -0.1), rope([0.0, 0.98, 0], [0.8, 0.05, 0.2], -0.08)], models=[cloth("heap_square")])
PROPS["rome_camp_baggage"] = prop([hit(1.3, 0.8, 0.7, 0, 0, 0), find("basket", -0.36, 0.342, 0.01, 8), *[find("loaf_brown", -0.36 + x, y, 0.01 + z, yaw, 0.9) for x, y, z, yaw in ((-0.12, 0.36, 0.01, 95), (0.005, 0.36, -0.01, 86), (0.125, 0.36, 0.01, 98), (-0.03, 0.43, 0.0, 12))], find("basket", 0.24, 0, 0.12, 30), *heap(["onion"], 14, 0.24, 0.025, 0.12, 0.26, 0.22, 2),
                                   find("jar_eared", 0.62, 0, -0.02, 70, 1.15), find("jug_clay", 0.66, 0, 0.26, 200, 0.85)], models=[model("wooden_crate_01", -0.35, 0, 0, 8)], merge=True)


def spears(n, r, seed, lean=8):
    parts = []
    for i in range(n):
        a = math.tau * i / n + 0.3
        parts += [cyl(0.026, 2.1, math.cos(a) * r, 0, math.sin(a) * r, WOOD, turn=[-math.sin(a) * lean, 0, math.cos(a) * lean]), ]
        k = r - math.sin(math.radians(lean)) * 1.05 * 2
        parts.append(lathe([[0.012, 0], [0.03, 0.07], [0, 0.26]], math.cos(a) * (k + 0.02), 2.05, math.sin(a) * (k + 0.02), IRON, sides=6))
    return parts


def shield(x, y, z, turn):
    return {"scene": "res://art/models/rome_camp/scutum.glb", "at": [rn(x), rn(y), rn(z)], "turn": [rn(t) for t in turn]}


PROPS["rome_camp_stack"] = prop([*spears(6, 0.42, 1, 10), rope([-0.12, 1.55, 0.1], [0.12, 1.55, -0.1], 0.02, 0.02), hit(1.0, 1.5, 1.0, 0, 0, 0)],
                               models=[shield(math.sin(a) * 0.52, 0.03, math.cos(a) * 0.52, [-14, math.degrees(a), 0]) for a in (math.tau * i / 4 + 0.5 for i in range(4))], script="rome/camp_shields")
PROPS["rome_camp_eagle"] = prop([cyl(0.045, 2.75, 0, 0, 0, WOOD), lathe([[0.03, 0], [0.09, 0.02], [0.09, 0.05], [0.03, 0.07]], 0, 2.72, 0, GOLD, sides=14), b(0.3, 0.05, 0.05, 0, 2.6, 0, GOLD, r=0.02),
                               # The eagle: a body, a head and lifted wings of flat feathers
                               sph(0.11, 0.22, 0.12, 0, 2.8, 0, GOLD, sides=12), sph(0.07, 0.08, 0.08, 0, 3.0, 0.03, GOLD, sides=10), lathe([[0.014, 0], [0, 0.05]], 0, 3.02, 0.07, GOLD, sides=6, turn=[100, 0, 0]),
                               *[prism([[0, 0], [0.09, 0.06], [0.2, 0.3], [0.17, 0.31], [0.15, 0.27], [0.13, 0.31], [0.1, 0.24], [0.08, 0.26], [0.02, 0.15]], 0.014, 0.03 * i, 2.84, -0.01, GOLD, turn=[0, 0 if i > 0 else 180, 0]) for i in (-1, 1)],
                               *[lathe([[0.02, 0], [0.085, 0.01], [0.085, 0.024], [0.02, 0.034]], 0, y, 0.035, BRONZE, sides=18, turn=[90, 0, 0]) for y in (2.3, 2.08, 1.86)], b(0.2, 0.02, 0.02, 0, 2.5, 0.02, GOLD), stake(0, 0, 0.3, 0.05), hit(0.16, 2.6, 0.16, 0, 0, 0)])
PROPS["rome_camp_vexillum"] = prop([cyl(0.045, 3.0, 0, 0, -0.04, WOOD), tube([[-0.46, 2.82, 0], [0.46, 2.82, 0]], 0.018, WOOD), *[sph(0.06, 0.06, 0.06, x, 2.79, 0, GOLD, sides=10) for x in (-0.47, 0.47)], lathe([[0.02, 0], [0.045, 0.07], [0, 0.3]], 0, 2.98, -0.04, GOLD, sides=8),
                                  *[rope([x, 2.82, 0], [0, 3.05, -0.03], -0.01, 0.006) for x in (-0.44, 0.44)], hit(0.16, 2.6, 0.16, 0, 0, -0.04)], models=[cloth("vexillum", 0, 2.81, 0.015)])
PROPS["rome_camp_guard"] = prop([hit(0.6, 1.8, 0.4, 0, 0, 0)], script="rome/camp_guard")
PROPS["rome_camp_drill"] = prop([hit(6.3, 1.8, 0.5, 0, 0, 0), lathe([[0, 0], [0.24, 0], [0.26, 0.03], [0.24, 0.06], [0.24, 0.5], [0.26, 0.53], [0.25, 0.56], [0, 0.56]], 0, 0.14, 3.2, WOOD, sides=22), cyl(0.5, 0.01, 0, 0.7, 3.2, "#b8a684 r0.8"),
                                 *[tube([[0.25 * math.sin(a), 0.66 if k % 2 else 0.18, 3.2 + 0.25 * math.cos(a)] for k, a in ((k, math.tau * k / 16) for k in range(17))], 0.007, ROPE, sides=5)], *[b(0.06, 0.16, 0.06, 0.18 * math.sin(a), 0, 3.2 + 0.18 * math.cos(a), DARKWOOD) for a in (0.4, 2.5, 4.6)], hit(0.5, 0.7, 0.5, 0, 0, 3.2)], script="rome/camp_drill")

# The watch
PROPS["rome_camp_watch"] = prop([cyl(0.1, 2.15, -0.5, 0, 0, BARK), cyl(0.1, 2.15, 0.5, 0, 0, BARK), b(1.24, 0.08, 0.1, 0, 2.02, 0, BARK), b(0.98, 0.72, 0.035, 0, 1.12, 0, WOOD, r=0.005), b(1.2, 0.03, 0.42, 0, 2.13, 0.05, BARK, turn=[9, 0, 0]), b(1.0, 0.04, 0.2, 0, 1.0, 0.09, WOOD, r=0.008), hit(1.1, 2.0, 0.2, 0, 0, 0)], script="rome/camp_watch")
PROPS["rome_camp_post"] = prop([cyl(0.09, 2.0, 0, 0, 0, BARK), tube([[0, 1.86, 0], [0, 1.96, 0.2], [0, 1.9, 0.28]], 0.016, IRON, sides=6), hit(0.12, 2.0, 0.12, 0, 0, 0), *[b(0.05, 0.3, 0.05, x, 0, z, BARK, turn=[z * 160, 0, -x * 160]) for x, z in ((0.1, 0), (-0.1, 0), (0, -0.1))]], script="rome/camp_post")
PROPS["rome_camp_cornu"] = prop([*[tube([[x, 0, z], [0, 1.25, 0]], 0.022, WOOD, sides=6) for x, z in ((-0.3, 0.2), (0.3, 0.2), (0, -0.32))], tube([[-0.24, 1.16, 0.03], [0, 1.24, 0.05], [0.24, 1.16, 0.03]], 0.02, WOOD, sides=6), hit(0.4, 1.3, 0.4, 0, 0, 0)], script="rome/camp_cornu")

# The fire and what is round it
PROPS["rome_camp_pot"] = prop([*[tube([[0.62 * math.sin(a), 0, 0.62 * math.cos(a)], [0, 1.72, 0]], 0.022, IRON, sides=6) for a in (0.2, 2.3, 4.4)], tube([[0, 1.7, 0], [0, 1.08, 0]], 0.008, IRON, sides=5), tube([[-0.21, 0.82, 0], [-0.16, 1.02, 0], [0, 1.1, 0], [0.16, 1.02, 0], [0.21, 0.82, 0]], 0.009, IRON, sides=6),
                              lathe([[0, 0], [0.14, 0.01], [0.21, 0.09], [0.225, 0.2], [0.205, 0.29], [0.22, 0.31], [0.205, 0.31], [0.19, 0.28], [0.205, 0.2], [0.19, 0.1], [0, 0.05]], 0, 0.55, 0, IRON, sides=24), hit(0.95, 0.9, 0.95, 0, 0, 0),
                              *[tube([[-0.3 * math.sin(a), 0.05, -0.3 * math.cos(a)], [0.12 * math.sin(a), 0.2, 0.12 * math.cos(a)]], 0.038, BARK, sides=7) for a in (0.1, 1.2, 2.5, 3.7, 5.0)], sph(0.5, 0.1, 0.5, 0, 0.0, 0, "#ff4c14 g1.1", sides=12)],
                             models=[{"scene": "res://art/models/stone_fire_pit/stone_fire_pit.gltf", "at": [0, 0, 0], "scale": 0.8}], script="rome/camp_pot")
PROPS["rome_camp_larder"] = prop([s(1.5, 0.05, 0.42, 0, 0.42, 0, WOOD, r=0.008), *[s(0.2, 0.42, 0.34, x, 0, 0, BARK, r=0.05) for x in (-0.55, 0.55)]], script="rome/camp_larder")
PROPS["rome_camp_log"] = prop([tube([[-0.8, 0.2, 0.01], [0, 0.21, -0.02], [0.8, 0.2, 0.02]], 0.19, BARK, sides=12), *[lathe([[0, 0], [0.165, 0], [0.165, 0.01], [0, 0.012]], i * 0.805, 0.19, 0.01, "#8a6a42 r0.9", sides=12, turn=[0, 0, -90 * i]) for i in (-1, 1)], hit(1.6, 0.38, 0.34, 0, 0, 0)],
                             seats=[{"at": [x, 0.4, 0], "size": [0.75, 0.1, 0.42]} for x in (-0.4, 0.4)])
PROPS["rome_camp_dice"] = prop([lathe([[0, 0], [0.36, 0], [0.38, 0.04], [0.35, 0.07], [0.35, 0.44], [0.38, 0.47], [0.37, 0.52], [0.35, 0.53], [0, 0.53]], 0, 0, 0, "#5a1a18 r0.85", sides=26), cyl(0.7, 0.008, 0, 0.528, 0, "#c0ad88 r0.85"),
                               *[tube([[0.365 * math.sin(a), 0.45 if k % 2 else 0.08, 0.365 * math.cos(a)] for k, a in ((k, math.tau * k / 20) for k in range(21))], 0.008, ROPE, sides=5)], hit(0.66, 0.53, 0.66, 0, 0, 0)], script="rome/camp_dice")
PROPS["rome_camp_whetstone"] = prop([lathe([[0, 0], [0.24, 0], [0.21, 0.1], [0.2, 0.55], [0, 0.55]], 0, 0, 0, BARK, sides=14), cyl(0.39, 0.012, 0, 0.545, 0, "#8a6a42 r0.9"), b(0.36, 0.05, 0.11, 0, 0.557, 0.03, "#5e6163 r0.8", r=0.008), hit(0.42, 0.6, 0.42, 0, 0, 0),
                                    find("bowl_clay", 0.33, 0, 0.18, scale=1.3)], script="rome/camp_whetstone")
PROPS["rome_camp_wood"] = prop([*[tube([[-0.45, 0.07 + 0.125 * r, -0.26 + 0.135 * k + 0.067 * r], [0.45, 0.07 + 0.125 * r, -0.25 + 0.135 * k + 0.067 * r]], 0.064, BARK, sides=8) for r in range(4) for k in range(5 - r)], hit(0.95, 0.5, 0.7, 0, 0, 0)])

# The soldiers' tent
PROPS["rome_camp_cot"] = prop([*[tube([[x, 0, z], [-x, 0.36, z]], 0.018, DARKWOOD, sides=6) for x in (-0.3, 0.3) for z in (-0.75, 0, 0.75)], *[tube([[x, 0.36, -0.95], [x, 0.36, 0.95]], 0.022, DARKWOOD, sides=6) for x in (-0.32, 0.32)], b(0.64, 0.03, 1.86, 0, 0.335, 0, HIDE, r=0.012),
                              *soft("camp_cot", 0, 0.362, 0, 90), hit(0.68, 0.38, 1.9, 0, 0, 0)], script="rome/camp_cot")
PROPS["rome_camp_wax"] = prop([s(0.6, 0.46, 0.44, 0, 0, 0, WOOD, r=0.006), *[b(0.62, 0.07, 0.01, 0, y, 0.223, "#5b4027 r0.8") for y in (0.05, 0.2, 0.35)], b(0.62, 0.02, 0.46, 0, 0.46, 0, "#5b4027 r0.8")], script="rome/camp_wax")

# Pay
PROPS["rome_camp_pay"] = prop([*table(1.75, 0.72, high=0.8), b(1.7, 0.012, 0.66, 0, 0.8, 0, "#3f4a3a r1")], script="rome/camp_pay")
PROPS["rome_camp_chest"] = prop([s(0.8, 0.36, 0.48, 0, 0.03, 0, DARKWOOD, r=0.008), *[b(0.05, 0.39, 0.495, x, 0.02, 0, IRON) for x in (-0.3, 0, 0.3)], b(0.7, 0.02, 0.38, 0, 0.34, 0, "#0d0a08 r1"), b(0.8, 0.34, 0.06, 0, 0.36, -0.3, DARKWOOD, r=0.01, turn=[-16, 0, 0]), *[b(0.05, 0.36, 0.065, x, 0.355, -0.3, IRON, turn=[-16, 0, 0]) for x in (-0.3, 0, 0.3)],
                                *[cyl(0.024, 0.004, x, 0.361, z, BRONZE) for x, z in ((0.05, 0.08), (-0.2, 0.02), (0.24, -0.06))]], script="rome/camp_remark")
PROPS["rome_camp_awning"] = prop([*[cyl(0.06, 2.34, x, 0, 1.72, WOOD) for x in (-1.27, 1.27)], tube([[-1.3, 2.75, 0.03], [1.3, 2.75, 0.03]], 0.03, WOOD), *[rope([x, 2.3, 1.72], [x * 1.12, 0.04, 2.1], 0.02) for x in (-1.27, 1.27)], *[hit(0.08, 2.3, 0.08, x, 0, 1.72) for x in (-1.27, 1.27)]], models=[cloth("awning")])

# The surgeon, and the horses that nobody sees
PROPS["rome_camp_surgeon"] = prop([*table(1.45, 0.5, high=0.82), find("bowl_red", 0.57, 0.82, -0.08, scale=1.5), cyl(0.215, 0.004, 0.57, 0.882, -0.08, "#4e2323 r0.1"),
                                  *[tube([[-0.68 + 0.05 * i, 0.855, -0.18], [-0.68 + 0.05 * i, 0.855, 0.02]], 0.026, "#b4a88e r1", sides=8) for i in range(3)]], script="rome/camp_surgeon")
def bale(x, z, yaw):
    """Straw pressed into a bale: the core, the cut ends of the stalks all over it and two cords."""
    dice, turn = random.Random(23), math.radians(yaw)
    out = [b(0.68, 0.34, 0.4, x, 0.008, z, "#7d6a3e r1", r=0.06, turn=[0, yaw, 0])]
    def put(u, v):
        return x + u * math.cos(turn) + v * math.sin(turn), z - u * math.sin(turn) + v * math.cos(turn)
    for i in range(420):
        face = dice.choice("tttfffbbb" + "lr")
        u, y, v = dice.uniform(-0.3, 0.3), dice.uniform(0.04, 0.33), dice.uniform(-0.17, 0.17)
        if face == "t":
            y = 0.349
        elif face in "fb":
            v = 0.2 if face == "f" else -0.2
        else:
            u = 0.345 if face == "r" else -0.345
        px, pz = put(u, v)
        lean = dice.uniform(-20, 20)
        size = (dice.uniform(0.07, 0.15), 0.006, 0.006) if face in "tfb" else (0.012, 0.006, 0.07)
        out.append(b(*size, px, y - 0.003, pz, dice.choice(("#b79a55 r1", "#9c8246 r1", "#c9ae6a r1", "#86703c r1")), turn=[0, yaw + (lean if face == "t" else 0), lean if face in "fb" else 0]))
    for u in (-0.17, 0.17):
        out.append(tube([[px, y, pz] for (px, pz), y in ((put(u, 0.21), 0.01), (put(u, 0.212), 0.35), (put(u, 0.18), 0.362), (put(u, -0.18), 0.362), (put(u, -0.212), 0.35), (put(u, -0.21), 0.01))], 0.006, ROPE, sides=5))
    return out


PROPS["rome_camp_picket"] = prop([*[cyl(0.08, 1.95, x, 0, -0.08, BARK) for x in (-1.32, 1.32)], rope([-1.32, 1.83, -0.03], [1.32, 1.83, -0.03], 0.17, 0.012), hit(2.7, 2.3, 0.12, 0, 0, -0.06), *bale(0.72, 0.42, 7), 
                                  *[b(0.012, 0.012, 0.3, 0.3 + 0.13 * k, 0.004, 0.75 + 0.04 * (k % 3), HAY, turn=[0, k * 50, 0]) for k in range(7)]], models=[cloth("screen"), model("wooden_bucket_01", -0.75, 0, 0.42, 20)], script="rome/camp_horses")
PROPS["rome_camp_saddles"] = prop([tube([[-0.75, 0.95, 0], [0.75, 0.95, 0]], 0.045, WOOD), *[tube([[x, 0, z], [x, 0.95, 0]], 0.03, WOOD, sides=6) for x in (-0.68, 0.68) for z in (-0.24, 0.24)], hit(1.5, 1.05, 0.4, 0, 0, 0),
                                   # Four-horned saddles over crimson and gray cloths
                                   *thing("saddle_crimson", -0.34, 0.95, 0), *thing("saddle_gray", 0.36, 0.95, 0)], script="rome/camp_remark")


# --- Where it all stands

def tent(id, kind, x, z, yaw=0, y=None, **k):
    """Something in Brutus's tent, from its middle."""
    return P(f"camp_{id}", kind, TX + x, TZ + z, yaw, y, **k)


def place():
    c = lambda id, kind, *a, **k: P(f"camp_{id}", f"rome_camp_{kind}" if f"rome_camp_{kind}" in PROPS else kind, *a, **k)
    props = [
        tent("great_tent", "rome_camp_great_tent", 0, 0), tent("flap", "rome_camp_flap", 0, 4.0), tent("rug", "rome_camp_rug", 0.2, 1.5),
        tent("quarrel", "rome_camp_quarrel", -2.05, 1.5), tent("stool_cassius", "rome_camp_stool", -2.05, 0.72), tent("stool_brutus", "rome_camp_stool", -2.05, 2.3, 180),
        tent("map", "rome_camp_map", 2.35, 1.5, -90), tent("book", "rome_camp_book", 1.0, -2.3), tent("gown", "rome_camp_gown", 0, -3.88), tent("lute", "rome_camp_lute", 3.0, -1.6, -90),
        tent("bed", "rome_camp_bed", -3.05, -2.45), tent("trunk", "rome_camp_trunk", -3.05, -0.75, 90), tent("cushions_1", "rome_camp_cushions", -0.95, -3.05, 90), tent("cushions_2", "rome_camp_cushions", 2.75, -3.35, -90),
        tent("armor", "rome_camp_armor", 3.3, 3.3, -120), tent("lamp_1", "rome_lamp_stand", -3.3, 0.35), tent("lamp_2", "rome_lamp_stand", 3.35, 0.25), tent("brazier", "rome_brazier", -3.05, 3.15),
        tent("wine", "rome_amphora", -3.35, 2.3, 0), tent("lamp_door", "rome_oil_lamp", 0.62, -2.42, 30, 0.72),
        paper("camp_seventy", TX + 1.95, TZ + 2.12, -80, 0.803, "rome_camp/seventy"), paper("camp_hundred", TX + 2.0, TZ + 0.85, -104, 0.803, "rome_camp/hundred"),
        paper("camp_pella", TX - 1.62, TZ + 1.62, 6, 0.744, "rome_camp/pella"),
        # The way in from the battlefield, the road, and the gate
        *[c(f"night_{id}", f"night_{id}", -8.17, (z0 + z1) / 2) for id, z0, z1, _, _ in NIGHTS],
        c("gateway_road", "gateway", -8.22, 3.0, -90), c("gateway_lane", "gateway", -8.22, 11.5, -90),
        *[c(f"stockade_east_{i}", "stockade_tall", -8.5, z, -90) for i, z in enumerate((-13.4, -10.4, -7.4, -4.4, -1.4))], c("stockade_east_5", "stockade_tall_short", -8.5, 0.72, -90),
        *[c(f"stockade_east_{6 + i}", "stockade_tall_short", -8.5, z, -90) for i, z in enumerate((5.3, 7.2, 9.1))], c("stockade_east_9", "stockade_tall_short", -8.5, 13.85, -90),
        *[c(f"stockade_west_{i}", "stockade_5", -19.55, z, 90) for i, z in enumerate((-12.35, -7.35, -1.0, 6.95, 12.2))], c("stockade_west_5", "stockade_2", -19.55, -3.9, 90),
        *[c(f"stockade_north_{i}", "stockade_5", x, -14.6, 0) for i, x in enumerate((-17.3, -12.3))], *[c(f"stockade_south_{i}", "stockade_5", x, 14.65, 180) for i, x in enumerate((-17.1, -12.1))],
        c("gate", "gate", -19.45, 3.0, 90, prompt="Try the gate", lines="The gate is barred until morning.", sound_name="rome_camp_knock_shield"),
        c("road_1", "road", -11.0, 3.0), c("road_2", "road", -16.4, 3.0, 180), c("path", "path", TX, -0.65, 90),
        c("puddle_1", "puddle_2", -12.6, 0.4, 10), c("puddle_2", "puddle_0", -17.2, 1.1, 80), c("puddle_3", "puddle_0", -14.2, 5.6, 20), c("puddle_4", "puddle_1", -9.9, -5.6, 0), c("puddle_5", "puddle_1", -13.0, 10.6, 50),
        # Before the tent
        c("guard_1", "guard", TX - 2.3, -4.72, -4), c("guard_2", "guard", TX + 2.3, -4.72, 3, answer="calls"),
        c("eagle", "eagle", TX - 3.35, -4.5, 8), c("vexillum", "vexillum", TX + 3.3, -4.55, -8), c("stack_1", "stack", -11.3, -3.1, 20), c("stack_2", "stack", -16.7, 5.0 - 0.15, 50),
        c("brazier_gate", "rome_brazier", -17.6, -0.9),
        # The yard
        c("drill", "drill", -18.1, 7.92, 90),
        c("watch", "watch", -18.95, 0.1, 90), c("cornu", "cornu", -18.55, -2.7, 90),
        c("post_1", "post", -18.55, 1.25, 90, number=1), c("post_2", "post", -14.3, 12.0, 180, number=2), c("post_3", "post", -8.95, 9.75, -90, number=3), c("post_4", "post", -10.2, -11.7, 90, number=4),
        paper("camp_orders", -18.82, -0.22, 90, 1.36, "rome_camp/orders", standing=True),
        # The fire
        c("pot", "pot", -11.2, 7.1, 20), c("larder", "larder", -9.35, 7.35, -90), c("log_1", "log", -12.75, 6.7, 84), c("log_2", "log", -11.6, 8.75, 172), c("log_3", "log", -10.9, 5.5, -6), c("wood", "wood", -8.95, 5.95, 90),
        c("dice", "dice", -10.15, 9.35, 0), c("dice_stool", "stool", -10.2, 10.05, 180), c("whetstone", "whetstone", -12.95, 5.1, -90),
        # The soldiers' tents
        c("tent_open", "tent_open", -12.3, 12.8, 180), c("tent_shut", "tent_shut", -16.4, 12.8, 180), c("cot", "cot", -11.25, 13.1, 180), c("wax", "wax", -13.35, 13.65, 90), c("wax_lamp", "rome_oil_lamp", -13.45, 13.95, 90, 0.48),
        c("baggage_1", "baggage", -9.4, 13.9, -90), c("baggage_2", "heap_square", -18.8, 13.7, 20), c("baggage_3", "heap_long", -19.0, -5.4, 100), c("baggage_4", "heap_square", -19.1, -10.0, 60),
        paper("camp_kit", -9.35, 13.55, -100, 0.62, "rome_camp/tag"),
        # Pay, the surgeon and the horses
        c("awning_pay", "awning", -8.62, -1.6, -90), c("pay", "pay", -9.45, -1.6, -90), c("chest", "chest", -9.3, -0.3, -90, prompt="Look in the pay chest", lines="There are only three coins in the chest.|The lock is new.", sound_name="rome_camp_coin"),
        paper("camp_refusal", -9.67, -2.3, -96, 0.815, "rome_camp/refusal"),
        c("awning_surgeon", "awning", -8.62, -6.9, -90), c("surgeon", "surgeon", -9.05, -6.9, -90), paper("camp_surgeon_note", -9.05, -7.47, -84, 0.824, "rome_camp/surgeon"),
        c("picket", "picket", -9.6, -13.0, 0), c("saddles", "saddles", -8.98, -9.7, -90, prompt="Pat the saddle", lines="The saddle has four horns and no stirrups.|The girth is worn.", sound_name="rome_camp_leather"),
    ]
    lights = [
        glow("camp_tent_quarrel", TX - 1.9, TZ + 1.4, 1.75, 0.85, 4.2), glow("camp_tent_map", TX + 2.2, TZ + 0.7, 1.9, 0.8, 4.2), glow("camp_tent_book", TX + 0.9, TZ - 2.2, 1.5, 0.6, 3.6), glow("camp_tent_bed", TX - 2.8, TZ - 1.0, 1.7, 0.5, 3.6),
        glow("camp_porch", TX, -4.0, 2.0, 0.5, 5), glow("camp_gate", -17.7, -0.4, 1.7, 0.65, 5.5), glow("camp_road", -12.6, 2.6, 2.6, 0.25, 6), glow("camp_road_in", -9.0, 3.0, 2.6, 0.55, 5),
        glow("camp_drill_1", -15.6, 7.0, 2.7, 0.45, 6), glow("camp_drill_2", -15.6, 10.4, 2.7, 0.35, 5), glow("camp_fire", -11.2, 7.1, 1.35, 1.2, 6.5, "#ff8f42"), glow("camp_lane", -9.0, 11.5, 2.6, 0.5, 5),
        glow("camp_soldiers", -12.6, 13.2, 1.5, 0.6, 3.2), glow("camp_pay", -9.7, -1.6, 2.0, 0.85, 4.5), glow("camp_surgeon", -9.4, -6.9, 1.9, 0.85, 4.5), glow("camp_picket", -9.7, -11.2, 2.0, 0.7, 4.5),
        Lt("camp_moon", -14, -0.6, 3.6, (0.2, 0.2), 0.7, 10, MOON, panel=False), Lt("camp_moon_south", -16, 9, 3.6, (0.2, 0.2), 0.7, 10, MOON, panel=False),
    ]
    props += [torch(f"camp_torch_{i}", x, z, yaw, 2.0) for i, (x, z, yaw) in enumerate(((-8.36, 1.55, -90), (-8.36, 4.45, -90), (-8.36, 10.05, -90), (-8.36, 12.95, -90)))]
    for q in props:
        if q["id"] == "camp_drill":
            q["y"] = 0
    return {"rooms": on(ON, room("camp_yard", [-20, -15, -8, 15], EARTH, SKY, 3.75)), "props": on(ON, *props), "lights": on(ON, *lights)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 33, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def using(name, prop_, path="Station"):
    return {"name": name, "level": 33, "at": [-14, 1.67, 2], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{prop_}/{path}", "use": True}


VIEWS = [
    view("road", -8.6, 3.0, 90), view("yard", -9.4, 4.6, 40, 0), view("tent_front", TX + 0.4, 0.4, 0, 3), view("tent_door", TX + 0.3, TZ + 3.2, 20, -4), view("tent_back", TX + 0.9, TZ - 3.0, 195, -6), view("tent_east", TX - 1.4, TZ + 0.2, -75, -8), view("tent_bed", TX + 1.3, TZ + 0.4, 55, -12),
    view("fire", -13.9, 9.9, -40, -12), view("lane", -9.0, 11.4, 100, 0), view("drill", -13.2, 8.4, 90, -4), view("gate", -15.4, 1.4, 78, -2), view("soldier", -12.4, 11.2, 190, -12), view("soldier_in", -12.3, 12.2, 200, -22), view("pay", -11.6, -1.4, -90, -12), view("surgeon", -10.2, -5.0, -25, -10),
    view("horses", -9.7, -9.9, 2, -6), view("larder", -10.5, 6.6, -120, -25),
    using("quarrel", "CampQuarrel"), using("map", "CampMap"), using("book", "CampBook"), using("lute", "CampLute"), using("drill_use", "CampDrill"), using("cornu", "CampCornu"), using("dice", "CampDice"), using("whetstone", "CampWhetstone"), using("wax", "CampWax"), using("pay_use", "CampPay"), using("watch", "CampWatch"),
    view("surgeon_close", -9.75, -6.9, -90, -45), view("gown", TX + 0.5, TZ - 2.2, 15, -10),
]
