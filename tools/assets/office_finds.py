#!/usr/bin/env python3
"""Shapes the small things in Halvorsen Tate's drawers: art/models/office_finds, one node each.
game/props/office_machines/office_items.gd hands them out."""
from tint_kit import *

start(7)
parts = {}
dice = random.Random(5)


def keep(name, *things):
    parts[name] = stand(list(things), [len(parts) * 1.0, 0, 0])


def lofted(rows, smooth=60, caps=True):
    thing = loft(rows, caps, smooth)
    return thing


def pill(wide, tall, z, y=0.0, power=0.6, count=16, x=0.0):
    """An upright ring across a thing that lies along z."""
    ring = []
    for k in range(count):
        a = math.tau * k / count
        ring.append([x + math.copysign(abs(math.cos(a)) ** power, math.cos(a)) * wide / 2, y + tall / 2 + math.copysign(abs(math.sin(a)) ** power, math.sin(a)) * tall / 2, z])
    return ring


# --- Stapler, its mouth toward -z
base = lofted([pill(0.034, 0.006, -0.078, 0.001), pill(0.04, 0.0095, -0.07, 0.0005), pill(0.04, 0.0095, 0.05), pill(0.034, 0.012, 0.072), pill(0.03, 0.01, 0.076, 0.001)])
anvil = box([0.016, 0.0016, 0.012], [0, 0.0094, -0.064], round=0.0005, steps=1)
arm = lofted([pill(0.012, 0.009, -0.081, 0.034), pill(0.021, 0.0135, -0.078, 0.0315), pill(0.026, 0.0175, -0.06, 0.029), pill(0.027, 0.019, -0.01, 0.0265), pill(0.028, 0.02, 0.035, 0.023), pill(0.027, 0.02, 0.058, 0.019), pill(0.02, 0.014, 0.069, 0.017), pill(0.012, 0.008, 0.072, 0.0195)])
magazine = box([0.0135, 0.0095, 0.128], [0, 0.0215, -0.013], round=0.0008, steps=1, turn=[4.5, 0, 0])
hinge = [box([0.0022, 0.026, 0.03], [s * 0.0152, 0.007, 0.05], round=0.003) for s in (1, -1)]
pin = cylinder(0.0035, 0.036, [-0.018, 0.026, 0.053], round=0.0008, sides=10, turn=[0, 0, -90])
tint([base][0], "#17181a", 0.5)
tint(arm, "#d5832a", 0.34)
for thing in (anvil, magazine, *hinge, pin):
    tint(thing, "#c9ccd0", 0.25, 0.9)
keep("Stapler", base, arm, anvil, magazine, *hinge, pin)

# --- Snow globe, without its glass: base, little tower, drifts
foot = lathe([[0, 0], [0.041, 0], [0.0425, 0.002], [0.0425, 0.005], [0.039, 0.0075], [0.037, 0.013], [0.0385, 0.018], [0.0385, 0.0215], [0.0365, 0.0235], [0.0325, 0.0245], [0, 0.0245]], sides=28)
tint(foot, lambda p, n: mix("#4a2a18", "#6a4026", speck((p.x * 0.2, p.y * 3, p.z * 0.2), 0.006)), 0.35)
drift = lathe([[0, 0.031], [0.012, 0.0305], [0.022, 0.0285], [0.0265, 0.026], [0.0275, 0.0243]], sides=18)
rough_up(drift, 0.0025, 0.012, 2)
tint(drift, "#f2f6fa", 0.9)
tower = []
for w, y, h in ((0.02, 0.028, 0.012), (0.016, 0.04, 0.018), (0.012, 0.058, 0.014), (0.0075, 0.072, 0.007)):
    block = box([w, h, w], [0, y, 0], round=0.0007, steps=1)
    tower.append(tint(block, "#3d4a55", 0.4))
    for s in range(4):
        for i in range(max(2, int(w / 0.0045))):
            count = max(2, int(w / 0.0045))
            strip = box([0.0013, h * 0.84, 0.0005], [(i - (count - 1) / 2) * w / count, y + h * 0.08, w / 2 + 0.0001], round=0)
            place(strip, [0, 0, 0], [0, s * 90, 0])
            tower.append(tint(strip, "#f0c868", 0.4))
    cap = tint(box([w * 0.96, 0.0012, w * 0.96], [0, y + h - 0.0002, 0], round=0.0005, steps=1), "#f2f6fa", 0.9)
    tower.append(cap)
