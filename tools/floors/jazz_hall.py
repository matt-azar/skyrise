"""The hall of the Lull: walls, ceiling and proscenium of the whole room, and in its middle the
tables, the booths, the dance floor and the follow spot. Scripts are in game/props/jazz_club/hall/.

Wall dressing is one prop for each side, measured on the plan and placed at (0, 0). Tables build
their cloths, lamps and telephones in table.gd, twice over: for a night, and for a raid.
"""
import random

from jazz_kit import *

H = "jazz_club/hall/"
PAPER_WALL, SKY, DRAPE, SMOKE = "jazz_hall_wall", "jazz_hall_ceiling", "jazz_hall_velvet", "jazz_hall_mirror"
WARM = "#ffcf9a g1.5" # A strip of lamps hidden in a cove.
GLASS_LIT = "#ffe0b4 g1.7"
TAN = "#8a5a3c r0.5"
FLOOR_AT = (-0.3, 9.9) # Middle of the dance floor.
TABLES = {1: (-11.25, 8.75), 2: (-11.35, 10.55), 3: (-8.55, 8.15), 4: (-8.4, 9.6), 5: (-8.6, 11.0), 6: (-5.6, 8.0), 7: (-5.45, 9.45), 8: (-5.6, 10.85)}
BOOTHS = {9: -9.9, 10: -6.7, 11: -3.5, 12: -0.3}
BOOTH_Z, TIER_TOP = 13.72, 0.3
STEPS = (-8.3, -5.1, -1.9)
WINDOWS = [-17.7 + 2.6 * i for i in range(10)] # Middles of the south windows.
NORTH, SOUTH, WEST = 5.7, 14.85, -19.85 # Faces of the walls.

PROPS = {}


# --- Shapes

def plan(points, y0, y1, mat, **k):
    """An outline on the plan, [x, z], given height from y0 to y1."""
    zs = [p[1] for p in points]
    deep, tall = max(zs) - min(zs), y1 - y0
    return prism([[x, max(zs) - z] for x, z in points], tall, 0, (y0 + y1) / 2 - deep / 2, (max(zs) + min(zs)) / 2, mat, turn=[-90, 0, 0], **k)


def ring(r, a0, a1, n):
    """Points around a circle on the plan. 0 is south, and it runs toward the east."""
    return [[r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), r * math.cos(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)]


def band(r0, r1, a0, a1, y0, y1, mat, n=14):
    return plan(ring(r1, a0, a1, n) + ring(r0, a0, a1, n)[::-1], y0, y1, mat)


def hoop(x, z, r0, r1, y0, y1, mat, sides=48):
    """A flat ring hanging from the ceiling."""
    return lathe([[r0, y1 - y0], [r0, 0], [r1, 0], [r1, y1 - y0]], x, y0, z, mat, sides=sides)


def fan(x, y, z, r, mat, n=7, deep=0.012, turn=0):
    """Half a sunburst, standing up."""
    parts = []
    for i in range(n):
        a = math.radians(90 + (i - (n - 1) / 2) * 180 / n)
        w = math.radians(180 / n * 0.36)
        parts.append(prism([[0.12 * r * math.cos(a), 0.12 * r * math.sin(a)], [r * math.cos(a - w), r * math.sin(a - w)], [r * 1.04 * math.cos(a), r * 1.04 * math.sin(a)], [r * math.cos(a + w), r * math.sin(a + w)]], deep, x, y, z, mat, turn=[0, turn, 0] if turn else None))
    return parts


