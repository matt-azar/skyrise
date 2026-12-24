"""The sixteen posters of Cloud Pier, 512 by 768. See pier_story.py."""
from pier_story_art import *

W, H = 512, 768


def horse(s, body, dark, mane, saddle, trim, eye=INK):
    """A leaping carousel horse facing left, about 280 wide, middle at 0, 0."""
    for path, w0, w1 in (([(-46, 10), (-92, 6), (-112, 34), (-104, 56)], 24, 9), ([(70, 0), (66, 44), (98, 62), (116, 92)], 34, 9)):
        s.line(path, w0, dark, True, w1)
        x, y = path[-1]
        s.oval(x + (4 if x > 0 else -2), y + 5, 9, 7, INK, 30)
    s.line([(94, -34), (126, -40), (142, -6), (128, 26), (150, 56)], 26, mane, True, 5)
    s.line([(96, -28), (116, -20), (124, 10), (112, 44), (126, 70)], 18, mane, True, 4)
    s.blob([(-126, -58), (-140, -66), (-140, -82), (-122, -104), (-104, -124), (-88, -128), (-62, -116), (-38, -84), (-20, -54), (10, -42), (42, -46), (74, -52), (98, -34), (104, -6), (92, 16),
            (62, 20), (34, 18), (2, 28), (-32, 28), (-60, 18), (-80, -8), (-80, -36), (-88, -62), (-104, -60)], body)
    for path, w0, w1 in (([(-58, 6), (-86, 30), (-66, 58), (-52, 62)], 27, 10), ([(86, -8), (92, 36), (122, 58), (146, 86)], 42, 10)):
        s.line(path, w0, body, True, w1)
        x, y = path[-1]
        s.oval(x + 5, y + 4, 10, 8, INK, 35)
    s.poly([(-98, -122), (-94, -148), (-82, -124)], body) # Ears
    s.poly([(-86, -124), (-78, -146), (-72, -120)], dark)
    for i in range(7): # A mane blown back in locks
        x, y = -80 + i * 10, -124 + i * 11 + i * i * 0.3
        s.line([(x, y), (x + 20, y - 12), (x + 38, y - 2), (x + 48, y + 12)], 17, mane, True, 3)
    s.line([(-96, -126), (-112, -122), (-116, -108)], 11, mane, True, 3)
    s.blob([(-22, -56), (-8, -44), (16, -40), (36, -50), (44, -40), (32, 10), (4, 20), (-20, 6), (-30, -30)], saddle)
    s.blob([(-20, -62), (-6, -48), (16, -44), (38, -58), (40, -46), (18, -34), (-10, -36), (-26, -50)], trim)
    s.line([(-26, 14), (4, 28), (34, 12)], 5, trim, True)
    s.line([(-78, -20), (-58, 2), (-30, -8)], 8, trim, True) # Breast strap
    s.line([(44, -28), (74, -36), (102, -18)], 7, trim, True)
    for x, y in ((-68, -8), (-46, 0), (60, -33), (84, -31)):
        s.disc(x, y, 6, saddle)
    s.line([(-122, -64), (-112, -88), (-90, -100)], 5, saddle, True) # Bridle
    s.line([(-126, -96), (-108, -74), (-94, -64)], 4, saddle, True)
    s.line([(-114, -76), (-70, -56), (-24, -50)], 3.5, saddle, True)
    s.oval(-112, -99, 6, 5, PALE, -30)
    s.disc(-113, -99, 3.4, eye)
    s.oval(-133, -76, 3, 2, INK, -40)
    s.line([(-138, -66), (-126, -68)], 2.4, INK)


def gull(s, x, y, size, color, tip=INK, flip=False):
    """A gull in flight."""
    f = -1 if flip else 1
    p = lambda a, b: (x + a * size * f, y + b * size)
    s.line([p(-1.6, -0.5), p(-0.8, -0.72), p(0, 0)], 0.2 * size, color, True)
    s.line([p(0, 0), p(0.7, -0.9), p(1.6, -0.75)], 0.2 * size, color, True)
    s.oval(x, y + 0.04 * size, 0.44 * size, 0.16 * size, color)
    for a in (-1.72, 1.7):
        s.disc(*p(a, -0.5 if a < 0 else -0.72), 0.12 * size, tip)


def title(s, big, small, band, ink=CREAM, y=640, face="deco", tall=92, strap=True, under=CREAM, shade=None):
    s.box(0, y - 62, W, H, band)
    s.box(0, y - 62, W, y - 58, under)
    s.words(big, W / 2, y - 6, 424, ink, face, tall, shade)
    s.words(small, W / 2, y + 50, 400, under, "sign_light", 30)
    if strap:
        s.words("CLOUD PIER", W / 2, y + 86, 300, ink, "sign", 21, spread=0.35)


def person(s, x, y, size, color, arms=None, head=None):
    """A small standing figure whose feet are at x, y."""
    s.disc(x, y - size * 0.9, size * 0.1, head or color)
    s.poly([(x - size * 0.13, y - size * 0.76), (x + size * 0.13, y - size * 0.76), (x + size * 0.1, y - size * 0.4), (x - size * 0.1, y - size * 0.4)], color)
    for side in (-1, 1):
        s.line([(x + side * size * 0.05, y - size * 0.42), (x + side * size * 0.08, y)], size * 0.09, color)
        ax, ay = arms or (0.2, -0.45)
        s.line([(x + side * size * 0.12, y - size * 0.73), (x + side * size * ax, y + ay * size)], size * 0.065, color)


