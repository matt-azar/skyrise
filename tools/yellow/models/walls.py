"""What hangs on the walls of the thirteenth floor, its doors, and the lights in its ceiling."""
from parts import *

IVORY = "#d9cfa8 r0.45"
PALE = "#ece4c8 r0.45"
DARK = "#1d1a14 r0.45"
NICKEL = "#8d8a7c r0.4 m0.6"
BRASS = "#a08a50 r0.3 m0.8"
FRAME = "#8b8472 r0.35 m0.7"


def switch_plate():
    made = [pressed((.074, .118), [(0, 0), (0, .0018), (.0015, .0042), (.004, .0060), (.007, .0066)], IVORY, r=.006)]
    made.append(pressed((.0125, .0262), [(0, .0066), (-.0009, .0068), (-.0006, .0078), (.0004, .0078), (.0012, .004)], PALE, r=.0015, steps=1, open_back=True))
    for side in (-1, 1):
        made += screw((0, side * .030, .0065), slot=20 * side + 70, size=.0031)
    return shade(made, reach=.012, strength=.45, rays=12)


def toggle():
    """The lever, around its own pivot. It points straight out."""
    body = pressed((.0098, .0125), [(-.0004, -.003), (-.0002, .002), (.0006, .013), (.0012, .0165), (.0026, .0175)], PALE, r=.002, steps=2)
    return [body]


def outlet():
    made = [pressed((.072, .116), [(0, 0), (0, .0016), (.0015, .0040), (.004, .0058), (.007, .0063)], IVORY, r=.006)]
    for end in (-1, 1):
        y = end * .0195
        # A round face cut flat above and below.
        outline = [(max(-.0172, min(.0172, .0172 * math.cos(a))), max(-.0140, min(.0140, .0172 * math.sin(a)))) for a in [math.tau * i / 28 for i in range(28)]]
        made.append(cut_out(outline, .0038, PALE, (0, y, .0066), r=.0006))
        made.append(box((.0024, .0088, .0004), (-.0064, y - .0012, .0084), DARK))
        made.append(box((.0024, .0072, .0004), (.0064, y - .0004, .0084), DARK))
        made.append(cut_out([(.0025 * math.cos(math.pi * i / 6), -.0025 * math.sin(math.pi * i / 6)) for i in range(7)] + [(-.0025, .0012), (.0025, .0012)], .0004, DARK, (0, y - .0068, .0085)))
    made += screw((0, 0, .0062), slot=35, size=.0031)
    return shade(made, reach=.010, strength=.45, rays=12)


def thermostat():
    made = [facing([(0, 0), (.0525, 0), (.0525, .003), (.051, .0055), (.0475, .0075), (.0465, .0085), (0, .0085)], "#b8ab7c r0.5", sides=40)]
    made.append(facing([(.0462, .008), (.0466, .012), (.046, .0195), (.0445, .0218), (.0375, .0222), (.0372, .0216), (.0372, .0205), (0, .0205)], "#d6c48c r0.35 m0.3", sides=40))
    made.append(facing([(.0372, .0204), (.0372, .0224), (0, .0224)], "#efe8cc r0.6", sides=40))
    return shade(made, reach=.012, strength=.4, rays=12)


def thermostat_ring():
    """The part that turns: a knurled ring with a pointer at its top."""
    n, dots, faces = 72, [], []
    shape = [(.0405, .0010), (.0405, .0040), (.0420, .0055), (.0455, .0055), (.0475, .0035), (.0478, -.0080), (.0470, -.0095)]
    for i in range(n):
        a = math.tau * i / n
        for k, (radius, high) in enumerate(shape):
            out = radius + (.0005 if i % 2 and k in (4, 5) else 0)
            dots.append((out * math.sin(a), out * math.cos(a), high))
    k = len(shape)
    for i in range(n):
        faces += [(i * k + j, i * k + j + 1, ((i + 1) % n) * k + j + 1, ((i + 1) % n) * k + j) for j in range(k - 1)]
    ring = mesh_of(dots, faces, "#c9ae62 r0.35 m0.3", crease=50)
    mark = cut_out([(-.0022, .0462), (.0022, .0462), (0, .0398)], .0008, DARK, (0, 0, .0057))
    return [ring, mark]


