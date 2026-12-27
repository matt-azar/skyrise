"""What the models of the moon base's galley and bunks share: finishes, upholstery and small hardware.

It builds on tools/suburb/models, whose cushions, legs and lofts fit the 1960s well.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools/suburb/models"))
from parts import *  # noqa: F403,E402
import kit
from furniture import leg, seat_cushion, tuple_dark

WHERE = "art/models/moon_living/"
ENAMEL, PANEL = "#e4e6df r0.3", "#d3d8d0 r0.5"
SAGE, SAGE_DARK = "#8fa392 r0.3", "#4f6256 r0.5"
ORANGE = "#d2571e r0.3"
CHAR, RUBBER, HOLE = "#2a2d2e r0.5", "#232526 r0.9", "#0d0e0e r0.9"
CHROME = "#cfd3d5 r0.3 m0.9"
CREAM = "#efe9da r0.3"
MUSTARD, AVOCADO, RUST = "#c4922c", "#6f7a3a", "#a0482a"
TEAK = (.40, .22, .12)


def on(thing, name, color, scale=1.0):
    """One of the game's materials that takes its color from the points."""
    lay(thing, scale)
    paint(thing, name)
    tone = Vector(kit._linear(color))
    return tint(thing, lambda at, old: tone)


def brushed(thing, color="#d4d8da"): return on(thing, "airport_brushed", color)
def vinyl(thing, color): return on(thing, "lib_model_leather", color)
def laminate(thing, color="#efeadb"): return on(thing, "airport_laminate", color)
def pile(thing, color): return on(thing, "reststop_pile", color)


