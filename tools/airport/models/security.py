"""The checkpoint: the X-ray machine, the arch, and posts with belts between them.

  python tools/airport/models/security.py [picture [angle]]
"""
from shared import *

SHELL = "#c9c5b6 r0.5"
SEAM = "#6f6c62 r0.6"
LONG, BELT = 3.0, .72 # As in airport_xray.gd.
TX, TY, TZ = 1.15, .62, .78


def xray():
    out = []
    # The bed: two side rails, rollers at the ends and legs with feet.
    for side in (-1, 1):
        rail = [(-LONG / 2, -.03), (-LONG / 2 + .05, -.09), (LONG / 2 - .05, -.09), (LONG / 2, -.03), (LONG / 2, .022), (LONG / 2 - .012, .034), (-LONG / 2 + .012, .034), (-LONG / 2, .022)]
        out.append(on(cut_out(rail, .044, "#ffffff", at=(0, BELT, side * .320), r=.005), "airport_brushed", "#a3a39f"))
        for end in (-1, 1):
            x = end * (LONG / 2 - .12)
            out.append(on(box((.055, BELT - .10, .055), (x, .035, side * .29), "#ffffff", r=.006, steps=1), "airport_brushed", "#a3a39f"))
            out.append(lathe([(.034, 0), (.034, .008), (.012, .016), (.012, .045)], "#5d5e5c r0.4 m0.55", at=(x, 0, side * .29), sides=14))
            out.append(bolt((end * (LONG / 2 - .035), BELT - .01, side * .342), (90 * side, 0, 0), .010))
    for end in (-1, 1):
        out.append(tube([(end * (LONG / 2 - .035), BELT - .034, -.296), (end * (LONG / 2 - .035), BELT - .034, .296)], .032, "#8b8c89 r0.4 m0.55", sides=12))
        out.append(box((.040, .035, .53), (end * (LONG / 2 - .12), .20, 0), ALUMINUM, r=.005, steps=1))
        out.append(box((LONG / 2 - TX / 2 - .06, .012, .50), (end * (LONG / 2 + TX / 2) / 2, BELT - .075, 0), "#4a4b4a r0.4 m0.55"))
    # The tunnel: a hood over the belt, with its mouth framed in black.
    r = .05
    y0, y1 = BELT + .02, BELT + TY + .06
    arch = [(TZ / 2, y0 - .60)] + [(TZ / 2 - r + r * math.cos(a), y1 - r + r * math.sin(a)) for a in [math.pi / 2 * i / 5 for i in range(6)]] + [(-TZ / 2 + r - r * math.sin(a), y1 - r + r * math.cos(a)) for a in [math.pi / 2 * i / 5 for i in range(6)]] + [(-TZ / 2, y0 - .60)]
    skin = grid([[(x, y, -z) for z, y in arch] for x in (-TX / 2, -TX / 2 + .012, TX / 2 - .012, TX / 2)], SHELL, crease=40)
    out.append(skin)
    for end in (-1, 1):
        mouth = [(-.31, y0 + .004), (.31, y0 + .004), (.31, BELT + .555), (.29, BELT + .575), (-.29, BELT + .575), (-.31, BELT + .555)]
        out.append(cut_out([(end * -z, y) for z, y in arch], .012, SHELL, at=(end * (TX / 2 - .006), 0, 0), turn=(0, 90, 0), holes=[mouth]))
        out.append(cut_out(rounded(.68, .625, .035, steps=3, y=BELT + .305), .022, "#1c1d1f r0.5", at=(end * (TX / 2 + .006), 0, 0), turn=(0, 90, 0), r=.005, holes=[mouth]))
        out.append(box((.012, .56, .62), (end * (TX / 2 - .16), y0, 0), "#060606 r0.9"))
    # The cabinet under it: doors, louvers, a kick and castors.
    out.append(box((TX - .02, .60, TZ - .10), (0, .09, 0), "#8f8b7e r0.6"))
    for side in (-1, 1):
        for x in (-.285, .285):
            out.append(box((.555, .535, .014), (x, .125, side * (TZ / 2 - .046)), SHELL, r=.006, steps=1))
            out.append(box((.012, .10, .010), (x - .22 * (1 if x > 0 else -1), .42, side * (TZ / 2 - .034)), ALUMINUM, r=.003, steps=1))
            for i in range(7):
                out.append(box((.26, .006, .004), (x, .18 + i * .018, side * (TZ / 2 - .037)), "#3a3a37 r0.8"))
        out.append(box((TX * .86, .050, .006), (0, BELT + .420, side * (TZ / 2 + .001)), "#f4b80c r0.5", r=.002, steps=1))
        # An emergency stop at each end of the hood.
        for x in (-.47, .47):
            turn = (90 * side, 0, 0)
            out.append(lathe([(.038, 0), (.038, .006), (.030, .012)], "#f4b80c r0.5", at=(x, BELT + .24, side * TZ / 2), turn=turn, sides=20))
            out.append(lathe([(.013, .008), (.013, .020), (.024, .022), (.027, .028), (.021, .036), (0, .038)], "#b8231c r0.4", at=(x, BELT + .24, side * TZ / 2), turn=turn, sides=18))
        out.append(box((.20, .11, .006), (0, BELT + .20, side * (TZ / 2 + .001)), "#77797a r0.4 m0.55", r=.002, steps=1))
        for i, tone in enumerate(("#2f8a4c r0.4", "#b8231c r0.4", "#e9e4d4 r0.5")):
            out.append(lathe([(.014, 0), (.014, .005), (.010, .009), (0, .010)], tone, at=(-.055 + i * .055, BELT + .255, side * (TZ / 2 + .004)), turn=(90 * side, 0, 0), sides=14))
    for x in (-1, 1):
        for z in (-1, 1):
            out.append(tube([(x * .47 - .014, .042, z * .30), (x * .47 + .014, .042, z * .30)], .042, "#1c1d1f r0.5", sides=14))
            out.append(box((.05, .03, .06), (x * .47, .070, z * .30), "#5d5e5c r0.4 m0.55", r=.004, steps=1))
    # The monitor on a swivel, its back drawn in.
    x, y, z = .10, BELT + TY + .06, .03
    out.append(lathe([(.105, 0), (.10, .012), (.045, .026), (.040, .060)], "#1c1d1f r0.5", at=(x, y, z - .03), sides=24))
    M = y + .270
    case = "#b9b4a4 r0.6"
    rows = []
    for dz, w, h, rr in ((.198, .585, .425, .020), (.202, .600, .440, .024), (.194, .620, .460, .030), (.060, .620, .460, .030), (.048, .604, .444, .030), (-.120, .470, .340, .040), (-.170, .420, .300, .040), (-.176, .390, .270, .036)):
        rows.append([(x + px, M + .02 + py, z + dz) for px, py in rounded(w, h, rr, steps=3)])
    out.append(paint(grid(rows, "#ffffff", closed=True, crease=40), case))
    back = kit.bpy.data.meshes.new("back")
    back.from_pydata([game(*p) for p in rows[-1]], [], [tuple(range(len(rows[-1])))])
    out.append(kit._add("back", back, case))
    facing(out[-1], (0, 0, -1))
    S = BELT + TY + .33 # The middle of the picture, as in the script.
    inner = []
    for dz, w, h, rr, cy in ((.198, .585, .425, .020, M + .02), (.196, .530, .365, .022, S), (.184, .505, .340, .014, S)):
        inner.append([(x + px, cy + py, z + dz) for px, py in rounded(w, h, rr, steps=3)])
    bezel = paint(grid(inner, "#ffffff", closed=True, crease=60), "#33353a r0.5")
    toward(bezel, (x, S, z + 1))
    out.append(bezel)
    dark = box((.52, .355, .004), (x, S - .1775, z + .178), "#0a0c0c r0.4")
    out.append(dark)
    for i in range(6):
        out.append(box((.34 - i * .010, .003, .008), (x, M + .247 - i * .0042, z + .030 - i * .020), "#5f5b50 r0.8", turn=(-14, 0, 0)))
    for i in range(3):
        out.append(lathe([(.007, 0), (.007, .006), (.005, .008), (0, .008)], "#77797a r0.5", at=(x + .20 + i * .030, S - .194, z + .1965), turn=(90, 0, 0), sides=10))
    return out


