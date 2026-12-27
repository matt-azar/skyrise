"""Level 18's west wing: the locker room and the baths. Run gym_floor.py, not this.

Fronts face +Z. The plunges' numbers are also in game/props/gym/baths_plunge.gd and
the sauna's in baths_sauna.gd.
"""

from gym_kit import *


ENAMEL, DARK = "#ebe7dc r0.45", "#26282a r0.6"
GLAZE, SNOW, TILES = "gym_tile_green", "gym_deck_tile", "gym_tile"
CHINA, GLASS, GROOVE = "#f2f0ea r0.15", "glass", "#6b4e30 r0.9"
PINE = "#3f8f5f r0.38"
MIRROR = "#8c9698 r0.05 m1"
GLOW = "#fff1da r0.4 g1.5"
kinds = {}


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))


def add(kind, boxes=None, script=None, **more):
    kinds["gym_baths_" + kind] = prop(clean(boxes or []), script="gym/baths_" + script if script else None, **more)


def seat(x, y, z, yaw=0, w=0.55, h=1.0, d=0.55):
    return {"at": [rn(x), rn(y), rn(z)], "size": [w, h, d], **({"yaw": yaw} if yaw else {})}


def ramp(x0, y0, x1, y1, width, z=0, along="x"):
    """An unseen slope between two edges, for feet. x0 is the lower end."""
    run, rise = x1 - x0, y1 - y0
    long = math.hypot(run, rise)
    lean = math.degrees(math.atan2(rise, run))
    if run < 0:
        lean += 180
    # The slab hangs under the line, so its middle is a little down the normal.
    n = (-rise / long, run / long) if run > 0 else (rise / long, -run / long)
    mx, my = (x0 + x1) / 2 - n[0] * 0.05, (y0 + y1) / 2 - n[1] * 0.05
    tilt = math.degrees(math.atan2(rise, run)) if run > 0 else -math.degrees(math.atan2(rise, -run))
    if along == "x":
        return b(long, 0.1, width, mx, my - 0.05, z, "none", solid=True, turn=[0, 0, rn(tilt)])
    return b(width, 0.1, long, z, my - 0.05, mx, "none", solid=True, turn=[rn(-tilt), 0, 0])


# Lockers

def lockers():
    q = [s(1.52, 0.108, 0.42, 0, 0, 0, INK), s(1.52, 1.87, 0.012, 0, 0.108, -0.222, ENAMEL)]
    q += [s(0.014, 1.86, 0.446, (i - 2) * 0.38 * 0.9908, 0.108, 0, ENAMEL) for i in range(5)]
    q += [s(1.52, 0.012, 0.446, 0, y, 0, ENAMEL) for y in (0.12, 1.036, 1.96)]
    q += [s(0.36, 0.008, 0.36, (i - 1.5) * 0.38, 0.12 + 0.012 + 0.617 + t * 0.92, -0.04, ENAMEL) for i in range(4) for t in (0, 1)]
    q += [b(0.05, 0.006, 0.006, (i - 1.5) * 0.38, 0.12 + 0.014 + 0.6 + t * 0.92, -0.05 - 0.004, CHROME) for i in range(4) for t in (0, 1)]
    q += [b(1.524, 0.05, 0.46, 0, 1.972, 0, ENAMEL, r=0.012)]
    add("lockers", q, "lockers")


def benches():
    q = [b(1.8, 0.035, 0.085, 0, 0.42, z, OAK, r=0.012) for z in (-0.145, -0.048, 0.048, 0.145)]
    for x in (-0.68, 0.68):
        q += [tube([[0, 0.012, -0.17], [0, 0.4, -0.13], [0, 0.41, 0.13], [0, 0.012, 0.17]], 0.016, CHROME, x=x), b(0.06, 0.012, 0.07, x, 0, -0.17, BLACK), b(0.06, 0.012, 0.07, x, 0, 0.17, BLACK)]
    add("bench", q + [hit(1.8, 0.45, 0.36, 0, 0, 0)], seats=[seat(-0.6, 0.455, 0), seat(0, 0.455, 0, 180), seat(0.6, 0.455, 0)])
    q = [b(1.8, 0.36, 0.42, 0, 0, 0, GLAZE), b(1.84, 0.08, 0.48, 0, 0.36, 0, SNOW, r=0.03), hit(1.8, 0.44, 0.46, 0, 0, 0)]
    add("tile_bench", q, seats=[seat(-0.55, 0.44, 0.03), seat(0.55, 0.44, 0.03)])
    q = [lathe([[0.62, 0], [0.62, 0.06], [0.66, 0.07]], 0, 0, 0, INK, sides=40), lathe([[0.66, 0.07], [0.78, 0.16], [0.8, 0.3], [0.77, 0.4], [0.7, 0.44], [0.34, 0.44]], 0, 0, 0, PINE, sides=40),
         lathe([[0.34, 0.44], [0.33, 0.72], [0.28, 0.78], [0, 0.78]], 0, 0, 0, "#f2b632 r0.38", sides=40), lathe([[0.665, 0.06], [0.675, 0.07], [0.665, 0.08]], 0, 0, 0, CHROME, sides=40),
         hit(1.1, 0.43, 1.1, 0, 0, 0), hit(0.44, 0.78, 0.44, 0, 0, 0)]
    # Piping round the seat and the back, and a seam and a button for each place.
    circle = lambda r, y, mat, t=0.012: tube([[r * math.cos(math.tau * i / 40), y, r * math.sin(math.tau * i / 40)] for i in range(41)], t, mat)
    q += [circle(0.7, 0.44, "#f1ece0 r0.6"), circle(0.34, 0.45, "#f1ece0 r0.6"), circle(0.29, 0.775, "#f1ece0 r0.6", 0.01), sph(0.07, 0.04, 0.07, 0, 0.765, 0, "#f1ece0 r0.6")]
    for i in range(8):
        c, sn = math.cos(math.tau * (i + 0.5) / 8), math.sin(math.tau * (i + 0.5) / 8)
        q.append(tube([[0.345 * c, 0.442, 0.345 * sn], [0.7 * c, 0.442, 0.7 * sn], [0.775 * c, 0.4, 0.775 * sn], [0.805 * c, 0.3, 0.805 * sn]], 0.006, "#2f6f48 r0.6"))
        q.append(sph(0.045, 0.045, 0.045, 0.337 * c, 0.6, 0.337 * sn, "#c8901f r0.5", 10))
    add("pouf", q, seats=[seat(0.56 * math.sin(math.radians(a)), 0.44, 0.56 * math.cos(math.radians(a)), a) for a in (0, 90, 180, 270)])
    q = []
    for i in range(13):  # Slats that follow a reclining back.
        a = i / 12
        y, z = (0.36 + 0.62 * ((a - 0.62) / 0.38) ** 1.15, 0.85 - 1.55 * a) if a > 0.62 else (0.36 - 0.05 * math.sin(a / 0.62 * math.pi), 0.85 - 1.55 * a)
        lean = 0 if a <= 0.62 else -48
        q.append(b(0.6, 0.02, 0.1, 0, y, z, OAK, r=0.008, turn=[-lean, 0, 0] if lean else None))
    for x in (-0.27, 0.27):
        q += [tube([[0, 0.0, 0.72], [0, 0.33, 0.72], [0, 0.335, -0.1], [0, 0.96, -0.72]], 0.014, CHROME, x=x), tube([[0, 0, -0.45], [0, 0.6, -0.4]], 0.014, CHROME, x=x)]
    add("lounger", q + [hit(0.6, 0.34, 1.5, 0, 0, 0.05)], seats=[seat(0, 0.36, -0.05, d=0.9)])
    q = [lathe([[0.2, 0], [0.2, 0.012], [0.03, 0.03], [0.022, 0.05], [0.022, 0.4], [0.05, 0.42]], 0, 0, 0, CHROME), lathe([[0.05, 0.42], [0.17, 0.43], [0.185, 0.46], [0.17, 0.5], [0, 0.505]], 0, 0, 0, "#f2b632 r0.38"), hit(0.3, 0.5, 0.3, 0, 0, 0)]
    add("stool", q, seats=[seat(0, 0.5, 0)])


