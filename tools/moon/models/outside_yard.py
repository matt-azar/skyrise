#!/usr/bin/env python3
"""Sets out the yard around the moon base: dust banked against the hull, the tanks, the supply yard,
the aerials that listen, the cables on the ground and the porch.

  python3 tools/moon/models/outside_yard.py

It writes art/models/moon_outside/yard.glb, whose origin is the middle of the floor, with the nodes
  Near       everything built             Words   what is written on it
  Bank       dust heaped on the hull      Solid   what the player walks into
  Porch      the way down from the airlock, from the hatch's own middle
and data/moon/outside.json, with where the sandbags and small stones lie.
The land's heights are asked of tools/floors/moon_kit.py, so run this again when the land changes.
"""
from outside_things import *

sys.path.insert(0, str(ROOT / "tools/floors"))
import moon_kit # noqa: E402

file = File()
ground = moon_kit.ground
HULL = [(-18, -11, 18, 7), (-6, -12, 6, -11), (-1.7, 7, 1.7, 10.4)]
dice = np.random.default_rng(69)


def on(rows, x, z, yaw=0, y=0.0, size=1.0): file.add("Near", move(rows, (x, ground(x, z) + y, z), yaw, size))
def stop(w, h, d, x, z, yaw=0, y=0.0): file.add("Solid", move(arrays([box((w, h, d), (0, 0, 0), WHITE)]), (x, ground(x, z) + y, z), yaw))
def dark(rows, reach=.2, strength=.55): return darken(rows, reach, strength, 14)


def cable(points, r=.014, tone=RUBBER, wander=.05, lift=0.0):
    """On the ground through [x, z]. A point with three numbers says its own height."""
    p = [np.array([q[0], q[1] if len(q) == 3 else None, q[-1]], object) for q in points]
    line = [(float(a[0]), float(a[2])) for a in p]
    soft = smooth([(x, 0, z) for x, z in line], 8)
    out = []
    for i, (x, _, z) in enumerate(soft):
        k, t = divmod(i, 8)
        s = math.sin(i * .9 + r * 900) * wander if 2 < i < len(soft) - 3 else 0
        x, z = x + s, z + s * .6
        own = [p[min(k + j, len(p) - 1)][1] for j in (0, 1)]
        low = [ground(line[min(k + j, len(p) - 1)][0], line[min(k + j, len(p) - 1)][1]) + r * .55 if own[j] is None else own[j] for j in (0, 1)]
        y = ground(x, z) + r * .55 if own[0] is None and own[1] is None else low[0] + (low[1] - low[0]) * t / 8
        out.append((x, y + lift, z))
    file.put("Near", [tube(out, r, tone, sides=5, caps=False)])


# --- Dust against the walls

def bank():
    """Heaped by hand against the hull for warmth and shelter: high over the bunks, low elsewhere, and none at the doors."""
    step = .30
    xs, zs = np.arange(-24, 22.01, step), np.arange(-18, 11.01, step)
    X, Z = np.meshgrid(xs, zs)
    d = np.full(X.shape, 99.)
    for a, b, c, e in HULL: d = np.minimum(d, np.hypot(np.maximum(np.maximum(a - X, X - c), 0), np.maximum(np.maximum(b - Z, Z - e), 0)))
    s = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    high = np.full(X.shape, .78)
    high += 2.35 * s(-20.2, -17.6, X) * (1 - s(-7.6, -5.8, X)) * s(-10.4, -11.4, Z)
    high *= 1 - (1 - s(3.0, 4.2, np.abs(X))) * s(5, 7, Z)          # The airlock
    high *= 1 - (1 - s(1.0, 1.9, np.abs(Z - 5.6))) * s(-17.5, -18.2, X)  # The ladder
    high *= 1 - .75 * (1 - s(1.0, 1.8, np.abs(X - 9.0))) * s(-10.5, -11.2, Z) # The pipes
    grain = np.array([[clouds.noise(Vector((x * .9, z * .9, 3.1))) + .5 * clouds.noise(Vector((x * 2.3, z * 2.3, 7.7))) for x in xs] for z in zs])
    fine = np.array([[clouds.noise(Vector((x * 5.1, z * 5.1, 1.7))) for x in xs] for z in zs])
    reach = (1.05 + 1.02 * high) * (1 + .22 * grain)
    y = high * np.clip(1 - (d - .5) / reach, 0, 1.08) ** 1.35 * (1 + .07 * grain) + fine * .03 * np.clip(high, 0, 1) - .04
    land = np.array([[ground(x, z) for x in xs] for z in zs])
    keep = (y > -.035) & (d > .10)
    at = np.stack([X, land + y, Z], -1)
    dots, names, faces = [], {}, []
    for i in range(len(zs) - 1):
        for j in range(len(xs) - 1):
            if keep[i:i + 2, j:j + 2].any() and (d[i:i + 2, j:j + 2] > .02).all():
                f = []
                for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    if (a, b) not in names: names[a, b] = len(dots); dots.append(at[a, b])
                    f.append(names[a, b])
                faces.append(f)
    mesh = bpy.data.meshes.new("bank")
    mesh.from_pydata([game(*p) for p in dots], [], faces)
    thing = kit._add("bank", mesh, "#8a857b r1")
    solid = thing.copy(); solid.data = mesh.copy(); bpy.context.collection.objects.link(solid)
    modify(solid, "DECIMATE", ratio=.3)
    file.put("Bank", [thing]); file.put("Solid", [solid])
    return lambda x, z: float(y[np.abs(zs - z).argmin(), np.abs(xs - x).argmin()]) + ground(x, z)


