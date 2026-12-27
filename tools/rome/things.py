"""Shapes what people in Rome wear, hang up, sit on and sell under, and what the players keep in the tiring house.

    python3 tools/rome/things.py                  # writes art/models/rome_things/
    python3 tools/rome/things.py --look NAME ...  # draws them to out/look/rome_things.jpg

rome_kit.thing places one among a prop's boxes, and RomeTiringShapes.model gives one to a script.
Things on a line or a peg hang from their origin. The rest stand on y = 0, and all face +Z.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "assets"))
from store_things import *

HIDE = "#a2703f"
GILDED, GILT_BRIGHT = "#a8822f r0.35 m0.75", "#c2933a r0.35 m0.75"


def surf(across, down, where, finish, thick=.004, ring=False):
    """A bent sheet: `where(u, v)` gives a place in the game's axes for two numbers from 0 to 1."""
    dots = [tuple(game(*where(i / across, k / down))) for k in range(down + 1) for i in range(across if ring else across + 1)]
    wide = across if ring else across + 1
    faces = [(k * wide + i, k * wide + (i + 1) % wide, (k + 1) * wide + (i + 1) % wide, (k + 1) * wide + i) for k in range(down) for i in range(across)]
    mesh = bpy.data.meshes.new("surf")
    mesh.from_pydata(dots, [], faces)
    made = kit._add("surf", mesh, finish)
    if thick:
        modify(made, "SOLIDIFY", thickness=thick, offset=0)
        tidy(made)
        sharpen(made, 70)
    return made


def raw(dots, faces, colors, finish):
    """A mesh from its points, each with a color of its own."""
    mesh = bpy.data.meshes.new("raw")
    mesh.from_pydata([tuple(game(*p)) for p in dots], [], faces)
    made = kit._add("raw", mesh, finish)
    layer = mesh.color_attributes["Color"]
    for corner in mesh.loops:
        layer.data[corner.index].color = (*kit._linear(colors[corner.vertex_index]), 1)
    return made


