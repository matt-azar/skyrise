"""Makes the mall's kitchen goods: what stands on the racks, shelves, worktops and stoves behind the stalls.

    python3 tools/assets/mall_goods_models.py [NAME...]
"""
from mall_kit import *

CARD, KRAFT, PALE = "#b98f5e", "#a27847", "#d9cbb0"


def carton(size, at, turn=0, color=CARD, label="#f2ece0", tape="#d8b888", seed=0):
    """A taped cardboard box with a printed label, a little bulged."""
    w, h, d = size
    body = finer(box([w, h, d], round=0.004, steps=1), 1)
    bend(body, lambda x, y, z: [x + 0.004 * math.sin(math.pi * y / h) * (1 if x > 0 else -1), y, z + 0.004 * math.sin(math.pi * y / h) * (1 if z > 0 else -1)])
    things = [tint(body, lambda p, n: mix(color, "#6d4c2b", 0.5 * step(0.5, 0.8, speck(p, 0.12, seed)) + 0.15 * (p.y < 0.03)), 0.9)]
    things.append(tint(box([w * 0.99, 0.0015, 0.045], (0, h, 0), round=0), tape, 0.4))
    things.append(tint(box([w * 0.98, 0.0008, 0.004], (0, h + 0.0012, 0), round=0), "#7d5c38", 0.9))
    for side in (-1, 1):
        things.append(tint(box([0.0015, 0.07, 0.045], (side * (w / 2 + 0.0035), h - 0.075, 0), round=0), tape, 0.4))
    things.append(tint(box([w * 0.42, h * 0.3, 0.0015], (-w * 0.16, h * 0.4, d / 2 + 0.0042), round=0), label, 0.7))
    for row in range(3):
        things.append(tint(box([w * (0.34 - row * 0.07), 0.008, 0.001], (-w * 0.17 - row * w * 0.03, h * 0.6 - row * 0.022, d / 2 + 0.0052), round=0), "#3a3330", 0.7))
    for thing in things:
        place(thing, at, (0, turn, 0))
    return things


def tub(radius, height, at, color="#f1efe8", lid="#3c98b8", band=None):
    """A catering tub with a lid and a wire handle."""
    r = radius
    body = lathe([[0, 0], [r * 0.84, 0], [r * 0.88, 0.006], [r * 0.95, height * 0.3], [r * 0.951, height * 0.302], [r * 0.985, height * 0.7], [r * 0.986, height * 0.702], [r, height - 0.012]], sides=20)
    tint(body, lambda p, n: band if band and height * 0.301 < p.y < height * 0.701 else color, 0.45)
    top = lathe([[r, height - 0.018], [r * 1.05, height - 0.016], [r * 1.05, height + 0.002], [r * 0.98, height + 0.004], [r * 0.95, height - 0.003], [0, height - 0.002]], sides=20)
    grip = tube([(-r * 1.04, height - 0.03, 0), (-r * 0.8, height - 0.08, r * 0.75), (0, height - 0.1, r * 1.06), (r * 0.8, height - 0.08, r * 0.75), (r * 1.04, height - 0.03, 0)], 0.0025, 5, steps=2)
    return [place(body, at), place(tint(top, lid, 0.4), at), place(tint(grip, "#9a9ca0", 0.4), at)]


def sack(size, at, turn=0, color="#e8dcc0", stripe="#b0483a", seed=0):
    """A stitched paper sack of flour or rice, sagging."""
    w, h, d = size
    body = finer(box([w, h, d], round=0.02, steps=1), 2)
    def sag(x, y, z):
        t = y / h
        belly = 1 + 0.13 * math.sin(math.pi * min(1, t * 1.25)) - 0.1 * step(0.8, 1, t)
        flat = 1 - 0.75 * step(0.78, 1.0, t)
        return [x * belly, y, z * belly * flat]
    bend(body, sag)
    rough_up(body, 0.009, 0.07, seed)
    top = tint(box([w * 0.92, 0.03, 0.012], (0, h - 0.004, 0), round=0.003, steps=1), "#c8b48c", 0.9)
    band = lambda p, n: mix(stripe if 0.34 < p.y / h < 0.42 or 0.62 < p.y / h < 0.66 else color, "#8f7c58", 0.35 * step(0.45, 0.8, speck(p, 0.05, seed)))
    return [place(tint(body, band, 0.92), at, (0, turn, 0)), place(top, at, (0, turn, 0))]


