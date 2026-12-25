#!/usr/bin/env python3
"""The furniture of Evening Acres: sofa and armchair, tables, chairs, chests, beds, wardrobe, television, pictures.

  blender-python tools/suburb/models/furniture.py [picture.png] [only this group]

Everything stands on the floor at its prop's origin and faces +z.
"""
from parts import *

WHERE = "art/models/suburb_furniture/"
GREEN, RED = "#7d8f6b", "#a8503c"


def leg(at, tall, top=.02, foot=.011, tone=WALNUT, lean=(0, 0), tip=True):
    """A round leg that narrows to a brass foot. `lean` moves the foot out by x and z."""
    x, y, z = at
    dx, dz = lean
    n, made = 12, []
    rows = [(top, tall), (top * 1.02, tall * .8), (foot, .03), (foot * .95, 0)]
    rings = [[(x + dx * (1 - h / tall) + r * math.cos(math.tau * i / n), y + h, z + dz * (1 - h / tall) + r * math.sin(math.tau * i / n)) for i in range(n)] for r, h in rows]
    made.append(wood(loft(rings, "#ffffff", low=True, high=True), tone, "y"))
    if tip:
        rings = [[(x + dx * (1 - h / tall) + r * math.cos(math.tau * i / n), y + h, z + dz * (1 - h / tall) + r * math.sin(math.tau * i / n)) for i in range(n)] for r, h in ((foot * 1.18, .034), (foot * 1.22, .03), (foot * 1.05, 0))]
        made.append(loft(rings, BRASS))
    return made


def welt(points, color, r=.0045):
    """A cord sewn round a cushion."""
    return cloth(tube(points + points[:2], r, "#ffffff", sides=5, caps=False), color)


def seat_cushion(w, h, d, at, color, turn=(0, 0, 0), puff=.4, button=False, corded=True):
    thing = box((w, h, d), (0, -h / 2, 0), "#ffffff", r=min(h * .42, .06), steps=3)
    modify(thing, "SUBSURF", levels=1, subdivision_type="SIMPLE")

    def swell(p):
        u, v, t = min(1, abs(2 * p.x / w)), 2 * p.y / h, min(1, abs(2 * p.z / d))
        full = (1 - u ** 3) * (1 - t ** 3)
        y = p.y * (1 + puff * full ** .7)
        if button and p.y > 0:
            y -= .02 * math.exp(-(p.x ** 2 + p.z ** 2) / .0012)
        return Vector((p.x * (1 + .012 * (1 - v * v)), y, p.z * (1 + .012 * (1 - v * v))))
    bend(thing, swell)
    rumple(thing, .004, .13, at[0] * 3 + 1)
    thing.data.shade_smooth()
    made = [cloth(thing, color)]
    r = min(h * .42, .06)
    for y in (h * .36, -h * .36) if corded else ():
        inset = r - math.sqrt(max(0, r * r - (h * .36 - h / 2 + r) ** 2))
        line = [(px, y * (1 + puff * .04), pz) for px, pz in rounded(w - 2 * inset, d - 2 * inset, r, 0, 0, 2)]
        made.append(welt(line, tuple_dark(color)))
    if button:
        made.append(cloth(lathe([(.013, 0), (.011, .005), (0, .007)], "#ffffff", (0, h / 2 + h / 2 * puff - .024, 0), sides=10), tuple_dark(color)))
    for one in made:
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ one.matrix_world
    bpy.context.view_layer.update()
    return made


def tuple_dark(color, by=.9):
    return "#" + "".join("%02x" % round(int(color[i:i + 2], 16) * by) for i in (1, 3, 5))


def sofa(w, seats, color):
    """Rolled arms, loose cushions and short turned legs. The seat is at .49 and the back at .86."""
    arm, made = .16, []
    each = (w - 2 * arm) / seats
    base = box((w - .03, .2, .76), (0, .12, -.005), "#ffffff", r=.02, steps=2)
    made.append(cloth(base, color))
    # The back: a slab that leans and rolls over at its top.
    outline = [(-.40, .3), (-.415, .55), (-.425, .74), (-.42, .81), (-.39, .85), (-.35, .858), (-.31, .845), (-.285, .8), (-.275, .7), (-.255, .45), (-.25, .3)]
    n = 12 if seats > 1 else 8
    rings = []
    for k in range(n + 1):
        u = 2 * k / n - 1
        dip = .012 * (1 - u ** 4)
        rings.append([(u * (w / 2 - arm * .55), y + (dip if y > .7 else 0), z) for z, y in outline])
    made.append(cloth(loft(rings, "#ffffff", low=True, high=True, crease=60), color))
    # Arms: a scroll at the front, tight along the side.
    for s in (-1, 1):
        x = s * (w / 2 - arm / 2)
        roll = [(-.062, .13), (-.064, .42), (-.074, .48), (-.082, .53), (-.078, .575), (-.052, .605), (-.012, .612), (.03, .602), (.056, .575), (.06, .53), (.05, .47), (.048, .42), (.05, .13)]
        rings = [[(x - s * px, y0 - .02 * max(0, -z) * (y0 > .45), z) for px, y0 in roll] for z in (-.33, -.1, .15, .372)]
        rings.append([(x - s * (px * .93), .36 + (y0 - .36) * .965, .388) for px, y0 in roll])
        made.append(cloth(loft(rings, "#ffffff", low=True, high=True, crease=60), color))
        made.append(cloth(tube([(x - s * px * .985, .36 + (y0 - .36) * .985, .383) for px, y0 in roll], .0045, "#ffffff", sides=5), tuple_dark(color)))
        made.append(cloth(lathe([(.012, 0), (.01, .005), (0, .007)], "#ffffff", (x, .54, .387), (90, 0, 0), sides=10), tuple_dark(color)))
    for i in range(seats):
        x = (i - (seats - 1) / 2) * each
        made += seat_cushion(each - .008, .13, .6, (x, .4, .075), color, (1.5, 0, 0), .22)
        made += seat_cushion(each - .012, .12, .4, (x, .645, -.205), color, (76, 0, 0), .5, button=True)
    # A skirt band and the legs.
    made.append(cloth(box((w - .02, .012, .77), (0, .125, -.005), "#ffffff", r=.004, steps=1), tuple_dark(color)))
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += leg((sx * (w / 2 - .08), 0, sz * .31), .125, .024, .014, WALNUT, (sx * .012, sz * .012))
    return shade(made, .07, .45)


