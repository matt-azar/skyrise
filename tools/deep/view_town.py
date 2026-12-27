"""What stands outside the chamber's windows: houses, ships, a windmill, towers. See views.py."""
from view_kit import *


def sun_to(where, sky):
    """How far to turn a sky so that its sun stands at `where` degrees (0 east, 90 north)."""
    image = bpy.data.images.load(str(CACHE / f"ph/hdr/{sky}.hdr")); w, h = image.size
    a = np.empty(w * h * 4, np.float32); image.pixels.foreach_get(a); a = a.reshape(h, w, 4)[h // 2:, :, :3].sum(2)
    k = np.unravel_index(a.argmax(), a.shape); u = (k[1] + .5) / w
    print("SUN", sky, "at", round(180 - u * 360), "height", round(k[0] / h * 180, 1), "strength", a.max())
    return (180 - u * 360) - where


def scatter(count, near, far, fits, apart, put, fix=None):
    """Puts things about at random between two distances, thicker close by, never closer together than `apart`."""
    cells = {}; made = tries = 0
    while made < count and tries < count * 30:
        tries += 1; r = near + (far - near) * dice.random() ** .75; a = dice.uniform(0, 2 * math.pi); x, y = r * math.cos(a), r * math.sin(a)
        if not fits(x, y): continue
        i, j = int(x // apart), int(y // apart)
        if any(math.hypot(x - px, y - py) < apart for di in (-1, 0, 1) for dj in (-1, 0, 1) for px, py in cells.get((i + di, j + dj), ())): continue
        cells.setdefault((i, j), []).append((x, y)); o = put(x, y); made += 1
        if fix and o: fix(o)
    return made


# --- Wood, brick and cloth

def boards(p, tone, wide=.2, lean=0.0, wear=.5):
    u, v, _ = p.uv; row = (v / wide).floor(); edge = (v / wide).fract()
    grain = p.noise(p.join(u * .6, v * 9, row * 3.1), 2.2, 4)
    c = p.tint(p.mix(tone, "#8d8577", (p.noise(p.join(u, v * .5, 0), .5, 4)).step(.5, .8) * wear), bright=grain * .7 + p.hash(row, 1, 2) * .25 + .5)
    return p.end(c, .85, bump=(edge.step(0, .12) * edge * -1 + 1), bump_by=.025)


PAINTS["bark"] = lambda p: p.end(p.tint(p.mix("#8a6a45", "#b99a6b", p.noise(p.place, 1.5, 4)), bright=p.noise(p.place, 14, 3) * .8 + .6), .7)
PAINTS["hull"] = lambda p: boards(p, "#3b2b1c", .22, wear=.25)
PAINTS["mast"] = lambda p: p.end(p.tint((.23, .15, .08) and "#7a5b38" and p.mix("#7a5b38", "#5b452d", p.noise(p.place, .8, 3)), bright=1.0), .6)


def canoe(x, y, z, high, turn):
    """A birch canoe, drawn half up on the shore."""
    f = Form(); n = 22; long = 2.9; rows = []
    for i in range(n + 1):
        t = i / n * 2 - 1; half = .46 * (1 - abs(t) ** 2.3) + .012; rise = .30 * abs(t) ** 4; keel = .13 * abs(t) ** 8
        rows.append([(t * long, half * math.cos(a) * (.86 + .14 * abs(math.cos(a))), .44 + rise - (.44 + rise - keel) * math.sin(a) ** .7 if 0 < a < math.pi else .44 + rise) for a in [math.pi * k / 10 for k in range(11)]])
    for a, b in zip(rows, rows[1:]):
        for k in range(10): f.face([a[k], a[k + 1], b[k + 1], b[k]], "bark"); f.face([(q[0], q[1] * .95, q[2] + .015) for q in (a[k + 1], a[k], b[k], b[k + 1])], "mast")
    for s in (0, 10): f.tube([r[s] for r in rows], .022, "mast", 5)
    for i in (5, 9, 13, 17): f.beam(rows[i][0], rows[i][10], .06, "mast", .02)
    f.beam((-.4, .1, .22), (1.3, -.12, .5), .035, "mast"); f.beam((1.25, -.115, .49), (1.75, -.17, .58), .13, "mast", .02)
    o = stand(f.made("canoe", True), x, y, 0, turn, 1.15, "near"); o.location.z = max(high(x, y), z) + .02; o.rotation_euler[1] = math.radians(4); return o


# --- Walls, roofs and glass. A wall's pattern lies in meters along its faces.

def bricks(p, tone, dark, joint="#9a9284", size=(.24, .075), wear=.35):
    n = p.node("TexBrick"); u, v, _ = p.uv; p.link(p.join(u, v), n.inputs["Vector"])
    for k, c in (("Color1", tone), ("Color2", dark), ("Mortar", joint)): n.inputs[k].default_value = (*color(c), 1)
    n.inputs["Scale"].default_value = 1; n.inputs["Brick Width"].default_value, n.inputs["Row Height"].default_value = size; n.inputs["Mortar Size"].default_value = size[1] * .11
    grime = p.noise(p.join(u * 1.0, v * .35, p.one * 30), .55, 5)
    c = p.tint(p.mix(n.outputs[0], "#5d5347", (grime.step(.5, .8)) * wear), hue=p.one * .02 + .49, bright=p.one * .35 + .78)
    return p.end(c, .9)


def tiles(p, tone, dark, wide=.24, tall=.3, joint=.12):
    u, v, _ = p.uv; row = (v / tall).floor(); a = (u / wide + row * .5); wave = (a.fract() - .5).abs(); lip = (v / tall).fract()
    c = p.mix(tone, dark, p.hash(a.floor(), row, p.one) * .8)
    c = p.tint(c, bright=(wave * -1 + .5).step(0, .3) * .35 + (lip.step(0, joint)) * .4 + .3 + p.noise(p.join(u, v, p.one * 9), .5, 4) * .35)
    return p.end(c, .85, bump=(wave * -2 + 1) + lip * -.6, bump_by=.03)


def panes(p, lit=0.0, tone="#ffb765", strong=2.5, dark="#0d1114"):
    """Glass. Every window has its own chance of being lit, and its own warmth."""
    me = V(p.t, p.node("NewGeometry").outputs["Random Per Island"]); u, v, _ = p.uv
    glow = p.mix(tone, "#ff8f3c", (me * 57.3).fract()); shade = p.noise(p.join(u, v, me * 40), 1.3, 2) * .7 + .5
    on = (me < lit) * shade * ((me * 31.7).fract() * .8 + .35) * strong if lit else 0.0
    return p.end(p.mix(dark, "#59646b", (me * 13.1).fract() * .35), .12, glow=glow if lit else None, glow_by=on)


LIT = {"glass": 0.0}
PAINTS.update({
    "brick_red": lambda p: bricks(p, "#7e3b29", "#6a3022"), "brick_dutch": lambda p: bricks(p, "#a5764a", "#8a5236", "#b5a98f", (.2, .06)), "brick_dark": lambda p: bricks(p, "#5e3027", "#4b2620"),
    "brick_buff": lambda p: bricks(p, "#b59a71", "#a2865f"), "brick_white": lambda p: bricks(p, "#c9c1ae", "#b9ae98", "#a79c86"), "brownstone": lambda p: bricks(p, "#6b4a3a", "#5e4033", "#4e362c", (1.1, .45)),
    "stone": lambda p: bricks(p, "#8f877a", "#7c756a", "#5f594f", (.9, .38)), "marble": lambda p: bricks(p, "#c6c0b2", "#b8b1a2", "#97907f", (1.2, .5)),
    "clap_white": lambda p: boards(p, "#c4bda9"), "clap_ochre": lambda p: boards(p, "#a8854b"), "clap_gray": lambda p: boards(p, "#7e8078"), "clap_red": lambda p: boards(p, "#6e3d30"), "clap_bare": lambda p: boards(p, "#75624a", .24, wear=1), "clap_green": lambda p: boards(p, "#58664f"),
    "tile_red": lambda p: tiles(p, "#8f4c33", "#6f3a29"), "shingle": lambda p: tiles(p, "#6d6253", "#4d453a", .14, .2), "slate": lambda p: tiles(p, "#4b5058", "#383c43", .28, .22), "thatch": lambda p: tiles(p, "#8a7547", "#6c5a36", .05, .5, .5),
    "glass": lambda p: panes(p, LIT["glass"]), "trim": lambda p: p.end(p.tint("#cfc8b6" and p.mix("#cfc8b6", "#a89f8c", p.noise(p.place, 1, 3)), bright=1), .7), "trim_dark": lambda p: p.end("#2c3029", .6), "iron": lambda p: p.end("#17191a", .5, .3),
    "sail": lambda p: p.end(p.tint(p.mix("#c9bc9c", "#a3926d", p.noise(p.place, .35, 4)), bright=p.one * .1 + .95), .95, through=p.mix("#c9bc9c", "#c9bc9c", .5)),
    "lamp": lambda p: p.end("#ffcf87", .5, glow="#ffb35c", glow_by=30), "fence": lambda p: boards(p, "#6f604b", .12, wear=1), "plank": lambda p: boards(p, "#7b6b55", .22, wear=1), "roofing": lambda p: p.end(p.mix("#3b3a38", "#58544d", p.noise(p.place, .4, 4)), .95), "copper": lambda p: p.end(p.mix("#5f8f7c", "#3f6557", p.noise(p.place, .3, 5)), .7),
    "cobble": lambda p: cobble(p), "dirt": lambda p: p.end(p.tint(p.mix("#7c6a50", "#5b4c39", p.noise(p.place, .4, 5)), bright=p.noise(p.place, 4, 3) * .5 + .75), .97, bump=p.noise(p.place, 2.5, 4), bump_by=.08)})


def cobble(p):
    n = p.node("TexVoronoi", feature="DISTANCE_TO_EDGE"); p.link(p.place, n.inputs["Vector"]); n.inputs["Scale"].default_value = 5
    e = V(p.t, n.outputs[0]); c = p.mix("#a09684", "#7b7262", p.noise(p.place, .5, 5))
    return p.end(p.tint(c, bright=e.step(0, .12) * .6 + .45), .8, bump=e.step(0, .25), bump_by=.05)


class Wall:
    """A wall to put things on: `u` along it, `v` up, `out` toward the viewer."""
    def __init__(self, f, x, y, z, turn):
        self.f, self.o = f, Vector((x, y, z)); a = math.radians(turn); self.a = Vector((math.cos(a), math.sin(a), 0)); self.n = Vector((math.sin(a), -math.cos(a), 0))

    def at(self, u, v, out=0.0): return self.o + self.a * u + Vector((0, 0, v)) + self.n * out

    def slab(self, u0, v0, u1, v1, out, paint, back=-.05):
        c = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]; self.f.face([self.at(*q, out) for q in c], paint, c)
        for i in range(4):
            a, b = c[i], c[(i + 1) % 4]; self.f.face([self.at(*a, back), self.at(*b, back), self.at(*b, out), self.at(*a, out)], paint)

    def window(self, u, v, w, h, frame="trim", shutters=None, bars=(2, 4), sill=True, lintel=None, glass="glass", detail=True):
        self.slab(u - w / 2 - .09, v - .07, u + w / 2 + .09, v + h + .09, .05, frame)
        c = [(u - w / 2, v), (u + w / 2, v), (u + w / 2, v + h), (u - w / 2, v + h)]; self.f.face([self.at(*q, .056) for q in c], glass, [(q[0] - u, q[1] - v) for q in c])
        if detail:
            for i in range(1, bars[0]): self.slab(u - w / 2 + w * i / bars[0] - .018, v, u - w / 2 + w * i / bars[0] + .018, v + h, .075, frame, .05)
            for i in range(1, bars[1]): t = .032 if i * 2 == bars[1] else .016; self.slab(u - w / 2, v + h * i / bars[1] - t, u + w / 2, v + h * i / bars[1] + t, .075, frame, .05)
        if sill: self.slab(u - w / 2 - .16, v - .17, u + w / 2 + .16, v - .06, .14, lintel or frame)
        if lintel: self.slab(u - w / 2 - .18, v + h + .08, u + w / 2 + .18, v + h + .32, .08, lintel)
        if shutters:
            for s in (-1, 1): self.slab(u + s * (w * .76 + .1) - w * .25, v - .04, u + s * (w * .76 + .1) + w * .25, v + h + .04, .07, shutters)

    def door(self, u, w=1.1, h=2.2, paint="trim_dark", step=.3, hood=True, light=True):
        self.slab(u - w / 2 - .14, 0, u + w / 2 + .14, step + h + (.5 if light else .1), .07, "trim"); self.slab(u - w / 2, step, u + w / 2, step + h, .09, paint)
        if light: c = [(u - w / 2, step + h + .08), (u + w / 2, step + h + .08), (u + w / 2, step + h + .4), (u - w / 2, step + h + .4)]; self.f.face([self.at(*q, .08) for q in c], "glass", c)
        if hood: self.slab(u - w / 2 - .3, step + h + .5, u + w / 2 + .3, step + h + .68, .45, "trim")
        for i in range(3): self.slab(u - w / 2 - .25, 0, u + w / 2 + .25, step * (3 - i) / 3, .35 + i * .3, "stone")


def chimney(f, x, y, z, high, paint="brick_red", w=.9, d=.65, pots=2):
    f.block(x - w / 2, y - d / 2, z, x + w / 2, y + d / 2, z + high, paint); f.block(x - w / 2 - .07, y - d / 2 - .07, z + high - .3, x + w / 2 + .07, y + d / 2 + .07, z + high - .12, paint)
    for i in range(pots): f.spun([(.12, 0), (.14, .03), (.1, .45), (.12, .5)], "#7d5a44 r0.9", 8, (x + (i - (pots - 1) / 2) * .34, y, z + high))


def gables(f, w, d, z, rise, wall, roof, along="x", over=.35, gambrel=False):
    """A pitched roof and the ends that hold it. The ridge runs along x, or y."""
    half, long = (d / 2, w / 2) if along == "x" else (w / 2, d / 2)
    line = [(-half, 0), (-half * .62, rise * .68), (0, rise), (half * .62, rise * .68), (half, 0)] if gambrel else [(-half, 0), (0, rise), (half, 0)]
    put = (lambda s, t, q: (s, t, z + q)) if along == "x" else (lambda s, t, q: (t, s, z + q))
    for s in (-1, 1): f.face([put(s * long, t, q) for t, q in (line if s * (1 if along == "y" else -1) > 0 else line[::-1])], wall, [(t, q + z) for t, q in (line if s * (1 if along == "y" else -1) > 0 else line[::-1])])
    edge = [(line[0][0] - over * .7, -over * .7 * rise / half * (1.4 if gambrel else 1))] + line[1:-1] + [(line[-1][0] + over * .7, -over * .7 * rise / half * (1.4 if gambrel else 1))]
    L = long + over * .6
    for (t0, q0), (t1, q1) in zip(edge, edge[1:]):
        n = Vector((0, -(q1 - q0), t1 - t0)).normalized() * .12; run = math.hypot(t1 - t0, q1 - q0); down = q1 < q0
        a, b, c, e = put(-L, t0, q0), put(L, t0, q0), put(L, t1, q1), put(-L, t1, q1); up = Vector(put(0, n.y, n.z)) - Vector(put(0, 0, 0))
        q = [Vector(v) + up for v in (a, b, c, e)]; uv = [(-L, 0), (L, 0), (L, run), (-L, run)] if not down else [(-L, run), (L, run), (L, 0), (-L, 0)]
        f.face(q, roof, uv); f.face([Vector(v) for v in (a, b)] + [q[1], q[0]], "trim_dark"); f.face([Vector(v) for v in (c, e)] + [q[3], q[2]], "trim_dark")
        f.face([Vector(b), Vector(c), q[2], q[1]], "trim"); f.face([Vector(e), Vector(a), q[0], q[3]], "trim")


def dormer(f, x, y, z, w=1.1, h=1.3, deep=2.0, wall="clap_white", roof="shingle"):
    f.block(x - w / 2, y, z, x + w / 2, y + deep, z + h, wall); k = Wall(f, x - w / 2, y, z, 0); k.window(w / 2, .2, w * .62, h - .3, bars=(2, 4))
    for s in (-1, 1): f.face([(x, y - .15, z + h + .55), (x, y + deep, z + h + .55), (x + s * (w / 2 + .15), y + deep, z + h - .05), (x + s * (w / 2 + .15), y - .15, z + h - .05)], roof)
    f.face([(x - w / 2, y, z + h), (x + w / 2, y, z + h), (x, y, z + h + .55)], wall)


def dutch(w, d, floors, wall="brick_dutch", roof="tile_red", stepped=True, shut="#6b2f22", side=True):
    """A house with its stepped gable to the street, which is to the south."""
    f = Form(); h = floors * 2.7 + .4; rise = w * .82
    f.block(-w / 2, 0, -1, w / 2, d, h, wall, top=False); f2 = Form(); gables(f, w, d, h, rise, wall, roof, "y", .1)
    for v, uv in ((0, 0),): pass
    n = len(f.v)  # The roof was made around the middle, so it is moved back to stand on the walls.
    start = 16
    for i in range(start, n): f.v[i] = (f.v[i][0], f.v[i][1] + d / 2, f.v[i][2])
    if stepped:
        steps = max(4, int(w / 1.05)); sw = w / 2 / (steps + .5); sh = (rise + .75) / (steps + 1)
        for y0 in (-.12, d - .22):
            for i in range(steps + 1):
                x = w / 2 - i * sw; f.block(-x, y0, h + i * sh - (.3 if i == 0 else 0), x, y0 + .34, h + (i + 1) * sh, wall, top="trim"); f.block(-x - .04, y0 - .05, h + (i + 1) * sh, x + .04, y0 + .39, h + (i + 1) * sh + .07, "trim")
    k = Wall(f, -w / 2, -.0, 0, 0); n = max(2, int(w / 2.0)); gap = w / n; door = dice.randrange(n)
    for fl in range(floors):
        for i in range(n):
            u = gap * (i + .5)
            if fl == 0 and i == door: k.door(u, 1.0, 2.0, shut, .25, False)
            else: k.window(u, fl * 2.7 + .95, .85, 1.35, shutters=shut, bars=(2, 4), lintel="trim")
    k = Wall(f, -w / 2, -.13 if stepped else 0, 0, 0)
    for r in range(2 if rise > 4 else 1):
        m = 2 if r == 0 and w > 6 else 1
        for i in range(m): k.window(w / 2 + (i - (m - 1) / 2) * 1.9, h + .55 + r * 2.4, .75, 1.15, shutters=shut if m == 1 else None, bars=(2, 2))
    if side:
        for turn, x, y in ((90, w / 2, 0), (-90, -w / 2, d)):
            k = Wall(f, x, y, 0, turn)
            for i in range(int(d / 3.2)): 
                for fl in range(floors): k.window(1.7 + i * 3.1, fl * 2.7 + .95, .8, 1.25, shutters=shut, bars=(2, 4))
    chimney(f, 0, d - 1.2, h + rise - 1.6, 2.9, "brick_red"); return f.made("dutch")


def colonial(w, d, floors, wall="brick_red", roof="shingle", gambrel=False, shut="#25382c", trim="trim", dormers=2, lintel="marble"):
    """A town house of about 1790, its long side to the street."""
    f = Form(); h = floors * 3.0 + .5; rise = d * (.46 if gambrel else .42)
    f.block(-w / 2, -d / 2, -1, w / 2, d / 2, h, wall, top=False); gables(f, w, d, h, rise, wall, roof, "x", .3, gambrel)
    n = max(3, int(w / 2.1)); gap = w / n; door = n // 2 if n % 2 else 0
    for side, (turn, x, y, wide) in enumerate(((0, -w / 2, -d / 2, w), (180, w / 2, d / 2, w), (90, w / 2, -d / 2, d), (270, -w / 2, d / 2, d))):
        k = Wall(f, x, y, 0, turn); m = n if side < 2 else max(2, int(d / 3.2)); g = wide / m
        for fl in range(floors):
            for i in range(m):
                if fl == 0 and i == door and side == 0: k.door(g * (i + .5), 1.1, 2.2, "#23372c r0.4")
                else: k.window(g * (i + .5), fl * 3.0 + 1.05, .95, 1.75 - fl * .1, shutters=shut if side == 0 else None, bars=(3, 4), lintel=lintel if wall.startswith("brick") else None)
        if side < 2: k.slab(-.1, h - .32, w + .1, h, .3, trim); k.slab(0, 3.35, w, 3.5, .05, trim) if wall.startswith("brick") else None
        else: k.window(d / 2, h + .5, .8, 1.2, bars=(2, 4))
    for i in range(dormers): dormer(f, (i - (dormers - 1) / 2) * w / max(dormers, 1) * .8, -d / 2 + d * .13, h + rise * .16, 1.1, 1.35, 2.2, "trim", roof)
    for s in (-1, 1): chimney(f, s * (w / 2 - .7), .3, h + rise - 1.4, 2.6)
    return f.made("colonial")


def block_row(w, d, floors, wall="brick_red", shop=True, lintel="brownstone", cornice="trim", tall=3.5, bays=None, tank=False, stairs=False, detail=True):
    """A flat-roofed building of the 1840s or later: a shop below, sash windows and a cornice above."""
    f = Form(); h = 4.2 + (floors - 1) * tall; f.block(-w / 2, -d / 2, -1, w / 2, d / 2, h + .9, wall, top="roofing")
    for turn, x, y, wide, front in ((0, -w / 2, -d / 2, w, True), (180, w / 2, d / 2, w, False), (90, w / 2, -d / 2, d, False), (270, -w / 2, d / 2, d, False)):
        k = Wall(f, x, y, 0, turn); n = bays if bays and front else max(2, int(wide / 2.3)); g = wide / n
        for fl in range(1, floors):
            for i in range(n): k.window(g * (i + .5), 4.2 + (fl - 1) * tall + .75, 1.1, 1.95, bars=(2, 2) if not detail else (2, 4), lintel=lintel, detail=detail)
        if shop:
            for i in range(n + 1): k.slab(max(0, g * i - .22), 0, min(wide, g * i + .22), 3.5, .14, lintel)
            for i in range(n):
                u = g * (i + .5)
                if i % 3 == 1: k.door(u, 1.1, 2.4, "trim_dark", .15, False)
                else: k.window(u, .7, g - .8, 2.35, frame="trim_dark", bars=(3, 2), sill=False)
            k.slab(-.05, 3.5, wide + .05, 4.0, .28, lintel)
        else:
            for i in range(n):
                if front and i == 0: k.door(g * .5, 1.2, 2.5, "trim_dark", .6)
                else: k.window(g * (i + .5), 1.2, 1.1, 2.1, lintel=lintel)
        for v, o, t in ((h, .22, .3), (h + .3, .5, .16), (h + .46, .62, .2)): k.slab(-o * .8, v, wide + o * .8, v + t, o, cornice)
        for i in range(int(wide / .9)): k.slab(.2 + i * .9, h + .02, .42 + i * .9, h + .3, .46, cornice)
        if stairs and front:
            for fl in range(1, floors):
                z = 4.2 + (fl - 1) * tall + .45; k.slab(g * .4, z, g * 2.2, z + .07, 1.1, "iron")
                for v in (.5, .95): f.beam(k.at(g * .4, z + v, 1.1), k.at(g * 2.2, z + v, 1.1), .04, "iron")
                for i in range(9): f.beam(k.at(g * .4 + i * g * .225, z, 1.1), k.at(g * .4 + i * g * .225, z + .95, 1.1), .025, "iron")
                if fl < floors - 1: f.beam(k.at(g * .5, z, .8), k.at(g * 2.0, z + tall, .8), .5, "iron", .05)
    for i in range(max(1, int(w / 9))): chimney(f, -w / 2 + 1 + i * 8, d / 2 - .8, h + .4, 2.4, wall if wall.startswith("brick") else "brick_red", 1.3, .7, 3)
    if tank: water_tank(f, w * .2, 0, h + .9)
    f.block(-w * .3, 0, h + .9, -w * .3 + 2.4, 3, h + 3.2, wall, top="roofing"); return f.made("row")


def water_tank(f, x, y, z, r=1.7, legs=2.6, high=3.6):
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2; p = (x + r * .85 * math.cos(a), y + r * .85 * math.sin(a)); q = (x + r * .85 * math.cos(a + math.pi / 2), y + r * .85 * math.sin(a + math.pi / 2))
        f.beam((*p, z), (*p, z + legs), .16, "iron"); f.beam((*p, z), (*q, z + legs), .06, "iron"); f.beam((*p, z + legs - .1), (*q, z + legs - .1), .16, "iron")
    f.spun([(r, 0), (r * .97, high)], "clap_bare", 16, (x, y, z + legs)); f.spun([(r * 1.08, 0), (0, 1.3)], "roofing", 16, (x, y, z + legs + high))
    for i in range(5): f.spun([(r * 1.012, 0), (r * 1.012, .05)], "iron", 16, (x, y, z + legs + .3 + i * .75))


def fence(points, high=1.2, paint="fence", every=.16, wide=.09, where=0.0, pointed=True, thick=.03):
    """Pales along a line."""
    f = Form()
    for a, b in zip(points, points[1:]):
        a, b = Vector((*a, 0)), Vector((*b, 0)); n = max(1, int((b - a).length / every)); d = (b - a).normalized(); s = Vector((-d.y, d.x, 0)) * thick
        for i in range(n):
            p = a + (b - a) * ((i + .5) / n); z = where(p.x, p.y) if callable(where) else where; h = high * dice.uniform(.94, 1.05); w = d * wide / 2; t = Vector((0, 0, h)); base = p + Vector((0, 0, z - .1))
            for k in (1, -1):
                q = [base - w * k + s * k, base + w * k + s * k, base + w * k + s * k + t, base - w * k + s * k + t]
                if pointed: q.insert(3, base + s * k + t + Vector((0, 0, wide)))
                f.face(q, paint)
        for r in (.3, .8):
            za = where(a.x, a.y) if callable(where) else where; zb = where(b.x, b.y) if callable(where) else where; f.beam(a + Vector((0, 0, za + high * r)), b + Vector((0, 0, zb + high * r)), .08, paint, .05)
    return f.made("fence")


def windmill():
    """A wooden smock mill on a brick foot."""
    f = Form(); f.spun([(3.6, -1), (3.3, 3.2)], "brick_dutch", 8, turn=math.pi / 8); f.spun([(4.3, 3.2), (4.3, 3.35)], "plank", 8, turn=math.pi / 8); f.spun([(3.3, 3.21), (4.3, 3.36)], "plank", 8, turn=math.pi / 8)
    f.spun([(3.15, 3.2), (2.0, 10.6)], "thatch", 8, turn=math.pi / 8); f.spun([(2.1, 10.6), (2.15, 10.9), (1.9, 11.0)], "trim", 8, turn=math.pi / 8)
    for i in range(16):
        a = math.pi * i / 8; f.beam((4.2 * math.cos(a), 4.2 * math.sin(a), 3.3), (4.2 * math.cos(a), 4.2 * math.sin(a), 4.2), .07, "plank"); b = a + math.pi / 8; f.beam((4.2 * math.cos(a), 4.2 * math.sin(a), 4.15), (4.2 * math.cos(b), 4.2 * math.sin(b), 4.15), .08, "plank")
    cap = [(0, 1.95), (.7, 1.9), (1.5, 1.45), (2.15, .7), (2.4, 0)]  # Height, half width.
    for (z0, w0), (z1, w1) in zip(cap, cap[1:]):
        for s in (-1, 1):
            q = [(s * w0, -2.3, 11 + z0), (s * w0, 2.2, 11 + z0), (s * w1, 2.0, 11 + z1), (s * w1, -2.1, 11 + z1)]; f.face(q if s < 0 else q[::-1], "thatch")
    for y in (-2.3, 2.2): f.face([(-w, y * (1 - z * .03), 11 + z) for z, w in cap] + [(w, y * (1 - z * .03), 11 + z) for z, w in cap[::-1][1:]], "clap_green")
    hub = Vector((0, -3.1, 12.0)); f.beam((0, 1, 12.1), hub, .5, "mast")
    for i in range(4):
        a = math.radians(22 + 90 * i); d = Vector((math.cos(a), 0, math.sin(a))); s = Vector((-d.z, 0, d.x)); f.beam(hub, hub + d * 8.6, .24, "mast", .2)
        for k in range(19): p = hub + d * (1.5 + k * .39); f.beam(p - s * .12, p + s * 1.65, .05, "mast")
        for o in (.55, 1.1, 1.65): f.beam(hub + d * 1.5 + s * o, hub + d * 8.55 + s * o, .05, "mast")
        q = [hub + d * 1.6 + s * .15, hub + d * 8.4 + s * .15, hub + d * 8.4 + s * 1.62, hub + d * 1.6 + s * 1.62]; f.face([v + Vector((0, .07, 0)) for v in q], "sail") if i % 2 == 0 else None
    k = Wall(f, -1.2, -3.35, 0, 0); k.door(1.2, 1.2, 2.1, "clap_green", .1, False, False)
    for z, y in ((5.6, -2.62), (8.0, -2.28)): k = Wall(f, -.5, y, z, 0); k.window(.5, 0, .7, .9, bars=(2, 2))
    for s in (-1, 1): f.beam((s * .7, 2, 12.5), (0, 6.4, 3.5), .2, "mast")
    return f.made("windmill")


# --- Ships

def hull(f, long, wide, deck, sheer=.8, paint="hull", stripe=None, n=26, full=.55, keel=-.8, stern=.75, rail=.9):
    """A wooden hull, its bow to +x. The deck is `deck` above the water."""
    rows = []
    for i in range(n + 1):
        t = i / n * 2 - 1; bow = max(0, t - (1 - 2 * (1 - full)) ) / (2 * (1 - full)); half = wide / 2 * (max(0, 1 - bow ** 2.2)) ** .9 if t > 1 - 2 * (1 - full) else wide / 2 * (1 - (1 - stern) * (max(0, -t) ** 3)); half = max(half, .06)
        top = deck + rail + sheer * (t * t) * (1.25 if t < 0 else 1); row = []
        for k, (z, w) in enumerate(((keel, .55), (deck * .25, .92), (deck * .7, 1.0), (top - rail * .9, .97), (top, .92))): row.append((t * long / 2 + bow * z * .12 + (0 if t > -.98 else -.1 * z), half * w, z if k else keel))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for s in (1, -1):
            for k in range(4):
                q = [(p[0], p[1] * s, p[2]) for p in (a[k], b[k], b[k + 1], a[k + 1])]; f.face(q if s < 0 else q[::-1], stripe if stripe and k == 2 else paint, [(p[0], p[2]) for p in (q if s < 0 else q[::-1])])
        q = [(a[3][0], -a[3][1], a[3][2]), (b[3][0], -b[3][1], b[3][2]), (b[3][0], b[3][1], b[3][2]), (a[3][0], a[3][1], a[3][2])]; f.face(q, "plank")
    f.face([(p[0], p[1], p[2]) for p in rows[0]] + [(p[0], -p[1], p[2]) for p in rows[0][::-1]], paint)
    for s in (0, 1): f.tube([(r[4][0], r[4][1] * (1 if s else -1), r[4][2]) for r in rows], .1, "mast", 5)
    return rows


def rig(f, masts, long, deck, sails=True, slack=False, yards=3, shrouds=True, bow=None):
    """Masts of (place along, height), with their yards, sails and ropes."""
    line = lambda a, b, r=.025: f.beam(a, b, r * 2, "iron"); tops = []
    for x, h in masts:
        f.tube([(x, 0, deck), (x - .01 * h, 0, deck + h * .55), (x - .02 * h, 0, deck + h)], [h * .011, h * .008, h * .004], "mast", 7); tops.append((x - .02 * h, deck + h))
        f.block(x - .6, -.7, deck + h * .47, x + .5, .7, deck + h * .485, "mast")
        for k in range(yards):
            z = deck + h * (.42 + .24 * k); w = h * (.30 - .065 * k); f.tube([(x + .3, -w, z), (x + .3, 0, z), (x + .3, w, z)], [.05, h * .006, .05], "mast", 6)
            if sails:
                low = deck + h * (.42 + .24 * (k - 1)) + .5 if k else deck + 2.4; w2 = h * (.30 - .065 * (k - 1)) * .9 if k else w * .92; m = 7
                g = [[(x + .45 + (1.6 if not slack else .5) * math.sin(math.pi * v / m) * (1 - .6 * abs(u / m * 2 - 1) ** 2) * h / 22, (u / m * 2 - 1) * (w * .93 + (w2 - w * .93) * v / m), z - (z - low) * v / m) for u in range(m + 1)] for v in range(m + 1)]
                for v in range(m):
                    for u in range(m): f.face([g[v][u], g[v][u + 1], g[v + 1][u + 1], g[v + 1][u]], "sail")
            else: f.tube([(x + .3, -w * .9, z - .12), (x + .3, 0, z - .22), (x + .3, w * .9, z - .12)], [.09, .17, .09], "sail", 6)
            for s in (-1, 1): line((x + .3, s * w, z), (x, 0, z + h * .11), .018)
        if shrouds:
            for s in (-1, 1):
                for j in range(4): line((x - .3 - j * .55, s * bow_width(long) / 2, deck + .8), (x, 0, deck + h * .5), .02)
                for j in range(2): line((x - 1.2 - j, s * bow_width(long) / 2, deck + .8), (x - .01 * h, 0, deck + h * .8), .016)
                for r in range(1, 9): q = r / 9.5; line((x - .3 * (1 - q), s * bow_width(long) / 2 * (1 - q), deck + .8 + (h * .5 - .8) * q), (x - 1.95 * (1 - q), s * bow_width(long) / 2 * (1 - q), deck + .8 + (h * .5 - .8) * q), .012)
    nose = (long / 2 + long * .2, deck + long * .10); f.tube([(long / 2 - 2, 0, deck + .6), (nose[0], 0, nose[1])], [.22, .08], "mast", 6)
    chain = [nose] + [t for t in sorted(tops, reverse=True)]
    for (xa, za), (xb, zb) in zip(chain, chain[1:]): line((xa, 0, za), (xb, 0, zb), .018); line((xa, 0, za if (xa, za) == nose else deck + (za - deck) * .5), (xb, 0, deck + (zb - deck) * .5), .02)
    return tops


def bow_width(long): return long * .25


def flag(f, x, y, z, bands, long=2.4, high=1.4, lean=0.0):
    n = 9
    for b, c in enumerate(bands):
        z1, z0 = high * (1 - b / len(bands)), high * (1 - (b + 1) / len(bands))
        for i in range(n):
            p = [(x - long * t, y + .16 * math.sin(t * 7) * (t + .1), z - t * t * .35) for t in (i / n, (i + 1) / n)]; q = [(p[0][0], p[0][1], p[0][2] + z0), (p[1][0], p[1][1], p[1][2] + z0), (p[1][0], p[1][1], p[1][2] + z1), (p[0][0], p[0][1], p[0][2] + z1)]; f.face(q, c); f.face([(a[0], a[1] + .01, a[2]) for a in q[::-1]], c)


def fluyt(sails=True):
    f = Form(); long = 30; hull(f, long, 7.6, 2.4, 1.7, "hull", "clap_ochre", stern=.8)
    f.block(-14.4, -2.7, 3.6, -8.6, 2.7, 5.4, "clap_ochre", top="plank"); k = Wall(f, -14.45, 2.4, 3.6, 270)
    for i in range(3): k.window(.8 + i * 1.6, .4, 1.0, .9, bars=(2, 2))
    t = rig(f, [(8, 17), (-.5, 20), (-10, 13)], long, 3, sails, True, 2); f.block(9, -2.6, 3.3, 13, 2.6, 4.2, "hull", top="plank")
    flag(f, t[1][0], 0, t[1][1], ("#a8482a", "#cfc6b2", "#2b4163")); flag(f, -15.4, 0, 7, ("#a8482a", "#cfc6b2", "#2b4163"), 3, 2); f.beam((-15, 0, 4), (-15.4, 0, 9.4), .1, "mast"); return f.made("fluyt")


def merchantman(sails=False, dark=False):
    f = Form(); long = 34; hull(f, long, 8.6, 2.8, 1.0, "#1f2224 r0.6" if dark else "hull", "trim" if dark else "clap_ochre")
    f.block(-14.5, -2.6, 3.4, -9, 2.6, 4.8, "trim", top="plank"); f.block(1, -1.6, 3, 4.5, 1.6, 4.3, "trim", top="plank"); f.block(-4, -.9, 3, -2, .9, 4, "hull")
    rig(f, [(9.5, 25), (-1, 28), (-11, 22)], long, 3, sails, False, 3); return f.made("merchantman")


def sloop():
    f = Form(); long = 17; hull(f, long, 5, 1.2, .7, "hull", "clap_white"); d = 1.6; f.tube([(2, 0, d), (1.6, 0, d + 17)], [.2, .09], "mast", 7)
    f.tube([(1.8, 0, d + 1.6), (-9.5, 0, d + 2.0)], [.1, .08], "mast"); f.tube([(1.7, 0, d + 11), (-5.6, 0, d + 14.8)], [.09, .06], "mast"); f.tube([(7, 0, d + .7), (12.6, 0, d + 1.9)], [.13, .06], "mast"); m = 8
    def cloth(a, b, c, e, belly):
        a, b, c, e = map(Vector, (a, b, c, e)); g = [[(a.lerp(b, u / m)).lerp(e.lerp(c, u / m), v / m) + Vector((0, belly * math.sin(math.pi * u / m) * math.sin(math.pi * min(1, v / m * .9 + .1)), 0)) for u in range(m + 1)] for v in range(m + 1)]
        for v in range(m):
            for u in range(m): f.face([g[v][u], g[v][u + 1], g[v + 1][u + 1], g[v + 1][u]], "sail")
    cloth((1.6, 0, d + 1.9), (-9.2, 0, d + 2.3), (-5.4, 0, d + 14.5), (1.5, 0, d + 11), 1.1); cloth((2.6, 0, d + 1.5), (12.2, 0, d + 2.1), (1.8, 0, d + 14.2), (1.7, 0, d + 14), .8)
    f.block(-6, -1.4, 1.6, -2.5, 1.4, 2.6, "trim"); return f.made("sloop")


def steamboat():
    """A side-wheel river steamer, white, with two tall funnels."""
    f = Form(); long = 58; hull(f, long, 9, 1.0, .5, "trim", None, full=.6, rail=.5); white = "trim"
    for s, (x0, x1, w, z, h) in enumerate(((-26, 23, 7.4, 1.4, 2.9), (-24, 19, 7.0, 4.5, 2.6), (-20, 10, 4.6, 7.3, 2.2))):
        f.block(x0, -w / 2, z, x1, w / 2, z + h, "clap_white", top="roofing"); f.block(x0 - 1.4, -w / 2 - 1.1, z + h, x1 + 1.6, w / 2 + 1.1, z + h + .16, white, top="plank", bottom=True)
        for side, turn, x in ((-1, 0, x0), (1, 180, x1)):
            k = Wall(f, x, side * w / 2, z, turn)
            for i in range(int((x1 - x0) / 1.7)): k.window(1.0 + i * 1.7, .8, .8, 1.2, detail=False, sill=False)
        for side in (-1, 1):
            y = side * (w / 2 + 1.0)
            for i in range(int((x1 - x0 + 3) / 2.2)): f.beam((x0 - 1.3 + i * 2.2, y, z), (x0 - 1.3 + i * 2.2, y, z + h), .09, white)
            for v in (.45, .9): f.beam((x0 - 1.3, y, z + h + .16 + v), (x1 + 1.5, y, z + h + .16 + v), .05, white) if s < 2 else None
    for side in (-1, 1):
        y = side * 4.6; m = 20
        for i in range(m): a, b = math.pi * i / m, math.pi * (i + 1) / m; q = [(-2 + 5 * math.cos(a), y, 1 + 5 * math.sin(a)), (-2 + 5 * math.cos(b), y, 1 + 5 * math.sin(b)), (-2 + 5 * math.cos(b), y + side * 1.9, 1 + 5 * math.sin(b)), (-2 + 5 * math.cos(a), y + side * 1.9, 1 + 5 * math.sin(a))]; f.face(q if side < 0 else q[::-1], white)
        f.face([(-2 + 5 * math.cos(math.pi * i / m), y + side * 1.9, 1 + 5 * math.sin(math.pi * i / m)) for i in range(m + 1)], white)
        for i in range(9): a = math.pi * (i + .5) / 9; f.beam((-2 + 1.2 * math.cos(a), y + side * 1.94, 1 + 1.2 * math.sin(a)), (-2 + 4.5 * math.cos(a), y + side * 1.94, 1 + 4.5 * math.sin(a)), .35, "#8a2f22 r0.6", .06)
        f.spun([(.62, 7), (.6, 17.4), (.8, 17.7), (.8, 18.0)], "iron", 12, (5, side * 2.2, 0))
    f.block(9.2, -1.6, 9.6, 12, 1.6, 12, "clap_white", top="roofing"); k = Wall(f, 12, -1.6, 9.6, 90); k.window(1.6, .8, 2.4, 1.1, bars=(3, 1)); f.beam((-6, 0, 9), (-6, 0, 14.5), .4, "iron"); f.beam((-9.6, 0, 13.3), (-2.4, 0, 15.6), .7, "iron", .5)
    for x, z in ((27, 9), (-28, 8)): f.beam((x, 0, 2), (x, 0, z), .1, "mast")
    flag(f, -28, 0, 6.5, ("#9d3a2c", "#cfc6b2", "#9d3a2c", "#cfc6b2", "#9d3a2c"), 3, 1.7); return f.made("steamboat")


# --- What stands about in the streets, and larger works

def _both(f, name, where, smooth=False):
    m = f.made(name, smooth)
    for l in where: stand(m, 0, 0, 0, layer=l)


def fort(x, y, high, inside):
    """An earth fort with its four corners, a church roof and a flag."""
    f = Form(); z = DEEP; r = 21; pts = []
    for i in range(4):
        a = math.radians(45 + 90 * i); c = Vector((x + r * math.cos(a), y + r * math.sin(a), 0)); d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)); pts += [c - s * 7.5 - d * 6, c - s * 5 + d * 4, c + d * 10, c + s * 5 + d * 4, c + s * 7.5 - d * 6]
    n = len(pts); mid = Vector((x, y, 0))
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]; ia, ib = mid.lerp(a, .93), mid.lerp(b, .93); ja, jb = mid.lerp(a, .8), mid.lerp(b, .8); up = lambda v, h: (v.x, v.y, z + h)
        f.face([up(a, -1.5), up(b, -1.5), up(ib, 3.2), up(ia, 3.2)], "turf"); f.face([up(ia, 3.2), up(ib, 3.2), up(jb, 3.1), up(ja, 3.1)], "turf"); f.face([up(ja, 3.1), up(jb, 3.1), up(jb, 1.6), up(ja, 1.6)], "turf")
    f.face([(p.x, p.y, z + 1.6) for p in [mid.lerp(q, .8) for q in pts]], "dirt"); _both(f, "fort", ("near", "middle"))
    m = dutch(11, 20, 2, "brick_dutch", "slate", True, "#2b2b2b"); stand(m, x + 14, y + 2, z + .2, 98, 1, "middle"); stand(dutch(8, 14, 1, "brick_red", "tile_red", True), x - 12, y - 4, z + 2.4, 80, 1, "middle")
    f = Form(); f.tube([(x - 6, y + 11, z + 2), (x - 6, y + 11, z + 19)], [.16, .07], "mast"); flag(f, x - 6, y + 11, z + 16.6, ("#b8512f", "#d3cab6", "#2b4163"), 4.4, 2.6); _both(f, "flag", ("near",) if math.hypot(x - 6, y + 11) < NEAR else ("middle",))


