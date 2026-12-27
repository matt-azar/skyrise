"""Shapes office and waiting-room seats of the 1950s: typists' chairs, steel chairs, folding chairs, wooden
office chairs, padded benches, armchairs and a couch.

    python3 tools/assets/seat_things.py            # writes art/models/seat_things/
    python3 tools/assets/seat_things.py --look     # draws them to out/look/seat_things.jpg

`seat` in tools/floors/made_things.py puts one among a prop's boxes. All stand on y = 0 and face +Z.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from store_things import *

CHROME, GRAY, RUBBER = "#b9bcbd r0.3 m0.85", "#5d6163 r0.45 m0.6", "#1b1b1c r0.8"


def pad(size, at, finish, bulge=.015, r=.03, turn=(0, 0, 0), curve=0.0, cells=3, buttons=(), sink=.02, most=700, front=0.0):
    """A stuffed seat (its thinnest side is y) or back (z). `curve` bends a back round the sitter, `front` rolls a seat's
    front edge down, and `buttons` pull in the face that looks to +Z."""
    # Rounded first: cut up small, a face has no room for a wide bevel.
    thing = box(size, (0, 0, 0), finish, r=min(r, min(size) * .48), steps=3 if most > 500 else 2)
    modify(thing, "SUBSURF", levels=cells, render_levels=cells, subdivision_type="SIMPLE")
    w, h, d = size
    seat = h < d

    def how(p):
        x, y, z = p.x / w * 2, p.y / h * 2 - 1, p.z / d * 2
        if seat:
            p.y += bulge * (1 - min(1, abs(x)) ** 3) * (1 - min(1, abs(z)) ** 3) * (1 if y > 0 else 0) - front * max(0, z) ** 3
        else:
            full = (1 - min(1, abs(x)) ** 3) * (1 - min(1, abs(y)) ** 3)
            p.z += (bulge if z > 0 else -bulge * .3) * full + curve * x * x
            for bx, by in buttons:
                if z > 0:
                    p.z -= sink * math.exp(-math.hypot(p.x - bx, p.y - by) / .035)
        return p
    bend(thing, how)
    modify(thing, "DECIMATE", ratio=min(1, most / max(1, triangles([thing]))))
    thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    return sharpen(thing, 60)


def welt(w, d, y, finish, r=.03):
    """The cord sewn round a seat's edge."""
    path = [(x, y, z) for x, z in rounded(w, d, r, steps=3)]
    return tube([*path, path[0]], .0045, finish, sides=5)


def star(finish, reach=.25, legs=5, hub=.1, turn=0.0):
    """Five feet on castors, with the column's foot."""
    out = [lathe([(0, hub - .025), (.034, hub - .025), (.04, hub), (.028, hub + .05), (0, hub + .05)], finish, sides=14)]
    for i in range(legs):
        a = math.tau * i / legs + turn
        x, z = math.sin(a), math.cos(a)
        arm = tube([(x * .02, hub + .015, z * .02), (x * reach * .55, hub - .005, z * reach * .55), (x * reach, hub - .03, z * reach)], .015, finish, sides=6, smooth=1)
        fork = lathe([(0, 0), (.012, 0), (.012, .02), (0, .024)], finish, at=(x * reach, .05, z * reach), sides=8)
        roll = lathe([(0, -.011), (.02, -.011), (.024, -.007), (.024, .007), (.02, .011), (0, .011)], RUBBER, at=(x * reach, .0245, z * reach), turn=(0, 37 * i, 90), sides=12)
        out += [arm, fork, roll]
    return out


