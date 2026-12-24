"""The Tiber by night, and the triumphal way on the feast of Lupercal: act one, scene two.

Level 31, the north room and everything east of the elevator. The still parts are here; what
moves is in game/props/rome/tiber_*.gd, and the cloth, carving, leaves and boat come from
tools/rome/tiber_models.py.
"""
import random

from rome_kit import *

NORTH, EAST = [-8, -15, 8, -5], [8, -15, 20, 15]
EDGE, FOOT, DROP = -10.0, -11.7, 0.58 # The quay's edge, and the slope down to the river bed.
dice = random.Random(44)
GLB = "res://art/models/rome_tiber_{0}/rome_tiber_{0}.glb"
SOFT = "#7c1a20 r1"
SEASHADE = "#3a3f36 r0.95"


def glb(name, x=0, y=0, z=0, turn=(0, 0, 0), scale=None):
    return {"scene": GLB.format(name), "at": [rn(x), rn(y), rn(z)], **({"turn": list(turn)} if any(turn) else {}), **({"scale": scale} if scale else {})}


def figure(name, x=0, y=0, z=0, turn=(0, 0, 0)):
    return {"scene": f"res://art/models/rome_{name}/rome_{name}.glb", "at": [rn(x), rn(y), rn(z)], **({"turn": list(turn)} if any(turn) else {})}


def W(id, kind, x, z, yaw=0, y=0.0, **k):
    """A prop by its height above the quay, wherever the ground slopes away under it."""
    down = DROP * min(max((EDGE - z) / (EDGE - FOOT), 0), 1)
    return P(id, kind, x, z, yaw, y + down, **k)


def rope(points, sag=0.12, r=0.014, mat="#8c7650 r1"):
    """Rope from post to post, hanging a little."""
    line = []
    for a, c in zip(points, points[1:]):
        line += [[a[k] + (c[k] - a[k]) * i / 6 - (sag * 4 * i / 6 * (1 - i / 6) if k == 1 else 0) for k in range(3)] for i in range(6)]
    return tube(line + [list(points[-1])], r, mat, sides=6)


PROPS = {}

# --- The quay. Its origin is at the quay's edge in the middle of the room, and the river is toward -Z.

def quay():
    parts = [s(10.7, 0.75, 0.42, -2.65, -0.75, -0.19, BLOCKS), b(0.42, 0.75, 1.0, 2.49, -0.75, -0.4, BLOCKS, solid=True)]
    # The edge: worn blocks, each a little out of line.
    x = -7.95
    while x < 2.55:
        w = min(dice.uniform(0.7, 1.05), 2.65 - x)
        parts.append(b(w - 0.012, 0.07, 0.52, x + w / 2, dice.uniform(-0.008, 0.012), -0.16 + dice.uniform(-0.015, 0.015), CARVED, r=0.018))
        x += w
    # A low wall along it, with gaps for the steps of the jetty and the boat's rope.
    for x0, x1 in ((-7.95, -7.05), (-5.05, -3.85), (-1.95, 2.0)):
        n = max(1, round((x1 - x0) / 0.95))
        for i in range(n):
            w = (x1 - x0) / n
            parts.append(s(w - 0.008, 0.36, 0.3, x0 + w * (i + 0.5), 0.06, -0.2, MARBLE))
            parts.append(b(w - 0.02, 0.075, 0.37, x0 + w * (i + 0.5), 0.40, -0.2 + dice.uniform(-0.01, 0.01), CARVED, r=0.02, solid=True))
    # Where the boat lies there is only a chain between bollards.
    for x in (-7.0, -5.1):
        parts += [lathe([[0.13, 0], [0.13, 0.06], [0.10, 0.10], [0.09, 0.40], [0.14, 0.45], [0.145, 0.52], [0.10, 0.58], [0, 0.6]], x, 0.05, -0.12, IRON, sides=14, solid=True)]
    parts += [rope([[-7.0, 0.47, -0.12], [-6.05, 0.45, -0.10], [-5.1, 0.47, -0.12]], 0.05, 0.018, IRON), hit(1.9, 0.9, 0.1, -6.05, 0, -0.15)]
    # Mooring rings on the face, and weed below them.
    for x in (-7.4, -4.4, -1.2, 0.9):
        parts += [tube([[0.075 * math.sin(a), 0.075 * math.cos(a), 0] for a in [math.tau * i / 12 for i in range(13)]], 0.012, IRON, x=x, y=-0.14, z=-0.42, sides=6)]
    for i in range(26):
        x = dice.uniform(-7.8, 2.5)
        parts.append(b(dice.uniform(0.1, 0.4), dice.uniform(0.04, 0.12), 0.012, x, -0.30, -0.406, "#26301c r1"))
    # The end pier, with a lamp on it.
    parts += [s(0.62, 0.62, 0.62, 2.45, 0.0, -0.15, MARBLE), b(0.72, 0.09, 0.72, 2.45, 0.60, -0.15, CARVED, r=0.02), b(0.7, 0.1, 0.7, 2.45, 0, -0.15, CARVED, r=0.02)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.475, -0.2], "size": [0.8, 0.5, 0.4], "yaw": 180} for x in (-4.45, 1.35)])


PROPS["rome_tiber_quay"] = quay()

# The jetty runs from the quay out over the water. Its origin is at its far end.
LONG = 1.75
PROPS["rome_tiber_jetty"] = prop([
    s(1.5, 0.05, LONG, 0, -0.05, LONG / 2 - 0.35, "none"),
    *[b(1.5 + dice.uniform(-0.03, 0.04), 0.045, 0.165, dice.uniform(-0.015, 0.015), -0.045 + dice.uniform(-0.003, 0.003), -0.26 + i * 0.175, ("#5d4430 r0.85", "#4f3a2a r0.85", "#6a4f38 r0.85")[i % 3], turn=[0, dice.uniform(-0.8, 0.8), 0]) for i in range(10)],
    *[b(0.1, 0.1, LONG, x, -0.145, LONG / 2 - 0.35, DARKWOOD) for x in (-0.6, 0.6)],
    *[cyl(0.15, h, x, -0.7, z, DARKWOOD, solid=True) for x, z, h in ((-0.70, -0.27, 1.75), (0.70, -0.27, 1.55), (-0.70, 0.95, 1.5), (0.70, 0.95, 1.6))],
    *[b(0.17, 0.05, 0.17, x, y, z, "#33291f r1", r=0.02) for x, y, z in ((0.70, 0.84, -0.27), (-0.70, 0.78, 0.95), (0.70, 0.88, 0.95))],
    rope([[0.70, 0.72, -0.27], [0.70, 0.72, 0.95]]), rope([[-0.70, 0.70, 0.95], [-0.70, 0.70, -0.27], [0.0, 0.62, -0.30], [0.70, 0.72, -0.27]], 0.07),
    hit(0.06, 0.9, 1.4, -0.72, 0, 0.35), hit(0.06, 0.9, 1.4, 0.72, 0, 0.35), hit(1.4, 0.9, 0.06, 0, 0, -0.33),
    # Clothes somebody took off to swim, folded. The wager was "accoutred as I was".
    b(0.30, 0.05, 0.22, 0.47, 0.005, 0.72, "#b9b09a r1", r=0.02, turn=[0, 12, 0]), b(0.27, 0.04, 0.2, 0.47, 0.055, 0.72, "#8d8371 r1", r=0.018, turn=[0, 4, 0]),
    *[b(0.085, 0.02, 0.23, 0.40 + 0.11 * i, 0.0, 0.42, "#5b3a22 r0.9", r=0.008, turn=[0, 8 - 14 * i, 0]) for i in (0, 1)],
], script="rome/tiber_swim", merge=True)

PROPS["rome_tiber_river"] = prop([], script="rome/tiber_river")
PROPS["rome_tiber_boat"] = prop([hit(1.1, 0.4, 2.7, 0, -0.1, 0)], script="rome/tiber_boat")
PROPS["rome_tiber_pebbles"] = prop([sph(w, h, d, x, y, z, c, sides=10) for w, h, d, x, y, z, c in [
    (dice.uniform(0.06, 0.13), dice.uniform(0.025, 0.05), dice.uniform(0.05, 0.10), r * math.cos(a), max(0, 0.14 * (1 - r / 0.32)) , r * 0.8 * math.sin(a), dice.choice(("#6f7378 r0.6", "#7d786c r0.6", "#565b61 r0.55", "#8b7f70 r0.65")))
    for r, a in [(dice.uniform(0, 0.36) ** 0.9, dice.uniform(0, math.tau)) for _ in range(64)]]], script="rome/tiber_pebbles", merge=True)
PROPS["rome_tiber_fishing"] = prop([
    cyl(0.035, 0.72, 0.02, 0, -0.02, DARKWOOD), tube([[-0.05, 0.80, -0.02], [0.02, 0.70, -0.02], [0.09, 0.80, -0.02]], 0.014, DARKWOOD),
    cyl(0.035, 0.6, 0.02, 0, 0.45, DARKWOOD), tube([[-0.04, 0.63, 0.45], [0.02, 0.55, 0.45], [0.08, 0.63, 0.45]], 0.012, DARKWOOD),
], models=[model("wooden_bucket_01", x=0.42, z=0.38, scale=0.8)], script="rome/tiber_fishing", merge=True)