class Side:
    """One wall seen from inside. Along it, u is the plan's x (or z on the west wall), and `out` is into the room."""

    def __init__(self, face, way): # way: "n" faces south, "s" faces north, "w" faces east.
        self.face, self.way = face, way

    def box(self, u0, u1, y0, y1, out, mat, start=0.0, **k):
        w, mid, o = u1 - u0, (u0 + u1) / 2, start + out / 2
        if self.way == "w":
            return b(out, y1 - y0, w, self.face + o, y0, mid, mat, **k)
        return b(w, y1 - y0, out, mid, y0, self.face + (o if self.way == "n" else -o), mat, **k)

    def outline(self, u, points, y0, y1, mat):
        """An outline on the plan, [along, out], given height."""
        turned = {"n": lambda a, o: [u + a, self.face + o], "s": lambda a, o: [u - a, self.face - o], "w": lambda a, o: [self.face + o, u - a]}[self.way]
        return plan([turned(*p) for p in points], y0, y1, mat)

    def profile(self, u0, u1, y, points, mat):
        """A molding: [out, up] points, run along the wall."""
        turn = {"n": -90, "s": 90, "w": 0}[self.way]
        mid = (u0 + u1) / 2
        x, z = (self.face, mid) if self.way == "w" else (mid, self.face)
        return prism(points, u1 - u0, x, y, z, mat, turn=[0, turn, 0] if turn else None)

    def wainscot(self, spans, high=1.1):
        parts = []
        for u0, u1 in spans:
            parts += [self.box(u0, u1, 0.14, high - 0.05, 0.022, LACQUER), self.box(u0, u1, 0, 0.14, 0.04, BLACK),
                      self.box(u0, u1, high - 0.05, high, 0.055, LACQUER), self.box(u0, u1, 0.14, 0.152, 0.03, COPPER)]
            for y in (0.86, 0.905, 0.95):
                parts.append(self.box(u0, u1, y, y + 0.014, 0.03, COPPER))
            n = max(round((u1 - u0) / 1.15), 1)
            for i in range(1, n):
                u = u0 + (u1 - u0) * i / n
                parts.append(self.box(u - 0.006, u + 0.006, 0.152, 0.86, 0.027, COPPER))
        return parts

    def pilaster(self, u, w=0.42, sconce=True, foot=1.1):
        """Fluted cream, with a stepped head, and a fan of lit glass on it."""
        half, flute = w / 2, w / 6
        points = [[-half, 0], [-half, 0.085]]
        for i in range(5):
            c = -half + flute * (i + 1)
            points += [[c - flute * 0.36, 0.085], [c, 0.055], [c + flute * 0.36, 0.085]]
        points += [[half, 0.085], [half, 0]]
        parts = [self.outline(u, points, foot, 4.05, CREAM), self.box(u - half - 0.03, u + half + 0.03, 0, foot, 0.1, LACQUER), self.box(u - half - 0.035, u + half + 0.035, foot - 0.03, foot, 0.115, COPPER)]
        for k, (grow, y0, y1, mat) in enumerate(((0.02, 4.05, 4.08, COPPER), (0.03, 4.08, 4.2, CREAM), (0.05, 4.2, 4.3, CREAM), (0.06, 4.3, 4.33, COPPER))):
            parts.append(self.box(u - half - grow, u + half + grow, y0, y1, 0.09 + grow * 0.7, mat))
        for off, y0, y1 in ((-0.1, 3.35, 3.85), (0, 3.2, 4.0), (0.1, 3.35, 3.85)):
            parts.append(self.box(u + off - 0.012, u + off + 0.012, y0, y1, 0.012, COPPER, start=0.08))
        if sconce:
            for k, (off, y0, y1) in enumerate(((-0.13, 2.18, 2.42), (-0.068, 2.14, 2.52), (0, 2.1, 2.6), (0.068, 2.14, 2.52), (0.13, 2.18, 2.42))):
                parts.append(self.box(u + off - 0.028, u + off + 0.028, y0, y1, 0.02, GLASS_LIT, start=0.17 - abs(off) * 0.45))
            for y, wide, out in ((2.1, 0.34, 0.2), (2.05, 0.24, 0.17), (2.0, 0.14, 0.13)):
                parts.append(self.box(u - wide / 2, u + wide / 2, y, y + 0.05, out, COPPER))
        return parts

    def mirror(self, u, w, y0=1.45, y1=3.85):
        """Smoky panels in a stepped copper frame."""
        parts = [self.box(u - w / 2 - 0.05, u + w / 2 + 0.05, y0 - 0.05, y1, 0.03, LACQUER), self.box(u - w * 0.36, u + w * 0.36, y1, y1 + 0.12, 0.03, LACQUER)]
        n = 3
        for i in range(n):
            a = u - w / 2 + w * i / n
            top = y1 - 0.03 + (0.1 if i == 1 else 0)
            for y2, y3 in ((y0, (y0 + top) / 2), ((y0 + top) / 2, top)):
                parts.append(self.box(a + 0.004, a + w / n - 0.004, y2 + 0.004, y3 - 0.004, 0.012, SMOKE, start=0.03))
        for v0, v1, y2, y3 in ((u - w / 2 - 0.062, u - w / 2 - 0.045, y0 - 0.06, y1), (u + w / 2 + 0.045, u + w / 2 + 0.062, y0 - 0.06, y1), (u - w / 2 - 0.062, u + w / 2 + 0.062, y0 - 0.062, y0 - 0.045), (u - w * 0.36, u + w * 0.36, y1 + 0.115, y1 + 0.132)):
            parts.append(self.box(v0, v1, y2, y3, 0.05, COPPER))
        return parts

    def cove(self, u0, u1):
        curve = [[0.6 - 0.5 * math.cos(math.radians(a)), 0.17 + 0.526 * math.sin(math.radians(a))] for a in range(0, 91, 15)]
        return [self.profile(u0, u1, 4.5, [[0, 0], [0.1, 0], [0.1, 0.17], *curve[1:], [0.6, 0.7], [0, 0.7]], SKY),
                self.box(u0, u1, 4.33, 4.5, 0.03, LACQUER), self.box(u0, u1, 4.48, 4.52, 0.16, COPPER), self.box(u0, u1, 4.3275, 4.35, 0.05, COPPER),
                self.box(u0, u1, 4.52, 4.55, 0.05, WARM, start=0.105)] + \
               [self.box(u - 0.05, u + 0.05, 4.375, 4.46, 0.02, COPPER, start=0.02) for u in [u0 + 0.3 + 0.6 * i for i in range(int((u1 - u0) / 0.6))]]


# --- The room

def spans(a, c, holes):
    out = []
    for h0, h1 in sorted(holes):
        if h0 - a > 0.05:
            out.append((a, h0))
        a = h1
    return out + ([(a, c)] if c - a > 0.05 else [])


north, south, west = Side(NORTH, "n"), Side(SOUTH, "s"), Side(WEST, "w")
KITCHEN, FOYER = (-15.82, -14.58), (-10.46, -8.54)
NORTH_PILASTERS = [-19.4, -16.45, -13.9, -10.85, -8.15, -5.55, -2.95, -0.35, 2.2]
SOUTH_PILASTERS = [w + 1.3 for w in WINDOWS[:-1] if abs(w + 1.3 - 3.0) > 1.3] + [-19.4]
WEST_PILASTERS = [6.1, 9.0, 11.9, 14.4]

