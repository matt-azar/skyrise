"""Hardware for the machines of the control room and the observatory: panels, switches, tubes, handles, papers.

Everything here is built around the origin with its face toward +Z, x to the right and y up, and is a list
of things. `put` moves a list to its place. Colors sit on the base's own finishes (moon_enamel, moon_metal,
moon_vinyl), and words and lights come from the two sheets of control_sheet.py.
"""
import json
import struct
import sys
from functools import lru_cache
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[2] / "blender"), str(Path(__file__).resolve().parent)]
from kit import *
import kit
import numpy as np
import control_sheet as sheet

W, PALE, SAGE, SAGE_D = "moon_enamel #dfe2dc", "moon_enamel #e9ebe5", "moon_enamel #8fa392", "moon_enamel #4f6256"
ORANGE, CHAR, BLACK, DEEP = "moon_enamel #d2571e", "moon_enamel #2a2d2e", "moon_enamel #151718", "moon_enamel #08090a"
AL, STEEL, BRASS, DULL = "moon_metal #c4c9cb", "moon_metal #8b9194", "moon_metal #b8955a", "moon_metal #6f7577"
VINYL, VINYL_D, RUBBER = "moon_vinyl #c4521f", "moon_vinyl #2b3230", "moon_vinyl #1b1e1e"
WALNUT, OAK = "school_veneer #7a5238", "school_veneer #c09a6a"
FOLDER = "art/models/moon_control/"


def put(things, at=(0, 0, 0), turn=(0, 0, 0)):
    move = Matrix.Translation(game(*at)) @ turned(*turn)
    for thing in things:
        thing.matrix_world = move @ thing.matrix_world
    return things


def again(things):
    """A copy of things already made, which is much quicker than making them."""
    made = []
    for thing in things:
        one = thing.copy()
        one.data = thing.data.copy()
        bpy.context.collection.objects.link(one)
        made.append(one)
    return made


_kept = {}


def once(make):
    """Makes a part the first time and copies it afterwards. The first is kept apart, unused."""
    def get(*a, **k):
        key = (make.__name__, a, tuple(sorted(k.items())))
        if key not in _kept or not all(name in bpy.data.objects for name in _kept[key]):
            things = make(*a, **k)
            for thing in things:
                thing.name = "kept_" + make.__name__
                thing.hide_render = True
            _kept[key] = [t.name for t in things]
        copies = again([bpy.data.objects[n] for n in _kept[key]])
        for one in copies:
            one.hide_render = False
        return copies
    return get


def begin():
    start()
    _kept.clear()


# --- From the sheets

def quad(place, w, h, at=(0, 0, 0), turn=(0, 0, 0), material=""):
    mesh = bpy.data.meshes.new("quad")
    mesh.from_pydata([(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)], [], [(0, 1, 2, 3)])
    l, t, r, b = place
    layer = mesh.uv_layers.new(name="UVMap")
    for dot, uv in zip(layer.data, ((l, 1 - b), (r, 1 - b), (r, 1 - t), (l, 1 - t))):
        dot.uv = uv
    return kit._add("quad", mesh, material or "moon_control_" + sheet.main, at, turn)


def disc(place, r, at=(0, 0, 0), turn=(0, 0, 0), bulge=0.0, sides=28, material=""):
    """A round piece of a sheet, which may bulge toward the eye like a picture tube."""
    rings = 5 if bulge else 1
    dots, uvs = [(0, -bulge, 0)], [(.5, .5)]
    for k in range(1, rings + 1):
        f = k / rings
        for i in range(sides):
            a = math.tau * i / sides
            dots.append((math.cos(a) * r * f, -bulge * (1 - f * f), math.sin(a) * r * f))
            uvs.append((.5 + .5 * math.cos(a) * f, .5 + .5 * math.sin(a) * f))
    faces = [(0, 1 + i, 1 + (i + 1) % sides) for i in range(sides)]
    for k in range(rings - 1):
        for i in range(sides):
            a, b = 1 + k * sides + i, 1 + k * sides + (i + 1) % sides
            faces.append((a, a + sides, b + sides, b))
    mesh = bpy.data.meshes.new("disc")
    mesh.from_pydata(dots, [], faces)
    l, t, rr, b = place
    layer = mesh.uv_layers.new(name="UVMap")
    for corner, dot in zip(mesh.loops, layer.data):
        u, v = uvs[corner.vertex_index]
        dot.uv = (l + (rr - l) * u, 1 - b + (b - t) * v)
    return kit._add("disc", mesh, material or "moon_control_" + sheet.main, at, turn)