def carousel():
    s = Sheet(W, H, TEAL)
    s.rays(256, 330, SEA, 20)
    s.disc(256, 330, 178, GOLD)
    s.disc(256, 330, 164, CREAM)
    s.rays(256, 330, PALE, 24, 160, 0.1)
    s.line([(262, 70), (262, 560)], 13, "#a8783a")
    for i in range(24):
        s.line([(256, 78 + i * 21), (268, 86 + i * 21)], 4, GOLD)
    s.at(256, 342, 1.42, -9)
    horse(s, CORAL, RUST, CREAM, NAVY, GOLD)
    s.at()
    s.poly([(0, 0), (W, 0), (W, 74), (0, 74)], CORAL) # The canopy above
    for i in range(9):
        s.oval(i * 64, 72, 32, 30, CREAM if i % 2 else CORAL)
        s.disc(i * 64, 74, 6, GOLD)
    title(s, "GRAND CAROUSEL", "Thirty horses. None of them tame.", NAVY)
    return s


def wheel():
    s = Sheet(W, H, NAVY)
    s.fade(0, 580, "#141f3c", "#24406a", "#a86a63", "#dda06a")
    dice = np.random.default_rng(4)
    for i in range(60):
        s.disc(dice.uniform(20, 492), dice.uniform(20, 300), dice.uniform(0.8, 2.2), PALE)
    s.disc(110, 116, 44, PALE)
    s.disc(128, 106, 40, "#1a2a4b")
    s.city(590, "#16213a", 3, 90, "#e6b45e")
    cx, cy, r = 292, 322, 216
    for side in (-1, 1):
        s.line([(cx, cy), (cx + side * 120, 620)], 13, "#101828")
    for i in range(16):
        a = math.tau * i / 16
        s.line([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r)], 3.4, CREAM)
    s.ring(cx, cy, r, 8, CORAL)
    s.ring(cx, cy, r - 24, 4, CREAM)
    s.ring(cx, cy, 58, 4, CREAM)
    for i in range(48):
        a = math.tau * i / 48
        s.disc(cx + math.cos(a) * (r + 1), cy + math.sin(a) * (r + 1), 4.2, "#ffd98a")
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        color = (CORAL, GOLD, SEA)[i % 3]
        s.line([(x, y), (x, y + 12)], 3, CREAM)
        s.oval(x, y + 14, 21, 15, color, 0, 180, 360)
        s.blob([(x - 18, y + 26), (x + 18, y + 26), (x + 12, y + 42), (x - 12, y + 42)], color)
        s.disc(x - 5, y + 21, 4, PALE)
        s.disc(x + 6, y + 21, 4, PALE)
    s.disc(cx, cy, 22, GOLD)
    s.star(cx, cy, 17, CORAL, 8, 0.6)
    title(s, "SKYLINE WHEEL", "See clear over the edge of town", CORAL, shade=RUST)
    return s


def coaster():
    s = Sheet(W, H, GOLD)
    s.fade(0, 600, "#e8b65a", "#dd8450", "#b04a3c")
    s.disc(140, 236, 104, PALE)
    s.rays(140, 236, "#e9bf6d", 22)
    s.disc(140, 236, 104, PALE)
    for x, y, r, seed in ((440, 120, 48, 1), (60, 392, 40, 2)):
        s.cloud(x, y, r, "#f0d59a", seed)
    track = curve([(-60, 520), (60, 330), (170, 176), (262, 128), (344, 190), (410, 390), (470, 540), (600, 600)], False, 24)
    wood = "#5b2c2a"
    for i, (x, y) in enumerate(track[::7]): # The trestle under it
        s.line([(x, y), (x, 640)], 4.5, wood)
    for y in range(180, 640, 44):
        span = [x for x, ty in track if ty < y]
        if span:
            s.line([(min(span), y), (max(span), y)], 3.4, wood)
    xs = [p for p in track[::7]]
    for a, b in zip(xs, xs[1:]):
        for y in range(180, 640, 88):
            if a[1] < y and b[1] < y:
                s.line([(a[0], y), (b[0], y + 88)], 2, wood)
    s.line(track, 13, CREAM)
    s.line([(x, y + 9) for x, y in track], 5, wood)
    for k, color in ((82, NAVY), (95, CORAL), (108, NAVY)): # Three cars over the top
        (x, y), (x1, y1) = track[k], track[k + 2]
        s.at(x, y - 6, 1.15, math.degrees(math.atan2(y1 - y, x1 - x)))
        for px in (-14, 12):
            s.line([(px, -30), (px - 14, -62)], 6, "#e9b98f")
            s.line([(px, -30), (px + 8, -64)], 6, "#e9b98f")
            s.box(px - 9, -36, px + 9, -14, (TEAL if px < 0 else GOLD))
            s.disc(px, -44, 9, "#e9b98f")
            s.oval(px - 2, -50, 9, 4, RUST, 10)
            s.oval(px + 3, -41, 2.5, 3.5, INK)
        s.blob([(-34, -22), (-20, -18), (22, -18), (38, -26), (42, -2), (30, 4), (-28, 4), (-36, -4)], color)
        s.line([(-30, -8), (36, -9)], 4, GOLD)
        s.disc(-18, 6, 6, INK)
        s.disc(22, 6, 6, INK)
        s.at()
    s.at(412, 226, 1, 24) # A hat, long gone
    s.oval(0, 0, 25, 6, INK)
    s.box(-13, -17, 13, 0, INK)
    s.box(-13, -6, 13, -2, CORAL)
    s.at()
    title(s, "THE NOR'EASTER", "Hold on to your hat. Hold on to his.", NAVY, CREAM, shade=CORAL)
    return s