def curtain():
    """Leaded strips over both mouths of the tunnel, in two rows."""
    out = []
    for end in (-1, 1):
        for i in range(6):
            deep = (i % 2) * .010
            z = -.258 + i * .1032
            rows = []
            for k in range(6):
                t = k / 5
                bow = end * .012 * math.sin(t * math.pi) * (.6 + .4 * math.sin(i * 2.1))
                x = end * (TX / 2 - .030 - deep) + bow
                rows.append([(x - .0025, BELT + .565 - .545 * t, z - .052), (x + .0025, BELT + .565 - .545 * t, z - .052), (x + .0025, BELT + .565 - .545 * t, z + .052), (x - .0025, BELT + .565 - .545 * t, z + .052)])
            skin = on(grid(rows, "#ffffff", closed=True, crease=50), "airport_grain", "#17181a")
            out.append(wear(skin, lambda p: 1 - (p.y - BELT) / .16, "#3c3d3f", .6))
    return out


def arch():
    """The walk-through detector: two posts with rounded edges under a head, on a rubber mat."""
    W = .92
    out = []
    for side in (-1, 1):
        x = side * (W / 2 + .045)
        out.append(cut_out(rounded(.090, .55, .040, steps=4), 2.10, SHELL, at=(x, 1.06, 0), turn=(-90, 0, 0), r=.004))
        out.append(cut_out(rounded(.102, .562, .046, steps=4), .10, "#3a3c40 r0.5", at=(x, .050, 0), turn=(-90, 0, 0), r=.004))
        for y in (.72, 1.40):
            out.append(box((.0915, .004, .49), (x, y, 0), SEAM))
        for face in (-1, 1): # A strip of lenses up the edge.
            out.append(box((.018, .92, .008), (x, .84, face * .2735), "#26282b r0.4", r=.003, steps=1))
            for i in range(7):
                out.append(box((.012, .050, .004), (x, .87 + i * .125, face * .2775), "#7d8a80 r0.35", r=.0015, steps=1))
        for z in (-.18, .18):
            out.append(box((.012, .16, .10), (side * (W / 2 - .001), 1.62, z), "#b5b1a2 r0.6", r=.003, steps=1))
    out.append(cut_out(rounded(W + .18, .55, .040, steps=4), .20, SHELL, at=(0, 2.20, 0), turn=(-90, 0, 0), r=.006))
    out.append(box((W + .10, .006, .54), (0, 2.098, 0), SEAM))
    for face in (-1, 1):
        out.append(cut_out(rounded(.98, .135, .020, steps=2), .006, "#e4e0d2 r0.5", at=(0, 2.20, face * .2745), r=.002))
    mat = cut_out([(-.27, 0), (.27, 0), (.24, .008), (-.24, .008)], W - .03, "#ffffff", at=(0, 0, 0), turn=(0, 90, 0))
    out.append(on(mat, "airport_grain", "#1a1a1b"))
    for i in range(11):
        out.append(on(box((W - .10, .0018, .012), (0, .0076, -.20 + i * .040), "#ffffff"), "airport_grain", "#2b2b2c"))
    return out