bags = []

def bag_wall(x0, z0, x1, z1, rows, base=None):
    """Sandbags laid like bricks from one place to another."""
    long = math.hypot(x1 - x0, z1 - z0)
    yaw = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
    for r in range(rows):
        count = max(1, round(long / .61) - r % 2)
        for i in range(count):
            t = (i + .5 + .5 * (r % 2)) / max(1, round(long / .61))
            x, z = x0 + (x1 - x0) * t + dice.normal(0, .018), z0 + (z1 - z0) * t + dice.normal(0, .018)
            y = (ground(x, z) if base is None else base) - .02 + .158 * r
            bags.append([round(float(v), 3) for v in (x, y, z, yaw + dice.normal(0, 4) + (180 if dice.random() < .5 else 0), dice.normal(0, 2.5), dice.uniform(.94, 1.06))])
    stop(long, .16 * rows, .34, (x0 + x1) / 2, (z0 + z1) / 2, yaw)


# --- The tanks

def tanks():
    for i, (x, tone, text) in enumerate(((11.2, GOLD, "LIQUID OXYGEN"), (14.6, SILVER, "LIQUID HYDROGEN"))):
        z, r, y = -16.4, 1.16, ground(11.2, -16.4) + 1.72
        g = y - 1.72
        ball_ = lathe([(r * math.cos(a), r * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 22)], tone, (x, y, z), sides=40)
        file.put("Near", [ball_], "foil", uv=lambda p: np.stack([np.arctan2(p[:, 0] - x, p[:, 2] - z) * r, np.arcsin(np.clip((p[:, 1] - y) / r, -1, 1)) * r], 1))
        parts = [lathe([(1.13, -.07), (1.20, -.07), (1.215, -.055), (1.215, .055), (1.20, .07), (1.13, .07)], WHITE, (x, y, z), sides=40), lathe([(.30, 1.12), (.33, 1.14), (.33, 1.18), (.20, 1.20), (.14, 1.21), (.14, 1.34), (.17, 1.35), (.17, 1.39), (0, 1.40)], GRAY, (x, y, z), sides=20)]
        for k in range(4):
            a = math.tau * (k + .5) / 4
            ox, oz = math.sin(a), math.cos(a)
            foot, top = (x + ox * 1.48, g, z + oz * 1.48), (x + ox * 1.19, y, z + oz * 1.19)
            parts += [tube([foot, top], .042, WHITE, sides=12), lathe([(0, 0), (.20, 0), (.21, .012), (.19, .03), (.06, .06), (.05, .10)], GRAY, (foot[0], g - .01, foot[2]), sides=18), box((.14, .16, .08), (top[0], top[1] - .08, top[2]), GRAY, r=.012, turn=(0, math.degrees(a), 0))]
            b = a + math.pi / 2
            parts += [tube([(x + ox * 1.44, g + .22, z + oz * 1.44), (x + math.sin(b) * 1.22, y - .25, z + math.cos(b) * 1.22)], .012, STEEL, sides=6), tube([(x + math.sin(b) * 1.44, g + .22, z + math.cos(b) * 1.44), (x + ox * 1.22, y - .25, z + oz * 1.22)], .012, STEEL, sides=6)]
        # A valve and its hand wheel, the pipe down, and a name plate
        parts += [tube(smooth([(x, y - 1.14, z), (x, g + .36, z), (x, g + .28, z + .3), (x, g + .27, z + 1.2)], 5), .045, "#aeb2b2 r0.35 m0.8", sides=12), lathe([(.045, -.09), (.075, -.09), (.075, .09), (.045, .09)], ORANGE, (x, g + .27, z + 1.0), (90, 0, 0), sides=12), tube([(x, g + .27, z + 1.0), (x, g + .50, z + 1.0)], .012, STEEL, sides=6), tube([(x + .08 * math.cos(q), g + .50, z + 1.0 + .08 * math.sin(q)) for q in np.linspace(0, math.tau, 17)], .008, ORANGE, sides=6), tube([(x - .08, g + .5, z + 1.0), (x + .08, g + .5, z + 1.0)], .006, ORANGE, sides=5)]
        parts += [tube(smooth([(x, y + 1.35, z), (x + .1, y + 1.5, z), (x + .5, y + 1.42, z + .1), (x + .92, y + .95, z + .1), (x + 1.28, y + .1, z + .1)], 5), .018, "#aeb2b2 r0.35 m0.8", sides=8)]
        parts += [box((1.36, .24, .012), (x, y - .12 + .0, z + 1.225), WHITE, r=.004)]
        file.put("Near", parts)
        file.add("Words", word(text, (x, y, z + 1.236), .17, parts=1))
        file.add("Words", word(text, (x, y, z - 1.236), .17, (0, 0, -1), parts=1)); file.put("Near", [box((1.36, .24, .012), (x, y - .12, z - 1.225), WHITE, r=.004)])
        file.put("Solid", [box((2.6, 3.0, 2.6), (x, g, z), WHITE)])
        # On to the pump, between the tanks and the works
        file.put("Near", [tube(smooth([(x, g + .27, z + 1.2), (x, g + .27, -14.7), (x + (.35 if i == 0 else -1.9), g + .27, -14.35), (12.0 + .35 * i, g + .30, -13.9)], 6), .045, "#aeb2b2 r0.35 m0.8", sides=10)])
    g = ground(12.2, -13.5)
    skid = [box((1.5, .08, .8), (0, .04, 0), GRAY, r=.012), box((.7, .55, .5), (-.32, .12, -.02), SAGE, r=.03), box((.60, .45, .012), (-.32, .17, .235), WHITE, r=.004), lathe([(0, -.3), (.17, -.3), (.19, -.27), (.19, .27), (.17, .3), (0, .3)], "#a4a9aa r0.4 m0.7", (.38, .36, 0), (0, 0, 90), sides=24)]
    skid += [lathe([(.05, 0), (.05, .02), (.045, .022), (0, .022)], WHITE, (-.5 + .16 * k, .52, .24), (90, 0, 0), sides=16) for k in range(3)] + [box((.004, .035, .004), (-.5 + .16 * k, .52, .264), ORANGE, turn=(0, 0, 30 - 25 * k)) for k in range(3)] + [box((.04, .09, .04), (.38 + dx, .09, 0), GRAY) for dx in (-.2, .2)]
    file.add("Near", move(dark(arrays(skid)), (12.2, g, -13.5), 180))
    file.put("Solid", [box((1.6, .75, .9), (12.2, g, -13.5), WHITE)])
    for i in range(3): # Lagged pipes on trestles to the works
        x = 9.0 + (i - 1) * .24
        file.put("Near", [tube(smooth([(11.5, g + .30 + .0 * i, -13.4 - .16 * i), (10.3, g + .42, -13.5 - .16 * i + .1), (x + .25, g + .42, -13.2 - .1 * i), (x, g + .46, -12.6), (x, g + .75, -12.0), (x, g + .95, -11.45)], 6), .05, (GOLD, SILVER, "#d9dad2 r0.3 m0.6")[i], sides=10)], "foil")
    file.put("Near", [box((.9, .04, .05), (9.0, g + .36, -12.6), GRAY, r=.006), *[box((.04, .38, .04), (9 + dx, g, -12.6), GRAY) for dx in (-.4, .4)], box((.05, .04, .8), (10.4, g + .33, -13.55), GRAY, r=.006), *[box((.04, .34, .04), (10.4, g, -13.55 + dz), GRAY) for dz in (-.35, .35)]])
    # Water, lying down beside them, nearer the observatory
    x, z = 17.6, -15.2
    g = ground(x, z)
    file.put("Near", [lathe([(0, -1.35), (.35, -1.33), (.62, -1.22), (.76, -1.02), (.80, -.8), (.80, .8), (.76, 1.02), (.62, 1.22), (.35, 1.33), (0, 1.35)], "#a9ada7 r0.45", (x, g + 1.12, z), (0, 0, 90), sides=36)], "panel", uv=lambda p: np.stack([p[:, 0], np.arctan2(p[:, 2] - z, p[:, 1] - g - 1.12) * .8], 1))
    parts = []
    for dx in (-.75, .75): parts += [cut_out([(-.72, 0), (.72, 0), (.66, .55), *[(.82 * math.cos(a), 1.12 + .82 * math.sin(a)) for a in np.linspace(-.75, -math.pi + .75, 12)], (-.66, .55)], .07, SAGE, (x + dx, g, z), (0, 90, 0), r=.008), lathe([(.803, -.04), (.812, -.035), (.812, .035), (.803, .04)], STEEL, (x + dx, g + 1.12, z), (0, 0, 90), sides=36), box((.3, .02, 1.6), (x + dx, g - .005, z), GRAY, r=.005)]
    parts += [tube(smooth([(x - 1.33, g + 1.12, z), (x - 1.6, g + 1.1, z), (x - 1.65, g + .5, z + .1), (x - 1.8, g + .05, z + .6), (15.4, g + .04, -13.2), (13.0, g + .3, -13.2)], 6), .03, ORANGE, sides=8)]
    file.put("Near", parts)
    file.add("Words", word("WATER", (x, g + 1.12, z + .806), .2, parts=1), word("WATER", (x, g + 1.12, z - .806), .2, (0, 0, -1), parts=1))
    file.put("Solid", [box((2.7, 1.9, 1.5), (x, g, z), WHITE)])


