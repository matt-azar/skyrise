#!/usr/bin/env python3
"""Cuts the nave's stone and oak: wall tablets, pedestals, the Stations' frames, the cloth of honor behind the
Virgin, the font and its cover.

  python3 tools/cathedral/nave_stone.py      art/models/cathedral_nave_stone/cathedral_nave_stone.glb

A wall piece has its back at z = 0 and faces +Z. A tablet's origin is the middle of its slab, a frame's its foot.
Sizes of slabs and frames are also in tools/floors/cathedral_nave.py and in nave_tablet.gd and nave_station.gd.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh import *

STONE, MARBLE, OAK, DARK = "cathedral_carved", "cathedral_nave_marble", "cathedral_oak", "cathedral_model_oak"
GILT, BLUE = "cathedral_choir_gilt", "cathedral_choir_blue"
TABLETS = {"keys": (1.34, 1.04), "wide": (1.34, 1.04), "tall": (0.98, 1.16), "small": (0.86, 0.92)}
MOLDING = [(-0.004, 0), (-0.004, .036), (.006, .050), (.018, .054), (.026, .046), (.034, .046), (.044, .068), (.060, .076), (.074, .070), (.080, .056), (.080, 0)]


_PROBE = Mesh().sweep([[0, 0, 0], [1, 0, 0]], [(-1, -1), (1, -1), (1, 1), (-1, 1)], "x").parts["x"][0]
INSIDE_OUT = float(_PROBE[1][0] @ (_PROBE[0][_PROBE[3][0]].mean(0) - [.5, 0, 0])) < 0 # Whether Mesh.sweep turns its sides inward


_Plain = Mesh


class Mesh(_Plain):
    def sweep(self, *a, caps=False, **k):
        """As in mesh.py, and facing outward whichever way that does it."""
        own = _Plain().sweep(*a, caps=caps, **k)
        for material, parts in own.parts.items():
            sides = len(parts) - (2 if caps else 0)
            for i, (p, n, uv, t) in enumerate(parts):
                self.parts.setdefault(material, []).append((p, -n, uv, t[:, ::-1]) if INSIDE_OUT and i < sides else (p, n, uv, t))
        return self


def around(half_w, low, high, z=0.0): # Counterclockwise from the front, so that a molding's side points outward
    return [[-half_w, low, z], [half_w, low, z], [half_w, high, z], [-half_w, high, z]]


def cross(w, h, arm, at=0.64):
    """A Latin cross with flared ends, its foot at the origin."""
    f = arm * 1.55
    y = h * at
    return Polygon([(-f / 2, 0), (f / 2, 0), (arm / 2, arm), (arm / 2, y - arm / 2), (w / 2 - arm, y - arm / 2), (w / 2, y - f / 2), (w / 2, y + f / 2), (w / 2 - arm, y + arm / 2), (arm / 2, y + arm / 2), (arm / 2, h - arm), (f / 2, h), (-f / 2, h),
                    (-arm / 2, h - arm), (-arm / 2, y + arm / 2), (-w / 2 + arm, y + arm / 2), (-w / 2, y + f / 2), (-w / 2, y - f / 2), (-w / 2 + arm, y - arm / 2), (-arm / 2, y - arm / 2), (-arm / 2, arm)])


def raised(m, shape, z, depth, material):
    """Relief with a beveled edge: its face stands back a little from its foot."""
    m.slab(shape, depth, material, z=z + depth / 2, faces="front")
    m.slab(shape.buffer(-0.0035, join_style=2), .003, material, z=z + depth + .0015, faces="front")


def key(turned):
    """Saint Peter's key, upright at the origin, then leaned."""
    from shapely import affinity
    k = unary_union([foil(0, .092, .038, 4, steps=3), rect(-.0085, -.115, .0085, .065), Point(0, .052).buffer(.015, 2), rect(0, -.112, .044, -.070), Point(0, -.055).buffer(.012, 2)])
    k = k.difference(unary_union([Point(0, .092).buffer(.013, 3), rect(.012, -.096, .030, -.086), rect(.026, -.1125, .034, -.104), rect(.026, -.078, .034, -.069)]))
    if turned > 0:
        k = affinity.scale(k, -1, 1, origin=(0, 0))
    return affinity.rotate(k, turned, origin=(0, 0))


