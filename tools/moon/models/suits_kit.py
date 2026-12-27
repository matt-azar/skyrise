"""Shapes that the suit room and the works share, on top of the rest stop's parts and tools/blender/kit.py.

Everything has one of four finishes, the shell's moon_enamel, moon_metal, moon_canvas and moon_vinyl,
with its color in the points, so a machine of a thousand parts is drawn in four goes.
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "tools/reststop/models"), str(ROOT / "tools/blender")]
from parts import *
import kit

E_, M_, C_, V_ = "moon_enamel ", "moon_metal ", "moon_canvas ", "moon_vinyl "
WHITE, PALE, SAGE, DARK, ORANGE, BLACK, CREAM = (E_ + c for c in ("#dfe2dc", "#e9ebe5", "#8fa392", "#4f6256", "#c9521d", "#17191a", "#efeadb"))
YELLOW, RED = E_ + "#c89a34", E_ + "#a52e1c"
ALU, STEEL, BRASS, COPPER, GUN = (M_ + c for c in ("#c3c8ca", "#979da0", "#b8954e", "#b0693f", "#5a5f61"))
RUBBER, HOSE, SEAT, LEATHER, WIRE = (V_ + c for c in ("#1b1d1e", "#3a3f3e", "#c8501c", "#6a4a30", "#26292a"))
CLOTH, TAN, WEB, FELT = (C_ + c for c in ("#e2e0d6", "#b8ab8c", "#8d9088", "#5f6b60"))
GLASS = "#dfe8e2 r0.05 a0.16"
FRONT = (90, 0, 0) # Turns something spun so that it stands out toward +Z.


def few(r, sides, steps=((.008, 8), (.02, 10), (.04, 14), (.08, 18), (.16, 24), (.5, 30))):
    """No more sides than anybody can see on something round of this radius."""
    return min([sides] + [most for size, most in steps if r < size])


def lathe(outline, finish, at=(0, 0, 0), turn=(0, 0, 0), sides=32, crease=35):
    return kit.lathe(outline, finish, at, turn, few(max(r for r, _ in outline), sides), crease)


def tube(path, radius, finish, at=(0, 0, 0), sides=10, smooth=0, caps=True):
    return kit.tube(path, radius, finish, at, few(radius, sides, ((.0065, 5), (.0125, 6), (.02, 8), (.035, 12))), smooth, caps)


def box(size, at, finish, r=0.0, turn=(0, 0, 0), steps=2):
    return kit.box(size, at, finish, r, turn, 1 if min(size) < .06 else steps)


def disc(r, deep, x, y, z, finish, sides=28, turn=FRONT, round_=0.0):
    """A plate that faces +Z, with its back at z."""
    k = round_ or min(deep * .3, .002)
    return lathe([(0, 0), (r, 0), (r, deep - k), (r - k, deep), (0, deep)], finish, (x, y, z), turn, sides=sides)


def rod(r, a, c, finish, sides=12):
    return tube([a, c], r, finish, sides=sides)


def hexes(places, r=.007, h=.005, finish=STEEL, turn=FRONT):
    return [lathe([(r, 0), (r, h * .75), (r * .85, h), (0, h)], finish, p, turn, sides=6, crease=20) for p in places]


def heads(w, h, x, y, z, inset=.018, finish=STEEL, r=.0048, more=0):
    """Screws round the edge of a plate, `more` between the corners."""
    out = []
    for sy in (-1, 1):
        for k in range(more + 2):
            out.append((x - w / 2 + inset + (w - 2 * inset) * k / (more + 1), y + sy * (h / 2 - inset), z))
    if h > .45:
        out += [(x + sx * (w / 2 - inset), y, z) for sx in (-1, 1)]
    return screws(out, finish, r)


def cab(w, h, d, x, y, z, finish=WHITE, r=.014, steps=2):
    return box((w, h, d), (x, y, z), finish, r=r, steps=steps)


def leaf(w, h, x, y, z, finish=PALE, deep=.012, hinge=-1, pull=ORANGE, bolts_=True, gap=.005, corner=.012):
    """A door or a cover by its middle: a dark gap, a plate with round edges, hinges, screws and a pull."""
    out = [panel(w + gap * 2, h + gap * 2, .002, RUBBER, (x, y, z + .001), corner=corner + gap, r=0), panel(w, h, deep, finish, (x, y, z + deep / 2 + .001), corner=corner, r=.0025)]
    top = z + deep + .001
    if hinge:
        for sy in (-1, 1):
            out += [rod(.006, (x + hinge * (w / 2 + .001), y + sy * (h * .32) - .028, top - .003), (x + hinge * (w / 2 + .001), y + sy * (h * .32) + .028, top - .003), STEEL, 10)]
    if bolts_:
        out += heads(w, h, x, y, top, more=0 if w < .5 else 1)
    if pull:
        out += grip(x - (hinge or 0) * (w / 2 - .045), y, top, .10, pull, upright=True) if hinge else grip(x, y + h * .28, top, min(.14, w * .4), pull)
    return out


def grip(x, y, z, long, finish=ORANGE, upright=False, out_=.028, r=.0062):
    """A bent bar to pull by, on two feet."""
    a = long / 2
    ends = [(-a, 0, 0), (-a, 0, out_ * .7), (-a + .010, 0, out_), (a - .010, 0, out_), (a, 0, out_ * .7), (a, 0, 0)]
    if upright:
        ends = [(0, p[0], p[2]) for p in ends]
    ends = [(x + p[0], y + p[1], z + p[2]) for p in ends]
    feet = [ends[0], ends[-1]]
    return [tube(ends, r, finish, sides=8, smooth=2)] + [lathe([(r * 1.9, 0), (r * 1.2, .005)], STEEL, p, FRONT, sides=10) for p in feet]


def louvers(w, h, x, y, z, finish=PALE, rows=6, back=RUBBER):
    """Pressed slits for air."""
    out = [panel(w, h, .002, back, (x, y, z + .001), corner=.006, r=0)]
    pitch = h / rows
    for k in range(rows):
        low = y - h / 2 + pitch * k
        out.append(profile([(.001, low + pitch * .98), (.004, low + pitch * .95), (.013, low + pitch * .42), (.012, low + pitch * .36), (.001, low + pitch * .80)], w - .008, finish, (x, 0, z), closed=True, smooth=50))
    return out


def dial(x, y, z, r, ticks=11, sweep=240, green=None, rim=ALU):
    """A dial whose face is at z + 0.006, so that a needle of MoonSuitsProp at (x, y, z) turns over it."""
    flat = "#efeadb r0.6"
    out = [lathe([(0, 0), (r + .010, 0), (r + .010, .004), (r + .001, .0055), (0, .006)], CREAM, (x, y, z), FRONT, sides=26)]
    out += [lathe([(r - .003, .006), (r - .003, .017), (r + .001, .022), (r + .008, .021), (r + .013, .014), (r + .014, 0)], rim, (x, y, z), FRONT, sides=26)]
    marks = []
    def mark(share, long, wide, inner=.90):
        a = math.radians(sweep / 2 - sweep * share)
        near_, far = r * inner - long, r * inner
        s, c = -math.sin(a), math.cos(a)
        return [(x + s * d + c * k * wide / 2, y + c * d - s * k * wide / 2, z + .0066) for d, k in ((near_, -1), (near_, 1), (far, 1), (far, -1))]
    def quads(list_, finish):
        points = [p for q in list_ for p in q]
        return solid(points, [(4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3) for i in range(len(list_))], finish, close=False)
    if green:
        n = 10
        a = [mark(green[0] + (green[1] - green[0]) * i / n, r * .10, .0001, .99) for i in range(n + 1)]
        band = [[a[i][0], a[i + 1][0], a[i + 1][3], a[i][3]] for i in range(n)]
        band = [[(p[0], p[1], p[2] - .0002) for p in q] for q in band]
        out.append(_facing(quads(band, E_ + "#5f8f5c")))
    marks += [mark(i / (ticks - 1), r * (.19 if i % 5 == 0 else .10), max(.0018, r * (.026 if i % 5 == 0 else .016))) for i in range(ticks)]
    out.append(_facing(quads(marks, BLACK)))
    return out


def _facing(thing):
    """Turns every face toward +Z."""
    for face in thing.data.polygons:
        if (thing.matrix_world.to_3x3() @ face.normal).y > 0:
            face.flip()
    thing.data.update()
    return thing


def bends(path, r=.07, steps=5):
    """Rounds the corners of a pipe's path with bends of radius r."""
    p = [Vector(q) for q in path]
    out = [p[0]]
    for a, b, c in zip(p, p[1:], p[2:]):
        u, v = (a - b), (c - b)
        turn = u.angle(v)
        if turn > math.pi - .02:
            out.append(b)
            continue
        cut = min(r / math.tan(turn / 2), u.length * .49, v.length * .49)
        u, v = u.normalized(), v.normalized()
        s, e = b + u * cut, b + v * cut
        for i in range(steps + 1):
            t = i / steps
            out.append((s * (1 - t) + b * t) * (1 - t) + (b * (1 - t) + e * t) * t)
    out.append(p[-1])
    return out