PROPS["jazz_hall_north"] = prop([
    *[north.box(a, c, 1.05, 4.36, 0.008, PAPER_WALL) for a, c in spans(-19.85, 7.9, [KITCHEN, FOYER])], *[north.box(a, c, y, 4.36, 0.008, PAPER_WALL) for (a, c), y in ((KITCHEN, 2.1), (FOYER, 2.5))],
    *north.wainscot(spans(-19.85, 7.9, [KITCHEN, FOYER])), *north.cove(-19.85, 2.85),
    *[q for u in NORTH_PILASTERS for q in north.pilaster(u)],
    *[q for u, w in ((-17.9, 1.9), (-12.35, 1.7), (-6.47, 1.25), (-4.25, 1.7), (-1.65, 1.7), (0.92, 1.7)) for q in north.mirror(u, w)],
    # Stepped heads over the way in from the foyer and the kitchen door.
    *[q for mid, wide, top in ((-9.5, 1.92, 2.5), (-15.2, 1.24, 2.1)) for k in range(3) for q in
      (north.box(mid - wide / 2 + k * 0.17, mid + wide / 2 - k * 0.17, top + k * 0.12, top + 0.1 + k * 0.12, 0.09 - k * 0.022, LACQUER), north.box(mid - wide / 2 + k * 0.17, mid + wide / 2 - k * 0.17, top + 0.1 + k * 0.12, top + 0.12 + k * 0.12, 0.1 - k * 0.022, COPPER))],
    *[north.box(u, u + 0.06, 0, top, 0.09, COPPER) for u, top in ((FOYER[0] - 0.02, 2.5), (FOYER[1] - 0.04, 2.5))],
    *fan(-9.5, 2.86, NORTH + 0.03, 0.55, COPPER, 9, 0.02), *fan(-15.2, 2.46, NORTH + 0.03, 0.42, COPPER, 7, 0.02),
])
PROPS["jazz_hall_south"] = prop([
    *south.wainscot(spans(-19.85, 7.9, [(w - 0.85, w + 0.85) for w in WINDOWS])), *south.cove(-19.85, 2.85),
    *[q for u in SOUTH_PILASTERS for q in south.pilaster(u)],
    *[q for w in WINDOWS for q in (
        south.box(w - 0.85, w + 0.85, 0, 0.33, 0.02, LACQUER), south.box(w - 1.07, w + 1.07, 3.44, 3.74, 0.17, LACQUER), south.box(w - 0.9, w + 0.9, 3.74, 3.84, 0.14, LACQUER), south.box(w - 0.6, w + 0.6, 3.84, 3.92, 0.11, LACQUER),
        south.box(w - 1.08, w + 1.08, 3.4375, 3.46, 0.185, COPPER), south.box(w - 1.08, w + 1.08, 3.72, 3.745, 0.185, COPPER), south.box(w - 0.91, w + 0.91, 3.825, 3.845, 0.152, COPPER), south.box(w - 0.61, w + 0.61, 3.905, 3.925, 0.122, COPPER))],
    *[q for w in WINDOWS for q in fan(w, 3.47, SOUTH - 0.176, 0.24, COPPER, 7, 0.012)],
])
PROPS["jazz_hall_west"] = prop([*west.wainscot([(5.7, 14.85)]), *west.cove(5.7, 14.85), *[q for u in WEST_PILASTERS for q in west.pilaster(u, sconce=False)]])

# Rings that climb to a small painted sky, with lamps hidden behind each lip. The mirror ball hangs from its middle.
DOME = (FLOOR_AT[0] - 0.05, 9.9)
PROPS["jazz_hall_dome"] = prop([
    q for r0, r1, low in ((2.38, 2.7, 4.9), (1.8, 2.08, 4.99), (1.26, 1.48, 5.07)) for q in
    (hoop(0, 0, r0, r1, low, 5.2, SKY), hoop(0, 0, r0 - 0.012, r0 + 0.02, low - 0.012, low + 0.02, COPPER), hoop(0, 0, r1 - 0.02, r1 + 0.012, low - 0.012, low + 0.02, COPPER), hoop(0, 0, r0 - 0.03, r0 - 0.005, 5.15, 5.18, WARM))
] + [plan([[1.24 * math.cos(2 * math.pi * i / 40), 1.24 * math.sin(2 * math.pi * i / 40)] for i in range(40)], 5.185, 5.198, NAVY)] + [
    plan([[math.sin(a) * 0.2, math.cos(a) * 0.2], [math.sin(a + 0.05) * r * 0.8, math.cos(a + 0.05) * r * 0.8], [math.sin(a) * r, math.cos(a) * r], [math.sin(a - 0.05) * r * 0.8, math.cos(a - 0.05) * r * 0.8]], 5.178, 5.186, COPPER)
    for i in range(16) for a, r in ((i * math.pi / 8, 1.12 if i % 2 == 0 else 0.76),)] + [lathe([[0, 0], [0.12, 0.02], [0.16, 0.06], [0.16, 0.08], [0, 0.08]], 0, 5.11, 0, COPPER, sides=20)])

# The proscenium faces the hall. Its x is the plan's z, counted from the middle of the opening.
PZ, HALF, TOP = 11.025, 3.525, 4.25
left, right = -3.975, 3.825
frame = [s(0.45, 5.2, 0.3, left + 0.225, 0, 0, LACQUER), s(0.3, 5.2, 0.3, HALF + 0.15, 0, 0, LACQUER), s(right - left, 5.2 - TOP, 0.3, (left + right) / 2, TOP, 0, LACQUER),
         s(1.35, 2.6, 0.24, left - 0.675, 2.6, 0, PAPER_WALL), b(1.35, 0.1, 0.3, left - 0.675, 2.5975, 0, COPPER), b(1.35, 0.06, 0.3, left - 0.675, 2.78, 0, COPPER),
         s(2 * HALF, 0.585, 0.06, 0, 0, 0.06, LACQUER)]
