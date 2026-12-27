#!/usr/bin/env python3
"""Makes small things for the 1957 diner: street shoes, flour sacks, an owl, a letter jacket and what was left behind.

  tools/assets/diner_things.py [NAME...]    All of them, or some, as art/models/NAME/
"""
import random

from stock_kit import *

MADE = {}
CREAM, CHERRY, TURQUOISE, INK = "#e8dcc0", "#a8242c", "#4c9a94", "#17191d"


def model(description: str, **more):
    def keep(make):
        MADE[make.__name__] = (make, description, more)
        return make
    return keep


def shoe(upper, sole, saddle=None, laced=True, long=0.27, wide=0.088):
    """A low shoe with its toe at +Z, standing at the origin."""
    n = 18
    #  z, half width, top, how open it is in the middle
    stations = [(-0.48, 0.10, 0.045, 0), (-0.45, 0.30, 0.066, 0), (-0.36, 0.38, 0.072, 0), (-0.22, 0.37, 0.066, 0), (-0.08, 0.37, 0.064, 0), (0.02, 0.41, 0.066, 0), (0.12, 0.46, 0.058, 0), (0.24, 0.49, 0.045, 0), (0.36, 0.45, 0.038, 0), (0.45, 0.31, 0.029, 0), (0.49, 0.12, 0.018, 0)]
    rings = []
    for z, half, top, _ in stations:
        ring_ = []
        for i in range(n):
            a = math.tau * i / n
            x, y = math.cos(a), math.sin(a)
            fat = 1 - 0.22 * max(0, y) ** 1.5
            ring_.append([half * wide * x * fat, 0.013 + (top - 0.013) * (0.5 + 0.5 * math.copysign(abs(y) ** 0.8, y)), z * long])
        rings.append(ring_[::-1])
    body = loft(rings)
    def color(p, n_):
        if saddle and -0.02 * long < p.z < 0.2 * long:
            return saddle
        return mix(upper, "#ffffff", 0.05 * speck(p, 0.03))
    out = [tint(body, color, 0.36)]
    outline = [(half * wide * 1.06 * s, z * long * 1.015) for s, order in ((1, 1), (-1, -1)) for z, half, _, _ in stations[::order]]
    out.append(place(tint(slab([[x, -z] for x, z in outline][::-1], 0.013, [0, 0, 0], 0.003, steps=1), sole, 0.7), [0, 0.0065, 0], [90, 0, 0]))
    out.append(tint(box([wide * 0.7, 0.014, long * 0.25], [0, -0.0005, -0.35 * long], 0.004), sole, 0.7))
    # The mouth of the shoe, dark inside, with a rolled edge.
    mouth = [(0.027 * math.cos(math.tau * i / 14), 0.0665 + (0.004 if math.sin(math.tau * i / 14) > 0 else 0.0) + 0.003 * abs(math.cos(math.tau * i / 14)), (-0.245 + 0.17 * math.sin(math.tau * i / 14) * -1) * long) for i in range(14)]
    out.append(tint(tube(mouth, 0.0035, 5, closed=True, steps=1), mix(upper, "#000000", 0.25), 0.4))
    inside = [[x * 0.97, 0.0668 + 0.003, z] for x, _, z in mouth]
    out.append(tint(mesh(inside + [[0, 0.055, -0.25 * long]], [(i, (i + 1) % 14, 14) for i in range(14)][::1], "inside", 80), "#2a2019", 0.9))
    if laced:
        for k in range(4):
            z = (-0.03 + 0.043 * k) * long
            y = 0.0685 - 0.0022 * k - 0.0012 * k * k
            out.append(tint(tube([(-0.014, y - 0.0015, z), (0, y + 0.002, z + 0.002), (0.014, y - 0.0015, z)], 0.0017, 4, steps=1), CREAM, 0.7))
        for s in (-1, 1):
            out.append(tint(tube([(0, 0.071, -0.03 * long), (s * 0.014, 0.0745, -0.055 * long), (s * 0.022, 0.0685, -0.02 * long), (0, 0.071, -0.03 * long)], 0.0015, 4, steps=2), CREAM, 0.7))
    else: # A strap across, with a slit in it.
        out.append(tint(tube([(-0.036, 0.034, 0.06 * long), (-0.024, 0.058, 0.055 * long), (0, 0.066, 0.05 * long), (0.024, 0.058, 0.055 * long), (0.036, 0.034, 0.06 * long)], [0.004, 0.0062, 0.0066, 0.0062, 0.004], 6, steps=2), upper, 0.36))
    return out


