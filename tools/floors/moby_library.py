"""The Sub-Sub-Librarian's library on storey 1: `library`, with the whole novel on a lectern, and `stacks`.

Scripts are in game/props/moby/library_*.gd. The numbers of the shelves are the same as in library_shelf.gd.
"""
from moby_kit import *

WOOD, DARK, CREAM = "moby_beam", "#3a281b r0.6", "#cfc6b0 r0.6"
PROPS = {}


def add(name, boxes=None, script=None, **k): PROPS["moby_library_" + name] = prop(boxes, script=script and "moby/library_" + script, **k)
def leg(x, z, h, w=.06, m=WOOD): return lathe([[0, 0], [w * .55, 0], [w * .6, .03], [w * .35, .07], [w * .5, h * .25], [w * .62, h * .5], [w * .4, h * .72], [w * .62, h * .8], [w * .62, h], [0, h]], x, 0, z, m, sides=12)


# The novel's lectern: a vertebra for a foot, a tusk for a stem and two ribs that hold the desk
LEAN = 24
desk_y, desk_z = 1.02, 0.0
add("lectern", [
    lathe([[0, 0], [.3, 0], [.32, .03], [.29, .08], [.2, .12], [.17, .16], [.2, .2], [.18, .23], [0, .23]], 0, 0, 0, BONE, sides=28),
    *[b(.09, .06, .26, .27 * math.cos(math.radians(a)), .03, -.27 * math.sin(math.radians(a)), BONE, r=.025, turn=[0, a + 90, 0]) for a in (30, 150, 270)],
    lathe([[0, 0], [.085, 0], [.09, .04], [.062, .12], [.055, .4], [.05, .6], [.075, .68], [.06, .72], [0, .72]], 0, .22, 0, BONE, sides=20),
    *[lathe([[.063, 0], [.068, .008], [.063, .016]], 0, y, 0, BRASS, sides=20) for y in (.36, .86)],
    *[tube([[sx * .03, .84, .02], [sx * .16, .88, .05], [sx * .25, .97, .06], [sx * .27, 1.03, .0]], .021, BONE) for sx in (-1, 1)],
    b(.6, .03, .47, 0, desk_y - .015, desk_z, DARK, r=.008, turn=[LEAN, 0, 0]),
    b(.56, .012, .43, 0, desk_y + .004, desk_z, WOOD, turn=[LEAN, 0, 0]),
    b(.6, .045, .022, 0, desk_y - .1, desk_z + .222, BONE, r=.008, turn=[LEAN, 0, 0]),
    hit(.5, .85, .4, 0, 0, 0),
], script="book")
add("novel", [b(.02, .002, .02, 0, 0, 0, DARK)], script="book")

# Shelves. Backs are at the wall, and a bar lies across the books of every shelf.
def shelving(wide, bays, step, count, first, pitch, face, depth, sides, top):
    """`face` is from the middle to the front of the uprights."""
    q = [s(wide + .04, top, depth * sides + .03, 0, 0, 0, "none")]
    for i in range(bays + 1): q.append(b(.045, top, depth * sides + .02, (i - bays / 2) * step, 0, 0, WOOD))
    q.append(b(wide, top - .04, .02, 0, .02, 0 if sides == 2 else -depth / 2 + .012, DARK))
    q.append(b(wide + .1, .1, depth * sides + .06, 0, 0, 0, DARK, r=.01))
    for k in range(count): q.append(b(wide, .026, depth * sides, 0, first - .026 + k * pitch, 0, WOOD))
    q += [b(wide + .08, .05, depth * sides + .05, 0, top - .03, 0, WOOD, r=.012), b(wide + .16, .045, depth * sides + .12, 0, top + .02, 0, DARK, r=.015)]
    for side in range(sides):
        z = (face + .012) * (1 if side == 0 else -1)
        for k in range(count):
            q.append(tube([[-wide / 2, first + k * pitch + .085, z], [wide / 2, first + k * pitch + .085, z]], .0075, BRASS, sides=6))
    return q

add("case", shelving(8.4, 7, 1.2, 8, .13, .38, .165, .33, 1, 3.17) + [ # The ladder's rail
    tube([[-4.2, 2.35, .25], [4.2, 2.35, .25]], .014, BRASS), *[tube([[(i - 3.5) * 1.2, 2.35, .16], [(i - 3.5) * 1.2, 2.35, .25]], .01, BRASS, sides=6) for i in range(8)]], script="shelf")
add("row", shelving(6.4, 5, 1.28, 6, .13, .38, .335, .335, 2, 2.42) + [
    *[s(.13, 3.86, .13, sx * 3.29, 0, 0, WOOD) for sx in (-1, 1)],
    *[b(.012, .3, .34, sx * 3.36, 1.5, 0, "#1f1812 r0.7", r=.004) for sx in (-1, 1)]], script="shelf")
rungs = [y for y in (.24, .52, .8, 1.08, 1.36, 1.64, 1.92, 2.2)]
def on_ladder(y): return .64 - (y / 2.45) * .4
add("ladder_body", [q for sx in (-1, 1) for q in (
    b(.034, 2.5, .07, sx * .21, .02, .44, WOOD, r=.008, turn=[-9.4, 0, 0]), b(.09, .026, .09, sx * .21, .032, .642, IRON, turn=[0, 0, 90], shape="cylinder"),
    tube([[sx * .21, 2.3, .27], [sx * .21, 2.375, .25], [sx * .21, 2.35, .228]], .009, BRASS))] + [b(.4, .026, .09, 0, y, on_ladder(y), WOOD, r=.006) for y in rungs])
