"""The skill games of the Midway on level 36, and the high striker on level 35.

One block of stalls stands between the carousel and the wheel: the shooting gallery looks north to the
stairs and elevator, and three stalls back onto it and look south over the city. Everything still is in
two merged props, the block and the striker. Each game is a script on a prop of its own.
"""
import random

from pier_kit import *

X = 10.4 # Middle of the block, west to east.
FRONT, BACK, SOUTH = 5.6, 9.0, 11.9 # The gallery's counter, the wall between, and the stalls' counters.
STALL, PITCH = 2.2, 2.3
STALLS = [("bottles", -PITCH), ("rings", 0), ("darts", PITCH)]
GALLERY = 5.2
FUR = {"tan": "#957850 r1", "gray": "#8b8583 r1", "blue": "#5b7180 r1", "pale": "#b9ad92 r1"} # Faded plush.
# Colors near enough to one that is already here, so that the block draws in fewer goes.
SAME = {"#8d7b5d r0.95": "#8f7f60 r1", "#6d5f47 r1": "#957850 r1", "#cdc0a4 r0.95": "#cfc0a0 r0.8", "#5d6a3e r0.85": "#33493a r0.85",
        "#b9b2a0 r0.4": "#b9ad92 r1", "#5d7a55 r0.9": "#4b7f79 r0.75", "#a08a68 r1": "#8f7f60 r1", "#ab9674 r1": "#957850 r1",
        "#c0a872 r0.95": "#c9a05a r0.75", IRON: DARK, "pier_iron_iron": "pier_iron_teal", "pier_wall_coral": "pier_wall_teal"}


def shift(parts, x=0.0, z=0.0, yaw=0, y=0.0):
    """Moves parts of a prop, turned by 0, 90, 180 or 270 degrees."""
    c, n = round(math.cos(math.radians(yaw))), round(math.sin(math.radians(yaw)))
    out = []
    for part in parts:
        px, py, pz = part["at"]
        turn = part.get("turn", [0, 0, 0])
        moved = {**part, "at": [rn(x + px * c + pz * n), rn(py + y), rn(z - px * n + pz * c)]}
        if yaw:
            moved["turn"] = [turn[0], (turn[1] + yaw) % 360, turn[2]]
        out.append(moved)
    return out


def sized(parts, k):
    """Makes parts bigger or smaller around their origin."""
    out = []
    for part in parts:
        new = {**part, "size": [rn(v * k) for v in part["size"]], "at": [rn(v * k) for v in part["at"]]}
        if "points" in part:
            new["points"] = [[rn(v * k) for v in p] for p in part["points"]]
        if "radius" in part:
            new["radius"] = rn(part["radius"] * k)
        out.append(new)
    return out


def egg(w, h, d, x, y, z, mat, sides=12):
    """A smooth ball or egg. Thin ones, which the lathe can't turn, are left to `sph`."""
    if abs(w - d) > 0.3 * max(w, d):
        return sph(w, h, d, x, y, z, mat, sides=sides)
    n = sides // 2
    r = (w + d) / 4
    return lathe([[r * max(math.cos(math.pi * (i / n - 0.5)), 0), h / 2 * (1 + math.sin(math.pi * (i / n - 0.5)))] for i in range(n + 1)], x, y, z, mat, sides=sides)


