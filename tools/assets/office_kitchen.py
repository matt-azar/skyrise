#!/usr/bin/env python3
"""Shapes the food and packets of the office kitchen: art/models/kitchen_food, one node each.

game/props/kitchen/kitchen_food.gd paints the surfaces c0 and c1 in each brand's colors and
stretches a packet to its size in data/kitchen.json. Words are printed there too.
"""
from tint_kit import *

start(4)
parts = {}
C0 = dict(color="#ffffff", rough=0.31)
C1 = dict(color="#ffffff", rough=0.32)
CLEAR = dict(color="#ffffff", rough=0.33)


def keep(name, *things):
    parts[name] = stand([t for t in things], [len(parts) * 1.0, 0, 0])


def surface(thing, name, shade=None):
    """A surface the game paints, with darker creases from `shade(p, n)`."""
    data = thing.data
    data.update()
    made = data.attributes.new("tint", "FLOAT_VECTOR", "POINT")
    for v in data.vertices:
        s = shade(v.co, v.normal) if shade else 1.0
        made.data[v.index].vector = (s, s, s)
    paint(thing, "#ffffff", {"c0": 0.31, "c1": 0.32, "clear": 0.33}[name], fit="keep")
    thing.data.materials[0].name = name
    return thing


# --- A pillow bag, 0.12 x 0.165 x 0.055

W, H, D = 0.12, 0.165, 0.055


def bag_side(side):
    def at(u, v):
        x, y = 2 * u - 1, 2 * v - 1
        if not side > 0:
            x = -x
        body = max(0.0, (abs(y) - 0.86) / 0.14)
        inner = min(1.0, abs(y) / 0.86)
        fat = max(0, 1 - abs(x) ** 2.4) ** 0.6 * max(0, 1 - inner ** 2.8) ** 0.62
        pucker = math.sin(x * 11 + (2 if y > 0 else 0.7)) * 0.0026 * inner ** 3 * (1 - body) * (1 - x * x) ** 0.5
        dent = (noise.noise(Vector((x * 1.7, y * 2.1, side * 3))) * 0.006 + noise.noise(Vector((x * 4, y * 5, side * 7))) * 0.0022) * fat
        crimp = 0.0007 * math.cos(y * 190) * (1 if body > 0.05 else 0)
        z = side * (0.0008 + D / 2 * fat + pucker * side + dent) + crimp
        pinch = 1 - 0.085 * fat * (1 - inner ** 2)
        tooth = 0.0018 * (1 if round_(u * 16) % 2 else -1) * (1 if abs(y) > 0.999 else 0) * math.copysign(1, y)
        return x * W / 2 * pinch, (y + 1) * H / 2 + tooth, z
    return at


sides = []
for side in (1, -1):
    sheet = grid(16, 18, bag_side(side))
    surface(sheet, "c0", lambda p, n: 0.86 if min(p.y, H - p.y) < 0.0115 and int(p.y / 0.0023) % 2 else 1.0)
    sides.append(sheet)
fin = box([0.011, H * 0.84, 0.0012], [0.006, H * 0.08, -D / 2 - 0.0006], round=0)
bend(fin, lambda x, y, z: [x, y, z + (0.0275 * (1 - max(0, 1 - (abs(2 * y / H - 1) / 0.86) ** 2.8) ** 0.62) if abs(2 * y / H - 1) < 0.86 else 0.0275)])
surface(fin, "c0")
keep("Bag", *sides, fin)


# --- A bar in its wrapper, 0.046 x 0.15 x 0.022

def pillow(v, wide, thick, tall, grip=0.09):
    """One ring of a flow-wrapped bar at v from 0 to 1."""
    end = min(v, 1 - v)
    full = ease(grip * 0.8, grip * 1.9, end)
    ring = []
    for k in range(20):
        a = math.tau * k / 20
        c, s = math.cos(a), math.sin(a)
        x = math.copysign(abs(c) ** 0.45, c) * wide / 2 * (1.06 - 0.06 * full)
        fold = 0.0012 * math.sin(k * 2.6 + v * 9) * ease(0, 1, 1 - full) * (1 if end > grip * 0.8 else 0.25)
        z = -math.copysign(abs(s) ** 0.45, s) * (0.0008 + (thick / 2 - 0.0008) * full) + fold * full
        ring.append([x, v * tall, z])
    return ring