add("ladder", script="ladder")

# Cetology: a cupboard, a panel for the plate and its card, and three empty shelves
cab = [hit(2.86, 2.25, .5, 0, 0, -.02), b(2.86, .1, .5, 0, 0, 0, DARK), b(2.8, .78, .46, 0, .1, 0, WOOD), b(2.9, .045, .54, 0, .88, 0, DARK, r=.012),
       b(2.8, 1.32, .02, 0, .92, -.2, WOOD), b(2.92, .06, .5, 0, 2.2, 0, DARK, r=.015)]
for x in (-1.4, .1, 1.4): cab.append(b(.05, 1.3, .4 if x > 0 else .4, x, .92, -.02, DARK))
for y in (.98, 1.49, 1.85): cab += [b(1.26, .03, .38, .75, y - .031, -.01, DARK), b(.94, .036, .004, .73, y - .034, .182, PAPER)]
for i in range(4):
    x = -1.05 + i * .7
    cab += [b(.64, .64, .02, x, .17, .235, WOOD, r=.006), b(.5, .5, .008, x, .24, .247, DARK), b(.46, .46, .012, x, .26, .247, WOOD, r=.004), lathe([[0, 0], [.008, 0], [.017, .015], [.012, .028], [0, .03]], x + (.27 if i % 2 == 0 else -.27), .49, .245, BONE, sides=12, turn=[90, 0, 0])]
cab += [b(1.24, .62, .02, -.72, 1.45, .08, DARK, r=.004), b(1.24, .5, .012, -.72, .98, .1, PAPER), b(1.24, .02, .05, -.72, .96, .11, BRASS, r=.004), b(.16, .32, .14, -.72, .93, 0, DARK)]
add("cetology", cab, script="cetology")

# The extracts
W = 1.6
add("extracts", [hit(W + .04, 1.16, .46, 0, 0, 0), b(W + .06, .08, .5, 0, 0, 0, DARK), b(W, .05, .44, 0, .08, 0, WOOD), b(.03, 1.0, .44, -W / 2 + .015, .1, 0, WOOD), b(.03, 1.0, .44, W / 2 - .015, .1, 0, WOOD),
    b(W, 1.02, .02, 0, .1, -.21, WOOD), *[b(W, .022, .43, 0, .98 - .114 - .011 - i * .228, 0, WOOD) for i in range(4)], *[b(.025, .92, .43, (i - 1) * .39, .17, 0, WOOD) for i in range(3)],
    b(W + .06, .04, .5, 0, 1.1, .005, DARK, r=.012)], script="extracts")

add("print", script="print")
def board(wide, tall): return [b(wide, tall, .02, 0, -tall / 2, .01, DARK, r=.004), b(wide - .03, tall - .03, .004, 0, -tall / 2 + .015, .0205, "#26201a r0.8")]
add("board", board(2.5, .2), script="board")
add("globe", [lathe([[0, 0], [.09, 0], [.1, .03], [.05, .07], [.035, .2], [.05, .3], [.03, .36], [0, .36]], 0, .12, 0, WOOD, sides=20),
    *[tube([[0, .2, 0], [.16 * math.cos(a), .15, .16 * math.sin(a)], [.33 * math.cos(a), .03, .33 * math.sin(a)]], .024, WOOD) for a in (math.radians(d) for d in (45, 135, 225, 315))],
    tube([[0, .46, 0], [0, .52, 0]], .018, BRASS), tube([[.47 * math.sin(a), .98 - .47 * math.cos(a), 0] for a in (math.radians(d) for d in range(-66, 115, 12))], .013, BRASS), hit(.8, 1.4, .8, 0, 0, 0)], script="globe")
add("heads", [hit(3.7, 1.4, .72, 0, 0, 0), b(3.72, .05, .74, 0, .67, 0, WOOD, r=.01), b(3.5, .12, .6, 0, .56, 0, DARK), *[b(.09, .58, .5, x, 0, 0, WOOD) for x in (-1.6, -.05, 1.6)], *[b(.13, .06, .7, x, 0, 0, DARK, r=.01) for x in (-1.6, -.05, 1.6)],
    b(3.2, .07, .06, 0, .2, 0, DARK), *[b(.34, .06, .02, x, .59, .372, BRASS, r=.004) for x in (-.93, .93)]], script="heads")
add("handling", [hit(2.1, .87, .56, 0, 0, 0), b(2.1, .05, .56, 0, .8, 0, WOOD, r=.01), b(2.0, .16, .5, 0, .65, 0, DARK), *[leg(sx * .96, sz * .21, .68) for sx in (-1, 1) for sz in (-1, 1)], b(2.0, .008, .46, 0, .85, 0, "#3a4a42 r0.95"),
    *[b(2.1, .05, .02, 0, .84, sz * .27, WOOD, r=.004) for sz in (-1, 1)], *[b(.02, .05, .56, sx * 1.04, .84, 0, WOOD, r=.004) for sx in (-1, 1)], b(.76, .04, .16, .66, .856, -.02, DARK, r=.008), b(1.9, .03, .4, 0, .16, 0, WOOD),
    b(.5, .2, .3, -.5, .19, 0, WOOD, r=.01), b(.4, .28, .3, .45, .19, 0, "#5a2a1f r0.8", r=.02)], script="handling")