# Basins, mirrors and small machines

def wash():
    q = [b(0.62, 0.07, 0.1, 0, 0.85, 0.2, CHINA, r=0.03), b(0.62, 0.07, 0.17, 0, 0.85, -0.165, CHINA, r=0.02), b(0.1, 0.07, 0.42, -0.26, 0.85, 0.02, CHINA, r=0.03), b(0.1, 0.07, 0.42, 0.26, 0.85, 0.02, CHINA, r=0.03),
         lathe([[0.03, 0.0], [0.12, 0.02], [0.2, 0.08], [0.235, 0.16], [0.225, 0.16], [0.18, 0.085], [0.1, 0.035], [0, 0.03]], 0, 0.705, 0.03, CHINA), cyl(0.045, 0.004, 0, 0.737, 0.03, CHROME),
         tube([[0, 0, 0], [0, 0.17, 0], [0, 0.17, -0.2]], 0.018, CHROME, y=0.54, z=0.03), hit(0.62, 0.92, 0.5, 0, 0, 0)]
    q += [tube([[0, 0, 0], [0, 0.86, 0]], 0.012, CHROME, x=x, z=0.19) for x in (-0.25, 0.25)]
    kinds["gym_baths_sink"] = prop(clean(q), script="tap")
    add("glass", [b(0.56, 0.86, 0.02, 0, 0, 0.01, CHROME, r=0.008), b(0.52, 0.82, 0.004, 0, 0.02, 0.019, MIRROR), b(0.5, 0.012, 0.11, 0, -0.1, 0.06, GLASS), b(0.02, 0.03, 0.1, -0.2, -0.13, 0.05, CHROME), b(0.02, 0.03, 0.1, 0.2, -0.13, 0.05, CHROME)])
    add("soap", [b(0.09, 0.16, 0.08, 0, -0.07, 0.04, ENAMEL, r=0.015), b(0.05, 0.03, 0.03, 0, -0.08, 0.09, CHROME, r=0.008), b(0.05, 0.05, 0.002, 0, 0.0, 0.0805, "#e8a0a0 r0.2")], "dispenser")
    add("dryer", [b(0.3, 0.26, 0.18, 0, 0, 0.09, ENAMEL, r=0.03), cyl(0.07, 0.05, 0, -0.04, 0.12, CHROME), cyl(0.05, 0.02, 0, 0.1, 0.18, CHROME, turn=[90, 0, 0]), b(0.3, 0.03, 0.002, 0, 0.05, 0.1805, GREEN)])
    kinds["gym_baths_dryer"]["script"] = "res://game/props/hand_dryer.gd"
    w = 2.2
    add("mirror", [b(w + 0.07, 0.97, 0.02, 0, -0.485, 0.01, CHROME, r=0.008)], "mirror")
    # The grooming counter: three panes, lamps between them.
    q = [s(3.6, 0.05, 0.5, 0, 0.8, 0, CHINA, r=0.018), b(3.58, 0.05, 0.012, 0, 0.74, 0.232, GREEN), s(3.5, 0.74, 0.04, 0, 0, -0.2, TILES)]
    q += [s(0.05, 0.8, 0.42, x, 0, -0.02, ENAMEL) for x in (-1.75, 1.75)]
    for x in (-1.2, 0, 1.2):
        q += [b(0.92, 0.98, 0.02, x, 1.0, -0.235, CHROME, r=0.009), b(0.87, 0.93, 0.004, x, 1.025, -0.224, MIRROR)]
    for x in (-1.74, -0.6, 0.6, 1.74):
        q += [b(0.1, 0.98, 0.03, x, 1.0, -0.232, ENAMEL, r=0.012)] + [sph(0.075, 0.075, 0.075, x, 1.08 + i * 0.195, -0.18, GLOW, sides=14) for i in range(5)]
    add("counter", q)
    q = [lathe([[0.05, 0], [0.052, 0.01], [0.05, 0.19], [0.054, 0.2]], 0, 0, 0, GLASS, sides=20), cyl(0.09, 0.13, 0, 0.012, 0, "#2f7fd0 r0.05 a0.6"), lathe([[0.056, 0], [0.056, 0.02], [0.02, 0.035], [0.014, 0.055], [0, 0.058]], 0, 0.2, 0, CHROME, sides=20)]
    q += [b(0.024, 0.16, 0.004, math.sin(i * 2.1) * 0.02, 0.015, math.cos(i * 2.1) * 0.02, "#1d1f24 r0.3", turn=[6 * math.cos(i), i * 50, 7]) for i in range(4)]
    add("combs", q, "combs")
    add("hair_dryer", [lathe([[0.06, 0], [0.055, 0.012], [0.012, 0.02], [0.012, 0.08], [0.03, 0.09]], 0, 0, 0, CHROME, sides=16)], "hair_dryer")
    q = [lathe([[0.28, 0], [0.27, 0.02], [0.05, 0.05], [0.045, 0.36]], 0, 0, 0, CHROME), b(0.52, 0.12, 0.5, 0, 0.36, 0.02, PINE, r=0.045), b(0.5, 0.52, 0.12, 0, 0.5, -0.24, PINE, r=0.045, turn=[-8, 0, 0]),
         b(0.06, 0.05, 0.42, -0.29, 0.62, 0.0, PINE, r=0.02), b(0.06, 0.05, 0.42, 0.29, 0.62, 0.0, PINE, r=0.02), tube([[-0.29, 0.4, 0.12], [-0.29, 0.62, 0.14]], 0.012, CHROME), tube([[0.29, 0.4, 0.12], [0.29, 0.62, 0.14]], 0.012, CHROME),
         tube([[0, 0.05, -0.3], [0, 1.3, -0.4], [0, 1.72, -0.36], [0, 1.78, -0.24], [0, 1.7, -0.16]], 0.018, CHROME), b(0.4, 0.03, 0.2, 0, 0.12, 0.34, CHROME, r=0.01), hit(0.6, 0.46, 0.6, 0, 0, 0), hit(0.6, 0.9, 0.12, 0, 0, -0.27)]
    add("hood", q, "hood", seats=[seat(0, 0.48, 0.02, w=0.6, h=1.05, d=0.6)])
    q = [s(0.72, 1.76, 0.34, 0, 0, 0, "#e4572e r0.35", r=0.03), b(0.62, 0.66, 0.012, 0, 0.98, 0.17, ENAMEL, r=0.004), b(0.6, 0.4, 0.004, 0, 1.18, 0.162, DARK), b(0.58, 0.13, 0.01, 0, 0.72, 0.17, DARK, r=0.004), b(0.6, 0.02, 0.05, 0, 0.7, 0.19, CHROME, r=0.008),
         b(0.66, 0.09, 0.02, 0, 1.64, 0.178, "#f2b632 r0.4", r=0.008), b(0.62, 0.36, 0.006, 0, 0.2, 0.17, "#c8431f r0.4"), b(0.6, 0.4, 0.004, 0, 1.2, 0.2, GLASS)]
    q += [b(0.72, 0.05, 0.34, 0, 0, 0, INK)]
    add("vending", q, "vending")
    q = [s(0.7, 0.03, 0.5, 0, 0.7, 0, OAK, r=0.01)] + [tube([[0, 0, 0], [0, 0.7, 0]], 0.013, CHROME, x=x, z=z) for x in (-0.31, 0.31) for z in (-0.21, 0.21)]
    q += [b(0.56, 0.2, 0.012, 0, 0.73, z, "#f2b632 r0.6") for z in (-0.16, 0.16)] + [b(0.012, 0.2, 0.33, x, 0.73, 0, "#f2b632 r0.6") for x in (-0.275, 0.275)] + [b(0.54, 0.01, 0.31, 0, 0.735, 0, DARK)]
    q += [b(0.2, 0.05, 0.14, -0.12, 0.8, 0.02, "#7fb9e0 r0.95", r=0.02, turn=[10, 30, 0]), b(0.18, 0.05, 0.16, 0.1, 0.79, -0.03, "#e4572e r0.95", r=0.02, turn=[0, -20, 12]), sph(0.13, 0.13, 0.13, 0.14, 0.82, 0.07, "#d6e04a r0.9"), tube([[-0.02, 0.8, 0.05], [0.05, 0.93, 0.02], [0.12, 0.97, -0.02]], 0.009, INK), hit(0.6, 0.22, 0.4, 0, 0.7, 0)]
    add("lost", q, "lost")
    q = [s(0.42, 0.06, 0.52, 0, 0, 0.1, INK, r=0.015), b(0.36, 0.008, 0.4, 0, 0.06, 0.12, "gym_rubber"), s(0.09, 1.32, 0.05, 0, 0.05, -0.1, ENAMEL, r=0.015), b(0.13, 0.05, 0.07, 0, 1.36, -0.08, ENAMEL, r=0.02), b(0.012, 0.7, 0.012, 0.03, 1.2, -0.11, CHROME), b(0.012, 0.012, 0.22, 0.03, 1.86, -0.01, CHROME), b(0.09, 0.02, 0.002, 0, 1.0, -0.0745, GREEN)]
    add("scale", q, "scale")
    q = [b(0.24, 0.29, 0.05, 0, -0.145, 0.025, ENAMEL, r=0.02), b(0.05, 0.02, 0.05, -0.072, 0.085, 0.06, CHROME, r=0.006), b(0.05, 0.02, 0.05, -0.072, -0.105, 0.06, CHROME, r=0.006)]
    add("phone", q, "phone")
    q = [s(0.44, 0.34, 0.38, 0, 0.62, 0, "#c9cdd0 r0.32 m0.9", r=0.05), b(0.36, 0.01, 0.3, 0, 0.945, 0.01, "#9aa0a4 r0.25 m1", r=0.004), b(0.05, 0.05, 0.05, 0.13, 0.95, 0.12, CHROME, r=0.015), cyl(0.05, 0.02, 0, 0.8, 0.19, "#3f8f5f r0.3", turn=[90, 0, 0]), b(0.6, 1.0, 0.02, 0, 0.5, -0.19, GLAZE)]
    # A raised rim round the basin, a bubbler on its stem, a push bar and the vent under it.
    q += [tube([[-0.2, 0.962, -0.14], [0.2, 0.962, -0.14], [0.2, 0.962, 0.17], [-0.2, 0.962, 0.17], [-0.2, 0.962, -0.14]], 0.012, CHROME), tube([[0.09, 0.95, -0.1], [0.09, 1.07, -0.1], [0.08, 1.1, -0.07], [0.02, 1.09, -0.01]], 0.012, CHROME),
          lathe([[0.012, 0], [0.022, 0.014], [0.014, 0.024], [0, 0.025]], 0.02, 1.078, -0.008, CHROME, sides=14), tube([[-0.13, 0.73, 0.2], [-0.13, 0.73, 0.225], [0.13, 0.73, 0.225], [0.13, 0.73, 0.2]], 0.012, CHROME)]
    q += [b(0.26, 0.012, 0.006, 0, 0.645 + i * 0.022, 0.191, DARK) for i in range(3)]
    add("fountain", q, "fountain")
    q = [b(0.7, 0.24, 0.5, 0, 0.36, 0.0, "#e4572e r0.35", r=0.03), b(0.7, 0.04, 0.5, 0, 0, 0, INK, r=0.012), b(0.7, 0.34, 0.1, 0, 0.03, -0.2, "#e4572e r0.35"), b(0.08, 0.34, 0.5, -0.31, 0.03, 0, "#e4572e r0.35", r=0.02), b(0.08, 0.34, 0.5, 0.31, 0.03, 0, "#e4572e r0.35", r=0.02), b(0.62, 0.005, 0.42, 0, 0.6, 0, CHROME),
         b(0.5, 0.36, 0.03, 0, 0.72, -0.05, "#e4572e r0.35", r=0.012), tube([[-0.2, 0.6, -0.05], [-0.2, 1.1, -0.05], [0.2, 1.1, -0.05], [0.2, 0.6, -0.05]], 0.015, CHROME), hit(0.7, 0.62, 0.5, 0, 0, 0)]
    add("shine", q, "shine")


