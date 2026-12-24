"""The Pequod's hold and forecastle, on level 54.

The hold lies at x -6 to 12 and the forecastle at x 12 to 20, both at z 1.3 to 15. Her timbers stand in
frames two meters apart: a rib up each side, a beam across and a knee where they meet. Everything written
in FRAME parts is in the floor's own coordinates; frame() moves it to a prop of its own.
"""
from moby_kit import *

FRAMES = [-4.5, -2.5, -0.5, 1.5, 3.5, 6.5, 8.5, 10.5]
RIBS = [-5.5, -4.5, -3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5, 9.5, 10.5, 11.5]
# How far the ship's side comes in from the wall, by height: the turn of the bilge.
SIDE = [(0, 0.80), (0.1, 0.62), (0.24, 0.45), (0.44, 0.3), (0.68, 0.18), (0.92, 0.1), (1.16, 0.055)]
SOUTH, NORTH = 14.86, 1.38
STRAKE = "moby_timber"
WET = "#1d1a13 r0.35"
SCRIPT = "moby/hold_"
TAR = "#17140f r0.92"


def across(pts, x, z, long, mat, face=1, solid=False):
    """A shape cut out in z and y, `long` meters along x. pts are [distance inward, y]. face 1 looks north."""
    # A prism runs along its own z. A quarter turn points that along +x, and its x along -z.
    return prism([[p[0] * face, p[1]] for p in pts], long, x, 0, z, mat, turn=[0, 90, 0], solid=solid)


def frame(cx, cz, boxes, **k):
    """A prop's boxes, moved so that its origin is at (cx, cz)."""
    return prop([{**q, "at": [rn(q["at"][0] - cx), q["at"][1], rn(q["at"][2] - cz)]} for q in boxes], merge=True, **k)


def inward(y, scale=1.0):
    for (a, p), (c, q) in zip(SIDE, SIDE[1:]):
        if y <= c:
            return (p + (q - p) * (y - a) / (c - a)) * scale
    return SIDE[-1][1] * scale


def side(x0, x1, wall, face, scale=1.0, top=99):
    """Ceiling planking up the turn of the bilge, a strake at a time, with something solid behind."""
    out, mid, long = [], (x0 + x1) / 2, x1 - x0
    for i, ((a, p), (c, q)) in enumerate(zip(SIDE, SIDE[1:])):
        if c > top:
            break
        p, q = p * scale, q * scale
        out.append(across([[p, a + 0.006], [q, c - 0.006], [q - 0.04, c - 0.006], [p - 0.06, a + 0.006]], mid, wall, long, WET if i == 0 else STRAKE, face))
        out.append(across([[p - 0.012, a - 0.004], [p - 0.012, a + 0.012], [p - 0.05, a + 0.012], [p - 0.05, a - 0.004]], mid, wall, long, "#0c0a08 r1", face))
    for y, h in ((0, 0.3), (0.3, 0.5)): # Two steps are near enough to bump into.
        deep = inward(y + h * 0.4, scale)
        out.append(hit(long, h, deep, mid, y, wall - face * deep / 2))
    return out


def rib(x, wall, face, scale=1.0, high=2.6, wide=0.17):
    front = [[inward(y, scale) + 0.13 - 0.02 * y, y] for y in (0, 0.1, 0.24, 0.44, 0.68, 0.92, 1.16)] + [[0.17, 1.7], [0.16, high]]
    return across([[-0.02, 0], *front, [-0.02, high]], x, wall, wide, BEAM, face)


def knee(x, wall, face, y=2.55, out=0.85, down=0.95, wide=0.16):
    """A hanging knee: one arm under the beam, one down the side, and a curve between them."""
    bend = [[0.14 + 0.62 * out * (1 - math.sin(t)) , y - 0.16 - 0.62 * down * (1 - math.cos(t))] for t in [math.radians(a) for a in range(0, 91, 15)]]
    pts = [[0.14, y], [out, y], [out, y - 0.11], *bend, [0.15, y - down], [0.14, y - down]]
    k = [across(pts, x, wall, wide, BEAM, face)]
    for d in (0.32, 0.6): # Bolt heads
        k.append(b(wide + 0.02, 0.035, 0.035, x, y - 0.1, wall - face * d, IRON))
    return k


def beam(x, z0, z1):
    return [b(0.24, 0.2, z1 - z0, x, 2.55, (z0 + z1) / 2, BEAM), b(0.2, 0.02, z1 - z0, x, 2.532, (z0 + z1) / 2, BEAM)]


def post(x=0, z=0, high=2.55, wide=0.2):
    """A tarred stanchion with notches cut in both sides for the feet."""
    h, n = wide / 2, []
    for i in range(6):
        y = 0.34 + i * 0.36
        n += [[h, y], [h - 0.045, y + 0.02], [h - 0.045, y + 0.075], [h, y + 0.13]]
    pts = [[h, 0], *n, [h, high]]
    pts += [[-q[0], q[1]] for q in reversed(pts)]
    return [prism(pts, wide, x, 0, z, TAR), hit(wide, high, wide, x, 0, z), b(wide + 0.12, 0.07, wide + 0.12, x, 0, z, BEAM), b(wide + 0.5, 0.1, wide, x, high - 0.1, z, BEAM),
            *[b(wide + 0.012, 0.045, wide + 0.012, x, y, z, IRON) for y in (0.2, 2.3)]]


def ring(r0, r1, h): return [[r0, 0], [r1, 0], [r1, h], [r0, h]]


def mast(r=0.33):
    wedge = [lathe([[r, 0], [r + 0.09, 0.02], [r + 0.11, 0.12]], 0, 2.63, 0, TAR, 16)]
    return [lathe([[r + 0.012, 0], [r, 0.5], [r - 0.015, 2.75]], 0, 0, 0, BEAM, 20), hit(r * 1.75, 2.75, r * 1.75, 0, 0, 0),
            *[lathe(ring(r - 0.02, r + 0.012, 0.07), 0, y, 0, IRON, 20) for y in (0.42, 1.16, 1.9)],
            s(1.15, 0.2, 0.5, 0, 0, 0, BEAM, r=0.02), b(0.16, 0.14, 1.0, -0.45, 0, 0, BEAM), b(0.16, 0.14, 1.0, 0.45, 0, 0, BEAM), *wedge]


def upright(x, z, h=0.86, r=0.26, y=0, lid=True, mat="#4f3c28 r0.85", full=None):
    belly = r * 1.14
    out = [lathe([[r, 0], [r * 1.09, h * 0.2], [belly, h * 0.5], [r * 1.09, h * 0.8], [r, h], [r - 0.022, h], [r - 0.03, h - 0.035]], x, y, z, mat, 18, solid=False)]
    out += [lathe(ring(k - 0.004, k + 0.006, 0.042), x, y + t, z, IRON, 18) for t, k in ((0.01, r * 1.015), (h * 0.24, r * 1.115), (h * 0.71, r * 1.115), (h - 0.052, r * 1.015))]
    out.append(cyl(2 * (r - 0.028), 0.012, x, y + (h - 0.05 if lid else h - 0.16), z, "#5f4c35 r0.9" if lid else full or "#0c0a08 r1"))
    out.append(hit(r * 1.9, h, r * 1.9, x, y, z))
    return out


