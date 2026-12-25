#!/usr/bin/env python3
"""The rest stop's car, a two-door of about 1976, as art/models/reststop_car/car.glb.

Its shell comes from the outlines in tools/garage/car.py. The doors, the fuel door and the
steering wheel are nodes of their own, each with its hinge at its origin.
The numbers of game/props/reststop/car.gd (hinges, dials, knobs) are what the shapes here follow.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "tools/blender"), str(ROOT / "tools/garage")]
import kit
import bpy
import numpy as np
from car import AMBER, BLACK, CHROME, CLEAR, GAP, PAINT, RED, RUBBER, STEEL, WHITE, Car, wheel
from mesh import Mesh, lin, mat

COLOR = lin("#a8481c")
INSIDE = mat("#2f6664", .7)
INSIDE_DARK = mat("#1f4a48", .8)
CARPET = mat("#183230", .95)
LINING = mat("#c8c2ae", .9)
HINGE, LATCH, SILL = .78, -.50, .335
HINGE_X = .90


def spin(degrees, axis="x"):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


def cut(part, axis, at):
    """Cuts triangles by a plane: what is below it and what is above."""
    corners, normals, m = part
    low, high = ([], []), ([], [])
    for tri, nor in zip(corners.reshape(-1, 3, 3), normals.reshape(-1, 3, 3)):
        side = tri[:, axis] - at
        if (side <= 1e-6).all():
            low[0].append(tri), low[1].append(nor)
            continue
        if (side >= -1e-6).all():
            high[0].append(tri), high[1].append(nor)
            continue
        for keep, sign in ((low, -1), (high, 1)):
            ring = []
            for i in range(3):
                j = (i + 1) % 3
                if side[i] * sign >= 0:
                    ring.append((tri[i], nor[i]))
                if side[i] * side[j] < 0:
                    t = side[i] / (side[i] - side[j])
                    ring.append((tri[i] + (tri[j] - tri[i]) * t, nor[i] + (nor[j] - nor[i]) * t))
            for k in range(1, len(ring) - 1):
                keep[0].append(np.array([ring[0][0], ring[k][0], ring[k + 1][0]]))
                keep[1].append(np.array([ring[0][1], ring[k][1], ring[k + 1][1]]))
    return [(np.concatenate(p), np.concatenate(n), m) if p else None for p, n in (low, high)]


def take_doors(body, doors):
    """Moves what lies on the doors out of the body."""
    kept = []
    for corners, normals, m in body.parts:
        tris = corners.reshape(-1, 3, 3)
        x, y, z = np.abs(tris[:, :, 0]), tris[:, :, 1], tris[:, :, 2]
        near = (x.max(1) > .70) & (y.max(1) > SILL) & (y.min(1) < .90) & (z.max(1) > LATCH) & (z.min(1) < HINGE)
        if (~near).any(): # The rest stays whole.
            kept.append((tris[~near].reshape(-1, 3), normals.reshape(-1, 3, 3)[~near].reshape(-1, 3), m))
        if not near.any():
            continue
        rest = [(tris[near].reshape(-1, 3), normals.reshape(-1, 3, 3)[near].reshape(-1, 3), m)]
        for i, sign in enumerate((1, -1)):
            left = []
            for piece in rest:
                inside = piece
                for axis, at, above in ((0, sign * .70, sign > 0), (2, HINGE - .004, False), (2, LATCH + .004, True), (1, SILL + .003, True), (1, .90, False)):
                    low, high = cut(inside, axis, at)
                    inside, out = (high, low) if above else (low, high)
                    if out:
                        left.append(out)
                    if inside is None:
                        break
                if inside is not None:
                    doors[i].parts.append(inside)
            rest = left
        kept += rest
    body.parts = kept


def build():
    c = Shell("reststop", length=4.74, half=[(-2.37, .87), (-1.5, .905), (0, .905), (1.5, .905), (2.37, .87)],
            low=[(-2.37, .33), (-1.95, .22), (-1.4, .2), (1.2, .2), (1.9, .22), (2.37, .31)],
            shoulder=[(-2.37, .845), (-1.4, .872), (-.5, .862), (.78, .858), (1.4, .85), (2.37, .815)],
            deck=[(-2.37, .845), (-1.8, .885), (.9, .885), (1.5, .895), (2.1, .875), (2.37, .83)],
            side=[(0, .10), (.05, .055), (.18, .03), (.45, .004), (.56, 0), (.60, .012), (.90, .03), (.96, .045), (1, .07)],
            wheels=[-1.76, 1.56], radius=.32, arch=.365, arch_flat=.88, cowl=1.0, rear_deck=-1.78, rake=(.05, -.02), nose_round=(.14, .05), tail_round=(.12, .04),
            fender=.74, cuts=[HINGE, LATCH, 1.0],
            cabin=dict(windshield=[.985, .40], backlight=[-1.75, -1.10], height=1.335, edge=1.265, roof_half=[(-1.2, .655), (-.3, .69), (.4, .675)], bow=.10, droop=(.03, .02),
                       sides=[(0, .035, "body"), (.80, 1, "body")], inset=.085, rear_width=.84, lining="#c8c2ae", wipers=False))
    c.shell()
    c.cabin()
    b = c.body
    steps = 14
    # Side glass between the pillars: one pane in the door, one behind it.
    def pane(s0, s1, mesh, flip, m):
        rows = []
        for s in np.linspace(s0, s1, 7):
            lo, hi = c.along(s)
            rows.append([(lo * (1 - t) + hi * t + [.022 * np.sin(np.pi * t) - .004, 0, 0]) * [flip, 1, 1] for t in np.linspace(0, 1, 6)])
        mesh.grid(rows, m, 60)
        return np.array(rows)
    doors, panes = [Mesh(), Mesh()], [Mesh(), Mesh()]
    glass = mat("#9cc0c0", .05)
    behind = None
    low_z = lambda s: c.along(s)[0][2]
    shares = np.linspace(0, 1, 400)
    at_latch = float(shares[np.argmin([abs(low_z(s) - LATCH) for s in shares])])
    for i, flip in enumerate((1, -1)):
        rows = pane(.045, at_latch - .004, panes[i], flip, glass)
        for edge in (rows[-1], rows[:, -1]): # A thin bright frame.
            doors[i].tube(edge, .008, CHROME, sides=5)
        pane(at_latch + .006, .80, c.glass, flip, glass)
    # What is painted or fixed on the sides.
    c.line_along(-2.28, 2.28, .545, CHROME, .018, .009, steps=24)
    c.line_along(-1.30, 1.10, .245, CHROME, .035, .006)
    # The mirror and the handles.
    for f in (1, -1):
        x = c.x_at(-.36, .735)
        b.box((.026, .022, .15), (f * (x + .020), .738, -.36), CHROME, .008)
        for z in (-.42, -.30):
            b.box((.03, .02, .02), (f * (x + .006), .738, z), CHROME, .005)
        b.lathe([[0, .012], [.006, .011], [.007, 0]], (f * (x + .001), .69, -.42), CHROME, "x", 8, f)
    p = c.section(.62)[0][-1]
    b.tube([[p[0] - .03, p[1] - .02, .62], [p[0] + .04, p[1] + .025, .625]], .009, CHROME, sides=6)
    for z in (HINGE + .002, LATCH - .002):
        c.line_up(z, y0=SILL, m=GAP, wide=.010)
    c.line_along(LATCH, HINGE, SILL - .001, GAP, .008, .002, steps=12)
    take_doors(b, doors)
    # The mirror's head stands above the belt, so it goes on by itself.
    doors[0].lathe([[-.05, 0], [-.045, .025], [-.02, .047], [.018, .052], [.02, .046]], (p[0] + .065, p[1] + .055, .62), CHROME, "z", 14, -1)
    doors[0].lathe([[.016, .047], [.0165, 0]], (p[0] + .065, p[1] + .055, .62), mat("#8d9aa0", .15, 1.0), "z", 14, -1)
    # Hood, trunk and lamps.
    c.deck_line(2.26, .9); c.deck_seam(1.02, 2.26, .82); c.deck_line(1.04, .82)
    c.deck_line(-1.82, .80); c.deck_seam(-2.34, -1.82, .80)
    for x in (-.24, .24):
        c.stripe(1.06, 2.24, x - .008, x + .008, PAINT, .010, 12)
    c.stripe(1.1, 2.3, -.010, .010, CHROME, .010, 12)
    b.box((1.05, .010, .05), (0, .888, 1.04), BLACK, .003) # Where the air goes in.
    c.grille(.96, .20, .615, bars=5, posts=15, frame=.022, out=.004)
    for f in (1, -1):
        b.box((.26, .25, .03), (f * .66, .62, 2.366), CHROME, .02)
        b.lathe([[-.02, .108], [.022, .108], [.030, .100], [.022, .090], [0, .088]], (f * .66, .62, 2.375), CHROME, "z", 24)
        b.box((.24, .055, .03), (f * .66, .425, 2.352), AMBER, .008)
    c.bumper(True, .475, .125, .085, .055, .34, strip=True); c.bumper(False, .475, .125, .085, .055, .34, strip=True)
    for f in (1, -1):
        c.plate((.40, .135, .03), (f * .60, .665, .002), CHROME, .010, both=False, front=False)
        for k in range(3):
            c.plate((.115, .105, .03), (f * (.475 + k * .125), .665, .012), RED, .010, both=False, front=False)
        c.plate((.09, .035, .03), (f * .33, .60, .006), WHITE, .006, both=False, front=False)
    c.plate((.34, .15, .012), (0, .665, .002), BLACK, .006, front=False)
    c.plate((.31, .125, .012), (0, .665, .009), mat("#dfe6e4", .5), .004, front=False)
    c.plate((.09, .018, .02), (0, .775, .006), CHROME, .006, front=False)
    c.exhaust(-.52, y=.235)
    # A dark hollow behind the fuel door.
    b.grid([[[c.x_at(z, y) + .0015, y, z] for y in np.linspace(.660, .790, 5)] for z in np.linspace(-1.790, -1.650, 5)], BLACK)
    # Wheels.
    spun = Mesh.lathe
    Mesh.lathe = lambda self, outline, at, m, axis="x", segments=20, side=1.0: spun(self, outline, at, m, axis, round(segments * .8), side)
    one = wheel(.32, .20, "cap", .62, white=.35)
    Mesh.lathe = spun
    for x, z in ((.79, 1.56), (.79, -1.76), (-.79, 1.56), (-.79, -1.76)):
        for corners, normals, m in one.parts:
            turn = np.array([np.sign(x), 1, 1.0])
            tris = corners * turn + [x, .32, z]
            ns = normals * turn
            b.parts.append((tris.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3), ns.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3), m) if x < 0 else (tris, ns, m))
    cabin(c, doors)
    hinge = np.array([HINGE_X, 0, HINGE])
    out = {"Body": b, "Glass": c.glass, "Door1": doors[0], "Door2": doors[1], "Pane1": panes[0], "Pane2": panes[1], "Wheel": steering_wheel(), "Flap": flap(c)}
    for name, flip in (("Door1", 1), ("Door2", -1), ("Pane1", 1), ("Pane2", -1)):
        out[name].parts = [(p - hinge * [flip, 1, 1], n, m) for p, n, m in out[name].parts]
    return out


def cabin(c, doors):
    """The seats, the dashboard, the inner side of the doors and their frames."""
    b = c.body
    b.bend = None
    # Floor, firewall and tunnel.
    b.box((1.62, .03, 2.55), (0, .215, -.31), CARPET)
    b.grid([[[x, .23, .80], [x, .42, .97], [x, .84, .99]] for x in (-.80, .80)], CARPET)
    b.grid([[[x * w, y, z] for x, y in ((-.16, .22), (-.12, .29), (-.05, .315), (.05, .315), (.12, .29), (.16, .22))] for z, w in ((-1.2, .8), (.2, .9), (.9, 1.2))], CARPET)
    for f in (1, -1):
        b.box((.10, .110, 1.30), (f * .775, .270, .14), INSIDE_DARK, .012) # Sill.
        b.box((.115, .010, 1.24), (f * .795, .327, .14), STEEL, .003)
        # Panels before and behind the door.
        for z0, z1 in ((HINGE, .99), (-1.60, LATCH)):
            rows = []
            for z in np.linspace(z0, z1, 6):
                x = c.section(z)[0][-1, 0] - .085
                rows.append([[f * x, .858, z], [f * (x - .012), .83, z], [f * (x - .012), .30, z]])
            b.grid(rows, INSIDE, 60)
        for z in (HINGE + .004, LATCH - .004):
            outer = [[c.x_at(z, y) - .004, y] for y in np.linspace(.335, .855, 8)]
            b.grid([[[f * x, y, z], [f * .74, y, z]] for x, y in outer], mat("#7a3416", .5))
        # The door: its edges and its trim.
        d = doors[0 if f > 0 else 1]
        for z in (HINGE - .006, LATCH + .006):
            d.grid([[[f * (c.x_at(z, y) - .004), y, z], [f * .775, y, z]] for y in np.linspace(.34, .858, 8)], mat("#7a3416", .5))
        d.grid([[[f * c.x_at(z, .34), .34, z], [f * .775, .34, z]] for z in (HINGE - .006, LATCH + .006)], mat("#7a3416", .5))
        zs = np.linspace(LATCH + .012, HINGE - .012, 15)
        x = .768
        face = [(0, .866, -.055), (0, .862, .0), (.008, .845, 0), (.010, .70, 0), (-.006, .69, 0), (-.006, .50, 0), (.010, .49, 0), (.012, .36, 0), (-.02, .345, 0)]
        d.grid([[[f * (x - off - q), y, z] for off, y, q in face] for z in zs], INSIDE, 30)
        for k in range(9): # Pleats.
            d.box((.006, .165, .005), (f * (x + .0055), .595, LATCH + .13 + k * .115), INSIDE_DARK, .002)
        d.box((.013, .012, 1.22), (f * (x - .012), .697, .14), CHROME, .004)
        d.box((.075, .05, .46), (f * (x - .045), .605, .13), INSIDE, .022)
        d.box((.012, .022, .11), (f * (x - .020), .755, .42), CHROME, .006)
        d.lathe([[0, .024], [.016, .022], [.02, 0]], (f * (x - .008), .545, .46), CHROME, "x", 12, -f)
        d.tube([[f * (x - .030), .545, .46], [f * (x - .036), .615, .40]], .008, CHROME, sides=6)
        d.lathe([[0, .012], [.022, .013], [.026, 0]], (f * (x - .030), .618, .398), BLACK, "x", 8, -f)
        d.lathe([[0, .010], [.018, .009], [.02, 0]], (f * (x + .02), .868, -.40), CHROME, "y", 8)
        # Speaker holes and a pocket.
    # Shelf under the rear glass, and the roof's lamp.
    b.box((1.40, .02, .42), (0, .845, -1.56), INSIDE, .006)
    b.box((1.44, .56, .04), (0, .56, -1.42), INSIDE_DARK)
    b.box((.15, .012, .10), (0, 1.300, -.35), mat("#d8d2c0", .4), .006)
    # Visors and the mirror.
    for f in (1, -1):
        b.box((.42, .15, .02), (f * .34, 1.258, .30), LINING, .009, spin(68))
    b.tube([[0, 1.285, .37], [0, 1.225, .43]], .006, CHROME, sides=5)
    b.box((.22, .058, .018), (0, 1.205, .425), BLACK, .008, spin(-8))
    b.box((.205, .045, .003), (0, 1.205, .4145), mat("#8d9aa0", .15, 1.0), 0, spin(-8))
    dash(b, c)


def dash(b, c):
    """Everything on its face stands where car.gd puts its knobs and dials."""
    half = .765
    shape = [(.985, .868), (.80, .872), (.735, .866), (.715, .852), (.716, .842), (.752, .832), (.748, .695), (.725, .680), (.718, .655), (.735, .628), (.86, .62)]
    left, right = -.605, -.235 # Between these the glove box is open.
    for x0, x1 in ((-half, left), (right, half)):
        b.grid([[[x, y, z] for z, y in shape] for x in np.linspace(x0, x1, 4)], INSIDE, 32)
    above, below = [*shape[:6], (.7515, .800)], [(.900, .655), *shape[8:]]
    for some in (above, below):
        b.grid([[[x, y, z] for z, y in some] for x in (left, right)], INSIDE, 32)
    b.grid([[[x, y, z] for z, y in ((.7515, .800), (.900, .800), (.900, .655))] for x in (left, right)], BLACK, 20)
    for x in (left, right):
        b.grid([[[x, y, z] for y in (.655, .800)] for z in (.720, .900)], BLACK)
    b.box((1.50, .007, .010), (0, .834, .748), CHROME, .003)
    for x0, x1 in ((-.75, left), (right, .75)):
        b.box((x1 - x0, .007, .012), ((x0 + x1) / 2, .688, .742), CHROME, .003)
    b.box((.43, .125, .018), (.42, .762, .752), mat("#14181a", .45), .006)
    b.box((.30, .115, .018), (.03, .757, .752), mat("#3a2414", .5), .005) # Wood that isn't.
    for x in (-.70,): # A round vent at each end.
        for f in (1, -1):
            b.lathe([[0, .042], [.014, .042], [.016, .034], [.004, .032], [.004, 0]], (f * .705, .775, .748), CHROME, "z", 14, -1)
    # Heater levers under the radio.
    for k in range(3):
        b.box((.16, .004, .006), (.03, .672 - k * .012, .722), BLACK)
        b.box((.012, .010, .018), (.03 + (.03, -.05, .06)[k], .672 - k * .012, .716), CHROME, .003)
    # The steering column and the pedals.
    b.tube([[.42, .795, .50], [.42, .62, .82]], .034, INSIDE_DARK, sides=10)
    b.tube([[.42, .775, .535], [.42, .755, .575]], .043, INSIDE_DARK, sides=12)
    b.tube([[.385, .765, .555], [.27, .785, .53]], .006, CHROME, sides=6)
    b.lathe([[-.012, 0], [-.008, .011], [.008, .011], [.012, 0]], (.265, .786, .529), BLACK, "x", 8)
    for x, w in ((.50, .07), (.36, .13)):
        b.box((w, .085, .014), (x, .36, .86), RUBBER, .006, spin(-32))
        b.tube([[x, .37, .865], [x, .55, .90]], .007, STEEL, sides=5)


def steering_wheel():
    """Turned as car.gd turns it: the driver looks down along -Y."""
    m = Mesh()
    a = np.linspace(0, 2 * np.pi, 37)
    rim = mat("#e4e0d2", .4)
    m.tube(np.stack([np.cos(a) * .185, a * 0, np.sin(a) * .185], 1), .0125, rim, sides=8, caps=False)
    for side in (1, -1): # Two spokes that droop.
        m.grid([[[side * x, y + e, z + w * q] for q, e in ((-1, -.004), (-.6, .004), (.6, .004), (1, -.004))] for x, y, z, w in ((.035, .004, .012, .034), (.10, .0, .020, .024), (.178, -.003, .030, .016))], CHROME, 60)
    m.lathe([[-.05, .034], [-.02, .062], [.004, .060], [.014, .046], [.018, .02], [.019, 0]], (0, 0, 0), INSIDE, "y", 24)
    m.lathe([[.012, .050], [.017, .046], [.017, .042]], (0, 0, 0), CHROME, "y", 24)
    ring = np.linspace(np.pi * .12, np.pi * .88, 15)
    m.tube(np.stack([np.cos(ring) * .115, ring * 0 + .004, np.sin(ring) * .115], 1), .0045, CHROME, sides=6)
    return m


def flap(c):
    """The fuel door on the rear fender, hinged at its front edge. It follows the side's curve."""
    m = Mesh()
    f = np.array([.909, .72, -1.72 + .075])
    rows = []
    for z in np.linspace(-1.645, -1.795, 5):
        rows.append([[c.x_at(z, y) + .004, y, z] for y in np.linspace(.655, .795, 6)])
    m.grid(np.array(rows) - f, PAINT, 60)
    edge = np.array([*[r[0] for r in rows], *rows[-1][1:], *[r[-1] for r in rows[::-1][1:]], *rows[0][::-1][1:]])
    m.grid([[p - f, p - f - [.010, 0, 0]] for p in edge], PAINT, 60)
    m.box((.004, .012, .012), (.002, 0, -.135), CHROME, .002)
    return m


