"""Counters and desks of laminate with stone tops, and what stands on them.

  python tools/airport/models/desks.py [picture [angle]]
"""
from shared import *

LAMINATE, TOP = "airport_laminate", "#3b3f42 r0.35"


def slab(wide, deep, y, x=0, z=0, thick=.04):
    """A stone top with a rounded nose."""
    thing = cut_out(rounded(wide, deep, .02, steps=3), thick, TOP, at=(x, y + thick / 2, z), turn=(-90, 0, 0), r=.009)
    return wear(thing, lambda p: abs(math.sin(p.x * 13) * math.sin(p.z * 17)), "#555a5d", .35)


def carcass(long, deep, high, x=0, z=0, seams=1.2, behind=True, sides=True):
    """Laminate panels with open joints over a steel kick, and a yellow band let in between two steel beads."""
    out = [box((long - .05, .085, deep - .09), (x, 0, z - .01), "#9b9c98 r0.4 m0.55", r=.002, steps=1), panel((long - .012, high - .10, deep - .03), (x, .088, z), LAMINATE, "#8e897b", r=0)]
    n = max(1, round(long / seams))
    wide = long / n
    band = high - .20
    for face, turn in ((1, 0), (-1, 180)):
        front = z + face * (deep / 2 - .008)
        for i in range(n):
            at = x - long / 2 + (i + .5) * wide
            if face < 0 and behind: # Doors on the clerk's side.
                out.append(panel((wide - .008, high - .145, .016), (at, .10, front), LAMINATE, "#c4beae", r=.003))
                out.append(tube([(at + wide * .34, high - .22, front - .007), (at + wide * .34, high - .22, front - .035), (at + wide * .34, high - .34, front - .035), (at + wide * .34, high - .34, front - .007)], .005, ALUMINUM, sides=6))
                continue
            low = panel((wide - .008, band - .10, .016), (at, .10, front), LAMINATE, PANEL, r=.003)
            wear(low, lambda p: 1 - (p.y - .10) / .16, "#8d8674", .45)
            out += [low, panel((wide - .008, high - .04 - band - .055, .016), (at, band + .055, front), LAMINATE, PANEL, r=.003)]
        if face > 0 or not behind:
            out.append(box((long, .040, .012), (x, band + .0075, front), "#f4b80c r0.35"))
            for y in (band, band + .0475):
                out.append(box((long, .007, .019), (x, y, front), ALUMINUM, r=.002, steps=1))
    if sides:
        for side in (-1, 1):
            out.append(panel((.016, high - .145, deep - .034), (x + side * (long / 2 - .008), .10, z), LAMINATE, PANEL, r=.003))
    return out


def counter(long):
    out = carcass(long, .50, 1.05) + [slab(long + .06, .62, 1.01)]
    for y in (.32,): # A rail that takes the knocks of trolleys.
        out.append(tube([(-long / 2 + .05, y, .285), (long / 2 - .05, y, .285)], .016, ALUMINUM, sides=8))
        for i in range(round(long / .8) + 1):
            x = -long / 2 + .10 + i * (long - .2) / round(long / .8)
            out.append(box((.022, .022, .04), (x, y - .011, .262), ALUMINUM, r=.002, steps=1))
    return out


def podium():
    """A gate's desk, the same from both sides."""
    out = carcass(.95, .50, 1.05, z=-.02, seams=1, behind=False) + [slab(1.02, .58, 1.04, thick=.035)]
    # A lip along the far edge that keeps papers on.
    out.append(box((.98, .018, .014), (0, 1.073, -.265), ALUMINUM, r=.004, steps=1))
    return out


def microphone():
    """Stands where it is fixed: base, neck and foam."""
    out = [lathe([(0, .024), (.030, .023), (.044, .016), (.050, .004), (.050, 0)], "#1c1d1f r0.5", sides=20), box((.026, .006, .014), (0, .020, .026), "#b8231c r0.35", r=.002, steps=1)]
    neck = [(0, .02, 0), (0, .14, 0), (.008, .23, .025), (.018, .275, .075)]
    out.append(tube(neck, .0052, "#8d8e8c r0.4 m0.55", sides=8, smooth=5))
    foam = lathe([(0, 0), (.011, .001), (.0185, .010), (.0215, .026), (.0195, .042), (.011, .053), (0, .056)], "#141414 r0.95", at=(.017, .270, .068), turn=(68, 0, 0), sides=14)
    return out + [rumple(foam, .0012, size=.008)]


