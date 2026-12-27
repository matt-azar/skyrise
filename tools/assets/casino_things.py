#!/usr/bin/env python3
"""Shapes what the casino's guests and staff use: seats, a welder's apron, towels, a robe and what is on a dressing table.

  tools/assets/casino_things.py    Makes art/models/casino_things

It works as tools/assets/jazz_things.py does, and shares its shapes: every thing is one part with one surface.
"""
from jazz_things import *

CORAL, RED, TEAL, TURQUOISE, CREAM, NIGHT, BRASS = "#c8452f", "#8e2630", "#1a6a6b", "#2fa39b", "#ecdcb6", "#1b2547", "#a8823f"


def seat(name, color, radius=0.19):
    """A round stool's cushion with a welt, pleats and a button, 0.095 high."""
    n = 36
    def ring(r_, y, pleat=0.0):
        return [[r_ * math.sin(math.tau * i / n), y - pleat * (i % 3 == 0), r_ * math.cos(math.tau * i / n)] for i in range(n)]
    rings = [ring(radius * 0.93, 0.0), ring(radius * 0.99, 0.012), ring(radius, 0.032), ring(radius * 0.985, 0.05), ring(radius * 1.0, 0.055), ring(radius * 0.985, 0.061), ring(radius * 0.93, 0.077, 0.002), ring(radius * 0.8, 0.089, 0.005), ring(radius * 0.55, 0.095, 0.005), ring(radius * 0.28, 0.092, 0.004), ring(radius * 0.1, 0.083, 0.002)]
    body = loft(rings, smooth=75)
    made = [tint(body, lambda p, m: mix(color, "#ffffff", 0.1) if 0.0515 < p.y < 0.0585 else mix(color, "#000000", 0.22 * (1 - ease(0.0, 0.4, abs(math.sin(math.atan2(p.x, p.z) * 6))) if p.y > 0.07 else 0)), 0.36)]
    made.append(tint(ball([0.032, 0.014, 0.032], [0, 0.084, 0], 12, 6), mix(color, "#ffffff", 0.08), 0.36))
    part(name, *made)


def tub_chair():
    """The lounge's tub chair without its legs, facing +Z: a buttoned barrel round a cushion. It stands at the origin."""
    n = 44
    def wall(t):
        """Where round the chair, from one arm (0) to the other, with how high the back is there."""
        a = math.radians(-118 + 236 * t) + math.pi
        high = 0.255 + 0.21 * ease(0.0, 0.42, 1 - abs(2 * t - 1))
        return a, high
    rows = []
    spots = ((0.29, 0.0), (0.318, 0.02), (0.338, 0.28), (0.352, 0.62), (0.352, 0.9), (0.34, 0.97), (0.315, 1.0), (0.285, 0.98), (0.27, 0.93), (0.262, 0.75), (0.262, 0.45), (0.268, 0.25))
    for k, (r_, up) in enumerate(spots):
        row = []
        for i in range(n + 1):
            a, high = wall(i / n)
            inside = k > 6
            channel = 0.011 * abs(math.sin(math.pi * 11 * i / n)) ** 0.6 if 7 <= k <= 11 else 0
            rr = r_ - channel
            row.append([rr * math.sin(a), 0.14 + (0.14 + high) * up, rr * math.cos(a)])
        rows.append(row)
    points = [p for row in rows for p in row]
    m = n + 1
    faces = [(k * m + i, (k + 1) * m + i, (k + 1) * m + i + 1, k * m + i + 1) for k in range(len(rows) - 1) for i in range(n)]
    faces += [tuple(k * m for k in range(len(rows))), tuple(k * m + n for k in reversed(range(len(rows))))] # The ends of its arms
    shell = mesh(points, faces, "shell", 55)
    kit._outward(shell)
    made = [tint(shell, lambda p, q: mix(CORAL, "#000000", 0.16 * speck(p, 0.09)), 0.4)]
    piping = []
    for i in range(0, n + 1, 2):
        a, high = wall(i / n)
        piping.append([0.35 * math.sin(a), 0.14 + (0.14 + high) * 0.955, 0.35 * math.cos(a)])
    made.append(tint(tube(piping, 0.0055, 6, steps=1), CREAM, 0.4))
    base = lathe([[0, 0], [0.27, 0], [0.298, 0.02], [0.308, 0.08], [0.3, 0.16], [0, 0.17]], [0, 0.14, 0], 36)
    made.append(tint(base, CORAL, 0.4))
    outline = []
    for i in range(40): # The cushion: round behind, straight in front
        a = math.tau * i / 40
        x, z = 0.258 * math.sin(a), 0.262 * math.cos(a)
        outline.append([x, min(z, 0.262) * (1 + 0.1 * max(0, math.cos(a)) * abs(math.sin(a)))])
    rings = [[[x * s_, y, z * s_ + 0.012] for x, z in outline] for s_, y in ((0.93, 0.3), (0.99, 0.315), (1.0, 0.345), (1.005, 0.352), (1.0, 0.359), (0.985, 0.4), (0.93, 0.428), (0.8, 0.443), (0.5, 0.455), (0.15, 0.457))]
    made.append(tint(loft(rings, smooth=70), lambda p, q: mix(NIGHT, "#5a6aa0", 0.75) if 0.3505 < p.y < 0.3535 else mix(NIGHT, "#000000", 0.2 * speck(p, 0.07)), 0.4))
    part("TubChair", *made)