def airships():
    s = Sheet(W, H, SKY)
    s.fade(0, 600, "#5fa09c", "#a9cdbd", "#f0dfb4")
    s.rays(256, -30, "#b5d3c0", 26, 900, 0.05)
    for x, y, r, k in ((90, 468, 58, 5), (400, 520, 74, 6), (250, 560, 90, 7), (430, 92, 34, 8)):
        s.cloud(x, y, r, PALE, k)
    s.city(660, "#6d8d86", 9, 110)
    for x, y, size, turn, color, stripe in ((196, 236, 1.32, -14, CORAL, CREAM), (384, 380, 0.82, -10, TEAL, CREAM), (96, 420, 0.6, -8, NAVY, GOLD)):
        s.line([(262, -10), (x - 30 * size, y - 30 * size)], 3.4 * size, INK)
        s.line([(262, -10), (x + 34 * size, y - 40 * size)], 3.4 * size, INK)
        s.at(x, y, size, turn)
        for fin in ([(84, -10), (134, -48), (128, -4)], [(84, 12), (132, 44), (128, 4)]):
            s.poly(fin, RUST if color == CORAL else INK)
        hull = [(-138, 2), (-112, -26), (-56, -42), (10, -42), (74, -26), (124, 0), (74, 26), (10, 42), (-56, 42), (-112, 28)]
        s.blob(hull, color)
        s.blob([(x_, y_ * 0.36) for x_, y_ in hull], stripe)
        s.blob([(x_ * 0.985, y_ * 0.16) for x_, y_ in hull], color)
        for x_ in (-72, -20, 34):
            s.line([(x_, -40), (x_ + 7, 0), (x_, 40)], 2, INK, True)
        s.blob([(-52, 40), (30, 40), (22, 62), (-40, 62)], GOLD)
        for i in range(4):
            s.box(-38 + i * 16, 45, -28 + i * 16, 54, INK)
        s.disc(-140, 2, 6, GOLD)
        s.oval(-146, 2, 4, 30, INK, 12)
        s.at()
        if size > 1:
            for i, px in enumerate((-40, -8, 20)): # Waving from the gondola
                s.disc(x + px * size, y + 52 * size - px * 0.32, 8, "#e9b98f")
    gull(s, 420, 212, 20, PALE)
    gull(s, 70, 120, 14, PALE, flip=True)
    title(s, "CAPTIVE AIRSHIPS", "Tethered for your peace of mind", CORAL, CREAM, shade=RUST)
    return s


def moon():
    s = Sheet(W, H, "#16203e")
    s.fade(0, 600, "#101832", "#22345e", "#3e6a7c")
    dice = np.random.default_rng(8)
    for i in range(70):
        s.disc(dice.uniform(16, 496), dice.uniform(16, 420), dice.uniform(0.8, 2), PALE)
    for x, y, r in ((70, 90, 13), (446, 76, 17), (470, 330, 10), (44, 336, 11)):
        s.star(x, y, r, GOLD, 5)
    s.disc(268, 268, 186, "#c98f42")
    s.disc(262, 262, 182, "#f0d592")
    for x, y, r in ((150, 330, 23), (356, 160, 27), (330, 372, 19), (196, 142, 16), (394, 270, 13), (238, 402, 12)):
        s.disc(x, y, r, "#dcb66b")
        s.oval(x + 3, y + 3, r * 0.8, r * 0.8, "#e6c67e")
    # A sleepy face
    for x in (204, 316):
        s.oval(x, 238, 30, 24, "#cf9d52", 0, 180, 360)
        s.line([(x - 32, 240), (x, 254), (x + 32, 240)], 6, "#5a3a28", True)
        for k in (-20, 0, 20):
            s.line([(x + k, 250), (x + k * 1.3, 262)], 4, "#5a3a28")
        s.line([(x - 36, 200), (x, 188), (x + 36, 202)], 7, "#a8743a", True)
    s.line([(262, 236), (250, 292), (266, 304), (278, 296)], 6, "#b9833f", True)
    s.oval(176, 306, 26, 17, "#e4a468")
    s.oval(346, 306, 26, 17, "#e4a468")
    s.line([(214, 338), (262, 362), (312, 336)], 8, "#a3453a", True)
    s.waves(500, "#2d5a72", 15, 74, 10)
    s.waves(526, "#214a66", 15, 88, 48)
    # The boat, with two aboard and a lantern
    s.line([(196, 512), (262, 520), (330, 510)], 3, PALE, True)
    s.blob([(170, 470), (212, 494), (262, 498), (318, 494), (366, 460), (354, 508), (318, 532), (212, 532), (184, 508)], CORAL)
    s.line([(174, 474), (214, 498), (264, 502), (318, 497), (362, 466)], 6, CREAM, True)
    s.line([(362, 464), (372, 434), (356, 420)], 5, GOLD, True)
    s.disc(352, 430, 9, "#ffdf94")
    for x, color, hat in ((236, NAVY, GOLD), (274, CREAM, CORAL)):
        s.oval(x, 480, 18, 25, color, 0, 180, 360)
        s.disc(x, 446, 13, "#e9b98f")
        s.oval(x, 440, 18, 5, hat)
        s.oval(x, 439, 11, 11, hat, 0, 180, 360)
    s.waves(552, "#17385a", 13, 66, 20)
    title(s, "A TRIP TO THE MOON", "Return fare included", TEAL, CREAM, shade=NAVY)
    return s