class Shell(Car):
    def stations(self):
        """Fewer cross-sections than the garage's cars have, where the shape hardly changes."""
        z = [self.back, self.front, self.cowl, self.rear_deck, *np.arange(-2.1, 2.2, .3), *self.k["cuts"]]
        for e, s in ((self.back, 1), (self.front, -1)):
            z += [e + s * d for d in (.012, .04, .085, .15)]
        for w in self.wheels:
            z += [w + self.arch * np.sin(a) for a in np.linspace(-np.pi / 2, np.pi / 2, 11)]
        z = np.unique(np.round(z, 3))
        keep = [z[0]]
        for q in z[1:]:
            if q - keep[-1] > .012 or q in self.k["cuts"]:
                keep.append(q)
        return np.array(keep)


def finish(m):
    rough, metal = m[4], m[5]
    return (.16, 1) if metal > .8 else (.28, .2) if rough < .42 else (.75, 0)


def to_blender(name, mesh):
    made = []
    glass = name in ("Glass", "Pane1", "Pane2")
    groups = {}
    for part in mesh.parts:
        groups.setdefault((0, 0) if glass else finish(part[2]), []).append(part)
    for (rough, metal), parts in groups.items():
        points = np.concatenate([p for p, _, _ in parts])
        normals = np.concatenate([n for _, n, _ in parts])
        colors = np.concatenate([np.tile([*(COLOR if m[3] == 1 else m[:3]), 1], (len(p), 1)) for p, _, m in parts])
        where, index = np.unique(np.round(points, 4), axis=0, return_inverse=True)
        index = index.ravel().reshape(-1, 3)
        good = (index[:, 0] != index[:, 1]) & (index[:, 1] != index[:, 2]) & (index[:, 0] != index[:, 2])
        corners = np.repeat(good, 3)
        data = bpy.data.meshes.new(name)
        data.from_pydata([(x, -z, y) for x, y, z in where], [], index[good].tolist())
        thing = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(thing)
        kit.paint(thing, "#9cc0c0 r0.05 a0.16" if glass else "#ffffff r%.2f m%.2f" % (rough, metal))
        if not glass:
            data.color_attributes["Color"].data.foreach_set("color", colors[corners].astype(np.float32).ravel())
        data.shade_smooth()
        n = normals[corners] * [1, 1, 1]
        data.normals_split_custom_set([(x, -z, y) for x, y, z in n])
        made.append(thing)
    return made