tower.append(tint(tube([[0, 0.078, 0], [0, 0.0905, 0]], [0.0009, 0.0003], 6, steps=1), "#c9ccd0", 0.3))
trees = []
for a, r, h in ((0.8, 0.017, 0.016), (2.4, 0.019, 0.013), (3.9, 0.016, 0.015), (5.4, 0.02, 0.012)):
    for k in range(3):
        cone = lathe([[0, h * (0.05 + 0.27 * k)], [h * (0.34 - 0.08 * k), h * (0.07 + 0.27 * k)], [0, h * (0.5 + 0.25 * k)]], [r * math.sin(a), 0.027, r * math.cos(a)], 9)
        trees.append(tint(cone, lambda p, n: mix("#2c5a3c", "#eef4f4", ease(0.5, 0.8, speck(p, 0.004, a))), 0.8))
keep("SnowGlobe", foot, drift, *tower, *trees)

# --- A knitted mitten, palm down, fingers toward -z
def knit(p, n):
    row = 0.5 + 0.5 * math.sin(p.z * 1650 + 1.2 * math.sin(p.x * 1500))
    band = -0.016 < p.z < 0.004
    snow = band and (int((p.x + 0.1) / 0.0055) + int((p.z + 0.1) / 0.0055)) % 2 == 0
    return mix("#efe6d4" if snow else "#b0402c", "#6d2318" if not snow else "#cbbfa6", row * 0.55)


def flat_ring(wide, thick, z, x=0.0, count=26):
    return [[x + math.cos(math.tau * k / count) * wide / 2, max(0.0004, thick / 2 + math.copysign(abs(math.sin(math.tau * k / count)) ** 0.8, math.sin(math.tau * k / count)) * thick / 2), z] for k in range(count)]


hand = [flat_ring(w, t, z) for z, w, t in [(-0.0655 + 0.0705 * (i / 22), 0.066 * max(0.12, 1 - max(0, (7 - i) / 7.4) ** 2.6) ** 0.5 * (1 - 0.05 * max(0, i - 15) / 7), 0.021 * max(0.25, 1 - max(0, (5 - i) / 5.4) ** 2) ** 0.5) for i in range(23)]]
body = lofted(hand)
rough_up(body, 0.0014, 0.02, 4)
tint(body, knit, 0.98)
thumb = lofted([flat_ring(w, t, z, count=14) for z, w, t in ((-0.026, 0.007, 0.007), (-0.0235, 0.015, 0.012), (-0.018, 0.0205, 0.015), (-0.006, 0.023, 0.017), (0.012, 0.024, 0.017), (0.026, 0.02, 0.014))])
place(thumb, [0.034, 0.0018, -0.004], [0, -32, 0])
tint(thumb, knit, 0.98)
cuff = lofted([flat_ring(w, t, z, count=36) for z, w, t in ((0.002, 0.056, 0.02), (0.004, 0.061, 0.0245), (0.018, 0.062, 0.0255), (0.032, 0.062, 0.0255), (0.0355, 0.059, 0.024), (0.0345, 0.052, 0.018), (0.02, 0.05, 0.015))], caps=False)
bend(cuff, lambda x, y, z: [x, y + (0.0011 if round_(math.atan2(y - 0.0125, x) / math.tau * 36) % 2 else 0), z])
tint(cuff, lambda p, n: mix("#efe6d4", "#b5a88e", 1.0 if round_(math.atan2(p.y - 0.0125, p.x) / math.tau * 36) % 2 else 0.0), 0.98)
hollow = tint(place(slab([[math.cos(math.tau * k / 18) * 0.0255, math.sin(math.tau * k / 18) * 0.0075] for k in range(18)], 0.001, round=0), [0, 0.0125, 0.0215]), "#3a1610", 1.0)
keep("Mitten", body, thumb, cuff, hollow)

# --- Harmonica, its holes toward +z
comb = tint(box([0.1, 0.0075, 0.024], [0, 0.0088, 0], round=0.0008, steps=1), "#6a3a24", 0.55)
holes = [tint(box([0.0056, 0.0052, 0.003], [-0.0405 + i * 0.009, 0.01, 0.0112], round=0), "#0c0908", 0.95) for i in range(10)]
covers = []
for s in (1, -1):
    rows = []
    for z, h in ((0.0125, 0.0004), (0.0118, 0.0028), (0.009, 0.0058), (0.004, 0.0074), (-0.003, 0.0076), (-0.009, 0.0068), (-0.0125, 0.0052)):
        rows.append((z, h))
    top = grid(12, 6, lambda u, v: ((u - 0.5) * 0.094, (lambda j: rows[j][1] * (1 if 0.04 < u < 0.96 else 0.25) + (0.0006 if 0.25 < u < 0.75 and 2 <= j <= 4 else 0))(round_(v * 6)), rows[round_(v * 6)][0]))
    solid = top.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.0007
    apply(top)
    if s < 0:
        place(top, [0, 0, 0], [0, 0, 180])
        bend(top, lambda x, y, z: [x, y + 0.0086, z])
    else:
        place(top, [0, 0.0164, 0])
    covers.append(tint(top, "#cdd0d3", 0.18, 0.95))
