#!/usr/bin/env python3
"""The rest stop's doors, as they stand in game/props/reststop/room_door.gd and its neighbors.

  room      a motel room's door, hinged at x = 0, and its frame around an opening .97 by 2.12
  glass     the office's and the laundry's door, and `shop`, the store's, 5 cm wider
  inner     the doors inside the rooms, with frames for openings .80 and .85 wide
  front     a taken room: the outside of a door and a window with its curtain
  staff     the store's back door
"""
from motel_parts import *


def panel_door(width, height, finish, both=True):
    """Stiles and rails around two raised panels, x from .005 to `width` - .005."""
    left, right, low, top = .005, width - .005, .0075, height - .0075
    out = [box((right - left, top - low, .029), (width / 2, low, 0), finish, r=.002)]
    holes = [(.135, .36, .80, .90), (.135, 1.15, .80, 1.97)]
    for front in (1, -1) if both else (1,):
        plate = cut_out([(left, low), (right, low), (right, top), (left, top)], .0085, finish, (0, 0, front * .01825), r=.0022,
                        holes=[rounded(x2 - x1, y2 - y1, .004, (x1 + x2) / 2, (y1 + y2) / 2, steps=2) for x1, y1, x2, y2 in holes])
        out.append(plain(plate))
        for x1, y1, x2, y2 in holes:
            # The molding slopes down from the frame, then the field rises again.
            out.append(trim([(x1, y1, front * .0145), (x2, y1, front * .0145), (x2, y2, front * .0145), (x1, y2, front * .0145)][::front], [(.0015, 0), (.0015, .0068), (-.001, .0072), (-.006, .0062), (-.011, .0022), (-.013, 0)], finish, up=(0, 0, front), closed=True))
            field = box((x2 - x1 - .085, y2 - y1 - .085, .0065), ((x1 + x2) / 2, y1 + .0425, front * .0170), finish)
            out.append(plain(modify(field, "BEVEL", width=.0062, segments=1, limit_method="ANGLE")))
    return out


def furniture(width, front, key, z=.0225):
    """Knob, bolt and peephole on one face."""
    x = width - .078
    out = knob((x, 1.02, front * z), front, key=key) + deadbolt((x, 1.17, front * z), front, key=key)
    out.append(lathe([(0, 0), (.0105, 0), (.0105, .0025), (.0075, .0045), (.0062, .0035), (0, .0030)] if key else [(0, 0), (.011, 0), (.011, .004), (.008, .0055), (0, .0055)], BRASS, (width / 2, 1.50, front * .0185 if key else front * .0185), (90 * front, 0, 0), sides=16))
    if key:
        out.append(lathe([(.0058, 0), (0, .0008)], DARK, (width / 2, 1.50, front * .0216), (90 * front, 0, 0), sides=12))
    return out


def number_plate(width, z):
    """Enamel on steel with a bright edge, for figures .13 high."""
    y = 1.62
    out = [cut_out(rounded(.235, .118, .024, width / 2, y), .004, CHROME, (0, 0, z + .002), r=.0012),
           cut_out(rounded(.223, .106, .019, width / 2, y, steps=5), .0024, "#e3e2d2 r0.5", (0, 0, z + .0040), r=.0008)]
    return out + screws([(width / 2 + s * .101, y, z + .0052) for s in (-1, 1)], size=.0032)


def kick(width, z):
    plate = box((width - .07, .19, .0016), (width / 2, .035, z + .0008), "#a3abab r0.28 m1", r=.0006, steps=1)
    return [plate] + screws([(x, y, z + .0014) for x in (.05, width * .35, width * .65, width - .05) for y in (.05, .21)], STEEL, size=.0032)


def room_leaf(width=.95, height=2.1, both=True):
    out = panel_door(width, height, TEAL, both)
    out += kick(width, .0225) + number_plate(width, .0225) + furniture(width, 1, True)
    if both:
        out += furniture(width, -1, False)
        for y in (.27, 1.06, 1.84):
            out += hinge(y)
        # The latch and the bolt in the edge.
        for y, tall in ((.99, .058), (1.142, .055)):
            out.append(box((.0016, tall, .025), (width - .0052, y, 0), BRASS))
        out.append(box((.007, .016, .012), (width - .0035, 1.011, 0), BRASS, r=.002))
        # Chain guard: a slotted track, its plate on the frame side left off, and the chain hanging.
        out.append(cut_out(rounded(.105, .024, .006, width - .115, 1.36, steps=2), .0035, BRASS, (0, 0, -.0243), r=.001, holes=[rounded(.075, .006, .0028, width - .118, 1.36, steps=2)]))
        out += screws([(width - .115 + s * .046, 1.36, -.0262) for s in (-1, 1)], BRASS, (-90, 0, 0), .0025)
        # A felt sweep along the foot.
        out.append(box((width - .012, .03, .006), (width / 2, .0085, -.0255), STEEL, r=.0015, steps=1))
    return out


