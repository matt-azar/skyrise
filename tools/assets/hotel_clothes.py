#!/usr/bin/env python3
"""Shapes clothes: overcoats on hangers for the hotel's cloakroom, stage costumes and velvet slippers."""
from tint_kit import *
from hotel_garment import Garment, named

WANT = sys.argv[1:]


def want(name):
    if WANT and name not in WANT:
        return False
    start(3)
    return True


for file, dye in (("clothes_overcoat", None), ("clothes_overcoat_dark", "#2c2a28")):
    # The first takes its color from the game. The second is for props without a script, and has a scarf.
    if not want(file):
        continue
    # The hook meets the rail at the origin.
    coat = Garment([[-1.16, 0.235, 0.115], [-0.8, 0.215, 0.105], [-0.56, 0.192, 0.095], [-0.38, 0.2, 0.1], [-0.24, 0.21, 0.092], [-0.18, 0.195, 0.078], [-0.14, 0.15, 0.068], [-0.105, 0.085, 0.06], [-0.075, 0.062, 0.055]], folds=0.013, waves=4)
    parts = [coat.body(11)]
    for s in (1, -1):
        parts.append(coat.sleeve(s, [[0.243, -0.79, 0.045], [0.25, -0.66, 0.035], [0.252, -0.5, 0.015], [0.243, -0.36, 0.0], [0.226, -0.27, -0.004], [0.208, -0.205, -0.005], [0.184, -0.172, -0.005], [0.16, -0.158, -0.005]], [0.05, 0.051, 0.054, 0.058, 0.058, 0.05, 0.034, 0.01]))
        cuff = coat.sleeve(s, [[0.243, -0.795, 0.045], [0.249, -0.725, 0.04]], [0.054, 0.055])
        parts.append(tint(cuff, "#b9b9b9", 0.92))
        # Lapel, then collar.
        parts.append(coat.strip([[s * 0.05, -0.60], [s * 0.2, -0.46], [s * 0.40, -0.33], [s * 0.52, -0.23], [s * 0.6, -0.165]], [0.006, 0.026, 0.04, 0.05, 0.03], 0.012, 0.005, "#d9d9d9", 2))
        parts.append(coat.strip([[s * 0.42, -0.185], [s * 0.75, -0.13], [s * 1.5, -0.1], [s * 2.5, -0.095], [s * 3.12, -0.095]], [0.02, 0.026, 0.028, 0.028, 0.028], 0.014, 0.006, "#c9c9c9", 2))
        flap = coat.strip([[s * 0.62, -0.735], [s * 0.62, -0.70], [s * 0.62, -0.675]], [0.055, 0.058, 0.058], 0.01, 0.006, "#d4d4d4", 2)
        parts.append(flap)
    parts.append(coat.strip([[0.02, -1.13], [0.02, -0.9], [0.02, -0.72], [0.02, -0.58]], [0.028] * 4, 0.006, 0.004, "#dadada", 2))
    if not dye:
        named(parts, "cloth")
    metal = [tint(tube([[0, -0.09, 0], [0, -0.03, 0], [0.004, -0.012, 0], [0.019, 0.006, 0], [0.012, 0.024, 0], [-0.004, 0.027, 0], [-0.017, 0.015, 0]], 0.0028, 5, steps=2), "#b08a48", 0.3, 0.9)]
    for i in range(3):
        x, y, z = coat.at(0.05, -0.62 - i * 0.13, 0.016)
        button = lathe([[0, 0], [0.012, 0], [0.013, 0.002], [0.011, 0.004], [0.007, 0.0028], [0, 0.0028]], [x, y, z], 9, [90, 0, 0])
        metal.append(tint(button, "#b08a48", 0.3, 0.9))
    if not dye:
        named(metal, "metal")
    if not dye:
        save(file, "Overcoat on a hanger, colored by the game", shade=0.6)
        continue
    for thing in parts: # Dye the cloth.
        for v in thing.data.attributes["tint"].data:
            v.vector = [a * b for a, b in zip(v.vector, [kit._linear(c) for c in rgb(dye)])]
    scarf = []
    for s, end in ((1, -0.98), (-1, -0.86)):
        way = [[s * 0.75, -0.115], [s * 0.42, -0.2], [s * 0.3, -0.36], [s * 0.29, -0.6], [s * 0.27, end]]
        scarf.append(coat.strip(way, [0.036, 0.042, 0.045, 0.046, 0.048], 0.026, 0.009, "#ffffff", 4))
    scarf.append(tint(tube([coat.at(0.75, -0.115, 0.03), coat.at(1.6, -0.085, 0.03), coat.at(2.4, -0.075, 0.03), coat.at(math.pi, -0.07, 0.03), coat.at(-2.4, -0.075, 0.03), coat.at(-1.6, -0.085, 0.03), coat.at(-0.75, -0.115, 0.03)], 0.02, 7, steps=2), "#ffffff", 0.95))
    for thing in scarf:
        tint(thing, lambda p, n: mix("#5e2414", "#a04a2c", 0.6 * speck((p.x, p.y * 0.3, p.z), 0.012) + 0.4 * (math.sin(p.x * 900) > 0)), 0.95)
    save(file, "A dark overcoat on a hanger and a scarf", shade=0.6, parts={"Coat": parts + metal, "Scarf": scarf})

