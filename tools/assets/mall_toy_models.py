"""Makes the mall's animals, seats, telephones, presents and shop goods.

    python3 tools/assets/mall_toy_models.py [NAME...]
"""
from mall_kit import *


def plushy(size, at, color, turn=(0, 0, 0), change=None, sides=16, rings=11, fuzz=0.0028, seed=0, second=None):
    """A stuffed part: an egg, slightly lumpy, in short pile."""
    thing = ball(size, (0, 0, 0), sides, rings, change=change)
    rough_up(thing, fuzz, 0.018, seed)
    dark = mix(color, "#2a1820", 0.3)
    tint(thing, second or (lambda p, n: mix(dark, mix(color, "#ffffff", 0.12), step(0.2, 0.75, speck(p, 0.008, seed)) * 0.55 + 0.45)), 1.0)
    return place(thing, at, turn)


def seam(path, color, thick=0.0011):
    return tint(tube(path, thick, 4, steps=3, caps=False), color, 0.9)


def button_eyes(y, z, apart, size=0.017, shine=True):
    out = []
    for side in (-1, 1):
        out.append(tint(ball([size, size, size * 0.6], (side * apart, y, z), 10, 7, (-8, side * 26, 0)), "#141218", 0.08))
        if shine:
            out.append(tint(ball(size * 0.22, (side * apart + size * 0.12 + side * 0.001, y + size * 0.22, z + size * 0.27), 5, 4), "#ffffff", 0.3))
    return out


def body(fur, belly, seed=0):
    pear = lambda w: 1 + 0.12 * max(0, -w.y) - 0.13 * max(0, w.y)
    trunk = plushy([0.17, 0.2, 0.15], (0, 0.098, 0), fur, change=pear, sides=18, rings=12, seed=seed)
    out = [trunk, plushy([0.118, 0.135, 0.062], (0, 0.09, 0.05), belly, change=pear, seed=seed + 1)]
    stitch = mix(fur, "#201018", 0.55)
    out.append(seam([(0, 0.163, 0.066), (0, 0.13, 0.0795), (0, 0.09, 0.0835), (0, 0.045, 0.0765)], mix(belly, "#402028", 0.35)))
    for side in (-1, 1):
        out.append(plushy([0.074, 0.068, 0.125], (side * 0.062, 0.035, 0.072), fur, (0, side * 18, 0), lambda w: 1 + 0.12 * w.z, 14, 9, seed=seed + 2))
        out.append(plushy([0.052, 0.05, 0.012], (side * 0.0805, 0.037, 0.1305), belly, (0, side * 18, 0), None, 12, 6, 0.001, seed + 3))
        out.append(plushy([0.052, 0.118, 0.057], (side * 0.09, 0.122, 0.022), fur, (-28, 0, side * 34), lambda w: 1 + 0.1 * -w.y, 12, 9, seed=seed + 4))
        out.append(seam([(side * 0.083, 0.045, 0.14), (side * 0.0825, 0.055, 0.136)], stitch))
    return out


def bear():
    fur, pale = "#9c5f36", "#e8c494"
    out = body(fur, pale, 1)
    out.append(plushy([0.158, 0.142, 0.142], (0, 0.228, 0.008), fur, change=lambda w: 1 + 0.06 * max(0, -w.y), sides=18, rings=12, seed=5))
    out.append(plushy([0.076, 0.058, 0.056], (0, 0.207, 0.073), pale, seed=6, sides=14, rings=9))
    out.append(tint(ball([0.028, 0.019, 0.016], (0, 0.222, 0.099), 10, 7, change=lambda w: 1 - 0.25 * max(0, -w.y)), "#201418", 0.35))
    out += [seam([(0, 0.213, 0.1025), (0, 0.202, 0.102)], "#201418", 0.0013), seam([(-0.017, 0.198, 0.0945), (-0.008, 0.193, 0.099), (0, 0.201, 0.102), (0.008, 0.193, 0.099), (0.017, 0.198, 0.0945)], "#201418", 0.0013)]
    out.append(seam([(0, 0.297, 0.02), (0, 0.283, 0.052), (0, 0.255, 0.074)], mix(fur, "#201018", 0.5)))
    for side in (-1, 1):
        dish = lambda w: 1 - 0.2 * max(0, w.z)
        out.append(plushy([0.06, 0.06, 0.028], (side * 0.064, 0.287, 0.0), fur, (0, side * 14, 0), dish, 14, 8, 0.002, 7))
        out.append(plushy([0.038, 0.038, 0.01], (side * 0.0655, 0.286, 0.0115), pale, (0, side * 14, 0), None, 10, 6, 0.001, 8))
    # A ribbon tied in a bow.
    out.append(tint(place(lathe([[0.053, -0.006], [0.062, 0], [0.053, 0.006]], sides=20), (0, 0.166, 0.003), (8, 0, 0)), "#c8342c", 0.6))
    out += bow_at((0, 0.16, 0.0755), 0.045, "#d8443c")
    return out


def bow_at(at, wide, color, tails=True, turn=(0, 0, 0), rough=0.55):
    """Two loops, a knot and two tails, facing +z."""
    out = []
    for side in (-1, 1):
        def loop(j, i):
            a = j * math.tau
            r = (i - 0.5)
            x = wide * 0.5 * (1 - math.cos(a)) * 0.92
            y = wide * 0.27 * math.sin(a) * (1 - 0.35 * math.cos(a))
            pinch = 0.35 + 0.65 * math.sin(a / 2)
            return (side * x, y + 0.12 * wide * math.sin(a / 2), r * wide * 0.42 * pinch + 0.05 * wide)
        band = skin(13, 2, loop, False)
        out.append(band)
        if tails:
            strip = skin(6, 2, lambda j, i: (side * (0.04 + 0.42 * j) * wide + (i - 0.5) * wide * (0.12 + 0.24 * j) , -wide * 0.72 * j + abs(i - 0.5) * 2 * wide * 0.0 - (wide * 0.12 * (1 - abs(i - 0.5) * 2) * -1 if j == 1 else 0), wide * (0.05 + 0.06 * math.sin(j * 6))), False)
            out.append(strip)
    for sheet in out:
        solid = sheet.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = max(0.0006, wide * 0.02)
        solid.offset = 0
        apply(sheet)
        sheet["smooth"] = 70
    out.append(cushion([wide * 0.24, wide * 0.26, wide * 0.24], (0, -wide * 0.11, wide * 0.05), 0.6, cuts=2))
    shade = mix(color, "#000000", 0.28)
    for thing in out:
        tint(thing, (lambda p, n: mix(shade, color, step(-0.6, 0.5, n.y + n.z * 0.4))) if color != "#ffffff" else "#ffffff", rough)
        place(thing, at, turn)
    return out


def rabbit():
    fur, pale = "#ecd4da", "#fff8f2"
    out = body(fur, pale, 11)
    out.append(plushy([0.138, 0.134, 0.13], (0, 0.224, 0.01), fur, change=lambda w: 1 + 0.07 * max(0, -w.y), sides=18, rings=12, seed=12))
    for side in (-1, 1):
        def ear(size, z, color, seed):
            thing = plushy(size, (0, 0.075, z), color, (0, 0, 0), lambda w: 1 - 0.18 * max(0, w.y), 12, 10, 0.0015, seed)
            bend(thing, lambda x, y, zz: [x + (0.35 * y * y * side * 2.0 if side > 0 else 0), y - (0.6 * max(0, y - 0.09) if side > 0 else 0), zz + 1.6 * max(0, y - 0.09) * (1 if side > 0 else 0)])
            return place(thing, (side * 0.032, 0.275, -0.005), (-6, 0, -side * 11))
        out += [ear([0.046, 0.16, 0.024], 0, fur, 13), ear([0.026, 0.125, 0.012], 0.0085, "#e594ae", 14)]
        out.append(plushy([0.048, 0.037, 0.034], (side * 0.018, 0.2, 0.067), pale, (0, 0, 0), None, 12, 8, 0.0015, 15))
        for k in range(3):
            out.append(tint(tube([(side * 0.028, 0.203 - k * 0.005, 0.078), (side * 0.058, 0.208 - k * 0.011, 0.079)], 0.0006, 3, steps=1), "#ffffff", 0.6))
    out.append(tint(ball([0.018, 0.013, 0.012], (0, 0.218, 0.081), 8, 6), "#e0608c", 0.4))
    out.append(plushy([0.062, 0.062, 0.05], (0, 0.055, -0.083), pale, fuzz=0.006, seed=16, sides=12, rings=8))
    return out + button_eyes(0.242, 0.065, 0.036)


def penguin():
    navy, white, gold = "#2c3a5c", "#fbf6ea", "#eea030"
    shape = lambda w: 1 + 0.12 * max(0, -w.y) - 0.1 * max(0, w.y)
    out = [plushy([0.18, 0.28, 0.165], (0, 0.143, 0), navy, change=shape, sides=20, rings=14, seed=21)]
    out.append(plushy([0.14, 0.2, 0.07], (0, 0.108, 0.053), white, change=shape, seed=22, sides=18, rings=12))
    for side in (-1, 1):
        out.append(plushy([0.066, 0.078, 0.04], (side * 0.025, 0.228, 0.0535), white, (-14, side * 14, 0), None, 14, 9, 0.0015, 23))
        out.append(plushy([0.028, 0.14, 0.074], (side * 0.093, 0.138, 0.0), navy, (0, 0, side * 20), lambda w: 1 - 0.2 * max(0, -w.y), 10, 10, 0.002, 24))
        foot = plushy([0.072, 0.024, 0.094], (0, 0, 0), gold, (0, 0, 0), lambda w: 1 + 0.1 * abs(math.sin(math.atan2(w.x, w.z) * 3.0)) * max(0, w.z), 18, 7, 0.0008, 25)
        out.append(place(foot, (side * 0.046, 0.012, 0.052), (0, side * 14, 0)))
    beak = lathe([[0, 0.044], [0.006, 0.036], [0.017, 0.012], [0.02, 0], [0, -0.004]][::-1], sides=12, sharp=80)
    bend(beak, lambda x, y, z: [x * 1.15, y, z * 0.7])
    out.append(tint(place(beak, (0, 0.212, 0.068), (96, 0, 0)), gold, 0.85))
    out.append(seam([(-0.02, 0.2115, 0.075), (-0.008, 0.2105, 0.1), (0, 0.21, 0.1125), (0.008, 0.2105, 0.1), (0.02, 0.2115, 0.075)], "#8a5010", 0.0008))
    # A long knitted scarf.
    wool = lambda p, n: "#d8443c" if math.sin(p.y * 330 + p.x * 160) > -0.3 else "#a82c28"
    out.append(tint(tube([(0.085 * math.sin(math.tau * i / 14), 0.171 - 0.007 * math.cos(math.tau * i / 14), 0.0 + 0.08 * math.cos(math.tau * i / 14)) for i in range(14)], 0.0125, 8, closed=True, steps=2), wool, 1.0))
    tail = finer(cushion([0.03, 0.082, 0.011], (0, 0, 0), 0.2, cuts=2), 1)
    out.append(place(tint(tail, wool, 1.0), (0.037, 0.083, 0.0855), (-7, 14, 7)))
    for k in range(4):
        out.append(tint(tube([(0.0245 + k * 0.007, 0.084, 0.086), (0.0225 + k * 0.007, 0.071, 0.0865)], 0.0014, 4, steps=1), "#e8c8a0", 1.0))
    return out + button_eyes(0.236, 0.0735, 0.025, 0.016)