PAINTS["turf"] = lambda p: p.end(p.tint(p.mix("#5d6637", "#81774a", p.noise(p.place, .3, 5)), bright=p.noise(p.place, 3, 4) * .8 + .6), .95, bump=p.noise(p.place, 4, 3), bump_by=.1)
PAINTS["leaf_crop"] = lambda p: p.end(p.tint(p.mix("#4d6b2f", "#7a8b45", p.hash(p.one, 1, 1)), bright=p.noise(p.place, 6, 3) + .5), .8)


def beds(x, y, high, rows=5):
    """A kitchen garden."""
    cab = Form(); cab.spun([(.05, 0), (.24, .1), (.27, .22), (.16, .36), (0, .4)], "leaf_crop", 7); cab = cab.made("cabbage", True)
    f = Form()
    for i in range(rows):
        yy = y - rows * .9 + i * 1.8; f.block(x - 6, yy - .5, high(x, yy) - .3, x + 6, yy + .5, high(x, yy) + .16, "dirt")
        for k in range(17): stand(cab, x - 5.6 + k * .7, yy + dice.uniform(-.1, .1), high(x, yy) + .14, dice.uniform(0, 360), dice.uniform(.6, 1.15))
    stand(f.made("beds"), 0, 0, 0, layer=layer_of(x, y))