def collar(at, way, r, finish=STEEL, long=.03, more=.35, sides=16):
    """A ring round a pipe, around its middle."""
    out = lathe([(r, -long / 2), (r * (1 + more), -long / 2 + .002), (r * (1 + more), long / 2 - .002), (r, long / 2)], finish, sides=sides)
    out.matrix_world = Matrix.Translation(game(*at)) @ game(*way).to_track_quat("Z", "Y").to_matrix().to_4x4()
    bpy.context.view_layer.update()
    return out


def flange(at, way, r, finish=STEEL, sides=20, count=6):
    """Two plates bolted together round a pipe."""
    turn = Matrix.Translation(game(*at)) @ game(*way).to_track_quat("Z", "Y").to_matrix().to_4x4()
    out = [lathe([(r, -.016), (r * 1.25, -.015), (r * 1.3, -.0115), (r * 1.95, -.011), (r * 1.95, -.0012), (r * 1.88, -.0008), (r * 1.88, .0008), (r * 1.95, .0012), (r * 1.95, .011), (r * 1.3, .0115), (r * 1.25, .015), (r, .016)], finish, sides=sides)]
    for k in range(count):
        a = math.tau * k / count
        b = lathe([(0, -.018), (r * .17, -.018), (r * .17, .018), (0, .018)], ALU, (0, 0, 0), sides=6, crease=20)
        b.data.transform(Matrix.Translation((math.cos(a) * r * 1.62, math.sin(a) * r * 1.62, 0)))
        out.append(b)
    for t in out:
        t.matrix_world = turn
    bpy.context.view_layer.update()
    return out