@model("Five pairs of street shoes on the two shelves of the dance floor's rack, at their places in the prop")
def diner_dance_shoes():
    pairs = ((-0.34, 0.13, dict(upper="#5a3622", sole="#241710", laced=False)), (-0.02, 0.13, dict(upper=INK, sole="#2a2624")), (0.3, 0.13, dict(upper="#7a2430", sole="#241710", laced=False)),
             (-0.3, 0.43, dict(upper="#ece4d0", sole="#b8452f", saddle="#1d1b1c")), (0.12, 0.43, dict(upper="#2f4a7c", sole="#efe9da")))
    for k, (x, y, look) in enumerate(pairs):
        for side in (-1, 1):
            for thing in shoe(**look, long=0.245 + 0.012 * (k % 3)):
                place(thing, [x + side * 0.054, y, 0.004 * side], [0, side * (3 + 2 * (k % 3)), 0])


@model("Three printed flour sacks lying in a heap, 0.9 wide, at their place in the diner's kitchen")
def diner_flour_sacks():
    for k, (x, z, w, h, d, word, turn, y) in enumerate(((-0.2, 0, 0.5, 0.29, 0.5, CHERRY, 0, 0), (0.24, 0.02, 0.4, 0.31, 0.46, TURQUOISE, 12, 0), (-0.12, -0.03, 0.48, 0.27, 0.44, CHERRY, -8, 0.275))):
        body = cushion([w, h, d - 0.06], [0, 0, 0], 0.4, cuts=6)
        def sag(px, py, pz, w=w, h=h, d=d): # Pinched to a seam at the front and back, and flat where it lies.
            t = abs(pz) / ((d - 0.06) / 2)
            pinch = 1 - 0.62 * max(0, t - 0.62) / 0.38
            return [px * (1 + 0.05 * (1 - py / h)), h * 0.42 + (py - h * 0.42) * pinch if t > 0.62 else py, pz]
        bend(body, sag)
        rough_up(body, 0.014, 0.11, k * 5)
        rough_up(body, 0.005, 0.035, k * 7)
        body["smooth"] = 180
        faded = mix("#d6c094", "#ffffff", 0.05 * k)
        things = [tint(body, lambda p, n, faded=faded, k=k: mix(faded, "#a8895a", 0.45 * speck(p, 0.05, k)), 0.95)]
        body.data.update()
        def printed(u0, u1, v0, v1, color, body=body, w=w, h=h): # Laid on the front of the sack, following it.
            def at(u, v):
                x_, y_ = w * (u0 + (u1 - u0) * u), h * (v0 + (v1 - v0) * v)
                found, spot, _, _ = body.ray_cast(Vector((x_, y_, 1)), Vector((0, 0, -1)))
                return [x_, y_, (spot.z if found else 0) + 0.0025]
            things.append(tint(grid(8, 4, at), mix(color, faded, 0.15), 0.95))
        printed(-0.3, 0.3, 0.52, 0.8, word)
        for a, b_, c, d_ in ((-0.22, 0.22, 0.68, 0.74), (-0.14, 0.14, 0.58, 0.63)):
            printed(a, b_, c, d_, "#efe6cc")
            for v in things[-1].data.vertices:
                v.co.z += 0.002
        for s in (-1, 1):
            hem = [[(-0.42 + 0.84 * i / 12) * w, h * 0.42 + 0.004 * math.sin(i * 0.9 + k), s * (d / 2 - 0.018)] for i in range(13)]
            things.append(tint(tube(hem, 0.007, 5, steps=1), "#c2a873", 0.95))
            things += [tint(box([0.012, 0.0035, 0.003], [p_[0], p_[1] + 0.012, p_[2] + s * 0.013], 0), "#efe6cc", 0.95) for p_ in hem[1:-1]]
        for thing in things:
            place(thing, [x, y, z], [0, turn, 0])


