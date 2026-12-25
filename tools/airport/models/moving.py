"""The moving walkways' still parts, and the carousel's island, hatches and rubber strips.

  python tools/airport/models/moving.py [picture [angle]]
"""
from shared import *

LONG, RAIL, WIDTH = 11.0, .62, 1.0 # As in airport_walkway.gd.
HALF = LONG / 2
REACH = HALF - .36 # Where the rail's bends have their middles.


def deck(side):
    """The low steel wall that carries the glass: skirt, sloped cap and the channel the glass stands in."""
    section = [(-.058, .012), (-.058, .165), (-.046, .190), (-.018, .205), (-.012, .222), (.012, .222), (.018, .205), (.046, .190), (.058, .165), (.058, 0)]
    rows = [[(x, y, side * (RAIL + z * side)) for z, y in section] for x in (-REACH + .22, REACH - .22)]
    out = [on(grid(rows, "#ffffff", crease=20), "airport_brushed", "#a3a39f")]
    n = 6
    for i in range(1, n): # Joints between its lengths.
        x = -REACH + .22 + i * (2 * REACH - .44) / n
        for z in (-.0585, .0585):
            out.append(box((.003, .150, .001), (x, .014, side * RAIL + z), "#2a2b2c r0.4 m0.55"))
    # A black bead that holds the glass, and brushes along the belt.
    out.append(box((2 * REACH - .3, .006, .018), (0, .222, side * RAIL), "#101011 r0.5"))
    out.append(box((2 * REACH - .1, .010, .010), (0, .020, side * (RAIL - .063)), "#101011 r0.5"))
    return out


def newel(end, side):
    """Where the rubber rail dives into the deck: a rounded housing with a brush around the opening."""
    top = [(-.300, 0), (.175, 0), (.192, .020), (.192, .150), (.180, .240), (.140, .330), (.095, .372), (.050, .388), (-.010, .384), (-.080, .345), (-.180, .262), (-.300, .205)]
    out = [on(cut_out([(end * x, y) for x, y in top][::end], .128, "#ffffff", at=(end * REACH, 0, side * RAIL), r=.014), "airport_brushed", "#a3a39f")]
    out.append(box((.030, .058, .096), (end * (REACH + .148), .294, side * RAIL), "#101011 r0.5", r=.008, turn=(0, 0, end * 26), steps=1))
    out.append(box((.476, .035, .132), (end * (REACH - .055), 0, side * RAIL), "#2a2b2c r0.4 m0.55", r=.003, steps=1))
    for x, y in ((-.24, .10), (.13, .06), (.13, .16)):
        out.append(bolt((end * (REACH + x), y, side * RAIL + side * .064), (90 * side, 0, 0), .005))
    return out


def button(end):
    """The red stop on the end that faces whoever steps on or off."""
    z = -end * RAIL
    face = -end
    at = (end * REACH, .27, z + face * .064)
    turn = (90 * face, 0, 0)
    return [lathe([(.046, 0), (.046, .004), (.040, .009), (.024, .010)], "#f4b80c r0.5", at=at, turn=turn, sides=24),
            lathe([(.013, .006), (.013, .016), (.023, .019), (.026, .024), (.022, .030), (.012, .033), (0, .034)], "#b8231c r0.5", at=at, turn=turn, sides=20)]


def comb(end):
    """The plate to step on, grooved, with yellow teeth that run into the belt."""
    out = [on(box((.62, .012, WIDTH + .10), (end * (HALF - .16), 0, 0), "#ffffff", r=.003, steps=1), "airport_brushed", "#8f908c")]
    for i in range(9):
        out.append(box((.012, .0032, WIDTH + .02), (end * (HALF + .10 - i * .042), .0115, 0), "#5d5e5c r0.4 m0.55" if i % 2 else "#a9aaa6 r0.4 m0.55"))
    out.append(box((.055, .010, WIDTH), (end * (HALF - .375), .010, 0), "#f4b80c r0.5", r=.003, steps=1))
    for i in range(40):
        z = -WIDTH / 2 + .0125 + i * .025
        out.append(cut_out([(0, 0), (.050, 0), (.050, .003), (0, .0085)], .011, "#d9a40c r0.5", at=(end * (HALF - .400) - end * 0, .0100, z), turn=(0, 180 if end > 0 else 0, 0)))
    return out


def frame():
    out = []
    for side in (-1, 1):
        out += deck(side)
        for end in (-1, 1):
            out += newel(end, side)
            for t in range(1, 6): # Clamps along the glass.
                pass
    for end in (-1, 1):
        out += button(end) + comb(end)
    return out


# --- The carousel, as in airport_carousel.gd: the wall at z = 0, the bend toward +Z.

LEG, BEND, WIDE, HEIGHT = 5.9, 1.55, .95, .42
INNER = BEND - WIDE / 2 - .1


def oval(r, z0=0.0, sides=20):
    """The island's outline from the wall, around its end and back."""
    return [(-r, z0)] + [(math.cos(math.pi - math.pi * i / sides) * r, LEG + math.sin(math.pi * i / sides) * r) for i in range(sides + 1)] + [(r, z0)]