def barrels(places, high):
    f = Form(); f.spun([(.0, 0), (.27, 0), (.35, .3), (.36, .47), (.35, .62), (.27, .93), (.25, .9), (0, .9)], "plank", 14)
    for z in (.12, .3, .62, .8): f.spun([(.335 - abs(z - .46) * .16 + .02, z - .025), (.335 - abs(z - .46) * .16 + .02, z + .025)], "iron", 14)
    m = f.made("barrel"); f = Form(); f.block(-.45, -.35, 0, .45, .35, .7, "plank"); [f.block(-.47, -.37, z, .47, .37, z + .1, "fence") for z in (0, .6)]; c = f.made("crate")
    for i, (x, y) in enumerate(places): stand(c if i % 4 == 3 else m, x, y, high(x, y) + .02, dice.uniform(0, 360), dice.uniform(.9, 1.1))


def wheel(f, x, y, z, r, spokes=12, paint="plank"):
    m = 24; ring_ = [(x + r * math.cos(2 * math.pi * i / m), y, z + r * math.sin(2 * math.pi * i / m)) for i in range(m + 1)]; f.tube(ring_, .055, paint, 5)
    for i in range(spokes): a = 2 * math.pi * i / spokes; f.beam((x, y, z), (x + r * math.cos(a), y, z + r * math.sin(a)), .045, paint)
    f.beam((x, y - .16, z), (x, y + .16, z), .24, paint)