def towels():
    q = [s(0.03, 1.7, 0.36, x, 0, 0, OAK, r=0.008) for x in (-0.7, 0.7)] + [s(1.4, 0.025, 0.34, 0, y, 0, OAK) for y in (0.12, 0.5, 0.88, 1.26, 1.64)] + [b(1.4, 1.6, 0.012, 0, 0.1, -0.17, ENAMEL)]
    add("towels", q, "towels", models=[{"scene": "res://art/models/gym_towels/gym_towels.gltf", "at": [0, 0, 0], "only": ["Baths"]}])
    q = [hit(0.56, 0.8, 0.56, 0, 0, 0)]
    q += [tube([[sx * 0.27, 0.05, sz * 0.27], [sx * 0.27, 0.78, sz * 0.27]], 0.013, CHROME) for sx in (-1, 1) for sz in (-1, 1)]
    q += [tube([[-0.27, 0.78, -0.27], [0.27, 0.78, -0.27], [0.27, 0.78, 0.27], [-0.27, 0.78, 0.27], [-0.27, 0.78, -0.27]], 0.013, CHROME)]
    q += [b(0.5, 0.66, 0.012, 0, 0.12, z, "#f1ece0 r0.95") for z in (-0.25, 0.25)] + [b(0.012, 0.66, 0.5, x, 0.12, 0, "#f1ece0 r0.95") for x in (-0.25, 0.25)] + [b(0.504, 0.12, 0.016, 0, 0.45, 0.25, "#3f8f5f r0.95"), b(0.016, 0.12, 0.504, 0.25, 0.45, 0, "#3f8f5f r0.95"), b(0.016, 0.12, 0.504, -0.25, 0.45, 0, "#3f8f5f r0.95"), b(0.504, 0.12, 0.016, 0, 0.45, -0.25, "#3f8f5f r0.95")]
    q += [b(0.5, 0.02, 0.5, 0, 0.1, 0, INK)] + [cyl(0.06, 0.025, x, 0.018, z, BLACK, turn=[0, 0, 90]) for x in (-0.27, 0.27) for z in (-0.27, 0.27)]
    q += [b(0.26, 0.08, 0.2, -0.04 + 0.05 * i, 0.4 + 0.045 * i, 0.03 * (i - 1), "#f1ece0 r0.95", r=0.035, turn=[8 * i, 37 * i, 6]) for i in range(3)]
    add("hamper", q, "hamper")


