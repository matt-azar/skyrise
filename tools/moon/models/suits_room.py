#!/usr/bin/env python3
"""The furniture of the suit room: donning stations, lockers, the shelf where packs charge, the suit shop.

  python3 tools/moon/models/suits_room.py [--look] [NAME ...]

It writes art/models/moon_suitroom/NAME.glb. Each stands where its prop in tools/floors/moon_suits.py does.
"""
from suits_kit import *
import random

W = .76 # Between two stations. Also WIDE in suits_rack.gd
LONG = 7 * W + .06
GRIT = "#6e6b65"


def dusty(thing, amount=.6, seed=1):
    """Gray dust settled in patches."""
    dust = Vector(kit._linear("#7d7972"))
    return tint(thing, lambda p, c: c.lerp(dust, max(0, min(1, amount + .9 * noise.noise(p * 9 + Vector((seed, 0, 0))) - .1))))


def rack():
    """Seven stations against the wall: a boot shelf with warm air, a back with its hose outlets, a rail to hang from and a shelf on top."""
    out = [box((LONG, .085, .40), (0, .0, .20), DARK, r=.008), box((LONG, .016, .41), (0, .086, .205), ALU, r=.004, steps=1)]
    out += [box((LONG, .95, .020), (0, .10, .012), SAGE, r=.002, steps=1), box((LONG, 1.0, .020), (0, 1.055, .012), PALE, r=.002, steps=1), box((LONG, .026, .030), (0, 1.042, .018), ALU, r=.004, steps=1)]
    out += [box((LONG, .030, .39), (0, 2.080, .200), PALE, r=.006), box((LONG, .034, .010), (0, 2.110, .390), ALU, r=.003, steps=1), box((LONG, .100, .018), (0, 1.982, .394), ORANGE, r=.004, steps=1)]
    for i in range(8):
        x = (i - 3.5) * W
        side_ = [(.01, .10), (.385, .10), (.385, .42), (.26, .62), (.26, 1.62), (.385, 1.80), (.385, 2.08), (.01, 2.08)]
        hole = [(.09, 1.00), (.19, 1.00), (.19, 1.55), (.09, 1.55)]
        plate = cut_out([(-z, y) for z, y in side_], .022, PALE, (0, 0, 0), r=.003, holes=[[(-z, y) for z, y in hole], [(-z, y - .72) for z, y in hole]])
        moved([plate], (x, 0, 0), (0, 90, 0))
        out += [plate]
        out += [rod(.005, (x, .10, .386), (x, .42, .386), ALU, 8)]
    for i in range(7):
        x = (i - 3) * W
        # Slits that blow warm air into boots
        out += [box((.012, .003, .26), (x + .055 * k, .1015, .21), RUBBER, r=0) for k in range(-5, 6)]
        # Hanger rail, a hook for a helmet, and pegs for gloves
        out += [rod(.008, (x - W / 2 + .02, 1.900, .20), (x + W / 2 - .02, 1.900, .20), ALU, 10)]
        for q in (-1, 1):
            out += [limb([(x + q * .29, 1.70, .02), (x + q * .29, 1.70, .06), (x + q * .29, 1.715, .10), (x + q * .29, 1.745, .115)], [.007, .007, .0065, .008], STEEL, 8), disc(.018, .005, x + q * .29, 1.70, .022, STEEL, 16)]
        # An outlet for air, water and talk, with its hose hung in a loop
        out += [panel(.24, .13, .008, WHITE, (x - .20, 1.24, .026), corner=.010, r=.002)] + heads(.24, .13, x - .20, 1.24, .030, .012, r=.0035)
        for k, c in enumerate((M_ + "#a8371f", M_ + "#8d9294", BRASS)):
            out += [lathe([(.019, 0), (.019, .012), (.016, .016), (.016, .030), (0, .030)], c, (x - .268 + .065 * k, 1.245, .029), FRONT, sides=16)]
        h = x - .268
        out += hose([(h, 1.245, .062), (h, 1.23, .105), (h - .012, 1.06, .110), (h - .012, .80, .085), (h + .035, .66, .075), (h + .085, .80, .080), (h + .080, 1.0, .085), (h + .066, 1.10, .080)], .0125, V_ + "#b9b8ae", .019, 7, ALU, 4)
        out += [lathe([(0, 0), (.020, 0), (.020, .03), (.015, .034), (.015, .05), (0, .05)], M_ + "#a8371f", (h + .066, 1.098, .080), sides=14)]
        # A small gauge and a card in a frame
        out += dial(x + .12, 1.255, .023, .034, 7) + [frame(.11, .15, .006, .005, ALU, (x + .235, 1.255, .025), corner=.004, r=.001), box((.098, .138, .001), (x + .235, 1.186, .0225), CREAM, r=0)]
        out += [box((.075 if k else .05, .003, .0006), (x + .235, 1.305 - .017 * k, .0236), BLACK, r=0) for k in range(6)]
        if i < 6: # What two years of boots leave behind
            for q in (-1, 1):
                sole = cut_out([(a * .055, b * .15) for a, b in ((-.7, -1), (.7, -1), (.85, -.6), (.72, 0), (1, .5), (.8, .95), (0, 1.05), (-.8, .95), (-1, .5), (-.72, 0), (-.85, -.6))], .0012, E_ + GRIT, (x + q * .082, .1035, .225), (90, 0, 0))
                out.append(sole)
    out += screws([((i - 3.5) * W + .06 + (W - .12) * k / 2, y, .023) for i in range(7) for k in range(3) for y in (1.025, 1.09, 2.03)], STEEL, .0045)
    # At the ends of the row, plates that close it off
    return {"Body": out}