def clock():
    made = [facing([(0, 0), (.150, 0), (.158, .006), (.1635, .016), (.1640, .024), (.1615, .032), (.1560, .0365), (.1500, .0365), (.1480, .0340), (.1470, .0215), (0, .0215)], "#2a2823 r0.4", sides=56)]
    made.append(facing([(.1475, .0212), (.1475, .0222), (0, .0222)], "#efe8cf r0.8", sides=56))
    for i in range(60):
        turn = math.tau * i / 60
        wide, long = (.0028, .011) if i % 5 == 0 else (.0011, .006)
        out = .1405 - long / 2
        made.append(box((wide, long, .0003), (0, -long / 2, 0), "#2a2418 r0.8"))
        made[-1].matrix_world = Matrix.Translation(game(math.sin(turn) * out, math.cos(turn) * out, .0222)) @ turned(0, 0, -math.degrees(turn))
    bpy.context.view_layer.update()
    return shade(made[:2], reach=.03, strength=.5, rays=16) + made[2:]


def clock_hand(long, wide, tail, finish, tip=.35):
    outline = [(-wide * .55, -tail), (wide * .55, -tail), (wide * .62, 0), (wide / 2, long * .5), (wide * tip, long), (-wide * tip, long), (-wide / 2, long * .5), (-wide * .62, 0)]
    return [cut_out(outline, .0012, finish), facing([(wide * .9, -.0006), (wide * .9, .0016), (0, .0018)], finish, sides=12)]


def exit_sign():
    """The housing: a frame with a face let into each side, and the canopy it hangs from."""
    case = "#d8cfae r0.5"
    made = [casing(.386, .166, [(0, -.022), (.004, -.026), (.012, -.027), (.017, -.023), (.0175, -.018), (.0175, .018), (.017, .023), (.012, .027), (.004, .026), (0, .022)], case, closed=True, crease=40)]
    for side in (0, 180):
        made.append(pressed((.390, .170), [(0, .0205), (.001, .0215)], "#f0e8cc r0.5", turn=(0, side, 0), r=.002, steps=1, open_back=True))
    made.append(lathe([(.0085, 0), (.0085, .135), (.022, .137), (.052, .142), (.056, .147), (.056, .150), (0, .150)], case, (0, .100, 0), sides=24))
    made.append(lathe([(.014, 0), (.014, .006), (.0085, .010)], case, (0, .1005, 0), sides=16))
    for x in (-.17, .17):
        made += screw((x, -.0905, .0268), case, .0028, 40)
    return shade(made, reach=.04, strength=.45, rays=16)


def picture_frame():
    """For a sheet of 0.72 by 0.48 m, with its mat."""
    wood = casing(.800, .560, [(0, 0), (.040, 0), (.0405, .012), (.038, .022), (.032, .027), (.022, .028), (.014, .0245), (.011, .0205), (.006, .0195), (.0015, .0180), (0, .0165)], "yellow_oak", closed=True, crease=30)
    lip = casing(.798, .558, [(0, .010), (.003, .010), (.003, .0178), (0, .0170)], "#a08a50 r0.3 m0.8", closed=True, crease=30)
    mat = casing(.720, .480, [(0, .0112), (.0025, .0134), (.042, .0134), (.042, .008), (0, .008)], "#ece4c8 r0.9", closed=True, crease=20)
    return shade([wood, lip, mat], reach=.02, strength=.45, rays=16)


def suite_plate():
    made = [pressed((.19, .10), [(0, 0), (0, .0030), (.0035, .0066), (.0040, .0072), (.0060, .0072), (.0065, .0068)], "#3f3524 r0.5", r=.008, crease=25)]
    for x in (-.083, .083):
        made += screw((x, 0, .0067), BRASS, .0030, x * 400)
    return shade(made, reach=.012, strength=.35, rays=10)


def door_plate():
    return shade([pressed((.16, .05), [(0, 0), (0, .0018), (.002, .0036)], "#3a3226 r0.5", r=.003)] + sum([screw((x, 0, .0035), BRASS, .0026, x * 700) for x in (-.071, .071)], []), reach=.01, strength=.3, rays=8)


