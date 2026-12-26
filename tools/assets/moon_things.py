#!/usr/bin/env python3
"""Makes the small things of the moon base: supper, stores, lettuce, socks, bedding, clothes and tools.

  tools/assets/moon_things.py [NAME...]    All of them, or some, as art/models/NAME/

White parts of roughness 0.31 are dyed by the game. See game/props/tinted_model.gd.
"""
import random

from stock_kit import *

MADE = {}
DYE = 0.31
CREAM, WALNUT, ORANGE, MUSTARD, RUST, AVOCADO, SAGE, DARK = "#e9ebe5", "#5c3d28", "#d2571e", "#c89a34", "#a84e2a", "#6f7a3a", "#8fa392", "#4f6256"


def model(description: str, **more):
    def keep(make):
        MADE[make.__name__] = (make, description, more)
        return make
    return keep


def moved(things, at, turn=(0, 0, 0)):
    for thing in things:
        place(thing, at, turn)
    return things


# --- The galley's stores

def canister(radius, tall, color):
    """An enameled canister with a walnut lid."""
    r, h = radius, tall
    body = lathe([[0, 0], [r * 0.9, 0], [r, 0.006], [r, h * 0.32], [r * 1.004, h * 0.322], [r * 1.004, h * 0.36], [r, h * 0.362], [r, h - 0.012], [r * 0.94, h - 0.002], [r * 0.9, h - 0.002]], sides=14)
    tint(body, lambda p, n: CREAM if h * 0.321 < p.y < h * 0.361 else color, 0.45)
    lid = tint(lathe([[r * 0.92, h - 0.004], [r * 1.03, h], [r * 1.03, h + 0.014], [r * 0.95, h + 0.019], [0.011, h + 0.021], [0.015, h + 0.034], [0, h + 0.042]], sides=12), lambda p, n: mix(WALNUT, "#3f2817", speck(p, 0.02)), 0.45)
    label = [[r * 1.04 * math.sin(a), y, r * 1.04 * math.cos(a)] for y in (h * 0.44, h * 0.72) for a in (-0.62, 0, 0.62)]
    paper = tint(mesh(label, [(i, i + 1, i + 4, i + 3) for i in range(2)], "label"), "#f2ead2", 0.45)
    lines = [tint(mesh([[r * 1.05 * math.sin(a), y, r * 1.05 * math.cos(a)] for y in (h * (0.52 + 0.09 * k), h * (0.52 + 0.09 * k) + 0.006) for a in (-0.36 + 0.1 * k, 0, 0.36 - 0.1 * k)], [(i, i + 1, i + 4, i + 3) for i in range(2)], "line"), "#3a3630", 0.45) for k in range(2)]
    return [body, lid, paper, *lines]


def packet(size, color, band):
    """A dry packet from a storeroom: a carton with a folded top and a printed front."""
    w, h, d = size
    body = tint(box([w, h, d], [0, 0, 0], 0.004), lambda p, n: band if h * 0.18 < p.y < h * 0.3 else color, 0.45)
    front = [tint(box([w * 0.62, h * 0.34, 0.001], [0, h * 0.46, d / 2 + 0.0003], 0), "#f2ead2", 0.45)]
    front += [tint(box([w * (0.5 - 0.12 * k), h * 0.05, 0.001], [0, h * (0.66 - 0.1 * k), d / 2 + 0.001], 0), "#3a3630", 0.45) for k in range(2)]
    fold = [tint(box([w * 0.98, 0.0015, d * 0.46], [0, h - 0.0004, z], 0), mix(color, "#fff8e8", 0.25), 0.45) for z in (-d * 0.24, d * 0.24)]
    return [body, *front, *fold]


def tin(radius, tall, label, band):
    r, h = radius, tall
    body = lathe([[r, 0], [r * 0.975, 0.008], [r * 0.975, h * 0.36], [r * 0.977, h * 0.362], [r * 0.977, h * 0.7], [r * 0.975, h * 0.702], [r * 0.975, h - 0.008], [r, h], [r * 0.93, h - 0.004], [0, h - 0.004]], sides=11, sharp=40)
    def color(p, n):
        if p.y < 0.004 or p.y > h - 0.0075 or math.hypot(p.x, p.z) < r * 0.95:
            return "#b9bcc0"
        return band if h * 0.361 < p.y < h * 0.701 else label
    return [tint(body, color, 0.45)]


@model("What stands on the moon base galley's two shelves and in the cupboards below, at its place in the prop")
def moon_galley_goods():
    dice = random.Random(3)
    paints = [CREAM, MUSTARD, RUST, AVOCADO]
    parts = {}
    for name, x, w in (("Right", 1.42, 1.28), ("Left", -1.67, 2.24)):
        out, n = [], int(w / 0.16)
        for j in range(n):
            px = x - w / 2 + 0.1 + j * (w - 0.2) / (n - 1)
            out += moved(canister(0.056, 0.14 + 0.045 * ((j * 5) % 4), paints[(j * 3) % 4]), [px, 1.65, -0.2], [0, dice.uniform(-14, 14), 0])
            if j % 3 != 1:
                color = [SAGE, "#d8c8a0", CREAM][j % 3]
                out += moved(packet([0.13, 0.12 + 0.04 * (j % 2), 0.19], color, [ORANGE, AVOCADO, MUSTARD][(j * 2) % 3]), [px, 2.01, -0.2], [0, dice.uniform(-9, 9), 0])
            else:
                out += moved(tin(0.052, 0.12, [RUST, AVOCADO][j % 2], "#f2ead2"), [px, 2.01, -0.17])
        parts[name] = out
    under, w = [], 0.62
    for i in range(7):
        x = -2.433 + i * 0.694
        for j in range(4):
            px, tall = x - w / 2 + 0.1 + j * 0.14, 0.14 + 0.05 * ((i + j * 2) % 3)
            color = [MUSTARD, CREAM, RUST, SAGE, "#c9cdd0"][(i * 2 + j) % 5]
            under += moved(tin(0.052, tall, color, "#f2ead2"), [px, 0.115, 0.1])
            if (i + j) % 2 == 0:
                under += moved(packet([0.12, 0.13, 0.12], [MUSTARD, CREAM, AVOCADO][(i + j) % 3], RUST), [px, 0.115 + tall, 0.09], [0, dice.uniform(-10, 10), 0])
    parts["Under"] = under
    return parts


# --- Supper