BW, BH, BD = 0.046, 0.15, 0.022
levels = [0, 0.02, 0.04, 0.06, 0.08, 0.1, 0.125, 0.15, 0.18, 0.5, 0.82, 0.85, 0.875, 0.9, 0.92, 0.94, 0.96, 0.98, 1]
rings = [pillow(v, BW, BD, BH) for v in levels]
for ring, sign in ((rings[0], -1), (rings[-1], 1)):
    for k, p in enumerate(ring):
        p[1] += sign * (0.0016 if k % 2 else 0)
whole = loft(rings, smooth=50)
surface(whole, "c0", lambda p, n: 0.84 if min(p.y, BH - p.y) < 0.011 and round_(p.y / 0.003) % 2 else 1.0)
seam = box([0.008, BH * 0.72, 0.001], [0.003, BH * 0.14, -BD / 2 - 0.0006], round=0)
surface(seam, "c0", lambda p, n: 0.9)
bands = []
for y in (0.2, 0.77):
    band = loft([[[p[0] * 1.012, BH * h, p[2] * 1.025] for p in pillow(0.5, BW, BD, BH)] for h in (y, y + 0.03)], caps=False)
    bands.append(surface(band, "c1"))
keep("Bar", whole, seam, *bands)

# The wrapper torn open: its top is ragged and peels outward.
rows = []
for v in (0, 0.02, 0.04, 0.06, 0.08, 0.11, 0.15, 0.2, 0.44, 0.5, 0.55):
    ring = pillow(v, BW, BD, BH)
    peel = ease(0.42, 0.55, v)
    for k, p in enumerate(ring):
        away = Vector((p[0] * 0.5, 0, p[2])).normalized()
        jag = (0.010 * noise.noise(Vector((k * 1.7, 2, 0))) + 0.004 * (1 if k % 2 else -1)) * peel
        p[0] += away.x * peel * 0.007
        p[2] += away.z * peel * 0.012
        p[1] += jag - 0.004 * peel
    rows.append(ring)
torn = loft(rows, caps=False, smooth=60)
inside = copy(torn)
surface(torn, "c0", lambda p, n: 0.84 if p.y < 0.011 and round_(p.y / 0.003) % 2 else 1.0)
for face in inside.data.polygons:
    face.flip()
bend(inside, lambda x, y, z: [x * 0.98, y, z * 0.96])
tint(inside, "#c9ccd0", 0.25)
keep("Wrapper", torn, inside)

# What is in it: scored blocks, from its foot up.
blocks = [box([BW * 0.86, BH * 0.4, BD * 0.62], [0, 0, -0.001], round=0.003)]
for i in range(3):
    blocks.append(box([BW * 0.76, BH * 0.116, 0.007], [0, BH * (0.012 + i * 0.129), BD * 0.29], round=0.0032))
for block in blocks:
    surface(block, "c0", lambda p, n: 0.9 + 0.1 * speck(p, 0.006))
bite = finer(box([BW * 0.8, 0.003, BD * 0.62], [0, BH * 0.399, 0], round=0), 2)
rough_up(bite, 0.002, 0.004)
tint(bite, lambda p, n: mix("#c79a5c", "#7a4a22", speck(p, 0.004, 3)), 0.8)
keep("Stub", *blocks, bite)