def toy(kind, fur, eyes=2):
    """A stuffed animal sitting on its origin, 0.3 m high, facing +Z."""
    f, pale = FUR[fur], FUR["pale"] if fur != "pale" else FUR["tan"]
    e = lambda w, h, d, x, y, z, m=f, n=12: egg(w, h, d, x, y, z, m, n)
    face = [e(0.016, 0.018, 0.012, x, y, z, DARK, 6) for x, y, z in ((-0.032, 0.222, 0.066), (0.032, 0.222, 0.066))][:eyes]
    if kind in ("bear", "rabbit"):
        parts = [e(0.16, 0.18, 0.14, 0, 0, 0), e(0.09, 0.11, 0.04, 0, 0.03, 0.045, pale), e(0.145, 0.135, 0.13, 0, 0.155, 0.005),
                 e(0.062, 0.05, 0.05, 0, 0.178, 0.052, pale), e(0.02, 0.016, 0.014, 0, 0.206, 0.072, DARK, 6)]
        for w in (-1, 1):
            parts += [e(0.062, 0.062, 0.13, w * 0.055, 0.0, 0.075), e(0.055, 0.12, 0.06, w * 0.088, 0.055, 0.02)]
            parts.append(e(0.055, 0.055, 0.025, w * 0.052, 0.262, 0) if kind == "bear" else e(0.042, 0.16, 0.024, w * 0.036, 0.262, -0.01))
        return parts + face
    if kind == "whale":
        return [e(0.2, 0.17, 0.27, 0, 0, 0.02, f, 12), e(0.15, 0.08, 0.2, 0, -0.004, 0.05, pale), e(0.07, 0.07, 0.16, 0, 0.06, -0.15),
                e(0.2, 0.025, 0.08, 0, 0.1, -0.21), e(0.016, 0.018, 0.016, -0.083, 0.09, 0.09, DARK, 6), e(0.016, 0.018, 0.016, 0.083, 0.09, 0.09, DARK, 6)]
    if kind == "gull":
        return [e(0.13, 0.15, 0.2, 0, 0, 0), e(0.1, 0.1, 0.1, 0, 0.13, 0.05), e(0.03, 0.028, 0.07, 0, 0.165, 0.12, BUTTER, 8),
                e(0.03, 0.1, 0.19, -0.068, 0.03, -0.02, FUR["gray"]), e(0.03, 0.1, 0.19, 0.068, 0.03, -0.02, FUR["gray"]),
                e(0.013, 0.015, 0.012, -0.036, 0.19, 0.085, DARK, 6), e(0.013, 0.015, 0.012, 0.036, 0.19, 0.085, DARK, 6)]
    # Elephant
    return [e(0.17, 0.17, 0.17, 0, 0, 0), e(0.14, 0.13, 0.13, 0, 0.14, 0.03), e(0.12, 0.13, 0.025, -0.1, 0.135, 0.0), e(0.12, 0.13, 0.025, 0.1, 0.135, 0.0),
            tube([[0, 0.19, 0.08], [0, 0.13, 0.12], [0, 0.08, 0.125], [0, 0.06, 0.15]], 0.02, f, sides=7), e(0.06, 0.06, 0.12, -0.05, 0, 0.08), e(0.06, 0.06, 0.12, 0.05, 0, 0.08), *face]


def hung(items, x0, x1, y, z, seed, yaw=0):
    """Toys on strings along a rod. An empty hook where one was won, or fell."""
    dice, parts, n = random.Random(seed), [], len(items)
    for i, item in enumerate(items):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        drop = dice.uniform(0.08, 0.2)
        parts.append(b(0.006, drop + 0.06, 0.006, x, y - drop, z, DARK))
        if item:
            kind, fur, k = item
            parts += shift(sized(toy(kind, fur, 1 if (seed + i) % 5 == 0 else 2), k), x, z, 0, y - drop - 0.27 * k)
    return parts


def leaning(parts, degrees):
    """Tips a small thing over sideways. Its parts turn about its origin."""
    a = math.radians(degrees)
    out = []
    for part in parts:
        px, py, pz = part["at"]
        half = part["size"][1] / 2
        cx, cy = px * math.cos(a) - (py + half) * math.sin(a), px * math.sin(a) + (py + half) * math.cos(a)
        turn = part.get("turn", [0, 0, 0])
        out.append({**part, "at": [rn(cx), rn(cy - half), pz], "turn": [turn[0], turn[1], turn[2] + degrees]})
    return out


def waves(width, y0, y1, z, color, n):
    """A board cut to a row of curling waves along its top."""
    w = width / n
    top = []
    for i in range(n):
        x = -width / 2 + i * w
        for t, h in ((0, 0), (0.2, 0.012), (0.4, 0.035), (0.58, 0.062), (0.72, 0.07), (0.8, 0.052), (0.76, 0.034), (0.86, 0.012)):
            top.append([x + t * w, y1 - y0 + h])
    return prism([[-width / 2, 0]] + top + [[width / 2, y1 - y0], [width / 2, 0]], 0.02, 0, y0, z, color)


def reeds(x, y0, z, wide, tall, seed, flip=1):
    """Cut-out reeds in front of the place where the ducks turn round."""
    dice, parts = random.Random(seed), [b(wide, tall * 0.62, 0.02, x, y0, z, "#33493a r0.85")]
    for i in range(9):
        h, at = tall * dice.uniform(0.75, 1.0), x - wide / 2 + wide * (i + 0.5) / 9
        lean = dice.uniform(-6, 6)
        parts.append(prism([[-0.024, 0], [0.024, 0], [0.012, h * 0.7], [0, h], [-0.012, h * 0.7]], 0.012, at, y0, z + 0.016 + 0.004 * (i % 3), ("#33493a r0.85", "#5d6a3e r0.85")[i % 2], turn=[0, 0, lean]))
        if i % 3 == 1:
            parts.append(b(0.03, 0.13, 0.02, at - math.sin(math.radians(lean)) * h * 0.4, y0 + h * 0.84, z + 0.03, RUST, r=0.009, turn=[0, 0, lean]))
    return parts