def lounge_chair():
    """A low teal chair without its legs, facing +Z: a cushion and a back that wraps round it. The cushion's top is at 0.44."""
    made = []
    outline = rounded(0.6, 0.57, 0.09, 0, 6)
    outline = [[p[0], p[-1]] for p in outline]
    rings = [[[x * s_, y, z * s_ + 0.01] for x, z in outline] for s_, y in ((0.93, 0.34), (0.99, 0.352), (1.0, 0.375), (1.006, 0.381), (1.0, 0.387), (0.985, 0.415), (0.93, 0.433), (0.75, 0.443), (0.3, 0.448))]
    made.append(tint(loft(rings, smooth=70), lambda p, q: mix(TEAL, "#ffffff", 0.25) if 0.379 < p.y < 0.383 else mix(TEAL, "#000000", 0.15 * speck(p, 0.08)), 0.36))
    def at(u, v, out):
        a = (u - 0.5) * 2
        wide = 0.33 - 0.03 * (1 - v) + 0.012 * math.sin(v * math.pi)
        corner = 1 - (abs(a) ** 5) * 0.12 * (v > 0.5) * (v - 0.5) * 2
        x = a * wide
        z = -0.265 - 0.055 * (1 - abs(a) ** 2.2) - 0.05 * v + out
        return [x, 0.4 + 0.47 * v * corner, z]
    def face(sign):
        def spot(u, v):
            a, c = 2 * u - 1, 2 * v - 1
            puff = (max(0, 1 - a ** 8) * max(0, 1 - c ** 8)) ** 0.5
            channel = 0.55 + 0.45 * abs(math.sin(math.pi * 6 * u)) ** 0.5 if sign > 0 else 1
            return at(u, v, sign * 0.038 * puff * channel)
        return spot
    for sign in (1, -1):
        side = grid(36, 9, face(sign))
        want_z = sign
        if sum(f.normal.z for f in side.data.polygons) * want_z < 0:
            for f in side.data.polygons:
                f.flip()
        made.append(tint(side, lambda p, q: mix(TEAL, "#000000", 0.12 * speck(p, 0.08)), 0.36))
    edge = [at(u, 0, 0) for u in (0.02, 0.25, 0.5, 0.75, 0.98)] + [at(1, v, 0) for v in (0.05, 0.4, 0.75, 0.95)] + [at(u, 1, 0) for u in (0.98, 0.75, 0.5, 0.25, 0.02)] + [at(0, v, 0) for v in (0.95, 0.75, 0.4, 0.05)]
    made.append(tint(tube(edge, 0.006, 6, True, steps=2), mix(TEAL, "#ffffff", 0.22), 0.36))
    part("LoungeChair", *made)