def worn(wide, seed, depth, x, top, z, mat, share=1.0, turn=0):
    """A worn flat stone, lying down, with its top at a height."""
    pick = random.Random(seed)
    out = [[math.cos(math.tau * i / 9) * wide / 2 * share * pick.uniform(0.86, 1.05), math.sin(math.tau * i / 9) * wide * 0.46 * share * pick.uniform(0.86, 1.05)] for i in range(9)]
    high = max(q for _, q in out)
    return prism(out, depth, x, top - depth / 2 - high / 2, z + high / 2, mat, turn=[90, 0, 0])


def stones():
    """Stones from the slipway to the islet. The origin is by the first one, at the quay's height."""
    parts = []
    for i, (x, z, w) in enumerate(((0.05, 0.62, 0.70), (0, 0, 0.72), (0.12, -0.66, 0.66), (-0.02, -1.28, 0.7))):
        parts += [worn(w, 7 + i, 0.55, x, -0.12, z, BLOCKS), worn(w, 7 + i, 0.05, x, -0.09, z, CARVED, 0.93)]
    return parts


PROPS["rome_tiber_altar"] = prop([
    # A stone in the water with Father Tiber on it, veiled like everyone, and a ledge for offerings.
    s(2.5, 0.62, 1.5, 0, -0.62, 0, BLOCKS), b(2.62, 0.08, 1.62, 0, -0.07, 0, CARVED, r=0.025), s(0.95, 0.40, 0.8, -0.62, 0.0, -0.25, MARBLE), b(1.05, 0.06, 0.9, -0.62, 0.38, -0.25, CARVED, r=0.02),
    hit(0.6, 1.3, 0.6, -0.62, 0.42, -0.25), s(1.05, 0.78, 0.34, 0.55, 0, -0.36, MARBLE), b(1.15, 0.06, 0.42, 0.55, 0.78, -0.36, CARVED, r=0.02),
    # Fluting on the ledge
    *[b(0.05, 0.5, 0.02, 0.15 + i * 0.1, 0.14, -0.185, CARVED, r=0.008) for i in range(9)],
    # The river's height, cut in a slab that goes down into it
    s(0.26, 2.1, 0.12, 1.47, -0.62, 0.48, CARVED, r=0.02), *[b(0.12 if i % 5 else 0.17, 0.007, 0.006, 1.47, -0.262 + 0.09 + i * 0.032, 0.541, "#5b2119 r0.6") for i in range(6)],
], models=[figure("seated", -0.62, 0.44, -0.25)], script="rome/tiber_altar", merge=True)
PROPS["rome_tiber_tears"] = prop([], script="rome/tiber_tears")
PROPS["rome_tiber_stones"] = prop(stones() + [
    # What is walked on: one flat way over all of them.
    hit(0.66, 0.05, 2.95, 0.02, -0.14, -0.15)], merge=True)
PROPS["rome_tiber_reeds"] = prop([], models=[glb("reeds", 0, 0, 0), glb("reeds", 0.45, -0.03, 0.12, (0, 130, 0), 0.8)])


# --- The far bank: painted boards, as in a playhouse, with small lamps behind their windows.

def far_bank():
    parts = [s(15.9, 1.0, 0.5, 0, -0.62, 0, BLOCKS), b(15.9, 0.06, 0.56, 0, 0.36, 0.0, CARVED)]
    pick = random.Random(8)

    def flat(out, z, mat):
        parts.append(prism(out, 0.03, 0, 0.4, z, mat))

    for row, (z, mat, low, high) in enumerate(((-0.14, "#23273a r1", 0.75, 1.5), (0.04, "#17181f r1", 0.35, 0.9))):
        x = -7.9
        while x < 7.8:
            w = min(pick.uniform(0.7, 1.5), 7.9 - x)
            if w < 0.3:
                break
            h, kind = pick.uniform(low, high), pick.random()
            if kind < 0.25: # A temple
                parts.append(prism([[-w / 2, 0], [w / 2, 0], [w / 2, h * 0.7], [w / 2 + 0.05, h * 0.72], [0, h * 0.72 + w * 0.22], [-w / 2 - 0.05, h * 0.72], [-w / 2, h * 0.7]], 0.03, x + w / 2, 0.4, z, mat))
                n = max(3, int(w / 0.2))
                parts.append(b(w * 0.86, h * 0.44, 0.006, x + w / 2, 0.42 + h * 0.12, z + 0.013, "#c96a24 g0.32"))
                parts += [b(0.05, h * 0.46, 0.012, x + w * 0.07 + (i + 0.5) * w * 0.86 / n, 0.42 + h * 0.11, z + 0.017, mat) for i in range(n)]
            elif kind < 0.38: # A dome
                parts.append(prism([[-w / 2, 0], [w / 2, 0], [w / 2, h * 0.6], *[[math.cos(math.pi * i / 10) * w * 0.4, h * 0.6 + math.sin(math.pi * i / 10) * w * 0.36] for i in range(11)], [-w / 2, h * 0.6]], 0.03, x + w / 2, 0.4, z, mat))
                parts.append(b(0.05, 0.09, 0.006, x + w / 2, 0.42 + h * 0.3, z + 0.014, "#ff9a3c g1.1"))
            else:
                out = [[-w / 2, 0], [w / 2, 0], [w / 2, h], [w * 0.1, h + w * 0.13], [-w / 2, h]]
                if kind > 0.7: # Chimneys. Shakespeare's Rome has them.
                    out = out[:3] + [[w * 0.36, h + 0.02], [w * 0.36, h + 0.2], [w * 0.24, h + 0.2], [w * 0.24, h + 0.06]] + out[3:]
                parts.append(prism(out, 0.03, x + w / 2, 0.4, z, mat))
                for i in range(int(w / 0.19)):
                    for j in range(int(h / 0.23)):
                        if pick.random() < 0.33:
                            parts.append(b(0.045, 0.07, 0.006, x + 0.12 + i * 0.19, 0.5 + j * 0.23, z + 0.014, pick.choice(("#ff9a3c g1.2", "#ffb45e g0.9", "#e2762a g0.8"))))
            x += w + pick.choice((0, 0, 0.06))
    # Braces, for whoever looks round the end: it is only scenery.
    parts += [b(0.04, 0.9, 0.04, x, 0.4, -0.22, WOOD, turn=[-12, 0, 0]) for x in (-7.2, -3.1, 1.4, 5.6)]
    # Torches on the bank, and steps at yonder point.
    for x in (-6.4, -4.2, -2.0, 0.3, 2.4, 6.6):
        parts += [cyl(0.02, 0.16, x, 0.4, 0.2, IRON), sph(0.045, 0.075, 0.045, x, 0.55, 0.2, "#ffab4a g3", sides=8)]
    parts += [b(1.0 - i * 0.18, 0.1, 0.16, 4.2, 0.02 - i * 0.0 + i * 0.1, 0.44 - i * 0.10, CARVED) for i in range(4)]
    return parts


PROPS["rome_tiber_far_bank"] = prop(far_bank(), merge=True)
PROPS["rome_tiber_point"] = prop([lathe([[0.02, 0], [0.02, 0.5], [0.10, 0.6], [0.12, 0.68], [0.10, 0.68], [0, 0.6]], 0, 0, 0, IRON, sides=12)], script="rome/rome_flame")
PROPS["rome_tiber_side"] = prop([s(0.16, 0.86, 5.0, 0, -0.66, 0, BLOCKS), b(0.2, 0.06, 5.0, 0, 0.2, 0, CARVED)]) # Closes the river's ends below the walls.


# --- The landward side of the quay

