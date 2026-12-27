#!/usr/bin/env python3
"""Shapes what the jazz club's people use: bentwood chairs, clothes, bedding, telephones and small things.

  tools/assets/jazz_things.py [chairs] [wear] [things]    Makes art/models/jazz_bentwood, jazz_wear and jazz_things

Every thing is one part of a file, with one surface, so that data can merge it into a prop with
the shape `model`. Its colors are in its points. Those that stand have their foot at y = 0, and those
that hang have the hook or the line there.
"""
from garment_kit import *

IVORY, CORAL, NAVY = "#e6dabd", "#d9694f", "#18203f"
PARTS = {}


def part(name, *things):
    """Keeps finished shapes as a part. Its origin is where it was shaped around."""
    things[0]["origin"] = (0, 0, 0)
    for thing in things:
        thing["part"] = name
    PARTS[name] = list(things)


_shade_all = kit._shade


def _shade_apart(things, strength): # The parts all stand in one place, and must not shade each other.
    groups = {}
    for thing in things:
        groups.setdefault(thing.get("part", ""), []).append(thing)
    for group in groups.values(): # A seam lies too close to shade what it is sewn on.
        for seams in (False, True):
            some = [thing for thing in group if bool(thing.get("seam")) == seams]
            if some:
                _shade_all(some, strength)


kit._shade = _shade_apart


def stood(name): # For data, which places a part by its foot.
    low = min(v.co.y for thing in PARTS[name] for v in thing.data.vertices)
    for thing in PARTS[name]:
        for v in thing.data.vertices:
            v.co.y -= low


def finish(name, about, shade=0.65):
    save(name, about, shade=shade, parts=dict(PARTS))
    if name in ("jazz_things", "rest_things"): # Petals are seen from both sides.
        path = ROOT / "art/models" / name / f"{name}.gltf"
        model = json.loads(path.read_text())
        for surface in model["materials"]:
            if abs(surface["pbrMetallicRoughness"].get("roughnessFactor", 1) - 0.62) < 0.001:
                surface["doubleSided"] = True
        path.write_text(json.dumps(model, separators=(",", ":")))
    PARTS.clear()


def folds(a, n, seed=0.0):
    return math.sin(a * n + seed) + 0.5 * math.sin(a * (n * 1.7) + seed * 2.3)


# --- Chairs

def bentwood():
    """A cafe chair's frame, 0.915 high, facing +Z. Its seat is at 0.45, for a cushion of 0.4 across."""
    wood = []
    hoop = [[-0.172, 0, -0.205], [-0.17, 0.2, -0.175], [-0.178, 0.43, -0.158], [-0.196, 0.6, -0.2], [-0.198, 0.74, -0.238], [-0.17, 0.85, -0.263], [-0.1, 0.9, -0.274], [0, 0.903, -0.277]]
    hoop += [[-x, y, z] for x, y, z in reversed(hoop[:-1])]
    wide = [0.0125, 0.0135, 0.0155, 0.0145, 0.0135, 0.013, 0.0125, 0.0125]
    wood.append(tube(hoop, wide + wide[-2::-1], 8, steps=3))
    inner = [[-0.105, 0.44, -0.176], [-0.116, 0.58, -0.209], [-0.108, 0.69, -0.238], [-0.066, 0.768, -0.257], [0, 0.79, -0.262]]
    inner += [[-x, y, z] for x, y, z in reversed(inner[:-1])]
    wood.append(tube(inner, 0.0098, 7, steps=3))
    for s in (-1, 1): # The front legs swell under the seat and turn out at the foot.
        wood.append(tube([[s * 0.142, 0.425, 0.142], [s * 0.15, 0.36, 0.15], [s * 0.158, 0.18, 0.158], [s * 0.176, 0.0, 0.176]], [0.0185, 0.0165, 0.0135, 0.0115], 8, steps=3))
        wood.append(tube([[s * 0.165, 0.41, -0.05], [s * 0.176, 0.36, -0.1], [s * 0.174, 0.3, -0.158]], 0.0065, 6, steps=3)) # Braces
    wood.append(tube([[0.15 * math.cos(math.tau * i / 10), 0.215, 0.15 * math.sin(math.tau * i / 10) - 0.008] for i in range(10)], 0.0082, 6, True, steps=2))
    wood.append(lathe([[0, 0.418], [0.188, 0.418], [0.203, 0.422], [0.209, 0.432], [0.207, 0.443], [0.199, 0.45], [0.183, 0.448], [0, 0.446]], sides=28, sharp=50))
    for piece in wood:
        paint(piece, "#9e735c", 0.38, texture="bowling_walnut", tile=0.6)
    part("Frame", *wood)


# --- Clothes

def jacket(name="Jacket", flat=False):
    """A band jacket on its hanger, facing +Z: navy with a coral shawl collar. The hook is at the origin.
    Or lying `flat` on a board, its collar to -X and its front up."""
    coat = Garment([[-0.78, 0.222, 0.1], [-0.62, 0.212, 0.1], [-0.46, 0.194, 0.094], [-0.32, 0.2, 0.1], [-0.2, 0.212, 0.092], [-0.15, 0.196, 0.078], [-0.115, 0.15, 0.066], [-0.085, 0.08, 0.056], [-0.055, 0.058, 0.05]],
                   folds=0.009, waves=4, color="#232d58", dark="#10162e", rough=0.8)
    made = [coat.body(10)]
    for s in (1, -1):
        made.append(coat.sleeve(s, [[0.238, -0.68, 0.045], [0.246, -0.56, 0.035], [0.248, -0.44, 0.015], [0.238, -0.32, 0.0], [0.222, -0.235, -0.004], [0.205, -0.175, -0.005], [0.18, -0.145, -0.005], [0.158, -0.132, -0.005]], [0.043, 0.045, 0.049, 0.053, 0.054, 0.048, 0.033, 0.01]))
        shirt = coat.sleeve(s, [[0.237, -0.705, 0.047], [0.239, -0.665, 0.045]], [0.037, 0.039])
        made.append(tint(shirt, "#e8e4da", 0.8))
        made.append(coat.strip([[s * 0.03, -0.5], [s * 0.13, -0.4], [s * 0.3, -0.28], [s * 0.48, -0.19], [s * 0.7, -0.125], [s * 1.2, -0.085], [s * 2.2, -0.078], [s * 3.12, -0.078]],
                               [0.004, 0.02, 0.034, 0.038, 0.034, 0.026, 0.024, 0.024], 0.012, 0.007, "#d0604a", 3))
        made.append(coat.strip([[s * 0.68, -0.56], [s * 0.68, -0.545], [s * 0.68, -0.52]], [0.05, 0.052, 0.052], 0.009, 0.005, "#1b2447", 2))
    made.append(coat.strip([[-0.62, -0.312], [-0.62, -0.285]], [0.03, 0.03], 0.012, 0.004, "#e8e4da", 2)) # A handkerchief
    made.append(coat.strip([[0.03, -0.75], [0.03, -0.62], [0.03, -0.5]], [0.022] * 3, 0.006, 0.003, "#1b2447", 2))
    for k in range(2):
        x, y, z = coat.at(0.05, -0.51 - 0.1 * k, 0.012)
        made.append(tint(lathe([[0, 0], [0.011, 0], [0.012, 0.003], [0.008, 0.005], [0, 0.004]], [x, y, z], 8, [90, 0, 0]), "#c09850", 0.8))
    if flat:
        for thing in made:
            bend(thing, lambda x, y, z: [-y * 0.8 - 0.35, 0.002 + (z + 0.11) * 0.085, x * 0.62])
            kit._outward(thing)
        part(name, *made)
        return
    made.append(tint(tube([[0, -0.075, 0], [0, -0.025, 0], [0.004, -0.01, 0], [0.018, 0.006, 0], [0.011, 0.023, 0], [-0.004, 0.026, 0], [-0.016, 0.015, 0]], 0.0028, 5, steps=2), "#b9b6ac", 0.8))
    part(name, *made)