def reader():
    """The box that reads a boarding pass: a sloped top, a slot and a tray for the pass."""
    side = [(-.085, 0), (.085, 0), (.085, .055), (.030, .110), (-.085, .110)]
    out = [cut_out(side, .19, "#2a2c2e r0.5", at=(0, 0, 0), turn=(0, -90, 0), r=.007)]
    out.append(box((.156, .004, .020), (0, .1085, .018), "#8d8e8c r0.4 m0.55", r=.001, steps=1))
    out.append(box((.146, .0048, .008), (0, .1086, .018), "#050505 r0.9"))
    out.append(box((.150, .002, .050), (0, .0815, .0575), "#3d4043 r0.5", turn=(45, 0, 0)))
    for i in range(3): # Arrows toward the slot.
        out.append(cut_out([(-.009, 0), (0, .008), (.009, 0), (.009, .004), (0, .012), (-.009, .004)], .001, "#f4b80c r0.5", at=(0, .0735 + i * .0095, .0675 - i * .0095), turn=(-45, 0, 0)))
    for x in (-.07, .07):
        out.append(bolt((x, .020, .0852), (90, 0, 0), .004))
    return out


def terminal():
    """A video terminal on a swivel, over a ticket printer. Its origin is the desk's top."""
    shell, dark = "#b9b4a4 r0.6", "#a9a494 r0.6"
    out = []
    # The printer: a box with a feed slot, a lid and a tear bar.
    out.append(box((.40, .085, .30), (0, .005, .03), dark, r=.010))
    out.append(box((.36, .004, .16), (0, .0885, -.03), "#9b9686 r0.6", r=.001, steps=1))
    out.append(cut_out(rounded(.30, .034, .008, steps=2), .008, "#8f8a7b r0.6", at=(0, .045, .180), r=.002, holes=[rounded(.23, .010, .003, steps=1, y=-.004)]))
    out.append(box((.232, .012, .004), (0, .035, .1785), "#0c0c0c r0.9"))
    out.append(box((.030, .010, .006), (.155, .070, .180), "#2f8a4c r0.4", r=.002, steps=1))
    out.append(lathe([(.075, 0), (.070, .010), (.055, .016)], dark, at=(0, .088, -.01), sides=24))
    # The case: a frame around the glass, and a hood that narrows to the back.
    rows = []
    for z, w, h, r, lift in ((.128, .418, .318, .020, 0), (.131, .428, .328, .022, 0), (.124, .440, .340, .026, 0), (.040, .440, .340, .026, 0), (.028, .430, .330, .024, 0), (-.090, .360, .262, .030, -.006), (-.128, .320, .220, .034, -.010), (-.132, .300, .200, .030, -.010)):
        rows.append([(x, .260 + lift + y, z) for x, y in rounded(w, h, r, steps=3)])
    out.append(paint(grid(rows, "#ffffff", closed=True, crease=40), shell))
    back = kit.bpy.data.meshes.new("back")
    back.from_pydata([game(*p) for p in rows[-1]], [], [tuple(range(len(rows[-1])))])
    out.append(kit._add("back", back, shell))
    facing(out[-1], (0, 0, -1))
    inner = []
    for z, w, h, r in ((.128, .418, .318, .020), (.124, .352, .262, .022), (.112, .338, .250, .020)):
        inner.append([(x, .272 + (y if z < .127 else y - .012), z) for x, y in rounded(w, h, r, steps=3)])
    bezel = paint(grid(inner, "#ffffff", closed=True, crease=60), "#a8a393 r0.6")
    toward(bezel, (0, .27, .4))
    out.append(bezel)
    glass = []
    for i in range(7):
        glass.append([((j / 8 - .5) * .342, .272 + (i / 6 - .5) * .254, .112 + .016 * (1 - ((j / 8 - .5) * 2) ** 2 * .6 - ((i / 6 - .5) * 2) ** 2 * .4) * 1.0) for j in range(9)])
    tube_ = paint(grid(glass, "#ffffff", crease=90), "#0b1813 r0.12")
    toward(tube_, (0, .27, .6))
    out.append(tube_)
    for i in range(7): # Vents in the top.
        out.append(box((.24, .0015, .005), (0, .4285, .015 - .0 - i * .0), "#5f5b50 r0.8") if i == 0 else box((.24 - i * .006, .002, .0045), (0, .4262 - i * .00285, .018 - i * .0118), "#5f5b50 r0.8", turn=(-16, 0, 0)))
    out.append(lathe([(0, .008), (.008, .007), (.010, 0)], "#8f8a7b r0.6", at=(.185, .112, .126), turn=(90, 0, 0), sides=12))
    out.append(box((.020, .008, .004), (-.18, .105, .126), "#2f8a4c r0.4", r=.001, steps=1))
    return out