add("jonah", [hit(.86, 1.86, .52, 0, 0, 0), b(.86, .1, .52, 0, 0, 0, DARK), b(.8, .78, .46, 0, .1, 0, WOOD), b(.88, .1, .5, 0, .87, 0, DARK, r=.006), b(.03, .74, .46, -.4, .97, 0, WOOD), b(.03, .74, .46, .4, .97, 0, WOOD), b(.8, .74, .02, 0, .97, -.21, "#5c6f7a r0.9"),
    b(.8, .3, .012, 0, .97, -.195, "#2f4850 r0.9"), b(.9, .05, .52, 0, 1.71, 0, DARK, r=.012), prism([[-.45, 0], [.45, 0], [.3, .07], [.12, .1], [0, .15], [-.12, .1], [-.3, .07]], .05, 0, 1.76, .2, DARK), b(.76, .05, .02, 0, 1.655, .225, WOOD),
    *[b(.05, .74, .03, sx * .385, .97, .225, WOOD, r=.008) for sx in (-1, 1)], b(.6, .5, .01, 0, .24, .232, DARK), b(.55, .45, .014, 0, .265, .233, WOOD, r=.004), sph(.2, .06, .02, .02, 1.43, -.195, "#a9b4b6 r1"), sph(.14, .05, .02, -.22, 1.5, -.195, "#a9b4b6 r1")], script="jonah")
add("chart_table", [hit(1.9, .74, 1.15, 0, 0, 0), b(1.9, .045, 1.15, 0, .705, 0, WOOD, r=.012), b(1.74, .1, 1.0, 0, .605, 0, DARK), *[leg(sx * .82, sz * .45, .62, .09) for sx in (-1, 1) for sz in (-1, 1)], b(1.6, .05, .06, 0, .14, 0, WOOD), *[b(.06, .05, .9, sx * .82, .14, 0, WOOD) for sx in (-1, 1)],
    *[b(.05, .03, .03, x, .753, z, "#4a4c4e r0.5 m0.6", r=.01) for x, z in ((-.62, -.4), (.63, -.41), (-.64, .4), (.61, .41))], cyl(.05, .1, .8, .75, -.4, "#4d4a44 r0.6"), b(.006, .2, .006, .8, .78, -.4, "#e8e0cc r0.8", turn=[12, 0, 10]),
    tube([[-.82, .757, .1], [-.75, .757, .24]], .004, BRASS), tube([[-.82, .757, .1], [-.86, .757, .25]], .004, BRASS)], script="chart")
add("stool", [hit(.36, .46, .36, 0, 0, 0), cyl(.36, .04, 0, .42, 0, WOOD), cyl(.33, .02, 0, .455, 0, "#5a2a1f r0.8"), *[tube([[.09 * math.cos(a), .43, .09 * math.sin(a)], [.16 * math.cos(a), 0, .16 * math.sin(a)]], .016, WOOD) for a in (math.radians(d) for d in (45, 135, 225, 315))]],
    seats=[{"at": [0, .475, 0], "size": [.42, .8, .42]}])
LEATHER = "#5c2c20 r0.55"
add("armchair", [hit(.8, .5, .8, 0, 0, 0), hit(.8, 1.1, .2, 0, 0, -.32), b(.56, .15, .6, 0, .3, .06, LEATHER, r=.05), b(.7, .16, .7, 0, .16, 0, LEATHER, r=.03), b(.7, .78, .16, 0, .34, -.32, LEATHER, r=.06, turn=[-9, 0, 0]), b(.12, .5, .22, -.34, .68, -.28, LEATHER, r=.05, turn=[-6, 18, 0]), b(.12, .5, .22, .34, .68, -.28, LEATHER, r=.05, turn=[-6, -18, 0]),
    *[b(.14, .44, .66, sx * .35, .18, .02, LEATHER, r=.055) for sx in (-1, 1)], *[leg(sx * .29, sz * .29, .17, .05) for sx in (-1, 1) for sz in (-1, 1)], *[sph(.018, .018, .01, x, y, -.235 - (y - .5) * .02, BRASS, 8) for x in (-.18, 0, .18) for y in (.62, .8)]], seats=[{"at": [0, .45, .08], "size": [.7, 1.1, .7]}])
add("side_table", [hit(.62, .6, .46, 0, 0, 0), b(.62, .03, .46, 0, .57, 0, WOOD, r=.01), b(.52, .07, .36, 0, .5, 0, DARK), *[leg(sx * .24, sz * .16, .5, .05) for sx in (-1, 1) for sz in (-1, 1)], *[b(.62, .025, .012, 0, .6, sz * .224, DARK, r=.004) for sz in (-1, 1)]])
add("lamp", [lathe([[0, 0], [.065, 0], [.07, .012], [.03, .03], [.018, .05], [.018, .08], [.045, .1], [.06, .13], [.045, .165], [.018, .18], [.018, .2], [0, .2]], 0, 0, 0, BRASS, sides=20), lathe([[.03, .2], [.036, .205], [.044, .24], [.03, .3], [.024, .36], [.026, .36], [.032, .3], [.046, .24], [.038, .203]], 0, 0, 0, "#e8efe8 r0.05 a0.25", sides=20),
    tube([[.045, .12, 0], [.085, .15, 0], [.08, .1, 0], [.055, .1, 0]], .005, BRASS)], script="lamp")