def pipe(path, r, finish, bend_=None, sides=14, ends="", rings=True, joints=()):
    """A pipe with round bends, a coupling before and after each, and flanges on its ends: "a", "c" or both.
    `joints` are shares of the way where two lengths are flanged together."""
    fine = bends(path, bend_ or max(.05, r * 2.6))
    out = [tube(fine, r, finish, sides=sides)]
    p = [Vector(q) for q in path]
    if rings:
        for a, b, c in zip(p, p[1:], p[2:]):
            u, v = a - b, c - b
            if u.angle(v) > math.pi - .1:
                continue
            cut = min((bend_ or max(.05, r * 2.6)) / math.tan(u.angle(v) / 2), u.length * .49, v.length * .49) + r * .5
            for w in (u, v):
                if w.length > cut * 1.3:
                    out.append(collar(b + w.normalized() * cut, w, r, long=max(.014, r * .8), more=.22, sides=sides))
    if "a" in ends:
        out += flange(p[0] + (p[1] - p[0]).normalized() * .017, p[1] - p[0], r)
    if "c" in ends:
        out += flange(p[-1] + (p[-2] - p[-1]).normalized() * .017, p[-1] - p[-2], r)
    total = sum((c - a).length for a, c in zip(p, p[1:]))
    for share in joints:
        want = total * share
        for a, c in zip(p, p[1:]):
            if want <= (c - a).length:
                out += flange(a + (c - a).normalized() * want, c - a, r)
                break
            want -= (c - a).length
    return out


