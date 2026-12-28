"""Makes the bedding that was stacks of rounded boxes: mattresses with their seams, covers that hang over
the sides, turned down sheets, pillows and cushions.

    python3 tools/assets/soft_things.py            # writes art/models/soft_things/
    python3 tools/assets/soft_things.py --look     # draws them to out/look/soft_things.jpg

Everything stands on y = 0 and lies along x, with its head toward +X.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seat_things import *

LINEN, ROMAN, GREEN, CRIMSON = "#d9d3c2 r0.95", "#cfc6b0 r0.95", "#24402f r0.95", "#6a161a r0.95"
UNDYED, WOOL, MADDER, BROWN = "#8f836b r1", "#77705f r1", "#6b2a22 r1", "#4d3f33 r1"


def darker(finish, by=.75):
    paint, rest = finish.split(" ", 1)
    return "#" + "".join("%02x" % int(int(paint[i:i + 2], 16) * by) for i in (1, 3, 5)) + " " + rest


def mattress(long, high, wide, ticking):
    out = [pad((long, high, wide), (0, 0, 0), ticking, .01, min(.05, high * .45), cells=3, most=600)]
    for y in (high * .09, high * .91):
        out.append(welt(long - .004, wide - .004, y, darker(ticking), min(.05, high * .45)))
    return out


def over(long, high, wide, start, stop, lift, finish, hang, foot=0.0, seed=0):
    """A sheet laid from x = start to stop, falling over both sides, and over the foot by `foot`."""
    half, r, end = wide / 2, min(.035, high * .4), -long / 2
    x0 = start - (foot + r if foot and start <= end + .001 else 0)
    parts = (max(5, int((stop - x0) / .045)), 30)
    cloth = sheet((stop - x0, wide + 2 * hang), finish, parts=parts)

    def how(p):
        x, across, side = p.x + (x0 + stop) / 2, abs(p.z), 1 if p.z > 0 else -1
        wave = math.sin(x * 17 + seed) * math.sin(x * 7.3 + 1 + seed)
        y, z = high + lift + .004 * math.sin(x * 11 + p.z * 9 + seed), across
        past = across - (half - r)
        if past > 0:
            a = min(past / r, math.pi / 2)
            down = max(0.0, past - r * math.pi / 2)
            y = high + lift - r * (1 - math.cos(a)) - down
            z = half - r + r * math.sin(a) + lift + (.004 + down * (.12 + .2 * wave) if down else 0)
        if foot and x < end + r:
            past = end + r - x
            a = min(past / r, math.pi / 2)
            down = max(0.0, past - r * math.pi / 2)
            x = end + r - r * math.sin(a) - (lift + down * .1 if a else 0)
            y = min(y, high + lift - r * (1 - math.cos(a)) - down)
        return Vector((x, y, z * side))
    bend(cloth, how)
    return cloth


def pillow(w, h, d, at, finish=LINEN, turn=(0, 0, 0)):
    return pad((w, h, d), at, finish, h * .35, h * .45, turn=turn, cells=3, most=450)


def bolster(r, long, at, finish):
    """A round bolster lying across, with a button at each end."""
    out = [lathe([(0, 0), (r * .7, 0), (r, r * .35), (r, long - r * .35), (r * .7, long), (0, long)], finish, at=(at[0], at[1] + r, at[2] - long / 2), turn=(90, 0, 0), sides=20)]
    for end, way in ((-long / 2, -90), (long / 2, 90)):
        out.append(lathe([(0, 0), (r * .22, 0), (r * .15, .012), (0, .015)], darker(finish), at=(at[0], at[1] + r, at[2] + end), turn=(way, 0, 0), sides=10))
    return out


def bedding(long, high, wide, cover, pillows=1, hang=.17, covered=.68, ticking=LINEN, head=LINEN, foot=0.0, turndown=True, seed=0):
    out = mattress(long, high, wide, ticking)
    stop = -long / 2 + long * covered
    out.append(over(long, high, wide, -long / 2, stop, .019, cover, hang, foot, seed))
    if turndown:
        out.append(over(long, high, wide, stop - .1, stop + .08, .03, head, hang * .85, seed=seed + 2))
    for i in range(pillows):
        each = wide / pillows
        out.append(pillow(min(.36, long * .2), min(.11, high * .8), each - .12, (long / 2 - min(.36, long * .2) / 2 - .06, high - .004, (i - (pillows - 1) / 2) * each), head, (0, 5 - 9 * i, 0)))
    return out


def striped(thing, places, half, ground, band):
    """Bands of another cloth round a cushion, cut in where they cross it."""
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    for x in places:
        for edge in (x - half - .004, x - half, x + half, x + half + .004):
            bmesh.ops.bisect_plane(edit, geom=edit.verts[:] + edit.edges[:] + edit.faces[:], plane_co=Vector((edge, 0, 0)), plane_no=Vector((1, 0, 0)))
    edit.to_mesh(thing.data)
    edit.free()
    was, now = (tuple(int(q[i:i + 2], 16) / 255 for i in (1, 3, 5)) for q in (ground.split()[0], band.split()[0]))
    red = [now[i] / max(.01, was[i]) for i in range(3)]

    def how(p, c):
        in_band = any(abs(p[0] - x) <= half + .001 for x in places)
        return (c[0] * red[0] ** 2.2, c[1] * red[1] ** 2.2, c[2] * red[2] ** 2.2) if in_band else (c[0], c[1], c[2])
    tint(thing, how)


def cushion(w, h, d, finish, bands=None):
    out = [pad((w, h, d), (0, 0, 0), finish, h * .3, h * .4, cells=3, most=500)]
    out.append(welt(w - .006, d - .006, h / 2, darker(finish), min(w, d) * .14))
    if bands:
        striped(out[0], (-w * .32, w * .32), .017, finish, bands)
    return out


def couch_seat(long):
    """A dining couch's stuffing, its long side along x, with a runner along the far side."""
    out = mattress(long - .06, .16, 1.27, "#c9b78f r0.95")
    out.append(pad((long - .05, .03, .5), (0, .164, -.38), CRIMSON, .008, .012, cells=3, most=300))
    for z in (-.63, -.13):
        out.append(tube([(-long / 2 + .05, .195, z), (long / 2 - .05, .195, z)], .006, "#a8843a r0.5 m0.5", sides=6))
    return out