def dining_chair():
    """Turned legs, a scooped seat and a ladder back."""
    made, tone = [], (.46, .28, .16)
    for sx in (-1, 1):
        x = sx * .165
        turning = [(.0125, 0), (.014, .02), (.0125, .06), (.017, .15), (.018, .2), (.0145, .215), (.0175, .225), (.0175, .235), (.0145, .245), (.019, .3), (.0185, .42)]
        thing = lathe([(0, 0), *turning, (0, .42)], "#ffffff", (sx * .185, 0, .17), sides=10)
        made.append(wood(bend(thing, lambda p: Vector((p.x - sx * .025 * p.y / .42, p.y, p.z - .012 * p.y / .42))), tone, "y"))
        # The back posts run from the floor to the top, bent back above the seat.
        post = [(x + sx * .012, 0, -.205), (x + sx * .006, .22, -.185), (x, .44, -.18), (x, .6, -.192), (x, .8, -.225), (x, .93, -.255)]
        made.append(wood(tube(post, .0165, "#ffffff", sides=10, smooth=2), tone, "y"))
        made.append(wood(lathe([(.0165, 0), (.011, .005), (.0165, .014), (.0165, .022), (.008, .031), (0, .033)], "#ffffff", (x, .928, -.2545), (-10, 0, 0), sides=12), tone, "y"))
        for y, z0, z1 in ((.17, .172, -.19), (.27, .168, -.186)):
            made.append(wood(tube([(sx * .175, y, z0), (sx * .172, y, z1)], .009, "#ffffff", sides=8), tone, "z"))
    for y, z in ((.21, .172), (.24, -.187)):
        made.append(wood(tube([(-.17, y, z), (.17, y, z)], .0095, "#ffffff", sides=8), tone, "x"))
    # Slats that curve round a back.
    for k, y in enumerate((.56, .69, .82)):
        z = -.189 - (y - .56) * .19
        rings = []
        for i in range(9):
            u = i / 4 - 1
            tall = .058 + .012 * (1 - u * u) * (k + 1) / 2
            zz = z - .028 * (1 - u * u)
            rings.append([(u * .162, y, zz + .006), (u * .162, y + tall, zz + .002), (u * .162, y + tall + .003, zz - .004), (u * .162, y + tall, zz - .01), (u * .162, y, zz - .006)])
        made.append(wood(loft(rings, "#ffffff", low=True, high=True), tone, "x"))
    # The seat, wider at the front, hollowed where one sits.
    seat = box((.43, .032, .42), (0, .418, 0), "#ffffff", r=.013, steps=2)
    modify(seat, "SUBSURF", levels=1, subdivision_type="SIMPLE")

    def scoop(p):
        hollow = .011 * math.exp(-((p.x / .13) ** 2 + ((p.z + .03) / .12) ** 2)) if p.y > .016 else 0
        return Vector((p.x * (.93 + .12 * (p.z + .21) / .42), p.y - hollow, p.z))
    made.append(wood(bend(seat, scoop), tone, "x"))
    return shade(made, .06, .5)


def coffee_table():
    made = [board((1.05, .024, .5), (0, .371, 0), WALNUT, .009), board((.95, .03, .4), (0, .341, 0), WALNUT, .003), board((.84, .014, .34), (0, .15, 0), WALNUT, .005)]
    for sx in (-1, 1):
        made.append(wood(tube([(sx * .43, .158, -.19), (sx * .43, .158, .19)], .008, "#ffffff", sides=8), WALNUT, "z"))
        for sz in (-1, 1):
            made += leg((sx * .43, 0, sz * .185), .345, .019, .011, WALNUT, (sx * .045, sz * .035))
    return shade(made, .1, .5)