def pennants(x0, x1, y, z, colors=(CORAL, CREAM, TEAL)):
    """Paper flags on a sagging string. Every seventh is gone."""
    n = max(2, round((x1 - x0) / 0.17))
    line = [[x0 + (x1 - x0) * i / 8, y - 0.07 * (1 - (i / 4 - 1) ** 2), 0] for i in range(9)]
    parts = [tube([[p[0], p[1], 0] for p in line], 0.003, DARK, z=z, sides=4)]
    for i in range(n):
        if i % 7 != 4:
            t = (i + 0.5) / n
            parts.append(prism([[-0.055, 0.15], [0, 0], [0.055, 0.15]], 0.003, x0 + (x1 - x0) * t, y - 0.15 - 0.07 * (1 - (2 * t - 1) ** 2), z, colors[i % 3], turn=[4, 0, (i * 37) % 13 - 6]))
    return parts


def side_shelf(x, items, y=1.55, z=-1.3, wide=0.95):
    """A shelf of prizes on a side wall, facing across the stall."""
    turn = 90 if x < 0 else 270
    parts = [b(0.22, 0.025, wide, x - math.copysign(0.11, x), y, z, WOOD)] + [b(0.16, 0.09, 0.018, x - math.copysign(0.08, x), y - 0.09, z + k, DARK) for k in (-wide * 0.38, wide * 0.38)]
    for i, (kind, fur, k) in enumerate(items):
        parts += shift(sized(toy(kind, fur, 2 - (i == 2)), k), x - math.copysign(0.12, x), z + wide / 2 - wide * (i + 0.5) / len(items), 0 if kind == "whale" else turn, y + 0.025)
    return parts


def gallery():
    """The shooting gallery's still parts, from the middle of its counter's front."""
    w, d = GALLERY, BACK - FRONT
    parts = booth(w, d, "navy", WALL["navy"], back=False)
    parts += [
        s(w, 1.03, 0.04, 0, 0, -2.24, WALL["teal"]), # What the machinery hides behind
        waves(w - 0.1, 0.96, 1.08, -2.225, "#3d6668 r0.85", 15), waves(w - 0.1, 1.0, 1.04, -2.2, "#8fa294 r0.9", 15),
        waves(w - 0.1, 0.96, 1.46, -2.62, "#3d6668 r0.85", 19), waves(w - 0.1, 1.38, 1.42, -2.6, "#8fa294 r0.9", 19),
        b(w - 0.1, 0.03, 0.3, 0, 1.0, -2.42, DARK),
        *reeds(-2.38, 1.0, -2.19, 0.4, 0.62, 3), *reeds(2.38, 1.0, -2.19, 0.4, 0.62, 5),
        *reeds(-2.41, 1.3, -2.58, 0.36, 0.7, 7), *reeds(2.41, 1.3, -2.58, 0.36, 0.7, 9),
        s(w, 0.1, 0.04, 0, 0.85, -3.28, DARK),
    ]
    for x in (-0.95, 0.95): # Shelves for the pipes
        parts += [b(0.9, 0.025, 0.07, x, 1.86, -3.1, WOOD), b(0.9, 0.04, 0.012, x, 1.885, -3.068, CORAL)]
        parts += [b(0.02, 0.1, 0.18, x + k, 1.77, -3.17, IRON) for k in (-0.38, 0.38)]
    # On the counter: a saucer of pellets, sandbags to lean on, a cloth
    parts += [lathe([[0, 0.004], [0.045, 0.004], [0.06, 0.018], [0.056, 0.018], [0.042, 0.009], [0, 0.009]], 0.42, 0.95, -0.11, "#b9b2a0 r0.4", sides=16)]
    parts += [sph(0.008, 0.008, 0.008, 0.42 + 0.03 * math.cos(i * 2.4) * (i / 14) ** 0.5, 0.959, -0.11 + 0.03 * math.sin(i * 2.4) * (i / 14) ** 0.5, IRON, sides=5) for i in range(14)]
    for x in (-1.7, 1.7):
        parts += [b(0.34, 0.085, 0.17, x, 0.95, -0.17, "#8f7f60 r1", r=0.04), b(0.03, 0.02, 0.16, x, 1.026, -0.17, "#6d5f47 r1", r=0.009)]
    parts += [b(0.24, 0.012, 0.18, -0.42, 0.95, -0.12, FUR["pale"], r=0.005, turn=[0, 24, 0]), b(0.12, 0.014, 0.1, -0.38, 0.96, -0.1, FUR["pale"], r=0.006, turn=[0, 50, 0])]
    # Prizes along the back of the front board, and down the sides
    prizes = [("bear", "tan", 1.0), ("whale", "blue", 1.0), ("rabbit", "gray", 1.0), None, ("elephant", "gray", 1.0), ("gull", "pale", 1.0), ("bear", "blue", 1.0)]
    parts += [b(w - 0.1, 0.02, 0.02, 0, 2.86, -0.62, IRON)]
    parts += hung(prizes[:3], -2.5, -1.2, 2.86, -0.62, 1) + hung(prizes[4:], 1.2, 2.5, 2.86, -0.62, 2)
    for x, turn in ((-2.53, 90), (2.53, -90)):
        parts += [s(1.3, 0.03, 0.2, x * 0.965, 1.62, -1.25, WOOD, turn=[0, 90, 0])]
        parts += [p for i, (kind, fur, k) in enumerate((("bear", "tan", 1.25), ("rabbit", "pale", 1.1), ("elephant", "gray", 1.15)) if turn > 0 else (("whale", "blue", 1.2), ("bear", "gray", 1.3)))
                  for p in shift(sized(toy(kind, fur), k), x * 0.965, -0.85 - i * 0.42, 0 if kind == "whale" else turn, 1.65)]
    return parts


