#!/usr/bin/env python3
"""Shapes the hospital's clothes and linen into art/models/hospital_clothes/.

  python3 tools/hospital/clothes.py [--look FILE.jpg NAME ...]

Coats, capes and gowns hang from the origin and face +Z. Folded things and shoes stand on y = 0.
"""
import importlib.util
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *
from hung_coats import coat
from garment_kit import Garment, lathe as button_of, mesh as skin_of, mix, tint as dye, tube as tube_of


def _button(self, at, size, color="", ring=None, out=.25, rough=.12, sides=6):
    """A plain button. The toys' has a glint in it, which costs more than the rest of a sleeve."""
    at = np.array(at, float)
    for _ in range(12):
        at = at - self.clay.slope(at[None])[0] * self.clay.at(at[None])[0]
    n = self.clay.slope(at[None])[0]
    self.out.ball(at + n * size * out, size, tone(color), rough, 6)


Toy.eye = _button

_spec = importlib.util.spec_from_file_location("washing", ROOT / "tools/reststop/models/clothes.py")
washing = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(washing)

LINEN, COBALT, OXBLOOD, CREAM = "e4dfd1", "1c3580", "6a2018", "d9cba6"


def body(t, long, wide, deep, folds, seed=0.0, drop_power=.8):
    """Cloth hanging from a hook: `wide` and `deep` are half sizes at heights below the hook."""
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    drop = np.clip(-y / long, 0, 1)
    w, d = np.interp(-y, *zip(*wide)), np.interp(-y, *zip(*deep))
    a = np.arctan2(x / w, z / d)
    wave = np.sin(a * 6 + .7 + seed + drop * 1.3) * .6 + np.sin(a * 11 + 2.1 + seed * 2) * .4
    rr = np.hypot(x / w, z / d) / (1 + folds * drop ** drop_power * wave)
    field = (rr - 1) * np.minimum(w, d) * .85
    t.clay.field = np.maximum(field, np.maximum(-long - y + .06 * np.sin(a * 5), y - .12)).astype(np.float32)


def loop(t, color):
    t.out.tube(curve([(-.2, -.05, -.1), (-.12, .22, -.05), (.12, .22, -.05), (.2, -.05, -.1)], 3), [.045], tone(color), .95, 5)


def cape(cloth="1a2650", lining="8a2018"):
    """A nurse's cape. It falls open in front and shows its lining."""
    long = 7.6
    t = Toy((-3.4, -long - .4, -1.9), (3.4, .7, 2.3), .075)
    body(t, long, [(-.2, .3), (.1, .5), (.5, .95), (1.2, 1.7), (2.4, 2.05), (long, 2.4)], [(-.2, .25), (.1, .42), (.6, .7), (1.6, .95), (long, 1.25)], .2)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    gap = lambda x, y, z: np.maximum(np.abs(x + .05 * y) - (.05 + .085 * np.clip(-y - .8, 0, 9)), np.maximum(.15 - z, y + .8))
    hollow = np.clip(-gap(x, y, z) / .12, 0, 1) * .42
    t.clay.field += hollow.astype(np.float32)
    t.mark(lambda x, y, z: -gap(x, y, z), lining, .05)
    t.mark(lambda x, y, z: (-long - .02) - y, lining, .05)
    t.skin(cloth, 1700, .95)
    for s in (-1, 1): # The collar
        t.patch(lambda x, y, z: np.maximum(np.maximum(.04 - x * s, np.abs(y + .42 + .1 * x * s) - .42), np.maximum(-z - .2, np.abs(x) - 1.0)), cloth, .11, 130, .95)
    t.eye((-.12, -.75, 1), .13, "b58a3e", out=-.1, rough=2.3, sides=8)
    t.eye((.12, -.75, 1), .13, "b58a3e", out=-.1, rough=2.3, sides=8)
    loop(t, lining)
    return t.out