def overcoat(name, cloth, dark):
    """A coat on a peg, facing +Z. The peg is at the origin."""
    coat = Garment([[-1.12, 0.215, 0.105], [-0.8, 0.19, 0.098], [-0.56, 0.17, 0.09], [-0.36, 0.176, 0.092], [-0.24, 0.178, 0.085], [-0.18, 0.15, 0.074], [-0.11, 0.1, 0.06], [-0.05, 0.05, 0.045], [-0.012, 0.03, 0.036]],
                   folds=0.02, waves=5, color=cloth, dark=dark, rough=0.95, seed=4)
    pale = mix(cloth, "#ffffff", 0.12)
    made = [coat.body(11)]
    for s in (1, -1):
        made.append(coat.sleeve(s, [[0.19, -0.82, 0.05], [0.203, -0.68, 0.042], [0.208, -0.52, 0.02], [0.2, -0.38, 0.0], [0.182, -0.27, -0.004], [0.158, -0.2, -0.005], [0.13, -0.15, -0.005]], [0.05, 0.051, 0.055, 0.058, 0.056, 0.044, 0.012]))
        made.append(tint(coat.sleeve(s, [[0.19, -0.825, 0.05], [0.2, -0.755, 0.047]], [0.055, 0.056]), mix(cloth, dark, 0.3), 0.95))
        made.append(coat.strip([[s * 0.06, -0.58], [s * 0.22, -0.44], [s * 0.42, -0.31], [s * 0.56, -0.2], [s * 0.7, -0.12]], [0.006, 0.026, 0.04, 0.046, 0.03], 0.012, 0.005, pale, 2))
        made.append(coat.strip([[s * 0.5, -0.15], [s * 0.9, -0.085], [s * 1.7, -0.05], [s * 3.12, -0.045]], [0.02, 0.026, 0.028, 0.028], 0.013, 0.006, pale, 2))
        made.append(coat.strip([[s * 0.66, -0.73], [s * 0.66, -0.7], [s * 0.66, -0.67]], [0.052, 0.056, 0.056], 0.01, 0.006, pale, 2))
    made.append(coat.strip([[0.03, -1.09], [0.03, -0.85], [0.03, -0.58]], [0.026] * 3, 0.006, 0.004, mix(cloth, dark, 0.15), 2))
    for k in range(3):
        x, y, z = coat.at(0.05, -0.6 - 0.13 * k, 0.014)
        made.append(tint(lathe([[0, 0], [0.012, 0], [0.013, 0.003], [0.009, 0.005], [0, 0.004]], [x, y, z], 8, [90, 0, 0]), "#1a1614", 0.95))
    part(name, *made)
    return coat


def scarf(name, color, drops=(0.62, 0.5), hook=True):
    """A wool scarf over a peg. The peg is at the origin."""
    made = []
    for s, drop in zip((-1, 1), drops):
        def at(u, v, s=s, drop=drop):
            y = -drop * (1 - v)
            tight = 0.35 + 0.65 * min(1, -y / 0.14)
            x = (u - 0.5) * 0.1 * tight
            return [s * 0.032 * min(1, 0.3 - y * 3) + x + 0.004 * math.sin(y * 13 + s), y + 0.012 * (1 - (2 * u - 1) ** 2) * (v > 0.95), 0.013 + s * 0.008 + 0.011 * math.cos(u * 9.4 + s) * (0.5 + 0.5 * tight)]
        sheet = grid(6, 12, at)
        thick = sheet.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.007
        apply(sheet)
        made.append(tint(sheet, lambda p, n: mix(mix(color, "#000000", 0.35), color, 0.45 + 1.1 * speck((p.x, p.y * 0.25, p.z), 0.012) * 0.7), 0.95))
        for k in range(7): # Its fringe
            x, y, z = at((k + 0.5) / 7, 0)
            made.append(tint(tube([[x, y + 0.006, z], [x + R(-0.004, 0.004), y - 0.045, z + R(-0.003, 0.003)]], [0.0035, 0.002], 4, steps=1), mix(color, "#ffffff", 0.08), 0.95))
    made.append(tint(ball([0.05, 0.03, 0.05], [0, -0.002, 0.012], 8, 5), color, 0.95))
    part(name, *made)


def R(low, high):
    return random.uniform(low, high)


def undershirt(): # Hangs by its shoulders from a line at the origin.
    shirt = Garment([[-0.58, 0.205, 0.03], [-0.4, 0.2, 0.032], [-0.2, 0.196, 0.034], [-0.1, 0.192, 0.03], [-0.03, 0.175, 0.018], [0.0, 0.155, 0.008]], folds=0.011, waves=5, count=30, color="#f1ecdf", dark="#b9b2a0", rough=0.95)
    body = shirt.body(9)
    made = [body]
    for s in (1, -1):
        made.append(shirt.sleeve(s, [[0.252, -0.24, 0.0], [0.248, -0.18, 0.0], [0.226, -0.115, 0.0], [0.19, -0.06, 0.0], [0.15, -0.042, 0.0]], [0.062, 0.062, 0.058, 0.05, 0.03], 0.34))
    collar = [[0.085 * math.cos(math.pi * k / 8), 0.004 - 0.075 * math.sin(math.pi * k / 8), 0.016 + 0.017 * math.sin(math.pi * k / 8)] for k in range(9)]
    made.append(tint(tube(collar, 0.006, 6, steps=1), "#ffffff", 0.95))
    hole = [[0, -0.022, 0.0255]] + [[x * 0.95, y, z - 0.001] for x, y, z in collar]
    made.append(tint(mesh(hole, [(0, i, i + 1) for i in range(1, 9)], "neck"), "#8f8877", 0.95)) # The inside of its back
    part("Undershirt", *made)


def sock(name, color, band):
    """Hangs by its cuff from the origin, its toe to +X."""
    spine = [[0, 0, 0], [0.0, -0.05, 0.002], [0.002, -0.13, 0.004], [0.004, -0.205, 0.006], [0.014, -0.25, 0.008], [0.045, -0.275, 0.01], [0.085, -0.283, 0.012], [0.118, -0.284, 0.012]]
    it = tube(spine, [0.036, 0.034, 0.036, 0.034, 0.038, 0.034, 0.032, 0.014], 12, steps=2)
    bend(it, lambda x, y, z: [x, y, z * 0.42 + 0.004 * math.sin(y * 40)])
    tint(it, lambda p, n: mix(mix(band, "#000000", 0.25 * (math.sin(math.atan2(p.z * 2.4, p.x) * 14) > 0)), color, 0) if p.y > -0.045 else band if p.x > 0.09 or (p.x < 0.0 and p.y < -0.235) else mix(color, "#000000", 0.25 * speck(p, 0.02)), 0.95)
    part(name, it)


def hanging(name, wide, high, color, edge):
    """A cloth pinned by two corners from the line at the origin."""
    def at(u, v):
        x = (u - 0.5) * wide
        down = 1 - v
        return [x * (1 - 0.05 * down), -high * down - 0.022 * math.sin(math.pi * u) * v, 0.011 * folds(u * math.tau, 2.2, 1.0) * (0.25 + down)]
    sheet = grid(16, 10, at)
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.003
    apply(sheet)
    part(name, tint(sheet, lambda p, n: edge if -p.y > high * 0.88 and -p.y < high * 0.95 else mix(color, "#000000", 0.18 * speck(p, 0.05)), 0.95))


def shoes(name, color, inside="#8a6a4c"):
    """A pair of laced shoes, toes to +Z."""
    import costume_models
    before = set(bpy.context.scene.objects)
    costume_models.oxford()
    one = [thing for thing in bpy.context.scene.objects if thing not in before]
    dye = [kit._linear(c) for c in rgb(color)]
    made = []
    for thing in one:
        for v in thing.data.attributes["tint"].data:
            if min(v.vector) > 0.7: # Its leather is white.
                v.vector = [a * b for a, b in zip(v.vector, dye)]
        paint(thing, "#ffffff", 0.38, fit="keep")
        thin(thing, max(24, int(len(thing.data.polygons) * 1.1)))
        made += [copy(thing, [0.052, 0, 0], [0, 5, 0]), place(thing, [-0.052, 0, 0.006], [0, -7, 0])]
    part(name, *made)


