#!/usr/bin/env python3
"""Draws Cloud Pier's paper: art/textures/pier_story/ and the mutoscope's cards.

  tools/assets/pier_story.py [prints] [litter] [film] [pennies] [face]
  then, after an import: tools/assets/compress.py art/textures/pier_story

prints.webp holds the posters (512 by 768, eight to a row), the maps (1024 by 768) and
the painted signs (1024 by 160, four to a row). PRINTS in game/props/pier/story_prints.gd
and SHEET here have the same order. The drawing is in pier_story_posters.py and _art.py.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import sys

from pier_story_art import *
from pier_story_posters import ALL

OUT = ART / "textures" / "pier_story"
MAPS = ["THE BOARDWALK", "THE MIDWAY", "TOPSY-TURVY DECK", "STARLIGHT DECK"]
# Words, small words, color, and which way it points: -1 left, 1 right, 0 is a plain board.
SIGNS = [
    ("THE NOR'EASTER", "", CORAL, -1), ("A TRIP TO THE MOON", "", NAVY, -1), ("SKYLINE WHEEL", "", TEAL, 1), ("LOST CHILDREN", "", NAVY, 1),
    ("BUMPER CARS", "", CORAL, -1), ("GAMES OF SKILL", "", GOLD, 1), ("STAIRS", "UP AND DOWN", TEAL, 1), ("TOPSY-TURVY HOUSE", "", GOLD, -1),
    ("CAPTIVE AIRSHIPS", "", CORAL, 1), ("TEA PARTY", "", CORAL, -1), ("PENNY MACHINES", "", GOLD, -1), ("LIGHTHOUSE SLIDE", "", NAVY, 1),
    ("THE OVERLOOK", "", TEAL, 1), ("REFRESHMENTS", "", GOLD, 1), ("LOST CHILDREN", "MRS. ABERNATHY. PLEASE KNOCK SOFTLY.", NAVY, 0), ("WORKSHOP", "W. OAKE. KNOCK LOUDLY.", CORAL, 0),
    ("O. MARCHBANKS", "PROPRIETOR", NAVY, 0), ("THE OVERLOOK", "SEE FAR FOR NOTHING", TEAL, 0), ("PENNY MACHINES", "ALL WORKING. ALL HONEST. NEARLY.", CORAL, 0), ("TICKETS", "", CORAL, 0),
    ("NO DIVING", "", TEAL, 0), ("NO FISHING FROM THE RAIL", "CAUGHT ITEMS REMAIN THE PROPERTY OF THE PIER", CORAL, 0), ("MIND THE GULLS", "", GOLD, 0), ("THANK YOU, COME AGAIN", "", NAVY, 0),
]


def board(words, small, color, way, seed):
    """A painted sign, cut to a point at one end if it shows the way."""
    s = Sheet(1024, 160, "#4a3a2c")
    ink = NAVY if color == GOLD else CREAM
    s.box(0, 0, 1024, 160, CREAM)
    s.box(9, 9, 1015, 151, color)
    s.at(512, 80, 1, 0, way < 0)
    if way:
        s.poly([(512, -80), (512, 80), (400, 80), (504, 0), (400, -80)], CREAM)
        s.poly([(500, -80), (500, 80), (380, 71), (488, 0), (380, -71)], CREAM)
        s.poly([(-503, -71), (390, -71), (484, 0), (390, 71), (-503, 71)], color)
        s.poly([(300, -34), (384, 0), (300, 34), (322, 0)], ink)
    s.at()
    middle = 512 - way * 78
    s.words(words, middle, 84 if not small else 68, 660 if way else 860, ink, "sign", 104 if not small else 84, spread=0.04, shade=None if color == GOLD else INK)
    if small:
        s.words(small, middle, 126, 800, ink, "sign_light", 32)
    picture = weather(s.small(), seed, 0.9, False, False, "#a89678")
    x = np.asarray(picture).copy()
    dice = np.random.default_rng(seed)
    bare = soft(1024, 160, 60, 8, dice) * 0.55 + soft(1024, 160, 220, 12, dice) * 0.45 # Flaked along the grain
    chip = np.clip((bare - 0.68) * 14, 0, 1)[..., None]
    x[..., :3] = x[..., :3] * (1 - chip) + np.array([128, 112, 92]) * (0.7 + 0.4 * soft(1024, 160, 300, 5, dice)[..., None]) * chip
    if way:
        X, Y = np.meshgrid(np.arange(1024), np.arange(160))
        far = X if way > 0 else 1023 - X
        x[..., 3] = np.where(far > 1022 - np.abs(Y - 80) * 1.36, 0, 255)
    else:
        x[..., 3] = 255
    return Image.fromarray(x, "RGBA")


def plan(level, seed):
    """A painted map of one storey."""
    s = Sheet(1024, 768, "#e6d3a4")
    for i in range(26):
        s.box(0, i * 30, 1024, i * 30 + 1.5, "#d9c290")
    k = 22.5
    X, Z = lambda x: 512 + x * k, lambda z: 426 + z * k * 0.9
    dark = "#5a4030"
    def area(x0, z0, x1, z1, color, line=4):
        s.box(X(x0) - line, Z(z0) - line, X(x1) + line, Z(z1) + line, dark)
        s.box(X(x0), Z(z0), X(x1), Z(z1), color)
    def label(text, x, z, wide, color=INK, most=26, face="sign", turn=0.0):
        s.words(text, X(x), Z(z), wide, color, face, most, turn=turn)
    area(-20, -15, 20, 15, "#f0e2bb", 7)
    for i in range(30):
        s.box(X(-20), Z(-15 + i), X(20), Z(-15 + i) + 1, "#e2d0a2")
    area(-19.6, -14.6, -10.4, 14.6, "#e5a37f")
    area(-8, -5, 8, 1.3, "#b9a37c")
    area(-8, -14.8, 8, -5, ("#7f93b4", "#e8c277", "#9ec6bd", "#e8b59a")[level])
    area(15, -1.2, 19.8, 13.2, "#a9cdc4")
    area(9.5, -14.4, 15.9, -8, "#f0cf98")
    if level < 3:
        area(16.4, -14.8, 19.9, -5.1, "#c9b7cf")
    s.box(X(8.1), Z(-4.9), X(10), Z(1.3), "#cdb98c")
    for i in range(12):
        s.box(X(8.1), Z(-4.9 + i * 0.52), X(10), Z(-4.9 + i * 0.52) + 2, dark)
    # Coaster track, carousel, wheel and lighthouse, small and drawn by hand
    path = [(-18.4, 12), (-18.6, -6), (-17, -13), (-13, -13), (-12, -6), (-15.6, 0), (-12.2, 5), (-12.4, 12), (-15.5, 13.4)]
    s.line([(X(x), Z(z)) for x, z in curve(path, True)] + [(X(-18.4), Z(12))], 10, CREAM)
    s.line([(X(x), Z(z)) for x, z in curve(path, True)] + [(X(-18.4), Z(12))], 4, RUST)
    s.oval(X(0), Z(8.5), 122, 100, dark)
    for i in range(16):
        s.oval(X(0), Z(8.5), 117, 95, CORAL if i % 2 else CREAM, 0, i * 22.5, (i + 1) * 22.5)
    s.oval(X(0), Z(8.5), 40, 32, GOLD)
    for i in range(8):
        a = math.tau * i / 8
        s.line([(X(17.4), Z(6)), (X(17.4) + math.cos(a) * 45, Z(6) + math.sin(a) * 45)], 3, TEAL)
    s.ring(X(17.4), Z(6), 45, 6, TEAL)
    s.disc(X(12.7), Z(-11.2), 42, CREAM)
    s.ring(X(12.7), Z(-11.2), 34, 11, CORAL)
    s.disc(X(12.7), Z(-11.2), 13, GOLD)
    s.box(X(-0.9), Z(-0.6), X(0.9), Z(1.3), CORAL)
    label("ELEVATOR", 0, -1.8, 130, INK, 24)
    label("THE NOR'EASTER", -15.2, 3.1, 176, INK, 27)
    label("SKYLINE", 17.4, 10, 96, INK, 25)
    label("WHEEL", 17.4, 11.3, 90, INK, 25)
    label("LIGHTHOUSE SLIDE", 12.7, -7.2, 136, INK, 22)
    label("STAIRS", 11.7, -2, 60, INK, 22)
    north = [("A TRIP TO THE MOON", "BY WATER"), ("BUMPER CARS", "NO BUMPING"), ("TOPSY-TURVY HOUSE", "MIND YOUR HEAD"), ("TEA PARTY", "MILK AND SPINNING")][level]
    label(north[0], 0, -10.8, 330, INK, 40)
    label(north[1], 0, -8.6, 240, dark, 22, "sign_light")
    back = [("LOST", "CHILDREN"), ("WENDELL'S", "WORKSHOP"), ("THE", "OFFICE"), ("THE", "OVERLOOK")][level]
    label(back[0], 18.1, -10.8, 76, INK, 23)
    label(back[1], 18.1, -9.4, 76, INK, 23)
    label(["GRAND CAROUSEL", "GRAND CAROUSEL", "CAPTIVE AIRSHIPS", "MIND THE GAP"][level], 0, 3.2, 220, dark, 23)
    if level == 0:
        area(-7.6, 4.9, -6.1, 6.5, CORAL, 3)
        label("TICKETS", -6.9, 7.3, 62, INK, 21)
        label("REFRESHMENTS", 12.4, 8.5, 98, INK, 21, turn=-90)
    if level == 3:
        label("PENNY MACHINES", -7.1, 8.5, 200, INK, 23, turn=-90)
        label("PICNIC TABLES", 0, 14.1, 200, INK, 22)
    s.star(X(0), Z(2.25), 17, CORAL, 5)
    label("YOU ARE HERE", 3.4, 2.2, 116, CORAL, 23)
    label("(SO FAR)", 7.2, 2.2, 60, dark, 18, "sign_light")
    s.box(0, 0, 1024, 82, NAVY)
    s.box(0, 82, 1024, 87, GOLD)
    s.words(f"LEVEL {35 + level}", 150, 44, 200, GOLD, "sign", 46)
    s.words(MAPS[level], 545, 44, 480, CREAM, "deco", 66)
    s.words("CLOUD PIER", 915, 44, 150, CREAM, "script", 34)
    s.border("#6d5238", 9)
    picture = weather(s.small(), seed, 0.8, False, False)
    return picture


def prints():
    sheet = Image.new("RGBA", (4096, 3264))
    for i, draw in enumerate(ALL):
        s = draw()
        s.border(CREAM, 20)
        sheet.paste(weather(s.small(), i + 3), (i % 8 * 512, i // 8 * 768))
    for i in range(4):
        sheet.paste(plan(i, 40 + i), (i * 1024, 1536))
    for i, sign in enumerate(SIGNS):
        sheet.paste(board(*sign, 60 + i), (i % 4 * 1024, 2304 + i // 4 * 160))
    sheet.save(OUT / "prints.webp", quality=84, alpha_quality=80, method=5)


# --- What the wind left

def leaf(pen, x, y, size, colors, kind, dice):
    points = []
    for i in range(40):
        a = math.tau * i / 40
        r = 1.0
        if kind == 0: # Oak
            r = 0.72 + 0.22 * math.cos(a * 7)
        elif kind == 2: # Maple
            r = 0.55 + 0.45 * abs(math.cos(a * 2.5)) ** 0.7
        long, wide = (1.0, 0.36) if kind == 1 else (1.0, 0.62) if kind == 0 else (0.92, 0.92)
        points.append((x + math.sin(a) * r * wide * size, y - math.cos(a) * r * long * size))
    pen.poly(points if kind == 2 else curve(points, True, 3), colors[0])
    pen.line([(x, y - size * 0.8), (x + 3, y + size * 1.15)], size * 0.05, colors[1])
    for i in range(5):
        for side in (-1, 1):
            t = -0.5 + i * 0.24
            pen.line([(x, y + t * size), (x + side * size * (0.3 if kind != 1 else 0.2), y + (t - 0.22) * size)], size * 0.028, colors[1])


def litter():
    """Eight scraps of 256 dots, and under them two cobwebs of 512."""
    sheet = Image.new("RGBA", (1024, 1024))
    dice = np.random.default_rng(5)
    for i in range(8):
        key = "#00ff00"
        s = Sheet(256, 256, key, 3)
        if i < 2: # Admission tickets, two still joined
            color, ink = ((CORAL, CREAM), (PALE, NAVY))[i]
            count = 1 + i
            for k in range(count):
                y0 = 72 if count == 1 else 20 + k * 110
                s.box(26, y0, 230, y0 + 106, color)
                s.box(34, y0 + 8, 222, y0 + 98, ink)
                s.box(37, y0 + 11, 219, y0 + 95, color)
                s.words("CLOUD PIER", 128, y0 + 30, 150, ink, "sign", 26)
                s.words("ADMIT ONE" if i else "TICKET", 128, y0 + 57, 160, ink, "deco", 34)
                s.words(f"No. {2207 + i * 5 + k}", 128, y0 + 81, 100, ink, "typed", 17)
                for a in (26, 230):
                    for b in range(7):
                        s.disc(a, y0 + 8 + b * 15, 4, key)
        elif i == 2:
            s.at(128, 128, 1, 6)
            s.box(-88, -114, 88, 114, "#e4d3a6")
            s.words("CLOSING", 0, -82, 150, RUST, "round", 38)
            s.words("AFTER LABOR DAY", 0, -50, 150, INK, "sign", 22)
            for k in range(7):
                s.box(-70, -26 + k * 15, 70 - (k * 37 % 50), -22 + k * 15, "#8d7c5c")
            s.words("BRING THE CHILDREN", 0, 98, 150, RUST, "sign", 18)
            s.at()
        elif i in (3, 4, 5):
            leaf(s, 128, 118, 100, (("#8a5a2c", "#5d3a1c"), ("#a47a38", "#6d4c20"), ("#96452a", "#612a18"))[i - 3], i - 3, dice)
        elif i == 6: # A gull's feather
            s.line([(128, 240), (122, 150), (140, 20)], 5, "#b3ab98", True, 2)
            for k in range(44):
                t = k / 44
                x, y = 124 + (t - 0.35) ** 2 * 26, 196 - t * 176
                w = 34 * math.sin(math.pi * min(t * 0.86 + 0.1, 1)) ** 0.7
                gray = "#ddd6c4" if t < 0.72 else "#6b6a68"
                s.line([(x, y + 14), (x - w, y - 12)], 5.4, gray)
                if k not in (17, 18, 19): # A gap in it
                    s.line([(x, y + 14), (x + w * 0.72, y - 14)], 5.4, gray)
            s.line([(128, 240), (122, 150), (138, 24)], 4, "#a49a84", True, 2)
        else: # A candy wrapper
            s.at(128, 128, 1, -12)
            s.poly([(-64, -44), (64, -44), (112, -66), (100, -20), (114, 18), (104, 62), (64, 42), (-64, 42), (-108, 60), (-98, 16), (-114, -22), (-102, -62)], ROSE)
            for k in range(-2, 3):
                s.box(k * 26 - 6, -44, k * 26 + 6, 42, PALE)
            s.words("SALT TAFFY", 0, 0, 120, CORAL, "round", 34)
            s.at()
        picture = s.small()
        x = np.asarray(picture, np.float32)
        far = np.sqrt(((x - np.array([0, 255, 0])) ** 2).sum(-1))
        solid = far > 130
        dirty = (0.72 + 0.3 * soft(256, 256, 7, 7, dice))[..., None] * np.array([1, 0.96, 0.88])
        x = np.clip(x * 0.86 + np.array([150, 130, 95]) * 0.1, 0, 255) * dirty
        green = (x[..., 1] > x[..., 0] + 25) & (x[..., 1] > x[..., 2] + 25) # The key's fringe
        solid &= ~green
        # Spread the color past the edge, so distant copies have no dark rim.
        back = x[solid].mean(0)
        x = np.where(solid[..., None], x, back)
        sheet.paste(Image.fromarray(np.dstack([x, solid * 255.0]).astype(np.uint8), "RGBA"), (i % 4 * 256, i // 4 * 256))
    for i in range(2): # Webs from the top left corner
        big = Image.new("L", (1536, 1536))
        pen = ImageDraw.Draw(big)
        spokes = np.sort(np.concatenate([[0.02, math.pi / 2 - 0.02], dice.uniform(0.12, 1.45, 8 + i)]))
        ends = [dice.uniform(0.62, 0.98) * 1500 for _ in spokes]
        for a, r in zip(spokes, ends):
            pen.line([(0, 0), (math.cos(a) * r, math.sin(a) * r)], fill=210, width=5)
        for k in range(17):
            t = (k + 1) / 18 + dice.uniform(-0.012, 0.012)
            for j in range(len(spokes) - 1):
                if dice.random() < 0.13 + 0.02 * k * i:
                    continue # Broken threads
                a, b = spokes[j], spokes[j + 1]
                p, q = np.array([math.cos(a), math.sin(a)]) * ends[j] * t, np.array([math.cos(b), math.sin(b)]) * ends[j + 1] * t
                sag = (p + q) / 2 * (1 - 0.13 * (b - a) * 2.2)
                points = [tuple((1 - u) ** 2 * p + 2 * u * (1 - u) * sag + u * u * q) for u in np.linspace(0, 1, 9)]
                pen.line(points, fill=150, width=4)
        web = np.asarray(big.resize((512, 512), Image.LANCZOS), np.float32)
        web += 26 * np.clip(1 - np.hypot(*np.meshgrid(np.arange(512), np.arange(512))) / 330, 0, 1) * soft(512, 512, 30, 30, dice) # Dust
        color = np.full((512, 512, 3), (190, 182, 166), np.uint8)
        sheet.paste(Image.fromarray(np.dstack([color, np.clip(web, 0, 255).astype(np.uint8)]), "RGBA"), (i * 512, 512))
    sheet.save(OUT / "litter.webp", quality=88, method=5)


# --- The mutoscope's film, 192 cards: a girl's day at the pier

def child(s, x, y, size, step=0.0, facing=1, wave=None, balloon=None, back=False):
    """A girl of about seven, feet at x, y. `step` runs from 0 to 1 for two steps."""
    gray = lambda v: "#%02x%02x%02x" % (v, v, v)
    skin, dress, hair = gray(214), gray(70), gray(38)
    u = size
    swing = math.sin(step * math.tau)
    y -= abs(swing) * u * 0.02
    for side in (-1, 1):
        a = swing * side * 0.34
        foot = (x + math.sin(a) * u * 0.3 + side * u * 0.03, y - (1 - math.cos(a)) * u * 0.3)
        s.line([(x + side * u * 0.035, y - u * 0.32), foot], u * 0.07, skin)
        s.line([(foot[0], foot[1] - u * 0.08), foot], u * 0.075, gray(236))
        s.oval(foot[0] + facing * u * 0.03, foot[1], u * 0.065, u * 0.035, gray(24))
    s.poly([(x - u * 0.09, y - u * 0.68), (x + u * 0.09, y - u * 0.68), (x + u * 0.21, y - u * 0.25), (x - u * 0.21, y - u * 0.25)], dress)
    s.poly([(x - u * 0.2, y - u * 0.29), (x + u * 0.2, y - u * 0.29), (x + u * 0.21, y - u * 0.25), (x - u * 0.21, y - u * 0.25)], gray(190))
    hands = []
    for side in (-1, 1):
        if wave is not None and side == 1:
            hand = (x + u * (0.24 + 0.07 * math.sin(wave * math.tau)), y - u * 0.96)
            elbow = (x + u * 0.2, y - u * 0.74)
        elif balloon is not None and side == facing:
            hand, elbow = (x + facing * u * 0.22, y - u * 0.62), (x + facing * u * 0.15, y - u * 0.52)
        else:
            hand, elbow = (x + side * u * 0.12 - swing * side * u * 0.12, y - u * 0.36), (x + side * u * 0.13, y - u * 0.52)
        s.line([(x + side * u * 0.08, y - u * 0.65), elbow, hand], u * 0.055, skin)
        hands.append(hand)
    if not back:
        s.oval(x - facing * u * 0.02, y - u * 0.8, u * 0.155, u * 0.17, hair)
        s.oval(x + facing * u * 0.02, y - u * 0.8, u * 0.12, u * 0.135, skin)
        s.oval(x, y - u * 0.885, u * 0.145, u * 0.075, hair)
        for e in (-0.045, 0.055):
            s.oval(x + facing * u * (0.03 + e), y - u * 0.8, u * 0.014, u * 0.02, gray(20))
        s.line([(x + facing * u * 0.0, y - u * 0.745), (x + facing * u * 0.035, y - u * 0.735), (x + facing * u * 0.07, y - u * 0.747)], u * 0.012, gray(60), True)
    else:
        s.oval(x, y - u * 0.8, u * 0.155, u * 0.17, hair)
        s.box(x - u * 0.15, y - u * 0.8, x + u * 0.15, y - u * 0.65, hair)
    for side in (-1, 1):
        s.poly([(x, y - u * 0.95), (x + side * u * 0.13, y - u * 1.03), (x + side * u * 0.12, y - u * 0.9)], gray(225))
    if balloon is not None:
        hand = hands[1 if facing > 0 else 0]
        ball(s, hand[0] + balloon, hand[1] - u * 0.75, u * 0.15, hand)


def ball(s, x, y, r, held=None):
    if held:
        s.line([(x, y + r), ((x + held[0]) / 2 + 2, (y + held[1]) / 2 + 3), held], 0.9, "#202020", True)
    s.oval(x, y, r, r * 1.2, "#303030")
    s.oval(x - r * 0.35, y - r * 0.45, r * 0.22, r * 0.38, "#a0a0a0", 20)
    s.poly([(x - 2, y + r * 1.35), (x + 2, y + r * 1.35), (x, y + r * 1.12)], "#303030")


def film_card(i):
    gray = lambda v: "#%02x%02x%02x" % (int(v), int(v), int(v))
    s = Sheet(192, 144, gray(200), 4)
    if i < 16 or 182 <= i < 188:
        s.box(0, 0, 192, 144, gray(24))
        s.box(8, 8, 184, 136, gray(215))
        s.box(10, 10, 182, 134, gray(24))
        words = ["A DAY AT", "CLOUD PIER"] if i < 16 else ["COME", "AGAIN"]
        s.words(words[0], 96, 50, 120, gray(226), "deco", 27)
        s.words(words[1], 96, 82, 150, gray(226), "deco", 34)
        s.words("1938", 96, 112, 60, gray(170), "sign", 14)
    elif i < 58: # Along the pier with a balloon
        t = i - 16
        s.fade(0, 110, gray(150), gray(226))
        for k in range(4):
            s.cloud((k * 90 - t * 0.6) % 330 - 50, 30 + (k * 37 % 24), 16, gray(240), k)
        for k in range(7): # Lamp posts and bunting going by
            x = k * 64 - (t * 4.2) % 64 - 40
            s.line([(x, 38), (x, 112)], 3, gray(66))
            s.disc(x, 35, 5, gray(248))
            for f in range(6):
                a = x + f * 10.6
                dip = 44 + 9 * math.sin(math.pi * (f + 0.5) / 6)
                s.poly([(a, dip), (a + 9, dip), (a + 4.5, dip + 11)], gray(90 if f % 2 else 180))
        s.line([(0, 88), (192, 88)], 3, gray(230))
        for k in range(26):
            x = k * 9 - (t * 4.2) % 9
            s.line([(x, 88), (x, 112)], 1.6, gray(200))
        s.box(0, 112, 192, 144, gray(140))
        for k in range(18):
            x = k * 16 - (t * 4.2) % 16
            s.line([(x + 6, 112), (x - 14, 144)], 1.2, gray(92))
        x = 60 + 30 * min(t / 14, 1)
        child(s, x, 130, 62, t / 11, 1, None, -8 - 4 * math.sin(t * 0.5))
    elif i < 92: # Up on the wheel
        t = i - 58
        turn = -math.pi / 2 + math.pi * t / 33 # Her car goes from the bottom to the top
        s.fade(0, 144, gray(120), gray(214))
        s.city(140, gray(110), 3, 26)
        cx, cy, r = 96, 104 - 18 * min(t / 33, 1) + 6, 78
        for k in range(14):
            a = math.tau * k / 14 + turn
            s.line([(cx, cy), (cx + math.cos(a) * r, cy - math.sin(a) * r)], 1.8, gray(236))
        s.ring(cx, cy, r, 3.4, gray(60))
        s.ring(cx, cy, r - 9, 1.6, gray(236))
        for k in range(14):
            a = math.tau * k / 14 + turn
            x, y = cx + math.cos(a) * r, cy - math.sin(a) * r
            if k == 0:
                s.disc(x, y + 8, 5.5, gray(40))
                s.disc(x + 1, y + 9, 4.3, gray(216))
                ball(s, x + 9, y - 9 - 3 * math.sin(t * 0.4), 5, (x + 3, y + 15))
            s.blob([(x - 11, y + 13), (x + 11, y + 13), (x + 8, y + 23), (x - 8, y + 23)], gray((50, 100, 160)[k % 3]))
    elif i < 128: # The balloon gets away, and the moon has been waiting
        t = (i - 92) / 36
        s.fade(0, 144, gray(28 + 20 * (1 - t)), gray(120 - 60 * t))
        dice = np.random.default_rng(2)
        for k in range(30):
            s.disc(dice.uniform(0, 192), dice.uniform(0, 110) + t * 10, 0.9, gray(200))
        my = 40 + 32 * min(t * 1.6, 1)
        s.disc(124, my, 38, gray(232))
        for x, y, r in ((104, 14, 5), (142, 18, 6), (108, -20, 4)):
            s.disc(x, my + y, r, gray(204))
        look = min(max(t * 3 - 1.4, 0), 1)
        for x in (111, 137):
            s.oval(x, my - 4, 5, 0.8 + 4 * look, gray(40))
            if look > 0.4:
                s.disc(x - 2, my - 4, 1.8, gray(235))
        s.line([(110, my + 13), (124, my + 14 + 8 * look), (138, my + 13)], 2.6, gray(60), True)
        ball(s, 30 + 62 * t + 5 * math.sin(t * 14), 150 - 100 * t ** 0.8, 8, None)
        for k in range(4):
            s.cloud(20 + k * 56, 138 + 50 * t, 24, gray(170 - 60 * t), k + 5)
    elif i < 160: # The lamps go out along the pier, one after another
        t = i - 128
        s.fade(0, 112, gray(30), gray(76))
        s.disc(158, 26, 11, gray(214))
        ball(s, 153, 24, 3.4, None)
        for k in range(8):
            x, on = 12 + k * 24, t < 4 + (7 - k) * 3
            s.line([(x, 52), (x, 104)], 2.4, gray(16))
            if on:
                s.disc(x, 49, 10, gray(104))
            s.disc(x, 49, 4, gray(250) if on else gray(52))
        s.line([(0, 86), (192, 86)], 2.6, gray(120))
        for k in range(24):
            s.line([(k * 8 + 2, 86), (k * 8 + 2, 106)], 1.4, gray(100))
        s.box(0, 106, 192, 144, gray(58))
        child(s, 70, 128, 58, 0, 1, None, None, True)
    elif i < 182: # She turns round, and waves
        t = i - 160
        near = 74 + t * 1.6
        s.fade(0, 112, gray(30), gray(76))
        s.line([(0, 80), (192, 80)], 3, gray(120))
        for k in range(20):
            s.line([(k * 10 + 2, 80), (k * 10 + 2, 106)], 1.8, gray(100))
        s.box(0, 106, 192, 144, gray(58))
        s.disc(96, 78, 62, gray(96))
        child(s, 96, 118 + t * 1.1, near, 0, 1, None if t < 3 else t / 7, None, t < 2)
    else: # Nobody, and a balloon tied to the rail
        s.fade(0, 112, gray(30), gray(76))
        s.line([(0, 80), (192, 80)], 3, gray(120))
        for k in range(20):
            s.line([(k * 10 + 2, 80), (k * 10 + 2, 106)], 1.8, gray(100))
        s.box(0, 106, 192, 144, gray(58))
        ball(s, 104 + 2 * math.sin(i), 42, 9, (96, 80))
    dice = np.random.default_rng(i)
    x = np.asarray(s.small().convert("L"), np.float32)
    x = x * (0.94 + 0.1 * dice.random()) + dice.normal(0, 5, x.shape)
    x = np.roll(x, int(dice.integers(-1, 2)), 0)
    picture = Image.fromarray(np.clip(x, 0, 255).astype(np.uint8))
    pen = ImageDraw.Draw(picture)
    for _ in range(int(dice.integers(0, 3))): # Scratches and dust
        a, b = dice.uniform(0, 192), dice.uniform(0, 144)
        pen.line([(a, b), (a + dice.uniform(-2, 2), b + dice.uniform(4, 40))], fill=int(dice.choice([30, 225])), width=1)
    return picture


def film():
    sheet = Image.new("L", (3072, 1728))
    for i in range(192):
        sheet.paste(film_card(i), (i % 16 * 192, i // 16 * 144))
    sheet.save(ART / "theater/flipbooks/pier.jpg", quality=80, optimize=True)


# --- Pressed pennies

def pennies():
    """Four coppers rolled long, 512 by 320 each, two to a row."""
    from pier_story_posters import horse
    sheet = Image.new("RGB", (1024, 640), "#8a4a2a")
    for i in range(4):
        s = Sheet(512, 320, "#000000")
        white = "#ffffff"
        s.ring(0, 0, 1, 1, "#000000")
        s.line([(256 + math.cos(a) * 226, 160 + math.sin(a) * 136) for a in np.linspace(0, math.tau, 90)], 5, white)
        for k in range(60):
            a = math.tau * k / 60
            s.disc(256 + math.cos(a) * 210, 160 + math.sin(a) * 121, 2.6, "#bbbbbb")
        s.words("CLOUD PIER", 256, 62, 230, white, "sign", 36, bend=20)
        s.words(("NONE OF THEM TAME", "LOOK DOWN ONCE", "HOLD YOUR HAT", "SEE YOU IN THE SPRING")[i], 256, 258, 250, white, "sign", 24, bend=-12)
        if i == 0:
            s.at(256, 166, 0.66)
            horse(s, white, "#999999", "#cccccc", "#777777", white, "#000000")
            s.at()
        elif i == 1:
            for r, w in ((62, 6), (50, 3), (14, 4)):
                s.ring(256, 158, r, w, white)
            for k in range(12):
                a = math.tau * k / 12
                s.line([(256, 158), (256 + math.cos(a) * 62, 158 + math.sin(a) * 62)], 2.6, white)
                s.disc(256 + math.cos(a) * 64, 158 + math.sin(a) * 64, 7, white)
        elif i == 2:
            hill = [(120, 206), (190, 150), (236, 104), (290, 118), (334, 190), (400, 208)]
            s.line(hill, 7, white, True)
            for x, y in curve(hill, False, 5):
                s.line([(x, y), (x, 218)], 2.4, "#aaaaaa")
            s.at(276, 92, 0.9, 16)
            s.blob([(-30, -12), (28, -14), (34, 6), (-32, 6)], white)
            for px in (-14, 12):
                s.disc(px, -22, 8, white)
                s.line([(px, -16), (px + 8, -40)], 4, white)
            s.at()
        else: # A gull on a post
            s.box(240, 176, 272, 222, "#aaaaaa")
            s.blob([(196, 156), (210, 128), (234, 118), (274, 130), (326, 158), (280, 172), (228, 176)], white)
            s.blob([(236, 140), (280, 142), (330, 164), (280, 164)], "#888888")
            s.disc(212, 114, 17, white)
            s.poly([(200, 108), (170, 118), (200, 122)], "#bbbbbb")
            s.disc(208, 110, 3, "#000000")
        high = np.asarray(s.small().convert("L").filter(ImageFilter.GaussianBlur(1.3)), np.float32) / 255
        dice = np.random.default_rng(i + 20)
        high = high * 0.8 + 0.5 * soft(512, 320, 90, 4, dice) * 0.5 # Drawn out by the rollers
        slope = np.roll(high, 2, 0) - np.roll(high, -2, 0) + (np.roll(high, 2, 1) - np.roll(high, -2, 1)) * 0.6
        light = 0.62 + slope * -0.62 + 0.14 * high
        copper = np.array([214, 128, 82]) * (0.86 + 0.2 * soft(512, 320, 9, 6, dice))[..., None]
        sheet.paste(Image.fromarray(np.clip(copper * light[..., None], 0, 255).astype(np.uint8)), (i % 2 * 512, i // 2 * 320))
    sheet.save(OUT / "pennies.webp", quality=90, method=5)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or ["prints", "litter", "film", "pennies"]:
        globals()[name]()
        print("drew", name)