def cart():
    q = [s(0.48, 0.03, 0.8, 0, y, 0, "#f2b632 r0.45", r=0.01) for y in (0.14, 0.5, 0.86)]
    q += [tube([[x, 0.08, z], [x, 0.96 if z > 0 else 1.05, z]], 0.012, CHROME) for x in (-0.22, 0.22) for z in (-0.38, 0.38)] + [tube([[-0.22, 1.05, -0.38], [-0.2, 1.08, -0.44], [0.2, 1.08, -0.44], [0.22, 1.05, -0.38]], 0.012, CHROME)]
    q += [cyl(0.09, 0.03, x, 0.03, z, BLACK, turn=[0, 0, 90]) for x in (-0.22, 0.22) for z in (-0.36, 0.36)]
    for i, (x, z, color) in enumerate(((-0.13, -0.26, "#3f8f5f r0.2"), (0.0, -0.28, "#7fb9e0 r0.2"), (0.13, -0.26, "#e4572e r0.2"))):
        q += [lathe([[0.035, 0], [0.037, 0.13], [0.014, 0.17], [0.014, 0.19]], x, 0.89, z, color, sides=14), b(0.03, 0.035, 0.07, x, 1.075, z + 0.012, "#f1ece0 r0.4", r=0.008)]
    q += [b(0.28, 0.05, 0.2, 0, 0.53 + i * 0.05, -0.2, "#7fb9e0 r0.95" if i % 2 else "#f1ece0 r0.95", r=0.02) for i in range(3)] + [cyl(0.11, 0.1, x, 0.53, 0.2, "#f4f2ec r0.9") for x in (-0.12, 0.02, 0.14)]
    q += [b(0.3, 0.2, 0.3, 0, 0.17, 0.1, "#1c2b4a r0.6", r=0.02)]
    add("supply_cart", q)
    add("mop", [], "cart")
    add("puddle", [], "puddle")


# Stalls

def stalls():
    n, w, d = 4, 0.95, 1.45
    q = [s(0.028, 1.75, d, (i - n / 2) * w, 0.2, 0, PINE, r=0.004) for i in range(n + 1)] + [cyl(0.03, 0.2, (i - n / 2) * w, 0, z, CHROME) for i in range(n + 1) for z in (-0.4, 0.6)]
    for i in range(n):
        for side in (-1, 1):
            q += [s(0.14, 1.95, 0.03, (i - n / 2 + 0.5) * w + side * 0.405, 0.05, d / 2 - 0.015, PINE)]
    q += [b(n * w, 0.05, 0.05, 0, 2.0, d / 2 - 0.015, CHROME)]
    add("stalls", q)
    q = [lathe([[0, 0], [0.11, 0], [0.1, 0.12], [0.13, 0.25], [0.19, 0.36], [0.2, 0.4], [0.15, 0.4], [0.12, 0.28], [0.05, 0.2], [0, 0.19]], 0, 0, 0.14, CHINA), b(0.4, 0.34, 0.17, 0, 0.4, -0.2, CHINA, r=0.02), b(0.42, 0.03, 0.19, 0, 0.74, -0.2, CHINA, r=0.01),
         lathe([[0.2, 0], [0.205, 0.012], [0.2, 0.025], [0.13, 0.02], [0.13, 0]], 0, 0.4, 0.14, "#1d1f24 r0.3"), cyl(0.05, 0.012, 0, 0.77, -0.2, CHROME), b(0.2, 0.38, 0.25, 0, 0, -0.12, CHINA, r=0.03), hit(0.4, 0.4, 0.7, 0, 0, 0), cyl(0.1, 0.1, 0.4, 0.6, 0.1, "#f4f2ec r0.9", turn=[0, 0, 90]), b(0.02, 0.05, 0.12, 0.45, 0.66, 0.1, CHROME)]
    kinds["gym_baths_toilet"] = prop(clean(q), script="toilet", seats=[seat(0, 0.42, 0.14, w=0.42, h=0.45, d=0.45)])
    add("door", [], "door")


def showers():
    q = [cyl(0.026, 1.0, 0, 1.14, 0.045, CHROME), tube([[0, 2.13, 0.045], [0, 2.2, 0.08], [0, 2.22, 0.2], [0, 2.2, 0.32], [0, 2.15, 0.36]], 0.012, CHROME), lathe([[0.075, 0], [0.078, 0.014], [0.03, 0.035], [0.014, 0.06]], 0, 2.115, 0.36, CHROME, turn=[-10, 0, 0]), cyl(0.15, 0.02, 0, 1.08, 0.055, CHROME, turn=[90, 0, 0]),
         b(0.2, 0.02, 0.1, 0.32, 1.1, 0.055, CHROME, r=0.008), b(0.08, 0.03, 0.05, 0.32, 1.12, 0.06, "#7ac08a r0.35", r=0.012), cyl(0.13, 0.004, 0, 0, 0.55, CHROME)]
    q += [b(0.09, 0.0045, 0.006, 0, 0.0005, 0.52 + i * 0.02, DARK) for i in range(4)]
    add("shower", q, "shower")
    n, w, d = 3, 1.15, 1.2
    q = [s(0.09, 2.0, d, (i - n / 2) * w + (0.045 if i == 0 else 0), 0, 0, GLAZE) for i in range(1, n + 1)] + [b(0.11, 0.04, d + 0.02, (i - n / 2) * w, 2.0, 0, SNOW, r=0.012) for i in range(1, n + 1)]
    q += [b(n * w, 0.028, 0.028, 0, 1.99, d / 2 - 0.05, CHROME)]
    add("shower_stalls", q)
    add("curtain", [], "curtain")
    add("footprints", [], "footprints")
    q = []
    w, d = 1.5, 0.9
    q += [s(w + 0.16, 0.036, 0.08, 0, 0, side * (d / 2 + 0.04), SNOW, r=0.012) for side in (-1, 1)] + [s(0.08, 0.036, d, side * (w / 2 + 0.04), 0, 0, SNOW, r=0.012) for side in (-1, 1)] + [b(w, 0.006, d, 0, 0, 0, "gym_baths_wet")]
    add("foot_bath", q, "foot_bath")


# The plunges

RO, RI, TOP, LOW = 2.5, 1.95, 1.15, 0.1


