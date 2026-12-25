#!/usr/bin/env python3
"""The numbered corridor's door and frame, and the furniture of the rooms behind it.

  blender-python tools/waiting/models/rooms.py [folder for pictures]

The corridor paints these by itself (corridor.gdshader): printed wood, metal and plain paint are told apart
by their materials, and colors come from the points.
"""
from parts import *

METAL = "#b9a67c r0.32 m0.8"


def door():
    """A flush door with a tall pane, .95 m wide around x = 0, that faces +z. Its hinges are at the left."""
    t = .04
    made = [print_board((.145, 2.085, t), (s * .4025, .012, 0), r=.0025) for s in (-1, 1)]
    made += [print_board((.66, 1.062, t - .001), (0, .012, 0), r=.0015), print_board((.66, .125, t - .001), (0, 1.97, 0), r=.0015)]
    for back in (0, 180): # Beads that hold the glass.
        made.append(frame(.668, .908, [(0, .0185), (0, .0225), (.003, .0255), (.009, .0255), (.014, .021), (.0165, .013), (.0165, .003)], WOOD, (0, 1.52, 0), (0, back, 0)))
    for back in (0, 180):
        z = t / 2
        plate = [box((.86, .2, .0016), (0, .03, z), METAL, r=.0005, steps=1)]
        plate += [t_ for x in (-.415, 0, .415) for y in (.045, .215) for t_ in [lathe([(.0035, 0), (.0035, .0006), (0, .0012)], METAL, (x, y, z + .0016), (90, 0, 0), sides=6)]]
        # A knob on a long plate, with a keyhole under it.
        x = .38 if back == 0 else -.38
        plate.append(loft([face(.056, .19, .012, z, x, .97, 3), face(.056, .19, .012, z + .002, x, .97, 3), face(.05, .184, .011, z + .0036, x, .97, 3)], METAL))
        plate.append(lathe([(.02, .003), (.02, .005), (.0155, .0075), (.0115, .009), (.0105, .016), (.0115, .024), (.018, .028), (.0255, .034), (.029, .042), (.029, .048), (.0255, .056), (.018, .0605), (.0095, .062), (0, .0622)], METAL, (x, 1.0, z), (90, 0, 0), sides=22, crease=40))
        plate += [lathe([(.0075, .0036), (.0075, .005), (.006, .0056), (.0052, .0045)], METAL, (x, .925, z), (90, 0, 0), sides=14), lathe([(.0032, .0042), (0, .0042)], HOLE, (x, .927, z), (90, 0, 0), sides=10), box((.003, .009, .0006), (x, .9165, z + .0038), HOLE)]
        plate += [lathe([(.0032, .0036), (.0032, .0042), (0, .005)], METAL, (x, y, z), (90, 0, 0), sides=8) for y in (.89, 1.05)]
        place(plate, (0, 0, 0), (0, back, 0))
        made += plate
    made += [box((.0016, .06, .026), (.4752, .97, 0), METAL), box((.011, .018, .012), (.478, .99, 0), METAL, r=.003)]
    for y in (.2, 1.0, 1.85):
        made.append(lathe([(0, -.003), (.004, -.002), (.0055, 0), (.0055, .09), (.004, .092), (0, .093)], METAL, (-.4775, y, t / 2 + .003), sides=10))
        made += [lathe([(.0058, 0), (.0058, .0012)], HOLE, (-.4775, y + .018 * k, t / 2 + .003), sides=10) for k in range(1, 5)]
    return made


def door_frame():
    """Folded steel around the opening, with a stop for the door inside it."""
    paint_ = "#8d897c r0.5"
    # Across the profile: from the wall, out over the face, back into the opening and round the stop.
    profile = [(.07, -.03), (.07, .026), (.067, .03), (.008, .03), (.004, .027), (.004, -.022), (-.008, -.022), (-.008, -.03)]
    w, h = .48, 2.1
    made = []
    corners = [((-1, 0), (0, 0)), ((-1, 1), (0, h)), ((1, 1), (0, h)), ((1, 0), (0, 0))]
    rings = [[(sx * (w + o), y0 + o * up, z) for o, z in profile] for (sx, up), (_, y0) in corners]
    made.append(loft(rings, paint_, crease=20, close=False))
    made += [box((.004, .05, .014), (s * .4845, .985, .008), METAL) for s in (1,)]
    made.append(box((.965, .006, .05), (0, 0, 0), METAL, r=.002, steps=1)) # The sill.
    return made