# --- A can, 0.066 x 0.12
R = 0.033
foot = lathe([[0, 0.009], [0.018, 0.007], [0.0235, 0.0015], [0.025, 0], [0.027, 0.0015], [0.0322, 0.009], [R, 0.012]], sides=28)
tint(foot, "#c6cace", 0.28, 0.85)
low = surface(lathe([[R, 0.012], [R, 0.036]], sides=28), "c0")
band = surface(lathe([[R + 0.0001, 0.036], [R + 0.0001, 0.043]], sides=28), "c1")
high = surface(lathe([[R, 0.043], [R, 0.104], [0.0322, 0.1075], [0.0278, 0.1145]], sides=28), "c0")
top = lathe([[0.0278, 0.1145], [0.0272, 0.116], [0.0282, 0.1175], [0.0282, 0.119], [0.0272, 0.12], [0.026, 0.119], [0.0252, 0.1155], [0.0235, 0.1148], [0.0225, 0.1162], [0, 0.1162]], sides=28)
tint(top, "#ccd0d3", 0.28, 0.85)
ring = [[0.0075 * math.sin(a) * (1 if math.cos(a) < 0 else 0.86), 0.0118 * -math.cos(a)] for a in [math.tau * k / 14 for k in range(14)]][::-1]
tab = cut(slab(ring, 0.0014, round=0.0004, steps=1), cylinder(0.0042, 0.01, [0, 0.0052, -0.005], round=0, sides=12, turn=[90, 0, 0]))
place(tab, [0, 0.1178, 0.0012], [-90 + 4, 0, 0])
tint(tab, "#d6dadd", 0.25, 0.85)
rivet = tint(cylinder(0.0024, 0.0016, [0, 0.1175, 0], round=0.0006, sides=10), "#d6dadd", 0.28, 0.85)
score = tint(place(slab([[0.0068 * math.sin(a), 0.0088 * math.cos(a)] for a in [-math.tau * k / 14 for k in range(14)]], 0.0003, round=0), [0, 0.1164, 0.0125], [-90, 0, 0]), "#8f9498", 0.28, 0.85)
keep("Can", foot, low, band, high, top, tab, rivet, score)

# --- A bottle of soda, 0.062 x 0.21
R = 0.031
glass = lathe([[0, 0.006], [0.014, 0.005], [0.022, 0], [0.027, 0.002], [0.0305, 0.009], [R, 0.016], [R, 0.03], [0.0295, 0.033], [0.0295, 0.107], [R, 0.11], [R, 0.122], [0.0295, 0.133],
               [0.0235, 0.15], [0.0165, 0.166], [0.0128, 0.178], [0.0122, 0.1865], [0.0148, 0.188], [0.0148, 0.19], [0.0122, 0.1915], [0.0122, 0.199], [0, 0.199]], sides=28)
bend(glass, lambda x, y, z: [x * (1 - 0.07 * max(0, 1 - y / 0.03) * (0.5 + 0.5 * math.cos(5 * math.atan2(x, z)))) , y, z * (1 - 0.07 * max(0, 1 - y / 0.03) * (0.5 + 0.5 * math.cos(5 * math.atan2(x, z))))])
surface(glass, "clear")
label = surface(lathe([[0.0299, 0.036], [0.0302, 0.0365], [0.0302, 0.1035], [0.0299, 0.104]], sides=28), "c1")
keep("Bottle", glass, label)
cap = lathe([[0.0125, 0.1925], [0.0148, 0.1925], [0.015, 0.194], [0.015, 0.208], [0.0138, 0.21], [0, 0.21]], sides=48)
bend(cap, lambda x, y, z: [x * (1 - (0.045 if round_(math.atan2(x, z) / math.tau * 48) % 2 and 0.193 < y < 0.209 else 0)), y, z * (1 - (0.045 if round_(math.atan2(x, z) / math.tau * 48) % 2 and 0.193 < y < 0.209 else 0))])
keep("Cap", surface(cap, "c0"))

# --- A gable-top carton, 0.075 x 0.2 x 0.075
A, B, G, T = 0.0375, 0.156, 0.186, 0.2
body = surface(box([2 * A, B, 2 * A], round=0.0014), "c0", lambda p, n: 0.94 if n.y < -0.5 else 1)
e = 0.0012
front = mesh([[-A, B, A], [A, B, A], [A, G, e], [-A, G, e]], [(0, 1, 2, 3)], smooth=20)
back = mesh([[A, B, -A], [-A, B, -A], [-A, G, -e], [A, G, -e]], [(0, 1, 2, 3)], smooth=20)
gable = [front, back]
for s in (1, -1):
    gable.append(mesh([[s * A, B, A], [s * A, B, -A], [s * A * 0.42, G - 0.004, 0], [s * A, G, e], [s * A, G, -e]],
                      [f if s > 0 else f[::-1] for f in ((0, 1, 2), (0, 2, 3), (1, 4, 2))], smooth=20))
    # The gusset's back, seen under the overhanging slopes.
for thing in gable:
    surface(thing, "c0", lambda p, n: 0.72 if abs(n.x) > 0.5 and p.y > B + 0.01 else 1)