def clip(at, r, stand, wall=(0, 0, -1), finish=ALU):
    """Holds a pipe at `at` to whatever is `stand` away behind it: a strap, a post and a foot."""
    at, way = Vector(at), Vector(wall)
    along = Vector((1, 0, 0)) if abs(way.x) < .5 else Vector((0, 0, 1))
    up = way.cross(along)
    hoop = [at + (up * math.cos(a) + way * math.sin(a)) * (r + .003) for a in [math.tau * i / 14 for i in range(15)]]
    out = [tube(hoop, .0045, finish, sides=6), rod(.007, at + way * (r + .002), at + way * stand, finish, 8)]
    foot = lathe([(0, 0), (.022, 0), (.022, .004), (.010, .008), (0, .008)], finish, sides=14)
    foot.matrix_world = Matrix.Translation(game(*(at + way * stand))) @ game(*(-way)).to_track_quat("Z", "Y").to_matrix().to_4x4()
    bpy.context.view_layer.update()
    return out + [foot]


def hose(path, r, finish=HOSE, pitch=.011, sides=12, ends=ALU, steps=6, deep=.16):
    """A ribbed hose along a soft line, with a fitting on each end."""
    p = [Vector(q) for q in path]
    line = []
    for i in range(len(p) - 1):
        q = [p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]]
        for s_ in range(steps):
            t = s_ / steps
            line.append(.5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t ** 2 + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3))
    line.append(p[-1])
    total = sum((c - a).length for a, c in zip(line, line[1:]))
    count = max(4, int(total / pitch) * 2)
    fine, k, gone = [], 0, 0.0
    for n in range(count + 1):
        want = total * n / count
        while k < len(line) - 2 and gone + (line[k + 1] - line[k]).length < want:
            gone += (line[k + 1] - line[k]).length
            k += 1
        step = (line[k + 1] - line[k])
        fine.append(line[k] + step * min(1, (want - gone) / max(step.length, 1e-6)))
    out = [limb(fine, [r * (1 + (deep / 2 if n % 2 else -deep / 2)) for n in range(count + 1)], finish, sides=sides)]
    if ends:
        out += [collar(fine[0], fine[1] - fine[0], r, ends, .028, .25), collar(fine[-1], fine[-1] - fine[-2], r, ends, .028, .25)]
    return out


def cable(path, r=.005, finish=WIRE, sides=6, steps=5):
    return [tube(path, r, finish, sides=sides, smooth=steps)]


def wheel(x, y, z, r, finish=ORANGE, turn=FRONT, spokes=5):
    """A cast hand wheel on its stem, standing out toward +Z unless turned."""
    out = [lathe([(r - r * .13, .0), (r - r * .04, .005), (r, 0), (r - r * .04, -.007), (r - r * .13, -.005)], finish, sides=28), lathe([(0, .008), (r * .2, .006), (r * .24, 0), (r * .2, -.010), (0, -.012)], finish, sides=16)]
    for k in range(spokes):
        a = math.tau * k / spokes
        out.append(limb([(math.cos(a) * r * .18, 0, math.sin(a) * r * .18), (math.cos(a) * r * .9, 0, math.sin(a) * r * .9)], [r * .075, r * .055], finish, sides=8))
    out.append(lathe([(0, .008), (.006, .008), (.006, .014), (0, .015)], STEEL, sides=6))
    move = Matrix.Translation(game(x, y, z)) @ turned(*turn)
    for t in out:
        t.matrix_world = move
    bpy.context.view_layer.update()
    return out


