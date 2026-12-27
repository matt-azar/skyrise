#!/usr/bin/env python3
"""Sculpts the hull of the moon base: rounded pressure vessels over the plain walls, with their
frames, blankets, ports, tanks, pipes and aerials.

  python3 tools/moon/models/outside_hull.py      (with Blender as a Python module, see tools/blender/kit.py)

It writes art/models/moon_outside/hull.glb, whose origin is the middle of the floor, with the nodes
  Skin      the vessels               Fittings   frames, port hoods and what is bolted on
  Words     what is painted on them   Solid      what the player walks into
The rooms, walls and ports are laid out in tools/floors/moon_base.py. When they move, change CANS and PORTS.
"""
from outside_kit import *
import bmesh # After Blender, which brings it

LAND, FOOT, LOFT = -.5, -.34, 2.96 # The ground, the hull's lower edge, and just over the ceilings
WALL = .16                         # From the middle of an outer wall to its outside
N = 2.5                            # How square a section is: 2 is an ellipse
WAIST = 1.25                       # Where a section is widest
ROOMS = [(-6, 1.3, 6, 7), (-1.7, 7, 1.7, 10.2), (-6, -4, -4, 1.3), (4, -4, 6, 1.3), (-4, -4, 4, 1.3), (-6, -12, 6, -4), (-18, -1, -6, 7), (-18, -11, -6, -1), (6, -1, 18, 7), (6, -11, 12, -1), (12, -11, 18, -1)]
# Side, middle along it, sill, width, height
PORTS = [("s", -15, .95, 1.9, 1.0), ("s", -10, .95, 1.9, 1.0), ("s", -3.8, 1.05, 1.5, .9), ("s", 3.8, 1.05, 1.5, .9), ("s", 9, .95, 1.9, 1.0), ("s", 15, .95, 1.9, 1.0),
         ("w", 3, 1.2, .9, .7), ("w", -8.5, 1.2, .9, .7), ("w", -3.5, 1.2, .9, .7), ("n", -3, 1.2, .9, .7), ("n", 0, 1.2, .9, .7), ("n", 3, 1.2, .9, .7), ("n", 9, 1.2, .9, .7), ("n", 15, 1.05, 1.6, .9),
         ("e", -6, 1.05, 1.6, .9), ("e", 3, 1.2, .9, .7)]
file = File()


class Can:
    """A vessel lying along x or z, from `a` to `b`, over a room `half` wide to each side of `mid`."""

    def __init__(self, lies, a, b, mid, half, top, texture, tone, frames, light=(), deep=.6, blunt=3.5, wide=.42, low=3.3, ends=(True, True)):
        self.lies, self.a, self.b, self.mid, self.half, self.top = lies, a, b, mid, half, top
        self.texture, self.tone, self.frames, self.light, self.deep, self.blunt, self.low, self.ends = texture, tone, frames, light, deep, blunt, low, ends
        self.wide = half + WALL + wide

    def section(self, count=88, out=0.0):
        """[across, height] around, from the bottom over +across to the top and down again, evenly spaced, with where they face."""
        a = np.linspace(-math.pi / 2, math.pi * 1.5, 4001)
        c, s = np.cos(a), np.sin(a)
        x = np.sign(c) * np.abs(c) ** (2 / N) * self.wide
        y = WAIST + np.sign(s) * np.abs(s) ** (2 / N) * np.where(s > 0, self.top - WAIST, self.low)
        run = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
        at = np.linspace(0, run[-1], count + 1)
        p = np.stack([np.interp(at, run, x), np.interp(at, run, y)], 1)
        n = np.roll(p[:-1], -1, 0) - np.roll(p[:-1], 1, 0)
        n = np.stack([n[:, 1], -n[:, 0]], 1); n /= np.linalg.norm(n, axis=1)[:, None]
        n = np.vstack([n, n[:1]])
        return p + n * out, n, np.abs(at - run[-1] / 2) # And how far down from the ridge

    def world(self, u, p):
        """Places from along, and [across, height]."""
        u = np.broadcast_to(np.asarray(u, float), p[..., 0].shape)
        return np.stack([u, p[..., 1], p[..., 0] + self.mid], -1) if self.lies == "x" else np.stack([p[..., 0] + self.mid, p[..., 1], u], -1)

    def on(self, u, y, hand, out=0.0):
        """A place on the side at a height, and where it faces. `hand` is 1 for +across."""
        p, n, _ = self.section(600)
        mine = np.where((p[:, 0] * hand > 0) & (p[:, 1] < self.top))[0]
        i = mine[np.abs(p[mine, 1] - y).argmin()]
        q = p[i] + n[i] * out
        zero = self.world(0.0, np.zeros(2))
        return self.world(u, q), self.world(0.0, n[i]) - zero


CANS = {
    "galley": Can("x", -18, -6, 3, 4, 4.75, "panel", "#b6b9b2", (.03, 5.5, 11.97), (.95, 1.25 + 3.2, 7.0 - .05, 9.6, 10.8)),
    "bunks": Can("x", -18, -6, -6, 5, 5.1, "quilt", "#aeb0a6", (.03, 6, 11.97), (2, 4, 8, 10)),
    "suit": Can("x", -6, 6, 4.15, 2.85, 4.35, "quilt", "#b2b5ac", (.05, 11.95), (3.75, 8.25)),
    "lab": Can("x", -6, 6, -8, 4, 4.7, "panel", "#b3b7b1", (.03, 6, 11.97), (1.6, 4.5, 7.5, 10.4)),
    "control": Can("x", 6, 18, 3, 4, 4.75, "panel", "#b6b9b2", (.03, 6.0, 11.97), (1.2, 4.75, 7.25, 10.8)),
    "works": Can("z", -11, -1, 9, 3, 4.4, "ribbed", "#a4aaac", (.03, 5, 9.97), (2.5, 7.5)),
    "observatory": Can("z", -11, -1, 15, 3, 4.3, "quilt", "#b2b4ac", (.03, 3.4, 9.97), (6.8, 8.4)),
    "airlock": Can("z", 7.0, 10.36, 0, 1.7, 3.8, "panel", "#a9aeae", (.9, 3.28), (2.1,), deep=.42, blunt=9, wide=.40, low=2.7),
}
DOOR = (-.86, .86, 2.80) # The hole in the airlock's end


def buried(p, by=.0):
    """Whether a place is in a room, or under the hull's edge."""
    if p[1] < FOOT - 1e-4: return True
    return p[1] < LOFT and any(a - WALL - by < p[0] < c + WALL + by and b - WALL - by < p[2] < d + WALL + by for a, b, c, d in ROOMS)


