"""What is packed in the suitcases, and the small goods to carry.

  python tools/airport/models/contents.py [picture]

Things that come in several colors are white here, and colored in the game.
"""
from shared import *

CLOTH = "airport_cloth"


def soft(size, at, tone, r=.012, turn=(0, 0, 0), dent=.004, seed=0, steps=3):
    """A folded piece of cloth: a rounded slab with a few dents."""
    thing = box(size, at, "#ffffff", r=0, turn=turn)
    modify(thing, "BEVEL", width=r, segments=steps, limit_method="ANGLE", angle_limit=.5)
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    long = [e for e in flat.edges if e.calc_length() > .06]
    kit.bmesh.ops.subdivide_edges(flat, edges=long, cuts=5, use_grid_fill=True)
    flat.to_mesh(thing.data)
    flat.free()
    thing.data.shade_smooth()
    rumple(thing, dent, size=.09, seed=seed)
    return on(sharpen(thing, 70), CLOTH, tone)


def shirt():
    """Folded for a drawer: collar up, sleeves behind. 0.3 by 0.26, its collar toward -Z."""
    tone, dark = "#d5dce2", "#b9c4cd"
    out = [soft((.292, .012, .252), (0, 0, 0), dark, r=.0055, seed=1), soft((.30, .022, .26), (0, .011, .002), tone, r=.010, seed=2, dent=.005)]
    top = .0325
    out.append(on(box((.034, .003, .200), (0, top - .001, .028), "#ffffff", r=.001, steps=1), CLOTH, "#dfe5ea"))
    # The stand and the two wings of the collar.
    stand = []
    for i in range(13):
        a = math.pi * (1.12 - 1.24 * i / 12) + math.pi
        stand.append([(math.cos(a) * .056, top - .004, -.075 + math.sin(a) * .040), (math.cos(a) * .054, top + .020, -.077 + math.sin(a) * .038), (math.cos(a) * .057, top + .021, -.078 + math.sin(a) * .042), (math.cos(a) * .064, top + .002, -.076 + math.sin(a) * .049)])
    out.append(on(grid(stand, "#ffffff", crease=60), CLOTH, tone))
    out.append(on(cut_out(circle(.052, sides=20), .002, "#ffffff", at=(0, top, -.077), turn=(-90, 0, 0)), CLOTH, "#aebac4"))
    for side in (-1, 1):
        wing = cut_out([(0, 0), (.060, -.010), (.052, -.052), (.030, -.058), (.004, -.014)], .0032, "#ffffff", at=(side * .004, top + .006, -.052), turn=(-78, 0, side * -4), r=.001)
        if side < 0:
            wing.data.transform(Matrix.Diagonal((-1, 1, 1, 1)))
            wing.data.flip_normals()
        out.append(on(wing, CLOTH, "#e3e8ec"))
    for i in range(4):
        out.append(lathe([(0, .0016), (.0025, .0014), (.0048, .0026), (.0054, .0014), (.0054, 0)], "#f2f0ea r0.35", at=(0, top + .0018, -.034 + i * .046), sides=10))
    out.append(on(box((.075, .0022, .078), (.078, top - .0012, .035), "#ffffff", r=.001, steps=1), CLOTH, "#cbd4db"))
    return out


def tie():
    """Folded in two, with its point showing."""
    line = [(-.0275, .15), (-.024, -.13), (0, -.150), (.024, -.13), (.0275, .15), (0, .158)]
    out = [on(cut_out([(x, -z) for x, z in line], .006, "#ffffff", at=(.006, .004, .006), turn=(-90, 4, 0), r=.002), CLOTH, "#54232a"),
           on(cut_out([(x * 1.08, -z) for x, z in line], .006, "#ffffff", at=(0, .011, 0), turn=(-90, 0, 0), r=.0024), CLOTH, "#6d2f35")]
    for i in range(8):
        z = -.105 + i * .034
        out.append(on(cut_out([(-.024, 0), (.024, .016), (.024, .0195), (-.024, .0035)], .0008, "#ffffff", at=(0, .0145, z), turn=(-90, 0, 0)), CLOTH, "#c9a86a"))
    return out