def shelf_things():
    """What each of the six keeps over their hook, on the shelf."""
    y, out = 2.111, []
    x = -3 * W # Brandywine: a folded sweater and a glasses case
    for k, c in enumerate(("#7a7466", "#867f70")):
        s_ = box((.30, .040, .25), (x - .05, y + .036 * k, .19), C_ + c, r=.018, steps=3)
        out.append(rumple(modify(s_, "SUBSURF", levels=1), .006, .06, k))
    out += [limb([(x + .18, y + .017, .22), (x + .20, y + .019, .235), (x + .29, y + .019, .29), (x + .31, y + .017, .30)], [.012, .018, .018, .012], LEATHER, 12, 1.4)]
    x = -2 * W # Calloway: stones, each with its number
    for i, (w, t) in enumerate(((.10, "#6d6a66"), (.075, "#8c8880"), (.09, "#55524e"), (.055, "#a09a8c"), (.065, "#77726a"))):
        r = lathe([(0, -.5), (.3, -.42), (.48, -.15), (.5, .1), (.36, .38), (.15, .5), (0, .5)], E_ + t, sides=14)
        modify(r, "SUBSURF", levels=1)
        rumple(r, .28, .55, i + 3)
        rumple(r, .07, .16, i + 9)
        low = min(v.co.z for v in r.data.vertices)
        for v in r.data.vertices:
            v.co = Vector((v.co.x * w, v.co.y * w * .85, (max(v.co.z, low + .15) - low - .15) * w * .75))
        out += moved([r], (x - .24 + i * .115, y, .22 - .05 * (i % 2)))
        out += [box((.034, .020, .001), (x - .24 + i * .115, y, .325), CREAM, r=0, turn=(-20, 0, 0)), box((.020, .003, .0014), (x - .24 + i * .115, y + .009, .3225), BLACK, r=0, turn=(-20, 0, 0))]
    x = -1 * W # Pokorny: his toolbox
    red = E_ + "#7f3a24"
    out += [box((.27, .100, .165), (x - .13, y, .19), red, r=.007), box((.278, .022, .173), (x - .13, y + .098, .19), red, r=.006)] + [limb([(x - .13 - .055, y + .118, .19), (x - .13 - .052, y + .150, .19), (x - .13 + .052, y + .150, .19), (x - .13 + .055, y + .118, .19)], [.005, .006, .006, .005], STEEL, 8)]
    out += [box((.022, .036, .006), (x - .13 + q * .08, y + .078, .2765), STEEL, r=.002, steps=1) for q in (-1, 1)]
    x = 0 # Sorrell: paperbacks and a mug of pencils
    for k, (c, a) in enumerate((("#a84e2a", 12), ("#c89a34", -6), ("#6f7a3a", 20))):
        out += [box((.116, .0205, .178), (x - .22, y + .0215 * k, .20), E_ + c, r=.0015, steps=1, turn=(0, a, 0)), box((.114, .0165, .180), (x - .2175, y + .0215 * k + .002, .20), CREAM, r=0, turn=(0, a, 0))]
    out += [lathe([(0, .004), (.030, .004), (.034, 0), (.037, .006), (.037, .095), (.034, .098), (.032, .093), (.032, .01), (0, .01)], E_ + "#e8e2d0", (x + .16, y, .22), sides=24), tube([(x + .196, y + .078, .22), (x + .222, y + .075, .22), (x + .226, y + .045, .22), (x + .196, y + .025, .22)], .0045, E_ + "#e8e2d0", sides=8, smooth=4)]
    for dx, dz, lean, c in ((.01, .01, .05, ORANGE), (-.012, 0, -.06, YELLOW), (0, -.012, .02, BLACK)):
        out += [limb([(x + .16 + dx, y + .012, .22 + dz), (x + .16 + dx + lean * .8, y + .165, .22 + dz * 1.6)], [.0038, .0038], c, 6), limb([(x + .16 + dx + lean * .8, y + .165, .22 + dz * 1.6), (x + .16 + dx + lean * .87, y + .180, .22 + dz * 1.65)], [.0038, .0008], CREAM, 6)]
    x = 1 * W # Achterberg: mints, and a roll of bandage
    out += [lathe([(0, 0), (.046, 0), (.051, .006), (.052, .10), (.042, .114), (.042, .122)], "#d9e4dc r0.08 a0.3", (x - .19, y, .22), sides=28), lathe([(0, 0), (.045, 0), (.045, .020), (.041, .024), (0, .025)], ORANGE, (x - .19, y + .118, .22), sides=28)]
    rng = random.Random(4)
    out += [lathe([(0, 0), (.007, .001), (.0085, .0035), (.007, .006), (0, .007)], E_ + "#f4f1e6", (x - .19 + rng.uniform(-.031, .031), y + .006 + .0075 * (k // 9), .22 + rng.uniform(-.031, .031)), (rng.uniform(-30, 30), 0, rng.uniform(-30, 30)), sides=8) for k in range(60)]
    out += [lathe([(.012, 0), (.030, 0), (.030, .05), (.012, .05), (.012, 0)], C_ + "#e6e0d0", (x + .05, y, .22), sides=24), box((.13, .05, .09), (x + .19, y, .20), WHITE, r=.006), box((.03, .008, .0015), (x + .19, y + .022, .2455), E_ + "#3f7a55", r=0), box((.008, .03, .0015), (x + .19, y + .011, .2456), E_ + "#3f7a55", r=0)]
    x = 2 * W # Lamb: golf balls. The one that rolls is the script's
    for i in range(2):
        g = lathe([(.0215 * math.sin(math.pi * k / 12), .0215 - .0215 * math.cos(math.pi * k / 12)) for k in range(13)], E_ + "#f2f0e8", (x - .305 + .050 * i, y, .24), sides=20, crease=80)
        out.append(g)
    return {"Things": out}


def hanger():
    out = [tube([(-.19, -.070, 0), (-.03, -.004, 0), (0, .002, 0), (.03, -.004, 0), (.19, -.070, 0)], .0055, E_ + "#a98253", sides=8, smooth=4), tube([(-.185, -.072, 0), (.185, -.072, 0)], .004, E_ + "#a98253", sides=8)]
    out += [tube([(0, 0, 0), (0, .022, 0), (.018, .034, 0), (.016, .056, 0), (-.004, .060, 0), (-.014, .048, 0)], .0024, STEEL, sides=6, smooth=5)]
    return {"Body": out}


def bench(w):
    """A seat of orange vinyl, stitched in panels, on a frame of tube."""
    seat = box((w, .065, .40), (0, .400, .25), SEAT, r=.024, steps=4)
    n = round(w / .39)
    modify(seat, "SUBSURF", levels=1)
    grid = bmesh.new()
    grid.from_mesh(seat.data)
    for k in range(1, n):
        x = -w / 2 + w * k / n
        for off in (-.012, 0, .012):
            bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=(x + off, 0, 0), plane_no=(1, 0, 0))
    for k in range(1, 26):
        bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=(-w / 2 + w * k / 26, 0, 0), plane_no=(1, 0, 0))
    grid.to_mesh(seat.data)
    grid.free()
    def sag(p):
        near_ = min([abs(p.x - (-w / 2 + w * k / n)) for k in range(1, n)] + [9])
        if p.y > .03:
            p.y -= .010 * math.exp(-(near_ / .007) ** 2) - .004 * min(1, near_ / .1) + .003 * noise.noise(p * 7)
        return p
    bend(seat, sag)
    out = [sharpen(seat, 50), box((w - .02, .020, .37), (0, .384, .25), DARK, r=.004, steps=1)]
    out += [tube([(-w / 2 + .012, .4365, .25 + q * .196), (w / 2 - .012, .4365, .25 + q * .196)], .0035, V_ + "#a5411a", sides=6) for q in (-1, 1)]
    for x in (-w / 2 + .16, w / 2 - .16):
        out += [tube(bends([(x, .385, .40), (x, .012, .425), (x, .012, .075), (x, .385, .10)], .05), .0145, ALU, sides=12), box((.05, .006, .34), (x, .379, .25), STEEL, r=.001, steps=1)]
        out += [lathe([(.0145, -.02), (.018, -.018), (.018, .018), (.0145, .02)], RUBBER, (x, .012, z), (90, 0, 0), sides=12) for z in (.13, .37)]
    out += [rod(.008, (-w / 2 + .16, .10, .25), (w / 2 - .16, .10, .25), ALU, 10)] + [rod(.007, (x, .10, .08), (x, .10, .42), ALU, 8) for x in (-w / 2 + .16, w / 2 - .16)]
    return {"Body": out}


def island():
    """A bench for two sides, where a suit is put on: long, narrow, with a rail to pull up by. 2.3 long."""
    w = 2.3
    out = moved(bench(w)["Body"], (0, 0, -.25))
    return {"Body": out + [rod(.010, (x, .06, 0), (x, .39, 0), ALU, 10) for x in (-.4, .4)]}


# --- Against the walls

def lockers():
    """Four lockers. The doors are the script's, but for the third, which stands open. 1.28 wide."""
    w, h, d, out = .32, 1.95, .42, []
    out += [box((4 * w, .07, d - .03), (0, 0, d / 2 - .01), DARK, r=.004, steps=1), box((4 * w + .01, .016, d + .01), (0, h, d / 2 + .003), SAGE, r=.004, steps=1), box((4 * w, h - .07, .008), (0, .07, .006), SAGE, r=0)]
    for i in range(5):
        out += [box((.018 if i in (0, 4) else .014, h - .07, d), ((i - 2) * w * (1 - .004), .07, d / 2 + .002), SAGE, r=.003, steps=1)]
    for i in range(4):
        x = (i - 1.5) * w
        out += [box((w - .02, .012, d - .02), (x, y, d / 2), SAGE, r=.002, steps=1) for y in (.07, .34, 1.62)] + [rod(.007, (x - w / 2 + .01, 1.54, .22), (x + w / 2 - .01, 1.54, .22), STEEL, 8)]
        out += [limb([(x + q * .08, 1.45, .014), (x + q * .08, 1.45, .045), (x + q * .08, 1.47, .055)], [.004, .004, .005], STEEL, 6) for q in (-1, 1)]
    # Boots, a duffel, blankets and tins: a few things in each
    rng = random.Random(3)
    for i in range(4):
        x = (i - 1.5) * w
        roll = lathe([(0, -.13), (.055, -.13), (.066, -.118), (.068, 0), (.066, .118), (.055, .13), (0, .13)], C_ + ("#8d5a34", "#8a9a8b", "#c89a34", "#6b6a58")[i], sides=20)
        rumple(modify(roll, "SUBSURF", levels=1), .008, .05, i)
        out += moved([roll], (x, 1.700, .21), (0, 0, 90))
        out += [collar((x + q * .07, 1.700, .21), (1, 0, 0), .067, LEATHER, .018, .05, 20) for q in (-1, 1)]
        if i % 2 == 0:
            out += [box((.20, .10, .14), (x, .352, .2), E_ + ("#6d5a3c", "#5d6a62")[i // 2], r=.006), box((.206, .018, .146), (x, .448, .2), E_ + ("#6d5a3c", "#5d6a62")[i // 2], r=.004, steps=1), box((.05, .025, .004), (x, .40, .272), CREAM, r=0)]
        else:
            out += [lathe([(0, 0), (.042, 0), (.044, .004), (.044, .20), (.030, .225), (.030, .235), (.034, .237), (.034, .275), (.030, .282), (0, .283)], (RED, SAGE)[i // 2], (x - .06, .352, .19), sides=22), lathe([(.0445, .06), (.0448, .06), (.0448, .12), (.0445, .12)], CREAM, (x - .06, .352, .19), sides=22)]
            out += [box((.10, .15, .022), (x + .06 + .003 * k, .352, .15 + .026 * k), E_ + ("#7a2f22", "#3f4f45", "#b89a52")[k], r=.002, steps=1) for k in range(3)]
    return {"Body": out}


def locker_door():
    """One door, hinged at the origin and going right, 0.306 wide and 1.86 high."""
    w, h = .306, 1.862
    out = [box((w, h, .014), (w / 2, 0, .007), SAGE, r=.004), panel(w - .05, h - .30, .003, SAGE, (w / 2, h / 2 - .06, .0150), corner=.012, r=.001)]
    for top in (h - .14, .22):
        out += louvers(w - .10, .10, w / 2, top, .014, SAGE, 4)
    out += [panel(.030, .12, .005, STEEL, (w - .035, .92, .016), corner=.008, r=.001)] + [limb([(w - .035, .945, .018), (w - .035, .945, .034), (w - .035, .890, .036)], [.006, .006, .0075], ALU, 8)]
    out += [frame(.10, .034, .005, .004, ALU, (w / 2, 1.50, .0165), corner=.003, r=.0005), box((.092, .026, .001), (w / 2, 1.487, .0165), CREAM, r=0)]
    out += [rod(.006, (.000, y, .010), (.000, y + .07, .010), STEEL, 8) for y in (.18, .90, 1.62)]
    out += [box((w - .03, h - .04, .004), (w / 2, .02, -.0035), SAGE, r=0)]
    # Inside: a mirror and a picture held by tape
    inside = [box((.12, .16, .003), (w / 2, 1.30, -.0085), M_ + "#dfe3e4", r=0), box((.10, .075, .001), (w / 2 + .02, 1.12, -.0065), CREAM, r=0, turn=(0, 0, 4)), box((.086, .061, .0014), (w / 2 + .02, 1.127, -.0068), E_ + "#6f8a94" if False else E_ + "#8c7a5a", r=0, turn=(0, 0, 4)), box((.03, .012, .0018), (w / 2 + .02, 1.190, -.007), CREAM, r=0)]
    return {"Door": out + inside}


def dust():
    """Where dust comes off: a grate over a tray, a rail of brushes and the works' vacuum with its hose. 1.25 wide."""
    out = [ring([(a, c + .36) for a, c in rounded(1.25, .62, .02, steps=3)], [(-.03, .002), (0, .002), (.0, .030), (-.003, .034), (-.022, .034), (-.025, .030), (-.03, .006)], ALU), dusty(box((1.19, .004, .56), (0, .002, .36), V_ + "#3a3a38", r=0), .75, 3)]
    out += [box((1.19, .020, .0045), (0, .013, .085 + .0275 * i), STEEL, r=0) for i in range(21)] + [box((.0045, .016, .56), (-.57 + .0815 * i, .014, .36), STEEL, r=0) for i in range(15)]
    # A back of ribbed rubber, a rail with hooks
    out += [box((1.25, .30, .012), (0, .86, .008), WHITE, r=.004, steps=1)] + heads(1.25, .30, 0, 1.01, .014, .018, more=2) + [box((.86, .040, .020), (-.17, 1.010, .022), "airport_oak #a98253", r=.004, steps=1)]
    wood(out[-1], "#a98253", 5)
    for x in (-.52, -.36, -.12, .08):
        out += [limb([(x, 1.028, .03), (x, 1.026, .05), (x, 1.034, .062)], [.003, .003, .004], BRASS, 6)]
    for x, l in ((-.52, .30), (-.12, .30), (.08, .22)): # Brushes that stay. The script holds the other
        out += brush(x, 1.012 - l, .050, l)
    # A sleeve gauge that tells how dusty the tray is
    out += [box((.25, .25, .058), (.46, .875, .043), PALE, r=.010)] + heads(.25, .25, .46, 1.0, .072, .013, r=.0035) + dial(.46, 1.0, .0731, .085)
    # The vacuum: a drum on wheels in the corner, its hose on a hook, and a nozzle
    v = (.74, 0, .30)
    out += [lathe([(0, .05), (.135, .05), (.150, .062), (.152, .30), (.158, .304), (.158, .322), (.152, .326), (.150, .40), (.128, .45), (.07, .475), (.0, .478)], SAGE, (v[0], 0, v[2]), sides=36), lathe([(.1525, .13), (.1535, .13), (.1535, .20), (.1525, .20)], CREAM, (v[0], 0, v[2]), sides=36)]
    out += [limb([(v[0] - .07, .47, v[2]), (v[0] - .065, .52, v[2]), (v[0] + .065, .52, v[2]), (v[0] + .07, .47, v[2])], [.009, .010, .010, .009], ORANGE, 10)] + [box((.018, .060, .022), (v[0] + q * .152, .285, v[2]), STEEL, r=.003, steps=1) for q in (-1, 1)]
    out += [lathe([(0, -.012), (.030, -.012), (.033, -.008), (.033, .008), (.030, .012), (0, .012)], RUBBER, (v[0] + math.cos(a) * .115, .033, v[2] + math.sin(a) * .115), (0, 0, 90), sides=16) for a in (.6, 2.5, 4.7)]
    out += [lathe([(.026, 0), (.036, .004), (.036, .02), (.027, .028), (.027, .05), (0, .05)], ALU, (v[0], .24, v[2] + .148), FRONT, sides=20)]
    out += hose([(v[0], .24, v[2] + .19), (v[0] + .02, .20, v[2] + .30), (v[0] + .13, .12, v[2] + .30), (v[0] + .21, .40, v[2] + .10), (v[0] + .17, 1.0, .09), (v[0] + .05, 1.20, .07), (v[0] - .07, 1.02, .085), (v[0] - .08, .72, .085)], .021, V_ + "#4a4f4c", .021, 12, ALU, 7)
    out += [limb([(v[0] + .05, 1.165, .0), (v[0] + .05, 1.165, .055), (v[0] + .05, 1.19, .09)], [.009, .009, .011], STEEL, 8), limb([(v[0] - .08, .72, .085), (v[0] - .08, .60, .085), (v[0] - .08, .52, .082)], [.020, .019, .021], ALU, 14), box((.13, .035, .055), (v[0] - .08, .488, .08), RUBBER, r=.010)]
    return {"Body": out}


def brush(x, y, z, l):
    """A bench brush, hanging head down from a hole in its handle."""
    base = [(-.028, 0), (.028, 0), (.030, .02), (.029, l * .48), (.016, l * .58), (.0125, l * .72), (.0145, l * .93), (.010, l), (-.010, l), (-.0145, l * .93), (-.0125, l * .72), (-.016, l * .58), (-.029, l * .48), (-.030, .02)]
    out = [cut_out(base, .016, "airport_oak #b08a5c", (x, y, z), r=.004, holes=[circle(.0045, 0, l * .93, 8)])]
    wood(out[0], "#a77f50", 3)
    rng = random.Random(round(l * 100))
    for j in range(4):
        for i in range(int(l * .46 / .014)):
            px, py = x - .019 + .0127 * j, y + .012 + .014 * i
            out.append(limb([(px, py, z + .007), (px + rng.uniform(-.004, .004), py + rng.uniform(-.004, .003), z + .040)], [.0042, .0060], C_ + rng.choice(("#cfc7b0", "#c2b99e", "#b0a78c")), 5))
    return out


def boot_tray():
    """A tray of dust with a pair of overshoes' worth of room, and a rack to pull boots off by. 0.92 wide."""
    out = [ring([(a, c + .25) for a, c in rounded(.92, .44, .05, steps=4)], [(-.02, .003), (-.004, .003), (0, .008), (.006, .040), (.010, .044), (.014, .042), (.014, .036)], RUBBER), dusty(box((.90, .003, .42), (0, .003, .25), RUBBER, r=0), .85, 8)]
    floor_ = sheet((.86, .38), E_ + "#7b776f", (0, .008, .25), parts=(46, 22))
    def lumps(p):
        p.y += .010 * noise.noise(p * 11 + Vector((3, 0, 0))) + .005 * noise.noise(p * 31)
        for sx, a in ((-.12, .1), (.0, -.05), (.30, .3)): # Prints
            for q in (-1, 1):
                dx, dz = p.x - sx - q * .062, p.z
                p.y -= .010 * math.exp(-(dx / .040) ** 4 - (dz / .13) ** 4)
        return p
    out.append(bend(floor_, lumps))
    return {"Body": out}


def scale():
    """A doctor's scale with a large round face."""
    out = [box((.62, .030, .60), (0, .004, .42), DARK, r=.012), box((.58, .022, .56), (0, .026, .42), ALU, r=.008), panel(.53, .51, .003, RUBBER, (0, .0485, .42), (90, 0, 0), .02, 0)]
    out += [box((.50, .0035, .008), (0, .0490, .19 + .0205 * i), V_ + "#2b2e2e", r=0) for i in range(23)]
    out += [box((.15, 1.12, .105), (0, .02, .075), WHITE, r=.022, steps=4), panel(.085, .86, .004, SAGE, (0, .56, .1285), corner=.016, r=.001), box((.24, .030, .16), (0, .0, .08), DARK, r=.008)]
    out += [lathe([(0, -.062), (.17, -.062), (.205, -.052), (.222, -.030), (.226, 0), (.224, .030), (.214, .046), (.200, .050), (0, .050)], WHITE, (0, 1.38, .080), FRONT, sides=48)] + dial(0, 1.38, .1291, .19, 13)
    out += [box((.42, .13, .026), (0, 1.060, .137), DARK, r=.006)] + heads(.42, .13, 0, 1.125, .150, .012) + [panel(.17, .060, .003, BLACK, (0, 1.070, .150), corner=.006, r=.0005)]
    # A measuring rod for height, with its arm folded
    out += [box((.014, .80, .008), (.105, .95, .045), ALU, r=.001, steps=1), box((.030, .022, .020), (.105, 1.70, .048), STEEL, r=.003, steps=1), box((.010, .004, .20), (.105, 1.715, .15), ALU, r=.001, steps=1)]
    out += [lathe([(0, 0), (.022, 0), (.022, .012), (0, .012)], RUBBER, (sx * .27, -.004, z), sides=12) for sx in (-1, 1) for z in (.16, .68)]
    return {"Body": out}


HOLES = [(0.0, 0.26, 0.15), (-0.24, 0.55, 0.12), (0.2, 0.80, 0.095)] # As in suits_toss.gd


def toss():
    """The crate the bags are thrown from and, 4.4 m away, a leaning board painted as the Moon. Its craters are the holes."""
    oak = "airport_oak #a98253"
    out, n = [], 0
    def plank(size, at, color="#a98253", turn=(0, 0, 0)):
        nonlocal n
        n += 1
        out.append(wood(box(size, at, oak, r=.003, steps=1, turn=turn), color, n))
    for i in range(4):
        y = .055 + .115 * i
        for z in (.030, .370):
            plank((.46, .092, .014), (0, y, z), ("#a98253", "#b08a5c", "#9f7a4c")[(i + int(z * 9)) % 3])
        for sx in (-1, 1):
            plank((.014, .092, .325), (sx * .223, y, .200), ("#b08a5c", "#a37d4e")[i % 2])
    for i in range(4):
        plank((.43, .012, .078), (0, .020, .077 + .082 * i), "#a98253")
    for sx in (-1, 1):
        for z in (.050, .350):
            plank((.032, .49, .028), (sx * .198, .006, z), "#8f6d45")
    out += screws([(sx * q, .10 + .115 * i, .378) for sx in (-1, 1) for q in (.19, .206) for i in range(4)], STEEL, .004)
    tape_ = [box((.90, .0015, .050), (0, .0006, .62), E_ + "#c9521d", r=0)]
    # The board. (u, v) runs across it and up it from its foot
    a, z0 = math.radians(30), 4.30
    lean = Matrix.Translation(game(0, .14, z0)) @ turned(0, 180, 0) @ turned(-30, 0, 0)
    def on(things):
        for t in things:
            t.matrix_world = lean @ t.matrix_world
        return things
    holes = [circle(r, -u, v, 40) for u, v, r in HOLES]
    face = [cut_out([(-.5, 0), (.5, 0), (.5, 1.0), (-.5, 1.0)], .018, E_ + "#2b3634", (0, 0, -.012), r=.002, holes=holes)]
    moon = cut_out(circle(.478, .0, .5, 72), .0012, E_ + "#d9d5c4", (0, 0, -.0025), holes=[circle(r + .001, -u, v, 40) for u, v, r in HOLES])
    gray = Vector(kit._linear("#8f8b7d"))
    rng = random.Random(8)
    face[0]["even"] = moon["even"] = True
    face += [moon]
    for u, v, r in HOLES: # A rim round each, painted and turned
        face += [lathe([(r - .003, -.024), (r - .003, .004), (r + .002, .009), (r + .010, .008), (r + .016, .002), (r + .017, -.002)], E_ + "#c9c4b2", (-u, v, 0), FRONT, sides=40)]
    done = 0
    while done < 26: # Small craters, painted on
        x, y, r = rng.uniform(-.44, .44), rng.uniform(.06, .94), rng.uniform(.008, .034)
        if math.hypot(x, y - .5) + r > .45 or any(math.hypot(x + u, y - v) < R_ + r + .03 for u, v, R_ in HOLES):
            continue
        done += 1
        face += [cut_out(circle(r, x, y, 20), .0004, E_ + "#b9b4a2", (0, 0, -.0016)), cut_out(circle(r * .72, x + r * .13, y - r * .13, 16), .0004, E_ + "#a29d8c", (0, 0, -.0012))]
    on(face)
    out += tape_
    # Bags of cloth behind the holes, and the frame that holds it all up
    behind = []
    for u, v, r in HOLES:
        behind += [lathe([(r + .012, 0), (r + .014, -.05), (r + .004, -.12), (r * .6, -.16), (0, -.17)], C_ + "#6d6a58", (-u, v, -.018), FRONT, sides=20, crease=80)]
    on(behind)
    frame_ = [wood(box((.045, 1.0, .030), (sx * .46, 0, -.036), oak, r=.003, steps=1), "#a98253", 20 + sx) for sx in (-1, 1)] + [wood(box((.88, .045, .030), (0, y, -.036), oak, r=.003, steps=1), "#9f7a4c", 30) for y in (.0, .945)]
    on(frame_)
    out += frame_
    foot = [wood(box((.045, .99, .028), (sx * .43, 0, z0 + .80), oak, r=.003, steps=1, turn=(-14, 0, 0)), "#8f6d45", 40 + sx) for sx in (-1, 1)] + [wood(box((.82, .045, .022), (0, .22, z0 + .755), oak, r=.003, steps=1), "#9f7a4c", 43)]
    foot += [wood(box((.05, .16, .05), (sx * .43, 0, z0 + .03), oak, r=.003, steps=1), "#8f6d45", 46 + sx) for sx in (-1, 1)]
    out += foot + cable([(-.43, .30, z0 + .20), (-.43, .24, z0 + .45), (-.43, .26, z0 + .74)], .004, C_ + "#c9c2a8", 6) + cable([(.43, .30, z0 + .20), (.43, .24, z0 + .45), (.43, .26, z0 + .74)], .004, C_ + "#c9c2a8", 6)
    return {"Body": out + face + behind}


def slate():
    oak = "airport_oak #a98253"
    out = [box((1.04, .66, .012), (0, 1.35, .014), E_ + "#242a2d", r=0)]
    for size, at, k in (((1.10, .050, .030), (0, 1.99, .016), 1), ((1.10, .050, .030), (0, 1.32, .016), 2), ((.050, .72, .030), (-.525, 1.32, .0155), 3), ((.050, .72, .030), (.525, 1.32, .0155), 4)):
        out.append(wood(box(size, at, oak, r=.005, steps=1), "#9f7a4c", k))
    out.append(wood(box((.80, .014, .070), (0, 1.304, .062), oak, r=.003, steps=1), "#a98253", 6))
    out.append(wood(box((.80, .018, .008), (0, 1.310, .096), oak, r=.002, steps=1), "#a98253", 7))
    out += [rod(.0048, (-.22 + .09 * i, 1.3235, .062 + .008 * i), (-.17 + .09 * i, 1.3235, .066 + .004 * i), E_ + "#f0eee4", 8) for i in range(3)] + [box((.11, .030, .045), (.22, 1.319, .062), C_ + "#5f6b60", r=.004, steps=1), box((.112, .014, .046), (.22, 1.345, .062), "airport_oak #a98253", r=.003, steps=1)]
    wood(out[-1], "#8f6d45", 9)
    return {"Body": out}


def hooks():
    """The board that says who is in. The tiles are the script's."""
    w, h = .86, .80
    out = [box((w, h, .026), (0, 1.18, .015), DARK, r=.007), frame(w, h, .016, .012, ALU, (0, 1.58, .030), corner=.010, r=.003), panel(w - .06, .080, .005, ORANGE, (0, 1.9075, .0305), corner=.005, r=.001)] + heads(w, h, 0, 1.58, .036, .008, r=.0035)
    for i in range(6):
        y = 1.775 - i * .098
        out += [panel(.45, .070, .006, PALE, (-.17, y, .0305), corner=.005, r=.0015), panel(.285, .034, .003, RUBBER, (.235, y, .0295), corner=.006, r=0)]
        out += [box((.285, .004, .006), (.235, y + q * .019 - .002, .030), ALU, r=.001, steps=1) for q in (-1, 1)]
    return {"Body": out}


def sign():
    out = [box((4.3, .46, .034), (0, 0, .017), DARK, r=.010), panel(4.22, .38, .010, WHITE, (0, .23, .0385), corner=.018, r=.003), box((4.18, .030, .002), (0, .055, .0436), ORANGE, r=0)] + heads(4.22, .38, 0, .23, .0435, .024, more=4, r=.006)
    x = -1.76
    out += [disc(.115, .009, x, .285, .0432, ORANGE, 44)] + [panel(w, .018, .006, DARK, (x, y + .009, .0462), corner=.008, r=.001) for w, y in ((.36, .148), (.26, .118), (.15, .090))]
    out += [rod(.007, (q * 1.7, .44, .017), (q * 1.7, .60, .017), STEEL, 8) for q in (-1, 0, 1)]
    return {"Body": out}


# --- In the middle

def shelf():
    """Where packs charge between two walks: three bays, 2.24 long and 0.46 deep, facing +Z. Its back is a wall toward the way through."""
    long, deep, high, out = 2.24, .46, 2.02, []
    out += [box((long, .09, deep - .04), (0, 0, 0), DARK, r=.006, steps=1), box((long, high - .09, .016), (0, .09, -deep / 2 + .008), WHITE, r=.003, steps=1), box((long + .02, .030, deep + .02), (0, high, 0), WHITE, r=.008)]
    for i in range(4):
        out += [box((.030, high - .09, deep - .01), (-long / 2 + .015 + (long - .03) * i / 3, .09, .004), PALE, r=.005, steps=1), rod(.004, (-long / 2 + .015 + (long - .03) * i / 3, .11, deep / 2 + .001), (-long / 2 + .015 + (long - .03) * i / 3, high - .02, deep / 2 + .001), ALU, 6)]
    for y in (.09, .50, 1.50):
        out += [box((long - .03, .022, deep - .02), (0, y, 0), PALE, r=.004, steps=1), box((long - .03, .030, .008), (0, y - .001, deep / 2 - .002), ALU, r=.002, steps=1)]
    pitch = (long - .03) / 3
    for i in range(3):
        x = (i - 1) * pitch
        # Below: batteries and canisters for the packs
        if i != 1:
            for k in range(4):
                bx = x - .255 + .170 * k
                out += [box((.140, .20, .26), (bx, .114, .02), M_ + "#aeb4b5", r=.008), box((.146, .020, .266), (bx, .305, .02), ORANGE if k % 2 else SAGE, r=.004, steps=1), box((.09, .05, .0015), (bx, .19, .1505), CREAM, r=0)] + [lathe([(0, 0), (.011, 0), (.011, .015), (0, .016)], BRASS, (bx + q * .035, .325, .06), sides=12) for q in (-1, 1)] + grip(bx, .270, .150, .07, STEEL, r=.004, out_=.018)
        else:
            for k in range(8):
                bx, by = x - .25 + .165 * (k % 4), .186 + .150 * (k // 4)
                out += [lathe([(0, 0), (.064, 0), (.070, .006), (.070, .26), (.064, .266), (.030, .268), (.028, .276), (0, .276)], (WHITE, SAGE)[k % 3 == 1], (bx, by, -.11), FRONT, sides=24), collar((bx, by, .09), (0, 0, 1), .070, ORANGE, .016, .02, 24)]
            out += [box((.62, .012, .30), (x, .262 - .012, .01), PALE, r=.002, steps=1)]
        # The bay for a pack: a bracket, a panel with a dial, and leads that hang
        out += [box((.40, .05, .03), (x, .90, -.19), STEEL, r=.004, steps=1), box((.05, .74, .02), (x, .53, -.205), STEEL, r=.003, steps=1)]
        out += [box((.62, .10, .05), (x, 1.385, .155), DARK, r=.006)] + dial(x - .20, 1.435, .181, .034, 7, green=(.5, .9)) + dial(x - .10, 1.435, .181, .034, 7, green=(.5, .9)) + [rod(.0012, (x - .20, 1.433, .192), (x - .20 + .012, 1.457, .192), RED, 5), rod(.0012, (x - .10, 1.433, .192), (x - .10 + (.018 if i != 1 else -.02), 1.451, .192), RED, 5)]
        out += toggle(x + .02, 1.435, .180, i != 1) + lamp_(x + .075, 1.435, .180, "#5f9f6a r0.3 g0.8" if i != 1 else "#d9a43a r0.3 g0.2", .009) + [box((.13, .036, .002), (x + .20, 1.417, .180), CREAM, r=0), box((.08, .004, .0024), (x + .19, 1.437, .180), BLACK, r=0)]
        if i != 1:
            out += cable([(x + .02, 1.390, .16), (x + .03, 1.360, .19), (x + .13, 1.05, .215), (x + .15, .80, .20), (x + .11, .60, .13), (x + .07, .555, .03)], .007, WIRE, 7) + cable([(x - .05, 1.390, .16), (x - .06, 1.350, .19), (x - .16, 1.02, .215), (x - .17, .78, .20), (x - .12, .60, .12), (x - .06, .555, .03)], .009, V_ + "#8a5a34", 7)
        else: # Nothing on it: its leads are hung up
            out += cable([(x + .02, 1.390, .16), (x + .02, 1.15, .18), (x - .03, .95, .15), (x + .06, .88, .12), (x + .10, 1.02, .12), (x + .06, 1.320, .13)], .007, WIRE, 7) + [lathe([(0, 0), (.014, 0), (.014, .03), (0, .032)], M_ + "#a8371f", (x + .06, 1.310, .13), sides=12)]
    # The top is flat for helmets: rings of rubber to stand them in
    for i in range(3):
        out += [lathe([(.118, 0), (.150, 0), (.150, .012), (.145, .018), (.123, .018), (.118, .012)], RUBBER, ((i - 1) * pitch, 1.522, -.02), sides=32)]
    # The back, seen on the way to the airlock: panels, a rail and a hose reel
    back = [panel(.72, 1.02, .006, SAGE, ((i - 1) * .742, .64, 0), corner=.012, r=.002) for i in range(3)] + [panel(.72, .82, .006, PALE, ((i - 1) * .742, 1.58, 0), corner=.012, r=.002) for i in range(3)]
    for i in range(3):
        back += heads(.72, 1.02, (i - 1) * .742, .64, .003, .022, more=1) + heads(.72, .82, (i - 1) * .742, 1.58, .003, .022, more=1)
    back += [box((long, .030, .022), (0, 1.145, .004), ALU, r=.004, steps=1), tube(bends([(-1.0, 1.02, .0), (-1.0, 1.02, .065), (1.0, 1.02, .065), (1.0, 1.02, .0)], .03), .016, ORANGE, sides=14), limb([(0, 1.02, 0), (0, 1.02, .060)], [.010, .010], STEEL, 10)]
    back += louvers(.50, .16, -.742, .28, .003, SAGE, 5) + louvers(.50, .16, .742, .28, .003, SAGE, 5)
    out += moved(back, (0, 0, -deep / 2 - .003), (0, 180, 0))
    return {"Body": out}


def shop():
    """Where suits are mended: a table with a pressure panel over it, and a wall behind it toward the way through. 1.9 long, faces +Z; its back is z 0."""
    long, out = 1.9, []
    out += [box((long, .050, .70), (0, .865, .40), WHITE, r=.010), box((long, .006, .70), (0, .914, .40), V_ + "#5f6b60", r=.002, steps=1), box((long - .02, .035, .02), (0, .872, .752), ALU, r=.004, steps=1)]
    out += [box((.045, .865, .045), (sx * .90, 0, .70), ALU, r=.005, steps=1) for sx in (-1, 1)] + [box((.56, .63, .60), (-.62, .22, .38), SAGE, r=.008), box((.54, .21, .54), (-.62, .012, .37), GUN, r=.004, steps=1)]
    for k in range(4):
        out += leaf(.53, .145, -.62, .300 + .156 * k, .680, PALE, .012, hinge=0, pull=ORANGE, bolts_=False)
    out += [box((1.18, .022, .54), (.32, .26, .38), PALE, r=.004, steps=1)]
    # On the lower shelf: bins of parts
    for k, c in enumerate((SAGE, YELLOW, WHITE)):
        x = -.10 + .34 * k
        bin_ = solid([(x + a * s_, y, z) for y, s_ in ((.284, .13), (.50, .15)) for a, z in ((-1, .16), (1, .16), (1, .60), (-1, .60))], [(0, 1, 2, 3), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], c, close=False)
        modify(bin_, "SOLIDIFY", thickness=.004)
        paint(bin_, c)
        out += [bin_, frame(.31, .455, .008, .010, c, (x, .50, .38), (90, 0, 0), .01, .002)]
        out += [lathe([(0, 0), (.13, 0), (.135, .02), (0, .03)], C_ + ("#c9c2a8", "#d8d4c4", "#8a9a8b")[k], (x, .44, .38), sides=16), box((.10, .035, .002), (x, .40, .592), CREAM, r=0)]
    # The wall behind: 1.95 high, a pressure panel, shelves
    out += [box((long, 1.93, .040), (0, .03, .0), WHITE, r=.006), box((long + .02, .030, .060), (0, 1.955, .0), ALU, r=.006), box((long, .035, .05), (0, 0, 0), DARK, r=.004, steps=1)]
    out += [box((.74, .44, .075), (-.50, 1.18, .058), PALE, r=.010)] + heads(.74, .44, -.50, 1.40, .0955, .018, more=1)
    for k in range(3):
        out += dial(-.74 + .24 * k, 1.485, .0958, .078, 11, green=(.3, .5)) + [rod(.0016, (-.74 + .24 * k, 1.483, .108), (-.74 + .24 * k - .035 + .02 * k, 1.535, .108), RED, 6)]
        out += wheel(-.74 + .24 * k, 1.285, .135, .038, (ORANGE, SAGE, E_ + "#8b9194")[k]) + [rod(.007, (-.74 + .24 * k, 1.285, .095), (-.74 + .24 * k, 1.285, .135), STEEL, 8), box((.12, .022, .002), (-.74 + .24 * k, 1.355, .0955), CREAM, r=0)]
    for k, (x, c) in enumerate(((-.80, M_ + "#a8371f"), (-.70, M_ + "#8d9294"))):
        out += [lathe([(.022, 0), (.022, .02), (.018, .025), (.018, .04), (0, .04)], c, (x, 1.215, .095), FRONT, sides=16)]
        out += hose([(x, 1.215, .135), (x + .01, 1.19, .20), (x + .03, 1.00, .24), (x + .10, .945, .34), (x + .30, .938, .40 + .08 * k), (x + .52, .94, .36 + .06 * k)], .0135, V_ + "#b9b8ae", .012, 10, ALU, 6)
    # Shelves with cloth on rolls, thread, tins
    out += [box((.92, .018, .24), (.46, y, .13), PALE, r=.003, steps=1) for y in (1.30, 1.62)] + [solid([(x - .004, y, .02), (x + .004, y, .02), (x + .004, y, .22), (x - .004, y, .22), (x - .004, y - .12, .02), (x + .004, y - .12, .02)], [(0, 1, 2, 3), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2), (3, 2, 5, 4)], ALU) for y in (1.30, 1.62) for x in (.06, .86)]
    for k, c in enumerate(("#dcdad0", "#c9b67e", "#8a9a8b", "#dcdad0")):
        out += [lathe([(0, -.40), (.012, -.40), (.012, -.38), (.034 + .005 * (k % 3), -.38), (.036 + .005 * (k % 3), 0), (.034 + .005 * (k % 3), .38), (.012, .38), (.012, .40), (0, .40)], C_ + c, (.46, 1.676 + (.0 if k < 3 else .062), .06 + .078 * (k if k < 3 else .5)), (0, 0, 90), sides=20)]
    for k in range(7):
        x = .08 + .062 * k
        out += [lathe([(0, 0), (.022, 0), (.022, .004), (.010, .006), (.010, .008), (.0185, .010), (.0185, .044), (.010, .046), (.022, .050), (.022, .054), (0, .054)], C_ + ("#c8501c", "#dcdad0", "#8a9a8b", "#c9b67e", "#3a3f3e", "#dcdad0", "#a5381f")[k], (x, 1.318, .14 + .03 * (k % 2)), sides=16)]
    out += [lathe([(0, 0), (.045, 0), (.045, .075), (.047, .077), (.047, .092), (0, .094)], (ORANGE, M_ + "#aeb4b5", SAGE)[k], (.60 + .115 * k, 1.318, .13), sides=24) for k in range(3)] + [lathe([(.0453, .02), (.0457, .02), (.0457, .058), (.0453, .058)], CREAM, (.60 + .115 * k, 1.318, .13), sides=24) for k in range(3)]
    # Pegs under the shelf: shears, a tape and a rule
    for k in range(4):
        out += [limb([(.12 + .20 * k, 1.17, .02), (.12 + .20 * k, 1.17, .055), (.12 + .20 * k, 1.185, .065)], [.005, .005, .006], STEEL, 8)]
    for q in (-1, 1):
        out += [tube([(.12 + q * (.016 + .017 * math.cos(a)), 1.145 + .026 * math.sin(a), .045) for a in [math.tau * i / 12 for i in range(13)]], .0045, V_ + "#2a2d2e", sides=8), limb([(.12 + q * .010, 1.115, .045), (.12 - q * .002, 1.075, .045), (.12 - q * .004, .985, .045)], [.005, .008, .0012], ALU, 8, .4)]
    out += [box((.034, .30, .003), (.52, .87 + .02, .044), "airport_oak #b08a5c", r=0) if False else box((.030, .24, .003), (.52, .942, .044), YELLOW, r=0)] + [tube([(.72 + .034 * math.cos(k * .55), 1.11 + .062 * math.sin(k * .55), .044 + .0004 * k) for k in range(46)], .0035, C_ + "#c9b67e", sides=5)]
    # On the table: a lamp on an arm, a cutting mat, tins of talc
    out += [panel(.44, .30, .003, V_ + "#3d5a4c", (-.12, .9215, .58), (90, 0, 0), .01, 0)] + [box((.42, .0004, .0012), (-.12, .9232, .45 + .043 * k), PALE, r=0) for k in range(7)]
    out += [lathe([(0, 0), (.055, 0), (.055, .014), (.018, .022), (0, .022)], DARK, (.84, .920, .16), sides=22), tube([(.84, .94, .16), (.86, 1.22, .13)], .008, ALU, sides=8)] + [tube([(.86, 1.22, .13), (.62, 1.26, .42)], .007, ALU, sides=8), lathe([(.018, .05), (.022, .045), (.070, -.03), (.066, -.03), (.016, .042)], ORANGE, (.60, 1.235, .44), (14, 0, 18), sides=24), lathe([(0, -.012), (.022, -.006), (.026, .008), (.016, .026), (0, .03)], "#fff0cf r0.4 g1.2", (.60, 1.232, .44), sides=14), lathe([(0, 0), (.012, 0), (.012, .02), (0, .02)], STEEL, (.86, 1.21, .13), sides=10)]
    # The back of the wall
    back = [panel(.62, 1.02, .006, SAGE, ((i - 1) * .632, .56, 0), corner=.012, r=.002) for i in range(3)] + [panel(.62, .82, .006, PALE, ((i - 1) * .632, 1.51, 0), corner=.012, r=.002) for i in range(3)] + [box((long, .030, .022), (0, 1.075, .004), ALU, r=.004, steps=1)]
    for i in range(3):
        back += heads(.62, 1.02, (i - 1) * .632, .56, .003, .022, more=1) + heads(.62, .82, (i - 1) * .632, 1.51, .003, .022, more=1)
    out += moved(back, (0, 0, -.0225), (0, 180, 0))
    return {"Body": out}


def drying():
    """A frame on the wall that spare covers hang from while they air, with a fan under it. 1.3 wide."""
    out = [box((1.30, .09, .36), (0, 0, .20), DARK, r=.008), box((1.30, .012, .37), (0, .09, .205), ALU, r=.004, steps=1)] + [box((.55, .003, .008), (q * .31, .1025, .07 + .022 * k), RUBBER, r=0) for q in (-1, 1) for k in range(13)]
    out += [tube(bends([(sx * .60, .10, .06), (sx * .60, 1.95, .06), (sx * .60, 1.95, .34)], .06), .014, ALU, sides=12) for sx in (-1, 1)] + [rod(.013, (-.60, 1.95, .24), (.60, 1.95, .24), ALU, 12), rod(.009, (-.60, 1.0, .06), (.60, 1.0, .06), ALU, 10)]
    for x in (-.31, .31): # A yoke for the neck ring and two bars for the sleeves
        out += [lathe([(.105, 0), (.118, .0), (.121, .010), (.118, .022), (.105, .022), (.103, .011)], ALU, (x, 1.735, .24), sides=32), limb([(x, 1.95, .24), (x, 1.90, .24), (x, 1.86, .24)], [.008, .008, .010], STEEL, 10)] + [tube([(x, 1.86, .24), (x + q * .09, 1.83, .24), (x + q * .112, 1.752, .24)], .006, STEEL, sides=8, smooth=3) for q in (-1, 1)]
        out += [lathe([(0, 0), (.112, 0)], RUBBER, (x, 1.700, .24), sides=24)] # It is dark inside.
    out += [box((.22, .14, .07), (0, .16, .06), PALE, r=.008)] + dial(-.045, .23, .0955, .034, 7) + knob(.055, .23, .095, .016, BLACK, 50)
    return {"Body": out}


def hoist():
    """A rail under the ceiling from the racks to the airlock, with a trolley and the spreader that carries a suit. Its middle is the origin, on the floor."""
    long, y, out = 3.9, 2.60, []
    beam = [(-.045, 0), (.045, 0), (.045, .008), (.006, .012), (.006, .098), (.045, .102), (.045, .110), (-.045, .110), (-.045, .102), (-.006, .098), (-.006, .012), (-.045, .008)]
    out += [profile([(z, y + h) for z, h in beam], long, E_ + "#c89a34", closed=True)]
    for x in (-long / 2 + .25, 0, long / 2 - .25):
        out += [box((.12, .008, .14), (x, 2.888, 0), STEEL, r=.001, steps=1), rod(.009, (x, y + .11, -.03), (x, 2.89, -.03), STEEL, 8), rod(.009, (x, y + .11, .03), (x, 2.89, .03), STEEL, 8), box((.05, .012, .10), (x, y + .108, 0), STEEL, r=.001, steps=1)]
    out += [box((.02, .10, .10), (q * (long / 2 - .01), y + .005, 0), RUBBER, r=.004, steps=1) for q in (-1, 1)]
    t = -.95 # The trolley
    out += [box((.16, .15, .008), (t, y - .055, q * .056), DARK, r=.003, steps=1) for q in (-1, 1)] + [lathe([(0, -.010), (.026, -.010), (.026, .004), (.032, .006), (.032, .010), (0, .010)], STEEL, (t + a * .05, y + .034, q * .036), (90 * q, 0, 0), sides=18) for a in (-1, 1) for q in (-1, 1)]
    out += [box((.13, .13, .10), (t, y - .165, 0), ORANGE, r=.014), lathe([(0, -.062), (.048, -.062), (.052, -.056), (.052, .056), (.048, .062), (0, .062)], GUN, (t, y - .10, 0), FRONT, sides=24), rod(.006, (t, y - .07, -.06), (t, y - .07, .06), STEEL, 8)]
    chain = []
    for k in range(9):
        cy = y - .175 - .030 * k
        a = k % 2 * math.pi / 2
        chain += [tube([(t + math.cos(q) * .0085 * math.cos(a), cy + math.sin(q) * .019, math.cos(q) * .0085 * math.sin(a)) for q in [math.tau * i / 10 for i in range(11)]], .0028, STEEL, sides=5)]
    out += chain + [tube([(t, 2.165, 0), (t, 2.15, 0), (t + .022, 2.135, 0), (t + .024, 2.110, 0), (t, 2.095, 0), (t - .022, 2.108, 0)], .007, STEEL, sides=8, smooth=5)]
    # The spreader hangs from the hook
    out += [tube([(t - .26, 2.045, 0), (t - .20, 2.075, 0), (t, 2.100, 0), (t + .20, 2.075, 0), (t + .26, 2.045, 0)], .013, ALU, sides=10, smooth=4)] + [tube([(t + q * .25, 2.05, 0), (t + q * .25, 2.02, 0), (t + q * .235, 2.010, 0), (t + q * .22, 2.022, 0)], .005, STEEL, sides=8, smooth=4) for q in (-1, 1)]
    # Its pendant
    out += cable([(t + .06, y - .10, .03), (t + .20, y - .20, .03), (t + .24, 2.0, .03), (t + .24, 1.62, .03)], .006, WIRE, 7) + [box((.050, .12, .036), (t + .24, 1.50, .03), ORANGE, r=.010)] + [disc(.011, .006, t + .24, 1.585 - .032 * k, .048, (BLACK, PALE)[k], 14) for k in range(2)]
    return {"Body": out}


def mat():
    """Ribbed rubber from the airlock's door to the brushes, and the line where dust stops. 4.4 by 1.35."""
    out = [box((4.4, .003, 1.35), (0, .0008, 0), V_ + "#2f3332", r=0)] + [box((4.36, .0022, .010), (0, .0036, -.655 + .0291 * i), V_ + "#383d3b", r=0) for i in range(46)]
    out += [box((4.4, .0035, .06), (0, .0010, -.70), E_ + "#c9521d", r=0)] + [box((.05, .0042, .012), (-2.15 + .1 * i, .0010, -.70), E_ + "#dfe2dc", r=0, turn=(0, 45, 0)) for i in range(44)]
    return {"Body": [dusty(o, .22, 5) if k < 1 else o for k, o in enumerate(out)]}


def clipboard():
    out = [box((.32, .46, .005), (0, 0, .004), "airport_oak #6b4a30", r=.002, steps=1)]
    wood(out[0], "#6b4a30", 4)
    out += [box((.10, .030, .006), (0, .425, .010), STEEL, r=.002, steps=1), tube([(-.04, .452, .012), (-.035, .470, .022), (.035, .470, .022), (.04, .452, .012)], .0025, STEEL, sides=6, smooth=3), rod(.006, (-.045, .452, .013), (.045, .452, .013), STEEL, 8)]
    return {"Body": out}


# --- The first suit, a hard one

def hard():
    """Mark I. Turning joints of metal with pleated rubber between them, a trunk of enamel in two halves, a dome that tips back."""
    from suits_cloth import march, thin, thing_of, ball, bar, block, smin, cut, crumple, side as sd
    import numpy as np
    out = [lathe([(0, 0), (.44, 0), (.44, .022), (.432, .030), (.415, .034), (.405, .054), (.398, .060), (0, .060)], DARK, (0, 0, 0), sides=44), lathe([(.4405, .006), (.4425, .008), (.4425, .016), (.4405, .018)], ALU, sides=44), lathe([(0, .0602), (.36, .0602)], RUBBER, sides=40)]
    trunk = lambda p: np.maximum(cut(smin(smin(ball(p, (0, 1.27, -.015), (.262, .30, .218)), ball(p, (0, 1.00, -.01), (.225, .16, .190)), .06), block(p, (0, 1.27, -.20), (.42, .56, .22), .06), .035), bar(p, (0, 1.50, .01), (0, 1.8, .03), .160, .165), .012), .90 - p[:, 1])
    p, i = march(trunk, (-.32, .86, -.36), (.32, 1.62, .26), .0085)
    shell = thing_of("trunk", *thin(p, i, 3600), WHITE)
    out.append(shell)
    lift = .06
    body = [shell]
    # The bolted waist, a stripe down the front, connectors
    p, i = march(lambda q: np.maximum(np.abs(trunk(q) - .004) - .007, np.abs(q[:, 1] - 1.085) - .014), (-.34, 1.05, -.38), (.34, 1.12, .28), .0050)
    body.append(thing_of("waist", *thin(p, i, 1500), ALU))
    p, i = march(lambda q: np.maximum(np.maximum(np.abs(trunk(q) - .001) - .002, np.abs(q[:, 0]) - .028), np.maximum(-q[:, 2], np.maximum(1.105 - q[:, 1], q[:, 1] - 1.50))), (-.04, 1.09, .0), (.04, 1.52, .26), .0035)
    body.append(thing_of("stripe", *thin(p, i, 1200), ORANGE))
    from suits_hard import connector
    for x, y, c in ((-.085, 1.33, M_ + "#a8371f"), (.085, 1.33, M_ + "#8d9294"), (-.092, 1.24, M_ + "#8d9294"), (.092, 1.24, BRASS)):
        body += connector(x, y, .205, c, (x * 1.6, .15, 1), .9)
    body += [box((.13, .075, .040), (0, 1.155, .186), GUN, r=.006)] + dial(-.03, 1.193, .2065, .022, 7) + toggle(.03, 1.185, .2065) + toggle(.05, 1.185, .2065, False)
    body += [lathe([(.166, -.006), (.176, -.030), (.196, -.075), (.226, -.125), (.238, -.170)], WHITE, (0, 1.545, .004), (4, 0, 0), sides=40)]
    body += [lathe([(.150, -.012), (.176, -.010), (.180, -.004), (.180, .006), (.172, .010), (.150, .012)], ALU, (0, 1.545, .012), (4, 0, 0), sides=48)] + hexes([(math.cos(a) * .167, 1.556 - .012 * math.sin(a), .012 + math.sin(a) * .167) for a in [math.tau * k / 16 for k in range(16)]], .006, .006, STEEL, (0, 0, 0))
    def segment(a, c, ra, rc, finish=WHITE, bolts_=8):
        """A rigid length of limb with a flange at each end."""
        a, c = Vector(a), Vector(c)
        way = (c - a)
        l = way.length
        made = [lathe([(ra * .9, 0), (ra + .012, 0), (ra + .014, .003), (ra + .014, .010), (ra + .010, .013), (ra, .015), (ra, .022), (rc, l - .022), (rc, l - .015), (rc + .010, l - .013), (rc + .014, l - .010), (rc + .014, l - .003), (rc + .012, l), (rc * .9, l)], finish, sides=22)]
        made += [lathe([(r + .0142, t - .003), (r + .0165, t - .002), (r + .0165, t + .002), (r + .0142, t + .003)], M_ + "#a8371f" if finish == WHITE else ALU, sides=22) for r, t in ((ra, .0065), (rc, l - .0065))]
        return placed(made, a, way)
    def pleats(path, radii, n):
        """Rolling folds between two flanges."""
        path = [Vector(q) for q in path]
        line, rs = [], []
        for k in range(n * 4 + 1):
            t = k / (n * 4)
            a, b_, c = path
            line.append((a * (1 - t) + b_ * t) * (1 - t) + (b_ * (1 - t) + c * t) * t)
            r = radii[0] + (radii[1] - radii[0]) * t
            rs.append(r * (1 + .055 * math.cos(t * n * math.tau)) - r * .04)
        return [limb(line, rs, V_ + "#59615c", 18)] + [_hoop(line[4 * k + 2], line[4 * k + 3] - line[4 * k + 1], rs[4 * k + 2] + .003) for k in range(n)]
    def _hoop(at, way, r):
        return collar(at, way, r, STEEL, .007, .03, 18)
    for sx in (-1, 1):
        m = lambda *v: (v[0] * sx, v[1], v[2])
        # Arms: a turned shoulder, upper arm, elbow, forearm, a cuff and a mitt
        body += placed([lathe([(.118, -.02), (.134, -.016), (.138, -.006), (.138, .006), (.130, .012), (.112, .016)], ALU, sides=36)], m(.238, 1.395, -.005), m(1, -.32, .02))
        body += pleats([m(.244, 1.392, -.005), m(.318, 1.365, -.003), m(.362, 1.280, .004)], (.108, .094), 4)
        body += segment(m(.362, 1.284, .004), m(.395, 1.175, .014), .090, .084)
        body += pleats([m(.395, 1.175, .014), m(.425, 1.070, .024), m(.415, .995, .090)], (.080, .073), 5)
        body += segment(m(.415, .997, .088), m(.392, .905, .172), .072, .058)
        body += placed([lathe([(.050, 0), (.064, .002), (.064, .016), (.056, .020), (.056, .034), (.047, .038)], M_ + "#a8371f", sides=28)], m(.392, .905, .172), m(-.023, -.092, .084))
        body += mitt(m(.384, .872, .204), sx)
        # Legs
        body += placed([lathe([(.118, -.018), (.140, -.014), (.143, -.004), (.143, .006), (.134, .012), (.114, .016)], ALU, sides=36)], m(.118, .912, -.008), m(.22, -1, 0))
        body += pleats([m(.120, .905, -.008), m(.138, .850, -.004), m(.150, .775, .004)], (.120, .110), 4)
        body += segment(m(.150, .778, .004), m(.158, .610, .014), .106, .098)
        body += pleats([m(.158, .612, .014), m(.163, .540, .024), m(.165, .455, .014)], (.094, .088), 5)
        body += segment(m(.165, .458, .014), m(.167, .215, -.004), .090, .082)
        body += pleats([m(.167, .217, -.004), m(.168, .180, -.006), m(.169, .140, -.008)], (.078, .076), 2)
        boot = lambda q: np.maximum(smin(smin(bar(q, (.169, .15, -.012), (.169, .08, -.012), .090, .088), bar(q, (.170, .062, -.045), (.173, .054, .115), .076, .070, (1, .9, 1)), .03), ball(q, (.173, .060, .135), (.076, .062, .070)), .03), .018 - q[:, 1])
        p, i = march(boot, (.06, .0, -.16), (.28, .24, .24), .0065)
        p = p * np.array([sx, 1, 1])
        body.append(thing_of("boot", *thin(p, i, 900), WHITE))
        outline = [(.075, -.10), (.045, -.142), (-.045, -.142), (-.075, -.10), (-.072, .0), (-.082, .12), (-.055, .195), (.055, .195), (.082, .12), (.072, .0)]
        from suits_hard import smooth_loop
        loop = [(sx * .171 + a, b) for a, b in smooth_loop(outline, 3)]
        body += [ring(loop, [(-.02, .001), (.004, .001), (.006, .004), (.006, .020), (.002, .024), (-.02, .026)], RUBBER)]
        body += [tube([m(.169 + .092 * math.cos(q), .150, -.012 + .092 * math.sin(q)) for q in [math.tau * k / 24 for k in range(25)]], .006, ALU, sides=8)]
    # The pack's door behind, with handles
    unit = [panel(.36, .46, .010, WHITE, (0, 0, 0), corner=.03, r=.003)] + heads(.36, .46, 0, 0, .005, .02, more=1) + grip(-.12, .12, .005, .10, ORANGE, True) + louvers(.20, .10, .04, -.12, .005, WHITE, 5)
    body += moved(unit, (0, 1.27, -.313), (0, 180, 0))
    moved([t for t in body if t is not shell], (0, lift, 0))
    moved([shell], (0, lift, 0))
    out += [t for t in body if t is not shell]
    # A post behind that holds it up, and a plate for its name
    out += [box((.05, 1.30, .035), (0, .06, -.372), ALU, r=.005, steps=1), box((.26, .05, .05), (0, 1.30, -.350), ALU, r=.005, steps=1), box((.24, .060, .010), (0, .000, .438), DARK, r=.003, steps=1)]
    return {"Body": out}


def mitt(at, sx):
    """Two padded fingers and a thumb."""
    a = Vector(at)
    f = V_ + "#6f7a73"
    tip = lambda dx, dy, dz: a + Vector((dx * sx, dy, dz))
    out = [limb([tip(.004, .012, -.010), a, tip(-.006, -.038, .030), tip(-.010, -.062, .046)], [.046, .050, .050, .040], f, 16, .85)]
    for z, l in ((.018, 1), (-.012, .95)):
        d = Vector((0, z * .45, z))
        out += [limb([tip(-.010, -.050, .040) + d, tip(-.014, -.092 * l, .064) + d, tip(-.026, -.128 * l, .066) + d, tip(-.044, -.146 * l, .058) + d, tip(-.050, -.150 * l, .056) + d], [.023, .023, .021, .017, .006], f, 14)]
    return out + [limb([tip(-.028, -.018, .044), tip(-.046, -.050, .076), tip(-.056, -.082, .084), tip(-.058, -.094, .084)], [.022, .021, .017, .006], f, 14), collar(tip(.002, .010, -.008), (0, .7, -.6), .048, ALU, .012, .06, 24)]


def hard_dome():
    """Its helmet. The origin is the hinge at the back of the collar."""
    r = .172
    curve = [(r * math.cos(math.pi / 2 * k / 28), .19 * math.sin(math.pi / 2 * k / 28)) for k in range(29)]
    curve = [(q[0], q[1] + .035) for q in curve]
    curve[-1] = (0, curve[-1][1])
    whole = lathe([(r, .012)] + curve, WHITE, (0, 0, .165), sides=88, crease=80)
    glass = whole.copy()
    glass.data = whole.data.copy()
    bpy.context.collection.objects.link(glass)
    inside = lambda c: abs(c.x) < .132 and .058 < c.y < .172 and c.z > .165 + .03
    for thing, keep in ((whole, False), (glass, True)):
        grid = bmesh.new()
        grid.from_mesh(thing.data)
        gone = [f for f in grid.faces if inside(_game(thing.matrix_world @ f.calc_center_median())) != keep]
        bmesh.ops.delete(grid, geom=gone, context="FACES")
        grid.to_mesh(thing.data)
        grid.free()
    modify(whole, "SOLIDIFY", thickness=.008, offset=1)
    paint(whole, WHITE)
    paint(glass, "moon_visor")
    lay(glass)
    out = [whole, lathe([(r - .012, 0), (r + .010, 0), (r + .012, .004), (r + .012, .014), (r + .006, .018), (r - .012, .018)], ALU, (0, .0, .165), sides=48), rod(.013, (-.06, .008, -.016), (.06, .008, -.016), STEEL, 12)] + [box((.03, .012, .05), (q * .04, .006, .0), STEEL, r=.003, steps=1) for q in (-1, 1)]
    # A frame round the window, bent to the dome
    rim = ring(dense(list(rounded(.268, .118, .030, steps=5))), [(-.012, -.004), (-.010, .006), (.007, .006), (.012, -.004)], ALU)
    def fit(p):
        x, y = p.x, .114 + p.z
        k = 1 - (x / r) ** 2 - ((max(y, .035) - .035) / .19) ** 2
        return Vector((x * 1.035, y, .165 + r * math.sqrt(max(.03, k)) + p.y + .008))
    bend(rim, fit)
    out += [rim, box((.034, .020, .022), (0, .004, .165 + r + .004), M_ + "#a8371f", r=.004, steps=1)]
    return {"Helmet": out, "Visor": [glass]}


def _game(v): return Vector((v.x, v.z, -v.y))


MODELS = {
    "rack": (rack, [((-.6, 1.6, 2.6), (.0, 1.1, .1), 34), ((-1.6, 1.6, 1.4), (-1.5, 1.3, .1), 34)]),
    "shelf_things": (shelf_things, [((-1.2, 2.5, 1.6), (-1.0, 2.15, .2), 38), ((1.0, 2.5, 1.5), (.9, 2.15, .2), 38)]),
    "hanger": (hanger, [((.1, .1, .6), (0, -.02, 0), 40)]),
    "bench": (lambda: bench(1.55), [((.8, 1.1, 1.5), (0, .3, .25), 38)]),
    "island": (island, [((.9, 1.1, 1.8), (0, .3, 0), 36)]),
    "lockers": (lockers, [((.5, 1.5, 2.4), (0, 1.0, .2), 38)]),
    "locker_door": (locker_door, [((.5, 1.4, 1.6), (.15, .95, 0), 34)]),
    "dust": (dust, [((.7, 1.4, 2.0), (.2, .55, .2), 36)]),
    "brush": (lambda: {"Body": brush(0, -.10, .0, .30)}, []),
    "boot_tray": (boot_tray, [((.4, .8, 1.1), (0, 0, .25), 40)]),
    "scale": (scale, [((.7, 1.5, 1.9), (0, .85, .2), 36)]),
    "toss": (toss, [((.7, 1.3, 2.6), (0, .55, 4.4), 45), ((.6, 1.0, 1.4), (0, .25, .2), 40)]),
    "slate": (slate, [((.3, 1.7, 1.4), (0, 1.67, 0), 40)]),
    "hooks": (hooks, [((.3, 1.7, 1.2), (0, 1.58, 0), 40)]),
    "sign": (sign, [((.0, .3, 4), (0, .2, 0), 40)]),
    "shelf": (shelf, [((.9, 1.6, 2.3), (0, 1.0, 0), 34), ((-1.0, 1.6, -2.3), (0, 1.0, 0), 34)]),
    "shop": (shop, [((.7, 1.7, 2.3), (0, 1.0, .2), 34)]),
    "drying": (drying, [((.6, 1.6, 2.4), (0, 1.0, .2), 34)]),
    "hoist": (hoist, [((-.4, 1.6, 2.2), (-.7, 2.3, 0), 36)]),
    "mat": (mat, [((.4, .8, 1.4), (0, 0, 0), 40)]),
    "clipboard": (clipboard, [((.1, .4, .7), (0, .25, 0), 40)]),
    "hard": (hard, [((.8, 1.5, 2.7), (0, .95, 0), 36), ((-1.6, 1.5, -2.2), (0, .95, 0), 36)]),
    "hard_dome": (hard_dome, [((.35, .3, 1.1), (0, .1, .16), 24)]),
}

if __name__ == "__main__":
    make(MODELS, "moon_suitroom")