@model("Supper on the moon: Tray (with its plate, knife, fork and spoon), Meal, Lid and Mug, each about its own place, a frozen Dinner in foil and a Tube of applesauce")
def moon_supper():
    parts = {}
    # The tray is dyed: its rim is raised and its corners are round.
    rings = [rounded(0.36, 0.25, 0.04, 0.0, 4), rounded(0.372, 0.262, 0.046, 0.003, 4), rounded(0.38, 0.27, 0.05, 0.014, 4), rounded(0.374, 0.264, 0.047, 0.0145, 4), rounded(0.362, 0.252, 0.041, 0.006, 4), rounded(0.355, 0.245, 0.04, 0.005, 4)]
    tray = [paint(loft(rings), "#ffffff", DYE)]
    tray = [t for t in tray if t] or [bpy.context.scene.objects[-1]]
    metal = lambda thing: steel(thing, "#c4c8ca", 0.3)
    fork = [metal(slab([[-0.003, -0.075], [0.003, -0.075], [0.0025, 0.02], [0.009, 0.035], [0.0095, 0.045], [-0.0095, 0.045], [-0.009, 0.035], [-0.0025, 0.02]], 0.002, [0, 0, 0], 0.0005, steps=1))]
    fork += [metal(box([0.0026, 0.032, 0.0016], [x, 0.044, 0], 0)) for x in (-0.008, -0.0027, 0.0027, 0.008)]
    knife = [metal(slab([[-0.005, -0.08], [0.005, -0.08], [0.0045, 0.005], [0.0085, 0.02], [0.008, 0.07], [0.0, 0.085], [-0.0045, 0.075], [-0.0045, 0.005]], 0.002, [0, 0, 0], 0.0005, steps=1))]
    spoon = [metal(slab([[-0.0035, -0.075], [0.0035, -0.075], [0.0022, 0.03], [-0.0022, 0.03]], 0.002, [0, 0, 0], 0.0005, steps=1)), metal(ball([0.026, 0.04, 0.006], [0, 0.045, 0], 10, 5))]
    for things, x in ((fork, -0.158), (knife, 0.128), (spoon, 0.152)):
        for thing in things: # Lying with their handles toward the sitter, at +Z.
            place(thing, [x, 0.0085, 0.005], [-90, 0, 0])
        tray += things
    tray.append(tint(lathe([[0, 0], [0.07, 0], [0.074, 0.003], [0.102, 0.011], [0.105, 0.0135], [0.102, 0.015], [0.074, 0.007], [0.066, 0.0045], [0, 0.004]], [-0.01, 0.0055, 0.01], 28), lambda p, n: ORANGE if 0.0945 < math.hypot(p.x + 0.01, p.z - 0.01) < 0.0995 else CREAM, 0.45))
    parts["Tray"] = tray
    # Meat loaf with sauce, peas, mashed potatoes with gravy.
    meal = []
    for k in range(2):
        loaf = finer(box([0.072, 0.026, 0.022], [0, 0, 0], 0.008, 1), 1)
        rough_up(loaf, 0.003, 0.012, k)
        meal.append(place(tint(loaf, lambda p, n: mix("#7a4a30", "#4c2a18", speck(p, 0.007)), 0.6), [-0.022, 0.001, 0.036 - 0.026 * k], [-24, 6 * k, 0]))
    sauce = ball([0.066, 0.008, 0.042], [-0.022, 0.0275, 0.021], 14, 6, change=lambda w: 1 + 0.14 * math.sin(5 * math.atan2(w.z, w.x)))
    meal.append(tint(sauce, "#a5371f", 0.25))
    dice = random.Random(5)
    for k in range(26):
        a, r = dice.uniform(0, math.tau), 0.024 * math.sqrt(dice.random())
        meal.append(tint(ball(0.0098, [0.044 + r * math.cos(a), 0.0045 + (0.006 if r < 0.012 else 0), 0.024 + r * 1.15 * math.sin(a)], 6, 4), mix("#6f9a34", "#8db04a", dice.random()), 0.45))
    mash = ball([0.07, 0.036, 0.056], [0.012, 0.006, -0.042], 16, 9, change=lambda w: 1 + 0.07 * math.sin(9 * w.x + 4) * math.cos(8 * w.z) - (0.42 * max(0, w.y - 0.8) / 0.2 if w.y > 0.8 else 0))
    meal.append(tint(mash, lambda p, n: mix("#ece2c4", "#d8c894", speck(p, 0.01)), 0.7))
    meal.append(tint(ball([0.03, 0.006, 0.024], [0.012, 0.0185, -0.042], 12, 5), "#7a4a22", 0.2))
    parts["Meal"] = moved(meal, [0, 0, 0])
    lid = [steel(lathe([[0.097, 0.001], [0.101, 0], [0.103, 0.002], [0.102, 0.004], [0.098, 0.006], [0.094, 0.026], [0.082, 0.044], [0.06, 0.057], [0.03, 0.064], [0, 0.0655]], sides=30), "#c9cdd0", 0.22)]
    lid.append(steel(lathe([[0.012, 0.0645], [0.012, 0.067], [0.005, 0.069], [0.005, 0.072]], sides=12), "#c9cdd0", 0.22))
    lid.append(tint(lathe([[0.005, 0.0705], [0.013, 0.073], [0.0145, 0.078], [0.012, 0.083], [0, 0.085]], sides=14), ORANGE, 0.45))
    parts["Lid"] = lid
    mug = lathe([[0, 0.002], [0.031, 0], [0.036, 0.004], [0.0385, 0.012], [0.039, 0.024], [0.0393, 0.0241], [0.0393, 0.036], [0.039, 0.0361], [0.039, 0.083], [0.0375, 0.086], [0.0355, 0.083], [0.0345, 0.07], [0.0345, 0.066], [0, 0.066]], sides=24)
    mug = [tint(mug, lambda p, n: "#3a2416" if p.y < 0.0665 and math.hypot(p.x, p.z) < 0.0344 and p.y > 0.06 else ORANGE if 0.02405 < p.y < 0.03605 else CREAM, 0.33)]
    mug.append(tint(tube([(0.0365, 0.069, 0), (0.054, 0.071, 0), (0.065, 0.06, 0), (0.064, 0.041, 0), (0.053, 0.026, 0), (0.0365, 0.022, 0)], 0.0048, 8, steps=3), CREAM, 0.33))
    parts["Mug"] = mug
    # A foil tray with three wells.
    outer = [rounded(0.205, 0.145, 0.02, 0.0), rounded(0.222, 0.162, 0.026, 0.02), rounded(0.236, 0.176, 0.03, 0.021), rounded(0.236, 0.176, 0.03, 0.023), rounded(0.22, 0.16, 0.026, 0.0225), rounded(0.21, 0.15, 0.022, 0.0215)]
    foil = [steel(loft(outer), "#c9cdd0", 0.3)]
    for x, z, w, d in ((-0.047, 0.032, 0.108, 0.08), (0.06, 0.032, 0.086, 0.08), (0, -0.045, 0.2, 0.05)):
        foil.append(steel(loft([rounded(w, d, 0.014, 0.0216), rounded(w - 0.002, d - 0.002, 0.013, 0.0235), rounded(w - 0.008, d - 0.008, 0.012, 0.0225)]), "#b4b9bb", 0.3))
        moved([foil[-1]], [x, 0, z])
    steak = finer(ball([0.092, 0.018, 0.062], [-0.047, 0.026, 0.032], 14, 6, change=lambda w: 1 + 0.08 * math.sin(3 * math.atan2(w.z, w.x) + 1)), 0)
    foil.append(tint(steak, lambda p, n: mix("#7a4a30", "#3f2113", 0.5 + 0.5 * math.sin(p.x * 420)) if n.y > 0.4 else "#6b3f28", 0.45))
    for k in range(30):
        a, r = dice.uniform(-0.034, 0.034), dice.uniform(-0.03, 0.03)
        foil.append(tint(ball(0.011, [0.06 + a, 0.0245 + dice.uniform(0, 0.004), 0.032 + r], 6, 4), mix("#6f9a34", "#8db04a", dice.random()), 0.45))
    potato = ball([0.186, 0.024, 0.044], [0, 0.024, -0.045], 20, 7, change=lambda w: 1 + 0.06 * math.sin(14 * w.x) * math.cos(6 * w.z))
    foil.append(tint(potato, lambda p, n: mix("#ece2c4", "#d8c080", speck(p, 0.012)), 0.7))
    parts["Dinner"] = foil
    # A tube like toothpaste's: round at the neck and flat where it is folded.
    rings = []
    for z, wide, tall in ((0.066, 0.05, 0.002), (0.05, 0.049, 0.008), (0.02, 0.045, 0.02), (-0.03, 0.04, 0.031), (-0.058, 0.038, 0.034), (-0.066, 0.02, 0.02)):
        rings.append([[wide / 2 * math.cos(a), 0.017 + tall / 2 * math.sin(a), z] for a in [math.tau * i / 16 for i in range(16)]])
    squeeze = [steel(loft(rings), "#c0c5c8", 0.32), steel(box([0.052, 0.006, 0.008], [0, 0.014, 0.066], 0.001), "#aeb3b6", 0.32)]
    cap = tint(lathe([[0.011, 0], [0.0115, 0.002], [0.01, 0.022], [0.008, 0.024], [0, 0.024]], [0, 0.017, -0.066], 12, [-90, 0, 0]), ORANGE, 0.45)
    squeeze += [cap]
    parts["Tube"] = squeeze
    return parts