def island():
    """A steel plinth with a rounded shoulder and a laminate top in lengths."""
    rows = []
    for inset, y in ((0, HEIGHT - .05), (0, .560), (.004, .588), (.018, .610), (.040, .620), (.075, .622)):
        rows.append([(x, y, z) for x, z in oval(INNER - inset)])
    out = [on(grid(rows, "#ffffff", crease=50), "airport_brushed", "#a3a39f")]
    r = INNER - .078
    out.append(on(cut_out([(x, -z) for x, z in oval(r)], .010, "#ffffff", at=(0, .622, 0), turn=(-90, 0, 0), r=.003), "airport_laminate", "#d3cebf"))
    for z in (1.5, 3.0, 4.5, LEG):
        out.append(box((2 * r, .0012, .004), (0, .6265, z), "#4a4b4a r0.6"))
        for side in (-1, 1):
            out.append(box((.0014, .150, .004), (side * (INNER + .0004), .400, z), "#4a4b4a r0.6"))
    return out


def pillar():
    """The sign on the island: a post, a light box for posters and the number over it. Its origin is the island's top."""
    out = [on(box((.13, 1.92, .10), (0, 0, 0), "#ffffff", r=.012, steps=2), "airport_brushed", "#a3a39f")]
    out.append(lathe([(.16, 0), (.16, .010), (.13, .022), (.10, .026)], ALUMINUM, sides=28))
    black = "#1a1b1c r0.5"
    out.append(box((.92, 1.28, .120), (0, .120, 0), black, r=.022))
    for face in (-1, 1): # A frame around each poster.
        out.append(frame_of(.80, 1.18, .026, .014, (0, .76, face * .062), ALUMINUM, r=.004))
    out.append(box((.64, .52, .150), (0, 1.46, 0), black, r=.026))
    for face in (-1, 1):
        out.append(frame_of(.55, .43, .010, .006, (0, 1.72, face * .0755), "#77797a r0.4 m0.55", r=.002))
    out.append(lathe([(.098, 0), (.098, .018), (.080, .030)], black, at=(0, 1.985, 0), sides=24))
    return out


def dome():
    """The lamp's cap, ribbed like a lens."""
    line = [(.076, 0), (.079, .006)]
    for i in range(6):
        line += [(.078 - i * .0014, .012 + i * .011), (.0745 - i * .0014, .0175 + i * .011)]
    return [lathe(line + [(.060, .098), (.040, .118), (.016, .127), (0, .128)], "#ffffff r0.25", sides=24, crease=20)]


def hatch():
    """The frame around an opening in the wall, with a hood, a rail for the strips and bolts."""
    wide = WIDE + .06
    out = []
    steel = "airport_brushed"
    for side in (-1, 1):
        out.append(on(box((.078, 1.34, .100), (side * (wide / 2 + .036), 0, .140), "#ffffff", r=.010), steel, "#a3a39f"))
        out.append(box((.012, .80, .020), (side * (wide / 2 + .080), .46, .172), "#141415 r0.8", r=.004, steps=1))
        for y in (.10, .70, 1.24):
            out.append(bolt((side * (wide / 2 + .036), y, .190), (90, 0, 0), .007))
    out.append(on(cut_out([(-.0, 0), (.13, .006), (.125, .030), (.060, .115), (0, .125)], wide + .150, "#ffffff", at=(0, 1.300, .092), turn=(0, -90, 0), r=.006), steel, "#a3a39f"))
    out.append(box((wide, .035, .012), (0, 1.292, .155), "#77797a r0.4 m0.55"))
    # The dark behind, as a shallow box so that it reads as a way through.
    for size, at in (((wide, .92, .006), (0, HEIGHT - .04, .1045)),):
        out.append(box(size, at, "#050505 r0.8"))
    return out


def strip():
    """One rubber strip, hanging from its top edge, thicker at the hem."""
    rows = []
    for i in range(9):
        t = i / 8
        y = -.86 * t
        bow = .010 * math.sin(t * math.pi * .9)
        thick = .0055 if i < 8 else .003
        rows.append([(-.057, y, bow - .002), (-.050, y, bow + thick), (.050, y, bow + thick), (.057, y, bow - .002), (.050, y, bow - .002), (-.050, y, bow - .002)])
    skin = on(grid(rows, "#ffffff", closed=True, crease=60), "airport_grain", "#1a1a1b")
    wear(skin, lambda p: (-p.y - .5) / .36, "#3a3a3b", .7)
    return [skin] + [bolt((x, -.022, .0055), (90, 0, 0), .006) for x in (-.035, .035)]


start()
finish({"frame": frame()}, "art/models/airport_walkway/walkway.glb", reach=.10, rays=8)
start()
sys.argv[1:] = [a.replace(".png", "_carousel.png") for a in sys.argv[1:]]
finish({"island": island(), "pillar": pillar(), "dome": dome(), "hatch": hatch(), "strip": strip()}, "art/models/airport_carousel/carousel.glb", reach=.10, plain=("dome",))