def port_box(port, more=.0):
    """The hole a port needs, as low and high corners in the world."""
    side, at, sill, w, h = port
    w, h, y = w / 2 + more, h / 2 + more, sill + h / 2
    if side in "sn":
        z = 7 if side == "s" else (-12 if abs(at) < 6 else -11)
        return (at - w, y - h, z - 1.2), (at + w, y + h, z + 1.2)
    x = 18 if side == "e" else -18
    return (x - 1.2, y - h, at - w), (x + 1.2, y + h, at + w)


def clip(dots, faces, holes, lay=None, paint_="#ffffff r0.5", crease=60):
    """A thing from places in the world, cut open for the rooms and the holes."""
    mesh = bpy.data.meshes.new("clip")
    mesh.from_pydata([game(*p) for p in dots], [], faces)
    if lay is not None:
        layer = mesh.uv_layers.new(name="Lay")
        for loop in mesh.loops: layer.data[loop.index].uv = lay[loop.index]
    thing = kit._add("clip", mesh, paint_)
    grid = bmesh.new(); grid.from_mesh(mesh)

    def cut(axis, at, near=None):
        normal = game(*[1. if k == axis else 0. for k in range(3)])
        picked = [f for f in grid.faces if near is None or near(f)]
        edges = {e for f in picked for e in f.edges}; verts = {v for f in picked for v in f.verts}
        bmesh.ops.bisect_plane(grid, geom=[*verts, *edges, *picked], dist=1e-5, plane_co=normal * at, plane_no=normal)

    spot = lambda f: (lambda c: (c.x, c.z, -c.y))(f.calc_center_median())
    cut(1, FOOT)
    cut(1, LOFT)
    low = lambda f: spot(f)[1] < LOFT
    for a, b, c, d in ROOMS:
        over = lambda f, box=(a, b, c, d): low(f) and box[0] - 2.5 < spot(f)[0] < box[2] + 2.5 and box[1] - 2.5 < spot(f)[2] < box[3] + 2.5
        for axis, at in ((0, a - WALL), (0, c + WALL), (2, b - WALL), (2, d + WALL)): cut(axis, at, over)
    for lo, hi in holes:
        around = lambda f, lo=lo, hi=hi: all(lo[k] - 1 < spot(f)[k] < hi[k] + 1 for k in range(3))
        for axis in range(3):
            if hi[axis] - lo[axis] < 2.39: # Not through the wall
                cut(axis, lo[axis], around); cut(axis, hi[axis], around)
    gone = [f for f in grid.faces if buried(spot(f)) or any(all(lo[k] < spot(f)[k] < hi[k] for k in range(3)) for lo, hi in holes)]
    bmesh.ops.delete(grid, geom=gone, context="FACES")
    grid.normal_update()
    grid.to_mesh(mesh); grid.free()
    mesh.shade_smooth()
    mesh.set_sharp_from_angle(angle=math.radians(crease))
    return thing


def face_out(dots, faces, middle):
    """Turns faces away from the vessel's middle line."""
    out = []
    for f in faces:
        p = [dots[i] for i in f]
        n = np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0]))
        c = np.mean(p, 0)
        out.append(f if n @ (c - middle(c)) > 0 else f[::-1])
    return out


def vessel(can, coarse=False):
    """The skin with its two round ends."""
    holes = [] if coarse else [port_box(p, .13) for p in PORTS]
    if can is CANS["airlock"]: holes = [((DOOR[0], -1, 9.8), (DOOR[1], DOOR[2], 11.5))]
    if can is CANS["suit"]: holes = [*holes, ((-1.95, -1, 6), (1.95, 3.35, 8.5))]
    count = 28 if coarse else 88
    p, n, down = can.section(count)
    long = can.b - can.a
    steps = np.linspace(0, long, 3 if coarse else round(long / .5) + 1)
    dots, lay = [], []
    for u in steps: dots += list(can.world(can.a + u, p[:-1]))
    faces, laid = [], []
    for i in range(len(steps) - 1):
        for j in range(count):
            k = (j + 1) % count
            faces.append((i * count + j, i * count + k, (i + 1) * count + k, (i + 1) * count + j))
            v0, v1 = down[j], down[j + 1]
            laid.append([(steps[i], v0), (steps[i], v1), (steps[i + 1], v1), (steps[i + 1], v0)])
    line = lambda c: np.array([c[0], WAIST, can.mid]) if can.lies == "x" else np.array([can.mid, WAIST, c[2]])
    turned_ = face_out(dots, faces, line)
    lay = [q for f, g, l in zip(faces, turned_, laid) for q in (l if f == g else l[::-1])]
    things = [clip(dots, turned_, holes, lay)]
    for end, base, way in ((0, can.a, -1), (1, can.b, 1)):
        dots, faces = [], []
        rings = [1, .8, .5, 0] if coarse else [1, .995, .985, .97, .945, .91, .86, .79, .7, .58, .44, .28, .13, 0]
        for s in rings:
            out = can.deep * math.sqrt(max(0, 1 - s ** can.blunt))
            q = np.stack([p[:-1, 0] * s, WAIST + (p[:-1, 1] - WAIST) * s], 1) if s > 0 else np.array([[0, WAIST]])
            dots += list(can.world(base + way * out, q))
        for r in range(len(rings) - 1):
            for j in range(count):
                k = (j + 1) % count
                last = rings[r + 1] == 0
                faces.append((r * count + j, r * count + k, (r + 1) * count) if last else (r * count + j, r * count + k, (r + 1) * count + k, (r + 1) * count + j))
        heart = can.world(base - way * 1.5, np.array([0, WAIST]))
        things.append(clip(dots, face_out(dots, faces, lambda c: heart), holes, crease=70))
    for thing in things: paint(thing, can.tone + (" r0.42 m0.75" if can.texture == "ribbed" else " r0.5"))
    return things


BOLT = arrays([lathe([(.017, 0), (.013, .014), (0, .016)], STEEL, turn=(90, 0, 0), sides=6)])