def pumps(name, color):
    """A pair of heeled shoes, toes to +Z."""
    import costume_models
    before = set(bpy.context.scene.objects)
    for s in (-1, 1):
        costume_models.pump((s * 0.045, 0, 0), s * 6, color, 9, 5, 0.31, inside="#e6c9c0")
    part(name, *[thing for thing in bpy.context.scene.objects if thing not in before])


def hand(points, bones, color, rough, high=1.0, faces=760):
    """Something with fingers, from joints [x, y, z, thickness] and what joins them."""
    data = bpy.data.meshes.new("hand")
    data.from_pydata([p[:3] for p in points], bones, [])
    thing = bpy.data.objects.new("hand", data)
    bpy.context.scene.collection.objects.link(thing)
    thing.modifiers.new("skin", "SKIN")
    for v, p in zip(data.skin_vertices[0].data, points):
        v.radius = (p[3], p[3])
    data.skin_vertices[0].data[0].use_root = True
    more = thing.modifiers.new("round", "SUBSURF")
    more.levels = 2
    apply(thing)
    thing["smooth"] = 80
    kit._outward(thing)
    bend(thing, lambda x, y, z: [x, y * high, z])
    thin(thing, faces)
    return tint(thing, lambda p, n: mix(mix(color, "#6a5a48", 0.35), color, 0.35 + 0.9 * speck((p.x * 0.6, p.y, p.z), 0.022)), rough)


def wooden_hand():
    joints = [[0, 0.0, 0, 0.032], [0, 0.08, 0, 0.034], [0, 0.17, 0, 0.027], [0, 0.215, 0.002, 0.022], [0, 0.25, 0.004, 0.027], [0, 0.275, 0.004, 0.028]]
    bones = [(i, i + 1) for i in range(5)]
    for k, (x, long) in enumerate(((0.023, 0.052), (0.008, 0.064), (-0.008, 0.06), (-0.023, 0.044))):
        n = len(joints)
        joints += [[x, 0.292, 0.005, 0.0088], [x * 1.12, 0.292 + long * 0.5, 0.008, 0.0078], [x * 1.2, 0.292 + long, 0.014, 0.006]]
        bones += [(5, n), (n, n + 1), (n + 1, n + 2)]
    n = len(joints)
    joints += [[0.034, 0.258, 0.01, 0.0105], [0.048, 0.282, 0.018, 0.0085], [0.056, 0.303, 0.024, 0.0065]]
    bones += [(4, n), (n, n + 1), (n + 1, n + 2)]
    return hand(joints, bones, "#e6dabd", 0.45)


def raised_glove():
    """A satin glove drawn over a wooden hand, standing. 0.35 high, thumb to +X."""
    made = wooden_hand()
    bend(made, lambda x, y, z: [x, max(y, 0.0), z * (0.8 if y > 0.2 else 0.95)])
    part("RaisedGlove", made)


def glove():
    """The same glove lying flat and empty, 0.35 long, its fingers to +X. The middle of its palm is at x 0.05."""
    made = wooden_hand()
    bend(made, lambda x, y, z: [y - 0.205, (z + 0.03) * 0.42 + 0.004 * math.sin(y * 45) * (y < 0.2), x * (1.12 if y < 0.2 else 1.0)])
    kit._outward(made)
    low = min(v.co.y for v in made.data.vertices)
    place(made, [0, -low, 0])
    pearls = [tint(ball(0.0085, [-0.125 + 0.02 * k, 0.028, 0.004 - 0.002 * k], 7, 5), "#f7f2e6", 0.45) for k in range(3)]
    part("Glove", made, *pearls)


def pillow(name, wide, high, deep, color, piping=None):
    """A stuffed pillow lying down, its corners drawn out."""
    def at(sign):
        def spot(u, v):
            a, c = 2 * u - 1, 2 * v - 1
            puff = max(0, (1 - a ** 4) * (1 - c ** 4)) ** 0.55
            pull = 1 - 0.07 * (1 - abs(a) ** 2) * abs(c) ** 6
            pull_x = 1 - 0.07 * (1 - abs(c) ** 2) * abs(a) ** 6
            lumps_ = 0.09 * noise.noise(Vector((a * 1.7, c * 1.7, sign * 3 + wide * 9)))
            crease = 0.05 * math.sin(math.atan2(c, a) * 11) * (max(abs(a), abs(c)) ** 3)
            y = high / 2 + sign * high / 2 * puff * (1 + lumps_ + crease) * (1 if sign > 0 else 0.92)
            return [a * wide / 2 * pull_x, y, -c * deep / 2 * pull]
        return spot
    top = grid(14, 14, at(1))
    under = grid(14, 14, at(-1))
    for f in under.data.polygons:
        f.flip()

    def color_at(p, n):
        return mix(color, "#000000", 0.2 * (1 - speck(p, 0.09)))

    made = [tint(top, color_at, 0.95), tint(under, color_at, 0.95)]
    if piping:
        rim = [at(1)(u, v) for u, v in [(k / 7, 0) for k in range(7)] + [(1, k / 7) for k in range(7)] + [(1 - k / 7, 1) for k in range(7)] + [(0, 1 - k / 7) for k in range(7)]]
        made.append(tint(tube(rim, 0.005, 5, True, steps=1), piping, 0.95))
    part(name, *made)


def folded(name, wide, deep, layers, thick, color, fringe=False):
    """A wool blanket folded a few times: its folds are to +X and its ends to -X."""
    made = []
    for k in range(layers):
        shift, turn = R(-0.008, 0.008), R(-1.5, 1.5)
        outline = []
        for i in range(9): # The end is thin, the fold round.
            a = math.pi * (i / 8 - 0.5)
            outline.append([wide / 2 - thick * 0.5 + thick * 0.5 * math.cos(a), thick * (0.5 + 0.5 * math.sin(a))])
        outline += [[-wide / 2 + (0.014 if k % 2 else 0), thick * 0.97], [-wide / 2 + (0.014 if k % 2 else 0), 0.0]]
        # Along z in slices, sagging a little and never quite straight.
        rings = []
        for j in range(9):
            z = -deep / 2 + deep * j / 8
            end = 1 if 0 < j < 8 else 0.86
            wave = 0.005 * math.sin(z * 17 + k * 2.1)
            rings.append([[x + 0.005 * math.sin(z * 11 + k), (y - thick / 2) * end + thick / 2 + wave * (k + 1) * 0.5 + 0.004 * math.cos(x * 9 + z * 6) * (k + 1) / layers, z + 0.004 * math.sin(x * 15)] for x, y in outline])
        n = len(outline)
        faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(8) for i in range(n)] + [tuple(range(n)), tuple(range(8 * n, 9 * n))]
        slab_ = mesh([p for ring in rings for p in ring], faces, "fold", 60)
        kit._outward(slab_)
        # Cut the long top finer, so that the light can roll over it.
        place(slab_, [shift, k * thick * 0.96, 0], [0, turn, 0])
        made.append(tint(slab_, lambda p, n: mix(color, "#000000", 0.3 * (1 - speck(p, 0.03))), 0.98))
    if fringe:
        for j in range(26):
            z = -deep / 2 + deep * (j + 0.5) / 26
            made.append(tint(tube([[-wide / 2 + 0.012, thick * layers * 0.9, z], [-wide / 2 - 0.018, thick * layers * 0.8, z + R(-0.004, 0.004)], [-wide / 2 - 0.028, thick * layers * 0.8 - 0.03, z + R(-0.006, 0.006)]], 0.0022, 4, steps=1), mix(color, "#ffffff", 0.12), 0.98))
    part(name, *made)