def steno(cloth, frame=GRAY):
    """A typist's chair: a rolled seat and a small back on a sprung arm. 0.49 to the seat's top."""
    skin = LEATHER + cloth
    out = star(frame)
    out += [lathe([(.024, .14), (.024, .27), (.017, .275), (.017, .385), (0, .385)], frame, sides=14), box((.26, .022, .24), (0, .385, 0), frame, r=.008, steps=1),
            pad((.46, .072, .44), (0, .407, .01), skin, .014, .03, front=.016), welt(.452, .432, .43, LEATHER + dark(cloth, .3), .05)]
    out.append(tube([(0, .392, -.06), (0, .39, -.2), (0, .42, -.268), (0, .56, -.282), (0, .76, -.262)], .0125, frame, smooth=3, sides=8))
    out.append(pad((.4, .25, .05), (0, .645, -.215), skin, .012, .022, (-7, 0, 0), .03))
    out.append(lathe([(0, 0), (.02, 0), (.022, .006), (.016, .016), (0, .018)], RUBBER, at=(0, .62, -.29), turn=(-90, 0, 0), sides=12))
    out.append(tube([(.05, .39, .02), (.2, .375, .05)], .006, CHROME, sides=6))
    return shade(out, .1, .5, 20)


def steel_chair(cloth, frame=CHROME):
    """A side chair: two bent tubes carry a stuffed seat and back."""
    skin = LEATHER + cloth
    out = [pad((.43, .05, .42), (0, .42, .01), skin, .014, .022, front=.012), pad((.4, .29, .036), (0, .6, -.216), skin, .012, .016, (-8, 0, 0), .022)]
    for x in (-1, 1):
        out.append(tube([(x * .2, .006, .215), (x * .2, .36, .19), (x * .2, .41, .15), (x * .2, .41, -.14), (x * .2, .45, -.2), (x * .19, .7, -.226), (x * .185, .885, -.255)], .011, frame, smooth=3, sides=8))
        out.append(tube([(x * .2, .006, -.235), (x * .19, .3, -.16), (x * .185, .408, -.13)], .011, frame, smooth=2, sides=8))
        out += [lathe([(.014, 0), (.016, .002), (.016, .022), (.0115, .026)], RUBBER, at=(x * .2, 0, z), sides=8) for z in (.215, -.235)]
    out += [tube([(-.198, .2, .202), (.198, .2, .202)], .008, frame, sides=6), tube([(-.19, .4, -.13), (.19, .4, -.13)], .009, frame, sides=6), tube([(-.185, .885, -.255), (-.15, .905, -.258), (.15, .905, -.258), (.185, .885, -.255)], .011, frame, smooth=2, sides=8)]
    return shade(out, .1, .5, 20)


def folding(tone):
    """A steel folding chair with a pressed seat and back."""
    metal, frame = tone + " r0.5 m0.2", dark(tone, .25) + " r0.45 m0.5"
    seat = sheet((.385, .4), metal, at=(0, 0, 0), parts=(10, 10))
    bend(seat, lambda p: Vector((p.x * (1 - .05 * (.2 - p.z) / .4), .452 - .012 * (1 - (p.x / .19) ** 2) * (1 - (p.z / .2) ** 4) - .02 * max(0, p.z / .2) ** 5 - .012 * max(0, abs(p.x) / .19) ** 8, p.z + .03)))
    modify(seat, "SOLIDIFY", thickness=.006, offset=-1)
    back = sheet((.39, .19), metal, turn=(0, 0, 0), parts=(10, 5))
    bend(back, lambda p: Vector((p.x, .79 - p.z, -.222 - .02 * (1 - (p.x / .195) ** 2) - .018 * (-p.z / .095))))
    modify(back, "SOLIDIFY", thickness=.006, offset=0)
    out = [sharpen(seat, 50), sharpen(back, 50)]
    for x in (-1, 1):
        out.append(tube([(x * .208, .008, .235), (x * .205, .44, -.12), (x * .2, .86, -.238), (x * .17, .9, -.249), (0, .905, -.252)], .0105, frame, smooth=2, sides=8))
        out.append(tube([(x * .19, .008, -.262), (x * .188, .43, .13)], .0105, frame, sides=8))
        out += [lathe([(.012, 0), (.0145, .002), (.0145, .025), (.011, .03)], RUBBER, at=(x * q, 0, z), sides=8) for q, z in ((.208, .24), (.19, -.264))]
        out.append(lathe([(0, 0), (.013, 0), (.011, .005), (0, .007)], CHROME, at=(x * .216, .3, -.005), turn=(0, 0, -90 * x), sides=8))
    out += [tube([(-.207, .1, .162), (.207, .1, .162)], .0065, frame, sides=6), tube([(-.19, .12, -.212), (.19, .12, -.212)], .0065, frame, sides=6)]
    return shade(out, .1, .5, 20)