def ring(can, u, heavy):
    """A frame around the hull. A heavy one is where two sections are bolted together."""
    outline = [(-.075, -.03), (-.072, .062), (-.007, .066), (0, .045), (.007, .066), (.072, .062), (.075, -.03)] if heavy else [(-.032, -.03), (-.028, .04), (.028, .04), (.032, -.03)]
    count = 64
    p, n, _ = can.section(count)
    dots, faces = [], []
    for du, out in outline: dots += list(can.world(can.a + u + du, p[:-1] + n[:-1] * out))
    for i in range(len(outline) - 1):
        for j in range(count):
            k = (j + 1) % count
            faces.append((i * count + j, i * count + k, (i + 1) * count + k, (i + 1) * count + j))
    # Each face points away from the middle of the frame's own section.
    turned_ = []
    for f in faces:
        q = [dots[i] for i in f]
        i, j = f[0] // count, f[0] % count
        a, b = outline[i], outline[i + 1]
        want = can.world(a[1] - b[1], n[j] * (b[0] - a[0])) - can.world(0., np.zeros(2)) # Out along the way it runs, sideways along its sides
        way = np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))
        turned_.append(f if way @ want > 0 else f[::-1])
    holes = [port_box(q, .2) for q in PORTS]
    if can is CANS["suit"]: holes.append(((-2.3, -1, 6), (2.3, 3.6, 8.5)))
    if can is CANS["airlock"]: holes = [((DOOR[0], -1, 9.8), (DOOR[1], DOOR[2], 11.5))]
    file.put("Fittings", [clip(dots, turned_, holes, paint_=("#9da2a2 r0.4 m0.6" if heavy else can.tone + " r0.45"), crease=25)])
    if heavy:
        fine, m, _ = can.section(56)
        for q, way in zip(fine[:-1], m[:-1]):
            for du in (-.04,):
                at = can.world(can.a + u + du, q + way * .064)
                if not buried(at, .1) and not any(all(lo[k] < at[k] < hi[k] for k in range(3)) for lo, hi in holes):
                    file.add("Fittings", aim(BOLT, at, can.world(0., way) - can.world(0., np.zeros(2))))


def rim(w, h, r, x=0, y=0, steps=3): return rounded(w, h, r, x, y, steps)


def port(which):
    """A deep round-cornered tube from the wall to the skin, a flange with bolts, and a cover held up over it."""
    side, at, sill, w, h = which
    y = sill + h / 2
    where, yaw = {"s": ((at, y, 7), 0), "n": ((at, y, -12 if abs(at) < 6 else -11), 180), "w": ((-18, y, at), -90), "e": ((18, y, at), 90)}[side]
    deep = .72 if side in "s" or abs(at) < 6 and side == "n" else .76
    ow, oh, r = w + .30, h + .30, .16
    things = []
    ringed = lambda W, H, R, w2, h2, r2, thick, z, tone, round_=.008: cut_out(rim(W, H, R), thick, tone, (0, 0, z), r=round_ if round_ > .006 else 0, holes=[rim(w2, h2, r2)])
    things += [ringed(ow, oh, r, w + .16, h + .16, .12, deep - .1, .1 + (deep - .1) / 2, WHITE, .004)] # The tube
    things += [ringed(w + .19, h + .19, .13, w + .0, h + .0, .05, .03, .185, "#8d9290 r0.45 m0.4"), ringed(w + .09, h + .09, .08, w - .02, h - .02, .045, .03, .205, RUBBER)] # The window's frame and its seal
    things += [ringed(ow + .16, oh + .16, r + .07, w + .13, h + .13, .11, .035, deep, "#a7acac r0.36 m0.6"), ringed(ow + .02, oh + .02, r, w + .15, h + .15, .11, .02, deep + .024, ORANGE, .006)]
    # The cover: a dished plate with ribs behind, open like an eyelid
    lid = []
    tall = h + .24
    lid += [box((ow + .06, .028, tall), (0, 0, tall / 2 + .05), "#b4b7b1 r0.5", r=.012)]
    lid += [box((.05, .022, tall - .06), (x, -.02, tall / 2 + .05), GRAY) for x in (-ow * .34, 0, ow * .34)] + [box((ow - .04, .02, .05), (0, -.018, z), GRAY) for z in (.12, tall - .02)]
    lid += [box((ow + .07, .036, .05), (0, -.004, tall + .035), ORANGE, r=.012)]
    lid += [cylinder_(.018, .10, (x, .0, .02), STEEL, (0, 0, 90)) for x in (-ow * .38, ow * .38)]
    # Side cheeks keep the low sun out.
    for x in (-1, 1): lid += [cut_out([(0, 0), (tall * .82, 0), (.03, -.17)], .012, "#a9ada7 r0.5", (x * (ow / 2 + .015), -.002, .05), (0, -90, 0), r=.002)]
    tilt = -38
    rows = move(arrays(lid), (0, oh / 2 + .085, deep + .01), pitch=tilt)
    for x in (-1, 1):
        a = np.array([x * (ow / 2 + .03), oh * .18, deep + .02]); b = np.array([x * (ow / 2 + .03), oh / 2 + .085 + math.sin(math.radians(-tilt)) * tall * .55, deep + math.cos(math.radians(tilt)) * tall * .55])
        c = a + (b - a) * .55
        things += [tube([a, c], .013, GRAY, sides=8), tube([c, b], .008, STEEL, sides=8), box((.03, .05, .04), a - [0, .025, 0], GRAY, r=.006)]
        things += [box((.05, .05, .06), (x * ow * .38, oh / 2 + .06, deep + .005), GRAY, r=.01)]
    rows = np.concatenate([rows, arrays(things)])
    inner = rim(ow + .09, oh + .09, r + .03, steps=3)
    for x, y_ in resample(inner, .24): rows = np.concatenate([rows, move(BOLT, (x, y_, deep + .017))])
    file.add("Fittings", move(rows, where, yaw))


def cylinder_(r, long, at, tone, turn=(0, 0, 0), sides=8): return lathe([(0, -long / 2), (r, -long / 2), (r, long / 2), (0, long / 2)], tone, at, turn, sides)


def resample(loop, gap):
    p = np.array(loop + loop[:1], float)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    count = max(4, round(run[-1] / gap))
    at = np.arange(count) * run[-1] / count
    return list(zip(np.interp(at, run, p[:, 0]), np.interp(at, run, p[:, 1])))


def clamp_(at, way, r):
    """A saddle that holds a pipe to the hull."""
    return aim(arrays([box((.05, r * 2 + .02, .03), (0, -r - .01, 0), STEEL), box((.05, .03, .02), (0, r, -.01), STEEL), box((.05, .03, .02), (0, -r - .03, -.01), STEEL)]), at, way)


def run(can, u0, u1, y, hand, r, tone, gap=1.0, off=None, ends=None):
    """A pipe along a side, in saddles."""
    off = r + .03 if off is None else off
    a, way = can.on(can.a + u0, y, hand, off); b, _ = can.on(can.a + u1, y, hand, off)
    path = [a, b]
    if ends: # Turned into the hull at both ends
        i0, _ = can.on(can.a + u0, y, hand, -.05); i1, _ = can.on(can.a + u1, y, hand, -.05)
        path = [i0, a, b, i1]
    file.put("Fittings", [tube(path, r, tone, sides=10)])
    long = abs(u1 - u0)
    for i in range(int(long / gap)):
        at, way = can.on(can.a + u0 + (u1 - u0) * (i + .5) / int(long / gap), y, hand, off + .002)
        file.add("Fittings", clamp_(at, way, r))