def checkin():
    """The desk, the ledge with the dial, and the belt that weighs. The room between is for bags."""
    out = carcass(1.0, .50, 1.05, x=-.5, seams=1) + [slab(1.06, .62, 1.01, x=-.5)]
    out += carcass(.16, .50, 1.05, x=.52, z=-.02, seams=1, behind=False)
    out += [slab(.36, .50, 1.01, x=.62), slab(.41, .30, 1.01, x=1.006, z=.10)]
    out.append(box((.05, .97, .05), (1.14, .04, .10), ALUMINUM, r=.006, steps=1))
    out.append(box((.12, .04, .12), (1.14, 0, .10), "#6f706d r0.4 m0.55", r=.006, steps=1))
    # The dial's post and head.
    out.append(lathe([(.045, 0), (.042, .008), (.018, .014), (.016, .28)], ALUMINUM, at=(.60, 1.05, .05), sides=16))
    out.append(box((.30, .13, .05), (.60, 1.315, .05), "#1a1b1d r0.5", r=.014))
    out.append(frame_of(.262, .094, .008, .006, (.60, 1.38, .0765), "#77797a r0.4 m0.55", r=.002))
    out.append(lathe([(.030, 0), (.030, .008), (.024, .010)], ALUMINUM, at=(.95, 1.05, .17), sides=18))
    # The belt lies in a steel tray with a roller at each end.
    for side in (-1, 1):
        out.append(cut_out([(-.475, 0), (.475, 0), (.475, .040), (.445, .078), (-.445, .078), (-.475, .040)], .042, ALUMINUM, at=(.95 + side * .378, 0, .75), turn=(0, 90, 0), r=.004))
        for z in (.36, .75, 1.14):
            out.append(bolt((.95 + side * .400, .045, z), (0, 0, -90 * side), .007, "#6f706d r0.4 m0.55"))
    for z in (.305, 1.195):
        out.append(tube([(.595, .040, z), (1.305, .040, z)], .030, "#8b8c89 r0.4 m0.55", sides=12))
    return out


def rubber():
    """The weighing belt itself, ribbed."""
    out = [on(box((.714, .006, .87), (.95, .066, .75), "#ffffff"), "airport_grain", "#141415")]
    for i in range(17):
        out.append(on(box((.714, .0030, .010), (.95, .0718, .35 + i * .050), "#ffffff"), "airport_grain", "#232426"))
    return out