def sandwich():
    """Half of one, cut from corner to corner: crusts, egg and cress."""
    wedge = [(-.055, -.030), (.055, -.030), (.050, -.022), (.004, .026), (-.004, .026), (-.050, -.022)]
    out = []
    for y, seed in ((.0015, 1), (.0245, 2)):
        slab = cut_out(wedge, .013, "#ecd9b0 r0.9", at=(0, y + .0065, 0), turn=(-90, 0, 0), r=.003)
        modify(slab, "SUBSURF", levels=1, subdivision_type="SIMPLE")
        rumple(slab, .0022, size=.018, seed=seed)
        # The long side is the cut. The other two have their crust.
        out.append(wear(slab, lambda p: 1 if abs(p.x) > .0465 - (.022 - p.z) * .958 or p.z < -.022 else 0, "#a8672e", 1))
    egg = cut_out([(x * .97, y * .95) for x, y in wedge], .009, "#ecd16a r0.55", at=(0, .0190, .0008), turn=(-90, 0, 0), r=.002)
    modify(egg, "SUBSURF", levels=2, subdivision_type="SIMPLE")
    rumple(egg, .006, size=.010, seed=4)
    out.append(egg)
    for i in range(22): # Cress, sticking out along the cut.
        x = -.047 + .094 * i / 21
        out.append(lathe([(0, .0012), (.0036, .0008), (.0028, 0), (0, 0)], ("#5f8a34 r0.7", "#7fa648 r0.7")[i % 2], at=(x, .0135 + (i * 7 % 5) * .0022, .0300 + (i * 3 % 4) * .0009), turn=(i * 47 % 80 - 40, i * 31, i * 23 % 70 - 35), sides=5))
    return out


def wrap():
    """The waxed paper it lies on, creased from being folded."""
    paper = sheet((.20, .20), "#efeadb r0.55", at=(0, .002, 0), parts=(14, 14))
    def crease(p):
        up = .0012 * abs(math.sin(p.x * 60 + p.z * 17)) + .0010 * abs(math.sin(p.z * 71 - p.x * 23))
        edge = max(abs(p.x), abs(p.z)) / .10
        return Vector((p.x, p.y + up + max(0, edge - .75) ** 2 * .16 * (.6 + .4 * math.sin(p.x * 40 + p.z * 90)), p.z))
    bend(paper, crease)
    return [sharpen(paper, 14)]


def glove(tone="#ffffff"):
    """A left hand's glove lying palm down, its fingers toward -Z."""
    solid = []
    def limb(a, b, ra, rb, flat=.62):
        for i in range(7):
            t = i / 6
            r = ra + (rb - ra) * t
            at = [a[n] + (b[n] - a[n]) * t for n in range(3)]
            kit.bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1, location=game(*at))
            one = kit.bpy.context.object
            one.scale = (r, r, r * flat)
            solid.append(one)
    lift = .0085
    for x, z, long, r in ((.0265, -.020, .046, .0082), (.0090, -.024, .054, .0086), (-.0085, -.022, .050, .0084), (-.0250, -.014, .038, .0074)):
        limb((x, lift, z), (x * 1.22, lift - .001, z - long), r * 1.08, r)
    for x in (-.018, 0, .018):
        limb((x, lift + .001, -.016), (x * .82, lift + .001, .045), .0155, .0150, .66)
    limb((.024, lift, .022), (.050, lift - .001, -.018), .0118, .0084, .75)
    for x in (-.016, 0, .016):
        limb((x, lift, .045), (x * 1.12, lift, .082), .0150, .0150, .60)
    kit.bpy.ops.object.select_all(action="DESELECT")
    for one in solid:
        one.select_set(True)
    kit.bpy.context.view_layer.objects.active = solid[0]
    kit.bpy.ops.object.join()
    whole = kit.bpy.context.object
    kit.bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    modify(whole, "REMESH", mode="VOXEL", voxel_size=.0022)
    modify(whole, "SMOOTH", factor=.5, iterations=4)
    rumple(whole, .0022, size=.016, seed=3)
    modify(whole, "DECIMATE", ratio=.075)
    whole.data.shade_smooth()
    on(whole, CLOTH, tone)
    # The mouth: a hem, and a dark opening.
    hem = [[(math.cos(math.tau * k / 14) * a, lift + math.sin(math.tau * k / 14) * b, z) for k in range(14)] for a, b, z in ((.033, .0092, .080), (.0355, .0112, .082), (.0355, .0112, .094), (.0325, .0085, .0945), (.0310, .0070, .082))]
    out = [whole, on(grid(hem, "#ffffff", closed=True, crease=50), CLOTH, tone)]
    out.append(cut_out([(math.cos(math.tau * k / 14) * .031, math.sin(math.tau * k / 14) * .007) for k in range(14)], .0006, "#181614 r0.95", at=(0, lift, .085)))
    for i in (-1, 0, 1): # Three lines of stitching on the back.
        out.append(tube([(i * .0125, lift + .0112, .030), (i * .0145, lift + .0108, 0), (i * .0165, lift + .0098, -.018)], .0009, "#d8d4c8 r0.9" if tone == "#ffffff" else "#4c1c22 r0.9", sides=4))
    return out