def bottles():
    """Milk bottles: a table over a pit, and sagging cloth behind it."""
    w, d = STALL, SOUTH - BACK
    parts = booth(w, d, "red", WALL["cream"], back=False, sides=False)
    parts += [
        s(w, 0.62, 0.04, 0, 0, -1.55, WALL["coral"]), b(w, 0.05, 0.08, 0, 0.62, -1.55, WOOD), b(w, 0.02, 1.3, 0, 0.005, -2.2, DARK),
        s(0.54, 0.05, 0.3, 0, 0.95, -2.05, WOOD, r=0.012), b(0.5, 0.05, 0.02, 0, 0.9, -1.92, CORAL), # The table the script stacks on
        cyl(0.13, 0.9, 0, 0, -2.05, RUSTY["iron"], solid=True), b(0.09, 0.012, 0.302, 0.15, 0.99, -2.05, "#5d7a55 r0.9"),
        *[b(0.02, 0.34, 0.02, x, 0.62, -2.05, IRON, turn=[0, 0, a]) for x, a in ((-0.13, 38), (0.13, -38))],
    ]
    for i in range(7): # Cloth, slack between its rings
        a, c = i / 7, (i + 1) / 7
        sag = 0.09 * math.sin(math.pi * (a + c) / 2)
        parts.append(b(w - 0.06, 2.0 / 7 + 0.012, 0.012, 0, 0.7 + 2.0 * a, -2.72 - sag, CANVAS["navy"], turn=[-math.degrees(math.atan2(0.09 * math.pi * math.cos(math.pi * (a + c) / 2), 2.0)), 0, 0]))
    parts += [b(w, 0.03, 0.03, 0, 2.7, -2.7, IRON), b(0.4, 0.34, 0.008, 0.62, 1.25, -2.745, CANVAS["red"], turn=[0, 0, 7])]
    # A tray for the balls, and Leo's hat and cane
    parts += [b(0.5, 0.012, 0.13, 0.62, 0.95, -0.17, WOOD), *[b(0.5, 0.03, 0.012, 0.62, 0.95, z, WOOD) for z in (-0.105, -0.235)], *[b(0.012, 0.03, 0.13, x, 0.95, -0.17, WOOD) for x in (0.37, 0.87)]]
    hat = [lathe([[0, 0.09], [0.088, 0.09], [0.092, 0.085], [0.092, 0.006], [0.155, 0.006], [0.155, 0], [0.09, 0], [0, 0.0]], 0, 0, 0, "#c0a872 r0.95", sides=22), lathe([[0.0935, 0.03], [0.0935, 0.006], [0.09, 0.006], [0.09, 0.03]], 0, 0, 0, NAVY, sides=22)]
    parts += shift(hat, -0.78, -0.25, 0, 0.954)
    parts += hung([("bear", "tan", 1.1), ("elephant", "gray", 1.0), None, ("whale", "blue", 1.0), ("rabbit", "pale", 1.05)], -1.05, 1.05, 2.84, -0.75, 5)
    parts += [b(w, 0.02, 0.02, 0, 2.84, -0.75, IRON)] + pennants(-1.05, 1.05, 2.62, -2.6)
    return parts + side_shelf(1.09, [("bear", "gray", 1.15), ("gull", "pale", 1.1), ("elephant", "gray", 1.1)]) + side_shelf(-1.09, [("rabbit", "pale", 1.1), ("bear", "tan", 1.0)], 1.25, -1.62, 0.7)