def handrail(path, out, tone="#c79a3c r0.45"):
    """A bar to hold on to, on feet. `out` is where it stands away to."""
    out = np.asarray(out, float); path = [np.asarray(p, float) for p in path]
    line = [path[0], path[0] + out * .07, *[p + out * .085 for p in path[1:-1]], path[-1] + out * .07, path[-1]] if len(path) > 2 else [path[0], path[0] + out * .085, path[1] + out * .085, path[1]]
    return [tube(line, .013, tone, sides=8), *[box((.05, .05, .012), p - np.array([0, .025, 0]), GRAY) for p in (path[0], path[-1])]]


def vessels():
    for can in CANS.values():
        file.put("Skin", vessel(can), can.texture)
        file.put("Solid", vessel(can, True))
        for u in can.frames: ring(can, u, True)
        for u in can.light: ring(can, u, False)


def head():
    """Round the elevator's head, with a louvered band, and the flat deck beside it."""
    at = (0, 0, -1.35)
    file.put("Skin", [lathe([(2.62, 3.1), (2.62, 3.4)], "#8f9494 r0.45 m0.5", at, sides=48), lathe([(2.42, 3.4), (2.42, 5.25)], "#b3b6af r0.5", at, sides=48)], "panel",
             uv=lambda p: np.stack([np.arctan2(p[:, 0], p[:, 2] + 1.35) * 2.546, -p[:, 1]], 1))
    file.put("Skin", [lathe([(2.55, 5.5), (2.5, 5.62), (2.1, 5.93), (1.5, 6.22), (.8, 6.42), (.45, 6.46)], "#a9adac r0.45 m0.3", at, sides=48)], "panel")
    deck = sheet((12.4, 5.8), "#8e918c r0.8", (0, 3.22, -1.35), parts=(1, 1))
    file.put("Skin", [deck], "quilt")
    parts = [lathe([(2.42, 3.38), (2.66, 3.38), (2.66, 3.46), (2.62, 3.48), (2.42, 3.48)], GRAY, at, sides=48), lathe([(2.42, 5.2), (2.6, 5.2), (2.64, 5.24), (2.64, 5.46), (2.58, 5.52), (2.42, 5.52)], GRAY, at, sides=48), lathe([(2.645, 5.3), (2.648, 5.31), (2.648, 5.4), (2.645, 5.41)], ORANGE, at, sides=48),
             lathe([(.0, 6.62), (.3, 6.6), (.46, 6.5), (.46, 6.4)], STEEL, at, sides=24)]
    for i in range(12):
        a = math.tau * i / 12
        x, z = math.sin(a), math.cos(a)
        parts += [box((.10, 1.74, .07), (x * 2.44, 3.46, z * 2.44 - 1.35), GRAY, r=.015, turn=(0, math.degrees(a), 0))]
        if i % 3 == 1:
            for k in range(7): parts += [box((.62, .012, .07), (math.sin(a + .26) * 2.45, 4.2 + k * .075, math.cos(a + .26) * 2.45 - 1.35), SAGE_DARK, turn=(35, math.degrees(a + .26), 0))]
            parts += [box((.72, .62, .03), (math.sin(a + .26) * 2.43, 4.14, math.cos(a + .26) * 2.43 - 1.35), DARK, r=.01, turn=(0, math.degrees(a + .26), 0))]
    file.put("Fittings", parts)
    for i in range(36):
        a = math.tau * (i + .5) / 36
        file.add("Fittings", aim(BOLT, (math.sin(a) * 2.645, 5.43, math.cos(a) * 2.645 - 1.35), (math.sin(a), 0, math.cos(a))))
    file.put("Solid", [lathe([(2.62, 3.1), (2.62, 5.5), (0, 6.6)], WHITE, at, sides=16), sheet((12.4, 5.8), WHITE, (0, 3.22, -1.35), parts=(1, 1))])


def dome():
    """Over the telescope: a turning ring, a riveted dome and its slit, shut, toward the south where the Earth is."""
    x, z = 15, -6
    r, y = 2.62, 4.72
    file.put("Skin", [lathe([(2.72, 3.5), (2.72, 4.42)], "#b2b4ac r0.5", (x, 0, z), sides=48)], "quilt", uv=lambda p: np.stack([np.arctan2(p[:, 0] - x, p[:, 2] - z) * 2.7, -p[:, 1]], 1))
    file.put("Skin", [lathe([(r * math.cos(a), y + r * .97 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 15)], "#a3a8aa r0.36 m0.7", (x, 0, z), sides=48)], "panel",
             uv=lambda p: np.stack([np.round(np.arctan2(p[:, 0] - x, p[:, 2] - z) * 2.5, 5), np.arccos(np.clip((p[:, 1] - y) / (r * .97), -1, 1)) * r], 1))
    parts = [lathe([(2.6, 4.4), (2.86, 4.4), (2.9, 4.44), (2.9, 4.5), (2.8, 4.52), (2.8, 4.58), (2.92, 4.6), (2.92, 4.72), (2.86, 4.76), (2.6, 4.76)], GRAY, (x, 0, z), sides=48)]
    for i in range(12): # Seams, and rollers under the ring
        a = math.tau * i / 12 + .13
        parts += [tube([(x + math.sin(a) * (r + .008) * math.cos(e), y + (r * .97 + .008) * math.sin(e), z + math.cos(a) * (r + .008) * math.cos(e)) for e in np.linspace(.02, 1.42, 12)], .016, STEEL, sides=6)]
        parts += [cylinder_(.05, .06, (x + math.sin(a) * 2.83, 4.55, z + math.cos(a) * 2.83), DARK, (90, math.degrees(a), 0))]
    arc = lambda dx, out: [(x + dx, y + (r * .97 + out) * math.sin(e), z + (r + out) * math.cos(e)) for e in np.linspace(.05, 1.78, 18)]
    shutter = bpy.data.meshes.new("shutter")
    rows = [arc(dx, out) for dx, out in ((-.5, .02), (-.5, .075), (-.46, .085), (.46, .085), (.5, .075), (.5, .02))]
    shutter.from_pydata([game(*p) for row in rows for p in row], [], [(a * 18 + i, a * 18 + i + 1, (a + 1) * 18 + i + 1, (a + 1) * 18 + i) for a in range(5) for i in range(17)])
    parts += [sharpen(kit._add("shutter", shutter, "#b4b7b1 r0.5"), 30), *[tube(arc(dx, .07), .028, GRAY, sides=8) for dx in (-.62, .62)]]
    parts += [box((.05, .03, .012), (x + dx, y + (r + .09) * math.sin(e), z + (r + .09) * math.cos(e)), ORANGE, turn=(90 - math.degrees(e), 0, 0)) for e in (.25, .8, 1.35) for dx in (-.42, .42)]
    file.put("Fittings", parts)
    file.put("Solid", [lathe([(2.72, 3.5), (2.72, 4.6), (2.3, 6.0), (1.3, 7.0), (0, 7.3)], WHITE, (x, 0, z), sides=16)])