add("pendant", [cyl(.1, .02, 0, 1.44, 0, PEWTER), tube([[0, 1.4, 0], [0, 1.44, 0]], .01, PEWTER)], script="lamp")
add("sconce", [b(.09, .22, .02, 0, -.1, .01, DARK, r=.008), tube([[0, -.04, .02], [0, -.07, .08], [0, -.02, .13]], .008, BRASS), lathe([[0, -.02], [.03, -.01], [.045, .02], [.03, .05], [.012, .06], [0, .06]], 0, 0, .13, BRASS, sides=16), sph(.022, .05, .022, 0, .065, .13, FLAME, 10),
    lathe([[.028, .055], [.04, .1], [.026, .17], [.022, .21], [.024, .21], [.028, .17], [.042, .1], [.03, .053]], 0, 0, .13, "#e8efe8 r0.05 a0.25", sides=16)])
add("hung_lamp", [tube([[0, 0, 0], [0, -.5, 0]], .004, IRON, sides=6), lathe([[0, -.72], [.05, -.72], [.09, -.69], [.1, -.65], [.05, -.62], [0, -.62]], 0, 0, 0, IRON, sides=16), sph(.024, .055, .024, 0, -.62, 0, FLAME, 10), lathe([[.012, -.44], [.12, -.49], [.122, -.485], [.012, -.42]], 0, 0, 0, IRON, sides=16),
    *[tube([[.09 * math.cos(a), -.67, .09 * math.sin(a)], [.1 * math.cos(a), -.48, .1 * math.sin(a)]], .003, IRON, sides=5) for a in (0, 2.09, 4.19)]])

# Ship's joinery: skirting, chair rail, panels, cornice and the deck beams overhead
def panels(x0, x1, z, face, low=.16, high=.75, wide=1.05):
    """Raised panels on a wall along x whose room is toward `face`."""
    n = max(1, round((x1 - x0) / wide)); w = (x1 - x0) / n; o = []
    for i in range(n):
        x = x0 + (i + .5) * w
        o += [b(w - .16, high - low, .012, x, low, z + face * .006, CREAM, r=.004), b(w - .3, high - low - .14, .012, x, low + .07, z + face * .014, CREAM, r=.004)]
    return o + [b(x1 - x0, .84, .008, (x0 + x1) / 2, 0, z, "#bdb49d r0.7"), b(x1 - x0, .11, .03, (x0 + x1) / 2, 0, z + face * .015, CREAM, r=.006), b(x1 - x0, .04, .035, (x0 + x1) / 2, .83, z + face * .0175, CREAM, r=.01)]
def turned(items): # From along x to along z
    out = []
    for q in items:
        q = dict(q); w, h, d = q["size"]; x, y, z = q["at"]; q["size"] = [d, h, w]; q["at"] = [z, y, x]; out.append(q)
    return out
# Its origin is the middle of the room at (0, -10): x -7.9..7.9, z -4.85..4.9
join = panels(-7.9, 7.9, -4.85, 1) + turned(panels(-4.85, -.52, 7.9, -1)) + turned(panels(.52, 4.9, 7.9, -1)) + turned(panels(-4.85, -.05, -7.9, 1)) + turned(panels(2.05, 4.9, -7.9, 1)) + panels(-7.9, -5.1, 4.9, -1) + panels(3.5, 4.3, 4.9, -1)
for z, f in ((-4.85, 1), (4.9, -1)): join += [b(15.8, .12, .1, 0, 3.78, z + f * .05, CREAM, r=.02), b(15.8, .05, .05, 0, 3.72, z + f * .025, CREAM, r=.01)]
for x, f in ((-7.9, 1), (7.9, -1)): join += [b(.1, .12, 9.75, x + f * .05, 3.78, .025, CREAM, r=.02), b(.05, .05, 9.75, x + f * .025, 3.72, .025, CREAM, r=.01)]
add("joinery", join)
BEAMS = (-6, -3, 0, 3, 6)
add("beams", [q for x in BEAMS for q in [b(.2, .2, 9.75, x, 3.7, .025, WOOD)] + [prism([[0, 0], [.1, 0], [.14, .16], [.24, .28], [.42, .36], [.42, .44], [0, .44]], .1, x, 3.27, z, WOOD, turn=[0, t, 0]) for z, t in ((-4.85, -90), (4.9, 90))]])
def ribs(half, top, r):
    """A pair of whale's ribs that meet overhead, across z."""
    p = lambda t: [0, top * math.sin(math.radians(t)) ** .9, half * (math.cos(math.radians(t)) ** .55)]
    pts = [p(t) for t in [*range(0, 88, 8), 90]]
    return [tube([[0, y, sz * z] for _, y, z in pts], r, BONE, sides=12) for sz in (-1, 1)] + [sph(.26, .24, .3, 0, top - .12, 0, BONE), *[sph(.2, .1, .24, 0, 0, sz * half, BONE) for sz in (-1, 1)]]
