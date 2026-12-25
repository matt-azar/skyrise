#!/usr/bin/env python3
"""The rest stop's gasoline pump and its nozzle. Run with Blender's Python: [DIR to draw into] [names]."""
from parts import *


def pump():
    out = []
    # The foot, bolted down.
    out += [box((.64, .035, .52), (0, 0, 0), DULL, r=.006, steps=1), box((.58, .075, .46), (0, .03, 0), DARK, r=.008, steps=1)]
    out += bolts([(x, .035, z) for x in (-.295, .295) for z in (-.235, .235)], radius=.012)
    # The lower cabinet, with a door in front and behind.
    out += [box((.56, .95, .42), (0, .10, 0), TEAL, r=.035, steps=2)]
    for q in (1, -1):
        turn = (0, 0 if q > 0 else 180, 0)
        z = .2105 * q
        out += [frame(.47, .62, .006, .004, "#073b3a r0.55", (0, .50, z), turn, .028, 0, 2), panel(.452, .602, .010, "#0c6b69 r0.35 m0.2", (0, .50, z), turn, .024, .003, 2)]
        out += [panel(.46, .055, .008, STEEL, (0, .145, z), turn, .006, 0, 1)] # A kick plate.
        out += [lathe([(.016, 0), (.016, .006), (.012, .009), (0, .009)], CHROME, (.18 * q, .72, z + .006 * q), (90 * q, 0, 0), sides=14)]
        out += [box((.004, .012, .004), (.18 * q, .714, z + .016 * q), BLACK)]
        out += [box((.26, .006, .006), (0, .275 + i * .018, z + .006 * q), "#07403f r0.55") for i in range(4)] # Slits for air.
    # The bright band between the two halves.
    out += [ring(rounded(.56, .42, .035, steps=3), [(-.02, .985), (.010, .99), (.018, 1.005), (.018, 1.035), (.010, 1.05), (-.02, 1.055)], CHROME)]
    # The head: rounded, with a dial behind glass on both faces.
    out += [box((.58, .555, .45), (0, 1.055, 0), WHITE, r=.045, steps=2)]
    for q in (1, -1):
        turn = (0, 0 if q > 0 else 180, 0)
        z = .225 * q
        out += [panel(.45, .285, .012, "#121617 r0.55", (0, 1.285, z), turn, .03, 0)]
        out += [frame(.48, .315, .018, .036, CHROME, (0, 1.285, z + .002 * q), turn, .042, .006, 3)]
        # The price's bright field and a thin frame around it.
        out += [panel(.30, .09, .014, "#c8561c r0.4 g0.3", (0, 1.515, z), turn, .016, .003, 2), frame(.32, .11, .008, .022, CHROME, (0, 1.515, z + .001 * q), turn, .022, .003, 2)]
        # Windows that the number wheels stand in.
        for row, wide, x in ((1.33, .275, -.024), (1.215, .275, -.024)):
            out += [frame(wide, .095, .006, .008, DULL, (x * q, row, z + .010 * q), turn, .006, 0, 1)]
        out += [panel(.05, .19, .006, CREAM, (.170 * q, 1.272, z + .008 * q), turn, .006, 0, 1)]
        out += screws([(sx * .232, 1.285 + sy * .150, z + .020 * q) for sx in (-1, 1) for sy in (-1, 1)], radius=.005, turn=(90 * q, 0, 0))
    # The holster on the side: a pressed cup with a lip, and the switch behind it.
    out += [panel(.17, .34, .012, STEEL, (.286, 1.0, 0), (0, 90, 0), .03, 0, 2)]
    out += [frame(.17, .34, .012, .024, CHROME, (.288, 1.0, 0), (0, 90, 0), .03, .004, 2)]
    out += [limb([(.30, .90, .0), (.345, .885, 0), (.385, .90, 0), (.392, .945, 0)], [.045, .048, .044, .040], STEEL, sides=12, flat=1.0)]
    out += [box((.035, .02, .07), (.312, 1.10, 0), "#b8281c r0.35 m0.2", r=.006, steps=1)]
    # Where the hose comes out: a swivel, and a mast that keeps it off the ground.
    out += [lathe([(.034, 0), (.034, .012), (.024, .016), (.024, .03), (0, .03)], CHROME, (.285, 1.585, 0), (0, 0, -90), sides=16)]
    out += [limb([(.27, 1.595, 0), (.30, 1.60, 0), (.312, 1.607, 0), (.300, 1.622, 0)], [.018, .021, .022, .020], CHROME, sides=12)]
    out += [lathe([(.0235, i * .008 + d) for i in range(5) for d in (0, .004)] , DULL, (.300, 1.575, 0), sides=10)]
    # The globe's collar.
    out += [lathe([(.15, 0), (.15, .012), (.115, .022), (.105, .055), (.125, .065), (.12, .075), (0, .075)], CHROME, (0, 1.606, 0), sides=20)]
    shade(out, reach=.05, strength=.55, rays=12)
    # The globe: a drum of milk glass with two lenses in bright rims.
    milk = [lathe([(.0, -.105), (.07, -.102), (.13, -.092), (.172, -.075), (.186, -.062), (.198, -.045), (.202, 0), (.198, .045), (.186, .062), (.172, .075), (.13, .092), (.07, .102), (0, .105)], "#f4f8f0 r0.3 g1.3", (0, 1.865, 0), (90, 0, 0), sides=28, crease=60)]
    rims = [lathe([(.168, .074), (.176, .084), (.190, .080), (.196, .062), (.190, .056)], CHROME, (0, 1.865, 0), (90 * q, 0, 0), sides=28) for q in (1, -1)]
    rims += [box((.07, .03, .13), (0, 1.655, 0), CHROME, r=.01, steps=1)]
    return {"Pump": out + rims + milk}