def seats():
    """Benches with rolled edges and pleats."""
    out = []
    def cushion(size, at, turn=(0, 0, 0), pleats=11, face="top"):
        w, h, d = size
        thing = kit.box(size, at, "#2f6664 r0.75", r=min(h, d) * .38, turn=turn, steps=3)
        return thing
    def bench(z, wide, deep, tall, lean, y=.25):
        parts = []
        n = 12
        for half in (-1, 1) if wide > 1.4 and z > -.5 else (0,):
            w = wide / 2 - .012 if half else wide
            x = half * (w / 2 + .008)
            count = 6 if half else 10
            for i in range(count): # Each roll is a pleat.
                px = x - w / 2 + .06 + (w - .12) * (i + .5) / count
                pw = (w - .12) / count + .010
                parts.append(kit.box((pw, .085, deep - .10), (px, y + .095, z + .012), "#2f6664 r0.75", r=.030, steps=1))
                parts.append(kit.box((pw, tall - .12, .075), (px, y + .20, z - deep / 2 - .018 - .02), "#2f6664 r0.75", r=.028, turn=(-lean, 0, 0), steps=1))
            parts.append(kit.box((w, .15, deep), (x, y, z), "#2b5f5d r0.75", r=.05, steps=2))
            back = kit.box((w, tall, .11), (x, y + .10, z - deep / 2 - .055), "#2b5f5d r0.75", r=.045, turn=(-lean, 0, 0), steps=2)
            parts.append(back)
        return parts
    out += bench(-.12, 1.52, .52, .54, 11)
    out += bench(-.95, 1.44, .50, .50, 13, y=.24)
    kit.shade(out, reach=.06, strength=.55, rays=12)
    return out


