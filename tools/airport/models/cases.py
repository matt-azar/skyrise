"""The suitcases, one for each entry in data/airport/cases.json, each as a tray and a lid.

  python tools/airport/models/cases.py [picture]

A tray stands on its own origin with its handle toward +Z. A lid's origin is its hinge.
"""
import json

from shared import *

CASES = json.loads((ROOT / "data/airport/cases.json").read_text())
SHELL = {"hard": "r0.35", "leather": "airport_grain", "trunk": "airport_grain", "box": "airport_card"}
BRASS = "#a98a4f r0.4 m0.55"


def cover(thing, look, tone):
    if look == "hard":
        return paint(thing, f"{tone} r0.35")
    return on(thing, SHELL[look], tone)


def ring(w, d, r, y, inset, z=0):
    r = max(r - inset, .004)
    return [(x, y, z + q) for x, q in rounded(w - 2 * inset, d - 2 * inset, r, steps=3)]


def half(size, tall, corner, edge, wall, look, tone, lining, over, z):
    """A tray with rounded corners and a lining, or the same upside down for a lid."""
    w, _, d = size
    up = (lambda y: tall - y) if over else (lambda y: y)
    rows = [ring(w, d, corner, up(tall), wall * .6, z), ring(w, d, corner, up(tall - .0008), .0012, z), ring(w, d, corner, up(tall - .004), 0, z), ring(w, d, corner, up(edge), 0, z)]
    for i in range(1, 4):
        a = math.pi / 2 * i / 3
        rows.append(ring(w, d, corner, up(edge * (1 - math.sin(a))), edge * (1 - math.cos(a)), z))
    out = [cover(grid(rows, "#ffffff", closed=True, crease=50), look, tone)]
    # The flat of its face, on the last ring.
    flat = kit.bpy.data.meshes.new("face")
    flat.from_pydata([game(*p) for p in rows[-1]], [], [tuple(range(len(rows[-1])))])
    out.append(cover(sharpen(kit._add("face", flat, "#ffffff"), 40), look, tone))
    inner = [ring(w, d, corner, up(tall), wall * .6, z), ring(w, d, corner, up(tall - .002), wall, z), ring(w, d, corner, up(wall + .012), wall, z), ring(w, d, corner, up(wall + .003), wall + .009, z)]
    cloth = grid(inner, "#ffffff", closed=True, crease=60)
    floor = kit.bpy.data.meshes.new("floor")
    floor.from_pydata([game(*p) for p in inner[-1]], [], [tuple(range(len(inner[-1])))])
    floor = kit._add("floor", floor, "#ffffff")
    for one in (out[1], cloth, floor):
        turn_to(one, (0, up(tall / 2), z), one is out[1])
    out += [on(cloth, "airport_cloth", lining), on(floor, "airport_cloth", lining)]
    return out


def turn_to(thing, at, away):
    """Makes every face look at a place, or away from it."""
    grid_ = kit.bmesh.new()
    grid_.from_mesh(thing.data)
    to = game(*at)
    wrong = [f for f in grid_.faces if ((to - f.calc_center_median()).dot(f.normal) > 0) == away]
    kit.bmesh.ops.reverse_faces(grid_, faces=wrong)
    grid_.to_mesh(thing.data)
    grid_.free()


def handle(y, front, tone, metal):
    """A stitched leather grip on two rings."""
    rows = []
    for i in range(13):
        t = i / 12
        x = -.074 + .148 * t
        out = front + .012 + .036 * math.sin(math.pi * min(1, max(0, (t * 1.1 - .05)))) ** .45
        fat = .0055 + .0045 * math.sin(math.pi * t) ** .6
        way = math.pi / 2 * (1 - 2 * t) * abs(1 - 2 * t) ** 2
        rows.append([(x - math.sin(way) * fat * math.cos(a) * .9, y + math.sin(a) * fat * 1.15, out + math.cos(way) * math.cos(a) * fat) for a in [math.tau * k / 8 for k in range(8)]])
    out = [on(grid(rows, "#ffffff", closed=True, crease=80), "airport_grain", tone)]
    for side in (-1, 1):
        x = side * .075
        out.append(box((.030, .030, .005), (x, y - .015, front + .0015), metal, r=.002, steps=1))
        out.append(tube([(x - .008, y, front + .004), (x - .008, y, front + .015), (x + .008, y, front + .015), (x + .008, y, front + .004)], .0022, metal, sides=5))
    return out