def _legs(half, top, z):
    return [(-half, 0, z), (-half, top, z), (half, top, z), (half, 0, z)]


OUTSIDE = [(0, 0), (0, .022), (-.006, .030), (-.016, .032), (-.022, .026), (-.044, .024), (-.050, .018), (-.050, 0)]
INSIDE = [(0, 0), (0, .009), (-.010, .013), (-.030, .016), (-.052, .017), (-.057, .013), (-.057, 0)]


def frame(opening, height, finish, outside, inside, stop=.013, back=None, gasket=True):
    """Casings on both faces of a wall, and the jambs with their stops. Doors turn toward -Z."""
    half = opening / 2
    out = []
    if outside:
        out.append(trim(_legs(half, height, outside), OUTSIDE, finish))
    if inside:
        out.append(trim(_legs(half, height, -inside)[::-1], INSIDE, finish, up=(0, 0, -1)))
    # The stop's face is where the closed leaf rests.
    front = outside or .1
    lip = [(0, 0), (0, front - .026), (stop, front - .026), (stop, 0)]
    out.append(trim(_legs(half, height, .026), lip, finish))
    if inside:
        rear = [(0, 0), (0, inside - .026), (.0035, inside - .026), (.0035, 0)]
        out.append(trim(_legs(half, height, -inside), rear, finish))
    if gasket:
        out.append(trim([(x * (1 - (stop + .001) / half) if x else x, y - (stop + .001 if y else 0), z) for x, y, z in _legs(half, height, .0245)], [(0, 0), (0, .009), (.004, .006), (.004, 0)], RUBBER))
    return out


def threshold(width, z=.0):
    """An aluminum saddle with ribs, low enough for the leaf to clear."""
    shape = [(.115, 0), (.108, .004), (.062, .011), (.056, .0085), (.050, .011), (.044, .0085), (.038, .011), (.030, .0055), (-.075, .0055), (-.112, 0)]
    saddle = trim([(-width / 2, 0, z), (width / 2, 0, z)], [(o, u) for o, u in shape], "#8f9797 r0.28 m1", up=(0, 1, 0))
    return [saddle] + screws([(x * width, .0055, z + .012) for x in (-.4, 0, .4)], STEEL, (0, 0, 0), .004)


ALUMINUM = "#b4bcbd r0.28 m1"


def glass_leaf(width, height=2.1):
    left, right, low, top = .005, width - .005, .0075, height - .0075
    stile, deep = .062, .042
    out = [box((stile, top - low, deep), (x, low, 0), ALUMINUM, r=.0025) for x in (left + stile / 2, right - stile / 2)]
    inner = right - left - 2 * stile
    out += [box((inner, tall, deep), (width / 2, y, 0), ALUMINUM, r=.0025) for y, tall in ((low, .19), (top - .075, .075))]
    # Beads and gaskets that hold the glass.
    x1, x2, y1, y2 = left + stile, right - stile, low + .19, top - .075
    for front in (1, -1):
        ring = [(x1, y1, 0), (x2, y1, 0), (x2, y2, 0), (x1, y2, 0)][::front]
        out.append(trim(ring, [(0, .005), (0, .0155), (-.008, .0145), (-.0085, .005)], ALUMINUM, up=(0, 0, front), closed=True))
        out.append(trim(ring, [(-.0085, .0035), (-.0085, .010), (-.0115, .0085), (-.0115, .0035)], RUBBER, up=(0, 0, front), closed=True))
    # Pull outside, push bar inside.
    x = width - .085
    out.append(tube([(x, .90, .021), (x, .90, .062), (x, .915, .072), (x, 1.125, .072), (x, 1.14, .062), (x, 1.14, .021)], .0095, CHROME, sides=14, smooth=4))
    out += [lathe([(0, 0), (.017, 0), (.017, .003), (.013, .006), (0, .006)], CHROME, (x, y, .021), (90, 0, 0), sides=20) for y in (.90, 1.14)]
    out += [tube([(left + stile * .5, 1.02, -.021), (left + stile * .5, 1.02, -.052), (left + stile * .5 + .02, 1.02, -.062), (right - stile * .5 - .02, 1.02, -.062), (right - stile * .5, 1.02, -.052), (right - stile * .5, 1.02, -.021)], .0105, CHROME, sides=14, smooth=4)]
    out += [lathe([(0, 0), (.019, 0), (.019, .003), (.014, .006), (0, .006)], CHROME, (q, 1.02, -.021), (-90, 0, 0), sides=20) for q in (left + stile * .5, right - stile * .5)]
    # The lock and the pivots.
    for front in (1, -1):
        out.append(lathe([(0, 0), (.0165, 0), (.0165, .003), (.013, .008), (.0115, .008), (0, .0075)], STEEL, (right - stile / 2, 1.235, front * .021), (90 * front, 0, 0), sides=20))
        out.append(box((.0016, .008, .001), (right - stile / 2, 1.231, front * .0288), DARK))
    out += [lathe([(0, 0), (.010, 0), (.010, .022), (0, .022)], STEEL, (.004, y, 0), sides=12) for y in (low - .003, top - .014)]
    return out