# --- The supply yard

def supplies():
    """Two rows with an aisle between, south of the control room, roped off on three sides."""
    big, tall, flat_ = crate((1.1, .55, .75), WHITE), crate((.75, .8, .6), SAGE), crate((1.1, .36, .75), "#a9ada0 r0.55", STEEL)
    pal, cover, low = pallet(), dark(load()), dark(load(1.3, .5, .9))
    names = lambda text, x, z, y, face, high=.085: file.add("Words", word(text, (x, ground(x, z) + y, face), high, (0, 0, 1) if face > z else (0, 0, -1), parts=1))

    def stack(x, z, *cases):
        on(pal, x, z); y = .13
        for rows, dx, turn_, tall_, text in cases:
            on(rows, x + dx, z, turn_, y)
            if text:
                deep = .377 if rows is not tall else .302
                names(text, x + dx, z, y + tall_ * .30, z + deep + .002); names(text, x + dx, z, y + tall_ * .30, z - deep - .002)
            y += tall_
        stop(1.4, y, 1.1, x, z)
    stack(13.0, 14.5, (big, 0, 0, .55, "FILTERS"), (big, .04, 180, .55, "FOOD"), (flat_, -.05, 2, .36, None))
    on(pal, 14.95, 14.5); on(cover, 14.95, 14.5, 0, .13); stop(1.7, .95, 1.2, 14.95, 14.5)
    for dx, y, text in ((-.42, 0, "SPARES"), (.40, 0, "SAMPLES"), (-.36, .80, "SPARES")):
        on(tall, 16.9 + dx, 14.4, 2 * dx, y); names(text, 16.9 + dx, 14.4, y + .24, 14.4 + .305); names(text, 16.9 + dx, 14.4, y + .24, 14.4 - .305)
    stop(1.65, 1.6, .7, 16.9, 14.4)
    for x, tone in ((18.75, SAGE), (20.4, "#b0b3ac r0.45")): on(dark(bottles(5, tone)), x, 14.3); stop(1.4, 1.5, .4, x, 14.3)
    for x, tone, turn_ in ((13.1, ORANGE, 0), (14.55, RUBBER, 180)): on(dark(reel(tone)), x, 18.7, turn_); stop(.75, 1.0, .9, x, 18.7)
    on(pal, 16.3, 18.7)
    for dx, dz, tone in ((-.32, -.2, SAGE), (.32, -.22, SAGE), (0, .30, ORANGE)): on(drum(tone), 16.3 + dx, 18.7 + dz, 60 * dx, .13)
    stop(1.3, 1.0, 1.1, 16.3, 18.7)
    spare = dark(wheel(), .08)
    for k in range(3): on(spare, 18.1, 18.75, 23 * k, .22 * k)
    stop(.8, .66, .8, 18.1, 18.75)
    on(pal, 19.8, 18.7); on(low, 19.8, 18.7, 180, .13); stop(1.5, .7, 1.1, 19.8, 18.7)
    # Poles and girders on two trestles, across the end
    x, z = 21.5, 16.5
    g = ground(x, z)
    parts = []
    for dz in (-1.2, 1.2):
        parts += [tube([(x - .35, g, z + dz), (x - .28, g + .95, z + dz)], .02, GRAY, sides=8), tube([(x + .35, g, z + dz), (x + .28, g + .95, z + dz)], .02, GRAY, sides=8)]
        parts += [box((.62, .035, .05), (x, g + y, z + dz), GRAY, r=.006) for y in (.25, .60)]
    for i in range(5): parts += [tube([(x - .22 + .11 * i, g + .325, z - 1.9 + .06 * i), (x - .22 + .11 * i, g + .325, z + 1.9 - .05 * i)], .04, (WHITE, ALUMINUM, ALUMINUM, WHITE, ORANGE)[i], sides=12)]
    for i in range(7): parts += [tube([(x - .23 + .076 * i, g + .66, z - 2.0 + .09 * (i % 3)), (x - .23 + .076 * i, g + .66, z + 1.8 + .07 * (i % 2))], .022, (ALUMINUM, WHITE)[i % 2], sides=10)]
    file.put("Near", parts); stop(.8, 1.0, 4.0, x, z)
    # The rope
    posts = [(12.0, 13.55), (15.0, 13.4), (18.4, 13.35), (22.4, 13.5), (22.5, 16.5), (22.4, 19.6), (18.6, 19.75), (15.2, 19.75), (12.0, 19.6)]
    stake = arrays([tube([(0, -.2, 0), (0, .78, 0)], .018, ORANGE, sides=10), lathe([(0, 0), (.024, 0), (.024, .016), (.01, .03), (0, .03)], WHITE, (0, .78, 0), sides=10), lathe([(.0185, .55), (.0205, .55), (.0205, .64), (.0185, .64)], WHITE, sides=10), lathe([(0, 0), (.09, 0), (.09, .008), (.02, .02)], GRAY, sides=12)])
    for x, z in posts: on(stake, x, z)
    file.put("Near", [tube(rope([(x, ground(x, z) + .72, z) for x, z in posts], .07, 8), .007, CLOTH, sides=5)])