def rope():
    """Two posts and the belt from one to the other."""
    out = []
    for x in (-.9, .9):
        out.append(lathe([(.150, 0), (.152, .006), (.148, .016), (.110, .028), (.045, .040), (.030, .052), (.0255, .070), (.0255, .860), (.0285, .868), (.0285, .876), (.0255, .880)], ALUMINUM, at=(x, 0, 0), sides=28))
        out.append(lathe([(.0255, .878), (.036, .884), (.037, .950), (.034, .962), (.022, .970), (0, .972)], "#1c1d1f r0.4 m0.55", at=(x, 0, 0), sides=24))
        for a in range(4):
            out.append(box((.024, .058, .010), (x + math.sin(math.pi / 2 * a) * .036, .888, math.cos(math.pi / 2 * a) * .036), "#303236 r0.4 m0.55", r=.003, turn=(0, 90 * a, 0), steps=1))
    rows = []
    for i in range(17):
        t = i / 16
        x = -.862 + 1.724 * t
        sag = -.022 * math.sin(math.pi * t)
        lean = .004 * math.sin(math.pi * t)
        rows.append([(x, .894 + sag, lean - .0008), (x, .942 + sag * .9, -lean - .0008), (x, .942 + sag * .9, -lean + .0008), (x, .894 + sag, lean + .0008)])
    belt = on(grid(rows, "#ffffff", closed=True, crease=30), "airport_cloth", "#24434a")
    out.append(wear(belt, lambda p: 1 if min(p.y - .872 - 0, .943 - p.y) < .006 else 0, "#3d6771", .6))
    return out


start()
finish({"machine": xray(), "curtain": curtain(), "arch": arch(), "rope": rope()}, "art/models/airport_security/security.glb", reach=.08, rays=8)