def cart(x, y, high, turn):
    """A two-wheeled cart, resting on its shafts."""
    f = Form(); f.block(-1.3, -.7, .85, 1.3, .7, .95, "plank", bottom=True)
    for s in (-1, 1):
        wheel(f, 0, s * .88, .75, .75); f.beam((-1.3, s * .68, 1.4), (1.3, s * .68, 1.4), .08, "plank"); f.beam((-1.3, s * .6, .88), (-3.6, s * .5, .12), .09, "plank")
        for i in range(8): f.beam((-1.25 + i * .357, s * .68, .9), (-1.25 + i * .357, s * .68, 1.42), .05, "plank")
    f.beam((0, -.9, .75), (0, .9, .75), .09, "iron"); f.beam((1.3, -.7, 1.15), (1.3, .7, 1.15), .4, "plank", .05)
    stand(f.made("cart"), x, y, high(x, y) + .02, turn, 1, None, (0, -6))


def hay(x, y, high):
    f = Form(); f.spun([(1.6, 0), (2.1, 1.2), (2.0, 2.2), (1.2, 3.6), (.25, 4.6), (0, 4.8)], "thatch", 18); stand(f.made("hay", True), x, y, high(x, y) - .1, 0, 1)


def pier(a, b, wide, high):
    f = Form(); a, b = Vector((*a, 0)), Vector((*b, 0)); d = (b - a).normalized(); s = Vector((-d.y, d.x, 0)); z = DEEP + .15; n = int((b - a).length / .3)
    for i in range(n): p = a + (b - a) * ((i + .5) / n); f.beam(p + s * wide / 2 + Vector((0, 0, z)), p - s * wide / 2 + Vector((0, 0, z)), .27, "plank", .08)
    for i in range(int((b - a).length / 4) + 1):
        for k in (-1, 1): p = a + d * i * 4 + s * k * wide * .46; f.tube([p + Vector((0, 0, RIVER_ - 1)), p + Vector((0, 0, z + dice.uniform(.3, 1.1)))], .16, "fence", 7)
    c = b - d * 3 + s; f.tube([c + Vector((0, 0, z)), c + Vector((0, 0, z + 5))], .16, "mast"); f.beam(c + Vector((0, 0, z + 4.6)), c + d * 4 + Vector((0, 0, z + 6)), .16, "mast"); f.beam(c + d * 3.8 + Vector((0, 0, z + 5.9)), c + d * 3.8 + Vector((0, 0, z + 1.2)), .03, "iron")
    _both(f, "pier", ("middle",))


