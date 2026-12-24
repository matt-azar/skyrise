"""The Topsy-Turvy House on level 37, and the hall of mirrors beside the carousel.

A visitor walks from one side of the room behind the elevator to the other:
mirror maze, turning barrel, tilted room, swaying bridge, upside-down parlor.
"""
import random

import numpy as np

from pier_kit import *

STOREY = 2
CEDAR, PLUM, ASH = "#5e4030 r0.7", "#6d3a34 r0.95", "#cdbf9f r0.9"
SILVER = "#8f9391 r0.35 m0.8"
DARKWOOD = "#3d2a20 r0.55"

# --- Turning whole groups of parts

def _matrix(turn):
    """Godot's order: about y, then x, then z."""
    x, y, z = np.radians(turn)
    a = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    c = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    d = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return a @ c @ d


def _angles(m):
    x = np.arcsin(np.clip(-m[1, 2], -1, 1))
    return [rn(float(np.degrees(v))) for v in (x, np.arctan2(m[0, 2], m[2, 2]), np.arctan2(m[1, 0], m[1, 1]))]


def turned(parts, turn, pivot=(0, 0, 0)):
    """The same parts, turned together around a point."""
    m, made = _matrix(turn), []
    for part in parts:
        half = np.array([0, part["size"][1] / 2, 0])
        middle = m @ (np.array(part["at"]) + half - pivot) + pivot
        made.append({**part, "at": [rn(float(v)) for v in middle - half], "turn": _angles(m @ _matrix(part.get("turn", (0, 0, 0))))})
    return made


def moved(parts, x, y, z):
    return [{**p, "at": [rn(p["at"][0] + x), rn(p["at"][1] + y), rn(p["at"][2] + z)]} for p in parts]


# --- The mirror maze. Triangles of panes in 4 columns, each with 11 triangles. Heights along
# the columns count in half panes, u. Panes: 0 open, 1 mirror, 2 clear glass, 3 a way out.

ACROSS = 1.4 # Between two lines of panes.
PANE = ACROSS * 2 / math.sqrt(3)
MAZE = (-7.86, -8.4 - 8 * PANE / 2) # Where column 0 and u 0 are on the floor.
WAY_IN, WAY_ON = (0, 8), (3, 2) # Triangles with the ways out, on the first and last line.