def valve(at, way, r, finish=BRASS, top=(0, 0, 1), size=1.0, hand=ORANGE):
    """A globe valve in a pipe: body, bonnet, stem and wheel. `top` is where its wheel points."""
    at, way, top = Vector(at), Vector(way).normalized(), Vector(top).normalized()
    k = r * size
    turn = lambda v: game(*v).to_track_quat("Z", "Y").to_matrix().to_4x4()
    out = []
    for n in (1, -1):
        out.append((lathe([(k * 1.05, k * 2.6), (k * 1.5, k * 2.6), (k * 1.5, k * 1.75), (k * 1.15, k * 1.6), (k * 1.7, k * .7), (k * 1.8, 0)], finish, sides=16), turn(way * n)))
    out.append((lathe([(k * 1.35, 0), (k * 1.35, k * 1.9), (k * 1.7, k * 1.95), (k * 1.7, k * 2.4), (k * 1.0, k * 2.5), (k * .8, k * 3.3), (k * .3, k * 3.4), (k * .28, k * 5.0), (0, k * 5.0)], finish, sides=16), turn(top)))
    for t, m in out:
        t.matrix_world = Matrix.Translation(game(*at)) @ m
    done = [t for t, _ in out]
    done += _placed(wheel(0, 0, 0, k * 2.5, hand, (0, 0, 0)), at + top * k * 4.8, top)
    bpy.context.view_layer.update()
    return done


def _placed(things, at, up):
    """Takes things made standing on the origin to `at`, with their +Y toward `up`."""
    move = Matrix.Translation(game(*at)) @ game(*up).to_track_quat("Z", "Y").to_matrix().to_4x4()
    for t in things:
        t.matrix_world = move @ t.matrix_world
    bpy.context.view_layer.update()
    return things


placed = _placed


def bottle(r, h, x, y, z, finish=SAGE, sides=28, band=None):
    """A gas bottle, with its shoulder, neck and valve."""
    out = [lathe([(0, .012), (r * .7, .004), (r * .82, 0), (r * .95, .012), (r, .035), (r, h * .80), (r * .97, h * .84), (r * .86, h * .89), (r * .62, h * .935), (r * .36, h * .955), (r * .30, h * .965), (r * .30, h)], finish, (x, y, z), sides=sides)]
    if band:
        out.append(lathe([(r + .0006, h * .66), (r + .0006, h * .74)], band, (x, y, z), sides=sides))
    return out


def vessel(r, h, x, y, z, finish=WHITE, sides=36, legs=.12, seams=1, bolted=True):
    """An upright pressure tank with round ends, weld seams, a bolted cover and legs."""
    k = r * .42
    curve = [(r * math.sin(a), k - k * math.cos(a)) for a in [math.pi / 2 * i / 7 for i in range(8)]]
    top = [(q[0], h - q[1]) for q in reversed(curve)]
    out = [lathe(curve + top, finish, (x, y + legs, z), sides=sides, crease=50)]
    for i in range(seams + 2):
        level = k + (h - 2 * k) * i / (seams + 1)
        out.append(lathe([(r - .002, -.006), (r + .003, -.004), (r + .0045, 0), (r + .003, .004), (r - .002, .006)], finish, (x, y + legs + level, z), sides=sides))
    if bolted:
        out += [lathe([(r * .36, 0), (r * .36, .022), (0, .024)], STEEL, (x, y + legs + h - .012, z), sides=24)]
        out += bolts([(x + math.cos(a) * r * .30, y + legs + h + .010, z + math.sin(a) * r * .30) for a in [math.tau * i / 8 for i in range(8)]], ALU, .009, .008)
    for i in range(3 if legs else 0):
        a = math.tau * i / 3 + .5
        px, pz = x + math.cos(a) * r * .78, z + math.sin(a) * r * .78
        out += [limb([(px, y + .006, pz), (px, y + legs + k * .75, pz)], [.020, .024], finish, sides=10), lathe([(0, 0), (.042, 0), (.042, .008), (.022, .012), (0, .012)], STEEL, (px, y, pz), sides=16)]
    return out