RIVER_ = -5.6


def wharf(x0, x1, y, high):
    """A timber bulkhead along the harbor, with fingers running out from it."""
    f = Form(); f.block(x0, y - 7, RIVER_ - 1, x1, y + 6, DEEP + .1, "fence", top="plank")
    for i in range(int((x1 - x0) / 2.4)): f.tube([(x0 + i * 2.4, y - 7.2, RIVER_ - 1), (x0 + i * 2.4, y - 7.2, DEEP + dice.uniform(.4, .9))], .17, "fence", 7)
    for i in range(int((x1 - x0) / 26)):
        x = x0 + 13 + i * 26; f.block(x - 2.4, y - 44, RIVER_ - 1, x + 2.4, y - 7, DEEP + .05, "fence", top="plank")
        for k in range(12):
            for s in (-1, 1): f.tube([(x + s * 2.5, y - 8 - k * 3.2, RIVER_ - 1), (x + s * 2.5, y - 8 - k * 3.2, DEEP + dice.uniform(.5, 1.1))], .17, "fence", 7)
    _both(f, "wharf", ("middle",))


DEEP = -4.5


def spire(f, x, y, z, w, stages, point, paint, roof, louver="trim_dark"):
    """A square tower that steps in, then an eight-sided point."""
    for h, w2 in stages:
        f.block(x - w2 / 2, y - w2 / 2, z, x + w2 / 2, y + w2 / 2, z + h, paint)
        for turn, px, py in ((0, x - w2 / 2, y - w2 / 2), (90, x + w2 / 2, y - w2 / 2), (180, x + w2 / 2, y + w2 / 2), (270, x - w2 / 2, y + w2 / 2)):
            k = Wall(f, px, py, z, turn); k.slab(-.3, h - .5, w2 + .3, h, .35, paint); k.slab(-.1, 0, .5, h, .22, paint); k.slab(w2 - .5, 0, w2 + .1, h, .22, paint)
            if h > 4: arch(k, w2 / 2, h * .22, w2 * .34, h * .5, louver)
        z += h
    w2 = stages[-1][1]
    for sx in (-1, 1):
        for sy in (-1, 1): f.spun([(.42, 0), (.42, 1.6), (.55, 1.7), (0, 4.4)], paint, 4, (x + sx * w2 * .46, y + sy * w2 * .46, z), math.pi / 4)
    f.spun([(w2 * .47, 0), (w2 * .3, point * .36), (.12, point)], roof, 8, (x, y, z), math.pi / 8); f.beam((x, y, z + point), (x, y, z + point + 2), .12, "iron"); f.beam((x - .7, y, z + point + 1.3), (x + .7, y, z + point + 1.3), .12, "iron")