def table(w, d, tall, tone, thick=.028, apron=.09, drawer=False):
    """A table with square tapered legs and an apron. Its top is at `tall`."""
    made = [board((w, thick, d), (0, tall - thick, 0), tone, .009)]
    lx, lz = w / 2 - .05, d / 2 - .05
    for sx in (-1, 1):
        made.append(board((.018, apron, 2 * lz - .04), (sx * (lx + .004), tall - thick - apron, 0), tone, .002, along="z"))
        for sz in (-1, 1):
            low, high = .027, .05
            rings = [ring(k, k, .006, y, sx * lx, sz * lz, 1) for k, y in ((low - .004, 0), (low, .006), (high, tall - thick - apron - .03), (high, tall - thick))]
            made.append(wood(loft(rings, "#ffffff", low=True), tone, "y"))
    for sz in (-1, 1):
        made.append(board((2 * lx - .04, apron, .018), (0, tall - thick - apron, sz * (lz + .004)), tone, .002, along="x"))
    if drawer:
        made.append(board((w * .42, apron - .02, .014), (0, tall - thick - apron + .008, lz + .013), tone, .004, along="x"))
        made.append(knob((0, tall - thick - apron / 2, lz + .02)))
    return shade(made, .08, .5)


def folded(w, h, d, color, at=(0, 0, 0), seed=0):
    """A folded cloth, its fold at the front: a soft slab with the layers showing."""
    made, layers = [], 3
    for k in range(layers):
        t = h / layers
        thing = box((w * (1 - .015 * k), t * 1.06, d * (1 - .02 * ((k + seed) % 2))), (at[0], at[1] + t * k, at[2] + .003 * ((k * 2 + seed) % 3 - 1)), "#ffffff", r=t * .46, steps=2)
        modify(thing, "SUBSURF", levels=1, subdivision_type="SIMPLE")
        made.append(cloth(rumple(thing, .0035, .06, seed + k), color))
    return made


def chest(w, h, d, rows, columns, foot, paint_, metal=False, holds=None, pull="knob"):
    """As `chest` in suburb_props.py has it: the body, and one drawer with its face's middle at the origin."""
    tone = paint_ if isinstance(paint_, tuple) else None
    def b_(size, at, r=.002, along=None, turn=(0, 0, 0)):
        thing = box(size, at, "#ffffff" if tone else paint_, r=r, steps=1 if r < .004 else 2, turn=turn)
        return wood(thing, tone, along) if tone else thing
    face_h, face_w, body = (h - foot - .06) / rows, (w - .05) / columns, []
    body += [b_((.018, h - foot - .02, d - .02), (s * (w / 2 - .009), foot, -.01), along="y") for s in (-1, 1)]
    body += [b_((w - .03, .018, d - .03), (0, foot, -.012), along="x"), b_((w - .03, h - foot - .03, .008), (0, foot, -d / 2 + .006))]
    if metal:
        body.append(b_((w, .02, d - .01), (0, h - .02, 0), .005))
    else:
        body += [b_((w + .034, .02, d + .03), (0, h - .02, .002), .007, "x"), b_((w + .012, .014, d + .012), (0, h - .033, 0), .004, "x")]
    z = d / 2 - .016
    for r in range(rows + 1):
        y = foot + .02 + face_h * r
        body.append(b_((w - .034, .014, .02), (0, y - .007, z - .004), .001, "x"))
    if columns > 1:
        body.append(b_((.016, h - foot - .05, .02), (0, foot + .01, z - .004), .001, "y"))
    if foot > .05:
        for sx in (-1, 1):
            for sz in (-1, 1):
                if tone:
                    body += leg((sx * (w / 2 - .045), 0, sz * (d / 2 - .045)), foot + .002, .021, .012, tone, (sx * .02 * min(1, foot * 3), sz * .012))
                else:
                    body.append(lathe([(0, 0), (.013, 0), (.016, .01), (.02, .03), (.027, foot * .7), (.022, foot * .85), (.028, foot), (0, foot)], paint_, (sx * (w / 2 - .035), 0, sz * (d / 2 - .04)), sides=14))
    fw, fh, deep = face_w - .015, face_h - .015, d - .06
    made = [b_((fw, fh, .016), (0, -fh / 2, -.002), .005, "x")]
    if not metal and pull == "knob":
        made.append(frame_round(fw - .05, fh - .05, 0, .0062, [(0, 0), (.002, .0022), (.006, .0022), (.008, 0)], "#ffffff" if tone else paint_) if not tone else wood(frame_round(fw - .05, fh - .05, 0, .0062, [(0, 0), (.002, .0022), (.006, .0022), (.008, 0)], "#ffffff"), tone, "x"))
    side_h = fh * .72
    for s in (-1, 1):
        made.append(board((.01, side_h, deep), (s * (fw / 2 - .018), -fh * .36, -deep / 2 - .008), PINE, .001, along="z"))
    made += [board((fw - .036, side_h, .01), (0, -fh * .36, -deep - .003), PINE, .001, along="x"), board((fw - .036, .006, deep - .01), (0, -fh * .36, -deep / 2 - .006), PINE, .0005, along="z")]
    spots = (-.25 * fw, .25 * fw) if fw > .6 else (0,)
    for x in spots:
        if metal:
            made.append(cut_out(rounded(.1, .036, .006), .006, STEEL, (x, -.02, .008), r=.002))
            made.append(box((.09, .012, .02), (x, -.012, .016), STEEL, r=.005))
            made.append(frame_round(.08, .04, .06, .006, [(0, 0), (0, .004), (.004, .004), (.004, .001)], STEEL, x, True))
            made.append(box((.066, .026, .001), (x, .047, .0075), "#f1ead8 r0.9"))
            if len(spots) == 1:
                made.append(lathe([(.009, 0), (.009, .003), (.007, .004), (0, .004)], STEEL, (fw / 2 - .03, fh / 2 - .035, .006), (90, 0, 0), sides=14))
        else:
            made.append(lathe([(.017, 0), (.0165, .002), (.013, .003), (.006, .0035)], BRASS, (x, 0, .006), (90, 0, 0), sides=16))
            made.append(knob((x, 0, .0085), BRASS, .0135))
    return shade(body, .08, .5), shade(made, .04, .5)