@model("A molded owl, 0.28 high, that is put on roofs to keep pigeons away", shade=0.8)
def diner_owl():
    profile = [(0, 0.036, 0.036), (0.012, 0.05, 0.048), (0.05, 0.066, 0.06), (0.095, 0.074, 0.064), (0.135, 0.071, 0.06), (0.165, 0.061, 0.053), (0.185, 0.059, 0.053), (0.212, 0.064, 0.056), (0.237, 0.058, 0.05), (0.253, 0.036, 0.032), (0.258, 0.01, 0.01)]
    fine = []
    for (y0, w0, d0), (y1, w1, d1) in zip(profile, profile[1:]):
        steps = max(1, round((y1 - y0) / 0.0085))
        fine += [(y0 + (y1 - y0) * k / steps, w0 + (w1 - w0) * k / steps, d0 + (d1 - d0) * k / steps) for k in range(steps)]
    fine.append(profile[-1])
    n, rings = 30, []
    for j, (y, w, d) in enumerate(fine): # Feathers: rows of scallops, each row half a step round.
        rings.append([[(w + 0.0026 * math.cos((i + (j % 2)) * math.pi)) * math.cos(-math.tau * i / n), y, (d + 0.0026 * math.cos((i + (j % 2)) * math.pi)) * math.sin(-math.tau * i / n)] for i in range(n)])
    rings = [r[::-1] for r in rings] if False else rings
    body = loft(rings)
    def feathers(p, nrm):
        a = math.atan2(p.x, p.z)
        if p.z > 0 and abs(p.x) < 0.045 - 0.25 * abs(p.y - 0.1) ** 1.2 and 0.03 < p.y < 0.165:
            return mix("#d8c8a2", "#8d7450", 0.75 if (round(p.y / 0.0085) + round(a * 5)) % 3 == 0 else 0.1)
        return mix("#7a6448", "#4a3a28", speck(p, 0.012) * 0.8 + 0.2 * (math.sin(p.y * 370) > 0))
    tint(body, feathers, 0.7)
    for s in (-1, 1):
        disc = lathe([[0.0, 0.007], [0.012, 0.0065], [0.02, 0.0045], [0.0262, 0.0035], [0.029, -0.001], [0.026, -0.006]][::-1], [0, 0, 0], 20)
        tint(disc, lambda p, nrm: mix("#d9ccae", "#8a7352", 0.5 + 0.5 * math.sin(math.atan2(p.x, p.z) * 10)) if math.hypot(p.x, p.z) > 0.013 else "#efe6cc", 0.7)
        place(disc, [s * 0.0245, 0.208, 0.048], [90, s * 20, 0])
        tint(ball([0.0235, 0.0235, 0.013], [s * 0.0265, 0.209, 0.0545], 14, 8), "#e8a020", 0.15)
        tint(ball([0.0125, 0.0125, 0.007], [s * 0.0278, 0.209, 0.0598], 10, 6), "#050505", 0.15)
        brow = tube([(s * 0.004, 0.209, 0.062), (s * 0.02, 0.2265, 0.0605), (s * 0.04, 0.24, 0.046), (s * 0.052, 0.266, 0.024)], [0.004, 0.0065, 0.0085, 0.002], 7, steps=4)
        tint(brow, "#54432f", 0.7)
        rows = []
        for t, w_, y_, z_ in ((0, 0.012, 0.166, 0.012), (0.2, 0.03, 0.15, 0.006), (0.45, 0.036, 0.115, 0.0), (0.7, 0.03, 0.075, -0.008), (0.9, 0.017, 0.042, -0.02), (1, 0.004, 0.024, -0.027)):
            out_ = 0.058 + 0.02 * math.sin(math.pi * min(1, t * 1.15 + 0.1))
            rows.append([[s * (out_ + 0.008 * math.cos(a)), y_, z_ + w_ * math.sin(a) * -s] for a in [math.tau * i / 12 for i in range(12)]])
        wing = loft(rows[::-1])
        tint(wing, lambda p, nrm: mix("#5d4a34", "#36291b", 0.9 if math.sin((p.y + abs(p.z) * 0.6) * 330) > 0.1 else 0.1), 0.7)
        for k in range(3):
            tint(tube([(s * 0.024 + (k - 1) * 0.0085, 0.009, 0.034), (s * 0.024 + (k - 1) * 0.01, 0.009, 0.05), (s * 0.024 + (k - 1) * 0.011, 0.003, 0.058)], [0.005, 0.0048, 0.002], 6, steps=2), "#b08a3c", 0.7)
    beak = loft([[[0.0008, 0.176, 0.066], [-0.0008, 0.176, 0.066], [-0.0008, 0.1765, 0.063], [0.0008, 0.1765, 0.063]], [[0.0045, 0.187, 0.0665], [-0.0045, 0.187, 0.0665], [-0.006, 0.187, 0.05], [0.006, 0.187, 0.05]], [[0.004, 0.2, 0.062], [-0.004, 0.2, 0.062], [-0.005, 0.2, 0.05], [0.005, 0.2, 0.05]]])
    tint(beak, "#3a3228", 0.35)
    tint(lathe([[0, 0], [0.05, 0], [0.052, 0.003], [0.048, 0.009], [0, 0.01]], sides=20), "#4a3a28", 0.7)