def held(things, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """Moves things together."""
    for one in things:
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Scale(scale, 4) @ one.matrix_world
    bpy.context.view_layer.update()
    return things


def folded(w, h, d, color, seed=0):
    """A folded cloth, its fold at the front."""
    made, layers = [], 3
    for k in range(layers):
        t = h / layers
        thing = box((w * (1 - .015 * k), t * 1.06, d * (1 - .02 * ((k + seed) % 2))), (0, t * k, .003 * ((k * 2 + seed) % 3 - 1)), "#ffffff", r=t * .46, steps=2)
        made.append(cloth(thing, color))
    return made


def flat(outline, thick, y, finish, r=0.0, holes=()):
    """A cut-out lying down, its top at y. The outline is of (x, z)."""
    return cut_out(outline, thick, finish, (0, y - thick / 2, 0), (90, 0, 0), r, holes)


def bolt(at, turn=(90, 0, 0), r=.006, finish=CHROME):
    """A round head with a slot."""
    return lathe([(r, 0), (r, r * .25), (r * .75, r * .45), (r * .2, r * .5), (r * .15, r * .3), (0, r * .3)], finish, at, turn, sides=10)


def bolts(places, turn=(90, 0, 0), r=.006, finish=CHROME): return [bolt(p, turn, r, finish) for p in places]


def grille(w, h, at, rows, finish=CHAR, frame=PANEL):
    """A louvered vent on a face that looks to +z."""
    x, y, z = at
    made = [box((w, h, .003), (x, y - h / 2, z), HOLE), frame_round(w + .016, h + .016, y, z, [(0, 0), (0, .005), (.003, .007), (.007, .007), (.009, .002)], frame, x)]
    for i in range(rows):
        made.append(box((w, .003, .012), (x, y - h / 2 + h * (i + .4) / rows, z + .004), finish, turn=(32, 0, 0)))
    return made


def label(w, h, at, finish="#e9e6da r0.5", turn=(0, 0, 0)):
    """A riveted plate for words."""
    made = [cut_out(rounded(w, h, min(h, w) * .16), .0016, finish, (0, 0, .0008), r=.0005)]
    made += [lathe([(.0022, 0), (.0018, .001), (0, .0014)], CHROME, (s * (w / 2 - .006), 0, .0016), (90, 0, 0), sides=6) for s in (-1, 1)]
    return held(made, at, turn)


def grip(w, at, finish=CHROME, out=.028, r=.0055, turn=(0, 0, 0)):
    """A level bar handle."""
    return held(bow(w, (0, 0, 0), finish, out, r, (0, 0, 90)), at, turn)


def soft_top(w, d, h, at, color, make=vinyl, buttons=(), r=.03, piped=True, puff=.12):
    """A thin upholstered pad, sewn round its edge, with `buttons` at (x, z) pulled into it."""
    thing = box((w, h, d), (0, 0, 0), "#ffffff", r=min(r, h * .45), steps=3)
    modify(thing, "SUBSURF", levels=2 if buttons else 1, subdivision_type="SIMPLE")

    def swell(p):
        full = max(0, (1 - abs(2 * p.x / w) ** 4) * (1 - abs(2 * p.z / d) ** 4))
        y = p.y + (h * puff * 2 * full if p.y > h * .5 else 0)
        if p.y > h * .5:
            for bx, bz in buttons:
                far = (p.x - bx) ** 2 + (p.z - bz) ** 2
                y -= h * .3 * math.exp(-far / .0016) + h * .08 * math.exp(-far / .012)
        return Vector((p.x, y, p.z))
    bend(thing, swell)
    thing.data.shade_smooth()
    made = [make(thing, color)]
    if piped:
        line = [(x, h * .72, z) for x, z in rounded(w - .002, d - .002, min(r, w / 2.1, d / 2.1), 0, 0, 4)]
        made.append(make(tube(line + line[:2], .0032, "#ffffff", sides=6, caps=False), tuple_dark(color, .82)))
    made += [make(lathe([(.011, 0), (.009, .004), (0, .006)], "#ffffff", (bx, h * 1.0 + h * puff * 1.2 - h * .36, bz), sides=10), tuple_dark(color, .85)) for bx, bz in buttons]
    return held(made, at)


def plant_pot(r, h, at, finish="#e9e2d0 r0.3"):
    return [lathe([(0, 0), (r * .72, 0), (r * .76, .006), (r, h - .012), (r * 1.03, h - .006), (r * 1.02, h), (r * .95, h - .002), (r * .93, h - .03)], finish, at, sides=28), lathe([(0, h - .028), (r * .94, h - .034)][::-1], "#33271c r0.9", at, sides=20)]


def book(w, h, d, at, color, turn=(0, 0, 0)):
    """A standing book, its spine to +z."""
    made = [box((w, h, d), (0, 0, 0), color + " r0.5", r=min(w * .2, .003), steps=1), box((w - .005, h - .006, .002), (0, .003, -d / 2 - .0002), "#e8dfc6 r0.9"), box((w - .005, .001, d - .008), (0, h - .0002, -.001), "#e8dfc6 r0.9")]
    made += [box((w * .8, .003, .0008), (0, h * k, d / 2), "#d9b765 r0.5") for k in (.14, .8, .86)]
    return held(made, at, turn)


BINDINGS = ("#6a2b22", "#33485a", "#7b7f3f", "#c08a34", "#3b4a3a", "#8b4a2a", "#d8cba8", "#4a2f28", "#a3572c", "#59635a")


def books(x0, x1, y, z, seed=0, d=.14, low=.17):
    """A row of books filling x0 to x1, the last one leaning."""
    made, x, i = [], x0, seed
    while True:
        w, h = .017 + .007 * ((i * 7) % 4), low + .017 * ((i * 5) % 4)
        if x + w > x1 - .03:
            break
        made += book(w, h, d, (x + w / 2, y, z), BINDINGS[(i * 3) % 10])
        x += w + .0008
        i += 1
    return made + book(.02, low, d, (x + .028, y + .001, z), BINDINGS[(i * 3) % 10], (0, 0, 12))


def bottle(at, r, h, color, cap="#e9ebe5 r0.5", tag=True):
    made = [lathe([(0, 0), (r * .92, 0), (r, .005), (r, h * .68), (r * .85, h * .76), (r * .42, h * .84), (r * .42, h * .9)], color, at, sides=16), lathe([(r * .5, h * .89), (r * .5, h), (0, h)], cap, at, sides=14)]
    if tag:
        made.append(lathe([(r * 1.012, h * .16), (r * 1.012, h * .55)], "#ece5cf r0.9", at, sides=16))
    return made


def tin(at, r, h, color, band="#ece5cf r0.5"):
    return [lathe([(0, 0), (r, 0), (r * 1.02, .002), (r, .005), (r, h - .005), (r * 1.02, h - .002), (r, h), (r * .94, h - .003), (0, h - .003)], color, at, sides=18), lathe([(r * 1.006, h * .25), (r * 1.006, h * .75)], band, at, sides=18)]


def plate(at, r, finish=CREAM, rim=None, turn=(0, 0, 0)):
    made = [lathe([(0, 0), (r * .6, 0), (r * .62, .003), (r, .015), (r * .995, .018), (r * .6, .006), (0, .005)], finish, sides=28)]
    if rim:
        made.append(lathe([(r * .9, .0148), (r * .97, .0178)], rim, sides=28))
    return held(made, at, turn)


def tumbler(at, r=.032, h=.1, finish="#d8b15a r0.3"):
    return [lathe([(0, 0), (r * .8, 0), (r * .84, .003), (r, h), (r * .94, h), (r * .78, .008), (0, .008)], finish, at, sides=16)]


def turned_leg(at, tall, lean=(0, 0), tone=TEAK, top=.019): return leg(at, tall, top, .011, tone, lean)


GROUPS = {}


def group(make):
    GROUPS[make.__name__] = make
    return make


def run():
    """model.py [folder for pictures] [groups]. A group returns {file: ({node: things}, baked)}, and where to look from and to."""
    folder, only = (sys.argv + ["-"])[1], sys.argv[2:] or list(GROUPS)
    for name in only:
        start()
        files, eye, to = GROUPS[name]()
        for file, (nodes, baked) in files.items():
            export(WHERE + file + ".glb", nodes, baked=baked)
        if folder != "-":
            Path(folder).mkdir(parents=True, exist_ok=True)
            for one in bpy.data.materials:
                if not one.name.startswith("finish"):
                    one.use_nodes = True
            see(f"{folder}/{name}.png", eye, to, (1000, 700), 35)