def spread(name, wide, deep, drop_front, drop_back, color, band=None):
    """A blanket laid across a bed 0 high, along z over both its edges. Its `band` is a stripe at -X."""
    def at(u, v):
        s = -drop_back + (deep + drop_back + drop_front) * v # From the back's hem to the front's.
        x = (u - 0.5) * wide
        wave = folds(x * 11 + 0.6, 1.3, wide)
        r = 0.03
        if s < 0:
            y, z, out = s, -deep / 2, -1
        elif s > deep:
            y, z, out = deep - s, deep / 2, 1
        else:
            y, z, out = 0.0, s - deep / 2, 0
        soft = max(0, 1 - min(abs(s), abs(s - deep)) / r)
        y += 0.013 - 0.009 * soft ** 2
        if out:
            z += out * (0.018 + 0.009 * wave * min(1, -y / 0.12 + 0.1))
        else:
            y += 0.0045 * noise.noise(Vector((x * 6, s * 6, 1))) + 0.0035 * wave * (abs(s - deep / 2) / (deep / 2)) ** 3
        return [x + 0.004 * math.sin(s * 9), y, z]
    rows = 26
    sheet = grid(30, rows, at)
    for f in sheet.data.polygons: # Up and out
        pass
    kit._outward(sheet)
    sheet.data.update()
    if sum(f.normal.y for f in sheet.data.polygons) < 0:
        for f in sheet.data.polygons:
            f.flip()
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.008
    solid.offset = -1
    apply(sheet)
    part(name, tint(sheet, lambda p, n: band if band and -wide / 2 + 0.04 < p.x < -wide / 2 + 0.13 else mix(color, "#000000", 0.32 * (1 - speck(p, 0.04))), 0.98))


# --- Small things

def fedora(name, color, band, wide=1.0):
    """A felt hat with a dented crown and a snapped brim, its front to +Z."""
    rings = []
    for r_, y in ((0.146, 0.006), (0.15, 0.009), (0.147, 0.013), (0.115, 0.008), (0.094, 0.01), (0.089, 0.018), (0.087, 0.05), (0.083, 0.085), (0.074, 0.108), (0.058, 0.113), (0.034, 0.106), (0.01, 0.103)):
        ring = []
        for i in range(32):
            a = -math.tau * i / 32
            x, z = r_ * math.sin(a) * 0.93, r_ * math.cos(a) * 1.1
            h = y
            if r_ > 0.1: # The brim dips in front and curls at the sides and back.
                h += ((r_ - 0.09) / 0.06) ** 2 * (0.02 * abs(math.sin(a)) ** 2 + (0.012 if math.cos(a) < 0 else -0.012) * abs(math.cos(a)) ** 2) * wide
            elif y > 0.05: # A dent along the top, and a pinch on each side in front.
                h -= 0.03 * math.exp(-(x / 0.022) ** 2) * ease(0.05, 0.11, y) * (1 if abs(z) < 0.07 else 0.6) - 0.004 * math.cos(a)
                x *= 1 - 0.3 * math.exp(-((z - 0.055) / 0.03) ** 2) * ease(0.05, 0.1, y)
            ring.append([x, h, z])
        rings.append(ring)
    felt = tint(loft(rings, smooth=70), lambda p, n: mix(color, "#000000", 0.25 * (1 - speck(p, 0.03))), 0.95)
    under = tint(loft([[[p[0], p[1] - 0.003, p[2]] for p in ring] for ring in (rings[4], rings[0])], caps=False, smooth=70), mix(color, "#000000", 0.35), 0.95)
    ribbon = []
    for y, out in ((0.013, 0.0024), (0.034, 0.0022)):
        ribbon.append([[(0.0895 + out) * math.sin(-math.tau * i / 32) * 0.93, y, (0.0895 + out) * math.cos(-math.tau * i / 32) * 1.1] for i in range(32)])
    made = [felt, under, tint(loft(ribbon, caps=False, smooth=70), band, 0.95), tint(box([0.007, 0.021, 0.034], [0.0885, 0.013, -0.01], 0.002, 1), band, 0.95)]
    low = min(v.co.y for thing in made for v in thing.data.vertices)
    for thing in made:
        for v in thing.data.vertices:
            v.co.y -= low
    part(name, *made)


def roses(name, color, inner):
    """A dozen roses and their stems, for a vase 0.2 high standing at the origin."""
    import hotel_flowers as florist
    dice = random.Random(len(name))
    made = []
    for i in range(12):
        a, out = i * 2.4, 0.034 * math.sqrt(i)
        tip = [math.cos(a) * out * 1.15, 0.375 - out * 0.75 + 0.014 * math.sin(i * 2), math.sin(a) * out * 1.15]
        foot = [math.cos(a) * 0.014, 0.17, math.sin(a) * 0.014]
        made += florist.rose(tip, [tip[0] * 4, 0.6, tip[2] * 4], R(0.06, 0.075), color, inner, R(0.5, 1), i)
        made.append(florist.stem([foot, [(foot[0] + tip[0] * 1.3) / 2, 0.27, (foot[2] + tip[2] * 1.3) / 2], tip]))
        if i % 2 == 0: # Leaves
            x, z = math.cos(a + 0.5), math.sin(a + 0.5)
            leaf = grid(3, 4, lambda u, v: [x * (0.03 + 0.1 * v) - z * (u - 0.5) * 0.045 * math.sin(math.pi * (0.08 + 0.92 * v)), 0.26 + 0.05 * v - 0.05 * v * v + 0.012 * abs(u - 0.5), z * (0.03 + 0.1 * v) + x * (u - 0.5) * 0.045 * math.sin(math.pi * (0.08 + 0.92 * v))])
            solid = leaf.modifiers.new("t", "SOLIDIFY")
            solid.thickness = 0.0015
            apply(leaf)
            made.append(tint(leaf, lambda p, n: mix("#2a4f2a", "#4d7a3a", speck(p, 0.02)), 0.62))
    for thing in made: # One finish for all of it
        paint(thing, "#ffffff", 0.62, fit="keep")
    part(name, *made)


def towel_roll():
    """A hand towel rolled up, lying along Z, 0.19 long and 0.07 across."""
    turns, steps = 3.2, 44
    points = []
    for i in range(steps + 1):
        t = i / steps
        a, q = turns * math.tau * t, 0.005 + 0.0275 * t
        for j in range(4):
            z = (j / 3 - 0.5) * (0.186 + 0.004 * math.sin(a * 0.7))
            points.append([q * math.cos(a), 0.034 + q * math.sin(a), z])
    cloth = mesh(points, [(i * 4 + j, i * 4 + j + 1, i * 4 + j + 5, i * 4 + j + 4) for i in range(steps) for j in range(3)], "towel", 70)
    solid = cloth.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.0065
    solid.offset = 0
    apply(cloth)
    kit._outward(cloth)
    low = min(v.co.y for v in cloth.data.vertices)
    place(cloth, [0, -low, 0])
    part("TowelRoll", tint(cloth, lambda p, n: mix("#ebe4d4", "#b5ab96", 0.5 * (1 - speck(p, 0.012))), 0.98))