def gown():
    """A surgeon's gown on a wooden hanger, with its ties."""
    long = 11.4
    t = Toy((-3.5, -long - .4, -1.4), (3.5, .7, 1.6), .08)
    body(t, long, [(-.2, .3), (.05, .8), (.3, 1.5), (.7, 2.0), (1.6, 1.85), (4.4, 1.8), (long, 2.35)], [(-.2, .25), (.2, .36), (.8, .5), (2, .6), (4.4, .55), (long, .85)], .2, 1.0)
    for s in (-1, 1):
        t.clay.chain([[1.5 * s, -.5, 0, .42], [2.2 * s, -1.5, .02, .56], [2.62 * s, -3.4, .05, .5], [2.72 * s, -4.4, .06, .56]], .2, .75, (0, 0, 1))
        t.clay.bone((2.68 * s, -4.2, .06), (2.8 * s, -5.2, .07), .34, .5, .03, .75, (0, 0, 1), carve=True)
        t.seam(lambda x, y, z: x * s - 1.62 - .05 * y, .1, .05, only=lambda x, y, z: np.minimum(-.6 - y, y + 2.6))
    t.seam(lambda x, y, z: y + 4.4, .28, .12)
    t.seam(lambda x, y, z: y + long - .3, .06, .03)
    neck = lambda x, y, z: np.hypot(x / .75, (y + .05) / .62) - 1
    t.mark(lambda x, y, z: np.where(z > -.1, .07 - np.abs(neck(x, y, z)) * .6, -1), LINEN, .03)
    t.mark(lambda x, y, z: np.where(z > -.1, -neck(x, y, z) - .1, -1), "0f1c48", .03)
    t.skin(COBALT, 1900, .95)
    t.patch(lambda x, y, z: np.abs(y + 4.4 + .06 * np.sin(x * 2)) - .1, LINEN, .06, 260, .95)
    for s in (-1, 1):
        t.thread([(.12, -4.4, .75), (.12 + .3 * s, -4.2 + .1 * s, .95), (.12 + .42 * s, -4.55, .9), (.12, -4.42, .78)], .05, LINEN, .95, False)
        t.thread([(.12, -4.42, .78), (.12 + .16 * s, -5.0, .95), (.12 + .22 * s, -5.9 - .2 * s, .9)], .05, LINEN, .95)
    t.out.tube(curve([(0, .1, 0), (0, .55, 0), (.16, .75, 0), (0, .95, 0), (-.14, .85, 0)], 4), [.03], tone("b9bcbc"), 2.3, 6)
    return t.out


def over_chair(cloth, ribbed=True, buttons="2a2420", seed=0.0, faces=1500, half=.4, sleeves=True, wide=1.95):
    """A cardigan or a jacket hung over the back of a chair. The back's upper edge is at the origin, 0.05 thick and
    0.36 wide, or thicker with more than 0.4 for `half`. Without sleeves it is a blanket."""
    t = Toy((-2.7, -3.9, -1.1 - half), (2.7, .8, 1.0 + half), .06)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    def panel(depth, low, wide, side):
        sway = .06 * np.sin(x * 3.1 + seed + y * .5) + .035 * np.sin(x * 6.3 + seed * 2 + 1)
        sway = sway * np.clip(-y / 1.2, 0, 1)
        edge = wide + .07 * np.sin(y * 2.2 + seed) - .05 * np.clip(-y, 0, 3)
        q = np.maximum(np.maximum(np.abs(x) - edge, low - y + .07 * np.sin(x * 2.1 + seed)), y - .1)
        slab = np.abs(z - depth - sway * side - side * .05 * np.clip(-y, 0, 3)) - .1
        return np.maximum(q, slab)
    rear, front = panel(-half, -3.2, wide, -1), panel(half - .02, -1.5, wide - .07, 1)
    top = np.maximum(np.abs(np.hypot(y + .06, z * .392 / half) - .4) - .1, np.maximum(np.abs(x) - wide + .02, -.1 - y))
    t.clay.field = np.minimum(np.minimum(rear, front), top).astype(np.float32)
    for s in (-1, 1) if sleeves else ():
        lean = .16 * math.sin(seed + s)
        t.clay.chain([[x_ * s, y_, z_ + .4 - half, r_] for x_, y_, z_, r_ in ((1.35, .1, -.35, .24), (1.78, -.45, -.56, .34), (1.95 + lean, -1.6, -.68, .33), (1.88 + lean, -2.7, -.66, .29), (1.85 + lean, -3.35, -.62, .25))], .1, .72, (0, 0, 1))
    creases = sleeves * .035 * np.sin(y * 5 + x * 2) * np.exp(-((y + 1.7) / .8) ** 2) * (np.abs(x) > 1.55)
    t.clay.field += creases.astype(np.float32)
    if not sleeves:
        for low, high in ((.25, .5), (.75, .85), (1.1, 1.35)): # Bands above each hem
            t.mark(lambda x, y, z: np.minimum(np.where(z < 0, y + 3.2, y + 1.5) - low, high - np.where(z < 0, y + 3.2, y + 1.5)), COBALT if low < 1 else OXBLOOD, .02)
        t.skin(cloth, faces, .95)
        return t.out
    if ribbed:
        for low in (-2.82, -1.2):
            t.seam(lambda x, y, z: y - low, .07, .05, only=lambda x, y, z: (np.abs(x) < 1.7) * np.where(low < -2, -z, z))
        t.clay.field += (.018 * np.sin(x * 26) * ((y < -2.85) & (z < 0) | (y < -1.23) & (z > 0))).astype(np.float32)
        t.seam(lambda x, y, z: y + 2.95, .06, .05, only=lambda x, y, z: np.abs(x) - 1.6)
    else:
        t.seam(lambda x, y, z: x, .06, .05, only=lambda x, y, z: -z)
        t.seam(lambda x, y, z: y + 3.0, .05, .03, only=lambda x, y, z: -z)
    t.skin(cloth, faces, .95)
    # The collar lies over the top.
    t.patch(lambda x, y, z: np.maximum(np.maximum(np.abs(x) - 1.0 - .35 * y, -.85 - y + .3 * np.abs(x)), z - .1), cloth, .1, 150, .95)
    return t.out