def plunges():
    wet = "gym_baths_wet"
    q = [lathe([[RO, 0], [RO, 0.3]], 0, 0, 0, GLAZE, sides=56), lathe([[RO + 0.004, 0], [RO + 0.004, 0.12]], 0, 0.3, 0, SNOW, sides=56), lathe([[RO, 0], [RO, 0.1]], 0, 0.42, 0, GLAZE, sides=56),
         lathe([[RO + 0.004, 0], [RO + 0.004, 0.12]], 0, 0.52, 0, SNOW, sides=56), lathe([[RO, 0], [RO, TOP - 0.7]], 0, 0.64, 0, GLAZE, sides=56),
         lathe([[RO + 0.03, 0], [RO + 0.035, 0.03], [RO + 0.01, 0.06], [RI + 0.01, 0.06], [RI - 0.03, 0.045], [RI - 0.03, 0.0]], 0, TOP - 0.06, 0, SNOW, sides=56),
         lathe([[RI, TOP - 0.06], [RI, 0.53], [1.5, 0.53], [1.48, 0.5], [1.5, 0.47], [1.5, LOW], [0, LOW]], 0, 0, 0, wet, sides=56)]
    n = 24
    for i in range(n):
        a = 360 * i / n
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        q.append(b(0.55, TOP, 0.68, 2.225 * x, 0, 2.225 * z, "none", solid=True, turn=[0, -a, 0] if a else None))
        if 30 < a < 330:
            q.append(b(0.45, 0.53, 0.55, 1.725 * x, 0, 1.725 * z, "none", solid=True, turn=[0, -a, 0]))
    q.append(hit(3.4, LOW, 3.4, 0, 0, 0))
    t, w = 0.28, 1.4
    for k in range(4):  # Up from the floor
        h = TOP * (k + 1) / 5
        x0 = RO - 0.06
        x1 = RO + t * (4 - k)
        q += [b(x1 - x0, h - 0.045, w, (x0 + x1) / 2, 0, 0, GLAZE), b(t + 0.03, 0.045, w + 0.03, x1 - t / 2 + 0.008, h - 0.045, 0, SNOW, r=0.012)]
    q.append(ramp(RO + 5 * t, 0, RO, TOP, w))
    t = 0.26
    for k in range(4):  # And down into the water
        h = TOP - (TOP - LOW) * (k + 1) / 5
        x1 = RI - t * k
        q.append(b(t, h - LOW, 1.2, x1 - t / 2 + (0.02 if k == 0 else 0), LOW, 0, wet))
    q.append(ramp(RI - 5 * t, LOW, RI, TOP, 1.2))
    for side in (-1, 1):
        z = side * 0.72
        q.append(tube([[3.78, 0, z], [3.78, 0.9, z], [3.7, 0.98, z], [2.55, 1.93, z], [2.35, 2.0, z], [1.9, 2.0, z], [1.6, 1.75, z], [0.95, 1.2, z], [0.85, 1.1, z], [0.85, LOW, z]], 0.019, CHROME))
    for i in range(8):  # Jets
        a = math.radians(45 + 38.6 * i)
        q.append(b(0.07, 0.07, 0.025, (RI - 0.012) * math.cos(a), 0.68, (RI - 0.012) * math.sin(a), CHROME, r=0.012, turn=[0, rn(-math.degrees(a) - 90), 0]))
    add("hot", q, "plunge")
    # The cold one stands in its alcove: the back and sides are the room's walls.
    wet = "gym_baths_cold"
    front, back = -0.42, -2.52
    W, X = 4.02, 1.5
    q = [b(W, TOP - 0.05, 0.05, 0, 0, -0.025, "gym_tile_cobalt"), b(W, 0.12, 0.06, 0, 0.42, -0.027, SNOW), b(W, 0.06, 0.47, 0, TOP - 0.06, -0.2, SNOW, r=0.02), s(W, 0.06, 0.2, 0, TOP - 0.06, back - 0.08, SNOW, r=0.02)]
    q += [s((W / 2 - X) + 0.03, 0.06, 2.12, side * (X + (W / 2 - X) / 2 - 0.015), TOP - 0.06, (front + back) / 2, SNOW, r=0.02) for side in (-1, 1)]
    q += [hit(W, TOP, 0.42, 0, 0, front / 2), hit(W, TOP - 0.06, 0.16, 0, 0, back - 0.08)] + [hit(W / 2 - X, TOP - 0.06, 2.1, side * (X + (W / 2 - X) / 2), 0, (front + back) / 2) for side in (-1, 1)]
    q += [s(2 * X, 0.02, front - back, 0, LOW - 0.02, (front + back) / 2, wet), b(2 * X, TOP - LOW - 0.06, 0.02, 0, LOW, front + 0.01, wet), b(2 * X, TOP - LOW - 0.06, 0.02, 0, LOW, back - 0.01, wet)]
    q += [b(0.02, TOP - LOW - 0.06, front - back, side * (X + 0.01), LOW, (front + back) / 2, wet) for side in (-1, 1)] + [s(0.42, 0.43, front - back, side * (X - 0.21), LOW, (front + back) / 2, wet) for side in (-1, 1)]
    t, w = 0.28, 1.5
    for k in range(4):
        h = TOP * (k + 1) / 5
        z1 = t * (4 - k)
        q += [b(w, h - 0.045, z1 + 0.02, 0, 0, z1 / 2 - 0.01, "gym_tile_cobalt"), b(w + 0.03, 0.045, t + 0.03, 0, h - 0.045, z1 - t / 2 + 0.008, SNOW, r=0.012)]
    q.append(ramp(5 * t, 0, 0, TOP, w, along="z"))
    t = 0.24
    for k in range(4):
        h = TOP - (TOP - LOW) * (k + 1) / 5
        q.append(b(1.1, h - LOW, t, 0, LOW, front - t * k - t / 2, wet))
    q.append(ramp(front - 5 * t, LOW, front, TOP, 1.1, along="z"))
    for side in (-1, 1):
        x = side * 0.78
        q.append(tube([[x, 0, 1.28], [x, 0.9, 1.28], [x, 0.98, 1.2], [x, 1.93, 0.05], [x, 2.0, -0.12], [x, 2.0, -0.45], [x, 1.8, -0.7], [x, 1.2, -1.36], [x, LOW, -1.4]], 0.019, CHROME))
    add("cold", q, "plunge")


# Heat

def sauna():
    X, Z, H = 1.9, 1.775, 2.4
    q = []

    def boards(w, h, x, y, z, across):
        """A panel of horizontal boards, on a wall that runs along x or z."""
        q.append(b(w, h, 0.02, x, y, z, OAK) if across else b(0.02, h, w, x, y, z, OAK))
        for i in range(1, int(H / 0.16) + 1):
            at = i * 0.16
            if y < at < y + h:
                q.append(b(w, 0.005, 0.022, x, at, z, GROOVE) if across else b(0.022, 0.005, w, x, at, z, GROOVE))
    boards(2 * X, H, 0, 0, -Z + 0.075, True)  # Clear of the window behind it
    boards(2 * Z, H, -X + 0.012, 0, 0, False)
    boards(2 * Z, H, X - 0.012, 0, 0, False)
    f = Z - 0.012
    boards(0.475, H, -1.6625, 0, f, True); boards(0.85, H - 2.1, -1.0, 2.1, f, True); boards(0.275, H, -0.4375, 0, f, True)
    boards(1.0, 1.0, 0.2, 0, f, True); boards(1.0, H - 1.9, 0.2, 1.9, f, True); boards(1.2, H, 1.3, 0, f, True)
    q += [b(2 * X, 0.04, 2 * Z, 0, H, 0, OAK)] + [b(2 * X, 0.004, 0.006, 0, H - 0.002, -Z + 0.2 * i, GROOVE) for i in range(1, 18)]
    q += [b(0.09, 0.02, 2.2, -1.6 + i * 0.13, 0.004, 0.45, OAK, r=0.006) for i in range(20)]  # Duckboard
    # Two tiers across the back, one along the west side
    for y, z0, depth in ((0.9, -Z + 0.3, 0.56), (0.46, -Z + 0.86, 0.5)):
        n = 5 if depth > 0.52 else 4
        q += [b(2 * X - 0.05, 0.03, depth / n - 0.018, 0, y - 0.03, z0 - depth / 2 + (i + 0.5) * depth / n, OAK, r=0.009) for i in range(n)]
        q += [b(2 * X - 0.05, 0.07, 0.025, 0, y - 0.1, z0 + depth / 2 - 0.02, OAK), hit(2 * X, y, depth, 0, 0, z0)]
        q += [b(0.05, y - 0.03, 0.05, x, 0, z0 + depth / 2 - 0.06, OAK) for x in (-1.8, -0.6, 0.6, 1.8)]
    q += [b(0.46, 0.03, 1.1, -X + 0.27, 0.43, -0.1, OAK, r=0.01), hit(0.46, 0.46, 1.1, -X + 0.27, 0, -0.1)] + [b(0.4, 0.43, 0.05, -X + 0.27, 0, z, OAK) for z in (-0.6, 0.4)]
    q += [b(2 * X - 0.3, 0.05, 0.02, 0, y, -Z + 0.12 + 0.03 * i, OAK, r=0.008, turn=[-12, 0, 0]) for i, y in enumerate((1.42, 1.28, 1.14))]
    q += [b(2 * X - 0.4, 0.012, 0.02, 0, 0.84, -Z + 0.62, "#ffb060 r0.4 g1.6")]  # A warm strip under the upper bench
    # The stove, its guard, and the bucket
    q += [b(0.5, 0.66, 0.5, 1.28, 0.06, 1.12, "#2c2e31 r0.45 m0.4", r=0.02), b(0.36, 0.2, 0.01, 1.28, 0.14, 0.868, DARK), s(0.52, 0.8, 0.52, 1.28, 0, 1.12, "none")]
    q += [b(0.52, 0.09, 0.02, 1.28, 0.71, z, "#2c2e31 r0.45 m0.4") for z in (0.87, 1.37)] + [b(0.02, 0.09, 0.52, x, 0.71, 1.12, "#2c2e31 r0.45 m0.4") for x in (1.03, 1.53)]
    q += [s(0.05, 0.05, 0.8, 0.9, y, 1.37, OAK, r=0.012) for y in (0.45, 0.72)] + [s(0.95, 0.05, 0.05, 1.4, y, 0.72, OAK, r=0.012) for y in (0.45, 0.72)] + [b(0.05, 0.78, 0.05, x, 0, z, OAK, r=0.01) for x, z in ((0.9, 0.72), (0.9, 1.72))]
    q += [lathe([[0.13, 0], [0.16, 0.27], [0.15, 0.27], [0.125, 0.02], [0, 0.02]], 0.62, 0.03, 1.36, OAK), cyl(0.29, 0.006, 0.62, 0.24, 1.36, "#5a6a68 r0.03")] + [lathe([[0.134 + y * 0.111, 0], [0.137 + y * 0.111, 0.022]], 0.62, 0.03 + y, 1.36, CHROME) for y in (0.05, 0.2)]
    q += [tube([[-0.155, 0.28, 0], [-0.1, 0.42, 0], [0, 0.46, 0], [0.1, 0.42, 0], [0.155, 0.28, 0]], 0.007, CHROME, x=0.62, z=1.36)]
    up, low = [seat(x, 0.9, -Z + 0.3, w=0.7, h=1.3) for x in (-1.2, 0, 1.2)], [seat(x, 0.46, -Z + 0.84, w=0.7) for x in (-0.6, 0.6)]
    add("sauna", q, "sauna", seats=up + low + [seat(-X + 0.28, 0.46, -0.1, 90)])