def tablet(name):
    w, h = TABLETS[name]
    m = Mesh()
    m.box((w, h, .040), (0, 0, .020), MARBLE)
    m.sweep(around(w / 2, -h / 2, h / 2), MOLDING, STONE, up=(0, 0, 1), closed=True)
    top, half = h / 2 + .080, w / 2 + .080
    # A shelf over it, a gable and what is carved there
    shelf = [(.0, .0), (.0, .078), (-.010, .092), (-.022, .096), (-.034, .110), (-.050, .110), (-.050, .0)] # Up is -side.
    m.sweep([[-half - .02, top - .002, 0], [half + .02, top - .002, 0]], shelf, STONE, up=(0, 0, 1), caps=True)
    rise = .30 if w > 1.2 else .26
    base = top + .046
    span = min(half, .50)
    gable = Polygon([(-span, 0), (span, 0), (0, rise)])
    m.slab(gable, .056, STONE, z=.028, at=(0, base, 0))
    cope = [(-.012, 0), (-.012, .078), (.0, .088), (.018, .088), (.030, .074), (.030, 0)]
    m.sweep([[span + .02, base - .008, 0], [0, base + rise + .008, 0], [-span - .02, base - .008, 0]], cope, STONE, up=(0, 0, 1), caps=True)
    if name == "keys":
        for t in (38, -38):
            m.placed(_relief(key(t), .012), (0, base + .118, .056 + (.004 if t < 0 else 0)))
    else:
        m.placed(_relief(cross(.105, .155, .020), .012), (0, base + .030, .056))
    # Two brackets under it
    bracket = Polygon([(0, 0), (.072, 0), (.070, -.030), (.052, -.050), (.040, -.085), (.026, -.105), (0, -.115)])
    for s in (-1, 1):
        m.slab(bracket, .10, STONE, at=(s * (w / 2 - .14), -h / 2 - .078, 0), basis=turn(y=-90))
    return m


def _relief(shape, depth):
    m = Mesh()
    raised(m, shape, 0, depth, GILT)
    return m


STATION = {"half": .245, "spring": .80, "top": 1.03, "opening": (.40, .467, .275)} # Width and height of the picture, and its foot


def station():
    """An oak frame with a gable, for one of the Stations of the Cross."""
    S = STATION
    m = Mesh()
    w, h, y = S["opening"]
    body = Polygon([(-S["half"], .03), (S["half"], .03), (S["half"], S["spring"]), (0, S["top"]), (-S["half"], S["spring"])])
    m.slab(body.difference(rect(-w / 2, y, w / 2, y + h)), .034, OAK, z=.017)
    m.box((w + .02, h + .02, .006), (0, y + h / 2, .004), OAK)
    m.sweep(around(w / 2, y, y + h, .012), [(0, 0), (0, .010), (.005, .018), (.012, .022), (.018, .022), (.022, .034), (.030, .036), (.034, .030), (.034, .020)], OAK, up=(0, 0, 1), closed=True)
    m.sweep(around(w / 2, y, y + h, .012), [(-.004, -.002), (-.004, .006), (.001, .010), (.001, -.002)], GILT, up=(0, 0, 1), closed=True)
    cope = [(-.010, 0), (-.010, .044), (0, .056), (.014, .060), (.022, .050), (.022, 0)]
    m.sweep([[S["half"] + .012, S["spring"] - .010, 0], [0, S["top"] + .002, 0], [-S["half"] - .012, S["spring"] - .010, 0]], cope, OAK, up=(0, 0, 1), caps=True)
    for s in (-1, 1): # Slim posts at the sides
        m.lathe([(.013, 0), (.013, .05), (.009, .06), (.009, .74), (.013, .75), (.013, .775), (0, .79)], (s * (S["half"] - .016), .03, .036), OAK, 8)
    foot = [(.030, 0), (.030, .052), (.018, .062), (.004, .062), (-.006, .050), (-.012, .044), (-.012, 0)]
    m.sweep([[-S["half"] - .012, .03, 0], [S["half"] + .012, .03, 0]], foot, OAK, up=(0, 0, 1), caps=True)
    m.placed(_relief(cross(.105, .160, .022), .014), (0, S["top"] + .012, .016))
    m.slab(Point(0, .855).buffer(.062, 10), .008, OAK, z=.038)
    m.sweep([[.062 * math.cos(q), .855 + .062 * math.sin(q), .034] for q in np.linspace(0, 2 * math.pi, 25)[:-1]], [(-.004, 0), (-.004, .010), (.004, .010), (.004, 0)], GILT, up=(0, 0, 1), closed=True)
    return m