def work_apron():
    """A glass bender's leather apron on a hook at the origin, facing +Z, 1.0 long."""
    LEATHER = "#8a5a34"
    half = lambda down: 0.13 + 0.04 * ease(0.0, 0.26, down) + 0.14 * ease(0.24, 0.4, down) + 0.02 * ease(0.4, 1, down)
    def at(u, v):
        a, down = (u - 0.5) * 2, 1 - v
        w = half(down)
        low = down * (0.985 - 0.03 * a * a)
        z = 0.02 + 0.03 * ease(0.2, 0.9, down) * math.cos(a * 4.2 + 0.7) + 0.016 * down * math.cos(a * 9 + 1) - 0.03 * a * a * ease(0.25, 0.5, down)
        return [a * w * (1 - 0.06 * ease(0.4, 1, down)), -low, z]
    sheet = grid(30, 30, at)
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.006
    apply(sheet)
    burns = ((0.1, -0.42, 0.022), (-0.08, -0.8, 0.028), (0.18, -0.86, 0.02), (-0.16, -0.5, 0.014), (0.04, -0.16, 0.012))
    def skin(p, n):
        tone = mix(mix(LEATHER, "#4a2c17", 0.55), mix(LEATHER, "#c08a58", 0.3), speck(p, 0.07))
        w = half(-p.y)
        tone = mix(tone, "#3c2412", 0.6 * ease(0.9, 1.0, abs(p.x) / w))
        for x, y, r_ in burns:
            tone = mix(tone, "#1c100a", 0.9 * (1 - ease(r_ * 0.5, r_, math.hypot(p.x - x, p.y - y))))
        return tone
    made = [tint(sheet, skin, 0.85)]
    def front(x, y, out):
        a = x / half(-y)
        q = at(a / 2 + 0.5, 1 + y / 0.985)
        return [x, y, q[2] + out]
    pocket = grid(12, 5, lambda u, v: front((u - 0.5) * (0.34 - 0.02 * (1 - v)), -0.72 + 0.22 * v, 0.009 + 0.006 * v * math.sin(math.pi * u)))
    solid = pocket.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.005
    apply(pocket)
    made.append(tint(pocket, lambda p, n: mix("#6d4327", "#9a6a40", 0.7 * speck(p, 0.06)), 0.85))
    for x in (-0.158, 0, 0.158): # Stitching and rivets
        made.append(tint(tube([front(x, -0.71, 0.014), front(x, -0.6, 0.017), front(x, -0.505, 0.02)], 0.0014, 4, steps=1), "#d8b888", 0.85))
    for x, y in ((-0.16, -0.505), (0.16, -0.505), (-0.115, -0.02), (0.115, -0.02), (-0.29, -0.42), (0.29, -0.42)):
        made.append(tint(ball([0.013, 0.013, 0.006], front(x, y, 0.014), 8, 5), "#b08a50", 0.4))
    made.append(tint(tube([front(-0.115, -0.02, 0.008), [-0.075, 0.05, 0.022], [-0.012, 0.092, 0.012], [0.012, 0.092, 0.012], [0.075, 0.05, 0.022], front(0.115, -0.02, 0.008)], 0.008, 6, steps=4), "#5b3820", 0.85))
    for s in (-1, 1): # Ties, hanging from the waist
        made.append(tint(tube([front(s * 0.29, -0.42, 0.012), [s * 0.312, -0.5, 0.03], [s * 0.29, -0.66, 0.036], [s * 0.305, -0.8 - 0.05 * s, 0.03]], 0.0055, 5, steps=3), "#5b3820", 0.85))
    part("WorkApron", *made)


def robe():
    """A silk robe thrown over the top of a screen at the origin, most of it in front (+Z)."""
    SILK = "#c8203a"
    def drape(wide, front, behind, seed, shift=0.0, lift=0.0, gather=0.0):
        def at(u, v):
            along_ = -behind + (front + behind) * v
            a = (u - 0.5) * 2
            thick = 0.024 + lift
            if along_ < -0.03:
                y, z = along_ + 0.03, -thick
            elif along_ > 0.03:
                y, z = -(along_ - 0.03), thick
            else:
                turn = along_ / 0.03 * math.pi / 2
                y, z = 0.012 * math.cos(turn) + lift, thick * math.sin(turn)
            down = abs(y)
            fold = (0.004 + 0.016 * ease(0.02, 0.35, down)) * (1 + math.sin(a * 8.5 + seed + 0.8 * math.sin(down * 5)) + 0.4 * math.sin(a * 17 + seed))
            z += fold if along_ > 0 else -fold
            return [shift + a * wide / 2 * (1 - gather * math.exp(-(along_ * 9) ** 2) + 0.06 * down), y - 0.03 * a * a * ease(0.3, 0.8, down) - 0.02 * math.sin(a * 3 + seed) * ease(0.2, 0.7, down), z]
        sheet = grid(26, 16, at)
        solid = sheet.modifiers.new("t", "SOLIDIFY")
        solid.thickness = 0.004
        apply(sheet)
        return sheet
    body = drape(0.4, 0.78, 0.3, 0.4, gather=0.12)
    made = [tint(body, lambda p, n: "#e9c46a" if p.y < -0.72 + 0.03 * (p.x / 0.2) ** 2 and p.z > 0 else mix(SILK, "#6a0c1c", 0.55 * speck((p.x, p.y * 0.2, p.z), 0.03)), 0.42)]
    sleeve = drape(0.15, 0.5, 0.1, 2.0, shift=0.1, lift=0.02, gather=0.05)
    made.append(tint(sleeve, lambda p, n: "#e9c46a" if p.y < -0.42 and p.z > 0 else mix("#d42a44", "#7a1022", 0.5 * speck((p.x, p.y * 0.2, p.z), 0.03)), 0.42))
    made.append(tint(tube([[-0.1, 0.01, 0.055], [-0.11, -0.2, 0.066], [-0.09, -0.5, 0.075], [-0.1, -0.66, 0.07]], 0.007, 6, steps=3), "#e9c46a", 0.42))
    part("Robe", *made)