def spade():
    """A beach spade of blue plastic, its blade toward -Z."""
    tone = "#2f6f9a r0.35"
    rows = []
    for i in range(9):
        t = i / 8
        wide = .026 * (1 - .75 * max(0, t - .72) ** 1.3 / .28 ** 1.3)
        z = -.015 - .072 * t
        rows.append([(wide * x, .0015 + abs(x) ** 3 * .010 * (1 - t * .6) + math.sin(math.pi * t) * -.002 + up, z) for x, up in ((-1, .0018), (-.8, .0018), (-.4, .0018), (0, .0018), (.4, .0018), (.8, .0018), (1, .0018), (1, 0), (.8, 0), (.4, 0), (0, 0), (-.4, 0), (-.8, 0), (-1, 0))])
    out = [paint(grid(rows, "#ffffff", closed=True, crease=45), tone)]
    out.append(tube([(0, .003, -.045), (0, .008, -.012), (0, .009, .060)], .0052, tone, sides=8, smooth=3))
    out.append(tube([(0, .009, .058), (-.016, .009, .064), (-.017, .009, .084), (.017, .009, .084), (.016, .009, .064), (0, .009, .058)], .0042, tone, sides=8, smooth=3))
    return out


def clock():
    """An alarm clock on two feet, its face toward +Z and its middle at the origin. The case is white."""
    white = "#ffffff r0.35"
    out = [lathe([(0, -.022), (.034, -.022), (.050, -.016), (.0575, -.004), (.0585, .010), (.0585, .018), (.0555, .0225), (.0515, .0215), (.0505, .0190)], white, turn=(90, 0, 0), sides=32)]
    out.append(lathe([(0, .0192), (.0508, .0192)], "#f0ebda r0.6", turn=(90, 0, 0), sides=32))
    turn_out(out[-1])
    steel = "#b8b9b6 r0.25 m0.8"
    for side in (-1, 1):
        out.append(lathe([(0, .024), (.008, .0225), (.016, .017), (.0215, .008), (.0225, 0), (.0205, 0), (.0190, .007), (0, .019)], steel, at=(side * .0315, .0565, 0), turn=(0, 0, -side * 30), sides=16))
        out.append(lathe([(0, .003), (.003, .002), (.003, 0)], steel, at=(side * .0435, .0773, 0), turn=(0, 0, -side * 30), sides=8))
        out.append(tube([(side * .026, -.050, -.002), (side * .034, -.066, -.002)], .0034, steel, sides=8))
        out.append(lathe([(0, 0), (.0045, 0), (.0045, .003), (0, .004)], RUBBER, at=(side * .0345, -.0675, -.002), sides=8))
    out.append(tube([(0, .056, 0), (0, .082, 0)], .0016, steel, sides=6))
    out.append(tube([(-.007, .083, 0), (.007, .083, 0)], .0042, steel, sides=8))
    out.append(tube([(-.020, .078, -.014), (-.017, .098, -.014), (.017, .098, -.014), (.020, .078, -.014)], .0018, steel, sides=6, smooth=3))
    for x, y in ((-.018, .012), (.018, .012), (0, -.022)): # Keys behind.
        out.append(box((.016, .008, .003), (x, y, -.027), steel, r=.001, steps=1))
    return out