def pedestal(w, d, h):
    """A molded block to stand a figure on, its foot at the origin."""
    m = Mesh()
    k = w / math.sqrt(2)
    line = [(1.0 + .10, 0), (1.0 + .10, .09), (1.0 + .06, .105), (1.0 + .055, .125), (1.0, .150), (1.0, h - .155), (1.03, h - .135), (1.03, h - .120), (1.05, h - .105), (1.11, h - .070), (1.13, h - .062), (1.13, h - .012), (1.115, h), (0, h)]
    grow = lambda r: 1 + (r - 1) * .55 if r > 0 else 0
    m.lathe([(k * grow(r), y) for r, y in line], (0, 0, 0), STONE, 4, turned=45, scale=(1, 1, d / w))
    for s in (90, -90): # A molding on each side. The front is left plain for words.
        across = w if s == 0 else d
        out = d / 2 if s == 0 else w / 2
        a = across / 2 - .085
        if a < .06 or h < .5:
            continue
        spring = h - .155 - .06 - a * 1.05
        path = around(a, .205, h - .21) if spring < .25 else [[a, .20, 0], *[[x, y, 0] for x, y in arch(a, a * 1.05, (0, spring), 6)], [-a, .20, 0]]
        own = Mesh().sweep(path, [(-.012, 0), (-.006, .012), (.006, .012), (.012, 0)], STONE, up=(0, 0, 1), closed=True)
        m.placed(own, turn(y=s) @ np.array([0, 0, out]), turn(y=s))
    return m


def star(r):
    return Polygon([((r if i % 2 == 0 else r * .42) * math.sin(math.pi * i / 5), (r if i % 2 == 0 else r * .42) * math.cos(math.pi * i / 5)) for i in range(10)])


def honor():
    """The blue cloth of honor behind the Virgin, with twelve stars, in a gilded molding. 1.16 wide, 1.46 high, foot at y = 0."""
    m = Mesh()
    w, h = 1.10, 1.44
    m.box((w, h, .014), (0, h / 2 + .02, .008), BLUE)
    m.sweep(around(w / 2, .02, h + .02), [(-.004, 0), (-.004, .020), (.008, .034), (.018, .034), (.026, .046), (.040, .044), (.046, .030), (.046, 0)], OAK, up=(0, 0, 1), closed=True)
    m.sweep(around(w / 2, .02, h + .02), [(-.020, .012), (-.020, .020), (-.004, .026), (-.004, .012)], GILT, up=(0, 0, 1), closed=True)
    for i in range(12): # In a ring behind her head
        a = 2 * math.pi * i / 12
        m.placed(_relief(star(.030), .005), (.36 * math.sin(a), 1.075 + .36 * math.cos(a) * .86, .015))
    return m


# --- The font ---------------------------------------------------------------------------------------

F = 1 / math.cos(math.pi / 8)


def font():
    """An eight-sided bowl with a sunk quatrefoil on each side, on a stem with shafts. It stands on the step, whose top is y = 0."""
    m = Mesh()
    eight = lambda line: m.lathe([(r * F, y) for r, y in line], (0, 0, 0), STONE, 8, turned=22.5)
    eight([(.46, 0), (.46, .06), (.43, .075), (.43, .10), (.38, .13), (.36, .15), (.27, .17)])
    eight([(.22, .16), (.22, .50)])
    eight([(.24, .49), (.27, .51), (.27, .53), (.30, .55), (.38, .60), (.45, .625), (.47, .635), (.47, .655)])
    eight([(.445, .655), (.445, .925)])
    eight([(.445, .915), (.47, .925), (.475, .94), (.495, .955), (.50, .965), (.50, .992), (.49, 1.0), (.372, 1.0)])
    m.lathe([(.372, 1.0), (.355, .985), (.345, .86), (.25, .80), (0, .79)], (0, 0, 0), "cathedral_lead", 20) # The basin, lined with lead
    for i in range(8):
        own = Mesh()
        x = .445 * math.tan(math.pi / 8)
        sheet = rect(-x, .655, x, .925).difference(foil(0, .79, .118, 4, math.pi / 4, 3))
        own.slab(sheet, .028, STONE, z=.459, faces="front")
        own.sweep([[q[0], q[1], .472] for q in np.array(orient(foil(0, .79, .118, 4, math.pi / 4, 3)).exterior.coords)[:-1]][::1], [(-.006, 0), (-.003, .007), (.005, .007), (.009, 0)], STONE, up=(0, 0, 1), closed=True)
        m.placed(own, (0, 0, 0), turn(y=45 * i))
        # A shaft at each corner of the stem
        a = math.radians(22.5 + 45 * i)
        m.lathe([(.040, .155), (.040, .185), (.026, .205), (.026, .455), (.034, .462), (.030, .470), (.042, .500), (.050, .520)], (.255 * math.sin(a), 0, .255 * math.cos(a)), STONE, 6)
    return m