def coil(x, y, z, r=0.2, layers=3, thick=0.018, mat=ROPE):
    out = []
    for n in range(layers):
        for m in range(2 if n < layers - 1 else 1):
            q = r - m * thick * 2 - n * 0.006
            out.append(lathe([[q - thick, thick], [q - thick * 0.7, 0.3 * thick], [q, 0], [q + thick * 0.7, 0.3 * thick], [q + thick, thick], [q + thick * 0.7, 1.7 * thick], [q, 2 * thick], [q - thick * 0.7, 1.7 * thick], [q - thick, thick]], x, y + n * thick * 1.8, z, mat, 16))
    return out


def bucket(x, z, y=0, r=0.13, h=0.24, full=None):
    out = [lathe([[r * 0.82, 0], [r, h], [r - 0.014, h], [r * 0.8 - 0.012, 0.02], [0, 0.02]], x, y, z, "#6f5337 r0.8", 14), *[lathe(ring(r * k, r * k + 0.008, 0.02), x, y + t, z, IRON, 14) for t, k in ((0.03, 0.84), (h * 0.75, 0.955))],
           tube([[-r, 0, 0], [-r * 0.8, h * 0.5, 0], [0, h * 0.75, 0], [r * 0.8, h * 0.5, 0], [r, 0, 0]], 0.006, ROPE, x, y + h - 0.01, z, 5)]
    return out + ([cyl(r * 1.8, 0.004, x, y + h * 0.8, z, full)] if full else [])


def tub(x, z, r=0.33, h=0.5):
    """A line-tub with its whale-line in it."""
    return [lathe([[r * 0.93, 0], [r, h], [r - 0.02, h], [r - 0.03, 0.03]], x, 0, z, "#75583a r0.8", 20), *[lathe(ring(r * k - 0.004, r * k + 0.008, 0.035), x, y, z, IRON, 20) for y, k in ((0.05, 0.94), (h - 0.1, 0.985))],
            *[q for i in range(3) for q in coil(x, h - 0.09, z, r - 0.055 - i * 0.075, 2, 0.017)]]


def bay(id, x0, x1, items): return {id: frame((x0 + x1) / 2, 0, items)}


# The ship

PROPS = {}
for n, (x0, x1) in enumerate(((-5.92, 0), (0, 6), (6, 11.92))):
    ribs = [x for x in RIBS if x0 <= x < x1]
    PROPS[f"moby_hold_side_{n + 1}"] = frame((x0 + x1) / 2, 14, side(x0, x1, SOUTH, 1) + [rib(x, SOUTH, 1) for x in ribs]
        + [q for x in FRAMES if x0 <= x < x1 for q in knee(x, SOUTH, 1)] + [b(x1 - x0, 0.15, 0.09, (x0 + x1) / 2, 2.4, SOUTH - 0.05, BEAM), b(x1 - x0, 0.09, 0.07, (x0 + x1) / 2, 1.78, SOUTH - 0.035, BEAM)])
for n, (x0, x1) in enumerate(((-5.92, -0.95), (0.95, 8.0))):
    ribs = [x for x in RIBS if x0 <= x - 0.1 and x + 0.1 <= x1]
    PROPS[f"moby_hold_north_{n + 1}"] = frame((x0 + x1) / 2, 2, side(x0, x1, NORTH, -1, 0.55) + [rib(x, NORTH, -1, 0.55, 2.7) for x in ribs]
        + [q for x in FRAMES if x0 <= x - 0.1 and x + 0.1 <= x1 for q in knee(x, NORTH, -1, out=0.7, down=0.8)] + [b(x1 - x0, 0.15, 0.09, (x0 + x1) / 2, 2.4, NORTH + 0.05, BEAM)])
LADDER = (8.76, 10.04)
beams = []
for x in FRAMES:
    beams += beam(x, NORTH, LADDER[0]) + beam(x, LADDER[1], SOUTH) if x < -1 else beam(x, NORTH, SOUTH)
for z in (LADDER[0], LADDER[1]):
    beams.append(b(5.1, 0.2, 0.14, -3.4, 2.55, z, BEAM))
beams += [b(0.14, 0.2, 1.2, -0.86, 2.55, 9.4, BEAM), b(2.0, 0.2, 0.16, 9.05, 2.55, NORTH + 0.02, BEAM)]
for a, c in zip(FRAMES, FRAMES[1:]): # Carlings between the beams, and the lighter ledges
    if c - a <= 2:
        beams += [b(c - a - 0.24, 0.12, 0.1, (a + c) / 2, 2.63, z, BEAM) for z in (3.6, 6.2, 12.4) if not (a < -1 and 8 < z < 10.5)]
        beams.append(b(0.09, 0.08, 7.2, (a + c) / 2, 2.67, 5.05, BEAM))
        beams.append(b(0.09, 0.08, 4.6, (a + c) / 2, 2.67, 12.5, BEAM))
    else: # The hatch above the hold, shut for the night, with the dusk around its edge
        mid = (a + c) / 2
        beams += [b(c - a - 0.24, 0.2, 0.14, mid, 2.55, z, BEAM) for z in (3.4, 6.6)] + [b(0.1, 0.12, 3.0, mid + d, 2.63, 5.0, BEAM) for d in (-0.7, 0, 0.7)]
        beams += [b(c - a - 0.24, 0.12, 0.1, mid, 2.63, z, BEAM) for z in (8.2, 11.0, 12.8)]
PROPS["moby_hold_beams"] = frame(3, 8, beams)
PROPS["moby_hold_posts"] = frame(3, 8, [q for x, z in ((1.53, 4.22), (1.5, 7.75), (6.5, 7.75), (8.5, 11.3), (-0.5, 11.3), (-4.5, 8.1)) for q in post(x, z)])
PROPS["moby_hold_mainmast"] = prop(mast() + [q for d in (-0.62, 0.62) for q in (lathe([[0.075, 0], [0.075, 2.75]], 0, 0, d, "#3b3127 r0.7", 8), *[lathe(ring(0.07, 0.083, 0.05), 0, y, d, IRON, 8) for y in (0.5, 1.5, 2.3)], hit(0.15, 2.75, 0.15, 0, 0, d))], merge=True)
PROPS["moby_hold_foremast"] = prop(mast(0.3), merge=True)

# The bilge

W, D = 1.8, 0.9
PROPS["moby_hold_bilge"] = prop([*[b(W + 0.16, 0.05, 0.08, 0, 0, z, BEAM) for z in (-D / 2 - 0.04, D / 2 + 0.04)], *[b(0.08, 0.05, D, x, 0, 0, BEAM) for x in (-W / 2 - 0.04, W / 2 + 0.04)],
    *[b(0.032, 0.022, D, -W / 2 + W * (i + 0.5) / 16, 0.02, 0, "#2b2219 r0.6") for i in range(16)], *[b(W, 0.02, 0.032, 0, 0.018, -D / 2 + D * (i + 0.5) / 8, "#2b2219 r0.6") for i in range(8)]], merge=True, script=SCRIPT + "bilge")

# The coffin on its tubs, and the carpenter's things around it