def bumpers():
    s = Sheet(W, H, CREAM)
    s.rays(256, 330, GOLD, 16, 900, 0.1)
    for r, color in ((192, CORAL), (150, PALE)):
        s.star(256, 312, r, color, 12, 0.66)
    s.words("WHAM!", 256, 206, 210, CORAL, "round", 86, INK, turn=-7)
    for x, flip, color, coat, hair in ((132, False, TEAL, CORAL, INK), (380, True, CORAL, NAVY, "#a85a2c")):
        s.at(x, 420, 1.1, -7 if not flip else 7, flip)
        s.line([(-70, -40), (-88, -250)], 5, INK)
        s.line([(-96, -250), (-70, -262)], 6, INK)
        s.star(-88, -258, 18, GOLD, 8, 0.5)
        s.line([(-50, -70), (-22, -52), (12, -58)], 14, coat, True) # Arm to the wheel
        s.blob([(-74, -30), (-66, -82), (-44, -92), (-26, -78), (-20, -30)], coat)
        s.disc(-42, -112, 21, "#ecbf96")
        s.blob([(-66, -112), (-62, -136), (-40, -142), (-22, -130), (-30, -122), (-50, -120), (-56, -104)], hair)
        s.disc(-32, -114, 3, INK)
        s.oval(-28, -100, 7, 5, RUST)
        s.oval(18, -52, 7, 20, INK, 24)
        s.blob([(-104, -34), (-60, -40), (0, -44), (52, -40), (92, -20), (104, 14), (90, 34), (-96, 34), (-112, 6)], color)
        s.blob([(40, -34), (88, -18), (98, 6), (56, 2)], CREAM)
        s.line([(-98, -10), (30, -14)], 6, CREAM, True)
        s.line([(-116, 32), (112, 32)], 24, INK)
        s.disc(80, -4, 11, GOLD)
        s.at()
    for x, y, t in ((256, 356, 0), (236, 300, 0.4), (282, 296, 0.8)):
        s.star(x, y, 20, INK, 6, 0.35, t)
        s.star(x, y, 13, GOLD, 6, 0.35, t)
    title(s, "BUMPER CARS", "Apologies at the gate", NAVY, GOLD, face="round", tall=78)
    return s


def teacups():
    s = Sheet(W, H, ROSE)
    s.fade(0, 600, "#e8b08e", "#efcf9f")
    for i in range(7):
        s.ring(256, 470, 90 + i * 62, 14, "#e39c80" if i % 2 else "#f3dcb0")
    s.oval(256, 512, 216, 62, "#b9705a")
    s.oval(256, 504, 212, 58, PALE)
    s.oval(256, 502, 168, 42, "#dcc79a")
    cup = [(110, 262), (402, 262), (392, 356), (352, 440), (300, 486), (212, 486), (160, 440), (120, 356)]
    s.line([(392, 292), (464, 282), (470, 352), (424, 398), (366, 408)], 26, TEAL, True)
    s.oval(256, 264, 150, 44, "#24615e")
    for x, y, coat, hair, hat in ((190, 256, CORAL, INK, None), (324, 252, NAVY, "#7a3f24", GOLD)): # Two riders, hanging on
        s.blob([(x - 44, y + 30), (x - 34, y - 18), (x, y - 32), (x + 34, y - 18), (x + 44, y + 30)], coat)
        s.disc(x, y - 58, 32, "#ecbf96")
        if hat:
            s.oval(x, y - 78, 48, 11, hat, -8)
            s.oval(x, y - 80, 30, 27, hat, -8, 180, 360)
            s.line([(x - 28, y - 80), (x + 29, y - 88)], 7, CORAL)
        else:
            s.blob([(x - 36, y - 50), (x - 38, y - 84), (x - 8, y - 98), (x + 28, y - 88), (x + 36, y - 54), (x + 22, y - 72), (x - 10, y - 78), (x - 26, y - 66)], hair)
            s.line([(x - 34, y - 70), (x - 70, y - 86), (x - 92, y - 76)], 14, hair, True, 4)
        for side in (-11, 12):
            s.line([(x + side - 6, y - 58), (x + side, y - 63), (x + side + 6, y - 58)], 3, INK, True)
        s.oval(x, y - 44, 10, 8, RUST, 0, 0, 180)
        s.disc(x - 20, y - 48, 6, "#e39c80")
        s.disc(x + 20, y - 48, 6, "#e39c80")
    s.blob(cup, TEAL)
    front = [(108, 266), (256, 308), (404, 266)]
    s.line(front, 14, CREAM, True)
    for i in range(6): # Roses on the china
        x = 146 + i * 44
        y = 372 + math.sin(i * 1.3) * 16
        s.disc(x, y, 15, CORAL)
        s.disc(x + 3, y - 2, 9, ROSE)
        s.oval(x - 16, y + 12, 10, 5, SKY, 30)
        s.oval(x + 16, y + 12, 10, 5, SKY, -30)
    s.oval(256, 488, 62, 12, "#24615e")
    s.line([(70, 212), (44, 250), (52, 300)], 8, PALE, True, 1)
    s.line([(450, 190), (478, 214), (484, 258)], 8, PALE, True, 1)
    s.words("TEA PARTY", 256, 106, 424, CORAL, "script", 128, PALE)
    s.box(0, 590, W, H, CORAL)
    s.words("One lump, or two hundred turns?", 256, 632, 420, CREAM, "sign_light", 32)
    s.words("CLOUD PIER", 256, 690, 360, CREAM, "sign", 48, spread=0.2)
    return s