for k, (inset, out, mat) in enumerate(((0.0, 0.16, COPPER), (0.035, 0.185, CREAM), (0.12, 0.2, COPPER))): # Steps round the opening.
    wide = (0.035, 0.085, 0.03)[k]
    frame += [b(wide, TOP + inset + wide, 0.05, -HALF - inset - wide / 2, 0, out, mat), b(2 * (HALF + inset + wide), wide, 0.05, 0, TOP + inset - 0.002, out, mat), b(wide, TOP + inset + wide, 0.05, HALF + inset + wide / 2, 0, out, mat)]
for i in range(4): # Flutes up the north side.
    frame.append(b(0.022, 3.9, 0.02, left + 0.06 + i * 0.055, 0.3, 0.155, COPPER))
for y, w, out in ((0.0, 0.52, 0.1), (0.12, 0.49, 0.07)):
    frame += [b(w, 0.12, out, left + 0.225, y, 0.15 + out / 2, LACQUER)]
for y in (0.12, 0.24, 0.46, 0.5, 0.54):
    frame.append(b(2 * HALF, 0.014, 0.012, 0, y, 0.095, COPPER))
for i in range(12): # Shells along the front of the stage, below its edge.
    frame += fan(-HALF + 0.3 + i * (2 * HALF - 0.6) / 11, 0.26, 0.095, 0.17, COPPER, 5, 0.01)
for side in (-1, 1): # Speed lines running to the club's name.
    for k in range(5):
        frame.append(b(0.75 - k * 0.1, 0.02, 0.02, side * (2.85 + k * 0.05), 4.5 + k * 0.085, 0.16, COPPER))
frame += [b(right - left, 0.03, 0.06, (left + right) / 2, 5.03, 0.17, COPPER), b(right - left, 0.12, 0.09, (left + right) / 2, 5.07, 0.17, SKY)]
PROPS["jazz_hall_proscenium"] = prop(frame)
PROPS["jazz_hall_sign"] = prop([], script=H + "hall_sign")
PROPS["jazz_hall_curtain"] = prop([], script=H + "stage_curtain")
PROPS["jazz_hall_rope"] = prop([s(0.13, 4.5, 0.1, 0, 0, -0.07, LACQUER), b(0.16, 0.3, 0.03, 0, 0.95, 0.0, WOOD, r=0.01), tube([[-0.05, 0, 0.015], [-0.05, 0, 0.07], [-0.05, 0.06, 0.085]], 0.011, BRASS, y=1.02), tube([[-0.05, 0.06, 0.015], [-0.05, 0.06, 0.07], [-0.05, 0, 0.085]], 0.011, BRASS, y=1.12)], script=H + "curtain_rope")
PROPS["jazz_hall_drapes"] = prop([], script=H + "drapes")

# --- The tier and its booths

SEAT_R, BACK_R, SPAN = 0.55, 0.92, 104
back = [band(BACK_R - 0.06, BACK_R + 0.08, -SPAN, SPAN, 0, 0.98, DRAPE, 22), band(BACK_R - 0.03, BACK_R + 0.1, -SPAN, SPAN, 0.98, 1.02, LACQUER, 22), band(BACK_R + 0.075, BACK_R + 0.1, -SPAN, SPAN, 0.1, 0.13, COPPER, 22), band(BACK_R + 0.075, BACK_R + 0.1, -SPAN, SPAN, 0.88, 0.91, COPPER, 22),
        band(SEAT_R + 0.03, BACK_R, -SPAN, SPAN, 0.0, 0.1, BLACK, 18), band(SEAT_R + 0.02, BACK_R, -SPAN, SPAN, 0.1, 0.36, LACQUER, 18), band(SEAT_R + 0.01, SEAT_R + 0.04, -SPAN, SPAN, 0.3, 0.32, COPPER, 18), band(SEAT_R - 0.02, BACK_R - 0.02, -SPAN, SPAN, 0.36, 0.44, DRAPE, 18),
        tube([[x, 0, z] for x, z in ring(SEAT_R + 0.015, -SPAN, SPAN, 22)], 0.045, DRAPE, y=0.41)]
for i in range(25): # The back is stuffed in upright rolls.
    a = math.radians(-SPAN + 2 * SPAN * (i + 0.5) / 25)
    x, z = math.sin(a) * (BACK_R - 0.05), math.cos(a) * (BACK_R - 0.05)
    back.append(tube([[0, 0.44, 0], [0, 0.93, 0], [math.sin(a) * 0.04, 0.975, math.cos(a) * 0.04]], 0.068, DRAPE, x=x, z=z, sides=8))
for side in (-1, 1):
    a = math.radians(side * SPAN)
    back += [s(0.13, 1.02, 0.44, math.sin(a) * 0.76, 0, math.cos(a) * 0.76, LACQUER, r=0.02, turn=[0, 90 + side * SPAN, 0]), b(0.15, 0.03, 0.46, math.sin(a) * 0.76, 1.02, math.cos(a) * 0.76, COPPER, r=0.01, turn=[0, 90 + side * SPAN, 0])]
for a in range(-90, 91, 30): # Solid all round, in pieces.
    x, z = math.sin(math.radians(a)), math.cos(math.radians(a))
    back += [{**hit(0.5, 0.98, 0.12, x * (BACK_R + 0.02), 0, z * (BACK_R + 0.02)), "turn": [0, a, 0]}, {**hit(0.4, 0.43, 0.3, x * 0.74, 0, z * 0.74), "turn": [0, a, 0]}]