def rings():
    """Ring toss: three crates of bottles on a low table, with a drop behind them."""
    w = STALL
    parts = booth(w, SOUTH - BACK, "teal", WALL["cream"], back=False, sides=False)
    parts += [
        s(1.22, 0.05, 0.86, 0, 0.66, -1.64, WOOD), b(1.24, 0.46, 0.02, 0, 0.2, -1.2, CANVAS["teal"]), b(1.24, 0.1, 0.03, 0, 0.6, -1.2, CORAL),
        *[s(0.07, 0.66, 0.07, x, 0, z, WOOD) for x in (-0.55, 0.55) for z in (-1.26, -2.02)],
        b(w, 0.02, 1.6, 0, 0.005, -2.0, DARK),
    ]
    for i, x in enumerate((-0.4, 0, 0.4)): # Crates
        for z in (-1.28, -2.0):
            parts += [b(0.396, 0.045, 0.012, x, y, z, ("#8d7b5d r0.95", "#7d7264 r0.9")[(i + (y > 0.75)) % 2]) for y in (0.715, 0.775)]
        parts += [b(0.012, 0.1, 0.72, x + k, 0.715, -1.64, "#8d7b5d r0.95") for k in (-0.192, 0.192)]
    # Shelves of prizes behind, one of them down at one end
    parts += [s(w - 0.1, 0.025, 0.22, 0, 1.42, -2.74, WOOD), s(w - 0.1, 0.025, 0.22, 0, 1.92, -2.74, WOOD, turn=[0, 0, -2.4])]
    row = [("whale", "blue", 1.1), ("bear", "tan", 1.2), ("gull", "pale", 1.15), ("rabbit", "gray", 1.15), ("bear", "gray", 1.15)]
    parts += [p for i, (kind, fur, k) in enumerate(row) for p in shift(sized(toy(kind, fur, 1 + (i != 1)), k), -0.84 + i * 0.42, -2.72, 0, 1.445)]
    parts += [p for i, (kind, fur, k) in enumerate(row[2:] + row[:1]) for p in shift(sized(toy(kind, fur), k), -0.84 + i * 0.36, -2.72, 0, 1.978 - 0.0152 * i)]
    parts += pennants(-1.05, 1.05, 2.75, -2.6, (TEAL, CREAM, BUTTER)) + side_shelf(1.09, [("bear", "tan", 1.2), ("whale", "blue", 0.95), ("rabbit", "gray", 1.1)], 1.7, -1.2)
    parts += shift(leaning(sized(toy("elephant", "gray"), 1.15), -78), 0.78, -2.7, 0, 1.96) # This one slid.
    parts += [b(0.2, 0.02, 0.2, -0.72, 0.95, -0.2, RUSTY["cream"]), cyl(0.02, 0.16, -0.72, 0.95, -0.2, IRON), cyl(0.05, 0.02, -0.72, 0.95, -0.2, IRON)] # Peg for the player's rings
    return parts


def darts():
    """Balloon darts: a soft board in a frame, and the pump that fills the balloons."""
    w = STALL
    parts = booth(w, SOUTH - BACK, "red", WALL["cream"], back=False, sides=False)
    parts += [
        s(2.04, 1.5, 0.05, 0, 0.86, -2.55, "#a08a68 r1"), *[b(0.315, 1.42, 0.006, -0.8125 + i * 0.325, 0.9, -2.522, "#ab9674 r1") for i in range(6)],
        *[b(2.12, 0.07, 0.09, 0, y, -2.53, CORAL, r=0.012) for y in (0.8, 2.33)], *[b(0.07, 1.5, 0.09, x, 0.84, -2.53, CORAL, r=0.012) for x in (-1.03, 1.03)],
        *[s(0.07, 0.9, 0.07, x, 0, -2.6, WOOD) for x in (-0.9, 0.9)],
    ]
    # Pump on the floor, with its hose up to the board
    parts += [s(0.3, 0.34, 0.3, 0.78, 0.0, -1.95, RUSTY["iron"], r=0.03), b(0.36, 0.3, 0.36, 0.78, 0.34, -1.95, "none"), cyl(0.2, 0.22, 0.78, 0.34, -1.95, RUSTY["teal"]), cyl(0.07, 0.05, 0.78, 0.56, -1.95, GOLD),
              tube([[0.62, 0.42, -1.95], [0.4, 0.5, -2.1], [0.3, 0.7, -2.4], [0.3, 0.92, -2.5]], 0.018, DARK)]
    parts += [cyl(0.075, 0.1, 0.72, 0.95, -0.2, RUSTY["cream"]), b(0.3, 0.004, 0.2, -0.62, 0.95, -0.24, FUR["pale"], turn=[0, -12, 0])] # Tin for the darts, and a score pad
    parts += [b(0.09, 0.02, 0.012, -0.6, 0.955, -0.2, NAVY, turn=[0, 40, 0])]
    parts += hung([("rabbit", "gray", 1.05), None, ("bear", "tan", 1.1), ("gull", "pale", 1.0), ("whale", "blue", 0.95)], -1.05, 1.05, 2.84, -0.75, 8)
    return parts + [b(w, 0.02, 0.02, 0, 2.84, -0.75, IRON)] + side_shelf(1.09, [("elephant", "gray", 1.1), ("bear", "tan", 1.15)], 1.5, -1.25, 0.7)


