"""Shapes what stands on shelves and round tables on many floors: cartons, file boxes, books, tool boxes, chairs and benches.

    python3 tools/assets/store_things.py            # writes art/models/store_things/
    python3 tools/assets/store_things.py brush      # writes art/models/dig_brush/
    python3 tools/assets/store_things.py --look     # draws them to out/look/store_things.jpg

`stored`, `books_row` and the rest of tools/floors/made_things.py put them among a prop's boxes, stretched
to the size they need, so a few shapes do for every shelf. Everything stands on y = 0 and faces +Z.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *
import bmesh

CARD, OAK, LEATHER, CLOTH = "airport_card ", "lib_model_oak ", "lib_model_leather ", "lib_model_cloth "
IRON, STEEL, BRASS = "#1c1d1d r0.5 m0.6", "#a5a9a8 r0.35 m0.85", "#b8893e r0.35 m0.85"


def mix(a, b, t):
    return "#" + "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (1, 3, 5))


def dark(a, t):
    return mix(a, "#000000", t)


def flat(w, h, at, finish, turn=(0, 0, 0)):
    """A sheet of paper or tape standing up and facing +Z, by its middle. It has no back."""
    mesh = bpy.data.meshes.new("flat")
    mesh.from_pydata([tuple(game(x * w / 2, y * h / 2, 0)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
    return kit._add("flat", mesh, finish, at, turn, smooth=False)


def soft_box(w, h, d, finish, bulge=.008, seed=0, cuts=3, r=.004):
    """A box of card: its sides belly out a little, and no corner is quite where it should be."""
    thing = box((w, h, d), (0, 0, 0), finish)
    modify(thing, "SUBSURF", levels=cuts - 1, render_levels=cuts - 1, subdivision_type="SIMPLE")
    push = random.Random(seed)
    lean = [push.uniform(-1, 1) for _ in range(8)]

    def how(p):
        x, y, z = p.x / w * 2, p.y / h * 2 - 1, p.z / d * 2
        out = lambda a, b: (1 - a * a) * (1 - b * b) * bulge
        p.x += math.copysign(out(y, z), x) if abs(x) > .99 else 0
        p.z += math.copysign(out(x, y), z) if abs(z) > .99 else 0
        p.y -= out(x, z) * .8 if y > .99 else 0
        if y > .99:
            p.x += lean[0] * .003
            p.z += lean[1] * .003
            p.y -= .004 * max(0, lean[2] * x * z)
        return p
    bend(thing, how)
    return bevel(thing, r, 1, 40)


def card(w, h, d, tone, look="label", seed=0):
    """A carton taped shut along x, as it left the packer."""
    ink = CARD + dark(tone, .62)
    out = [soft_box(w, h, d, CARD + tone, seed=seed)]
    e = .0012
    top = h - .0045
    pale = mix(tone, "#ffffff", .16)
    out.append(box((w - .012, .0016, .0024), (0, top + .003, 0), CARD + dark(tone, .7)))
    for x in (-1, 1):  # The flaps' cut ends show as a pale edge on the short sides.
        out.append(box((.0016, .0022, d - .02), (x * (w / 2 - .0005), h - .0085, 0), CARD + pale))
    if look != "folded":
        tape = "#b99a62 r0.35" if look != "plain" else "#8d7348 r0.4"
        out.append(box((w + .002, .0012, .05), (0, h - .0012, 0), tape))
        for x in (-1, 1):
            out.append(box((.0012, .07, .05), (x * (w / 2 + .0006), h - .07, 0), tape))
    if look == "label":
        z = d / 2 + .0085
        out += [flat(min(.13, w * .42), min(.09, h * .4), (w * .16, h * .56, z), "#ece7da r0.75")]
        for i, k in enumerate((.86, .6, .74)):
            out.append(flat(min(.1, w * .33) * k, .006, (w * .16 - min(.1, w * .33) * (1 - k) / 2, h * .56 + .02 - i * .017, z + e / 2), "#4a4640 r0.8"))
        for x in (-.3, -.2):  # This way up.
            out.append(flat(.007, .035, (w * x, h * .3, z - .003), ink))
            thing = cut_out([(-.014, 0), (.014, 0), (0, .02)], .0006, ink, at=(w * x, h * .3 + .016, z - .003))
            out.append(thing)
    if look == "print":
        z = d / 2 + .0085
        for y in (.3, .72):
            out.append(flat(w * .5, .005, (0, h * y, z), ink))
        for k in (-1, 1):
            out.append(flat(.005, h * .42 + .005, (k * w * .25, h * .51, z), ink))
        for i, k in enumerate((.36, .26)):
            out.append(flat(w * k, .018, (0, h * (.58 - i * .13), z), ink))
        for x in (-1, 1):  # Holes to lift it by.
            hole = cut_out(rounded(.085, .026, .0129), .001, "#17110b r0.95", at=(x * (w / 2 + .006), h * .7, 0), turn=(0, 90, 0))
            out.append(hole)
    if look == "folded":  # Four flaps, each over the next.
        for k, (a, b, x, z) in enumerate(((w * .5, d, -w * .25, 0), (w, d * .5, 0, -d * .25), (w * .5, d, w * .25, 0), (w, d * .5, 0, d * .25))):
            flap = box((a - .008, .0035, b - .008), (x * .98, h - .003 + k * .0032, z * .98), CARD + mix(tone, "#ffffff", .05 * (k % 2)))
            flap.matrix_world = Matrix.Translation(game(0, 0, 0)) @ flap.matrix_world
            bend(flap, lambda p, k=k: Vector((p.x, p.y + .006 * (abs(p.x) / a * 2) * (abs(p.z) / b * 2), p.z)))
            out.append(flap)
    return shade(out, .06, .35, 16)


def file_box(tone, w=.4, h=.28, d=.32):
    """A box for papers with a lid, a bound edge and a card in a metal holder."""
    lid = h * .24
    out = [box((w - .012, h - .01, d - .012), (0, 0, 0), CARD + tone, r=.003, steps=1),
           box((w, lid, d), (0, h - lid, 0), CARD + mix(tone, "#ffffff", .07), r=.005, steps=2),
           box((w + .0014, .012, d + .0014), (0, h - lid - .0004, 0), CARD + dark(tone, .3), r=.001, steps=1)]
    z = d / 2 - .006
    for x in (-1, 1):  # Steel corners.
        for k in (-1, 1):
            out.append(box((.022, .022, .0022), (x * (w / 2 - .0165), .001, k * (z + .0008)), STEEL, r=.0008, steps=1))
            out.append(box((.0022, .022, .022), (x * (w / 2 - .0052), .001, k * (d / 2 - .0165)), STEEL, r=.0008, steps=1))
        out.append(cut_out(circle(.012, sides=14), .002, "#14110e r0.9", at=(x * (w / 2 - .0055), h * .45, 0), turn=(0, 90, 0)))
    out.append(cut_out(rounded(.112, .062, .004, steps=2), .003, BRASS, at=(0, h * .4, z + .0014), r=.0006, holes=[rounded(.096, .046, .002, steps=1)[::-1]]))
    out.append(flat(.1, .05, (0, h * .4, z + .0009), "#e9e2cf r0.8"))
    for i, k in enumerate((.07, .05)):
        out.append(flat(k, .005, ((k - .07) / 2, h * .4 + .008 - i * .014, z + .0014), "#4b443a r0.8"))
    return shade(out, .06, .4, 16)


def crate(tone, w=1.0, h=.8, d=.84, seed=0):
    """A packing case of boards with gaps between them, held by battens and nails."""
    push = random.Random(seed)
    wood = lambda k=0: OAK + dark(tone, max(0, .12 + push.uniform(-.1, .1) + k))
    out = [box((w - .07, h - .04, d - .07), (0, .02, 0), "#1c130b r0.95")]
    n = max(3, round(h / .19))
    high = (h - .03) / n
    for i in range(n):  # The sides' boards.
        y = .015 + i * high
        for k in (-1, 1):
            out.append(box((w - .04, high - .008, .018), (0, y, k * (d / 2 - .028)), wood(), r=.003, steps=1, turn=(0, 0, push.uniform(-.25, .25))))
            out.append(box((.018, high - .008, d - .076), (k * (w / 2 - .028), y, 0), wood(), r=.003, steps=1))
    m = max(3, round(d / .2))
    wide = d / m
    for i in range(m):
        out.append(box((w, .02, wide - .008), (0, h - .02, -d / 2 + wide * (i + .5)), wood(-.05), r=.003, steps=1))
    nail = lambda at, turn: lathe([(.005, 0), (.004, .0018), (0, .002)], "#5a5148 r0.6", at=at, turn=turn, sides=5)
    for k in (-1, 1):
        for x in (-1, 1):
            out.append(box((.075, h - .022, .02), (x * (w / 2 - .0385), 0, k * (d / 2 - .0095)), wood(.06), r=.003, steps=1))
            out.append(box((.02, h - .022, .07), (x * (w / 2 - .0095), 0, k * (d / 2 - .055)), wood(.06), r=.003, steps=1))
            for i in range(n):
                out.append(nail((x * (w / 2 - .04), .015 + (i + .5) * high, k * (d / 2 + .0005)), (90 * k, 0, 0)))
        out.append(box((w - .16, .07, .018), (0, 0, k * (d / 2 - .0105)), wood(.06), r=.003, steps=1))
        slope = math.degrees(math.atan2(h - .2, w - .19))
        out.append(box((math.hypot(w - .19, h - .2), .07, .014), (0, h / 2 - .035, k * (d / 2 - .0125)), wood(.06), r=.003, steps=1, turn=(0, 0, slope * k)))
    return shade(out, .08, .5, 16)


def lying(things):
    """Lays a standing book down: its spine still faces +Z and its front looks up."""
    for thing in things:
        thing.data.transform(thing.matrix_world)
        thing.matrix_world = Matrix.Identity(4)
        thing.data.transform(turned(0, 0, -90))
    low = min(v.co.z for t in things for v in t.data.vertices)
    for thing in things:
        thing.data.transform(Matrix.Translation((0, 0, -low)))
    return things


def book(tone, look, w=.04, h=.25, d=.17):
    """A closed book, standing with its spine to +Z."""
    cover = tone + " r0.65"
    page = "#d9ccab r0.85"
    n = 5
    # Seen from above: a rounded back, two boards and a hollow for the pages.
    back = [(math.sin(a) * w / 2, d / 2 - .007 + math.cos(a) * .007) for a in [math.pi / 2 - math.pi * i / (n - 1) for i in range(n)]]
    t = .0032
    rim = [(w / 2, -d / 2), *back, (-w / 2, -d / 2), (-w / 2 + t, -d / 2), (-w / 2 + t, d / 2 - .012), (w / 2 - t, d / 2 - .012), (w / 2 - t, -d / 2)]
    case = cut_out([(x, -z) for x, z in rim], h, cover, turn=(-90, 0, 0), at=(0, h / 2, 0))
    leaves = box((w - 2 * t, h - .008, d - .018), (0, .004, .0005), page)
    out = [case, leaves]
    front = lambda y, high, thick, finish: cut_out([(x, -z) for x, z in [(math.sin(a) * (w / 2 + thick), d / 2 - .007 + math.cos(a) * (.007 + thick)) for a in [math.pi / 2 * .92 - math.pi * .92 * i / (n - 1) for i in range(n)]]
                                                                       + [(-w / 2 + .004, d / 2 - .012), (w / 2 - .004, d / 2 - .012)]], high, finish, turn=(-90, 0, 0), at=(0, y, 0))
    if look == "bands":
        out += [front(h * y, .005, .0014, dark(tone, .12) + " r0.6") for y in (.2, .42, .64, .86)]
        out.append(front(h * .75, h * .13, .0005, "#a5844a r0.65"))
    else:
        out += [front(h * .7, h * .2, .0005, "#cdbf98 r0.65"), front(h * .12, .004, .0005, "#a5844a r0.65"), front(h * .9, .004, .0005, "#a5844a r0.65")]
    for thing in out:
        for one in thing.data.materials:  # One finish for all, so that a shelf of them draws at once.
            pass
    made, _ = kit.material("#ffffff r0.65")
    for thing in out:
        thing.data.materials.clear()
        thing.data.materials.append(made)
    return shade(out, .03, .3, 12)


def tool_box(tone):
    """A steel tool box with a peaked lid, 0.44 by 0.24 by 0.2."""
    w, h, d = .44, .2, .2
    body, lid = tone + " r0.45 m0.2", mix(tone, "#ffffff", .05) + " r0.45 m0.2"
    out = [box((w, .115, d), (0, 0, 0), body, r=.006, steps=2)]
    end = [(-d / 2 - .002, 0), (d / 2 + .002, 0), (d / 2 + .002, .022), (.03, .062), (-.03, .062), (-d / 2 - .002, .022)]
    out.append(cut_out(end, w + .004, lid, at=(0, .118, 0), turn=(0, 90, 0), r=.004))
    for x in (-1, 1):
        out += [box((.03, .036, .006), (x * w * .3, .098, d / 2 + .001), STEEL, r=.0015, steps=1), box((.018, .012, .006), (x * w * .3, .105, d / 2 + .005), STEEL, r=.0015, steps=1),
                box((.016, .012, .02), (x * .075, .178, 0), STEEL, r=.002, steps=1)]
    out.append(tube([(-.075, .184, 0), (-.07, .2, 0), (-.045, .208, 0), (.045, .208, 0), (.07, .2, 0), (.075, .184, 0)], .0065, "#15161a r0.6", smooth=3, sides=8))
    out.append(box((w - .03, .006, .002), (0, .05, d / 2), dark(tone, .3) + " r0.45 m0.2"))
    return shade(out, .06, .5, 20)


def strong_box(tone):
    """A small steel box with a lock and a handle on its lid, 0.34 by 0.22 by 0.3."""
    w, h, d = .34, .22, .3
    body = tone + " r0.42 m0.3"
    out = [box((w, h * .7, d), (0, 0, 0), body, r=.008, steps=2), box((w + .006, h * .28, d + .006), (0, h * .71, 0), body, r=.012, steps=2),
           cut_out(circle(.016, sides=16), .006, BRASS, at=(0, h * .56, d / 2 + .003), r=.001), box((.004, .014, .001), (0, h * .56 - .007, d / 2 + .0062), "#14110e r0.9")]
    out.append(tube([(-.055, h * .99, 0), (-.052, h * .99 + .018, .004), (0, h * .99 + .026, .006), (.052, h * .99 + .018, .004), (.055, h * .99, 0)], .005, STEEL, smooth=3, sides=8))
    for x in (-1, 1):
        out.append(box((.05, .02, .003), (x * w * .3, h * .7 - .008, -d / 2 - .002), STEEL, r=.001, steps=1))
    return shade(out, .06, .5, 20)


def coil(r=.17, thick=.011, turns=4, rows=2, finish="#a8653c r0.35 m0.85"):
    """New pipe as it is sold, in a flat coil standing on its edge and tied in three places. Faces +Z."""
    out = []
    for row in range(rows):
        path = [((r - thick - k * thick * 2.05 / 16) * math.cos(math.tau * k / 16), r + (r - thick - k * thick * 2.05 / 16) * math.sin(math.tau * k / 16), (row - (rows - 1) / 2) * thick * 2.05) for k in range(16 * turns + 1)][::1]
        out.append(tube(path, thick, finish, sides=5))
    mid = r - thick * turns
    for a in (100, 220, 340):
        x, y = mid * math.cos(math.radians(a)), r + mid * math.sin(math.radians(a))
        out.append(box((thick * turns * 2.3, .012, thick * rows * 2.4), (x, y - .006, 0), "#c9b88f r0.9", r=.003, steps=1, turn=(0, 0, a)))
    return shade(out, .04, .55, 16)


def bin_roll(w, dia, tone):
    """A roll of packing cloth lying along x."""
    out = []
    path = [((dia / 2) * (.24 + .76 * k / 60) * math.cos(-math.tau * k / 15), dia / 2 + (dia / 2) * (.24 + .76 * k / 60) * math.sin(-math.tau * k / 15)) for k in range(61)]
    # The end shows how it is wound: a sheet with some thickness.
    inner = [(x * (1 - .035 / max(.2, math.hypot(x, y - dia / 2) / (dia / 2))), dia / 2 + (y - dia / 2) * (1 - .035 / max(.2, math.hypot(x, y - dia / 2) / (dia / 2)))) for x, y in path]
    out.append(cut_out(path + inner[::-1], w, CLOTH + tone, turn=(0, 90, 0)))
    for x in (-.28, .28):
        out.append(lathe([(dia / 2 + .001, -.006), (dia / 2 + .004, -.004), (dia / 2 + .004, .004), (dia / 2 + .001, .006)], "#6a5636 r0.95", at=(x * w, dia / 2, 0), turn=(0, 0, 90), sides=20))
    return shade(out, .05, .6, 20)


# --- Seats. All are as large as the plain ones they stand in for.

def post(low, high, r0, r1, finish, sides=8, mid=None):
    """A leg or a rail, thickest where a turner would leave it."""
    a, b = Vector(low), Vector(high)
    n = 3
    path = [a.lerp(b, i / n) for i in range(n + 1)]
    made = tube([tuple(p) for p in path], 1.0, finish, sides=sides)
    way = (b - a).normalized()

    def how(p):
        t = max(0.0, min(1.0, (p - a).dot(way) / (b - a).length))
        on = a + way * ((b - a).length * t)
        r = r0 + (r1 - r0) * t + (mid or 0) * math.sin(math.pi * t)
        return on + (p - on) * r
    return bend(made, how)


def wooden_chair(tone):
    """A plain kitchen chair: saddled seat, tapered legs, a bent back with two rails."""
    wood = OAK + tone
    seat = box((.43, .034, .42), (0, .446, .01), wood)
    modify(seat, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")

    def saddle(p):
        x, z = p.x / .215, (p.z) / .21
        if p.y > .02:
            p.y -= .009 * math.exp(-((abs(x) - .42) / .34) ** 2 - ((z + .1) / .6) ** 2)
        p.x *= 1 - .07 * (1 - z) / 2  # Narrower behind.
        return p
    bend(seat, saddle)
    bevel(seat, .009, 1, 40)
    out = [seat]
    for x in (-1, 1):
        out.append(post((x * .19, 0, .19), (x * .172, .447, .168), .0135, .019, wood))
        # The back legs and the posts of the back are one piece, bent at the seat.
        leg = tube([(x * .178, 0, -.205), (x * .17, .25, -.178), (x * .168, .46, -.17), (x * .172, .7, -.185), (x * .178, .93, -.222)], .0165, wood, smooth=2, sides=8)
        out.append(leg)
        out.append(lathe([(.0168, 0), (.0168, .006), (.0125, .016), (0, .02)], wood, at=(x * .178, .926, -.2215), sides=10))
        out.append(post((x * .183, .17, .182), (x * .173, .19, -.186), .0085, .0085, wood, 6, .003))
        out.append(post((x * .181, .28, .176), (x * .17, .29, -.176), .0085, .0085, wood, 6, .003))
    out.append(post((-.182, .23, .18), (.182, .23, .18), .009, .009, wood, 6, .004))
    out.append(post((-.172, .24, -.18), (.172, .24, -.18), .0085, .0085, wood, 6, .003))
    for y, h, z in ((.615, .055, -.183), (.8, .085, -.206)):
        rail = box((.336, h, .014), (0, y, z), wood)
        modify(rail, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
        bend(rail, lambda p, h=h: Vector((p.x, p.y + (.012 * (1 - (p.x / .168) ** 2) if p.y > h * .6 else 0), p.z - .022 * (1 - (p.x / .168) ** 2))))
        out.append(bevel(rail, .004, 1, 40))
    for y in (.4,):  # The frame under the seat.
        out += [box((.33, .05, .018), (0, y, .165), wood, r=.002, steps=1), box((.31, .05, .018), (0, y, -.165), wood, r=.002, steps=1),
                box((.018, .05, .31), (-.165, y, 0), wood, r=.002, steps=1), box((.018, .05, .31), (.165, y, 0), wood, r=.002, steps=1)]
    return shade(out, .1, .5, 20)


def iron_leg(high, deep, finish, spread=1.0):
    """A cast leg for a bench: two feet that meet in an arch, seen from the end. Stands in the plane across x."""
    d = deep / 2
    outer = [(-d, 0), (-d + .05, 0), (-d + .062, .02), (-d + .085, high * .45), (-.045, high * .66), (0, high * .72), (.045, high * .66), (d - .085, high * .45), (d - .062, .02), (d - .05, 0), (d, 0),
             (d - .012, .03), (d - .035, high * .42), (d - .03, high * .8), (d - .008, high), (-d + .008, high), (-d + .03, high * .8), (-d + .035, high * .42), (-d + .012, .03)]
    out = [cut_out(outer, .016, finish, turn=(0, 90, 0), r=.004)]
    out.append(box((.05, .008, deep * .92), (0, high - .008, 0), finish, r=.002, steps=1))
    return out


def planks(long, deep, high, thick, count, wood, seed=0, gap=.006, ends=0.0):
    """Boards side by side along x, their edges eased and their ends not quite even."""
    push = random.Random(seed)
    wide = (deep + gap) / count - gap
    out = []
    for i in range(count):
        slab = box((long - push.random() * ends, thick, wide), (push.uniform(-.5, .5) * ends, high - thick, -deep / 2 + wide / 2 + i * (wide + gap)), wood, r=min(.006, thick * .3), steps=2)
        out.append(slab)
    return out


def bench(tone, long=1.8, high=.47, deep=.36):
    wood = OAK + tone
    out = planks(long, deep, high, .038, 2, wood, 3, .008, .006)
    out.append(box((long - .5, .06, .024), (0, high - .1, 0), wood, r=.003, steps=1))
    for x in (-1, 1):
        for part in iron_leg(high - .038, deep - .02, IRON):
            part.matrix_world = Matrix.Translation(game(x * (long / 2 - .17), 0, 0)) @ part.matrix_world
            out.append(part)
        for z in (-.09, .09):
            out.append(lathe([(.009, 0), (.009, .002), (.005, .005), (0, .006)], IRON, at=(x * (long / 2 - .17), high - .001, z), sides=8))
    out.append(tube([(-(long / 2 - .17), .19, 0), (long / 2 - .17, .19, 0)], .009, IRON, sides=8))
    bpy.context.view_layer.update()
    return shade(out, .12, .5, 20)


def bench_back(tone, long=1.7, high=.9, deep=.42):
    """The same with a back of two boards, leaning a little."""
    wood = OAK + tone
    seat = planks(long, .4, .48, .034, 3, wood, 5, .008, .006)
    out = []
    for part in seat:
        part.matrix_world = Matrix.Translation(game(0, 0, .015)) @ part.matrix_world
        out.append(part)
    for y, h in ((.6, .12), (.745, .14)):
        z = -.2 - (y - .5) * .1
        out.append(box((long, h, .026), (0, y, z), wood, r=.006, steps=2, turn=(-6, 0, 0)))
    for x in (-1, 1):
        at = x * (long / 2 - .13)
        for part in iron_leg(.446, .38, IRON):
            part.matrix_world = Matrix.Translation(game(at, 0, .015)) @ part.matrix_world
            out.append(part)
        out.append(cut_out([(.012, 0), (-.02, 0), (-.034, .2), (-.062, .46), (-.036, .46), (-.008, .2)], .016, IRON, at=(at, .43, -.19), turn=(0, -90, 0), r=.004))
        for y in (.66, .815):
            out.append(lathe([(.009, 0), (.009, .002), (.005, .005), (0, .006)], IRON, at=(at, y, -.183 - (y - .5) * .1), turn=(84, 0, 0), sides=8))
    bpy.context.view_layer.update()
    return shade(out, .12, .5, 20)


# --- For the machine halls

def heap(rx, rz, high, tone, seed=0, finish=" r0.95", rough=.35, cells=14):
    """Ash, coal or sand, highest in the middle."""
    thing = sheet((rx * 2, rz * 2), tone + finish, parts=(cells, cells))

    def how(p):
        x, z = p.x / rx, p.z / rz
        away = max(abs(x), abs(z))
        lump = noise.noise(Vector((p.x * 14 + seed, p.z * 14, seed))) * rough + noise.noise(Vector((p.x * 34 + seed, p.z * 34, 2))) * rough * .5
        return Vector((p.x, high * max(0, (1 - away ** 2.2)) * (1 + lump) + (.012 * lump if away < .98 else 0), p.z))
    bend(thing, how)
    tint(thing, lambda p, c: c * (1 + .5 * noise.noise(p * 30)))
    return thing


def spoked(r, wide, finish, spokes=6, hub=.03):
    """A small iron wheel, its axle along x."""
    out = [lathe([(r * .86, -wide / 2), (r, -wide / 2 + .003), (r, wide / 2 - .003), (r * .86, wide / 2), (r * .86, -wide / 2)], finish, turn=(0, 0, 90), sides=24),
           lathe([(0, -wide * .8), (hub, -wide * .8), (hub, wide * .8), (0, wide * .8)], finish, turn=(0, 0, 90), sides=12)]
    for i in range(spokes):
        a = math.tau * i / spokes
        out.append(tube([(0, math.cos(a) * hub * .8, math.sin(a) * hub * .8), (0, math.cos(a) * r * .9, math.sin(a) * r * .9)], .009, finish, sides=6))
    return out


def moved(things, at):
    for thing in things:
        thing.matrix_world = Matrix.Translation(game(*at)) @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def tub(low, high, deep, y0, y1, finish, thick=.006, wave=0):
    """An open sheet-steel box, wider above, `low` and `high` as [x0, x1, half z] at its foot and its rim."""
    def ring(x0, x1, z, y, r):
        return [Vector((x, y, q)) for x, q in rounded(x1 - x0, z * 2, r, (x0 + x1) / 2, 0, 3)]
    rows = [ring(*low, y0, .05), ring(*high, y1, .06)]
    rows += [ring(high[0] + thick, high[1] - thick, high[2] - thick, y1, .055), ring(low[0] + thick, low[1] - thick, low[2] - thick, y0 + thick, .045)]
    n = len(rows[0])
    faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i) for r in range(3) for i in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
    mesh = bpy.data.meshes.new("tub")
    mesh.from_pydata([tuple(game(*p)) for row in rows for p in row], [], faces)
    thing = tidy(kit._add("tub", mesh, finish))
    sharpen(thing, 40)
    lip = tube([tuple(p) for p in [*ring(*high, y1, .06), ring(*high, y1, .06)[0]]], .009, finish, sides=6)
    return [thing, lip]


def barrow():
    """A coal barrow, its wheel at +x, with the size of the plain one."""
    iron, wood = "#26282a r0.6 m0.5", "#6a4a2c r0.7"
    out = tub([-.4, .3, .2], [-.6, .46, .28], 0, .34, .78, iron)
    out.append(modify(moved([heap(.46, .24, .17, "#17171a", 3, " r0.6 m0.5", .7, 16)], (-.07, .7, 0))[0], "TRIANGULATE"))
    for z in (-1, 1):
        shaft = tube([(.6, .18, z * .07), (.3, .29, z * .15), (-.45, .4, z * .24), (-1.0, .53, z * .27)], .02, wood, smooth=5, sides=8)
        grip = tube([(-.98, .526, z * .269), (-1.13, .565, z * .275)], .0235, "#1b1b1c r0.8", sides=8)
        leg = tube([(-.3, .38, z * .22), (-.4, .02, z * .24), (-.3, .008, z * .24), (-.16, .33, z * .2)], .012, iron, smooth=3, sides=6)
        out += [shaft, grip, leg, tube([(.32, .3, z * .15), (.42, .62, z * .23)], .009, iron, sides=6)]
    out += moved(spoked(.18, .05, iron, 6), (0, 0, 0))
    for part in out[-8:]:
        part.matrix_world = Matrix.Translation(game(.58, .18, 0)) @ turned(0, 90, 0) @ part.matrix_world
    out.append(tube([(.58, .18, -.09), (.58, .18, .09)], .012, iron, sides=8))
    bpy.context.view_layer.update()
    return shade(out, .16, .55, 24)


def ash_cart():
    """A tub on four wheels for clearing out the fires, pulled by a bar at +z."""
    iron = "#26282a r0.6 m0.5"
    parts = tub([-.56, .56, .32], [-.66, .66, .43], 0, .34, .9, iron)
    for part in parts:
        part.matrix_world = turned(0, 90, 0) @ part.matrix_world
    out = parts
    out.append(moved([heap(.36, .58, .13, "#7d7870", 7, " r0.95", .35, 16)], (0, .84, 0))[0])
    for z in (-.4, .4):
        out.append(box((.7, .05, .07), (0, .29, z), iron, r=.004, steps=1))
        out.append(tube([(-.43, .2, z), (.43, .2, z)], .016, iron, sides=8))
        for x in (-1, 1):
            out += moved(spoked(.2, .05, iron, 6, .036), (x * .4, .2, z))
            out.append(box((.05, .12, .05), (x * .3, .19, z), iron, r=.004, steps=1))
        for x in (-1, 1):
            out.append(box((.014, .5, .05), (x * .388, .38, z * .8), iron, r=.003, steps=1, turn=(0, 0, -x * 11)))
    for x in (-1, 1):
        for i in range(7):
            out.append(lathe([(.012, 0), (.009, .006), (0, .009)], iron, at=(x * (.418), .8, -.48 + i * .16), turn=(0, 0, -x * 78), sides=6))
    out.append(tube([(-.33, .62, .6), (-.35, .86, .78), (-.35, 1.0, 1.0), (0, 1.0, 1.015), (.35, 1.0, 1.0), (.35, .86, .78), (.33, .62, .6)], .017, STEEL, smooth=3, sides=8))
    bpy.context.view_layer.update()
    return shade(out, .16, .55, 24)


def cog(r, thick, teeth, finish, hub=.2, holes=5):
    """A gear lying flat."""
    outline = []
    for i in range(teeth):
        a = math.tau * i / teeth
        step = math.tau / teeth
        for q, k in ((-.3, .9), (-.16, 1), (.16, 1), (.3, .9)):
            outline.append((math.cos(a + q * step) * r * k, math.sin(a + q * step) * r * k))
    web = [circle(r * .15, math.cos(math.tau * i / holes) * r * .52, math.sin(math.tau * i / holes) * r * .52, 12)[::-1] for i in range(holes)]
    bore = circle(r * .1, sides=14)[::-1]
    out = [cut_out(outline, thick, finish, at=(0, thick / 2, 0), turn=(-90, 0, 0), holes=[*web, bore])]
    out.append(lathe([(r * .1, thick * .9), (r * hub, thick * .95), (r * hub, thick * 1.5), (r * .1, thick * 1.5), (r * .1, thick * .9)], finish, sides=20))
    return out


def bearing(r, high):
    """Two brass halves of a bearing, standing on end together."""
    out = []
    for k in (0, 1):
        arc = [math.pi * i / 7 + .03 for i in range(8)]
        arc[-1] = math.pi - .03
        ring = [(math.cos(a) * r, math.sin(a) * r) for a in arc] + [(math.cos(a) * r * .72, math.sin(a) * r * .72) for a in arc[::-1]]
        half = cut_out(ring, high, BRASS, at=(0, high / 2, 0), turn=(-90, 180 * k, 0))
        out.append(half)
        rim = [(math.cos(a) * r * 1.16, math.sin(a) * r * 1.16) for a in arc] + [(math.cos(a) * r * .74, math.sin(a) * r * .74) for a in arc[::-1]]
        out += [cut_out(rim, high * .16, BRASS, at=(0, y, 0), turn=(-90, 180 * k, 0)) for y in (high * .085, high * .915)]
    return out


def spares():
    """What lies on the table of spare parts, 2.4 by 0.45 by 1.1, about its middle."""
    steel = "#5b6063 r0.42 m0.75"
    out = moved(cog(.33, .055, 26, steel), (-.8, 0, -.05))
    # A piston with its rings and pin.
    piston = [(0, 0), (.1, 0), (.1, .035)]
    for y in (.045, .067, .089):
        piston += [(.1, y - .008), (.096, y - .008), (.096, y), (.1, y)]
    piston += [(.1, .17), (.096, .176), (0, .172)]
    out += [lathe(piston, STEEL, at=(-.12, 0, .22), sides=28, crease=30)]
    out += [lathe([(.022, 0), (.028, 0), (.028, .002), (.022, .002)], "#1b1c1d r0.7", at=(-.12, .05, .3195), turn=(90, 0, 0), sides=14)]
    # A connecting rod with its brasses.
    out.append(cut_out([(-.42, -.02), (.42, -.028), (.42, .028), (-.42, .02)], .03, STEEL, at=(.42, .06, -.22), turn=(-90, 12, 0), r=.004))
    for x, r, z in ((.0, .07, -.13), (.84, .092, -.31)):
        out.append(lathe([(r * .5, 0), (r, 0), (r, .1), (r * .5, .1), (r * .5, 0)], STEEL, at=(x, .01, z), sides=24, crease=30))
        out.append(lathe([(r * .4, 0), (r * .56, 0), (r * .56, .114), (r * .4, .114), (r * .4, 0)], BRASS, at=(x, .003, z), sides=20, crease=30))
    out += moved(bearing(.075, .11), (.36, 0, .22)) + moved(bearing(.055, .085), (.62, 0, .32))
    for i in range(7):  # Nuts, put down anyhow.
        a = i * 2.4
        out.append(cut_out(circle(.017, sides=6), .014, STEEL, at=(.12 + math.cos(a) * .012 * i, .007, .42 + math.sin(a) * .008 * i), turn=(-90, i * 31, 0), holes=[circle(.009, sides=8)[::-1]]))
    bpy.context.view_layer.update()
    return shade(out, .1, .5, 20)


def padded_chair(tone, cloth):
    """A dining chair with a stuffed seat and back in a turned frame, as large as the plain one."""
    wood = OAK + tone
    out = []
    for x in (-1, 1):
        out.append(lathe([(0, 0), (.013, 0), (.017, .015), (.013, .03), (.02, .2), (.024, .33), (.018, .345), (.024, .36), (.024, .415), (0, .415)], wood, at=(x * .195, 0, .18), sides=10))
        out.append(tube([(x * .19, 0, -.215), (x * .185, .22, -.19), (x * .185, .44, -.185), (x * .188, .68, -.2), (x * .192, .915, -.235)], .017, wood, smooth=2, sides=8))
        out.append(lathe([(.017, 0), (.022, .008), (.012, .02), (.016, .03), (0, .042)], wood, at=(x * .192, .905, -.234), sides=10))
        out += [box((.024, .06, .36), (x * .19, .375, 0), wood, r=.004, steps=1), post((x * .192, .17, .175), (x * .187, .19, -.19), .009, .009, wood, 6, .004)]
    out += [box((.36, .06, .024), (0, .375, .18), wood, r=.004, steps=1), box((.36, .06, .024), (0, .375, -.185), wood, r=.004, steps=1), post((-.19, .2, 0), (.19, .2, 0), .009, .009, wood, 6, .004)]
    top = cut_out([(-.185, 0), (.185, 0), (.185, .07), (.11, .085), (0, .1), (-.11, .085), (-.185, .07)], .022, wood, at=(0, .79, -.216), turn=(-9, 0, 0), r=.005)
    out += [top, box((.36, .035, .02), (0, .5, -.186), wood, r=.004, steps=1, turn=(-4, 0, 0))]
    seat = box((.44, .07, .42), (0, .425, 0), LEATHER + cloth)
    modify(seat, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    bend(seat, lambda p: Vector((p.x, p.y - (.022 * max(abs(p.x) / .22, abs(p.z) / .21) ** 3 if p.y > .06 else 0), p.z)))
    back = box((.33, .26, .035), (0, .53, -.196), LEATHER + cloth, turn=(-6, 0, 0))
    modify(back, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    bend(back, lambda p: Vector((p.x, p.y, p.z + (.018 * (1 - (p.x / .165) ** 2) * (1 - ((p.y - .13) / .13) ** 2) if p.z > .01 else 0))))
    out += [bevel(seat, .016, 2, 40), bevel(back, .01, 1, 40)]
    for i in range(12):  # Brass nails round the seat.
        out.append(lathe([(.006, 0), (.0045, .003), (0, .0045)], BRASS, at=(-.198 + i * .036, .437, .21), turn=(90, 0, 0), sides=6))
    return shade(out, .1, .5, 20)


def towel(tone, wide=.4, front=.34, behind=.2):
    """A towel over a rail that runs along x at the origin."""
    cells = (14, 22)
    thing = sheet((wide, front + behind), CLOTH + tone, parts=cells)
    long = front + behind

    def how(p):
        t = p.z + long / 2 - behind  # Down the front from the rail, or up behind it.
        fall = max(0, abs(t) - .016)
        z = .012 * math.sin(max(-1, min(1, t / .016)) * math.pi / 2)
        y = .012 * math.cos(max(-1, min(1, t / .016)) * math.pi / 2) - fall
        fold = .009 * math.sin(p.x * 24 + 1) * min(1, fall / .12) + .004 * math.sin(p.x * 55 + fall * 8) * min(1, fall / .1)
        return Vector((p.x * (1 - .1 * min(1, fall / .2)), y, z + math.copysign(fold + .003, t) + math.copysign(fall * .03, t)))
    bend(thing, how)
    modify(thing, "SOLIDIFY", thickness=.005, offset=0)
    tint(thing, lambda p, c: c * (.55 if -.3 < p.y < -.275 or -.26 < p.y < -.252 else 1) if p.z > 0 else c)
    return shade([thing], .05, .45, 16)


def crumple(tone, size=.5, seed=0):
    """A shirt or a sheet dropped in a heap, about 0.36 across."""
    push = random.Random(seed)
    lumps = [modify(lathe([(0, 0), (.07, .02), (.09, .06), (.06, .11), (0, .13)], "#ffffff", at=(push.uniform(-.1, .1), 0, push.uniform(-.1, .1)), sides=10), "TRIANGULATE") for _ in range(4)]
    ground = box((2, .02, 2), (0, -.02, 0), "#ffffff")
    cloth = sheet((size, size), CLOTH + tone, at=(0, .2, 0), turn=(0, push.uniform(0, 90), 0), parts=(20, 20))
    bend(cloth, lambda p: Vector((p.x * .8, p.y + .03 * math.sin(p.x * 30) + .03 * math.sin(p.z * 26), p.z * .8)))
    drape([cloth], [*lumps, ground], 1.5, 1.5, thick=.006)
    for one in (*lumps, ground):
        bpy.data.objects.remove(one)
    modify(cloth, "SOLIDIFY", thickness=.006, offset=0)
    modify(cloth, "DECIMATE", ratio=.6)
    return shade([cloth], .08, .6, 20)


def bed_cover(tone, trim, wide=1.24, long=1.45, fall=.3):
    """A quilted cover hanging over both sides of a mattress whose top is at y = 0, with the sheet turned back over it at -z."""
    def laid(w, l, z, lift, finish, drop, cells, folds):
        thing = sheet((w + drop * 2, l), finish, parts=cells)

        def how(p):
            over = max(0, abs(p.x) - w / 2)
            y = lift - (over if over < 1 else 0)
            if over == 0:
                y += .012 * (1 - (p.x / w * 2) ** 4) + folds * .7 * noise.noise(Vector((p.x * 5, p.z * 5, 3)))
            wave = folds * math.sin(p.z * 21 + math.sin(p.z * 9)) * min(1, over / .1)
            x = math.copysign(min(abs(p.x), w / 2) + .004 + wave + (.006 if over else 0), p.x)
            return Vector((x, y, p.z + z))
        bend(thing, how)
        modify(thing, "SOLIDIFY", thickness=.01, offset=1)
        return sharpen(thing, 60)
    return shade([laid(wide, long, 0, .022, CLOTH + tone, fall, (20, 30), .008), laid(wide + .02, .3, -long / 2 + .06, .036, CLOTH + trim, .12, (18, 8), .005)], .1, .5, 16)


def paint_brush():
    """A soft brush for dusting finds, lying along z, 0.17 long."""
    out = [cut_out([(-.011, -.085), (.011, -.085), (.014, -.05), (.009, -.02), (.016, .012), (-.016, .012), (-.009, -.02), (-.014, -.05)], .012, OAK + WOODS["walnut"], at=(0, .012, 0), turn=(90, 0, 0), r=.004),
           box((.036, .015, .028), (0, .0045, .024), BRASS, r=.002, steps=1)]
    hair = box((.034, .012, .05), (0, .006, .062), "#cdb98a r0.95")
    modify(hair, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    bend(hair, lambda p: Vector((p.x * (1 + .25 * (p.z + .025) / .05), p.y * (1 - .6 * max(0, p.z + .025) / .05), p.z + .004 * math.sin(p.x * 900))))
    tint(hair, lambda p, c: c * (.8 + .3 * math.sin(p.x * 1700)))
    return shade([*out, hair], .03, .4, 16)


def parcel(tone, w=.3, h=.18, d=.22, seed=0):
    """A parcel in brown paper, its ends folded in, tied both ways with string and with a label on top."""
    out = [soft_box(w, h, d, CARD + tone, .006, seed, 3, .007)]
    for k in (-1, 1):  # The folded ends: a triangle of paper lying on another.
        x = k * (w / 2 + .0035)
        out.append(cut_out([(-d * .42, h * .97), (d * .42, h * .97), (0, h * .36)], .0016, CARD + mix(tone, "#ffffff", .07), at=(x, 0, 0), turn=(0, 90, 0)))
        out.append(cut_out([(-d * .42, h * .03), (0, h * .6), (d * .42, h * .03)], .0016, CARD + dark(tone, .06), at=(x + k * .0014, 0, 0), turn=(0, 90, 0)))
    e, twine = .0045, "#e6dcc2 r0.95"
    top = h - .003
    out.append(tube([(0, top + .002, -d / 2 - e), (0, top + .003, d / 2 + e), (0, .002, d / 2 + e), (0, .002, -d / 2 - e), (0, top + .002, -d / 2 - e)], .0022, twine, sides=5))
    out.append(tube([(-w / 2 - e - .003, top, 0), (w / 2 + e + .003, top, 0), (w / 2 + e + .003, .002, 0), (-w / 2 - e - .003, .002, 0), (-w / 2 - e - .003, top, 0)], .0022, twine, sides=5))
    for k in (-1, 1):  # The bow.
        out.append(tube([(0, top + .004, 0), (k * .022, top + .013, .014), (k * .034, top + .006, .022), (k * .018, top + .004, .006), (0, top + .004, 0)], .0018, twine, smooth=3, sides=5))
    out.append(box((min(.1, w * .34), .0012, min(.066, d * .3)), (w * .25, top + .0012, d * .26), "#e6dfcd r0.8", turn=(0, -4, 0)))
    for i in range(3):
        out.append(box((min(.07, w * .24) * (1, .8, .6)[i], .0006, .004), (w * .24, top + .0025, d * .26 - .014 + i * .013), "#4a4640 r0.8", turn=(0, -4, 0)))
    return shade(out, .05, .4, 16)


def mail_sack(tone, tall=.62, seed=0):
    """A full canvas sack tied at the neck, standing and slumped, about 0.56 across."""
    outline = [(0, .004), (.2, .0), (.26, .05), (.285, .16), (.27, .32), (.215, tall - .16), (.12, tall - .085), (.055, tall - .055), (.05, tall - .04), (.085, tall - .012), (.115, tall + .012), (.108, tall + .012), (.04, tall - .035), (0, tall - .04)]
    thing = lathe(outline, CLOTH + tone, sides=36)

    def how(p):
        a = math.atan2(p.z, p.x)
        up = p.y / tall
        neck = math.exp(-((up - .9) / .1) ** 2)
        pull = max(0, (up - .45) / .45) if up < .92 else 1
        r = 1 + .06 * math.sin(a * 9 + seed) * pull + .03 * math.sin(a * 17 + seed * 2) * pull + .16 * (1 - pull) * noise.noise(Vector((math.cos(a) * 1.3 + seed, up * 3, math.sin(a) * 1.3)))
        x, z = p.x * r, p.z * r
        slump = .05 * up * up
        return Vector((x + slump * math.cos(seed), p.y - .05 * (1 - neck) * max(0, up - .3) * (.5 + .5 * math.cos(a - seed)) , z + slump * math.sin(seed)))
    bend(thing, how)
    tie = tube([(math.cos(math.tau * i / 14) * .054 + .045 * math.cos(seed), tall - .055, math.sin(math.tau * i / 14) * .054 + .045 * math.sin(seed)) for i in range(15)], .007, "#cfc3a4 r0.95", sides=6)
    return shade([thing, tie], .12, .65, 20)


def settee(tone, cloth, long=1.7, deep=.72):
    """A buttoned settee with rolled arms, a carved rail and turned feet. Its seat is 0.5 high."""
    wood, fabric = OAK + tone, CLOTH + cloth
    out = []

    def pad(size, at, bulge, turn=(0, 0, 0), r=.03, cells=4, buttons=(), sink=.02):
        """`buttons` are pulled into the face that looks to +Z."""
        thing = box(size, at, fabric, r=min(r, min(size) * .48), steps=2)
        modify(thing, "SUBSURF", levels=cells, render_levels=cells, subdivision_type="SIMPLE")
        w, h, d = size

        def how(p):
            x, y, z = p.x / w * 2, p.y / h * 2 - 1, p.z / d * 2
            if size[1] < size[2]:
                p.y += bulge * (1 - x ** 4) * (1 - z ** 4) * (1 if y > 0 else 0)
            elif z > .9:
                p.z += bulge * (1 - x ** 4) * (1 - y ** 4)
                for bx, by in buttons:
                    p.z -= sink * math.exp(-math.hypot(p.x - bx, p.y - by) / .035)
            return p
        bend(thing, how)
        modify(thing, "DECIMATE", ratio=min(1, 2600 / max(1, triangles([thing]))) if buttons else min(1, 700 / max(1, triangles([thing]))))
        out.append(sharpen(thing, 60))
        return thing

    pad((long - .2, .2, deep - .06), (0, .16, 0), .0, r=.02, cells=1)  # The frame, covered to the seat.
    for k in (-1, 1):
        pad(((long - .3) / 2 - .003, .13, deep - .12), (k * (long - .3) / 4, .36, .045), .028, r=.035)
    spots = [((i - (n - 1) / 2) * .235, y) for y, n in ((.13, 5), (.26, 6), (.39, 5)) for i in range(n)]
    pad((long - .26, .52, .1), (0, .44, -deep / 2 + .09), .035, (-9, 0, 0), .03, 6, spots)
    turn = turned(-9, 0, 0)
    for x, y in spots:
        at = turn @ game(x, y, .072)
        out.append(lathe([(.011, 0), (.009, .004), (0, .006)], fabric, at=(at.x, at.z + .44, -at.y - deep / 2 + .09), turn=(81, 0, 0), sides=8))
    for k in (-1, 1):  # Rolled arms: a scroll seen from the front.
        roll = circle(.068, k * .03, .575, 18)
        body = [(-.058, .16), (.058, .16), (.05, .55), (-.05, .55)]
        for shape in (body, roll):
            out.append(cut_out(shape, deep - .08, fabric, at=(k * (long / 2 - .1), 0, .01), r=.012))
        for r, z in ((.05, 0), (.03, .006), (.012, .011)):
            out.append(lathe([(r, 0), (r, .005), (r - .008, .008), (0, .008)], fabric if r != .012 else wood, at=(k * (long / 2 - .07), .575, deep / 2 - .03 + z), turn=(90, 0, 0), sides=18))
        for z in (-1, 1):
            out.append(lathe([(0, 0), (.016, 0), (.02, .02), (.014, .035), (.03, .075), (.034, .1), (.02, .115), (.032, .13), (.032, .16), (0, .16)], wood, at=(k * (long / 2 - .13), 0, z * (deep / 2 - .09)), sides=12))
    out.append(box((long - .22, .045, .02), (0, .15, deep / 2 - .028), wood, r=.006, steps=2))
    crest = [(-(long - .24) / 2, 0)] + [((long - .24) / 2 * q, .045 + .05 * math.cos(q * math.pi / 2) ** 1.5) for q in (i / 12 for i in range(-12, 13))] + [((long - .24) / 2, 0)]
    out.append(cut_out(crest[::-1], .035, wood, at=(0, .925, -deep / 2 + .03), turn=(-9, 0, 0), r=.008))
    bpy.context.view_layer.update()
    return shade(out, .16, .55, 20)


def cover(over, size, at, tone, high, stiff=1.5, corner=.5, ratio=.62, parts=(66, 48)):
    """A sheet let fall over some shapes, which are then taken away. `corner` rounds its corners, which would stick out."""
    ground = box((5, .02, 5), (0, -.02, 0), "#ffffff")
    cloth = sheet(size, CLOTH + tone, at=(at[0], high, at[1]), parts=parts)
    for v in cloth.data.vertices:
        u, w = v.co.x / size[0] * 2, v.co.y / size[1] * 2
        v.co.x *= math.sqrt(1 - corner * w * w / 2)
        v.co.y *= math.sqrt(1 - corner * u * u / 2)
    drape([cloth], [*over, ground], 4.0, stiff, thick=.008)
    for one in (*over, ground):
        bpy.data.objects.remove(one)
    modify(cloth, "DECIMATE", ratio=ratio)
    modify(cloth, "SOLIDIFY", thickness=.004, offset=1)
    return sharpen(cloth, 70)


def covered_desk():
    """A desk with a typewriter on it under a dust sheet, 1.78 by 1.02 by 0.94."""
    under = [box((1.66, .75, .82), (0, 0, 0), "#ffffff", r=.02), box((.42, .15, .36), (-.2, .75, .02), "#ffffff", r=.05), box((.5, .07, .1), (-.2, .89, -.08), "#ffffff", r=.03)]
    cloth = cover(under, (2.95, 2.12), (0, 0), "#d9d4c6", 1.02)
    body = [box((.42, .68, .7), (x * .6, .03, 0), OAK + WOODS["dark"], r=.004, steps=1) for x in (-1, 1)]
    return shade([cloth, *body], .14, .6, 20)


def covered_machine():
    """A machine tool under a tarpaulin, tied round with rope, about 1.75 by 1.5 by 1.25."""
    white = "#ffffff"
    under = [box((1.3, .55, .8), (0, 0, 0), white, r=.03), box((.46, .85, .6), (-.4, .5, 0), white, r=.08), box((.95, .3, .42), (0, 1.1, 0), white, r=.09),
             box((.2, .3, .22), (.3, .85, .02), white, r=.05), box((.5, .16, .5), (.35, .55, 0), white, r=.03)]
    cloth = cover(under, (3.5, 3.2), (0, 0), "#7d8a78", 1.5, 3.0, parts=(64, 58), ratio=.6)
    things = [cloth]
    for high in (.36, .74):  # Two turns of rope lie on whatever the canvas does there
        ring, places = [], [p.co for p in cloth.data.vertices]
        where = cloth.matrix_world
        for k in range(36):
            a = math.tau * k / 36
            way = (math.cos(a), math.sin(a))
            reach = .1
            for co in places:
                at = where @ co
                x, y, z = at.x, at.z, -at.y
                along = x * way[0] + z * way[1]
                if abs(y - high) < .06 and along > 0 and abs(x * way[1] - z * way[0]) < .15:
                    reach = max(reach, along)
            ring.append([way[0] * (reach + .012), high + .02 * math.sin(a * 2 + high * 9), way[1] * (reach + .012)])
        things.append(tube(ring + [ring[0]], .011, CLOTH + "#cbbd94", sides=6, smooth=1))
    return shade(things, .16, .6, 20)


KRAFT = "#c99f68"
WOODS = {"walnut": "#a8754e", "dark": "#74503c", "oak": "#ffdcb0"}
COVERS = {"brown": "#4a3022", "green": "#1f3f33", "red": "#6a231b", "blue": "#26374c", "buff": "#8f7c54", "gray": "#5c6061"}


def every():
    nodes = {
        "carton_label": lambda: card(.4, .3, .3, KRAFT, "label", 1),
        "carton_print": lambda: card(.34, .34, .32, "#bb9058", "print", 2),
        "carton_plain": lambda: card(.42, .22, .3, "#c4996a", "plain", 3),
        "carton_folded": lambda: card(.38, .3, .3, "#b88d5c", "folded", 4),
        "carton_white": lambda: card(.4, .28, .3, "#e4ddcb", "label", 5),
        "carton_gray": lambda: card(.4, .28, .3, "#93a39b", "label", 6),
        "carton_rust": lambda: card(.4, .28, .3, "#b9604a", "label", 7),
        "file_tan": lambda: file_box("#b4925f"), "file_green": lambda: file_box("#5b7a6c"), "file_brown": lambda: file_box("#7d5a40"),
        "file_gray": lambda: file_box("#7f8c88"), "file_rust": lambda: file_box("#9c4c3a"),
        "tool_box_red": lambda: tool_box("#8a2418"), "tool_box_green": lambda: tool_box("#2b4a3e"), "strong_box": lambda: strong_box("#23262a"),
        "crate_pine": lambda: crate("#e0b888", seed=1), "crate_dark": lambda: crate("#a07c5c", seed=2),
        "pipe_coil": coil, "cloth_roll": lambda: bin_roll(.5, .26, "#8d8364"),
        "crate_gray": lambda: crate("#c9c4b4", seed=3), "chair_green": lambda: padded_chair("#6e4a36", "#2e6a50"), "towel": lambda: towel("#e4dfd1"),
        "laundry_white": lambda: crumple("#e2dccb", seed=2), "laundry_navy": lambda: crumple("#2a3850", .42, 5), "bed_cover": lambda: bed_cover("#24503c", "#e4dfd1"),
        "parcel_brown": lambda: parcel("#b58a58", seed=1), "parcel_tan": lambda: parcel("#c9a878", seed=2), "parcel_gray": lambda: parcel("#a39d86", seed=3),
        "sack_canvas": lambda: mail_sack("#c0b48e", seed=1), "sack_gray": lambda: mail_sack("#a7a28c", seed=4), "covered_desk": covered_desk, "covered_machine": covered_machine, "settee": lambda: settee("#7a5238", "#7a2220"),
        "barrow": barrow, "ash_cart": ash_cart, "spares": spares,
    }
    for wood, tone in WOODS.items():
        nodes["chair_" + wood] = lambda tone=tone: wooden_chair(tone)
    for wood in ("walnut", "oak"):
        nodes["bench_" + wood] = lambda tone=WOODS[wood]: bench(tone)
        nodes["settle_" + wood] = lambda tone=WOODS[wood]: bench_back(tone)
    for cover, tone in COVERS.items():
        for look in ("bands", "plain"):
            nodes[f"book_{cover}_{look}"] = lambda tone=tone, look=look: book(tone, look)
        nodes[f"book_{cover}_lying"] = lambda tone=tone: lying(book(tone, "plain"))
    return nodes


if __name__ == "__main__":
    start()
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    made = {name: make() for name, make in every().items() if not asked or any(a in name for a in asked)}
    for name, things in made.items():
        print(name, triangles(things))
    if asked == ["brush"]:  # A script takes this one, so it has its own small file.
        pack("art/models/dig_brush", {"brush": paint_brush()}, "Soft brush for dusting finds", "tools/assets/store_things.py")
        sys.exit()
    if "--look" in sys.argv or asked:
        sheet_of(made, ROOT / "out/look/store_things.jpg")
    else:
        pack("art/models/store_things", made, "Cartons, file boxes, books, tool boxes, wooden chairs and benches, a barrow, an ash cart and spare parts", "tools/assets/store_things.py")