PROPS["jazz_hall_booth"] = prop(back, seats=[{"at": [rn(math.sin(math.radians(a)) * 0.66), 0.45, rn(math.cos(math.radians(a)) * 0.66)], "yaw": 180 + a, "size": [0.46, 0.9, 0.46]} for a in (-62, 0, 62)])

slope = math.degrees(math.atan2(0.3, 0.6))
PROPS["jazz_hall_steps"] = prop([b(1.3, 0.15, 0.6, 0, 0, 0.3, CARPET), b(1.3, 0.15, 0.3, 0, 0.148, 0.45, CARPET), b(1.3, 0.02, 0.02, 0, 0.133, -0.005, COPPER), b(1.3, 0.02, 0.02, 0, 0.281, 0.295, COPPER), b(1.3, 0.02, 0.03, 0, 0.283, 0.605, COPPER),
                                 b(0.05, 0.16, 0.62, -0.67, 0, 0.29, LACQUER), b(0.05, 0.16, 0.62, 0.67, 0, 0.29, LACQUER), b(0.05, 0.31, 0.32, -0.67, 0, 0.44, LACQUER), b(0.05, 0.31, 0.32, 0.67, 0, 0.44, LACQUER),
                                 {**hit(1.3, 0.1, 0.671, 0, rn(0.15 - 0.05 * math.cos(math.radians(slope)) - 0.05), rn(0.3 + 0.05 * math.sin(math.radians(slope)))), "turn": [rn(-slope), 0, 0]}])


def tier_rail(w):
    """A low rail: posts, a copper bar and stepped lacquer panels. Its foot is on the tier."""
    n = max(round(w / 0.62), 1)
    parts = [tube([[-w / 2, 0, 0], [w / 2, 0, 0]], 0.022, COPPER_PAINT, y=0.68), hit(w, 0.7, 0.05, 0, 0, 0), b(w, 0.03, 0.035, 0, 0.56, 0, LACQUER), b(w, 0.03, 0.035, 0, 0.05, 0, LACQUER)]
    for i in range(n + 1):
        x = -w / 2 + w * i / n
        parts += [b(0.04, 0.68, 0.045, x, 0, 0, LACQUER), sph(0.055, 0.055, 0.055, x, 0.67, 0, COPPER_PAINT, sides=10)]
    for i in range(n):
        x = -w / 2 + w * (i + 0.5) / n
        parts += [b(w / n * k, 0.012, 0.012, x, y, 0, COPPER_PAINT) for k, y in ((0.86, 0.14), (0.86, 0.47))] + [b(w / n * 0.62, 0.5, 0.012, x, 0.07, 0, LACQUER)] + fan(x, 0.18, 0.008, 0.2, COPPER_PAINT, 5, 0.006)
    return prop(parts)


RAILS = [(-11.47, -8.97), (-7.63, -5.77), (-4.43, -2.57), (-1.23, 1.57)]
for w in sorted({rn(c - a) for a, c in RAILS}):
    PROPS[f"jazz_hall_rail_{int(w * 100)}"] = tier_rail(w)
PROPS["jazz_hall_tier"] = prop([b(13.1, 0.03, 0.03, 0, 0.275, 0, COPPER), b(13.1, 0.012, 0.02, 0, 0.09, 0, COPPER), b(13.1, 0.012, 0.02, 0, 0.13, 0, COPPER), b(13.1, 0.28, 0.012, 0, 0, 0, LACQUER)])

# --- Tables and chairs

PROPS["jazz_hall_table"] = prop([lathe([[0, 0], [0.23, 0], [0.24, 0.015], [0.22, 0.03], [0.1, 0.05], [0.06, 0.08], [0.045, 0.12], [0.04, 0.5], [0.06, 0.62], [0.13, 0.69], [0.13, 0.7], [0, 0.7]], 0, 0, 0, LACQUER, sides=20), lathe([[0, 0], [0.4, 0], [0.415, 0.012], [0.41, 0.028], [0, 0.028]], 0, 0.7, 0, WOOD, sides=32),
                                 lathe([[0.242, 0], [0.242, 0.012]], 0, 0.006, 0, COPPER_PAINT, sides=20), hit(0.62, 0.72, 0.62, 0, 0, 0)], script=H + "table")
hoop_back = [[-0.2, 0.44, -0.17], [-0.205, 0.62, -0.215], [-0.19, 0.78, -0.25], [-0.13, 0.88, -0.27], [0, 0.915, -0.278], [0.13, 0.88, -0.27], [0.19, 0.78, -0.25], [0.205, 0.62, -0.215], [0.2, 0.44, -0.17]]
PROPS["jazz_hall_chair"] = prop([
    tube(hoop_back, 0.016, WOOD, sides=7), tube([[-0.1, 0.45, -0.19], [-0.11, 0.62, -0.225], [-0.07, 0.75, -0.25], [0, 0.785, -0.258], [0.07, 0.75, -0.25], [0.11, 0.62, -0.225], [0.1, 0.45, -0.19]], 0.011, WOOD, sides=6),
    lathe([[0, 0], [0.205, 0], [0.215, 0.02], [0.21, 0.04], [0, 0.04]], 0, 0.41, 0, WOOD, sides=22), lathe([[0.195, 0], [0.198, 0.02], [0.16, 0.04], [0, 0.048]], 0, 0.445, 0, LEATHER, sides=22),
    *[tube([[sx * 0.15, 0.42, sz * 0.14], [sx * 0.175, 0.2, sz * 0.165], [sx * 0.2, 0, sz * 0.2]], 0.014, WOOD, sides=6) for sx in (-1, 1) for sz in (-1, 1)],
    tube([[0.168 * math.cos(2 * math.pi * i / 14), 0, 0.168 * math.sin(2 * math.pi * i / 14)] for i in range(15)], 0.008, WOOD, y=0.2, sides=5),
    hit(0.4, 0.46, 0.4, 0, 0, 0), hit(0.4, 0.44, 0.06, 0, 0.46, -0.23)], seats=[{"at": [0, 0.49, 0], "size": [0.5, 0.95, 0.5]}])