def quilt(r, h, x, y, z, finish=CLOTH, rows=6, around=12, sides=40, deep=.010, bands=ALU, ends=True):
    """A tank in a stitched blanket, held by metal bands."""
    n = rows * 4
    outline = []
    for i in range(n + 1):
        outline.append((r, h * i / n))
    thing = lathe(outline, finish, sides=sides, crease=80)
    def puff(p):
        a = math.atan2(p.z, p.x)
        u, v = math.sin(a * around / 2) ** 2, math.sin(p.y / h * rows * math.pi) ** 2
        swell = deep * (min(1, 3 * u) * min(1, 3 * v)) ** .5 + .0035 * noise.noise(Vector((p.x * 14, p.y * 14 + z, p.z * 14)))
        k = (r + swell) / r
        return Vector((p.x * k, p.y, p.z * k))
    bend(thing, puff)
    thing.data.shade_smooth()
    out = [thing]
    if ends:
        k = r * .4
        curve = [(r * math.sin(a), k * math.cos(a)) for a in [math.pi / 2 * i / 7 for i in range(8)]]
        top = lathe([(q[0] * 1.005, h + q[1]) for q in reversed(curve)], finish, sides=sides, crease=60)
        low = lathe([(q[0] * 1.005, -q[1]) for q in curve], finish, sides=sides, crease=60)
        for t in (top, low):
            rumple(t, .006, .07, 3)
        out += [top, low]
    for i in range(rows + 1):
        if bands and i % 2 == 0:
            out.append(lathe([(r + .001, -.010), (r + .005, -.010), (r + .005, .010), (r + .001, .010)], bands, (0, h * i / rows, 0), sides=sides))
            out.append(box((.03, .026, .012), (0, h * i / rows - .013, r + .006), STEEL, r=.002, steps=1))
    return moved(out, (x, y, z))


def motor(x, y, z, r=.10, long=.24, finish=SAGE, along="x"):
    """An electric motor lying down: fins, end bells, a fan cover, a box for its wires and feet."""
    out = [lathe([(0, 0), (r * .55, 0), (r * .92, .012), (r, .03), (r, long - .03), (r * .92, long - .012), (r * .5, long), (r * .35, long + .012), (0, long + .012)], finish, sides=28, turn=(0, 0, 90))]
    out[0].data.transform(Matrix.Translation((0, 0, -long / 2)))
    for k in range(22):
        a = math.tau * k / 22
        if -2.0 < math.atan2(math.sin(a), math.cos(a)) < -1.1:
            continue
        fin = box((long * .62, .012, .004), (0, 0, 0), finish, r=0)
        fin.matrix_world = turned(math.degrees(a), 0, 0) @ Matrix.Translation(game(0, r - .002, 0))
        out.append(fin)
    out += [box((long * .34, .05, .09), (0, r - .004, 0), finish, r=.006, steps=1), box((long * .36, .006, .096), (0, r + .046, 0), DARK, r=.002, steps=1)]
    out += [box((.035, .03, r * 1.9), (q * long * .28, -r - .022, 0), finish, r=.004, steps=1) for q in (-1, 1)]
    out += [rod(.012, (long / 2, 0, 0), (long / 2 + .06, 0, 0), STEEL)]
    return moved(out, (x, y, z), (0, {"x": 0, "z": -90, "-x": 180, "-z": 90}[along], 0))


def lamp_(x, y, z, finish="#d9a43a r0.3 g0.6", r=.010):
    """A small jewel lamp in its bezel."""
    return [lathe([(r, 0), (r * 1.5, 0), (r * 1.5, .004), (r * 1.1, .007), (r, .006)], ALU, (x, y, z), FRONT, sides=14), lathe([(r, .003), (r * .9, .008), (r * .5, .012), (0, .0135)], finish, (x, y, z), FRONT, sides=12)]