def day_couch():
    out = mattress(1.9, .14, .7, "#8c7a56 r1")
    out.append(over(1.9, .14, .7, .12, .88, .019, CRIMSON, .15, seed=3))
    out += bolster(.1, .62, (-.78, .13, 0), "#a08a5e r1")
    return out


def pieces():
    return {"cot": lambda: bedding(1.9, .13, .74, GREEN, hang=.17, covered=.69),
            "brutus_bed": lambda: bedding(1.97, .14, 1.34, "#4d5a66 r1", 2, .15, head=ROMAN, ticking=ROMAN),
            "boy_bed": lambda: bedding(1.72, .14, .72, "#7a6a4a r1", 1, .15, head=ROMAN, ticking=ROMAN, seed=1),
            "caesar_bed": lambda: bedding(1.96, .17, 1.5, CRIMSON, 2, .23, covered=.66, head="#e9e2d2 r0.95", ticking="#e2d8c0 r0.95", foot=.15),
            "camp_bed": lambda: bedding(1.94, .14, .86, "#4a1110 r1", 1, .2, ticking=UNDYED, head=UNDYED, foot=.12, seed=4),
            "camp_cot": lambda: bedding(1.84, .045, .6, WOOL, 1, .05, .63, ticking=UNDYED, head="#7a6a4c r1", turndown=False, seed=5),
            "bedroll": lambda: bedding(1.7, .08, .7, BROWN, 1, .06, .62, ticking=WOOL, head=MADDER, turndown=False, seed=6),
            "mat_roll": lambda: mattress(1.25, .07, .75, WOOL),
            "couch_long": lambda: couch_seat(2.45), "couch_short": lambda: couch_seat(2.3), "day_couch": day_couch,
            "pillow_striped": lambda: cushion(.62, .17, .3, "#d8c9a6 r0.95", CRIMSON),
            "cushion_tan": lambda: cushion(.62, .15, .6, "#5a5138 r1"), "cushion_red": lambda: cushion(.6, .14, .58, MADDER)}


if __name__ == "__main__":
    start()
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    made = {name: make() for name, make in pieces().items() if not asked or any(a in name for a in asked)}
    for name, things in made.items():
        print(name, triangles(things))
    if "--look" in sys.argv or asked:
        sheet_of(made, ROOT / "out/look/soft_things.jpg", columns=4, size=450)
    else:
        pack("art/models/soft_things", made, "Mattresses, covers, pillows and cushions of the beds and couches", "tools/assets/soft_things.py")