def yeti():
    fur, face = "#d4e6f2", "#6aa6c8"
    out = body(fur, "#ffffff", 31)
    out.append(plushy([0.182, 0.168, 0.152], (0, 0.222, 0.0), fur, sides=20, rings=13, seed=32, fuzz=0.005))
    out.append(plushy([0.12, 0.092, 0.05], (0, 0.213, 0.06), face, seed=33, sides=16, rings=9, fuzz=0.0012))
    out.append(plushy([0.03, 0.022, 0.022], (0, 0.214, 0.086), mix(face, "#28506c", 0.45), sides=10, rings=7, fuzz=0.0005))
    out.append(tint(tube([(-0.024, 0.198, 0.0815), (0, 0.192, 0.0855), (0.024, 0.198, 0.0815)], 0.0022, 6, steps=4), "#2a2030", 0.6))
    for side in (-1, 1):
        out.append(tint(lathe([[0, -0.012], [0.0045, 0], [0, 0.001]], (side * 0.013, 0.1955, 0.0855), 8), "#ffffff", 0.5))
        horn = tube([(side * 0.06, 0.282, 0.002), (side * 0.078, 0.306, 0.004), (side * 0.076, 0.332, 0.008)], [0.0145, 0.0105, 0.002], 10, steps=4)
        out.append(tint(horn, lambda p, n: mix("#b8945c", "#f0dcb0", step(0.288, 0.325, p.y) * 0.7 + 0.3 * (math.sin(p.y * 900) > 0)), 0.7))
    # Shaggy locks round the face and on top.
    for i in range(34):
        if i < 24:
            a = math.tau * i / 24
            root, way = Vector((0.063 * math.sin(a), 0.215 + 0.05 * math.cos(a), 0.062)), Vector((math.sin(a) * 0.8, math.cos(a) * 0.75 - 0.15, 0.55))
        else:
            k = i - 24
            root, way = Vector(((k - 4.5) * 0.013, 0.297 - 0.0011 * (k - 4.5) ** 2, 0.012 + 0.008 * (k % 2))), Vector(((k - 4.5) * 0.14, 1, 0.35))
        way = way.normalized() * 0.03
        lock = tube([tuple(root - way * 0.2), tuple(root + way * 0.6), tuple(root + way + Vector((0, -0.007, 0.003)))], [0.0085, 0.006, 0.0008], 6, steps=2, caps=False)
        out.append(tint(lock, mix("#f6fbff", "#b8d0e2", R(0, 0.75)), 1.0))
    return out + button_eyes(0.232, 0.0795, 0.027)


def octopus():
    skin_, pale = "#dc7252", "#f6bca2"
    out = [plushy([0.182, 0.2, 0.172], (0, 0.182, 0), skin_, change=lambda w: 1 - 0.1 * max(0, -w.y) + 0.03 * math.cos(6 * math.atan2(w.x, w.z)) * max(0, 0.6 - w.y), sides=24, rings=14, seed=41)]
    for n in range(8):
        a = math.tau * (n + 0.5) / 8
        way, across = Vector((math.sin(a), 0, math.cos(a))), Vector((math.cos(a), 0, -math.sin(a)))
        curl = 0.02 * (1 if n % 2 else -1)
        path = [way * 0.045 + Vector((0, 0.105, 0)), way * 0.088 + Vector((0, 0.045, 0)), way * 0.125 + across * curl * 0.4 + Vector((0, 0.019, 0)), way * 0.152 + across * curl * 1.3 + Vector((0, 0.03, 0)), way * 0.15 + across * curl * 2.1 + Vector((0, 0.054, 0))]
        arm = tube([tuple(p) for p in path], [0.03, 0.025, 0.02, 0.016, 0.012], 10, steps=4)
        rough_up(arm, 0.0015, 0.015, n)
        out.append(tint(arm, lambda p, nn: mix(mix(skin_, "#4a1c18", 0.25 * speck(p, 0.008)), pale, step(0.35, 0.8, -nn.y)), 1.0))
        out.append(plushy([0.025, 0.025, 0.025], tuple(path[-1]), skin_, sides=9, rings=6, fuzz=0.0008))
    for side in (-1, 1):
        out.append(tint(ball([0.05, 0.056, 0.022], (side * 0.034, 0.192, 0.0755), 16, 9, (-4, side * 22, 0)), "#fffaf2", 0.9))
        out.append(tint(ball([0.024, 0.029, 0.012], (side * 0.034, 0.189, 0.0845), 12, 7, (-2, side * 22, 0)), "#141218", 0.08))
        out.append(tint(ball(0.006, (side * 0.034 + 0.005, 0.197, 0.0905), 6, 4), "#ffffff", 0.3))
    out.append(seam([(-0.018, 0.153, 0.0785), (0, 0.146, 0.0805), (0.018, 0.153, 0.0785)], "#6a2420", 0.0016))
    for n in range(7):
        out.append(plushy([0.03 - 0.002 * n, 0.008, 0.03 - 0.002 * n], (math.sin(n * 2.4) * 0.05, 0.27 - 0.0065 * (n % 2), math.cos(n * 2.4) * 0.043), pale, (math.cos(n * 2.4) * 28, 0, -math.sin(n * 2.4) * 28), None, 10, 5, 0.0004))
    return out


def pig():
    pink, pale = "#eb9cac", "#f8c8ce"
    out = body(pink, pale, 51)
    out.append(plushy([0.164, 0.15, 0.145], (0, 0.223, 0.008), pink, change=lambda w: 1 + 0.08 * max(0, -w.y), sides=18, rings=12, seed=52))
    snout = lathe([[0.024, 0], [0.03, 0.012], [0.031, 0.024], [0.027, 0.029], [0.022, 0.0275], [0, 0.0265]], sides=16, sharp=80)
    bend(snout, lambda x, y, z: [x * 1.12, y, z * 0.9])
    out.append(tint(place(snout, (0, 0.209, 0.0705), (92, 0, 0)), pale, 1.0))
    for side in (-1, 1):
        out.append(tint(ball([0.009, 0.014, 0.005], (side * 0.0105, 0.209, 0.0975), 8, 5), "#a04c60", 0.9))
        def flap(j, i):
            w = 0.031 * (1 - j) ** 0.75
            return ((i - 0.5) * 2 * w + side * 0.012 * j, 0.052 * j - 0.03 * max(0, j - 0.55), 0.01 * math.cos((i - 0.5) * 3) + 0.075 * max(0, j - 0.5) ** 1.3)
        ear = skin(6, 5, flap, False)
        solid = ear.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.007
        apply(ear)
        ear["smooth"] = 80
        out.append(tint(place(ear, (side * 0.05, 0.272, 0.012), (16, side * 12, -side * 16)), lambda p, n: mix(pink, "#d8788e", step(0, 0.7, n.z)), 1.0))
    out.append(seam([(-0.022, 0.182, 0.081), (0, 0.176, 0.0845), (0.022, 0.182, 0.081)], "#a04c60", 0.0013))
    tail = [(0.011 * math.cos(k * 1.1), 0.066 + 0.011 * math.sin(k * 1.1), -0.074 - k * 0.0038) for k in range(11)]
    out.append(tint(tube(tail, 0.0048, 6, steps=2), pink, 1.0))
    return out + button_eyes(0.243, 0.0725, 0.037)


@model("Six plush animals: bear, rabbit, penguin, yeti, octopus and pig", 0.68)
def mall_plush():
    return {"bear": bear() + button_eyes(0.246, 0.0705, 0.035), "rabbit": rabbit(), "penguin": penguin(), "yeti": yeti(), "octopus": octopus(), "pig": pig()}


# --- Seats

def beanbag(color, seed):
    """A slumped sack with a seat pressed into it, in six panels."""
    def at(j, i):
        a = i * math.tau
        t = j
        r = 0.47 * (math.sin(math.pi * (0.04 + 0.955 * t ** 0.8)) ** 0.55)
        y = 0.0 + 0.66 * t ** 1.15
        z = r * math.cos(a) - 0.17 * step(0.35, 1, t)
        x = r * math.sin(a)
        front = step(-0.15, 0.3, z)
        y -= 0.3 * front * step(0.3, 1.0, t) * t # The seat.
        y += 0.03 * step(0.5, 1, t) * (1 - front)
        panel = abs(math.sin(a * 3))
        pull = 1 - 0.035 * (1 - panel) ** 3
        fold = 0.012 * math.sin(a * 11 + seed + t * 9) * step(0.0, 0.25, t) * step(0.9, 0.5, t)
        return (x * (pull + fold), max(0, y + 0.02 * noise.noise(Vector((x, y, z)) * 5 + Vector((seed, 0, 0)))), z * (pull + fold))
    sack = skin(16, 36, at)
    dark = mix(color, "#000000", 0.42)
    tint(sack, lambda p, n: mix(dark, color, 0.55 + 0.45 * step(0.25, 0.7, speck(p, 0.05, seed))), 0.75)
    out = [sack]
    for k in range(6):
        i = k / 6
        line = [Vector(at(j / 14, i)) for j in range(1, 14)]
        middle = Vector((0, 0.25, -0.05))
        out.append(tint(tube([tuple(p + (p - middle).normalized() * 0.001) for p in line], 0.0045, 5, steps=1, caps=False), dark, 0.8))
    top = Vector(at(1.0, 0))
    out.append(tint(cushion([0.13, 0.026, 0.13], (0, top.y - 0.012, top.z - 0.0), 0.8, cuts=3), color, 0.75))
    out.append(tint(tube([(-0.05, top.y + 0.006, top.z - 0.02), (0, top.y + 0.045, top.z - 0.035), (0.05, top.y + 0.006, top.z - 0.02)], 0.008, 6, steps=3), dark, 0.8))
    return out


@model("Beanbags in four colors", 0.75)
def mall_beanbag():
    return {name: beanbag(color, seed) for seed, (name, color) in enumerate({"Pink": "#d86c9c", "Teal": "#1f8a86", "Violet": "#5638a8", "Rose": "#c84a78"}.items())}