def steam_room():
    H = 1.775
    q = []
    for y, z0, depth in ((0.88, -H + 0.27, 0.54), (0.45, -H + 0.79, 0.5)):
        q += [s(2 * H, y - 0.05, depth, 0, 0, z0, GLAZE), s(2 * H, 0.05, depth + 0.03, 0, y - 0.05, z0 + 0.01, SNOW, r=0.018)]
    q += [s(0.5, 0.4, 1.7, -H + 0.25, 0, 0.12, GLAZE), s(0.52, 0.05, 1.72, -H + 0.26, 0.4, 0.13, SNOW, r=0.018)]
    q += [cyl(0.2, 0.005, 0.1, 0, 0.5, CHROME)] + [b(0.14, 0.0055, 0.008, 0.1, 0.0005, 0.45 + i * 0.025, DARK) for i in range(5)]
    q += [tube([[H - 0.03, 1.18, 1.05], [H - 0.1, 1.18, 1.05]], 0.02, CHROME), tube([[H - 0.04, 1.15, 1.05], [H - 0.04, 0.4, 1.05], [H - 0.06, 0.34, 1.0], [H - 0.06, 0.34, 0.25], [H - 0.12, 0.34, 0.2]], 0.022, CHROME), b(0.12, 0.09, 0.14, H - 0.16, 0.295, 0.2, CHROME, r=0.03)]
    q += [lathe([[0.04, 0], [0.055, 0.03], [0.05, 0.12], [0.03, 0.15], [0.035, 0.17]], -1.55, 0.45, -0.55, "#3f8f5f r0.2")] + [tube([[0, 0.15, 0], [0.04 * math.cos(i * 1.3), 0.32, 0.04 * math.sin(i * 1.3)], [0.11 * math.cos(i * 1.3), 0.42 + 0.03 * (i % 3), 0.11 * math.sin(i * 1.3)]], 0.003, "#5a7a5c r0.8", x=-1.55, y=0.45, z=-0.55, sides=5) for i in range(6)]
    q += [sph(0.045, 0.045, 0.012, -1.55 + r * math.cos(i * 1.3), 0.6 + r * 2.6, -0.55 + r * math.sin(i * 1.3), "#7fa08a r0.8", sides=8) for i in range(6) for r in (0.05, 0.08, 0.11)]  # Eucalyptus
    add("steam_room", q, "steam_room", seats=[seat(x, 0.88, -H + 0.28, w=0.7, h=1.3) for x in (-1.0, 0, 1.0)] + [seat(x, 0.45, -H + 0.78, w=0.7) for x in (-0.5, 0.5)] + [seat(-H + 0.27, 0.45, 0.5, 90)])


def rest():
    q = [b(1.9, 0.1, 0.68, 0, 0.64, 0, PINE, r=0.045), b(1.86, 0.05, 0.62, 0, 0.6, 0, OAK), b(0.3, 0.07, 0.4, 0.78, 0.735, 0, "#f1ece0 r0.95", r=0.03), hit(1.9, 0.74, 0.68, 0, 0, 0), b(1.5, 0.03, 0.4, 0, 0.18, 0, OAK)]
    q += [b(0.06, 0.6, 0.06, x, 0, z, OAK, r=0.012) for x in (-0.82, 0.82) for z in (-0.24, 0.24)] + [b(0.5, 0.045, 0.3, -0.3, 0.21, 0, "#f1ece0 r0.95", r=0.02), b(0.09, 0.0455, 0.302, -0.2, 0.21, 0, "#3f8f5f r0.95", r=0.02)]
    add("table", q, "lie")
    q = [lathe([[0.17, 0], [0.165, 0.02], [0.03, 0.045], [0.014, 0.06], [0.014, 1.02]], 0, 0, 0, CHROME), b(0.1, 0.17, 0.07, 0, 1.02, 0.01, ENAMEL, r=0.015), tube([[0, 1.15, 0], [0, 1.84, 0], [0.01, 1.95, 0.08], [0.03, 1.95, 0.3], [0.05, 1.85, 0.4]], 0.012, CHROME),
         lathe([[0.13, 0], [0.12, 0.06], [0.05, 0.13], [0.025, 0.15], [0, 0.152]], 0.05, 1.7, 0.42, ENAMEL, turn=[12, 0, 0]), hit(0.2, 1.2, 0.2, 0, 0, 0)]
    add("heat_lamp", q, "heat_lamp")
    q = [cyl(0.5, 0.05, 0, -0.05, 0, ENAMEL), lathe([[0, 0], [0.18, 0.004], [0.22, 0.03], [0.235, 0.09]], 0, -0.14, 0, GLOW, sides=28), lathe([[0.235, 0], [0.24, 0.008], [0.235, 0.016]], 0, -0.056, 0, CHROME, sides=28)]
    add("drum", q)
    add("globe", [tube([[0, 0.3, 0], [0, 1.0, 0]], 0.008, CHROME), lathe([[0.05, 0], [0.05, 0.04], [0.012, 0.07]], 0, 0.29, 0, CHROME, sides=16), sph(0.32, 0.32, 0.32, 0, 0, 0, GLOW, sides=24)])
    add("sign", [], "sign")


# Stripes on the walls

def band(path, wide):
    """A flat stripe along points, for a prism."""
    left, right = [], []
    for i, (x, y) in enumerate(path):
        ax, ay = path[max(i - 1, 0)]
        bx, by = path[min(i + 1, len(path) - 1)]
        long = math.hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / long, (bx - ax) / long
        left.append([x + nx * wide / 2, y + ny * wide / 2])
        right.append([x - nx * wide / 2, y - ny * wide / 2])
    return left + right[::-1]