def door():
    """The frame around the outer hatch, with a lamp hood, a rail to each side and the airlock's number."""
    z = 10.72
    frame = lambda dx, dy, depth, at, tone, r: cut_out([(-1.03 - dx, FOOT + .02), (-.80, FOOT + .02), *[(q[0], q[1]) for q in ((-.80, 2.50), (-.76, 2.62), (-.66, 2.70), (.66, 2.70), (.76, 2.62), (.80, 2.50))], (.80, FOOT + .02), (1.03 + dx, FOOT + .02), (1.03 + dx, 2.62), (.98 + dx, 2.80 + dy), (.85 + dx, 2.93 + dy), (.68, 2.98 + dy), (-.68, 2.98 + dy), (-.85 - dx, 2.93 + dy), (-.98 - dx, 2.80 + dy), (-1.03 - dx, 2.62)], depth, tone, (0, 0, at), r=r)
    parts = [frame(0, 0, .22, z - .06, "#a9aeae r0.38 m0.5", .012), frame(-.10, -.10, .05, z + .06, ORANGE, .008)]
    for y in np.arange(-.1, 2.6, .27):
        for x in (-.98, .98): file.add("Fittings", move(BOLT, (x, y, z + .048)))
    for x in np.arange(-.6, .61, .3): file.add("Fittings", move(BOLT, (x, 2.93, z + .048)))
    # The hood over the door, like the peak of a cap
    hood = bpy.data.meshes.new("hood")
    rows = []
    for deep, drop in ((0, 0), (.42, -.12), (.44, -.15), (.42, -.155), (0, -.035)):
        rows.append([(math.sin(a) * 1.12, 3.02 + .16 * math.cos(a * 1.0) - .12 + drop, z + .02 + deep * math.cos(a) ** .5) for a in np.linspace(-1.3, 1.3, 19)])
    hood.from_pydata([game(*p) for row in rows for p in row], [], [(a * 19 + i, (a + 1) * 19 + i, (a + 1) * 19 + i + 1, a * 19 + i + 1) for a in range(4) for i in range(18)])
    parts += [sharpen(kit._add("hood", hood, "#b4b7b1 r0.5"), 35)]
    for x in (-1, 1): parts += [tube([(x * 1.28, .55, z - .06), (x * 1.28, .55, z + .10), (x * 1.28, 1.75, z + .10), (x * 1.28, 1.75, z - .06)], .017, "#c79a3c r0.45", sides=10), box((.07, .07, .02), (x * 1.28, .515, z - .055), GRAY, r=.005), box((.07, .07, .02), (x * 1.28, 1.715, z - .055), GRAY, r=.005)]
    file.put("Fittings", parts)
    file.add("Words", word("AIRLOCK", (0, 2.86, z + .055), .12, parts=1))


def under():
    """What it stands on: a dark skirt, and screw jacks on wide feet."""
    skirts = [((-18, 7), (-1.9, 7)), ((1.9, 7), (18, 7)), ((18, 7), (18, -11)), ((18, -11), (6, -11)), ((6, -12), (-6, -12)), ((-6, -11), (-18, -11)), ((-18, -11), (-18, 7)), ((-1.75, 7), (-1.75, 10.4)), ((1.75, 10.4), (1.75, 7)), ((-1.75, 10.4), (1.75, 10.4)), ((6, -11), (6, -12)), ((-6, -12), (-6, -11))]
    for (x0, z0), (x1, z1) in skirts:
        mesh = bpy.data.meshes.new("skirt")
        mesh.from_pydata([game(x0, LAND - .1, z0), game(x1, LAND - .1, z1), game(x1, FOOT + .3, z1), game(x0, FOOT + .3, z0)], [], [(0, 1, 2, 3), (3, 2, 1, 0)])
        file.put("Fittings", [kit._add("skirt", mesh, BLACK, smooth=False)])
    jack = arrays([lathe([(0, 0), (.26, 0), (.27, .015), (.25, .035), (.09, .06), (.06, .09), (.06, .12), (.045, .12), (.045, .30), (0, .30)], STEEL, sides=20), lathe([(.045, .13), (.085, .14), (.085, .175), (.045, .185)], ORANGE, sides=8)])
    for x, z in [(-3.2, 7.32), (3.2, 7.32), (-1.55, 10.2), (1.55, 10.2), (-18.4, 6.6), (-18.4, 4.4), (18.35, 6.7), (18.35, 1.0), (18.35, -2.6), (18.35, -10.6)]: file.add("Fittings", move(jack, (x, LAND + .0, z)))


def services():
    """Pipes, cables, rails and boxes along the sides, where hands and tools would need them."""
    g, c, l, b, s, w, o, k = [CANS[n] for n in ("galley", "control", "lab", "bunks", "suit", "works", "observatory", "airlock")]
    # South: a cable tray under the eaves of the galley and the control room
    for can in (g, c):
        for i, (y, r, tone) in enumerate(((2.98, .035, "#8f9494 r0.4 m0.7"), (3.09, .022, ORANGE), (3.17, .022, CLOTH))): run(can, .35, 11.65, y, 1, r, tone, 1.5, ends=True)
        for u in (5.75, 6.4):
            at, way = can.on(can.a + u, 2.68, 1, .04)
            file.add("Fittings", aim(arrays([box((.34, .42, .13), (0, -.21, .03), "#a9aea8 r0.5", r=.02), box((.30, .38, .012), (0, -.19, .098), WHITE, r=.006), box((.03, .07, .03), (.12, -.03, .105), ORANGE, r=.006), *[box((.02, .02, .012), (x, y, .107), STEEL) for x in (-.125, .125) for y in (-.165, .165)]]), at, way))
    # Rails to hold beside the ports, low on the south side and on the round ends
    for can, us in ((g, (1.35, 4.65, 6.35, 9.7)), (c, (1.35, 4.65, 7.3, 10.7)), (l, (1.95, 3.95, 5.1, 6.9, 8.1, 10.1)), (s, (1.0, 11.0))):
        hand = -1 if can is l else 1
        for u in us:
            a, way = can.on(can.a + u, .85, hand); d, _ = can.on(can.a + u, 1.85, hand); m, _ = can.on(can.a + u, 1.35, hand)
            file.put("Fittings", handrail([a, m, d], way))
    # Pipes in the valleys between the vessels
    for i, (r, tone, tex) in enumerate(((.055, SILVER, "foil"), (.075, GOLD, "foil"), (.05, WHITE, "plain"))):
        z = -1 + (i - 1) * .2
        path = smooth([(-17.6, 3.2, z), (-17.3, 3.56 + .02 * i, z), (-14, 3.58, z), (-10, 3.56, z), (-6.6, 3.58, z), (-5.6, 3.5, z), (-4.6, 3.34, z)], 4)
        file.put("Skin" if tex == "foil" else "Fittings", [tube(path, r, tone, sides=10)], tex)
        z = -1 + (i - 1) * .2
        file.put("Skin" if tex == "foil" else "Fittings", [tube(smooth([(6.4, 3.5, z), (9, 3.56, z), (12, 3.56, z), (15, 3.56, z), (17.7, 3.5, z)], 4), r, tone, sides=10)], tex)
    for x in (-15.5, -12.5, -9.5, -7, 7.5, 10.5, 13.5, 16.5): file.put("Fittings", [box((.08, .24, .75), (x, 3.40, -1), GRAY, r=.012), box((.10, .03, .72), (x, 3.66, -1), STEEL, r=.008)])