# --- What listens, and what has power

def aerial(x, z):
    """A helix on a tripod, aimed at the Earth."""
    g = ground(x, z)
    head = (x, g + 1.75, z)
    parts = [lathe([(0, 0), (.07, 0), (.09, .03), (.09, .12), (.06, .16), (0, .16)], GRAY, (x, g + 1.5, z), sides=18)]
    for k in range(3):
        a = math.tau * k / 3 + .5
        fx, fz = x + math.sin(a) * .85, z + math.cos(a) * .85
        gy = ground(fx, fz)
        parts += [tube([(fx, gy + .02, fz), (x + math.sin(a) * .06, g + 1.55, z + math.cos(a) * .06)], .022, WHITE, sides=10), lathe([(0, 0), (.13, 0), (.135, .01), (.05, .035), (0, .035)], GRAY, (fx, gy, fz), sides=16), tube([(x + math.sin(a) * .42, g + .80, z + math.cos(a) * .42), (x, g + .72, z)], .010, STEEL, sides=6)]
    parts += [tube([(x, g + .5, z), (x, g + 1.5, z)], .014, STEEL, sides=8), lathe([(0, 0), (.09, 0), (.10, .02), (.10, .10), (.0, .12)], ORANGE, (x, g + .42, z), sides=12)]
    file.put("Near", parts)
    coil = [lathe([(0, 0), (.52, 0), (.535, .012), (.52, .022), (0, .022)], "#a9aeae r0.32 m0.8", turn=(90, 0, 0), sides=40), box((.20, .24, .22), (0, -.12, -.12), SAGE, r=.02), box((.05, .05, 2.4), (0, -.025, 1.2), WHITE, r=.006)]
    coil += [tube([(.15 * math.cos(t), .15 * math.sin(t), .08 + t * .0435) for t in np.arange(0, math.tau * 8.2, math.tau / 14)], .0085, "#b87a4a r0.26 m1", sides=6)]
    coil += [tube([(0, 0, q), (.15 * math.cos((q - .08) / .0435), .15 * math.sin((q - .08) / .0435), q)], .006, WHITE, sides=5) for q in np.arange(.2, 2.3, .27)] + [tube([(math.cos(a) * .05, math.sin(a) * .05, .03), (math.cos(a) * .47, math.sin(a) * .47, .03)], .008, GRAY, sides=5) for a in np.arange(6) * math.tau / 6]
    file.add("Near", aim(dark(arrays(coil), .12), head, (.10, .17, .98)))
    file.put("Solid", [box((.9, 2.0, .9), (x, g, z), WHITE)])