def arch(k, u, v, w, h, paint, frame="trim", pointed=True, out=.12):
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h * .68)] + ([(w * .36, h * .82), (w * .2, h * .92), (0, h), (-w * .2, h * .92), (-w * .36, h * .82)] if pointed else [(w / 2 * math.cos(a), h * .68 + w / 2 * math.sin(a)) for a in (.5, 1.05, 1.57, 2.1, 2.64)]) + [(-w / 2, h * .68)]
    k.f.face([k.at(u + a * 1.22, v + (b - .1) * 1.05, out - .02) for a, b in pts], frame); k.f.face([k.at(u + a, v + b, out) for a, b in pts], paint, pts)
    for i in (-1, 1): k.slab(u + i * w * .16 - .03, v, u + i * w * .16 + .03, v + h * .8, out + .06, frame, out)


def chapel():
    """A brick church of the 1700s with a white wooden spire."""
    f = Form(); w, d, h = 16, 26, 9; f.block(-w / 2, 0, -1, w / 2, d, h, "stone", top=False); g = Form(); gables(g, w, d, h, 5.5, "stone", "slate", "y", .4); i = len(f.v); f.v += [(a, b + d / 2, c) for a, b, c in g.v]; f.f += [tuple(q + i for q in t) for t in g.f]; f.u += g.u; f.m += [f.slot(g.names[q]) for q in g.m]
    for turn, x, y in ((90, w / 2, 0), (270, -w / 2, d)):
        k = Wall(f, x, y, 0, turn)
        for j in range(5): arch(k, 3 + j * 5, 1.6, 1.7, 5.4, "glass", pointed=False)
    k = Wall(f, -w / 2, 0, 0, 0)
    for u in (3, w - 3): arch(k, u, 1.6, 1.7, 5, "glass", pointed=False)
    spire(f, 0, -2.4, 0, 6, ((14, 6), (7, 5), (5, 4)), 17, "stone", "slate"); k = Wall(f, -3, -5.4, 0, 0); k.door(3, 1.8, 3, "trim_dark"); return f.made("chapel")


def church():
    """A Gothic church in brown stone, with a spire over everything."""
    f = Form(); w, d, h = 22, 46, 15; f.block(-w / 2, 0, -1, w / 2, d, 9, "brownstone", top="slate"); f.block(-6.5, 0, 9, 6.5, d, h, "brownstone", top=False); g = Form(); gables(g, 13, d, h, 7.5, "brownstone", "slate", "y", .4); i = len(f.v); f.v += [(a, b + d / 2, c) for a, b, c in g.v]; f.f += [tuple(q + i for q in t) for t in g.f]; f.u += g.u; f.m += [f.slot(g.names[q]) for q in g.m]
    for turn, x, y in ((90, w / 2, 0), (270, -w / 2, d)):
        k = Wall(f, x, y, 0, turn)
        for j in range(7):
            arch(k, 3.8 + j * 6.3, 2, 2.2, 5.6, "glass", "brownstone"); k.slab(j * 6.3 + .1, 0, j * 6.3 + 1.0, 8.4, 1.2, "brownstone"); k.slab(j * 6.3 + .3, 8.4, j * 6.3 + .8, 10.6, .7, "brownstone")
    for turn, x, y in ((90, 6.5, 0), (270, -6.5, d)):
        k = Wall(f, x, y, 9, turn)
        for j in range(7): arch(k, 3.8 + j * 6.3, 1, 1.8, 3.8, "glass", "brownstone")
    spire(f, 0, -4, 0, 9, ((20, 9), (12, 8.4), (9, 7.6)), 40, "brownstone", "brownstone"); k = Wall(f, -4.5, -8.5, 0, 0); arch(k, 4.5, .4, 3, 6.4, "trim_dark", "brownstone", out=.3); arch(k, 4.5, 9, 3, 7, "glass", "brownstone", out=.3)
    for s in (-1, 1): k = Wall(f, -w / 2 if s < 0 else 5, 0, 0, 0); arch(k, 3, 2, 2, 5.4, "glass", "brownstone")
    return f.made("church")


def castle():
    """A round stone battery at the water's edge."""
    f = Form(); f.spun([(20, -2), (19.6, 7), (20.1, 7.05), (20.1, 7.6), (18.6, 7.6), (18.6, 6.6), (0, 6.6)], "brownstone", 40)
    for i in range(20):
        a = 2 * math.pi * i / 20; k = Wall(f, 19.75 * math.cos(a) + math.sin(a) * -.8, 19.75 * math.sin(a) + math.cos(a) * .8, 0, math.degrees(a) + 90); k.slab(.3, 2.6, 1.3, 4.0, .06, "trim_dark")
    f.spun([(9, 6.6), (9, 8.4), (9.6, 8.5), (0, 12.5)], "trim", 28); f.tube([(0, 0, 12), (0, 0, 19)], .1, "mast"); AGE["old"] or flag(f, 0, 0, 16.6, ("#9d3a2c", "#cfc6b2", "#9d3a2c", "#cfc6b2", "#9d3a2c"), 4, 2.2); return f.made("castle")


def gas_lamp():
    f = Form(); f.spun([(.16, 0), (.15, .35), (.08, .5), (.055, .6), (.045, 2.9), (.09, 2.95), (.05, 3.0), (.06, 3.15)], "iron", 10); f.beam((-.32, 0, 2.75), (.32, 0, 2.75), .035, "iron")
    f.spun([(.11, 3.15), (.2, 3.68)], "lamp", 4, turn=math.pi / 4); f.spun([(.23, 3.68), (.13, 3.86), (.05, 3.92), (.05, 4.02)], "iron", 4, turn=math.pi / 4)
    for i in range(4): a = math.pi / 4 + i * math.pi / 2; f.beam((.115 * math.cos(a), .115 * math.sin(a), 3.15), (.205 * math.cos(a), .205 * math.sin(a), 3.68), .02, "iron")
    return f.made("gas_lamp")


# --- Tall buildings, new in 1931 and old in 2091

STONES = {"lime": ("#b3a78f", "#8f846f"), "buff": ("#a88a63", "#8a7050"), "red": ("#6e4538", "#57382d"), "gray": ("#8d8a83", "#6d6a64"), "white": ("#c2bcab", "#a19a88"), "brown": ("#6e5443", "#544032"), "steel": ("#7e8c92", "#5c686e")}
AGE = {"old": False}


def facade(p, stone, bay, floor, wide=".5", tall=".6"):
    """A wall full of windows, all of them drawn. Bays and floors are in meters."""
    bay, floor, wide, tall = float(bay), float(floor), float(wide), float(tall); u, v, _ = p.uv; a, b = STONES[stone]; one = p.one
    cu, cv = (u / bay).floor(), (v / floor).floor(); fu, fv = (u / bay).fract(), (v / floor).fract()
    du, dv = (fu - .5).abs(), (fv - .52).abs(); inside = (du < wide / 2) * (dv < tall / 2); frame = inside * (1 - (du < wide / 2 - .035) * (dv < tall / 2 - .03)); bar = inside * ((fv - .52).abs() < .012)
    grime = p.noise(p.join(u * 1.2, v * .25, one * 50), .09, 6); c = p.mix(a, b, (grime.step(.4, .75)))
    c = p.tint(c, bright=(fv.step(.0, .06) * .18 + .82) * (p.noise(p.join(u, v, one), 1.1, 4) * .3 + .85))
    rnd = p.hash(cu, cv, one * 77 + .5); blind = p.hash(cu, cv, one * 31 + 9.5) * .8
    glass = p.mix("#0c1013", "#39434a", p.hash(cu, cv, one * 13 + 3.5))
    glass = p.mix(glass, "#8f8874", ((fv - .52) / tall + .5 > 1 - blind * .6) * (rnd < .75) * .55)
    if AGE["old"]:
        z = p.xyz(p.place)[2]; green = p.noise(p.place, .07, 6); wet = 1 - z.step(-1, 3.5); c = p.mix(c, "#3c4a2c", ((green + (1 - z.step(0, 45)) * .16).step(.52, .7)) * .8); c = p.mix(c, "#22271f", wet * .9)
        glass = p.mix(glass, "#030404", (rnd > .55) * .9)
    base = p.mix(p.mix(c, glass, inside), "#4b4a44" if not AGE["old"] else "#3b352c", (frame.high(bar)) * .8)
    lit = (rnd < LIT["glass"]) * inside * (1 - frame) * (1 - bar * .7) * (1 - ((fv - .52) / tall + .5 > 1 - blind * .6) * .45); warm = p.mix("#ffb25a", "#ffe0a6", p.hash(cu, cv, one * 5 + 1.5))
    return p.end(base, rough=(1 - inside) * .75 + .12, glow=warm, glow_by=lit * (p.hash(cu, cv, one * 9 + 2.5) * 1.6 + .5) * GLOW["by"], bump=1 - inside, bump_by=.15)


GLOW = {"by": 1.0}
PAINTS["facade"] = facade
PAINTS["ivy"] = lambda p: p.end(p.tint(p.mix("#33481f", "#5d6b2c", p.noise(p.place, .8, 4)), bright=p.noise(p.place, 5, 3) + .45), .8, bump=p.noise(p.place, 4, 3), bump_by=.3)


