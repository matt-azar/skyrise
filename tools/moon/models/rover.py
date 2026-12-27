#!/usr/bin/env python3
"""Makes the station's rover, Buttercup: art/models/moon_rover/rover.glb. Run rover_source.py first.

  python3 tools/moon/models/rover.py

Most of her is a CC0 model of the Lunar Roving Vehicle (see rover_source.py), with its emblems and flags gone,
taken apart into what game/props/moon/rover_car.gd moves. She faces +Z, +X is her left, and y 0 is the ground.

  Body                 all that never moves on her
  Wheel                around its hub, its outside toward +X
  Fender0..3           a fender and motor, around the hub: front left, front right, rear left, rear right
  Upper0..3, Lower0..3 the suspension's arms, around the hinge on the frame (HINGE in rover_car.gd)
  Dish                 around its joint, looking along +Z. Its cloth is part of it
  Stick                around its foot
  Lens                 of both lamps
  Panel                the instruments' housing, around the middle of its face
  Dog, Ledge           the dog on the panel, its head around its neck
  Driver               as seen from behind her
"""
from rover_kit import *

SOURCE = Path.home() / ".cache/skyrise-models/lunar_rover.blend"
WHEELS = [(.92, 1.15), (-.92, 1.15), (.92, -1.15), (-.92, -1.15)]
HINGE = (.52, .50, .355) # Its x, and the heights of the upper and the lower one.
HUB = .41
DISH = (-.34, 2.28, 1.44)
STICK = (.01, .905, -.135)
LAMPS = [(.46, .80, 1.54), (-.46, .80, 1.54)]

LOOKS = [("Foil", ("#c99232", 1), FOIL), ("Cloth", ("#d2d3c8", 0), WEB), ("Fabric - Blue", ("#aab6a6", 0), QUILT), ("Fabric", ("#cfd0c8", 0), QUILT), ("Solar", MIRROR, PAINT), ("Wheel_Covers", ORANGE, PAINT),
         ("Flag", ORANGE, PAINT), ("RedSticker", ORANGE, PAINT), ("Red", ORANGE, PAINT), ("Green", SAGE, PAINT), ("Black", BLACK, PAINT), ("Lense", GLASS, PAINT), ("Leather", ("#4f6256", 0), PAINT), ("Plastic - White", WHITE, PAINT),
         ("Metal - White", TUBE, PAINT), ("Brushed", BRUSHED, PAINT), ("Reflective", BRIGHT, PAINT), ("Wheel_inner_band", TITANIUM, PAINT), ("Wires", ("#a35a34", .3), PAINT), ("", ALLOY, PAINT)]
# The most triangles of each part. The rest keep a third, or 340.
COUNT = {"Chassis - Mid": 3400, "Floor - Central": 5600, "Forward Frame": 2100, "Frame - Rear": 1900, "Drive Motor Wiring": 3000, "Drive Motors": 2600, "Dust Guard": 1300, "Left Inner": 500, "Right Inner": 500, "Seat Base Inner": 1300, "Cloth": 850, "Science Kit Inner": 900, "TV Camera": 2200,
         "ToolKit": 1300, "Suspension Upper": 2600, "Suspension Lower": 2400, "Dampers": 1700, "Rods": 1300, "Science Kit Inner": 900, "Rear Science Kit Frame": 1500, "Science Kit Frame": 900, "Dish Structure": 3600, "Joystick HandGrip End": 700,
         "Solar Battery": 900, "Center Console": 2400, "Low Gain": 1100, "Spool": 500, "WireConnector": 200, "Bolt": 160, "Science Kit": 700, "Inner Bracing": 500, "Cable": 400, "Bracket": 300, "Floor - Front": 600, "Floor - Rear": 600, "Bracket": 500, "Side Pins": 200, "Box": 420, "Spinner": 300, "Wire Guide": 120,
         "Pully": 160, "Tool 3": 700, "Red Handled": 260, "Geological": 260, "Console Support": 260, "Rock Sample": 700, "Side Holder": 700, "Foil": 800, "Solar Cover": 700}
GONE = ("16mm DAC", "WireConnector", "Support Arm Right", "Dish", "Wire Attachments", "Landing Site", "Cable - Low Gain Antenna Guide")
FRONT = ("Main Antenna", "Low Gain", "Cable", "TV Camera", "Front Camera", "Science Kit", "Dial Box", "Bracket - Front") # Changes sides, so that the dish stands before the passenger.


def is_front(name): return name.startswith(FRONT) and name not in ("Science Kit Inner", "Science Kit Frame")