def power():
    box_ = dark(junction(), .1)
    for x, z, yaw in ((-21.4, -9.0, 90), (12.0, 9.6, 0), (19.0, 22.6, 200), (-12.6, 9.7, 0)): on(box_, x, z, yaw); stop(.6, .6, .3, x, z, yaw)
    place = lambda x, y, z: (x, y, z)
    # From the solar array to the bunks' round end, three together
    for i, tone in enumerate((RUBBER, ORANGE, RUBBER)):
        k = (i - 1) * .06
        cable([(-30.6, -9.6 + k), (-28.2, -8.2 + k), (-25, -8.8 + k), (-22.6, -9.3 + k), (-21.6, -.28, -9.1 + k)], .017, tone)
        cable([(-21.2, -.28, -9.1 + k), (-20.6, -9.4 + k), (-19.6, .30, -9.7 + k * 1.5), (-18.75, .62, -9.8 + k * 1.5), (-18.4, .72, -9.8 + k * 1.5)], .017, tone, 0)
    # From the dish and the aerials past the yard to the control room
    for i, tone in enumerate((RUBBER, "#5a5f60 r0.7", ORANGE)):
        k = (i - 1) * .055
        cable([(14.2 + k, 23.3), (12.6 + k, 21.6), (11.35 + k, 20), (11.2 + k, 17), (11.5 + k, 13.5), (11.8 + k, 11.4), (11.95 + k, -.28, 9.75)], .016, tone)
        cable([(12.05 + k, -.28, 9.5), (12.1 + k, .05, 8.9), (12.1 + k, .35, 8.3), (12.1 + k, .60, 7.6), (12.1 + k, .7, 7.3)], .016, tone, 0)
    cable([(18.8, -.28, 22.7), (17.6, 23.0), (16.3, 23.8), (15.9, 24)], .018, RUBBER)
    for (x, z), tone in zip(((22.4, 25.6), (26.6, 22.9), (30.8, 20.2)), (ORANGE, RUBBER, "#5a5f60 r0.7")):
        aerial(x, z); cable([(x - .1, z + .1), (x - 1.0, z + .6), (20.8 + (x - 22) * .1, 23.6 - (x - 22) * .05), (19.15, -.28, 22.75)], .012, tone, .09)
    cable([(10.5, 15.5), (10.9, 13.8), (11.5, 11.2), (11.85, -.28, 9.7)], .012, ORANGE)
    cable([(-10.5, 13.5), (-11.4, 12.4), (-12.2, 10.8), (-12.6, -.28, 9.8)], .012, ORANGE)
    cable([(-12.6, -.28, 9.6), (-12.6, .02, 8.9), (-12.55, .4, 8.2), (-12.5, .62, 7.6), (-12.5, .7, 7.3)], .012, ORANGE, 0)
    # A ramp over the cables where people walk into the yard
    x, z = 11.22, 16.5
    ramp = [cut_out([(-.42, 0), (.42, 0), (.18, .055), (-.18, .055)], .5, "#c08a2a r0.7", (0, 0, dz), r=.004) for dz in (-.51, 0, .51)] + [box((.20, .008, 1.5), (0, .054, 0), RUBBER, r=.002)] + [box((.012, .006, .46), (s * (.24 + .05 * q), .040 - .012 * q, dz), RUBBER, turn=(0, 0, -s * 13)) for s in (-1, 1) for q in range(3) for dz in (-.51, 0, .51)]
    on(arrays(ramp), x, z, 0, -.005)