def shell(color, scale=1.0):
    """A molded plastic seat and back in one piece, open at the lower back, on the origin at seat height."""
    def at(j, i):
        x = (i - 0.5) * 2
        if j < 0.5:
            t = j / 0.5 # From the front edge to the crease.
            z, y = 0.215 - 0.375 * t, 0.012 - 0.018 * math.sin(math.pi * t) - 0.022 * step(0.35, 0, t) * 1.4
            wide = (0.205 + 0.012 * math.sin(math.pi * t)) * (1 - 0.16 * step(0.16, 0.0, t) * abs(x) ** 3)
            z -= 0.03 * step(0.14, 0.0, t) * abs(x) ** 4
            y += 0.03 * abs(x) ** 3 * (0.3 + t)
            z += 0.045 * abs(x) ** 2.4 * step(0.6, 1.0, t)
        else:
            t = 1 - (1 - (j - 0.5) / 0.5) ** 1.6 # Closer together near the top, where the corners turn.
            z, y = -0.16 - 0.055 * math.sin(math.pi / 2 * min(1, t * 2.2)) - 0.045 * t, 0.012 + 0.4 * t ** 1.05
            down = max(0.0, 1 - (0.412 - y) / 0.095)
            wide = 0.212 - 0.004 * t - 0.095 * (1 - math.sqrt(max(0, 1 - down * down)))
            y += 0.012 * (1 - x * x) * step(0.6, 1.0, t)
            z += 0.045 * abs(x) ** 2.4 * (wide / 0.21)
            y += 0.039 * abs(x) ** 3 * step(0.3, 0.0, t)
        return (x * wide * scale, y * scale, z * scale)
    sheet = skin(26, 14, at, False)
    solid = sheet.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.007
    solid.offset = 0
    apply(sheet)
    sheet["smooth"] = 60
    return [tint(sheet, mottled(color, mix(color, "#000000", 0.035), 0.12), 0.38)]


def legs(height, scale=1.0):
    out = []
    for side in (-1, 1):
        path = [(side * 0.215, 0.012, 0.21), (side * 0.165, height - 0.035, 0.15), (side * 0.16, height - 0.012, 0.12), (side * 0.16, height - 0.012, -0.1), (side * 0.165, height - 0.035, -0.13), (side * 0.215, 0.012, -0.21)]
        out.append(tint(tube([(x * scale, y, z * scale) for x, y, z in path], 0.0095, 8, steps=1), "#c4c8ca", 0.25, 0.9))
        for z in (-0.21, 0.21):
            out.append(tint(lathe([[0.0, 0], [0.013, 0.0], [0.014, 0.016], [0.0105, 0.022]], (side * 0.215 * scale, 0, z * scale), 10), "#1c1c1e", 0.7))
    for z in (-0.09, 0.11):
        out.append(tint(tube([(-0.16 * scale, height - 0.013, z * scale), (0.16 * scale, height - 0.013, z * scale)], 0.008, 6, steps=1), "#c4c8ca", 0.25, 0.9))
    return out


@model("A molded plastic chair on steel legs, 0.46 m high at the seat, in four colors")
def mall_shell_chair():
    colors = {"Pink": "#d86c9c", "Teal": "#1f8a86", "Red": "#d04030", "Yellow": "#f0b040"}
    parts = {}
    for name, color in colors.items():
        parts[name] = [place(thing, (0, 0.452, 0)) for thing in shell(color)]
    parts["Legs"] = legs(0.455)
    return parts


def small_chair(color):
    """A child's wooden chair, painted, with a heart cut in its back."""
    wood = "#ecd2a8"
    out = []
    for x in (-0.13, 0.13):
        out.append(tint(tube([(x * 1.12, 0, 0.14), (x, 0.3, 0.115)], [0.013, 0.0165], 9, steps=1), wood, 0.55))
        out.append(tint(tube([(x * 1.12, 0, -0.155), (x, 0.3, -0.135), (x, 0.48, -0.15), (x * 0.98, 0.635, -0.178)], [0.013, 0.0165, 0.015, 0.011], 9, steps=2), wood, 0.55))
        out.append(tint(tube([(x * 1.07, 0.13, 0.13), (x * 1.07, 0.13, -0.146)], 0.0085, 7, steps=1), wood, 0.55))
        out.append(tint(ball(0.027, (x * 0.98, 0.642, -0.179), 10, 7), color, 0.4))
    out.append(tint(tube([(-0.139, 0.1, 0.13), (0.139, 0.1, 0.13)], 0.0085, 7, steps=1), wood, 0.55))
    seat = box([0.35, 0.024, 0.33], (0, 0.3, 0), round=0.011, steps=2)
    out.append(tint(seat, color, 0.4))
    hearts = [(0.034 * 16 * math.sin(a) ** 3 / 16, 0.034 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 16) for a in (math.tau * i / 20 for i in range(20))][::-1]
    back = slab([(-0.135, 0), (0.135, 0), (0.135, 0.1), (0.09, 0.125), (0, 0.135), (-0.09, 0.125), (-0.135, 0.1)], 0.014, round=0)
    cut(back, slab(hearts, 0.05, (0, 0.065, 0), round=0))
    soften(back, 0.003, 1, 40)
    out.append(tint(place(back, (0, 0.475, -0.163), (-10, 0, 0)), color, 0.4))
    return out


@model("A child's painted chair in two colors", 0.75)
def mall_small_chair():
    return {"Pink": small_chair("#d86c9c"), "Teal": small_chair("#1f8a86")}


@model("A folding beach chair with a striped canvas sling", 0.75)
def mall_deckchair():
    beech = mottled("#c89858", "#a87a40", 0.06)
    for x in (-0.275, 0.275):
        tint(box([0.026, 1.115, 0.042], (0, 0, 0), round=0.006, steps=1), beech, 0.6)
        place(list(bpy.context.scene.objects)[-1], (x, 0.01, 0.42), (-56, 0, 0))
    for x in (-0.243, 0.243):
        tint(box([0.024, 0.86, 0.036], (0, 0, 0), round=0.006, steps=1), beech, 0.6)
        place(list(bpy.context.scene.objects)[-1], (x, 0.01, -0.4), (64, 0, 0))
    rail = lambda y, z, wide=0.55: tint(tube([(-wide / 2, y, z), (wide / 2, y, z)], 0.013, 8, steps=1), beech, 0.6)
    top, front = (0.615, -0.485), (0.375, 0.355)
    rail(*top)
    rail(*front, 0.5)
    rail(0.03, 0.37)
    rail(0.03, -0.36, 0.5)
    for x in (-0.259, 0.259):
        tint(cylinder(0.011, 0.054, (x + 0.027, 0.285, -0.0), 0.002, 10, (0, 0, 90)), "#9a9ca0", 0.4, 0.8)
    def at(j, i):
        x = (i - 0.5) * 0.47
        z, y = front[1] + (top[1] - front[1]) * j, front[0] + (top[0] - front[0]) * j
        sag = 0.155 * math.sin(math.pi * j ** 0.8) + 0.01 * math.cos((i - 0.5) * 3) * math.sin(math.pi * j)
        return (x * (1 - 0.05 * math.sin(math.pi * j)), y - sag + 0.014, z)
    sling = skin(22, 14, at, False)
    solid = sling.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.003
    solid.offset = 0
    apply(sling)
    sling["smooth"] = 80
    tint(sling, lambda p, n: "#d86c9c" if int((p.x + 0.235) / 0.47 * 7 * 0.9999 + 20) % 2 == 0 else "#f6ead8", 0.9)
    for y, z in (top, front):
        hem = tube([(-0.233, y, z), (0.233, y, z)], 0.0175, 10, steps=1)
        tint(hem, "#d86c9c", 0.9)


# --- Telephones

def handset(color, long=0.19, rough=0.3):
    """Lies along x, its cups down, over the origin."""
    h = long / 2
    bar = tube([(-h * 0.86, 0.0, 0), (-h * 0.55, 0.019, 0), (0, 0.024, 0), (h * 0.55, 0.019, 0), (h * 0.86, 0.0, 0)], [0.016, 0.0125, 0.0115, 0.0125, 0.016], 12, steps=3)
    out = [tint(bend(bar, lambda x, y, z: [x, y, z * 1.25]), color, rough)]
    for side in (-1, 1):
        cup = lathe([[0, -0.03], [0.02, -0.0295], [0.0265, -0.025], [0.0275, -0.014], [0.0235, -0.002], [0.014, 0.008], [0, 0.011]], (0, 0, 0), 18, sharp=70)
        out.append(tint(place(cup, (side * h * 0.86, 0, 0), (0, 0, side * 8)), color, rough))
        face = lathe([[0.0, 0.0], [0.017, 0.0], [0.0185, -0.0012]][::-1], sides=16)
        out.append(tint(place(face, (side * h * 0.86 + side * 0.004, -0.0315, 0), (0, 0, side * 8)), mix(color, "#000000", 0.35), 0.5))
    return out