def wardrobe():
    """Its doors are apart: see suburb_kitchen/fronts.glb for the like."""
    w, h, d, white = 1.0, 1.95, .55, WHITE
    made = [box((.02, h - .09, d), (s * (w / 2 - .01), .07, 0), white, r=.002, steps=1) for s in (-1, 1)]
    made += [box((w - .03, .02, d), (0, .08, 0), white), box((w - .03, h - .1, .01), (0, .08, -d / 2 + .006), white), box((w, .02, d), (0, h - .05, 0), white)]
    made += [box((w + .01, .075, d + .008), (0, 0, 0), white, r=.004, steps=1)]
    corn = [(0, 0), (.004, .0), (.006, .012), (.014, .02), (.018, .034), (.03, .042), (.032, .055), (0, .055)]
    path = [((-w / 2, h - .055, -d / 2), (-1, 0, 0)), ((-w / 2, h - .055, d / 2), (-1, 0, 1)), ((w / 2, h - .055, d / 2), (1, 0, 1)), ((w / 2, h - .055, -d / 2), (1, 0, 0))]
    made += [molding([(at, out, (0, 1, 0)) for at, out in path], corn, white), box((w, .006, d), (0, h - .008, 0), white)]
    made.append(box((.035, h - .2, .02), (0, .09, d / 2 - .012), white, r=.002, steps=1))
    made += [tube([(-w / 2 + .02, 1.74, 0), (w / 2 - .02, 1.74, 0)], .0125, STEEL, sides=12)]
    made += [lathe([(.024, 0), (.024, .004), (.018, .006)], STEEL, (s * (w / 2 - .02), 1.74, 0), (0, 0, 90 * s), sides=14) for s in (-1, 1)]
    made += [box((w - .04, .016, .34), (0, 1.83, -.09), white, r=.002, steps=1)]
    # The big sides have points only at their corners, so shading those would gray the whole side.
    return made[:2] + shade(made[2:], .15, .5)


def garment(x, kind, color, seed):
    """A shirt, a dress or a jacket on a wire hanger, side on to the door."""
    half, long = .205, {"shirt": .74, "dress": 1.05, "jacket": .84}[kind]
    n, rows = 18, []
    top = 1.66
    outline = [(0, .045, .018), (.02, .06, .024), (.045, .13, .03), (.075, half * .97, .033), (.12, half, .034), (.3, half * .95, .03), (.55, half * .97, .032), (long * .85, half * (1.22 if kind == "dress" else 1.0), .036), (long, half * (1.3 if kind == "dress" else 1.01), .037)]
    for down, wide, thick in outline:
        row = []
        for i in range(n):
            a = math.tau * i / n
            ca, sa = math.cos(a), math.sin(a)
            fold = 1 + (.32 * math.sin(a * 5 + seed) + .22 * math.sin(a * 9 + seed * 2)) * min(1, down * 1.6)
            row.append((x + thick * .72 * (abs(ca) ** .8) * math.copysign(1, ca) * fold, top - down + .006 * math.sin(a * 4 + seed) * (down > .5), wide * sa * (1 + .02 * math.sin(a * 7 + seed))))
        rows.append(row)
    body = cloth(loft(rows, "#ffffff", crease=80), color)
    made = [body]
    for s in (-1, 1):  # Sleeves hang down beside.
        length = .52 if kind == "jacket" else (.18 if kind == "dress" else .5)
        rows = []
        for k in range(4):
            t = k / 3
            row = []
            for i in range(9):
                a = math.tau * i / 9
                r = (.036 - .012 * t) * (1 + .16 * math.sin(a * 3 + seed + k))
                row.append((x + math.cos(a) * r * .8 + .012 * math.sin(seed + s), top - .085 - t * length - .012 * math.cos(a), s * (half * (.93 + .09 * min(1, t * 3)) + math.sin(a) * r * .8)))
            rows.append(row)
        made.append(cloth(loft(rows, "#ffffff", crease=80, low=True, high=True), color))
    if kind != "dress":
        made.append(cloth(lathe([(.047, 0), (.05, .008), (.047, .02), (.043, .022), (.042, .01)], "#ffffff", (x, top - .008, .0), sides=14), tuple_dark(color, .93)))
        made[-1].scale = (.62, 1, 1)
        bpy.context.view_layer.update()
    wire = "#b9bcc0 r0.3 m0.9"
    hook = [(x, top - .012, 0), (x, top + .045, 0), (x, top + .062, .012), (x, top + .082, .016), (x, top + .096, 0), (x, top + .09, -.015)]
    made += [tube(hook, .0018, wire, sides=5, smooth=2)]
    return made