def grille():
    """A return air grille, 0.6 by 0.35, its blades sloping down and out."""
    made = [casing(.536, .286, [(0, .001), (.032, 0), (.032, .003), (.030, .0055), (.026, .0068), (.005, .0085), (.001, .0085), (0, .0070)], "yellow_trim", (0, .175, 0), closed=True, crease=30)]
    made.append(box((.536, .286, .001), (0, .032, .0008), "#15130e r0.9"))
    for i in range(14):
        y = .175 - .143 + .012 + i * .0202
        blade = [(.0015, .0085), (.0052, .0062), (.0088, .0008), (.0092, -.0032), (.0080, -.0032), (.0076, .0004), (.0044, .0050), (.0010, .0070)]
        dots = [(x, y + h, z) for x in (-.268, .268) for z, h in blade]
        n = len(blade)
        made.append(mesh_of(dots, [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)], "yellow_trim", crease=50))
    for x in (-.09, .09):
        made.append(box((.003, .286, .005), (x, .032, .0015), "yellow_trim"))
    for x in (-.284, .284):
        for y in (.05, .30):
            made += screw((x, y, .0062), "#8d8a7c r0.9", .0036, x * 100 + y * 300)
    return shade(made, reach=.02, strength=.7, rays=16)


# --- Doors

def knob():
    """On the face of a door, with the button of its lock."""
    made = [facing([(0, 0), (.0325, 0), (.0325, .0015), (.0310, .0040), (.0265, .0060), (.0255, .0072), (.0180, .0090), (.0140, .0110), (.0118, .0150), (.0112, .0230), (.0125, .0275), (.0185, .0305),
                    (.0245, .0350), (.0275, .0410), (.0278, .0470), (.0262, .0530), (.0225, .0572), (.0180, .0592), (.0165, .0588), (.0155, .0578), (.0065, .0578)], BRASS, sides=32, crease=40)]
    made.append(facing([(.0065, .0576), (.0062, .0600), (.0050, .0606), (0, .0606)], BRASS, sides=14))
    made.append(box((.0070, .0010, .0004), (0, -.0005, .0605), "#1d1a14 r0.3 m0.8"))
    # Hands have worn the lacquer off its rim.
    for one in made[:1]:
        tint(one, lambda at, c: c * (1 + .16 * math.exp(-((math.hypot(at.x, at.y) - .026) / .004) ** 2) * (1 if at.z > .035 else 0)))
    return shade(made, reach=.02, strength=.55, rays=20)


def hinge():
    """A butt hinge at the corner of door and frame, its pin upright along x = 0, z = 0."""
    made = []
    for i in range(5):
        made.append(lathe([(0, 0), (.0056, 0), (.0062, .0008), (.0062, .0192), (.0056, .0200), (0, .0200)], BRASS, (0, -.05 + i * .02, 0), sides=12))
    for end in (-1, 1):
        made.append(lathe([(.0050, 0), (.0066, .0008), (.0066, .0024), (.0040, .0050), (0, .0056)], BRASS, (0, end * .05, 0), (0 if end > 0 else 180, 0, 0), sides=12))
    made.append(box((.026, .099, .0016), (.0125, -.0495, -.0062), BRASS)) # Its leaves, seen at the edges.
    made.append(box((.018, .099, .0016), (-.010, -.0495, -.0062), BRASS))
    return shade(made, reach=.01, strength=.5, rays=12)


def latch():
    """The plate and bolt in the edge of a door that closes to the right: it faces +x."""
    made = [pressed((.025, .058), [(0, 0), (0, .0010), (.0005, .0014)], BRASS, turn=(0, 90, 0), r=.004)]
    made.append(cut_out([(-.0065, 0), (.0065, 0), (.0065, .004), (-.002, .0105), (-.0065, .0105)], .016, BRASS, (.001, 0, 0), (0, 0, -90), r=.0008))
    made += [t for y in (-.022, .022) for t in screw((0, 0, 0), BRASS, .003, 30)]
    for i, y in enumerate((-.022, -.022, .022, .022)):
        made[2 + i].matrix_world = Matrix.Translation(game(.0014, y, 0)) @ turned(0, 90, 0) @ made[2 + i].matrix_world
    bpy.context.view_layer.update()
    return shade(made, reach=.01, strength=.4, rays=10)