def turn_out(thing):
    """Turns a flat thing's faces toward +Z."""
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    spin = thing.matrix_world.to_3x3()
    kit.bmesh.ops.reverse_faces(flat, faces=[f for f in flat.faces if (spin @ f.normal).dot(game(0, 0, 1)) < 0])
    flat.to_mesh(thing.data)
    flat.free()


def bundle():
    """A bundle of cards with a rubber band, one meter tall, to be squashed to its height."""
    out = []
    for i in range(9):
        out.append(box((.170 - (i * 5 % 3) * .0012, .108, .082 - (i * 3 % 4) * .0008), ((i * 7 % 5 - 2) * .0009, i / 9, (i * 11 % 5 - 2) * .0006), ("#e9e4d4 r0.85", "#ded8c6 r0.85")[i % 2]))
    out.append(box((.1722, 1.012, .0062), (0, -.004, 0), "#b8643a r0.7", r=0))
    return out


def coat():
    """Folded in three with its collar and buttons up. 0.3 by 0.36."""
    tone, dark = "#3d4652", "#2f3742"
    out = [soft((.290, .022, .352), (0, 0, 0), dark, r=.009, seed=5), soft((.300, .024, .360), (0, .018, 0), tone, r=.011, seed=6, dent=.007)]
    top = .043
    # One front laid over the other, and its edge.
    out.append(soft((.150, .009, .345), (.058, top - .006, .004), tone, r=.004, seed=7, dent=.004))
    collar = []
    for i in range(11):
        a = math.pi * i / 10
        collar.append([(math.cos(a) * .072, top - .003, -.105 - math.sin(a) * .045), (math.cos(a) * .070, top + .015, -.108 - math.sin(a) * .044), (math.cos(a) * .082, top + .014, -.107 - math.sin(a) * .058), (math.cos(a) * .100, top + .001, -.100 - math.sin(a) * .066)])
    out.append(on(grid(collar, "#ffffff", crease=65), CLOTH, "#465060"))
    for side in (-1, 1):
        lapel = [(.004, -.150), (.012, -.030), (.066, .034), (.100, .050), (.092, .012), (.074, .020)]
        out.append(on(cut_out([(side * x, y) for x, y in lapel], .005, "#ffffff", at=(.0, top + .004, -.070), turn=(-90, 0, 0), r=.0018), CLOTH, "#465060"))
    out.append(on(cut_out([(-.058, -.0), (0, -.052), (.058, 0), (.050, .036), (-.050, .036)], .002, "#ffffff", at=(0, top - .001, -.105), turn=(-90, 0, 0)), CLOTH, "#7d2f36")) # Lining at the neck.
    sleeve = soft((.074, .019, .300), (-.095, top - .006, .030), "#434d5a", r=.008, seed=8, turn=(0, 7, 0), dent=.008)
    out.append(sleeve)
    for i in range(3):
        out.append(lathe([(0, .0018), (.0045, .0014), (.0085, .0036), (.0098, .0020), (.0098, 0)], "#16181b r0.35", at=(-.004, top + .0035, .020 + i * .062), sides=14))
    return out


def brush():
    """A toothbrush, bristles up toward -Z."""
    tone = "#4f9aa0 r0.35"
    rows = []
    for i in range(15):
        t = i / 14
        z = .085 - .17 * t
        wide = .0055 if t < .5 else .0055 - .0025 * min(1, (t - .5) / .16) if t < .7 else .003 + .0028 * min(1, (t - .7) / .08)
        if i in (0, 14):
            wide *= .6
        up = .004 + .003 * math.sin(t * math.pi) + (.0015 if t > .75 else 0)
        rows.append([(math.cos(a) * wide, up + math.sin(a) * .0026, z) for a in [math.tau * k / 10 for k in range(10)]])
    out = [paint(grid(rows, "#ffffff", closed=True, crease=80), tone)]
    for i in range(7):
        for x in (-.0032, 0, .0032):
            splay = 14 * (x / .0032) + (i * 5 % 7 - 3) * 2.5
            out.append(box((.0025, .0115, .0030), (x, .0068, -.050 - i * .0046), ("#f2f0ea r0.8", "#dfe7ea r0.8")[i % 2], turn=((i * 3 % 5 - 2) * 4, 0, -splay)))
    return out