@model("A letter jacket of red wool with cream sleeves, hung by its collar at the origin")
def diner_letter_jacket():
    red, pale = "#7a1f2a", "#e6dabd"
    rings = []
    for y, w, d in ((-0.585, 0.33, 0.1), (-0.55, 0.345, 0.115), (-0.53, 0.38, 0.13), (-0.42, 0.385, 0.13), (-0.28, 0.385, 0.125), (-0.16, 0.385, 0.115), (-0.1, 0.37, 0.1), (-0.06, 0.28, 0.085), (-0.035, 0.16, 0.075)):
        rings.append([[(w / 2) * math.cos(a) * (1 + 0.012 * math.sin(a * 7 + y * 9)), y + 0.006 * math.sin(a * 3), -(d / 2) * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)) * (1 + 0.05 * math.sin(a * 5 + y * 20))] for a in [math.tau * i / 28 for i in range(28)]])
    body = finer(loft(rings), 1)
    def wool(p, n):
        if p.y < -0.535:
            return red
        return mix(red, "#54121b", 0.6 * speck(p, 0.025))
    tint(body, wool, 0.9)
    tint(tube([(0.052 * math.cos(a), -0.03 + 0.014 * max(0, -math.sin(a)), 0.036 * math.sin(a)) for a in [math.tau * i / 16 for i in range(16)]], 0.014, 7, closed=True, steps=1), red, 0.9)
    for y, w, d in ((-0.571, 0.338, 0.106), (-0.551, 0.346, 0.115)): # Two stripes round the hem
        around = [((w / 2 + 0.001) * math.cos(a) * (1 + 0.012 * math.sin(a * 7 + y * 9)), y, -(d / 2 + 0.001) * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)) * (1 + 0.05 * math.sin(a * 5 + y * 20))) for a in [math.tau * i / 28 for i in range(28)]]
        tint(tube(around, 0.0036, 4, closed=True, steps=1), pale, 0.9)
    for s in (-1, 1):
        path = [(s * 0.135, -0.085, 0.0), (s * 0.19, -0.13, 0.004), (s * 0.225, -0.26, 0.012), (s * 0.236, -0.4, 0.026), (s * 0.238, -0.5, 0.036)]
        arm = tube(path, [0.05, 0.058, 0.056, 0.05, 0.043], 14, steps=4)
        rough_up(arm, 0.006, 0.05, s)
        tint(arm, lambda p, n: mix(pale, "#b8a883", 0.5 * speck(p, 0.04)), 0.42)
        cuff = tube([(s * 0.238, -0.495, 0.0355), (s * 0.239, -0.55, 0.04)], [0.036, 0.033], 12, steps=2)
        tint(cuff, lambda p, n: pale if -0.532 < p.y < -0.52 else red, 0.9)
        seam = tube([(s * 0.05, -0.06, 0.045), (s * 0.1, -0.13, 0.066), (s * 0.135, -0.2, 0.062)], 0.0018, 4, steps=3)
        tint(seam, "#54121b", 0.9)
        tint(box([0.012, 0.1, 0.004], [s * 0.115, -0.45, 0.0655], 0.001, turn=[0, 0, s * 14]), pale, 0.42) # Pocket edges
    tint(box([0.005, 0.44, 0.004], [0.0, -0.53, 0.0665], 0.001), "#54121b", 0.9)
    for k in range(6):
        steel(cylinder(0.0065, 0.004, [0.008, -0.12 - 0.082 * k, 0.066], 0.001, 10, [90, 0, 0]), "#d8d4c8", 0.3)
    for r0, r1, c, z in ((0.0, 0.0, pale, 0.0),): # The letter: a thick C of chenille.
        big = [(0.047 * math.cos(math.radians(a)) - 0.083, 0.055 * math.sin(math.radians(a)) - 0.205, 0.0655) for a in range(48, 313, 22)]
        tint(tube(big, 0.0125, 7, steps=1), lambda p, n: pale if n.z > 0.35 else INK, 0.95)