def towel(name, color):
    """A folded terry towel, 0.36 by 0.32 and 0.075 high, with its fold in front (+Z)."""
    made = []
    for k in range(3): # Three folds, each bent round at the front
        y0, thick = 0.025 * k, 0.0245
        rows = []
        for i in range(15):
            x = (i / 14 - 0.5) * (0.355 - 0.004 * k)
            row = []
            for z, y in ((-0.152, 0.004), (-0.158, 0.5), (-0.152, 0.996), (-0.05, 1.03), (0.08, 1.02), (0.142, 0.97), (0.156, 0.78), (0.16, 0.5), (0.156, 0.22), (0.142, 0.03), (0.08, 0.0), (-0.05, 0.0)):
                edge = 1 - 0.35 * ease(0.94, 1.0, abs(2 * i / 14 - 1))
                wave = 0.0022 * math.sin(x * 21 + k * 2 + z * 9)
                row.append([x, y0 + thick * (0.5 + (y - 0.5) * edge) + wave, z + 0.0025 * math.sin(x * 15 + k * 3) + 0.004 * (k % 2)])
            rows.append(row)
        fold = loft(rows, smooth=75)
        made.append(tint(fold, lambda p, n: mix(color, "#000000", 0.24 * speck(p, 0.0045, k)), 0.95))
    part(name, *made)


def head_block():
    """A hat maker's block: a linen-covered head on a brass foot, its crown at 0.42. It faces +Z."""
    rings = []
    for y, w, d, z in ((0.185, 0.03, 0.032, 0.0), (0.2, 0.05, 0.052, -0.002), (0.212, 0.052, 0.056, -0.002), (0.232, 0.05, 0.062, 0.004), (0.262, 0.061, 0.078, 0.008), (0.3, 0.073, 0.089, 0.003), (0.34, 0.081, 0.095, -0.004), (0.375, 0.078, 0.09, -0.007), (0.4, 0.062, 0.072, -0.008), (0.415, 0.038, 0.044, -0.008), (0.42, 0.01, 0.012, -0.008)):
        rings.append([[w * math.sin(a), y, d * math.cos(a) * (1.0 if math.cos(a) < 0 else 0.98) + z] for a in (math.tau * i / 26 for i in range(26))])
    head = loft(rings, smooth=80)
    LINEN = "#d9b98a"
    made = [tint(head, lambda p, n: mix(LINEN, "#8f6d42", 0.35 * speck(p, 0.004) + 0.5 * (abs(p.x) < 0.0018)), 0.75)]
    part("HeadFoot", tint(lathe([[0.001, 0], [0.08, 0], [0.081, 0.006], [0.074, 0.014], [0.04, 0.022], [0.016, 0.034], [0.012, 0.05], [0.012, 0.13], [0.018, 0.142], [0.013, 0.154], [0.012, 0.19], [0.001, 0.19]], [0, 0, 0], 24), BRASS, 0.35, 0.8))
    made.append(tint(ball([0.012, 0.012, 0.012], [0, 0.42, -0.008], 8, 5), "#b08a50", 0.75))
    part("HeadBlock", *made)