def read():
    """Every part of the source with our paints, by name."""
    with bpy.data.libraries.load(str(SOURCE)) as (there, here):
        here.objects = list(there.objects)
    out = {}
    for one in here.objects:
        if one is None or one.name.startswith(GONE) or one.name.startswith("Main Antenna - Dish") and "Structure" not in one.name:
            continue
        bpy.context.collection.objects.link(one)
        mesh = one.data
        names = [slot.material.name if slot.material else "" for slot in one.material_slots] or [""]
        looks = [next(entry for entry in LOOKS if entry[0] in name) for name in names]
        which = np.empty(len(mesh.polygons), "i")
        mesh.polygons.foreach_get("material_index", which)
        sizes = np.empty(len(mesh.polygons), "i")
        mesh.polygons.foreach_get("loop_total", sizes)
        while mesh.uv_layers:
            mesh.uv_layers.remove(mesh.uv_layers[0])
        for layer in list(mesh.color_attributes):
            mesh.color_attributes.remove(layer)
        if "custom_normal" in mesh.attributes:
            mesh.attributes.remove(mesh.attributes["custom_normal"])
        used = sorted({look[2] for look in looks})
        mesh.materials.clear()
        for name in used:
            mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
        which = np.minimum(which, len(looks) - 1)
        mesh.polygons.foreach_set("material_index", np.array([used.index(look[2]) for look in looks], "i")[which])
        set_colors(mesh, np.array([[*kit._linear(look[1][0]), look[1][1]] for look in looks], "f")[np.repeat(which, sizes)])
        count = next((n for part, n in COUNT.items() if part in one.name), None)
        have = triangles([one])
        fewer(one, count or max(min(have, 140), min(have // 3, 340)))
        sharpen(one, 38)
        out[one.name] = one
    return out


def by_wheel(things):
    """Pieces near each wheel, and what is left."""
    corners, rest = [[], [], [], []], []
    for thing in things:
        for piece in loose(thing):
            x, y, z = middle(piece)
            if abs(x) > .44 and abs(z) > .9 or abs(x) > .2 and piece["high"][0] - piece["low"][0] > .3 and abs(z) > 1.1:
                corners[(0 if z > 0 else 2) + (0 if x > 0 else 1)].append(piece)
            else:
                rest.append(piece)
    return corners, rest


def shift(things, x, y, z): return move(things, lambda p: p - np.array([x, y, z]))


def wheel():
    """A tire woven from wire, treads riveted on in chevrons, and a stiff frame of bands inside it."""
    # The hub: a spun disk with pressed holes, a ring of bolts and the motor's cap.
    axle = lambda outline, look, sides=36, at=0.0: c(lathe(outline, "#808080", (at, 0, 0), (0, 0, -90), sides=sides), look)
    out = [axle([(.050, .012), (.070, .016), (.082, .010), (.125, -.004), (.165, -.002), (.190, .012), (.206, .040), (.216, .070), (.230, .078), (.230, .074), (.220, .064), (.211, .036), (.195, .006), (.168, -.008), (.125, -.010), (.050, .004)], ALLOY)]
    out += [axle([(.230, -.084), (.226, -.084), (.224, .0), (.226, .074), (.230, .074)], BRUSHED), axle([(.226, -.074), (.200, -.050), (.150, -.036), (.070, -.034)], ALLOY)]
    out += [axle([(.0, .046), (.030, .044), (.036, .038), (.038, .012)], BRIGHT, 28), axle([(.0, .052), (.010, .052), (.012, .046)], ORANGE, 12)]
    for i in range(12):
        a = math.tau * i / 12
        spot = lambda r, x: (x, r * math.cos(a), r * math.sin(a))
        out.append(c(lathe([(.0145, -.002), (.020, .001), (.0215, .0045), (.019, .0045), (.015, .001), (.013, -.006), (0, -.007)], "#808080", spot(.146, -.004), (0, 0, -90), sides=14), ALLOY if i % 3 else BRUSHED))
        if i % 2 == 0:
            out.append(c(bolts([spot(.060, .013)], radius=.0065, height=.006, turn=(0, 0, -90)), BRIGHT)[0])
        out.append(c(screws([spot(.222, .0785)], radius=.0038, turn=(0, 90, 0)), BRUSHED)[0])
    # The tire's outline, from rim to rim: (out from the axle, along it).
    edge = [(.232, -.082), (.268, -.103), (.310, -.117), (.350, -.117), (.380, -.100), (.398, -.066), (.405, -.028), (.405, .028), (.398, .066), (.380, .100), (.350, .117), (.310, .117), (.268, .103), (.232, .082)]
    sides = 40
    points, faces = [], []
    for i in range(sides + 1):
        a = math.tau * i / sides
        points += [(along, r * math.cos(a), r * math.sin(a)) for r, along in edge]
    n = len(edge)
    faces = [(i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k) for i in range(sides) for k in range(n - 1)]
    tire = c(solid(points, faces, "#808080", smooth=180, close=False), ("#b4b6b0", .8), WIRE)
    uv = tire.data.uv_layers.new(name="UVMap")
    down = np.concatenate([[0], np.cumsum([math.dist(a, b) for a, b in zip(edge, edge[1:])])])
    for face in tire.data.polygons:
        for loop, spot in zip(face.loop_indices, faces[face.index]):
            uv.data[loop].uv = (spot // n / sides * 14, down[spot % n] / .18) # A repeat is 180 mm.
    out.append(tire)
    # Treads: strips of titanium in chevrons over the middle, each bent to the tire and standing on it.
    def on_tire(along, lift):
        r = np.interp(along, [e[1] for e in edge[3:11]], [e[0] for e in edge[3:11]])
        return r + lift
    pairs = 22
    for i in range(pairs):
        for side in (-1, 1):
            start = math.tau * (i + (.5 if side > 0 else 0)) / pairs
            row, strip = [], []
            for t in np.linspace(0, 1, 5):
                along = side * (.004 + .096 * t)
                a = start + .155 * t
                r = on_tire(abs(along), .0045)
                for q in (-1, 1): # Across the strip, which is 26 mm wide.
                    b = a + q * .0125 / r
                    d = along - side * q * .0065
                    row.append((d, (on_tire(min(abs(d), .1165), .0045)) * math.cos(b), (on_tire(min(abs(d), .1165), .0045)) * math.sin(b)))
            for k in range(4):
                strip.append((k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2))
            tread = solid(row, strip, "#808080", smooth=60, close=False)
            # Outward faces, then thickness inward.
            mid = Vector(row[4])
            if (tread.data.polygons[2].normal.dot(game(0, mid.y, mid.z)) < 0):
                tread.data.flip_normals()
            modify(tread, "SOLIDIFY", thickness=.004, offset=-1)
            sharpen(tread, 30)
            out.append(c(tread, TITANIUM))
    # The inner frame: hoops of flat band, seen through the wire.
    for i in range(18):
        a = math.tau * i / 18
        spin = lambda along, r: (along, r * math.cos(a), r * math.sin(a))
        hoop = [(-.066, .225), (-.074, .285), (-.055, .322), (0, .336), (.055, .322), (.074, .285), (.066, .225)]
        way = Vector((0, -math.sin(a), math.cos(a))) * .013
        dots = [tuple(Vector(spin(x, r)) + way * q) for x, r in hoop for q in (-1, 1)]
        band = solid(dots, [(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2) for k in range(6)], "#808080", smooth=60, close=False)
        back = copy([band])[0]
        back.data.flip_normals()
        out += c([band, back], TITANIUM)
    out.append(c(lathe([(.333, -.02), (.340, -.02), (.340, .02), (.333, .02), (.333, -.02)], "#808080", turn=(0, 0, -90), sides=36), TITANIUM))
    # The rims that hold the wire, and dust in it.
    for side in (-1, 1):
        out.append(c(lathe([(.226, side * .078), (.240, side * .070), (.247, side * .082), (.238, side * .092), (.226, side * .088), (.226, side * .078)], "#808080", turn=(0, 0, -90), sides=36), BRIGHT))
    metal = {t.name: colors(t.data)[1][:, 3].copy() for t in out}
    shade(out, reach=.08, strength=.5, rays=10)
    for t in out:
        _, value = colors(t.data)
        at = places(t.data)
        far = np.hypot(at[:, 1], at[:, 2])
        much = np.clip(np.interp(far, (.05, .25, .39, .415), (.08, .22, .5, .62)) * (1 + .6 * soft_noise(at, .06)), 0, .85)[:, None]
        value[:, :3] = value[:, :3] * (1 - much) + DUST * much
        value[:, 3] = metal[t.name] * (1 - much[:, 0])
        set_colors(t.data, value)
    return out


def fender(i):
    """A thin shell of three pieces over the wheel, with rolled edges, ribs and rivets. Around the hub."""
    x, z = WHEELS[i]
    side, way = (1 if x > 0 else -1), (1 if z > 0 else -1)
    # Its section, from the inner edge over the top to the outer: (across, out from the hub).
    section = [(-.150, .300), (-.158, .345), (-.150, .392), (-.122, .428), (-.075, .449), (-.010, .456), (.050, .450), (.092, .434), (.104, .420), (.103, .411), (.097, .412)]
    out = []
    # From low behind to low in front, in degrees from straight up. The middle one lies over the others.
    for low, high, lift in ((-74, -24, 0), (-28, 34, .0035), (30, 72, 0)):
        steps = max(8, round((high - low) / 3.5))
        points = []
        for k in range(steps + 1):
            a = math.radians(low + (high - low) * k / steps) * way
            # The last few degrees flare out, which stiffens the lip.
            flare = .008 * max(0, 1 - min(abs(k), abs(steps - k)) / 1.5) if abs(low + (high - low) * k / steps) > 60 else 0
            points += [(side * across, (r + lift + flare) * math.cos(a), (r + lift + flare) * math.sin(a)) for across, r in section]
        n = len(section)
        shell = solid(points, [(k * n + j, k * n + j + 1, (k + 1) * n + j + 1, (k + 1) * n + j) for k in range(steps) for j in range(n - 1)], "#808080", smooth=60, close=False)
        top = min(shell.data.polygons, key=lambda f: (f.center - game(0, .456, 0)).length)
        if top.normal.z < 0:
            shell.data.flip_normals()
        modify(shell, "SOLIDIFY", thickness=.0025, offset=-1)
        out.append(c(sharpen(shell, 50), ORANGE))
        for a in (low + 2.2, high - 2.2): # Rivets along both ends.
            if abs(a) > 60:
                continue
            for across in (-.12, -.07, -.01, .05):
                r = np.interp(across, [s[0] for s in section[1:8]], [s[1] for s in section[1:8]]) + .0032
                b = math.radians(a) * way
                out.append(c(lathe([(.0055, -.002), (.0045, .0015), (0, .0025)], "#808080", (side * across, r * math.cos(b), r * math.sin(b)), (math.degrees(b), 0, 0), sides=8), ALLOY))
    for a in (-60, -40, -12, 16, 46, 62): # A strip along the outer edge, held by studs.
        b = math.radians(a) * way
        out.append(c(lathe([(.006, 0), (.005, .003), (0, .004)], "#808080", (side * .106, .424 * math.cos(b), .424 * math.sin(b)), (0, 0, -90 * side), sides=8), ALLOY))
    # Two braces hold it to the motor.
    for a in (-34, 36):
        b = math.radians(a) * way
        spot = lambda across, r: (side * across, r * math.cos(b), r * math.sin(b))
        out.append(c(tube([spot(-.135, .055), spot(-.158, .12), spot(-.166, .30), spot(-.158, .375)], .0065, "#808080", sides=8, smooth=3), ALLOY))
    return out


def dish(parts):
    """The mesh dish on its ribs, turned to look along +Z from the joint on its mast."""
    n = np.array([-.4055896, .70713303, .57918905])
    n /= np.linalg.norm(n)
    side = np.cross([0, 1, 0], n)
    side /= np.linalg.norm(side)
    up = np.cross(n, side)
    center, joint = np.array([.25462523, 1.68013634, 1.55978263]), np.array([.34065, 1.515, 1.4436])
    axes = np.stack([side, up, n])
    base = axes @ (center - joint)
    keep = []
    for name in ("Main Antenna - Dish Structure", "Main Antenna - Adjuster", "Main Antenna - Visor"):
        keep.append(move(parts.pop(name), lambda p: (p - joint) @ axes.T))
    # The cloth, with a fold along each rib.
    ribs, rings = 24, [.03, .12, .21, .30, .39, .474]
    dots = [(r * math.sin(math.tau * i / ribs), r * math.cos(math.tau * i / ribs), -.060 + .597 * r * r - (.006 * r / .474 if i % 2 else 0)) for r in rings for i in range(ribs)]
    faces = [(j * ribs + i, j * ribs + (i + 1) % ribs, (j + 1) * ribs + (i + 1) % ribs, (j + 1) * ribs + i) for j in range(len(rings) - 1) for i in range(ribs)]
    cloth = c(solid(dots, faces, "#808080", smooth=60, close=False), ("#c9b27c", .85), WIRE)
    uv = cloth.data.uv_layers.new(name="UVMap")
    for loop in cloth.data.loops:
        x, y, _ = dots[loop.vertex_index]
        uv.data[loop.index].uv = (x / .16, y / .16)
    move(cloth, lambda p: p + base)
    keep += [cloth, c(kit.lathe([(0, -.035), (.026, -.022), (.034, 0), (.026, .022), (0, .035)], "#808080", sides=16), ALLOY)]
    keep += [cable([(0, 0, 0), (0, .02, .06), tuple(base * .8)], .016, ALLOY, sides=8)]
    return finish(keep, dust=(.10, .10, .10), rays=8)


def lamp(x, y, z, post):
    """A sealed beam in a spun housing on a bracket, and its lens apart."""
    out = [c(lathe([(0, -.095), (.028, -.092), (.052, -.070), (.070, -.035), (.079, -.008), (.084, -.004), (.084, .008), (.078, .010), (.074, .004)], "#808080", (x, y, z), (90, 0, 0), sides=28), WHITE)]
    out += [c(lathe([(.0745, .000), (.079, .002), (.0855, .004), (.0855, .014), (.079, .017), (.0745, .012)], "#808080", (x, y, z), (90, 0, 0), sides=28), BRIGHT)]
    out += c(screws([(x + .081 * math.cos(a), y + .081 * math.sin(a), z + .016) for a in (.5, 2.6, 4.7)], radius=.004), ALLOY)
    out += [c(tube([(x - .088, y, z - .02), (x - .088, y - .06, z - .02), (x - .05, y - .094, z - .02), (x + .05, y - .094, z - .02), (x + .088, y - .06, z - .02), (x + .088, y, z - .02)], .006, "#808080", sides=6), ALLOY)]
    out += c(lathe([(.012, 0), (.012, .012), (0, .014)], "#808080", (x + .088, y, z - .02), (0, 0, -90), sides=10), RUBBER), c(lathe([(.012, 0), (.012, .012), (0, .014)], "#808080", (x - .088, y, z - .02), (0, 0, 90), sides=10), RUBBER)
    out += [cable([(x, y - .094, z - .02), (x, y - .13, z - .03), (post[0], y - .15, post[2]), post], .011, ALLOY, sides=8, smooth=3)]
    out += [cable([(x, y, z - .09), (x * .98, y - .02, z - .15), (post[0], y - .22, post[2] - .03), (post[0] * .9, .52, post[2] - .06)], .005, RUBBER)]
    lens = lathe([(.0745, .004), (.060, .011), (.035, .016), (0, .018)], "#e9ecec r0.2 g0.01", (x, y, z), (90, 0, 0), sides=28)
    return out, lens


def panel_box():
    """The housing of the instruments: a wedge under a hood, with bezels. The face is x -0.33..0.33, y -0.21..0.21 at z 0."""
    dot = .66 / 1280
    at = lambda x, y, out=0.0: ((x - 640) * dot, (408 - y) * dot, out)
    gray, dark = ("#c9ccc4", .1), ("#6f7a73", .1)
    out = []
    # The case, deeper below than above, and the hood that shades the face.
    side = [(-.012, -.232), (.004, -.232), (.004, .232), (-.012, .236), (-.105, .205), (-.150, .10), (-.165, -.10), (-.120, -.222)]
    out.append(bevel(c(profile([(z, y) for z, y in side], .70, "#808080", closed=True), gray), .008, 2, 25))
    out.append(c(frame(.70, .468, .018, .020, "#808080", (0, 0, .004), corner=.016, r=.003), gray))
    hood = profile([(.0, .234), (.045, .240), (.052, .236), (.052, .232), (.0, .226)], .712, "#808080", closed=True)
    out.append(bevel(c(hood, dark), .002, 1, 30))
    for k in (-1, 1):
        out.append(c(cut_out([(0, .234), (.052, .238), (.048, .226), (.010, .02), (0, 0)], .006, "#808080", (k * .353, 0, 0), (0, -90, 0), .001), dark))
    # Bezels: the chart's window, both dials with glass over them, and the counters.
    out.append(c(frame(660 * dot + .012, 660 * dot + .012, .013, .012, "#808080", at(360, 414, .004), corner=.010, r=.002), BLACK))
    for k in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        out += c(screws([(at(360, 414)[0] + k[0] * .1695, at(360, 414)[1] + k[1] * .1695, .0095)], radius=.004), ALLOY)
    for x in (850, 1110):
        out.append(c(lathe([(.058, 0), (.0665, 0), (.0665, .008), (.063, .013), (.059, .013), (.057, .004)], "#808080", at(x, 226), (90, 0, 0), sides=40), BRIGHT))
        out += c(screws([(at(x, 226)[0] + .0735 * math.cos(a), at(x, 226)[1] + .0735 * math.sin(a), .000) for a in (.785, 2.356, 3.927, 5.498)], radius=.0035), ALLOY)
    for x0, y0, x1 in ((730, 392, 1230), (730, 484, 972), (988, 484, 1230), (730, 594, 972), (988, 594, 1230)):
        out.append(c(frame((x1 - x0) * dot + .004, 68 * dot + .004, .004, .007, "#808080", at((x0 + x1) / 2, y0 + 34, .002), corner=.004, r=.001, steps=2), BLACK))
    # A guard on each side of the switch, and a collar under each knob.
    for k in (-1, 1):
        out.append(c(cut_out([(0, 0), (.026, 0), (.022, .008), (.004, .008)], .0025, "#808080", (at(800, 728)[0] + k * .017, at(800, 728)[1] - .013, .0), (90, 0, 90), .0005), ORANGE))
    for x in (980, 1150):
        out.append(c(lathe([(.026, 0), (.026, .002), (.022, .004), (0, .004)], "#808080", at(x, 728), (90, 0, 0), sides=24), ALLOY))
    # Cooling slots and a cover plate behind, sockets below with their cables, and grips to steady oneself.
    back = lambda x, y: (x, y, -.150 - .015 * (.10 - y) / .20)
    out.append(c(panel(.30, .13, .008, "#808080", back(0, .0), (4.3, 180, 0), corner=.01, r=.002), gray))
    out += c(screws([back(x, y)[:2] + (back(x, y)[2] - .006,) for x in (-.135, .135) for y in (-.05, .05)], radius=.005, turn=(-90, 0, 0)), ALLOY)
    out += [c(box((.10, .005, .004), back(0, -.03 + i * .014)[:2] + (back(0, -.03 + i * .014)[2] - .006,), "#808080"), BLACK) for i in range(5)]
    for i, x in enumerate((-.22, -.16, .16, .22)):
        out.append(c(lathe([(.016, 0), (.016, .012), (.012, .014), (.012, .028), (.009, .032), (0, .032)], "#808080", back(x, .03), (-90, 0, 0), sides=14), BRIGHT if i % 2 else ORANGE))
    for k in (-1, 1):
        out.append(c(tube([(k * .352, -.16, -.03), (k * .385, -.15, -.03), (k * .395, -.10, -.03), (k * .395, .06, -.03), (k * .385, .11, -.03), (k * .352, .12, -.03)], .008, "#808080", sides=10), ORANGE))
        for y in (-.16, .12):
            out.append(c(lathe([(.016, 0), (.016, .004), (.010, .006)], "#808080", (k * .350, y, -.03), (0, 0, -90 * k), sides=14), ALLOY))
    glass = []
    for x in (850, 1110):
        glass.append(lathe([(.058, .009), (.035, .0115), (0, .0125)], "#dfe8e4 r0.08 a0.10", at(x, 226), (90, 0, 0), sides=32))
    return finish(out, dust=(.10, .10, .10), reach=.04, strength=.6, rays=14) + glass


def dog():
    """A dachshund whose head nods, on a small shelf. The head is around its neck."""
    fur, ear, nose = ("#8f5a2c", 0), ("#5f3417", 0), ("#120f0d", .3)
    ledge = [c(box((.092, .010, .132), (0, -.010, 0), "#808080", r=.004), ("#4f6256", 0))]
    ledge += [c(tube([(0, -.008, .02), (0, -.05, .03), (0, -.10, .075)], .006, "#808080", sides=8, smooth=3), ALLOY)]
    ledge += c(screws([(x, .0, z) for x in (-.038, .038) for z in (-.057, .057)], radius=.003, turn=(0, 0, 0)), ALLOY)
    ledge += [c(limb([(0, .030, .062), (0, .031, .050), (0, .030, .020), (0, .029, -.012), (0, .034, -.030), (0, .045, -.036)], [.006, .0165, .0185, .0195, .0175, .0125], "#808080", sides=16, flat=.95), fur)]
    for x in (-.0135, .0135):
        for z in (-.024, .044):
            ledge += [c(limb([(x * .8, .026, z), (x, .014, z), (x, .005, z - .001), (x, .003, z - .008), (x, .002, z - .011)], [.009, .0065, .0055, .0055, .003], "#808080", sides=10), fur)]
    ledge += [c(limb([(0, .032, .058), (0, .040, .073), (0, .053, .083), (0, .066, .086)], [.0055, .0042, .0032, .0016], "#808080", sides=8), fur)]
    ledge += [c(limb([(0, .0455, -.0385), (0, .049, -.0375)], [.0148, .0148], "#808080", sides=16), ORANGE)] # A collar
    head = [c(limb([(0, -.004, .004), (0, .010, .001), (0, .013, -.012), (0, .009, -.026), (0, .004, -.041), (0, .002, -.053), (0, .002, -.057)], [.010, .0155, .0175, .0145, .0095, .0072, .003], "#808080", sides=16, flat=.95), fur)]
    head += [c(limb([(0, .0055, -.0535), (0, .0065, -.0575), (0, .0055, -.060)], [.002, .0036, .001], "#808080", sides=10), nose)]
    for k in (-1, 1):
        head += [c(limb([(k * .0105, .0155, -.0225), (k * .0118, .0163, -.0243)], [.0032, .0014], "#808080", sides=8), nose)]
        head += [c(limb([(k * .012, .020, -.006), (k * .0185, .012, -.004), (k * .021, -.004, -.003), (k * .0195, -.018, -.004), (k * .019, -.022, -.005)], [.004, .0085, .0105, .0075, .002], "#808080", sides=10, flat=.35), ear)]
    finish(ledge, dust=(0, 0, 0), reach=.02, rays=10)
    finish(head, dust=(0, 0, 0), reach=.02, rays=10)
    return ledge, head


def person():
    """The driver, around the seat's middle at the height of its cloth: a pressure suit with its joints and pack."""
    suit, trim, boot, gold = ("#d6d7cf", 0), ORANGE, ("#84898a", 0), ("#c98f2e", 1)
    out = []
    def soft(path, radii, seed, sides=18, flat=1.0):
        """Cloth over a limb: more rings than it needs, pushed in and out in folds."""
        p, r = [Vector(q) for q in path], radii
        steps = max(8, int(sum((b - a).length for a, b in zip(p, p[1:])) / .022))
        t = np.linspace(0, len(p) - 1, steps)
        smooth = lambda k: np.interp(t, range(len(p)), k)
        line = np.stack([smooth([q[i] for q in p]) for i in range(3)], 1)
        for _ in range(3):
            line[1:-1] = (line[:-2] + line[1:-1] * 2 + line[2:]) / 4
        wide = smooth(r) * (1 + .045 * np.sin(np.arange(steps) * 2.1 + seed))
        made = limb([tuple(q) for q in line], list(wide), "#808080", sides=sides, flat=flat)
        rumple(made, .012, .06, seed)
        return c(sharpen(made, 80), suit, QUILT)
    out.append(soft([(0, .04, -.02), (0, .16, -.03), (0, .34, -.06), (0, .50, -.06), (0, .57, -.05), (0, .60, -.05)], [.165, .175, .185, .195, .16, .11], 1, 24, 1.12))
    for k in (-1, 1):
        out.append(soft([(k * .10, .09, -.05), (k * .12, .115, .12), (k * .13, .12, .33), (k * .13, .06, .43), (k * .13, -.10, .47), (k * .125, -.24, .50)], [.105, .100, .090, .088, .078, .072], 3 + k))
        out.append(c(bevel(box((.115, .055, .29), (k * .125, -.335, .57), "#808080", r=.02), .004), boot))
        out.append(c(limb([(k * .125, -.225, .50), (k * .125, -.27, .52), (k * .125, -.29, .57), (k * .125, -.30, .66)], [.078, .078, .066, .045], "#808080", sides=16), boot))
        out.append(c(limb([(k * .125, -.215, .497), (k * .125, -.235, .503)], [.084, .084], "#808080", sides=20), trim))
    left = [(.20, .48, -.06), (.29, .36, -.05), (.315, .24, .03), (.27, .20, .16), (.255, .195, .23)]
    right = [(-.20, .48, -.06), (-.29, .35, -.08), (-.33, .235, -.05), (-.365, .175, .00), (-.395, .165, .02)]
    for path, seed in ((left, 7), (right, 9)):
        out.append(soft(path, [.092, .078, .070, .062, .052], seed))
        a, b = Vector(path[-2]), Vector(path[-1])
        way = (b - a).normalized()
        out.append(c(limb([tuple(b - way * .004), tuple(b + way * .012)], [.056, .056], "#808080", sides=20), trim))
        palm = b + way * .015
        out.append(c(limb([tuple(palm), tuple(palm + way * .035), tuple(palm + way * .075), tuple(palm + way * .088)], [.040, .046, .040, .02], "#808080", sides=12, flat=1.1), boot))
        for i in range(4):
            root = palm + way * .06 + Vector((0, .024 - i * .016, .012))
            out.append(c(limb([tuple(root), tuple(root + way * .03 + Vector((0, -.004, .02))), tuple(root + way * .02 + Vector((0, -.022, .034)))], [.0135, .0125, .009], "#808080", sides=8), boot))
    # The pack, its straps, hoses and controls.
    out.append(c(bevel(box((.44, .60, .19), (0, .10, -.335), "#808080", r=.045, steps=3), .004), ("#dcdcd3", 0)))
    out.append(c(bevel(box((.40, .13, .17), (0, .70, -.325), "#808080", r=.035, steps=3), .004), ("#c6c8c0", 0)))
    out.append(c(box((.446, .030, .196), (0, .52, -.335), "#808080", r=.012), trim))
    out += [c(box((.30, .006, .004), (0, .22 + i * .018, -.432), "#808080"), BLACK) for i in range(6)]
    out += [c(tube([(k * .13, .66, -.27), (k * .135, .635, -.12), (k * .13, .52, .115), (k * .12, .32, .145), (k * .15, .16, .06), (k * .17, .14, -.24)], .013, "#808080", sides=6, smooth=4), ("#b9bbb3", 0)) for k in (-1, 1)]
    out.append(c(bevel(box((.21, .13, .075), (0, .30, .125), "#808080", r=.015), .003), ("#c9ccc4", .1)))
    out += [c(lathe([(.015, 0), (.015, .010), (0, .012)], "#808080", (x, .435, .15), sides=14), trim if x else ALLOY) for x in (-.06, 0, .06)]
    for k in (-1, 1):
        out.append(cable([(k * .16, .20, -.25), (k * .27, .20, -.10), (k * .22, .24, .10), (k * .09, .27, .145)], .016, ("#8e9490", 0), sides=10, smooth=6))
    # The helmet: neck ring, shell, visor and its raised shades.
    out.append(c(lathe([(.128, 0), (.140, .004), (.140, .022), (.128, .030)], "#808080", (0, .590, -.045), sides=36), BRIGHT))
    shell = kit.lathe([(.12, -.115), (.150, -.07), (.166, -.02), (.170, .03), (.160, .085), (.130, .130), (.080, .160), (0, .171)], "#808080", (0, .735, -.045), sides=36)
    out.append(c(shell, ("#e2e3dc", 0)))
    visor = kit.lathe([(.174, -.062), (.1755, -.02), (.178, .03), (.168, .082), (.150, .108)], "#808080", (0, .735, -.045), sides=48)
    grid = bmesh.new()
    grid.from_mesh(visor.data)
    bmesh.ops.delete(grid, geom=[f for f in grid.faces if -f.calc_center_median().y < .055], context="FACES")
    grid.to_mesh(visor.data)
    grid.free()
    modify(visor, "SOLIDIFY", thickness=.004)
    out.append(c(sharpen(visor, 40), gold))
    out.append(c(lathe([(.170, .086), (.180, .090), (.176, .104), (.156, .124), (.150, .116)], "#808080", (0, .735, -.045), sides=36), ("#c6c8c0", 0)))
    for k in (-1, 1):
        out.append(c(lathe([(.030, 0), (.030, .008), (.022, .013), (0, .013)], "#808080", (k * .168, .74, -.045), (0, 0, -90 * k), sides=18), ALLOY))
    return finish(out, dust=(.42, .10, .05), reach=.12, strength=.6, rays=14)


def body_extras():
    """What the station added: the panel's posts, lamps, a name plate and the whip."""
    out, lens = [], []
    for i, (x, y, z) in enumerate(LAMPS):
        made, glass = lamp(x, y, z, (.30 if i == 0 else -.34, .66 if i == 0 else .74, 1.44))
        out += made
        lens.append(glass)
    # The panel's legs stand on the floor, joined by a brace.
    for k, top in ((-1, (-.10, 1.00, .83)), (1, (.33, 1.00, .78))):
        foot = (-.13 if k < 0 else .32, .474, .70)
        out.append(c(tube([foot, (foot[0], .60, .72), top], .016, "#808080", sides=12, smooth=3), TUBE))
        out.append(c(lathe([(.036, 0), (.036, .006), (.022, .010), (.020, .030), (.0165, .032)], "#808080", foot, sides=18), ALLOY))
        out += c(screws([(foot[0] + .028 * math.cos(a), foot[1] + .006, foot[2] + .028 * math.sin(a)) for a in (.8, 2.4, 3.9, 5.5)], radius=.0045, turn=(0, 0, 0)), ALLOY)
    out.append(c(tube([(-.125, .72, .755), (.323, .72, .74)], .011, "#808080", sides=10), TUBE))
    for x, z in ((-.125, .755), (.323, .74)):
        out.append(c(box((.045, .034, .045), (x, .703, z), "#808080", r=.008), ORANGE))
    # Cables: from the console between the seats to the instruments, and from there to the batteries.
    for i, (x, look) in enumerate(((-.03, RUBBER), (.0, WHITE), (.03, ("#a35a34", 0)))):
        out.append(cable([(x, .86, .05), (x, .87, .14), (x - .01, .74, .24 + i * .02), (x + .03, .66, .42), (.06 + x, .72, .62), (.10 + x * 2, .95, .87), (.12 + x * 3, 1.09, .86)], .0065, look, smooth=6))
    out.append(cable([(.34, 1.10, .84), (.345, .98, .90), (.34, .72, .80), (.35, .56, .76), (.30, .53, .84)], .008, RUBBER))
    out += [c(lathe([(.012, 0), (.0135, .003), (.0135, .009), (.012, .012)], "#808080", (.337, .80 - i * .1, .79 - i * .02), sides=10), ORANGE) for i in range(2)]
    # A plate with her name on either side of the frame, lettered in the game.
    for k in (-1, 1):
        out.append(c(panel(.36, .056, .005, "#808080", (k * .680, .446, .10), (0, 90 * k, 0), corner=.006, r=.0015), WHITE))
        out += c(screws([(k * .6825, .446, .10 + z) for z in (-.170, .170)], radius=.004, turn=(0, 0, -90 * k)), ALLOY)
    # A plain whip, for talking to the station.
    out.append(c(limb([(.47, .50, -1.43), (.472, .95, -1.44), (.478, 1.55, -1.47), (.50, 2.35, -1.56)], [.0045, .004, .0032, .002], "#808080", sides=6), BLACK))
    out.append(c(lathe([(.026, 0), (.026, .02), (.018, .026), (.016, .06), (.008, .075), (0, .075)], "#808080", (.47, .46, -1.43), sides=16), RUBBER))
    # A long map tube and two bags on the rack, tied down.
    out.append(c(lathe([(0, -.30), (.040, -.30), (.043, -.297), (.043, -.27), (.040, -.268), (.040, .268), (.043, .27), (.043, .297), (.040, .30), (0, .30)], "#808080", (-.02, 1.262, -1.16), (0, 0, 90), sides=24), CREAM))
    for x in (-.20, .16):
        out.append(c(lathe([(.044, -.012), (.046, -.012), (.046, .012), (.044, .012)], "#808080", (x, 1.262, -1.16), (0, 0, 90), sides=24), ORANGE))
    return out, lens


def main():
    start()
    parts = read()
    # The front changes sides, and the unit on the nose is made shorter, so nothing sticks out past what is solid.
    front = [t for name, t in parts.items() if is_front(name)]
    move(front, lambda p: p * [-1, 1, 1] + [.012, 0, 0])
    flip(front)
    for name, t in parts.items():
        if name.startswith(("Science Kit", "Dial Box")) and is_front(name):
            move(t, lambda p: np.stack([p[:, 0], p[:, 1], 1.43 + (p[:, 2] - 1.43) * .72], 1))
        # Seats a little farther apart, under the driver's head.
        if name.startswith(("Cloth", "Seat Frame", "Box ")):
            move(t, lambda p, k=(.055 if "Left" in name else -.055): p + [k, 0, 0])
        if name.startswith("Side Holder"):
            move(t, lambda p: p + [.055, 0, 0])
    # A taller mast, with the cable beside it, so that the dish clears both heads.
    for name in ("Main Antenna - Support", "Cable - Maint Antenna"):
        move(parts[name], lambda p: np.stack([p[:, 0], p[:, 1] + np.clip((p[:, 1] - .95) / .35, 0, 1) * (DISH[1] - 1.515), p[:, 2]], 1))
    nodes = {}
    for one in ("Dish Structure", "Adjuster", "Visor"): # Mirrored with the rest; put back, as dish() measures them.
        t = parts["Main Antenna - " + one]
        move(t, lambda p: (p - [.012, 0, 0]) * [-1, 1, 1])
        flip([t])
    nodes["Dish"] = dish(parts)
    parts.pop("Wheel - Front Left")
    nodes["Wheel"] = wheel()
    motors, stay = by_wheel([parts.pop("Drive Motors")])
    uppers, more = by_wheel([parts.pop(n) for n in ("Suspension Upper", "Dampers", "Drive Motor Wiring Loom")])
    lowers, rest = by_wheel([parts.pop(n) for n in ("Suspension Lower", "Rods Inner")])
    stay += more + rest
    corner = ("Front Left", "Front Right", "Rear Left", "Rear Right")
    for i, (x, z) in enumerate(WHEELS):
        side = 1 if x > 0 else -1
        for n in [n for n in parts if n.startswith("Dust Guard " + corner[i]) and not n.endswith("Inner")]:
            parts.pop(n)
        cone = parts.pop(f"Dust Guard {corner[i]} Inner") # From the source: it covers the motor.
        inner = move(shift(motors[i] + [cone], x, HUB, z), lambda p: p * .96)
        guard = fender(i) + inner
        move(guard, lambda p: p + [0, HUB, 0])
        nodes[f"Fender{i}"] = shift(finish(guard, dust=(.55, .20, .05), reach=.06, strength=.35), 0, HUB, 0)
        for name, group, y in (("Upper", uppers[i], HINGE[1]), ("Lower", lowers[i], HINGE[2])):
            finish(group, dust=(.6, .42, .3), reach=.05)
            nodes[f"{name}{i}"] = shift(group, side * HINGE[0], y, z)
    # The console in front of the stick gives way to the station's own instruments.
    keep = []
    for piece in loose(parts.pop("Center Console")):
        if piece["low"][2] < -.004:
            keep.append(piece)
    grip = [parts.pop("JoyStick HandGrip"), parts.pop("Joystick HandGrip End")]
    grip += [p for p in keep if p["low"][1] > .885 and p["high"][2] < -.06 and p["low"][2] > -.18 and p["high"][1] - p["low"][1] > .05]
    keep = [p for p in keep if p not in grip]
    for t in grip[:2]:
        coat(t, ("#c4501d", .05) if "End" in t.name else RUBBER)
    finish(grip, dust=(.05, .05, .05), reach=.03)
    nodes["Stick"] = shift(grip, *STICK)
    extra, lens = body_extras()
    count = lambda things: sum(triangles([t]) for t in things)
    print("body:", count(parts.values()), "of the source,", count(stay), "of the suspension,", count(keep), "of the console,", count(extra), "added")
    body = [t for t in parts.values()] + stay + keep + extra
    nodes["Body"] = finish(body, rays=12)
    nodes["Lens"] = lens
    nodes["Panel"] = panel_box()
    nodes["Ledge"], nodes["Dog"] = dog()
    nodes["Driver"] = person()
    for name, things in nodes.items():
        for t in things:
            t.data.validate()
            size = {WEB: .05, QUILT: .25, FOIL: .55}
            if not t.data.uv_layers and all(m.name not in size for m in t.data.materials):
                smear(t)
            elif not t.data.uv_layers:
                lay(t, next((size[m.name] for m in t.data.materials if m.name in size), .5))
    export("art/models/moon_rover/rover.glb", nodes)
    print("all", sum(triangles(v[:1]) for v in ([bpy.data.objects[n]] for n in nodes)))


if __name__ == "__main__":
    main()