def pillow():
    """A neck pillow: a stuffed horseshoe with a welt around it and a label."""
    rows, welt = [], []
    for i in range(25):
        a = math.radians(-232 + 284 * i / 24)
        end = min(i, 24 - i)
        fat = .046 * (math.sqrt(1 - (1 - min(1, (end + .15) / 3.2)) ** 2) if end < 3 else 1) * (1 + .05 * math.cos(a * 2))
        mid = Vector((math.cos(a) * .090, 0, math.sin(a) * .090))
        out = Vector((math.cos(a), 0, math.sin(a)))
        rows.append([tuple(mid + out * math.cos(b) * fat + Vector((0, .048 + math.sin(b) * fat * .92, 0))) for b in [math.tau * k / 14 for k in range(14)]])
        welt.append(tuple(mid + out * (fat + .0012) + Vector((0, .048, 0))))
    skin = grid(rows, "#ffffff", closed=True, crease=100)
    rumple(skin, .006, size=.035, seed=2)
    out = [on(skin, CLOTH, "#4b5a78"), on(tube(welt, .0026, "#ffffff", sides=5), CLOTH, "#34405a")]
    for end in (rows[0], rows[-1]):
        cap = kit.bpy.data.meshes.new("cap")
        cap.from_pydata([game(*p) for p in end], [], [tuple(range(14))])
        out.append(on(kit._add("cap", cap, "#ffffff"), CLOTH, "#4b5a78"))
        away = Vector((0, .048, 0))
        turn_far(out[-1], away)
    out.append(box((.022, .001, .014), (0, .0905, -.094), "#ece6d2 r0.8", turn=(0, 0, 0)))
    return out


def turn_far(thing, at):
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    away = game(*at)
    kit.bmesh.ops.reverse_faces(flat, faces=[f for f in flat.faces if (f.calc_center_median() - away).dot(f.normal) < 0])
    flat.to_mesh(thing.data)
    flat.free()


def plug():
    """A foam ear plug, standing."""
    return [lathe([(0, 0), (.0058, 0), (.0066, .0015), (.0064, .014), (.0050, .023), (.0026, .0262), (0, .0268)], "#e8b23c r0.95", sides=12)]


def socks():
    """A pair of knitted socks folded over each other, the toes toward +X."""
    def one(y, tone, seed):
        rows = []
        line = [((0, -.092), .031), ((0, -.060), .031), ((0, -.020), .031), ((.003, .022), .034), ((.016, .048), .036), ((.045, .058), .031), ((.072, .058), .030), ((.090, .057), .025), ((.099, .056), .012)]
        for i, ((x, z), wide) in enumerate(line):
            a, b = line[max(0, i - 1)][0], line[min(len(line) - 1, i + 1)][0]
            way = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            across = Vector((-way.y, way.x))
            rows.append([(x + across.x * math.cos(t) * wide, y + .0065 + math.sin(t) * .0065 * (1.25 if i < 2 else 1), z + across.y * math.cos(t) * wide) for t in [math.tau * k / 12 for k in range(12)]])
        skin = on(grid(rows, "#ffffff", closed=True, crease=100), CLOTH, tone)
        rumple(skin, .0035, size=.03, seed=seed)
        wear(skin, lambda p: 1 if p.z < -.066 or p.x > .082 or (p.z > .062 and p.x < .02) else 0, "#d9d2bd", 1)
        return [skin, cut_out([(math.cos(math.tau * k / 12) * .029, math.sin(math.tau * k / 12) * .006) for k in range(12)], .0006, "#1c1416 r0.95", at=(0, y + .0065, -.0915))]
    return one(0, "#7c2f3a", 1) + one(.0115, "#7c2f3a", 2)