def slatted_back(wood, y=.48, high=.38, wide=.36):
    out = []
    for i in range(5):
        x = (i - 2) * wide / 4.6
        slat = box((.034, high, .012), (0, 0, 0), wood)
        modify(slat, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
        bend(slat, lambda p, x=x: Vector((p.x + x * (1 + .12 * p.y / high), p.y + y, p.z - .195 - .06 * (p.y / high) ** 1.5 - .018 * (1 - (x / wide * 2) ** 2))))
        out.append(bevel(slat, .003, 1, 40))
    rail = box((.43, .085, .024), (0, 0, 0), wood)
    modify(rail, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")
    bend(rail, lambda p: Vector((p.x, p.y + y + high - .015 + (.016 * (1 - (p.x / .215) ** 2) if p.y > .05 else 0), p.z - .254 - .022 * (1 - (p.x / .215) ** 2))))
    out.append(bevel(rail, .006, 2, 40))
    return out


def office_chair(tone, cloth, swivel=False):
    """A slatted wooden office chair with a cushion. `swivel` puts it on castors and gives it arms."""
    wood = OAK + tone
    seat = box((.45, .036, .44), (0, .425, 0), wood)
    modify(seat, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    bend(seat, lambda p: Vector((p.x * (1 - .06 * (.22 - p.z) / .44), p.y, p.z)))
    out = [bevel(seat, .012, 2, 40), pad((.38, .034, .37), (0, .459, .005), CLOTH + cloth, .012, .014, most=420), *slatted_back(wood)]
    if swivel:
        out += star(wood, .26, 4, .11, math.pi / 4) + [lathe([(.022, .15), (.022, .4), (.06, .405), (.06, .427), (0, .427)], GRAY, sides=14)]
        for x in (-1, 1):
            arm = tube([(x * .21, .72, -.232), (x * .245, .665, -.16), (x * .252, .66, .1), (x * .245, .65, .16)], .017, wood, smooth=3, sides=8)
            bend(arm, lambda p: Vector((p.x * 1.0 + (p.x - .25 * x) * .5, p.y, p.z)))
            out += [arm, post((x * .215, .43, .11), (x * .248, .65, .1), .013, .013, wood, 8, .004)]
    else:
        for x in (-1, 1):
            out += [post((x * .2, 0, .195), (x * .18, .427, .17), .013, .018, wood), post((x * .195, 0, -.21), (x * .17, .427, -.18), .013, .018, wood), post((x * .194, .15, .186), (x * .186, .17, -.198), .009, .009, wood, 6, .003)]
        out += [post((-.19, .2, .184), (.19, .2, .184), .009, .009, wood, 6, .003), post((-.182, .22, -.197), (.182, .22, -.197), .009, .009, wood, 6, .003)]
    return shade(out, .1, .5, 20)


def executive(cloth):
    """A buttoned leather swivel chair for the colonel, 0.52 to its seat."""
    skin, wood = LEATHER + cloth, OAK + WOODS["walnut"]
    out = star(wood, .29, 5, .12) + [lathe([(.026, .16), (.026, .38), (.08, .4), (.08, .43), (0, .43)], GRAY, sides=14)]
    out += [pad((.55, .1, .52), (0, .425, .01), skin, .016, .035, front=.02), welt(.542, .512, .46, LEATHER + dark(cloth, .3), .05)]
    spots = [(x * .13 + (.065 if row % 2 else 0), .12 + row * .12) for row in range(4) for x in ((-1.5, -.5, .5, 1.5) if row % 2 == 0 else (-1.5, -.5, .5))]
    out.append(pad((.53, .62, .085), (0, .52, -.265), skin, .03, .035, (-8, 0, 0), .035, 5, spots, .022, 2400))
    for x in (-1, 1):
        out.append(tube([(x * .27, .45, -.18), (x * .305, .52, -.2), (x * .31, .66, -.18), (x * .31, .675, .02), (x * .31, .64, .15), (x * .29, .5, .15), (x * .27, .45, .1)], .014, wood, smooth=3, sides=8))
        out.append(pad((.06, .034, .27), (x * .31, .67, -.03), skin, .006, .012, most=200))
    return shade(out, .12, .5, 20)


def cushioned(w, d, h, seat_y, cloth, tone, spare=1, high=.92, legs=.12, arm=.15, arm_top=.6, cloth_kind=LEATHER, buttons=True, seat_shade=.06):
    """An armchair or a couch with loose seat cushions: `spare` of them side by side."""
    skin, lit, wood = cloth_kind + cloth, cloth_kind + mix(cloth, "#ffffff", seat_shade), OAK + tone
    out = [pad((w - .02, .17, d - .06), (0, legs, -.01), skin, 0, .025, cells=1, most=200)]
    room = (w - arm * 2 - .01) / spare
    for i in range(spare):
        x = (i - (spare - 1) / 2) * room
        out.append(pad((room - .006, .135, d - .17), (x, seat_y - .135, .055), lit, .022, .04))
        out.append(welt(room - .014, d - .178, seat_y - .035, cloth_kind + dark(cloth, .25), .05))
    out[-1].matrix_world = out[-1].matrix_world @ Matrix.Identity(4)
    if spare > 1:  # Each cord round its own cushion.
        cords = [t for t in out if t.name.startswith("tube")]
        for i, cord in enumerate(cords):
            cord.matrix_world = Matrix.Translation(game((i - (spare - 1) / 2) * room, 0, 0)) @ cord.matrix_world
    spots = ()
    if buttons:
        n = max(2, round((w - arm * 2) / .2))
        spots = [((i - (n - 1 - row % 2) / 2) * .2, .16 + row * .16) for row in range(2) for i in range(n - row % 2)]
    out.append(pad((w - arm * 1.7, high - legs - .1, .17), (0, legs + .1, -d / 2 + .1), skin, .035, .06, (-8, 0, 0), 0, 5 if buttons else 3, spots, .02, 2200 if buttons else 800))
    for x in (-1, 1):
        side = pad((arm, arm_top - legs, d - .04), (x * (w / 2 - arm / 2), legs, 0), skin, 0, min(.055, arm * .42), cells=1, most=420)
        bend(side, lambda p: Vector((p.x + x * .02 * max(0, (p.y - .2) / .3), p.y, p.z)))
        out.append(side)
        ring = [(x * (w / 2 - arm / 2) + a, b) for a, b in rounded(arm - .035, arm_top - legs - .05, .035, 0, legs + (arm_top - legs) / 2 + .005, 4)]
        out.append(tube([(a, b, d / 2 - .0205) for a, b in [*ring, ring[0]]], .0045, cloth_kind + dark(cloth, .25), sides=5))
        for z in (-1, 1):
            out.append(lathe([(0, 0), (.014, 0), (.024, legs), (0, legs)], wood, at=(x * (w / 2 - .09), 0, z * (d / 2 - .09)), sides=10))
    bpy.context.view_layer.update()
    return shade(out, .16, .55, 20)


def easy(cloth, tone):
    """An armchair of the fifties with open wooden arms and loose cushions."""
    wood, cloth_ = OAK + tone, CLOTH + cloth
    out = [pad((.56, .13, .57), (0, .33, .07), cloth_, .024, .04, front=.015), pad((.55, .56, .12), (0, .4, -.225), cloth_, .03, .045, (-13, 0, 0)), welt(.55, .56, .41, CLOTH + dark(cloth, .25), .05)]
    for x in (-1, 1):
        out += [post((x * .335, 0, .3), (x * .335, .575, .26), .014, .021, wood), post((x * .335, 0, -.34), (x * .335, .6, -.24), .014, .021, wood)]
        arm = box((.07, .026, .66), (0, 0, 0), wood)
        modify(arm, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")
        bend(arm, lambda p: Vector((x * .335 + p.x * (1 + .25 * math.sin((p.z + .33) / .66 * math.pi)), .572 + p.y + .02 * (p.z / .33) ** 2, p.z)))
        out += [bevel(arm, .01, 2, 40), box((.024, .05, .56), (x * .3, .28, -.02), wood, r=.005, steps=1)]
    out += [box((.62, .055, .024), (0, .285, .27), wood, r=.005, steps=1), box((.62, .05, .024), (0, .27, -.28), wood, r=.005, steps=1)]
    out += [box((.62, .045, .02), (0, y, -.245 - (y - .3) * .26), wood, r=.005, steps=1, turn=(-13, 0, 0)) for y in (.55, .86)]
    for x in (-1, 1):
        out.append(tube([(x * .3, .28, -.27), (x * .3, .6, -.345), (x * .3, .93, -.435)], .015, wood, sides=8))
    return shade(out, .14, .55, 20)


def padded_bench(cloth, long=1.5, frame=GRAY):
    """A bench with a stuffed top on bent tubes, 0.47 high."""
    out = [pad((long, .06, .4), (0, .412, 0), LEATHER + cloth, .01, .024, cells=3), welt(long - .008, .392, .437, LEATHER + dark(cloth, .3), .04), box((long - .1, .02, .3), (0, .394, 0), frame, r=.004, steps=1)]
    for x in (-1, 1):
        q = x * (long / 2 - .16)
        out.append(tube([(q, .01, .17), (q, .36, .15), (q, .39, .12), (q, .39, -.12), (q, .36, -.15), (q, .01, -.17)], .012, frame, smooth=3, sides=8))
        out += [tube([(q, .12, .163), (q, .12, -.163)], .008, frame, sides=6), *[lathe([(.014, 0), (.017, .002), (.017, .02), (.0125, .024)], RUBBER, at=(q, 0, z), sides=8) for z in (.17, -.17)]]
    out.append(tube([(-(long / 2 - .16), .12, 0), (long / 2 - .16, .12, 0)], .008, frame, sides=6))
    return shade(out, .1, .5, 20)


def seats():
    return {
        "steno_olive": lambda: steno("#6d7a5c"), "steno_dark": lambda: steno("#4a4a44"), "steno_oxblood": lambda: steno("#6f3a30"), "steno_tan": lambda: steno("#9c8a62"),
        "steel_tan": lambda: steel_chair("#a08d66"), "steel_brown": lambda: steel_chair("#6f4a3a"), "steel_dark": lambda: steel_chair("#4a4a44"),
        "folding_tan": lambda: folding("#9a8a68"), "folding_gray": lambda: folding("#7c8779"),
        "office_oak": lambda: office_chair(WOODS["walnut"], "#6d6a4d"), "banker_oak": lambda: office_chair(WOODS["walnut"], "#6d6a4d", True),
        "executive": lambda: executive("#5a2620"), "easy_tan": lambda: easy("#96754f", WOODS["walnut"]),
        "couch_brown": lambda: cushioned(1.76, .8, .9, .44, "#5a3a28", WOODS["dark"], 2, .86, .1, .18, .6),
        "club_tan": lambda: cushioned(.86, .8, 1.0, .45, "#7a4526", WOODS["dark"], 1, 1.02, .13, .14, .585),
        "bench_brown": lambda: padded_bench("#6b5a45"), "bench_blue": lambda: padded_bench("#5f6f74", 1.15),
    }


if __name__ == "__main__":
    start()
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    made = {name: make() for name, make in seats().items() if not asked or any(a in name for a in asked)}
    for name, things in made.items():
        print(name, triangles(things))
    if "--look" in sys.argv or asked:
        sheet_of(made, ROOT / "out/look/seat_things.jpg")
    else:
        pack("art/models/seat_things", made, "Office chairs, steel and folding chairs, padded benches, armchairs and a couch of the 1950s", "tools/assets/seat_things.py")