def roofs():
    """Radiators, vents, bottles, a walk along the galley's ridge, and the ladder to it."""
    # Radiators stand along the laboratory's ridge, like a pitched roof with fins.
    for i in range(4):
        x = -4.35 + 2.9 * i
        for side in (-1, 1):
            panel_ = [box((2.6, .03, 1.45), (0, 0, 0), "#d6d8d4 r0.28", r=.01), box((2.66, .05, .05), (0, -.01, .72), GRAY), box((2.66, .05, .05), (0, -.01, -.72), GRAY), *[tube([(-1.22, -.03, z), (1.22, -.03, z)], .018, ALUMINUM, sides=5) for z in np.linspace(-.55, .55, 5)], *[box((.012, .012, 1.4), (dx, .03, 0), "#b9bcb8 r0.4") for dx in np.linspace(-1.2, 1.2, 9)]]
            file.add("Fittings", move(arrays(panel_), (x, 5.35, -8 + side * .74), pitch=side * 27))
        for dx in (-.9, .9):
            file.put("Fittings", [tube([(x + dx, 4.5, -8.5), (x + dx, 5.62, -8)], .022, ALUMINUM, sides=6), tube([(x + dx, 4.5, -7.5), (x + dx, 5.62, -8)], .022, ALUMINUM, sides=8), tube([(x + dx, 5.04, -8.27), (x + dx, 5.04, -7.73)], .016, ALUMINUM, sides=8), box((.16, .02, .12), (x + dx, 4.60, -8.52), STEEL), box((.16, .02, .12), (x + dx, 4.60, -7.48), STEEL)])
    file.put("Fittings", [tube(smooth([(-5.7, 5.70, -8), (0, 5.70, -8), (5.5, 5.70, -8), (6.1, 5.5, -8), (6.4, 4.8, -7.7), (6.8, 4.1, -7.4)], 5), .05, "#a9aeae r0.35 m0.7", sides=12)])
    file.put("Solid", [box((11.6, 1.2, .3), (0, 4.6, -8), WHITE)])
    # Vents
    vent = arrays([lathe([(.30, -.3), (.30, .0), (.21, .04), (.21, .22), (.23, .24), (.23, .27), (.21, .28), (.21, .36), (.36, .38), (.40, .42), (.40, .47), (.34, .55), (.18, .61), (0, .63)], "#a4a9aa r0.4 m0.7", sides=18), lathe([(.213, .10), (.216, .10), (.216, .17), (.213, .17)], ORANGE, sides=18), *[box((.02, .10, .02), (.3 * math.sin(a), .30, .3 * math.cos(a)), STEEL) for a in np.arange(6) * math.tau / 6]])
    for can, u, v in ((CANS["bunks"], 3.5, 0), (CANS["bunks"], 9, 0), (CANS["works"], 2.6, 0), (CANS["works"], 7, 0), (CANS["control"], 3.5, 0), (CANS["control"], 8.8, 0)):
        p = can.world(can.a + u, np.array([v, can.top])); file.add("Fittings", move(vent, p, yaw=u * 40))
    # Bottles beside the drum, strapped into racks
    bottle = arrays([lathe([(0, 0), (.20, .0), (.21, .02), (.21, 1.02), (.19, 1.13), (.12, 1.22), (.05, 1.26), (.045, 1.38), (0, 1.39)], "#7c9080 r0.42", sides=14), lathe([(.2125, .84), (.2125, .93)], ORANGE, sides=14), box((.05, .04, .10), (0, 1.33, .03), STEEL)])
    for side in (-1, 1):
        for i in range(4):
            for j in range(2): file.add("Fittings", move(bottle, (side * (3.15 + .47 * i), 3.24, -.75 - .47 * j), yaw=35 * i))
        x = side * 3.85
        file.put("Fittings", [*[box((2.0, .05, .03), (x, y, z), GRAY, r=.006) for y in (3.55, 4.1) for z in (-.52, -1.45)], *[box((.03, .05, .96), (x + dx, y, -.985), GRAY, r=.006) for y in (3.55, 4.1) for dx in (-1, 1)], *[box((.04, 1.0, .04), (x + dx, 3.22, z), GRAY, r=.006) for dx in (-1, 1) for z in (-.52, -1.45)],
                             tube(smooth([(x - side * .7, 4.62, -.98), (x, 4.72, -.98), (x + side * 1.0, 4.66, -.98), (x + side * 1.35, 4.2, -1.0), (x + side * 1.5, 3.4, -1.0)], 5), .022, "#b87a4a r0.3 m0.9", sides=8)])
        file.put("Solid", [box((2.0, 1.3, .96), (x, 3.22, -.98), WHITE)])
    # A walk of open plates along the galley's ridge to the chair
    for i in range(9):
        x = -17.3 + .72 * i
        file.put("Fittings", [box((.68, .022, .62), (x, 4.742, 3), "#8b9092 r0.5 m0.7", r=0), *[box((.025, .008, .56), (x - .28 + .08 * k, 4.762, 3), STEEL) for k in range(8)]])
    file.put("Fittings", [box((7.0, .07, .05), (-14.4, 4.69, 3 + dz), GRAY, r=.01) for dz in (-.3, .3)])
    # The ladder, up the round end and over the edge
    x, z = -18.92, 5.6
    rails = [tube(smooth([(x, LAND - .05, z + dz), (x, 3.2, z + dz), (x + .04, 4.0, z + dz), (x + .35, 4.75, z + dz), (x + .9, 5.05, z + dz * 1.1), (x + 1.45, 4.95, z + dz * 1.1), (x + 1.6, 4.42, z + dz * 1.1)], 6), .021, "#c79a3c r0.45", sides=10) for dz in (-.25, .25)]
    rungs = [tube([(x, LAND + .3 * (i + 1), z - .25), (x, LAND + .3 * (i + 1), z + .25)], .014, "#a9aeae r0.4 m0.7", sides=8) for i in range(14)]
    feet = [box((.36, .03, .14), (x + .19, y, z + dz), GRAY, r=.006) for y in (.6, 2.2) for dz in (-.25, .25)] + [box((.18, .03, .18), (x, LAND - .01, z + dz), STEEL, r=.006) for dz in (-.25, .25)]
    file.put("Fittings", rails + rungs + feet)