def surgeons_cap():
    t = Toy((-1.4, -.1, -1.5), (1.4, 1.8, 1.5), .045)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    a = np.arctan2(x, z)
    r = np.interp(y, [0, .1, .42, .5, .8, 1.15, 1.35, 1.5], [.94, .98, .98, 1.02, 1.08, .86, .5, 0]) * (1 + .035 * np.sin(a * 17) * np.clip((y - .45) * 3, 0, 1))
    t.clay.field = (np.maximum(np.maximum(np.hypot(x, z * .92) - r, y - 1.42), -y) * .8).astype(np.float32)
    t.mark(lambda x, y, z: np.minimum(.44 - y, .4), LINEN, .03)
    t.seam(lambda x, y, z: y - .46, .05, .05)
    t.skin(COBALT, 700, .95)
    t.thread([(-.1, .25, -1.1), (-.4, .1, -1.25), (-.55, -.02, -1.35)], .04, LINEN, .95, False)
    t.thread([(.1, .25, -1.1), (.35, .08, -1.28), (.42, -.02, -1.4)], .04, LINEN, .95, False)
    return t.out


def gloves(color="a85a2c"):
    """A pair of rubber gloves lying down, fingers toward -Z."""
    t = Toy((-1.2, -.05, -1.35), (1.2, .5, 1.1), .03)
    for s in (-1, 1):
        at = lambda x, z: (.5 * s + x * math.cos(.12 * s) - z * math.sin(.12 * s), z)
        for a, b, ra, rb in (((0, .85), (0, .2), .33, .3), ((0, .2), (0, -.25), .3, .33)):
            (ax, az), (bx, bz) = at(*a), at(*b)
            t.clay.bone((ax, .16, az), (bx, .16, bz), ra, rb, .08, .42, (0, 1, 0))
        for i in range(4):
            (ax, az), (bx, bz) = at((i - 1.5) * .17, -.3), at((i - 1.5) * .21, -.95 + .13 * abs(i - 1.4))
            t.clay.bone((ax, .16, az), (bx, .1, bz), .1, .085, .04, .85, (0, 1, 0))
        (ax, az), (mx, mz), (bx, bz) = at(.25 * -s, .1), at(.42 * -s, -.2), at(.45 * -s, -.48)
        t.clay.chain([[ax, .16, az, .12], [mx, .14, mz, .11], [bx, .11, bz, .085]], .06)
        rim = lambda x, y, z: z - .83
        t.seam(rim, .05, -.035)
    t.clay.field = np.maximum(t.clay.field, .02 - t.p[..., 1]).astype(np.float32)
    t.skin(color, 900, .5)
    return t.out