plates = [tint(box([0.1, 0.0009, 0.0245], [0, y, 0], round=0.0003, steps=1), "#b9954a", 0.3, 0.9) for y in (0.0079, 0.0162)]
nails = [tint(ball([0.004, 0.0018, 0.004], [s * 0.0475, 0.0174, 0.0], 8, 4), "#cdd0d3", 0.2, 0.95) for s in (1, -1)]
keep("Harmonica", comb, *holes, *covers, *plates, *nails)

# --- Flashlight along z, its lens toward -z. The game lights the lens.
def spun(outline, color, rough, metal=0.0, sides=22, seed=0):
    thing = lathe(outline, sides=sides)
    tint(thing, color, rough, metal)
    return place(thing, [0, 0.019, 0], [-90, 0, 0])


barrel = lathe([[0, -0.082], [0.009, -0.082], [0.0122, -0.0795], [0.0128, -0.077], [0.0128, -0.07], [0.0122, -0.069]] + [[0.0128 + 0.0005 * (k % 2), -0.066 + k * 0.0032] for k in range(24)] + [[0.0128, 0.0115], [0.0128, 0.022], [0.015, 0.027]], sides=20)
tint(barrel, "#c98a2c", 0.36, 0.25)
tail = lathe([[0, -0.0835], [0.0095, -0.0835], [0.0135, -0.082], [0.0142, -0.079], [0.0142, -0.07], [0.0125, -0.0685]], sides=20)
head = lathe([[0.0145, 0.024], [0.0155, 0.026], [0.0192, 0.044], [0.0205, 0.0475], [0.0205, 0.0535], [0.0192, 0.0565], [0.0175, 0.0565], [0.0168, 0.0535], [0.0035, 0.046]], sides=24)
for thing in (tail, head):
    tint(thing, "#18191b", 0.45)
switch = [tint(box([0.009, 0.003, 0.026], [0, 0.0308, 0.008], round=0.0014), "#18191b", 0.45), tint(box([0.006, 0.0024, 0.008], [0, 0.0334, 0.004], round=0.001), "#a02a20", 0.4)]
for thing in (barrel, tail, head):
    place(thing, [0, 0.0205, -0.012], [-90, 0, 0])
keep("Flashlight", barrel, tail, head, *switch)

# --- Rubber band ball
core = ball(0.069, [0, 0.036, 0], 16, 10)
things = [tint(core, "#9c7446", 0.85)]
for i in range(22):
    turn = [dice.uniform(0, 360) for _ in range(3)]
    r, w = 0.0345 + 0.0011 * (i % 3), dice.uniform(0.0014, 0.0028)
    off = dice.uniform(-0.012, 0.012)
    rr = math.sqrt(max(0, r * r - off * off))
    band = loft([[[math.cos(math.tau * k / 26) * (rr + q), off + h, -math.sin(math.tau * k / 26) * (rr + q)] for k in range(26)] for q, h in ((-0.002, -w), (0.0007, -w), (0.001, 0), (0.0007, w), (-0.002, w))], caps=False)
    place(band, [0, 0.036, 0], turn)
    things.append(tint(band, ["#c25b3a", "#3d5c86", "#d9a441", "#b98a55", "#5f8a55", "#b98a55"][i % 6], 0.75))
keep("RubberBands", *things)

# --- Remote clicker, pointing to -z
shell = lofted([pill(0.018, 0.008, -0.0585, 0.003), pill(0.027, 0.0125, -0.055, 0.001), pill(0.0315, 0.015, -0.045), pill(0.033, 0.0165, -0.02), pill(0.031, 0.0165, 0.02), pill(0.032, 0.0155, 0.045), pill(0.027, 0.012, 0.0545, 0.001), pill(0.018, 0.007, 0.0575, 0.003)])
tint(shell, "#1b1c1e", 0.48)
keys = [tint(box([0.0175, 0.0035, 0.025], [0, 0.0148, -0.022], round=0.0016), "#d98a2b", 0.4), tint(box([0.0175, 0.003, 0.0145], [0, 0.0148, 0.005], round=0.0014), "#6a6c70", 0.4),
        tint(ball([0.0045, 0.002, 0.0045], [0, 0.0163, 0.024], 8, 4), "#b02a20", 0.3), tint(box([0.013, 0.004, 0.0025], [0, 0.0055, -0.058], round=0.0008), "#3a1014", 0.15)]
keep("Clicker", shell, *keys)