ridge = surface(box([2 * A, T - G + 0.001, 0.0032], [0, G - 0.001, 0], round=0.0006), "c0", lambda p, n: 0.96)
stripe = surface(loft([[[x * (2 * A + 0.0006) / 2, h, z * (2 * A + 0.0006) / 2] for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))] for h in (0.012, 0.034)], caps=False, smooth=20), "c1")
spout = surface(lathe([[0.0125, 0], [0.0125, 0.0015], [0.0108, 0.0025], [0.0108, 0.01], [0.0098, 0.0112], [0, 0.0112]], sides=24), "c1")
place(spout, [0, (B + G) / 2 - 0.0005, A / 2 + 0.0004], [math.degrees(math.atan2(A, G - B)), 0, 0])
keep("Carton", body, *gable, ridge, stripe, spout)

# --- A cardboard box, 0.17 x 0.26 x 0.06, and a tin, 0.2 x 0.07 x 0.13
X, Y, Z = 0.17, 0.26, 0.06
card = finer(box([X, Y - 0.002, Z], round=0), 3)
bend(card, lambda x, y, z: [x, y, z + math.copysign(0.0012, z) * (1 - (2 * x / X) ** 2) * (1 - (2 * y / Y - 1) ** 2)])
surface(soften(card, 0.0009, 1), "c0")
flap = surface(box([X - 0.002, 0.0011, Z * 0.62], [0, Y - 0.0021, Z * 0.18], round=0.0004, steps=1), "c0", lambda p, n: 0.97)
tongue = surface(box([X * 0.3, 0.0008, 0.011], [0, Y - 0.0012, -Z * 0.14], round=0.0003, steps=1), "c0", lambda p, n: 0.9)
lower = surface(loft([[[x * (X + 0.0008) / 2, h, z * (Z + 0.0036) / 2] for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))] for h in (0.014, 0.06)], caps=False, smooth=20), "c1")
keep("Box", card, flap, tongue, lower)

X, Y, Z = 0.2, 0.07, 0.13
tin = loft([rounded(X - 0.006, Z - 0.006, 0.022, 0), rounded(X - 0.003, Z - 0.003, 0.0235, 0.0015), rounded(X - 0.003, Z - 0.003, 0.0235, Y * 0.68)])
lid = loft([rounded(X - 0.004, Z - 0.004, 0.0235, Y * 0.68 - 0.001), rounded(X, Z, 0.025, Y * 0.68), rounded(X + 0.0008, Z + 0.0008, 0.0254, Y * 0.69), rounded(X + 0.0008, Z + 0.0008, 0.0254, Y * 0.72), rounded(X, Z, 0.025, Y * 0.735),
            rounded(X, Z, 0.025, Y - 0.004), rounded(X - 0.003, Z - 0.003, 0.0235, Y - 0.001), rounded(X - 0.008, Z - 0.008, 0.021, Y - 0.0005), rounded(X - 0.012, Z - 0.012, 0.019, Y - 0.003), rounded(X - 0.02, Z - 0.02, 0.015, Y - 0.0022)], smooth=35)
hoop = loft([rounded(X - 0.0024, Z - 0.0024, 0.0238, Y * 0.08), rounded(X - 0.0024, Z - 0.0024, 0.0238, Y * 0.2)], caps=False)
keep("Tin", surface(tin, "c0"), surface(lid, "c0"), surface(hoop, "c1"))

# --- A lunch tub, 0.18 x 0.08 x 0.13. Its lid and what is in it are apart.
X, Y, Z = 0.18, 0.08, 0.13


def tub_ring(out, h):
    k = 0.90 + 0.1 * h / (Y * 0.86)
    return rounded(X * k - 0.006 + out, Z * k - 0.006 + out, 0.02, h, 4)


wall = loft([tub_ring(-0.008, 0.0015), tub_ring(-0.006, 0), tub_ring(-0.002, 0.0008), tub_ring(0, 0.004), tub_ring(0, Y * 0.8), tub_ring(0.006, Y * 0.82), tub_ring(0.006, Y * 0.85), tub_ring(-0.003, Y * 0.85), tub_ring(-0.0036, Y * 0.8),
             tub_ring(-0.0036, 0.006), tub_ring(-0.009, 0.0026)], smooth=45)