def boathouse():
    """A lean-to against the wall behind the quay: posts, a tiled roof, nets and gear. Its back is at z = 0."""
    parts = []
    for x in (-2.35, 0, 2.35):
        parts += [s(0.15, 2.35, 0.15, x, 0, 1.62, DARKWOOD), b(0.1, 0.1, 1.9, x, 2.63, 0.8, DARKWOOD, turn=[14, 0, 0]), b(0.07, 0.6, 0.07, x + 0.18, 1.95, 1.62, DARKWOOD, turn=[0, 0, -40])]
    parts += [b(5.0, 0.14, 0.13, 0, 2.33, 1.62, DARKWOOD), b(5.3, 0.05, 2.1, 0, 2.72, 0.85, ROOF, turn=[14, 0, 0])]
    parts += [lathe([[0.055, 0], [0.055, 2.08]], -2.52 + i * 0.36, 1.78, 0.86, "#93512f r0.9", sides=8, turn=[104, 0, 0]) for i in range(15)]
    parts += [b(5.0, 1.0, 0.03, 0, 1.0, 0.02, "#4a3524 r0.9"), b(5.0, 0.07, 0.06, 0, 1.96, 0.05, DARKWOOD), b(5.0, 0.07, 0.06, 0, 0.98, 0.05, DARKWOOD)]
    # Oars on pegs, and nets hung to dry.
    for i, y in enumerate((1.62, 1.44)):
        parts += [tube([[-2.2, y, 0.12], [-0.45, y + 0.02, 0.12]], 0.018, WOOD), b(0.42, 0.13, 0.02, -0.3, y - 0.045, 0.12, WOOD, r=0.008), *[tube([[x, y - 0.03, 0.05], [x, y - 0.03, 0.17]], 0.012, IRON, sides=5) for x in (-1.9, -0.8)]]
    for k in range(9): # Net: hanging lines and the sagging ones across them
        x = 0.35 + k * 0.23
        parts.append(tube([[x, 2.30, 1.52], [x + 0.03 * math.sin(k), 1.75, 1.46], [x + 0.02, 1.18 + 0.14 * math.sin(k * 0.9), 1.50]], 0.004, "#8c7b58 r1", sides=4))
    for j in range(7):
        parts.append(tube([[0.35 + i * 0.23, 2.22 - j * 0.15 - 0.05 * math.sin(i * 0.9 + j) * j * 0.4, 1.50 - 0.03 * math.sin(i)] for i in range(9)], 0.004, "#8c7b58 r1", sides=4))
    parts += [sph(0.075, 0.075, 0.075, 0.45 + k * 0.42, 1.10 + 0.05 * math.sin(k * 2), 1.50, "#a88454 r0.9", sides=8) for k in range(5)]
    # A bench with a pot of tar, and coils of rope.
    parts += [s(1.9, 0.06, 0.46, 1.1, 0.42, 0.34, WOOD, r=0.012), *[s(0.08, 0.42, 0.4, x, 0, 0.34, WOOD) for x in (0.3, 1.9)], cyl(0.2, 0.2, 1.75, 0.48, 0.3, IRON), cyl(0.17, 0.01, 1.75, 0.675, 0.3, "#0b0a0a r0.2")]
    for x, z, n in ((-1.75, 0.55, 5), (-1.15, 0.42, 3)):
        parts += [tube([[(0.20 - 0.012 * k) * math.cos(a), 0.02 + k * 0.034, (0.20 - 0.012 * k) * math.sin(a)] for a in [math.tau * i / 14 for i in range(15)]], 0.018, "#8c7650 r1", x=x, z=z, sides=6) for k in range(n)]
    parts += [hit(0.5, 0.25, 0.5, -1.75, 0, 0.55)]
    return prop(parts, merge=True, models=[model("wicker_basket_01", x=0.75, y=0.48, z=0.32, yaw=15)], seats=[{"at": [1.25, 0.48, 0.36], "size": [0.7, 0.6, 0.45]}])


PROPS["rome_tiber_boathouse"] = boathouse()
PROPS["rome_tiber_cargo"] = prop([
    # Grain for the city: sacks, a crane's hook and barrels.
    *[lathe([[0, 0], [0.27, 0], [0.29, 0.06], [0.28, 0.5], [0.29, 0.56], [0.27, 0.62], [0, 0.62]], x, y, z, "#5f4429 r0.8", sides=16, solid=True) for x, y, z in ((-0.95, 0, -0.35), (-0.35, 0, -0.38), (-0.65, 0.62, -0.36))],
    *[lathe([[r, 0], [r, 0.035]], x, y + h, z, IRON, sides=16) for x, y, z in ((-0.95, 0, -0.35), (-0.35, 0, -0.38), (-0.65, 0.62, -0.36)) for h, r in ((0.09, 0.292), (0.5, 0.294))],
    *[b(0.62, 0.24, 0.4, x, y, z, c, r=0.1, turn=[0, t, 0], solid=True) for x, y, z, c, t in ((0.55, 0, -0.32, "#a08a63 r1", 4), (0.6, 0.23, -0.34, "#95805a r1", -6), (0.5, 0.45, -0.32, "#a8926a r1", 9), (0.75, 0, 0.12, "#95805a r1", 24))],
], models=[model("wooden_crate_01", x=1.35, z=-0.35, yaw=8)], merge=True)
PROPS["rome_tiber_lamp_post"] = prop([
    cyl(0.09, 2.3, 0, 0, 0, DARKWOOD, solid=True), b(0.24, 0.12, 0.24, 0, 0, 0, CARVED, r=0.02), tube([[0, 2.12, 0], [0, 2.32, 0.16], [0, 2.30, 0.36]], 0.018, IRON), tube([[0, 2.30, 0.36], [0, 2.2, 0.36]], 0.006, IRON),
    lathe([[0, 0], [0.08, 0], [0.085, 0.02], [0, 0.02]], 0, 1.88, 0.36, BRONZE, sides=8), lathe([[0.1, 0], [0.05, 0.08], [0.02, 0.1]], 0, 2.12, 0.36, BRONZE, sides=8),
    *[b(0.01, 0.24, 0.01, 0.07 * math.cos(a), 1.89, 0.36 + 0.07 * math.sin(a), BRONZE) for a in (0.8, 2.4, 3.9, 5.5)], sph(0.05, 0.1, 0.05, 0, 1.92, 0.36, "#ffb050 g3", sides=8)], merge=True)
PROPS["rome_tiber_notice"] = prop([s(0.1, 1.75, 0.08, 0, 0, 0, DARKWOOD), b(0.62, 0.5, 0.035, 0, 1.12, 0.05, WOOD, r=0.01), *[sph(0.02, 0.02, 0.02, x, y, 0.07, IRON, sides=6) for x in (-0.27, 0.27) for y in (1.16, 1.56)]])


# --- The triumphal way

def curb(long):
    """A pale border along the road."""
    return [b(0.2, 0.012, long / n - 0.02, 0, 0, -long / 2 + (i + 0.5) * long / n, CARVED) for n in (round(long / 0.8),) for i in range(n)]


PROPS["rome_tiber_curb"] = prop(curb(16.0), merge=True)


ARCH_PIER = 1.9 # From the middle of the arch to the middle of a pier.


def arch():
    """The arch. Its passage is 2.4 m wide, and it is 5.2 m across and 1.5 m deep."""
    wide, deep, way, high = 5.2, 1.5, 2.4, 3.66
    pier = (wide - way) / 2
    parts = []
    for side in (-1, 1):
        x = side * (way + pier) / 2
        parts += [s(pier, 2.15, deep, x, 0, 0, MARBLE), b(pier + 0.12, 0.42, deep + 0.14, x, 0, 0, CARVED, r=0.02), b(pier + 0.08, 0.07, deep + 0.10, x, 0.42, 0, CARVED, r=0.02),
                  b(pier + 0.12, 0.10, deep + 0.12, x, 2.05, 0, CARVED, r=0.025), b(pier + 0.06, 0.05, deep + 0.06, x, 1.98, 0, CARVED)]
        for front in (-1, 1):
            z = front * deep / 2
            for dx in (-0.53, 0.53): # Half columns on both faces
                parts += [lathe([[0.12, 0], [0.12, 0.05], [0.095, 0.09], [0.09, 0.14], [0.08, 1.38], [0.095, 1.41], [0.13, 1.47], [0.13, 1.5], [0, 1.5]], x + dx, 0.5, z + front * 0.04, CARVED, sides=14)]
            parts += [b(0.78, 0.045, 0.05, x, 1.18, z + front * 0.03, CARVED), b(0.78, 0.045, 0.05, x, 1.86, z + front * 0.03, CARVED), b(0.72, 0.4, 0.03, x, 0.62, z + front * 0.012, "#a39a88 r0.7", r=0.01)]
    # The vault, and the wall above it, as one outline cut out in the middle.
    n, r, spring = 18, way / 2, 2.15
    rise = 0.80
    out = [[-wide / 2, spring], [-r, spring]] + [[-r * math.cos(math.pi * i / n), spring + rise * math.sin(math.pi * i / n)] for i in range(1, n)] + [[r, spring], [wide / 2, spring], [wide / 2, 3.12], [-wide / 2, 3.12]]
    parts += [prism([[x, y - spring] for x, y in out], deep, 0, spring, 0, MARBLE)]
    for i in range(13): # Voussoirs, with a lion's place at the top
        a = math.pi * (i + 0.5) / 13
        for front in (-1, 1):
            parts.append(b(0.27, 0.2, 0.05, -math.cos(a) * (r + 0.1), spring + math.sin(a) * (rise + 0.1) - 0.1, front * (deep / 2 + 0.018), CARVED, turn=[0, 0, 90 - math.degrees(math.atan2(math.sin(a) * r, math.cos(a) * rise)) if False else math.degrees(math.atan2(-math.cos(a) * rise, math.sin(a) * r)) * -1], r=0.012))
    parts += [hit(wide, 0.7, deep, 0, 3.0, 0), hit(0.5, 0.5, deep, -1.15, 2.4, 0), hit(0.5, 0.5, deep, 1.15, 2.4, 0),
              b(wide + 0.10, 0.06, deep + 0.10, 0, 3.10, 0, CARVED, r=0.015), b(wide + 0.02, 0.38, deep + 0.02, 0, 3.16, 0, MARBLE), b(wide + 0.20, 0.09, deep + 0.20, 0, 3.54, 0, CARVED, r=0.02), b(wide + 0.10, 0.05, deep + 0.1, 0, 3.49, 0, CARVED)]
    parts += [b(0.055, 0.045, 0.045, -2.5 + i * 0.125, 3.445, front * (deep / 2 + 0.035), CARVED) for i in range(41) for front in (-1, 1)] # Dentils
    for z in (-0.45, 0.0, 0.45): # Coffers in the vault
        for i in range(1, 8):
            a = math.pi * i / 8
            parts.append(sph(0.09, 0.09, 0.09, -math.cos(a) * (r - 0.02), spring + math.sin(a) * (rise - 0.02) - 0.045, z, "#a07a30 r0.4 m0.85", sides=8))
    models = []
    for side, names in ((-1, ("elephant", "trophy")), (1, ("galley", "wreath"))):
        for front, name in zip((1, -1), names):
            models.append(glb("relief_" + name, side * (way + pier) / 2, 1.23, front * (deep / 2 + 0.005), (0, 0 if front == 1 else 180, 0), 0.72))
    # Reliefs inside the passage, at eye height
    models += [glb("relief_trophy", -r + 0.004, 1.0, 0, (0, 90, 0)), glb("relief_galley", r - 0.004, 1.0, 0, (0, -90, 0)), glb("garland", 0, 3.10, deep / 2 + 0.12), glb("garland", 0, 3.10, -deep / 2 - 0.12)]
    return prop(parts, models=models, merge=True)