def cover():
    """The oak cover, an open spire like a church's, with leaves up its edges and a cross on top. Its underside is y = 0, its ring 1.40."""
    m = Mesh()
    eight = lambda line, mat=OAK_L: m.lathe([(r * F, y) for r, y in line], (0, 0, 0), mat, 8, turned=22.5)
    eight([(0, 0), (.505, 0), (.52, .012), (.52, .035), (.50, .050), (.47, .058), (.455, .075), (.44, .080)])
    eight([(.42, .075), (.42, .30)])
    eight([(.42, .295), (.445, .305), (.455, .325), (.47, .330), (.47, .350), (.44, .365), (.40, .372), (.34, .378)])
    for i in range(8): # An arcade of pointed arches round the lower part, with blue behind it
        own = Mesh()
        x = .44 * math.tan(math.pi / 8)
        holes = unary_union([opening(.070, .185, .085, .10, s * .086, 5) for s in (-1, 1)])
        own.slab(rect(-x, .078, x, .30).difference(holes), .022, OAK_L, z=.431, faces="front")
        own.slab(rect(-x + .02, .09, x - .02, .28), .001, "cathedral_cobalt_loose", z=.4215, faces="front")
        m.placed(own, (0, 0, 0), turn(y=45 * i))
        a = math.radians(22.5 + 45 * i)
        m.lathe([(.022, .05), (.022, .33), (.027, .34), (.027, .36), (.018, .375), (.0, .47)], (.462 * F * math.sin(a), 0, .462 * F * math.cos(a)), OAK_L, 4)
    # The spire
    base, top = .372, 1.16
    r = lambda y: .34 * (1 - (y - base) / (top - base)) ** 1.12 + .030
    ys = np.linspace(base, top, 7)
    eight([(r(y), y) for y in ys])
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        way = np.array([math.sin(a), 0, math.cos(a)])
        m.tube([way * (r(y) * F + .002) + [0, y, 0] for y in ys], .011, OAK_L, 4)
        for y in (.47, .62, .77, .92, 1.05): # A curled leaf
            p = way * (r(y) * F + .008) + [0, y, 0]
            k = .55 + .45 * (1 - (y - base) / (top - base))
            leaf = np.array([[0, 0, 0], *[way * o + [0, u, 0] for o, u in ((.020, .010), (.040, .030), (.046, .052), (.034, .064), (.022, .054))]]) * k
            m.tube(p + leaf, np.array([.010, .013, .015, .013, .010, .004]) * k, OAK_L, 4)
    m.lathe([(.030, 1.15), (.055, 1.165), (.055, 1.18), (.028, 1.195), (.018, 1.21), (0, 1.215)], (0, 0, 0), GILT, 10)
    x = cross(.115, .165, .020)
    m.slab(x, .014, GILT, at=(0, 1.205, 0))
    m.sweep([[.022 * math.cos(q), 1.378 + .022 * math.sin(q), 0] for q in np.linspace(0, 2 * math.pi, 13)[:-1]], [(-.004, -.004), (-.004, .004), (.004, .004), (.004, -.004)], "cathedral_iron", up=(0, 0, 1), closed=True)
    return m


OAK_L = "cathedral_oak_loose"

if __name__ == "__main__":
    made = {**{"tablet_" + n: tablet(n) for n in TABLETS}, "station": station(), "honor": honor(), "pedestal_wide": pedestal(.74, .60, .64), "pedestal_slim": pedestal(.50, .46, .92), "font": font(), "cover": cover()}
    for n, q in made.items():
        print(n, q.triangles())
    write("cathedral_nave_stone", made, bake=3, folder="cathedral_nave_stone")