# --- The porch, from the middle of the outer hatch

PLATFORM, RAMP, DROP = 1.55, 1.95, .56 # As in tools/floors/moon_suits.py

def porch():
    w = 2.3
    grate = "#9da2a3 r0.42 m0.85"
    parts, flat_ = [], []
    # An open grating: bearing bars, and twisted rods across
    for i in range(38): flat_ += [box((.006, .034, PLATFORM - .10), (-w / 2 + .07 + (w - .14) * i / 37, -.036, PLATFORM / 2), grate)]
    for i in range(15): flat_ += [box((w - .10, .008, .010), (0, -.008, .07 + (PLATFORM - .14) * i / 14), grate)]
    flat_ += [box((w - .08, .01, PLATFORM - .08), (0, -.052, PLATFORM / 2), "#1b1d1e r0.9")]
    for sx in (-1, 1): parts += [box((.05, .13, PLATFORM), (sx * (w / 2), -.128, PLATFORM / 2), GRAY, r=.008), box((.09, .012, PLATFORM), (sx * (w / 2 - .02), -.128, PLATFORM / 2), GRAY)]
    parts += [box((w + .05, .13, .05), (0, -.128, z), GRAY, r=.008) for z in (.03,)] + [box((w + .05, .13, .055), (0, -.128, PLATFORM - .02), ORANGE, r=.010)]
    for i in range(12): parts += [box((.10, .003, .058), (-w / 2 + .10 + i * .19, .001, PLATFORM - .02), DARK, turn=(0, 0, 0))]
    for sx in (-1, 1): # Legs that screw up and down, and braces
        for z in (.22, PLATFORM - .14):
            parts += [box((.075, .30, .075), (sx * 1.03, -.36, z), WHITE, r=.008), lathe([(0, 0), (.17, 0), (.18, .012), (.16, .03), (.05, .055), (.028, .07), (.028, .28), (0, .28)], STEEL, (sx * 1.03, -.52, z), sides=22), lathe([(.03, 0), (.055, .005), (.055, .03), (.03, .035)], ORANGE, (sx * 1.03, -.395, z), sides=8)]
        parts += [tube([(sx * 1.03, -.30, .26), (sx * 1.03, -.10, PLATFORM - .2)], .010, STEEL, sides=6), tube([(sx * 1.03, -.10, .26), (sx * 1.03, -.30, PLATFORM - .2)], .010, STEEL, sides=6)]
    # The ramp, of ribbed plate between two channels
    tilt = math.degrees(math.atan2(DROP, RAMP)); long = math.hypot(DROP, RAMP)
    inner, side = [], []
    inner += [box((1.50, .012, long), (0, -.012, long / 2), "#8d9293 r0.45 m0.8")]
    for i in range(17): inner += [box((1.40, .016, .026), (0, .0, .07 + i * (long - .14) / 16), "#a9aeae r0.38 m0.85", r=.004)]
    for sx in (-1, 1): side += [box((.045, .125, long + .02), (sx * .775, -.085, long / 2), ORANGE, r=.010), box((.03, .016, long), (sx * .735, .0, long / 2), GRAY)] + [box((.05, .05, .012), (sx * .775, .035, z), GRAY, r=.002) for z in ()]
    side += [box((1.60, .012, .26), (0, -.006, long + .08), "#8d9293 r0.5 m0.7", r=.003, turn=(-tilt, 0, 0)), box((.05, .10, .05), (0, -.12, long * .5), GRAY), tube([(-.76, -.07, long * .5), (.76, -.07, long * .5)], .02, GRAY, sides=8)]
    rows = move(arrays(inner + side), (0, 0, PLATFORM - .004), pitch=tilt)
    # Rails: a top bar, a knee bar and posts with collars. The top bar turns down at the ramp's foot.
    fall = lambda z: -DROP * max(0, (z - PLATFORM)) / RAMP
    for sx in (-1, 1):
        x, x2, y = sx * 1.1, sx * .86, .98
        parts += [tube(smooth([(x, .02, .13), (x, .5, .13), (x, y - .1, .13), (x, y, .24), (x, y, .8), (x, y, PLATFORM - .1), (x2 + sx * .02, y - .01, PLATFORM + .12), (x2, y + fall(PLATFORM + .5), PLATFORM + .5), (x2, y + fall(PLATFORM + 1.5), PLATFORM + 1.5), (x2, y - .60, PLATFORM + RAMP * .97), (x2, y - .72, PLATFORM + RAMP * .99), (x2, .10 - DROP, PLATFORM + RAMP * .985), (x2, .0 - DROP, PLATFORM + RAMP * .985)], 6), .0205, ORANGE, sides=12)]
        parts += [tube(smooth([(x, .5, .13), (x, .5, PLATFORM - .1), (x2 + sx * .02, .49, PLATFORM + .12), (x2, .5 + fall(PLATFORM + .5), PLATFORM + .5), (x2, .5 - DROP * .97, PLATFORM + RAMP * .97)], 6), .0125, "#b4b9bb r0.35 m0.8", sides=10)]
        for px, pz, top in ((x, PLATFORM - .07, y), (x, .80, y), (x2, PLATFORM + RAMP * .5, y + fall(PLATFORM + RAMP * .5))):
            low = -.12 if pz < PLATFORM else fall(pz) - .06
            parts += [tube([(px, low, pz), (px, top, pz)], .0185, "#b4b9bb r0.35 m0.8", sides=12), lathe([(.02, 0), (.04, 0), (.04, .03), (.024, .05), (.02, .05)], GRAY, (px, max(low + .10, fall(pz) - .0), pz), sides=14), lathe([(.019, -.03), (.026, -.025), (.026, .025), (.019, .03)], GRAY, (px, top - .02, pz), sides=12)]
    # The boot scraper: three rolls of bristle in a tray, and a bar to scrape on
    parts += [box((.46, .012, .40), (.68, .002, .62), SAGE_DARK, r=.004), *[box((.46, .035, .012), (.68, .002, .62 + dz), GRAY, r=.003) for dz in (-.2, .2)], *[box((.012, .035, .40), (.68 + dx, .002, .62), GRAY, r=.003) for dx in (-.23, .23)]]
    for k in range(3):
        outline = [(.012, -.19)] + [(.046 if i % 2 else .036, -.185 + i * .0195) for i in range(20)] + [(.012, .19)]
        parts += [lathe(outline, "#8a7f63 r1", (.68, .055, .51 + .11 * k), (0, 0, 90), sides=14, crease=20)]
    # The lamp post, with the station's name under a lamp in a cage
    px, pz = -1.32, .42
    parts += [tube([(px, -.52, pz), (px, 2.02, pz), ], .032, WHITE, sides=14), lathe([(0, 0), (.16, 0), (.17, .012), (.15, .03), (.05, .055), (.034, .09)], GRAY, (px, -.52, pz), sides=20), box((.10, .05, .10), (px, -.10, pz), GRAY, r=.008), box((.22, .035, .035), (px + .12, -.115, pz), GRAY, r=.005)]
    parts += [tube(smooth([(px, 1.98, pz), (px, 2.10, pz + .02), (px, 2.13, pz + .10), (px, 2.06, pz + .17), (px, 2.03, pz + .175)], 5), .016, WHITE, sides=10), lathe([(.03, .06), (.05, .05), (.06, .03), (.13, -.03), (.137, -.045), (.125, -.045), (.055, .02), (0, .03)], SAGE_DARK, (px, 1.995, pz + .18), sides=24)]
    parts += [tube([(px + .055 * math.cos(a), 1.99, pz + .18 + .055 * math.sin(a)), (px + .058 * math.cos(a), 1.92, pz + .18 + .058 * math.sin(a)), (px, 1.885, pz + .18)], .0035, STEEL, sides=5) for a in np.arange(5) * math.tau / 5]
    parts += [box((.64, .42, .018), (px, 1.38, pz + .045), "#c3c6bf r0.45", r=.006), box((.60, .035, .004), (px, 1.41, pz + .064), ORANGE), *[box((.03, .05, .05), (px, y, pz + .02), GRAY, r=.004) for y in (1.45, 1.70)]]
    parts += [box((.10, .15, .05), (px, 1.10, pz + .05), GRAY, r=.010), tube([(px + .03, 1.10, pz + .05), (px + .03, -.45, pz + .045)], .006, RUBBER, sides=6)]
    # A long brush for the suits, on a hook
    parts += [tube([(1.13, .10, .42), (1.13, .92, .42)], .010, "#8a6a45 r0.7", sides=8), box((.05, .20, .035), (1.13, .04, .42), "#8a6a45 r0.7", r=.008), box((.035, .18, .05), (1.13, .05, .455), "#c9bf9f r1", r=.006), box((.05, .02, .04), (1.115, .86, .42), STEEL)]
    made = np.concatenate([darken(arrays(parts), .15, .5, 12), arrays(flat_), rows])
    file.add("Porch", made)
    # Shovels in a stand at the side of the way, for the banks
    x, z = -3.0, 11.6
    stand = [box((.70, .03, .30), (0, .0, 0), GRAY, r=.006), *[tube([(dx, .02, -.10), (dx, 1.0, -.10)], .014, GRAY, sides=8) for dx in (-.31, .31)], *[box((.66, .03, .03), (0, y, -.10), GRAY, r=.005) for y in (.45, .97)]]
    on(arrays(stand), x, z, 20)
    for dx in (-.18, .04): file.add("Near", move(move(scoop(), (dx, .03, .03), pitch=-5), (x, ground(x, z), z), 20))
    file.add("Near", move(move(arrays([tube([(0, .1, 0), (0, 1.3, 0)], .012, "#8a6a45 r0.7", sides=8), box((.26, .10, .05), (0, .02, 0), "#8a6a45 r0.7", r=.01), box((.25, .06, .04), (0, -.03, 0), "#c9bf9f r1", r=.004)]), (.24, .06, .03), pitch=-4), (x, ground(x, z), z), 20))
    stop(.7, 1.0, .3, x, z, 20)