def can(radius, height, at, label, stripe="#f4ead0", turn=0):
    r, h = radius, height
    body = lathe([[r, 0], [r, 0.006], [r * 0.975, 0.009], [r * 0.975, h * 0.34], [r * 0.976, h * 0.341], [r * 0.976, h * 0.66], [r * 0.975, h * 0.661], [r * 0.975, h - 0.009], [r, h - 0.006], [r, h], [r * 0.93, h - 0.004], [0, h - 0.004]], sides=18, sharp=30)
    def color(p, n):
        away = math.hypot(p.x, p.z)
        if p.y < 0.0085 or p.y > h - 0.0085 or away < r * 0.95:
            return "#b9bcc0"
        return stripe if h * 0.3405 < p.y < h * 0.6605 else label
    return [place(tint(body, color, 0.35), at, (0, turn, 0))]


def bottle(height, at, color, cap="#d8443c", label="#f4ead0", radius=0.036):
    r, h = radius, height
    body = lathe([[0, 0.002], [r * 0.9, 0], [r, 0.006], [r, h * 0.16], [r * 1.005, h * 0.162], [r * 1.005, h * 0.5], [r, h * 0.502], [r * 0.98, h * 0.58], [r * 0.42, h * 0.78], [r * 0.36, h * 0.91]], sides=16)
    tint(body, lambda p, n: label if h * 0.161 < p.y < h * 0.501 else color, 0.2)
    top = lathe([[r * 0.42, h * 0.9], [r * 0.45, h * 0.91], [r * 0.45, h * 0.99], [r * 0.38, h], [0, h]], sides=12)
    return [place(body, at), place(tint(top, cap, 0.35), at)]


def jar(at, inside, lid="#c8a040", radius=0.055, height=0.15):
    r, h = radius, height
    body = lathe([[0, 0.002], [r * 0.9, 0], [r, 0.01], [r, h * 0.72], [r * 0.99, h * 0.74], [r * 0.8, h * 0.86], [r * 0.8, h * 0.88]], sides=16)
    rough = lambda p, n: mix(inside, "#fff4dc", 0.35 * step(0.55, 0.7, speck(p, 0.012))) if p.y < h * 0.73 else "#dfe8e4"
    top = lathe([[r * 0.86, h * 0.86], [r * 0.88, h * 0.87], [r * 0.88, h * 0.99], [r * 0.8, h], [0, h]], sides=16)
    return [place(tint(body, rough, 0.12), at), place(tint(top, lid, 0.35), at)]


def cups(at, count=9, color="#f4efe6", stripe="#1f8a86", lean=0):
    """Paper cups, one inside the next."""
    out = []
    tall = 0.09
    whole = lathe([[0, 0.002], [0.027, 0], [0.039, tall], [0.041, tall + 0.002], [0.041, tall + 0.005], [0.037, tall + 0.004], [0.03, 0.04], [0, 0.038]], sides=14)
    out.append(place(tint(whole, lambda p, n: stripe if p.y < 0.03 else color, 0.6), at, (lean, 0, 0)))
    for i in range(1, count):
        rim = lathe([[0.037, tall - 0.014], [0.041, tall + 0.002], [0.036, tall + 0.004]] + ([[0.03, tall - 0.03]] if i == count - 1 else []), sides=14)
        out.append(place(tint(rim, color, 0.6), (at[0], at[1] + i * 0.014, at[2])))
    return out


def bowls(at, count=7, color="#f2ede2", rim="#28508c"):
    out = []
    for i in range(count):
        y = at[1] + i * 0.022
        shape = lathe([[0, 0.004], [0.04, 0.0], [0.045, 0.006], [0.075, 0.035], [0.088, 0.06], [0.086, 0.0615], [0.072, 0.038], [0, 0.012]] if i in (0, count - 1) else [[0.07, 0.03], [0.083, 0.053], [0.088, 0.06]], sides=20)
        out.append(place(tint(shape, lambda p, n: rim if p.y > 0.054 else color, 0.15), (at[0] + 0.002 * math.sin(i * 5), y, at[2] + 0.002 * math.cos(i * 3))))
    return out