keep("Tub", surface(wall, "clear"))
seal = loft([tub_ring(0.0075, Y * 0.81), tub_ring(0.009, Y * 0.82), tub_ring(0.009, Y * 0.9), tub_ring(0.0065, Y * 0.925), tub_ring(-0.012, Y * 0.925), tub_ring(-0.016, Y * 0.965), tub_ring(-0.019, Y * 0.975), tub_ring(-0.026, Y * 0.972)], smooth=40)
clips = []
for s in (1, -1):
    clip = box([0.012, 0.003, 0.05], round=0.0012)
    bend(clip, lambda x, y, z: [x, y - 0.25 * max(0, x + 0.004), z])
    place(clip, [s * (X / 2 + 0.0045), Y * 0.86, 0], [0, 0 if s > 0 else 180, 0])
    clips.append(surface(clip, "c1"))
keep("Lid", surface(seal, "c1"), *clips)


def filling(top, color, rough=0.4, cells=22, radius=0.018):
    """Food in the tub up to top(x, z), seen through its sides too."""
    a, c = X * 0.93 / 2 - 0.0065, Z * 0.93 / 2 - 0.0065

    def edge(u, v):
        x, z = 2 * u - 1, 1 - 2 * v
        # A square bent into a rounded rectangle.
        px, pz = x * a, z * c
        ax, az = abs(px) - (a - radius), abs(pz) - (c - radius)
        if ax > 0 and az > 0:
            far = math.hypot(ax, az)
            pull = max(ax, az) / far
            px, pz = math.copysign(a - radius + ax * pull, px), math.copysign(c - radius + az * pull, pz)
        return px, pz
    rows = max(8, round_(cells * Z / X))
    surface_top = grid(cells, rows, lambda u, v: (edge(u, v)[0], top(*edge(u, v)), edge(u, v)[1]))
    rim = [(i / cells, 0) for i in range(cells)] + [(1, j / rows) for j in range(rows)] + [(1 - i / cells, 1) for i in range(cells)] + [(0, 1 - j / rows) for j in range(rows)]
    hull = []
    for share in (0, 1):
        for u, v in rim:
            x, z = edge(u, v)
            k = 0.955 if share == 0 else 1
            hull.append([x * k, 0.007 if share == 0 else top(x, z), z * k])
    n = len(rim)
    skirt = mesh(hull, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "skirt", 60)
    for thing in (surface_top, skirt):
        tint(thing, color, rough)
    return [surface_top, skirt]


def scatter(count, seed, gap, ax=0.072, az=0.045):
    """Spots at least `gap` apart."""
    dice, found = random.Random(seed), []
    for _ in range(count * 60):
        p = (dice.uniform(-ax, ax), dice.uniform(-az, az))
        if all(math.hypot(p[0] - q[0], p[1] - q[1]) > gap for q in found):
            found.append(p)
        if len(found) == count:
            break
    return found


def rice_or_sauce(x, z):
    edge = ease(-0.012, 0.012, x + 0.012 + 0.01 * noise.noise(Vector((z * 40, 0, 0))))
    rice = 0.047 + 0.007 * (speck((x, 0, z), 0.03, 2) - 0.5) + 0.0035 * speck((x, 0, z), 0.007, 5)
    return rice * (1 - edge) + (0.040 + 0.002 * speck((x, 0, z), 0.02, 1)) * edge


def rice_or_sauce_color(p, n):
    edge = ease(-0.010, 0.010, p.x + 0.010 + 0.01 * noise.noise(Vector((p.z * 40, 0, 0))))
    return mix(mix("#efe6cf", "#d9caa4", speck(p, 0.006, 4)), mix("#b4600f", "#d98a22", speck(p, 0.012, 1)), edge)


curry = filling(rice_or_sauce, rice_or_sauce_color, 0.35, 26)
dice = random.Random(3)
for i, (x, z) in enumerate(scatter(9, 11, 0.019, 0.034, 0.042)):
    lump = box([dice.uniform(0.014, 0.02), dice.uniform(0.012, 0.016), dice.uniform(0.014, 0.019)], round=0.004)
    place(lump, [x + 0.041, 0.034, z], [dice.uniform(-25, 25), dice.uniform(0, 90), dice.uniform(-25, 25)])
    curry.append(tint(lump, lambda p, n: mix("#c87a1c", "#e6b85a", speck(p, 0.01, 2) + n.y * 0.3), 0.35))