def door_frame(width, height, stop):
    """A pressed steel frame round a wall 0.2 thick. `stop` is where the strip that the door closes against ends, toward the front."""
    trim = "yellow_trim"
    loop = [(0, stop), (-.013, stop - .002), (-.013, stop - .036), (0, stop - .038), (0, -.114), (.003, -.119), (.008, -.120), (.040, -.120), (.046, -.119), (.050, -.114), (.050, -.099), (.050, .099),
            (.050, .114), (.046, .119), (.040, .120), (.008, .120), (.003, .119), (0, .114)]
    made = [casing(width, height, loop, trim, crease=28)]
    # The strike plate on the right, and rubber bumpers above it.
    z = stop + .0235
    made.append(box((.0012, .07, .030), (width / 2 - .0008, .965, z), BRASS))
    made.append(box((.0014, .026, .014), (width / 2 - .0009, .987, z), DARK))
    for y in (.35, 1.75):
        made.append(lathe([(.0045, 0), (.0045, .002), (.003, .0035), (0, .004)], "#5a4a38 r0.9", (width / 2 + .006, y, stop - .0025), (90, 0, 0), sides=10))
    return shade(made, reach=.03, strength=.4, rays=12)


# --- The other elevator

def lift():
    steel = "yellow_steel"
    made = [casing(1.2, 2.15, [(0, .002), (.099, .002), (.099, .062), (.097, .068), (.091, .071), (.014, .071), (.006, .069), (.001, .062)], FRAME, crease=28)]
    made.append(box((1.2, 2.15, .006), (0, 0, .004), "#15130e r0.9"))
    for side in (-1, 1): # Each door has a rolled edge and a rubber nose where they meet.
        made.append(pressed((.592, 2.142), [(0, .0075), (0, .026), (.002, .0295), (.006, .0305)], steel, (side * .2995, 1.079, 0), r=.004, steps=1))
    made.append(box((.0066, 2.14, .022), (0, .008, .013), "#15130e r0.9"))
    for x in (-.0021, .0021):
        made.append(box((.0032, 2.14, .024), (x, .008, .0145), "#26231d r0.9"))
    sill = [(.002, 0), (.092, 0), (.095, .003), (.092, .0055)]
    for i in range(6):
        z = .086 - i * .009
        sill += [(z, .0055), (z - .001, .0035), (z - .004, .0035), (z - .005, .0055)]
    sill += [(.002, .0055)]
    dots = [(x, h, z) for x in (-.6, .6) for z, h in sill]
    n = len(sill)
    made.append(mesh_of(dots, [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))], "#6c685c r0.35 m0.7", crease=20))
    return shade(made, reach=.06, strength=.55, rays=16)


def call_plate():
    steel = "yellow_steel"
    made = [pressed((.09, .15), [(0, 0), (0, .0025), (.002, .0045), (.004, .0050)], steel, r=.006)]
    made.append(facing([(.0265, .0045), (.0265, .0085), (.0250, .0098), (.0222, .0098), (.0215, .0085), (.0215, .0050)], FRAME, sides=28))
    for y in (-.063, .063):
        made += screw((0, y, .0048), NICKEL, .0032, y * 900)
    return shade(made, reach=.015, strength=.5, rays=12)


def call_button():
    return [facing([(.0205, 0), (.0205, .0065), (.0190, .0082), (.0120, .0088), (0, .0090)], "yellow_paper", sides=28)]


# --- The ceiling

def troffer():
    """A light for the ceiling's grid of 0.6 m, seen from below. Its top is at 0. The lens is black in the points' color, so the shader can tell."""
    paint_ = "yellow_troffer"
    frame = casing(1.140, .540, [(0, -.004), (.0005, -.0125), (.003, -.0150), (.020, -.0165), (.0245, -.0160), (.0265, -.0130), (.0275, -.0125), (.0285, 0)], paint_, closed=True, crease=30)
    frame.data.transform(turned(90, 0, 0).to_4x4())
    made = [frame]
    for x in (-.42, .42): # The latches along one side, and hinges along the other.
        made.append(box((.026, .0022, .011), (x, -.0182, .2835), paint_, r=.0008, steps=1))
        made.append(lathe([(0, 0), (.0028, 0), (.0028, .020), (0, .020)], paint_, (x - .01, -.0165, -.2915), (0, 0, -90), sides=8))
    shade(made, reach=.02, strength=.45, rays=16)
    lens = mesh_of([(-.571, -.0078, -.271), (.571, -.0078, -.271), (.571, -.0078, .271), (-.571, -.0078, .271)], [(0, 1, 2, 3)], paint_)
    for face in lens.data.polygons:
        if face.normal.z > 0:
            face.flip()
    tint(lens, lambda at, c: (0, 0, 0))
    return made + [lens]


# --- The telephone

BODY = "#c9bd90 r0.35"