def words(kind, text, w, h, at=(0, 0, .0006), dots=1.0, turn=(0, 0, 0)):
    return [quad(sheet.rect(kind, text, w, h, dots=dots), w, h, at, turn)]


def label(text, h=.0075, at=(0, 0, .0006), kind="label", w=None, turn=(0, 0, 0)):
    """An engraved label as wide as its words."""
    return words(kind, text, w or (len(text.split(":")[-1]) * h * (.56 if kind != "tape" else .8) + h * 1.1), h, at, turn=turn)


def paper(kind, text, w, h, at=(0, 0, 0), turn=(0, 0, 0), dots=1.0):
    """A sheet lying down, its foot toward +Z."""
    return put([quad(sheet.rect(kind, text, w, h, "paper", dots), w, h, material="moon_control_paper")], at, (turn[0] - 90, turn[1], turn[2]) if turn[0] or not turn[1] else (-90, 0, 0)) if not turn[1] else \
        put(put([quad(sheet.rect(kind, text, w, h, "paper", dots), w, h, material="moon_control_paper")], (0, 0, 0), (-90, 0, 0)), at, turn)


def upright(kind, text, w, h, at=(0, 0, 0), turn=(0, 0, 0), dots=1.0):
    return put([quad(sheet.rect(kind, text, w, h, "paper", dots), w, h, material="moon_control_paper")], at, turn)


# --- Fasteners and fittings

@once
def screw(r=.0038):
    return [lathe([(r, 0), (r * .85, r * .45), (0, r * .6)], AL, turn=(90, 0, 0), sides=7), box((r * 1.5, r * .24, r * .1), (0, -r * .12, r * .57), DEEP)]


def screws(w, h, at=(0, 0, 0), r=.0038, inset=.009, more=0):
    """One in each corner of a plate, and `more` along each long side."""
    made = []
    spots = [(sx * (w / 2 - inset), sy * (h / 2 - inset)) for sx in (-1, 1) for sy in (-1, 1)]
    for i in range(more):
        x = (w - 2 * inset) * ((i + 1) / (more + 1) - .5)
        spots += [(x, sy * (h / 2 - inset)) for sy in (-1, 1)]
    for n, (x, y) in enumerate(spots):
        made += put(screw(r), (at[0] + x, at[1] + y, at[2]), (0, 0, 40 * n % 90 - 45))
    return made


def panel(w, h, color=SAGE_D, thick=.005, r=.008, screwed=True, at=(0, 0, 0), more=0):
    """A module's front plate."""
    made = [cut_out(rounded(w, h, r, steps=3), thick, color, (0, 0, thick / 2), r=min(.0014, thick / 3))]
    if screwed:
        made += screws(w, h, (0, 0, thick), more=more)
    return put(made, at)


@once
def handle(w=.16, out=.035, r=.005, color=AL):
    """A bent bar on two bosses."""
    k = out * .5
    bar = tube([(-w / 2, 0, 0), (-w / 2, 0, out - k * .5), (-w / 2 + k, 0, out), (w / 2 - k, 0, out), (w / 2, 0, out - k * .5), (w / 2, 0, 0)], r, color, sides=6, smooth=2)
    return [bar, *[lathe([(r * 2.1, 0), (r * 1.9, r * .9), (r, r * 1.2)], color, (x, 0, 0), (90, 0, 0), 8) for x in (-w / 2, w / 2)]]