add("arch", ribs(1.02, 3.05, .075) + [hit(.14, 2.3, .14, 0, 0, sz * 1.02) for sz in (-1, 1)])
add("rug", [b(3.6, .008, 2.6, 0, 0, 0, "#26323c r0.95", r=.003), b(3.42, .009, 2.42, 0, 0, 0, "#8c7350 r0.95", r=.003), b(3.32, .01, 2.32, 0, 0, 0, "#5a2a1f r0.95", r=.003)])
add("mat", [b(1.7, .008, 1.3, 0, 0, 0, "#8c7350 r0.95", r=.003), b(1.6, .009, 1.2, 0, 0, 0, "#26323c r0.95", r=.003)])

# The stacks
frames = [q for z in (-6.7, -4.2, 3.0, 5.3, 7.6) for q in (b(.16, 3.9, .18, -5.79, 0, z, WOOD), prism([[0, 0], [.1, 0], [.15, .25], [.3, .45], [.6, .55], [.6, .64], [0, .64]], .14, -5.71, 3.1, z, WOOD))]
add("frames", frames + [b(11.75, .2, .22, 0, 3.7, z, WOOD) for z in (-6.7, -4.2, 3.0, 5.3, 7.6)] + [b(.03, .16, 16.0, -5.86, .6, .5, WOOD), b(.03, .16, 16.0, -5.86, 2.2, .5, WOOD), b(.05, 3.9, .34, 5.875, 0, 2.4, WOOD), b(.05, 3.9, .2, 5.875, 0, -2.52, WOOD), b(.05, 3.9, .2, 5.875, 0, -.68, WOOD), b(.05, .16, 2.04, 5.875, 2.4, -1.6, WOOD)]) # Its origin is (-13.98, -7.4)
add("essex", [b(2.0, .82, .025, 0, -.32, .0125, "#1f1812 r0.6", r=.006), b(2.06, .03, .035, 0, -.335, .0175, WOOD, r=.006), b(2.06, .03, .035, 0, .485, .0175, WOOD, r=.006), b(.5, .05, .006, 0, -.28, .028, BRASS)], script="essex")
add("clock", [b(.42, .42, .03, 0, -.21, .0, WOOD, r=.008)], script="clock")
add("lexicons", [b(2.5, .035, .27, 0, 1.165, .135, WOOD, r=.008), b(2.5, .5, .02, 0, 1.2, .01, WOOD), *[prism([[0, 0], [.02, 0], [.22, .2], [.22, .23], [0, .23]], .03, x, .935, .0, WOOD, turn=[0, -90, 0]) for x in (-1.1, 0, 1.1)],
    tube([[-1.1, 1.285, .245], [.93, 1.285, .245]], .006, BRASS, sides=6), tube([[1.12, 1.46, .02], [1.12, 1.45, .09], [1.12, 1.41, .11], [1.12, 1.42, .135]], .005, BRASS, sides=6), hit(2.5, .05, .26, 0, 1.15, .13)], script="lexicons")
horn = [lathe([[.035, 0], [.036, .12], [.045, .2], [.065, .26], [.105, .31], [.165, .335], [.17, .34], [.165, .343], [.1, .322], [.058, .27], [.038, .2], [.03, .12], [.03, 0]], 0, 1.33, .2, "#b8924a r0.35 m0.55", sides=28, turn=[90, 0, 0]), b(.36, .36, .04, 0, 1.32, .02, DARK, r=.01), b(.86, .74, .02, .16, 1.09, .0, WOOD, r=.006),
        *[sph(.02, .02, .012, .16 + sx * .39, 1.46 + sy * .33, .014, BRASS, 8) for sx in (-1, 1) for sy in (-1, 1)]]
add("horn", horn, script="horn")
add("scale", [b(4.9, 1.9, .024, 0, .86, .012, "#26201a r0.75", r=.004), *[b(4.96, .035, .04, 0, y, .02, WOOD, r=.006) for y in (.84, 2.74)], *[b(.035, 1.9, .04, sx * 2.465, .86, .02, WOOD, r=.006) for sx in (-1, 1)],
    b(4.0, .006, .008, .15, 2.66, .026, BRASS), *[b(.004, .03, .008, -1.85 + i * .5, 2.645, .026, BRASS) for i in range(9)]], script="scale")
add("desk", [hit(1.4, .76, .66, 0, 0, 0), b(1.4, .035, .66, 0, .725, 0, WOOD, r=.01), *[b(.4, .66, .58, sx * .47, .06, 0, WOOD, r=.006) for sx in (-1, 1)], b(1.34, .06, .6, 0, 0, 0, DARK), *[b(.34, .18, .012, sx * .47, y, .292, DARK, r=.004) for sx in (-1, 1) for y in (.1, .3, .5)], *[sph(.026, .026, .02, sx * .47, y + .08, .302, BONE, 10) for sx in (-1, 1) for y in (.1, .3, .5)],
    b(1.4, .22, .02, 0, .76, -.31, WOOD, r=.004), b(1.4, .02, .16, 0, .97, -.25, WOOD), *[b(.02, .21, .16, x, .76, -.25, WOOD) for x in (-.69, -.2, .25, .69)], b(.36, .09, .12, -.45, .76, -.25, PAPER), b(.3, .05, .13, .47, .76, -.25, "#6e2a22 r0.8"), b(.28, .05, .12, .46, .81, -.25, "#34453f r0.8"),
    lathe([[0, 0], [.035, 0], [.038, .03], [.02, .045], [.016, .05], [0, .05]], .5, .76, .0, "#1c2126 r0.2", sides=16), b(.005, .19, .005, .5, .79, .0, "#e8e0cc r0.8", turn=[14, 0, 8])])
