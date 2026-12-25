"""The furniture of the thirteenth floor: folding chairs and their rack, the table, and the quiet room."""
from parts import *

TUBE = "#8f8468 r0.35 m0.6"
SHEET = "#a89a76 r0.4 m0.2"
FOOT = "#2c2922 r0.4 m0.2"
CLOTH = "yellow_cloth"
WOOD = "yellow_oak"
BRASS = "#8a6a34 r0.35 m0.6"
STEEL = "yellow_steel"
MODEL = "art/models/yellow_furniture/furniture.glb"


def lerp(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def seat_pan(at, turn):
    """Pressed steel: a rolled edge, a step, and a shallow dish."""
    def how(x, y, edge):
        lip = -.016 * max(0, 1 - edge / .012) ** 2
        dish = -.007 * min(1, max(0, (edge - .03) / .03)) * (1 - .4 * (x / .2) ** 2)
        front = -.012 * max(0, (-y - .13) / .065) ** 2
        return lip + dish + front
    return pan((.385, .39), how, SHEET, .003, at, turn, r=.045, parts=(14, 12))


def backrest(at, turn):
    def how(x, y, edge):
        return .024 * (x / .2) ** 2 + .006 * max(0, 1 - edge / .010) ** 2 - .004 * min(1, max(0, (edge - .022) / .016))
    return pan((.392, .175), how, SHEET, .003, at, turn, r=.03, parts=(14, 8))


def chair():
    made = []
    foot, top = (.208, .012, .212), (.196, .835, -.222)
    knee = (.205, .44, .012)
    path = [foot, lerp(foot, knee, .5), knee, lerp(knee, top, .55), top]
    curve = [(x * .97, y + .018, z - .004) for x, y, z in [top]] + [(.165, .872, -.232)]
    whole = path + curve
    made.append(tube(whole + [(-x, y, z) for x, y, z in reversed(whole)], .0112, TUBE, sides=8, smooth=2))
    rear, high = (.182, .012, -.222), (.182, .43, .158)
    for side in (1, -1):
        made.append(tube([(side * x, y, z) for x, y, z in (rear, high)], .0095, TUBE, sides=8))
        for x, y, z in (foot, rear): # Rubber feet, and a rivet where the legs cross.
            made.append(lathe([(0, 0), (.0135, 0), (.0145, .006), (.0125, .034), (.011, .034)], FOOT, (side * x, 0, z), (0, 0, 0), sides=10))
        made.append(lathe([(0, .004), (.005, .003), (.007, 0)], TUBE, (side * .2165, .285, .092), (0, 0, -90 * side), sides=8))
        made.append(box((.004, .03, .05), (side * .19, .405, .045), TUBE, r=.0015, steps=1, turn=(20, 0, 0))) # Seat hinge.
    for y, z, x in ((.10, -.142, .182), (.17, -.078, .182)):
        made.append(tube([(-x, y, z), (x, y, z)], .006, TUBE, sides=6))
    made.append(tube([(-.2, .135, .158), (.2, .135, .158)], .006, TUBE, sides=6))
    made.append(seat_pan((0, .450, 0), (-88, 0, 0)))
    made.append(backrest((0, .755, -.212), (-13, 0, 0)))
    return shade(made, reach=.10, strength=.55, rays=16)


def folded():
    """Folded flat and standing on its feet, 5 cm deep."""
    made = []
    whole = [(.206, .012, 0), (.206, .5, 0), (.199, .90, 0), (.195, .935, 0), (.165, .952, 0)]
    made.append(tube(whole + [(-x, y, z) for x, y, z in reversed(whole)], .0112, TUBE, sides=8, smooth=2))
    for side in (1, -1):
        made.append(tube([(side * .182, .03, -.004), (side * .182, .585, -.004)], .0095, TUBE, sides=8))
        made.append(lathe([(0, 0), (.0135, 0), (.0145, .006), (.0125, .034), (.011, .034)], FOOT, (side * .206, 0, 0), sides=10))
        made.append(lathe([(0, 0), (.0115, 0), (.0125, .006), (.0105, .034), (.009, .034)], FOOT, (side * .182, .018, -.004), sides=10))
    for y in (.16, .25):
        made.append(tube([(-.182, y, -.004), (.182, y, -.004)], .006, TUBE, sides=6))
    made.append(seat_pan((0, .45, .02), (0, 0, 0)))
    made.append(backrest((0, .845, -.006), (0, 0, 0)))
    return shade(made, reach=.08, strength=.5, rays=12)


def rack():
    made = [pressed((.5, .62), [(0, 0), (0, .02), (.004, .026), (.014, .026), (.018, .012)], STEEL, (0, .085, 0), LYING, r=.03)]
    for x in (-.245, .245): # One hoop at each end.
        path = [(x, .1, -.3), (x, .86, -.3), (x, 1.0, -.3), (x, 1.02, -.2), (x, 1.02, .2), (x, 1.0, .3), (x, .86, .3), (x, .1, .3)]
        made.append(tube(path, .0125, STEEL, sides=8, smooth=3))
        made.append(tube([(x, .55, -.3), (x, .55, .3)], .008, STEEL, sides=6))
        for z in (-.3, .3):
            made.append(lathe([(.0125, 0), (.021, 0), (.021, .012), (.0125, .016)], STEEL, (x, .108, z), sides=12))
    made.append(tube([(-.245, 1.02, -.2), (.245, 1.02, -.2)], .0125, STEEL, sides=8))
    for x in (-.2, .2): # Swivelling casters.
        for z in (-.25, .25):
            made.append(lathe([(0, .087), (.026, .087), (.026, .081), (.018, .078), (.018, .07), (0, .07)], STEEL, (x, 0, z), sides=14))
            for side in (-1, 1):
                made.append(cut_out([(-.02, .074), (.018, .074), (.022, .028), (.010, .020), (-.002, .03)], .002, STEEL, (x + side * .0145, 0, z), (0, 90, 0)))
            made.append(lathe([(0, .011), (.008, .011), (.009, .008), (.025, .009), (.03, .006), (.03, -.006), (.025, -.009), (.009, -.008), (.008, -.011), (0, -.011)],
                              "yellow_black", (x, .03, z + .008), (0, 0, 90), sides=18))
    return shade(made, reach=.12, strength=.5, rays=12)


def table():
    """A banquet table with folding legs, its top at 0.751."""
    made = [pressed((1.826, .746), [(0, 0), (0, .022), (.003, .025)], "yellow_laminate", (0, .726, 0), LYING, r=.022, steps=4)]
    # The plastic strip round its edge.
    edge = rounded(1.828, .748, .023, steps=4)
    band = [(0, .0245), (.0035, .023), (.0045, .0125), (.0035, .002), (0, 0)]
    dots, faces, n = [], [], len(edge)
    for x, y in edge:
        spot = Vector((x, y))
        core = Vector((max(-.891, min(.891, x)), max(-.351, min(.351, y))))
        way = (spot - core).normalized()
        dots += [(x + way.x * o, .7265 + h, -(y + way.y * o)) for o, h in band]
    k = len(band)
    faces = [(i * k + j, i * k + j + 1, ((i + 1) % n) * k + j + 1, ((i + 1) % n) * k + j) for i in range(n) for j in range(k - 1)]
    made.append(mesh_of(dots, faces, "#4a3a28 r0.5", crease=60))
    for z in (-.33, .33): # Folded steel rails.
        made.append(box((1.72, .034, .018), (0, .692, z), STEEL, r=.003, steps=1))
    for x in (-.852, .852):
        made.append(box((.018, .034, .67), (x, .692, 0), STEEL, r=.003, steps=1))
    for side in (-1, 1):
        x = side * .72
        hoop = [(x, .014, -.29), (x, .55, -.29), (x, .66, -.27), (x, .70, -.22), (x, .70, .22), (x, .66, .27), (x, .55, .29), (x, .014, .29)]
        made.append(tube(hoop, .0145, STEEL, sides=8, smooth=3))
        made.append(tube([(x, .13, -.29), (x, .13, .29)], .009, STEEL, sides=8))
        made.append(lathe([(0, .02), (.012, .02), (.012, -.02), (0, -.02)], STEEL, (x, .70, 0), (90, 0, 0), sides=10))
        for z in (-.29, .29):
            made.append(lathe([(0, 0), (.017, 0), (.019, .005), (.0175, .03), (.0145, .032)], "yellow_black", (x, 0, z), sides=12))
        # The brace that locks them, in two flat bars with a sliding ring.
        for z in (-.02, .02):
            made.append(tube([(x - side * .005, .36, z * 5), (x - side * .20, .57, z), (x - side * .40, .70, z)], .006, STEEL, sides=6))
        made.append(tube([(x, .36, -.29), (x, .36, .29)], .007, STEEL, sides=6))
        made.append(box((.05, .02, .07), (x - side * .2, .56, 0), STEEL, r=.004, steps=1, turn=(0, 0, side * 40)))
        made.append(box((.03, .024, .12), (x - side * .41, .703, 0), STEEL, r=.003, steps=1))
    return shade(made, reach=.14, strength=.5, rays=12)


def piping(outline, at, turn, radius=.0065, smooth=2):
    """A cord sewn into a seam, along a closed outline facing the front."""
    spots = [Vector(((turned(*turn) @ game(x, y, z).to_4d()).to_3d())) for x, y, z in outline]
    path = [(p.x + at[0], p.z + at[1], -p.y + at[2]) for p in spots]
    return tube(path + path[:2], radius, CLOTH, sides=6, smooth=smooth, caps=False)


def armchair():
    made = []
    # The box it stands on, with a loose cushion over it.
    made.append(cushion((.60, .24, .70), CLOTH, (0, .115, .0), r=.025, puff=.006, parts=6))
    seat = cushion((.555, .165, .62), CLOTH, (0, .335, .075), r=.045, puff=.024, parts=12)
    def used(p): # Where people have sat.
        dent = math.exp(-((p.x / .19) ** 2 + ((p.z - .02) / .2) ** 2))
        p.y -= .022 * dent * max(0, p.y / .165)
        return p
    made.append(bend(seat, used))
    for high in (.357, .478):
        made.append(piping([(x, y, 0) for x, y in rounded(.557, .622, .055, steps=4)], (0, high, .075), LYING))
    # The back leans, and is thicker where the shoulders go.
    lean = (-11, 0, 0)
    back = cushion((.57, .60, .17), CLOTH, (0, .40, -.255), lean, r=.055, puff=.022, parts=12)
    def swell(p):
        p.z += .022 * math.exp(-((p.y - .16) / .11) ** 2) * (1 if p.z > 0 else 0) + .014 * math.exp(-((p.y - .48) / .1) ** 2) * (1 if p.z > 0 else 0)
        p.y += .022 * (1 - (p.x / .29) ** 2) * max(0, (p.y - .45) / .15)
        return p
    made.append(bend(back, swell))
    made.append(cushion((.64, .66, .085), CLOTH, (0, .25, -.335), lean, r=.035, puff=.008, parts=8))
    # Arms: a roll over an upright panel.
    for side in (-1, 1):
        outline = []
        for i in range(19): # The roll, from the inside round to the outside.
            a = math.radians(-50 + 280 * i / 18)
            outline.append((.082 * math.cos(a) * 1.0, .455 + .076 * math.sin(a)))
        outline = [(.062, .115), (.060, .36)] + outline + [(-.064, .36), (-.066, .115)]
        outline = [(x * -side, y) for x, y in outline]
        arm = cut_out(outline, .74, CLOTH, (side * .362, 0, .015), r=.012)
        for face in arm.data.polygons: # Soft along its length.
            face.use_smooth = True
        sharpen(arm, 50)
        made.append(arm)
        front = [(x * .93, y, 0) for x, y in outline]
        made.append(piping(front, (side * .362, 0, .386), (0, 0, 0), .006, 0))
        for z in (-.30, .325):
            made.append(lathe([(0, 0), (.014, 0), (.017, .006), (.024, .10), (.027, .118), (0, .118)], WOOD, (side * .335, 0, z), sides=12))
    for thing in made[:2] + made[4:6]:
        rumple(thing, .006, .13, seed=len(thing.data.vertices))
    return shade(made, reach=.16, strength=.72, rays=24)


def side_table():
    top = lathe([(0, .53), (.17, .53), (.19, .5305), (.213, .534), (.222, .540), (.226, .547), (.222, .5525), (.214, .553), (.208, .5505), (0, .5505)], WOOD, sides=48)
    post = lathe([(.05, .53), (.05, .522), (.026, .515), (.018, .50), (.016, .47), (.021, .455), (.021, .449), (.016, .44), (.019, .36), (.025, .24), (.028, .17), (.024, .12), (.017, .10),
                  (.026, .09), (.026, .08), (.019, .072), (.03, .056), (.06, .036), (.105, .026), (.135, .021), (.142, .013), (.142, 0), (0, 0)], WOOD, sides=28)
    return shade([top, post], reach=.08, strength=.55)


def lamp():
    made = [lathe([(0, 0), (.146, 0), (.15, .004), (.15, .012), (.143, .018), (.120, .021), (.095, .030), (.052, .036), (.036, .046), (.022, .052), (.022, .062), (.0125, .068), (.0118, .08)], BRASS, sides=40)]
    made.append(lathe([(.0110, .07), (.0110, .62), (.017, .626), (.019, .636), (.017, .646), (.0110, .652), (.0110, 1.19), (.018, 1.197), (.021, 1.208), (.017, 1.22), (.0095, 1.23), (.0095, 1.30),
                       (.018, 1.306), (.021, 1.33), (.020, 1.372), (.0165, 1.376), (.0165, 1.384), (0, 1.384)], BRASS, sides=16))
    harp = [(.0, 1.372, 0), (.05, 1.385, 0), (.062, 1.45, 0), (.045, 1.53, 0), (0, 1.572, 0)]
    made.append(tube(harp + [(-x, y, z) for x, y, z in reversed(harp[:-1])], .0018, BRASS, sides=6, smooth=3))
    made.append(lathe([(0, 1.60), (.005, 1.597), (.008, 1.588), (.004, 1.58), (.009, 1.574), (.009, 1.570), (0, 1.570)], BRASS, sides=12))
    for i in range(3): # The spider that holds the shade.
        a = math.tau * i / 3
        made.append(tube([(0, 1.571, 0), (.137 * math.cos(a), 1.566, .137 * math.sin(a))], .0016, BRASS, sides=5))
    beads = [(.055, 1.335 - i * .0075, 0) for i in range(26)]
    made.append(tube([(.018, 1.345, 0), (.055, 1.338, 0)], .0022, BRASS, sides=6))
    made += [lathe([(0, .0019), (.0016, .001), (.0016, -.001), (0, -.0019)], BRASS, b, sides=5) for b in beads]
    made.append(lathe([(0, .013), (.0025, .012), (.0045, .002), (.003, -.004), (0, -.005)], BRASS, (.055, 1.135, 0), sides=10))
    return shade(made, reach=.05, strength=.4, rays=12)


def lamp_shade():
    """Pleated cloth. Its color is brightest where the bulb is behind it."""
    pleats, dots, faces = 44, [], []
    n = pleats * 2
    levels = [0, .02, .07, .13, .19, .24, .27]
    for h in levels:
        radius = .215 + (.139 - .215) * h / .27
        for i in range(n):
            out = radius + (.0028 if i % 2 else -.0012)
            a = math.tau * i / n
            dots.append((out * math.cos(a), 1.3 + h, out * math.sin(a)))
    for j in range(len(levels) - 1):
        faces += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
    cloth = mesh_of(dots, faces, "yellow_paper", crease=80)
    modify(cloth, "SOLIDIFY", thickness=.0015, offset=-1)
    sharpen(cloth, 80)
    def glow(at, c):
        fold = (math.hypot(at.x, at.z) - (.215 - .2815 * (at.y - 1.3))) / .003
        heat = math.exp(-((at.y - 1.40) / .085) ** 2)
        return Vector((1, .985, .95)) * (.74 + .26 * heat) * (1 - .10 * max(0, 1 - fold) * .5)
    tint(cloth, glow)
    return [cloth]


def lamp_trim():
    made = []
    for h, radius in ((1.302, .216), (1.568, .140)):
        made.append(lathe([(radius - .004, -.006), (radius + .0035, -.006), (radius + .0045, 0), (radius + .003, .006), (radius - .004, .006), (radius - .004, -.006)], "#8c6a3c r0.9", (0, h, 0), sides=40))
    return made


def rug():
    """A woven rug with a fringe at its ends. Its pattern is in art/textures/yellow/rug.webp."""
    face = sheet((2.6, 1.9), "yellow_rug", (0, .0125, 0), parts=(26, 19))
    bend(face, lambda p: Vector((p.x, .0015 * noise.noise(Vector((p.x * 2.2, p.z * 2.2, 3))) - .008 * max(0, 1 - min(1.3 - abs(p.x), .95 - abs(p.z)) / .02), p.z)))
    layer = face.data.uv_layers.active or face.data.uv_layers.new(name="UVMap")
    for corner in face.data.loops:
        at = face.data.vertices[corner.vertex_index].co
        layer.data[corner.index].uv = (at.x / 2.6 + .5, at.y / 1.9 + .5)
    hem = pressed((2.6, 1.9), [(0, 0), (0, .0045)], "#5d4425 r1.0", (0, .001, 0), LYING, r=.004, steps=1)
    dots, faces = [], []
    dice = __import__("random").Random(13)
    for side in (-1, 1):
        for i in range(150): # Knotted threads, each a narrow strip lying on the carpet.
            z = (i + .5) / 150 * 1.88 - .94
            long, drift = dice.uniform(.05, .068), dice.uniform(-.009, .009)
            n = len(dots)
            for t, wide in ((0, .0022), (.25, .0035), (1, .0046)):
                x = side * (1.298 + long * t)
                y = .005 * (1 - t) + .0025
                dots += [(x, y, z + drift * t * t - wide), (x, y + .0012, z + drift * t * t), (x, y, z + drift * t * t + wide)]
            for k in (0, 3):
                for m in (0, 1):
                    faces.append((n + k + m, n + k + m + 1, n + k + m + 4, n + k + m + 3))
    fringe = mesh_of(dots, faces, "#b59a63 r1.0", crease=80)
    # Every thread must face up.
    for face_ in fringe.data.polygons:
        if face_.normal.z < 0:
            face_.flip()
    return [face, hem, fringe]


if __name__ == "__main__":
    start()
    made = {"chair": chair(), "folded": folded(), "rack": rack(), "table": table(), "armchair": armchair(), "side_table": side_table(),
            "lamp": lamp(), "shade": lamp_shade(), "shade_trim": lamp_trim(), "rug": rug()}
    kept = export(MODEL, made)
    if "--look" in sys.argv:
        spread = {"chair": (0, 0), "folded": (.7, 0), "rack": (1.5, 0), "table": (0, -1.4), "armchair": (-1.2, 0), "side_table": (-2, 0), "lamp": (-2.6, 0), "shade": (-2.6, 0), "shade_trim": (-2.6, 0), "rug": (2.6, -3)}
        for one in kept:
            one.location = game(spread[one.name][0], 0, spread[one.name][1])
        look("out/look_all.png", (-.5, 1.5, 3.6), (-.4, .5, -.4), (1200, 700), 35)
        look("out/look_chair.png", (.7, .9, 1.1), (.15, .45, 0), (800, 800), 45)
        look("out/look_arm.png", (-.5, 1.0, 1.2), (-1.2, .42, 0), (800, 800), 50)