def stripe(path, wide, color, z=0.004):
    pts = band(path, wide)
    low = min(p[1] for p in pts)
    return prism([[p[0], p[1] - low] for p in pts], 0.006, 0, low, z, color)


def graphics():
    # Beside the towels: three stripes run along the wall and turn up to the ceiling.
    q = []
    for i, color in enumerate((GREEN, YELLOW, SKY)):
        r = 1.75 - i * 0.34
        cx, cy = 1.2, 2.75
        q.append(stripe([[-3.68, cy - r]] + [p for p in arc(cx, cy, r, -90, 0, 20)] + [[cx + r, 3.74]], 0.3, color))
    add("sweep", q)
    for name, long in (("a", 9.8), ("b", 5.9), ("c", 4.2), ("d", 3.4)):
        add("lines_" + name, [b(long, 0.2, 0.006, 0, 0.26 * (2 - i), 0.003, color) for i, color in enumerate((GREEN, YELLOW, SKY))])
    # The same three on the floor, from the lobby's door to the plunge. Points are x, and meters north of z = 4.4.
    q = []
    for i, color in enumerate((SKY, YELLOW, GREEN)):
        o = (i - 1) * 0.15
        path = [[-8.1, 0.45 + o]] + [[-9.6 - (0.8 - o) * math.sin(math.radians(a)), 1.25 - (0.8 - o) * math.cos(math.radians(a))] for a in range(0, 91, 9)]
        path += [[-10.4 + o, 9.8]] + [[-11.2 + (0.8 + o) * math.cos(math.radians(a)), 9.8 + (0.8 + o) * math.sin(math.radians(a))] for a in range(9, 82, 9)]
        pts = band(path, 0.11)
        low, high = min(p[1] for p in pts), max(p[1] for p in pts)
        tall = high - low
        q.append(prism([[p[0] + 10, p[1] - low] for p in pts], 0.003, 0, 0.0016 - tall / 2, 4.4 - (low + high) / 2, color, turn=[-90, 0, 0]))
    add("floor_lines", q)
    q = [prism(arc(0, 0.3, 0.3, 0, 360, 36)[:-1], 0.006, 0, 0, 0.003, GREEN), b(0.3, 0.06, 0.004, -0.03, 0.27, 0.007, WHITE), prism([[0.0, 0.0], [0.17, 0.13], [0.0, 0.26], [0.0, 0.18], [0.06, 0.13], [0.0, 0.08]], 0.004, 0.0, 0.17, 0.007, WHITE)]
    add("arrow", q, script="arrow")


for make in (lockers, benches, wash, towels, cart, stalls, showers, plunges, sauna, steam_room, rest, graphics):
    make()
wprops("gym_baths", kinds, apart=True)

WALLS = [
    wall("baths_wash_east", [-15.7, 7.6], [-15.7, 15], "gym_wall"),
    wall("baths_shower_north", [-20, -1.6], [-14.2, -1.6], TILES),
    wall("baths_shower_east", [-12.3, -1.6], [-12.3, 3], TILES),
    wall("baths_steam_east", [-16.2, -15], [-16.2, -11.2], GLAZE),
    wall("baths_steam_front", [-20, -11.2], [-16.2, -11.2], GLAZE, [gap("way", 2.9, 0.85, 2.1)]),
    wall("baths_sauna_west", [-12, -15], [-12, -11.2], TILES),
    wall("baths_sauna_front", [-12, -11.2], [-8, -11.2], TILES, [gap("way", 1.0, 0.85, 2.1), {"id": "glass", "kind": "window", "at": 2.2, "width": 1.0, "height": 0.9, "sill": 1.0}]),
]

K = "gym_baths_"
A = ["WWWG", "GGGY", "YSSW", "WWWW"], ["WWGG", "GGYY", "SSWW", "WWWW"]
C = ["WWWS", "SSCC", "CWWW", "WWWW"], ["WWSS", "SCCC", "WWWW", "WWWW"]
D = ["WWWW", "OOOY", "YYWW", "WWWW"], ["WWWO", "OOYY", "YWWW", "WWWW"]


def sign(id, text, x, z, y, yaw, height=0.3, color=INK, **more):
    return P("baths_sign_" + id, K + "sign", x, z, yaw, y=y, text=text, height=height, color=color, **more)


def paper(id, x, z, y, yaw, standing=True):
    return P("baths_card_" + id, "document", x, z, yaw, y=y, text="gym_baths/" + id, **({"standing": True, "fixed": True} if standing else {}))