def clothes():
    made, x = [], -.42
    for i, (kind, color) in enumerate((("shirt", "#f1efe8"), ("shirt", "#f1efe8"), ("shirt", "#dfe7ee"), ("dress", "#c98a7d"), ("dress", "#8fa9bb"), ("jacket", "#5d5a52"), ("shirt", "#f1efe8"), ("dress", "#e3d5b8"), ("jacket", "#3d4a5c"))):
        made += garment(x, kind, color, i * 1.7)
        x += .094 + .012 * (i % 3 - 1)
    for i in range(3):
        made += folded(.27, .055, .24, ("#e3d5b8", "#7a93a8", "#f1efe8")[i], (-.3 + .3 * i, 1.847, -.09), i)
    return shade(made, .1, .6)


def bed(wide):
    """Frame, bedding and cover. The cover is white, for the script to dye. Pillows are at -z."""
    long, frame_, white = 1.95, [], WHITE
    # A headboard with a bowed top between posts, and a lower footboard.
    for z, tall, posts in ((-long / 2 - .02, .86, 1.0), (long / 2 + .02, .42, .54)):
        for s in (-1, 1):
            frame_.append(lathe([(0, 0), (.018, 0), (.02, .02), (.02, .1), (.024, .11), (.024, posts - .15), (.019, posts - .14), (.026, posts - .125), (.026, posts - .11), (.017, posts - .1), (.021, posts - .08), (.027, posts - .05), (.02, posts - .018), (0, posts - .008)], white, (s * (wide / 2 + .02), 0, z), sides=14))
        n, w2 = 12, wide / 2 + .005
        top = [(w2 * (1 - 2 * i / n), tall - .1 + .1 * math.cos(math.pi / 2 * (1 - 2 * i / n)) ** .7) for i in range(1, n)]
        face = [(-w2, tall - .16), (-w2, .2), (w2, .2), (w2, tall - .16), (w2, tall - .12), *top, (-w2, tall - .12)]
        frame_.append(cut_out(face, .026, white, (0, 0, z), r=.006))
        inner = [(x_ * .86, .3 + (y - .2) * .8) for x_, y in face]
        if z < 0:
            frame_.append(cut_out(inner, .034, white, (0, .02, z), r=.005))
    for s in (-1, 1):
        frame_.append(box((.022, .13, long), (s * (wide / 2 + .008), .2, 0), white, r=.004, steps=1))
    shade(frame_, .08, .5)
    sheets = []
    base = box((wide - .02, .17, long - .03), (0, .2, 0), "#ffffff", r=.02)
    sheets.append(cloth(base, "#d9d2c0"))
    mattress = box((wide - .02, .19, long - .05), (0, .365, 0), "#ffffff", r=.06, steps=3)
    sheets.append(cloth(mattress, "#f4f1e8"))
    for x in ((-wide / 4, wide / 4) if wide > 1.2 else (0,)):
        p = seat_cushion(.58, .11, .36, (x, .60, -long * .385), "#f7f5ee", (17, 3 * (1 if x > 0 else -1), 0), .75, corded=False)
        sheets += p
    # The sheet folded back over the cover.
    def lay_over(thing, top, z0, z1, drop, soft, hem=0.0):
        half = wide / 2 + .012
        def fall(p):
            u, t = p.x, (p.z + .5)
            across = u * 2 * (half + drop)
            z = z0 + (z1 - z0) * t
            s = 1 if across > 0 else -1
            over = max(0, abs(across) - (half - .05))
            puff = .022 * (1 - min(1, abs(across) / half) ** 4) + .003 * math.sin(across * 11 + z * 5) * soft + .003 * math.sin(z * 13 + across * 3) * soft
            r = .05
            if over <= 0:
                return Vector((across, top + puff, z))
            arc = r * math.pi / 2
            if over < arc:
                a = over / r
                return Vector((s * (half - .05 + r * math.sin(a)), top - r * (1 - math.cos(a)) + puff * (1 - a / 1.6), z))
            down = over - arc
            wave = (.012 * math.sin(z * 17 + s) + .007 * math.sin(z * 31 + 2 * s)) * min(1, down * 6) * soft
            return Vector((s * (half + .004 + abs(wave) + down * .05), top - r - down + hem * math.sin(z * 9) * .004, z))
        bend(thing, fall)
        return thing
    cover = sheet((1, 1), "#ffffff", parts=(28, 26))
    lay_over(cover, .575, -long * .19, long / 2 - .008, .25, 1.0, 1)
    modify(cover, "SOLIDIFY", thickness=.012, offset=-1)
    cover.data.shade_smooth()
    cover = cloth(cover, "#ffffff")
    fold = sheet((1, 1), "#ffffff", parts=(26, 5))
    lay_over(fold, .586, -long * .255, -long * .165, .24, .7)
    modify(fold, "SOLIDIFY", thickness=.014, offset=-1)
    fold.data.shade_smooth()
    sheets.append(cloth(fold, "#f4f1e8"))
    # Tufted lines across the cover.
    mesh_tint = Vector((1, 1, 1))
    tint(cover, lambda p, c: mesh_tint * (.86 if (abs((p.x * 7.5) % 1 - .5) < .1) else 1.0))
    shade([cover], .06, .45)
    shade(sheets, .08, .5)
    return frame_, sheets, [cover]