@once
def latch(color=AL):
    """A quarter-turn latch with a wing."""
    return [lathe([(.013, 0), (.013, .003), (.011, .005), (0, .005)], color, turn=(90, 0, 0), sides=16), box((.024, .005, .012), (0, -.0025, .010), color, .0015, steps=1)]


@once
def hinge(tall=.06, color=STEEL):
    return [tube([(0, -tall / 2, .004), (0, tall / 2, .004)], .0045, color, sides=8), box((.028, tall * .94, .002), (0, -tall * .47, .001), color)]


@once
def louvers(w, h, rows, color=SAGE):
    """Slots pressed out of a steel sheet, dark behind."""
    made = [box((w, h, .001), (0, -h / 2, 0), DEEP)]
    step = h / rows
    for i in range(rows):
        y = -h / 2 + step * (i + .5)
        made.append(cut_out([(0, -step * .5), (.011, -step * .06), (.009, step * .02), (0, step * .36)], w, color, (0, y, .001), (0, -90, 0)))
    return made


@once
def foot(r=.022, h=.05):
    """A leveling foot, standing on the ground."""
    return [lathe([(0, 0), (r, 0), (r, .006), (r * .55, .014), (r * .3, .016), (r * .3, h)], STEEL, sides=16), lathe([(r * .62, h * .62), (r * .62, h * .8)], AL, sides=6, crease=20)]


@once
def grommet(r=.018):
    return [lathe([(r, 0), (r * 1.05, .003), (r * .8, .006), (r * .55, .003), (0, .002)], RUBBER, turn=(90, 0, 0), sides=16)]


def cable(path, r=.005, color=RUBBER, smooth=5, sides=8):
    return [tube(path, r, color, sides=sides, smooth=smooth)]


@once
def plug(r=.012, long=.04):
    """A round connector with a knurled collar."""
    grip = [(r * (1 if i % 2 else .9) * math.cos(math.tau * i / 20), r * (1 if i % 2 else .9) * math.sin(math.tau * i / 20)) for i in range(20)]
    return [lathe([(r * 1.35, 0), (r * 1.35, .003), (r, .004), (r, .008)], STEEL, turn=(90, 0, 0), sides=16), cut_out(grip, long * .4, AL, (0, 0, .008 + long * .2)), lathe([(r * .8, long * .5), (r * .7, long), (r * .4, long * 1.1), (0, long * 1.1)], STEEL, turn=(90, 0, 0), sides=14)]


# --- Controls

@once
def toggle(on=False, color=AL):
    """A bat switch in a hexagonal nut."""
    return [lathe([(.0075, 0), (.0075, .003)], AL, turn=(90, 0, 0), sides=6, crease=20), lathe([(.0055, .003), (.005, .007), (.003, .008)], STEEL, turn=(90, 0, 0), sides=12),
            *put([lathe([(.0021, 0), (.0024, .010), (.0036, .021), (.003, .0245), (0, .0252)], color, turn=(90, 0, 0), sides=10)], (0, 0, .005), (-22 if on else 22, 0, 0))]


@once
def guard(color=ORANGE):
    """The hinged cover over a switch, closed."""
    side = [(0, -.014), (.022, -.010), (.026, -.002), (.024, .012), (0, .016)]
    return [*[cut_out(side, .0018, color, (x, 0, 0), (0, -90, 0)) for x in (-.0105, .0105)], box((.0228, .0225, .0018), (0, -.012, .0235), color, .0006, (-4, 0, 0), 1), box((.0228, .002, .018), (0, .0125, .012), color), tube([(-.013, .0145, .004), (.013, .0145, .004)], .0022, STEEL, sides=6)]