def mules(upper, sole, lining, tall=.22, heel=.22, high=.62):
    """A pair of backless shoes, toes toward +Z, 0.27 long and side by side."""
    both = toys.Mesh()
    for s in (-1, 1):
        t = Toy((-.75, -.05, -1.5), (.75, 1.1, 1.5), .035)
        x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
        middle = np.interp(z, [-1.35, -.4, .5, 1.35], [0, .03, .02, -.1]) * -s
        half = np.interp(z, [-1.36, -1.3, -1.1, -.7, -.2, .3, .7, 1.0, 1.2, 1.32, 1.37], [.0, .16, .29, .35, .33, .4, .45, .42, .31, .16, 0])
        side = np.abs(x - middle) - half
        thick = np.interp(z, [-1.3, -.4, .1, 1.3], [tall + heel * .5, tall + heel * .35, tall, tall])
        under = np.interp(z, [-.55, -.35, .2, 1.0, 1.35], [0, .1 * (heel > .1), .06 * (heel > .1), 0, .1])
        base = np.maximum(np.maximum(side, y - thick), under - y)
        top = np.interp(z, [-.25, -.05, .3, .8, 1.2, 1.35], [high * 1.06, high, high * .9, high * .66, high * .42, .1]) + thick * .55
        dome = (np.sqrt(np.clip((x - middle) / (half + .06), -3, 3) ** 2 + (np.maximum(y - thick * .6, 0) / np.maximum(top - thick * .55, .05)) ** 2) - 1) * np.minimum(half + .06, .4)
        lip = -.02 - .28 * ((x - middle) / .4) ** 2
        cover = np.maximum(np.maximum(dome, lip - z), thick - .12 - y)
        inner = np.maximum(np.maximum(dome + .09, thick - y), z - 1.12)
        cover = np.maximum(cover, -inner)
        t.clay.field = np.maximum(np.minimum(base, cover), np.abs(z + .01) - 1.335 + .5 * (x - middle) ** 2).astype(np.float32)
        lid = lambda x, y, z: y - np.interp(z, [-1.3, -.4, .1, 1.3], [tall + heel * .5, tall + heel * .35, tall, tall])
        t.mark(lambda x, y, z: lid(x, y, z) + .03, upper, .03)
        hollow = np.maximum(dome + .035, np.where(z < 1.1, -1., 1.)).astype(np.float32)
        within = lambda x, y, z, field=hollow, clay=t.clay: clay.at(np.stack([x, y, z], -1), field)
        t.mark(lambda x, y, z: np.minimum(lid(x, y, z) + .04, -within(x, y, z)), lining, .02)
        t.mark(lambda x, y, z: np.where((z < -.02 - .28 * (x / .4) ** 2 - .02) & (lid(x, y, z) > -.03), 1., -1.), lining, .02)
        t.skin(sole, 620, .75)
        both.place(t.out, (s * .55, 0, 0), -5 * s)
    return both


def apron(cloth, long=8.6, wide=2.6):
    """A lead apron, heavy and stiff, hanging by its shoulder straps from the origin."""
    t = Toy((-2.4, -long - 1.5, -.9), (2.4, .3, 1.1), .06)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    down = -y - .9
    half = np.interp(down, [0, .3, 1.6, 2.6, long], [wide * .25, wide * .27, wide * .29, wide * .47, wide * .53])
    sway = (.14 * np.sin(x * 2.6 + .8) + .05 * np.sin(x * 5.3)) * np.clip(down / 3, 0, 1) - .1 * (x / wide * 2) ** 2
    q = np.maximum(np.maximum(np.abs(x) - half, -down), down - long - .06 * np.sin(x * 2.2))
    t.clay.field = np.maximum(q, np.abs(z - .15 - sway) - .13).astype(np.float32)
    for edge in (.22,):
        t.seam(lambda x, y, z: np.minimum(np.interp(-y - .9, [0, .3, 1.6, 2.6, long], [wide * .25, wide * .27, wide * .29, wide * .47, wide * .53]) - np.abs(x), np.minimum(-y - .9, long + .9 + y)) - edge, .06, .05)
    t.seam(lambda x, y, z: y + 4.6, .06, .05)
    t.skin(cloth, 900, .5)
    for s in (-1, 1):
        rows = [[(s * wide * .2 + s * (.12 if k == 0 else -.12) * 1.0 - s * (wide * .2 - .12) * u ** 1.5, -1.05 + 1.05 * u, .15 + .0 + .28 * math.sin(u * math.pi) + side * .03) for k in (0, 1)] for side in (0,) for u in np.linspace(0, 1, 8)]
        t.out.grid(rows, tone(cloth), .5)
        t.out.grid(rows, tone(cloth), .5, flip=True)
    return t.out