def picture():
    """A print of the model home in a wooden frame, .66 by .5, its back on the wall."""
    made = [wood(frame_round(.66, .5, .25, 0, [(0, 0), (0, .016), (.004, .021), (.012, .022), (.02, .017), (.026, .0165), (.03, .012), (.033, .008), (.034, .0045)], "#ffffff"), WALNUT)]
    made.append(frame_round(.592, .432, .25, 0, [(0, .0046), (0, .0066), (.05, .0066), (.052, .0048)], "#f3eee0 r0.9"))
    # The print is cut paper of a few colors, soft at the edges like a lithograph.
    def flat(points, z, color): return cut_out(points, .0004, color, (0, .25, z))
    w, h = .245, .165
    sky = sheet((w * 2, h * 2), "#ffffff r0.9", (0, .25, .0040), (90, 0, 0), (10, 16))
    warm, pale, blue_ = (Vector(kit._linear(c)) for c in ("#eeb98f", "#efd9b8", "#9fb8c8"))
    tint(sky, lambda p, c: (warm.lerp(pale, min(1, max(0, (p.y - .2) / .1))) if p.y < .3 else pale.lerp(blue_, min(1, (p.y - .3) / .12))))
    made.append(sky)
    hill = [(-w, -.16)] + [(-w + 2 * w * i / 20, -.035 + .02 * math.sin(i * .5 + 1) + .008 * math.sin(i * 1.3)) for i in range(21)] + [(w, -.16)]
    lawn = [(-w, -.165)] + [(-w + 2 * w * i / 12, -.075 + .006 * math.sin(i * .8)) for i in range(13)] + [(w, -.165)]
    made += [flat(hill, .0044, "#7f9c74 r0.9"), flat(lawn, .0048, "#6b9450 r0.9"), flat([(-.02, -.165), (.09, -.165), (.062, -.075), (.04, -.075)], .0052, "#cfc6b2 r0.9")]
    made += [flat([(-.085, -.076), (.125, -.076), (.125, .02), (-.085, .02)], .0052, "#ecd9a0 r0.9"), flat([(-.105, .018), (.145, .018), (.115, .072), (-.075, .072)], .0056, "#6d6a72 r0.9"), flat([(.02, -.076), (.075, -.076), (.075, -.02), (.0475, .002), (.02, -.02)], .0056, "#f3efe2 r0.9")]
    made += [flat([(.035, -.076), (.06, -.076), (.06, -.022), (.035, -.022)], .006, "#8c2f2b r0.9"), flat(rounded(.03, .06, .001, .09, .1), .0050, "#a5604a r0.9")]
    for x in (-.055, -.012, .1):
        made += [flat(rounded(.027, .036, .001, x, -.025), .0056, "#f7f3e6 r0.9"), flat(rounded(.021, .03, .001, x, -.025), .006, "#ffd27a r0.9" if x > .05 else "#56636e r0.9")]
    for k, (x, y, r) in enumerate(((-.17, -.02, .045), (.2, -.03, .035), (-.2, -.045, .03))):
        made += [flat([(x - .004, -.09), (x + .004, -.09), (x + .003, y), (x - .003, y)], .0053 + .0008 * k, "#6a5341 r0.9"), flat([(x + r * math.cos(a) * (1 + .1 * math.sin(5 * a)), y + r * math.sin(a) * (1 + .1 * math.sin(5 * a))) for a in (math.tau * i / 26 for i in range(26))], .0057 + .0008 * k, "#4f7a42 r0.9")]
    return shade(made[:2], .03, .5) + made[2:]


def rug():
    """A woven rug with borders and a fringe."""
    w, d = 2.2, 1.5
    thing = sheet((w, d), "#ffffff", (0, .012, 0), parts=(56, 38))
    bands = [(0, "#b0705c"), (.08, "#e3d5b8"), (.12, "#b0705c"), (.155, "#e3d5b8"), (.2, "#7d8f8b"), (.5, "#7d8f8b"), (.5, "#e3d5b8")]
    tones = [(b0, Vector(kit._linear(c))) for b0, c in bands]

    def weave(p, c):
        edge = min(w / 2 - abs(p.x), d / 2 - abs(p.z))
        tone = [t for b0, t in tones if edge >= b0 - 1e-4][-1]
        if edge > .5:
            return tone
        if .23 < edge < .47:  # Diamonds along the field.
            k = abs((p.x * 4.5) % 1 - .5) + abs((p.z * 4.5) % 1 - .5)
            return tone * .82 if k < .28 else tone
        return tone
    lay(thing)
    paint(thing, "suburb_fabric")
    tint(thing, weave)
    made = [thing, cloth(box((w, .01, d), (0, .001, 0), "#ffffff"), "#8a5a4a")]
    rng = 0
    for s in (-1, 1):
        for i in range(74):
            z = -d / 2 + d * (i + .5) / 74
            rng = (rng * 1103515245 + 12345) % 2 ** 31
            lean = (rng / 2 ** 31 - .5) * .016
            t = sheet((.05, .013), "#ffffff", (s * (w / 2 + .024), .006, z), (0, math.degrees(lean * 20), 0), (1, 1))
            made.append(cloth(t, "#e9dfc8"))
    return made