@once
def button(kind, w=.024, h=.018):
    """A lit push button: a letter for its color, 1 when lit, and its words."""
    return [box((w + .005, h + .005, .005), (0, -h / 2 - .0025, .0025), BLACK), box((w, h, .004), (0, -h / 2, .006), "moon_enamel #b9b6a6"), quad(sheet.rect("button", kind, w, h, dots=.8), w - .0012, h - .0012, (0, 0, .00865))]


def buttons(rows, w=.024, h=.018, gap=.006):
    """Rows of them. Each is written 'w:1:WORDS'."""
    made = []
    for j, row in enumerate(rows):
        for i, kind in enumerate(row):
            if kind:
                made += put(button(kind, w, h), ((i - (len(row) - 1) / 2) * (w + gap), ((len(rows) - 1) / 2 - j) * (h + gap), 0))
    return made


@once
def jewel(kind="a:1", r=.007):
    return [lathe([(r * 1.35, 0), (r * 1.35, r * .5), (r, r * .8), (r * .9, r * .5)], AL, turn=(90, 0, 0), sides=10), disc(sheet.rect("jewel", kind, .012, .012), r * .92, (0, 0, r * .5), bulge=r * .45, sides=10)]


@once
def knob(r=.016, color=BLACK, cap=AL, turned_by=0):
    """A fluted knob with a skirt and a pointer line."""
    grip = [(r * (1 if i % 2 else .92) * math.cos(math.tau * i / 18), r * (1 if i % 2 else .92) * math.sin(math.tau * i / 18)) for i in range(18)]
    made = [lathe([(r * 1.42, 0), (r * 1.42, .0015), (r * 1.02, .005)], color, turn=(90, 0, 0), sides=16), cut_out(grip, r * .85, color, (0, 0, .005 + r * .42)), lathe([(r * .74, 0), (r * .72, .0008), (0, .0008)], cap, (0, 0, .005 + r * .85), (90, 0, 0), 12),
            box((r * .09, r * .5, .0006), (0, r * .95, .0036), "moon_enamel #f2f1e8"), box((r * .1, r * .26, .001), (0, r * .72, .005 + r * .85), "moon_enamel #f2f1e8")]
    return put(made, turn=(0, 0, turned_by))


@once
def dial_face(kind, w=.09, needle=True, square=True):
    """A panel meter in its bezel. `needle` False leaves the needle for the game to turn."""
    place = sheet.rect("needle_meter" if needle else "meter", kind, w, w, dots=.66)
    if square:
        frame = cut_out(rounded(w * 1.12, w * 1.12, w * .09, steps=3), .012, BLACK, (0, 0, .006), r=.002, holes=[rounded(w * .98, w * .98, w * .05, steps=2)])
        return [frame, quad(place, w, w, (0, 0, .006)), *put(screws(w * 1.12, w * 1.12, r=.003, inset=.006), (0, 0, .012))]
    return [lathe([(w * .58, 0), (w * .58, .008), (w * .55, .012), (w * .5, .012), (w * .49, .006)], BLACK, turn=(90, 0, 0), sides=32), disc(place, w * .5, (0, 0, .006), sides=32)]


@once
def crt(trace, r=.07, color=CHAR):
    """A round picture tube behind a deep bezel."""
    return [lathe([(r * 1.34, 0), (r * 1.34, .004), (r * 1.3, .010), (r * 1.2, .016), (r * 1.1, .016), (r * 1.0, .008), (r * .99, .002)], color, turn=(90, 0, 0), sides=40),
            disc(sheet.rect("scope", trace, .1, .1, dots=.6), r, (0, 0, .002), bulge=r * .09, sides=36), *[thing for i in range(4) for thing in put(screw(.0035), (r * 1.22 * math.cos(math.pi * (i / 2 + .25)), r * 1.22 * math.sin(math.pi * (i / 2 + .25)), .0145))]]