for i, (x, z) in enumerate(scatter(16, 5, 0.008, 0.038, 0.046)):
    curry.append(tint(ball(0.0072, [x + 0.038, 0.0425, z], 8, 5), "#6f9436", 0.35))
keep("FillCurry", *curry)


def leaf(size, seed, turn, at, color):
    dice = random.Random(seed)
    a, b, c = dice.uniform(0, 6), dice.uniform(0, 6), dice.uniform(0.6, 1.4)

    def shape(u, v):
        x, z = 2 * u - 1, 2 * v - 1
        k = math.sqrt(max(0, 1 - z * z / 2)), math.sqrt(max(0, 1 - x * x / 2))
        x, z = x * k[0], z * k[1]
        far = math.hypot(x, z)
        frill = 0.16 * far ** 3 * math.sin(math.atan2(z, x) * 7 + a)
        return x * size, (0.45 * c * x * x + frill + 0.1 * math.sin(z * 4 + b)) * size, -z * size
    sheet = grid(7, 7, shape)
    under = copy(sheet)
    for face in under.data.polygons:
        face.flip()
    under.data.update()
    out = []
    for thing in (sheet, under):
        tint(thing, lambda p, n: mix("#dfe6a8", color, ease(0.0, 0.7, math.hypot(p.x, p.z) / size) * 0.9 + 0.2 * speck(p, 0.01, seed)), 0.45)
        out.append(place(thing, at, turn))
    return out


salad = filling(lambda x, z: 0.030 + 0.006 * speck((x, 0, z), 0.02), lambda p, n: mix("#5d7a26", "#a9bd58", speck(p, 0.014, 2)), 0.5, 14)
for i, (x, z) in enumerate(scatter(15, 8, 0.022, 0.066, 0.042)):
    salad += leaf(dice.uniform(0.016, 0.022), i, [dice.uniform(-35, 35), dice.uniform(0, 360), dice.uniform(-35, 35)], [x, 0.036 + dice.uniform(0, 0.007), z], ["#6d9a2c", "#86ab3a", "#5b8424"][i % 3])
for i, (x, z) in enumerate(scatter(6, 21, 0.034, 0.055, 0.032)):
    slice_ = lathe([[0, 0], [0.013, 0], [0.0145, 0.0005], [0.0145, 0.003], [0.013, 0.0035], [0, 0.0035]], sides=14)
    tint(slice_, lambda p, n: mix("#e2ecc0", "#3f6a24", ease(0.0122, 0.0143, math.hypot(p.x, p.z))), 0.35)
    salad.append(place(slice_, [x, 0.046, z], [dice.uniform(-35, 35), 0, dice.uniform(-35, 35)]))
keep("FillSalad", *salad)

soup = filling(lambda x, z: 0.054 + 0.0012 * noise.noise(Vector((x * 50, z * 50, 1))) + 0.003 * ease(0.9, 1.0, max(abs(x) / 0.077, abs(z) / 0.054)),
               lambda p, n: mix("#b23a12", "#d5682a", 0.6 * speck(p, 0.02, 3) + 0.5 * ease(0.85, 1.0, max(abs(p.x) / 0.077, abs(p.z) / 0.054))), 0.18, 20)
for i, (x, z) in enumerate(scatter(7, 4, 0.025, 0.055, 0.035)):
    soup += [place(part, [0, 0, 0]) for part in leaf(dice.uniform(0.006, 0.009), 40 + i, [dice.uniform(-8, 8), dice.uniform(0, 360), 0], [x, 0.0556, z], "#3f6a24")]
keep("FillSoup", *soup)

snow = ball(0.066, [0, 0.036, 0], 20, 14, change=lambda w: 1 + 0.05 * noise.noise(w * 2.1) + 0.035 * noise.noise(w * 6))
keep("Snowball", tint(snow, lambda p, n: mix("#ffffff", "#d5e2ea", ease(0.45, 0.75, speck(p, 0.009, 3))), 0.85),
     *(tint(ball(dice.uniform(0.005, 0.011), [x, 0.009, z], 6, 4, change=lambda w: 1 + 0.2 * noise.noise(w * 3)), "#eef4f8", 0.85) for x, z in scatter(12, 9, 0.02, 0.066, 0.045) if math.hypot(x, z) > 0.034))