@model("What is in the lost and found box: an umbrella, a flat hat, a baby's shoe in bronze and a glove, at their places in the crate")
def diner_lost_things():
    # The umbrella, rolled, with its handle over the rim.
    a, b_ = Vector((-0.24, 0.2, -0.12)), Vector((0.2, 0.36, 0.08))
    way = (b_ - a).normalized()
    side = way.cross(Vector((0, 1, 0))).normalized()
    up = side.cross(way)
    rings = []
    for t, r in ((0.0, 0.006), (0.05, 0.013), (0.3, 0.02), (0.6, 0.026), (0.62, 0.021), (0.66, 0.021), (0.68, 0.027), (0.9, 0.031), (0.97, 0.02), (1.0, 0.008)):
        mid = a.lerp(b_, t)
        rings.append([list(mid + (side * math.cos(-k) + up * math.sin(-k)) * r * (1 + 0.16 * math.cos(k * 8 + t * 5))) for k in [math.tau * i / 24 for i in range(24)]])
    tint(loft(rings), lambda p, n: mix("#1c2b4a", "#101a30", speck(p, 0.02)), 0.75)
    steel(tube([list(a - way * 0.045), list(a + way * 0.01)], [0.0025, 0.004], 6, steps=1))
    steel(tube([list(b_ - way * 0.01), list(b_ + way * 0.06)], 0.004, 6, steps=1))
    hook = b_ + way * 0.05
    tint(tube([list(hook), list(hook + way * 0.05), list(hook + way * 0.085 - up * 0.012), list(hook + way * 0.092 - up * 0.04), list(hook + way * 0.07 - up * 0.052)], 0.0095, 8, steps=4), lambda p, n: mix("#8a5a30", "#5a3418", speck(p, 0.012)), 0.4)
    # The hat: a creased crown and a brim that dips.
    brim = lathe([[0.075, 0.002], [0.12, 0.0], [0.148, 0.004], [0.151, 0.008], [0.147, 0.0095], [0.12, 0.0065], [0.08, 0.012]], sides=32)
    bend(brim, lambda x, y, z: [x, y + 0.9 * x * abs(x) * 0.6 * (1 if x > 0 else -1) - 0.7 * z * z * (1 if z > 0 else -0.2), z])
    crown = lathe([[0.083, 0.006], [0.08, 0.03], [0.077, 0.07], [0.07, 0.092], [0.055, 0.101], [0.03, 0.1], [0, 0.098]], sides=32)
    bend(crown, lambda x, y, z: [x * (1 - 0.16 * max(0, z) / 0.08 * (y > 0.05)), y - (0.024 * math.exp(-(x / 0.022) ** 2) if y > 0.075 else 0), z * 1.08])
    band = lathe([[0.0835, 0.008], [0.082, 0.032]], sides=32)
    bend(band, lambda x, y, z: [x, y, z * 1.08])
    for thing, color in ((brim, "#6a5a44"), (crown, "#6a5a44"), (band, "#2a2018")):
        tint(thing, lambda p, n, c=color: mix(c, "#4a3e2e", 0.4 * speck(p, 0.03)), 0.95)
        place(thing, [-0.1, 0.232, 0.06], [6, 30, -5])
    # The shoe, dipped in bronze.
    for thing in shoe("#9a6a34", "#9a6a34", laced=True, long=0.13, wide=0.055):
        for v in thing.data.vertices:
            v.co.y *= 1.12
        tint(thing, lambda p, n: mix("#b5803f", "#5e3c1a", 0.7 * speck(p, 0.014)), 0.33, 0.85)
        place(thing, [0.14, 0.235, -0.085], [8, 35, 6])
    glove = [tint(ball([0.085, 0.022, 0.1], [0, 0.011, 0], 14, 7), "#8a2c30", 0.9)]
    for i in range(4):
        x, long = -0.03 + i * 0.02, (0.05, 0.062, 0.058, 0.044)[i]
        glove.append(tint(tube([(x, 0.012, -0.03), (x * 1.12, 0.014, -0.045 - long * 0.5), (x * 1.2, 0.008, -0.045 - long)], [0.0105, 0.01, 0.0075], 7, steps=2), "#8a2c30", 0.9))
    glove.append(tint(tube([(-0.03, 0.012, 0.02), (-0.056, 0.013, 0.0), (-0.068, 0.009, -0.026)], [0.014, 0.012, 0.0085], 7, steps=2), "#8a2c30", 0.9))
    glove.append(tint(loft([rounded(0.072, 0.02, 0.009, 0.0), rounded(0.074, 0.022, 0.01, 0.02), rounded(0.08, 0.024, 0.011, 0.045)]), lambda p, n: CREAM if p.y > 0.036 else "#8a2c30", 0.9))
    place(glove[-1], [0, 0.011, 0.04], [90, 0, 0])
    for thing in glove:
        place(thing, [0.08, 0.262, 0.12], [-6, 30, 8])