bank_z = (9.16, 10.68, 12.2, 13.72)
PROPS = [P(f"baths_lockers_{1 + 8 * i}", K + "lockers", -8.335, bank_z[i], -90, first=1 + 8 * i, paint=A[0][i] + A[1][i], **({"ajar": "28"} if i == 3 else {})) for i in range(4)]
PROPS += [P(f"baths_lockers_{33 + 8 * i}", K + "lockers", -11.765, bank_z[3 - i], 90, first=33 + 8 * i, paint=C[0][i] + C[1][i], **({"ajar": "64"} if i == 3 else {})) for i in range(4)]
PROPS += [P(f"baths_lockers_{65 + 8 * i}", K + "lockers", -12.235, bank_z[i], -90, first=65 + 8 * i, paint=D[0][i] + D[1][i]) for i in range(4)]
PROPS += [
    # Locker room
    P("baths_bench_a", K + "bench", -10.05, 10.3, 90), P("baths_bench_b", K + "bench", -10.05, 12.8, 90), P("baths_bench_c", K + "bench", -13.95, 11.9, 90),
    P("baths_puddle", K + "puddle", -11.27, 8.6, 90),
    P("baths_phone", K + "phone", -8.1, 5.3, -90, y=1.42), P("baths_scale", K + "scale", -8.3, 6.3, -90), P("baths_shine", K + "shine", -8.37, 7.55, -90),
    P("baths_counter", K + "counter", -15.2, 3.36), P("baths_hood", K + "hood", -12.35, 3.62), P("baths_pouf", K + "pouf", -13.6, 6.4),
    *[P(f"baths_stool_{i + 1}", K + "stool", -16.4 + 1.2 * i, 4.0, 15 * i) for i in range(3)],
    P("baths_combs", K + "combs", -14.55, 3.42, y=0.85), P("baths_hair_dryer_a", K + "hair_dryer", -16.05, 3.4, y=0.85, color=0), P("baths_hair_dryer_b", K + "hair_dryer", -15.0, 3.4, y=0.85, color=1), P("baths_hair_dryer_c", K + "hair_dryer", -13.75, 3.4, y=0.85, color=2),
    P("baths_vending", K + "vending", -19.66, 4.3, 90), P("baths_lost_box", K + "lost", -19.55, 6.0, 90), paper("lost", -19.835, 6.0, 1.3, 90),
    P("baths_towels_a", K + "towels", -15.41, 8.7, 90), P("baths_hamper", K + "hamper", -15.2, 10.15, 90), P("baths_supply_cart", K + "supply_cart", -15.25, 13.35), P("baths_mop", K + "mop", -15.2, 14.3, 60), paper("abel", -15.2, 13.55, 0.893, 80, False),
    P("baths_sweep", K + "sweep", -15.597, 11.3, 90),
    P("baths_lines_a", K + "lines_a", -8.103, 10.1, -90, y=2.35),
    sign("lockers", "Lockers", -8.099, 6.3, 3.05, -90, 0.42, GREEN), sign("baths", "The Baths", -13.45, 3.106, 2.9, 0, 0.42, GREEN), P("baths_arrow_in", K + "arrow", -11.75, 3.103, 0, y=2.62),
    # Washroom
    P("baths_stalls", K + "stalls", -19.125, 12.95, 90),
    *[P(f"baths_toilet_{i + 1}", K + "toilet", -19.52, 12.95 + 0.95 * (1.5 - i), 90) for i in range(4)],
    *[P(f"baths_stall_door_{i + 1}", K + "door", -18.415, 12.95 + 0.95 * (1.5 - i), 90, style="stall", width=0.66, height=1.97, raised=0.2, number=str(i + 1)) for i in range(4)],
    *[P(f"baths_wash_sink_{i + 1}", K + "sink", -16.06, 10.3 + 1.1 * i, -90) for i in range(4)], *[P(f"baths_wash_glass_{i + 1}", K + "glass", -15.8, 10.3 + 1.1 * i, -90, y=1.15) for i in range(4)],
    *[P(f"baths_wash_soap_{i + 1}", K + "soap", -15.8, 10.85 + 2.2 * i, -90, y=1.16) for i in range(2)], P("baths_dryer_a", K + "dryer", -15.8, 9.3, -90, y=1.2), P("baths_dryer_b", K + "dryer", -15.8, 8.6, -90, y=1.2),
    P("baths_wash_bench", K + "tile_bench", -19.6, 9.2, 90),
    # Showers
    *[P(f"baths_shower_{i + 1}", K + "shower", -19.2 + 1.25 * i, -1.5) for i in range(4)],
    P("baths_shower_stalls", K + "shower_stalls", -18.125, 2.3, 180),
    *[P(f"baths_private_{i + 1}", K + "shower", -19.275 + 1.15 * i, 2.9, 180, private=True) for i in range(3)], *[P(f"baths_curtain_{i + 1}", K + "curtain", -19.275 + 1.15 * i, 1.75, 180, width=1.04, drawn=i == 1) for i in range(3)],
    P("baths_mirror", K + "mirror", -14.15, 2.9, 180, y=1.62), P("baths_sink_a", K + "sink", -14.75, 2.64, 180), P("baths_sink_b", K + "sink", -13.55, 2.64, 180), P("baths_soap", K + "soap", -14.15, 2.9, 180, y=1.0),
    P("baths_footprints", K + "footprints", 0, 0), P("baths_floor_lines", K + "floor_lines", -10, 0),
    # The way in
    P("baths_foot_bath", K + "foot_bath", -10.4, 1.3), P("baths_fountain", K + "fountain", -8.3, -0.6, -90), P("baths_towels_b", K + "towels", -12.02, 1.3, 90), paper("rules", -8.095, 1.2, 1.55, -90),
    P("baths_lines_c", K + "lines_c", -12.197, 0.7, 90, y=2.45),
    # Plunges, sauna and steam
    P("baths_hot", K + "hot", -14.8, -6.2), paper("hot", -11.9, -4.6, 1.02, 90),
    P("baths_cold", K + "cold", -14.1, -12.2, hot=False, across=[3.0, 0, 2.1], middle=[0, 0, -1.47]), paper("cold", -12.5, -12.167, 0.8, 0),
    P("baths_sauna", K + "sauna", -10, -13.075), P("baths_sauna_door", K + "door", -11.0, -11.2, style="maple", width=0.85), paper("sauna", -10.35, -11.09, 1.55, 0),
    P("baths_steam_room", K + "steam_room", -18.075, -13.075), P("baths_steam_door", K + "door", -17.1, -11.2, style="glass", width=0.85),
    sign("sauna", "Sauna", -10, -11.094, 2.72, 0, 0.42, ORANGE), sign("steam", "Steam", -18.2, -11.094, 2.72, 0, 0.42, WHITE), sign("cold", "Cold  50°", -14.1, -14.844, 1.55, 0, 0.3, COBALT),
    sign("showers", "Showers", -17.6, -1.706, 2.62, 180, 0.42, GREEN), P("baths_arrow_showers", K + "arrow", -15.5, -1.703, 180, y=2.4, left=True),
    P("baths_table", K + "table", -18.9, -9.0, 90), P("baths_heat_lamp", K + "heat_lamp", -19.6, -9.6, 90),
    *[P(f"baths_lounger_{i + 1}", K + "lounger", -18.95, -6.6 + 1.3 * i, 90) for i in range(3)],
    P("baths_tile_bench_a", K + "tile_bench", -18.4, -2.0, 180), P("baths_tile_bench_b", K + "tile_bench", -15.6, -2.0, 180), P("baths_tile_bench_c", K + "tile_bench", -8.4, -9.6, -90), P("baths_tile_bench_d", K + "tile_bench", -8.4, -4.4, -90),
    P("baths_clock", "wall_clock", -8.1, -9.6, -90, y=2.45), P("baths_lines_d", K + "lines_d", -8.103, -3.4, -90, y=2.35),
]
globes = [(-16.2, -7.2, 2.55), (-14.8, -5.0, 2.75), (-13.4, -7.2, 2.62)]
drums = [(-10.4, -9.6), (-10.0, -4.6), (-10.3, -0.4), (-18.9, -7.0), (-18.6, -3.2), (-14.1, -10.3), (-18.3, 0.5), (-14.4, 0.6), (-14.1, -13.2),
         (-10.4, 5.6), (-14.6, 6.0), (-18.2, 6.0), (-17.4, 9.2), (-17.4, 12.6)]
PROPS += [P(f"baths_globe_{i + 1}", K + "globe", x, z, y=y) for i, (x, z, y) in enumerate(globes)] + [P(f"baths_drum_{i + 1}", K + "drum", x, z, y=3.75) for i, (x, z) in enumerate(drums)]
LIGHTS = [Lt(f"baths_globe_{i + 1}", x, z, y - 0.2, e=0.55, r=6.5, panel=False) for i, (x, z, y) in enumerate(globes)] + [Lt(f"baths_drum_{i + 1}", x, z, 3.3, e=0.85, r=6.5, panel=False) for i, (x, z) in enumerate(drums)]
LIGHTS += [Lt("baths_aisle", -10.05, 9.6, 3.73, (0.28, 2.6), 1.0, 7, rep=(1, 2, 0, 3.4)), Lt("baths_aisle_west", -13.95, 9.6, 3.73, (0.28, 2.6), 1.0, 7, rep=(1, 2, 0, 3.4)),
           Lt("baths_counter", -15.2, 4.1, 1.75, e=0.35, r=3.5, panel=False),
           Lt("baths_sauna", -10, -12.9, 2.15, e=0.55, r=4.2, c="#ffb066", panel=False), Lt("baths_sauna_low", -10.2, -13.9, 0.7, e=0.25, r=2.6, c="#ff9a4a", panel=False),
           Lt("baths_steam", -18.1, -13.0, 3.1, e=0.6, r=5, c="#d8ffe8", panel=False)]


def V(name, x, z, yaw, pitch=-8, y=1.6, **more):
    return {"name": "gym_baths_" + name, "level": 18, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


VIEWS = [
    V("hall", -9.0, -2.0, 48, -12), V("hot", -11.6, -6.9, 78, -28, 2.3), V("steam_doors", -15.0, -8.9, 0, -4), V("cold", -14.1, -10.9, 0, -32, 2.6), V("sauna", -11.0, -11.6, -28, -10), V("steam", -17.1, -11.6, 32, -8),
    V("showers", -13.2, -0.2, 78), V("mirror", -14.4, 0.6, 180), V("rest", -17.2, -10.4, 150, -14), V("ivy", -10.0, 9.2, 72, -30),
    V("lockers", -10.2, 6.0, 172, -6), V("lockers_west", -13.6, 7.4, 172), V("grooming", -13.6, 7.6, 25), V("entry", -9.2, 4.6, 75), V("wash", -17.2, 8.4, 168), V("way", -10.4, 4.5, 0),
]