def dressing_table():
    """A powder box, its puff, an atomizer's bottle and bulb, and a lipstick. Each stands at its own origin but the bulb,
    whose neck is at it."""
    box_ = lathe([[0, 0.004], [0.046, 0.0], [0.053, 0.004], [0.055, 0.012], [0.053, 0.026], [0.055, 0.03], [0.055, 0.034], [0.05, 0.036], [0.049, 0.026], [0, 0.026]], [0, 0, 0], 32)
    bend(box_, lambda x, y, z: [x * (1 + 0.02 * math.cos(math.atan2(z, x) * 16) * (0.004 < y < 0.027)), y, z * (1 + 0.02 * math.cos(math.atan2(z, x) * 16) * (0.004 < y < 0.027))])
    part("PowderBox", tint(box_, lambda p, n: "#c99a4a" if p.y > 0.0285 and math.hypot(p.x, p.z) > 0.049 else "#f4e3d6" if math.hypot(p.x, p.z) < 0.047 else mix("#f3b7b0", "#d98c88", 0.5 + 0.5 * math.cos(math.atan2(p.z, p.x) * 16 + math.pi)), 0.4))
    puff = ball([0.09, 0.036, 0.09], sides=32, rings=14)
    rough_up(puff, 0.004, 0.005, 3)
    ribbon = [tint(ball([0.03, 0.007, 0.02], [s * 0.017, 0.022, 0.002], 10, 6, [0, s * 18, s * 16]), "#e08a94", 0.5) for s in (-1, 1)] + [tint(ball([0.012, 0.009, 0.012], [0, 0.021, 0], 8, 5), "#c96a78", 0.5)]
    part("Puff", tint(puff, lambda p, n: mix("#fff6ee", "#eacfc2", 0.7 * speck(p, 0.006)), 0.95), *ribbon)
    bottle = []
    for y, r_ in ((0.0, 0.026), (0.004, 0.03), (0.018, 0.037), (0.034, 0.035), (0.052, 0.022), (0.064, 0.013), (0.074, 0.011)):
        bottle.append([[r_ * (1 + 0.05 * math.cos(9 * a) * (0.002 < y < 0.06)) * math.cos(a), y, r_ * (1 + 0.05 * math.cos(9 * a) * (0.002 < y < 0.06)) * math.sin(a)] for a in (math.tau * i / 36 for i in range(36))])
    glass = loft(bottle, smooth=60)
    kit._outward(glass)
    metal = [lathe([[0, 0.072], [0.0125, 0.072], [0.0135, 0.076], [0.0125, 0.086], [0.008, 0.09], [0.007, 0.098], [0.004, 0.103], [0, 0.103]], [0, 0, 0], 16), tube([[0.004, 0.094, 0], [-0.017, 0.095, 0]], 0.0035, 8, steps=1), tube([[0.004, 0.094, 0.0], [0.022, 0.096, 0.003], [0.04, 0.089, 0.008]], 0.0028, 7, steps=3)]
    part("ScentBottle", tint(glass, lambda p, n: mix("#4fa9a8", "#a9e4de", 0.5 + 0.5 * math.cos(9 * math.atan2(p.z, p.x))) if p.y > 0.03 else mix("#d8a24c", "#f0c878", 0.5 + 0.5 * math.cos(9 * math.atan2(p.z, p.x))), 0.12), *[tint(m, "#c99a4a", 0.35) for m in metal])
    bulb = ball([0.044, 0.041, 0.041], sides=28, rings=16)
    net = lambda p, n: mix("#c8452f", "#e9b06a", 0.8 * (max(math.sin(math.atan2(p.z, p.y) * 7 + p.x * 260), math.sin(math.atan2(p.z, p.y) * 7 - p.x * 260)) > 0.86))
    tassel = [tint(ball([0.009, 0.009, 0.009], [0.022, -0.004, 0], 8, 5), "#e9b06a", 0.7)] + [tint(tube([[0.023, -0.006, 0], [0.026 + 0.003 * math.cos(k), -0.024, 0.003 * math.sin(k)], [0.027 + 0.005 * math.cos(k), -0.046, 0.005 * math.sin(k)]], 0.0012, 4, steps=2), "#e9b06a", 0.7) for k in range(6)]
    part("ScentBulb", tint(bulb, net, 0.7), *tassel)
    stick = [lathe([[0, 0], [0.0095, 0], [0.01, 0.001], [0.01, 0.026], [0.0085, 0.028], [0.0085, 0.044], [0, 0.044]], [0, 0, 0], 20), lathe([[0, 0.043], [0.0068, 0.043], [0.0068, 0.054], [0.006, 0.062], [0.0035, 0.067], [0, 0.068]], [0, 0, 0], 16)]
    bend(stick[1], lambda x, y, z: [x, y + (0.5 * x if y > 0.05 else 0), z])
    part("Lipstick", tint(stick[0], lambda p, n: "#8a6428" if 0.0255 < p.y < 0.0285 else "#d9a441", 0.35), tint(stick[1], "#c8203a", 0.35))