def _between(a, b):
    """The pane between two triangles: ("s", its place among the slanted ones) or ("u", ...)."""
    (c, u), (d, v) = sorted((a, b))
    if c == d:
        return ("s", c * 12 + min(u, v))
    return ("u", d * 7 + (u // 2 if d % 2 == 0 else (u - 1) // 2))


def _base(c, u):
    """The line a triangle stands on."""
    return c if (c - u) % 2 == 0 else c + 1


def _beside(cell):
    c, u = cell
    other = c - 1 if _base(c, u) == c else c + 1
    return [n for n in ((c, u - 1), (c, u + 1), (other, u)) if 0 <= n[0] < 4 and 1 <= n[1] <= 11]


def plan_maze(seed):
    dice = random.Random(seed)
    seen, stack, open_ = {WAY_IN}, [WAY_IN], set()
    came = {WAY_IN: None}
    while stack:
        here = stack[-1]
        ways = [n for n in _beside(here) if n not in seen]
        if not ways:
            stack.pop()
            continue
        to = dice.choice(ways)
        seen.add(to)
        came[to] = here
        open_.add(_between(here, to))
        stack.append(to)
    route, at = [], WAY_ON
    while at:
        route.append(at)
        at = came[at]
    return open_, route[::-1], dice


def maze():
    # The first maze whose way through is long enough to lose yourself, short enough to like.
    seed = next(i for i in range(9999) if 15 <= len(plan_maze(i)[1]) <= 17 and len({c for c, u in plan_maze(i)[1]}) == 4)
    open_, route, dice = plan_maze(seed)
    inner = sorted({_between(a, b) for c in range(4) for u in range(1, 12) for a in [(c, u)] for b in _beside(a)} - open_)
    # A few more ways round, so that nobody has to turn back far, and some panes of clear glass.
    dice.shuffle(inner)
    open_ |= set(inner[:4])
    glass = set(inner[4:11])
    upright, slanted = [1] * 35, [1] * 48
    for kind, i in open_:
        (slanted if kind == "s" else upright)[i] = 0
    for kind, i in glass:
        (slanted if kind == "s" else upright)[i] = 2
    upright[0 * 7 + 4], upright[4 * 7 + 1] = 3, 3
    solid = []
    for line in range(5):
        for j in range(7):
            u = 2 * j + (0 if line % 2 == 0 else 1)
            if upright[line * 7 + j] in (1, 2) and 1 <= u <= 11:
                solid.append(hit(0.04, 2.6, PANE - 0.06, line * ACROSS, 0, u * PANE / 2))
    for c in range(4):
        for u in range(12):
            if slanted[c * 12 + u]:
                down = (u + c) % 2 == 1 # Goes from the west at u to the east at u + 1.
                solid.append(b(PANE - 0.06, 2.6, 0.04, (c + 0.5) * ACROSS, 0, (u + 0.5) * PANE / 2, "none", solid=True, turn=[0, -30 if down else 30, 0]))
    return solid, "".join(map(str, upright)), "".join(map(str, slanted)), route


MAZE_SOLID, UPRIGHT, SLANTED, ROUTE = maze()


def maze_spot(cell):
    """The middle of a triangle on the floor's plan."""
    c, u = cell
    x = (c + 1 / 3 if _base(c, u) == c else c + 2 / 3) * ACROSS
    return [round(MAZE[0] + x, 3), round(MAZE[1] + u * PANE / 2, 3)]


# --- The turning barrel. Its origin is on the floor under its middle, and it lies along x.

ROUND, HIGH, LONG = 1.15, 1.2, 2.7 # Radius, height of the middle, length.


def barrel_end(x, mat):
    """The wall round the barrel's mouth, in two halves."""
    left = [[0, 3.74], [-1.33, 3.74], [-1.33, 0], [-0.35, 0]] + [[a, y] for a, y in arc(0, HIGH, ROUND + 0.02, 252, 90, 20)]
    right = [[1.6 if a == -1.33 else -a, y] for a, y in left] # The north side has more to fill.
    rim = [[0, HIGH + (ROUND + 0.015) * math.cos(a), (ROUND + 0.015) * math.sin(a)] for a in np.linspace(math.radians(-162), math.radians(162), 34)]
    return [prism(left, 0.08, x, 0, 0, mat, turn=[0, 90, 0]), prism(right, 0.08, x, 0, 0, mat, turn=[0, 90, 0]),
            tube(rim, 0.055, GOLD, x)]


def barrel():
    parts = barrel_end(-LONG / 2 - 0.05, WALL["coral"]) + barrel_end(LONG / 2 + 0.05, WALL["coral"])
    for side in (-1, 1):
        parts += [b(0.16, 0.05, 0.9, side * (LONG / 2 + 0.06), 0, 0, IRON), b(0.12, 0.012, 0.9, side * (LONG / 2 + 0.06), 0.05, 0, GOLD),
                  hit(0.1, 2.4, 0.42, side * (LONG / 2 + 0.05), 0, -1.12), hit(0.1, 2.4, 0.42, side * (LONG / 2 + 0.05), 0, 1.12)]
        # The maker's plate, and the box of the lever.
        parts += [b(0.05, 0.34, 0.2, side * (LONG / 2 + 0.11), 1.02, 1.06, IRON, r=0.01)]
    # What the feet feel: level in the middle and rising to the sides, like the staves.
    parts += [hit(LONG + 0.2, 0.05, 0.8, 0, 0, 0)]
    for side in (-1, 1):
        parts += [b(LONG, 0.05, 0.42, 0, 0.055, side * 0.58, "none", solid=True, turn=[-24 * side, 0, 0]), hit(LONG, 2.0, 0.05, 0, 0, side * 0.92)]
    return parts


# --- The tilted room. Everything is built upright and then leaned as one piece. The floor
# climbs toward the east. Its origin is where the floor begins, halfway between north and south.

LEAN = 11
RL, RD, RH = 5.6, 4.3, 2.55 # Length up the slope, width and height.
TILT_AT = (2.2, -12.65)


def tilted():
    boards, panel, paper_, plaster = (f"pier_fun_house_lean_{n}" for n in ("boards", "panel", "paper", "plaster"))
    w = RD / 2
    p = [s(RL, 0.08, RD, RL / 2, -0.08, 0, boards), s(RL + 0.1, 0.06, RD, RL / 2, RH, 0, plaster),
         s(RL, RH, 0.06, RL / 2, 0, -w, paper_), s(RL, RH, 0.06, RL / 2, 0, w, paper_), s(0.06, RH, RD, RL, 0, 0, paper_)]
    # The west wall has the two doorways.
    for z0, z1 in ((-w, -1.25), (0.05, 1.05), (2.05, w)):
        p.append(s(0.06, RH, z1 - z0, 0, 0, (z0 + z1) / 2, paper_))
    for z0, z1 in ((-1.25, 0.05), (1.05, 2.05)):
        p.append(s(0.06, RH - 2.1, z1 - z0, 0, 2.1, (z0 + z1) / 2, paper_))
        p += [b(0.11, 0.09, z1 - z0 + 0.2, 0, 2.08, (z0 + z1) / 2, CREAM), b(0.11, 2.1, 0.08, 0, 0, z0 - 0.02, CREAM), b(0.11, 2.1, 0.08, 0, 0, z1 + 0.02, CREAM)]
    # Boards to the height of a chair, a rail over them, and trim at the floor and ceiling.
    for x, z, a, c in ((RL / 2, -w + 0.04, RL, 0.02), (RL / 2, w - 0.04, RL, 0.02), (RL - 0.04, 0, 0.02, RD), (0.04, -1.72, 0.02, 0.84), (0.04, 0.55, 0.02, 0.9)):
        p += [b(a, 0.86, c, x, 0, z, panel), b(a + 0.02, 0.05, c + 0.03, x, 0.86, z, CREAM), b(a + 0.01, 0.13, c + 0.012, x, 0, z, CREAM), b(a, 0.07, c + 0.03, x, RH - 0.07, z, CREAM)]
    # A window that looks out on a wall, and shelves.
    p += [b(0.03, 0.95, 0.8, RL - 0.05, 1.05, -0.95, DARK)] + [b(0.05, h_, d_, RL - 0.06, y, z, CREAM) for h_, d_, y, z in (
        (0.07, 0.94, 1.0, -0.95), (0.07, 0.94, 1.98, -0.95), (1.0, 0.07, 1.0, -1.38), (1.0, 0.07, 1.0, -0.52), (0.95, 0.03, 1.05, -0.95), (0.03, 0.8, 1.5, -0.95))]
    p += canvas_curtain(RL - 0.1, -1.5) + canvas_curtain(RL - 0.1, -0.4)
    # The long track. It climbs toward the west, and balls climb with it.
    p += turned(track(), [0, 0, -TRACK], (2.9, 0.78, 0))
    for x in (1.35, 4.45):
        p += [b(0.05, 0.86 + (2.9 - x) * 0.087, 0.05, x, 0, z, CEDAR) for z in (-1.86, -1.62)] + [b(0.04, 0.05, 0.24, x, 0.3, -1.74, CEDAR)]
    p += [hit(3.9, 1.1, 0.4, 2.9, 0, -1.88)]
    # Baskets at both ends of the track.
    for x, y in ((1.02, 0.52), (4.86, 0.42)):
        p += [lathe([[0.12, 0], [0.17, 0.02], [0.19, 0.24], [0.2, 0.25], [0.18, 0.25], [0.155, 0.03], [0.001, 0.025]], x, y, -1.74, "#8a6a42 r0.95", sides=16)]
        p += [cyl(0.05, y, x, 0, -1.74, CEDAR), cyl(0.3, 0.03, x, 0, -1.74, CEDAR), cyl(0.26, 0.02, x, y - 0.02, -1.74, CEDAR)]
    # The table and its chair.
    p += [cyl(1.0, 0.04, 3.7, 0.72, 0.3, CEDAR), cyl(0.09, 0.7, 3.7, 0.03, 0.3, DARKWOOD), lathe([[0.3, 0], [0.28, 0.04], [0.09, 0.08], [0.05, 0.14]], 3.7, 0, 0.3, DARKWOOD, sides=16),
          hit(0.72, 0.76, 0.72, 3.7, 0, 0.3)]
    p += [cyl(0.24, 0.012, 3.55, 0.76, 0.14, CREAM), cyl(0.18, 0.02, 3.55, 0.765, 0.14, "#e4d8bc r0.4"), cyl(0.24, 0.012, 3.95, 0.76, 0.5, CREAM)]
    p += chair(4.62, 0.3, -90)
    # The sink on the south wall. Its bucket hangs where the water goes.
    p += [s(0.62, 0.05, 0.42, 3.35, 0.82, w - 0.24, "#d6cdb8 r0.35"), b(0.56, 0.02, 0.36, 3.35, 0.862, w - 0.24, "#a89c84 r0.5"),
          b(0.66, 0.07, 0.03, 3.35, 0.83, w - 0.46, "#d6cdb8 r0.35"), b(0.62, 0.44, 0.03, 3.35, 0.87, w - 0.05, "#d6cdb8 r0.35")]
    p += [b(0.05, 0.82, 0.05, 3.35 + dx, 0, w - 0.4, IRON) for dx in (-0.26, 0.26)]
    p += [tube([[0, 0, 0.1], [0, 0.1, 0.1], [0, 0.15, 0.06], [0, 0.15, -0.08], [0, 0.11, -0.12]], 0.014, GOLD, 3.35, 1.1, w - 0.18)]
    p += [lathe([[0.1, 0], [0.13, 0.22], [0.137, 0.225], [0.12, 0.215], [0.09, 0.02], [0.001, 0.02]], 2.8, 0.62, w - 0.29, RUSTY["teal"], sides=16),
          tube([[-0.13, 0.21, 0], [-0.1, 0.4, 0], [0, 0.46, 0], [0.1, 0.4, 0], [0.13, 0.21, 0]], 0.006, IRON, 2.8, 0.62, w - 0.29), b(0.03, 0.03, 0.27, 2.8, 1.06, w - 0.16, IRON)]
    # A broom that stands by itself, as straight as a plumb line. That's the joke.
    p += turned([cyl(0.028, 1.15, 1.55, 0.28, 1.25, WOOD), lathe([[0.13, 0], [0.12, 0.06], [0.04, 0.24], [0.02, 0.3]], 1.55, 0, 1.25, "#a8874a r0.95", sides=10), cyl(0.09, 0.03, 1.55, 0.2, 1.25, CORAL)], [0, 0, -LEAN], (1.55, 0, 1.25))
    # A hat stand by the east wall, and a shelf of bottles.
    p += [s(0.2, 0.04, 1.3, RL - 0.14, 1.25, 1.2, CEDAR)] + [b(0.16, 0.12, 0.03, RL - 0.12, 1.13, z, CEDAR) for z in (0.7, 1.7)]
    for i, (h_, c) in enumerate(((0.2, TEAL), (0.15, CORAL), (0.24, TEAL), (0.13, CREAM), (0.19, CORAL))):
        p.append(lathe([[0.035, 0], [0.036, h_ * 0.62], [0.013, h_ * 0.78], [0.013, h_], [0.001, h_]], RL - 0.14, 1.29, 0.72 + i * 0.23, c, sides=12))
    room_ = turned(p, [0, 0, LEAN])
    # Upright again: cheeks that close the gap between the leaning wall and the straight one.
    cheek = [[0.0, 0], [-0.54, 0], [-0.54, 2.35], [-0.46, 2.35]]
    room_ += [prism(cheek, 0.05, 0, 0, z, WALL["navy"]) for z in (-1.28, 0.08, 1.02, 2.08)]
    room_ += [hit(0.36, 2.3, 0.05, -0.36, 0, z) for z in (-1.28, 0.08, 1.02, 2.08)]
    return room_


TRACK = 5 # Degrees the track climbs toward the west, in the room's eyes. It really falls LEAN - TRACK.


def track():
    p = [b(3.4, 0.03, 0.2, 2.9, 0.86, -1.74, CEDAR)] + [b(3.4, 0.07, 0.02, 2.9, 0.86, z, GOLD if z < -1.7 else CEDAR) for z in (-1.845, -1.635)]
    return p + [b(0.012, 0.004, 0.16, 1.4 + i * 0.3, 0.89, -1.74, CREAM) for i in range(11)]


def canvas_curtain(x, z):
    return [cyl(0.055, 1.2, x + (i % 2) * 0.02, 0.92, z - 0.1 + i * 0.045, CORAL) for i in range(5)]


def chair(x, z, yaw):
    p = [s(0.42, 0.04, 0.42, 0, 0.44, 0, CEDAR, r=0.015)] + [b(0.04, 0.44, 0.04, a, 0, c, DARKWOOD) for a in (-0.17, 0.17) for c in (-0.17, 0.17)]
    p += [b(0.04, 0.5, 0.035, a, 0.46, -0.18, DARKWOOD) for a in (-0.17, 0.17)] + [b(0.4, 0.09, 0.03, 0, y, -0.18, CEDAR, r=0.01) for y in (0.84, 0.66)]
    return moved(turned(p, [0, yaw, 0]), x, 0, z)


# --- The sea under the bridge. The bridge itself moves, so its script builds it.

BRIDGE = (-0.3, -8.8) # Middle.
BRIDGE_LONG, BRIDGE_WIDE = 3.4, 1.3


def bridge():
    w, l = BRIDGE_WIDE / 2, BRIDGE_LONG / 2
    p = []
    for z, side in ((-l, -1), (l, 1)): # Landing stages at both ends, with bollards.
        p += [b(BRIDGE_WIDE + 0.1, 0.03, 0.2, 0, 0, z + side * 0.03, "pier_boards")]
        for x in (-w - 0.12, w + 0.12):
            p += [lathe([[0.085, 0], [0.085, 0.75], [0.06, 0.8], [0.06, 0.92], [0.1, 0.95], [0.1, 1.02], [0.001, 1.06]], x, 0, z, WOOD, sides=14),
                  tube([[0.09 * math.cos(a), 0.83 + a * 0.004, 0.09 * math.sin(a)] for a in np.linspace(0, 6 * math.pi, 40)], 0.016, "#a89468 r0.95", x, 0, z), hit(0.16, 1.05, 0.16, x, 0, z)]
    p += [hit(0.05, 1.05, BRIDGE_LONG, x, 0, 0) for x in (-w - 0.06, w + 0.06)]
    # Boxes that hold the sea in, painted like a harbor wall.
    for x0, x1 in ((-1.83, -w - 0.2), (w + 0.2, 1.83)):
        p.append(b(x1 - x0, 0.02, BRIDGE_LONG, (x0 + x1) / 2, 0, 0, "#14282f r0.6"))
        for z in (-l - 0.05, l + 0.05):
            p.append(s(x1 - x0, 0.46, 0.07, (x0 + x1) / 2, 0, z, WALL["teal"]))
            p.append(b(x1 - x0, 0.05, 0.13, (x0 + x1) / 2, 0.46, z, GOLD))
    return p


# --- Air jets and the hat's stand, at the foot of the bridge.

def jets():
    p = []
    for x, z in JETS:
        p += [cyl(0.34, 0.012, x, 0, z, GOLD), cyl(0.24, 0.016, x, 0, z, IRON)] + [b(0.2, 0.004, 0.016, x, 0.016, z - 0.075 + i * 0.03, DARK) for i in range(6)]
    # The stand, a tailor's dummy of a post with a brass pipe up its back.
    p += [lathe([[0.2, 0], [0.2, 0.04], [0.06, 0.1], [0.045, 0.2], [0.05, 0.9], [0.1, 1.0], [0.05, 1.08], [0.05, 1.16], [0.085, 1.24], [0.09, 1.34], [0.05, 1.42], [0.001, 1.43]], 0, 0, 0, CEDAR, sides=20),
          tube([[0.1, 0.02, -0.1], [0.1, 0.9, -0.1], [0.06, 1.1, -0.06], [0.03, 1.38, -0.03]], 0.012, GOLD), hit(0.24, 1.4, 0.24, 0, 0, 0)]
    return p


JETS = [[0.95, -1.05], [1.5, -0.35], [2.1, -0.9]] # From the stand.

# --- The parlor. Built the right way up, then turned over about its middle.

PARLOR = (4.78, -7.72)
PW, PD, PH = 6.24, 5.24, 3.0


def armchair(x, z, yaw):
    p = [b(0.78, 0.26, 0.74, 0, 0.14, 0, PLUM, r=0.05), b(0.52, 0.16, 0.54, 0, 0.36, 0.07, PLUM, r=0.06), b(0.76, 0.62, 0.2, 0, 0.36, -0.28, PLUM, r=0.08, turn=[-8, 0, 0])]
    p += [b(0.14, 0.3, 0.7, a, 0.34, 0.02, PLUM, r=0.06) for a in (-0.33, 0.33)] + [cyl(0.05, 0.14, a, 0, c, DARKWOOD) for a in (-0.32, 0.32) for c in (-0.3, 0.3)]
    return moved(turned(p, [0, yaw, 0]), x, 0, z)


def parlor():
    w, d = PW / 2, PD / 2
    up = [s(PW, 0.08, PD, 0, -0.08, 0, "pier_boards")] # Their floor, over your head
    for x, z, a, c in ((0, -d + 0.03, PW, 0.03), (0, d - 0.03, PW, 0.03), (-w + 0.03, 0, 0.03, PD), (w - 0.03, 0, 0.03, PD)):
        up.append(b(a, 0.16, c, x, 0, z, CEDAR))
    # Turning over swaps east and west, so x here is the other way round.
    up += armchair(-1.15, -0.35, 90) + armchair(1.15, -0.35, -90)
    # Between the chairs: a table with the gramophone and the tea.
    up += [cyl(0.78, 0.03, 0, 0.55, -0.35, CEDAR), cyl(0.06, 0.52, 0, 0.03, -0.35, DARKWOOD), lathe([[0.24, 0], [0.22, 0.04], [0.05, 0.09]], 0, 0, -0.35, DARKWOOD, sides=16),
           b(0.32, 0.13, 0.32, 0.1, 0.58, -0.43, CEDAR, r=0.01), b(0.34, 0.02, 0.34, 0.1, 0.58, -0.43, GOLD)]
    for x, z in ((-0.24, -0.2), (0.05, -0.1)):
        up += [cyl(0.12, 0.01, x, 0.58, z, "#d6cdb8 r0.3"), lathe([[0.022, 0], [0.036, 0.02], [0.042, 0.05], [0.038, 0.05], [0.001, 0.01]], x, 0.59, z, "#d6cdb8 r0.3", sides=12)]
    # A standing lamp's foot and stem, a bookcase, and a fern.
    up += [cyl(0.3, 0.03, 2.0, 0, 0.75, GOLD), cyl(0.03, 1.2, 2.0, 0.03, 0.75, GOLD)]
    up += bookcase(-2.0, d - 0.18, 180)
    up += [lathe([[0.1, 0], [0.15, 0.2], [0.17, 0.21], [0.14, 0.2], [0.001, 0.17]], -2.6, 0, -2.15, "#7a4b32 r0.9", sides=16)]
    for i in range(14):
        a, h_ = i * 2.4, 0.34 + (i % 4) * 0.07
        x, z = math.cos(a), math.sin(a)
        up.append(tube([[0, 0, 0], [x * 0.08, h_ * 0.8, z * 0.08], [x * 0.2, h_, z * 0.2], [x * 0.32, h_ * 0.72, z * 0.32]], 0.011, "#4c5a34 r0.9", -2.6, 0.18, -2.15, sides=4))
    # The fireplace, on the south wall.
    up += fireplace(1.1, d - 0.03)
    # The tall clock's case, on the west wall, which is east here.
    up += moved(turned(clock_case(), [0, -90, 0]), w - 0.17, 0, 0.3)
    # Frames: the brick doorway in the north wall, and the window in the east one.
    up += [b(0.1, 2.12, 0.1, x, 0, -d + 0.07, CREAM) for x in (0.55, 1.55)] + [b(1.16, 0.12, 0.11, 1.05, 2.1, -d + 0.07, CREAM), b(0.9, 2.1, 0.02, 1.05, 0, -d + 0.025, "greenhouse_brick")]
    up += [b(0.08, h_, d_, -w + 0.05, y, z, CREAM) for h_, d_, y, z in ((0.08, 1.1, 0.78, 1.55), (0.08, 1.02, 1.96, 1.55), (1.2, 0.08, 0.8, 1.06), (1.2, 0.08, 0.8, 2.04), (1.1, 0.03, 0.85, 1.55), (0.03, 0.96, 1.4, 1.55))]
    over = turned(up, [0, 0, 180], (0, PH / 2, 0))
    # Your floor is their ceiling: plaster, with a molding round it and a rose in the middle.
    p = [b(PW, 0.012, PD, 0, 0, 0, WALL["cream"])]
    for x, z, a, c in ((0, -d + 0.35, PW - 0.62, 0.05), (0, d - 0.35, PW - 0.62, 0.05), (-w + 0.35, 0, 0.05, PD - 0.7), (w - 0.35, 0, 0.05, PD - 0.7)):
        p.append(b(a, 0.022, c, x, 0, z, ASH))
    p.append(lathe([[0.62, 0.012], [0.6, 0.03], [0.5, 0.03], [0.46, 0.016], [0.36, 0.016], [0.32, 0.035], [0.14, 0.05], [0.06, 0.09]], 0, 0, 0.9, ASH, sides=32))
    p += [sph(0.07, 0.03, 0.07, math.cos(a) * 0.42, 0.012, 0.9 + math.sin(a) * 0.42, ASH, sides=8) for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
    # The chandelier hangs up out of it.
    p += [cyl(0.03, 0.62, 0, 0.06, 0.9, GOLD), sph(0.13, 0.13, 0.13, 0, 0.3, 0.9, GOLD, sides=14), sph(0.18, 0.12, 0.18, 0, 0.62, 0.9, GOLD, sides=14), hit(0.42, 1.0, 0.42, 0, 0, 0.9)]
    for i in range(6):
        x, z = math.cos(i * math.pi / 3), math.sin(i * math.pi / 3)
        p.append(tube([[x * 0.05, 0, z * 0.05], [x * 0.16, 0.1, z * 0.16], [x * 0.29, 0.05, z * 0.29], [x * 0.33, -0.08, z * 0.33]], 0.011, GOLD, 0, 0.66, 0.9))
        p.append(lathe([[0.03, 0], [0.012, 0.04], [0.012, 0.09]], x * 0.33, 0.5, 0.9 + z * 0.33, ASH, sides=10))
    # Paper on the walls, with holes for the ways through.
    paper_ = "pier_fun_house_paper"
    for x, z, a, c, y, h_ in ((-0.46, -d + 0.006, 5.32, 0.012, 0, PH), (2.84, -d + 0.006, 0.56, 0.012, 0, PH), (2.38, -d + 0.006, 0.36, 0.012, 0.44, PH - 0.44),
                              (0, d - 0.006, PW, 0.012, 0, PH),
                              (-w + 0.006, -0.8, 0.012, 3.64, 0, PH), (-w + 0.006, 2.37, 0.012, 0.5, 0, PH), (-w + 0.006, 1.57, 0.012, 1.1, 2.2, PH - 2.2),
                              (w - 0.006, -2.05, 0.012, 1.14, 0, PH), (w - 0.006, 1.37, 0.012, 2.5, 0, PH), (w - 0.006, -0.68, 0.012, 1.6, 2.7, 0.3)):
        p.append(b(a, h_, c, x, y, z, paper_))
    # Molding at the foot of the walls, where a ceiling has it.
    for x, z, a, c in ((-0.5, -d + 0.04, 5.2, 0.08), (0, d - 0.04, PW, 0.08), (-w + 0.04, -0.82, 0.08, 3.56), (w - 0.04, -2.06, 0.08, 1.06), (w - 0.04, 1.4, 0.08, 2.4)):
        p += [b(a, 0.05, c, x, 0, z, ASH), b(a - 0.01, 0.1, c - 0.03, x + (0 if c < 0.1 else math.copysign(0.015, x)), 0, z + (math.copysign(0.015, z) if c < 0.1 else 0), ASH)]
    # The very small door's frame.
    p += [b(0.05, 0.44, 0.05, 2.38 + e, 0, -d + 0.03, CREAM) for e in (-0.2, 0.2)] + [b(0.46, 0.05, 0.05, 2.38, 0.43, -d + 0.03, CREAM)]
    return over + p


def bookcase(x, z, yaw):
    p = [s(1.0, 1.7, 0.03, 0, 0, -0.13, DARKWOOD)] + [s(0.04, 1.75, 0.3, a, 0, 0, CEDAR) for a in (-0.5, 0.5)] + [s(1.0, 0.03, 0.28, 0, y, 0, CEDAR) for y in (0.05, 0.48, 0.9, 1.32, 1.72)]
    dice = random.Random(4)
    for y in (0.08, 0.51, 0.93, 1.35):
        a = -0.46
        while a < 0.4:
            t, h_ = dice.uniform(0.025, 0.06), dice.uniform(0.2, 0.31)
            if dice.random() < 0.88:
                p.append(b(t - 0.003, h_, 0.17, a + t / 2, y, 0.01, dice.choice([PLUM, TEAL, DARKWOOD, CEDAR, "#b3a48c r0.8"])))
            a += t
    return moved(turned(p, [0, yaw, 0]), x, 0, z)


def fireplace(x, z):
    stone = "#b3a48c r0.8"
    p = [s(0.22, 1.05, 0.26, a, 0, -0.13, stone) for a in (-0.55, 0.55)] + [s(1.32, 0.22, 0.28, 0, 0.88, -0.14, stone), s(1.5, 0.05, 0.36, 0, 1.1, -0.18, stone), b(0.88, 0.88, 0.02, 0, 0, -0.01, DARK), b(1.3, 0.03, 0.5, 0, 0, -0.25, stone)]
    p += [cyl(0.09, 0.5, a, 0.1 + y, -0.13, "#2a1d17 r0.95", turn=[0, 20 * k, 90]) for a, y, k in ((0, -0.2, 1), (0.03, -0.12, -1), (-0.05, -0.05, 0.4))]
    p += [sph(0.12, 0.06, 0.1, a, 0.04, -0.15, "#ff6a28 g1.1", sides=8) for a in (-0.18, -0.03, 0.12, 0.2)]
    p += [b(0.02, 0.3, 0.02, a, 0, -0.27, IRON) for a in (-0.3, -0.15, 0, 0.15, 0.3)] + [b(0.7, 0.02, 0.02, 0, 0.2, -0.27, IRON)]
    p += [lathe([[0.035, 0], [0.05, 0.03], [0.06, 0.14], [0.025, 0.2], [0.035, 0.24], [0.001, 0.1]], a, 1.15, -0.18, c, sides=14) for a, c in ((-0.55, TEAL), (0.55, TEAL))]
    return moved(p, x, 0, z)


def clock_case():
    """A tall clock, open in front where its pendulum swings. Its face is made by the script."""
    p = [s(0.5, 0.34, 0.3, 0, 0, 0, CEDAR), s(0.38, 1.1, 0.03, 0, 0.34, -0.12, DARKWOOD), s(0.52, 0.56, 0.28, 0, 1.42, 0, CEDAR), b(0.6, 0.05, 0.33, 0, 1.98, 0, CEDAR, r=0.012),
         b(0.54, 0.04, 0.32, 0, 1.4, 0, GOLD), b(0.54, 0.04, 0.32, 0, 0.33, 0, GOLD), hit(0.42, 1.1, 0.26, 0, 0.34, 0)]
    p += [b(0.05, 1.08, 0.24, a, 0.35, 0, CEDAR) for a in (-0.19, 0.19)] + [sph(0.09, 0.12, 0.09, a, 2.02, 0.05, GOLD, sides=10) for a in (-0.24, 0, 0.24)]
    return p


# --- Outside: the front, which is a house standing on its chimney

def front():
    """Faces +Z. Its way in is 1.6 m wide, at the middle."""
    p = []
    half, eaves, roof = 3.05, 1.45, "#7a4a3e r0.9"
    for side in (-1, 1): # The walls above, and the roof pointing at the ground
        p += [b(half - 0.86, 3.72 - eaves, 0.05, side * (half + 0.86) / 2, eaves, 0.025, WALL["cream"])]
        rows = 6
        for i in range(rows):
            y = eaves - (i + 1) * (eaves / rows)
            wide = (half + 0.25) * (1 - i / rows * 0.72) - 0.86
            n = max(1, round(wide / 0.24))
            for k in range(n):
                if (i * 5 + k * 3 + (side > 0)) % 17 == 4: # A slate is missing.
                    continue
                p.append(b(wide / n - 0.012, eaves / rows + 0.05, 0.02, side * (0.86 + wide * (k + 0.5) / n), y, 0.02 + 0.006 * (k % 2), [roof, "#6d4238 r0.95"][(k * k + i * 3) % 3 % 2], turn=[4, 0, 0]))
        p.append(b(half - 0.7, 0.09, 0.11, side * (half + 0.9) / 2, eaves - 0.03, 0.05, CREAM))
        # A window, upside down, with its flower box above it
        x = side * 1.95
        p += [b(0.8, 0.95, 0.02, x, 1.9, 0.055, "#20242c r0.25")] + [b(0.9, 0.07, 0.05, x, y, 0.07, CORAL) for y in (1.85, 2.83)] + [b(0.07, 1.0, 0.05, x + a, 1.87, 0.07, CORAL) for a in (-0.42, 0.42)]
        p += [b(0.03, 0.95, 0.03, x, 1.9, 0.07, CREAM), b(0.8, 0.03, 0.03, x, 2.36, 0.07, CREAM), b(1.0, 0.18, 0.12, x, 2.9, 0.1, WALL["teal"])]
        for i in range(9):
            a = x - 0.42 + i * 0.105
            p += [tube([[0, 0.16, 0], [0.01, 0.06, 0.02], [0, 0, 0.03]], 0.006, "#59683c r0.95", a, 2.74, 0.12, sides=4), sph(0.06, 0.05, 0.05, a, 2.7 + (i % 3) * 0.02, 0.15, [CORAL, "#8a7a68 r0.95", CREAM][i % 3], sides=8)]
        for a in (-0.56, 0.56):
            p += [b(0.2, 1.0, 0.03, x + a, 1.87, 0.06, TEAL)] + [b(0.16, 0.012, 0.015, x + a, 1.93 + k * 0.09, 0.08, "#59683c r0.95") for k in range(10)]
    # The chimney it stands on, and the grass over everything
    p += [s(0.44, 0.62, 0.15, -2.45, 0, 0.075, "greenhouse_brick"), b(0.54, 0.09, 0.19, -2.45, 0, 0.09, "#8a7a68 r0.95"), b(half * 2 + 0.1, 0.14, 0.09, 0, 3.58, 0.05, "#59683c r0.95")]
    p += [prism([[-0.05, 0.16], [0.05, 0.16], [0.012, 0], [-0.004, 0]], 0.02, -half + 0.1 + i * 0.118, 3.44 + (i % 3) * 0.02, 0.09, "#59683c r0.95") for i in range(51)]
    # Trim round the way in
    p += [s(0.12, 2.74, 0.12, x, 0, 0.06, CORAL) for x in (-0.88, 0.88)] + [b(1.9, 0.1, 0.14, 0, 2.7, 0.07, CORAL)]
    p += [sph(0.045, 0.045, 0.045, x, 0.35 + i * 0.2, 0.13, DEAD_BULB if (i * 5 + (x > 0)) % 7 == 2 else BULB, sides=6) for x in (-0.88, 0.88) for i in range(12)]
    return p


# --- The hall of mirrors

FRAMES = [("tall", 4.6), ("squat", 6.6), ("true", 8.6), ("wavy", 10.6), ("over", 12.6)]
HALL_X = -9.86


def mirror_wall():
    """The long wall the mirrors hang on, facing +X. Its origin is the hall's middle."""
    long, p = 10.2, []
    p += [s(0.1, 2.9, long, 0, 0, 0, WALL["navy"]), b(0.14, 0.2, long, 0.01, 0, 0, CORAL), b(0.16, 0.12, long + 0.1, 0.02, 2.86, 0, GOLD), b(0.13, 0.03, long, 0.01, 2.62, 0, GOLD)]
    p += [b(0.02, 2.5, long - 0.1, -0.06, 0.2, 0, "pier_boards")]
    for i in range(6): # Pilasters between the mirrors
        z = -5 + 2 * i
        p += [s(0.18, 2.86, 0.2, 0.05, 0, z, WALL["coral"]), b(0.22, 0.24, 0.26, 0.06, 0, z, CREAM), b(0.22, 0.12, 0.28, 0.06, 2.66, z, CREAM)]
        p += [b(0.012, 0.09, 0.09, 0.145, 0.5 + k * 0.38, z, [CREAM, BUTTER][k % 2], turn=[45, 0, 0]) for k in range(6)]
    return p


def mirror_frame(id):
    """An old gilt frame, 1.2 m wide. Faces +Z, on the floor."""
    p = [s(1.3, 0.24, 0.12, 0, 0.0, 0, CEDAR)]
    p += [b(0.1, 2.2, 0.09, x, 0.22, 0.02, GOLD, r=0.02) for x in (-0.6, 0.6)] + [b(1.3, 0.1, 0.09, 0, y, 0.02, GOLD, r=0.02) for y in (0.2, 2.36)]
    p += [prism([[-0.4, 0], [0.4, 0], [0.24, 0.09], [0.12, 0.12], [0.0, 0.18], [-0.12, 0.12], [-0.24, 0.09]], 0.04, 0, 2.44, 0.02, GOLD), sph(0.12, 0.12, 0.05, 0, 2.47, 0.05, CORAL, sides=12)]
    p += [sph(0.08, 0.08, 0.05, x, y, 0.06, GOLD, sides=10) for x in (-0.6, 0.6) for y in (0.21, 2.37)]
    return p


def arch():
    """The way into the hall, for the north end. Faces +Z. Its opening is 2.5 m wide."""
    p = []
    for x in (-1.45, 1.45):
        p += [s(0.3, 2.7, 0.3, x, 0, 0, WALL["teal"]), b(0.38, 0.22, 0.38, x, 0, 0, CREAM), b(0.38, 0.1, 0.38, x, 2.6, 0, GOLD), sph(0.24, 0.24, 0.24, x, 2.72, 0, CORAL, sides=14)]
        p += [prism([[0, 0.24], [0.1, 0.12], [0, 0], [-0.1, 0.12]], 0.02, x, 0.5 + k * 0.42, 0.155, [CREAM, BUTTER, CORAL][k % 3]) for k in range(5)]
        p += [prism([[0, 0.24], [0.1, 0.12], [0, 0], [-0.1, 0.12]], 0.02, x, 0.5 + k * 0.42, -0.155, [CREAM, BUTTER, CORAL][k % 3]) for k in range(5)]
    # A wavy board over the top, as a mirror here would show it.
    top = [[x / 10 - 1.6, 0.5 + 0.1 * math.sin(x * 0.55)] for x in range(33)]
    low = [[x / 10 - 1.6, 0.0 + 0.1 * math.sin(x * 0.55 + 0.6)] for x in range(32, -1, -1)]
    p += [prism([[a, h_ + 0.1] for a, h_ in top + low], 0.08, 0, 2.6, 0, WALL["coral"])]
    p += [sph(0.045, 0.045, 0.045, a, 2.62 + h_ + 0.03, e * 0.05, DEAD_BULB if (i * 7) % 11 in (0, 4) else BULB, sides=6) for e in (-1, 1) for i, (a, h_) in enumerate((top[1::2]))]
    return p


def sailor_case():
    """The glass case, 0.84 m wide. The sailor inside is made by the script. Faces +Z."""
    p = [s(0.84, 0.78, 0.7, 0, 0, 0, WALL["navy"]), b(0.9, 0.1, 0.76, 0, 0, 0, CEDAR), b(0.9, 0.06, 0.76, 0, 0.76, 0, CEDAR, r=0.015), b(0.9, 0.08, 0.76, 0, 1.96, 0, CEDAR, r=0.015),
         b(0.8, 1.14, 0.02, 0, 0.82, -0.33, WALL["teal"]), hit(0.84, 1.2, 0.7, 0, 0.8, 0)]
    p += [b(0.05, 1.16, 0.05, x, 0.81, z, CEDAR) for x in (-0.4, 0.4) for z in (-0.32, 0.32)]
    p += [prism([[-0.45, 0], [0.45, 0], [0.38, 0.16], [0.2, 0.2], [0, 0.3], [-0.2, 0.2], [-0.38, 0.16]], 0.05, 0, 2.04, 0.34, CORAL)]
    p += [b(0.62, 0.3, 0.02, 0, 0.34, 0.36, CREAM, r=0.008), b(0.16, 0.12, 0.03, 0.2, 0.14, 0.36, GOLD, r=0.01), b(0.86, 0.02, 0.02, 0, 0.7, 0.36, GOLD)]
    return p


PROPS = {
    "pier_fun_house_guide": prop([], script="pier/fun_house_guide"),
    "pier_fun_house_maze": prop(MAZE_SOLID, script="pier/fun_house_maze"),
    "pier_fun_house_barrel": prop(barrel(), script="pier/fun_house_barrel"),
    "pier_fun_house_tilted": prop(tilted(), script="pier/fun_house_tilted"),
    "pier_fun_house_bridge": prop(bridge(), script="pier/fun_house_bridge"),
    "pier_fun_house_jets": prop(jets(), script="pier/fun_house_jets"),
    "pier_fun_house_parlor": prop(parlor(), script="pier/fun_house_parlor"),
    "pier_fun_house_front": prop(front(), script="pier/fun_house_front"),
    "pier_fun_house_picture": prop([], script="pier/fun_house_picture"),
    "pier_fun_house_wall": prop(mirror_wall()),
    "pier_fun_house_mirror": prop(mirror_frame(0), script="pier/fun_house_mirror"),
    "pier_fun_house_arch": prop(arch(), script="pier/fun_house_arch"),
    "pier_fun_house_sailor": prop(sailor_case(), script="pier/fun_house_sailor"),
}


def place():
    house = [
        P("fun_house_guide", "pier_fun_house_guide", 0, -10),
        P("fun_house_maze", "pier_fun_house_maze", *MAZE, upright=UPRIGHT, slanted=SLANTED),
        P("fun_house_barrel", "pier_fun_house_barrel", -0.3, -13.25),
        P("fun_house_tilted", "pier_fun_house_tilted", *TILT_AT),
        P("fun_house_bridge", "pier_fun_house_bridge", *BRIDGE),
        P("fun_house_jets", "pier_fun_house_jets", -1.72, -5.6),
        P("fun_house_parlor", "pier_fun_house_parlor", *PARLOR),
        P("fun_house_sea_west", "pier_fun_house_picture", -2.12, -8.5, 90, 0.42, picture="sea", width=6.6, height=3.3),
        P("fun_house_sea_east", "pier_fun_house_picture", 1.52, -8.65, -90, 0.42, picture="sea", width=3.7, height=3.3, share=0.56),
        sign("fun_house_hat_sign", -0.45, -5.1, 180, 1.95, "HOLD ON TO YOUR HAT", 1.7, 0.42, small="THE MANAGEMENT ALWAYS DOES", board="pier_wall_teal"),
        P("fun_house_front_west", "pier_fun_house_front", -8.1, -8.4, -90),
        P("fun_house_front_east", "pier_fun_house_front", 8.1, -8.4, 90),
    ]
    hall = [
        P("fun_house_hall_wall", "pier_fun_house_wall", HALL_X, 8.6),
        *[P(f"fun_house_mirror_{id}", "pier_fun_house_mirror", HALL_X + 0.12, z, 90, sort=id) for id, z in FRAMES],
        P("fun_house_arch_north", "pier_fun_house_arch", -7.5, 3.2, 180),
        P("fun_house_arch_south", "pier_fun_house_arch", -7.5, 14.0, 0),
        P("fun_house_sailor", "pier_fun_house_sailor", -9.62, 2.45, 150),
        *[string(f"fun_house_bulbs_{i}", -9.7, 3.6 + i * 3.3, 3.3, [3.9, 0, 1.6 * (-1) ** i]) for i in range(4)],
    ]
    walls = [
        wall("fun_house_wall_maze", [-2.19, -15], [-2.19, -5], WALL["navy"], [gap("way", 1.75, 1.6, 2.3)], thickness=0.1, height=3.75),
        wall("fun_house_wall_barrel", [-2.2, -11.86], [1.6, -11.86], WALL["navy"], thickness=0.08, height=3.75),
        wall("fun_house_wall_middle", [1.6, -15], [1.6, -5], WALL["navy"], [gap("tilted", 1.75, 1.3, 2.3), gap("deck", 3.9, 1.0, 2.3), gap("parlor", 8.85, 1.1, 2.2)], thickness=0.12, height=3.75),
        wall("fun_house_wall_parlor", [1.6, -10.4], [8, -10.4], WALL["navy"], [gap("small", 5.56, 0.36, 0.44)], thickness=0.12, height=3.75),
    ]
    lights = [
        Lt("fun_house_maze_a", -6.4, -7.6, 2.4, (0.2, 0.2), 0.5, 5, WARM, panel=False, rep=(2, 2, 2.8, -4.4)),
        Lt("fun_house_barrel_in", -1.9, -13.25, 2.6, (0.2, 0.2), 0.45, 3.4, ROSE, panel=False),
        Lt("fun_house_barrel_out", 1.36, -13.25, 2.6, (0.2, 0.2), 0.4, 3.2, SEA, panel=False),
        Lt("fun_house_tilted_a", 4.6, -12.5, 2.75, (0.2, 0.2), 0.8, 5.5, WARM, panel=False),
        Lt("fun_house_deck_a", -0.4, -10.6, 3.3, (0.2, 0.2), 0.7, 5, SEA, panel=False),
        Lt("fun_house_deck_b", -0.4, -6.6, 3.3, (0.2, 0.2), 0.8, 5, ROSE, panel=False),
        Lt("fun_house_parlor_a", 4.78, -6.8, 0.75, (0.2, 0.2), 0.8, 6, WARM, panel=False),
        Lt("fun_house_parlor_b", 6.8, -8.5, 1.6, (0.2, 0.2), 0.45, 4.5, WARM, panel=False),
        Lt("fun_house_hall_a", -7.4, 5.0, 3.2, (0.2, 0.2), 0.7, 5.5, WARM, panel=False, rep=(1, 3, 0, 3.8)),
    ]
    return {"props": on(STOREY, *house, *hall), "walls": on(STOREY, *walls), "lights": on(STOREY, *lights)}


def _view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 37, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


_a, _b = maze_spot(ROUTE[0]), maze_spot(ROUTE[6])
VIEWS = [
    _view("front_west", -10.2, -6.2, -40, 4), _view("front_east", 9.3, -5.2, 40, 4),
    _view("maze_in", _a[0], _a[1], -60), _view("maze_deep", _b[0], _b[1], 25),
    _view("barrel", -2.6, -13.25, -90, -4), _view("tilted", 2.6, -12.0, -80, 2), _view("tilted_back", 6.6, -13.6, 125, -8, 2.5), _view("tilted_sink", 4.4, -12.2, 195, -12, 2.2),
    _view("bridge", 0.9, -11.2, 155, -8), _view("jets", 0.9, -7.0, 125, -10), _view("bridge_north", -0.3, -6.0, 0, -8),
    _view("parlor", 7.4, -5.6, 60, 6), _view("parlor_door", 5.2, -6.2, 0, 14), _view("parlor_west", 5.6, -9.2, 120, 10), _view("small_door", 7.2, -9.3, 2, -48, 1.15), _view("small_door_near", 7.12, -9.75, 0, -12, 0.35),
    _view("hall", -6.6, 2.0, 160, 2), _view("hall_south", -6.6, 13.6, 25, 2), _view("sailor", -9.0, 1.45, 153, -4, 1.6),
    _view("mirror_tall", -8.0, 4.6, 90, -4), _view("mirror_squat", -8.0, 6.6, 90, -4), _view("mirror_true_first", -7.6, 8.9, 90, -4), _view("mirror_true", -7.6, 8.9, 90, -4), _view("mirror_wavy", -8.0, 10.6, 90, -4), _view("mirror_over", -7.6, 12.6, 90, -4),
]