def block():
    """All four stalls as one prop, from the middle of the wall between them."""
    parts = shift(gallery(), 0, FRONT - BACK, 180)
    for (id, x), made in zip(STALLS, (bottles(), rings(), darts())):
        parts += shift(made, x, SOUTH - BACK)
    deep, half = SOUTH - BACK, PITCH * 1.5
    parts.append(s(PITCH * 3, 3.0, 0.06, 0, 0, 0, WALL["cream"])) # The wall between
    for i in range(4):
        parts.append(s(0.05, 3.0, deep - 0.06, -half + 0.0 + i * PITCH, 0, deep / 2 - 0.05, WALL[("teal", "cream", "cream", "coral")[i]]))
    # Boxes of spare prizes in the corners beside the gallery
    for x, y, z, a, m in ((-3.1, 0, -0.42, 4, WOOD), (-3.02, 0.46, -0.4, -9, "#8d7b5d r0.95"), (3.08, 0, -0.42, -6, "#8d7b5d r0.95")):
        parts += [s(0.56, 0.46, 0.5, x, y, z, m, turn=[0, a, 0])]
        parts += [b(0.585, 0.05, 0.525, x, y + k, z, WOOD, turn=[0, a, 0]) for k in (0.02, 0.2, 0.38)]
    parts += shift(leaning(sized(toy("bear", "tan", 1), 1.3), 24), -2.95, -0.4, 160, 0.93)
    parts += shift(sized(toy("rabbit", "gray"), 1.2), 3.1, -0.45, 200, 0.46) + shift(leaning(sized(toy("gull", "pale"), 1.1), 80), 2.84, -0.86, 120, 0.07)
    parts += [cyl(0.02, 1.25, 2.78, 0, -0.1, WOOD, turn=[8, 0, 0]), b(0.3, 0.16, 0.07, 2.78, 0.0, -0.21, "#8f7f60 r1", r=0.02)] # Broom
    # The barker's horn on the corner of the roof
    horn = [lathe([[0.03, 0], [0.034, 0.12], [0.06, 0.22], [0.12, 0.31], [0.2, 0.36], [0.205, 0.366], [0.196, 0.366], [0.115, 0.32], [0.05, 0.22], [0.0, 0.2]], 0, 0, 0, RUSTY["cream"], sides=20)]
    parts += [{**shift(horn, -3.0, -0.62, 0, 3.06)[0], "turn": [-80, -25, 0]}, cyl(0.1, 0.12, -2.93, 3.16, -0.36, RUSTY["iron"], turn=[-80, -25, 0]), b(0.03, 0.22, 0.03, -2.95, 3.0, -0.4, IRON)]
    parts += [b(0.7, 0.03, 0.3, -3.05, 2.98, -0.35, DARK)]
    return [{**part, "material": SAME.get(part["material"], part["material"])} for part in parts]


def bench():
    """A slatted bench. The slat that is gone has been gone a while."""
    parts = [b(1.5, 0.03, 0.075, 0, 0.42, z, WOOD, r=0.008) for z in (-0.17, -0.08, 0.1)]
    parts += [b(1.5, 0.085, 0.025, 0, y, -0.25 - (y - 0.5) * 0.2, WOOD, r=0.008, turn=[-11, 0, 0]) for y in (0.55, 0.67, 0.79)]
    for x in (-0.66, 0.66):
        parts += [b(0.05, 0.42, 0.05, x, 0, 0.1, RUSTY["teal"], r=0.01), b(0.05, 0.9, 0.05, x, 0, -0.27, RUSTY["teal"], r=0.01, turn=[-8, 0, 0]), b(0.045, 0.04, 0.42, x, 0.38, -0.06, RUSTY["teal"])]
    return parts + [hit(1.5, 0.44, 0.42, 0, 0, -0.05), hit(1.5, 0.45, 0.06, 0, 0.44, -0.29)]