def phone_body(color, dial, wide=0.21, deep=0.2, rough=0.3):
    """A desk telephone, its front to +z. The cradle runs along x at the back."""
    side_of = [(-0.095, 0.0), (0.105, 0.0), (0.107, 0.012), (0.075, 0.032), (0.0, 0.066), (-0.03, 0.08), (-0.075, 0.08), (-0.094, 0.066), (-0.1, 0.012)]
    block = slab([(z, y) for z, y in side_of], wide, round=0.009, steps=2)
    place(block, (0, 0.004, 0), (0, -90, 0))
    out = [tint(block, color, rough)]
    for side in (-1, 1): # The cradle's horns.
        for z in (-0.082, -0.022):
            out.append(tint(box([0.03, 0.028, 0.012], (side * wide * 0.36, 0.078, z), round=0.004, steps=1), color, rough))
        out.append(tint(lathe([[0, 0], [0.006, 0], [0.006, 0.012], [0, 0.013]], (side * wide * 0.36, 0.082, -0.052), 8), "#d8dadc", 0.3))
        for z in (-0.07, 0.075):
            out.append(tint(cylinder(0.008, 0.005, (side * wide * 0.4, 0, z), 0.001, 8), "#1c1c1e", 0.8))
    if dial:
        wheel = [tint(lathe([[0, 0.002], [0.012, 0.002], [0.05, 0.0], [0.052, 0.003], [0.049, 0.0045], [0, 0.0045]], sides=26), "#f4ead8", 0.4)]
        plate = lathe([[0.017, 0.0055], [0.046, 0.0055], [0.047, 0.007], [0.045, 0.0085], [0.018, 0.0085], [0.016, 0.007]], sides=30, sharp=40)
        wheel.append(tint(plate, color, 0.25))
        for i in range(10):
            a = math.radians(60 - i * 29)
            wheel.append(tint(lathe([[0, 0.0089], [0.0052, 0.0089], [0.0062, 0.0086]][::-1], (0.0325 * math.cos(a), 0, -0.0325 * math.sin(a)), 10), "#f4ead8", 0.5))
        wheel.append(tint(lathe([[0, 0.011], [0.015, 0.0105], [0.016, 0.006]][::-1], sides=18), "#f4ead8", 0.4))
        wheel.append(tint(tube([(0.034, 0.0095, 0.034), (0.04, 0.0135, 0.04), (0.046, 0.007, 0.046)], 0.0016, 5, steps=2), "#c4c8ca", 0.3))
        for thing in wheel:
            out.append(place(thing, (0, 0.0468, 0.047), (24.5, 0, 0)))
    else:
        for i in range(12):
            key = box([0.0185, 0.007, 0.0125], (0, 0, 0), round=0.0022, steps=1)
            place(key, ((i % 3 - 1) * 0.0265 + 0.03, 0, (i // 3 - 1.5) * 0.0185))
            out.append(tint(place(key, (0, 0.0445, 0.052), (25, 0, 0)), "#f4ecd8", 0.45))
        card = box([0.052, 0.002, 0.075], (-0.055, 0, 0), round=0.001, steps=1)
        out.append(tint(place(card, (0, 0.0468, 0.052), (25, 0, 0)), "#f8f4ea", 0.6))
        for row in range(5):
            line = box([0.04, 0.0006, 0.002], (-0.055, 0.0021, (row - 2) * 0.013), round=0)
            out.append(tint(place(line, (0, 0.0468, 0.052), (25, 0, 0)), "#5a5450", 0.7))
    return out


def cord(points, color, turns=26, radius=0.0062):
    """A coiled cord along a path."""
    path = [Vector(p) for p in points]
    line = []
    n = turns * 6
    for i in range(n + 1):
        t = i / n * (len(path) - 1)
        k = min(int(t), len(path) - 2)
        p = path[k].lerp(path[k + 1], t - k)
        a = i / 6 * math.tau
        line.append((p.x + radius * 0.55 * math.sin(a), max(0.002, p.y + radius * (1 + math.cos(a)) * 0.8), p.z + radius * math.cos(a) * 0.6))
    return tint(tube(line, 0.0017, 4, steps=1), mix(color, "#000000", 0.15), 0.4)


@model("Desk telephones: a pink one with a dial, and three with buttons", 0.7)
def mall_phone():
    parts = {}
    for name, color, dial in [("Dial", "#d86c9c", True), ("Peach", "#e2bda4", False), ("Teal", "#1f8a86", False), ("Pink", "#d86c9c", False)]:
        whole = phone_body(color, dial)
        whole.append(cord([(-0.1, 0.012, -0.06), (-0.135, 0.0, -0.03), (-0.14, 0.0, 0.04), (-0.118, 0.0, 0.075), (-0.1, 0.012, 0.05)], color))
        parts[name] = whole
        parts[name + "Receiver"] = handset(color)
    return parts


# --- Things in the shops

@model("A gold beckoning cat, with its arm apart", 0.8)
def mall_lucky_cat():
    gold = lambda p, n: mix("#b8841c", "#f0c850", step(-0.8, 0.6, n.y + 0.3 * n.z))
    def g(thing):
        return tint(thing, gold, 0.24, 0.55)
    trunk = lathe([[0, 0], [0.05, 0], [0.062, 0.006], [0.071, 0.03], [0.068, 0.06], [0.056, 0.092], [0.04, 0.12], [0.03, 0.132], [0, 0.136]], sides=26, sharp=80)
    out = [g(trunk)]
    out.append(g(ball([0.12, 0.104, 0.108], (0, 0.168, 0), 22, 14, change=lambda w: 1 + 0.07 * max(0, -w.y) * (abs(w.x) + 0.3))))
    for side in (-1, 1):
        ear = loft([[(side * 0.036 + 0.02 * math.cos(a) * s, y, 0.011 * math.sin(a) * s) for a in (math.tau * i / 10 for i in range(10))][::-1] for s, y in [(1, 0.198), (0.8, 0.214), (0.4, 0.231), (0.08, 0.24)]])
        rosy = lambda p, n, side=side: "#c84848" if n.z > 0.35 and abs(p.x - side * 0.036) < 0.0125 * (0.243 - p.y) / 0.045 and p.y > 0.2 else gold(p, n)
        out.append(place(tint(finer(ear, 1), rosy, 0.24, 0.55), (0, 0, 0), (0, 0, -side * 4)))
        out.append(tint(tube([(side * 0.032, 0.171, 0.0475), (side * 0.0225, 0.178, 0.0515), (side * 0.012, 0.171, 0.0535)], 0.0022, 6, steps=4), "#1a1412", 0.3)) # Eyes shut with pleasure.
        for k in range(3):
            out.append(tint(tube([(side * 0.024, 0.157 - k * 0.0045, 0.051), (side * 0.044, 0.16 - k * 0.0075, 0.044)], 0.0008, 4, steps=1), "#1a1412", 0.5))
        out.append(g(ball([0.04, 0.03, 0.058], (side * 0.036, 0.015, 0.052), 14, 9)))
        for k in (-1, 1):
            out.append(tint(tube([(side * 0.036 + k * 0.007, 0.022, 0.0785), (side * 0.036 + k * 0.007, 0.012, 0.081)], 0.0009, 4, steps=1), "#7a5410", 0.5))
        out.append(tint(ball([0.016, 0.008, 0.006], (side * 0.036, 0.1515, 0.0475), 8, 5, (0, side * 30, 0)), "#d86848", 0.5))
    out.append(tint(ball([0.012, 0.008, 0.008], (0, 0.162, 0.0555), 8, 6), "#b83848", 0.4))
    out.append(tint(tube([(-0.013, 0.153, 0.0535), (-0.006, 0.1495, 0.056), (0, 0.154, 0.0565), (0.006, 0.1495, 0.056), (0.013, 0.153, 0.0535)], 0.0011, 4, steps=3), "#5a1a14", 0.4))
    # A red collar with a bell, and a coin held to the chest.
    out.append(tint(tube([(0.039 * math.sin(math.tau * i / 16), 0.124 - 0.004 * math.cos(math.tau * i / 16), 0.039 * math.cos(math.tau * i / 16)) for i in range(16)], 0.0055, 7, closed=True, steps=1), "#c02828", 0.5))
    out.append(tint(ball(0.019, (0, 0.111, 0.049), 12, 8), "#f6dc80", 0.15, 0.6))
    out.append(tint(box([0.012, 0.002, 0.003], (0, 0.106, 0.0575), round=0), "#3a2808", 0.5))
    coin = cylinder(0.026, 0.006, (0, 0, 0), 0.0015, 24)
    bend(coin, lambda x, y, z: [x * 0.78, y, z * 1.1])
    out.append(tint(place(coin, (-0.012, 0.066, 0.061), (82, 0, 0)), "#f4d468", 0.2, 0.6))
    for k in range(3):
        out.append(tint(box([0.02 - 0.004 * (k == 1), 0.0025, 0.001], (-0.012, 0.055 + k * 0.009, 0.0685 - k * 0.0008), round=0), "#8a5c10", 0.5))
    out.append(g(tube([(-0.056, 0.098, 0.012), (-0.06, 0.07, 0.044), (-0.032, 0.062, 0.066)], [0.016, 0.0155, 0.014], 10, steps=4)))
    out.append(g(ball([0.03, 0.026, 0.026], (-0.028, 0.062, 0.067), 12, 8)))
    out.append(g(tube([(0.03, 0.03, -0.055), (0.055, 0.035, -0.06), (0.066, 0.06, -0.052), (0.055, 0.078, -0.048)], [0.012, 0.0115, 0.0105, 0.008], 9, steps=4)))
    arm = [g(place(tube([(0, 0, 0), (0.012, 0.045, 0.012), (0.009, 0.088, 0.018)], [0.0155, 0.0145, 0.0135], 10, steps=4), (0.055, 0.11, 0)))]
    arm[0]["hinge"] = (0.055, 0.11, 0)
    paw = g(ball([0.032, 0.03, 0.036], (0.0635, 0.205, 0.024), 14, 9))
    pads = [tint(ball([0.013, 0.01, 0.004], (0.0635, 0.201, 0.0415), 8, 5), "#d86848", 0.5)] + [tint(ball([0.006, 0.006, 0.004], (0.0635 + k * 0.0075, 0.211, 0.0395), 6, 4), "#d86848", 0.5) for k in (-1, 0, 1)]
    return {"Cat": out, "Arm": arm + [paw, *pads]}


@model("A ribbon bow for a present, white, to be colored by a script", 0.6)
def mall_bow():
    return {"Bow": _white_bow()}


def _white_bow():
    out = []
    for k, (wide, turn, y) in enumerate([(0.052, 0, 0.0), (0.052, 90, 0.0), (0.044, 45, 0.006), (0.044, 135, 0.006), (0.03, 20, 0.014)]):
        for thing in bow_at((0, 0, 0), wide, "#ffffff", False):
            out.append(place(thing, (0, wide * 0.22 + y, -wide * 0.05), (0, turn, 0)))
    for side in (-1, 1):
        for k in range(2):
            a = 0.5 + 2.1 * k + (math.pi if side < 0 else 0)
            tail = skin(12, 2, lambda j, i: ((0.012 + 0.075 * j) * math.cos(a + j * 0.6) + (i - 0.5) * 0.01 * math.sin(a), 0.003 + 0.011 * abs(math.sin(j * 9)) * (1 - 0.5 * j), (0.012 + 0.075 * j) * math.sin(a + j * 0.6) - (i - 0.5) * 0.01 * math.cos(a)), False)
            solid = tail.modifiers.new("thick", "SOLIDIFY")
            solid.thickness = 0.0007
            apply(tail)
            out.append(tint(tail, "#ffffff", 0.55))
    return out


def parcel(size, at, turn, paper, ribbon, dots="", soft=0.004):
    w, h, d = size
    block = finer(box([w, h, d], round=soft, steps=2), 2)
    rough_up(block, 0.0015, 0.05, w * 90)
    def print_(p, n):
        if not dots:
            return mix(paper, "#000000", 0.12 * speck(p, 0.05))
        return paper
    out = [tint(block, print_, 0.4)]
    if dots:
        for i in range(36):
            u, v = ((i * 0.618) % 1 - 0.5) * 0.92, ((i * 0.382 + 0.1) % 1 - 0.5) * 0.92
            face = i % 3
            spot = lathe([[0, 0.0016], [0.011, 0.0014], [0.012, 0]][::-1], sides=8)
            where, way = [((u * w, h, v * d), (0, 0, 0)), ((u * w, (v + 0.5) * h, d / 2), (90, 0, 0)), ((w / 2, (v + 0.5) * h, u * d), (0, 0, -90))][face]
            out.append(tint(place(spot, where, way), dots, 0.4))
    for wide, along in [((0.034, h + 0.004, d + 0.005), 0), ((w + 0.005, h + 0.0035, 0.034), 0)]:
        out.append(tint(box(list(wide), (0, 0, 0), round=0.002, steps=1), ribbon, 0.45))
    for side in (-1, 1): # Folded ends of the paper.
        fold = slab([(-d * 0.42, h * 0.94), (0, h * 0.42), (d * 0.42, h * 0.94)], 0.0012, (side * (w / 2 + 0.0008), 0, 0), 0, (0, 90, 0))
        out.append(tint(fold, mix(paper, "#000000", 0.12), 0.4))
    for thing in _white_bow():
        tint(thing, lambda p, n: mix(mix(ribbon, "#000000", 0.3), ribbon, step(-0.5, 0.6, n.y)), 0.45)
        out.append(place(thing, (0, h + 0.002, 0), (0, 24, 0), 1.7))
    for thing in out:
        place(thing, at, (0, turn, 0))
    return out


@model("Four wrapped presents with bows", 0.55)
def mall_gifts():
    parcel([0.5, 0.36, 0.4], (-0.45, 0, 0), 12, "#a8282c", "#f6f0e4", "#e8c878")
    parcel([0.38, 0.28, 0.34], (0.12, 0, 0.13), -14, "#1f8a86", "#f0b040")
    parcel([0.3, 0.5, 0.3], (0.04, 0, -0.2), 30, "#6a3a62", "#e88cb4", "#d8a8d0")
    parcel([0.34, 0.22, 0.42], (0.53, 0, -0.02), 8, "#f0b040", "#a8282c")


@model("A painted rocking horse with a mane, a saddle and a bridle", 0.65)
def mall_rocking_horse():
    coat, hair, red, teal, gold = "#f1e6d2", "#b06a34", "#d8443c", "#1f8a86", "#f0b040"
    dapple = lambda p, n: mix(coat, "#c0b09c", 0.8 * step(0.6, 0.72, speck(p, 0.035)) * step(0.62, 0.8, p.y) + 0.35 * step(0.3, 0.1, p.y))
    def ring(y, z, wide, deep, tilt, n=16):
        c, s = math.cos(tilt), math.sin(tilt)
        return [(wide * math.sin(a), y + deep * math.cos(a) * c, z + deep * math.cos(a) * s) for a in (math.tau * i / n for i in range(n))]
    # One smooth body from the rump through the chest and neck to the nose, facing -z.
    line = [(0.79, 0.385, 0.03, 0.035, 0.1), (0.775, 0.36, 0.1, 0.12, 0.1), (0.755, 0.27, 0.148, 0.168, 0.05), (0.745, 0.12, 0.15, 0.165, 0.0), (0.735, -0.05, 0.146, 0.162, 0.0), (0.745, -0.2, 0.148, 0.175, -0.15), (0.81, -0.31, 0.126, 0.17, -0.6),
            (0.92, -0.37, 0.094, 0.135, -0.95), (1.04, -0.405, 0.076, 0.112, -1.1), (1.15, -0.43, 0.073, 0.1, -0.95), (1.225, -0.475, 0.078, 0.092, -0.35), (1.225, -0.55, 0.074, 0.082, 0.25), (1.18, -0.64, 0.055, 0.062, 0.5), (1.14, -0.71, 0.049, 0.05, 0.55), (1.12, -0.745, 0.034, 0.034, 0.55), (1.112, -0.757, 0.012, 0.012, 0.55)]
    horse = loft([ring(*r) for r in line], smooth=80)
    finer(horse, 1, True)
    tint(horse, lambda p, n: mix(dapple(p, n), "#d89c90", step(-0.67, -0.72, p.z)), 0.38)
    for side in (-1, 1):
        ear = loft([[(side * 0.04 + 0.018 * s * math.cos(a), y, -0.425 + 0.011 * s * math.sin(a)) for a in (math.tau * i / 8 for i in range(8))][::-1] for s, y in [(0.8, 1.29), (1, 1.32), (0.65, 1.355), (0.1, 1.385)]])
        tint(ear, coat, 0.4)
        tint(ball([0.02, 0.034, 0.036], (side * 0.071, 1.235, -0.535), 12, 8), "#181418", 0.08)
        tint(tube([(side * 0.074, 1.25, -0.515), (side * 0.0775, 1.257, -0.538), (side * 0.0715, 1.245, -0.56)], 0.004, 6, steps=3), "#8a7460", 0.5)
        tint(ball([0.012, 0.016, 0.02], (side * 0.034, 1.137, -0.722), 8, 5), "#5a2c28", 0.6)
        for z in (-0.24, 0.24):
            back = z > 0
            knee = 0.05 if back else -0.05
            leg = tube([(side * 0.092, 0.7, z), (side * 0.12, 0.54, z * 1.05), (side * 0.15, 0.36, z * 1.3 + knee * 0.5), (side * 0.168, 0.2, z * 1.6), (side * 0.172, 0.115, z * 1.68)], [0.085 if back else 0.07, 0.062, 0.041, 0.031, 0.034], 12, steps=3)
            tint(leg, dapple, 0.38)
            tint(lathe([[0, 0], [0.048, 0], [0.05, 0.008], [0.038, 0.062], [0, 0.064]], (side * 0.175, 0.062, z * 1.7), 14), "#4a2246", 0.4)
        rocker = [(side * 0.18, 1.0 - math.cos((n - 6) * 0.115) * 0.965, math.sin((n - 6) * 0.115) * 0.965) for n in range(13)]
        board = [Vector(p) for p in rocker]
        runner = loft([[(side * 0.18 + dx, p.y + dy, p.z) for dx, dy in [(-0.017, -0.03), (0.017, -0.03), (0.017, 0.03), (-0.017, 0.03)]] for p in board], smooth=30)
        soften(runner, 0.006, 1, 50)
        tint(runner, red, 0.35)
        line_ = tube([(side * 0.1985, p.y + 0.006, p.z) for p in board], 0.004, 5, steps=1)
        tint(line_, gold, 0.4)
        # The stirrup.
        tint(tube([(side * 0.14, 0.86, -0.02), (side * 0.158, 0.76, -0.02), (side * 0.16, 0.6, -0.02)], 0.008, 5, steps=2), "#6a3a20", 0.6)
        tint(tube([(side * 0.16, 0.6, -0.02), (side * 0.16, 0.555, -0.055), (side * 0.16, 0.525, -0.05), (side * 0.16, 0.525, 0.01), (side * 0.16, 0.555, 0.015)], 0.006, 6, closed=True, steps=2), gold, 0.3)
        # The bridle and reins.
        tint(tube([(side * 0.052, 1.09, -0.665), (side * 0.075, 1.2, -0.47), (side * 0.05, 1.31, -0.45)], 0.006, 5, steps=3), red, 0.5)
        tint(cylinder(0.014, 0.008, (side * 0.056, 1.128, -0.655), 0.002, 10, (0, 0, 90)), gold, 0.3)
        tint(tube([(side * 0.058, 1.13, -0.65), (side * 0.11, 1.05, -0.45), (side * 0.09, 0.98, -0.2), (0, 0.955, -0.11)], 0.0055, 5, steps=3), red, 0.5)
    noseband = tube([(0.062 * math.sin(math.tau * i / 14), 1.163 + 0.066 * math.cos(math.tau * i / 14) * 0.87, -0.663 + 0.066 * math.cos(math.tau * i / 14) * 0.48) for i in range(14)], 0.0062, 5, closed=True, steps=1)
    tint(noseband, red, 0.5)
    for z in (-0.42, 0.42):
        tint(tube([(-0.185, 0.115, z), (0.185, 0.115, z)], 0.017, 10, steps=1), red, 0.35)
    tint(tube([(-0.17, 1.13, -0.4), (0.17, 1.13, -0.4)], 0.0155, 10, steps=1), gold, 0.4)
    for side in (-1, 1):
        tint(ball(0.042, (side * 0.175, 1.13, -0.4), 12, 8), red, 0.35)
    # The saddle, its cloth and the girth.
    def pad(low, thick, wide, long, color, rough):
        def at(j, i):
            a = (i - 0.5) * 2 * wide
            z = (j - 0.5) * long + 0.03
            r = low + 0.004
            rise = 0.05 * step(0.65, 1, j) + 0.03 * step(0.25, 0, j)
            return ((0.15 + r) * math.sin(a), 0.742 + (0.168 + r) * math.cos(a) + rise * math.cos(a) ** 4, z * (1 - 0.12 * abs(i - 0.5) * 2))
        sheet = skin(12, 14, at, False)
        solid = sheet.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = thick
        solid.offset = -1
        apply(sheet)
        sheet["smooth"] = 60
        return tint(sheet, color, rough)
    pad(0.004, 0.006, 1.5, 0.4, lambda p, n: gold if abs(abs(p.z - 0.03) - 0.17) < 0.016 else teal, 0.8)
    pad(0.02, 0.024, 0.95, 0.33, lambda p, n: mix(red, "#7a1c18", 0.6 * step(0.5, 0.8, speck(p, 0.03))), 0.45)
    # Mane and tail, in locks.
    for n in range(17):
        t = n / 16
        root = Vector((0, 1.335 - 0.42 * t ** 1.1, -0.45 + 0.21 * t))
        side = 1 if n % 2 else -1
        fall = 0.1 + 0.05 * math.sin(n * 1.7)
        lock = tube([tuple(root + Vector((0, -0.01, -0.01))), tuple(root + Vector((side * 0.045, 0.012, 0.035))), tuple(root + Vector((side * 0.085, -fall * 0.5, 0.05))), tuple(root + Vector((side * 0.088, -fall, 0.03 + 0.015 * side)))], [0.016, 0.0235, 0.017, 0.002], 7, steps=3)
        tint(lock, mix(hair, "#e0a868", R(0, 0.5)), 0.7)
    for n in range(3):
        tint(tube([(0, 1.325, -0.45), ((n - 1) * 0.022, 1.325, -0.5), ((n - 1) * 0.035, 1.275, -0.55)], [0.018, 0.017, 0.002], 7, steps=3), mix(hair, "#e0a868", n * 0.2), 0.7)
    for n in range(8):
        a = n * 2.4
        x, z = 0.03 * math.cos(a) * (n > 0), 0.03 * math.sin(a) * (n > 0)
        tint(tube([(x * 0.3, 0.84, 0.37), (x, 0.82, 0.45 + z), (x * 1.5, 0.64, 0.5 + z), (x * 1.1, 0.42 + 0.02 * (n % 3), 0.475 + z)], [0.014, 0.024, 0.023, 0.003], 7, steps=3), mix(hair, "#e0a868", R(0, 0.5)), 0.7)


@model("A paper-mache palm in sand, with split fronds and coconuts", 0.7)
def mall_palm():
    line = [(0, 0.0), (0.02, 0.35), (0.05, 0.75), (0.1, 1.15), (0.17, 1.5), (0.24, 1.74)]
    def at(j, i):
        t = j * (len(line) - 1)
        k = min(int(t), len(line) - 2)
        f = t - k
        x, y = (line[k][c] + (line[k + 1][c] - line[k][c]) * f for c in (0, 1))
        a = i * math.tau
        notch = (j * 17) % 1
        r = (0.066 - 0.026 * j + 0.05 * step(0.09, 0, j)) * (1 + 0.15 * notch)
        return (x + r * math.cos(a), y, -r * math.sin(a))
    trunk = skin(68, 12, at)
    trunk["smooth"] = 35
    tint(trunk, lambda p, n: mix("#8a6440", "#b8926a", step(0.35, 0.7, speck((p.x, p.y * 0.4, p.z), 0.03))), 0.9)
    crown = Vector((0.24, 1.73, 0))
    for f in range(11):
        yaw = f * 137.5
        long = 0.72 + 0.12 * math.sin(f * 2.1)
        lift = 0.34 if f % 3 == 0 else 0.2 if f % 3 == 1 else 0.06
        fall = 0.75 if f % 3 == 0 else 0.85
        spine = lambda t: Vector((0, lift * math.sin(t * 2.2) - fall * 0.62 * t * t, long * (t - 0.12 * t * t)))
        rib = tube([tuple(spine(t / 6)) for t in range(7)], [0.011, 0.009, 0.008, 0.006, 0.005, 0.003, 0.001], 5, steps=1)
        things = [tint(rib, "#a8b050", 0.6)]
        points, faces, count = [], [], 17
        for side in (-1, 1):
            for k in range(count):
                t = 0.16 + 0.83 * k / (count - 1)
                root, ahead = spine(t), (spine(min(1, t + 0.02)) - spine(t)).normalized()
                size = 0.23 * math.sin(math.pi * (0.16 + 0.76 * t)) ** 0.8
                out = (Vector((side, 0, 0)) * 0.86 + ahead * 0.62).normalized()
                droop = Vector((0, -1, 0))
                mid = root + out * size * 0.55 + droop * size * 0.1
                tip = root + out * size * 0.95 + droop * size * 0.45
                b = len(points)
                wide = ahead * 0.017
                points += [tuple(root - wide * 0.7), tuple(root + wide * 0.7), tuple(mid + wide), tuple(mid - wide), tuple(tip)]
                quad = [(b, b + 1, b + 2, b + 3), (b + 3, b + 2, b + 4)]
                faces += quad if side > 0 else [q[::-1] for q in quad]
        leaves = mesh(points, faces, "leaves", 80)
        solid = leaves.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.0012
        apply(leaves)
        leaves["smooth"] = 60
        green = mix("#2f7e46", "#5aa84e", (f * 0.37) % 1)
        things.append(tint(leaves, lambda p, n: mix(green, "#c8b860", step(0.62, 0.95, abs(p.z) / long) * 0.55 + 0.12 * (n.y < 0)), 0.65))
        for thing in things:
            place(thing, tuple(crown), (0, yaw, 0))
    for i in range(4):
        a = i * 1.7
        nut = ball([0.105, 0.12, 0.105], (0, 0, 0), 12, 9, change=lambda w: 1 + 0.05 * math.cos(3 * math.atan2(w.x, w.z)))
        tint(nut, mottled("#5a3820", "#8a5e38", 0.02, i), 0.85)
        place(nut, (0.24 + 0.075 * math.cos(a), 1.645 - 0.02 * (i % 2), 0.075 * math.sin(a)), (R(-25, 25), 0, R(-25, 25)))
    sand = lathe([[0, 0.055], [0.06, 0.05], [0.14, 0.03], [0.2, 0.012], [0.225, 0]][::-1], sides=22, sharp=80)
    finer(sand, 1)
    rough_up(sand, 0.008, 0.05)
    tint(sand, mottled("#e8d09c", "#f6e6c0", 0.015), 0.95)


@model("A fir wreath with baubles, cones and a red bow", 0.65)
def mall_wreath():
    greens = ["#1f5c38", "#2c7044", "#3a8250", "#184a2e"]
    for i in range(150):
        a = i * math.tau / 150 + R(-0.03, 0.03)
        ring = i % 5
        out = [0.24, 0.27, 0.21, 0.255, 0.225][ring]
        z = [0.045, 0.012, 0.015, 0.032, 0.036][ring]
        lean = [0.1, 0.75, -0.75, 0.45, -0.4][ring] + R(-0.2, 0.2)
        along = Vector((-math.sin(a), math.cos(a), 0))
        outward = Vector((math.cos(a), math.sin(a), 0))
        way = (along + outward * lean + Vector((0, 0, R(0.1, 0.5)))).normalized() * R(0.075, 0.1)
        root = outward * out + Vector((0, 0.3, z - 0.01))
        # A sprig: a stem with flat needles either side, like a feather.
        points, faces = [], []
        flat = way.cross(Vector((0, 0, 1))).normalized()
        n = 5
        for k in range(n):
            t = k / n
            p = root + way * t
            size = 0.024 * (1 - 0.45 * t)
            for side in (-1, 1):
                b = len(points)
                tip = p + way.normalized() * size * 0.9 + flat * side * size + Vector((0, 0, 0.004 * (k % 2)))
                points += [tuple(p), tuple(p + way * 0.13), tuple(tip)]
                faces += [(b, b + 1, b + 2), (b + 2, b + 1, b)]
        sprig = mesh(points, faces, "sprig", 80)
        tint(sprig, mix(greens[i % 4], "#6aa870", R(0, 0.3)), 0.8)
    core = tube([(0.24 * math.cos(math.tau * i / 20), 0.3 + 0.24 * math.sin(math.tau * i / 20), 0.0) for i in range(20)], 0.035, 7, closed=True, steps=1)
    tint(core, "#143a24", 1.0)
    for i in range(9):
        a = i * math.tau / 9 + 0.5
        if math.sin(a) < -0.9:
            continue
        x, y = 0.238 * math.cos(a), 0.3 + 0.238 * math.sin(a)
        if i % 3 == 1: # A fir cone.
            for k in range(26):
                t = k / 26
                b = k * 2.4
                r = 0.019 * math.sin(math.pi * (0.15 + 0.8 * t))
                scale = ball([0.013, 0.005, 0.014], (r * math.cos(b), (t - 0.5) * 0.05, r * math.sin(b)), 6, 4, (0, -math.degrees(b) + 90, 0))
                place(scale, (x, y, 0.072), (50, 0, i * 40))
                tint(scale, mix("#6a4426", "#a87c50", t), 0.8)
        else:
            tint(ball(0.052, (x, y, 0.07), 16, 10), "#c8282c" if i % 3 == 0 else "#d8a848", 0.12, 0.25)
            tint(cylinder(0.007, 0.009, (x, y + 0.024, 0.07), 0.001, 8), "#d8b868", 0.3)
    bow_at((0, 0.075, 0.085), 0.16, "#c8282c", rough=0.6)


# --- Linen and shirts

def folded(size, at, color, seed=0, band=None):
    """A folded cover seen from its front fold."""
    w, h, d = size
    def at_(j, i):
        # Round the front fold, from the underside to the top.
        a = i * math.pi
        layers = 3
        y = h / 2 - h / 2 * math.cos(a)
        z = d / 2 - h / 2 + h / 2 * math.sin(a)
        x = (j - 0.5) * w
        z += 0.004 * math.sin(j * 9 + seed) + 0.0035 * math.sin(a * 6)
        y += 0.003 * math.sin(j * 7 + seed * 2)
        return (x, y, z)
    fold = skin(6, 12, at_, False)
    fold["smooth"] = 80
    top = cushion([w, h * 0.96, d - h * 0.55], (0, h * 0.02, -h * 0.27), 0.12, cuts=3)
    out = [fold, top]
    shade = lambda p, n: mix(mix(color, "#000000", 0.35), color, 0.35 + 0.65 * abs(math.sin(p.y / h * math.pi * 3))) if p.z > d / 2 - h * 0.52 and not (band and abs(p.x) < w * 0.16) else (band if band and abs(p.x) < w * 0.16 else color)
    for thing in out:
        place(tint(thing, shade, 0.95), at)
    return out


@model("Folded blankets and pillows for the shelves of a bed shop", 0.6)
def mall_linens():
    colors = ["#eaa888", "#1f8a86", "#d86c9c", "#f0b040", "#6a3a62", "#f6f0e6"]
    n = 0
    for level, y in enumerate([0.215, 0.735, 1.255, 1.775]):
        for column, x in enumerate([-0.44, 0, 0.44]):
            kind = (level * 3 + column * 2) % 5
            if kind == 3: # Pillows.
                for k in range(3):
                    pillow = cushion([0.37, 0.125, 0.3], (0, 0, 0), 0.62, cuts=4)
                    place(tint(pillow, colors[(n + k) % 6], 0.95), (x + 0.008 * (k % 2), y + k * 0.112, 0.01), (0, 3 * math.sin(k * 5), 0))
                n += 3
                continue
            up = y
            for k in range(3 + (level + column) % 2):
                tall = [0.075, 0.095, 0.085][(n + k) % 3]
                folded([0.36 + 0.008 * math.sin(n * 3), tall, 0.33], (x + 0.004 * math.sin(n * 5), up, 0.005), colors[(n * 5 + k * 2) % 6], n)
                up += tall * 0.97
                n += 1


def shirt(color, seed, print_color=None):
    """A T-shirt hanging in the x-y plane from the origin at its collar, front to +z."""
    outline = [(-0.17, -0.62), (0.17, -0.62), (0.172, -0.22), (0.18, -0.17), (0.262, -0.215), (0.285, -0.12), (0.19, -0.025), (0.075, 0.0), (0.045, -0.035), (0, -0.05), (-0.045, -0.035), (-0.075, 0.0), (-0.19, -0.025), (-0.285, -0.12), (-0.262, -0.215), (-0.18, -0.17), (-0.172, -0.22)]
    # A sheet cut along the outline in rows, so that it can fold.
    def half(y):
        if y > -0.05:
            return 0.075 + (0.0 - y) / 0.025 * 0.115 if y > -0.025 else 0.19 + (-0.025 - y) / 0.095 * 0.095
        if y > -0.12:
            return 0.19 + (-0.025 - y) / 0.095 * 0.095
        if y > -0.19:
            return 0.285 - (-0.12 - y) / 0.095 * 0.023
        if y > -0.215:
            return 0.2
        return 0.171 + 0.004 * math.sin(y * 20)
    ys = [0.0, -0.025, -0.05, -0.12, -0.19, -0.2, -0.24, -0.36, -0.5, -0.62]
    count = 16
    points = []
    for r, y in enumerate(ys):
        for face in (0, 1):
            for c in range(count // 2):
                t = c / (count // 2) # Across the front, then back across the back.
                w = half(y)
                s = (-1 + 2 * t) if face == 0 else (1 - 2 * t)
                x = s * w
                sag = 0
                deep = 0.016 * math.sqrt(max(0, 1 - s * s)) * (1 + 0.6 * step(-0.1, -0.5, y))
                ripple = 0.011 * math.sin(s * 11 + seed + y * 3) * step(-0.08, -0.45, y)
                dip = 0.045 * step(0.075, 0.0, abs(x)) * step(-0.05, 0.0, y) * (1 if face == 0 else 0.3)
                points.append((x, y - dip - 0.035 * step(0.18, 0.285, abs(x)) * step(-0.2, -0.12, y) * 0, (deep if face == 0 else -deep) + ripple))
    faces = [(r * count + c, (r + 1) * count + c, (r + 1) * count + (c + 1) % count, r * count + (c + 1) % count) for r in range(len(ys) - 1) for c in range(count)]
    cloth_ = mesh(points, faces, "shirt", 60)
    dark = mix(color, "#000000", 0.4)
    def shade(p, n):
        if print_color and n.z > 0.3 and (p.x / 0.085) ** 2 + ((p.y + 0.27) / 0.085) ** 2 < 1:
            return print_color
        return mix(dark, color, 0.5 + 0.5 * step(0.2, 0.8, abs(n.z)))
    out = [tint(cloth_, shade, 0.95)]
    solid = tube([(-0.066, -0.004, 0.004), (-0.04, -0.034, 0.014), (0, -0.047, 0.017), (0.04, -0.034, 0.014), (0.066, -0.004, 0.004), (0.035, -0.014, -0.012), (-0.035, -0.014, -0.012)], 0.0045, 5, closed=True, steps=2)
    out.append(tint(solid, dark, 0.95))
    out.append(tint(tube([(-0.17, -0.034, 0), (0, 0.03, 0), (0.17, -0.034, 0)], 0.0055, 5, steps=2), "#1d1f24", 0.4))
    out.append(tint(tube([(0, 0.03, 0), (0, 0.07, 0), (0.018, 0.092, 0), (0.0, 0.108, 0), (-0.016, 0.09, 0)], 0.0018, 4, steps=2), "#c4c8ca", 0.3))
    return out


@model("Sixteen band shirts on hangers, round a circular rail", 0.62)
def mall_band_shirts():
    looks = [("#17161a", "#d8c8a8"), ("#ece6d8", "#c83c30"), ("#3a1434", "#f0b040"), ("#1f8a86", "#f0ece0")]
    for i in range(16):
        a = math.tau * i / 16
        color, art = looks[i % 4]
        for thing in shirt(color, i * 1.7, art):
            place(thing, (0.4 * math.cos(a), 1.325, 0.4 * math.sin(a)), (0, -math.degrees(a) + 90 + 90 + (12 if i % 2 else 5), 0))


# --- Small goods

def biscuit(at, turn, seed=0):
    long, r = 0.046, 0.0085
    line = []
    for end, k in [(1, 0), (1, 1), (-1, 0), (-1, 1)]:
        middle = (end * long / 2, (r * 0.8) * (-1 if (k == 0) == (end > 0) else 1))
        first = -140 if (k == 0) else -40
        for n in range(5):
            angle = math.radians((first + n * 45) if end > 0 else (first + 180 + n * 45))
            line.append((middle[0] + r * math.cos(angle), middle[1] + r * math.sin(angle)))
    bone = slab(line, 0.011, round=0)
    rough_up(bone, 0.0008, 0.01, seed)
    place(bone, (0, 0, 0), (90, 0, 0))
    return tint(place(bone, at, turn), lambda p, n: mix("#c08a50", "#8a5628", step(0.4, 0.8, speck(p, 0.01, seed))), 0.85)


@model("Bone-shaped dog biscuits: one, and a jarful", 0.5)
def mall_dog_biscuit():
    one = [biscuit((0, 0.0055, 0), (0, 0, 0))]
    heap = []
    for i in range(34):
        a, layer = i * 2.4, i // 6
        r = 0.047 if i % 6 else 0.008
        heap.append(biscuit((r * math.cos(a), 0.016 + layer * 0.0165, r * math.sin(a)), (R(-28, 28), R(0, 360), R(-28, 28)), i))
    return {"One": one, "Jarful": heap}


@model("A heap of pet toys: balls, rope bones, rubber rings and mice", 0.4)
def mall_pet_toys():
    colors = ["#1f8a86", "#f0b040", "#eaa888", "#6a3a62", "#c8e04a", "#d8443c"]
    for i, x, z, d in scatter(46, 0.37, 2):
        lift = 0.115 * (1 - d * d) + (0.03 if i % 2 else 0)
        at, turn, color = (x, 0.5 + lift, z), (R(-40, 40), R(0, 360), R(-40, 40)), colors[i % 6]
        kind = i % 5
        things = []
        if kind == 0: # A felt ball with a seam.
            things.append(tint(ball(0.094, (0, 0, 0), 16, 11), mottled("#c8e04a", "#a8c030", 0.01), 1.0))
            things.append(tint(tube([(0.0475 * math.cos(t) , 0.0475 * math.sin(t) * math.cos(0.75 * math.sin(2 * t)), 0.0475 * math.sin(t) * math.sin(0.75 * math.sin(2 * t))) for t in (math.tau * k / 24 for k in range(24))], 0.0016, 4, closed=True, steps=1), "#f6f6ee", 1.0))
        elif kind == 1: # A knotted rope.
            strand = lambda p, n: color if math.sin(p.x * 210 + math.atan2(p.y, p.z) * 2) > 0 else "#f4ead8"
            rope = tube([(-0.12 + k * 0.01, 0, 0) for k in range(25)], [0.013 * (1 + 0.1 * math.sin(k * 2.1)) for k in range(25)], 10, steps=1)
            things.append(tint(rope, strand, 0.95))
            for end in (-1, 1):
                things.append(tint(ball([0.042, 0.044, 0.044], (end * 0.095, 0, 0), 10, 8), strand, 0.95))
                things.append(tint(lathe([[0.012, 0], [0.019, 0.03], [0.012, 0.034], [0, 0.03]], (end * 0.115, 0, 0), 10, (0, 0, -90 * end)), "#f4ead8", 1.0))
        elif kind == 2: # A studded rubber ring.
            things.append(tint(tube([(0.05 * math.cos(math.tau * k / 18), 0, 0.05 * math.sin(math.tau * k / 18)) for k in range(18)], 0.017, 9, closed=True, steps=1), color, 0.5))
            for k in range(12):
                a = math.tau * k / 12
                things.append(tint(ball(0.012, (0.05 * math.cos(a), 0.0155 * (1 if k % 2 else -1), 0.05 * math.sin(a)), 6, 4), color, 0.5))
        elif kind == 3: # A cloth mouse.
            things.append(tint(ball([0.05, 0.05, 0.1], (0, 0, 0), 12, 9, change=lambda w: 1 - 0.3 * max(0, w.z)), mottled(color, "#8a8488", 0.02), 1.0))
            for s in (-1, 1):
                things.append(tint(ball([0.024, 0.026, 0.006], (s * 0.017, 0.025, 0.022), 8, 5), "#f0a8b4", 0.9))
                things.append(tint(ball(0.006, (s * 0.012, 0.01, 0.04), 6, 4), "#141218", 0.2))
            things.append(tint(tube([(0, 0, -0.046), (0.015, 0.005, -0.08), (-0.012, 0.0, -0.12)], 0.0028, 5, steps=3), "#f0a8b4", 0.9))
        else: # A ridged rubber ball.
            things.append(tint(ball(0.09, (0, 0, 0), 24, 11, change=lambda w: 1 + 0.045 * math.cos(8 * math.atan2(w.x, w.z)) * (1 - abs(w.y))), color, 0.4))
        for thing in things:
            place(thing, at, turn)


@model("Squeaky dog toys: a duck, a bone, a ring and a hot dog", 0.85)
def mall_dog_toys():
    yellow = mottled("#f0c030", "#e0a81c", 0.04)
    duck = [tint(ball([0.12, 0.1, 0.16], (0, 0.05, -0.005), 18, 12, change=lambda w: 1 + 0.32 * step(-0.55, -1, w.z) * step(-0.2, 0.5, w.y) - 0.1 * max(0, -w.y)), yellow, 0.35)]
    duck.append(tint(ball([0.088, 0.09, 0.09], (0, 0.132, 0.045), 16, 11), yellow, 0.35))
    bill = ball([0.044, 0.018, 0.05], (0, 0.124, 0.096), 12, 7, (-8, 0, 0), lambda w: 1 + 0.12 * max(0, w.z))
    duck += [tint(bill, "#e0702a", 0.4), tint(tube([(-0.02, 0.124, 0.1), (0, 0.124, 0.1215), (0.02, 0.124, 0.1)], 0.0012, 4, steps=3), "#8a3a10", 0.5)]
    for side in (-1, 1):
        duck.append(tint(ball([0.022, 0.055, 0.09], (side * 0.054, 0.06, -0.012), 12, 9, (-22, side * 6, 0), lambda w: 1 + 0.15 * max(0, -w.z)), yellow, 0.35))
        duck.append(tint(ball([0.012, 0.017, 0.01], (side * 0.026, 0.146, 0.0805), 8, 6, (0, side * 28, 0)), "#1d1f24", 0.1))
    line = []
    for end, k in [(1, 0), (1, 1), (-1, 0), (-1, 1)]:
        first = -140 if k == 0 else -40
        middle = (end * 0.082, 0.026 * (-1 if (k == 0) == (end > 0) else 1))
        for n in range(7):
            a = math.radians(first + n * 30 + (180 if end < 0 else 0))
            line.append((middle[0] + 0.031 * math.cos(a), middle[1] + 0.031 * math.sin(a)))
    bone = slab(line, 0.05, round=0.018, steps=3)
    bone["smooth"] = 80
    bone = [tint(place(place(bone, turn=(90, 0, 0)), (0, 0.028, 0)), mottled("#f4ead8", "#dccbaa", 0.03), 0.5)]
    ring = [tint(tube([(0.067 * math.cos(math.tau * i / 28), 0.026, 0.067 * math.sin(math.tau * i / 28)) for i in range(28)], [0.0245 if i % 2 else 0.0205 for i in range(28)], 11, closed=True, steps=1), "#1f8a86", 0.45)]
    bun_ = cushion([0.165, 0.042, 0.1], (0, 0, 0), 0.6, cuts=6)
    bend(bun_, lambda x, y, z: [x, y - 0.014 * step(0.024, 0.0, abs(z)) * step(0.02, 0.04, y), z])
    dog = [tint(bun_, lambda p, n: mix("#e4b478", "#b8742c", step(0.2, 0.9, n.y) * 0.7), 0.6)]
    dog.append(tint(tube([(-0.108, 0.05, 0), (-0.07, 0.04, 0), (0, 0.037, 0), (0.07, 0.04, 0), (0.108, 0.05, 0)], [0.012, 0.0215, 0.0225, 0.0215, 0.012], 12, steps=3), mottled("#b84a34", "#8c3020", 0.03), 0.3))
    dog.append(tint(tube([(-0.075 + i * 0.0125, 0.0605, 0.008 * (1 if i % 2 else -1)) for i in range(13)], 0.0035, 6, steps=3), "#f0c030", 0.3))
    return {"Duck": duck, "Bone": bone, "Ring": ring, "Sausage": dog}


def twist(at, turn, color, stripe):
    """A sweet in twisted paper."""
    middle = ball([0.036, 0.027, 0.027], (0, 0, 0), 9, 6)
    out = [tint(middle, lambda p, n: stripe if math.sin(p.x * 330 + math.atan2(p.y, p.z)) > 0.2 else color, 0.25)]
    for end in (-1, 1):
        fan = lathe([[0.003, 0], [0.0055, 0.006], [0.0135, 0.018], [0.003, 0.008]], (0, 0, 0), 9, sharp=20)
        bend(fan, lambda x, y, z: [x, y, z * 0.55])
        out.append(tint(place(fan, (end * 0.0155, 0, 0), (0, 0, -90 * end)), color, 0.3))
    for thing in out:
        place(thing, at, turn)
    return out


@model("Heaps of wrapped taffy for the tops of three barrels", 0.42)
def mall_taffy_heap():
    parts = {}
    for name, color, stripe in [("Red", "#fbf0e6", "#d8443c"), ("Orange", "#f8d8b4", "#f0a030"), ("Teal", "#d8f4f0", "#1f8a86")]:
        heap = [tint(lathe([[0, 0.066], [0.07, 0.058], [0.14, 0.034], [0.2, 0.0]][::-1], sides=18, sharp=80), mix(stripe, "#402020", 0.35), 0.9)]
        for i, x, z, d in scatter(38, 0.182, 1):
            heap += twist((x, 0.072 - 0.062 * d * d + 0.007 * (i % 2), z), (R(-22, 22), R(0, 360), R(-14, 14)), color if i % 3 else stripe, stripe if i % 3 else "#ffffff")
        parts[name] = heap
    return parts


@model("A corn broom with a pink band", 0.7)
def mall_broom():
    pole = tube([(0, 0.3, 0), (0.02, 0.85, 0), (0.04, 1.4, 0)], 0.0125, 9, steps=2)
    tint(pole, mottled("#c89858", "#a87a40", 0.06), 0.6)
    for i in range(44):
        s = (i % 22 - 10.5) / 10.5
        z = 0.012 if i < 22 else -0.012
        lean = s * 0.15
        blade = tube([(s * 0.035, 0.33, z * 0.5), (s * 0.075, 0.24, z * 1.2), (lean + R(-0.006, 0.006), R(0.0, 0.016), z * 1.8)], [0.004, 0.0058, 0.0052], 5, steps=2)
        tint(blade, mix("#d8b060", "#a88030", R(0, 0.8)), 0.95)
    for y, wide in [(0.23, 0.086), (0.265, 0.07), (0.3, 0.054)]:
        cordy = tube([(wide * math.cos(math.tau * k / 14), y, 0.024 * math.sin(math.tau * k / 14)) for k in range(14)], 0.004, 5, closed=True, steps=1)
        tint(cordy, "#d86c9c", 0.6)


# --- Animals

@model("A white rabbit sitting up, with its head and ears apart", 0.8)
def mall_white_rabbit():
    white = lambda p, n: mix("#fdfaf4", "#d8cec4", 0.8 * step(0.45, 0.75, speck(p, 0.014)) * 0.6 + 0.25 * max(0, -n.y))
    def fur(size, at, turn=(0, 0, 0), change=None, sides=16, rings=11):
        thing = ball(size, (0, 0, 0), sides, rings, change=change)
        rough_up(thing, 0.003, 0.014, sides + size[0] * 50)
        return tint(place(thing, at, turn), white, 1.0)
    trunk = [fur([0.19, 0.205, 0.27], (0, 0.1, -0.045), (-12, 0, 0), lambda w: 1 + 0.08 * max(0, -w.z), 20, 14)]
    trunk += [fur([0.145, 0.18, 0.15], (0, 0.115, 0.065), (-10, 0, 0)), fur([0.085, 0.078, 0.07], (0, 0.075, -0.195))]
    for side in (-1, 1):
        trunk.append(fur([0.085, 0.14, 0.17], (side * 0.077, 0.075, -0.075), (12, side * 8, side * 6)))
        trunk.append(fur([0.05, 0.036, 0.15], (side * 0.078, 0.018, 0.0), (0, -side * 8, 0), None, 12, 8))
        trunk.append(tint(tube([(side * 0.04, 0.13, 0.098), (side * 0.036, 0.06, 0.115), (side * 0.036, 0.015, 0.128)], [0.03, 0.02, 0.017], 10, steps=3), white, 1.0))
        trunk.append(fur([0.036, 0.024, 0.055], (side * 0.036, 0.012, 0.138), sides=10, rings=7))
    head = [fur([0.112, 0.112, 0.15], (0, 0.02, 0.012), (14, 0, 0), lambda w: 1 - 0.16 * max(0, w.z) + 0.05 * abs(w.x), 20, 13)]
    for side in (-1, 1):
        head.append(fur([0.044, 0.036, 0.036], (side * 0.016, -0.004, 0.071), sides=12, rings=8))
        head.append(tint(ball([0.018, 0.027, 0.027], (side * 0.0485, 0.033, 0.036), 12, 8, (0, side * -14, 0)), "#8a1c2c", 0.06))
        head.append(tint(tube([(side * 0.0525, 0.043, 0.02), (side * 0.0555, 0.0475, 0.036), (side * 0.0505, 0.0425, 0.052)], 0.0032, 6, steps=3), "#efe4dc", 0.9))
        for k in range(4):
            head.append(tint(tube([(side * 0.024, 0.0 - k * 0.004, 0.083), (side * 0.06, 0.006 - k * 0.009, 0.084), (side * 0.092, 0.002 - k * 0.014, 0.076)], 0.0005, 3, steps=2), "#ffffff", 0.5))
    head.append(tint(ball([0.02, 0.013, 0.012], (0, 0.012, 0.0875), 10, 7, change=lambda w: 1 - 0.3 * max(0, -w.y)), "#e08c9c", 0.5))
    head.append(tint(tube([(0, 0.006, 0.0915), (0, -0.006, 0.09)], 0.0009, 4, steps=1), "#9c5a62", 0.6))
    parts = {"Body": trunk, "Head": head}
    for name, side in [("EarLeft", -1), ("EarRight", 1)]:
        def at(j, i):
            t = j
            wide = 0.027 * math.sin(math.pi * min(1, 0.16 + 0.82 * t)) ** 0.65
            a = (i - 0.5) * 2.5
            return (wide * math.sin(a), 0.185 * t, 0.017 * (math.cos(a) - 0.3) * -1 * (1 - 0.6 * t) + 0.01)
        cup = skin(12, 8, at, False)
        solid = cup.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.006
        solid.offset = 0
        apply(cup)
        cup["smooth"] = 80
        parts[name] = [tint(cup, lambda p, n: mix("#fbf6ee", "#eca8b2", step(0.2, 0.75, n.z) * step(0.024, 0.012, abs(p.x))), 1.0)]
    return parts


@model("A woolly sheep with a dark face", 0.9)
def mall_sheep():
    out = []
    wool = lambda p, n: mix("#fbf5ea", "#cdbfac", 0.75 * step(0.0, -0.9, n.y) + 0.4 * step(0.55, 0.8, speck(p, 0.03)))
    def fleece(size, at, sides=26, rings=18, seed=0, turn=(0, 0, 0), curl=0.05):
        def lumpy(w):
            return 1 + curl * (abs(noise.noise(w * 5.2 + Vector((seed, 0, 0)))) * 2.4 - 0.5) + curl * 0.5 * noise.noise(w * 12)
        return tint(ball(size, at, sides, rings, turn, lumpy), wool, 1.0)
    out.append(fleece([0.3, 0.29, 0.46], (0, 0.3, 0), curl=0.075))
    out.append(fleece([0.17, 0.2, 0.17], (0, 0.375, 0.195), 18, 12, 3, (20, 0, 0), 0.07))
    out.append(fleece([0.105, 0.07, 0.1], (0, 0.462, 0.245), 14, 9, 5, curl=0.09))
    out.append(fleece([0.055, 0.075, 0.05], (0, 0.33, -0.235), 10, 7, 7))
    dark = lambda p, n: mix("#2c2428", "#4a3c40", step(0.4, 0.8, speck(p, 0.03)))
    face = ball([0.105, 0.125, 0.185], (0, 0, 0), 16, 11, change=lambda w: 1 - 0.2 * max(0, w.z) + 0.06 * max(0, -w.z))
    out.append(tint(place(face, (0, 0.392, 0.28), (28, 0, 0)), dark, 0.75))
    for side in (-1, 1):
        ear = ball([0.1, 0.022, 0.05], (0, 0, 0), 12, 7, change=lambda w: 1 - 0.25 * max(0, side * w.x))
        out.append(tint(place(ear, (side * 0.088, 0.42, 0.232), (18, side * -14, side * -20)), lambda p, n: mix("#c08a88", "#342a2e", step(-0.7, -0.1, n.y)), 0.8))
        out.append(tint(ball([0.012, 0.024, 0.024], (side * 0.045, 0.416, 0.305), 10, 7, (0, side * -16, 0)), "#e8c060", 0.1))
        out.append(tint(ball([0.006, 0.008, 0.017], (side * 0.0505, 0.416, 0.3065), 6, 5, (0, side * -16, 0)), "#0c0a0c", 0.1))
        out.append(tint(ball([0.007, 0.006, 0.005], (side * 0.013, 0.362, 0.3435), 6, 4), "#0c0a0c", 0.5))
        for z in (-0.13, 0.13):
            out.append(tint(tube([(side * 0.068, 0.22, z), (side * 0.067, 0.115, z + 0.008), (side * 0.067, 0.03, z)], [0.028, 0.0185, 0.0155], 9, steps=3), dark, 0.8))
            out.append(tint(lathe([[0, 0], [0.021, 0], [0.022, 0.006], [0.0165, 0.034], [0, 0.036]], (side * 0.067, 0, z + 0.004), 10), "#141012", 0.5))
    out.append(tint(tube([(-0.02, 0.341, 0.333), (0, 0.335, 0.341), (0.02, 0.341, 0.333)], 0.0015, 4, steps=3), "#0c0a0c", 0.6))
    return {"Sheep": out}


if __name__ == "__main__":
    make()