def slide():
    s = Sheet(W, H, NAVY)
    s.fade(0, 600, "#1b2c4e", "#33587a", "#c98a6a")
    for a in (-1, 1):
        s.poly([(256, 150), (256 + a * 420, 40), (256 + a * 420, 214)], "#d9b96f")
        s.poly([(256, 150), (256 + a * 420, 80), (256 + a * 420, 180)], "#f0dba0")
    s.waves(540, "#2b4d6e", 12, 60, 0)
    s.poly([(196, 566), (316, 566), (296, 196), (216, 196)], CREAM)
    for i in range(4): # Painted bands
        y0, y1 = 236 + i * 92, 280 + i * 92
        e = lambda y: 40 + (y - 196) * 20 / 370
        s.poly([(256 - e(y0), y0), (256 + e(y0), y0), (256 + e(y1), y1), (256 - e(y1), y1)], CORAL)
    s.box(204, 182, 308, 198, INK)
    s.box(224, 124, 288, 184, "#ffe3a0")
    for x in (224, 245, 267, 288):
        s.line([(x, 124), (x, 184)], 4, INK)
    s.poly([(212, 126), (256, 78), (300, 126)], CORAL)
    s.disc(256, 74, 9, GOLD)
    turns = []
    for i in range(141): # The slide, going round and round
        t = i / 140
        a = t * math.tau * 3.1 + 0.4
        turns.append((256 + math.cos(a) * (70 + t * 76), 216 + t * 330 + math.sin(a) * 19, math.sin(a)))
    for i in range(140):
        (x0, y0, d0), (x1, y1, _) = turns[i], turns[i + 1]
        if d0 > -0.25:
            s.line([(x0, y0 + 9), (x1, y1 + 9)], 30, "#8a5a2c")
            s.line([(x0, y0), (x1, y1)], 26, GOLD)
            s.line([(x0, y0 - 12), (x1, y1 - 12)], 5, PALE)
    for i, coat in ((52, TEAL), (98, CORAL)): # Riders on their mats
        x, y, _ = turns[i]
        s.at(x, y - 10, 1.3, 14)
        s.oval(0, 4, 24, 6, INK)
        s.blob([(-10, 2), (-8, -20), (8, -20), (10, 2)], coat)
        s.disc(0, -28, 8.5, "#ecbf96")
        s.oval(-2, -34, 8.5, 4.5, RUST, 12)
        s.line([(-8, -16), (-22, -34)], 5, coat)
        s.line([(8, -16), (22, -36)], 5, coat)
        s.at()
    s.waves(560, "#1e3a5a", 12, 70, 30)
    title(s, "LIGHTHOUSE SLIDE", "The quick way down from 38", CORAL, CREAM, shade=RUST)
    return s


def fun_house():
    s = Sheet(W, H, GOLD)
    s.fade(0, 768, "#e7b860", "#d98c52")
    for i in range(9): # A crooked checkerboard ground
        for j in range(4):
            if (i + j) % 2:
                a = lambda u, v: (256 + (u - 4.5) * (90 + v * 40) + v * 26, 470 + v * 34 + u * 5)
                s.poly([a(i, j), a(i + 1, j), a(i + 1, j + 1), a(i, j + 1)], "#7c3a2c")
    s.at(256, 330, 1, 13)
    s.poly([(-150, 170), (150, 150), (120, -76), (-128, -90)], CREAM)
    for i in range(9):
        x = -140 + i * 32
        s.line([(x * 0.86, -88), (x, 166)], 2.4, "#c9b083")
    s.poly([(-176, -76), (20, -214), (168, -68)], TEAL)
    s.poly([(-176, -76), (168, -68), (166, -50), (-174, -58)], "#24615e")
    s.poly([(66, -150), (108, -154), (104, -210), (62, -206)], CORAL)
    for x, y, turn in ((-78, -14, -14), (70, -20, 18)): # Eyes for windows
        c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        s.oval(x, y, 37, 30, INK, turn)
        s.oval(x, y, 31, 24, PALE, turn)
        s.disc(x + 9, y + 5, 13, NAVY)
        s.disc(x + 13, y + 1, 4, PALE)
        s.line([(x - 40, y - 34 + (10 if x > 0 else -4)), (x + 38, y - 38 - (6 if x > 0 else -10))], 9, INK)
    s.poly([(-8, 14), (18, 12), (30, 50), (-16, 52)], CORAL)
    s.blob([(-76, 78), (0, 64), (78, 74), (66, 158), (-66, 166)], "#4b1c1c") # A door for a mouth
    for i in range(7):
        s.box(-64 + i * 19, 72 + abs(i - 3) * 2, -48 + i * 19, 92 + abs(i - 3) * 2, PALE)
    s.blob([(-34, 160), (0, 132), (34, 156)], ROSE)
    s.at()
    person(s, 92, 566, 100, NAVY, (0.34, -1.0), "#ecbf96")
    s.at(424, 170, 1, 180)
    person(s, 0, 0, 96, CORAL, (0.32, -0.95), "#ecbf96") # And one walking on the sky
    s.at()
    s.box(0, 580, W, H, NAVY)
    s.words("TOPSY-TURVY", 256, 620, 430, GOLD, "round", 80, turn=-2)
    s.words("HOUSE", 256, 676, 200, CREAM, "round", 60, turn=178)
    s.words("Way out is up", 256, 722, 260, CREAM, "sign_light", 26)
    return s


def striker():
    s = Sheet(W, H, TEAL)
    s.fade(0, 600, "#26605f", "#5fa39b", "#ecd9ab")
    s.rays(386, 92, "#4d938c", 18, 760, 0.1)
    s.box(356, 96, 416, 590, CREAM)
    s.box(362, 102, 410, 590, CORAL)
    s.box(381, 110, 391, 580, INK)
    marks = [("GIANT", 150), ("CHAMP", 216), ("MASHER", 282), ("SPORT", 348), ("CLERK", 414), ("POET", 480)]
    for name, y in marks:
        s.box(330, y - 14, 442, y + 14, GOLD)
        s.words(name, 386, y, 96, INK, "sign", 25)
    s.star(386, 84, 62, GOLD, 14, 0.7)
    s.oval(386, 84, 34, 34, "#f0d592", 0, 180, 360)
    s.box(350, 82, 422, 90, "#b9833f")
    s.disc(386, 96, 7, INK)
    # A strongman mid-swing
    skin = "#e6b088"
    s.line([(150, 196), (92, 92)], 12, "#6d4527")
    s.at(80, 74, 1, -30)
    s.box(-44, -25, 44, 25, "#7d5230")
    s.box(-44, -25, -32, 25, GOLD)
    s.box(32, -25, 44, 25, GOLD)
    s.at()
    s.line([(120, 330), (104, 262), (146, 200)], 34, skin, True, 24)
    s.line([(214, 322), (214, 250), (156, 212)], 34, skin, True, 24)
    s.blob([(108, 330), (128, 300), (166, 292), (206, 300), (226, 332), (212, 400), (204, 444), (132, 444), (122, 400)], CREAM)
    for y in (326, 352, 378, 404, 430):
        s.line([(118 + (y - 326) * 0.08, y), (218 - (y - 326) * 0.12, y)], 9, CORAL)
    s.disc(166, 262, 29, skin)
    s.oval(166, 246, 30, 18, INK, 0, 180, 360)
    s.line([(142, 276), (166, 270), (190, 276)], 9, INK, True, 9)
    s.line([(142, 276), (130, 268)], 6, INK)
    s.line([(190, 276), (202, 268)], 6, INK)
    s.disc(156, 258, 3, INK)
    s.disc(178, 258, 3, INK)
    s.line([(146, 440), (122, 500), (128, 570)], 40, NAVY, True, 26)
    s.line([(190, 440), (222, 500), (218, 570)], 40, NAVY, True, 26)
    s.oval(118, 580, 26, 11, INK)
    s.oval(228, 580, 26, 11, INK)
    s.box(126, 430, 212, 446, GOLD)
    s.oval(300, 578, 46, 14, "#6d4527")
    s.box(254, 564, 346, 578, "#6d4527")
    s.oval(300, 564, 46, 14, CORAL)
    title(s, "HIGH STRIKER", "Ring the bell. Wake the gulls.", CORAL, CREAM, shade=RUST)
    return s