if want("clothes_slippers"):
    # A pair, toes toward +z, 0.13 apart.
    for s in (1, -1):
        def sole_ring(grow, y):
            ring = []
            for k in range(24):
                a = math.tau * k / 24
                z = math.cos(a)
                w = 0.041 - 0.006 * z * 0 + 0.0045 * math.sin(z * 2.2)
                ring.append([(math.sin(a) * (w + grow) + 0.006 * s * -ease(0, 1, z)), y, z * (0.128 + grow)])
            return ring[::1]
        sole = loft([sole_ring(-0.002, 0), sole_ring(0.001, 0.002), sole_ring(0.001, 0.011), sole_ring(-0.001, 0.0135)])
        heel = [[p[0] * 0.92, p[1], p[2]] for p in sole_ring(0, 0)]
        tint(sole, "#241812", 0.7)
        bed = tint(loft([sole_ring(-0.001, 0.0125), sole_ring(-0.001, 0.0165), sole_ring(-0.006, 0.0195)]), lambda p, n: mix("#cdbb98", "#e9dec6", speck(p, 0.01)), 0.95)

        def upper(grow):
            points = []
            for j in range(9):
                v = j / 8
                z = -0.012 + v * 0.143
                half = 0.041 + 0.0045 * math.sin(z / 0.128 * 2.2)
                end = math.sqrt(max(0, 1 - (max(0, z) / 0.131) ** 2.6))
                h = (0.058 - 0.020 * v) * max(end, 0.02) ** 0.6 + 0.006
                for i in range(11):
                    a = math.pi * i / 10
                    dip = 0.012 * (1 - v) ** 3 * math.sin(a) ** 2 # The mouth curves back at the sides.
                    points.append([-math.cos(a) * (half * max(end, 0.03) + grow) - 0.006 * s * ease(0, 1, z / 0.128), 0.012 + math.sin(a) ** 0.75 * (h + grow), z + dip * -1 + (0.004 if j == 8 else 0) + grow * (j == 8)])
            return mesh(points, [(j * 11 + i, (j + 1) * 11 + i, (j + 1) * 11 + i + 1, j * 11 + i + 1) for j in range(8) for i in range(10)], "upper", 80)
        top = upper(0.002)
        kit._outward(top)
        lining = upper(-0.001)
        for thing, sign in ((top, 1), (lining, -1)):
            thing.data.update()
            if sign * sum(f.normal.y for f in thing.data.polygons) < 0:
                for f in thing.data.polygons:
                    f.flip()
        tint(top, lambda p, n: mix("#4a1420", "#7a2434", 0.5 * speck(p, 0.02, s) + 0.5 * max(0, n.y)), 0.75)
        tint(lining, "#c9a86a", 0.9)
        edge = [[p.co.x, p.co.y, p.co.z] for p in top.data.vertices[:11]]
        cord = tint(tube(edge, 0.0028, 6, steps=2), "#c89a48", 0.6)
        for thing in (sole, bed, top, lining, cord):
            place(thing, [s * 0.065, 0, 0.02 if s > 0 else 0], [0, s * 5, 0])
    save("clothes_slippers", "A pair of velvet slippers", shade=0.65)