@once
def window(kind, text, w=.09, h=.026):
    """Figures behind a small window: 'counter' glows, 'wheels' are printed."""
    return [cut_out(rounded(w + .012, h + .012, .004, steps=2), .006, BLACK, (0, 0, .003), r=.001, holes=[rounded(w, h, .001, steps=1)]), quad(sheet.rect(kind, text, w, h, dots=.6), w, h, (0, 0, .0025))]


@once
def speaker(w=.16, h=.1, color="#8fa392"):
    return [cut_out(rounded(w + .014, h + .014, .008, steps=3), .006, AL, (0, 0, .003), r=.0015, holes=[rounded(w - .002, h - .002, .004, steps=2)]), quad(sheet.rect("grille", f"{color}:18", w, h, dots=.4), w, h, (0, 0, .0025))]


@once
def rotary(name="STATION|69", r=.045):
    """A telephone's dial."""
    return [lathe([(r * 1.12, 0), (r * 1.12, .004), (r * 1.02, .009), (r, .007)], AL, turn=(90, 0, 0), sides=32), disc(sheet.rect("dial", name, .09, .09, dots=.55), r, (0, 0, .0075), sides=32), box((.004, .014, .002), (r * .72, -r * .78, .008), AL, turn=(0, 0, 40))]


@once
def handset(color=BLACK):
    """A telephone receiver lying along x, its cups toward -Z."""
    bar = tube([(-.082, 0, .012), (-.05, 0, .032), (0, 0, .037), (.05, 0, .032), (.082, 0, .012)], .0125, color, sides=12, smooth=4)
    cup = [(0, 0), (.022, 0), (.026, .004), (.027, .014), (.02, .024), (.01, .028), (0, .028)]
    return [bar, *[lathe(cup, color, (s * .084, 0, -.012), (90, 0, s * 12), 20) for s in (-1, 1)]]


@once
def headset():
    """Lying on a desk on its side, band toward -Z."""
    band = [(math.cos(math.pi * i / 12) * .078, .018 + .012 * math.sin(math.pi * i / 12), -math.sin(math.pi * i / 12) * .115) for i in range(13)]
    made = [tube(band, .0035, AL, sides=6), tube([(x, y + .008, z) for x, y, z in band[2:-2]], .008, RUBBER, sides=8)]
    for s in (-1, 1):
        made += [lathe([(0, 0), (.027, 0), (.031, .004), (.031, .013), (.036, .015), (.038, .022), (.033, .030), (.02, .031), (.012, .024), (0, .024)], BLACK if s < 0 else SAGE_D, (s * .078, 0, .01), (0, 0, 0), 24)]
    return [*made, tube([(.082, .016, .02), (.098, .026, .06), (.07, .018, .105), (.045, .012, .12)], .0028, AL, sides=6, smooth=4), lathe([(0, -.008), (.009, -.006), (.010, .004), (0, .009)], BLACK, (.043, .012, .121), (0, 0, 0), 12),
            *cable([(-.09, .012, .02), (-.13, .004, .06), (-.10, .004, .12), (-.15, .004, .16), (-.12, .004, .2)], .0028)]


# --- Things on desks

def cup(at=(0, 0, 0), color=W, full=True, turn=0, saucer=False):
    made = [lathe([(0, .003), (.028, .003), (.03, 0), (.034, .004), (.039, .03), (.041, .078), (.0425, .082), (.0395, .082), (.0375, .076), (.035, .03), (.028, .010), (0, .009)], color, sides=24),
            tube([(.039, .066, 0), (.056, .068, 0), (.066, .05, 0), (.058, .03, 0), (.037, .022, 0)], .0045, color, sides=8, smooth=4), lathe([(.0408, .070), (.0412, .074)], ORANGE, sides=24)]
    if full:
        made.append(lathe([(0, .062), (.0372, .062)], "moon_enamel #2c190e", sides=20))
    if saucer:
        put(made, (0, .006, 0))
        made.append(lathe([(0, 0), (.04, 0), (.045, .003), (.072, .012), (.0725, .0145), (.045, .007), (.03, .007), (0, .007)], color, sides=28))
    return put(made, at, (0, turn, 0))