def pillow(width=.5, depth=.34, high=.12, color=LINEN):
    t = Toy((-width * 5 - .3, -.05, -depth * 5 - .3), (width * 5 + .3, high * 10 + .3, depth * 5 + .3), .06)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    w, d, h = width * 5, depth * 5, high * 5
    corner = 1 - .07 * (1 - np.abs(x / w) ** 2) * (np.abs(z / d) > .5) - .06 * (1 - np.abs(z / d) ** 2) * (np.abs(x / w) > .5)
    swell = np.clip(1 - np.abs(x / w) ** 2.6, 0, 1) ** .5 * np.clip(1 - np.abs(z / d) ** 2.6, 0, 1) ** .5
    rise = h * swell * (1 + .06 * np.sin(x * 1.4 + 1) + .05 * np.sin(z * 2.2 + x)) + .05
    flat = np.maximum(np.abs(x) - w * corner, np.abs(z) - d * corner)
    t.clay.field = (np.maximum(np.abs(y - h) - rise, flat) * .75).astype(np.float32)
    t.clay.field = np.maximum(t.clay.field, -y).astype(np.float32)
    t.skin(color, 620, .95)
    return t.out


def folded(wide, deep, layers, thick, colors, seed, count=220, stripes=()):
    """Folded linen. `stripes` are (from, to, color) across x, as shares of the width."""
    thing = washing.ribbon(wide, deep, layers, thick, seed)
    if triangles([thing]) > count * 2.2:
        modify(thing, "DECIMATE", ratio=count * 2.2 / triangles([thing]))
    paint(thing, f"#{colors} r0.95")
    for low, high, other in stripes:
        paint_ = kit.material(f"#{other} r0.95")[1]
        tint(thing, lambda at, old: Vector(paint_) if low < at.x / wide + .5 < high else old)
    if triangles([thing]) > count:
        modify(thing, "DECIMATE", ratio=count / triangles([thing]))
    shade([thing], .03, .5)
    return [thing]


def striped(wide, deep, layers, thick, base, seed, bands, count=420):
    """As `folded`, but cut where its stripes end, so that their edges are straight."""
    thing = washing.ribbon(wide, deep, layers, thick, seed)
    if triangles([thing]) > count:
        modify(thing, "DECIMATE", ratio=count / triangles([thing]))
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    for low, high, _ in bands:
        for edge in (low, high):
            bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=((edge - .5) * wide, 0, 0), plane_no=(1, 0, 0))
    grid.to_mesh(thing.data)
    grid.free()
    paint(thing, f"#{base} r0.95")
    layer = thing.data.color_attributes["Color"]
    for face in thing.data.polygons:
        along = face.center.x / wide + .5
        for low, high, other in bands:
            if low < along < high:
                for corner in face.loop_indices:
                    layer.data[corner].color = (*kit.material(f"#{other} r0.95")[1], 1)
    shade([thing], .03, .5)
    return [thing]