def mermaids():
    s = Sheet(W, H, TEAL)
    s.fade(0, 600, "#efd7a2", "#e6a07c", "#4f9b94")
    s.disc(256, 230, 152, "#f6e5b8")
    s.rays(256, 230, "#f0cf98", 26, 700)
    s.disc(256, 230, 152, "#f6e5b8")
    skin, hair = "#e8b48e", "#a8432e"
    s.blob([(170, 150), (206, 92), (262, 78), (316, 102), (340, 160), (330, 214), (372, 268), (356, 330), (384, 380), (330, 372), (300, 300), (210, 300), (176, 380), (128, 366), (156, 312), (136, 260), (176, 214)], hair) # Her hair, afloat
    s.line([(296, 262), (356, 232), (372, 160)], 26, skin, True, 17) # Waving
    s.blob([(362, 162), (362, 126), (372, 118), (386, 130), (386, 160)], skin)
    s.line([(214, 262), (160, 308), (196, 352)], 26, skin, True, 17)
    s.blob([(200, 244), (256, 232), (310, 246), (308, 300), (296, 352), (308, 400), (204, 400), (216, 352), (204, 300)], skin)
    s.box(238, 204, 274, 252, "#d59c78")
    s.oval(256, 176, 46, 56, skin)
    s.blob([(206, 176), (212, 118), (256, 102), (302, 120), (308, 178), (290, 146), (256, 134), (224, 146)], hair)
    for x in (238, 276):
        s.line([(x - 10, 176), (x, 170), (x + 10, 176)], 4, INK, True)
        s.disc(x, 177, 4, TEAL)
        s.line([(x - 11, 160), (x, 155), (x + 11, 160)], 3, "#7c3324", True)
    s.oval(257, 210, 11, 5, CORAL)
    s.oval(226, 194, 8, 6, "#e39c80")
    s.oval(288, 194, 8, 6, "#e39c80")
    for i, r in enumerate((14, 20, 26, 20, 14)): # A crown of shells
        s.poly([(204 + i * 26 - 10, 124), (204 + i * 26, 124 - r * 1.5 - (12 if i == 2 else 0)), (204 + i * 26 + 10, 124)], GOLD)
        s.disc(204 + i * 26, 124 - r * 1.5 - (12 if i == 2 else 0), 5, PALE)
    s.box(196, 118, 318, 130, GOLD)
    for x in (230, 282):
        for k in range(5):
            s.poly([(x, 316), (x - 26 + k * 10.5, 272), (x - 16 + k * 10.5, 270)], CORAL if k % 2 else "#e07a5c")
        s.oval(x, 276, 27, 12, CORAL, 0, 180, 360)
    s.blob([(202, 384), (256, 372), (310, 384), (324, 440), (300, 508), (250, 548), (190, 556), (222, 520), (226, 470), (206, 430)], "#2c6f6c") # The tail
    for row in range(8):
        for k in range(6):
            x, y = 214 + k * 18 + (row % 2) * 9 - max(row - 4, 0) * 5, 398 + row * 17
            if y < 500 or x < 282:
                s.oval(x, y, 9, 9, "#4f9b94", 0, 0, 180)
    s.blob([(196, 556), (150, 520), (96, 522), (120, 552), (106, 596), (160, 586), (204, 566)], "#2c6f6c")
    s.waves(540, "#286663", 14, 70, 12)
    s.poly([(300, 250), (322, 258), (222, 404), (204, 392)], PALE) # Her sash
    s.words("MISS CLOUD PIER", 264, 327, 128, CORAL, "sign", 16, turn=-55)
    s.box(0, 566, W, H, NAVY)
    s.words("MERMAID PARADE", 256, 616, 436, GOLD, "deco", 100)
    s.words("First Saturday in July", 256, 664, 330, CREAM, "script", 44)
    s.words("LEGS OPTIONAL", 256, 716, 300, CREAM, "sign", 30, spread=0.2)
    return s