def ease(a, b, t):
    t = max(0, min(1, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def along(x, *spots):
    """A smooth curve through pairs of (where, value)."""
    for (a, p), (b, q) in zip(spots, spots[1:]):
        if x <= b:
            return p + (q - p) * ease(a, b, x)
    return spots[-1][1]


def soft_noise(x, y, z=0.0):
    return noise.noise(Vector((x, y, z)))


# --- Cloth and leather

def awning(wide, back, front, tones, drop=.17, sag=.07, tongues=1, loose=False, wet=False, trim=None):
    """A stall's awning, in the stall's own places. `back` and `front` are the height and depth of its edges."""
    out, n = [], len(tones)
    each = wide / n
    for k, tone in enumerate(tones):
        def where(u, v, k=k):
            x = -wide / 2 + (k + u) * each
            e = 1 - (2 * x / wide) ** 2
            t = min(1, v / .7)
            y = back[0] + (front[0] - back[0]) * t - sag * 4 * t * (1 - t) * (.35 + .65 * e) - .045 * e * t
            z = back[1] + (front[1] - back[1]) * t
            y += .008 * math.sin(x * 23) * math.sin(t * math.pi)
            if wet:
                y -= .06 * math.exp(-((x / .16) ** 2 + ((t - .5) / .22) ** 2))
            if v > .7:
                s = (v - .7) / .3
                tongue = math.sin(math.pi * ((u * tongues) % 1 if u < 1 else 1)) if tongues else 1
                y -= s * drop * (.62 + .38 * math.sqrt(max(0, tongue)))
                z += .012 * math.sin(s * math.pi) + .012 * s * math.sin(x * 9 + 1)
            if loose and x > wide * .28:
                far = (x - wide * .28) / (wide * .22)
                y -= .16 * far * far * t
                z -= .05 * far * far * t
            return x, y, z
        out.append(surf(4 * max(1, tongues), 13, where, CLOTH + tone, .006))
    hem = trim or tones[0]
    if trim:
        for one in out:
            tint(one, lambda p, c: c if p.y > front[0] - .045 - (.02 if abs(p.x) < wide / 2 else 0) else Vector(kit._linear(trim)))
    if wet:
        for one in out:
            tint(one, lambda p, c: c * (1 - .5 * math.exp(-((p.x / .17) ** 2 + ((p.z - (back[1] + front[1]) / 2) / .17) ** 2))))
    for one in out:  # Years of weather
        tint(one, lambda p, c: c * (.88 + .2 * soft_noise(p.x * 2.4, p.z * 3, p.y)))
    return shade(out, .1, .4, 14)


def hide(tone, wide, long, seed):
    """A tanned hide over a rail at the origin, neck up, with its legs still on."""
    def where(u, v):
        s = u * 2 - 1
        down = -.14 + v * (long + .14)
        t = max(0, down) / long
        half = wide / 2 * along(t, (0, .78), (.1, .9), (.17, 1.16), (.28, .84), (.55, .72), (.7, .84), (.86, 1.14), (1, .8))
        half *= 1 + .05 * soft_noise(t * 5, seed + (3 if s > 0 else 0))
        legs = .16 * math.exp(-((abs(s) - .82) / .2) ** 2) - .06 * (1 - abs(s)) + .1 * math.exp(-(s / .12) ** 2)
        x = s * half
        r, arc = .031, max(-1, min(1, down / .045))
        y = r * math.cos(arc * math.pi / 2) - (abs(down) - .045 if abs(down) > .045 else 0) - legs * ease(.72, 1, t)
        z = r * math.sin(arc * math.pi / 2) + .026 * math.sin(s * 5.2 + seed) * ease(0, .5, t) + .05 * t * t * s * s * (1 if seed % 2 else -.5)
        return x, y, z
    made = surf(18, 22, where, LEATHER + tone, .005)
    pale = Vector(kit._linear(mix(tone, "#e8c79a", .45)))
    tint(made, lambda p, c: c.lerp(pale, .5 * max(0, soft_noise(p.x * 6, p.y * 5, seed)) + .35 * ease(.62, 1, abs(p.x) / (wide / 2))) * (.82 + .3 * soft_noise(p.x * 13, p.y * 13, seed + 4)))
    return shade([made], .06, .4, 14)


def tunic(tone, wide=.56, long=.9, peg=False, belt=None, seed=0):
    """A plain tunic. On a line it hangs by both shoulders, and on a peg by the neck."""
    slope = 1.05 if peg else .12

    def fall(x):
        return slope * (math.sqrt(x * x + .0016) - .04)

    def ring(half, a, puff):
        c, s = math.cos(a), math.sin(a)
        return half * math.copysign(abs(c) ** .55, c), puff * math.copysign(abs(s) ** .7, s)

    def body(u, v):
        half = wide / 2 * along(v, (0, .72 if peg else .86), (.12, .8 if peg else .9), (.45, .82), (1, 1.02))
        half *= .82 if peg else 1
        puff = along(v, (0, .008), (.1, .03), (.5, .034), (1, .05))
        a = u * math.tau
        x, z = ring(half, a, puff)
        fold = .018 * v * math.sin(x * 26 + seed) + .008 * v * math.sin(x * 55 + seed * 2)
        waist = .02 * math.exp(-((v - .46) / .03) ** 2) if belt else 0
        return x * (1 - waist * 3), -.006 - fall(x) * (1 - .3 * v) - v * long, z * (1 - waist * 12) + fold
    parts = [surf(30, 14, body, CLOTH + tone, .004, ring=True)]
    lid = surf(12, 1, lambda u, v: ((u * 2 - 1) * wide / 2 * (.72 * .82 if peg else .86), -.004 - fall((u * 2 - 1) * wide / 2 * (.72 * .82 if peg else .86)), (v - .5) * .016), CLOTH + tone, .004)
    parts.append(lid)
    for side in (-1, 1):
        def sleeve(u, v, side=side):
            a = u * math.tau
            root = wide / 2 * (.56 if peg else .8)
            tilt = 1.15 if peg else .85
            reach = v * wide * .36
            across = .085 + .02 * v
            c, s = math.cos(a) * across, math.sin(a) * (.02 + .012 * v)
            x = root + math.cos(tilt) * reach + math.sin(tilt) * (c * .5 - across * .5) * .2
            y = -.012 - fall(root) - math.sin(tilt) * reach - across + c
            return side * x, y, s + .006 * v * math.sin(c * 60)
        parts.append(surf(14, 5, sleeve, CLOTH + tone, .004, ring=True))
    if belt:
        parts.append(surf(30, 2, lambda u, v: (lambda p: (p[0] * 1.02, p[1] - .03 * v + .015, p[2] * 1.15 + math.copysign(.004, p[2])))(body(u, .46)), LEATHER + belt, .004, ring=True))
    for one in parts:
        tint(one, lambda p, c: c * (.9 + .16 * soft_noise(p.x * 5, p.y * 4, seed)))
    return shade(parts, .06, .5, 14)


def washed(tone, wide, front, behind=.24, seed=0):
    """A cloth over a line that runs along x at the origin."""
    long = front + behind

    def where(u, v):
        s, down = u * 2 - 1, -behind + v * long
        arc = max(-1, min(1, down / .014))
        fell = max(0, abs(down) - .014)
        pull = ease(0, .35, fell)
        x = s * wide / 2 * (1 - .06 * pull + .02 * math.sin(seed + fell * 7))
        fold = (.02 * math.sin(s * 8 + seed) + .009 * math.sin(s * 17 + seed * 2 + fell * 3)) * pull
        return x, .009 * math.cos(arc * math.pi / 2) - fell - .02 * s * s * pull, .009 * math.sin(arc * math.pi / 2) + math.copysign(.006 + .02 * pull * .4, down) + fold
    made = surf(20, 16, where, CLOTH + tone, .004)
    tint(made, lambda p, c: c * (.9 + .16 * soft_noise(p.x * 4, p.y * 4, seed)) * (.8 if -front + .035 < p.y < -front + .045 and p.z > 0 else 1))
    return shade([made], .06, .5, 14)


def shawl():
    """A knitted shawl let fall over a stool's seat, which is a disc 0.34 across with its top at the origin."""
    def where(u, v):
        s, z = u * 2 - 1, .12 - v * .56
        over = max(0, math.hypot(s * .17, min(z, 0)) - .165) if z < 0 else 0
        fell = max(0, -z - .155)
        y = .008 + .006 * soft_noise(s * 4, z * 14) - max(0, abs(s) * .185 - .165) * 1.4
        if fell > 0:
            bow = min(1, fell / .035)
            y -= max(0, fell - .012)
            z = -.155 - .022 * math.sin(bow * math.pi / 2) - .014 * math.sin(s * 7 + 1) * min(1, fell / .12)
        return s * (.18 - .02 * min(1, fell / .2)), y, z
    made = surf(18, 26, where, CLOTH + "#56704f", .008)
    tint(made, lambda p, c: c * (.82 + .3 * (math.sin((p.z - p.y) * 260) * .5 + .5)))
    out = [made]
    for i in range(13):
        x = -.152 + i * .0253
        z = -.177 - .014 * math.sin(x / .16 * 7 + 1)
        low = -.263 - .003 * (i % 2)
        out.append(tube([(x, low + .012, z), (x + .003, low - .02, z - .004), (x - .002, low - .05, z)], .0028, CLOTH + "#7d9a70", sides=4))
    return shade(out, .05, .45, 14)


def sandals():
    """A boy's pair, toes to +Z, one turned a little from the other."""
    out = []
    for side in (-1, 1):
        here = []
        sole = [(-.024, -.112), (.018, -.114), (.029, -.08), (.024, -.02), (.034, .035), (.034, .078), (.014, .116), (-.012, .108), (-.033, .07), (-.032, .02), (-.024, -.04), (-.03, -.085)]
        sole = [(x * side, z) for x, z in sole][::side]
        here.append(cut_out([(x, -z) for x, z in sole][::-1], .009, LEATHER + "#4a2f1c", at=(0, .0045, 0), turn=(-90, 0, 0), r=.002))
        here.append(cut_out([(x * .93, -z * .96) for x, z in sole][::-1], .005, LEATHER + "#9a6a3c", at=(0, .0112, 0), turn=(-90, 0, 0), r=.0015))

        def band(z0, z1, half0, half1, high, lean=0.0, wide=.014):
            def where(u, v):
                a = math.pi * u
                z = z0 + (z1 - z0) * u + (v - .5) * wide + lean * math.sin(a)
                half = half0 + (half1 - half0) * u
                return math.cos(a) * half * side, .008 + math.sin(a) ** .8 * high, z
            return surf(10, 2, where, LEATHER + "#5c3a22", .003)
        here += [band(.052, .044, .036, .036, .034), band(-.004, .012, .031, .032, .05, -.012), band(-.07, -.074, .03, .029, .062, .03, .011)]
        here.append(surf(12, 2, lambda u, v: (math.sin(u * math.pi - math.pi / 2) * .031, .012 + .05 * v, -.082 - .03 * math.cos(u * math.pi - math.pi / 2)), LEATHER + "#5c3a22", .003))
        here.append(tube([(0, .014, .098), (0, .034, .078), (0, .046, .046), (0, .06, .004), (0, .072, -.04)], .004, LEATHER + "#4a2f1c", sides=5, smooth=2))
        here.append(lathe([(0, 0), (.007, .001), (.006, .004), (0, .005)], "#a8823c r0.35 m0.85", at=(.03 * side, .035, -.066), turn=(0, 0, -90 * side), sides=8))
        for one in here:
            one.matrix_world = Matrix.Translation(game(side * .062, 0, side * .018)) @ turned(0, side * 8, 0) @ one.matrix_world
        out += here
    bpy.context.view_layer.update()
    return shade(out, .04, .45, 14)


def saddle(cloth):
    """A four-horned saddle on its cloth, over a rail that runs along x at the origin."""
    def bent(s, r, spread):  # A path over the rail: s is meters from the top, to the front or the back.
        turn = max(-1.35, min(1.35, s / r))
        z, y = r * math.sin(turn), r * math.cos(turn)
        rest = abs(s) - 1.35 * r
        if rest > 0:
            z += math.copysign(rest * spread, s)
            y -= rest * math.sqrt(1 - spread * spread)
        return y, z

    def under(u, v):
        s, x = (v - .5) * .98, (u - .5) * .52
        y, z = bent(s, .075, .27)
        wave = .01 * math.sin(x * 17 + (1 if s > 0 else 3)) * min(1, abs(s) / .3)
        return x, y, z + math.copysign(wave + .004, s)
    parts = [surf(12, 30, under, CLOTH + cloth, .008)]
    tint(parts[0], lambda p, c: c * (.88 + .2 * soft_noise(p.x * 7, p.y * 6, p.z)) if p.y > -.36 else Vector(kit._linear("#a8823c")) * (.7 + .3 * (math.sin(p.x * 160) > 0)))

    def seat(u, v):
        s, x = (v - .5) * .66, (u - .5) * .42
        e = (2 * (u - .5)) ** 2
        narrow = 1 - .22 * ease(.1, .33, abs(s))
        lift = .028 + .035 * e * (1 - min(1, abs(s) / .16)) + .012 * (1 - e) * math.exp(-((abs(s) - .12) / .05) ** 2)
        y, z = bent(s, .09 + lift, .25)
        return x * narrow, y, z
    leather = surf(14, 26, seat, LEATHER + "#5b3a22", .02)
    tint(leather, lambda p, c: c * (1.25 - .5 * ease(.05, .2, abs(p.x)) + .25 * soft_noise(p.x * 9, p.y * 8, p.z * 8)))
    parts.append(leather)
    for i in (-1, 1):
        for k in (-1, 1):
            path = [(i * .155, .1, k * .07), (i * .175, .16, k * .092), (i * .2, .205, k * .1), (i * .222, .235, k * .096)]
            horn = tube(path, .034, LEATHER + "#6b452a", sides=9, smooth=2)
            top = Vector(path[-1])
            foot = Vector(path[0])
            for dot in horn.data.vertices:
                at = Vector((dot.co.x, dot.co.z, -dot.co.y))
                t = max(0, min(1, (at - foot).dot(top - foot) / (top - foot).length_squared))
                mid = foot.lerp(top, t)
                dot.co = game(*(mid + (at - mid) * (1.15 - .62 * t)))
            parts.append(horn)
            parts.append(lathe([(0, 0), (.014, .002), (.017, .009), (.012, .017), (0, .02)], "#a8823c r0.35 m0.85", at=(i * .219, .226, k * .096), turn=(k * 4, 0, -i * 42), sides=9))
        # A strap down each side, with its buckle
        def strap(u, v, i=i):
            y, z = bent(i * (.12 + .33 * v), .112, .25)
            return (u - .5) * .03, y, z + i * .012
        parts.append(surf(2, 8, strap, LEATHER + "#3a2416", .005))
        y, z = bent(i * .37, .112, .25)
        parts.append(tube([(-.023, y + .018, z + i * .02), (.023, y + .018, z + i * .02), (.023, y - .018, z + i * .026), (-.023, y - .018, z + i * .026), (-.023, y + .018, z + i * .02)], .0035, "#a8823c r0.35 m0.85", sides=5))
    return shade(parts, .09, .55, 16)


# --- Green things

GREENS = ("#46603a", "#58743f", "#39502f", "#66824a")


def leaves(places, finish="#ffffff r0.75"):
    """Leaves folded along the middle: (foot, way, up, length, width, color) for each."""
    dots, faces, colors = [], [], []
    for foot, way, up, long, wide, tone in places:
        foot, way = Vector(foot), Vector(way).normalized()
        side = way.cross(Vector(up)).normalized()
        up = side.cross(way)
        n = len(dots)
        for a, b, c in ((0, 0, 0), (.32, -.5, .1), (.3, 0, .02), (.32, .5, .1), (.7, -.36, .03), (.68, 0, -.05), (.7, .36, .03), (1, 0, -.18)):
            dots.append(foot + way * a * long + side * b * wide + up * c * long)
            colors.append(dark(tone, .16) if b == 0 else tone)
        for f in ((0, 2, 1), (0, 3, 2), (1, 2, 5, 4), (2, 3, 6, 5), (4, 5, 7), (5, 6, 7)):
            faces.append([n + q for q in f])
            faces.append([n + q for q in f[::-1]])
    # The two faces of a leaf must not share points, or their light would cancel out.
    split_dots, split_faces, split_colors = [], [], []
    for start in range(0, len(faces), 2):
        for face in faces[start:start + 2]:
            split_faces.append([len(split_dots) + i for i in range(len(face))])
            split_dots += [dots[i] for i in face]
            split_colors += [colors[i] for i in face]
    return raw(split_dots, split_faces, split_colors, finish)


def bush(seed, tall, wide, count, blooms=0):
    """What grows in a pot whose earth is at the origin."""
    pick = random.Random(seed)
    stems, spots, flowers = [], [], []
    many = 9
    for i in range(many):
        a = math.tau * i / many + pick.uniform(-.3, .3)
        lean, high = pick.uniform(.25, 1) * wide, tall * pick.uniform(.66, 1)
        path = [(math.cos(a) * lean * t ** 1.4 + .012 * math.cos(a), high * t, math.sin(a) * lean * t ** 1.4 + .012 * math.sin(a)) for t in (0, .35, .7, 1)]
        stems.append(tube(path, .0035, "#5a4a30 r0.75", sides=4, caps=False))
        each = count // many
        for k in range(each):
            t = .22 + .8 * (k + pick.random()) / each
            foot = [p + (q - p) * min(1, (t - .0) % .3 / .3) for p, q in zip(path[min(2, int(t / .34))], path[min(3, int(t / .34) + 1)])]
            b = k * 2.4 + pick.uniform(-.4, .4)
            way = (math.cos(b) + .5 * math.cos(a), pick.uniform(.1, .7), math.sin(b) + .5 * math.sin(a))
            spots.append((foot, way, (0, 1, 0), pick.uniform(.042, .06), pick.uniform(.022, .03), pick.choice(GREENS)))
        if i < blooms:
            flowers.append((path[-1], a))
    out = [*stems, leaves(spots)]
    for at, a in flowers:  # A rose is petals round petals.
        petals = []
        for ring, (n, tilt, long) in enumerate(((3, 1.6, .02), (5, .8, .026), (6, .25, .03))):
            for i in range(n):
                b = math.tau * (i + .5 * ring) / n + a
                petals.append(((at[0], at[1] - .002, at[2]), (math.cos(b), tilt, math.sin(b)), (-math.cos(b) * tilt, 1, -math.sin(b) * tilt), long, .026, ("#8c1d1c", "#a5281f", "#b8382a")[ring]))
        out.append(leaves(petals))
    return out


def swag(wide=.42, sag=.07, seed=3):
    """A small garland between two nails, tied with red at both ends. It hangs from y = 0 at its ends."""
    pick = random.Random(seed)
    at = lambda t: ((t - .5) * wide, -sag * (1 - (2 * t - 1) ** 2), .014)
    spots = []
    for i in range(52):
        t = i / 51
        p, q = Vector(at(max(0, t - .02))), Vector(at(min(1, t + .02)))
        way = (q - p).normalized()
        a = i * 2.4
        spots.append((at(t), (way.x + .2, way.y + .75 * math.sin(a), .75 * math.cos(a) * (1 if math.cos(a) > 0 else .2)), (0, .3, 1), pick.uniform(.03, .042), pick.uniform(.013, .018), pick.choice(GREENS)))
    out = [leaves(spots), tube([at(i / 8) for i in range(9)], .005, "#4d5a34 r0.75", sides=5)]
    for side in (0, 1):
        x, y, z = at(side)
        for k in (-1, 1):
            out.append(surf(1, 5, lambda u, v, k=k: (x + (u - .5) * .014 + k * .012 * v + .004 * math.sin(v * 7), y - v * .085, z + .012 + .006 * math.sin(v * 9 + k)), "#7a1d18 r0.75", .002))
        out.append(lathe([(0, -.009), (.009, -.004), (.009, .004), (0, .009)], "#7a1d18 r0.75", at=(x, y, z + .01), sides=7))
    return out


def moss(seed, wide, high):
    """A cushion of moss on a wall at z = 0, thickest in the middle, running down with the damp."""
    cells = (16, 12)

    def where(u, v):
        x, y = u * 2 - 1, v * 2 - 1
        edge = 1 - math.hypot(x, y * (1.1 if y > 0 else .85)) + .42 * soft_noise(x * 2.1 + seed, y * 1.4, 2)
        lump = max(0, edge) ** .5 * (.02 + .012 * soft_noise(x * 5, y * 5, seed) + .006 * soft_noise(x * 13, y * 13, seed))
        return x * wide / 2, high / 2 + y * high / 2, lump - (.006 if edge <= 0 else 0)
    made = surf(*cells, where, "#5d6b45 r0.95", 0)
    lost = bmesh.new()
    lost.from_mesh(made.data)
    bmesh.ops.delete(lost, geom=[f for f in lost.faces if all(-v.co.y < 0 for v in f.verts)], context="FACES")
    lost.to_mesh(made.data)
    lost.free()
    greens = [Vector(kit._linear(c)) for c in ("#3f4c2c", "#5f7040", "#7d8a50")]
    tint(made, lambda p, c: greens[0].lerp(greens[1], ease(.004, .02, p.z)).lerp(greens[2], max(0, soft_noise(p.x * 30, p.y * 30, seed)) * .9))
    return [made]


# --- What stands about

def rope_coil(r=.13, turns=5, thick=.021):
    """A thick rope laid down in a coil, 0.3 across, its end lying out on the floor."""
    path = []
    for i in range(int(turns * 30) + 1):
        a = math.tau * i / 30
        path.append(((r + .008 * math.sin(a * .7 + 1)) * math.cos(a), thick + i / 30 * thick * 1.72 + .003 * math.sin(a * 2), (r + .008 * math.sin(a * .7 + 1)) * math.sin(a)))
    a = 0
    tail = [(r + .02, thick, -.1), (r + .05, thick, -.2), (r + .13, thick, -.24)]
    line = tube([tail[2], tail[1], tail[0], *path], thick, "#8f7850 r0.95", sides=9)
    twist = lambda p: math.atan2(p.z, p.x) * r * 150 + math.hypot(math.hypot(p.x, p.z) - r, 0) * 160 + p.y * 130
    tint(line, lambda p, c: c * (.72 + .5 * (math.sin(twist(p)) * .5 + .5)))
    out = [line]
    for i in range(3):  # Whipping on the loose end
        out.append(lathe([(thick + .001, 0), (thick + .004, .004), (thick + .001, .008)], "#4a3a26 r0.95", at=(r + .125 - i * .009, thick, -.236 + i * .004), turn=(0, 25, 90), sides=9))
    return shade(out, .05, .6, 14)


def embers():
    """Charcoal in a brazier 0.72 across. Some of it still glows."""
    pick = random.Random(5)
    out = [lathe([(0, .012), (.2, .008), (.33, 0)], "#8a220a r0.9 g0.6", sides=18), lathe([(0, .02), (.12, .022), (.2, .0)], "#3a302c r0.95", sides=14)]
    for i in range(34):
        a, far = i * 2.4, .31 * math.sqrt((i + .5) / 34)
        size = pick.uniform(.045, .08)
        lit = i in (3, 7, 12, 18, 25, 30)
        lump = box((size, size * .7, size * .85), (0, 0, 0), "#ff5a1c r0.9 g1.6" if lit else pick.choice(("#231c19 r0.95", "#2e2522 r0.95", "#4a413c r0.95")), r=size * .16, steps=1)
        for dot in lump.data.vertices:
            dot.co *= 1 + .5 * noise.noise(dot.co * 26 + Vector((i, 0, 0)))
        lump.data.shade_flat()
        lump.matrix_world = Matrix.Translation(game(math.cos(a) * far, .012 + (.31 - far) * .12, math.sin(a) * far)) @ turned(pick.uniform(-30, 30), pick.uniform(0, 180), pick.uniform(-30, 30))
        out.append(lump)
    bpy.context.view_layer.update()
    return out


def wicker_tub():
    """A round basket, 0.5 across the top and 0.34 high."""
    out, straw = [], ("#a5834c", "#8d6f42", "#b8945a")
    r = lambda y: .185 + .062 * (y / .33) ** .8
    n = 40  # Four steps for each time a strand goes behind a stake and out again
    weave = lambda i, k: .008 * math.sin(math.tau * i / 4 + math.pi * k + .6)
    for k in range(9):
        y = .012 + k * .036
        path = [((r(y) + weave(i, k)) * math.cos(math.tau * i / n), y + .002 * math.sin(i), (r(y) + weave(i, k)) * math.sin(math.tau * i / n)) for i in range(n + 1)]
        ring = tube(path, .0185, straw[k % 3] + " r0.95", sides=4, caps=False)
        out.append(ring)
    inner = lathe([(0, .02), (.17, .02), (.225, .33)], "#5e4729 r0.95", sides=20)
    outer = lathe([(0, 0), (.18, 0), (.238, .325)], "#6d5230 r0.95", sides=20)
    rim = [((r(.33) + .004) * math.cos(math.tau * i / 26), .335, (r(.33) + .004) * math.sin(math.tau * i / 26)) for i in range(27)]
    out += [inner, outer, tube(rim, .019, "#b8945a r0.95", sides=6, caps=False)]
    tint(out[-1], lambda p, c: c * (.75 + .45 * (math.sin(math.atan2(p.z, p.x) * 26) > 0)))
    return shade(out, .04, .55, 14)


def cap(tone, seed, squash=1.0):
    """A felt cap as freedmen wore them, dropped on the floor."""
    outline = [(.088, .012), (.099, 0), (.106, .01), (.1, .03), (.093, .055), (.076, .088), (.05, .114), (.022, .128), (0, .131)]
    thing = lathe(outline, CLOTH + tone, sides=18)

    def how(p):
        a, up = math.atan2(p.z, p.x), p.y / .13
        r = 1 + .1 * math.sin(a * 2 + seed) * (1 - .3 * up) + .035 * math.sin(a * 5 + seed * 3) * up
        dent = .035 * math.exp(-(((p.x - .03 * math.cos(seed)) / .04) ** 2 + ((p.z - .03 * math.sin(seed)) / .055) ** 2)) * up
        return Vector((p.x * r + .03 * up * up * math.cos(seed * 2), (p.y - dent) * squash + .008 * math.sin(a * 3 + seed) * (1 - up), p.z * r + .03 * up * up * math.sin(seed * 2)))
    bend(thing, how)
    modify(thing, "SOLIDIFY", thickness=.005, offset=-1)
    tint(thing, lambda p, c: c * (.85 + .25 * soft_noise(p.x * 12, p.y * 12, p.z * 12 + seed)) * (.72 if .024 < p.y / squash < .034 else 1))
    return shade([thing], .06, .5, 14)


def stool_down():
    """A stool pushed over: it lies on the edge of its seat and two of its feet, the seat's top to -Z."""
    out = [box((.42, .045, .3), (0, .4, 0), OAK + "#8a6238", r=.012)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(lathe([(0, 0), (.015, 0), (.021, .06), (.016, .15), (.021, .3), (.017, .405), (0, .405)], OAK + "#7a5430", at=(sx * .185, 0, sz * .115), turn=(sz * -5, 0, sx * 6), sides=9))
        out.append(lathe([(0, 0), (.009, 0), (.013, .1), (.009, .22), (0, .22)], OAK + "#7a5430", at=(sx * .172, .16, -.11), turn=(90, 0, 0), sides=8))
    turn = Matrix.Translation(game(0, .152, 0)) @ turned(-90 - 4, 0, 0) @ Matrix.Translation(game(0, -.2, 0))
    for one in out:
        one.matrix_world = turn @ one.matrix_world
    bpy.context.view_layer.update()
    low = min((one.matrix_world @ v.co).z for one in out for v in one.data.vertices)
    for one in out:
        one.matrix_world = Matrix.Translation((0, 0, -low)) @ one.matrix_world
    bpy.context.view_layer.update()
    return shade(out, .08, .5, 14)


def pad(size, at, tone, bulge, turn=(0, 0, 0), buttons=()):
    """An upholstered cushion with buttons sunk in it. `size` is its width, thickness and depth."""
    w, h, d = size
    thing = box((w, h, d), (0, -h / 2, 0), CLOTH + tone, r=h * .3)
    modify(thing, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")

    def how(p):
        if p.y > h * .2:
            p.y += bulge * (1 - (2 * p.x / w) ** 4) * (1 - (2 * p.z / d) ** 4)
            for bx, bz in buttons:
                p.y -= bulge * .95 * math.exp(-((p.x - bx) ** 2 + (p.z - bz) ** 2) / .0011)
        return p
    bend(thing, how)
    modify(thing, "DECIMATE", ratio=.16)
    thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    knobs = [lathe([(0, 0), (.011, 0), (.009, .005), (0, .007)], GILT_BRIGHT, at=(bx, h / 2 + bulge * .2, bz), sides=8) for bx, bz in buttons]
    for one in knobs:
        one.matrix_world = thing.matrix_world @ one.matrix_world
    bpy.context.view_layer.update()
    return [thing, *knobs]


def throne():
    """Caesar's chair as the players have it: carved and gilded in front, and packing-case behind."""
    red = "#74191a"
    out = [box((.78, .1, .72), (0, 0, 0), OAK + "#4a2f1e", r=.012), box((.72, .035, .66), (0, .1, 0), GILDED, r=.012)]
    out += [box((.6, .2, .5), (0, .14, -.03), GILDED, r=.01), box((.66, .06, .58), (0, .34, -.02), GILDED, r=.02)]
    # A laurel wreath carved on the front of the seat, between two fluted ends
    ring = []
    for i in range(26):
        a = math.tau * i / 26
        ring.append(((.072 * math.cos(a), .24 + .072 * math.sin(a), .226), (-math.sin(a) + .5 * math.cos(a) * (-1) ** i, math.cos(a) + .5 * math.sin(a) * (-1) ** i, .25), (0, 0, 1), .042, .017, "#c2933a"))
    out.append(leaves(ring, "#ffffff r0.35 m0.75"))
    out += [box((.014, .15, .012), (sx * (.15 + .032 * i), .165, .221), GILT_BRIGHT, r=.005) for sx in (-1, 1) for i in range(4)]
    for sx in (-1, 1):
        out.append(lathe([(0, 0), (.05, 0), (.056, .02), (.036, .045), (.03, .06), (.044, .1), (.044, .13), (.03, .2), (.028, .22), (.045, .24), (.045, .27), (.03, .3), (.028, .33), (.04, .42), (.03, .5), (.036, .54), (.036, .575), (0, .575)], GILT_BRIGHT, at=(sx * .3, .135, .25), sides=14))
        # The arm rolls over at the front
        out.append(tube([(sx * .3, .73, -.28), (sx * .305, .745, -.12), (sx * .31, .72, .08), (sx * .31, .73, .22), (sx * .31, .755, .29), (sx * .31, .745, .335), (sx * .31, .71, .335)], .03, GILT_BRIGHT, sides=9, smooth=3))
        for k in (-1, 1):
            out.append(lathe([(0, 0), (.044, 0), (.044, .006), (.03, .01), (.026, .006), (.012, .006), (.01, .014), (0, .015)], GILT_BRIGHT, at=(sx * .31 + k * .025, .725, .305), turn=(0, 0, -k * 90), sides=14))
        out.append(pad_arm := box((.052, .03, .3), (sx * .308, .748, -.04), CLOTH + red, r=.013))
        # The stiles of the back, with a finial on each
        out.append(box((.075, 1.02, .065), (sx * .295, .38, -.285), GILDED, r=.012))
        out.append(box((.022, .9, .012), (sx * .295, .44, -.25), GILT_BRIGHT, r=.005))
        out.append(lathe([(0, 0), (.046, 0), (.05, .015), (.03, .03), (.024, .045), (.05, .075), (.056, .105), (.044, .14), (.02, .165), (.014, .185), (0, .2)], GILT_BRIGHT, at=(sx * .295, 1.4, -.285), sides=14))
    crest = [(-.26, 0), (.26, 0), (.26, .1), (.2, .115), (.15, .17), (.09, .2), (.05, .26), (0, .28), (-.05, .26), (-.09, .2), (-.15, .17), (-.2, .115), (-.26, .1)]
    out += [cut_out(crest, .05, GILDED, at=(0, 1.3, -.285), r=.012), cut_out([(x * .8, y * .78 + .022) for x, y in crest], .02, GILT_BRIGHT, at=(0, 1.3, -.256), r=.006), box((.54, .07, .05), (0, .43, -.285), GILDED, r=.01)]
    out.append(lathe([(0, 0), (.034, 0), (.036, .008), (.022, .016), (0, .018)], "#74191a r0.35", at=(0, 1.43, -.24), turn=(90, 0, 0), sides=14))
    out += pad((.52, .085, .5), (0, .425, .0), red, .035, buttons=[(x, z) for x in (-.13, .13) for z in (-.11, .11)] + [(0, 0)])
    out += pad((.51, .05, .82), (0, .9, -.262), red, .035, turn=(90, 0, 0), buttons=[(x, z) for z in (-.24, 0, .24) for x in (-.11, .11)] + [(0, z) for z in (-.12, .12)])
    # Behind: boards and two battens
    out += [box((.17, 1.34, .016), (-.262 + .175 * i, .06, -.335), OAK + ("#b08a5c", "#a47c50", "#ba9566", "#a8845a")[i], r=.002, steps=1) for i in range(4)] + [box((.68, .06, .02), (0, y, -.352), OAK + "#9c7448", r=.003, steps=1) for y in (.3, 1.1)]
    return shade(out, .1, .6, 18)


# --- For the players

def beard(tone, seed):
    """A false beard on a line, as it hangs from its two ear loops. Its top is at the origin."""
    def where(u, v):
        a = (u * 2 - 1) * 1.85  # Round the jaw from ear to ear, and out from the mouth
        chin = max(0, math.cos(a * .85)) ** 1.6
        thick = .02 + .028 * min(1, (1.85 - abs(a)) / .5) + .092 * chin * (1 + .1 * math.sin(a * 9 + seed))
        r = .034 + .02 * abs(math.sin(a)) + v * thick
        lock = .0055 * math.sin(a * 17 + 2.6 * math.sin(v * 4 + seed)) * (.3 + .7 * v)
        swell = math.sin(math.pi * min(1, .12 + v * .84)) ** .6
        return r * math.sin(a) * .98 + .004 * math.sin(v * 7 + seed), -.056 - r * math.cos(a), .004 + .026 * swell * (.5 + .5 * math.cos(a)) + .012 * math.cos(a) + lock
    main = surf(34, 9, where, "#ffffff r0.95", .005)
    deep, pale = Vector(kit._linear(dark(tone, .45))), Vector(kit._linear(mix(tone, "#ffffff", .22)))
    tint(main, lambda p, c: deep.lerp(pale, .5 + .5 * math.sin(math.atan2(p.x, -p.y - .05) * 21 + 2 * math.sin(-p.y * 40 + seed)) * .7 + .25 * soft_noise(p.x * 40, p.y * 16, seed)))
    out = [main]
    for side in (-1, 1):  # The mustache, and the loops of thread
        tip = tube([(side * .002, -.034, .036), (side * .022, -.032, .04), (side * .044, -.044, .036), (side * .06, -.066, .03)], .0125, "#ffffff r0.95", sides=7, smooth=2)
        for dot in tip.data.vertices:
            far = min(1, abs(dot.co.x) / .062)
            at = Vector((side * abs(dot.co.x), 0, 0))
            mid = Vector((dot.co.x, -(along(far, (0, .036), (.45, .04), (.8, .034), (1, .024))), along(far, (0, -.034), (.45, -.032), (.8, -.046), (1, -.066))))
            dot.co = mid + (dot.co - mid) * (1.05 - .8 * far * far)
        tint(tip, lambda p, c: deep.lerp(pale, .55 + .4 * math.sin(p.y * 500 + p.z * 300)))
        out.append(tip)
        out.append(tube([(side * .066, -.03, .002), (side * .05, -.006, .002), (side * .02, .008, 0)], .0014, "#cfc3a4 r0.95", sides=4, smooth=1))
    return shade(out, .03, .4, 12)


def lute():
    """A lute standing on the end of its belly, its strings to +Z. 0.8 high."""
    out = []
    half = lambda y: .15 * max(0, along(y, (0, .02), (.03, .5), (.1, .9), (.17, 1), (.26, .88), (.34, .58), (.4, .28), (.43, .17)))
    outline = [(half(.43 * i / 18), .43 * i / 18) for i in range(19)]
    outline = [*outline, *[(-x, y) for x, y in outline[::-1]]]
    out.append(cut_out(outline, .006, OAK + "#dcae6c", at=(0, 0, .018), r=.0015))
    ribs = ("#8a4a20", "#a86a34", "#7a3e1a")

    def bowl(u, v):
        a = math.pi * u
        y = .43 * v
        h = half(y)
        return math.cos(a) * h, y, .015 - math.sin(a) ** .85 * h * .82
    back = surf(18, 14, bowl, "#ffffff r0.35", 0)
    tone = [Vector(kit._linear(c)) for c in ribs]
    for face in back.data.polygons:
        k = (face.index % 18) // 2
        for i in face.loop_indices:
            back.data.color_attributes["Color"].data[i].color = (*tone[k % 3], 1)
    out.append(back)
    # The rose is cut through and backed with dark cloth
    out.append(lathe([(0, 0), (.044, 0), (.044, .001), (0, .001)], "#1e120b r0.95", at=(0, .245, .0212), turn=(90, 0, 0), sides=24))
    out.append(lathe([(.044, 0), (.05, 0), (.05, .0022), (.044, .0022)], OAK + "#5a3218", at=(0, .245, .021), turn=(90, 0, 0), sides=24))
    for i in range(6):
        a = math.tau * i / 6
        out.append(tube([(.022 * math.cos(a) + .022 * math.cos(math.tau * k / 9), .245 + .022 * math.sin(a) + .022 * math.sin(math.tau * k / 9), .0225) for k in range(10)], .0014, OAK + "#c89a5c", sides=4, caps=False))
    out.append(box((.056, .345, .02), (0, .385, .012), OAK + "#4a2c18", r=.006))
    out.append(box((.05, .3, .004), (0, .4, .0235), "#231610 r0.35", r=.001, steps=1))
    for i in range(8):
        out.append(tube([(-.026, .475 + .031 * i - .0009 * i * i, .0265), (.026, .475 + .031 * i - .0009 * i * i, .0265)], .0012, "#e6dcc0 r0.35", sides=4))
    head = (-68, 0, 0)
    out.append(box((.05, .17, .02), (0, .728, .006), OAK + "#4a2c18", r=.004, turn=head))
    for i in range(6):
        y, z = .742 + .0105 * i, -.018 - .0235 * i
        for side in (-1, 1):
            out.append(lathe([(0, 0), (.003, 0), (.0035, .02), (.007, .03), (.0075, .042), (.003, .05), (0, .05)], OAK + "#2c1a10", at=(side * .022, y, z), turn=(0, 0, -side * 90), sides=7))
    out.append(box((.13, .009, .01), (0, .088, .025), OAK + "#3a2010", r=.003))
    out.append(box((.052, .006, .008), (0, .729, .021), "#e6dcc0 r0.35", r=.001, steps=1))
    for i in range(6):
        out.append(tube([(-.045 + .018 * i, .092, .0315), (-.019 + .0076 * i, .732, .0285)], .0007, "#efe6cc r0.35", sides=3, caps=False))
    return shade(out, .04, .4, 14)


def hat_felt():
    """A wide old hat pulled down about the ears."""
    thing = lathe([(.1, -.07), (.15, -.082), (.215, -.1), (.217, -.093), (.15, -.074), (.106, -.056), (.104, -.02), (.1, .018), (.082, .048), (.045, .06), (0, .056)], CLOTH + "#4a3a2c", sides=32)

    def how(p):
        a, far = math.atan2(p.z, p.x), math.hypot(p.x, p.z)
        out = ease(.11, .21, far)
        return Vector((p.x, p.y - out * (.035 * math.sin(a * 2 + .6) + .02 * math.sin(a * 3 + 2)) - .02 * out - (.022 * math.exp(-(p.x / .025) ** 2) if p.y > .02 else 0), p.z))
    bend(thing, how)
    band = lathe([(.106, -.058), (.112, -.054), (.111, -.034), (.104, -.03)], CLOTH + "#241a12", sides=24)
    tint(thing, lambda p, c: c * (.85 + .3 * soft_noise(p.x * 12, p.y * 12, p.z * 12)))
    return shade([thing, band], .06, .5, 16)


def hat_feather():
    """A soft plum bonnet with a slashed brim and a long white plume."""
    thing = lathe([(.1, -.066), (.17, -.074), (.196, -.066), (.196, -.058), (.17, -.056), (.11, -.05), (.128, -.02), (.138, .008), (.122, .036), (.07, .05), (0, .046)], CLOTH + "#7c2f56", sides=40)

    def how(p):
        a, far = math.atan2(p.z, p.x), math.hypot(p.x, p.z)
        puff = .09 * math.sin(a * 10) * ease(-.045, .0, p.y) * ease(.05, .12, far)
        return Vector((p.x * (1 + puff * .5) - .012 * ease(-.04, .04, p.y), p.y + .014 * math.sin(a * 2) * ease(.12, .19, far) + .004 * math.sin(a * 10) * ease(-.03, .03, p.y), p.z * (1 + puff * .5)))
    bend(thing, how)
    out = [thing, lathe([(.108, -.054), (.116, -.05), (.115, -.034), (.108, -.03)], CLOTH + "#c9a04a", sides=24)]
    spine = [Vector(p) for p in ((.112, -.045, .03), (.168, .04, .0), (.186, .13, -.07), (.15, .2, -.16), (.07, .21, -.25), (-.01, .17, -.31))]
    at = lambda t: spine[min(4, int(t * 5))].lerp(spine[min(5, int(t * 5) + 1)], t * 5 - min(4, int(t * 5)))

    def plume(u, v):
        s, t = u * 2 - 1, v
        p = at(min(1, t))
        wide = .055 * math.sin(math.pi * min(1, .12 + t * .86)) ** .7 * (1 + .16 * (-1) ** round(v * 26))
        side = Vector((.35, .1, .5)).normalized()
        return p + side * s * wide + Vector((0, -.03 * s * s, 0))
    feather = surf(4, 26, plume, CLOTH + "#efe6cc", .003)
    out += [feather, tube([tuple(p + Vector((0, .003, 0))) for p in spine], .003, CLOTH + "#d8caa4", sides=5, smooth=2)]
    return shade(out, .05, .35, 14)


def hooded(tone, long, thin=False):
    """A hood over a head whose crown is at the origin, open in front and spreading on the shoulders."""
    def where(u, v):
        a = (u - .5) * 2 * (2.28 if v < .62 else 2.28 + .1 * (v - .62))  # Round the back from one edge to the other
        t = v
        if t < .3:  # The crown
            q = t / .3 * math.pi / 2
            r, y = .118 * math.sin(q), .022 + .115 * (math.cos(q) - 1)
        else:
            down = (t - .3) / .7
            r = along(down, (0, .118), (.3, .112), (.45, .115), (1, .2 if thin else .23))
            y = -.093 - down * long
        fold = .014 * ease(.45, 1, t) * math.sin(a * 7 + (2 if thin else 0)) + .004 * math.sin(a * 13 + t * 6)
        back = .035 * math.exp(-((t - .18) / .12) ** 2) * max(0, math.cos(a))  # The point falls back
        r += fold + back
        x, z = r * math.sin(a), -r * math.cos(a) * 1.12 - .012
        if abs(u - .5) > .46 and .12 < t < .62:  # The edge is turned back
            x *= 1.05
        return x, y - back * .3, z
    made = surf(30, 22, where, CLOTH + tone, .004)
    tint(made, lambda p, c: c * (.85 + .25 * soft_noise(p.x * 8, p.y * 7, p.z * 8)))
    return shade([made], .06, .5, 14)


def hat_helmet():
    """A tin helmet with cheek pieces and a red crest. Its crown is at the origin."""
    tin, out = "#a8873c r0.35 m0.75", []
    shell = lathe([(.112, -.1), (.119, -.1), (.12, -.06), (.112, -.012), (.09, .024), (.05, .044), (0, .05)], tin, sides=28)
    neck = surf(16, 4, lambda u, v: ((.117 + .055 * v) * math.sin((u - .5) * 2.4), -.095 - .035 * v + .008 * v * v, -(.117 + .055 * v) * math.cos((u - .5) * 2.4)), tin, .004)
    brow = tube([(.121 * math.sin(a), -.052 + .012 * math.cos(a * 2), .124 * math.cos(a)) for a in [(-1.5 + 3 * i / 12) for i in range(13)]], .007, tin, sides=6)
    out += [shell, neck, brow]
    for side in (-1, 1):
        flap = [(-.03, 0), (.034, 0), (.036, -.05), (.02, -.075), (.024, -.1), (.0, -.125), (-.022, -.095), (-.032, -.045)]
        out.append(cut_out(flap[::-1], .004, tin, at=(side * .112, -.095, .035), turn=(0, 90, side * 6), r=.0015))
        out.append(lathe([(0, 0), (.011, 0), (.009, .005), (0, .006)], "#c9a85a r0.35 m0.75", at=(side * .118, -.09, .035), turn=(0, 0, -side * 90), sides=8))
    crest = [(.205 * math.cos(a) + .008 * (-1) ** i, .205 * math.sin(a) * .92 + .008 * (-1) ** i) for i, a in enumerate(math.pi * (.1 + .98 * k / 30) for k in range(31))]
    inside = [(.118 * math.cos(a), .115 * math.sin(a)) for a in (math.pi * (1.08 - .98 * k / 12) for k in range(13))]
    comb = cut_out([*crest, *inside], .03, "#8c1f22 r0.95", at=(0, -.062, -.0), turn=(0, -90, 0), r=.006)
    tint(comb, lambda p, c: c * (.65 + .6 * (math.sin(math.atan2(p.y + .062, p.z) * 46) > 0)))
    out += [comb, tube([(0, -.06 + .118 * math.sin(a), .121 * math.cos(a)) for a in (math.pi * (.12 + .93 * k / 12) for k in range(13))], .012, tin, sides=6)]
    return shade(out, .05, .45, 14)


def hat_nightcap():
    """A linen nightcap with a turned-up edge, its point hanging to one side."""
    linen = CLOTH + "#d8d0bc"
    path = [(0, -.085), (.0, -.04), (.004, .012), (.03, .05), (.082, .055), (.128, .015), (.148, -.045), (.15, -.09)]
    sizes = (.108, .11, .096, .068, .046, .034, .024, .012)

    def where(u, v):
        t = v * 7
        k = min(6, int(t))
        f = t - k
        x, y = (path[k][i] + (path[k + 1][i] - path[k][i]) * f for i in (0, 1))
        r = sizes[k] + (sizes[k + 1] - sizes[k]) * f
        dx, dy = path[k + 1][0] - path[k][0], path[k + 1][1] - path[k][1]
        n = math.hypot(dx, dy)
        a = u * math.tau
        r *= 1 + .05 * math.sin(a * 5 + v * 8)
        return x + r * math.cos(a) * dy / n, y - r * math.cos(a) * dx / n, r * math.sin(a) * 1.06
    out = [surf(20, 16, where, linen, .003, ring=True)]
    out.append(lathe([(.106, -.1), (.118, -.098), (.122, -.075), (.117, -.055), (.11, -.054), (.108, -.09)], linen, sides=24))
    out.append(lathe([(0, 0), (.007, -.004), (.01, -.012), (.013, -.045), (.004, -.044), (0, -.04)], CLOTH + "#8a7a5c", at=(.15, -.085, 0), sides=9))
    tint(out[0], lambda p, c: c * (.88 + .2 * soft_noise(p.x * 14, p.y * 14, p.z * 14)))
    return shade(out, .05, .5, 14)


def hat_top():
    """A tall black hat of the poet's own day, with a silver buckle."""
    thing = lathe([(.1, -.068), (.165, -.072), (.178, -.066), (.178, -.06), (.165, -.062), (.107, -.052), (.102, .0), (.097, .06), (.096, .118), (.09, .13), (.06, .136), (0, .132)], CLOTH + "#262220", sides=32)
    bend(thing, lambda p: Vector((p.x + .012 * max(0, p.y), p.y + .012 * math.sin(math.atan2(p.z, p.x) * 2 + 1) * ease(.12, .17, math.hypot(p.x, p.z)) - (.012 * math.exp(-(p.x / .03) ** 2) if p.y > .12 else 0), p.z)))
    out = [thing, lathe([(.107, -.053), (.112, -.05), (.109, -.022), (.103, -.02)], CLOTH + "#5a4a2c", sides=24)]
    for w, h, y in ((.034, .005, -.022), (.034, .005, -.052)):
        out.append(box((w, h, .005), (0, y, .111), CLOTH + "#b9b4a4", r=.001, steps=1))
    out += [box((.005, .034, .005), (sx * .015, -.051, .111), CLOTH + "#b9b4a4", r=.001, steps=1) for sx in (-1, 1)]
    return shade(out, .05, .45, 14)


def lion():
    """The players' lion: a skin stuffed with straw on a wheeled board, facing +X, with a cloth over its head."""
    t = Toy((-7.4, .8, -3.2), (9.4, 12.2, 3.2), .1)
    clay = t.clay
    clay.bone((-3.9, 7.0, 0), (2.4, 7.2, 0), 2.0, 2.1, .6)
    clay.egg((-4.0, 7.0, 0), (1.9, 2.3, 1.9), .7)
    clay.egg((2.9, 7.4, 0), (2.0, 2.6, 2.0), .7)
    clay.egg((-.6, 5.9, 0), (2.6, 1.3, 1.5), .8)
    for s in (-1, 1):
        clay.chain([(-4.3, 6.4, s * 1.3, 1.25), (-3.7, 4.0, s * 1.35, .85), (-4.7, 2.5, s * 1.35, .55), (-4.5, 1.35, s * 1.35, .5)], .4)
        clay.egg((-4.05, 1.32, s * 1.35), (.95, .46, .62), .25)
        clay.chain([(3.1, 6.0, s * 1.35, 1.1), (3.2, 3.6, s * 1.4, .72), (3.3, 1.5, s * 1.4, .56)], .4)
        clay.egg((3.7, 1.32, s * 1.4), (.98, .46, .64), .25)
    clay.chain([(3.6, 8.4, 0, 1.6), (4.8, 9.6, 0, 1.5), (5.4, 10.0, 0, 1.5)], .6)
    clay.egg((5.7, 9.8, 0), (1.7, 1.5, 1.4), .4)
    clay.egg((7.1, 9.2, 0), (1.1, .85, .85), .4)
    t.seam(lambda x, y, z: z + .12 * np.sin(x * 3), .14, .1, lambda x, y, z: 6 - y, .3)
    t.seam(lambda x, y, z: x + .4, .12, .07, lambda x, y, z: y - 5)
    t.mark(lambda x, y, z: 5.4 - y - .12 * np.abs(x) + (np.abs(x) < 3) * .4 - 10 * (y < 4.6), "d8b273", .5)
    t.skin("b5853f", 1500, .95)
    out = soft(t.out, rough=.95)
    # The mane shows below the cloth, in tufts
    pick = random.Random(2)
    tufts = []
    for ring in range(4):
        n = 20
        for i in range(n):
            a = math.tau * (i + .5 * (ring % 2)) / n + pick.uniform(-.08, .08)
            r = .165 + .018 * ring
            x = .36 + .045 * ring
            foot = (x, .86 + .02 * ring + math.cos(a) * r * 1.1, math.sin(a) * r)
            tufts.append((foot, (-.75 - .1 * ring, math.cos(a) * .55 - .45, math.sin(a) * .6), (0, math.cos(a), math.sin(a)), pick.uniform(.15, .21), pick.uniform(.055, .08), pick.choice(("#6d4220", "#7d4e26", "#583418"))))
    out.append(leaves(tufts, "#ffffff r0.95"))
    path = [(-.55, .74, 0), (-.7, .78, .01), (-.82, .7, .03), (-.9, .55, .06), (-.98, .5, .09), (-1.05, .54, .1)]
    out.append(tube(path, .021, "#b5853f r0.95", sides=7, smooth=2))
    out.append(leaves([((-1.04, .535, .1), (-.8 + .3 * math.cos(i), .5 + .5 * math.sin(i * 2.4), .5 * math.cos(i * 2.4)), (0, 1, .1), .12, .045, "#6d4220") for i in range(9)], "#ffffff r0.95"))
    # The dust cloth: over the head, and down on both sides
    head = [(.52, 1.13, .17), (.66, 1.13, .16), (.78, 1.03, .11), (.85, .95, .075)]

    def cover(u, v):
        x = .4 + .5 * u
        top = along(x, (.4, 1.1), (.56, 1.165), (.68, 1.135), (.8, 1.03), (.9, .985))
        half = along(x, (.4, .2), (.58, .185), (.8, .13), (.9, .1))
        s = v * 2 - 1
        turn = max(-1, min(1, s / .55))
        fell = max(0, abs(s) - .55) / .45
        z = half * math.sin(turn * math.pi / 2) + math.copysign(.03 * fell, s) + math.copysign(.018 * math.sin(x * 38 + s) * fell, s)
        y = top - half * .95 * (1 - math.cos(turn * math.pi / 2)) - fell * (.2 + .03 * math.sin(x * 21))
        if u > .9:
            y -= .12 * (u - .9) / .1 * (1 - .4 * abs(s))
        return x + .01 * math.sin(s * 9), y, z
    cloth = surf(20, 26, cover, CLOTH + "#cfc3a4", .005)
    tint(cloth, lambda p, c: c * (.88 + .2 * soft_noise(p.x * 7, p.y * 7, p.z * 7)))
    out.append(cloth)
    for sx in (-1, 1):
        for z in (-.26, .26):
            wheel = lathe([(0, 0), (.06, 0), (.06, .028), (.045, .032), (.02, .032), (.018, .04), (0, .04)], OAK + "#4a2f1e", at=(sx * .5, .06, z), turn=(90 if z > 0 else -90, 0, 0), sides=16)
            out.append(wheel)
    for i in range(3):
        out.append(box((1.26, .032, .15), (0, .062, -.155 + .155 * i), OAK + ("#7a5430", "#6e4a2a", "#80592f")[i], r=.004, steps=1))
    straw = [tube([(x, .096, z), (x + .05 * math.cos(a), .1 + .01 * (i % 3), z + .05 * math.sin(a))], .0018, "#c9a862 r0.95", sides=3) for i, (x, z, a) in enumerate((pick.uniform(-.5, .5), pick.uniform(-.2, .2), pick.uniform(0, 6)) for _ in range(22))]
    out += straw
    return shade(out, .14, .55, 18)


def lying_books():
    """Nine books that hold up a corner of the bier: 0.455 high."""
    out, y, pick = [], 0, random.Random(4)
    tones = ("#6b1f1c", "#3d4a34", "#3b3550", "#7a5a2a", "#5a3a24")
    for i in range(9):
        w, h, d = pick.uniform(.21, .25), .0505, pick.uniform(.15, .175)
        turn = i * 37 + pick.uniform(-6, 6)
        tone = tones[i % 5]
        bits = [box((w - .01, h - .009, d - .012), (.003, .0045, 0), "#ded0ac r0.95", r=.001, steps=1)]
        bits += [box((w, .0045, d), (0, k, 0), LEATHER + tone, r=.0015, steps=1) for k in (0, h - .0048)]
        bits.append(lathe([(0, 0), (h * .5, 0), (h * .5, d), (0, d)], LEATHER + tone, at=(-w / 2 + .004, h / 2 - .0002, -d / 2), turn=(90, 0, 0), sides=10))
        for dot in bits[-1].data.vertices:
            dot.co.x *= .35
        for q in (.2, .5, .8):
            bits.append(box((.004, h * .92, .006), (-w / 2 - .0055, h * .04, -d / 2 + d * q), "#b8923f r0.35 m0.75", r=.001, steps=1))
        for one in bits:
            one.matrix_world = Matrix.Translation(game(0, y, 0)) @ turned(0, turn, 0) @ one.matrix_world
        out += bits
        y += h
    bpy.context.view_layer.update()
    return shade(out, .05, .5, 14)


def stage_rock():
    """A rock of plaster, made to be sat on: 1.5 wide, with a flat place at 0.49."""
    lumps = [((0, .0, 0), (.74, .5, .46)), ((-.42, .02, .1), (.44, .43, .38)), ((.44, .1, -.14), (.38, .6, .34)), ((.1, .0, .24), (.4, .42, .3))]
    out = []
    for i, (at, size) in enumerate(lumps):
        ball = bmesh.new()
        bmesh.ops.create_icosphere(ball, subdivisions=4, radius=1)
        mesh = bpy.data.meshes.new("rock")
        ball.to_mesh(mesh)
        ball.free()
        one = kit._add("rock", mesh, "#8f897b r0.95", smooth=False)
        for dot in mesh.vertices:
            p = Vector((dot.co.x * size[0], dot.co.z * size[1], dot.co.y * size[2]))
            p *= 1 + .16 * noise.noise(p * 3.1 + Vector((i, 0, 0))) + .09 * noise.noise(p * 7 + Vector((i, 2, 0))) + .035 * noise.noise(p * 19)
            p += Vector(at)
            if p.y > .44 and abs(p.x + .02) < .34 and abs(p.z - .1) < .26:
                p.y = .47 + .012 * noise.noise(p * 9)
            p.y = max(p.y, 0)
            dot.co = game(*p)
        modify(one, "DECIMATE", ratio=.6)
        sharpen(one, 50)
        out.append(one)
    greys = [Vector(kit._linear(c)) for c in ("#6e695e", "#a8a192", "#7f8268")]
    for one in out:
        tint(one, lambda p, c: greys[0].lerp(greys[1], ease(0, .8, p.y + .4 * soft_noise(p.x * 5, p.y * 5, p.z * 5))).lerp(greys[2], .6 * max(0, soft_noise(p.x * 2.5, p.y * 3, p.z * 2.5 + 7))))
    out += [box((.03, .42, .025), (x, 0, -.44), OAK + "#b08a5c", turn=(12, 0, 0), r=.003, steps=1) for x in (-.3, 0, .3)] + [box((.9, .03, .022), (0, y, -.45 + .07 * k), OAK + "#a47c50", r=.003, steps=1) for k, y in enumerate((.12, .3))]
    return shade(out, .16, .5, 16)


def bronze_hand():
    """The left hand of the statue that burns, 0.45 high and twice as large as life, its palm to +Z. It stands on a small foot."""
    import numpy as np
    import trimesh
    sys.path.insert(0, str(ROOT / "tools/finale"))
    from body import Body, triangles as faces_of
    body = Body(muscle=.4, weight=-.1)
    posed = body.pose({"arm_l": ((.2, -1, .1), (0, -.05, 1)), "curl_l": .06})
    at = body.at
    wrist, across = at["wrist.L"], at["finger5-1.L"] - at["finger2-1.L"]
    ahead = at["finger3-1.L"] - wrist
    ahead /= np.linalg.norm(ahead)
    across -= ahead * (across @ ahead)
    across /= np.linalg.norm(across)
    v = (posed - wrist) @ np.column_stack([across, ahead, np.cross(across, ahead)])
    faces = np.asarray(faces_of("body"))
    keep = (np.linalg.norm(v, axis=1) < .26) & (v[:, 1] > -.035)
    mesh = trimesh.Trimesh(v, faces[keep[faces].all(1)], process=False)
    mesh.remove_unreferenced_vertices()
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=True)
    trimesh.smoothing.filter_taubin(mesh, iterations=4)
    grown = mesh.vertices * 1.95 + (0, .11, 0)
    print("hand", mesh.bounds.round(3).tolist(), "thumb", (((at["finger1-3.L"] - wrist) @ np.column_stack([across, ahead, np.cross(across, ahead)])) * 1.95).round(3))
    for i in range(1, 6):
        print("tip", i, (((at[f"finger{i}-3.L"] - wrist) @ np.column_stack([across, ahead, np.cross(across, ahead)])) * 1.95 + (0, .11, 0)).round(3))
    data = bpy.data.meshes.new("hand")
    data.from_pydata([tuple(game(*p)) for p in grown], [], [tuple(int(i) for i in f) for f in mesh.faces])
    hand = kit._add("hand", data, "#5a4630 r0.35 m0.9", (0, 0, 0), (0, 0, 0))
    modify(hand, "DECIMATE", ratio=min(1, 4200 / triangles([hand])))
    foot = lathe([(0, 0), (.075, 0), (.08, .02), (.062, .032), (.056, .05), (.054, .085), (.0, .085)], "#5a4630 r0.35 m0.9", sides=28)
    return [hand, foot]


MAKE = {
    "awning_forum": lambda: awning(1.98, (2.47, -.5), (2.22, .74), ["#8a6a34", "#c9b68c"] * 4, loose=True),
    "awning_tiber": lambda: awning(1.95, (2.49, -.42), (2.26, .74), ["#b3a684"] * 5, drop=.15, tongues=2, trim="#5e6d3a"),
    "awning_brutus": lambda: awning(1.9, (2.03, .02), (1.87, .7), ["#a8966c"] * 5, drop=.12, tongues=0, wet=True),
    "hide_brown": lambda: hide("#6b4226", .5, 1.1, 1), "hide_tan": lambda: hide("#a87a48", .44, .92, 2), "hide_red": lambda: hide("#6d1719", .42, 1.0, 5),
    "tunic_peg": lambda: tunic("#a08a63", .5, .66, peg=True, belt="#4a2c1a", seed=1),
    "tunic_linen": lambda: tunic("#e4d8bc", seed=2), "tunic_pink": lambda: tunic("#d8a097", seed=4), "tunic_gray": lambda: tunic("#8f9aa0", .5, .8, seed=6),
    "wash_ochre": lambda: washed("#d9c8a0", .8, .85, seed=1), "wash_crimson": lambda: washed("#8a1318", .75, .92, seed=2), "wash_pink": lambda: washed("#e2bfb4", .7, .62, .2, seed=4), "wash_towel": lambda: washed("#e8dcc2", .32, .36, .14, seed=5), "wash_linen": lambda: washed("#cbbb94", .6, .66, .2, seed=7),
    "shawl": shawl, "sandals": sandals, "saddle_crimson": lambda: saddle("#4a1110"), "saddle_gray": lambda: saddle("#5a5648"),
    "bush_rose": lambda: bush(3, .27, .15, 126, 6), "bush_myrtle": lambda: bush(8, .24, .16, 153),
    "swag": swag, "moss_a": lambda: moss(1, .4, .32), "moss_b": lambda: moss(5, .3, .4), "moss_c": lambda: moss(9, .5, .2),
    "rope_coil": rope_coil, "embers": embers, "wicker_tub": wicker_tub,
    "cap_gray": lambda: cap("#8c8068", 1), "cap_brown": lambda: cap("#6d5a44", 2.4, .7), "cap_tan": lambda: cap("#a39471", 4, .85), "cap_wine": lambda: cap("#75323a", 5.2, .6), "cap_green": lambda: cap("#5a6250", .4, .9),
    "stool_down": stool_down, "throne": throne,
    "beard_brown": lambda: beard("#6b4a30", 0), "beard_gray": lambda: beard("#8d8a84", 2), "beard_black": lambda: beard("#2a1c16", 1), "beard_red": lambda: beard("#a5532a", 4), "beard_white": lambda: beard("#d8d0bc", 3),
    "lute": lute, "hat_felt": hat_felt, "hat_feather": hat_feather, "hat_hood": lambda: hooded("#4d463c", .26), "hat_veil": lambda: hooded("#dfe6d2", .5, True), "hat_helmet": hat_helmet, "hat_nightcap": hat_nightcap, "hat_top": hat_top,
    "lion": lion, "lying_books": lying_books, "stage_rock": stage_rock, "bronze_hand": bronze_hand,
}


if __name__ == "__main__":
    start()
    words = sys.argv[1:]
    asked = [w for w in words if not w.startswith("--")]
    made = {name: make() for name, make in MAKE.items() if not asked or any(a in name for a in asked)}
    for name, things in made.items():
        print(name, triangles(things))
    if "--look" in words:
        (ROOT / "out/look").mkdir(parents=True, exist_ok=True)
        sheet_of(made, ROOT / "out/look/rome_things.jpg")
    else:
        pack("art/models/rome_things", made, "Awnings, hides, tunics and washing, sandals, saddles, potted plants, caps, and the players' hats, beards, lute, throne and lion", "tools/rome/things.py")