# --- The dance floor

floor = [b(6.2, 0.012, 5.0, 0, 0, 0, PARQUET)]
for inset, wide, mat in ((0.0, 0.07, COPPER), (0.16, 0.14, LACQUER), (0.4, 0.02, COPPER)):
    x, z = 3.1 - inset, 2.5 - inset
    floor += [b(2 * x, 0.002, wide, 0, 0.012, side * (z - wide / 2), mat) for side in (-1, 1)] + [b(wide, 0.002, 2 * z - 2 * wide, side * (x - wide / 2), 0.012, 0, mat) for side in (-1, 1)]
MAPLE = "#c99a62 r0.35"
for i in range(24): # A sunburst in the middle.
    a, d = 2 * math.pi * i / 24, 2 * math.pi / 48
    r = 1.45 if i % 2 == 0 else 1.05
    floor.append(plan([[math.sin(a - d * 0.8) * 0.38, math.cos(a - d * 0.8) * 0.38], [math.sin(a) * r, math.cos(a) * r], [math.sin(a + d * 0.8) * 0.38, math.cos(a + d * 0.8) * 0.38]], 0.012, 0.014, LACQUER if i % 2 else MAPLE))
floor += [lathe([[0.3, 0], [0.38, 0], [0.38, 0.003], [0.3, 0.003]], 0, 0.012, 0, COPPER, sides=32), lathe([[1.5, 0], [1.54, 0], [1.54, 0.002], [1.5, 0.002]], 0, 0.012, 0, COPPER, sides=48)]
PROPS["jazz_hall_floor"] = {**prop(floor), "lods": False}
PROPS["jazz_hall_ball"] = prop([], script=H + "ball")
PROPS["jazz_hall_ball_switch"] = prop([b(0.13, 0.17, 0.012, 0, 0, 0.006, BRASS_PAINT, r=0.004), b(0.1, 0.1, 0.004, 0, 0.05, 0.013, BLACK)], script=H + "ball_switch")
PROPS["jazz_hall_lesson"] = prop([lathe([[0, 0], [0.2, 0], [0.21, 0.015], [0.19, 0.03], [0.05, 0.05], [0.02, 0.08], [0.018, 0.82], [0, 0.82]], 0, 0, 0, BRASS_PAINT, sides=20), b(0.48, 0.7, 0.03, 0, 0.82, 0, LACQUER), *[b(w, 0.02, 0.045, 0, y, 0, COPPER_PAINT) for w, y in ((0.5, 0.81), (0.5, 1.52), (0.36, 1.555), (0.2, 1.59))],
                                  *fan(0, 1.6, 0, 0.12, COPPER_PAINT, 7, 0.02), hit(0.4, 1.6, 0.1, 0, 0, 0)], script=H + "dance")

# --- The follow spot's perch, with its ladder to the east

perch = [s(1.1, 0.1, 1.05, 0, 1.0, 0, LACQUER), b(1.14, 0.03, 1.09, 0, 1.08, 0, COPPER), b(1.14, 0.03, 1.09, 0, 0.99, 0, COPPER), b(1.06, 0.012, 1.01, 0, 1.11, 0, "#3a2c2a r0.9")]
for x, z in ((-0.5, -0.47), (0.5, -0.47), (-0.5, 0.47), (0.5, 0.47)):
    perch += [s(0.07, 1.0, 0.07, x, 0, z, LACQUER), b(0.1, 0.05, 0.1, x, 0, z, COPPER), tube([[0, 0, 0], [0, 0.95, 0]], 0.014, COPPER_PAINT, x=x, y=1.12, z=z), sph(0.05, 0.05, 0.05, x, 2.05, z, COPPER_PAINT, sides=10)]
for y in (1.6, 2.06):
    perch += [tube([[0.5, 0, 0.47], [-0.5, 0, 0.47], [-0.5, 0, -0.47]], 0.013, COPPER_PAINT, y=y)]
for i in range(11): # A velvet skirt round the foot.
    perch += [tube([[0, 0.02, 0], [0, 0.98, 0]], 0.052, DRAPE, x=-0.5 + i * 0.1, z=0.46, sides=7), tube([[0, 0.02, 0], [0, 0.98, 0]], 0.052, DRAPE, x=-0.49, z=-0.45 + i * 0.09, sides=7)]
for sz in (-0.2, 0.2):
    perch.append(tube([[0.82, 0, sz], [0.56, 1.1, sz], [0.52, 1.95, sz]], 0.018, COPPER_PAINT))
for i in range(4):
    perch.append(b(0.07, 0.025, 0.42, 0.775 - i * 0.063, 0.22 + i * 0.25, 0, WOOD))
perch += [hit(0.98, 1.0, 0.95, 0, 0, 0), hit(0.3, 1.1, 0.44, 0.66, 0, 0)]
PROPS["jazz_hall_perch"] = prop(perch, script=H + "follow_spot")

# --- By the way in