pot = [q for q in (lathe([[0.02, 0], [0.13, 0.03], [0.17, 0.12], [0.16, 0.22], [0.18, 0.235], [0.165, 0.235], [0.145, 0.2]], 0, 0.27, 0, IRON, 16), cyl(0.3, 0.004, 0, 0.455, 0, "#0b0908 r0.15"), s(0.56, 0.1, 0.56, 0, 0, 0, BEAM), b(0.5, 0.012, 0.5, 0, 0.095, 0, "#6b5c43 r1"),
    lathe([[0.13, 0], [0.16, 0.1], [0.15, 0.1], [0.12, 0.01]], 0, 0.107, 0, IRON, 14), hit(0.36, 0.42, 0.36, 0, 0.1, 0))]
pot += [b(0.05, 0.03, 0.045, 0.07 * math.cos(a), 0.17, 0.07 * math.sin(a), "#b8431a g1.4" if i % 2 else "#2a1a14 r1", turn=[0, i * 40, 12]) for i, a in enumerate([k * 1.05 for k in range(6)])]
pot += [tube([[0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.18 * math.cos(a), 0.2, 0.18 * math.sin(a)]], 0.009, IRON, 0, 0.1, 0, 5) for a in (0.5, 2.6, 4.7)]
pot += [tube([[-0.17, 0, 0], [-0.13, 0.13, 0], [0, 0.19, 0], [0.13, 0.13, 0], [0.17, 0, 0]], 0.007, IRON, 0, 0.5, 0, 5)]
oakum = [b(0.34, 0.2, 0.26, 0, 0, 0, OAK, solid=True), *[sph(0.15, 0.1, 0.12, -0.08 + 0.08 * (i % 3), 0.15 + 0.02 * (i % 2), -0.05 + 0.05 * (i // 2), "#a08a5c r1", 9) for i in range(5)]]
tools = [s(0.8, 0.34, 0.38, 0, 0, 0, BEAM, r=0.01), b(0.84, 0.04, 0.42, 0, 0.34, 0, BEAM), *[b(0.05, 0.3, 0.02, x, 0.02, 0.2, IRON) for x in (-0.3, 0.3)],
    b(0.3, 0.02, 0.024, -0.2, 0.38, 0.05, "#8d9092 r0.3 m0.8"), cyl(0.026, 0.12, -0.0, 0.38, 0.05, PINE, turn=[0, 0, 90]), b(0.13, 0.05, 0.05, 0.2, 0.38, -0.02, IRON), tube([[0, 0, 0], [0.02, 0.0, 0.2]], 0.011, PINE, 0.2, 0.4, 0.0, 6),
    b(0.44, 0.006, 0.1, -0.06, 0.381, -0.12, "#8d9092 r0.3 m0.8", turn=[0, 8, 0]), b(0.1, 0.03, 0.1, 0.2, 0.376, -0.12, PINE, turn=[0, 8, 0])]
PROPS.update({
    "moby_hold_lifebuoy": prop(tub(-0.62, 0) + tub(0.62, 0), merge=True, script=SCRIPT + "lifebuoy"),
    "moby_hold_pitch": prop(pot, merge=True), "moby_hold_oakum": prop(oakum, merge=True), "moby_hold_tools": prop(tools, merge=True),
    "moby_hold_leak": prop(script=SCRIPT + "leak"), "moby_hold_casks": prop(script=SCRIPT + "casks"),
    "moby_hold_lamp": prop(script=SCRIPT + "lamp"), "moby_hold_hammock": prop(script=SCRIPT + "hammock"), "moby_hold_overhead": prop(script=SCRIPT + "overhead"),
    "moby_hold_chest": prop([hit(0.88, 0.36, 0.42, 0, 0, 0)], script=SCRIPT + "chest"), "moby_hold_thing": prop(script=SCRIPT + "thing"),
    "moby_hold_dice": prop(script=SCRIPT + "dice"), "moby_hold_concertina": prop(script=SCRIPT + "concertina"),
})

# The scrimshaw bench. Its top is 0.76 high and the tooth's root sits in a wooden cup.

bench = [b(1.5, 0.05, 0.62, 0, 0.71, 0, STRAKE, r=0.008), hit(1.5, 0.76, 0.62, 0, 0, 0), *[b(0.08, 0.71, 0.08, x, 0, z, BEAM) for x in (-0.68, 0.68) for z in (-0.25, 0.25)], b(1.36, 0.08, 0.05, 0, 0.2, -0.25, BEAM), b(1.4, 0.09, 0.025, 0, 0.62, 0.27, STRAKE),
    b(1.5, 0.09, 0.02, 0, 0.76, -0.3, STRAKE), *[b(0.02, 0.05, 0.6, x, 0.76, 0, STRAKE) for x in (-0.74, 0.74)]]
bench += [b(1.5, 0.06, 0.012, 0, 0.83, -0.29, STRAKE), s(1.5, 0.025, 0.17, 0, 1.38, -0.21, STRAKE), b(1.5, 0.03, 0.012, 0, 1.405, -0.125, STRAKE), *[b(0.03, 0.62, 0.17, x, 0.8, -0.21, STRAKE) for x in (-0.74, 0.74)], b(1.5, 0.5, 0.012, 0, 0.88, -0.29, STRAKE)]
bench += [b(0.09, 0.06, 0.1, -0.215, 0.76, 0.06, BEAM, r=0.006), cyl(0.085, 0.05, -0.19, 0.86, 0.06, STRAKE, turn=[0, 0, 90]), cyl(0.095, 0.012, -0.18, 0.879, 0.06, BRASS, turn=[0, 0, 90]), b(0.035, 0.1, 0.05, -0.215, 0.8, 0.06, BEAM)]
bench += [lathe([[0.03, 0], [0.036, 0.03], [0.03, 0.045], [0.026, 0.045], [0.028, 0.02]], 0.27, 0.76, -0.045, "#54402f r0.5", 14), cyl(0.052, 0.003, 0.27, 0.79, -0.045, "#080706 r1"),
    lathe([[0.02, 0], [0.045, 0.014], [0.042, 0.016], [0.0, 0.006]], 0.47, 0.76, -0.12, PEWTER, 14), cyl(0.06, 0.002, 0.47, 0.767, -0.12, "#b08a3c r0.08"),
    b(0.2, 0.02, 0.14, -0.5, 0.76, -0.02, "#4d2f22 r0.8", r=0.006, turn=[0, 14, 0]), b(0.18, 0.005, 0.125, -0.5, 0.78, -0.02, PAPER, turn=[0, 14, 0]),
    # A lamp of its own
    lathe([[0.05, 0], [0.055, 0.01], [0.018, 0.03], [0.018, 0.12], [0.045, 0.15], [0.05, 0.19], [0.02, 0.21], [0.008, 0.215], [0.008, 0.23]], -0.56, 0.76, 0.17, PEWTER, 16), sph(0.016, 0.034, 0.016, -0.56, 0.985, 0.17, FLAME, 8)]
bench += [b(0.032, 0.32, 0.004, -0.44, 0.93, -0.278, BONE, r=0.0019, turn=[0, 0, 4]), *[b(0.018, 0.002, 0.002, -0.44, 1.0 + i * 0.05, -0.274, "#2a2622 r1") for i in range(5)],
    tube([[0, 0, 0], [0.01, 0.1, 0], [0, 0.2, 0]], 0.007, BONE, -0.3, 1.0, -0.272, 8), cyl(0.05, 0.005, -0.3, 0.98, -0.272, BONE, turn=[90, 0, 0]), lathe([[0, 0], [0.013, 0.05], [0.016, 0.2], [0.02, 0.24], [0, 0.25]], -0.18, 0.95, -0.268, BONE, 10),
    *[lathe([[0.03, 0], [0.031, 0.05], [0.022, 0.1], [0.006, 0.145], [0, 0.15]], 0.52 + 0.08 * i, 0.76, -0.2 + 0.03 * i, "#cfc2a2 r0.6", 12, turn=[0, 40 * i, 6]) for i in range(2)], b(0.24, 0.16, 0.004, 0.26, 1.06, -0.279, PAPER, turn=[0, 0, -2]),
    prism([[-0.08, 0.03], [-0.02, 0.0], [0.05, 0.012], [0.08, 0.05], [0.1, 0.045], [0.085, 0.07], [0.02, 0.075], [-0.05, 0.065]], 0.001, 0.26, 1.09, -0.2765, "#3a322a r1")]
stool = upright(0, 0, 0.46, 0.17, lid=False) + [lathe([[0.17, 0], [0.18, 0.02], [0.12, 0.045], [0, 0.05]], 0, 0.45, 0, "#5b3029 r0.95", 16)]
PROPS["moby_hold_scrimshaw"] = prop(bench, merge=True, script=SCRIPT + "scrimshaw")
PROPS["moby_hold_stool"] = prop(stool, merge=True, seats=[{"at": [0, 0.5, 0], "size": [0.42, 0.6, 0.42]}])

# Stores

staves = [q for i in range(3) for q in (*[b(1.35, 0.022, 0.09, 0, 0.09 + 0.024 * j, -0.24 + i * 0.2 + 0.008 * ((j * 7 + i) % 3), "#8a6a48 r0.8" if (i + j) % 3 else "#7a5c3e r0.8", turn=[0, ((j * 5 + i * 3) % 5 - 2) * 0.7, 0]) for j in range(12)],
    *[b(0.03, 0.31, 0.115, x, 0.085, -0.236 + i * 0.2, IRON) for x in (-0.42, 0.42)])] + [b(0.09, 0.09, 0.7, x, 0, -0.04, PINE) for x in (-0.5, 0.5)] + [hit(1.4, 0.4, 0.62, 0, 0, -0.04)]
hoops = [lathe(ring(r - 0.004, r, 0.032), 0.02 * (i % 3), 0.0 + i * 0.034, 0.015 * (i % 2), IRON if i % 3 else "#4a2f22 r0.85", 20) for i, r in enumerate((0.3, 0.3, 0.29, 0.31, 0.3, 0.27, 0.28, 0.26, 0.27))] + [hit(0.5, 0.3, 0.5, 0, 0, 0)]
oars = [b(0.1, 0.12, 0.34, x, y, 0.0, BEAM) for x in (-1.5, 1.5) for y in (1.02, 1.5)]
for i in range(5):
    y, z = (1.16, 1.64)[i // 3], -0.1 + 0.1 * (i % 3)
    oars += [cyl(0.042, 3.4, -0.3, y - 1.7 + 0.02, z, PINE, turn=[0, 0, 90]), b(1.0, 0.02, 0.13, 1.7, y + 0.008, z, PINE, r=0.008, turn=[24, 0, 0])]
dunnage = [b(2.2, 0.1, 0.12, 0.03 * (i % 3), 0.105 * (i // 3), -0.14 + 0.14 * (i % 3), "#8d744f r0.85" if i % 2 else "#7a6243 r0.85", turn=[0, (i % 3 - 1) * 1.6, 0]) for i in range(8)] + [hit(2.2, 0.3, 0.42, 0, 0, 0)]
bread = upright(-1.2, 0.0) + upright(-0.58, 0.08, 0.86) + upright(-0.88, -0.02, 0.72, 0.23, y=0.86) + upright(0.1, 0.02, 0.8, 0.27, lid=False, full="#a88653 r1") + upright(0.78, 0.05, 0.86) + upright(1.38, 0.0, 0.6, 0.23, lid=False, full="#14201f r0.08")
bread += [cyl(0.5, 0.025, 0.1, 0.225, 0.365, "#5f4c35 r0.9", turn=[74, 0, 0])] + [b(0.085, 0.014, 0.085, 0.1 + 0.09 * math.cos(i * 1.9), 0.645 + 0.006 * i, 0.02 + 0.1 * math.sin(i * 1.9), "#a88653 r1", r=0.005, turn=[8 * (i % 3), i * 40, 6]) for i in range(8)]
bread += [lathe([[0.035, 0], [0.04, 0.06], [0.036, 0.06], [0.03, 0.01]], 1.38, 0.6, 0.16, "#8f9290 r0.45 m0.7", 12), tube([[0.04, 0.05, 0], [0.07, 0.03, 0], [0.04, 0.012, 0]], 0.004, "#8f9290 r0.45 m0.7", 1.38, 0.6, 0.16, 5)]
spares = [q for x, z, r in ((-0.55, 0, 0.27), (0.1, 0.05, 0.24)) for q in coil(x, 0, z, r, 6)] + bucket(0.62, 0.0) + bucket(0.62, 0.0, 0.05, 0.128) + [hit(1.6, 0.24, 0.5, 0, 0, 0)]
harpoons = [b(1.9, 0.06, 0.1, 0, y, 0, BEAM) for y in (0.55, 1.5)] + [q for i in range(7) for q in (tube([[0, 0, 0], [0.01, 1.35, -0.03]], 0.016, "#6b4c33 r0.8", -0.78 + i * 0.26, 0.12, 0.1, 6), tube([[0, 0, 0], [0, 0.5, -0.01]], 0.007, "#8d9092 r0.35 m0.8", -0.77 + i * 0.26, 1.46, 0.07, 5), prism([[-0.03, 0], [0.012, 0], [0, 0.09]], 0.008, -0.77 + i * 0.26, 1.94, 0.06, "#8d9092 r0.35 m0.8"))]
PROPS.update({
    "moby_hold_staves": prop(staves, merge=True), "moby_hold_hoops": prop(hoops, merge=True), "moby_hold_oars": prop(oars, merge=True), "moby_hold_dunnage": prop(dunnage, merge=True),
    "moby_hold_bread": prop(bread, merge=True), "moby_hold_spares": prop(spares, merge=True), "moby_hold_harpoons": prop(harpoons, merge=True),
})

# The forecastle. Her bows close in from both sides to the stem, with bunks along them.

LONG = 2.02
bows = [b(8.9, 0.2, 0.05, 0, i * 0.205, 0.0, WET if i == 0 else STRAKE) for i in range(14)] + [b(8.9, 2.75, 0.05, 0, 0, -0.03, "#0c0a08 r1"), hit(8.9, 2.75, 0.14, 0, 0, -0.03)]
bows += [prism([[0.02, 0], [-0.07, 0], [-0.1, 0.4], [-0.13, 1.4], [-0.16, 2.75], [0.02, 2.75]], 0.15, x, 0, 0, BEAM, turn=[0, 90, 0]) for x in (-3.9, -3.3, 3.3, 3.9)] + [b(8.9, 0.14, 0.14, 0, 2.45, 0.09, BEAM)]
row = 3 * LONG + 0.08
bunk = [b(row, 0.06, 0.74, 0, 0.36, 0, BEAM), b(row, 0.05, 0.74, 0, 1.28, 0, BEAM), hit(row, 0.42, 0.74, 0, 0, 0), hit(row, 0.05, 0.74, 0, 1.28, 0), hit(row, 0.08, 0.74, 0, 2.3, 0)]
bunk += [b(row, 0.36, 0.03, 0, 0, 0.355, STRAKE), b(row, 0.17, 0.035, 0, 0.4, 0.365, BEAM, r=0.01), b(row, 0.17, 0.035, 0, 1.31, 0.365, BEAM, r=0.01), b(row, 0.1, 0.09, 0, 2.28, 0.34, BEAM), b(row, 0.03, 0.7, 0, 2.36, 0, STRAKE)]
bunk += [b(row, 0.88, 0.02, 0, y, -0.36, STRAKE) for y in (0.42, 1.34)]
for i in range(4):
    x = (i - 1.5) * LONG
    bunk += [s(0.09, 2.62, 0.09, x, 0, 0.335, BEAM), b(0.03, 0.86, 0.68, x, 0.42, -0.01, STRAKE), b(0.03, 0.94, 0.68, x, 1.33, -0.01, STRAKE)]
bunk += [b(row, 0.018, 0.018, 0, y, 0.405, IRON) for y in (1.275, 2.195)]
stem = [s(0.36, 2.75, 0.34, 0.52, 0, 0, BEAM), b(0.34, 0.5, 0.26, 0.33, 0, 0, BEAM), b(0.26, 0.4, 0.22, 0.12, 0, 0, BEAM)]
for y in (2.3,): # The breasthook across the bows
    stem += [b(0.95, 0.15, 0.16, 0.2, y, z, BEAM, turn=[0, t, 0]) for z, t in ((-0.45, -45), (0.45, 45))] + [b(0.3, 0.15, 0.6, 0.46, y, 0, BEAM)]
pip = [s(0.72, 0.4, 1.62, 0, 0, 0.45, STRAKE), b(0.035, 0.16, 1.62, -0.35, 0.38, 0.45, STRAKE, r=0.01), b(0.035, 0.16, 1.62, 0.35, 0.38, 0.45, STRAKE, r=0.01), *[b(0.72, 0.22, 0.03, 0, 0.36, z, STRAKE) for z in (-0.34, 1.25)]]
fbeams = [b(0.22, 0.2, 13.4 - 2 * max(0, x - 14), x, 2.55, 8.15, BEAM) for x in (12.75, 14.2, 15.7, 17.2, 18.7)] + [b(7.4, 0.12, 0.1, 15.9, 2.63, z, BEAM) for z in (6.6, 8.15, 9.7)]
fposts = [q for z in (6.55, 9.75) for q in post(13.6, z, wide=0.17)]
ladder = [tube([[0, 0, 0], [0, 2.0, 0]], 0.02, ROPE, x, 0.7, 0, 6) for x in (-0.2, 0.2)]
table = [s(1.7, 0.045, 0.78, 0, 0.7, 0, STRAKE), *[b(1.7, 0.035, 0.03, 0, 0.745, z, STRAKE) for z in (-0.375, 0.375)], *[b(0.03, 0.035, 0.78, x, 0.745, 0, STRAKE) for x in (-0.835, 0.835)],
    *[b(0.07, 0.7, 0.6, x, 0, 0, BEAM) for x in (-0.6, 0.6)], b(1.2, 0.07, 0.06, 0, 0.3, 0, BEAM), hit(1.6, 0.7, 0.6, 0, 0, 0)]
barge = [prism([[-0.17, 0], [0.17, 0], [0.21, 0.09], [0.2, 0.09], [0.165, 0.012], [-0.165, 0.012], [-0.2, 0.09], [-0.21, 0.09]], 0.17, 0, 0, 0, "#6f5337 r0.8")] + [b(0.4, 0.085, 0.014, 0, 0.004, z, "#6f5337 r0.8") for z in (-0.09, 0.09)]
barge += [b(0.085, 0.013, 0.085, -0.11 + 0.075 * (i % 4), 0.02 + 0.013 * (i // 4), -0.01 + 0.02 * (i % 3), "#a88653 r1", r=0.005, turn=[5 * (i % 3), i * 37, 0]) for i in range(11)]
settle = [s(1.5, 0.05, 0.28, 0, 0.4, 0, STRAKE), *[b(0.05, 0.4, 0.24, x, 0, 0, BEAM) for x in (-0.6, 0.6)], b(1.2, 0.05, 0.04, 0, 0.16, 0, BEAM), hit(1.4, 0.4, 0.24, 0, 0, 0)]
boots = []
for i in range(9): # Nine pairs, and one that has lost its friend
    for k in ((-0.048, 0.048) if i < 9 else (0,)):
        x, t = -0.93 + i * 0.2 + k, (i * 37 % 13 - 6)
        boots += [b(0.085, 0.06, 0.25, x, 0, 0.03, "#3a2f25 r0.5", r=0.02, turn=[0, t, 0]), lathe([[0.042, 0], [0.045, 0.1], [0.052, 0.24 + 0.012 * (i % 3)], [0.046, 0.24 + 0.012 * (i % 3)], [0.04, 0.06]], x, 0.045, -0.05, "#3a2f25 r0.55" if i % 3 else "#32241b r0.55", 10)]
boots += [b(0.085, 0.06, 0.25, 0.93, 0, 0.05, "#32241b r0.45", r=0.02, turn=[0, 24, 0]), lathe([[0.042, 0], [0.045, 0.1], [0.052, 0.25], [0.046, 0.25], [0.04, 0.06]], 0.95, 0.045, -0.02, "#32241b r0.55", 10)]
skins = [b(1.9, 0.09, 0.03, 0, 1.66, -0.03, STRAKE)]
for i in range(5):
    x, c = -0.76 + i * 0.38, ("#5a4a24 r0.5", "#1c1a16 r0.35", "#61522b r0.5", "#4e4224 r0.4", "#26221a r0.35")[i]
    skins += [cyl(0.024, 0.1, x, 1.67, 0.02, PINE, turn=[70, 0, 0]), prism([[-0.05, 0.86], [-0.16, 0.76], [-0.19, 0.42], [-0.17 - 0.02 * (i % 2), 0.02], [-0.06, 0], [0.05, 0.025], [0.18, 0.0], [0.2, 0.4], [0.165, 0.76], [0.05, 0.86]], 0.07, x, 0.8, 0.03, c), b(0.09, 0.5, 0.075, x - 0.18, 0.98, 0.05, c, r=0.035, turn=[4, 0, -5]), b(0.09, 0.5, 0.075, x + 0.18, 0.98, 0.05, c, r=0.035, turn=[4, 0, 5])]
    if i in (1, 3):
        skins += [lathe([[0.17, 0.0], [0.15, 0.02], [0.09, 0.03], [0.085, 0.09], [0.0, 0.12]], x, 1.7, 0.05, c, 14, turn=[-14, 0, 6])]
bowl = [lathe([[0.05, 0], [0.085, 0.035], [0.08, 0.035], [0.045, 0.008], [0, 0.008]], 0, 0, 0, "#8a4630 r0.7", 18), cyl(0.13, 0.002, 0, 0.022, 0, "#d9d6cc r0.3"), b(0.5, 0.006, 0.3, 0.05, 0, -0.02, "#5b3029 r1", turn=[0, 9, 0])]
ditty = [q for x, c in ((-0.17, "#7a5a3c r0.6"), (0.17, "#54402f r0.55")) for q in (b(0.26, 0.11, 0.17, x, 0, 0, c, r=0.006), b(0.268, 0.025, 0.178, x, 0.112, 0, c, r=0.006), b(0.03, 0.03, 0.004, x, 0.095, 0.087, BRASS))] + [lathe([[0.02, 0], [0.028, 0.02], [0.02, 0.04], [0, 0.042]], 0.17, 0.137, 0, BONE, 10)]
half = [[0.0, 0.0], [0.07, 0.004], [0.1, 0.04], [0.098, 0.09], [0.066, 0.13], [0.06, 0.17], [0.078, 0.205], [0.078, 0.26], [0.05, 0.3], [0.022, 0.31]]
fiddle = [prism(half + [[-x, y] for x, y in reversed(half[1:])], 0.04, 0, 0, 0, "#4a2415 r0.35"), prism([[x * 1.03, y] for x, y in half] + [[-x * 1.03, y] for x, y in reversed(half[1:])], 0.005, 0, 0, 0.022, "#5e3019 r0.3"),
    b(0.026, 0.3, 0.012, 0, 0.2, 0.034, "#15110d r0.35"), b(0.022, 0.13, 0.02, 0, 0.3, 0.018, "#4a2415 r0.35"), lathe([[0.0, 0], [0.016, 0.006], [0.016, 0.022], [0, 0.026]], 0, 0.5, 0.02, "#4a2415 r0.35", 10, turn=[0, 0, 90]), b(0.04, 0.03, 0.005, 0, 0.12, 0.034, PINE), b(0.022, 0.08, 0.006, 0, 0.015, 0.032, "#15110d r0.35"),
    *[b(0.0012, 0.36, 0.0012, x, 0.1, 0.045, BONE) for x in (-0.0075, -0.0025, 0.0025, 0.0075)], *[b(0.04, 0.006, 0.006, s0, 0.455 + 0.016 * i, 0.02, "#15110d r0.4") for i, s0 in enumerate((-0.022, 0.022, -0.022))],
    tube([[0, 0, 0], [0.0, 0.35, 0.012], [0, 0.7, 0]], 0.004, "#3a2115 r0.4", 0.17, -0.08, 0.0, 5), b(0.009, 0.66, 0.0015, 0.17, -0.06, 0.018, BONE)]
PROPS.update({
    "moby_hold_bows": prop(bows, merge=True), "moby_hold_bunks": prop(bunk, merge=True, script=SCRIPT + "bunks"), "moby_hold_stem": prop(stem, merge=True), "moby_hold_pip": prop([{**q, "at": [q["at"][0], rn(q["at"][1] - 0.5), q["at"][2]]} for q in pip], merge=True, script=SCRIPT + "pip"),
    "moby_hold_forecastle": frame(16, 8, fbeams + fposts), "moby_hold_table": prop(table, merge=True), "moby_hold_settle": prop(settle, merge=True, seats=[{"at": [x, 0.45, 0], "yaw": 0, "size": [0.6, 0.6, 0.34]} for x in (-0.4, 0.4)]),
    "moby_hold_barge": prop(barge, merge=True, script=SCRIPT + "thing"), "moby_hold_boots": prop(boots, merge=True, script=SCRIPT + "thing"), "moby_hold_oilskins": prop(skins, merge=True, script=SCRIPT + "thing"),
    "moby_hold_bowl": prop(bowl, merge=True, script=SCRIPT + "thing"), "moby_hold_ditty": prop(ditty, merge=True, script=SCRIPT + "thing"), "moby_hold_fiddle": prop(fiddle, merge=True, script=SCRIPT + "thing"),
    "moby_hold_shelf": prop([b(1.2, 0.03, 0.2, 0, 0, 0, OAK), *[prism([[0, 0], [0.16, 0.14], [0, 0.14]], 0.025, x, -0.14, -0.09, OAK, turn=[0, -90, 0]) for x in (-0.45, 0.45)]], merge=True),
    "moby_hold_rod": prop([tube([[0, 0, 0], [0, 1.9, -0.12]], 0.009, IRON, 0, 0, 0.1, 6), tube([[0, 0, 0], [0.05, -0.2, 0.02], [0.02, -0.5, 0.03], [0.08, -0.8, 0.02]], 0.006, ROPE, 0, 1.9, -0.02, 5)], merge=True, script=SCRIPT + "thing"),
})

def stiff(long, skip=(), high=2.75, step=1.15):
    """Uprights and a rail on a bulkhead, along x and standing out toward +z. skip lists the doorways."""
    clear = lambda x0, x1: not any(x0 < c and x1 > a for a, c in skip)
    n = round(long / step)
    out = [b(0.12, high, 0.07, x, 0, 0.035, BEAM) for x in (-long / 2 + long * i / n for i in range(n + 1)) if clear(x - 0.08, x + 0.08)]
    cuts = sorted({-long / 2, long / 2, *[c for q in skip for c in q]})
    for a, c in zip(cuts, cuts[1:]):
        if clear(a, c):
            out += [b(c - a, 0.14, 0.05, (a + c) / 2, 2.4, 0.045, BEAM), b(c - a, 0.11, 0.045, (a + c) / 2, 0.02, 0.045, BEAM)]
    return out


def hung(x, y, r=0.19, mat=ROPE):
    """A coil of rope on a peg."""
    out = [cyl(0.03, 0.14, x, y - 0.03, 0.06, PINE, turn=[80, 0, 0])]
    for k in range(3):
        q = r - 0.018 * k
        out.append(tube([[q * 0.62 * math.sin(t), -q * 1.25 + q * 1.3 * math.cos(t), 0.012 * math.sin(3 * t + k)] for t in [math.radians(a) for a in range(0, 361, 24)]], 0.013, mat, x, y, 0.08 + 0.016 * k, 5))
    return out


def block(x, y):
    """A wooden block on a strop."""
    return [cyl(0.03, 0.14, x, y - 0.03, 0.06, PINE, turn=[80, 0, 0]), tube([[0, 0, 0], [0.05, -0.12, 0], [0, -0.3, 0], [-0.05, -0.12, 0], [0, 0, 0]], 0.009, TAR, x, y + 0.03, 0.08, 5), sph(0.13, 0.19, 0.09, x, y - 0.29, 0.085, OAK, 12), cyl(0.03, 0.1, x, y - 0.24, 0.085, IRON, turn=[90, 0, 0])]


# Each bulkhead's middle is at the prop's origin, and doorways count from there.
west = stiff(13.2, [(-5.35, -4.15), (4.3, 5.6)], step=1.1) + hung(-3.85, 1.72) + hung(-3.4, 1.72, 0.17) + block(-2.95, 1.8) + block(-1.75, 1.8) + block(-1.4, 1.76) + hung(-0.95, 1.72, 0.2, TAR) + hung(1.1, 1.72, 0.2) + hung(1.6, 1.72, 0.16) + [b(6.2, 0.09, 0.03, -1.0, 1.66, 0.02, BEAM)]
PROPS["moby_hold_bulkhead_west"] = prop(west, merge=True)
cooper = [q for i in range(16) for q in (b(0.105, 0.86, 0.02, 0.31 * math.sin(i * math.tau / 16), 0, 0.31 * math.cos(i * math.tau / 16), "#8a6a48 r0.8" if i % 3 else "#7a5c3e r0.8", turn=[-7, math.degrees(i * math.tau / 16), 0]),) if i not in (1, 2)]
cooper += [lathe(ring(k - 0.004, k + 0.008, 0.04), 0, y, 0, IRON, 20) for y, k in ((0.1, 0.285), (0.42, 0.325))] + [hit(0.62, 0.8, 0.62, 0, 0, 0)]
cooper += [lathe([[0.17, 0], [0.18, 0.2], [0.17, 0.4], [0, 0.4]], 0.62, 0, 0.2, BEAM, 14, solid=False), hit(0.3, 0.4, 0.3, 0.62, 0, 0.2), b(0.09, 0.02, 0.19, 0.6, 0.4, 0.17, "#8d9092 r0.4 m0.8", turn=[0, 30, 0]), tube([[0, 0, 0], [0.1, 0.04, 0.17], [0.13, 0.05, 0.24]], 0.014, PINE, 0.62, 0.42, 0.2, 6)]
cooper += [b(0.05 + 0.02 * (i % 3), 0.006, 0.03, 0.55 * math.sin(i * 2.4) * (0.5 + 0.05 * (i % 9)) + 0.3, 0.002 + 0.0015 * i, 0.5 * math.cos(i * 2.4) * (0.5 + 0.05 * (i % 9)) + 0.2, "#b99a6c r0.9", turn=[5 * (i % 3), i * 47, 0]) for i in range(16)]
cooper += [b(0.09, 0.86, 0.02, 0.33 + 0.012 * i, 0.02, -0.12 + 0.05 * i, "#8a6a48 r0.8", turn=[0, 80, -14]) for i in range(3)]
gear = [q for z in (-0.17, 0.2) for q in coil(0.0, 0.0, z * 1.5, 0.21, 4)] + bucket(0.36, 0.05) + [sph(0.62, 0.3, 0.46, -0.44, 0, 0.0, "#a39a82 r1", 12), sph(0.4, 0.2, 0.36, -0.52, 0.17, 0.08, "#958c74 r1", 10), hit(1.0, 0.25, 0.7, -0.1, 0, 0)]
PROPS["moby_hold_cooper"] = prop(cooper, merge=True)
PROPS["moby_hold_gear"] = prop(gear, merge=True)
PROPS["moby_hold_bulkhead_east"] = prop(stiff(13.2, [(-3.05, -1.65), (3.45, 4.85)], step=1.1) + hung(-1.2, 1.7) + hung(-0.72, 1.7, 0.16, TAR) + block(2.62, 1.78) + hung(3.05, 1.7, 0.17), merge=True)
PROPS["moby_hold_bulkhead_fore"] = prop(stiff(13.2, [(-4.85, -3.45), (1.65, 3.05)], step=1.1), merge=True)

FORWARD = ["nantucket", "long_island", "dutch", "danish", "iceland", "pip"] # Along the port bow, out to the stem
STARBOARD = ["azore", "sicilian", "maltese", "portuguese", "spanish", "ivy"]


def place():
    p, n = [], [0]

    def put(id, kind, x, z, yaw=0, y=None, **k): p.append(P("hold_" + id, "moby_hold_" + kind if not kind.startswith("=") else kind[1:], x, z, yaw, y, **k))

    def thing(id, kind, x, z, yaw, y, prompt, lines, noise="moby_hold_wood", **k): put(id, kind, x, z, yaw, y, prompt=prompt, lines=lines, noise=noise, **k)

    def paper(id, text, x, z, yaw, y, **k): put(id, "=document", x, z, yaw, y, text="moby_hold/" + text, **k)

    def chest(who, x, z, yaw): put("chest_" + who, "chest", x, z, yaw, who=who)

    # The ship
    for i, x in enumerate((-2.96, 3, 8.96)): put(f"side_{i + 1}", f"side_{i + 1}", x, 14)
    for i, x in enumerate((-3.435, 4.475)): put(f"north_{i + 1}", f"north_{i + 1}", x, 2)
    put("beams", "beams", 3, 8); put("posts", "posts", 3, 8); put("mainmast", "mainmast", 0.6, 9.4); put("foremast", "foremast", 7.6, 9.4)
    put("bilge", "bilge", 3.0, 9.4); put("overhead", "overhead", 3, 8.2)
    thing("rod", "rod", 1.12, 9.0, 20, None, "Sound the well", ["Dry as a biscuit for eleven inches. Then wet.", "Eleven inches of water. She has always had eleven inches of water.", "Eleven and a half. Tell nobody."], "moby_hold_slosh", at=[0, 1.1, 0.05], reach=[0.24, 0.9, 0.3])
    put("bulkhead_west", "bulkhead_west", -5.92, 8.15, 90); put("bulkhead_east", "bulkhead_east", 11.92, 8.15, 270); put("bulkhead_fore", "bulkhead_fore", 12.08, 8.15, 90)
    put("cooper", "cooper", 0.35, 6.75, 15); put("gear", "gear", 0.45, 8.35)
    # The leak
    put("leak", "leak", 4.95, 5.2)
    # The coffin
    put("lifebuoy", "lifebuoy", -3.5, 6.5); put("pitch", "pitch", -1.75, 6.35); put("oakum", "oakum", -1.8, 7.15, 24); put("tools", "tools", -4.85, 8.25, 0)
    paper("coffin_work", "coffin_work", -4.85, 8.25, 8, 0.385)
    put("hammock", "hammock", -3.5, 4.35, long=2.0, luck=0.4, color="#8a7f63", line="Queequeg's hammock. It smells of salt, tobacco and tar, and is very comfortable.")
    # The bench
    put("scrimshaw", "scrimshaw", 11.55, 9.2, 270); put("stool", "stool", 11.35, 10.45, 250)
    # Casks
    put("tier_middle", "casks", 4.1, 11.0, rows=[6, 5], brand="water", luck=3)
    for i, x in enumerate((-2.5, 0.5, 3.5, 6.5, 9.5)): put(f"tier_{i + 1}", "casks", x, 13.6, rows=[3, 2, 1] if i % 2 == 0 else [3, 2], brand=("beef", "whale", "sperm", "sperm", "staves")[i], luck=10 + i)
    # Stores
    put("bread", "bread", -3.9, 10.75); put("staves", "staves", 6.6, 2.15); put("hoops", "hoops", 5.35, 2.05); put("oars", "oars", 3.4, 1.72); put("dunnage", "dunnage", 3.2, 2.05); put("spares", "spares", -2.0, 2.0); put("harpoons", "harpoons", -4.1, 1.72)
    paper("stowage", "stowage", 6.5, 7.87, 0, 1.35, standing=True)
    for who, z in (("ishmael", 4.52), ("queequeg", 5.55), ("tashtego", 6.65), ("daggoo", 7.6)): chest(who, -5.59, z, 90)
    for who, z in (("bulkington", 4.35), ("steelkilt", 3.3)): chest(who, 11.52, z, 270)
    # The forecastle
    port, star = (16.31, 4.59), (16.31, 11.71)
    d = math.sqrt(0.5)
    at = lambda c, s0, along, out: (c[0] + d * along - d * out, c[1] + s0 * (d * along + d * out)) # Out from the bows
    for id, c, s0, yaw, crew in (("port", port, 1, -45, FORWARD), ("starboard", star, -1, -135, STARBOARD)):
        put("bows_" + id, "bows", *at(c, s0, 0, -0.6), yaw)
        put("bunks_" + id, "bunks", *c, yaw, luck=0 if s0 > 0 else 1, lit=[True, False, True, False, True, False] if s0 > 0 else [False, True, False, True, False, True])
        for i, who in enumerate(crew): chest(who, *at(c, s0, -2.42 + i * 0.96, 0.67), yaw)
    put("stem", "stem", 19.45, 8.15); put("pip", "pip", 18.95, 7.7, 0, 0.5); put("forecastle", "forecastle", 16, 8)
    put("hammock_north", "hammock", 12.75, 7.35, 90, long=2.1, luck=1.1, color="#8d856f"); put("hammock_south", "hammock", 12.75, 10.2, 90, long=2.1, luck=2.0, color="#7d8078")
    for who, z in (("manx", 7.3), ("belfast", 8.78), ("st_jago", 10.2)): chest(who, 12.37, z, 90)
    for who, x, z, yaw in (("english", 12.37, 3.95, 90), ("french", 12.37, 2.9, 90), ("tahitian", 12.37, 13.75, 90), ("lascar", 13.2, 14.45, 180), ("china", 12.37, 11.2, 90)): chest(who, x, z, yaw)
    put("table", "table", 15.1, 8.15); put("settle_north", "settle", 15.1, 7.5); put("settle_south", "settle", 15.1, 8.8, 180)
    put("dice", "dice", 14.75, 8.2, 0, 0.745); put("concertina", "concertina", 15.52, 8.08, 0, 0.745)
    paper("songs", "songs", 15.2, 8.36, 6, 0.75); paper("songs_2", "songs_2", 15.83, 8.05, 82, 0.75); paper("dice_rules", "dice_rules", 14.45, 7.95, 170, 0.75)
    thing("barge", "barge", 15.15, 7.95, 4, 0.745, "Take a biscuit", ["Hard. It has been round the Horn twice.", "You knock it on the table first, to be polite.", "It tastes of flour, salt and the year before last."], "moby_hold_biscuit")
    thing("pipe", "thing", 14.98, 8.4, 40, 0.75, "Puff the pipe", ["A mild Virginia. It calms the weather.", "Smoke goes up to the beams and stays there, thinking.", "The captain threw his away: “this smoking no longer soothes.” It does well enough down here."], "moby_hold_puff", shape="pipe", also="whiff")
    thing("boots", "boots", 13.12, 1.66, 0, None, "Count the boots", ["Nineteen boots. You count again. Nineteen.", "One of them is still warm.", "Nobody aboard has only one leg to put a boot on, except the captain, and he does not come down here."], "moby_hold_wood", at=[0, 0.16, 0], reach=[1.9, 0.34, 0.36])
    thing("oilskins", "oilskins", 12.18, 8.78, 90, None, "Feel the oilskins", ["Stiff with salt.", "Still dripping, though it has not rained.", "In one pocket, half a biscuit. In the other, the other half."], "moby_hold_canvas", at=[0, 1.25, 0.08], reach=[1.9, 0.95, 0.2])
    thing("bowl", "bowl", 17.35, 8.85, 30, None, "Look at the cat's bowl", ["Milk. There has not been a cow aboard since Nantucket.", "“MRS. TIBBS,” scratched on the rim. The milk is lower than it was.", "The milk is gone."], "moby_hold_clink", at=[0, 0.05, 0], reach=[0.4, 0.2, 0.4], also="mew")
    put("shelf", "shelf", 12.24, 3.9, 90, 1.25)
    thing("ditty", "ditty", 12.25, 3.75, 90, 1.28, "Open a ditty box", ["Needles, thread, a thimble cut from a whale's tooth, and a button nobody has claimed.", "A lock of hair in paper. You close it again.", "Wax, a comb, two teeth. His own."], "moby_hold_rustle", at=[0, 0.08, 0], reach=[0.64, 0.24, 0.24])
    thing("fiddle", "fiddle", 13.6, 9.86, 0, 1.35, "Pluck the fiddle", ["Nearly in tune. Nearly is as good as it gets at sea.", "Somebody forward hums the next note.", "The E string is new. It came from a parcel for somebody else."], "moby_hold_strings", at=[0.05, 0.25, 0.03], reach=[0.4, 0.66, 0.2])
    # Lamps, hung from the beams
    spots = [(-2.5, 5.55), (-2.5, 8.05), (1.5, 7.2), (6.5, 7.0), (8.5, 3.6), (10.5, 8.55), (-0.5, 11.85), (-4.5, 12.1), (6.5, 12.3), (10.5, 12.2), (15.7, 8.15), (14.2, 4.9), (14.2, 11.4), (12.75, 3.3), (12.75, 13.55)]
    for i, (x, z) in enumerate(spots): put(f"lamp_{i + 1}", "lamp", x, z, (i % 3) * 14 - 14, 2.54, drop=0.5, luck=round(i * 0.37, 2))
    glow = lambda id, x, z, y, e=1.0, r=5.0, c=OIL: Lt("hold_" + id, x, z, y, (0.12, 0.12), e, r, c, panel=False)
    lit = [glow(f"glow_{i + 1}", x, z, 2.0, 0.85 if i in (0, 3, 10) else 0.65, 5.5 if i in (0, 3, 10) else 4.6) for i, (x, z) in enumerate(spots)]
    lit += [glow("ember", -1.75, 6.35, 0.75, 0.25, 1.8, "#ff7a3a"), glow("hatch", 5.0, 4.9, 2.4, 0.3, 4.0, DUSK), glow("ladder", -4.6, 9.4, 2.5, 0.5, 4.5, DUSK)]
    lit += [glow(f"window_{i + 1}", x, 14.45, 1.5, 0.16, 2.2, DUSK) for i, x in enumerate((-4, -1, 2, 5, 8))]
    return {"props": on(BELOW, *p), "lights": on(BELOW, *lit)}


def V(name, x, z, yaw, pitch=0, y=1.67): return {"name": name, "level": 54, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    V("first", 0, 1.7, 180, -4), V("coffin", -1.9, 8.2, 45, -18), V("leak", 0.6, 7.6, 292, -8), V("east", 9.2, 3.0, 215, -6), V("masts", -0.4, 7.6, 235, -12), V("bench", 9.9, 9.2, 270, -14),
    V("south", 10.9, 12.3, 85, -4), V("south_west", -5.4, 12.7, 285, -4), V("ladder", 0.9, 8.0, 65, -6), V("bilge", 3.0, 8.4, 180, -52),
    V("forecastle", 12.7, 6.0, 246, -8), V("table", 13.9, 9.3, 300, -22), V("bunks", 15.4, 7.0, 325, -10), V("pip", 16.9, 8.15, 270, -16), V("corner", 14.6, 5.2, 50, -14), V("back", 17.6, 8.15, 90, -6), V("stack", 4.6, 7.9, 0, -26), V("cooper", -1.2, 4.6, 215, -20), V("bench_close", 10.85, 9.2, 270, -28), V("arrival_close", -3.4, 7.6, 0, -24),
]