add("chair", [hit(.44, .46, .44, 0, 0, 0), hit(.44, 1.0, .08, 0, 0, -.2), b(.44, .035, .43, 0, .43, 0, WOOD, r=.012), *[tube([[sx * .16, .43, sz * .16], [sx * .2, 0, sz * .2]], .017, WOOD) for sx in (-1, 1) for sz in (-1, 1)], *[tube([[x, .46, -.18], [x * 1.12, .96, -.25]], .0095, WOOD, sides=6) for x in (-.17, -.1, -.03, .03, .1, .17)], b(.48, .07, .024, 0, .94, -.252, WOOD, r=.01), b(.4, .03, .38, 0, .465, .01, "#34453f r0.95", r=.012)], seats=[{"at": [0, .495, .02], "size": [.46, 1.0, .46]}])
add("glasses", [b(.44, .012, .3, .06, 0, -.01, PEWTER, r=.005)], script="glasses")
tw = [lathe([[0, 0], [.03, 0], [.034, .05], [.026, 1.0], [.014, 1.9], [.004, 2.2], [0, 2.2]], 0, -1.1, .1, BONE, sides=14, turn=[0, 0, 90]),
      tube([[1.05 - t * .011, .0 + (.034 - t * .00013) * math.sin(t * .55), .1 + (.034 - t * .00013) * math.cos(t * .55)] for t in range(0, 180, 2)], .005, "#c4b795 r0.5", sides=5), *[tube([[x, -.05, 0], [x, -.05, .1], [x, -.03, .14]], .012, BRASS) for x in (-.6, .6)]]
add("tusk", tw, script="tusk")
add("sherry", script="sherry")
add("white", script="white")
add("hammock", [*[hit(.12, 1.4, .12, sx * 1.36, 0, 0) for sx in (-1, 1)], *[b(.12, 3.7, .12, sx * 1.36, 0, 0, WOOD) for sx in (-1, 1)], *[tube([[sx * 1.3, 1.08, 0], [sx * 1.27, 1.08, 0]], .012, IRON) for sx in (-1, 1)]], script="hammock", seats=[{"at": [0, .55, .0], "size": [1.7, .9, .7]}])
vert = [cyl(.42, .24, 0, .62, 0, BONE), lathe([[0, 0], [.2, 0], [.22, .02], [.19, .06], [.185, .18], [.22, .22], [.2, .24], [0, .24]], 0, .62, 0, BONE, sides=24), b(.07, .4, .12, 0, .8, -.14, BONE, r=.03, turn=[-20, 0, 0]), b(.34, .06, .14, .28, .72, -.02, BONE, r=.028, turn=[0, 12, 8]), b(.34, .06, .14, -.28, .72, -.02, BONE, r=.028, turn=[0, -12, -8])]
add("fossil", [hit(.6, .62, .5, 0, 0, 0), b(.6, .08, .5, 0, 0, 0, DARK), b(.5, .5, .4, 0, .08, 0, WOOD), b(.6, .04, .5, 0, .58, 0, DARK, r=.01)] + vert[1:])
add("lectern_shelf", [b(1.2, .03, .2, 0, 0, .1, WOOD, r=.008, turn=[18, 0, 0]), b(1.2, .025, .02, 0, -.03, .2, DARK, r=.004), b(1.2, .12, .02, 0, -.06, .01, DARK)])
add("trunk", [hit(.8, .42, .46, 0, 0, 0), b(.8, .3, .46, 0, 0, 0, "#54402c r0.8", r=.01), b(.82, .1, .48, 0, .3, 0, "#54402c r0.8", r=.03), *[b(.05, .4, .49, x, .005, 0, IRON, r=.004) for x in (-.28, .28)], b(.09, .09, .02, 0, .24, .24, BRASS), b(.3, .06, .2, -.15, .4, 0, "#26323c r0.8", r=.005), b(.26, .05, .18, -.14, .46, .01, "#6e2a22 r0.8", r=.005)])
pile = []
for k, (x, z, n) in enumerate(((0, 0, 5), (.3, .06, 3))):
    y = 0
    for i in range(n):
        t = .035 + .01 * ((i * 7 + k) % 4); pile.append(b(.2 + .012 * ((i * 5) % 3), t, .27, x, y, z, ("#5a2a1f", "#34453f", "#7a5a3a", "#26323c", "#8c7350")[(i + k * 2) % 5] + " r0.8", r=.004, turn=[0, (i * 37) % 23 - 11, 0])); pile.append(b(.19, t * .7, .262, x + .006, y + t * .15, z, PAPER, turn=[0, (i * 37) % 23 - 11, 0])); y += t
add("pile", pile)

PRINTS_WEST = [("angel", 0, 0), ("initial", 1, 0), ("storm", 2, 0), ("leviathan", 3, 0), ("greenland", 4, 0), ("zandvoort", 0, 1), ("wijk", 1, 1), ("berkhey", 2, 1), ("common", 3, 1), ("large", 4, 1)]
PRINTS_NOOK = [("flat", 0), ("fountain", 1), ("blunt", 2)]
PRINTS_EAST = [("huggins", 0, 0), ("turner", 1, 0), ("attack", 2, 0), ("greenlanders", 3, 0), ("ice", 0, 1), ("nets", 1, 1), ("rorqual", 2, 1)]