def television():
    """A set on legs. The glass is apart, for the picture; its edge hides behind the mask."""
    made = []
    x0, y0, z = -.085, .7, .2255
    def standing(a, c, r, at_z, x=0.0, y=.68): return [(x + px, y + py, at_z) for px, py in rounded(a, c, r, 0, 0, 5)]
    shell = loft([standing(.70, .52, .03, -.24), standing(.74, .56, .035, -.21), standing(.78, .6, .035, -.19), standing(.78, .6, .035, .205), standing(.772, .592, .032, .213), standing(.742, .562, .02, .213), standing(.736, .556, .018, .2)], "#ffffff", low=True, crease=40)
    made.append(wood(shell, (.4, .25, .16), "x"))
    # The face, in dark lacquer, with the hole for the tube and a rounded gold mask round it.
    made.append(cut_out(rounded(.738, .558, .018, 0, 0), .012, "#2c2722 r0.3", (0, .68, .2), r=.001, holes=[rounded(.53, .43, .06, x0, .02)]))
    made.append(loft([standing(.546, .446, .068, .2065, x0, y0), standing(.546, .446, .068, .218, x0, y0), standing(.536, .436, .064, .223, x0, y0), standing(.518, .418, .058, .222, x0, y0), standing(.496, .396, .05, .205, x0, y0)], "#cbb98e r0.3 m0.9"))
    # The speaker: gold cloth behind bars.
    made += [box((.12, .15, .002), (.27, .485, .206), "#b59a63 r0.9"), *[box((.12, .004, .01), (.27, .497 + .0165 * k, .2065), "#cbb98e r0.3 m0.9", r=.0015, steps=1) for k in range(9)]]
    made.append(frame_round(.13, .16, .56, .206, [(0, 0), (0, .008), (.005, .008), (.006, 0)], "#cbb98e r0.3 m0.9", .27))
    made += [lathe([(.05, 0), (.05, .003), (.046, .0045), (0, .0045)], "#cbb98e r0.3 m0.9", (.27, .83, .206), (90, 0, 0), sides=32)]
    for i in range(12):
        a = math.tau * i / 12
        made.append(box((.002, .007, .001), (.27 + .043 * math.sin(a), .83 + .043 * math.cos(a) - .0035, .2107), "#2c2722 r0.3", turn=(0, 0, -math.degrees(a))))
    # Legs, antenna and the back.
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += leg((sx * .27, 0, sz * .14), .385, .02, .011, WALNUT, (sx * .06, sz * .042))
    made += [box((.62, .02, .34), (0, .372, 0), "#3a2c20 r0.5", r=.004, steps=1)]
    made.append(loft([oval(.15, .1, .979, 0, -.05), oval(.145, .096, .99, 0, -.05), oval(.09, .06, 1.006, 0, -.05), oval(.05, .034, 1.01, 0, -.05)], "#2c2722 r0.3", high=True))
    for s in (-1, 1):
        a, c = Vector((s * .012, 1.004, -.05)), Vector((s * .3, 1.36, -.12))
        for k, r in enumerate((.0036, .0028, .002)):
            made.append(tube([tuple(a.lerp(c, k / 3)), tuple(a.lerp(c, (k + 1) / 3))], r, STEEL, sides=6))
        made.append(lathe([(0, -.005), (.004, -.003), (.005, 0), (.004, .003), (0, .005)], STEEL, tuple(c), sides=8))
    shade(made, .05, .5)
    # The glass bulges. Its picture is laid flat over it.
    glass = sheet((.51, .41), "#ffffff r0.1", (x0, y0, .2), (90, 0, 0), (10, 8))
    for dot in glass.data.vertices:
        dot.co.z = .022 * (1 - (dot.co.x / .3) ** 2 - (dot.co.y / .26) ** 2)
    uv = glass.data.uv_layers.active or glass.data.uv_layers.new(name="UVMap")
    for loop in glass.data.loops:
        c = glass.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (c.x / .51 + .5, c.y / .41 + .5)
    dials = lathe([(.03, 0), (.031, .003), (.031, .016), (.028, .019), (.012, .02), (0, .02)], "#d8c79c r0.3 m0.9", (0, 0, 0), (90, 0, 0), sides=24)
    pointer = box((.008, .05, .012), (0, -.025, .018), "#2c2722 r0.3", r=.003)
    return made, [glass], shade([dials, pointer], .02, .4)


def ceiling_lamp():
    """The canopy and the shade, with y = 0 at the ceiling."""
    canopy = shade([lathe([(.09, 0), (.092, -.008), (.085, -.022), (.05, -.03), (.02, -.032)], "#e9e4d8 r0.5", sides=32), lathe([(0, -.118), (.006, -.117), (.01, -.112), (.007, -.107), (.014, -.102), (.016, -.098), (0, -.098)], BRASS, sides=16), lathe([(.158, -.028), (.166, -.03), (.166, -.038), (.158, -.04)], BRASS, sides=40)], .03, .4)
    glass = [lathe([(0, -.1), (.03, -.099), (.08, -.09), (.125, -.072), (.152, -.052), (.158, -.038), (.156, -.03)], "#fbf3e2 r0.3", sides=36)]
    return canopy, glass