def aerials():
    """Masts, whips, a helix aimed at the Earth, a log-periodic, and lamps."""
    def mast(x, y, z, high):
        """A lattice of three tubes with guys."""
        parts, r = [], .13
        legs = [(math.sin(a) * r, math.cos(a) * r) for a in (0, 2.094, 4.189)]
        parts += [tube([(x + lx, y, z + lz), (x + lx * .5, y + high, z + lz * .5)], .013, "#b9bcb6 r0.45", sides=6) for lx, lz in legs]
        count = round(high / .32)
        for i in range(count):
            t0, t1 = i / count, (i + 1) / count
            for k in range(3):
                a, b = legs[k], legs[(k + 1) % 3]
                s0, s1 = 1 - t0 * .5, 1 - t1 * .5
                parts += [tube([(x + a[0] * s0, y + high * t0, z + a[1] * s0), (x + b[0] * s1, y + high * t1, z + b[1] * s1)], .005, "#b9bcb6 r0.45", sides=4, caps=False)]
        for i in range(3):
            a = math.tau * i / 3 + .5
            parts += [tube([(x + math.sin(a) * 1.5, y - .28 - (.15 if abs(x) > 1 else 0), z + math.cos(a) * 1.5), (x, y + high * .72, z)], .004, STEEL, sides=4, caps=False)]
        parts += [box((.34, .03, .34), (x, y - .02, z), GRAY, r=.01), box((.14, .03, .14), (x, y + high, z), GRAY, r=.008), tube([(x, y + high, z), (x, y + high + 1.5, z)], .006, STEEL, sides=6)]
        parts += [lathe([(.05, 0), (.055, .01), (.055, .05), (.045, .055)], GRAY, (x, y + high + .03, z), sides=16), lathe([(.045, .05), (.05, .07), (.046, .13), (.02, .165), (0, .17)], "#ff5a28 r0.25 g1.4", (x, y + high + .03, z), sides=16)]
        for i in range(4): parts += [tube([(x + .055 * math.sin(a), y + high + .07, z + .055 * math.cos(a)), (x + .055 * math.sin(a), y + high + .19, z + .055 * math.cos(a)), (x, y + high + .23, z)], .004, STEEL, sides=4) for a in [math.tau * i / 4]]
        return parts
    file.put("Fittings", mast(-16.6, 5.05, -6, 5.0) + mast(16.4, 4.70, 3, 5.0) + mast(0, 6.6, -1.35, 3.2))
    # Log-periodic on the west mast, turnstile on the east
    boom = [box((.03, .03, 1.7), (0, -.015, 0), ALUMINUM)] + [tube([(-w, 0, z_), (w, 0, z_)], .006, ALUMINUM, sides=5) for w, z_ in [(.72 * .84 ** i, -.8 + 1.6 * (1 - .84 ** i) / (1 - .84 ** 11)) for i in range(11)]]
    file.add("Fittings", move(arrays(boom), (-16.6, 9.1, -6), yaw=15))
    file.put("Fittings", [tube([(16.4 - .55 * c, 8.6 + dy, 3 - .55 * s_), (16.4 + .55 * c, 8.6 + dy, 3 + .55 * s_)], .008, ALUMINUM, sides=6) for dy in (0, .5) for c, s_ in ((1, 0), (0, 1))])
    # The helix, on the control room: a round plate, and a coil around a boom that points at the Earth.
    base = [lathe([(0, 0), (.62, 0), (.64, .012), (.62, .024), (0, .024)], "#a9aeae r0.35 m0.7", turn=(90, 0, 0), sides=36), tube([(0, 0, .02), (0, 0, 2.1)], .018, WHITE, sides=8), tube([(.16 * math.cos(t), .16 * math.sin(t), .1 + t * .0445) for t in np.arange(0, math.tau * 7, math.tau / 14)], .009, "#b87a4a r0.28 m1", sides=6)]
    base += [tube([(0, 0, .3 * i + .1), (.16 * math.cos((.3 * i) / .0445), .16 * math.sin(.3 * i / .0445), .3 * i + .1)], .006, WHITE, sides=5) for i in range(1, 7)] + [box((.18, .22, .2), (0, -.11, -.12), GRAY, r=.02)]
    file.add("Fittings", aim(arrays(base), (12, 5.75, 3), (.10, .17, .98)))
    file.put("Fittings", [tube([(12, 4.6, 3), (12, 5.65, 2.9)], .045, WHITE, sides=14), lathe([(0, 0), (.2, 0), (.2, .02), (.08, .05), (.05, .12)], GRAY, (12, 4.72, 3), sides=20), *[tube([(12 + math.sin(a) * .5, 4.68, 3 + math.cos(a) * .5), (12, 5.3, 2.95)], .014, ALUMINUM, sides=6) for a in (0, 2.1, 4.2)]])
    # Whips on the suit room and the works
    for x, y, z, h in ((-5, 4.2, 4.2, 2.2), (5, 4.2, 4.2, 2.6), (9, 4.35, -9.8, 3.0)):
        file.put("Fittings", [lathe([(0, 0), (.05, 0), (.05, .05), (.03, .08), (.02, .22), (0, .22)], DARK, (x, y, z), sides=12), tube(smooth([(x, y + .2, z), (x + .01, y + h * .6, z), (x + .08, y + h, z + .03)], 5), .005, STEEL, sides=5)])