if want("clothes_costumes"):
    # Eight costumes along the rail of hotel_stage_costumes, 0.26 m apart and 1.86 m up. They look along the rail.
    def gown(x, color, trim, wide, waves=7, rough=0.6, sleeves="none", metal=0.0, low=-1.24):
        dark = mix(color, "#000000", 0.55)
        dress = Garment([[low, wide, wide * 0.75], [-0.95, wide * 0.8, wide * 0.6], [-0.66, 0.125, 0.09], [-0.58, 0.108, 0.078], [-0.5, 0.115, 0.082], [-0.34, 0.148, 0.095], [-0.24, 0.142, 0.075], [-0.19, 0.13, 0.05]],
                        folds=0.03, waves=waves, color=color, dark=dark, rough=rough, seed=x * 9)
        out = [dress.body(10)]
        sash = loft([[dress.at(-math.tau * k / 20, y, 0.006) for k in range(20)] for y in (-0.61, -0.555)], caps=False)
        out.append(tint(sash, trim, 0.5))
        hem = loft([[dress.at(-math.tau * k / 28, y, 0.004) for k in range(28)] for y in (low + 0.004, low + 0.04)], caps=False)
        out.append(tint(hem, trim, 0.5))
        for s in (1, -1):
            out.append(tint(tube([dress.at(s * 0.95, -0.2, 0.0), [s * 0.1, -0.115, 0.01], dress.at(s * 2.2, -0.2, 0.0)], 0.007, 4, steps=3), trim, 0.5))
            if sleeves == "puff":
                puff = ball([0.1, 0.125, 0.12], [s * 0.155, -0.215, 0], 12, 7, change=lambda w: 1 + 0.06 * math.sin(math.atan2(w.z, w.x) * 7))
                out.append(tint(puff, lambda p, n: mix(dark, color, 0.55 + 0.45 * speck(p, 0.02)), rough))
            if sleeves == "bell":
                out.append(dress.sleeve(s, [[0.225, -0.72, 0.02], [0.215, -0.55, 0.02], [0.19, -0.36, 0], [0.16, -0.24, 0], [0.135, -0.2, 0], [0.115, -0.19, 0]], [0.085, 0.06, 0.045, 0.045, 0.03, 0.01]))
        return out

    def tails(x, color, trim, vest):
        coat = Garment([[-1.05, 0.16, 0.07], [-0.8, 0.175, 0.085], [-0.6, 0.165, 0.085], [-0.4, 0.185, 0.095], [-0.24, 0.205, 0.088], [-0.17, 0.19, 0.075], [-0.125, 0.12, 0.062], [-0.08, 0.06, 0.052]], folds=0.01, waves=3, color=color, dark=mix(color, "#000000", 0.55), rough=0.85, seed=x * 7)
        out = [coat.body(9)]
        for s in (1, -1):
            out.append(coat.sleeve(s, [[0.235, -0.78, 0.04], [0.245, -0.6, 0.025], [0.24, -0.4, 0.0], [0.221, -0.27, 0], [0.203, -0.205, 0], [0.18, -0.172, 0], [0.155, -0.158, 0]], [0.045, 0.048, 0.053, 0.055, 0.048, 0.032, 0.01]))
            out.append(tint(coat.sleeve(s, [[0.234, -0.785, 0.04], [0.238, -0.72, 0.036]], [0.049, 0.05]), trim, 0.6))
            out.append(coat.strip([[s * 0.1, -0.58], [s * 0.3, -0.42], [s * 0.5, -0.28], [s * 0.6, -0.17]], [0.01, 0.035, 0.05, 0.03], 0.012, 0.005, trim, 2))
            for i in range(4):
                out.append(tint(ball(0.016, coat.at(s * 0.34, -0.36 - i * 0.075, 0.014), 6, 4), "#c8a050", 0.35))
        out.append(coat.strip([[0, -0.6], [0, -0.45], [0, -0.3], [0, -0.17]], [0.03, 0.045, 0.05, 0.03], 0.004, 0.003, vest, 2))
        return out

    rack = [gown(0, "#8a1c30", "#c8a050", 0.25, sleeves="puff"), gown(1, "#1f6470", "#d8b468", 0.265, waves=9, rough=0.45), tails(2, "#c9ae70", "#5a1420", "#f0e6d0"),
            gown(3, "#2c2148", "#c4c8d4", 0.27, waves=8, sleeves="bell"), gown(4, "#e8e0d0", "#c8a050", 0.28, waves=10, rough=0.75, sleeves="puff"), tails(5, "#2f5a38", "#a8303c", "#e8dcc0"),
            tails(6, "#8e5228", "#1a1a1e", "#d8c8a0"), gown(7, "#cba2aa", "#b8904a", 0.265, waves=9, rough=0.5, sleeves="bell")]
    for i, garment in enumerate(rack):
        garment.append(tint(tube([[-0.17, -0.155, 0], [-0.08, -0.105, 0], [0, -0.085, 0], [0.08, -0.105, 0], [0.17, -0.155, 0]], 0.008, 5, steps=2), "#5a3a22", 0.5))
        garment.append(tint(tube([[0, -0.085, 0], [0, -0.02, 0], [0.018, 0.004, 0], [0.004, 0.024, 0], [-0.014, 0.012, 0]], 0.0028, 5, steps=2), "#b08a48", 0.4))
        for thing in garment:
            place(thing, [-0.91 + i * 0.26, 1.86, 0], [0, 82 + (i * 37 % 17), 0])
    save("clothes_costumes", "Eight stage costumes on hangers", shade=0.6)