def can():
    """An aerosol can with a printed band and a white cap."""
    steel = "#c9ced0 r0.25 m0.8"
    out = [lathe([(0, .001), (.028, 0), (.0325, .0015), (.0330, .004), (.0318, .006), (.0318, .098), (.0330, .100), (.0325, .1025), (.026, .110), (.020, .1125), (0, .1125)], steel, sides=24),
           lathe([(.0320, .010), (.0321, .0102), (.0321, .0938), (.0320, .094)], "#2c6f78 r0.4", sides=24), lathe([(.0322, .062), (.0323, .0622), (.0323, .0838), (.0322, .084)], "#ece6d2 r0.5", sides=24)]
    out.append(lathe([(.0190, .110), (.0190, .121), (.0165, .1235), (.011, .1235), (.010, .1190), (0, .1190)], "#ece6d2 r0.5", sides=20))
    out.append(lathe([(0, .1255), (.0062, .1250), (.0068, .118)], "#ece6d2 r0.5", sides=12))
    out.append(box((.034, .003, .0008), (0, .0715, .0320), "#2c6f78 r0.4"))
    out.append(box((.024, .003, .0008), (0, .0780, .0320), "#2c6f78 r0.4"))
    return out


def cup():
    """A paper cup of coffee with a rolled lip and a sleeve."""
    out = [lathe([(0, .004), (.0245, .004), (.0250, 0), (.0262, 0), (.0350, .0895), (.0368, .0905), (.0372, .0922), (.0360, .0938), (.0342, .0925), (.0335, .080), (.0332, .0795)], "#e9e4d4 r0.7", sides=28)]
    out.append(lathe([(.0289, .026), (.0302, .0262), (.0338, .0640), (.0326, .0642)], "#a9835a r0.9", sides=28))
    out.append(lathe([(0, .0795), (.0333, .0795)], "#2a1a10 r0.15", sides=28))
    turn_far(out[-1], (0, -1, 0))
    return out


def umbrella():
    """Rolled up and strapped, its crook at +Z."""
    rows = []
    for i in range(12):
        t = i / 11
        r = .0065 + .0165 * math.sin(math.pi * min(1, t * 1.12) ** .7) ** .8 if i else .005
        rows.append([(math.cos(a) * r * (1 + .16 * math.cos(a * 8)), .026 + math.sin(a) * r * (1 + .16 * math.cos(a * 8)), -.30 + .42 * t) for a in [math.tau * k / 32 + t * 1.4 for k in range(32)]])
    out = [on(grid(rows, "#ffffff", closed=True, crease=70), CLOTH, "#23384a")]
    out.append(tube([(0, .026, -.335), (0, .026, .16)], .0042, "#b8b9b6 r0.25 m0.8", sides=8))
    out.append(tube([(0, .026, .14), (0, .026, .215), (.004, .026, .243), (.026, .026, .256), (.048, .026, .243), (.050, .026, .218)], .0088, "#5a3418 r0.35", sides=10, smooth=4))
    out.append(lathe([(.0075, 0), (.0100, .002), (.0100, .012), (.0085, .014)], "#b9985a r0.25 m0.8", at=(0, .026, .134), turn=(90, 0, 0), sides=14))
    out.append(on(lathe([(.0218, 0), (.0230, .001), (.0230, .012), (.0218, .013)], "#ffffff", at=(0, .026, -.055), turn=(90, 0, 0), sides=20), CLOTH, "#1a2a38"))
    return out