def toggle(x, y, z, up=True):
    a = .010 if up else -.010
    return [lathe([(0, 0), (.0085, 0), (.0085, .003), (.0055, .004), (.0055, .010), (0, .011)], STEEL, (x, y, z), FRONT, sides=8), limb([(x, y, z + .008), (x, y + a, z + .026)], [.0022, .0038], ALU, sides=8)]


def knob(x, y, z, r=.016, finish=BLACK, at=0.0):
    out = [lathe([(0, 0), (r * 1.25, 0), (r * 1.25, .003), (r, .005), (r * .92, .018), (r * .8, .020), (0, .020)], finish, (x, y, z), FRONT, sides=12)]
    a = math.radians(at)
    return out + [box((.0022, r * .8, .001), (x - math.sin(a) * r * .1, y, z + .0202), PALE, turn=(0, 0, at))]


def label(w, h, x, y, z, finish=CREAM, lines=2, ink=BLACK):
    """A small printed plate. The lines are too small to read."""
    out = [box((w, h, .002), (x, y - h / 2, z + .001), finish, r=0)]
    for k in range(lines):
        long = w * (.78 if k % 2 == 0 else .55)
        out.append(box((long, h * .32 / lines, .0006), (x - (w * .8 - long) / 2, y + h * .26 - k * h * .5 / max(1, lines - 1 or 1) - h * .05, z + .0023), ink))
    return out


def strap(path, wide, thick, finish=WEB, up=(0, 0, 1)):
    """A flat band along places. `up` is its flat side."""
    p = [Vector(q) for q in path]
    points, faces = [], []
    for i, q in enumerate(p):
        along = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        face = Vector(up) if not callable(up) else Vector(up(q))
        across = along.cross(face).normalized()
        face = across.cross(along).normalized()
        points += [q + across * wide / 2 + face * thick, q - across * wide / 2 + face * thick, q - across * wide / 2, q + across * wide / 2]
    for i in range(len(p) - 1):
        a, b = i * 4, i * 4 + 4
        faces += [(a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k) for k in range(4)]
    faces += [(0, 1, 2, 3), tuple(len(points) - 4 + k for k in range(4))]
    return [solid(points, faces, finish, smooth=40)]


def feet(w, d, x, z, h=.05, r=.022, finish=STEEL):
    return [lathe([(0, 0), (r * 1.5, 0), (r * 1.5, .008), (r * .7, .014), (r * .7, h), (0, h)], finish, (x + sx * w / 2, 0, z + sz * d / 2), sides=12) for sx in (-1, 1) for sz in (-1, 1)]


def dense(loop, step=.012):
    """A closed outline with points close enough together to be bent."""
    out = []
    for (a, b), (c, d) in zip(loop, loop[1:] + loop[:1]):
        n = max(1, round(math.hypot(c - a, d - b) / step))
        out += [(a + (c - a) * k / n, b + (d - b) * k / n) for k in range(n)]
    return out


def make(models, folder, draw="/tmp/suits"):
    """Writes each of `models`, name -> (function giving nodes, places to look from), to art/models/<folder>/.
    A thing with ["even"] keeps its color as it is. Arguments: --look draws them instead. Names choose some."""
    args = sys.argv[1:]
    drawing = "--look" in args
    wanted = [a for a in args if not a.startswith("--")]
    for name, (build, sights) in models.items():
        if wanted and name not in wanted:
            continue
        start()
        nodes = {k: v for k, v in build().items() if v}
        for things in nodes.values():
            shade([t for t in things if not t.get("even") and not any(m.get("own") for m in t.data.materials)], reach=.06, strength=.55, rays=10)
        if drawing:
            print(name, {k: triangles(v) for k, v in nodes.items()}, {m.name for v in nodes.values() for t in v for m in t.data.materials})
            for i, (at, to, zoom) in enumerate(sights):
                look(f"{draw}/{name}_{i}.png", at, to, (760, 760), zoom)
        else:
            export(f"art/models/{folder}/{name}.glb", nodes, baked=True)