def ashtray(at=(0, 0, 0), color="moon_enamel #b9602e", butts=3):
    made = [lathe([(0, .004), (.045, .004), (.05, 0), (.058, .004), (.064, .026), (.060, .029), (.055, .026), (.046, .010), (0, .009)], color, sides=28), lathe([(0, .0092), (.032, .0092), (.02, .012), (0, .013)], "moon_enamel #6a6863", sides=12)]
    for i in range(butts):
        a = 2.1 * i + .5
        made += put([tube([(0, 0, 0), (0, 0, .018)], .0038, "moon_enamel #efe9da", sides=6), tube([(0, 0, .018), (0, 0, .032)], .0039, "moon_enamel #c28a4a", sides=6)], (math.cos(a) * .018, .014, math.sin(a) * .018), (-8, math.degrees(a) * 1.7, 0))
    return put(made, at)


def pencil(at, turn=0, color="moon_enamel #d8a92c", long=.17):
    return put([tube([(-long / 2, .004, 0), (long * .4, .004, 0)], .0036, color, sides=6), lathe([(.0036, 0), (.0008, .014), (0, .017)], "moon_enamel #d8b98a", (long * .4, .004, 0), (0, 0, -90), 6), tube([(-long * .56, .004, 0), (-long / 2, .004, 0)], .0038, "moon_enamel #b5533c", sides=6)], at, (0, turn, 0))


def clipboard(kind, text, at, turn=0, w=.225, h=.31):
    made = [box((w, .004, h), (0, 0, 0), WALNUT, .0015, steps=1), *paper(kind, text, w - .018, h - .03, (0, .0062, .009), dots=.9), box((w - .018, .0018, h - .03), (0, .0042, .009), "moon_enamel #e9e2cd"),
            box((.09, .010, .022), (0, .005, -h / 2 + .013), AL, .003, steps=1), tube([(-.035, .017, -h / 2 + .008), (.035, .017, -h / 2 + .008)], .003, STEEL, sides=6)]
    return put(made, at, (0, turn, 0))


def notebook(at, turn=0, color="moon_enamel #4f6256", w=.15, d=.21, thick=.018, title=""):
    made = [box((w, .0025, d), (0, 0, 0), color, .001, steps=1), box((w - .006, thick - .005, d - .006), (.002, .0025, 0), "moon_enamel #e4dcc4"), box((w, .0025, d), (0, thick - .0025, 0), color, .001, steps=1), box((.004, thick, d), (-w / 2 + .001, 0, 0), color, .0015, steps=1)]
    if title:
        made += put(words("plate", title, w * .6, .03), (.005, thick + .0006, -d * .22), (-90, 0, 0))
    return put(made, at, (0, turn, 0))


BINDERS = ["#8fa392:FLIGHT|RULES", "#4f6256:RADIO|LOGS|1968", "#c2551f:EMERGENCY|PROCEDURES", "#26304a:SURFACE|TRAVERSES", "#8fa392:POWER|1966-69", "#2a2d2e:DISH|MANUAL", "#4f6256:RADIO|LOGS|1969", "#d9d4c2:SUPPLY|LISTS"]
BOOKS = ["#4f6256:SELENOGRAPHY", "#8a3524:CELESTIAL MECHANICS", "#26304a:PLANETS AND SATELLITES", "#c8b88a:TABLES OF THE SUN", "#6a2a24:OPTICS", "#2f3b38:PHOTOGRAPHIC PLATES", "#b98a3a:STARS OF THE SOUTH", "#7f8f8a:SPECTRA", "#433226:THE MOON, 1892", "#a84e2a:EPHEMERIS 1969", "#31503f:LENSES", "#d5cdb8:AN ATLAS OF CRATERS"]