def switch():
    """A plate with two screws, and its toggle."""
    plate = [cut_out(rounded(.07, .115, .006), .006, "#efe9dc r0.3", (0, 0, .003), r=.0022), cut_out(rounded(.014, .028, .002), .002, "#cfc8b8 r0.3", (0, 0, .0062))]
    plate += [lathe([(.0035, 0), (.003, .0012), (0, .0014)], "#d8d2c4 r0.3", (0, y, .006), (90, 0, 0), sides=10) for y in (-.03 * 1.0, .03)]
    toggle = [loft([ring(.0095, .009, .003, 0, 0, 0, 2), ring(.0085, .0075, .003, .012, 0, 0, 2), ring(.007, .006, .0025, .0165, 0, 0, 2)], "#f8f4ea r0.3", turn=(90, 0, 0), low=True, high=True)]
    return shade(plate, .01, .4), toggle


GROUPS = {}


def group(make):
    GROUPS[make.__name__] = make
    return make


@group
def seats():
    export(WHERE + "seats.glb", {"sofa": sofa(1.9, 3, GREEN), "armchair": sofa(.86, 1, RED), "chair": dining_chair()})
    return {"sofa": (-.7, 0), "armchair": (1.1, 0), "chair": (1.95, 0)}, (1.3, 1.5, 3.4), (.4, .4, 0)


@group
def tables():
    export(WHERE + "tables.glb", {"coffee_table": coffee_table(), "dinner": table(.95, 1.7, .745, (.46, .28, .16), .03, .1), "table": table(1.3, .75, .755, WALNUT, drawer=True), "desk": table(1.0, .5, .755, WALNUT, drawer=True)})
    return {"coffee_table": (-1.8, 0), "dinner": (-.5, 0), "table": (.9, 0), "desk": (2.3, 0)}, (.6, 2.1, 4.2), (.2, .3, 0)


@group
def chests():
    out = {}
    for name, how in {"dresser": (1.0, .86, .45, 3, 2, .08, WHITE), "nightstand": (.42, .55, .38, 2, 1, .08, WHITE), "console": (.9, .78, .28, 1, 2, .55, WALNUT), "sideboard": (1.4, .82, .42, 2, 2, .12, WALNUT), "files": (.45, 1.1, .5, 3, 1, .02, "#7f8a80 r0.5", True)}.items():
        out[name], out[name + "_drawer"] = chest(*how)
    export(WHERE + "chests.glb", out)
    spots = {"dresser": (-1.9, 0), "dresser_drawer": (-2.14, .2 + .06 + .12 - .2), "nightstand": (-.9, 0), "console": (0, 0), "sideboard": (1.4, 0), "files": (2.6, 0), "files_drawer": (2.6, 0), "sideboard_drawer": (0, 0)}
    return {k: spots.get(k, (9, 0)) for k in out}, (.3, 1.6, 4.6), (.3, .4, 0)


@group
def closet():
    export(WHERE + "wardrobe.glb", {"wardrobe": wardrobe(), "clothes": clothes()})
    return {}, (.9, 1.6, 2.6), (0, 1.1, 0)


@group
def beds():
    out = {}
    for name, wide in (("double", 1.3), ("single", .95)):
        out[name], out[name + "_sheets"], out[name + "_cover"] = bed(wide)
    export(WHERE + "beds.glb", out)
    return {k: (-.9 if "double" in k else .8, 0) for k in out}, (2.0, 1.9, 3.2), (0, .4, 0)


@group
def small():
    body, glass, dial = television()
    canopy, dome = ceiling_lamp()
    plate, toggle = switch()
    export(WHERE + "small.glb", {"picture": picture(), "rug": rug(), "television": body, "screen": glass, "dial": dial, "canopy": canopy, "dome": dome, "plate": plate, "toggle": toggle, "finial": [lathe([(.011, 0), (.017, .002), (.017, .006), (.012, .01), (.01, .014), (.017, .02), (.022, .03), (.02, .04), (.012, .049), (.005, .053), (0, .056)], BRASS, turn=(0, 0, -90), sides=16), box((.012, .03, .066), (-.03, -.02, -.037), BRASS, r=.003, steps=1), box((.02, .06, .004), (-.03, -.035, -.068), BRASS, r=.0015, steps=1)]})
    return {"picture": (1.0, .9), "rug": (0, 0), "television": (-.3, 0), "screen": (-.3, 0), "canopy": (1.0, 1.9), "dome": (1.0, 1.9), "dial": (-.03, 0), "plate": (.6, 1.0), "toggle": (.6, 1.0)}, (.8, 1.4, 2.6), (.2, .75, 0)


if __name__ == "__main__":
    only = sys.argv[2:] or list(GROUPS)
    for name in only:
        start()
        spots, eye, to = GROUPS[name]()
        if len(sys.argv) > 1 and sys.argv[1] != "-":
            for one in bpy.context.scene.objects:
                if one.name in spots:
                    one.location = game(spots[one.name][0], spots[one.name][1], 0)
            see(sys.argv[1].replace(".png", f"_{name}.png"), eye, to, (1100, 700), 38)