@model("What makes a bed of the office couch: a Pillow 0.44 wide, a folded Throw 0.6 wide, and Papers, letters crumpled in a basket")
def diner_bedding():
    pillow = cushion([0.46, 0.15, 0.34], [0, -0.012, 0], 0.62, cuts=5)
    bend(pillow, lambda x, y, z: [x, y - 0.03 * math.exp(-(x * x * 0.7 + z * z) / 0.008) * (y > 0.07), z])
    rough_up(pillow, 0.007, 0.08, 4)
    tint(pillow, lambda p, n: mix("#efe6d0", "#b9c8c4", 0.8 if abs((p.x + 0.23) % 0.046 - 0.023) < 0.005 else 0), 0.95)
    throw = []
    for k in range(3):
        fold = cushion([0.6 - 0.012 * k, 0.026, 0.58 - 0.02 * k], [0, 0.02 * k, 0.004 * k], 0.12, cuts=5 if k == 2 else 2)
        rough_up(fold, 0.005, 0.09, k)
        def plaid(p, n):
            u, v = abs((p.x + 0.3) % 0.15 - 0.075), abs((p.z + 0.3) % 0.15 - 0.075)
            return mix("#d8c48e", "#8a4a2c", 0.45 * (u < 0.022) + 0.45 * (v < 0.022))
        throw.append(tint(finer(fold, 1) if k == 2 else fold, plaid, 0.95))
    dice = random.Random(3)
    for i in range(22): # A fringe along the front.
        x = -0.285 + i * 0.027
        throw.append(tint(tube([(x, 0.03, 0.285), (x + dice.uniform(-0.004, 0.004), 0.018, 0.305), (x + dice.uniform(-0.008, 0.008), 0.004, 0.325)], [0.003, 0.0026, 0.0012], 4, steps=1), "#d8c48e", 0.95))
    papers = []
    for i in range(9):
        wad = finer(ball(0.092, [0, 0, 0], 8, 6), 1)
        rough_up(wad, 0.017, 0.022, i * 4)
        wad["smooth"] = 12
        papers.append(place(tint(wad, lambda p, n, i=i: mix("#efe9da", "#7a88a0", 0.55 if speck(p, 0.006, i) > 0.64 else 0), 0.95), [0.06 * math.cos(i * 2.2), 0.155 + 0.02 * i, 0.06 * math.sin(i * 2.2)], [i * 40, i * 70, i * 25]))
    return {"Pillow": [pillow], "Throw": throw, "Papers": papers}


def main() -> None:
    for name in sys.argv[1:] or list(MADE):
        start()
        make, description, more = MADE[name]
        save(name, description, parts=make(), **more)


if __name__ == "__main__":
    main()