def crate(at, turn, color, filling="", seed=0):
    """A stacking crate with slots in its sides."""
    w, h, d, t = 0.48, 0.3, 0.36, 0.012
    out = []
    add = lambda size, where, soft=0: out.append(tint(box(size, where, round=soft, steps=1), lambda p, n: mix(color, "#201c1c", 0.25 * step(0.5, 0.8, speck(p, 0.08, seed))), 0.45))
    add([w - 0.02, 0.012, d - 0.02], (0, 0, 0))
    for side in (-1, 1):
        for y, tall in [(0, 0.05), (0.085, 0.022), (0.135, 0.022), (0.185, 0.022), (0.25, 0.05)]:
            add([w, tall, t], (0, y, side * (d / 2 - t / 2)))
            if y < 0.25:
                add([t, tall, d - t * 2], (side * (w / 2 - t / 2), y, 0))
        add([t, 0.018, d - t * 2], (side * (w / 2 - t / 2), 0.282, 0)) # Above a hand hole at each end.
        for end in (-1, 1):
            add([t, 0.034, 0.11], (side * (w / 2 - t / 2), 0.25, end * 0.115))
        for x in (-0.12, 0.0, 0.12):
            add([0.018, 0.2, t * 0.7], (x, 0.05, side * (d / 2 - t * 0.6)))
        for z in (-0.07, 0.07):
            add([t * 0.7, 0.2, 0.018], (side * (w / 2 - t * 0.6), 0.05, z))
    for x in (-1, 1):
        for z in (-1, 1):
            add([0.032, h, 0.032], (x * (w / 2 - 0.014), 0, z * (d / 2 - 0.014)), 0.008)
    rng = random.Random(seed)
    if filling == "tomato" or filling == "onion" or filling == "potato":
        for i in range(18):
            x, z = (i % 6 - 2.5) * 0.072, (i // 6 - 1) * 0.1 + (0.02 if i % 2 else -0.02)
            size = {"tomato": [0.076, 0.062, 0.076], "onion": [0.08, 0.074, 0.08], "potato": [0.1, 0.064, 0.072]}[filling]
            shades = {"tomato": ("#c02818", "#e05a28"), "onion": ("#c88a3c", "#e8c07c"), "potato": ("#a8804c", "#c8a468")}[filling]
            one = ball(size, (0, 0, 0), 10, 7, change=lambda way: 1 - 0.16 * step(0.8, 1, way.y) + (0.1 * noise.noise(way * 1.3 + Vector((i, 0, 0))) if filling == "potato" else 0))
            place(one, (x, 0.235 + rng.uniform(-0.012, 0.016), z), (rng.uniform(-40, 40), rng.uniform(0, 360), rng.uniform(-40, 40)))
            out.append(tint(one, mottled(*shades, 0.03, i), 0.3 if filling == "tomato" else 0.7))
        out.append(tint(box([w - 0.04, 0.01, d - 0.04], (0, 0.2, 0), round=0), mix(shades[0], "#100808", 0.6), 0.9))
    elif filling == "greens":
        for i in range(6):
            x, z = (i % 3 - 1) * 0.14, (i // 3 - 0.5) * 0.15
            for k in range(9):
                blade = leaf(0.12, 0.11, (x, 0.2, z), (62 - (k % 3) * 16, k * 40 + i * 17, 0), 0.35, 0.25, 0.005, 3, k + i)
                out.append(tint(blade, lambda p, n: mix("#d8e4a0", "#4c8c34", step(0.2, 0.3, p.y + 0.02 * math.sin(p.x * 90))), 0.55))
        out.append(tint(box([w - 0.04, 0.01, d - 0.04], (0, 0.19, 0), round=0), "#26401c", 0.9))
    elif filling == "bottles":
        for i in range(12):
            out += bottle(0.27, ((i % 4 - 1.5) * 0.105, 0.012, (i // 4 - 1) * 0.1), "#5a2c14" if i % 5 else "#386030", "#d8443c" if i % 2 else "#e8b030")
    for thing in out:
        place(thing, at, (0, turn, 0))
    return out


@model("Boxes, tubs, sacks and tins for the three shelves of a storeroom rack", 0.5)
def mall_rack_goods():
    for level, y in enumerate([0.182, 0.682, 1.182]):
        if level == 0:
            sack([0.36, 0.17, 0.4], (-0.52, y, 0.0), 4, seed=1)
            sack([0.36, 0.17, 0.4], (-0.5, y + 0.16, 0.0), -5, stripe="#3a6a9a", seed=2)
            tub(0.13, 0.3, (-0.12, y, 0.04), band="#d8b040", lid="#d8b040")
            tub(0.13, 0.3, (0.17, y, -0.02), band="#58884a", lid="#58884a")
            carton([0.36, 0.26, 0.36], (0.53, y, 0), 3, seed=3)
        elif level == 1:
            carton([0.34, 0.22, 0.34], (-0.54, y, 0), -4, PALE, seed=4)
            carton([0.27, 0.13, 0.25], (-0.55, y + 0.222, 0.02), 9, seed=5)
            for i in range(6):
                can(0.052, 0.118, (-0.24 + (i % 3) * 0.108, y, 0.13 - (i // 3) * 0.112), ["#c83c30", "#3c7898"][i // 3 % 2], turn=i * 40)
            for i in range(3):
                can(0.052, 0.118, (-0.24 + i * 0.108, y + 0.12, 0.12), "#c83c30", turn=i * 60)
            carton([0.36, 0.3, 0.34], (0.44, y, -0.02), 2, seed=6)
        else:
            for i in range(4):
                cups((-0.64 + i * 0.092, y, 0.08 - (i % 2) * 0.05), 12 + i % 2 * 3)
            for i in range(3):
                bowls((-0.15 + i * 0.19, y, 0.05), 6 + i % 2 * 3)
            carton([0.3, 0.26, 0.34], (0.55, y, 0), -6, KRAFT, seed=7)


@model("Boxes, tubs and a sack for the shelf under a kitchen worktop", 0.7)
def mall_under_goods():
    carton([0.4, 0.22, 0.38], (-0.85, 0, 0), 3, seed=1)
    carton([0.26, 0.14, 0.28], (-0.86, 0.222, 0.02), -8, PALE, seed=2)
    tub(0.14, 0.3, (-0.42, 0, 0.05), band="#c83c30", lid="#c83c30")
    tub(0.14, 0.3, (-0.1, 0, 0.0), lid="#e8e4da")
    sack([0.34, 0.19, 0.42], (0.33, 0, 0), 5, seed=3)
    sack([0.34, 0.18, 0.4], (0.34, 0.18, 0), -7, seed=4)
    # A drum of cooking oil.
    oil = finer(box([0.24, 0.35, 0.24], round=0.02, steps=2), 1)
    tint(oil, lambda p, n: "#f0d060" if 0.1 < p.y < 0.25 else "#c8a020", 0.35)
    place(oil, (0.84, 0, 0), (0, 12, 0))
    tint(lathe([[0.03, 0.345], [0.03, 0.37], [0.024, 0.375], [0, 0.375]], (0.9, 0, 0.05), 14), "#c83c30", 0.4)
    tint(tube([(0.76, 0.35, -0.03), (0.78, 0.385, -0.02), (0.85, 0.385, 0.0), (0.87, 0.35, 0.0)], 0.008, 6, steps=2), "#c8a020", 0.35)


def steel(thing, rough=0.32):
    return tint(thing, "#c4c8ca", rough, 0.9)


@model("A cutting board with a knife and vegetables, a pan, a ladle and tongs, for a kitchen worktop", 0.7)
def mall_worktop_goods():
    board = finer(box([0.5, 0.024, 0.32], (0, 0, 0), round=0.006, steps=2), 1)
    place(tint(board, lambda p, n: mix("#efe9da", "#cfc4ac", step(0.45, 0.75, speck((p.x * 0.3, p.y, p.z * 3), 0.05))), 0.6), (-0.6, 0, 0), (0, -3, 0))
    # A knife: a flat blade with a riveted handle.
    blade = slab([(0, 0), (0.19, 0.002), (0.205, 0.012), (0.17, 0.04), (0.1, 0.048), (0, 0.048)], 0.002, round=0)
    place(steel(blade, 0.2), (-0.62, 0.0265, 0.11), (-90, 12, 0))
    grip = box([0.115, 0.026, 0.017], (0, 0, 0), round=0.006)
    place(tint(grip, "#1c1a1c", 0.45), (-0.675, 0.024, 0.102), (0, 12, 0))
    # An onion, half cut, some slices and spring onions.
    place(tint(ball([0.078, 0.07, 0.078], (0, 0.035, 0), 14, 9, change=lambda w: 1 + 0.25 * step(0.9, 1, w.y)), mottled("#c8843a", "#e4b070", 0.02), 0.35), (-0.76, 0.024, -0.08), (12, 0, 20))
    for i in range(4):
        ring = lathe([[0.0, 0.0], [0.031 - i * 0.002, 0.0], [0.032 - i * 0.002, 0.003], [0.024, 0.0045], [0.023, 0.0035], [0.014, 0.0045], [0.013, 0.0035], [0, 0.004]], sides=16)
        place(tint(ring, lambda p, n: "#c8a0b8" if math.hypot(p.x, p.z) > 0.03 - i * 0.002 else "#f6f0ea", 0.3), (-0.62 + i * 0.03, 0.025 + i * 0.002, -0.07 + i * 0.006), (0, 0, -12 if i else 0))
    for i in range(6):
        z = -0.02 + i * 0.011
        stalk = tube([(-0.72, 0.031 + 0.004 * (i % 2), z), (-0.6, 0.031, z + 0.004 * math.sin(i)), (-0.47, 0.031 + 0.003 * (i % 3), z + 0.012 * math.sin(i * 2)), (-0.4, 0.03, z + 0.025 * math.sin(i * 3))], [0.0055, 0.005, 0.0045, 0.002], 6, steps=2)
        tint(stalk, lambda p, n: mix("#f4f2e0", "#3f8a34", step(-0.69, -0.55, p.x)), 0.4)
    # A pan of stock.
    pan = lathe([[0, 0], [0.1, 0], [0.11, 0.008], [0.11, 0.135], [0.114, 0.138], [0.114, 0.142], [0.106, 0.14], [0.105, 0.012], [0, 0.01]], sides=28)
    place(steel(pan), (0.35, 0, -0.05))
    place(tint(lathe([[0.1055, 0.1], [0, 0.101]], sides=24), "#a85a20", 0.1), (0.35, 0, -0.05))
    handle = tube([(0.45, 0.11, -0.03), (0.52, 0.125, 0.0), (0.63, 0.135, 0.04)], [0.007, 0.009, 0.011], 8, steps=3)
    tint(handle, "#1e1e20", 0.45)
    # A pot of spoons.
    can_ = lathe([[0, 0], [0.066, 0], [0.07, 0.006], [0.072, 0.17], [0.069, 0.171], [0.066, 0.01], [0, 0.008]], sides=24)
    place(steel(can_), (0.76, 0, -0.08))
    for i, (kind, lean) in enumerate([("ladle", 14), ("wood", -12), ("wood", 5), ("whisk", -4), ("turner", 17)]):
        stick = tube([(0, 0.012, 0), (0, 0.27, 0)], 0.0045 if kind != "wood" else 0.006, 6, steps=1)
        items = [steel(stick) if kind != "wood" else tint(stick, "#c89a60", 0.8)]
        if kind == "ladle":
            items.append(steel(lathe([[0, 0], [0.025, 0.006], [0.036, 0.024], [0.034, 0.024], [0.023, 0.008], [0, 0.003]], (0, 0.265, 0.03), 14, (70, 0, 0))))
        elif kind == "wood":
            items.append(tint(ball([0.044, 0.07, 0.012], (0, 0.295, 0), 12, 7), "#c89a60", 0.8))
        elif kind == "whisk":
            for k in range(4):
                a = math.pi * k / 4
                items.append(steel(tube([(0, 0.25, 0), (0.026 * math.cos(a), 0.31, 0.026 * math.sin(a)), (0, 0.345, 0), (-0.026 * math.cos(a), 0.31, -0.026 * math.sin(a)), (0, 0.25, 0)], 0.0012, 4, steps=3)))
        else:
            items.append(steel(box([0.07, 0.09, 0.003], (0, 0.265, 0), round=0.001, steps=1)))
        for item in items:
            place(item, (0.76 + 0.03 * math.sin(i * 1.3), 0, -0.08 + 0.03 * math.cos(i * 1.3)), (lean, i * 71, lean / 2))
    for i in range(3):
        bottle(0.21 + 0.015 * i, (0.99 + i * 0.075, 0, -0.18 + 0.03 * (i % 2)), ["#4a1c10", "#c88818", "#b02818"][i], ["#c83c30", "#58884a", "#f0f0e8"][i], radius=0.031)


@model("Tins, bottles, jars, noodle packets and boxes for a kitchen wall shelf", 0.5)
def mall_shelf_goods():
    y = 0.031
    labels = ["#c83c30", "#3c98b8", "#58884a", "#e0a030"]
    for i in range(5):
        can(0.052, 0.118, (-1.0 + i * 0.112, y, 0.02 + 0.015 * math.sin(i * 4)), labels[i % 2], turn=i * 50)
        if i % 4 != 3:
            can(0.052, 0.118, (-0.99 + i * 0.112, y + 0.12, 0.02 + 0.012 * math.cos(i * 4)), labels[i % 2], turn=i * 77)
    for i in range(4):
        bottle([0.29, 0.26, 0.3, 0.27][i], (-0.4 + i * 0.085, y, 0.01 + 0.02 * (i % 2)), ["#3a1810", "#d0a020", "#48702c", "#a82818"][i], ["#c83c30", "#58884a", "#e8d8b0", "#f0f0e8"][i])
    for i in range(4):
        jar((0.0 + i * 0.128, y, 0.02), ["#c85028", "#6a8a34", "#e0b040", "#7a3050"][i], ["#c8a040", "#d8d8d8"][i % 2])
    for i in range(3):
        can(0.076, 0.18, (0.6 + i * 0.172, y, 0.0), ["#e0a030", "#58884a", "#c83c30"][i], turn=i * 90)
    y = 0.431
    carton([0.27, 0.18, 0.24], (-0.98, y, 0), 5, seed=1)
    carton([0.23, 0.15, 0.22], (-0.7, y, 0.01), -7, PALE, seed=2)
    for i in range(5): # Packets of noodles.
        packet = cushion([0.13, 0.036, 0.19], (0, 0, 0), 0.35, cuts=3)
        place(tint(packet, lambda p, n: ["#e8c040", "#c83c30"][i % 2] if abs(p.z) < 0.045 else "#f6ead0", 0.25), (-0.47 + 0.006 * (i % 3), y + i * 0.034, 0.01), (0, 4 * math.sin(i * 7), 0))
    for i in range(3):
        cups((-0.3 + i * 0.092, y, 0.02), 7 + i * 2, stripe="#c83c30")
    sack([0.2, 0.2, 0.16], (0.14, y, 0), 3, seed=6)
    carton([0.24, 0.2, 0.24], (0.43, y, 0), 4, KRAFT, seed=3)
    for i in range(2):
        bowls((0.68 + i * 0.185, y, 0.02), 5 + i * 2)
    jar((1.06, y, 0.0), "#e8dcc0", "#c83c30", 0.06, 0.18)


@model("Two stacks of plastic crates with onions, greens and bottles in the top ones", 0.7)
def mall_crates():
    crate((0, 0, 0), 6, "#c83c30", seed=1)
    crate((0, 0.305, 0), -4, "#3c98b8", seed=2)
    crate((0, 0.61, 0), 9, "#1f8a86", "greens", 3)
    crate((0.55, 0, 0), -10, "#c83c30", "", 4)
    crate((0.55, 0.305, 0), 3, "#3c98b8", "tomato", 5)


@model("Iron grates, knobs, a stockpot of broth, bamboo steamers and a wok, for the top of a stove", 0.7)
def mall_stove_goods():
    iron = lambda thing: tint(thing, "#26262a", 0.55)
    for x in (-0.5, 0, 0.5):
        for z in (-0.16, 0.17):
            iron(lathe([[0, 0.012], [0.035, 0.012], [0.045, 0.006], [0.05, 0]], (x, 0, z), 14))
            for k in range(4):
                bar = box([0.14, 0.012, 0.012], (0.095, 0.012, 0), round=0.003, steps=1)
                iron(place(bar, (x, 0, z), (0, 45 + 90 * k, 0)))
        frame = tube([(x - 0.215, 0.018, -0.33), (x + 0.215, 0.018, -0.33), (x + 0.215, 0.018, 0.34), (x - 0.215, 0.018, 0.34)], 0.007, 6, closed=True, steps=1)
        iron(frame)
    for i in range(6):
        knob = lathe([[0, 0], [0.024, 0], [0.024, 0.006], [0.018, 0.009], [0.016, 0.028], [0, 0.03]], sides=16)
        iron(place(knob, (-0.6 + i * 0.24, -0.1, 0.375), (90, 0, 0)))
        tint(box([0.004, 0.018, 0.002], (-0.6 + i * 0.24, -0.1, 0.4045), round=0), "#f0ece0", 0.5)
    # The stockpot, simmering.
    pot = lathe([[0, 0], [0.175, 0], [0.188, 0.01], [0.19, 0.285], [0.196, 0.29], [0.196, 0.296], [0.183, 0.294], [0.182, 0.02], [0, 0.015]], sides=36)
    place(steel(pot), (-0.5, 0.026, 0.05))
    broth = lathe([[0.183, 0.236], [0.1, 0.238], [0, 0.236]], sides=30)
    place(tint(broth, lambda p, n: mix("#a8622a", "#d89a48", step(0.45, 0.65, speck(p, 0.03))), 0.08), (-0.5, 0.026, 0.05))
    for i in range(9):
        a, r = i * 2.4, 0.045 + 0.014 * i
        bit = ball([0.03, 0.01, 0.022], (-0.5 + r * math.cos(a), 0.264, 0.05 + r * math.sin(a)), 8, 5, (0, i * 50, 0))
        tint(bit, ["#5a9a3a", "#e8dcc0", "#d87a2c"][i % 3], 0.4)
    for side in (-1, 1):
        steel(tube([(-0.5 + side * 0.19, 0.24, 0.0), (-0.5 + side * 0.235, 0.25, 0.01), (-0.5 + side * 0.235, 0.25, 0.09), (-0.5 + side * 0.19, 0.24, 0.1)], 0.007, 8, steps=3))
    spoon = tube([(-0.44, 0.24, 0.1), (-0.36, 0.4, 0.16), (-0.31, 0.5, 0.2)], [0.007, 0.006, 0.008], 8, steps=2)
    tint(spoon, "#b88850", 0.8)
    # Bamboo steamers: hoops, lashings and a woven lid.
    cane = mottled("#d8b070", "#b88848", 0.02)
    for i in range(3):
        y = 0.026 + i * 0.088
        side = lathe([[0.146, 0], [0.15, 0.001], [0.15, 0.026], [0.156, 0.027], [0.156, 0.052], [0.15, 0.053], [0.15, 0.078], [0.144, 0.078], [0.143, 0.0]], (0.05, y, 0), 32, sharp=30)
        tint(side, cane, 0.75)
        for k in range(3):
            tie = box([0.024, 0.05, 0.004], (0, 0.015, 0.1565), round=0.001, steps=1)
            tint(place(tie, (0.05, y, 0), (0, 40 + k * 120 + i * 25, 0)), "#8a5c28", 0.8)
    def lid(j, i):
        a = i * math.tau
        r = 0.154 * j
        weave = 0.0022 * math.sin(a * 24) * math.sin(j * 34)
        return (0.05 + r * math.cos(a), 0.29 + 0.05 * (1 - j * j) + weave - 0.0, r * math.sin(a))
    top = skin(9, 48, lid)
    top.data.flip_normals()
    tint(top, lambda p, n: mix("#c89850", "#e8c888", step(-0.0012, 0.0012, 0.0022 * math.sin(math.atan2(p.z, p.x - 0.05) * 24) * math.sin(math.hypot(p.x - 0.05, p.z) / 0.154 * 34))), 0.75)
    tint(lathe([[0.15, 0], [0.157, 0.001], [0.157, 0.026], [0.15, 0.027]], (0.05, 0.272, 0), 32), cane, 0.75)
    tint(tube([(0.025, 0.336, 0), (0.05, 0.362, 0), (0.075, 0.336, 0)], 0.006, 6, steps=3), "#8a5c28", 0.8)
    # The wok, with something in it.
    wok = lathe([[0, 0], [0.05, 0.002], [0.13, 0.045], [0.178, 0.105], [0.182, 0.107], [0.18, 0.111], [0.172, 0.106], [0.125, 0.052], [0.05, 0.012], [0, 0.01]], (0.55, 0.026, 0.1), 32)
    tint(wok, "#2a2a2c", 0.3, 0.6)
    tint(tube([(0.7, 0.115, 0.2), (0.77, 0.15, 0.25), (0.87, 0.175, 0.32)], [0.011, 0.013, 0.014], 9, steps=3), "#b88850", 0.8)
    for i, x, z, d in scatter(34, 0.095, 3):
        color = ["#e8d8a0", "#58963a", "#d86a28", "#c8a860", "#a8522c"][i % 5]
        bit = box([0.034, 0.007, 0.013], round=0.002, steps=1)
        tint(place(bit, (0.55 + x, 0.062 + 0.025 * d + 0.008 * (i % 3), 0.1 + z), (R(-25, 25), R(0, 360), R(-25, 25))), color, 0.35)
    ladle = tube([(0.5, 0.07, 0.06), (0.42, 0.18, -0.02), (0.36, 0.31, -0.08)], [0.005, 0.005, 0.007], 7, steps=2)
    steel(ladle)


@model("A string mop standing in a yellow bucket with a wringer", 0.75)
def mall_mop():
    pail = finer(box([0.32, 0.27, 0.27], (0, 0.04, 0), round=0.03, steps=2), 1)
    bend(pail, lambda x, y, z: [x * (0.86 + 0.5 * (y - 0.04)), y, z * (0.86 + 0.5 * (y - 0.04))])
    hollow = bend(box([0.32, 0.27, 0.27], (0, 0.055, 0), round=0.02, steps=1), lambda x, y, z: [x * (0.8 + 0.5 * (y - 0.04)), y, z * (0.8 + 0.5 * (y - 0.04))])
    cut(pail, hollow)
    yellow = lambda p, n: mix("#e8c030", "#b08a1c", 0.7 * step(0.5, 0.8, speck(p, 0.06)))
    tint(pail, yellow, 0.45)
    tint(box([0.27, 0.004, 0.22], (0, 0.19, 0), round=0), "#59625c", 0.06)
    rim = tube([(-0.165, 0.305, -0.135), (0.165, 0.305, -0.135), (0.165, 0.305, 0.135), (-0.165, 0.305, 0.135)], 0.009, 6, closed=True, steps=1)
    tint(rim, yellow, 0.45)
    for x in (-0.11, 0.11):
        for z in (-0.09, 0.09):
            tint(cylinder(0.022, 0.016, (x - 0.008, 0.022, z), 0.003, 12, (0, 0, -90)), "#2a2a2c", 0.6)
            tint(box([0.024, 0.02, 0.03], (x, 0.03, z), round=0.003, steps=1), "#8c8e90", 0.4)
    # The wringer hangs on one end.
    for z in (-0.11, 0.11):
        tint(slab([(0.02, 0.24), (0.16, 0.24), (0.18, 0.44), (0.0, 0.44)], 0.012, (0, 0, z), 0.003), yellow, 0.45)
    for k in range(6):
        tint(box([0.012, 0.17, 0.016], (0.02 + k * 0.001, 0.25, -0.08 + k * 0.032), round=0.003, steps=1, turn=(0, 0, 8)), yellow, 0.45)
    tint(box([0.012, 0.18, 0.2], (0.165, 0.25, 0), round=0.003, steps=1, turn=(0, 0, -7)), yellow, 0.45)
    lever = tube([(0.09, 0.42, 0.125), (0.15, 0.56, 0.13), (0.24, 0.64, 0.13)], 0.009, 8, steps=3)
    tint(lever, "#8c8e90", 0.4)
    tint(tube([(0.21, 0.615, 0.13), (0.27, 0.665, 0.13)], 0.014, 8, steps=1), "#c83c30", 0.5)
    # The mop leans out of it.
    foot, head = Vector((-0.05, 0.3, 0.0)), Vector((-0.33, 1.45, -0.1))
    tint(tube([tuple(foot), tuple(foot.lerp(head, 0.5)), tuple(head)], 0.012, 8, steps=1), mottled("#c89a5c", "#a87840", 0.05), 0.75)
    tint(cylinder(0.024, 0.07, tuple(foot - Vector((0, 0.03, 0))), 0.004, 12, (0, 0, 14)), "#c83c30", 0.5)
    for i in range(30):
        a, r = i * 2.4, 0.02 + 0.075 * math.sqrt(i / 30)
        x, z = r * math.cos(a), r * 0.9 * math.sin(a)
        strand = tube([(foot.x + x * 0.25, 0.32, z * 0.25), (foot.x + x * 0.8, 0.29, z * 0.8), (foot.x + x * 1.15, 0.235, z * 1.1), (foot.x + x * 1.1 + R(-0.01, 0.01), 0.17, z * 1.1)], 0.0085, 5, steps=2)
        tint(strand, mix("#d8d2c0", "#8c8676", R(0, 0.8)), 0.95)


if __name__ == "__main__":
    make()