stand = [s(0.72, 0.92, 0.36, 0, 0.06, 0, LACQUER), b(0.78, 0.06, 0.42, 0, 0, 0, BLACK), b(0.8, 0.04, 0.46, 0, 0.98, 0, WOOD, r=0.01), b(0.8, 0.12, 0.02, 0, 1.0, 0.22, LACQUER), b(0.02, 0.09, 0.44, -0.39, 1.0, 0, LACQUER), b(0.02, 0.09, 0.44, 0.39, 1.0, 0, LACQUER), b(0.82, 0.015, 0.03, 0, 1.12, 0.22, COPPER)]
stand += [b(0.026, 0.78, 0.014, -0.3 + i * 0.05, 0.14, 0.185, COPPER) for i in (0, 1, 11, 12)] + [b(0.74, 0.014, 0.375, 0, y, 0, COPPER) for y in (0.1, 0.94)]
PROPS["jazz_hall_stand"] = prop(stand, script=H + "hostess")
PROPS["jazz_hall_exchange"] = prop([b(0.62, 0.42, 0.05, 0, 0, 0.025, WOOD, r=0.01), b(0.54, 0.34, 0.01, 0, 0.04, 0.053, BLACK), b(0.58, 0.012, 0.012, 0, 0.385, 0.056, COPPER_PAINT), b(0.58, 0.012, 0.012, 0, 0.025, 0.056, COPPER_PAINT), sph(0.09, 0.09, 0.05, -0.12, 0.42, 0.03, BRASS_PAINT, 14), sph(0.09, 0.09, 0.05, 0.12, 0.42, 0.03, BRASS_PAINT, 14)], script=H + "exchange")
tray = [tube([[-0.2, 0, -0.14], [0.2, 0.78, 0.14]], 0.011, WOOD), tube([[-0.2, 0, 0.14], [0.2, 0.78, -0.14]], 0.011, WOOD), tube([[0.2, 0, -0.14], [-0.2, 0.78, 0.14]], 0.011, WOOD), tube([[0.2, 0, 0.14], [-0.2, 0.78, -0.14]], 0.011, WOOD),
        b(0.56, 0.014, 0.36, 0, 0.78, 0, LACQUER), *[b(0.56, 0.05, 0.012, 0, 0.785, sz * 0.18, COPPER) for sz in (-1, 1)], *[b(0.012, 0.05, 0.36, sx * 0.28, 0.785, 0, COPPER) for sx in (-1, 1)],
        tube([[-0.28, 0, 0.1], [-0.2, 0, 0.26], [0.0, -0.06, 0.32], [0.2, 0, 0.26], [0.28, 0, 0.1]], 0.012, NAVY, y=0.8), hit(0.5, 0.8, 0.32, 0, 0, 0)]
SWEETS = ["#d9694f r0.5", "#7a5a90 r0.5", "#e6dabd r0.6", "#18203f r0.6", "#5f7f6a r0.5"]
dice = random.Random(9)
for i in range(5): # Rolls of drops, chocolate bars and gum, in rows.
    for k in range(3):
        if i == 4 and k == 2:
            continue # One is gone.
        tray.append(b(0.075, 0.02 if i % 2 else 0.03, 0.09, -0.2 + i * 0.1, 0.794, -0.11 + k * 0.105, SWEETS[(i * 2 + k) % 5], r=0.004, turn=[0, dice.uniform(-7, 7), 0]))
PROPS["jazz_hall_tray"] = prop(tray, script=H + "sweets")
PROPS["jazz_hall_glove"] = prop([], script=H + "glove")
PROPS["jazz_hall_swizzle"] = prop([lathe([[0, 0], [0.034, 0], [0.036, 0.08], [0.033, 0.08], [0.031, 0.006], [0, 0.006]], 0, 0, 0, BRASS_PAINT, sides=16), *[tube([[0, 0.006, 0], [math.cos(i * 1.1) * 0.03, 0.16, math.sin(i * 1.1) * 0.03]], 0.0022, SWEETS[i % 5], sides=5) for i in range(7)], *[sph(0.012, 0.012, 0.012, math.cos(i * 1.1) * 0.03, 0.155, math.sin(i * 1.1) * 0.03, SWEETS[i % 5], sides=8) for i in range(7)]], script=H + "swizzle")