def phone():
    made = [pressed((.2, .29), [(0, 0), (0, .020), (.002, .032), (.006, .040), (.012, .0445), (.018, .046)], BODY, r=.020, steps=5)]
    # The bed of the handset: two wells and a hook.
    made.append(pressed((.056, .245), [(0, .0455), (-.0012, .0475), (.001, .0482), (.003, .0470), (.005, .040)], BODY, (-.062, 0, 0), r=.014, steps=4, open_back=True))
    for y in (.082, -.082):
        made.append(pressed((.050, .056), [(0, .044), (.001, .0478), (.004, .0478), (.010, .0420)], "#b5a97c r0.35", (-.062, y, 0), r=.016, steps=3, open_back=True))
    hook = [(-.0085, 0), (.0085, 0), (.0085, .010), (.0055, .0145), (-.0055, .0145), (-.0085, .010)]
    made.append(cut_out(hook, .014, BODY, (-.062, .108, .0535), (90, 0, 0), r=.0015))
    # A window for the number, and the plate the keys stand on.
    made.append(pressed((.094, .054), [(0, .0455), (0, .0470), (.0015, .0482), (.004, .0482), (.006, .0462)], BODY, (.035, .105, 0), r=.006, open_back=True))
    made.append(pressed((.082, .042), [(0, .0463), (.0005, .0467)], "#4a4536 r0.35", (.035, .105, 0), r=.003, open_back=True))
    made.append(pressed((.098, .118), [(0, .0455), (.0008, .0474), (.002, .0480)], "#b5a97c r0.35", (.035, .0045, 0), r=.006, open_back=True))
    for i in range(12):
        x, y = .005 + (i % 3) * .03, .045 - (i // 3) * .027
        made.append(pressed((.0215, .0185), [(0, .0475), (.0003, .0525), (.0012, .0550), (.0030, .0560), (.0055, .0557)], "#efe8cf r0.35", (x, y, 0), r=.004, steps=2, open_back=True))
    for i in range(3): # Slots for the ringer.
        made.append(box((.040, .0022, .0006), (.035, -.093 - i * .0065, .0460), DARK.replace("r0.45", "r0.35")))
    made.append(facing([(.0065, .02), (.0065, .026), (.0045, .028), (0, .028)], BODY, (-.062, -.150, -.004), sides=10))
    made.append(box((.012, .014, .012), (-.062, -.155, .012), BODY, r=.002, steps=1))
    return shade(made, reach=.03, strength=.55, rays=20)


def handset():
    """Around its middle, its back toward the front."""
    rows, dots, faces = [], [], []
    # Along its length: height, width, thickness, and how far it stands out.
    along = [(-.1045, .012, .006, .004), (-.1020, .030, .016, .002), (-.0960, .0410, .0255, 0), (-.0850, .0455, .0300, 0), (-.0700, .0450, .0290, .0005), (-.0600, .0400, .0240, .0040), (-.0500, .0340, .0190, .0085),
             (-.0350, .0310, .0170, .0120), (0, .0300, .0165, .0140)]
    along += [(-y, w, t, z) for y, w, t, z in reversed(along[:-1])]
    n = 16
    for y, w, t, z in along:
        rows.append(range(len(dots), len(dots) + n))
        for i in range(n):
            a = math.tau * (i + .5) / n
            c, s = math.cos(a), math.sin(a)
            dots.append((w / 2 * math.copysign(abs(c) ** .55, c), y, z + t / 2 * math.copysign(abs(s) ** .65, s)))
    for low, high in zip(rows, rows[1:]):
        faces += [(low[i], low[(i + 1) % n], high[(i + 1) % n], high[i]) for i in range(n)]
    faces += [tuple(reversed(rows[0])), tuple(rows[-1])]
    made = [mesh_of(dots, faces, BODY, crease=60)]
    made.append(lathe([(.005, 0), (.0055, .012), (.004, .016), (0, .016)], BODY, (0, -.118, .004), sides=10))
    for y in (-.080, .080):
        made.append(facing([(.0175, -.012), (.0175, -.0165), (.0165, -.0172), (0, -.0172)], "#b5a97c r0.35", (0, y, 0), sides=20))
    return shade(made, reach=.03, strength=.4, rays=16)


def phone_cord(start, sway):
    """A coil that hangs from the end of the handset and comes back to the body."""
    start, end = Vector(start), Vector((-.062, -.158, .018))
    def middle(t):
        return start.lerp(end, t) + Vector((-sway * math.sin(math.pi * t), -.30 * math.sin(math.pi * t) ** .8, .012 * math.sin(math.pi * t)))
    coils, steps, path = 74, 6, []
    for i in range(coils * steps + 1):
        t = i / (coils * steps)
        at, ahead = middle(t), middle(min(1, t + .002)) - middle(max(0, t - .002))
        ahead.normalize()
        side = ahead.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(ahead)
        radius = .0052 * min(1, t * 30, (1 - t) * 30)
        a = math.tau * i / steps
        path.append(tuple(at + side * radius * math.cos(a) + up * radius * math.sin(a)))
    return [tube(path, .0015, "#b9ad80 r0.35", sides=4, caps=False)]


def phone_card():
    """The card of extensions in its holder."""
    card = pressed((.170, .250), [(0, .0012), (.0002, .0026)], "#f0ead2 r0.9", (.24, .125 - .125, 0), r=.001, steps=1)
    holder = casing(.162, .242, [(0, .0024), (.0005, .0040), (.0070, .0040), (.0080, .0030), (.0080, 0), (0, 0)], "#c9bd90 r0.35", (.24, 0, 0), closed=True, crease=25)
    return shade([card, holder], reach=.01, strength=.4, rays=12)


if __name__ == "__main__":
    start()
    made = {"switch": switch_plate(), "toggle": toggle(), "outlet": outlet(), "thermostat": thermostat(), "thermostat_ring": thermostat_ring(), "clock": clock(),
            "hand_hour": clock_hand(.075, .0085, .018, "#1a1814 r0.4"), "hand_minute": clock_hand(.112, .0060, .020, "#1a1814 r0.4"), "hand_second": clock_hand(.120, .0020, .030, "#a02a18 r0.4", .3),
            "exit": exit_sign(), "frame": picture_frame(), "suite": suite_plate(), "plate": door_plate(), "grille": grille()}
    kept = export("art/models/yellow_walls/walls.glb", made)
    looks = [("switch", 0, 0, 1), ("toggle", 0, 0, 1), ("outlet", .12, 0, 1), ("thermostat", .26, 0, 1), ("thermostat_ring", .26, .0, 1), ("clock", .5, 0, 1), ("exit", -.32, 0, 1), ("suite", .15, .2, 1),
             ("plate", -.1, .2, 1), ("frame", -.2, .6, 1), ("grille", .55, .35, 1)]
    if "--look" in sys.argv:
        for id, x, y, _ in looks:
            bpy.data.objects[id].location = game(x, y, .022 if id == "thermostat_ring" else 0)
        look("out/look_walls.png", (.15, .45, 1.6), (.12, .33, 0), (1200, 800), 42)
        look("out/look_small.png", (.05, .1, .45), (.10, .01, 0), (1100, 600), 42)
    start()
    made = {"knob": knob(), "hinge": hinge(), "latch": latch(), "frame_90": door_frame(.9, 2.05, .050), "frame_95": door_frame(.95, 2.1, -.005), "lift": lift(), "call": call_plate(), "call_button": call_button()}
    kept = export("art/models/yellow_doors/doors.glb", made)
    if "--look" in sys.argv:
        for id, x, y, z in (("knob", .3, 1, .3), ("hinge", .2, 1, .3), ("latch", .4, 1, .3), ("frame_95", 1.4, 0, 0), ("lift", -1.5, 0, 0), ("call", .5, 1, .3), ("call_button", .5, 1, .305)):
            bpy.data.objects[id].location = game(x, y, z)
        look("out/look_doors.png", (0, 1.3, 4), (0, 1.1, 0), (1200, 800), 35)
        look("out/look_knob.png", (.42, 1.08, .75), (.34, 1, .3), (1000, 600), 42)
    start()
    export("art/models/yellow_ceiling/ceiling.glb", {"troffer": troffer()}, lods=False)
    start()
    kept = export("art/models/yellow_phone/phone.glb", {"phone": phone(), "handset": handset(), "cord": phone_cord((-.062, -.120, .064), .055), "cord_lifted": phone_cord((-.189, -.113, .164), .020), "card": phone_card()})
    if "--look" in sys.argv:
        bpy.data.objects["handset"].location = game(-.062, 0, .060)
        bpy.data.objects["cord_lifted"].hide_render = True
        look("out/look_phone.png", (.12, .06, .75), (.06, -.06, 0), (1000, 800), 50)