def place():
    p = lambda name, kind, x, z, yaw=0, y=None, **k: P("library_" + name, "moby_library_" + kind, x, z, yaw, y, **k)
    d = lambda name, text, x, z, yaw=0, y=None, **k: P("library_" + name, "document", x, z, yaw, y, text="moby_library/" + text, **k)
    things = [
        p("joinery", "joinery", 0, -10), p("beams", "beams", 0, -10), p("arch", "arch", -7.62, -9), p("rug", "rug", 0, -7.95), p("lectern_mat", "mat", 0, -11.9),
        p("lectern", "lectern", 0, -12.45, high=desk_y + .012 * 1, out=desk_z, lean=float(LEAN)),
        p("case", "case", -.8, -5.27, 180, sort="wall", titles=0, number=1), p("ladder", "ladder", -.8, -5.27, 180, reach=3.75, start=2.2), p("sherry", "sherry", -2.6, -5.38, 180, 3.24),
        p("cetology", "cetology", 5.95, -5.36, 180),
        p("extracts", "extracts", -7.65, -12.5, 90), d("extracts_note", "catalog", -7.62, -11.95, 80, 1.147),
        p("monstrous", "board", -7.9, -12.45, 90, 3.32, words_on="OF THE MONSTROUS PICTURES OF WHALES"), p("erroneous", "board", 7.9, -12.7, -90, 3.32, words_on="OF THE LESS ERRONEOUS PICTURES OF WHALES"),
        p("globe", "globe", -3.6, -12.4), p("heads", "heads", 4.2, -12.5),
        p("handling", "handling", 7.58, -12.85, -90), d("handling_card", "handling", 7.42, -12.62, -90, .872), p("jonah", "jonah", 7.62, -8.0, -90), p("tusk", "tusk", 7.9, -7.0, -90, 2.4),
        p("chart", "chart_table", 0, -7.95), p("chart_stool_1", "stool", -.4, -8.75), p("chart_stool_2", "stool", 1.25, -7.95), p("pendant", "pendant", 0, -7.95, 0, 2.45, hung=1.4, flame=[0, .1, 0], energy=1.1, reach=5.5),
        p("armchair", "armchair", -6.95, -6.0, 130), p("side_table", "side_table", -5.95, -5.42, 180), p("novel", "novel", -6.03, -5.42, 180, .6, page=.17, high=.0), p("lamp", "lamp", -5.72, -5.4, 180, .6, energy=.9, flame=[0, .235, 0]),
        d("rules", "rules", 2.4, -14.835, 0, 1.62, standing=True, fixed=True), d("roll", "roll", 4.8, -14.838, 0, 1.62, standing=True),
        p("clock", "clock", -2.4, -14.83, 0, 1.85), d("clock_note", "clock", -2.4, -14.838, 0, 1.42, standing=True),
        *[p(f"sconce_{i}", "sconce", x, z, yaw, 1.95) for i, (x, z, yaw) in enumerate(((-4.8, -14.85, 0), (0, -14.85, 0), (7.15, -14.85, 0), (-7.9, -10.24, 90), (7.9, -10.8, -90), (7.9, -9.1, -90), (3.95, -5.1, 180), (-5.15, -5.1, 180)))],
        *[p(f"print_{name}", "print", -7.9, -14.36 + i * .885, 90, 2.75 - r * .68, picture=name, long=.74 if name != "leviathan" else .6, gilt=i % 2 == r % 2) for name, i, r in PRINTS_WEST],
        *[p(f"print_{name}", "print", -7.9, -7.3 + i * .85, 90, 1.95 if i != 1 else 2.35, picture=name, long=.66) for name, i in PRINTS_NOOK],
        *[p(f"print_{name}", "print", 7.9, -11.4 - (i + r * .5) * .92, -90, 2.72 - r * .66, picture=name, long=.72 if name != "leviathan" else .56, gilt=True) for name, i, r in PRINTS_EAST],
        p("pile_1", "pile", -7.62, -13.05, 80, 1.14), p("pile_2", "pile", -4.9, -6.3, 20), p("trunk", "trunk", 7.6, -6.2, -90),
        # The stacks
        p("frames", "frames", -13.98, -7.4),
        *[p(f"row_{i + 1}", "row", -15.0, z, sort="row", titles=4 + i * 2, number=i + 2) for i, z in enumerate((-12.9, -10.5, -7.5, -5.1, -2.7))],
        p("white", "white", -15.0, -9.0),
        *[p(f"stacks_lamp_{i}", "hung_lamp", x, z, 0, 3.7) for i, (x, z) in enumerate(((-18.95, -11.6), (-10.0, -11.6), (-15.0, -9.0), (-10.0, -4.4), (-18.95, -4.4), (-14.2, -.6), (-18.9, -.8), (-18.95, -8.4), (-10.2, -1.2)))],
        p("horn", "horn", -19.85, -9.0, 90), d("horn_note", "horn", -19.832, -8.2, 90, 1.5, standing=True),
        p("lexicons", "lexicons", -8.1, -12.5, -90), p("scale", "scale", -8.1, -2.1, -90),
        p("essex", "essex", -14.3, 1.2, 180, 1.95), p("affidavits", "lectern_shelf", -14.3, 1.2, 180, 1.12), *[d(f"affidavit_{i + 1}", t, -13.9 - i * .4, 1.09, 180, 1.165) for i, t in enumerate(("essex", "union", "commodore"))],
        p("fossil", "fossil", -12.3, .75, 180), d("fossil_note", "fossil", -12.3, 1.188, 180, 1.45, standing=True),
        p("hammock", "hammock", -18.2, .15), d("hammock_note", "hammock", -18.2, 1.188, 180, 1.35, standing=True), p("trunk_2", "trunk", -16.5, -1.9), p("pile_3", "pile", -16.2, .75, 40),
        p("desk", "desk", -19.48, -13.55, 90), p("desk_chair", "chair", -18.82, -13.55, -90), p("desk_lamp", "lamp", -19.55, -14.05, 90, .76, energy=.9, flame=[0, .235, 0]), p("glasses", "glasses", -19.55, -13.02, 90, .76),
        d("desk_1", "desk_1", -19.3, -13.75, 84, .762), d("desk_2", "desk_2", -19.32, -13.46, 96, .762), d("desk_3", "desk_3", -11.75, -10.5, 90, 1.12, standing=True), d("borrower", "borrower", -19.838, -13.0, 90, 1.42, standing=True),
    ]
    def L(id, x, z, y, e=1.0, r=5.0, c=OIL): return Lt("library_" + id, x, z, y, (.2, .2), e, r, c, panel=False)
    lights = [L("over_chart", 0, -7.9, 2.75, .9, 6.5), L("over_lectern", 0, -13.6, 2.6, .9, 5.5), L("over_cetology", 5.6, -6.9, 2.9, .9, 5.5), L("nook", -6.4, -6.6, 2.4, .55, 4.5), L("west", -6.6, -12.2, 2.7, .8, 5.5), L("east", 6.3, -11.6, 2.7, .8, 5.5), L("ladder", -2.8, -6.6, 2.7, .6, 5),
        L("stacks_0", -18.95, -11.6, 2.9, 1.0, 5.5), L("stacks_6", -18.9, -.8, 2.7, .7, 4.5), L("stacks_7", -18.95, -8.4, 2.8, .8, 4.5), L("stacks_1", -10.0, -11.6, 2.9, .9, 5.5), L("stacks_2", -15.0, -9.0, 2.9, .8, 5.5), L("stacks_3", -10.0, -4.4, 2.9, .8, 5.5), L("stacks_8", -10.2, -1.2, 2.6, .8, 4.5), L("stacks_4", -18.95, -4.4, 2.9, .7, 5.5), L("stacks_5", -14.2, -.6, 2.9, .8, 5.5)]
    return {"props": on(BELOW, *things), "lights": on(BELOW, *lights)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "level": 54, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("room", -6.6, -9.6, 285, -2), view("lectern", .9, -10.4, 20, -8), view("from_door", 7.3, -10.0, 95, 0), view("case", 1.8, -9.6, 165, 0), view("cetology", 5.6, -8.6, 180, 0), view("cetology_close", 5.95, -7.6, 180, 0, 1.55),
    view("heads", 3.6, -10.2, 0, -5), view("west", -4.6, -11.9, 90, 2), view("east", 5.2, -11.0, 285, 2), view("handling", 6.3, -12.0, 300, -18), view("jonah", 6.2, -8.0, 270, -10), view("nook", -4.6, -7.9, 135, -12), view("globe", -3.2, -10.6, 15, -10),
    view("chart", .9, -9.4, 160, -22), view("clock", -2.4, -13.1, 0, 0), view("stacks", -9.2, -.6, 40, 0), view("stacks_aisle", -10.4, -9.0, 90, 0), view("stacks_row", -11.0, -11.7, 90, -3), view("books", -13.7, -9.6, 0, -4), view("desk", -18.6, -12.0, 32, -18), view("use_side_horn", -18.7, -8.2, 57, -6),
    view("lexicons", -9.9, -12.4, 270, -3), view("use_scale", -11.0, -2.1, 270, 2), view("south", -14.6, -1.5, 185, -4), view("hammock", -16.3, -1.2, 130, -16), view("arch", -5.4, -9.0, 90, 4),
    view("ribbon", 0, -11.75, 0, -38), view("use_cetology", 5.95, -7.6, 180, 0, use=True, station="Generated/Props/LibraryCetology/Station"), view("use_card", -6.5, -12.5, 90, -8, use=True, station="Generated/Props/LibraryExtracts/Station"),
    view("use_horn", -18.4, -9, 90, 0, use=True, station="Generated/Props/LibraryHorn/Station"), view("use_chart", 0, -9.4, 180, 0, use=True, station="Generated/Props/LibraryChart/Station"), view("use_globe", -3.6, -11, 0, 0, use=True, station="Generated/Props/LibraryGlobe/Station"), view("use_print", -6.6, -12.4, 90, 0, use=True, station="Generated/Props/LibraryPrintBerkhey/Station"),
    view("use_reading", 0, -11.5, 0, -30, use=True, station="Generated/Props/LibraryLectern/Station"),
]