def nozzle():
    """Held by its grip. The spout points to -Z, and the hose goes in at (0, .09, .13)."""
    cast = "#8f999b r0.35 m0.8"
    red = "#a3281c r0.55"
    out = [limb([(0, .088, .150), (0, .092, .125), (0, .100, .09), (0, .108, .03), (0, .112, -.02), (0, .112, -.055), (0, .108, -.075)], [.019, .020, .019, .0185, .026, .027, .020], cast, sides=12, flat=.92)]
    out += [limb([(0, .097, .105), (0, .106, .06), (0, .111, .015)], [.0225, .0225, .0225], red, sides=12, flat=.95)] # A rubber cover on the grip.
    out += [lathe([(.021, 0), (.024, .004), (.024, .018), (.021, .022), (.0, .022)], CHROME, (0, .128, -.035), sides=12)]
    out += [limb([(0, .108, -.07), (0, .113, -.12), (0, .108, -.165), (0, .090, -.215), (0, .062, -.26)], [.0145, .0125, .0125, .0122, .0120], CHROME, sides=12)]
    out += [lathe([(.0165, i * .006 + d) for i in range(8) for d in (0, .003)], DULL, (0, .1085, -.075), (-86, 0, 0), sides=10)] # The spring on the spout.
    # The guard and the lever.
    out += [tube([(0, .084, .108), (0, .040, .095), (0, .022, .06), (0, .020, .0), (0, .036, -.045), (0, .092, -.058)], .0062, cast, sides=8, smooth=4)]
    out += [limb([(0, .088, -.030), (0, .068, -.005), (0, .058, .035), (0, .062, .085)], [.006, .0075, .0075, .006], CHROME, sides=8, flat=1.7)]
    # The swivel to the hose.
    out += [lathe([(.021, 0), (.0235, .004), (.0235, .018), (.0205, .022), (.0205, .034), (.018, .036)], CHROME, (0, .0925, .118), (84, 0, 0), sides=12)]
    shade(out, reach=.03, strength=.5, rays=12)
    return {"Nozzle": out}


if __name__ == "__main__":
    run({"pump": (pump, True), "nozzle": (nozzle, False)},
        {"pump": [((1.3, 1.5, 1.5), (0, 1.0, 0), 45), ((.7, 1.4, .8), (.05, 1.25, 0), 45)], "nozzle": [((.35, .25, .1), (0, .08, -.04), 45)]})