def vegetables():
    """Onions, potatoes and tomatoes for the three parts of a tray 0.64 by 0.2, 0.012 above its foot."""
    made = []
    for i in range(6): # Onions
        x, y, z = -0.275 + (i % 3) * 0.062, 0.045 + 0.044 * (i // 5), -0.05 + 0.09 * (i % 2) + 0.01 * (i // 3)
        skin_ = random.Random(i).choice(["#c98a3c", "#b9742c", "#d29a50"])
        onion = lathe([[0, -0.033], [0.012, -0.031], [0.028, -0.02], [0.0365, 0], [0.032, 0.018], [0.017, 0.03], [0.0065, 0.036], [0.004, 0.05], [0, 0.051]], [0, 0, 0], 14)
        tint(onion, lambda p, n: mix(mix(skin_, "#8a4f1c", 0.6 * (math.sin(math.atan2(p.x, p.z) * 11) > 0.3)), "#e0c08a", ease(0.02, 0.045, abs(p.y))), 0.45)
        made.append(place(onion, [x, y, z], [R(-60, 60), R(0, 360), R(-60, 60)]))
    for i in range(7): # Potatoes
        x, y, z = -0.055 + (i % 3) * 0.052, 0.04 + 0.042 * (i // 5), -0.055 + 0.085 * (i % 2) + 0.012 * (i // 3)
        one = ball([0.09, 0.058, 0.064], sides=11, rings=8, change=lambda way, i=i: 1 + 0.16 * noise.noise(way * 1.6 + Vector((i * 5, 0, 0))))
        tint(one, lambda p, n, i=i: mix("#a8834e", "#6d4f2a", 0.7 * ease(0.62, 0.8, speck(p, 0.009, i)) + 0.25 * speck(p, 0.03, i)), 0.45)
        made.append(place(one, [x, y, z], [R(-20, 20), R(0, 360), R(-20, 20)]))
    for i in range(5): # Tomatoes
        x, y, z = 0.155 + (i % 3) * 0.066, 0.043 + 0.05 * (i // 4), -0.048 + 0.088 * (i % 2)
        one = lathe([[0, -0.027], [0.018, -0.026], [0.032, -0.012], [0.035, 0.003], [0.029, 0.02], [0.013, 0.026], [0.004, 0.022], [0, 0.021]], [0, 0, 0], 16)
        bend(one, lambda x, y, z: [x * (1 + 0.035 * math.sin(math.atan2(x, z) * 5)), y, z * (1 + 0.035 * math.sin(math.atan2(x, z) * 5))])
        both = [tint(one, lambda p, n, i=i: mix("#c8301c", "#d9601f", 0.5 * speck(p, 0.03, i)), 0.45)]
        for k in range(5):
            a = math.tau * k / 5
            both.append(tint(tube([[0, 0.025, 0], [0.012 * math.cos(a), 0.0285, 0.012 * math.sin(a)], [0.022 * math.cos(a), 0.026, 0.022 * math.sin(a)]], [0.003, 0.003, 0.0008], 4, steps=1), "#4e7a30", 0.45))
        both.append(tint(tube([[0, 0.024, 0], [0.003, 0.036, 0]], 0.0018, 5, steps=1), "#4e7a30", 0.45))
        turn = [R(-25, 25), R(0, 360), R(-25, 25)]
        made += [place(thing, [x, y, z], turn) for thing in both]
    part("Vegetables", *made)


def crumple(name, seed, color):
    """A sheet of paper crushed in a hand, about 0.075 across, standing."""
    it = ball(0.078, sides=14, rings=10)
    for v in it.data.vertices: # Flat faces, sharp ridges and deep dents, as paper makes.
        way = v.co.normalized()
        ridge = 1 - 2 * abs(noise.noise(way * 1.9 + Vector((seed * 7, 0, 0))))
        fine = 1 - 2 * abs(noise.noise(way * 4.3 + Vector((0, seed * 5, 0))))
        v.co = way * 0.0385 * (0.62 + 0.3 * ridge + 0.17 * fine) * (1 + R(-0.05, 0.05))
    it["smooth"] = 12
    low = min(v.co.y for v in it.data.vertices)
    place(it, [0, -low, 0])
    part(name, tint(it, lambda p, n: mix(color, "#7d725a", 1.6 * max(0, 0.88 - (Vector(p) - Vector((0, -low, 0))).length / 0.036)), 0.95))


def woven(ring_at, rows, sides, high, color, strands=2):
    """A basket's wall. `ring_at(t)` gives the outline at the height t, and every stake pushes the weavers in and out."""
    points = []
    rings = [ring_at(j / rows) for j in range(rows + 1)]
    n = len(rings[0])
    for j in range(rows * 2 + 1):
        t = j / (rows * 2)
        ring = ring_at(t)
        middle = Vector([sum(p[k] for p in ring) / n for k in range(3)])
        for i, p in enumerate(ring):
            p = Vector(p)
            out = Vector((p.x - middle.x, 0, p.z - middle.z)).normalized()
            row = j // 2
            swell = 0.0035 if j % 2 else -0.0015
            points.append(p + out * (swell + (0.0032 if (i // strands + row) % 2 else -0.0022)))
    faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(rows * 2) for i in range(n)]
    wall = mesh(points, faces, "woven", 70)
    kit._outward(wall)

    def straw(p, n):
        return mix(mix(color, "#3a2410", 0.5), color, 0.25 + 0.55 * speck((p.x, p.y * 3, p.z), 0.03) + 0.45 * (math.sin(p.y / high * rows * math.tau - math.pi / 2) * 0.5 + 0.5))
    return tint(wall, straw, 0.95)


def rope_rim(ring, radius, color):
    return tint(tube(ring, radius, 6, True, steps=1), lambda p, n: mix(color, "#3a2410", 0.4 * (math.sin(math.atan2(p.x, p.z) * 40) > 0.2)), 0.95)


def round_ring(radius, y, sides=36):
    return [[radius * math.cos(math.tau * i / sides), y, -radius * math.sin(math.tau * i / sides)] for i in range(sides)]


def yarn_basket():
    """A basket of five balls of wool, 0.32 across, with the needles left to the game."""
    wall = lambda t: round_ring(0.115 + 0.047 * t ** 0.7, 0.004 + 0.112 * t, 40)
    made = [woven(wall, 7, 40, 0.116, "#b08a55"), rope_rim(round_ring(0.164, 0.119, 40), 0.008, "#a47c48"), tint(lathe([[0, 0], [0.118, 0], [0.12, 0.008], [0, 0.012]], sides=20), "#7a5a34", 0.95)]
    for i, (x, y, z, r, color) in enumerate(((0.07, 0.092, 0.0, 0.052, "#d9694f"), (0.012, 0.11, 0.062, 0.055, "#33508a"), (-0.062, 0.095, 0.03, 0.05, "#e2d8bf"), (-0.045, 0.102, -0.052, 0.052, "#6f8a5c"), (0.025, 0.1, -0.058, 0.05, "#8a5878"))):
        made.append(tint(ball(r * 1.94, [x, y, z], 12, 8), mix(color, "#000000", 0.3), 0.95))
        for k in range(12): # Wound a few turns one way, then a few another.
            turn = Vector((R(-1, 1), R(-1, 1), R(-1, 1))).normalized() if k % 4 == 0 else turn
            side = turn.orthogonal().normalized()
            up = turn.cross(side)
            off = (k % 4 - 1.5) * 0.0105
            ring = math.sqrt(max(0, (r * 1.0) ** 2 - off * off))
            points, sides = [], 14
            for q in range(sides):
                a = math.tau * q / sides
                way = side * math.cos(a) + up * math.sin(a)
                for width, lift in ((-0.0045, -0.003), (0, 0.0025), (0.0045, -0.003)):
                    points.append(Vector((x, y, z)) + turn * (off + width) + way * (ring + lift))
            faces = [(q * 3 + w, q * 3 + w + 1, ((q + 1) % sides) * 3 + w + 1, ((q + 1) % sides) * 3 + w) for q in range(sides) for w in (0, 1)]
            strand = mesh(points, faces, "strand", 80)
            strand.data.update()
            f = strand.data.polygons[0]
            if f.normal.dot(Vector(f.center) - Vector((x, y, z))) < 0:
                for f in strand.data.polygons:
                    f.flip()
            made.append(tint(strand, mix(color, "#ffffff", R(0.0, 0.12)), 0.95))
    part("YarnBasket", *made)


def hamper():
    """A wicker laundry hamper with a lid, 0.44 by 0.54 by 0.24."""
    def ring(t, grow=0.0):
        w, d = 0.4 + 0.02 * t + grow, 0.2 + 0.015 * t + grow
        line = rounded(w, d, 0.035 + grow / 2, 0.012 + 0.48 * t, 3)
        out = []
        for a, c in zip(line, line[1:] + line[:1]): # Even steps round it
            steps = max(1, round_(math.dist(a, c) / 0.022))
            out += [[a[k] + (c[k] - a[k]) * s / steps for k in range(3)] for s in range(steps)]
        return out
    n = len(ring(0.5))
    even = lambda t: (ring(t) * 2)[:n] if len(ring(t)) == n else [ring(t)[int(i * len(ring(t)) / n)] for i in range(n)]
    made = [woven(even, 13, n, 0.5, "#b8925a"), rope_rim(even(0.0), 0.009, "#a47c48"), rope_rim(even(1.0), 0.009, "#a47c48")]
    lid = loft([rounded(0.42 + g, 0.215 + g, 0.04 + g / 2, y, 3) for g, y in ((0, 0.5), (0.02, 0.503), (0.022, 0.522), (0.004, 0.534), (-0.06, 0.538))])
    made.append(tint(lid, lambda p, n: mix("#b8925a", "#4a3016", 0.55 * (math.sin(p.x * 330) * math.sin(p.z * 330) > 0) + 0.2 * speck(p, 0.02)), 0.95))
    made.append(tint(tube([[-0.05, 0.532, 0], [-0.04, 0.556, 0], [0.04, 0.556, 0], [0.05, 0.532, 0]], 0.007, 6, steps=2), "#8a6638", 0.95))
    part("Hamper", *made)


def sack(name, wide, high, deep, color, seed):
    """A cloth sack of grain, tied at the neck."""
    rings = []
    for t, w in ((0, 0.8), (0.03, 0.95), (0.2, 1.0), (0.45, 0.98), (0.62, 0.92), (0.72, 0.66), (0.78, 0.34), (0.8, 0.22), (0.83, 0.24), (0.92, 0.42), (1.0, 0.5)):
        ring = []
        for i in range(24):
            a = -math.tau * i / 24
            pleat = 1 + (0.015 + 0.13 * ease(0.6, 0.8, t)) * math.sin(a * 5 + seed) * (1 + 0.5 * math.sin(a * 2 + seed))
            k = 0.6 if 0.03 < t < 0.5 else 0.8 if t < 0.65 else 1.0
            s, c = math.sin(a), math.cos(a)
            box_ = lambda q: math.copysign(abs(q) ** k, q)
            slump = 0.03 * noise.noise(Vector((s * 1.6, t * 4, c * 1.6 + seed)))
            ring.append([(box_(s) * w * pleat + slump) * wide / 2, high * t + (0.03 * math.sin(a * 5) * high if t == 1 else 0), (box_(c) * w * pleat + slump) * deep / 2])
        rings.append(ring)
    it = loft(rings, smooth=75)
    weave = lambda p, n: mix(mix(color, "#3a2a14", 0.4), color, 0.35 + 0.8 * speck(p, 0.02, seed))
    tie = [[0.13 * wide * math.sin(math.tau * k / 14), high * 0.8, 0.13 * deep * math.cos(math.tau * k / 14)] for k in range(14)]
    part(name, tint(it, weave, 0.98), tint(tube(tie, 0.006, 5, True, steps=1), "#d8c79a", 0.98))


def coal():
    """What a coal bin 0.86 by 0.8 holds, higher at the back. Its foot is 0.3 below the lowest coal."""
    made = []
    base = grid(12, 12, lambda u, v: [(u - 0.5) * 0.86, 0.36 + (v - 0.5) * 0.24 - abs(u - 0.5) * 0.09 + 0.02 * noise.noise(Vector((u * 9, v * 9, 0))), (0.5 - v) * 0.8])
    made.append(tint(base, "#0b0a0c", 0.42))
    for i in range(125):
        x, z = R(-0.4, 0.4), R(-0.37, 0.37)
        q = R(0.07, 0.135)
        lump = ball([q, q * R(0.55, 0.8), q * R(0.7, 1)], sides=6, rings=5, turn=[R(0, 360) for _ in range(3)], change=lambda way: R(0.72, 1.12))
        lump["smooth"] = 12
        place(lump, [x, 0.375 - z * 0.3 + R(-0.015, 0.025) - abs(x) * 0.1, z])
        shine = R(0, 1)
        made.append(tint(lump, lambda p, n, shine=shine: mix("#121115", "#34323a", 0.6 * shine * max(0, n[1])), 0.42))
    part("Coal", *made)


def olives():
    """Olives with pimento, as they lie in a jar 0.1 across and 0.1 deep."""
    made = []
    for i in range(38):
        for _ in range(40): # As close as they will go.
            a, out, y = R(0, math.tau), 0.041 * math.sqrt(R(0, 1)), 0.022 + R(0, 0.082)
            at = Vector((out * math.cos(a), y, out * math.sin(a)))
            if all((at - other).length > 0.0165 for other in made_at):
                break
        else:
            continue
        made_at.append(at)
        turn = [R(0, 360), R(0, 360), 0]
        egg = ball([0.0185, 0.0235, 0.0185], sides=8, rings=6)
        tint(egg, lambda p, n: "#b8321e" if p.y > 0.0095 else mix("#8a963a", "#5f6e24", speck(p, 0.008, i)), 0.3)
        made.append(place(egg, at, turn))
    part("Olives", *made)


made_at = []


def telephone():
    """A desk telephone of about 1940, without its dial, and its handset, whose grip is at the origin."""
    # The front leans back 45 degrees, for a dial of 0.09 at [0, 0.064, 0.067].
    rings = []
    for y, half, front, back, r in ((0, 0.098, 0.108, 0.088, 0.03), (0.004, 0.102, 0.112, 0.092, 0.032), (0.014, 0.102, 0.111, 0.092, 0.032), (0.02, 0.097, 0.106, 0.087, 0.03), (0.05, 0.08, 0.077, 0.072, 0.027), (0.08, 0.063, 0.048, 0.06, 0.024), (0.096, 0.055, 0.033, 0.054, 0.02), (0.103, 0.049, 0.026, 0.048, 0.016)):
        ring = rounded(half * 2, front + back, r, y, 4)
        rings.append([[p[0], p[1], p[2] + (front - back) / 2] for p in ring])
    black = [loft(rings, smooth=55)]
    black.append(lathe([[0.046, -0.014], [0.05, 0.0], [0.05, 0.003], [0.047, 0.005], [0.0445, 0.002], [0, 0.0005]], [0, 0.0605, 0.0635], 28, [45, 0, 0]))
    for s in (-1, 1):
        for z in (-0.034, 0.012): # The ears that hold the handset
            black.append(tube([[s * 0.036, 0.09, z * 0.6 - 0.004], [s * 0.05, 0.106, z * 0.9 - 0.003], [s * 0.052, 0.13, z]], [0.0085, 0.0075, 0.0055], 7, steps=2))
        black.append(cylinder(0.0055, 0.006, [s * 0.05, 0.1, -0.011], 0.0015, 10))
    foot = [cylinder(0.012, 0.004, [x, -0.003, z], 0, 8) for x in (-0.07, 0.07) for z in (-0.06, 0.08)]
    part("PhoneBody", *[tint(q, "#121114", 0.2) for q in black + foot])
    grip = tube([[-0.086, -0.02, 0], [-0.076, -0.006, 0], [-0.05, 0.004, 0], [0, 0.008, 0], [0.05, 0.004, 0], [0.076, -0.006, 0], [0.086, -0.02, 0]], [0.015, 0.0135, 0.0115, 0.011, 0.0115, 0.0135, 0.015], 10, steps=3)
    cups = [grip]
    for s in (-1, 1):
        cups.append(lathe([[0, -0.026], [0.021, -0.026], [0.0275, -0.0225], [0.029, -0.016], [0.0265, -0.009], [0.0225, -0.004], [0.017, 0.004], [0.008, 0.009], [0, 0.01]], [s * 0.089, -0.021, 0], 20, [0, 0, s * 14]))
        cups.append(tint(lathe([[0, -0.0268], [0.017, -0.0268], [0.018, -0.0258]], [s * 0.089, -0.021, 0], 14, [0, 0, s * 14]), "#121114", 0.2))
    part("PhoneHandset", *[tint(q, "#121114", 0.2) for q in cups])


def dress_form():
    """A linen dressmaker's form, from its hips at 0.83 to its neck cap at 1.6, as it stands. The front is +Z."""
    rows = ((0.83, 0.15, 0.115), (0.838, 0.166, 0.128), (0.88, 0.176, 0.136), (0.94, 0.176, 0.137), (1.0, 0.163, 0.123), (1.06, 0.14, 0.104), (1.115, 0.124, 0.092), (1.16, 0.125, 0.092), (1.22, 0.138, 0.099), (1.29, 0.153, 0.104), (1.35, 0.163, 0.1), (1.41, 0.168, 0.09), (1.45, 0.155, 0.078), (1.48, 0.112, 0.065), (1.5, 0.07, 0.056), (1.53, 0.055, 0.052), (1.558, 0.054, 0.051))
    count, rings = 32, []
    for y, w, d in rows:
        ring = []
        for i in range(count):
            a = -math.tau * i / count
            s, c = math.sin(a), math.cos(a)
            x, z = math.copysign(abs(s) ** 0.92, s) * w, math.copysign(abs(c) ** 0.88, c) * d
            for side in (-1, 1): # The bust
                z += 0.042 * math.exp(-((x - side * 0.068) / 0.044) ** 2 - ((y - 1.31) / 0.045) ** 2) * (c > 0)
            if c < 0: # The hollow of the back
                z += 0.014 * math.exp(-((y - 1.12) / 0.09) ** 2) - 0.01 * math.exp(-((y - 0.92) / 0.07) ** 2)
            ring.append([x, y, z])
        rings.append(ring)

    linen = lambda p, n: mix("#d8c8a6", "#8f7b58", 0.35 * (1 - speck(p, 0.025)))
    made = [tint(loft(rings, smooth=80), linen, 0.95)]
    for s in (-1, 1): # Where the arms end
        plate = lathe([[0.036, -0.012], [0.042, 0.0], [0.04, 0.005], [0, 0.007]], [s * 0.16, 1.378, 0.0], 18, [0, 0, -s * 82])
        bend(plate, lambda x, y, z: [x, y + (y - 1.378) * 0.35, z])
        made.append(tint(plate, "#c2af88", 0.95))
    torso = made[0]
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([v.co for v in torso.data.vertices], [tuple(f.vertices) for f in torso.data.polygons])
    for x0, x1, z in ((0.0, 0.0, 1), (0.064, 0.068, 1), (-0.064, -0.068, 1), (0.0, 0.0, -1), (0.075, 0.08, -1), (-0.075, -0.08, -1)): # Seams
        path = []
        for k in range(22):
            y = 0.86 + 0.6 * k / 21
            x = x0 + (x1 - x0) * k / 21
            x *= 1 - 0.22 * math.exp(-((y - 1.12) / 0.09) ** 2)
            hit = tree.ray_cast(Vector((x, y, z)), Vector((0, 0, -z)))
            if hit[0] is not None:
                path.append(hit[0] + Vector((0, 0, z * 0.0008)))
        made.append(tint(tube(path, 0.0022, 4, steps=1), "#927c55", 0.95))
        made[-1]["seam"] = True
    part("Form", *made)


def ash_can():
    """A galvanized can with pressed ribs, 0.62 high and 0.5 across, open on top."""
    count = 72
    rows = ((0.0, 0.212, 0), (0.012, 0.218, 0), (0.03, 0.214, 0), (0.05, 0.214, 0), (0.062, 0.216, 1), (0.3, 0.2255, 1), (0.312, 0.227, 0), (0.33, 0.232, 0), (0.348, 0.228, 0), (0.36, 0.228, 1), (0.545, 0.2355, 1), (0.558, 0.236, 0), (0.585, 0.238, 0), (0.597, 0.246, 0), (0.608, 0.249, 0), (0.616, 0.245, 0), (0.616, 0.236, 0), (0.58, 0.231, 0), (0.36, 0.222, 0), (0.07, 0.208, 0))
    rings = [[[(r + (0.0055 if rib and i % 4 in (1, 2) else 0)) * math.cos(math.tau * i / count), y, -(r + (0.0055 if rib and i % 4 in (1, 2) else 0)) * math.sin(math.tau * i / count)] for i in range(count)] for y, r, rib in rows]
    wall = loft(rings, caps=True, smooth=35)

    def zinc(p, n):
        t = speck(p, 0.05) * 0.6 + speck(p, 0.014, 3) * 0.4
        rust = ease(0.62, 0.8, speck((p.x, p.y * 0.4, p.z), 0.05, 7)) * ease(0.35, 0.0, p.y)
        return mix(mix("#5b6063", "#8b9194", t), "#6a4630", 0.75 * rust)
    made = [tint(wall, zinc, 0.5, 0.7)]
    for s in (-1, 1):
        made.append(tint(tube([[s * 0.232, 0.51, -0.055], [s * 0.262, 0.505, -0.052], [s * 0.274, 0.468, -0.042], [s * 0.274, 0.468, 0.042], [s * 0.262, 0.505, 0.052], [s * 0.232, 0.51, 0.055]], 0.006, 6, steps=2), "#3a3c3e", 0.5, 0.7))
        made.append(tint(box([0.012, 0.045, 0.15], [s * 0.236, 0.488, 0], 0.003, 1), "#6f7477", 0.5, 0.7))
    part("AshCan", *made)
    rings = [[[r * math.cos(math.tau * i / 40), y + (0.006 * (i % 5 in (1, 2)) if 0.06 < r < 0.2 else 0), -r * math.sin(math.tau * i / 40)] for i in range(40)] for r, y in ((0.254, -0.006), (0.265, -0.022), (0.268, -0.02), (0.262, 0.006), (0.25, 0.018), (0.205, 0.028), (0.19, 0.04), (0.12, 0.058), (0.05, 0.066), (0.012, 0.068))]
    lid = tint(loft(rings, smooth=40), zinc, 0.5, 0.7)
    part("AshLid", lid, tint(tube([[-0.07, 0.058, 0], [-0.06, 0.088, 0], [-0.03, 0.1, 0], [0.03, 0.1, 0], [0.06, 0.088, 0], [0.07, 0.058, 0]], 0.0065, 7, steps=2), "#3a3c3e", 0.5, 0.7))


def fiddle_cover():
    """A bass fiddle in its canvas cover, 1.86 high, its back flat to the wall behind it."""
    half = ((0.0, 0.2), (0.03, 0.27), (0.1, 0.322), (0.2, 0.338), (0.32, 0.322), (0.44, 0.27), (0.54, 0.232), (0.64, 0.222), (0.74, 0.238), (0.84, 0.25), (0.94, 0.235), (1.03, 0.18), (1.1, 0.115), (1.18, 0.078), (1.32, 0.062), (1.5, 0.058), (1.68, 0.062), (1.76, 0.066), (1.82, 0.05), (1.86, 0.02))
    count, rings = 26, []
    for y, w in half:
        d = 0.115 * min(1, 0.42 + w * 2.4) if y < 1.1 else 0.05
        belly = 0.03 * math.exp(-((y - 0.72) / 0.12) ** 2) # Over the bridge
        ring = []
        for i in range(count):
            a = -math.tau * i / count
            s, c = math.sin(a), math.cos(a)
            sag = 0.012 * noise.noise(Vector((s * 2, y * 5, c * 2))) + 0.006 * math.sin(y * 38 + a * 3) * (0.35 < w * 3)
            ring.append([math.copysign(abs(s) ** 0.75, s) * (w + sag), y + (0.02 * w * abs(s) if y == 0 else 0), math.copysign(abs(c) ** 0.7, c) * (d + sag + (belly * abs(c) if c > 0 else 0))])
        rings.append(ring)
    canvas = lambda p, n: mix("#231d18", "#4a4036", 0.75 * speck((p.x, p.y * 0.5, p.z), 0.05) + 0.25 * speck(p, 0.012))
    made = [tint(loft(rings, smooth=70), canvas, 0.85)]
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([v.co for v in made[0].data.vertices], [tuple(f.vertices) for f in made[0].data.polygons])
    seam = [hit[0] for y in [0.03 + 0.09 * k for k in range(20)] for hit in [tree.ray_cast(Vector((0, y, 1)), Vector((0, 0, -1)))] if hit[0] is not None]
    made.append(tint(tube(seam, 0.0055, 5, steps=1), "#8a6a44", 0.85))
    for s in (-1, 1): # The seam round its edge, and its straps
        edge = [[s * (w + 0.004), y, 0.02] for y, w in half[1:-1]]
        made.append(tint(tube(edge, 0.006, 5, steps=2), "#1a1512", 0.85))
    for y, w, z in ((0.62, 0.1, 0.1),):
        made.append(tint(tube([[-0.12, y - 0.02, z + 0.02], [-0.1, y, z + 0.055], [0.1, y, z + 0.055], [0.12, y - 0.02, z + 0.02]], 0.011, 7, steps=2), "#5a3a24", 0.85))
    part("FiddleCover", *made)


def case_shell(name, wide, high, deep, color, trim, metal="#b8924e", handle=True):
    """An instrument case lying down, its front with the clasps to +Z."""
    def ring(y, grow):
        return rounded(wide + grow, deep + grow, 0.045 + grow / 2, y, 4)
    body = loft([ring(y, g) for y, g in ((0, -0.05), (0.004, -0.024), (0.018, -0.004), (0.035, 0), (high * 0.56, 0), (high * 0.57, -0.006), (high * 0.585, -0.006), (high * 0.595, 0), (high - 0.03, 0), (high - 0.013, -0.006), (high - 0.003, -0.026), (high, -0.055))], smooth=45)
    made = [tint(body, lambda p, n: mix(color, mix(color, "#c9a878", 0.6), ease(0.7, 0.86, speck(p, 0.03)) * (0.8 if abs(p.y - high) < 0.03 or p.y < 0.03 else 0.25)), 0.6)]
    for y in (high * 0.5, high * 0.64):
        made.append(tint(tube(ring(y, 0.002), 0.003, 5, True, steps=1), trim, 0.6))
    for x in (-wide * 0.33, wide * 0.33):
        made.append(tint(box([0.034, 0.044, 0.01], [x, high * 0.575 - 0.022, deep / 2 + 0.002], 0.003, 1), metal, 0.6))
        made.append(tint(box([0.02, 0.018, 0.012], [x, high * 0.575 - 0.004, deep / 2 + 0.005], 0.003, 1), mix(metal, "#ffffff", 0.2), 0.6))
    for x, z in ((-1, 1), (1, 1), (-1, -1), (1, -1)):
        for y in (0.0, high - 0.034):
            made.append(tint(box([0.05, 0.034, 0.05], [x * (wide / 2 - 0.021), y, z * (deep / 2 - 0.021)], 0.014, 2), mix(trim, "#000000", 0.2), 0.6))
    if handle:
        made.append(tint(tube([[-0.07, high * 0.5, deep / 2], [-0.062, high * 0.5, deep / 2 + 0.026], [-0.04, high * 0.5, deep / 2 + 0.034], [0.04, high * 0.5, deep / 2 + 0.034], [0.062, high * 0.5, deep / 2 + 0.026], [0.07, high * 0.5, deep / 2]], [0.006, 0.007, 0.0105, 0.0105, 0.007, 0.006], 7, steps=2), mix(trim, "#000000", 0.35), 0.6))
    part(name, *made)


if __name__ == "__main__":
    want = sys.argv[1:] or ["chairs", "wear", "things"]
    if "chairs" in want:
        start(1)
        bentwood()
        finish("jazz_bentwood", "A bentwood cafe chair's frame")
    if "wear" in want:
        start(2)
        jacket()
        jacket("JacketFlat", True)
        overcoat("CoatGray", "#7b818e", "#474b55")
        for name, cloth, dark in (("CoatNavy", "#3c4968", "#222a3e"), ("CoatCamel", "#8f6a48", "#583f2a"), ("CoatBlack", "#2c2a30", "#17161a"), ("CoatRed", "#8c3b46", "#561f28"), ("CoatLoden", "#5f6a55", "#383f30"), ("Raincoat", "#b9b3a6", "#7d786c")):
            overcoat(name, cloth, dark)
        scarf("Scarf", CORAL)
        undershirt()
        sock("SockNavy", "#27325c", "#3a4676")
        sock("SockRed", "#8a2c38", "#a8454c")
        sock("SockGreen", "#587660", "#6c8a70")
        hanging("Hanky", 0.24, 0.24, CORAL, "#e9a08c")
        shoes("ShoesBrown", "#4c2a1e")
        shoes("ShoesBlack", "#1d1b22")
        shoes("ShoesTan", "#84492c")
        shoes("ShoesCream", "#e0d6bb")
        pumps("PumpsGold", "#c79a4a")
        pumps("PumpsRed", "#8a2a34")
        pumps("PumpsIvory", IVORY)
        glove()
        raised_glove()
        for name in ("CoatGray", "Scarf", "Undershirt", "SockNavy", "SockRed", "SockGreen", "Hanky"):
            stood(name)
        fedora("HatGray", "#4b566e", "#17151a")
        fedora("HatBrown", "#5a5046", "#1c1a1c")
        fedora("HatBlack", "#3a3434", "#17151a")
        fedora("HatGreen", "#3f5a48", "#22301f")
        fedora("HatNavy", "#222c54", CORAL, 1.5)
        finish("jazz_wear", "Coats, a band jacket, washing, shoes and gloves")
    if "things" in want:
        start(3)
        pillow("PillowCot", 0.32, 0.12, 0.5, "#dcd6c6")
        pillow("CushionCoral", 0.38, 0.13, 0.36, CORAL, piping="#b04c36")
        pillow("CushionTan", 0.4, 0.14, 0.36, "#c9b98f", piping="#8a7648")
        folded("ThrowCoral", 0.66, 0.42, 3, 0.018, "#d9694f", True)
        folded("ThrowBlue", 0.56, 0.6, 3, 0.026, "#3f5880")
        folded("CoatFolded", 0.3, 0.27, 2, 0.017, "#566650")
        spread("SpreadChaise", 0.9, 0.82, 0.3, 0.05, "#26305a")
        spread("SpreadCot", 1.2, 0.79, 0.16, 0.16, "#26305a", CORAL)
        pillow("PillowCoral", 0.5, 0.13, 0.36, CORAL, piping="#b04c36")
        roses("RosesRed", "#b3303a", "#6d1a22")
        roses("RosesCream", "#f0e0c8", "#d9b98a")
        towel_roll()
        vegetables()
        crumple("PaperA", 1, "#efe6cf")
        crumple("PaperB", 5, "#e6dcc0")
        yarn_basket()
        hamper()
        sack("SackA", 0.36, 0.3, 0.33, "#b49a6a", 1)
        sack("SackB", 0.36, 0.3, 0.33, "#a98f62", 2)
        coal()
        olives()
        telephone()
        dress_form()
        ash_can()
        fiddle_cover()
        case_shell("CaseTweed", 1.0, 0.2, 0.42, "#6b5638", "#2a211c")
        case_shell("CaseBlack", 0.8, 0.165, 0.36, "#2b2422", "#5a4030")
        finish("jazz_things", "Bedding, baskets, sacks, coal, a telephone and more for the jazz club")