def board():
    """The station's name over the airlock, with three lamps of its own."""
    y, z = 5.02, 7.4
    parts = [box((9.3, 1.12, .07), (0, y - .56, z), "#b6b9b2 r0.5", r=.02), *[box((9.44, .06, .15), (0, y + dy, z), GRAY, r=.015) for dy in (.55, -.61)], *[box((.06, 1.2, .15), (x, y - .6, z), GRAY, r=.015) for x in (-4.69, 4.69)]]
    parts += [box((3.09, 1.08, .012), (x, y - .54, z + .036), "#b9bcb5 r0.5", r=.004) for x in (-3.1, 0, 3.1)]
    for x in (-4.2, -1.55, 1.55, 4.2): parts += [tube([(x, 4.0, 6.5), (x, y + .5, z - .08)], .028, ALUMINUM, sides=10), tube([(x, 3.6, 6.95), (x, y - .5, z - .08)], .028, ALUMINUM, sides=10), tube([(x, 4.05, 5.6), (x, y + .5, z - .08)], .02, ALUMINUM, sides=8), box((.1, 1.1, .05), (x, y - .55, z - .06), GRAY, r=.01)]
    for x in (-3.1, 0, 3.1):
        parts += [tube(smooth([(x, y + .56, z - .02), (x, y + .85, z + .02), (x, y + .95, z + .3), (x, y + .84, z + .52)], 5), .014, GRAY, sides=8), lathe([(.03, .10), (.05, .09), (.13, .0), (.14, .0), (.055, .11), (0, .12)], ORANGE, (x, y + .74, z + .55), (18, 0, 0), sides=20), lathe([(0, .0), (.045, .01), (.05, .04), (0, .07)], "#ffe2b0 r0.3 g2.2", (x, y + .75, z + .55), sides=12)]
    file.put("Fittings", parts)
    for x in np.arange(-4.5, 4.6, .75):
        for dy in (.48, -.48): file.add("Fittings", move(BOLT, (x, y + dy, z + .04)))
    file.add("Words", word("mark_circle", (-3.95, y + .13, z + .045), .5, paint="#c4501c", parts=1), word("mark_lines", (-3.95, y - .26, z + .045), .42, parts=1), word("STILLWATER STATION", (.62, y - .01, z + .045), .92, parts=1))
    file.put("Solid", [box((9.4, 1.2, .3), (0, y - .6, z), WHITE)])


def paintwork():
    """Numbers and names on the vessels, on the skin itself."""
    names = [("galley", "GALLEY", 1), ("control", "CONTROL", 5), ("lab", "LABORATORY", 4), ("bunks", "BUNKS", 2), ("works", "WORKS", 6), ("suit", "SUIT ROOM", 3)]

    def wrap(can, u, y, hand, text, high, paint_="#26302b"):
        long = high * WORDS[text][4]
        fine, n, down = can.section(1200)
        mine = np.where((fine[:, 0] * hand > 0) & (fine[:, 1] < can.top - .02))[0]
        i = mine[np.abs(fine[mine, 1] - y).argmin()]
        run_ = down[i]
        sign = hand if can.lies == "x" else -hand # Which way the words read along it
        rows = word(text, (0, 0, 0), high, parts=1)
        grid = []
        for a in range(5):
            cell = rows.copy(); cell[:, 1] = cell[:, 1] / 5 + high * ((a + .5) / 5 - .5)
            v0, v1 = WORDS[text][3], WORDS[text][1]
            t = (cell[:, 1] / high) + .5
            cell[:, 13] = v0 + (v1 - v0) * t
            grid.append(cell)
        rows = np.concatenate(grid)
        want = run_ - rows[:, 1]
        k = np.array([mine[np.abs(down[mine] - q).argmin()] for q in want])
        at = can.world(can.a + u + sign * rows[:, 0], fine[k] + n[k] * .006)
        rows[:, 3:6] = can.world(0., n[k]) - can.world(0., np.zeros(2))
        rows[:, :3] = at
        c = [int(paint_[q:q + 2], 16) / 255 for q in (1, 3, 5)]
        rows[:, 6:9] = c
        return rows
    g, c, s, l = CANS["galley"], CANS["control"], CANS["suit"], CANS["lab"]
    file.add("Words", wrap(g, 5.0 - .3, 3.62, 1, "1", .55), wrap(g, 2.55, 3.55, 1, "GALLEY", .22), wrap(c, 6.45, 3.62, 1, "5", .55), wrap(c, 9.1, 3.55, 1, "CONTROL", .22), wrap(l, 6.4, 3.6, -1, "4", .55), wrap(l, 9.0, 3.55, -1, "LABORATORY", .22),
             wrap(s, 1.7, .42, 1, "LIFT HERE", .07), wrap(g, .75, .42, 1, "LIFT HERE", .07), wrap(g, 11.3, .42, 1, "LIFT HERE", .07), wrap(c, 11.3, .42, 1, "LIFT HERE", .07), wrap(c, .75, .42, 1, "PRESSURE VESSEL", .07))
    # On the round ends the plate is nearly level, so they are laid by the end's own form.
    def end(can, base, way, across, y, text, high, paint_="#26302b", parts=8):
        facing = (way, 0, 0) if can.lies == "x" else (0, 0, way)
        middle = can.world(base, np.array([across, y]))
        def on_end(p):
            v = (p[:, 2] if can.lies == "x" else p[:, 0]) - can.mid
            up = np.where(p[:, 1] > WAIST, can.top - WAIST, can.low)
            s_ = ((np.abs(v) / can.wide) ** N + (np.abs(p[:, 1] - WAIST) / up) ** N) ** (1 / N)
            out = can.deep * np.sqrt(np.clip(1 - s_ ** can.blunt, 0, 1)) + .008
            q = p.copy(); q[:, 0 if can.lies == "x" else 2] = base + way * out
            return q
        rows = word(text, middle, high, facing, paint_, wrap=None, parts=parts)
        # Split in height too
        halves = []
        for a in range(4):
            cell = rows.copy(); t = (cell[:, 1] - middle[1]) / high + .5
            cell[:, 1] = middle[1] + high * ((t + a) / 4 - .5)
            v0, v1 = WORDS[text][3], WORDS[text][1]
            cell[:, 13] = v0 + (v1 - v0) * (t + a) / 4
            halves.append(cell)
        rows = np.concatenate(halves); rows[:, :3] = on_end(rows[:, :3])
        return rows
    b, w, o = CANS["bunks"], CANS["works"], CANS["observatory"]
    file.add("Words", end(g, -18, -1, -.2, 3.55, "STILLWATER", .72), end(g, -18, -1, -2.6, 1.4, "1", .6, parts=2),
             end(b, -18, -1, 0, 3.72, "mark_circle", 1.05, "#c4501c"), end(b, -18, -1, 0, 2.82, "mark_lines", .95), end(b, -18, -1, 4.0, 1.5, "2", .6, parts=2),
             end(c, 18, 1, 0, 3.55, "69", 1.15), end(c, 18, 1, -2.4, 1.4, "5", .6, parts=2), end(w, -11, -1, 0, 3.0, "WORKS", .22, parts=3), end(o, -11, -1, 0, 3.15, "OBSERVATORY", .2, parts=4))


def solids():
    """More that stops the player."""
    file.put("Solid", [box((.12, 4.6, .55), (-18.92, LAND, 5.6), WHITE)])


if __name__ == "__main__":
    start()
    vessels(); head(); dome(); door(); under()
    for one in PORTS: port(one)
    services(); roofs(); aerials(); board(); paintwork(); solids()
    around = np.concatenate(file.nodes["Fittings"])
    big = np.concatenate(file.nodes["Skin"])
    print("shading", len(around), len(big))
    file.nodes["Skin"] = [darken(big, .5, .6, 16, around)]
    file.nodes["Fittings"] = [darken(around, .3, .55, 14, big)]
    file.save("art/models/moon_outside/hull.glb")