def mug(name, color):
    """A diner mug, 0.095 high, its handle to +X."""
    cup = lathe([[0, 0], [0.03, 0], [0.036, 0.004], [0.039, 0.02], [0.039, 0.078], [0.0405, 0.088], [0.0395, 0.0915], [0.037, 0.089], [0.0355, 0.075], [0.0355, 0.066], [0, 0.066]], [0, 0, 0], 28)
    handle = tube([[0.036, 0.075, 0], [0.058, 0.077, 0], [0.067, 0.058, 0], [0.06, 0.035, 0], [0.037, 0.026, 0]], [0.007, 0.0065, 0.006, 0.0065, 0.007], 8, steps=4)
    bend(handle, lambda x, y, z: [x, y, z * 1.35])
    part(name, tint(cup, lambda p, n: "#2a150b" if p.y < 0.068 and p.y > 0.03 and math.hypot(p.x, p.z) < 0.036 else mix(color, "#ffffff", 0.35 * (p.y > 0.086)), 0.3), tint(handle, color, 0.3))


def swirl():
    """The soft-serve machine's big cone, 0.53 high, standing on its tip."""
    n = 32
    def wafer(a, y):
        return 0.03 + 0.075 * y / 0.22 + 0.0022 * (max(math.sin(a * 8 + y * 75), math.sin(a * 8 - y * 75)) > 0.72)
    rings = [[[wafer(math.tau * i / n, y) * math.cos(math.tau * i / n), y, wafer(math.tau * i / n, y) * math.sin(math.tau * i / n)] for i in range(n)] for y in [0.22 * k / 16 for k in range(17)]]
    lip = [[[r_ * math.cos(math.tau * i / n), y, r_ * math.sin(math.tau * i / n)] for i in range(n)] for r_, y in ((0.106, 0.205), (0.114, 0.209), (0.115, 0.232), (0.108, 0.238), (0.09, 0.236))]
    cone = lambda p, m: mix("#d9a258", "#a86c30", 0.75 * (max(math.sin(math.atan2(p.z, p.x) * 8 + p.y * 75), math.sin(math.atan2(p.z, p.x) * 8 - p.y * 75)) < 0.55)) if p.y < 0.204 else "#d9a258"
    made = [tint(loft(rings, smooth=50), cone, 0.6), tint(loft(lip, smooth=50), "#d9a258", 0.6)]
    path, thick = [], []
    turns, steps = 4.6, 78
    for i in range(steps):
        t = i / (steps - 1)
        a, r_ = t * turns * math.tau, 0.078 * (1 - t) ** 0.85
        path.append([r_ * math.cos(a), 0.252 + 0.235 * t ** 0.92, r_ * math.sin(a)])
        thick.append(0.042 * (1 - t) ** 0.7 + 0.005)
    path.append([0.006, 0.525, 0.002])
    thick.append(0.0015)
    made.append(tint(tube(path, thick, 12, steps=1), lambda p, m: mix("#fff6e4", "#e8d4b0", 0.4 * speck((p.x, p.y * 0.3, p.z), 0.03)), 0.6))
    made.append(tint(lathe([[0, 0.23], [0.08, 0.235], [0.05, 0.36], [0, 0.44]], [0, 0, 0], 16), "#fff6e4", 0.6))
    part("SoftServe", *made)


if __name__ == "__main__":
    start(6)
    seat("SeatCoral", CORAL)
    seat("SeatRed", RED)
    seat("SeatTeal", TEAL)
    tub_chair()
    lounge_chair()
    work_apron()
    robe()
    towel("TowelCream", CREAM)
    towel("TowelCoral", "#c8452f")
    towel("TowelTurquoise", TURQUOISE)
    head_block()
    dressing_table()
    mug("MugTurquoise", TURQUOISE)
    mug("MugCream", CREAM)
    swirl()
    finish("casino_things", "Seats, a leather apron, a silk robe, towels, mugs, a hat block and what is on a dressing table, for the casino")