def watch():
    """A wristwatch lying on its strap, its face up."""
    strap = []
    for i in range(23):
        a = math.radians(-248 + 316 * i / 22)
        r = .0335
        wide = .0085 + .0015 * abs(math.sin(a))
        strap.append([(x, .034 + math.sin(a) * (r + h) * .92, math.cos(a) * (r + h)) for x, h in ((-wide, 0), (-wide, .0022), (0, .0032), (wide, .0022), (wide, 0))])
    out = [on(grid(strap, "#ffffff", closed=True, crease=50), "airport_grain", "#3a2618")]
    gold = "#b9985a r0.25 m0.8"
    out.append(lathe([(0, 0), (.0165, 0), (.0190, .002), (.0195, .006), (.0182, .0085), (.0165, .0095), (.0160, .0088)], gold, at=(0, .0655, 0), sides=28))
    out.append(lathe([(0, .0086), (.0163, .0086)], "#f0ebda r0.4", at=(0, .0655, 0), sides=28))
    turn_far(out[-1], (0, -1, 0))
    for x in (-1, 1):
        for z in (-1, 1):
            out.append(box((.0032, .004, .011), (x * .0095, .0665, z * .0195), gold, r=.001, turn=(z * 22, 0, 0), steps=1))
    out.append(lathe([(0, .005), (.0026, .005), (.003, .003), (.003, 0)], gold, at=(.0192, .0705, 0), turn=(0, 0, -90), sides=10))
    top = .0655 + .0089
    for hour in range(12):
        a = math.tau * hour / 12
        out.append(box((.0009, .0002, .0028), (math.sin(a) * .0135, top, -math.cos(a) * .0135), "#1c1c1c r0.5", turn=(0, -math.degrees(a), 0)))
    for long, wide, a in ((.0075, .0014, 110), (.0115, .0010, 240)): # Twenty to four.
        r = math.radians(a)
        out.append(box((wide, .0002, long), (math.sin(r) * long / 2, top + .0003, -math.cos(r) * long / 2), "#1c1c1c r0.5", turn=(0, -a, 0)))
    out.append(box((.012, .0025, .014), (0, .0005, .002), gold, r=.001, steps=1))
    return out


def parcel():
    """Brown paper, string and a label."""
    paper = panel((.12, .08, .12), (0, 0, 0), "airport_card", "#a9835a", r=.003, steps=2)
    out = [paper]
    for side in (-1, 1): # The folded ends.
        out.append(on(cut_out([(-.052, 0), (.052, 0), (.012, .036), (-.012, .036)], .0012, "#ffffff", at=(0, .003, side * .0603), r=0), "airport_card", "#96724c"))
    for turn in (0, 90):
        out.append(tube([(-.0612, 0, 0), (-.0612, .0812, 0), (.0612, .0812, 0), (.0612, 0, 0)], .0011, "#e2d6b4 r0.9", sides=5))
        out[-1].matrix_world = turned(0, turn, 0) @ out[-1].matrix_world
    for a in (40, 140, 250, 320):
        r = math.radians(a)
        out.append(tube([(0, .082, 0), (math.cos(r) * .010, .087, math.sin(r) * .010), (math.cos(r) * .019, .0825, math.sin(r) * .019)], .0010, "#e2d6b4 r0.9", sides=4, smooth=2))
    out.append(box((.066, .0008, .038), (.018, .0803, .034), "#ece6d2 r0.8", turn=(0, 4, 0)))
    return out


THINGS = {"shirt": shirt, "tie": tie, "sandwich": sandwich, "wrap": wrap, "glove": glove, "spade": spade, "clock": clock, "bundle": bundle, "coat": coat, "brush": brush, "pillow": pillow,
          "plug": plug, "socks": socks, "can": can, "cup": cup, "umbrella": umbrella, "watch": watch, "parcel": parcel}

start()
nodes, shown = {}, []
only = [a for a in sys.argv[2:]]
for i, (name, make) in enumerate(THINGS.items()):
    whole = make()
    if name not in ("bundle",):
        shade(whole, reach=.02, strength=.5, rays=8)
    whole = join(whole)
    whole.data.transform(whole.matrix_world)
    size = .1 if name == "bundle" else 1
    whole.matrix_world = Matrix.Translation(game((i % 6 - 2.5) * .33, .07 if name == "clock" else 0, (i // 6 - 1) * .40)) @ Matrix.Diagonal((1, 1, .05 if name == "bundle" else 1, 1))
    shown.append(whole)
    nodes[name] = [whole]
if sys.argv[1:]:
    seen(sys.argv[1], at=(0, 1.25, 1.25), to=(0, .02, .05), size=(1500, 950), zoom=32)
for thing in shown:
    thing.matrix_world = Matrix.Identity(4)
export("art/models/airport_contents/contents.glb", nodes)