# --- Half an egg sandwich, 0.12 x 0.12 x 0.05, its square corner at the lower left
S = 0.12


def triangle(size, corner, cuts_in=0.0):
    """The outline of a slice cut corner to corner, with round crusts and sharp cut ends."""
    a, r, g = size / 2 - cuts_in, corner, cuts_in
    line = [[-a + r - r * math.cos(t), r - r * math.sin(t) + g] for t in [math.pi / 2 * k / 4 for k in range(5)]] # The square corner.
    return line + [[a - 0.004, g], [a - 0.002, g + 0.003], [-a + 0.003, size - g - 0.002], [-a, size - g - 0.004]]


loaf = []
for s in (1, -1):
    bread = slab(triangle(S, 0.014), 0.0135, [0, 0, s * 0.0172], round=0.0022)
    finer(bread, 1)

    def toast(p, n):
        crust = max(ease(0.0035, 0.0012, p.y), ease(0.0035, 0.0012, p.x + S / 2)) if n.z ** 2 < 0.9 else 0
        near = math.hypot(max(0, 0.014 - (p.x + S / 2)), max(0, 0.014 - p.y))
        crust = max(crust, ease(0.0115, 0.0135, near)) if p.x + S / 2 < 0.014 and p.y < 0.014 else crust
        return mix(mix("#f3e6c4", "#e4d0a2", speck(p, 0.005, s)), "#a8692c", crust)
    loaf.append(tint(bread, toast, 0.9))


def egg_edge(t):
    """Along the cut, then down behind the crusts."""
    return t


egg = finer(slab(triangle(S, 0.013, 0.0035), 0.0215, round=0.004), 2)
rough_up(egg, 0.0035, 0.011, 3)
loaf.append(tint(egg, lambda p, n: mix(mix("#f2d24e", "#e7b52c", speck(p, 0.008, 1)), "#fbf7ea", ease(0.52, 0.62, speck(p, 0.011, 5))), 0.5))
for i in range(12): # Cress along the cut.
    t = dice.uniform(0.08, 0.92)
    x, y = S / 2 - S * t, S * t
    loaf.append(tint(ball([0.006, 0.0015, 0.004], [x + 0.0005, y + 0.0005, dice.uniform(-0.009, 0.009)], 6, 4, [dice.uniform(0, 90), dice.uniform(0, 90), 45]), "#5f8a2c", 0.6))
keep("Sandwich", *loaf)

# --- A pot with a foil lid, 0.09 x 0.1. Its foil and what is in it are apart.
R, Y = 0.045, 0.1
pot = lathe([[0, 0.004], [R * 0.66, 0.004], [R * 0.7, 0], [R * 0.735, 0.001], [R * 0.75, 0.006], [R * 0.765, 0.014], [R * 0.90, Y * 0.86], [R * 0.93, Y * 0.875], [R * 0.935, Y * 0.95], [R * 0.99, Y * 0.955], [R, Y * 0.967], [R * 0.99, Y * 0.98], [R * 0.93, Y * 0.98],
             [R * 0.915, Y * 0.95], [R * 0.73, 0.008], [0, 0.008]], sides=32)
band = lathe([[R * 0.7855, 0.02], [R * 0.8235, 0.04]], sides=32)
keep("Pot", surface(pot, "c0"), surface(band, "c1"))


def foil_at(u, v):
    a, r = math.tau * u, (1 - v)
    edge = R * (1.035 + 0.012 * math.sin(a * 17))
    tab = 0.013 * max(0, math.cos(a - 0.6)) ** 40
    far = r * (edge + tab)
    lift = 0.0009 * math.sin(a * 17) * ease(0.8, 1, r) - 0.004 * ease(0.96, 1, r) + 0.0006 * noise.noise(Vector((far * math.sin(a), far * math.cos(a), 0)) / 0.012)
    return far * math.sin(a), Y * 0.985 + lift + 0.0008, far * math.cos(a)


foil = grid(68, 5, foil_at)
keep("Foil", tint(foil, "#cfd3d6", 0.3, 0.8))


def pot_fill(height, color, rough, sides=32, rings=10):
    top_r = R * 0.895
    top = grid(sides, rings, lambda u, v: ((1 - v) * top_r * math.sin(math.tau * u), height((1 - v) * top_r, math.tau * u), (1 - v) * top_r * math.cos(math.tau * u)))
    return tint(top, color, rough)