TOWER = 7.35 # Where the bell hangs.
TOWER_Z = -1.48


def striker():
    """The high striker, from the middle of the front of its platform. The player stands before it."""
    w, d = 1.7, 1.72
    parts = [s(w, 0.12, d, 0, 0, -d / 2, "pier_boards"), b(w + 0.04, 0.05, 0.03, 0, 0.09, 0.0, CORAL), b(0.03, 0.12, d, -w / 2 - 0.01, 0, -d / 2, CORAL), b(0.03, 0.12, d, w / 2 + 0.01, 0, -d / 2, CORAL)]
    # The pad, on its spring, with an arm back to the foot of the wire
    parts += [cyl(0.36, 0.05, 0, 0.12, -0.72, RUSTY["iron"]), cyl(0.2, 0.1, 0, 0.12, -0.72, IRON), b(0.12, 0.05, 0.62, 0, 0.13, -1.06, RUSTY["iron"])]
    for x in (-0.46, 0.46):
        parts += [s(0.09, TOWER + 0.35, 0.09, x, 0.12, TOWER_Z, CREAM), sph(0.15, 0.15, 0.15, x, TOWER + 0.45, TOWER_Z, GOLD, sides=12)]
    parts += [b(1.0, 0.09, 0.07, 0, TOWER + 0.3, TOWER_Z, CREAM), b(1.0, 0.07, 0.06, 0, 0.52, TOWER_Z, CREAM)]
    parts += [b(0.9, 0.05, 0.04, 0, y, TOWER_Z - 0.05, WOOD) for y in (1.4, 2.6, 3.8, 5.0, 6.2)] + [b(0.95, 0.09, 0.02, 0.0, 4.45, TOWER_Z - 0.07, "#8d7b5d r0.95", turn=[0, 0, 11])] # One of them a repair
    parts += [cyl(0.008, TOWER - 0.35, 0, 0.42, TOWER_Z + 0.075, IRON)] # The wire
    # The bell
    parts += [lathe([[0.27, 0], [0.275, 0.015], [0.235, 0.05], [0.21, 0.12], [0.155, 0.17], [0.04, 0.19], [0, 0.19]], 0, TOWER, TOWER_Z + 0.08, "#c9a24a r0.35 m0.7", sides=32), cyl(0.03, 0.13, 0, TOWER + 0.17, TOWER_Z + 0.08, IRON), b(0.05, 0.04, 0.12, 0, TOWER + 0.29, TOWER_Z + 0.05, IRON)]
    # Stays, and lamps up both edges is the script's
    parts += [tube([[x * 0.46, TOWER, 0], [x * 0.82, 0.12, 0.1]], 0.006, IRON, z=TOWER_Z) for x in (-1, 1)]
    # Railings at the sides, a rope across the front
    for x in (-w / 2 + 0.05, w / 2 - 0.05):
        parts += [s(0.07, 0.98, 0.07, x, 0.12, -0.08, CREAM), sph(0.11, 0.11, 0.11, x, 1.1, -0.08, GOLD, sides=10), b(0.05, 0.06, d - 0.3, x, 0.95, -0.85, RUSTY["teal"]), b(0.04, 0.05, d - 0.3, x, 0.3, -0.85, RUSTY["teal"]), hit(0.07, 1.0, d - 0.1, x, 0.12, -0.85)]
        parts += [b(0.025, 0.62, 0.025, x, 0.34, -0.25 - i * 0.16, RUSTY["teal"]) for i in range(8) if i != 5 or x < 0]
    rope = [[-0.8 + 1.6 * i / 10, 0.86 - 0.2 * (1 - (i / 5 - 1) ** 2), 0] for i in range(11)]
    parts += [tube(rope, 0.014, "#8f7a55 r1", z=-0.08), hit(w - 0.1, 1.0, 0.05, 0, 0.12, -0.06)]
    # The sign, on a post of its own
    parts += [s(0.07, 2.3, 0.07, -1.38, 0, -0.3, CREAM), cyl(0.34, 0.05, -1.38, 0, -0.3, RUSTY["iron"]), b(1.2, 0.42, 0.03, -1.38, 1.76, -0.26, WOOD), *[p for p in bulbs(-1.93, -0.83, 2.2, -0.24, 0.1)]]
    # What the mallet leans on, and a bucket of sawdust
    parts += [b(0.24, 0.03, 0.05, 0.62, 0.86, -0.42, WOOD), b(0.05, 0.8, 0.05, 0.62, 0.12, -0.44, WOOD)]
    parts += [lathe([[0.1, 0], [0.13, 0.24], [0.137, 0.24], [0.137, 0.25], [0.122, 0.25], [0.1, 0.18], [0, 0.18]], -0.6, 0.12, -1.15, RUSTY["teal"], sides=18), cyl(0.21, 0.01, -0.6, 0.3, -1.15, "#a58c5e r1")]
    return parts