def binders(count, first=0, deep=.27, tall=.30, wide=.055, gap=None):
    """A row standing on a shelf from x 0 to the right. Returns the things and how long the row is."""
    made, x = [], 0
    for i in range(count):
        text = BINDERS[(first + i) % len(BINDERS)]
        color = "moon_enamel " + text[:7]
        lean = 6 if gap == i else 0
        one = [box((wide - .002, tall, .003), (0, 0, 0), color, .001, steps=1), *[box((.0025, tall, deep - .004), (s * (wide / 2 - .002), 0, -deep / 2), color) for s in (-1, 1)], box((wide - .01, tall - .02, deep - .02), (0, .008, -deep / 2 - .004), "moon_enamel #ddd5bd"),
               *upright("binder", text, wide - .006, tall - .008, (0, tall / 2, .0018))]
        made += put(one, (x + wide / 2 + (.02 if lean else 0), 0, 0), (0, 0, lean))
        x += wide + (.045 if lean else 0)
    return made, x


def books(count, first=0, deep=.17, seed=3):
    """Books of unequal height standing in a row from x 0."""
    import random
    rng = random.Random(seed)
    made, x = [], 0
    for i in range(count):
        text = BOOKS[(first + i) % len(BOOKS)]
        wide, tall = rng.choice((.028, .034, .042, .05)), rng.uniform(.205, .275)
        color = "moon_vinyl " + text[:7]
        one = [box((wide - .001, tall, deep), (0, 0, -deep / 2), color, .003, steps=1), box((wide - .007, .001, deep - .008), (0, tall - .0002, -deep / 2 - .003), "moon_enamel #e0d7bd"), *upright("spine", text, wide - .004, tall - .006, (0, tall / 2, .0006))]
        made += put(one, (x + wide / 2, 0, rng.uniform(-.012, 0)))
        x += wide
    return made, x


def cushion(w, h, d, finish, at=(0, 0, 0), turn=(0, 0, 0), puff=.012, r=.03, cuts=18, seams=(), cross=()):
    """An upholstered pad standing on `at`, plump in the middle, with stitched seams at the given z (and x) places."""
    grid = bmesh.new()
    bmesh.ops.create_cube(grid, size=2)
    bmesh.ops.subdivide_edges(grid, edges=grid.edges[:], cuts=cuts, use_grid_fill=True)
    half = (w / 2, h / 2, d / 2)
    for dot in grid.verts:
        p = [dot.co.x, dot.co.z, -dot.co.y]
        q = [math.copysign(abs(v) ** .8, v) * s for v, s in zip(p, half)]
        inner = [max(-(s - r_), min(s - r_, v)) for v, s, r_ in zip(q, half, (r, min(r, h / 2 * .98), r))]
        away = Vector(q) - Vector(inner)
        if away.length > 1e-6:
            q = Vector(inner) + away.normalized() * min(r, h / 2 * .98)
        x, y, z = q
        swell = max(0, 1 - (x / half[0]) ** 2) * max(0, 1 - (z / half[2]) ** 2)
        y += math.copysign(puff, y) * swell if abs(y) > h * .2 else 0
        for s in seams:
            y -= math.copysign(.007, y) * math.exp(-((z - s) / .009) ** 2) if y > 0 else 0
        for s in cross:
            y -= math.copysign(.007, y) * math.exp(-((x - s) / .009) ** 2) if y > 0 else 0
        dot.co = (x, -z, y + h / 2)
    mesh = bpy.data.meshes.new("cushion")
    grid.to_mesh(mesh)
    grid.free()
    return kit._add("cushion", mesh, finish, at, turn)


def ring_path(w, d, r, y=0, steps=5):
    """A closed rounded path lying down, for piping and rails."""
    dots = [(x, y, z) for x, z in rounded(w, d, r, steps=steps)]
    return [*dots, dots[0], dots[1]]