def tailored(cloth, dark, long, button, pocket="", belt=False, wide=1.0, double=False, rough=.95):
    """A long coat of thin cloth on a hook. The hook is at 0. `pocket` is the color of what is clipped to the breast pocket."""
    k = (long - .2) / .9
    down = lambda y: y if y > -.24 else -.24 + (y + .24) * k
    front = Garment([[-long, .235 * wide, .112], [down(-.8), .205 * wide, .1], [down(-.56), .182 * wide, .09], [-.36, .182, .09], [-.24, .182, .085], [-.18, .152, .074], [-.11, .1, .06], [-.05, .05, .045], [-.012, .03, .036]],
                    folds=.017, waves=5, color=f"#{cloth}", dark=f"#{dark}", rough=.95, seed=4, count=30)
    seam, pale = mix(f"#{cloth}", f"#{dark}", .4), mix(f"#{cloth}", "#ffffff", .1)
    made = [front.body(14)]
    cloth_of = made[0].data.attributes["tint"].data
    for v in made[0].data.vertices: # Between the lapels its back shows, in shade.
        if v.co.y > -.48 and v.co.z > 0 and abs(v.co.x) < .012 + (v.co.y + .5) * .24:
            cloth_of[v.index].vector = [c * .3 for c in cloth_of[v.index].vector]
    for s in (1, -1):
        made.append(front.sleeve(s, [[.194, -.8, .05], [.206, -.68, .042], [.211, -.52, .02], [.203, -.38, 0], [.185, -.27, -.004], [.16, -.2, -.005], [.132, -.15, -.005]], [.05, .05, .053, .056, .055, .044, .012]))
        made.append(dye(front.sleeve(s, [[.194, -.803, .05], [.203, -.74, .047]], [.053, .053]), mix(f"#{cloth}", f"#{dark}", .15), .95)) # A cuff
        made.append(front.strip([[s * .06, -.5], [s * .22, -.39], [s * .42, -.29], [s * .56, -.2], [s * .7, -.12]], [.005, .024, .036, .042, .03], .011, .004, pale, 2)) # A lapel
        made.append(front.strip([[s * .5, -.15], [s * .9, -.085], [s * 1.7, -.05], [s * 3.12, -.045]], [.02, .026, .028, .028], .012, .005, pale, 2)) # The collar
        made.append(front.strip([[s * .62, -.81 if long > 1.05 else -.79], [s * .62, -.72], [s * .62, -.645]], [.06, .062, .062], .007, .004, f"#{cloth}", 2)) # A pocket and its welt
        made.append(front.strip([[s * .62, -.652], [s * .62, -.632]], [.065, .065], .012, .004, pale, 2))
    made.append(front.strip([[.05, -long + .015], [.05, -.75], [.05, -.5]], [.003] * 3, .004, .004, seam, 1)) # Where it closes
    if belt:
        made.append(dye(band([[front.at(a, y, .013) for a in np.linspace(-math.pi, math.pi, 25)] for y in (-.57, -.53)]), pale, .95))
        made.append(front.strip([[.05, -.578], [.05, -.522]], [.026, .026], .018, .005, f"#{button}", 1))
    if pocket:
        made.append(front.strip([[.5, -.41], [.5, -.36], [.5, -.315]], [.042] * 3, .007, .004, f"#{cloth}", 2))
        made.append(front.strip([[.5, -.322], [.5, -.308]], [.044] * 2, .011, .004, pale, 2))
        made.append(front.strip([[.5, -.3], [.5, -.282]], [.03] * 2, .012, .004, f"#{pocket}", 1))
    for i in range(8 if double else 4):  # `double` has two rows.
        x, y, z = front.at(.1 if not double else (.34, -.24)[i // 4], -.53 - .115 * (i % 4), .008)
        made.append(dye(button_of([[0, 0], [.01, 0], [.011, .003], [.007, .004], [0, .003]], [x, y, z], 8, [90, 0, 0]), f"#{button}", .95))
    made.append(dye(tube_of([[-.02, -.012, -.02], [-.012, .02, -.012], [.012, .02, -.012], [.02, -.012, -.02]], .0045, 5, steps=2), seam, .95)) # The loop it hangs by
    return [joined(made, rough)]


def band(rows):
    n = len(rows[0])
    return skin_of([p for row in rows for p in row], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], "belt", 60)


def joined(made, rough=.95):
    """The garment kit's things as one thing of kit.py, their colors kept."""
    spots, faces, colors = [], [], []
    for thing in made:
        layer, first = thing.data.attributes["tint"], len(spots)
        spots += [tuple(game(*(thing.matrix_world @ v.co))) for v in thing.data.vertices]
        for face in thing.data.polygons:
            faces.append([first + v for v in face.vertices])
            colors += [(*layer.data[v].vector, 1) for v in face.vertices]
        bpy.data.objects.remove(thing)
    data = bpy.data.meshes.new("coat")
    data.from_pydata(spots, [], faces)
    one = kit._add("coat", data, f"#ffffff r{rough}", (0, 0, 0), (0, 0, 0))
    layer = one.data.color_attributes["Color"]
    for loop_, color in zip(one.data.loops, colors):
        layer.data[loop_.index].color = color
    for face in one.data.polygons:
        face.use_smooth = True
    one.data.set_sharp_from_angle(angle=.7) # The lapels and pockets lie on the coat, and their edges show.
    shade([one], .04, .5)
    return one


MAKE = {
    "coat_white": lambda: tailored("e6e3d9", "a5a398", 1.03, "f4f2ea", pocket=COBALT),
    "coat_blue": lambda: tailored("274284", "121c3c", 1.0, "11162a"),
    "coat_tan": lambda: tailored("8f7c5c", "4e4434", .98, "3a2a1c", belt=True),
    "coat_frock": lambda: soft(coat("1d1c22", "33313c", "0c0c10", long=11.4, double=True, lapel=3.6, wide=2.0, folds=.8, trim="2a2933", faces=1700), rough=.95),
    **{f"coat_{name}": (lambda c=c, long=long, d=d: soft(coat(c, "2a2622", "171310", long=long, double=d, lapel=2.4, faces=420), rough=.95, most=1000))
       for name, c, long, d in (("small_white", "e2ddd0", 9.4, False), ("small_red", "8a2a20", 9.4, True), ("small_brown", "5a3a24", 8.8, False), ("small_slate", "3a4a5a", 9.6, False), ("small_ink", "2a2c34", 9.8, True), ("small_khaki", "6a6256", 9.2, False))},
    "cape": lambda: soft(cape(), rough=.95),
    "gown": lambda: soft(gown(), rough=.95),
    "cap_surgeon": lambda: soft(surgeons_cap()),
    "gloves": lambda: soft(gloves()),
    "cardigan": lambda: soft(over_chair("2a4a9a")),
    "jacket": lambda: soft(over_chair("8c8068", False, seed=2.0)),
    "throw": lambda: soft(over_chair("c09a3c", seed=3.0, half=1.05, sleeves=False, wide=2.0)),
    "clogs_white": lambda: soft(mules("ded9cc", "8a5a30", "8a7a62")),
    "clogs_blue": lambda: soft(mules("26448c", "8a5a30", "5a4a3a")),
    "slippers_tan": lambda: soft(mules("7a5632", "3a2a1c", "a89070", .1, .03, .5)),
    "slippers_blue": lambda: soft(mules("26448c", "1c2438", "d8d0bc", .1, .03, .5)),
    "apron_red": lambda: soft(apron("5a1c18")),
    "apron_blue": lambda: soft(apron("1c2c54")),
    "pillow": lambda: soft(pillow(), most=260),
    "fold_linen": lambda: folded(.36, .26, 3, .014, LINEN, 1),
    "fold_linen_thick": lambda: folded(.36, .26, 2, .028, LINEN, 4),
    "fold_cream": lambda: folded(.36, .26, 3, .014, CREAM, 2),
    "fold_cobalt": lambda: folded(.36, .26, 3, .014, COBALT, 3),
    "fold_red": lambda: folded(.36, .26, 3, .014, OXBLOOD, 5),
    "fold_towel": lambda: striped(.3, .22, 3, .012, LINEN, 6, [(.76, .84, COBALT)], 200),
    "fold_blanket": lambda: striped(.4, .28, 3, .022, LINEN, 7, [(.1, .2, COBALT), (.8, .9, COBALT)], 110),
}


if __name__ == "__main__":
    start()
    words = sys.argv[1:]
    looks = words.index("--look") if "--look" in words else -1
    chosen = words[looks + 2:] if looks >= 0 else []
    nodes = {name: make() for name, make in MAKE.items() if not chosen or any(c in name for c in chosen)}
    if looks >= 0:
        sheet_of(nodes, words[looks + 1])
    else:
        pack("art/models/hospital_clothes", nodes, "The hospital's coats, gowns, shoes and folded linen", "tools/hospital/clothes.py")