def babies():
    s = Sheet(W, H, SKY)
    for i in range(14):
        s.box(i * 40, 0, i * 40 + 20, H, "#aed0c5")
    s.disc(256, 330, 206, CORAL)
    for i in range(30): # A frilled rosette
        a = math.tau * i / 30
        s.disc(256 + math.cos(a) * 204, 330 + math.sin(a) * 204, 24, CREAM if i % 2 else CORAL)
    s.disc(256, 330, 190, PALE)
    for side in (-1, 1):
        s.poly([(256 + side * 40, 500), (256 + side * 120, 486), (256 + side * 156, 604), (256 + side * 104, 586), (256 + side * 74, 612)], RUST)
    skin = "#efbf9c"
    for i in range(19): # The bonnet
        a = math.pi + math.pi * 1.24 * (i - 2.0) / 15
        s.disc(256 + math.cos(a) * 142, 322 + math.sin(a) * 140, 27, "#e8d4ae" if i % 2 else CREAM)
    s.disc(256, 318, 138, CREAM)
    s.oval(256, 340, 116, 112, skin)
    s.oval(180, 384, 42, 34, "#eca58a")
    s.oval(332, 384, 42, 34, "#eca58a")
    s.line([(256, 226), (270, 250), (248, 262), (262, 236)], 7, "#a8672e", True, 3)
    for x in (212, 300):
        s.oval(x, 326, 20, 24, PALE)
        s.disc(x + 3, 328, 14, NAVY)
        s.disc(x + 8, 321, 5, PALE)
        s.line([(x - 22, 288), (x, 278), (x + 20, 290)], 5, "#a8672e", True)
    s.line([(246, 366), (256, 372), (268, 366)], 5, "#cf8f6c", True)
    s.blob([(222, 396), (256, 390), (292, 396), (276, 424), (236, 424)], "#8d3b2a")
    s.box(247, 394, 265, 406, PALE)
    for side in (-1, 1): # A great bow
        s.blob([(256, 466), (256 + side * 78, 434), (256 + side * 92, 500), (256 + side * 70, 512)], GOLD)
    s.disc(256, 468, 17, "#b9833f")
    s.words("BABY CONTEST", 256, 72, 440, CORAL, "round", 82, CREAM)
    s.box(0, 598, W, H, NAVY)
    s.words("1937", 256, 638, 200, GOLD, "deco", 84)
    s.words("Every baby judged fairly, twice", 256, 688, 400, CREAM, "sign_light", 27)
    s.words("CLOUD PIER BANDSTAND", 256, 724, 380, CREAM, "sign", 21, spread=0.2)
    return s


def last_day():
    s = Sheet(W, H, ROSE)
    s.fade(0, 560, "#2c4a68", "#9c6a70", "#e08c5c", "#efc27a")
    s.disc(256, 424, 112, "#f7dfa0")
    s.city(470, "#7f4b4e", 12, 60)
    s.fade(470, 600, "#b5694e", "#5c4454")
    for i in range(18): # The sun on the wet boards
        y = 482 + i * 6.4
        s.line([(256 - 84 + i * 3, y), (256 + 84 - i * 3, y)], 2.4, "#f0c27c")
    for y in range(500, 600, 16):
        s.line([(0, y), (W, y)], 2, "#50394a")
    dark = "#241d2b"
    for x, tall in ((92, 330), (60, 392)): # Mooring posts, a gull on one
        s.box(x - 17, tall, x + 17, 600, dark)
        s.oval(x, tall, 18, 6, "#4a3a44")
        for y in range(tall + 60, 600, 60):
            s.line([(x - 18, y), (x + 18, y + 4)], 6, "#6b5148")
    s.blob([(60, 306), (70, 280), (94, 276), (124, 290), (152, 312), (118, 318), (84, 322)], PALE)
    s.blob([(92, 290), (120, 288), (158, 316), (118, 312)], "#9aa09c")
    s.disc(72, 272, 14, PALE)
    s.poly([(60, 268), (38, 276), (60, 280)], GOLD)
    s.disc(68, 269, 2.5, INK)
    for x in (88, 100):
        s.line([(x, 318), (x, 332)], 3, GOLD)
    # Folded parasols and a pile of deck chairs
    s.line([(392, 600), (430, 330)], 7, dark)
    s.blob([(424, 340), (442, 338), (430, 456), (400, 500), (404, 440)], CORAL)
    s.blob([(424, 340), (432, 339), (418, 470), (402, 498)], CREAM)
    for i in range(4):
        y = 594 - i * 15
        s.line([(270, y), (372, y - 5)], 6, dark)
        s.line([(278, y - 7), (364, y - 11)], 4, (CORAL, TEAL, GOLD, CORAL)[i])
    s.box(0, 580, W, H, dark)
    s.words("LAST DAY", 256, 624, 400, GOLD, "deco", 100)
    s.words("OF THE SEASON", 256, 672, 300, CREAM, "sign", 34, spread=0.12)
    s.words("Labor Day, September 4, 1961", 256, 708, 380, CREAM, "sign_light", 26)
    s.words("See you in the spring!", 256, 100, 380, PALE, "script", 70, turn=-5)
    return s