def tag(y, front):
    """A paper tag with a string through its hole."""
    card = cut_out([(-.024, 0), (.024, 0), (.024, .074), (.012, .088), (-.012, .088), (-.024, .074)], .0012, "#ece6d2 r0.8", at=(.108, y - .118, front + .034), turn=(-12, 14, 6), holes=[circle(.0045, 0, .078, sides=8)])
    red = box((.036, .004, .0016), (.106, y - .085, front + .028), "#a8443a r0.8", turn=(-12, 14, 6))
    string = tube([(.068, y - .008, front + .044), (.082, y - .024, front + .052), (.094, y - .037, front + .029)], .0011, "#cfc4a4 r0.8", sides=4, smooth=2)
    return [on(one, "airport_cloth", tone) for one, tone in ((card, "#ece6d2"), (red, "#a8443a"), (string, "#cfc4a4"))]


def latch(x, split, front, metal, lid):
    """A catch: its keeper on the lid, its box and lever on the tray."""
    if lid:
        return [box((.034, .024, .006), (x, .002, front + .001), metal, r=.002, steps=1), box((.020, .008, .010), (x, .000, front + .002), metal, r=.002, steps=1)]
    return [box((.046, .040, .006), (x, split - .044, front + .001), metal, r=.002, steps=1), box((.026, .030, .010), (x, split - .034, front + .003), metal, r=.003, steps=1),
            lathe([(0, 0), (.005, 0), (.005, .003), (0, .004)], "#3a3530 r0.4 m0.55", at=(x, split - .036, front + .006), turn=(90, 0, 0), sides=8)]


def corner_cap(x, y, z, sx, sz, r, tone, metal, up):
    """A cap stitched or riveted over a corner. `up` is 1 for a tray's, which points down."""
    size = .056
    cap = box((size, size * .8, size), (x - sx * (size / 2 - .0025), y - (.0025 if up > 0 else size * .8 - .0025), z - sz * (size / 2 - .0025)), "#ffffff", r=r, steps=2)
    finish = [on(cap, "airport_grain", tone)] if metal is None else [paint(cap, metal)]
    return finish