def tower(w, d, tiers, stone="lime", bay=3.0, floor=3.7, crown=None, ribs=.32, top="roofing", wide=".5", tall=".6"):
    """Stacked blocks, each (height, width share, depth share), with ribs up their sides."""
    f = Form(); z = 0; skin = f"facade:{stone}:{bay}:{floor}:{wide}:{tall}"; plain = PLAIN[stone]
    for h, sw, sd in tiers:
        a, b = round(w * sw / bay) * bay, round(d * sd / bay) * bay; h = round(h / floor) * floor; z1 = z + h
        f.block(-a / 2, -b / 2, z - (2 if z == 0 else 0), a / 2, b / 2, z1, skin, top=top)
        for turn, x, y, long in ((0, -a / 2, -b / 2, a), (90, a / 2, -b / 2, b), (180, a / 2, b / 2, a), (270, -a / 2, b / 2, b)):
            k = Wall(f, x, y, 0, turn)
            for i in range(int(round(long / bay)) + 1): t = bay * (.16 if i % 3 else .24); k.slab(max(-.1, i * bay - t), z, min(long + .1, i * bay + t), z1 + (1.6 if i % 3 == 0 else .5), ribs * (1 if i % 3 else 1.5), plain)
            k.slab(-.2, z1 - .9, long + .2, z1 + .4, ribs * 1.3, plain)
            if z == 0: k.slab(-.2, floor * 3 - .5, long + .2, floor * 3 + .2, .6, plain)
        z = z1
    a, b = w * tiers[-1][1], d * tiers[-1][2]
    if crown == "pyramid": f.block(-a * .42, -b * .42, z, a * .42, b * .42, z + 5, plain); f.spun([(a * .56, z + 5), (a * .16, z + 5 + a * .95), (a * .10, z + 5 + a * .98), (a * .10, z + 9 + a), (0, z + 16 + a)], "copper", 4, turn=math.pi / 4)
    elif crown == "gothic":
        f.spun([(a * .5, z), (a * .44, z + 9), (a * .2, z + 26), (a * .16, z + 31), (0, z + 46)], "copper", 8, turn=math.pi / 8)
        for sx in (-1, 1):
            for sy in (-1, 1): f.spun([(1.5, z), (1.5, z + 7), (0, z + 15)], plain, 6, (sx * a * .46, sy * b * .46, 0))
    elif crown == "dome": f.spun([(a * .42, z), (a * .42, z + 6)], plain, 16); f.spun([(a * .45, z + 6), (a * .43, z + 10), (a * .33, z + 15), (a * .15, z + 19), (a * .1, z + 23), (0, z + 30)], "copper", 16)
    elif crown == "mast": f.block(-a * .3, -b * .3, z, a * .3, b * .3, z + 8, plain); f.spun([(3, z + 8), (2.2, z + 26), (.8, z + 30), (.2, z + 52)], "#8f9698 r0.35 m0.8", 10)
    else:
        f.block(-a * .3, -b * .25, z, a * .15, b * .25, z + 5.5, plain, top="roofing"); water_tank(f, a * .3, b * .1, z, 2.1, 3.4, 4.2)
    return f.made("tower")


PLAIN = {k: "ashlar:" + k for k in STONES}
def ashlar(p, stone):
    a, b = STONES[stone]; c = p.tint(p.mix(a, b, p.noise(p.place, .12, 6).step(.4, .75)), bright=p.noise(p.place, .8, 4) * .35 + .85)
    if AGE["old"]: z = p.xyz(p.place)[2]; c = p.mix(p.mix(c, "#3c4a2c", (p.noise(p.place, .07, 6) + (1 - z.step(0, 45)) * .16).step(.5, .68) * .85), "#22271f", (1 - z.step(-1, 3.5)) * .9)
    return p.end(c, .85)
PAINTS["ashlar"] = ashlar


def skyline(put):
    """The towers of 1931, at the places where they still stand in 2091. `put(mesh, x, y, turn, tall)`."""
    T = tower; place = put
    def put(m, x, y, turn, tall):  # The tallest stand well back, where their tops can be seen.
        k = max(1, tall / 62); place(m, 30 + (x - 30) * (1 + (k - 1) * .75), y * (1 + (k - 1) * .5), turn, tall)
    put(T(42, 34, [(62, 1, 1), (26, .8, .8), (40, .58, .62), (22, .42, .46)], "lime", crown="pyramid"), 128, -38, 0, 150)
    put(T(38, 38, [(70, 1, 1), (18, .84, .84), (44, .6, .6), (16, .44, .44)], "white", crown="gothic"), 196, 88, 8, 160)
    put(T(48, 30, [(78, 1, 1), (22, .7, .9)], "buff"), 142, 34, 0, 100); put(T(30, 30, [(84, 1, 1), (12, .8, .8)], "red", 2.7, 3.5), 178, -12, 0, 96)
    put(T(34, 40, [(48, 1, 1), (16, .8, .85), (12, .6, .7), (9, .4, .5)], "brown"), 96, 70, 0, 85); put(T(36, 26, [(56, 1, 1)], "gray", 3, 3.6), 116, -92, 0, 56)
    put(T(26, 30, [(66, 1, 1), (20, .72, .76), (8, .5, .5)], "lime", crown="dome"), 172, -78, 0, 94); put(T(44, 44, [(90, 1, 1), (40, .72, .72), (56, .5, .5), (24, .34, .34)], "lime", crown="mast"), 330, 60, 0, 210)
    put(T(40, 40, [(80, 1, 1), (30, .75, .75), (60, .52, .52)], "gray", crown="pyramid"), 392, -46, 0, 170); put(T(50, 36, [(64, 1, 1), (24, .8, .8)], "red", 3, 3.6), 262, -30, 0, 88); put(T(36, 36, [(74, 1, 1), (18, .7, .7), (14, .5, .5)], "buff"), 246, -112, 0, 106)
    put(T(46, 40, [(58, 1, 1), (22, .8, .8), (14, .55, .6)], "white"), 262, 150, 0, 94); put(T(40, 30, [(96, 1, 1)], "brown", 2.8, 3.5), 226, 34, 0, 96); put(T(36, 36, [(70, 1, 1), (30, .66, .66)], "gray"), 120, 142, 0, 100); put(T(30, 44, [(44, 1, 1), (10, .8, .9)], "red", 2.7, 3.5), 66, 104, 0, 54)
    put(T(44, 38, [(88, 1, 1), (34, .68, .7), (20, .4, .4)], "lime"), 470, 40, 0, 142); put(T(40, 40, [(60, 1, 1), (40, .7, .7), (40, .45, .45)], "white", crown="gothic"), 430, 180, 0, 140); put(T(50, 40, [(80, 1, 1), (20, .7, .7)], "buff"), 380, -140, 0, 100); put(T(36, 30, [(72, 1, 1)], "gray"), 560, -40, 0, 72); put(T(60, 40, [(46, 1, 1), (14, .8, .8)], "red"), 340, -190, 0, 60); put(T(40, 40, [(110, 1, 1), (30, .6, .6)], "lime", crown="pyramid"), 620, 100, 0, 140)
    put(T(44, 36, [(66, 1, 1), (18, .8, .8), (12, .5, .5)], "buff"), 150, 236, 0, 96); put(T(38, 38, [(52, 1, 1), (12, .7, .7)], "red"), 60, 210, 0, 64); put(T(60, 26, [(40, 1, 1)], "gray"), -40, 190, 0, 40)


def frame_tower(floors=19, bays=(7, 5), bay=6.0, tall=3.8, clad=5):
    """A tower going up: walls below, bare steel above, and a derrick on top."""
    f = Form(); w, d = bays[0] * bay, bays[1] * bay; h = clad * tall; f.block(-w / 2, -d / 2, -2, w / 2, d / 2, h, f"facade:lime:3.0:{tall}:.5:.6", top="roofing"); steel = "#6b3524 r0.7 m0.2"
    for i in range(bays[0] + 1):
        for j in range(bays[1] + 1):
            up = floors - (3 if i < 2 else 0) - (1 if j == 0 and i > 4 else 0); x, y = -w / 2 + i * bay, -d / 2 + j * bay; f.beam((x, y, h), (x, y, up * tall), .55, steel)
    for fl in range(clad, floors + 1):
        for i in range(bays[0] + 1):
            for j in range(bays[1] + 1):
                up = floors - (3 if i < 2 else 0) - (1 if j == 0 and i > 4 else 0)
                if fl > up: continue
                x, y, z = -w / 2 + i * bay, -d / 2 + j * bay, fl * tall
                if i < bays[0] and not (fl > floors - 3 and i < 2): f.beam((x, y, z), (x + bay, y, z), .3, steel, .5)
                if j < bays[1]: f.beam((x, y, z), (x, y + bay, z), .3, steel, .5)
        if fl < floors - 4: f.block(-w / 2, -d / 2, fl * tall + .25, w / 2, d / 2, fl * tall + .42, "plank", bottom=True)
    top = floors * tall; f.beam((6, 0, top), (6, 0, top + 15), .5, "#8d7a3c r0.6"); f.beam((6, 0, top + 1), (-15, -9, top + 13), .4, "#8d7a3c r0.6")
    for q in ((-14, 12), (20, 12), (20, -13)): f.beam((6, 0, top + 15), (*q, top), .06, "iron")
    f.beam((6, 0, top + 15), (-15, -9, top + 13), .06, "iron"); f.beam((-15, -9, top + 13), (-15, -9, top - 9), .05, "iron"); f.beam((-18, -9, top - 9.4), (-12, -9, top - 9.4), .4, steel); return f.made("frame")


EL = {"x": 50.0, "z": 6.4, "from": 130, "to": -96}


def elevated():
    """The elevated railway, running north and south past the eastern windows."""
    x, top = EL["x"], DEEP + EL["z"]; iron = "#24332c r0.6 m0.2"
    for a, b in ((EL["from"], 48), (48, -48), (-48, EL["to"])):
        f = Form(); n = int(abs(a - b) / 12)
        for s in (-1, 1):
            f.beam((x + s * 2.4, a, top - .7), (x + s * 2.4, b, top - .7), .18, iron, 1.1); f.beam((x + s * 2.4, a, top - .15), (x + s * 2.4, b, top - .15), .42, iron, .1); f.beam((x + s * 2.4, a, top - 1.25), (x + s * 2.4, b, top - 1.25), .42, iron, .1)
            for k in (-.72, .72): f.beam((x + s * 1.9 + k, a, top + .28), (x + s * 1.9 + k, b, top + .28), .08, "#8a8078 r0.35 m0.8", .14)
            f.beam((x + s * 4.4, a, top + 1.15), (x + s * 4.4, b, top + 1.15), .06, iron); f.beam((x + s * 4.4, a, top + .65), (x + s * 4.4, b, top + .65), .04, iron)
        for i in range(int(abs(a - b) / .62)): f.beam((x - 4.6, a - i * .62, top + .1), (x + 4.6, a - i * .62, top + .1), .24, "fence", .18)
        for i in range(int(abs(a - b) / 2.4)):
            for s in (-1, 1): f.beam((x + s * 4.4, a - i * 2.4, top), (x + s * 4.4, a - i * 2.4, top + 1.15), .05, iron)
        for i in range(n + 1):
            y = a + (b - a) * i / n
            for s in (-1, 1): f.beam((x + s * 3.2, y, DEEP), (x + s * 3.2, y, top - 1.2), .42, iron); f.beam((x + s * 3.2, y, top - 2.6), (x + s * 1.4, y, top - 1.2), .2, iron); f.beam((x + s * 3.2, y, top - 2.6), (x + s * 3.2, y + 1.6, top - 1.2), .2, iron); f.beam((x + s * 3.2, y, top - 2.6), (x + s * 3.2, y - 1.6, top - 1.2), .2, iron); f.block(x + s * 3.2 - .5, y - .5, DEEP - .2, x + s * 3.2 + .5, y + .5, DEEP + .5, "stone")
            f.beam((x - 4, y, top - 1.0), (x + 4, y, top - 1.0), .3, iron, .6)
        o = stand(f.made("el"), 0, 0, 0, layer="near" if a == 48 else "middle")