def opening():
    s = Sheet(W, H, NAVY)
    s.fade(0, 600, "#132045", "#2f5077", "#d9a07a", "#f0d9a8")
    dice = np.random.default_rng(3)
    for x, y, r, color in ((120, 150, 82, GOLD), (380, 108, 98, CORAL), (276, 236, 56, SKY), (450, 270, 44, GOLD)): # Fireworks
        for i in range(22):
            a = math.tau * i / 22
            s.line([(x + math.cos(a) * r * 0.3, y + math.sin(a) * r * 0.3), (x + math.cos(a) * r, y + math.sin(a) * r + 6)], 4, color, False, 1)
            s.disc(x + math.cos(a) * r * 1.08, y + math.sin(a) * r * 1.08 + 7, 3, PALE)
    # The tower with the pier shining out of it
    s.poly([(150, 600), (362, 600), (338, 316), (174, 316)], "#1b2742")
    s.poly([(256, 236), (330, 318), (182, 318)], "#1b2742")
    for row in range(9):
        for k in range(8):
            if dice.random() < 0.4:
                s.box(178 + k * 21, 456 + row * 17, 186 + k * 21, 466 + row * 17, "#e6b45e")
    s.box(96, 362, 416, 384, CORAL)
    s.box(96, 384, 416, 390, GOLD)
    s.poly([(112, 392), (150, 444), (158, 392)], RUST)
    s.poly([(400, 392), (362, 444), (354, 392)], RUST)
    s.ring(330, 322, 36, 5, CREAM)
    for i in range(8):
        a = math.tau * i / 8
        s.line([(330, 322), (330 + math.cos(a) * 36, 322 + math.sin(a) * 36)], 2, CREAM)
        s.disc(330 + math.cos(a) * 37, 322 + math.sin(a) * 37, 5, (CORAL, GOLD)[i % 2])
    s.poly([(196, 326), (240, 296), (284, 326)], CREAM)
    s.box(204, 326, 276, 362, "#e6b45e")
    for i in range(4):
        s.box(204 + i * 18, 326, 209 + i * 18, 362, CORAL)
    s.poly([(118, 362), (126, 296), (146, 296), (154, 362)], CREAM)
    s.box(122, 320, 150, 334, CORAL)
    s.poly([(122, 296), (136, 278), (150, 296)], CORAL)
    for x, flag in ((106, GOLD), (406, SKY)):
        s.line([(x, 362), (x, 312)], 3, CREAM)
        s.poly([(x, 312), (x + 24, 320), (x, 328)], flag)
    for x, y, r, k in ((60, 566, 60, 3), (440, 572, 66, 4), (250, 602, 70, 5)):
        s.cloud(x, y, r, PALE, k)
    s.box(0, 584, W, H, CORAL)
    s.words("GRAND OPENING", 256, 628, 430, CREAM, "deco", 90, RUST)
    s.words("May 30, 1924", 256, 674, 280, CREAM, "script", 48)
    s.words("THE ONLY PIER WITH NO SEA UNDER IT", 256, 720, 430, CREAM, "sign", 24)
    return s


def dancing():
    s = Sheet(W, H, NAVY)
    s.fade(0, 600, "#16213f", "#2a3f63", "#51718a")
    s.disc(300, 236, 158, "#f2dc9f")
    s.disc(300, 236, 150, "#f6e7bb")
    for i in range(5):
        s.line([(0, 60 + i * 13), (256, 104 + i * 13 - abs(i - 2) * 2), (512, 48 + i * 13)], 1.4, "#40587c", True)
    for k in range(15): # Lanterns
        x = 16 + k * 34
        y = 70 + 44 * (1 - ((x - 256) / 256) ** 2)
        s.oval(x, y + 14, 11, 14, (CORAL, GOLD, SEA)[k % 3])
        s.box(x - 5, y - 1, x + 5, y + 2, INK)
    # A couple against the moon
    s.line([(214, 214), (140, 176), (96, 190)], 21, INK, True, 13)
    s.blob([(196, 196), (244, 190), (262, 250), (252, 330), (258, 420), (270, 560), (236, 566), (222, 430), (206, 560), (170, 562), (188, 420), (190, 300)], INK)
    s.disc(232, 156, 25, INK)
    s.poly([(224, 200), (238, 236), (246, 198)], PALE)
    s.disc(236, 201, 5, CORAL)
    dress = "#c4573f"
    s.blob([(262, 222), (300, 214), (318, 250), (308, 300), (340, 380), (392, 520), (418, 566), (340, 578), (262, 566), (276, 440), (276, 320), (262, 270)], dress)
    for i in range(4):
        s.line([(296, 310), (300 + i * 20, 430), (292 + i * 34, 566)], 4, RUST, True, 2)
    s.disc(276, 176, 22, "#e6b088")
    s.blob([(258, 158), (284, 146), (304, 166), (298, 196), (284, 186), (276, 164)], "#6d3423")
    s.line([(300, 226), (256, 214), (212, 206)], 14, "#e6b088", True, 9)
    s.line([(270, 230), (180, 196), (104, 190)], 13, "#e6b088", True, 9)
    title(s, "MOONLIGHT DANCING", "Saturdays, until the band goes home", TEAL, GOLD)
    return s


def lost():
    s = Sheet(W, H, CREAM)
    s.box(0, 0, W, 150, CORAL)
    s.words("LOST?", 256, 84, 380, CREAM, "round", 150, RUST)
    s.disc(256, 356, 176, SKY)
    s.disc(256, 356, 162, "#c9dccb")
    s.poly([(120, 470), (392, 470), (352, 502), (160, 502)], "#a89672")
    # A child from behind, with a balloon
    s.line([(300, 372), (332, 300), (330, 246)], 2.4, INK, True)
    s.oval(330, 212, 33, 40, CORAL)
    s.oval(318, 196, 8, 12, "#e39c80", 20)
    s.poly([(324, 254), (336, 254), (330, 246)], CORAL)
    s.line([(276, 366), (302, 372)], 15, "#e9b98f", False, 10)
    s.line([(224, 370), (206, 416)], 15, "#e9b98f", False, 10)
    s.blob([(226, 346), (252, 338), (278, 346), (292, 400), (312, 444), (252, 454), (194, 444), (212, 400)], NAVY)
    for x in (236, 268):
        s.line([(x, 446), (x, 484)], 13, "#e9b98f")
        s.box(x - 8, 470, x + 8, 484, PALE)
        s.oval(x, 489, 11, 7, INK)
    s.disc(252, 306, 33, "#5a3322")
    s.box(222, 306, 282, 338, "#5a3322")
    s.blob([(214, 282), (234, 266), (252, 280), (270, 266), (290, 282), (270, 294), (252, 286), (234, 294)], CORAL)
    s.words("STAND BY THE BLUE LAMP.", 256, 584, 420, NAVY, "sign", 46)
    s.words("WE WILL FIND YOUR PARTY.", 256, 630, 420, NAVY, "sign", 46)
    s.line([(110, 664), (402, 664)], 3, CORAL)
    s.words("Lost Children, Level 35. Mrs. Abernathy.", 256, 696, 400, INK, "sign_light", 26)
    return s


ALL = [carousel, wheel, coaster, airships, moon, bumpers, teacups, slide, fun_house, striker, mermaids, babies, last_day, opening, dancing, lost]