LAMPS = [(-2.0, 15.6), (2.0, 15.6), (-2.0, 19.0), (2.0, 19.0), (-2.0, 22.4), (2.4, 22.4), (-5.4, 19.6), (-8.8, 20.6), (5.2, 18.2), (8.4, 18.4)]

def path():
    lamp = dark(path_lamp(), .05)
    for x, z in LAMPS: on(lamp, x, z, x * 40)
    cable([(-2.05, 14.6), (-2.05, 19), (-2.05, 22.4)], .007, RUBBER, .03); cable([(2.05, 14.6), (2.05, 19), (2.4, 22.4)], .007, RUBBER, .03)
    cable([(-2.05, 19), (-3.7, 19.4), (-5.4, 19.6), (-8.8, 20.6)], .007, RUBBER, .03); cable([(2.05, 19), (5.2, 18.2), (8.4, 18.4)], .007, RUBBER, .03)


def stones(top):
    """Small stones: thick around the banks and thin elsewhere, none on the paths."""
    out, clear = [], [((0, 14), (0, 26), 2.4), ((0, 18), (-14, 20), 2.6), ((0, 17), (22, 16.5), 3.2), ((-14, 20), (-14, 34), 4), ((14, 24), (32, 20), 1.0)]
    away = lambda p, a, b: float(np.linalg.norm(p - (a + (b - a) * np.clip(((p - a) @ (b - a)) / max((b - a) @ (b - a), 1e-6), 0, 1))))
    while len(out) < 2600:
        if dice.random() < .35: # Fallen from the banks
            a, b, c, e = HULL[0]
            side = dice.integers(4); t = dice.random(); far = 1.6 + abs(dice.normal(0, 1.0))
            x, z = [(a + (c - a) * t, b - far - (2.0 if t < .35 else 0)), (a + (c - a) * t, e + far), (a - far, b + (e - b) * t), (c + far, b + (e - b) * t)][side]
        else:
            r, a = 62 * math.sqrt(dice.random()) , dice.uniform(0, math.tau)
            x, z = r * math.sin(a), 3 + r * math.cos(a)
            if clouds.noise(Vector((x * .16, z * .16, 5))) + dice.normal(0, .18) < .05: continue
        p = np.array([x, z])
        if any(a - .3 < x < c + .3 and b - .3 < z < e + .3 for a, b, c, e in HULL) or any(away(p, np.array(a, float), np.array(b, float)) < w for a, b, w in clear): continue
        size = min(.055 * (1 - dice.random() * .999) ** -.42, .38)
        out.append([round(float(v), 3) for v in (x, z, size, dice.uniform(0, 360))] + [int(dice.integers(3))])
    return out


if __name__ == "__main__":
    start()
    top = bank()
    bag_wall(-3.62, 7.75, -3.62, 9.4, 4); bag_wall(3.62, 7.75, 3.62, 9.4, 4)
    bag_wall(-18.7, 4.2, -20.3, 4.2, 3); bag_wall(-18.7, 7.0, -20.3, 7.0, 3)
    bag_wall(-18.4, -15.6, -6.2, -15.6, 2); bag_wall(-20.9, -14.9, -18.6, -15.6, 2)
    bag_wall(7.6, -12.1, 7.6, -13.7, 3)
    tanks(); supplies(); power(); path(); porch()
    file.save("art/models/moon_outside/yard.glb")
    lines = lambda rows: "[\n    " + ",\n    ".join(json.dumps(r) for r in rows) + "\n  ]"
    (ROOT / "data/moon/outside.json").write_text('{\n  "bags": ' + lines(bags) + ',\n  "stones": ' + lines(stones(top)) + "\n}\n")
    print(len(bags), "bags")