# --- Hotel room key on its fob
fob = slab([[0.0165 * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), 0.029 * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a))] for a in [math.tau * k / 24 for k in range(24)]], 0.0055, round=0.0012)
place(fob, [0, 0.0042, 0.03], [-90, 0, 0])
tint(fob, "#c8862a", 0.4)
rim = tint(tube([[math.cos(a) * 0.0036, 0.0074, 0.0058 + math.sin(a) * 0.0036] for a in [math.tau * k / 10 for k in range(10)]], 0.0008, 5, closed=True, steps=1), "#cdd0d3", 0.2, 0.95)
link = tint(tube([[0, 0.0066, 0.006], [0.0035, 0.0072, -0.001], [0.0025, 0.004, -0.0085], [-0.0015, 0.0008, -0.0105], [-0.0035, 0.003, -0.003]], 0.0008, 6, closed=True, steps=4), "#cdd0d3", 0.2, 0.95)
bow = tube([[math.cos(a) * 0.0085, 0.004, -0.0195 + math.sin(a) * 0.0105] for a in [math.tau * k / 16 for k in range(16)]], 0.0021, 7, closed=True, steps=1)
stem = lathe([[0.0032, 0], [0.0032, 0.0015], [0.0024, 0.0025], [0.0024, 0.034], [0.0028, 0.035], [0.0024, 0.036], [0, 0.0365]], sides=10)
place(stem, [0, 0.004, -0.0295], [-90, 0, 0])
bit = slab([[0, 0], [0.0095, 0], [0.0095, 0.0025], [0.0072, 0.0025], [0.0072, 0.0042], [0.0095, 0.0042], [0.0095, 0.0088], [0, 0.0088]], 0.0017, round=0.0003, steps=1)
place(bit, [0.0018, 0.004, -0.0525], [-90, 0, 0])
for thing in (bow, stem, bit):
    tint(thing, "#c4c0b4", 0.28, 0.9)
keep("RoomKey", fob, rim, link, bow, stem, bit)

# --- Desk bell
plate = tint(lathe([[0, 0], [0.036, 0], [0.0375, 0.0015], [0.0375, 0.0045], [0.034, 0.0075], [0.01, 0.0095], [0, 0.0095]], sides=26), "#18191b", 0.45)
dome = tint(lathe([[0.031, 0.0125], [0.0342, 0.0112], [0.0348, 0.0125], [0.0332, 0.017], [0.0305, 0.025], [0.024, 0.0335], [0.014, 0.0395], [0.0045, 0.0415], [0, 0.0416]], sides=26), "#cdd0d3", 0.14, 0.95)
knob = tint(lathe([[0.0032, 0.0405], [0.0032, 0.0465], [0.0062, 0.0478], [0.0072, 0.05], [0.006, 0.0525], [0.0025, 0.054], [0, 0.0542]], sides=14), "#cdd0d3", 0.14, 0.95)
keep("DeskBell", plate, dome, knob)

# --- Cut glass whiskey decanter (glass apart from what is in it) and a tumbler
def cut_glass(outline, low, high, sides=24, deep=0.0016):
    thing = lathe(outline, sides=sides, sharp=20)
    return bend(thing, lambda x, y, z: [x * (1 - deep / 0.05 * (round_(math.atan2(x, z) / math.tau * sides) % 2) * (low < y < high)), y, z * (1 - deep / 0.05 * (round_(math.atan2(x, z) / math.tau * sides) % 2) * (low < y < high))])


GLASS = dict(color="#ffffff", rough=0.33)


def clear(thing):
    tint(thing, "#ffffff", 0.33)
    thing.data.materials[0].name = "clear"
    return thing


jar = clear(cut_glass([[0, 0.002], [0.046, 0], [0.053, 0.004], [0.056, 0.012], [0.056, 0.022], [0.0565, 0.05], [0.0565, 0.09], [0.053, 0.105], [0.038, 0.125], [0.022, 0.138], [0.0185, 0.15], [0.0185, 0.168], [0.0205, 0.17], [0.0205, 0.176], [0.024, 0.181], [0.026, 0.184], [0.022, 0.184], [0.016, 0.176], [0.0155, 0.16]], 0.008, 0.1))
stopper = clear(cut_glass([[0, 0.166], [0.0125, 0.166], [0.0155, 0.182], [0.013, 0.188], [0.011, 0.192], [0.02, 0.2], [0.0265, 0.212], [0.024, 0.226], [0.013, 0.236], [0, 0.239]], 0.195, 0.235, 16, 0.004))
keep("Decanter", jar, stopper)
fill = lathe([[0, 0.006], [0.048, 0.006], [0.0515, 0.012], [0.052, 0.07], [0.0505, 0.0715], [0, 0.0705]], sides=24)
tint(fill, "#ffffff", 0.33)
fill.data.materials[0].name = "clear"
keep("Whiskey", fill)

save("office_finds", "Small finds for the drawers of an office", parts=parts, shade=0.55)