@model("A chocolate cake 0.28 across on its stand: Stand, and a Slice of an eighth whose point is the origin")
def moon_cake():
    stand_ = tint(lathe([[0, 0.002], [0.066, 0], [0.071, 0.003], [0.068, 0.008], [0.04, 0.016], [0.026, 0.028], [0.024, 0.044], [0.035, 0.053], [0.15, 0.058], [0.168, 0.062], [0.174, 0.068], [0.17, 0.0715], [0.16, 0.068], [0, 0.0675]], sides=36), CREAM, 0.33)
    half, r, h = math.pi / 8, 0.14, 0.085
    out = []
    def arc(radius, y, n=8): return [[radius * math.sin(-half + 2 * half * i / n), y, radius * math.cos(-half + 2 * half * i / n)] for i in range(n + 1)]
    # The icing's outside and top, then the two cut sides with their layers.
    rings = [arc(r, 0), arc(r, h * 0.4), arc(r - 0.001, h * 0.7), arc(r - 0.001, h - 0.008), arc(r - 0.008, h), arc(r * 0.72, h), arc(r * 0.4, h), arc(0.0005, h)]
    points = [p for ring_ in rings for p in ring_]
    faces = [(j * 9 + i, j * 9 + i + 1, j * 9 + i + 10, j * 9 + i + 9) for j in range(7) for i in range(8)]
    ice = mesh(points, faces, "ice", 50)
    for v in ice.data.vertices: # As a knife leaves it.
        if 0.001 < v.co.y < h - 0.001:
            a = math.atan2(v.co.x, v.co.z)
            v.co *= 1 + 0.006 * math.sin(a * 16) * (1 if abs(a) < half - 0.02 else 0)
        elif v.co.y >= h - 0.001 and 0.03 < math.hypot(v.co.x, v.co.z) < r - 0.01:
            v.co.y += 0.0016 * math.sin(math.hypot(v.co.x, v.co.z) * 260)
    out.append(tint(ice, lambda p, n: mix("#5a3420", "#45240f", speck(p, 0.03)), 0.42))
    layers = [(0, 0.032, "#6b4326"), (0.032, 0.038, "#ead9b0"), (0.038, 0.074, "#6b4326"), (0.074, h, "#4c2a14")]
    for side in (-1, 1):
        s, c = math.sin(side * half), math.cos(side * half)
        for low, high, color in layers:
            n = 7
            pts = [[s * r * t / n, y, c * r * t / n] for y in (low, high) for t in range(n + 1)]
            fs = [(t, t + 1, t + n + 2, t + n + 1) if side > 0 else (t + 1, t, t + n + 1, t + n + 2) for t in range(n)]
            wall = mesh(pts, fs, "cut", 80)
            crumb = color.startswith("#6b")
            for v in wall.data.vertices:
                if crumb and speck(v.co, 0.012, side) > 0.6:
                    v.co.x -= side * 0.0012
            out.append(tint(wall, (lambda p, n: mix("#7a4e2e", "#4e2c17", speck(p, 0.006))) if crumb else color, 0.6 if crumb else 0.42))
    for ring_r, count, size, y in ((r - 0.013, 4, 0.021, h), (r - 0.001, 5, 0.017, 0.004)): # Piped round the top and the foot.
        for i in range(count):
            a = -half + 2 * half * (i + 0.5) / count
            shell = lathe([[size / 2 * 1.02, 0], [size / 2 * 1.05, size * 0.2], [size * 0.36, size * 0.5], [size * 0.16, size * 0.78], [0, size * 0.95]], [ring_r * math.sin(a), y, ring_r * math.cos(a)], 10)
            out.append(tint(shell, "#7a4a2c", 0.42))
    return {"Slice": out, "Stand": [stand_]}


# --- The lettuce