def build(name, about):
    look, size, tone, trim = about["look"], about["size"], about["color"].split()[0], about["trim"]
    metal = ALUMINUM if trim == "airport_aluminum" else trim.split()[0] + " r0.4 m0.55" if " m" in trim else BRASS
    w, h, d = size
    tall = h / 2
    corner, edge, wall = {"hard": (.045, .022, .012), "leather": (.022, .012, .012), "trunk": (.012, .007, .014), "box": (.004, .002, .006)}[look]
    tray = half(size, tall, corner, edge, wall, look, tone, about["lining"].split()[0], False, 0)
    lid = half(size, tall, corner, edge, wall, look, tone, about["lining"].split()[0], True, d / 2)
    front, y = d / 2, h * .4
    strip = lambda up, z, at, fat, finish: tube([(x, at, z + q) for x, q in rounded(w + .001, d + .001, corner, steps=3)] + [(w / 2, at, z + d / 2 - corner)], fat, finish, sides=5, caps=False)
    if look == "hard":
        # A band around the split, and ridges pressed out of both faces.
        tray.append(strip(1, 0, tall - .005, .0042, metal))
        lid.append(strip(1, d / 2, .005, .0042, metal))
        for i in range(7):
            z = (i - 3) * d * .115
            lid.append(cover(cut_out(rounded(w * .84, .017, .0083, steps=2), .005, "#ffffff", at=(0, tall + .0005, d / 2 + z), turn=(90, 0, 0), r=.0018), look, tone))
            tray.append(cover(cut_out(rounded(w * .84, .017, .0083, steps=2), .003, "#ffffff", at=(0, .0008, z), turn=(90, 0, 0), r=.001), look, tone))
    elif look == "leather":
        dark = trim.split()[0] if " m" not in trim else tone
        welt = lambda z, at: on(strip(1, z, at, .0030, "#ffffff"), "airport_grain", dark)
        tray += [welt(0, tall - .004), welt(0, .010)]
        lid += [welt(d / 2, .004), welt(d / 2, tall - .010)]
        for sx in (-1, 1):
            for sz in (-1, 1):
                capped = metal if " m" in trim else None
                tray += corner_cap(sx * w / 2, 0, sz * d / 2, sx, sz, .013, dark, capped, 1)
                lid += corner_cap(sx * w / 2, tall, d / 2 + sz * d / 2, sx, sz, .013, dark, capped, -1)
    elif look == "trunk":
        for part_, z, base in ((tray, 0, 0), (lid, d / 2, 0)):
            over = part_ is lid
            for sx in (-1, 1):
                for sz in (-1, 1):
                    part_ += corner_cap(sx * w / 2, tall if over else 0, z + sz * d / 2, sx, sz, .010, None, metal, -1 if over else 1)
            part_.append(strip(1, z, .006 if over else tall - .006, .0050, metal))
            for x in (-w * .3, 0, w * .3): # Slats with rivets.
                y0 = tall if over else 0
                slat = panel((.040, .010, d - .02), (x, y0 - (.002 if over else .008), z), "airport_grain", "#7c5a36", r=.003)
                part_.append(slat)
                for k in (-1, 0, 1):
                    if over:
                        part_.append(lathe([(0, .004), (.004, .003), (.006, 0)], metal, at=(x, tall + .008, z + k * d * .38), sides=8))
    if look != "box":
        tray += handle(y, front, "#241d19" if look != "trunk" else "#3a2618", metal)
        tray += tag(y, front)
        for x in (-w * .32, w * .32):
            tray += latch(x, tall, front, metal, False)
            lid += latch(x, tall, front + d / 2, metal, True)
        for sx in (-1, 1): # Hinges behind.
            lid.append(tube([(sx * w * .3 - .025, 0, -.002), (sx * w * .3 + .025, 0, -.002)], .004, metal, sides=6))
        for sx in (-1, 1): # Feet on the back, for standing it up.
            for x in (-1, 1):
                tray.append(lathe([(0, .006), (.006, .005), (.008, 0)], metal, at=(x * w * .42, tall * .5 + (.02 if sx > 0 else -.02), -d / 2), turn=(-90, 0, 0), sides=8))
    else:
        tape, z = "#a87d46 r0.35", d / 2
        lid.append(box((w + .001, .0012, .052), (0, tall - .0004, z), tape))
        for sx in (-1, 1):
            lid.append(box((.0012, .07, .052), (sx * w / 2, tall - .07, z), tape))
            lid.append(box((.0014, .0016, d - .01), (sx * .0011, tall + .0002, z), "#5f452a r0.9"))
        lid.append(box((.13, .0012, .085), (.13, tall + .0001, z + .10), "#ece6d2 r0.8"))
        for i, wide in enumerate((.10, .10, .07)):
            lid.append(box((wide, .0008, .003), (.13 - (.10 - wide) / 2, tall + .0010, z + .08 + i * .016), "#3a3d40 r0.8"))
        for sx in (-1, 1): # A place for the fingers at each end.
            hole = cut_out(rounded(.09, .028, .013, steps=3), .002, "#3a2a1a r0.95", at=(sx * (w / 2 + .0002), tall * .62, 0), turn=(0, 90, 0))
            tray.append(hole)
    return tray, lid


start()
nodes = {}
sample = {"look": "trunk", "size": [.7, .28, .46], "color": "#ffffff", "trim": BRASS, "lining": "#7a4a42"}
shown = []
for i, (name, about) in enumerate([*CASES.items(), ("sample", sample)]):
    tray, lid = build(name, about)
    shade(tray, reach=.05, strength=.5, rays=8)
    shade(lid, reach=.05, strength=.5, rays=8)
    tray, lid = join(tray), join(lid)
    for one in (tray, lid): # Its own origin first, so that it can be moved for the picture.
        one.data.transform(one.matrix_world)
        one.matrix_world = Matrix.Identity(4)
    lift = Matrix.Translation(game(0, about["size"][1] / 2, -about["size"][2] / 2)) @ turned(-105 if i in (2, 5) else 0, 0, 0)
    place = Matrix.Translation(game((i % 5 - 2) * .95, 0, (i // 5) * .9))
    tray.matrix_world, lid.matrix_world = place, place @ lift
    shown += [tray, lid]
    nodes[name + "_tray"], nodes[name + "_lid"] = [tray], [lid]
if sys.argv[1:]:
    seen(sys.argv[1], at=(0, 2.0, 3.3), to=(0, .05, .5), size=(1400, 760), zoom=36)
for thing in shown:
    thing.matrix_world = Matrix.Identity(4)
export("art/models/airport_cases/cases.glb", nodes)