def glass_pane(width, height=2.1):
    return [box((width - .13, height - .27, .006), (width / 2, .19, 0), "glass")]


def shop_frame(opening, height, outside=.1, inside=.11):
    """Square aluminum sections, with the stop and its brush."""
    half = opening / 2
    face = lambda deep: [(0, 0), (0, deep), (-.002, deep + .002), (-.043, deep + .002), (-.045, deep), (-.045, 0)]
    out = [trim(_legs(half, height, outside), face(.012), ALUMINUM), trim(_legs(half, height, -inside)[::-1], face(.012), ALUMINUM, up=(0, 0, -1))]
    out.append(trim(_legs(half, height, .026), [(0, 0), (0, outside - .026), (.012, outside - .026), (.012, 0)], ALUMINUM))
    out.append(trim(_legs(half, height, -inside), [(0, 0), (0, inside - .026), (.0035, inside - .026), (.0035, 0)], ALUMINUM))
    out.append(trim([(x * (1 - .013 / half), y - (.013 if y else 0), z) for x, y, z in _legs(half, height, .0225)], [(0, 0), (0, .009), (.004, .006), (.004, 0)], RUBBER))
    return out


def inner_leaf(width, height=2.05, bolts=False):
    slab = plain(box((width - .01, height - .015, .038), (width / 2, .0075, 0), "reststop_veneer #8a5c38", r=.002))
    x = width - .068
    out = [slab]
    for front in (1, -1):
        out += knob((x, 1.02, front * .019), front, key=False)
        if bolts:
            out += deadbolt((x, 1.17, front * .019), front, key=False)
    out += [part for y in (.25, 1.78) for part in hinge(y, BRASS)]
    out.append(box((.0016, .058, .025), (width - .0052, .99, 0), BRASS))
    return out


def window_front():
    """The window of a taken room, 1.6 by 1.2 around x = .95, standing out 5 cm from its wall at z = -.015."""
    x, y, wide, tall, wall = .95, .90, 1.6, 1.2, -.015
    half = wide / 2
    corners = [(x - half, y, wall), (x - half, y + tall, wall), (x + half, y + tall, wall), (x + half, y, wall)]
    out = [trim(corners, [(.004, 0), (.004, .040), (-.006, .046), (-.018, .046), (-.024, .036), (-.046, .032), (-.052, .024), (-.052, 0)], WHITE)]
    out.append(box((wide + .15, .045, .085), (x, y - .045, wall + .0425), WHITE, r=.006))
    out.append(box((wide + .09, .07, .018), (x, y - .115, wall + .009), WHITE, r=.004))
    # Two sashes that slide, one behind the other.
    for left, right, z in ((x - half, x + .03, .010), (x - .03, x + half, -.003)):
        ring = [(left + .004, y + .004, z), (left + .004, y + tall - .004, z), (right - .004, y + tall - .004, z), (right - .004, y + .004, z)]
        out.append(trim(ring, [(0, 0), (0, .011), (.026, .011), (.029, .008), (.029, 0)], ALUMINUM, closed=True))
        out.append(trim(ring, [(.029, .002), (.029, .0065), (.0325, .005), (.0325, .002)], RUBBER, closed=True))
    out.append(box((.012, .07, .008), (x + .012, y + .55, .021), ALUMINUM, r=.002))
    return out