def darken(things, reach=.1, strength=.55):
    """Shades seams, but not the sheets, whose color is a picture."""
    shade([t for t in things if not t.data.materials[0].name.startswith("moon_control")], reach, strength, 14)
    return things


def finish(name, nodes, reach=.1, strength=.55, view=None, size=(1000, 700)):
    """Shades and writes a model with its nodes, and draws it when the script was asked to --look."""
    for things in nodes.values():
        darken(things, reach, strength)
    export(f"{FOLDER}{name}.glb", nodes, lods=True)
    slim(kit.ROOT / f"{FOLDER}{name}.glb")
    if view and "--look" in sys.argv:
        see(f"/tmp/control/look_{name}.png", *view, size=size)


def slim(path):
    """Halves a model's file: normals and colors in bytes, and no places in a picture for paint that needs none."""
    data = path.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    told, whole = json.loads(data[20:20 + size]), data[28 + size:]
    out, views, accessors, known = bytearray(), [], [], {}

    def keep(index, kind):
        if (index, kind) in known:
            return known[index, kind]
        a = dict(told["accessors"][index])
        v = told["bufferViews"][a["bufferView"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        values = np.frombuffer(whole, {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]], a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)
        view = {"buffer": 0}
        if kind == "NORMAL":
            values = np.hstack([np.clip(np.round(values * 127), -127, 127).astype("i1"), np.zeros((len(values), 1), "i1")])
            a.update(componentType=5120, normalized=True)
            view["byteStride"] = 4
        elif kind == "COLOR_0" and a["componentType"] == 5123:
            values = np.round(values / 257).astype("u1")
            a.update(componentType=5121, normalized=True)
        for unused in ("min", "max") if kind != "POSITION" else ():
            a.pop(unused, None)
        while len(out) % 4:
            out.append(0)
        view.update(byteOffset=len(out), byteLength=values.nbytes, target=34963 if kind == "indices" else 34962)
        out.extend(values.tobytes())
        a.pop("byteOffset", None)
        a["bufferView"] = len(views)
        views.append(view)
        accessors.append(a)
        known[index, kind] = len(accessors) - 1
        return known[index, kind]

    for mesh in told["meshes"]:
        for p in mesh["primitives"]:
            if not told["materials"][p["material"]]["name"].startswith(("moon_control", "school_veneer")):
                p["attributes"].pop("TEXCOORD_0", None)
            p["attributes"] = {kind: keep(index, kind) for kind, index in p["attributes"].items()}
            p["indices"] = keep(p["indices"], "indices")
    told.update(bufferViews=views, accessors=accessors, buffers=[{"byteLength": len(out)}])
    text = json.dumps(told, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out.extend(bytes(-len(out) % 4))
    path.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(out), len(text), 0x4E4F534A) + text + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def see(path, at, to=(0, 0, 0), zoom=40, size=(1000, 700)):
    sheet.write()
    for name, files in (("moon_control_panel", ("panel.png", "panel_glow.png")), ("moon_control_scope", ("scope.png", "scope_glow.png")), ("moon_control_paper", ("paper.jpg", None))):
        made = bpy.data.materials.get(name)
        if made:
            made["own"] = True
            made.use_nodes = True
            nodes = made.node_tree.nodes
            for file, slot in zip(files, ("Base Color", "Emission Color")):
                if file:
                    image = nodes.new("ShaderNodeTexImage")
                    image.image = bpy.data.images.load(str(sheet.OUT / file), check_existing=False)
                    made.node_tree.links.new(image.outputs[0], nodes["Principled BSDF"].inputs[slot])
                    nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.0 if slot.startswith("Em") or files[1] else 0
    for made in bpy.data.materials:
        if made.name.startswith("moon_metal"):
            made.use_nodes = True
            made.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = .75
            made.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .4
    kit.look(path, at, to, [round(v * .8) for v in size], zoom)