def station(x, y, high):
    """The terminus at the end of the line."""
    f = Form(); top = DEEP + EL["z"]; f.block(x - 8, y - 26, top - .8, x + 8, y + 4, top + 1.1, "clap_green", top="plank", bottom=True)
    for i in range(9):
        for s in (-1, 1): f.beam((x + s * 6.8, y - 25 + i * 3.5, top + 1), (x + s * 6.8, y - 25 + i * 3.5, top + 4.4), .16, "iron"); f.beam((x + s * 6.8, y - 25 + i * 3.5, DEEP), (x + s * 6.8, y - 25 + i * 3.5, top - .8), .4, "iron")
    for s in (-1, 1):
        q = [(x, y - 27, top + 6.4), (x, y + 5, top + 6.4), (x + s * 8.6, y + 5, top + 4.3), (x + s * 8.6, y - 27, top + 4.3)]; f.face(q, "copper"); f.face([(a, b, c - .1) for a, b, c in q[::-1]], "plank")
        f.beam((x + s * 6.7, y - 26, top + 1.9), (x + s * 6.7, y + 4, top + 1.9), .06, "clap_green", 1.5)
        for i in range(5): f.block(x + s * 5.2 - .2, y - 24 + i * 6, top + 3.6, x + s * 5.2 + .2, y - 23.6 + i * 6, top + 3.9, "lamp")
    _both(f, "station", ("middle",))


def street_lamp():
    f = Form(); f.spun([(.24, 0), (.2, .5), (.11, .8), (.07, 6.4)], "iron", 8); f.tube([(0, 0, 6.3), (.2, 0, 7.0), (.8, 0, 7.3), (1.4, 0, 7.1), (1.55, 0, 6.8)], .045, "iron"); f.spun([(.0, 6.32), (.15, 6.38), (.17, 6.55), (.08, 6.75)], "lamp", 10, (1.55, 0, 0)); f.spun([(.24, 6.7), (.06, 6.88), (.05, 7.0)], "iron", 10, (1.55, 0, 0)); return f.made("street_lamp")


def motorcar(tone):
    """A sedan of about 1930."""
    f = Form(); body = [(-2.1, .55), (-2.1, 1.05), (-1.95, 1.75), (-1.75, 1.88), (.35, 1.86), (.5, 1.78), (.68, 1.16), (1.95, 1.08), (2.02, .95), (2.02, .55)]; w = .72
    for (x0, z0), (x1, z1) in zip(body, body[1:]): f.face([(x0, -w, z0), (x0, w, z0), (x1, w, z1), (x1, -w, z1)], tone if not (x0 == .5) else "glass")
    for s in (-1, 1):
        q = [(x, s * w, z) for x, z in body]; f.face(q if s > 0 else q[::-1], tone); k = [(-1.72, 1.2), (-1.68, 1.72), (-.75, 1.72), (-.75, 1.2)]; j = [(-.65, 1.2), (-.65, 1.72), (.3, 1.7), (.45, 1.2)]
        for win in (k, j): q = [(x, s * (w + .012), z) for x, z in win]; f.face(q if s > 0 else q[::-1], "glass")
        for x in (-1.45, 1.5):
            n = 10; f.spun([(0, 0)], "iron"); p = [(x + .36 * math.cos(2 * math.pi * i / 16), s * .82, .36 + .36 * math.sin(2 * math.pi * i / 16)) for i in range(17)]; f.tube(p, .075, "iron", 6); f.face([(x + .22 * math.cos(2 * math.pi * i / 12), s * .86, .36 + .22 * math.sin(2 * math.pi * i / 12)) for i in range(12)][::1 if s < 0 else -1], "#8a7a55 r0.5")
            m = [(x + .5 * math.cos(math.pi * i / n) * (1.15 if math.cos(math.pi * i / n) * (1 if x > 0 else -1) < 0 else 1), .38 + .44 * math.sin(math.pi * i / n)) for i in range(n + 1)]
            for (x0, z0), (x1, z1) in zip(m, m[1:]): q = [(x0, s * .68, z0), (x0, s * .98, z0), (x1, s * .98, z1), (x1, s * .68, z1)]; f.face(q if s < 0 else q[::-1], "#141414 r0.3")
        f.beam((-.95, s * .88, .42), (.98, s * .88, .42), .26, "#141414 r0.4", .05); f.spun([(0, .93), (.12, .95), (.13, 1.05), (0, 1.1)], "#b8b4a8 r0.2 m0.9", 8, (1.95, s * .5, 0))
    f.block(1.98, -.42, .6, 2.08, .42, 1.12, "#a8a59a r0.25 m0.9"); f.beam((2.35, -.85, .5), (2.35, .85, .5), .09, "#a8a59a r0.25 m0.9"); f.beam((-2.35, -.8, .5), (-2.35, .8, .5), .09, "#a8a59a r0.25 m0.9"); return f.made("car")


def liner():
    """An ocean liner at her pier."""
    f = Form(); long = 190; hull(f, long, 24, 9, 2.5, "#15171a r0.5", "#15171a r0.5", full=.72, keel=-1.5, rail=1.2, n=40); z = 10.2
    for x0, x1, w, h in ((-70, 62, 21, 3.2), (-62, 52, 20, 3.0), (-54, 44, 18, 3.0), (-6, 38, 15, 3.0)):
        f.block(x0, -w / 2, z, x1, w / 2, z + h - .25, "facade:white:2.4:3.0:.34:.4", top="plank"); f.block(x0 - 1, -w / 2 - 1.2, z + h - .25, x1 + 1, w / 2 + 1.2, z + h, "trim", bottom=True); z += h
    for x in (-34, -6, 22): f.spun([(3.4, 0), (3.2, 12), (3.35, 12.1), (3.25, 15.2), (2.9, 15.2)], "#a8452c r0.6", 18, (x, 0, z)); f.spun([(3.38, 12.2), (3.3, 15.3)], "#15171a r0.6", 18, (x, 0, z))
    for x in (-78, 74): f.tube([(x, 0, 9), (x - 3, 0, 52)], [.5, .16], "#a88955 r0.6")
    f.beam((-81, 0, 51), (71, 0, 51), .06, "iron")
    for s in (-1, 1):
        for i in range(12): f.tube([(-48 + i * 8, s * 10.6, z - 2.2), (-45 + i * 8, s * 10.8, z - 2.6), (-42 + i * 8, s * 10.6, z - 2.2)], [.3, .8, .3], "trim", 8)
    return f.made("liner")


def shed(long, wide, high=11):
    """A pier with its long shed."""
    f = Form(); f.block(-long / 2, -wide / 2, -3, long / 2, wide / 2, .6, "fence", top="plank"); f.block(-long / 2 + 3, -wide / 2 + 1.5, .6, long / 2 - 3, wide / 2 - 1.5, high * .7, "clap_green", top=False); g = Form(); gables(g, long - 6, wide - 3, high * .7, high * .3, "clap_green", "roofing", "x", .6); i = len(f.v); f.v += g.v; f.f += [tuple(q + i for q in t) for t in g.f]; f.u += g.u; f.m += [f.slot(g.names[q]) for q in g.m]
    for turn, x, y in ((0, -long / 2 + 3, -wide / 2 + 1.5), (180, long / 2 - 3, wide / 2 - 1.5)):
        k = Wall(f, x, y, .6, turn)
        for j in range(int(long / 9)): k.slab(2 + j * 8.6, .2, 7.6 + j * 8.6, 4.6, .08, "#4a5a4c r0.8"); k.window(4.8 + j * 8.6, 5.2, 4.4, 1.2, bars=(5, 2), sill=False)
    return f.made("shed")


def train(cars=5):
    """Wooden elevated cars, seen from the side."""
    f = Form(); olive = "#3a3f2a r0.5"
    for c in range(cars):
        x = c * 15.2; f.block(x + .2, -1.35, 1.1, x + 14.8, 1.35, 3.3, olive, top=olive); f.spun([(0, 0)], olive)
        q = [(-1.42, 3.3), (-1.3, 3.6), (-.7, 3.75), (-.6, 4.05), (.6, 4.05), (.7, 3.75), (1.3, 3.6), (1.42, 3.3)]
        for (a, z0), (b, z1) in zip(q, q[1:]): f.face([(x - .1, a, z0), (x - .1, b, z1), (x + 15.1, b, z1), (x + 15.1, a, z0)], "#55503f r0.8")
        k = Wall(f, x + .2, -1.36, 0, 0)
        for i in range(12): k.window(1.9 + i * .98, 1.95, .74, 1.0, frame=olive, bars=(1, 2), sill=False, glass="glass_train")
        for u in (.55, 14.05): k.slab(u - .4, 1.15, u + .4, 3.2, .03, "#2c301f r0.5"); k.window(u, 2.1, .5, .85, frame="#2c301f r0.5", bars=(1, 1), sill=False, glass="glass_train")
        k.slab(.1, 1.72, 14.5, 1.8, .05, "#8a7a45 r0.5"); f.block(x + .4, -1.2, .75, x + 14.6, 1.2, 1.1, "iron", bottom=True)
        for t in (2.4, 12.6):
            f.beam((x + t - 1.3, -1.0, .55), (x + t + 1.3, -1.0, .55), .3, "iron", .25)
            for s in (-.85, .85): f.face([(x + t + s + .42 * math.cos(2 * math.pi * i / 14), -.95, .42 + .42 * math.sin(2 * math.pi * i / 14)) for i in range(14)], "#4a4540 r0.5 m0.5")
    return f.made("train")


PAINTS["glass_train"] = lambda p: panes(p, 1.0, "#ffc77d", 2.0)


def bench():
    f = Form()
    for i in range(4): f.beam((-.9, -.05 - i * .12, .45), (.9, -.05 - i * .12, .45), .09, "plank", .035)
    for i in range(3): f.beam((-.9, .06 + i * .04, .58 + i * .13), (.9, .06 + i * .04, .58 + i * .13), .035, "plank", .1)
    for x in (-.75, 0, .75): f.tube([(x, -.42, 0), (x, -.4, .42), (x, 0, .42), (x, .16, .92)], .03, "iron", 6); f.tube([(x, .02, .42), (x, .14, 0)], .03, "iron", 6)
    return f.made("bench")