def curtain(wide, tall, x, y, z, deep=.011, folds=17, finish="#7f9e9e r0.9"):
    """Pleats in a sheet, with a picture laid over all of it."""
    cloth = sheet((wide, tall), finish, parts=(folds * 6, 5))
    lay(cloth)
    for loop in cloth.data.uv_layers.active.data:
        loop.uv = (loop.uv[0] / wide + .5, loop.uv[1] / tall + .5)
    gather = lambda p: Vector((p.x + x + .006 * math.sin(p.x * 41 + p.z * 1.2), y - p.z, z + deep * (.72 + .28 * math.sin(p.x * 9)) * math.sin(math.tau * folds * p.x / wide + .5 * math.sin(p.x * 7) + .25 * p.z)))
    bend(cloth, gather)
    return [sharpen(tidy(cloth), 180)]


def staff():
    """Pressed steel, seen from the store. The leaf is x from -.475 to .475 with its face at z = .025."""
    gray = "reststop_enamel #7c8a88"
    out = [plain(box((.95, 2.09, .05), (0, .008, 0), gray, r=.002))]
    out.append(trim(_legs(.483, 2.1, -.03), [(.010, 0), (.010, .050), (0, .050), (-.002, .078), (-.048, .078), (-.052, .072), (-.052, 0)], "reststop_enamel #8b9996"))
    x = .40
    out += knob((x, 1.0, .025), 1, STEEL) + [box((.88, .24, .0016), (0, .04, .0258), "#a3abab r0.28 m1", r=.0006, steps=1)]
    out += screws([(q, y, .0264) for q in (-.42, -.14, .14, .42) for y in (.055, .265)], STEEL)
    out += [lathe([(0, -.055), (.007, -.055), (.007, .055), (0, .055)], STEEL, (-.478, y, .031), sides=10) for y in (.25, 1.05, 1.85)]
    out.append(cut_out(rounded(.50, .115, .012, 0, 1.6, steps=3), .003, "#1d3b3b r0.5", (0, 0, .0265), r=.001))
    out += screws([(s * .235, 1.6, .028) for s in (-1, 1)], CHROME)
    out.append(lathe([(0, 0), (.022, 0), (.020, .010), (.012, .020), (0, .022)], RUBBER, (-.40, .012, .026), sides=12))
    return out


start()
parts = {
    "room": far(room_leaf()),
    "room_frame": far(frame(.97, 2.12, WHITE, .1, .11) + threshold(.97)),
    "glass": far(glass_leaf(.95)), "glass_pane": glass_pane(.95), "glass_frame": far(shop_frame(.97, 2.12) + threshold(.97)),
    "shop": far(glass_leaf(1.0)), "shop_pane": glass_pane(1.0), "shop_frame": far(shop_frame(1.0, 2.12) + threshold(1.0)),
    "inner": far(inner_leaf(.80)), "inner_frame": far(frame(.80, 2.05, WHITE, .1, .1, stop=.010, gasket=False)),
    "between": far(inner_leaf(.85, bolts=True)), "between_frame": far(frame(.85, 2.05, WHITE, .1, .1, stop=.010, gasket=False)),
}
if "look" in sys.argv:
    show = sys.argv[sys.argv.index("look") + 1:]
    for name, things in parts.items():
        for thing in things:
            thing.hide_render = name not in show
    at = {"face": ((.9, 1.4, 3.2), (.45, 1.05, 0), 45), "knob": ((1.05, 1.2, .55), (.85, 1.07, 0), 50), "back": ((-.1, 1.4, -3.0), (.45, 1.05, 0), 45), "edge": ((1.3, 1.25, -.5), (.88, 1.12, 0), 50)}
    for name, (eye, to, zoom) in at.items():
        look(f"/tmp/liminal/rs/door_{name}.png", eye, to, (480, 640), zoom)
else:
    export(OUT % ("doors", "doors"), parts)
    start()
    front = [t for t in room_leaf(both=False)]
    for thing in front:
        thing.matrix_world = Matrix.Translation(game(-.95 - .475, 0, -.009)) @ thing.matrix_world
    around = trim([(p[0] - .95, p[1], p[2]) for p in _legs(.483, 2.10, -.015)], [(.012, 0), (.012, .032), (.004, .036), (-.006, .046), (-.016, .048), (-.022, .042), (-.044, .040), (-.050, .034), (-.050, 0)], WHITE)
    sill = box((1.0, .012, .10), (-.95, 0, .035), "#8f9797 r0.28 m1", r=.004)
    export(OUT % ("front", "front"), {"front": far(front + [around, sill] + window_front()), "pane": [box((1.55, 1.15, .003), (.95, .925, .0125), "glass")], "curtain": far(curtain(1.56, 1.16, .95, 1.5, -.0005, deep=.008))})
    start()
    export(OUT % ("staff_door", "staff_door"), {"door": far(staff())})