keep("PotCream", pot_fill(lambda r, a: Y * 0.8 + 0.0022 * math.sin(a - r * 260) * ease(0.001, 0.01, r) * ease(0.041, 0.03, r) + 0.004 * ease(0.012, 0, r),
                          lambda p, n: mix("#fbf8f0", "#e9e2d0", ease(0.99, 0.9, n.y)), 0.35, 36, 12))
scoop = pot_fill(lambda r, a: Y * 0.79 + 0.006 * abs(noise.noise(Vector((r * math.sin(a) * 90, r * math.cos(a) * 25, 2)))) - 0.012 * ease(0.022, 0.005, math.hypot(r * math.sin(a) - 0.012, (r * math.cos(a) - 0.008) * 0.7)),
                 lambda p, n: mix("#fbf0cf", "#ecd9a4", speck(p, 0.005, 2)), 0.5, 32, 12)
keep("PotIce", scoop)
nest = [pot_fill(lambda r, a: Y * 0.72, "#c08a34", 0.25, 20, 2)]
for i in range(9):
    turn, off, level = dice.uniform(0, math.tau), dice.uniform(0.008, 0.02), Y * (0.735 + 0.007 * (i % 4))
    path = []
    for k in range(9):
        t = turn + k * 0.72
        r = min(0.035, off + 0.006 * math.sin(k * 1.9 + i) + 0.011)
        path.append([r * math.sin(t), level + 0.0035 * math.sin(k * 2.3 + i), r * math.cos(t)])
    nest.append(tint(tube(path, 0.0021, 5, steps=3), lambda p, n: mix("#ecca74", "#d5a348", speck(p, 0.01, i)), 0.35))
for x, z in scatter(9, 6, 0.012, 0.028, 0.028):
    nest.append(tint(box([0.004, 0.003, 0.004], [x, Y * 0.76, z], round=0.0008, steps=1, turn=[20, x * 9000, 10]), ["#c65a1c", "#7d9a34"][len(nest) % 2], 0.5))
keep("PotNoodles", *nest)

# --- Loose things: a spoon, a sponge
bowl = grid(10, 12, lambda u, v: (lambda x, z: (x * math.sqrt(max(0, 1 - z * z / 2)) * 0.0185 * (1 - 0.12 * z), 0.0085 - 0.0095 * max(0, 1 - (x * x + z * z) * 0.62) ** 0.8, -z * math.sqrt(max(0, 1 - x * x / 2)) * 0.0265 - 0.062))(2 * u - 1, 2 * v - 1))
solid = bowl.modifiers.new("t", "SOLIDIFY")
solid.thickness = 0.0011
apply(bowl)
grip = loft([[[w * c, h + t * s, z] for c, s in ((1, -0.3), (0.6, -1), (-0.6, -1), (-1, -0.3), (-0.8, 1), (0.8, 1))] for z, w, h, t in
             ((-0.0405, 0.0035, 0.0085, 0.0011), (-0.03, 0.0026, 0.0125, 0.0013), (-0.005, 0.0027, 0.0145, 0.0013), (0.04, 0.0042, 0.0105, 0.0011), (0.075, 0.0066, 0.006, 0.0009), (0.086, 0.0058, 0.0047, 0.0009), (0.09, 0.0025, 0.0042, 0.0008))])
keep("Spoon", tint(bowl, "#d6d8da", 0.16, 0.95), tint(grip, "#d6d8da", 0.16, 0.95))
foam = finer(box([0.11, 0.024, 0.07], round=0.004), 2)
rough_up(foam, 0.0016, 0.006, 2)
scrub = finer(box([0.109, 0.008, 0.069], [0, 0.0225, 0], round=0.002), 2)
rough_up(scrub, 0.0018, 0.004, 5)
keep("Sponge", tint(foam, lambda p, n: mix("#e6b24c", "#b27a20", ease(0.6, 0.75, speck(p, 0.0045, 1))), 0.95), tint(scrub, lambda p, n: mix("#2f4a38", "#1c2a22", speck(p, 0.003, 1)), 1.0))

save("kitchen_food", "Packets, tubs and food of the office kitchen", parts=parts, shade=0.55)