def desk_phone():
    """An orange set with buttons. The handset goes on the two prongs at (0, .72 - .62, -.08)."""
    shell_ = ORANGE
    side = [(.1, .0), (.1, .012), (.092, .024), (-.02, .07), (-.045, .078), (-.088, .08), (-.1, .072), (-.104, .05), (-.104, .0)]
    made = [loft([[(s * x, y * k + (1 - k) * .03, z * k) for z, y in side] for s, x, k in ((-1, .092, .93), (-1, .09, .98), (-1, .083, 1.0), (1, .083, 1.0), (1, .09, .98), (1, .092, .93))], shell_, crease=48)]
    keys = [loft([ring(.025, .02, .004, 0, steps=2), ring(.0245, .0195, .004, .008, steps=2), ring(.021, .016, .004, .0105, steps=2)], IVORY) for _ in range(12)]
    tilt = math.degrees(math.atan2(.046, .112))
    for i, one in enumerate(keys):
        place([one], ((i % 3 - 1) * .032, 0, (i // 3 - 1.5) * .025))
    made += place(keys, (0, .0455, .038), (tilt, 0, 0))
    for s in (-1, 1): # Prongs around a cradle.
        made += [box((.013, .042, .05), (s * .045, .07, -.075), shell_, r=.004), box((.008, .009, .018), (s * .03, .077, -.075), IVORY, r=.002)]
    made += [lathe([(.008, 0), (.01, .002), (.01, .006), (.006, .009)], RUBBER, (sx * .07, -.004, z), sides=8) for sx in (-1, 1) for z in (-.08, .07)]
    return made


def desk_handset():
    """Its handset, lying across, with the ear at the left. It hangs in the prongs at 0."""
    grip = [((.03, .022), -.108, .0), ((.034, .026), -.09, .012), ((.032, .026), -.055, .024), ((.028, .024), 0, .028), ((.032, .026), .055, .024), ((.034, .026), .09, .012), ((.03, .022), .108, .0)]
    made = [loft([[(x, y + py, pz) for pz, py in rounded(w, d, .009, 0, 0, 3)] for (w, d), x, y in grip], ORANGE, crease=70)]
    for s in (-1, 1):
        made.append(lathe([(0, .0), (.02, -.001), (.026, .002), (.0285, .01), (.028, .02), (.022, .029), (.012, .032)], ORANGE, (s * .088, -.022, 0), sides=20, crease=50))
        made += [lathe([(.0016, 0), (0, -.0002)], HOLE, (s * .088 + .009 * math.cos(math.tau * k / 6), -.0222, .009 * math.sin(math.tau * k / 6)), sides=5) for k in range(6)]
    return made


def small_table(w=.55, d=.45, h=.62):
    """A little table with round legs that splay."""
    made = [box((w, .028, d), (0, h - .028, 0), WOOD, r=.006), box((w - .1, .05, .018), (0, h - .078, d / 2 - .06), WOOD, r=.003), box((w - .1, .05, .018), (0, h - .078, -d / 2 + .06), WOOD, r=.003)]
    for x in (-1, 1):
        for z in (-1, 1):
            leg = lathe([(.0095, 0), (.0095, .02), (.0165, h - .03)], "#4a3626 r0.5", sides=12)
            bend(leg, lambda p, x=x, z=z: Vector((p.x + x * .035 * (1 - p.y / h), p.y, p.z + z * .035 * (1 - p.y / h))))
            made += place([leg, lathe([(.0102, 0), (.0102, .022)], BRASS, (x * .035, 0, z * .035), sides=12)], (x * (w / 2 - .06), 0, z * (d / 2 - .06)))
    return made


def bed():
    """A single bed, made and slept on once: the headboard is at -z, the blanket is turned down over a sheet."""
    wood = "#7a5636 r0.5"
    w, d = .75, 1.95
    made = [box((.045, .27, d - .06), (s * (w / 2 - .0225), .12, 0), wood, r=.006) for s in (-1, 1)]
    made += [box((w, .72, .04), (0, .1, -d / 2 + .02), wood, r=.012), box((w, .42, .04), (0, .1, d / 2 - .02), wood, r=.012)]
    made += [lathe([(.016, 0), (.02, .06), (.022, .14)], wood, (sx * (w / 2 - .04), 0, sz * (d / 2 - .045)), sides=12) for sx in (-1, 1) for sz in (-1, 1)]
    mattress = loft([ring(.68, 1.82, .05, .3), ring(.71, 1.86, .06, .315), ring(.71, 1.86, .06, .445), ring(.68, 1.82, .05, .47), ring(.55, 1.7, .05, .478)], "#d5cdb4 r0.9", crease=70)
    made.append(mattress)
    def cover(w_, z0, z1, y, drop, finish, seed, thick):
        thing = sheet((w_ + 2 * drop, z1 - z0), finish, parts=(22, 20))
        def over(p):
            side = max(0, abs(p.x) - w_ / 2)
            wave = .008 * math.sin(p.z * 21 + seed) + .006 * math.sin(p.z * 37 + 2 * seed)
            if side > 0:
                bow = min(side / .03, 1)
                return Vector((math.copysign(w_ / 2 + .022 * bow + wave * min(side / .1, 1), p.x), y - max(0, side - .014) , p.z + (z0 + z1) / 2))
            soft = .010 * noise.noise(Vector((p.x * 5, p.z * 4, seed))) + .006 * noise.noise(Vector((p.x * 13, p.z * 9, seed + 3)))
            return Vector((p.x, y + soft - .010 * (abs(p.x) / (w_ / 2)) ** 6, p.z + (z0 + z1) / 2))
        bend(thing, over)
        modify(thing, "SOLIDIFY", thickness=thick, offset=1)
        thing.data.shade_smooth()
        return thing
    made.append(cover(.715, -.5, .9, .485, .12, "#b5562a r0.9", 1.0, .012))
    fold = cover(.72, -.62, -.36, .499, .115, "#e8e2d0 r0.9", 1.0, .012)
    made.append(fold)
    rings = []
    for k in range(11): # A pillow with a dent.
        q = -1 + 2 * k / 10
        full = (1 - abs(q) ** 3.2)
        rings.append([(q * .245, .53 + (.055 * full + .006) * math.copysign(abs(math.sin(a)) ** .8, math.sin(a)) * (1 - .22 * math.exp(-(q * 2.4) ** 2) * (math.sin(a) > 0)), -.745 + (.15 + .012 * abs(q) ** 6) * math.copysign(abs(math.cos(a)) ** .72, math.cos(a))) for a in (math.tau * i / 28 for i in range(28))])
    pillow = loft(rings, "#efe9da r0.9", crease=180)
    rumple(pillow, .012, .09, 3)
    made.append(pillow)
    return made


def lone_legs():
    """Chrome legs under the single chair, of the same kind as the children's one."""
    made = []
    for s in (-1, 1):
        x = s * .165
        made.append(tube([(x * 1.22, .008, .2), (x, .375, .14), (x, .408, .1), (x, .408, -.08), (x, .385, -.125), (x * 1.22, .008, -.23)], .0105, CHROME, sides=10, smooth=5))
        made += [lathe([(.012, 0), (.015, .002), (.015, .022), (.0115, .027)], RUBBER, (x * 1.22, 0, z), sides=12) for z in (.2, -.23)]
    made += [tube([(-.165, .408, z), (.165, .408, z)], .009, CHROME, sides=8) for z in (.1, -.07)]
    return made


def model_table():
    """The stand of the scale model, 1.8 by .86 and .82 high, with a lip round its top."""
    made = [box((1.8, .042, .86), (0, .776, 0), WOOD, r=.005), box((1.66, .07, .02), (0, .706, .36), WOOD, r=.003), box((1.66, .07, .02), (0, .706, -.36), WOOD, r=.003)]
    made += [box((.02, .07, .7), (s * .82, .706, 0), WOOD, r=.003) for s in (-1, 1)]
    for x in (-.8, .8):
        for z in (-.35, .35):
            made.append(loft([ring(.034, .034, .004, 0, x, z, 2), ring(.034, .034, .004, .02, x, z, 2), ring(.056, .056, .005, .66, x, z, 2), ring(.056, .056, .005, .776, x, z, 2)], "#5a3a22 r0.5"))
    made.append(frame(1.62, .652, [(0, -.002), (0, .016), (.002, .018), (.008, .018), (.01, .016), (.01, 0)], "#4a3626 r0.5", (0, .818, 0), (-90, 0, 0)))
    return made


def pot():
    """A clay-colored pot with a rolled rim, and its saucer. The soil lies at .31."""
    clay = "#8b5a35 r0.5"
    return [lathe([(0, .0), (.158, 0), (.176, .006), (.184, .02), (.187, .026), (.183, .029), (.176, .024), (.16, .013), (.12, .012)], "#7c4f2e r0.5", sides=32, crease=40),
            lathe([(.12, .012), (.137, .014), (.14, .02), (.178, .29), (.18, .3), (.196, .303), (.2, .309), (.2, .348), (.196, .356), (.187, .36), (.176, .356), (.171, .348), (.167, .3)], clay, sides=32, crease=40),
            tint(lathe([(.169, .306), (.15, .311), (.1, .316), (.05, .313), (0, .318)], "#4a3a2a r0.9", sides=24), lambda at, c: c * (1 + .35 * noise.noise(at * 60)))]


def leaves():
    """Two leaves of a rubber plant's kind, laid along +z from 0, with ribs: a grown one and a young one that is still curled."""
    def blade(curl, wide, long):
        rows, cols = 11, 4
        dots, faces = [], []
        for i in range(rows + 1):
            t = i / rows
            w = wide * (math.sin(math.pi * min(1, .015 + .985 * t ** .78)) ** .85 if 0 < t < 1 else .02)
            w = max(w, .0008)
            for k in range(-cols, cols + 1):
                u = k / cols
                vein = .0022 * math.cos((t * 13 - abs(u) * 2.2) * math.tau) * abs(u) * (1 - abs(u)) * 4 * math.sin(math.pi * t)
                y = w * abs(u) ** 1.35 * (.42 + curl) - .105 * t * t + vein + .006 * math.sin(t * 19 + (3 if k > 0 else 0)) * abs(u) ** 3
                x = u * w * (1 - curl * .45 * abs(u))
                if t > .93: # A drip tip.
                    x *= .8
                dots.append(game(x, y, long * t))
        n = 2 * cols + 1
        for i in range(rows):
            for k in range(n - 1):
                faces.append((i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k))
        mesh = bpy.data.meshes.new("leaf")
        mesh.from_pydata(dots, [], faces)
        thing = kit._add("leaf", mesh, "#ffffff r0.3")
        def shades(at, c):
            t = at.z / long
            w = max(wide * math.sin(math.pi * min(1, .015 + .985 * max(t, 0) ** .78)) ** .85, .001)
            u = min(1, abs(at.x) / w)
            rib = 1 + .5 * math.exp(-(u / .07) ** 2)
            side = 1 + .1 * math.cos((t * 13 - u * 2.2) * math.tau) * (1 - u)
            return c * .86 * rib * side * (1 - .12 * u ** 4)
        return tint(thing, shades)
    return [blade(0, .088, .28)], [blade(.7, .06, .24)]


def board_case():
    """The number board's housing: a long case with a hood, vents and hanging rods."""
    dark = "#2a2520 r0.5"
    w = 3.3
    side = [(-.075, 0), (.068, 0), (.076, .006), (.08, .016), (.08, .484), (.078, .492), (.096, .498), (.098, .506), (.092, .512), (-.06, .512), (-.074, .506), (-.08, .494), (-.08, .012)]
    made = [loft([[(s * x, .256 + (y - .256) * k, z * k) for z, y in side] for s, x, k in ((-1, w / 2 + .004, .955), (-1, w / 2, .985), (-1, w / 2 - .008, 1), (1, w / 2 - .008, 1), (1, w / 2, .985), (1, w / 2 + .004, .955))], dark, crease=30)]
    made.append(frame(3.244, .464, [(0, 0), (.0025, .0065), (.012, .0065), (.021, .002)], CHROME, (0, .25, .0795)))
    made += [box((.12, .006, .003), (-1.35 + k * .3, .1 + j * .03, -.0815), HOLE) for k in range(10) for j in range(3)]
    for x in (-1.2, 1.2):
        made += [lathe([(.011, .5), (.011, .58)], CHROME, (x, 0, 0), sides=10), lathe([(.03, .505), (.03, .511), (.02, .516), (.011, .518)], CHROME, (x, 0, 0), sides=18), lathe([(.036, .57), (.036, .562), (.026, .555), (.011, .553)], CHROME, (x, 0, 0), sides=18)]
    return made


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        door(), door_frame()
        see(folder + "/door.png", (.7, 1.5, 2.6), (0, 1.05, 0), (600, 800), 45)
        see(folder + "/door_near.png", (.62, 1.15, .45), (.36, .99, 0), (600, 500), 50)
        start()
        bed()
        place(small_table(), (1.0, 0, -.6))
        place(desk_phone(), (1.0, .624, -.6))
        place(desk_handset(), (1.0, .722, -.68))
        see(folder + "/room.png", (1.9, 1.4, 1.6), (.35, .4, -.3), (900, 600), 38)
        see(folder + "/room_phone.png", (1.25, 1.0, -.1), (1.0, .68, -.62), (600, 500), 50)
        start()
        pot()
        big, young = leaves()
        for one in big:
            tint(one, lambda at, c: Vector((c.x * .06, c.y * .16, c.z * .06)))
        place(big, (0, .5, 0), (20, 30, 0))
        see(folder + "/plant.png", (.5, .9, .8), (0, .35, .05), (600, 500), 50)
    for name, make in {"door": door, "door/frame": door_frame, "phone/desk": desk_phone, "phone/desk_handset": desk_handset, "rooms/table": small_table, "rooms/night": lambda: small_table(.42, .36, .5), "rooms/bed": bed, "rooms/legs": lone_legs, "rooms/model": model_table, "plant/pot": pot, "display": board_case}.items():
        start()
        export(name, {name.replace("/", "_"): make()})
    start()
    big, young = leaves()
    export("plant", {"leaf": big, "young": young}, dark=None)