def place():
    props = [P("hall_north", "jazz_hall_north", 0, 0), P("hall_south", "jazz_hall_south", 0, 0), P("hall_west", "jazz_hall_west", 0, 0), P("hall_dome", "jazz_hall_dome", *DOME),
             P("hall_proscenium", "jazz_hall_proscenium", 3.0, PZ, -90), P("hall_sign", "jazz_hall_sign", 2.79, PZ, -90, y=4.68), P("hall_curtain", "jazz_hall_curtain", 3.28, PZ, -90, y=0.6, wide=2 * HALF, high=3.72),
             P("hall_rope", "jazz_hall_rope", 3.32, 7.03, 180), P("hall_tier", "jazz_hall_tier", -4.95, 12.69), P("hall_floor", "jazz_hall_floor", *FLOOR_AT)]
    # Drapes, each with its cord where there is room to stand.
    cords = {-17.7: 1.1, -15.1: 1.1, -12.5: -1.1, -9.9: 1.12, -7.3: -1.1, -4.7: -0.98, -2.1: 0.98, 0.5: 1.1, 3.1: 0, 5.7: -1.1}
    for i, w in enumerate(WINDOWS):
        foot = TIER_TOP if -11.6 < w < 1.6 else 0.6 if w > 2 else 0.0
        props.append(P(f"hall_drapes_{i + 1}", "jazz_hall_drapes", w, 14.785, 180, foot=foot, cord=-cords[rn(w)], drawn=i not in (4, 6))) # Two stand open on the blue hour.
    for i, u in enumerate(BOOTHS.values()):
        props.append(P(f"hall_booth_{i + 1}", "jazz_hall_booth", u, BOOTH_Z, y=TIER_TOP))
    for i, x in enumerate(STEPS):
        props.append(P(f"hall_steps_{i + 1}", "jazz_hall_steps", x, 12.08))
    for i, (a, c) in enumerate(RAILS):
        props.append(P(f"hall_rail_{i + 1}", f"jazz_hall_rail_{int(rn(c - a) * 100)}", (a + c) / 2, 12.75, y=TIER_TOP))
    # Table yaws put the telephone where a sitter can reach it.
    turns = {1: 84, 2: 98, 3: 135, 4: 95, 5: 80, 6: 45, 7: 101, 8: 88, 9: -14, 10: 16, 11: 8, 12: -10}
    for n, (x, z) in TABLES.items():
        props.append(P(f"hall_table_{n}", "jazz_hall_table", x, z, turns[n], number=n))
        for k, (a, r) in enumerate(((236, 0.62), (304, 0.64)) if n % 3 else ((270, 0.63), (0, 0.62) if n == 6 else (180, 0.62))): # Turned to the stage. 270 is west.
            a = math.radians(a)
            cx, cz = x + math.sin(a) * r, z + math.cos(a) * r
            look = math.degrees(math.atan2(x + 1.3 - cx, z + 0.25 - cz))
            props.append(P(f"hall_chair_{n}_{k + 1}", "jazz_hall_chair", cx, cz, round(look + (7 if (n + k) % 2 else -9))))
    for n, x in BOOTHS.items():
        props.append(P(f"hall_table_{n}", "jazz_hall_table", x, BOOTH_Z - 0.08, turns[n], y=TIER_TOP, number=n))
    props += [P("hall_ball", "jazz_hall_ball", *DOME, y=5.12), P("hall_ball_switch", "jazz_hall_ball_switch", -2.65, NORTH + 0.004, y=1.28),
              P("hall_lesson", "jazz_hall_lesson", -3.75, 7.2, -90, middle=[-0.3 + 3.75, 9.9 - 7.2]),
              P("hall_spot", "jazz_hall_perch", -12.02, 6.32), P("hall_stand", "jazz_hall_stand", -7.55, 6.2), P("hall_exchange", "jazz_hall_exchange", -7.56, NORTH + 0.004, y=1.2),
              P("hall_tray", "jazz_hall_tray", -5.55, 6.12, -4), P("hall_glove", "jazz_hall_glove", -1.62, 11.62, 25, y=0.014),
              paper("hall_seating", -7.72, 6.18, 0, 1.022, "jazz_hall/seating"), paper("hall_book", -7.36, 6.18, 0, 1.022, "jazz_hall/book")]
    for n, a, r, kind in ((3, 4, 0.27, "menu"), (7, 4, 0.27, "dance_card"), (5, 4, 0.27, "menu"), (9, 4, 0.27, "menu"), (12, 4, 0.27, "menu")): # On a table, clear of its telephone.
        x, z = TABLES.get(n) or (BOOTHS[n], BOOTH_Z - 0.08)
        t = math.radians(turns[n] + a)
        props.append(paper(f"hall_{kind}_{n}", x + math.sin(t) * r, z + math.cos(t) * r, (turns[n] + a) % 360, 0.737 + (TIER_TOP if n > 8 else 0), f"jazz_hall/{kind}"))
    t = math.radians(turns[1] + 4)
    props.append(P("hall_swizzle", "jazz_hall_swizzle", TABLES[1][0] + math.sin(t) * 0.25, TABLES[1][1] + math.cos(t) * 0.25, y=0.737))

    lights = [glow(f"hall_light_{n}", x, z, 1.25, 0.42, 2.8, "#ffa884") for n, (x, z) in TABLES.items()] + [glow(f"hall_light_{n}", x, BOOTH_Z - 0.1, 1.55, 0.42, 2.8, "#ffa884") for n, x in BOOTHS.items()]
    lights += [glow(f"hall_sconce_n{i + 1}", u, NORTH + 0.42, 2.7, 0.5, 4.2) for i, u in enumerate(NORTH_PILASTERS)] + [glow(f"hall_sconce_s{i + 1}", u, SOUTH - 0.42, 2.7, 0.5, 4.2) for i, u in enumerate(SOUTH_PILASTERS)]
    lights += [glow("hall_dome_light", *DOME, 4.55, 1.0, 7.5, "#ffcf9a"), glow("hall_cove_n", -16.0, 6.6, 4.3, 0.55, 6, "#ffcf9a", rep=(4, 1, 5.6, 0)), glow("hall_cove_s", -16.0, 14.0, 4.3, 0.55, 6, "#ffcf9a", rep=(4, 1, 5.6, 0)),
               glow("hall_sign_light", 2.0, PZ, 4.6, 0.6, 5, "#ff9a78")]
    return {"rooms": [room("hall", [-20, 5.6, 8, 15], CARPET, SKY, 5.2)], "props": props, "lights": lights}


VIEWS = [
    {"name": "entrance", "at": [-9.5, 1.67, 6.0], "yaw": -118, "pitch": -4},
    {"name": "wide", "at": [-12.3, 1.67, 9.6], "yaw": -90, "pitch": 1},
    {"name": "booths", "at": [-4.4, 1.67, 9.9], "yaw": 160, "pitch": -4},
    {"name": "table", "at": [-7.45, 1.5, 8.55], "yaw": 70, "pitch": -34},
    {"name": "north", "at": [-3.6, 1.67, 11.6], "yaw": 28, "pitch": 4},
    {"name": "from_stage", "at": [4.4, 2.27, 10.6], "yaw": 84, "pitch": -5},
]