PROPS = {
    "pier_throwing_block": prop(block(), merge=True),
    "pier_throwing_bench": prop(bench(), merge=True, seats=[{"at": [-0.35, 0.46, 0], "size": [0.65, 0.9, 0.5]}, {"at": [0.35, 0.46, 0], "size": [0.65, 0.9, 0.5]}]),
    "pier_throwing_signs": prop([], script="pier/throwing_signs"),
    "pier_throwing_horn": prop([], script="pier/throwing_horn"),
    "pier_throwing_bottles": prop([], script="pier/throwing_bottles"),
    "pier_throwing_rings": prop([], script="pier/throwing_rings"),
    "pier_throwing_darts": prop([], script="pier/throwing_darts"),
    "pier_throwing_gallery": prop([], script="pier/throwing_gallery"),
    "pier_throwing_striker": prop(striker(), script="pier/throwing_striker", merge=True),
}


def place():
    spots = {id: X + x for id, x in STALLS}
    props = [
        P("throwing_block", "pier_throwing_block", X, BACK),
        P("throwing_signs", "pier_throwing_signs", X, BACK),
        P("throwing_horn", "pier_throwing_horn", X - 3.0, BACK - 0.7, 180, 3.1),
        P("throwing_gallery", "pier_throwing_gallery", X, FRONT, 180),
        *[P(f"throwing_{id}", f"pier_throwing_{id}", x, SOUTH) for id, x in spots.items()],
        P("throwing_bench_west", "pier_throwing_bench", 9.1, 14.5, 180), P("throwing_bench_east", "pier_throwing_bench", 12.0, 14.5, 180),
        P("throwing_note_bottles", "document", spots["bottles"] - 0.55, SOUTH + 0.012, 0, 0.72, text="pier_throwing/bottles", standing=True),
        P("throwing_note_rifles", "document", X + 1.05, FRONT - 0.012, 180, 0.72, text="pier_throwing/rifles", standing=True),
        string("throwing_string_west", 7.0, 12.55, 3.3, [3.6, 0, 1.9]), string("throwing_string_east", 10.6, 14.45, 3.3, [3.3, 0, -1.9]),
    ]
    lights = [Lt(f"throwing_{id}_light", x, SOUTH - 1.0, 2.78, (0.2, 0.2), 0.75, 3.6, WARM, panel=False) for id, x in spots.items()]
    lights += [Lt("throwing_gallery_light", X - 1.25, FRONT + 1.15, 2.78, (0.2, 0.2), 0.8, 4, WARM, panel=False, rep=(2, 1, 2.5, 0))]
    lights += [Lt("throwing_alley_light", 8.6, 13.4, 3.3, (0.2, 0.2), 0.55, 4.5, WARM, panel=False, rep=(2, 1, 3.6, 0))]
    below = [P("throwing_striker", "pier_throwing_striker", -10.65, 12.6, 90), P("throwing_note_striker", "document", -10.72 + 0.09, 13.36, 90, 0.8, text="pier_throwing/striker", standing=True)]
    return {"props": on(1, *props) + below, "lights": on(1, *lights) + [Lt("throwing_striker_light", -9.2, 12.6, 3.4, (0.2, 0.2), 0.9, 5, WARM, panel=False)]}


def at(id, level, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": id, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def using(id, level, node, fov):
    return at(id, level, 0, 0, 0, fov=fov, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    at("arrival", 36, 6.6, 2.0, 215, 2), at("front", 36, X, 3.0, 180, 4), at("row", 36, 7.6, 14.3, -48, 4), at("side", 36, 6.2, 5.2, 235, 4),
    at("stall_bottles", 36, X - PITCH, 13.4, 0, 0), at("stall_rings", 36, X, 13.4, 0, 0), at("stall_darts", 36, X + PITCH, 13.4, 0, 0),
    using("play_gallery", 36, "ThrowingGallery", 62), using("play_bottles", 36, "ThrowingBottles", 47), using("play_rings", 36, "ThrowingRings", 48), using("play_darts", 36, "ThrowingDarts", 47),
    at("striker", 35, -7.4, 13.4, 78, 22), at("striker_top", 36, -9.2, 11.2, 118, 26), using("play_striker", 35, "ThrowingStriker", 78),
]