if __name__ == "__main__":
    kit.start()
    nodes = {name: to_blender(name, mesh) for name, mesh in build().items()}
    nodes["Body"] += seats()
    nodes["Lens"] = [kit.lathe([(.090, .0), (.089, .022), (.070, .031), (.040, .037), (0, .039)], "#dfe8e8 r0.16 m0.5", turn=(90, 0, 0), sides=24)]
    if len(sys.argv) > 1: # Pictures to look at.
        hinge = kit.game(HINGE_X, 0, HINGE)
        for name, flip in (("Door1", 1), ("Pane1", 1), ("Door2", -1), ("Pane2", -1)):
            for t in nodes[name]:
                t.location = (flip * HINGE_X, -HINGE, 0)
                if "open" in sys.argv and flip > 0:
                    t.rotation_euler[2] = -1.05
        for t in nodes["Wheel"]:
            t.matrix_world = kit.Matrix.Translation(kit.game(.42, .80, .47)) @ kit.turned(-60, 0, 0)
        for t in nodes["Lens"]:
            t.matrix_world = kit.Matrix.Translation(kit.game(.66, .62, 2.372)) @ t.matrix_world
        for t in nodes["Flap"]:
            t.location = kit.game(.909, .72, -1.645)
        print("triangles", {k: kit.triangles(v) for k, v in nodes.items()})
        bpy.context.view_layer.update()
        for name, at, to, zoom in (("side", (6, 1.5, 0), (0, .6, 0), 50), ("front", (3.0, 1.5, 4.2), (0, .55, .4), 42), ("back", (3.0, 1.5, -4.2), (0, .55, -.4), 42), ("in", (.1, 1.15, -.55), (.12, .72, .7), 22)):
            if len(sys.argv) < 3 or name in sys.argv[2:]:
                kit.look(f"{sys.argv[1]}/car_{name}.png", at, to, (800, 500), zoom)
    else:
        kit.export("art/models/reststop_car/car.glb", nodes, baked=True)