def info():
    out = carcass(.62, .34, 1.04, seams=1, behind=False) + [slab(.70, .42, 1.03)]
    # A keyboard let into the top, its four rows of keys rising to the back.
    case = cut_out([(-.105, 0), (.105, 0), (.105, .012), (-.105, .046)], .54, "#b9b4a4 r0.6", at=(0, 1.068, .03), turn=(0, -90, 0), r=.004)
    out.append(case)
    for row in range(4):
        for column in range(11 - row // 3 * 6):
            wide = .034 if row < 3 else .037
            x = (column - (5.0 if row < 3 else 2.0)) * .041 + (row % 2) * .010
            y, z = 1.105 - row * .0068, -.035 + row * .040
            cap = []
            for h, s in ((0, 1), (.007, .92), (.0115, .74), (.0105, .66)):
                cap.append([(x + a * wide / 2 * s, y + h, z + c * .0165 * s) for a, c in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
            key = grid(cap, "#ffffff", closed=True, crease=30)
            top = kit.bpy.data.meshes.new("key")
            top.from_pydata([game(*p) for p in cap[-1]], [], [(0, 1, 2, 3)])
            face = kit._add("key", top, "#ffffff")
            facing(face, (0, 1, 0))
            tone = ("#e9e4d4" if row < 3 else "#cfcabb") + " r0.5"
            out += [paint(key, tone), paint(face, tone)]
    return out


def lost():
    """What lies on the counter of Lost and Found: a pad of forms, a pen on its chain and a wire tray."""
    out = []
    for i in range(4):
        out.append(box((.22 - i * .0004, .0044, .29), (-.2 + (i % 2) * .0012, 1.0505 + i * .0045, .05 - (i % 3) * .0010), ("#ece6d2 r0.85", "#dcd5bf r0.85")[i % 2]))
    out.append(box((.222, .021, .016), (-.2, 1.0500, -.093), "#a8443a r0.7", r=.002, steps=1))
    for i in range(6):
        out.append(box((.17, .0004, .0016), (-.2, 1.0686, -.03 + i * .030), "#5a6a78 r0.8"))
    pen = lathe([(0, 0), (.0008, .001), (.0036, .016), (.0044, .030), (.0044, .100), (.0036, .1300), (.0020, .1320), (0, .1320)], "#16181b r0.35", at=(-.050, 1.0560, .140), turn=(-90, 23, 0), sides=10)
    out += [pen, box((.0022, .0030, .036), (-.0345, 1.0592, .056), "#b8b9b6 r0.25 m0.8", turn=(0, 23, 0))]
    # Beads of a chain, to a plate screwed down.
    path = [(-.030 + math.sin(i * .42) * .020 + i * .0020, 1.0525, .006 - i * .0060) for i in range(22)]
    for x, y, z in path:
        out.append(lathe([(0, .0040), (.0020, .0032), (.0026, .0018), (.0016, 0)], "#b8b9b6 r0.25 m0.8", at=(x, y - .0010, z), sides=6))
    out.append(lathe([(0, .006), (.008, .005), (.014, 0)], ALUMINUM, at=(path[-1][0], 1.050, path[-1][2]), sides=14))
    # The tray, of pressed steel with a rolled rim.
    X, Z, y = .62, .05, 1.050
    rows = []
    for w, h, up, r in ((.436, .316, .003, .020), (.446, .326, .006, .024), (.462, .342, .034, .030), (.466, .346, .038, .032), (.474, .354, .037, .036), (.472, .352, .033, .036)):
        rows.append([(X + px, y + up, Z + pz) for px, pz in rounded(w, h, r, steps=3)])
    out.append(paint(grid(rows, "#ffffff", closed=True, crease=60), ALUMINUM))
    toward(out[-1], (X, y + .5, Z))
    floor = kit.bpy.data.meshes.new("tray")
    floor.from_pydata([game(*p) for p in rows[0]], [], [tuple(range(len(rows[0])))])
    out.append(kit._add("tray", floor, "#8f908d r0.4 m0.55"))
    facing(out[-1], (0, 1, 0))
    under = [[(px, y + .0005 if up < .02 else py - .002, pz) for px, py, pz in row] for row, (_, _, up, _) in zip(rows, ((0, 0, .003, 0), (0, 0, .006, 0), (0, 0, .034, 0), (0, 0, .038, 0), (0, 0, .037, 0), (0, 0, .033, 0)))]
    skirt = paint(grid(under[1:4], "#ffffff", closed=True, crease=60), "#7f807d r0.4 m0.55")
    toward(skirt, (X, y + .02, Z))
    flip = kit.bmesh.new()
    flip.from_mesh(skirt.data)
    kit.bmesh.ops.reverse_faces(flip, faces=flip.faces[:])
    flip.to_mesh(skirt.data)
    flip.free()
    out.append(skirt)
    return out


start()
finish({"counter": counter(3.2), "counter_short": counter(2.6), "podium": podium(), "checkin": checkin(), "info": info()}, "art/models/airport_desks/desks.glb", baked=True)
start()
sys.argv[1:] = [a.replace(".png", "_small.png") for a in sys.argv[1:]]
finish({"microphone": microphone(), "reader": reader(), "terminal": terminal(), "scale_belt": rubber(), "lost": [t for t in lost()]}, "art/models/airport_desks/desk_things.glb", reach=.03, plain=("scale_belt",))