@model("A head of lettuce 0.2 across. Its points go from pale ribs to full color, for a tint", shade=0.75)
def moon_lettuce():
    dice = random.Random(8)
    out = []
    for i in range(15):
        inner = i / 14
        turn, long = i * 137.5, (0.112 - 0.055 * inner) * dice.uniform(0.92, 1.08)
        lean, phase = 1.12 - 0.98 * inner, dice.uniform(0, math.tau)
        def leaf(u, v):
            s = u * 2 - 1
            wide = long * 0.68 * math.sin(math.pi * (0.1 + 0.68 * v))
            v *= 1 - 0.24 * abs(s) ** 2.5
            bend_ = lean * (0.25 + 0.85 * v)
            frill = (math.sin(s * 8 + phase) * 0.007 + math.sin(s * 5 + phase * 2) * 0.003) * v
            cup = s * s * (0.026 - 0.008 * inner) * (0.4 + 0.6 * v)
            up, away = math.cos(bend_) * long * v + math.sin(bend_) * (cup + frill), math.sin(bend_) * long * v - math.cos(bend_) * (cup + frill) + 0.005
            return [s * wide, max(up, 0.001), away]
        sheet = grid(9, 5, leaf)
        home = [(k % 10) / 4.5 - 1 for k in range(60)], [(k // 10) / 5 for k in range(60)]
        colors = {}
        for v in sheet.data.vertices:
            s, t = home[0][v.index], home[1][v.index]
            rib = max(0, 1 - abs(s) * (3 + 4 * t)) * (1 - 0.65 * t)
            colors[tuple(round(c, 5) for c in v.co)] = mix(mix("#c8d49a", "#a7bf74", t), "#f6f8dc", max(rib, 0.75 * (1 - t) ** 2, 0.45 * inner))
        tint(sheet, lambda p, n, colors=colors: colors[tuple(round(c, 5) for c in p)], 0.55)
        sheet["smooth"] = 180
        out.append(place(sheet, [0, 0, 0], [0, turn, 0]))
    out.append(tint(lathe([[0, 0], [0.012, 0], [0.014, 0.01], [0, 0.03]], sides=8), "#e6ecc4", 0.55))


# --- The bunks

@model("A sock and its clothespin, hung from the line at the origin with the toe at +X. The sock is dyed, with its heel, toe and cuff pale")
def moon_sock():
    sock, pale = [], []
    path = [((0.0, 0.004), 0.082, 0.014), ((0.0, -0.03), 0.082, 0.017), ((0.0, -0.05), 0.076, 0.017), ((0.0, -0.13), 0.074, 0.019), ((0.002, -0.2), 0.075, 0.02), ((0.006, -0.235), 0.082, 0.022), ((0.016, -0.268), 0.092, 0.025),
            ((0.04, -0.288), 0.076, 0.026), ((0.068, -0.294), 0.062, 0.025), ((0.095, -0.297), 0.055, 0.022), ((0.115, -0.299), 0.042, 0.018), ((0.126, -0.3), 0.02, 0.01)]
    ways = [(0, 1)] * 5 + [(0.25, 0.97), (0.62, 0.78), (0.93, 0.37), (0.99, 0.1), (1, 0), (1, 0), (1, 0)]
    rings = []
    for ((x, y), wide, thick), (dx, dy) in zip(path, ways): # `wide` runs across the way the sock goes.
        ax, ay = dy, dx if dx else 0
        rings.append([[x + math.cos(a) * wide / 2 * ax, y + math.cos(a) * wide / 2 * (ay if dx else 0) * 1.0, math.sin(a) * thick / 2] for a in [math.tau * i / 14 for i in range(14)]])
    whole = loft(rings[::-1])
    def color(p, n):
        heel = math.hypot(p.x + 0.028, p.y + 0.292) < 0.036
        return CREAM if p.y > -0.045 or p.x > 0.098 or heel else "#ffffff"
    # Two surfaces: what is dyed and what isn't.
    dyed = whole
    faces_pale = [f.index for f in whole.data.polygons if color(f.center, f.normal) == CREAM]
    pts = [list(v.co) for v in whole.data.vertices]
    fs = [tuple(f.vertices) for f in whole.data.polygons]
    bpy.data.objects.remove(whole)
    dyed = mesh(pts, [f for k, f in enumerate(fs) if k not in faces_pale], "dyed", 60)
    pale_ = mesh(pts, [f for k, f in enumerate(fs) if k in faces_pale], "pale", 60)
    paint(dyed, "#ffffff", DYE)
    tint(pale_, lambda p, n: mix(CREAM, "#c9c8bc", 0.5 + 0.5 * math.sin(p.x * 900)) if p.y > -0.047 else CREAM, 0.95)
    peg = [tint(box([0.011, 0.062, 0.008], [0, -0.024, side * 0.0085], 0.002, turn=[side * -5, 0, 0]), lambda p, n: mix("#b08a5c", "#94703f", speck(p, 0.01)), 0.7) for side in (-1, 1)]
    peg.append(steel(ring(0.005, 0.0012, [0, 0.008, 0], [0, 90, 0], 10, 5)))


@model("A bunk's bed, 1.86 long with its head at -X, its top at the origin: Bed (mattress, sheet and pillow) and two blankets to dye with their straps, Neat and Slept")
def moon_bedding():
    parts = {}
    bed = [cushion([1.86, 0.1, 0.82], [0, -0.1, -0.46], 0.12, cuts=3)]
    tint(bed[0], "#e9ebe5", 0.9)
    pillow = cushion([0.36, 0.12, 0.56], [0, 0, 0], 0.62, cuts=4)
    bend(pillow, lambda x, y, z: [x, y - 0.03 * math.exp(-(x * x + z * z) / 0.012) * (y > 0.05), z])
    rough_up(pillow, 0.006, 0.09, 4)
    bed.append(place(tint(pillow, "#f0efe8", 0.9), [-0.72, -0.004, -0.46], [0, 5, 0]))
    fold = grid(8, 14, lambda u, v: [-0.48 + 0.2 * u, 0.03 + 0.004 * math.sin(v * 21 + u * 5) - 0.024 * (abs(u * 2 - 1) ** 6), -0.035 - 0.85 * v + 0.0])
    bed.append(tint(fold, "#f4f3ec", 0.9))
    bed.append(tint(grid(8, 3, lambda u, v: [-0.48 + 0.2 * u, -0.05 + 0.077 * v, -0.035 + 0.01 * math.sin(v * 2.6)]), "#f4f3ec", 0.9))
    parts["Bed"] = bed
    def top(x, z, slept):
        y = 0.026 + 0.0025 * math.sin(x * 17 + z * 9) + 0.002 * math.sin(z * 23 - x * 6)
        if slept: # Lain under and left: long folds from where the feet were, and a heap at the waist.
            along = x * 0.86 + z * 0.5
            y += 0.024 * max(0, math.sin(along * 15 + 2.2 * math.sin(z * 6))) * math.exp(-((x - 0.25) / 0.42) ** 2)
            y += 0.045 * math.exp(-((x + 0.12 - 0.3 * (z + 0.46)) / 0.07) ** 2) + 0.018 * math.exp(-((x - 0.02 + 0.25 * (z + 0.46)) / 0.05) ** 2)
            y += 0.02 * math.exp(-((x - 0.45) / 0.3) ** 2 - ((z + 0.5) / 0.16) ** 2)
        return y
    for name, slept in (("Neat", False), ("Slept", True)):
        n, m = (30, 14) if slept else (14, 8)
        def lay(u, v): # From the mattress's front edge, up over it and to the wall.
            x = -0.36 + 1.29 * u
            if slept:
                x += 0.03 * math.sin(v * 5) * (1 - u)
            t = v * (m + 2) / m - 2 / m
            if t < 0:
                k = -t * m / 2
                return [x, top(x, -0.04, slept) - 0.085 * k, -0.032 + 0.006 * math.sin(x * 26) * k]
            z = -0.04 - 0.84 * t
            return [x, top(x, z, slept), z]
        cover = paint(grid(n, m + 2, lay), "#ffffff", DYE)
        things = [cover] if cover else [bpy.context.scene.objects[-1]]
        for x in (-0.2, 0.62): # Straps, or the blankets would drift off with the sleeper.
            band = grid(1, 16, lambda u, v, x=x: [x - 0.025 + 0.05 * u, top(x, -0.04 - 0.84 * v, slept) + 0.004, -0.04 - 0.84 * v] if v > 0 else [x - 0.025 + 0.05 * u, top(x, -0.04, slept) - 0.085, -0.02])
            things.append(tint(band, "#2a2d2e", 0.8))
            y = top(x, -0.16, slept)
            things.append(steel(box([0.062, 0.007, 0.046], [x, y + 0.002, -0.16], 0.002)))
            things.append(tint(box([0.04, 0.004, 0.024], [x, y + 0.0065, -0.16], 0.001), "#2a2d2e", 0.8))
        parts[name] = things
    return parts


@model("What the crew keeps in its lockers: Dress (to dye, hung like a coat from the origin), Blankets, GolfBag, and five Rocks in a row 0.34 long")
def moon_locker_things():
    parts = {}
    rings = []
    for y, w, d in ((-1.0, 0.4, 0.17), (-0.8, 0.35, 0.15), (-0.62, 0.3, 0.13), (-0.46, 0.235, 0.11), (-0.4, 0.225, 0.105), (-0.3, 0.25, 0.115), (-0.2, 0.28, 0.12), (-0.1, 0.3, 0.1), (-0.05, 0.3, 0.075), (-0.02, 0.2, 0.06), (0.0, 0.12, 0.05)):
        fold = max(0, -y - 0.45) * 0.03
        rings.append([[(w / 2 + fold * math.cos(a * 9)) * math.cos(a), y, (d / 2 + fold * math.cos(a * 9)) * math.sin(-a)] for a in [math.tau * i / 36 for i in range(36)]])
    dress = [loft(rings)]
    for side in (-1, 1):
        dress.append(loft([[[side * x + math.cos(a) * r * 0.9, y + math.cos(a) * r * 0.35 * -side, math.sin(-a) * r * 0.8] for a in [math.tau * i / 14 for i in range(14)]] for x, y, r in ((0.195, -0.26, 0.06), (0.17, -0.16, 0.055), (0.13, -0.07, 0.045))]))
    for thing in dress:
        paint(thing, "#ffffff", DYE)
    dress.append(tint(lathe([[0.112, 0], [0.118, 0.004], [0.118, 0.028], [0.112, 0.032]], [0, 0, 0], 28), RUST, 0.6))
    bend(dress[-1], lambda x, y, z: [x * 1.0, y - 0.44, z * 0.52])
    dress += [tint(ball([0.012, 0.012, 0.006], [0, -0.09 - 0.07 * k, 0.052 + 0.006 * min(k, 1.5)], 8, 5), CREAM, 0.45) for k in range(4)]
    parts["Dress"] = dress
    pile = []
    for k in range(4):
        fold = cushion([0.35, 0.066, 0.29], [0, 0, 0], 0.22, cuts=3)
        rough_up(fold, 0.004, 0.07, k)
        tint(fold, lambda p, n, k=k: mix([MUSTARD, CREAM][k % 2], RUST if k % 2 == 0 else MUSTARD, 1.0 if 0.1 < abs(p.x) < 0.125 else 0), 0.95)
        pile.append(place(fold, [0.004 * (k % 3 - 1), 0.061 * k, 0], [0, 2.5 * (k % 3 - 1), 0]))
        pile += [place(tint(box([0.33, 0.004, 0.006], [0, 0.02 + 0.018 * j, 0.143], 0.001), mix([MUSTARD, CREAM][k % 2], "#4a3a20", 0.45), 0.95), [0, 0.061 * k, 0], [0, 2.5 * (k % 3 - 1), 0]) for j in range(2)]
    parts["Blankets"] = pile
    bag = [tint(lathe([[0, 0.004], [0.088, 0], [0.1, 0.006], [0.104, 0.02], [0.104, 0.055], [0.1, 0.06], [0.097, 0.3], [0.096, 0.62], [0.101, 0.66], [0.106, 0.665], [0.106, 0.735], [0.1, 0.745], [0.092, 0.74], [0.088, 0.68], [0, 0.66]], sides=24), lambda p, n: "#3a2a1e" if p.y < 0.058 or p.y > 0.662 else mix(RUST, "#8a3c1e", speck(p, 0.05)), 0.7)]
    pocket = cushion([0.12, 0.26, 0.05], [0, 0.1, 0.098], 0.3, cuts=2)
    bag += [tint(pocket, "#94431f", 0.7), steel(box([0.09, 0.004, 0.004], [0, 0.325, 0.117], 0.001))]
    bag.append(tint(tube([(0.1, 0.64, 0.02), (0.145, 0.56, 0.05), (0.15, 0.4, 0.05), (0.1, 0.24, 0.02)], [0.009, 0.013, 0.013, 0.009], 6, steps=3), "#3a2a1e", 0.6))
    for k in range(5):
        lean = (k - 2) * 0.032
        x1, y1, z1 = lean * 1.3, 0.98 + 0.045 * (k % 2), 0.02 * (k % 3 - 1)
        bag.append(steel(tube([(lean * 0.6, 0.66, 0), (x1, y1, z1)], 0.0045, 6, steps=1)))
        if k % 2 == 0: # A wooden head, then an iron one.
            bag.append(tint(ball([0.085, 0.05, 0.058], [x1 + 0.022, y1 + 0.012, z1], 14, 8, change=lambda w: 1 - 0.18 * max(0, -w.x)), lambda p, n: mix(WALNUT, "#3a2010", speck(p, 0.015)), 0.35))
            bag.append(steel(ring(0.0075, 0.0025, [x1, y1 - 0.022, z1], [90, 0, 0], 10, 5), "#b4b9bb"))
        else:
            bag.append(steel(slab([[-0.008, -0.02], [0.03, -0.012], [0.062, 0.018], [0.052, 0.036], [0.006, 0.022]], 0.012, [x1, y1, z1], 0.003, [0, 20, 0], 1), "#aab0b3"))
    parts["GolfBag"] = bag
    rocks = []
    for k in range(5):
        size = 0.062 + 0.012 * (k % 3)
        rock = finer(ball([size, size * 0.72, size * 1.15], [0, 0, 0], 9, 6), 1)
        rough_up(rock, 0.011, 0.028, k * 3)
        low = min(v.co.y for v in rock.data.vertices)
        rock["smooth"] = 22
        rocks.append(place(tint(rock, lambda p, n, k=k: mix(["#8d8a84", "#6d6a66", "#a8a49a"][k % 3], "#4a4845", 0.6 * speck(p, 0.012, k)), 1.0), [-0.136 + 0.068 * k, -low, 0.02 * (k % 2) - 0.01], [0, 70 * k, 0]))
    parts["Rocks"] = rocks
    return parts


# --- The laboratory and the works

@model("What a laboratory's supply locker holds: a sample case, a steel flask, rolled charts, a long-handled scoop and two logbooks, at their places in the prop")
def moon_lab_stores():
    case = [tint(box([0.24, 0.26, 0.2], [-0.1, 0.08, 0], 0.022, 2), ORANGE, 0.45), tint(box([0.246, 0.05, 0.206], [-0.1, 0.32, 0], 0.02, 2), ORANGE, 0.45), tint(box([0.236, 0.008, 0.196], [-0.1, 0.314, 0], 0.002), "#2a2d2e", 0.8)]
    case += [steel(box([0.03, 0.05, 0.01], [x, 0.3, 0.104], 0.003)) for x in (-0.16, -0.04)]
    case += [steel(tube([(-0.15, 0.37, 0), (-0.148, 0.392, 0), (-0.052, 0.392, 0), (-0.05, 0.37, 0)], 0.006, 8, steps=2)), tint(box([0.13, 0.06, 0.001], [-0.1, 0.17, 0.1003], 0), "#f2ead2", 0.8)]
    case += [tint(box([0.1 - 0.03 * k, 0.007, 0.001], [-0.1, 0.205 - 0.016 * k, 0.101], 0), "#2a2d2e", 0.8) for k in range(3)]
    steel(lathe([[0, 0], [0.056, 0], [0.06, 0.004], [0.06, 0.2], [0.054, 0.216], [0.036, 0.226], [0.035, 0.24]], [0.15, 0.08, 0.05], 24), "#b4b9bb", 0.3)
    tint(lathe([[0.04, 0], [0.042, 0.003], [0.041, 0.036], [0.034, 0.042], [0, 0.043]], [0.15, 0.312, 0.05], 18), DARK, 0.45)
    steel(ring(0.0605, 0.003, [0.15, 0.13, 0.05], [90, 0, 0], 24, 6), "#8d9294")
    for x, z, tall, paper in ((-0.2, -0.1, 0.9, "#e8e2d0"), (-0.14, -0.12, 0.8, "#d9ceb0"), (-0.17, -0.055, 0.72, "#e2dcc4")):
        for r in (0.0245, 0.016, 0.009): # One turn of paper inside the next.
            tint(lathe([[r, 0.36], [r, 0.36 + tall], [r - 0.0018, 0.36 + tall], [r - 0.0018, 0.3 + tall]], [x, 0.0, z], 14), paper, 0.95)
        tint(ring(0.0252, 0.0018, [x, 0.36 + tall * 0.5, z], [90, 0, 0], 16, 5), RUST, 0.8)
    grip = tube([(0.2, 1.4, -0.12), (0.2, 0.42, -0.12)], 0.0135, 10, steps=1)
    tint(grip, lambda p, n: "#caa66a" if p.y < 1.25 else ORANGE, 0.55)
    steel(lathe([[0.017, 0], [0.019, 0.004], [0.016, 0.07], [0.0136, 0.075]], [0.2, 0.37, -0.12], 14))
    blade = grid(8, 6, lambda u, v: [0.2 + (u - 0.5) * (0.15 - 0.02 * v), 0.13 + 0.25 * v - 0.012 * (1 - abs(u * 2 - 1) ** 2) * (1 - v), -0.12 + 0.05 * (abs(u * 2 - 1) ** 2) - 0.012])
    solid = blade.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.003
    apply(blade)
    steel(blade)
    for y, color, turn in ((1.54, "#7a3b2c", 0), (1.595, "#3f5648", -7)):
        cover = [tint(box([0.38, 0.004, 0.28], [0, dy, 0], 0.0015), color, 0.8) for dy in (0, 0.046)]
        cover += [tint(box([0.008, 0.05, 0.28], [-0.188, 0, 0], 0.003), mix(color, "#1a1410", 0.3), 0.8), tint(box([0.366, 0.043, 0.268], [0.001, 0.0035, 0], 0.001), lambda p, n: mix("#e2d9be", "#b9ae8e", 0.5 + 0.5 * math.sin(p.y * 2400)), 0.95)]
        cover += [tint(box([0.036, 0.0008, 0.036], [0.172, 0.0496, z], 0), "#3a2418", 0.8) for z in (-0.122, 0.122)] + [tint(box([0.16, 0.0008, 0.07], [0.0, 0.0498, 0.0], 0), "#f2ead2", 0.8)]
        moved(cover, [0, y, 0], [0, turn, 0])


@model("What a glove box needs: Glove, a rubber gauntlet with its fingers at -Z and its thumb at -X, and Below, the nitrogen bottle and waste can under the box")
def moon_glove_box():
    glove = [tint(ball([0.092, 0.05, 0.112], [0, 0, 0], 16, 9, change=lambda w: 1.05 if abs(w.y) < 0.6 else 1), "#26292a", 0.5)]
    for i in range(4):
        x, long = -0.033 + i * 0.022, (0.066, 0.08, 0.077, 0.056)[i]
        glove.append(tint(tube([(x, 0.002, -0.03), (x * 1.04, 0.006, -0.045 - long * 0.42), (x * 1.0, -0.004, -0.045 - long * 0.75), (x * 0.95, -0.017, -0.045 - long)], [0.0135, 0.0128, 0.0118, 0.0095], 9, steps=3), "#26292a", 0.5))
    glove.append(tint(tube([(-0.03, -0.004, 0.025), (-0.056, -0.006, 0.0), (-0.068, -0.01, -0.03), (-0.063, -0.017, -0.057)], [0.02, 0.0165, 0.0135, 0.0105], 9, steps=3), "#26292a", 0.5))
    folds = [[0.032 + 0.016 * min(1, k / 5) + (0.0045 if k % 2 else 0), 0.0] for k in range(16)]
    sleeve = lathe([[r, -0.03 - 0.021 * k] for k, (r, _) in enumerate(folds)][::-1], [0, 0, 0], 18, [-90, 0, 0])
    glove.append(tint(sleeve, "#1f2223", 0.5))
    below = [tint(lathe([[0, 0], [0.066, 0], [0.07, 0.006], [0.07, 0.25], [0.058, 0.285], [0.03, 0.305], [0.018, 0.312], [0.018, 0.326]], [-0.3, 0.24, 0], 22), lambda p, n: CREAM if 0.4 < p.y < 0.44 else ORANGE, 0.45)]
    below += [brass(cylinder(0.013, 0.03, [-0.3, 0.564, 0], 0.002, 12)), brass(cylinder(0.008, 0.03, [-0.283, 0.577, 0], 0.001, 10, [0, 0, 90])), tint(ring(0.022, 0.005, [-0.3, 0.604, 0], [90, 0, 0], 16, 6), "#2a2d2e", 0.5), steel(cylinder(0.003, 0.02, [-0.3, 0.588, 0], 0, 8)), steel(box([0.04, 0.004, 0.005], [-0.3, 0.602, 0], 0.001))]
    below.append(tint(tube([(-0.27, 0.577, 0), (-0.2, 0.57, 0.01), (-0.16, 0.66, 0.0), (-0.17, 0.8, -0.05)], 0.006, 7, steps=4), "#2a2d2e", 0.6))
    below.append(tint(lathe([[0, 0.003], [0.104, 0], [0.11, 0.006], [0.122, 0.3], [0.127, 0.303], [0.127, 0.312], [0.12, 0.314]], [0.1, 0.24, 0], 26), DARK, 0.45))
    below.append(steel(lathe([[0.121, 0], [0.131, 0.002], [0.13, 0.016], [0.09, 0.03], [0, 0.034]], [0.1, 0.55, 0], 26), "#b4b9bb"))
    below += [steel(tube([(0.07, 0.58, 0), (0.075, 0.602, 0), (0.125, 0.602, 0), (0.13, 0.58, 0)], 0.0045, 6, steps=2)), steel(ring(0.115, 0.003, [0.1, 0.3, 0], [90, 0, 0], 26, 5))]
    return {"Glove": glove, "Below": below}


@model("Mr. Pokorny's bench things: a tin tool case, three spools, and the fixed half of a vise, at their places in the prop")
def moon_bench_things():
    red = worn("#7f3a24", "#5c2a1a", 0.05, 2)
    x, y, z = -0.85, 0.23, 0.36
    tint(box([0.42, 0.13, 0.28], [x, y, z], 0.008, 2), red, 0.42)
    for side in (-1, 1): # A lid like a roof.
        tint(slab([[-0.212, 0], [0.212, 0], [0.212, 0.012], [-0.212, 0.012]], 0.15, [x, y + 0.158, z + side * 0.071], 0.004, [side * 26, 0, 0], 1), red, 0.42)
    for sx in (-1, 1):
        tint(slab([[-0.14, 0], [0.14, 0], [0.0, 0.075]], 0.006, [x + sx * 0.206, y + 0.128, z], 0.002, [0, 90, 0], 1), red, 0.42)
        steel(box([0.034, 0.05, 0.008], [x + sx * 0.12, y + 0.1, z + 0.142], 0.003))
    for sx in (-1, 1):
        steel(cylinder(0.007, 0.03, [x + sx * 0.08, y + 0.205, z], 0.002, 8))
    tint(tube([(x - 0.08, y + 0.2, z), (x - 0.078, y + 0.245, z), (x + 0.078, y + 0.245, z), (x + 0.08, y + 0.2, z)], 0.0085, 8, steps=2), "#2a2d2e", 0.5)
    for i, (wire, metal) in enumerate((("#b98a3a", 0.8), ("#a84e2a", 0.0), ("#b4b9bb", 0.8))):
        px = -0.42 + 0.19 * i
        tint(lathe([[0.012, 0], [0.078, 0], [0.08, 0.003], [0.08, 0.008], [0.03, 0.01]], [px, y, z], 24), "#c9b48a", 0.7)
        tint(lathe([[0.03, 0.09], [0.08, 0.092], [0.08, 0.097], [0.078, 0.1], [0.016, 0.1], [0.014, 0.09]], [px, y, z], 24), "#c9b48a", 0.7)
        coils = [[0.05, 0.0085]]
        for k in range(9):
            coils += [[0.0565, 0.0125 + 0.0088 * k], [0.053, 0.0168 + 0.0088 * k]]
        thread = lathe(coils + [[0.05, 0.0915]], [px, y, z], 20, sharp=90)
        steel(thread, wire) if metal else tint(thread, wire, 0.42)
    vx, vy, vz = -0.95, 0.91, 0.62
    tint(lathe([[0, 0], [0.066, 0], [0.07, 0.004], [0.07, 0.016], [0.05, 0.026], [0.04, 0.034], [0.04, 0.044]], [vx, vy, vz - 0.01], 20), DARK, 0.42)
    for a in (45, 135, 225, 315):
        bolt([vx + 0.056 * math.cos(math.radians(a)), vy + 0.018, vz - 0.01 + 0.056 * math.sin(math.radians(a))], size=0.008)
    tint(loft([rounded(0.085, 0.1, 0.02, vy + 0.03), rounded(0.09, 0.11, 0.02, vy + 0.05), rounded(0.11, 0.06, 0.012, vy + 0.075), rounded(0.122, 0.045, 0.008, vy + 0.095), rounded(0.122, 0.045, 0.008, vy + 0.13)]), DARK, 0.42)
    place(bpy.context.scene.objects[-1], [vx, 0, vz - 0.035])
    tint(box([0.05, 0.03, 0.06], [vx, vy + 0.13, vz - 0.06], 0.006), DARK, 0.42) # The anvil behind.
    steel(box([0.118, 0.026, 0.01], [vx, vy + 0.108, vz - 0.011], 0.001))
    for k in range(12):
        steel(box([0.0016, 0.022, 0.0012], [vx - 0.05 + 0.0091 * k, vy + 0.11, vz - 0.0055], 0), "#7c8285")


@model("Tools for the works' pegboard, 1.55 wide: four wrenches, four screwdrivers, a hammer, pliers, a rule and two rolls of tape, on the shadows painted for them")
def moon_pegboard_tools():
    z, metal = 0.035, "#aeb4b6"
    def head(cx, cy, size, turn): # An open jaw, its mouth at the top before turning.
        shape = slab([[-0.4 * size, -size], [0.4 * size, -size], [size, -0.2 * size], [0.95 * size, 0.55 * size], [0.45 * size, size], [0.4 * size, 0.1 * size], [-0.4 * size, 0.1 * size], [-0.45 * size, size], [-0.95 * size, 0.55 * size], [-size, -0.2 * size]], 0.009, [0, 0, 0], 0.0015, steps=1)
        steel(place(shape, [cx, cy, z], [0, 0, turn]), metal, 0.33)
    for i, l in enumerate((0.30, 0.26, 0.22, 0.18)): # Open at the top and a ring below.
        x = -0.68 + 0.075 * i
        steel(slab([[x - 0.0085, 0.49 - l], [x + 0.0085, 0.49 - l], [x + 0.007, 0.36], [x + 0.0085, 0.49], [x - 0.0085, 0.49], [x - 0.007, 0.36]] if l > 0.2 else [[x - 0.008, 0.49 - l], [x + 0.008, 0.49 - l], [x + 0.008, 0.49], [x - 0.008, 0.49]], 0.0065, [0, 0, z], 0.0015, steps=1), metal, 0.33)
        head(x, 0.506, 0.021, -15)
        steel(ring(0.0135, 0.0055, [x, 0.4835 - l, z], [90, 0, 0], 16, 6), metal, 0.33)
    for i, c in enumerate((ORANGE, MUSTARD, ORANGE, DARK)):
        x, l = -0.32 + 0.065 * i, 0.12 + 0.03 * (i % 3)
        grip = lathe([[0.0, 0.43], [0.0075, 0.43], [0.009, 0.4335], [0.008, 0.442], [0.0125, 0.452], [0.0135, 0.48], [0.0135, 0.506], [0.0095, 0.518], [0, 0.52]], [x, 0, z], 18)
        bend(grip, lambda px, py, pz, x=x: [x + (px - x) * (1 - 0.1 * (round(math.atan2(pz - z, px - x) / math.tau * 18) % 3 == 0)), py, z + (pz - z) * (1 - 0.1 * (round(math.atan2(pz - z, px - x) / math.tau * 18) % 3 == 0))])
        tint(grip, c, 0.33)
        steel(cylinder(0.0032, l - 0.012, [x, 0.442 - l, z], 0, 8), metal, 0.33)
        steel(slab([[x - 0.0045, 0.43 - l], [x + 0.0045, 0.43 - l], [x + 0.0032, 0.444 - l], [x - 0.0032, 0.444 - l]], 0.0024, [0, 0, z], 0, steps=1), metal, 0.33)
    haft = loft([rounded(w, d, 0.006, y) for y, w, d in ((0.16, 0.026, 0.021), (0.2, 0.029, 0.023), (0.28, 0.021, 0.018), (0.4, 0.02, 0.016), (0.492, 0.02, 0.018))])
    tint(place(haft, [0.06, 0, z]), lambda p, n: mix("#caa66a", "#a67f45", speck(p * 0.6, 0.012)), 0.5)
    steel(lathe([[0, 0], [0.0145, 0.001], [0.0155, 0.004], [0.0155, 0.013], [0.0105, 0.018], [0.0115, 0.034]], [0.122, 0.468, z], 16, [0, 0, 90]), metal, 0.33)
    steel(box([0.036, 0.034, 0.028], [0.0665, 0.451, z], 0.005), metal, 0.33)
    for side in (-1, 1): # Claws, curving down.
        steel(tube([(0.056, 0.47, z + side * 0.005), (0.03, 0.472, z + side * 0.007), (0.008, 0.46, z + side * 0.009), (-0.004, 0.445, z + side * 0.0095)], [0.0125, 0.0085, 0.006, 0.0025], 8, steps=3), metal, 0.33)
    for side in (-1, 1): # Pliers
        cx = 0.2225
        tint(tube([(cx + side * 0.007, 0.352, z), (cx + side * 0.021, 0.318, z), (cx + side * 0.025, 0.26, z), (cx + side * 0.02, 0.205, z)], [0.006, 0.0085, 0.0088, 0.007], 8, steps=3), ORANGE, 0.33)
        steel(slab([[0.0008, 0.0], [0.013, 0.0], [0.0165, 0.02], [0.0115, 0.055], [0.0055, 0.078], [0.0008, 0.08]] if side > 0 else [[-0.0008, 0.08], [-0.0055, 0.078], [-0.0115, 0.055], [-0.0165, 0.02], [-0.013, 0.0], [-0.0008, 0.0]], 0.011, [cx, 0.36, z], 0.0018, steps=1), metal, 0.33)
    steel(cylinder(0.011, 0.014, [0.2225, 0.372, z - 0.007], 0.0015, 14, [90, 0, 0]), metal, 0.33)
    steel(box([0.18, 0.022, 0.0025], [0.40, 0.435, z], 0.0004), metal, 0.33) # A steel rule, with its marks.
    for k in range(17):
        tint(box([0.001, 0.012 if k % 4 == 0 else 0.007, 0.0004], [0.32 + 0.01 * k, 0.445 if k % 4 == 0 else 0.45, z + 0.0014], 0), "#22272a", 0.5)
    for x, y, wide, hole, c in ((0.40, 0.28, 0.075, 0.055, MUSTARD), (0.56, 0.3, 0.062, 0.045, "#1c1f20")):
        roll = lathe([[wide - 0.002, 0.0], [wide, 0.002], [wide, 0.028], [wide - 0.002, 0.03], [hole + 0.0025, 0.03], [hole + 0.0025, 0.031], [hole, 0.031], [hole, 0.0]], [x, y, z - 0.013], 30, [90, 0, 0])
        tint(roll, lambda p, n, x=x, y=y, h=hole, c=c: "#b9925c" if math.hypot(p.x - x, p.y - y) < h + 0.0026 else c, 0.5)
        tint(box([0.022, 0.0012, 0.028], [x + 0.008, y - wide - 0.001, z + 0.001], 0, turn=[0, 0, -8]), c, 0.5)


@model("A wicker hamper 0.64 wide: Basket, with a cloth in it, a Lid that turns about its back edge at the origin, and a sage Thermos with a cup for a cap")
def moon_hamper():
    w, d, h = 0.62, 0.40, 0.28

    def woven(across, down, at, out, seed): # Strands that go over and under the stakes.
        def point(u, v):
            i, j = round(u * across), round(v * down)
            bump = 0.0045 * (1 if (i // 1 + j) % 2 else -1)
            p = at(u, v)
            return [p[k] + out[k] * bump for k in range(3)]
        sheet = grid(across, down, point)
        sheet["smooth"] = 20
        level = [Vector(at(u, v)).dot(Vector(out)) for u, v in ((round(i / across, 6), j / down) for j in range(down + 1) for i in range(across + 1))]
        high = {tuple(round(c, 5) for c in v.co): v.co.dot(Vector(out)) > level[v.index] for v in sheet.data.vertices}
        return tint(sheet, lambda p, n: mix("#d0a872" if high[tuple(round(c, 5) for c in p)] else "#6f4e2a", "#8a673e", 0.4 * speck(p, 0.02, seed)), 0.8)
    basket = []
    for s_ in (-1, 1):
        basket.append(woven(26, 11, lambda u, v, s_=s_: [s_ * (u - 0.5) * w, h * v, s_ * d / 2], (0, 0, s_), 1))
        basket.append(woven(17, 11, lambda u, v, s_=s_: [s_ * w / 2, h * v, -s_ * (u - 0.5) * d], (s_, 0, 0), 2))
        basket.append(tint(box([w - 0.02, h - 0.03, 0.006], [0, 0.02, s_ * (d / 2 - 0.013)], 0), "#9a7748", 0.9))
        basket.append(tint(box([0.006, h - 0.03, d - 0.02], [s_ * (w / 2 - 0.013), 0.02, 0], 0), "#9a7748", 0.9))
    def braid(y, big, r):
        path = []
        for k in range(48):
            t = k / 48 * 4
            side, f = int(t), t - int(t)
            x, z = [(-1 + 2 * f, 1), (1, 1 - 2 * f), (1 - 2 * f, -1), (-1, -1 + 2 * f)][side]
            path.append((x * (w / 2 + big), y + 0.003 * (k % 2), z * (d / 2 + big)))
        return tint(tube(path, r, 6, closed=True, steps=1), lambda p, n: mix("#a87f4c", "#6a4a2a", speck(p, 0.012)), 0.8)
    basket += [braid(0.012, 0.004, 0.012), braid(h - 0.006, 0.003, 0.0105)]
    basket += [tint(box([w - 0.03, 0.012, d - 0.03], [0, 0.036, 0], 0.004), "#e8e2d0", 0.9)]
    for x in (-0.17, 0.17): # Leather straps
        basket += [tint(box([0.028, 0.12, 0.004], [x, h - 0.13, d / 2 + 0.008], 0.001), "#5c3d28", 0.8), steel(box([0.034, 0.024, 0.006], [x, h - 0.09, d / 2 + 0.01], 0.002))]
    top = woven(26, 17, lambda u, v: [(u - 0.5) * (w + 0.03), 0.02 + 0.012 * math.sin(math.pi * u) * math.sin(math.pi * v), 0.44 - 0.45 * v], (0, 1, 0), 3)
    lid = [top, tint(box([w + 0.02, 0.012, 0.43], [0, 0.0, 0.215], 0.003), "#9a7748", 0.9)]
    rim = [(-w / 2 - 0.016, 0.012, 0.0), (-w / 2 - 0.016, 0.012, 0.442), (w / 2 + 0.016, 0.012, 0.442), (w / 2 + 0.016, 0.012, 0.0)]
    lid.append(tint(tube(rim, 0.012, 7, closed=True, steps=1), "#8a673e", 0.8))
    lid.append(tint(tube([(-0.09, 0.02, 0.445), (-0.07, 0.026, 0.478), (0.07, 0.026, 0.478), (0.09, 0.02, 0.445)], 0.011, 8, steps=3), "#5c3d28", 0.8))
    flask = [tint(lathe([[0, 0], [0.047, 0], [0.052, 0.004], [0.0525, 0.03], [0.0525, 0.13], [0.053, 0.131], [0.053, 0.19], [0.0525, 0.191], [0.0525, 0.238], [0.046, 0.262], [0.041, 0.27], [0.041, 0.284]], sides=20), lambda p, n: "#e8e2d0" if 0.1305 < p.y < 0.1905 else "#b9bec0" if p.y < 0.016 or p.y > 0.268 else SAGE, 0.45)]
    flask.append(tint(lathe([[0.0425, 0.282], [0.0455, 0.283], [0.0455, 0.29], [0.041, 0.348], [0.037, 0.354], [0, 0.355]], sides=20), ORANGE, 0.45))
    flask.append(tint(tube([(0.044, 0.33, 0), (0.066, 0.332, 0), (0.07, 0.312, 0), (0.0455, 0.3, 0)], 0.0045, 6, steps=3), ORANGE, 0.45))
    return {"Basket": basket, "Lid": lid, "Thermos": flask}


def main() -> None:
    for name in sys.argv[1:] or list(MADE):
        start()
        make, description, more = MADE[name]
        save(name, description, parts=make(), **more)


if __name__ == "__main__":
    main()