PROPS["rome_tiber_arch"] = arch()

for name, medal, high, hold in (("standing", [0.099, 1.366, 0.215], 0.5, None), ("orator", [-0.05, 1.353, 0.24], 0.5, None), ("seated", [0.122, 1.025, 0.33], 0.5, [0.9, 0.8, 0.8]), ("bust", [0.043, 0.183, 0.15], 1.15, [0.5, 0.5, 0.45])):
    w = 0.42 if name == "bust" else 1.3
    solid = hit(0.34, 0.55, 0.3, 0, high, 0) if name == "bust" else hit(0.7, 1.42 if name == "seated" else 1.8, 0.7, 0, high, 0)
    extra = [hit(0.8, 0.44, 0.62, 0, high, 0.0)] if name == "seated" else []
    what = model("marble_bust_01", y=high) if name == "bust" else figure(name, 0, high, 0)
    swag = [] if name == "bust" else [glb("garland", 0, 0.44, 0.68, (0, 0, 0), 0.42)]
    PROPS["rome_tiber_image_" + name] = prop(plinth(w, high, w) + [solid] + extra, models=[what] + swag, script="rome/tiber_image", merge=True)


def dais():
    """Three steps, a gilded chair, and cloth of state behind it. The front is +Z and nobody sits there."""
    parts = []
    for i in range(3):
        parts += [b(5.5 - i * 0.5, 0.12, 3.2 - i * 0.3, 0, i * 0.12, -i * 0.13 + 0.0, MARBLE, solid=True), b(5.54 - i * 0.5, 0.03, 3.23 - i * 0.3, 0, i * 0.12 + 0.09, -i * 0.13, CARVED, r=0.012)]
    # The steps are walked as a ramp.
    run, rise = 1.15, 0.36
    slope = math.degrees(math.atan2(rise, run))
    parts += [b(3.0, 0.05, math.hypot(run, rise), 0, rise / 2 - 0.05, 1.10 + run / 2, "none", turn=[slope, 0, 0], solid=True)]
    parts += [b(2.2, 0.008, 2.9, 0, 0.363, -0.27, SOFT), *[b(0.05, 0.010, 2.9, x, 0.363, -0.27, GOLD) for x in (-1.06, 1.06)]]
    # The chair: turned legs, lion heads on the arms, a high back with a wreath.
    y, z = 0.36, -1.0
    parts += [s(0.74, 0.09, 0.62, 0, y + 0.42, z, GOLD, r=0.02), b(0.62, 0.08, 0.52, 0, y + 0.50, z + 0.02, SOFT, r=0.035), b(0.74, 0.07, 0.62, 0, y + 0.08, z, GOLD, r=0.015)]
    for x in (-0.32, 0.32):
        for dz in (-0.26, 0.26):
            parts += [lathe([[0.045, 0], [0.05, 0.03], [0.025, 0.07], [0.04, 0.14], [0.042, 0.28], [0.022, 0.33], [0.045, 0.40], [0.045, 0.43]], x, y, z + dz, GOLD, sides=12)]
        parts += [b(0.075, 0.05, 0.54, x, y + 0.79, z + 0.02, GOLD, r=0.02), lathe([[0.03, 0], [0.02, 0.05], [0.032, 0.12], [0.02, 0.2], [0.03, 0.28]], x, y + 0.51, z + 0.25, GOLD, sides=10), hit(0.08, 0.35, 0.55, x, y + 0.5, z)]
        parts += [sph(0.085, 0.085, 0.085, x, y + 0.775, z + 0.30, GOLD, sides=12)]
        parts += [b(0.07, 0.98, 0.06, x, y + 0.5, z - 0.28, GOLD, r=0.02), sph(0.10, 0.12, 0.10, x, y + 1.47, z - 0.28, GOLD, sides=12)]
    parts += [b(0.6, 0.78, 0.03, 0, y + 0.60, z - 0.28, SOFT, r=0.012), prism([[-0.36, 0], [0.36, 0], [0.36, 0.08], [0.20, 0.13], [0.0, 0.24], [-0.20, 0.13], [-0.36, 0.08]], 0.05, 0, y + 1.38, z - 0.28, GOLD), hit(0.74, 1.1, 0.08, 0, y + 0.5, z - 0.29)]
    # The stand for the coronet
    parts += [*[tube([[0, 0.45, 0], [0.10 * math.cos(a), 0.26, 0.10 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.014, BRONZE, y=y, z=0.55) for a in (0.5, 2.6, 4.7)], lathe([[0.02, 0], [0.03, 0.05], [0.016, 0.1], [0.016, 0.34], [0.035, 0.40], [0.16, 0.43], [0.165, 0.45], [0, 0.45]], 0, y + 0.42, 0.55, BRONZE, sides=18),
              b(0.30, 0.09, 0.30, 0, y + 0.87, 0.55, SOFT, r=0.042), *[sph(0.035, 0.035, 0.035, x, y + 0.90, 0.55 + dz, GOLD, sides=8) for x in (-0.15, 0.15) for dz in (-0.15, 0.15)], hit(0.34, 0.95, 0.34, 0, y, 0.55)]
    # Cloth of state, hung in folds from a gilded rod, and a canopy over it
    parts += [tube([[-1.35, 3.22, -1.52], [1.35, 3.22, -1.52]], 0.025, GOLD), *[sph(0.10, 0.10, 0.10, x, 3.17, -1.52, GOLD, sides=10) for x in (-1.38, 1.38)]]
    parts += [lathe([[0.075, 0], [0.066, 1.4], [0.06, 2.80]], -1.2 + i * 0.1043, 0.40, -1.52, "rome_crimson", sides=8) for i in range(24)]
    parts += [b(2.5, 0.10, 0.02, 0, 0.42, -1.445, GOLD)]
    # Standards on both sides
    for x in (-1.95, 1.95):
        parts += [cyl(0.045, 2.75, x, y, -1.25, DARKWOOD), b(0.26, 0.1, 0.26, x, y, -1.25, BRONZE, r=0.02), b(0.56, 0.035, 0.035, x, y + 2.18, -1.25, GOLD), b(0.46, 0.52, 0.015, x, y + 1.66, -1.24, SOFT), b(0.46, 0.05, 0.02, x, y + 1.66, -1.24, GOLD),
                  *[lathe([[0.075, 0], [0.085, 0.02], [0.075, 0.04]], x, y + h, -1.25, GOLD, sides=14) for h in (2.30, 2.40)], sph(0.10, 0.16, 0.12, x, y + 2.62, -1.25, GOLD, sides=10),
                  *[prism([[0, 0.02], [side * 0.10, 0.12], [side * 0.27, 0.20], [side * 0.24, 0.08], [side * 0.15, -0.01], [0, -0.03]], 0.03, x, y + 2.70, -1.25, GOLD) for side in (-1, 1)], sph(0.05, 0.06, 0.08, x, y + 2.78, -1.22, GOLD, sides=8), hit(0.2, 2.6, 0.2, x, y, -1.25)]
    return prop(parts, script="rome/tiber_crown", merge=True, models=[glb("garland", 0, 3.22, -1.44, (0, 0, 0))])


PROPS["rome_tiber_dais"] = dais()
PROPS["rome_tiber_letters_plate"] = prop([b(1.0, 0.16, 0.02, 0, 0, 0.01, CARVED)])
# A hurdle, to keep the crowd back. There are cushions of straw and a forgotten rattle.
PROPS["rome_tiber_hurdle"] = prop([*[cyl(0.05, 0.98, x, 0, 0, DARKWOOD, solid=True) for x in (-0.68, 0, 0.68)], *[tube([[x, 0.12 + j * 0.075, 0.035 * (1 if (round(x / 0.17) + j) % 2 else -1)] for x in [-0.8 + 0.17 * i for i in range(10)]], 0.017, ("#7a6240 r1", "#6b5436 r1", "#85704c r1")[j % 3], sides=5) for j in range(10)], hit(1.6, 0.95, 0.09, 0, 0, 0)], merge=True)

PROPS["rome_tiber_chariot"] = prop([
    # The floor of the car, its curved front, and the pole
    s(1.12, 0.06, 0.95, 0, 0.60, 0.05, WOOD, r=0.015), b(1.75, 0.09, 0.09, 0, 0.575, 0.0, IRON),
    *[b(0.225, 0.80 - 0.16 * abs(math.sin(a)) ** 2.0, 0.035, 0.56 * math.sin(a), 0.62, 0.02 - 0.46 * math.cos(a), "#6b1c1c r0.55", turn=[0, -math.degrees(a), 0], r=0.012, solid=True) for a in [math.radians(-80 + i * 20) for i in range(9)]],
    tube([[0.58 * math.sin(a), 1.44 - 0.17 * abs(math.sin(a)) ** 2.0, 0.02 - 0.48 * math.cos(a)] for a in [math.radians(-88 + i * 8.8) for i in range(21)]], 0.024, GOLD),
    tube([[0.585 * math.sin(a), 0.68, 0.02 - 0.485 * math.cos(a)] for a in [math.radians(-88 + i * 8.8) for i in range(21)]], 0.014, GOLD),
    *[sph(0.10, 0.10, 0.05, 0.585 * math.sin(a), 0.98, 0.02 - 0.485 * math.cos(a), GOLD, sides=10) for a in [math.radians(-60 + 24 * i) for i in range(6)]],
    *[b(0.045, 0.55, 0.3, x, 0.64, 0.30, "#6b1c1c r0.55", solid=True, r=0.012) for x in (-0.57, 0.57)],
    *[tube([[x, 1.27, 0.03], [x, 1.22, 0.30], [x, 1.0, 0.46], [x, 0.66, 0.50]], 0.02, GOLD) for x in (-0.575, 0.575)],
    tube([[0, 0.62, 0.0], [0, 0.66, -0.8], [0, 0.86, -1.7], [0, 0.98, -2.2]], 0.04, DARKWOOD), tube([[-0.62, 1.0, -2.02], [-0.42, 1.10, -2.04], [-0.2, 1.02, -2.05], [0, 1.0, -2.05], [0.2, 1.02, -2.05], [0.42, 1.10, -2.04], [0.62, 1.0, -2.02]], 0.032, DARKWOOD), hit(0.2, 0.9, 1.7, 0, 0.2, -1.3),
    # Up on blocks: the wheels touch nothing
    *[s(0.34, 0.22, 0.5, x, 0, 0.02, TIMBER) for x in (-0.36, 0.36)], *[s(0.3, 0.36, 0.34, x, 0.22, 0.02, TIMBER) for x in (-0.36, 0.36)],
    # A step at the back
    s(0.7, 0.3, 0.3, 0, 0, 0.78, WOOD, r=0.012),
    # The team: two heads on posts, with collars and a manger
    *[cyl(0.11, 1.2, x, 0, -2.25, DARKWOOD, solid=True) for x in (-0.42, 0.42)], *[b(0.42, 0.07, 0.42, x, 0, -2.25, DARKWOOD) for x in (-0.42, 0.42)], *[lathe([[0.13, 0], [0.15, 0.03], [0.15, 0.09], [0.12, 0.12]], x, 1.10, -2.25, "#7c1f1f r0.6", sides=16) for x in (-0.42, 0.42)],
    *[lathe([[0.155, 0], [0.155, 0.02]], x, 1.15, -2.25, GOLD, sides=16) for x in (-0.42, 0.42)], hit(0.3, 0.7, 0.4, -0.42, 1.1, -2.3), hit(0.3, 0.7, 0.4, 0.42, 1.1, -2.3),
    # The lap counter: seven eggs between two posts
    *[cyl(0.09, 2.05, 2.0 + x, 0, -3.4, MARBLE, solid=True) for x in (-0.72, 0.72)], *[b(1.62, 0.07, 0.14, 2.0, y, -3.4, CARVED, r=0.015) for y in (1.0, 1.16, 1.98)], *[sph(0.13, 0.13, 0.13, 2.0 + x, 2.05, -3.4, GOLD, sides=12) for x in (-0.72, 0.72)],
    *[cyl(0.012, 0.76, 2.0 - 0.54 + 0.18 * i, 1.23, -3.4, BRONZE) for i in range(7)], b(1.62, 0.12, 0.3, 2.0, 0, -3.4, CARVED, r=0.02), hit(1.5, 1.2, 0.12, 2.0, 0, -3.4),
], script="rome/tiber_chariot", merge=True)

PROPS["rome_tiber_metae"] = prop([
    # The turning posts of the race course: three gilded cones on a round-ended base
    s(1.9, 0.55, 0.62, 0, 0, 0, MARBLE), *[lathe([[0.31, 0], [0.31, 0.55]], x, 0, 0, MARBLE, sides=20) for x in (-0.95, 0.95)], b(1.95, 0.07, 0.70, 0, 0.52, 0, CARVED, r=0.02), hit(0.3, 0.6, 0.5, -1.08, 0, 0), hit(0.3, 0.6, 0.5, 1.08, 0, 0),
    *[lathe([[0.21, 0], [0.2, 0.08], [0.17, 0.12], [0.165, 0.2], [0.14, 0.62], [0.15, 0.64], [0.15, 0.69], [0.13, 0.71], [0.095, 1.18], [0.11, 1.2], [0.11, 1.24], [0.06, 1.27], [0.055, 1.32], [0.0, 1.45]], x, 0.58, 0, "#a5812f r0.42 m0.8", sides=20, solid=True) for x in (-0.55, 0, 0.55)],
], merge=True)
PROPS["rome_tiber_course"] = prop([
    cyl(0.98, 0.010, 0, 0, 0, CARVED), cyl(0.86, 0.0115, 0, 0, 0, "#6b1f1c r0.7"), cyl(0.78, 0.013, 0, 0, 0, CARVED),
    # Two worn footprints
    *[sph(0.10, 0.004, 0.25, x, 0.0118, 0.02, "#8f8676 r0.9", sides=14) for x in (-0.09, 0.09)]], script="rome/tiber_course", merge=True)


def booth():
    """The soothsayer's: poles, dark hangings and a small roof, 3 m wide and 2.4 m deep. Open toward +Z."""
    parts = [*[cyl(0.07, 2.5, x, 0, z, DARKWOOD, solid=True) for x in (-1.45, 1.45) for z in (-1.1, 1.1)], b(3.05, 0.07, 0.07, 0, 2.46, 1.1, DARKWOOD), b(3.05, 0.07, 0.07, 0, 2.46, -1.1, DARKWOOD), *[b(0.07, 0.07, 2.2, x, 2.46, 0, DARKWOOD) for x in (-1.45, 1.45)]]
    dark, stripe = "#2a2338 r1", "#3a2c38 r1"
    parts += [lathe([[0.085, 0], [0.07, 1.2], [0.075, 2.44]], -1.4 + i * 0.1474, 0.03, -1.12, dark if i % 4 else stripe, sides=7) for i in range(20)]
    for x in (-1.45, 1.45):
        parts += [lathe([[0.085, 0], [0.07, 1.2], [0.075, 2.44]], x, 0.03, -1.0 + i * 0.15, dark if i % 4 else stripe, sides=7) for i in range(9)]
        parts += [hit(0.12, 2.4, 1.4, x, 0, -0.45), sph(0.24, 0.34, 0.24, x * 0.93, 1.0, 1.05, stripe, sides=10), *[lathe([[0.12, 0], [0.05, 1.1]], x * (0.955 + 0.02 * k), 1.25, 1.02 + 0.05 * k, dark, sides=8) for k in range(3)], *[lathe([[0.05, 1.05], [0.13, 0.0]], x * (0.955 + 0.02 * k), 0.02, 1.02 + 0.05 * k, dark, sides=8) for k in range(3)]]
    parts += [s(2.95, 2.44, 0.02, 0, 0, -1.17, dark), *[b(0.02, 2.44, 1.3, x, 0, -0.45, dark) for x in (-1.5, 1.5)]]
    # The roof is a hipped cloth with a valance
    parts += [b(3.1, 0.025, 1.3, 0, 2.68, 0.58, dark, turn=[20, 0, 0]), b(3.1, 0.025, 1.3, 0, 2.68, -0.58, dark, turn=[-20, 0, 0]), *[prism([[-0.155, 0.2], [0.155, 0.2], [0.155, 0.07], [0, 0], [-0.155, 0.07]], 0.012, -1.4 + 0.311 * i, 2.27, 1.18, stripe if i % 2 else "#8a6f35 r0.8") for i in range(10)]]
    parts += [prism([[-1.1, 0], [1.1, 0], [0, 0.42]], 0.02, x, 2.5, 0, dark, turn=[0, 90, 0]) for x in (-1.5, 1.5)]
    # Inside: a rug, a low platform, stars on threads, and a table for the calendar
    parts += [s(1.7, 0.18, 1.0, 0, 0, -0.55, DARKWOOD), b(1.7, 0.012, 1.0, 0, 0.18, -0.55, "#4a2430 r1"), b(2.2, 0.008, 1.2, 0, 0, 0.55, "#40303a r1"), b(2.0, 0.010, 1.0, 0, 0, 0.55, "#6b5130 r1"), b(1.85, 0.012, 0.86, 0, 0, 0.55, "#40303a r1")]
    for i, (x, y, z) in enumerate(((-0.7, 1.95, 0.2), (-0.25, 2.12, 0.5), (0.3, 1.98, 0.1), (0.75, 2.1, 0.45), (-0.95, 2.1, -0.4), (0.9, 1.9, -0.5))):
        parts += [tube([[x, y + 0.04, z], [x, 2.52, z]], 0.002, "#8a8270 r1", sides=3), *[prism([[0, 0.055], [0.013, 0.013], [0.055, 0], [0.013, -0.013], [0, -0.055], [-0.013, -0.013], [-0.055, 0], [-0.013, 0.013]], 0.006, x, y, z, GOLD, turn=[0, t + i * 25, 0]) for t in (0, 90)]]
    parts += [s(0.72, 0.05, 0.46, 0.98, 0.88, 0.35, WOOD, r=0.01), *[b(0.05, 0.88, 0.05, 0.98 + x, 0, 0.35 + z, WOOD, solid=True) for x in (-0.31, 0.31) for z in (-0.18, 0.18)], hit(0.7, 0.88, 0.4, 0.98, 0, 0.35)]
    parts += [lathe([[0, 0.01], [0.04, 0.01], [0.10, 0.05], [0.105, 0.06], [0.09, 0.055], [0, 0.025]], -0.55, 0.19, -0.16, BRONZE, sides=16)]
    return prop(parts, script="rome/tiber_soothsayer", merge=True)


PROPS["rome_tiber_booth"] = booth()
PROPS["rome_tiber_calendar"] = prop([], script="rome/tiber_calendar")
PROPS["rome_tiber_mirror"] = prop([
    lathe([[0.36, 0], [0.41, 0.006], [0.415, 0.03], [0.36, 0.04], [0, 0.04]], 0, 1.43, 0.0, BRONZE, sides=48, turn=[90, 0, 0]), tube([[0.385 * math.cos(a), 0.385 * math.sin(a), 0] for a in [math.tau * i / 40 for i in range(41)]], 0.016, GOLD, y=1.45, z=0.045),
    *[b(0.08, 0.17, 0.02, -0.40 + 0.80 * i, 1.365, 0.0, GOLD, r=0.008) for i in (0, 1)], b(0.09, 0.98, 0.07, 0, 0.08, -0.02, BRONZE, r=0.02), b(0.62, 0.08, 0.36, 0, 0, 0, CARVED, r=0.02), hit(0.7, 1.85, 0.12, 0, 0, 0),
    *[tube([[side * 0.03, 0.85, 0.0], [side * 0.18, 0.90, 0], [side * 0.27, 1.0, 0], [side * 0.22, 1.10, 0]], 0.016, BRONZE) for side in (-1, 1)], prism([[-0.12, 0], [0.12, 0], [0.07, 0.05], [0, 0.13], [-0.07, 0.05]], 0.02, 0, 1.86, 0.0, GOLD)],
    script="rome/tiber_mirror", merge=True)

PROPS["rome_tiber_stall"] = prop([
    # The laurel seller's
    s(1.7, 0.05, 0.7, 0, 0.88, 0.05, WOOD, r=0.01), *[s(0.07, 0.88, 0.07, x, 0, z, DARKWOOD) for x in (-0.78, 0.78) for z in (-0.24, 0.34)], b(1.6, 0.03, 0.5, 0, 0.28, 0.05, WOOD), *[b(1.62, 0.13, 0.02, 0, 0.75, 0.39, "#5e6d3a r0.9")],
    *[b(0.06, 2.5, 0.06, x, 0, -0.38, DARKWOOD, solid=True) for x in (-0.86, 0.86)], b(1.8, 0.05, 0.05, 0, 2.0, -0.38, DARKWOOD), b(1.8, 0.05, 0.05, 0, 2.46, -0.38, DARKWOOD), hit(1.7, 0.85, 0.6, 0, 0, 0.05),
    b(1.95, 0.02, 1.2, 0, 2.36, 0.16, CANVAS, turn=[12, 0, 0]), *[prism([[-0.12, 0.16], [0.12, 0.16], [0.12, 0.05], [0, 0], [-0.12, 0.05]], 0.012, -0.86 + 0.215 * i, 2.09, 0.74, ("#5e6d3a r0.9", "#cfc6b0 r1")[i % 2]) for i in range(9)],
    *[b(0.045, 0.045, 0.9, x, 2.33, 0.05, DARKWOOD, turn=[12, 0, 0]) for x in (-0.86, 0.86)],
    # Sheets of green paper, shears and paste
    b(0.32, 0.03, 0.24, 0.42, 0.93, 0.02, "#55703a r0.95", turn=[0, 9, 0]), b(0.32, 0.012, 0.24, 0.43, 0.96, 0.03, "#64804a r0.95", turn=[0, -5, 0]), lathe([[0, 0], [0.05, 0], [0.055, 0.08], [0.045, 0.08], [0, 0.06]], 0.70, 0.93, 0.16, CLAY, sides=14),
    tube([[0.10, 0.94, 0.2], [0.24, 0.94, 0.12]], 0.007, IRON), tube([[0.12, 0.94, 0.12], [0.23, 0.94, 0.21]], 0.007, IRON), b(0.3, 0.2, 0.3, -0.4, 0.31, 0.05, STRAW, r=0.03), b(0.4, 0.14, 0.3, 0.3, 0.31, 0.05, "#7b5a35 r0.95", r=0.02),
], script="rome/tiber_stall", merge=True)


# --- What dresses the walls and hangs over the road

def pilaster(high=3.4):
    return [b(0.34, high, 0.10, 0, 0, 0.05, MARBLE, solid=True), b(0.42, 0.32, 0.15, 0, 0, 0.075, CARVED, r=0.015), b(0.38, 0.05, 0.13, 0, 0.32, 0.065, CARVED, r=0.015), b(0.44, 0.14, 0.17, 0, high - 0.18, 0.08, CARVED, r=0.025), b(0.38, 0.04, 0.13, 0, high - 0.24, 0.065, CARVED)] + [b(0.03, high - 0.9, 0.012, -0.09 + i * 0.06, 0.5, 0.104, CARVED) for i in range(4)]


PROPS["rome_tiber_pilaster"] = prop(pilaster(), merge=True)
PROPS["rome_tiber_cornice"] = prop([b(2.6, 0.16, 0.13, 0, 0, 0.065, MARBLE), b(2.6, 0.06, 0.19, 0, 0.16, 0.095, CARVED), b(2.6, 0.08, 0.30, 0, 0.26, 0.15, CARVED, r=0.02), *[b(0.07, 0.05, 0.10, -1.23 + i * 0.164, 0.215, 0.15, CARVED) for i in range(16)]], merge=True)
# A blind arch with a niche, for the long plain walls.
PROPS["rome_tiber_niche"] = prop([
    b(1.5, 2.1, 0.04, 0, 0.55, 0.02, RED), prism([[-0.75, 0], [0.75, 0], *[[0.75 * math.cos(math.pi * i / 12), 0.62 * math.sin(math.pi * i / 12)] for i in range(1, 12)]], 0.04, 0, 2.65 - 0.0, 0.02, "#7c2f25 r0.8"),
    *[lathe([[0.10, 0], [0.10, 0.05], [0.075, 0.1], [0.068, 2.0], [0.09, 2.04], [0.11, 2.1], [0, 2.1]], x, 0.55, 0.1, CARVED, sides=12) for x in (-0.84, 0.84)], b(2.0, 0.09, 0.26, 0, 0.46, 0.13, CARVED, r=0.02, solid=True), *[b(0.16, 0.2, 0.16, x, 0.27, 0.08, CARVED, r=0.02) for x in (-0.7, 0.7)],
    *[b(0.225, 0.17, 0.09, 0.84 * math.cos(math.pi * (i + 0.5) / 11), 2.65 + 0.71 * math.sin(math.pi * (i + 0.5) / 11) - 0.085, 0.05, CARVED, turn=[0, 0, math.degrees(math.atan2(-math.cos(math.pi * (i + 0.5) / 11) * 0.71, math.sin(math.pi * (i + 0.5) / 11) * 0.84))], r=0.012) for i in range(11)],
], merge=True)
PROPS["rome_tiber_vase"] = prop([lathe([[0, 0], [0.09, 0], [0.10, 0.03], [0.05, 0.08], [0.06, 0.12], [0.18, 0.34], [0.20, 0.48], [0.13, 0.60], [0.15, 0.65], [0.12, 0.65], [0.08, 0.6], [0, 0.55]], 0, 0, 0, CLAY, sides=20)], models=[glb("garland", 0, 0.72, 0.0, (0, 40, 0), 0.24)])
# Cloth over the road, as at the games: long strips that sag, tied to the walls with rope.
PROPS["rome_tiber_awning"] = prop([*[b(1.0 if k else 1.0, 0.012, 1.3, -3.6 + i * 0.96, 3.45 - 0.32 * (1 - ((i - 3.5) / 4) ** 2) + 0.0, 0, (CANVAS, "#a4482f r1")[k], turn=[0, 0, (i - 3.5) / 4 * 9.5]) for i in range(8) for k in (0,)], *[rope([[-4.6, 3.5, z], [-4.0, 3.42, z]], 0.01, 0.01) for z in (-0.6, 0.6)], *[rope([[3.4, 3.42, z], [4.4, 3.55, z]], 0.01, 0.01) for z in (-0.6, 0.6)]], merge=True)
PROPS["rome_tiber_swag"] = prop([], models=[glb("garland_long")])
PROPS["rome_tiber_litter"] = prop([prism([[0, 0], [0.018, 0.035], [0, 0.095], [-0.018, 0.035]], 0.002, dice.uniform(-1.6, 1.6), -0.0375, dice.uniform(-1.6, 1.6), dice.choice(("#55703a r1", "#64804a r1", "#455c2f r1", "#a08030 r0.6")), turn=[90 + dice.uniform(-6, 6), dice.uniform(0, 360), 0]) for _ in range(60)], merge=True)
PROPS["rome_tiber_easel"] = prop([*[b(0.035, 1.5, 0.035, x, 0, 0, DARKWOOD, turn=[-6, 0, t]) for x, t in ((-0.17, 3), (0.17, -3))], b(0.03, 1.4, 0.03, 0, 0, -0.22, DARKWOOD, turn=[12, 0, 0]), b(0.42, 0.04, 0.05, 0, 0.82, 0.06, DARKWOOD), b(0.38, 0.5, 0.02, 0, 0.86, 0.045, WOOD, turn=[-6, 0, 0]), hit(0.4, 1.4, 0.3, 0, 0, -0.08)], merge=True)


def place():
    rooms = [{**room("tiber_river", NORTH, PAVING, SKY, 3.75), "slope": {"axis": "z", "from": EDGE, "to": FOOT, "drop": DROP}}, room("tiber_way", EAST, PAVING, SKY, 3.75)]
    # The room's slope runs from high z to low, so it is given from the quay's edge outward.
    props = [
        P("tiber_quay", "rome_tiber_quay", 0, EDGE), W("tiber_jetty", "rome_tiber_jetty", -2.9, -11.4), W("tiber_water", "rome_tiber_river", 0, -12.5),
        W("tiber_boat", "rome_tiber_boat", -6.05, -11.75, -8, -0.14), W("tiber_far_bank", "rome_tiber_far_bank", 0, -14.6),
        W("tiber_yonder_point", "rome_tiber_point", 4.2, -14.38, 0, 0.42, at=[0, 0.62, 0], height=0.34, usable=False, energy=1.0, reach=5.0),
        *[W(f"tiber_side_{i}", "rome_tiber_side", x, -12.5) for i, x in enumerate((-7.93, 7.93))],
        P("tiber_fishing", "rome_tiber_fishing", 0.35, -9.72), P("tiber_pebbles", "rome_tiber_pebbles", 3.3, -9.75),
        W("tiber_stones", "rome_tiber_stones", 5.2, -11.45), W("tiber_altar", "rome_tiber_altar", 5.35, -13.75, 0, -0.09), W("tiber_tears", "rome_tiber_tears", 5.90, -14.08, 0, 0.75),
        carve("tiber_high_mark", 6.82, -13.205, 0, 0, "EXALTED", 0.042), carve("tiber_low_mark", 6.82, -13.205, 0, 0, "LOWEST", 0.042),
        W("tiber_tears_note", "document", 6.17, -13.99, -12, 0.755, text="rome_tiber/tears"),
        *[W(f"tiber_reeds_{i}", "rome_tiber_reeds", x, z, yaw, -0.5) for i, (x, z, yaw) in enumerate(((7.3, -12.6, 20), (3.2, -12.9, 80), (7.0, -11.5, 140), (-7.4, -13.6, 0), (2.9, -11.3, 200), (-0.9, -13.9, 60)))],
        # Behind the quay
        P("tiber_boathouse", "rome_tiber_boathouse", -3.6, -5.10, 180), P("tiber_cargo", "rome_tiber_cargo", 1.6, -5.62), P("tiber_amphora_0", "rome_amphora", 0.05, -5.42, 20), P("tiber_amphora_1", "rome_amphora", 3.62, -5.45, 70),
        P("tiber_bench_quay", "rome_bench", 5.3, -5.62), P("tiber_notice_post", "rome_tiber_notice", -1.55, -9.45, 0), paper("tiber_bathing", -1.55, -9.375, 0, 1.37, "rome_tiber/bathing", standing=True, fixed=True),
        paper("tiber_slate", -3.45, -5.15, 180, 1.2, "rome_tiber/forecast", standing=True, fixed=True),
        *[P(f"tiber_lamp_post_{i}", "rome_tiber_lamp_post", x, z, yaw) for i, (x, z, yaw) in enumerate(((-7.6, -9.75, 45), (-4.1, -9.62, 0)))],
        *[P(f"tiber_column_{i}", "rome_column", x, -5.32) for i, x in enumerate((-7.55, 4.25, 6.4, 7.6))],
        P("tiber_stall_jar_0", "rome_amphora", 8.55, -11.75, 30), P("tiber_stall_jar_1", "rome_amphora", 10.55, -14.4, 130), P("tiber_wall_swag", "rome_tiber_swag", 9.95, -14.70, 0, 3.2, scale=0.55), torch("tiber_torch_quay_0", 5.3, -4.9 - 0.11, 180), torch("tiber_torch_quay_1", 1.6, -5.01 , 180, 2.2),
        P("tiber_oil_lamp", "rome_oil_lamp", 2.45, -10.15, 200, 0.69),
        # The triumphal way
        P("tiber_dais", "rome_tiber_dais", 15.2, -13.2), P("tiber_arch", "rome_tiber_arch", 15.2, -5.75),
        carve("tiber_arch_words", 15.2, -4.985, 0, 3.33, "S·P·Q·R·CAESARI·THRICE", 0.19, spacing=0.05), carve("tiber_arch_back", 15.2, -6.515, 180, 3.33, "WE·PVT·IT·BY", 0.19, spacing=0.1),
        *[carve(f"tiber_arch_ask_{i}", 15.2 + x, z, yaw, y, words, 0.085 if len(words) < 9 else 0.062) for i, (x, z, yaw, y, words) in enumerate((x, z, yaw, y, words) for x, z, yaw, lines in (
            (-ARCH_PIER, -4.966, 0, ("WHAT", "CONQVEST")), (ARCH_PIER, -4.966, 0, ("BRINGS", "HE·HOME")), (ARCH_PIER, -6.534, 180, ("WHAT", "TRIBVTARIES")), (-ARCH_PIER, -6.534, 180, ("FOLLOW", "HIM·TO·ROME"))) for y, words in zip((0.88, 0.74), lines))],
        *[P(f"tiber_curb_{i}", "rome_tiber_curb", x, 4.0) for i, x in enumerate((13.2, 17.2))],
        *[P(f"tiber_hurdle_{i}", "rome_tiber_hurdle", x, z, yaw) for i, (x, z, yaw) in enumerate(((11.95, -13.6, 84), (11.85, -11.95, 95), (18.45, -13.6, 96), (18.55, -11.95, 85)))],
        P("tiber_image_0", "rome_tiber_image_standing", 18.75, -2.7, -90, figure="standing", medal=[0.099, 1.366, 0.215]),
        P("tiber_image_1", "rome_tiber_image_orator", 18.75, 1.1, -90, figure="orator", medal=[-0.05, 1.353, 0.24]),
        P("tiber_image_2", "rome_tiber_image_seated", 18.75, 4.9, -90, figure="seated", medal=[0.122, 1.025, 0.33], hold=[0.9, 0.8, 0.8]),
        P("tiber_image_3", "rome_tiber_image_standing", 9.05, 7.2, 90, figure="standing", medal=[0.099, 1.366, 0.215]),
        P("tiber_image_4", "rome_tiber_image_bust", 13.75, 4.2, 0, figure="bust", plinth=1.15, medal=[0.043, 0.183, 0.15], hold=[0.5, 0.5, 0.45]),
        P("tiber_mirror_0", "rome_tiber_mirror", 8.32, 5.2, 90, secret="BRVTVS"), P("tiber_mirror_1", "rome_tiber_mirror", 8.32, 9.2, 90, secret="CAESAR"),
        P("tiber_chariot", "rome_tiber_chariot", 15.2, 10.3), P("tiber_metae", "rome_tiber_metae", 14.2, 13.9), P("tiber_course", "rome_tiber_course", 11.7, 6.2), carve("tiber_course_name", 11.7, 6.44, 0, 0.016, "CALPVRNIA", 0.10),
        P("tiber_booth", "rome_tiber_booth", 18.45, 13.0, -90), P("tiber_calendar", "rome_tiber_calendar", 18.10, 13.98, -90), paper("tiber_rates", 17.18, 11.58, -90, 1.5, "rome_tiber/soothsayer", standing=True, fixed=True),
        P("tiber_stall", "rome_tiber_stall", 9.25, -13.2, 40), paper("tiber_laurel_price", 9.93, -12.62, 40, 0.80, "rome_tiber/laurel", standing=True, fixed=True),
        P("tiber_order_easel", "rome_tiber_easel", 12.55, 9.0, 20), paper("tiber_order", 12.575, 9.075, 20, 1.115, "rome_tiber/order", standing=True, fixed=True),
        paper("tiber_whisperer", 15.45, 10.42, 30, 0.665, "rome_tiber/whisperer"),
        P("tiber_bench_0", "rome_bench", 19.3, -9.0, -90), P("tiber_bench_1", "rome_bench", 19.35, 7.6, -90), P("tiber_bench_2", "rome_bench", 9.4, 14.3, 180),
        P("tiber_brazier_0", "rome_brazier", 11.0, -10.6), P("tiber_brazier_1", "rome_brazier", 18.2, 9.8), P("tiber_brazier_2", "rome_brazier", 16.7, 11.35),
        *[P(f"tiber_pilaster_{i}", "rome_tiber_pilaster", 19.85, -13.85 + 2.6 * i, -90) for i in range(11)],
        *[P(f"tiber_cornice_east_{i}", "rome_tiber_cornice", 19.85, -13.7 + 2.6 * i, -90, 3.40) for i in range(11)],
        *[P(f"tiber_cornice_north_{i}", "rome_tiber_cornice", 9.3 + 2.6 * i, -14.85, 0, 3.40) for i in range(4)], *[P(f"tiber_cornice_south_{i}", "rome_tiber_cornice", 9.3 + 2.6 * i, 14.85, 180, 3.40) for i in range(4)],
        *[P(f"tiber_cornice_west_{i}", "rome_tiber_cornice", 8.1, 2.6 + 2.6 * i, 90, 3.40) for i in range(5)],
        *[P(f"tiber_niche_{i}", "rome_tiber_niche", x, z, yaw) for i, (x, z, yaw) in enumerate(((11.8, 14.85, 180), (14.4, 14.85, 180)))],
        *[P(f"tiber_vase_{i}", "rome_tiber_vase", x, 14.72, 180, 0.55) for i, x in enumerate((11.8, 14.4))],
        *[P(f"tiber_way_column_{i}", "rome_column_painted", x, z) for i, (x, z) in enumerate(((8.45, -14.5), (12.35, -14.55), (18.1, -14.55), (8.45, 13.6), (8.45, -5.6)))],
        *[P(f"tiber_swag_{i}", "rome_tiber_swag", 15.2, z, 0, 3.58, scale=s_) for i, (z, s_) in enumerate(((-1.6, 1.55), (2.6, 1.55), (6.8, 1.55), (-9.4, 1.55)))],
        *[P(f"tiber_awning_{i}", "rome_tiber_awning", 15.3, z) for i, z in enumerate((0.5, 4.8, 9.4))],
        *[P(f"tiber_litter_{i}", "rome_tiber_litter", x, z, yaw, 0.004) for i, (x, z, yaw) in enumerate(((15.2, -9.6, 0), (15.0, -2.6, 70), (15.4, 2.2, 140), (12.2, 7.5, 200), (14.5, 6.6, 20), (10.9, -10.5, 300)))],
        torch("tiber_torch_way_0", 8.11, 6.2, 90), torch("tiber_torch_way_1", 8.11, 8.2, 90), torch("tiber_torch_way_2", 13.1, 14.84, 180), torch("tiber_torch_way_3", 10.6, -14.84, 0), torch("tiber_torch_way_4", 19.0, -14.84, 0),
        P("tiber_lamp_stand_0", "rome_lamp_stand", 12.95, -11.75), P("tiber_lamp_stand_1", "rome_lamp_stand", 17.45, -11.75),
    ]
    for item in props: # Letters lying on the road, and the marks beside the water
        if item["id"] == "tiber_course_name":
            item["kind"] = "rome_tiber_flat_words"
        if item["id"] in ("tiber_high_mark", "tiber_low_mark"):
            item["y"] = rn(DROP + (-0.10 + 0.035 if "high" in item["id"] else -0.26 - 0.035))
    lights = [
        glow("tiber_jetty_fire", -3.6, -11.3, 1.5, 0.8, 5), glow("tiber_post_fire_0", -7.35, -9.5, 1.95, 0.8, 5), glow("tiber_post_fire_1", -4.1, -9.26, 1.95, 0.9, 5.5), glow("tiber_pier_fire", 2.45, -9.9, 1.0, 0.5, 4),
        glow("tiber_quay_fire_0", 5.3, -5.35, 2.3, 0.9, 6), glow("tiber_quay_fire_1", 1.6, -5.4, 2.55, 0.9, 6), glow("tiber_house_fire", -3.6, -5.6, 1.9, 0.6, 4), glow("tiber_altar_fire", 5.9, -13.4, 1.5, 0.55, 4),
        glow("tiber_point_fire", 4.2, -14.1, 1.3, 0.7, 4), Lt("tiber_moon", -1.0, -12.6, 3.3, (0.3, 0.3), 0.6, 8, MOON, panel=False),
        glow("tiber_dais_fire_0", 12.95, -11.5, 1.7, 0.9, 6), glow("tiber_dais_fire_1", 17.45, -11.5, 1.7, 0.9, 6), glow("tiber_wall_fire_3", 10.6, -14.4, 2.3, 0.8, 5), glow("tiber_wall_fire_4", 19.0, -14.4, 2.3, 0.7, 5),
        glow("tiber_brazier_fire_0", 11.0, -10.6, 1.2, 0.8, 5), glow("tiber_arch_fire", 15.2, -5.75, 2.2, 0.55, 4.5), glow("tiber_image_fire_0", 17.3, -1.0, 2.4, 0.8, 5.5), glow("tiber_image_fire_1", 17.2, 3.2, 2.4, 0.8, 5.5),
        glow("tiber_wall_fire_0", 8.6, 6.2, 2.3, 0.7, 5), glow("tiber_wall_fire_1", 8.6, 8.2, 2.3, 0.7, 5), glow("tiber_brazier_fire_1", 18.2, 9.8, 1.2, 0.8, 5.5), glow("tiber_brazier_fire_2", 16.7, 11.35, 1.2, 0.7, 5),
        glow("tiber_wall_fire_2", 13.1, 14.4, 2.3, 0.8, 5.5), glow("tiber_booth_fire", 18.2, 13.0, 1.9, 0.5, 3.2, c="#ff9a58"), glow("tiber_road_fire", 13.2, 1.6, 2.5, 0.6, 6), glow("tiber_corner_fire", 9.6, 13.0, 2.4, 0.6, 5),
    ]
    return {"rooms": rooms, "props": props, "lights": lights}


PROPS["rome_tiber_flat_words"] = prop([], script="rome/tiber_flat_words")

VIEWS = [
    {"name": "quay_west", "level": 31, "at": [-7.0, 1.67, -7.6], "yaw": -50, "pitch": -4},
    {"name": "quay_east", "level": 31, "at": [6.9, 1.67, -7.4], "yaw": 60, "pitch": -4},
    {"name": "river", "level": 31, "at": [-0.2, 1.67, -8.6], "yaw": -14, "pitch": -8},
    {"name": "altar", "level": 31, "at": [5.2, 1.6, -11.9], "yaw": -8, "pitch": -22},
    {"name": "boat", "level": 31, "at": [-4.4, 1.67, -9.5], "yaw": 40, "pitch": -20},
    {"name": "landward", "level": 31, "at": [-1.0, 1.67, -9.6], "yaw": 160, "pitch": 0},
    {"name": "fishing", "level": 31, "at": [0.4, 1.67, -8.4], "yaw": 6, "pitch": -14},
    {"name": "dais", "level": 31, "at": [15.2, 1.67, -8.6], "yaw": 0, "pitch": -2},
    {"name": "arch", "level": 31, "at": [14.4, 1.67, -0.8], "yaw": -8, "pitch": 4},
    {"name": "way", "level": 31, "at": [15.6, 1.67, 7.0], "yaw": 6, "pitch": 1},
    {"name": "south", "level": 31, "at": [12.0, 1.67, 1.5], "yaw": 204, "pitch": -3},
    {"name": "images", "level": 31, "at": [15.8, 1.67, 2.8], "yaw": -96, "pitch": 0},
    {"name": "mirrors", "level": 31, "at": [11.3, 1.67, 7.2], "yaw": 90, "pitch": -3},
    {"name": "booth", "level": 31, "at": [15.9, 1.67, 12.9], "yaw": -90, "pitch": -4},
    {"name": "stall", "level": 31, "at": [11.2, 1.67, -11.0], "yaw": 40, "pitch": -4},
    {"name": "course", "level": 31, "at": [11.6, 1.67, 8.4], "yaw": 0, "pitch": -28},
    {"name": "use_crown", "level": 31, "at": [15.2, 2.03, -11.2], "yaw": 0, "pitch": 0, "station": "Generated/Props/TiberDais/Station", "use": True},
    {"name": "use_chariot", "level": 31, "at": [15.2, 1.67, 12.0], "yaw": 0, "pitch": 0, "station": "Generated/Props/TiberChariot/Station", "use": True},
    {"name": "use_calendar", "level": 31, "at": [17.0, 1.67, 13.98], "yaw": -90, "pitch": 0, "station": "Generated/Props/TiberCalendar/Station", "use": True},
    {"name": "use_fishing", "level": 31, "at": [0.4, 1.67, -9.0], "yaw": 0, "pitch": 0, "station": "Generated/Props/TiberFishing/Station", "use": True},
]
