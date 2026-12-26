#!/usr/bin/env python3
"""Makes old machines and other hardware of the basement: wall telephones, a megaphone, a bicycle, a gramophone.

  tools/assets/old_machines.py [NAME...]    All of them, or some, as art/models/NAME/

Named parts, such as Receiver and Crank, are nodes of their own for a script to move.
"""
from stock_kit import *

MADE = {}


def model(description: str, **more):
    def keep(make):
        MADE[make.__name__] = (make, description, more)
        return make
    return keep


OAK = "#7a4c26"


@model("An oak wall telephone with a crank and two bells. Its back is at z = 0")
def wall_telephone():
    stained = lambda p, n: mix(OAK, "#4f2e16", ease(0.4, 0.75, speck(p, 0.09, 2)))
    grain(box([0.25, 0.47, 0.016], [0, -0.24, 0.008], 0.006), stained)
    grain(box([0.21, 0.4, 0.1], [0, -0.195, 0.066], 0.006), stained)
    door = box([0.196, 0.385, 0.012], [0, -0.187, 0.119], 0.005)
    grain(door, "#83522a")
    for x in (-0.082, 0.082): # The door's raised edges.
        grain(box([0.018, 0.324, 0.008], [x, -0.157, 0.127], 0.003), "#6b4020")
    for y in (-0.175, 0.167):
        grain(box([0.186, 0.018, 0.008], [0, y, 0.127], 0.003), "#6b4020")
    for y, deep, high in ((0.208, 0.15, 0.012), (0.22, 0.135, 0.012)):
        grain(box([0.25 if high < 0.0121 and y < 0.21 else 0.235, high, deep], [0, y, deep / 2 + 0.002], 0.005), "#6b4020")
    desk = box([0.23, 0.014, 0.13], [0, 0, 0], 0.005) # Sloped, for writing on.
    place(desk, [0, -0.222, 0.166], [24, 0, 0])
    grain(desk, "#83522a")
    grain(place(box([0.21, 0.012, 0.012], round=0.003), [0, -0.235, 0.223], [24, 0, 0]), "#6b4020")
    for x in (-0.095, 0.095):
        side = slab([(0.0, -0.262), (0.1, -0.245), (0.0, -0.198)], 0.012, round=0.002)
        grain(place(side, [x, 0, 0.104], [0, -90, 0]), "#6b4020")
    for y in (-0.12, 0.13):
        brass(cylinder(0.006, 0.05, [0.101, y - 0.025, 0.124], 0.002, 8))
    brass(box([0.012, 0.03, 0.006], [-0.09, -0.02, 0.13], 0.002, 1))
    for side in (-1, 1): # Bells with their posts, and the clapper between.
        bell = lathe([[0.0365, 0.0], [0.0385, 0.001], [0.036, 0.0125], [0.027, 0.023], [0.013, 0.0285], [0.0, 0.0295]], sides=24)
        brass(place(bell, [side * 0.048, 0.118, 0.142], [90, 0, 0]), "#b8944e", 0.3)
        brass(cylinder(0.006, 0.016, [side * 0.048, 0.118, 0.13], 0.001, 8, [90, 0, 0]))
        screw([side * 0.048, 0.118, 0.171], [90, 0, 0], 0.006)
    steel(tube([(0, 0.08, 0.136), (0, 0.118, 0.158)], 0.002, 5, steps=1))
    brass(ball(0.013, (0, 0.121, 0.159), 10, 6))
    plate = cylinder(0.034, 0.006, [0, -0.03, 0.126], 0.002, 24, [90, 0, 0]) # The arm of the mouthpiece.
    tint(plate, BLACK, 0.35)
    for a in (90, 210, 330):
        screw([0.026 * math.cos(math.radians(a)), -0.03 + 0.026 * math.sin(math.radians(a)), 0.132], [90, 0, 0], 0.0035)
    tint(tube([(0, -0.03, 0.128), (0, -0.032, 0.16), (0, -0.018, 0.19), (0, -0.004, 0.198)], [0.013, 0.0095, 0.0095, 0.0125], 10, steps=3), BLACK, 0.35)
    can = lathe([[0, -0.022], [0.026, -0.022], [0.029, -0.018], [0.029, 0.004], [0.026, 0.008], [0, 0.008]], sides=24)
    brass(place(can, [0, 0.0, 0.205], [84, 0, 0]), "#a07c3c")
    cup = lathe([[0.012, 0.0], [0.013, 0.012], [0.019, 0.026], [0.031, 0.04], [0.036, 0.043], [0.037, 0.0455], [0.034, 0.046], [0.024, 0.036], [0.012, 0.022], [0.009, 0.01], [0, 0.009]], sides=24)
    tint(place(cup, [0, 0.0, 0.211], [84, 0, 0]), BLACK, 0.35)
    brass(cylinder(0.014, 0.008, [-0.105, 0.03, 0.06], 0.002, 14, [0, 0, 90])) # The hook.
    hook = tube([(-0.1, 0.03, 0.06), (-0.135, 0.032, 0.06), (-0.148, 0.03, 0.045), (-0.15, 0.031, 0.038)], 0.0045, 6, steps=2)
    brass(hook)
    brass(tube([(-0.135, 0.032, 0.06), (-0.148, 0.03, 0.075), (-0.15, 0.031, 0.082)], 0.0045, 6, steps=2))
    cylinder_ = cylinder(0.017, 0.006, [0.105, 0.02, 0.06], 0.002, 16, [0, 0, -90])
    brass(cylinder_)
    for x, y in ((-0.112, 0.2), (0.112, 0.2), (-0.112, -0.222), (0.112, -0.222)):
        screw([x, y, 0.016], [90, 0, 0], 0.005, BRASS)
    receiver = [tint(lathe([[0, 0.052], [0.012, 0.05], [0.0145, 0.043], [0.013, 0.036], [0.0125, 0.02], [0.0165, -0.045], [0.0185, -0.062], [0.026, -0.072], [0.0335, -0.082], [0.0345, -0.096], [0.0325, -0.1], [0.024, -0.1], [0.012, -0.093], [0, -0.092]][::-1], sides=20), BLACK, 0.3)]
    receiver.append(brass(ring(0.0265, 0.0018, (0, -0.0725, 0), sides=20, around=5)))
    receiver.append(brass(lathe([[0.0, 0.05], [0.0055, 0.05], [0.0055, 0.058], [0, 0.0595]], sides=10)))
    for thing in receiver:
        place(thing, [-0.15, 0.08, 0.06])
    crank = [steel(cylinder(0.0055, 0.03, [0, 0, 0], 0.001, 10, [0, 0, -90]), BRASS)]
    crank.append(brass(slab([(-0.008, -0.01), (0.008, -0.01), (0.0065, 0.075), (0.0, 0.082), (-0.0065, 0.075)], 0.007, [0.026, 0, 0], 0.002, [0, 90, 0])))
    crank.append(tint(lathe([[0, 0], [0.007, 0], [0.0115, 0.01], [0.0125, 0.022], [0.0095, 0.036], [0, 0.039]], [0.029, 0.07, 0], 14, [0, 0, -90]), BLACK, 0.35))
    for thing in crank:
        place(thing, [0.115, 0.02, 0.06])
    return {"Receiver": receiver, "Crank": crank}


@model("A shelter's iron wall telephone without its handset, 0.22 wide. Its back is at z = 0 and its face at 0.09")
def shelter_telephone():
    green = worn("#6d7a6c", "#5b665a", 0.05, 3, 0.5, 0.8)
    tint(box([0.22, 0.34, 0.012], [0, -0.17, 0.006], 0.004), "#59645a", 0.45)
    body = box([0.208, 0.328, 0.072], [0, -0.164, 0.044], 0.018, 3)
    tint(body, green, 0.45)
    tint(box([0.196, 0.316, 0.01], [0, -0.158, 0.0835], 0.004, 2), green, 0.45)
    for x in (-0.088, 0.088):
        for y in (-0.148, 0.09):
            screw([x, y, 0.0885], [90, 0, 0], 0.006)
    collar = lathe([[0.075, 0], [0.079, 0.0], [0.08, 0.002], [0.077, 0.004], [0.075, 0.004]], [0, -0.04, 0.0885], 32, [90, 0, 0])
    steel(collar)
    steel(cylinder(0.034, 0.005, [0, -0.04, 0.0885], 0.002, 24, [90, 0, 0]))
    for x in (-0.055, 0.055): # Pipe for the wires.
        steel(cylinder(0.017, 0.018, [x, 0.158, 0.045], 0.003, 6), "#8b8d86")
        steel(cylinder(0.0115, 0.05, [x, 0.17, 0.045], 0.001, 12), "#a4a69e")
    for y in (-0.1, 0.1): # Cups for the handset, on the left.
        tint(box([0.05, 0.05, 0.03], [-0.128, y - 0.025, 0.018], 0.008, 2), "#2a2c2b", 0.45)
    steel(tube([(-0.11, 0.045, 0.04), (-0.145, 0.045, 0.045), (-0.165, 0.052, 0.05)], 0.005, 6, steps=2))
    steel(box([0.03, 0.05, 0.02], [0.112, -0.12, 0.04], 0.005, 1), "#8b8d86")


@model("A brass megaphone on a stand, 1.6 m high")
def megaphone():
    iron(lathe([[0, 0], [0.15, 0], [0.153, 0.008], [0.146, 0.018], [0.11, 0.026], [0.05, 0.036], [0.034, 0.05], [0.03, 0.075], [0.022, 0.085], [0, 0.086]], sides=36), "#33201f", 0.45)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        bolt([0.115 * math.cos(a), 0.024, 0.115 * math.sin(a)], (0, 0, 0), 0.009, "#2a1a19", 0.45)
    post = lathe([[0.017, 0.08], [0.017, 0.55], [0.023, 0.556], [0.025, 0.57], [0.023, 0.584], [0.015, 0.59], [0.015, 1.05], [0.021, 1.056], [0.021, 1.08], [0, 1.085]], sides=18)
    brass(post, worn(BRASS, "#8a6a32", 0.05, 1))
    tint(tube([(0.022, 0.57, 0), (0.05, 0.57, 0)], 0.004, 6, steps=1), BLACK, 0.35)
    tint(cylinder(0.014, 0.01, [0.046, 0.57, 0], 0.003, 8, [0, 0, -90]), BLACK, 0.35)
    y, wide = 1.24, 0.135
    yoke = tube([(-wide, y, 0), (-wide, y - 0.08, 0), (-0.075, y - 0.155, 0), (0, y - 0.165, 0), (0.075, y - 0.155, 0), (wide, y - 0.08, 0), (wide, y, 0)], 0.009, 8, steps=3)
    brass(yoke)
    for side in (-1, 1):
        brass(cylinder(0.018, 0.012, [side * (wide - 0.006), y, 0], 0.003, 14, [0, 0, -90 * side]))
        tint(cylinder(0.016, 0.018, [side * (wide + 0.006), y, 0], 0.004, 8, [0, 0, -90 * side]), BLACK, 0.35)
        brass(cylinder(0.007, 0.04, [side * (wide - 0.04), y, 0], 0.001, 8, [0, 0, -90 * side]))
    horn = [(0.021, -0.36), (0.03, -0.36), (0.033, -0.352), (0.026, -0.335), (0.0235, -0.32), (0.026, -0.28), (0.038, -0.19), (0.058, -0.06), (0.083, 0.06), (0.112, 0.15), (0.148, 0.22), (0.19, 0.266), (0.205, 0.277), (0.21, 0.284), (0.207, 0.29), (0.2, 0.288), (0.186, 0.276), (0.143, 0.229), (0.107, 0.158), (0.078, 0.065), (0.053, -0.06), (0.033, -0.19), (0.021, -0.28), (0.018, -0.35), (0.021, -0.36)]
    inside = lambda p, n: mix("#8d6c33", BRASS, ease(-0.3, 0.25, p.z)) if n.x * p.x + n.y * (p.y - y) < 0 else mix(BRASS, "#9a7638", ease(0.5, 0.8, speck(p, 0.08, 4)))
    brass(place(lathe(horn, sides=40), [0, y, 0.02], [90, 0, 0]), inside, 0.3)
    for z, r in ((-0.05, 0.0625), (0.11, 0.1015)):
        brass(place(lathe([[r - 0.004, -0.008], [r + 0.001, -0.007], [r + 0.003, 0], [r + 0.003, 0.007], [r - 0.004, 0.009]], sides=36), [0, y, z], [90, 0, 0]), "#8a6a32")
    grip = tube([(0, y - 0.066, 0.06), (0, y - 0.115, 0.05), (0, y - 0.115, -0.04), (0, y - 0.05, -0.06)], 0.007, 8, steps=3)
    brass(grip)


@model("A phonograph with a flower horn, wound by a crank. Its record and crank are apart")
def horn_gramophone():
    wood = lambda p, n: mix("#6b4727", "#432a16", ease(0.4, 0.75, speck(p, 0.12, 5)))
    for y, w, h, r in ((0.0, 0.46, 0.03, 0.01), (0.03, 0.43, 0.014, 0.005), (0.232, 0.43, 0.014, 0.005), (0.246, 0.45, 0.02, 0.008)):
        grain(box([w, h, w], [0, y, 0], r), wood)
    grain(box([0.4, 0.19, 0.4], [0, 0.043, 0], 0.006), wood)
    for sx in (-1, 1):
        for sz in (-1, 1):
            grain(lathe([[0.018, 0.044], [0.02, 0.06], [0.014, 0.075], [0.017, 0.12], [0.0175, 0.15], [0.014, 0.2], [0.02, 0.215], [0.018, 0.232]], [sx * 0.193, 0, sz * 0.193], 10), "#5a3a20")
            tint(cylinder(0.02, 0.012, [sx * 0.19, -0.001, sz * 0.19], 0.003, 10), BLACK, 0.5)
    for turn in (0, 90): # Panels on the sides.
        for side in (-1, 1):
            panel = box([0.3, 0.12, 0.008], [0, 0.077, side * 0.201], 0.004)
            grain(place(panel, turn=[0, turn, 0]), "#7a5230")
    shield = slab([(0, -0.02), (0.03, 0.0), (0.028, 0.02), (0, 0.025), (-0.028, 0.02), (-0.03, 0)], 0.003, [0, 0.137, 0.2065], 0.001)
    brass(shield)
    steel(cylinder(0.142, 0.014, [0, 0.268, 0.02], 0.003, 40), "#9a9c9e")
    grain(cylinder(0.138, 0.004, [0, 0.2825, 0.02], 0.001, 40), "#2f4a38", "velvet", 0.95, 0.1)
    # The bracket behind, the elbow and the horn.
    brass(box([0.05, 0.15, 0.012], [0.0, 0.14, -0.213], 0.004))
    for y in (0.16, 0.27):
        screw([0, y, -0.219], [-90, 0, 0], 0.007)
    brass(tube([(0, 0.27, -0.215), (0, 0.34, -0.232), (0, 0.42, -0.23)], [0.014, 0.012, 0.016], 10, steps=3))
    arm = tube([(0, 0.4, -0.222), (0.02, 0.405, -0.18), (0.07, 0.385, -0.08), (0.095, 0.352, 0.02), (0.09, 0.338, 0.062)], [0.017, 0.016, 0.0135, 0.011, 0.01], 12, steps=4)
    steel(arm)
    box_at = [0.082, 0.33, 0.078]
    steel(cylinder(0.028, 0.013, [box_at[0] + 0.006, box_at[1], box_at[2]], 0.003, 24, [0, 0, 78]))
    tint(cylinder(0.02, 0.003, [box_at[0] - 0.007, box_at[1] - 0.002, box_at[2]], 0.001, 20, [0, 0, 78]), "#d8cfae", 0.4)
    steel(tube([(box_at[0] - 0.012, 0.33, 0.078), (box_at[0] - 0.012, 0.302, 0.08), (box_at[0] - 0.01, 0.289, 0.082)], [0.002, 0.002, 0.001], 5, steps=1))
    centre = [(0, 0.41, -0.226, 0.017, 0), (0, 0.47, -0.245, 0.021, -8), (0, 0.55, -0.252, 0.028, 0), (0, 0.63, -0.235, 0.041, 18), (0, 0.7, -0.19, 0.062, 38), (0, 0.76, -0.12, 0.093, 52), (0, 0.805, -0.045, 0.142, 60), (0, 0.832, 0.01, 0.205, 63), (0, 0.845, 0.038, 0.262, 64), (0, 0.846, 0.047, 0.292, 64)]
    petals, sides = 9, 54

    def flower(inner):
        rings = []
        for k, (x, y, z, r, lean) in enumerate(centre):
            t = k / (len(centre) - 1)
            row = []
            tip, up = Vector((0, math.cos(math.radians(lean)), math.sin(math.radians(lean)))), Vector((0, -math.sin(math.radians(lean)), math.cos(math.radians(lean))))
            for i in range(sides):
                a = math.tau * i / sides
                fold = abs(math.sin(a * petals / 2))
                far = r * (1 + 0.13 * max(0, t - 0.35) * (fold ** 0.7 - 0.6)) - (0.002 if inner else 0)
                back = -0.045 * max(0, t - 0.75) * 4 * (1 - fold) * 0.6
                p = Vector((x, y, z)) + (Vector((1, 0, 0)) * math.cos(a) + up * math.sin(a)) * far + tip * (back + (0.001 if inner else 0))
                row.append(list(p))
            rings.append(row)
        n = sides
        faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i) for r in range(len(rings) - 1) for i in range(n)]
        if not inner:
            faces = [f[::-1] for f in faces]
        shape = mesh([p for row in rings for p in row], faces, "horn", 70)
        middle = [Vector(c[:3]) for c in centre]

        def color(p, n_):
            near = min(range(len(middle)), key=lambda k: (middle[k] - p).length)
            t = near / (len(middle) - 1)
            return mix("#b8923f", "#7a2f22", ease(0.45, 0.95, t)) if inner else mix("#a9823a", "#8a6428", ease(0.4, 0.8, speck(p, 0.07, 2)))
        return tint(shape, color, 0.35, 0.85)
    flower(False)
    flower(True)
    brass(ring(0.02, 0.004, (0, 0.47, -0.245), (-8, 0, 0), 14, 6))
    record = [tint(lathe([[0, 0], [0.127, 0], [0.1285, 0.0015], [0.127, 0.003], [0.124, 0.0024], [0.046, 0.0024], [0.044, 0.003], [0, 0.003]], sides=40), lambda p, n: "#151414" if math.hypot(p.x, p.z) > 0.045 else "#a63a2c", 0.3)]
    record.append(tint(cylinder(0.043, 0.0008, [0, 0.0029, 0], 0, 24), "#a63a2c", 0.6))
    record.append(tint(box([0.05, 0.0004, 0.008], [0, 0.0036, 0.022], 0, 1), "#d8d0bc", 0.6))
    record.append(tint(box([0.035, 0.0004, 0.004], [0, 0.0036, -0.022], 0, 1), "#d8d0bc", 0.6))
    record.append(steel(cylinder(0.0035, 0.012, [0, 0.002, 0], 0.001, 8)))
    for thing in record:
        place(thing, [0, 0.287, 0.02])
    crank = [steel(tube([(-0.012, 0, 0), (0.03, 0, 0), (0.044, 0.006, 0), (0.05, 0.03, 0), (0.056, 0.08, 0), (0.07, 0.088, 0), (0.088, 0.088, 0)], 0.006, 8, steps=3))]
    crank.append(grain(lathe([[0, 0], [0.009, 0], [0.0145, 0.012], [0.015, 0.03], [0.01, 0.05], [0, 0.053]], [0.082, 0.088, 0], 12, [0, 0, -90]), "#3b2414"))
    for thing in crank:
        place(thing, [0.21, 0.16, 0.05])
    brass(cylinder(0.018, 0.006, [0.2, 0.16, 0.05], 0.002, 16, [0, 0, -90]))
    return {"Record": record, "Crank": crank}


def wheel(radius, tire=0.018, spokes=16, at=(0, 0, 0), rubber="#22201e", rim="#8f8f8c"):
    """A bicycle wheel standing in the y-z plane about its middle."""
    n = 32
    made = [tint(ring(radius - tire, tire, (0, 0, 0), (0, 0, 90), n, 7), rubber, 0.8)]
    made.append(steel(ring(radius - tire * 2.05, tire * 0.72, (0, 0, 0), (0, 0, 90), n, 5), rim))
    made.append(steel(lathe([[0, -0.045], [0.012, -0.045], [0.012, -0.036], [0.022, -0.034], [0.022, -0.029], [0.013, -0.026], [0.013, 0.026], [0.022, 0.029], [0.022, 0.034], [0.012, 0.036], [0.012, 0.045], [0, 0.045]], sides=10, turn=(0, 0, 90)), rim))
    for i in range(spokes): # Spokes lean to one side and then the other, and along the wheel.
        side = -1 if i % 2 else 1
        a, b = math.tau * i / spokes, math.tau * (i + (0.9 if i % 4 < 2 else -0.9)) / spokes
        made.append(steel(tube([(side * 0.03, 0.02 * math.cos(b), 0.02 * math.sin(b)), (side * 0.004, (radius - tire * 2) * math.cos(a), (radius - tire * 2) * math.sin(a))], 0.0011, 3, steps=1, caps=False), rim))
    for thing in made:
        place(thing, at)
    return made


@model("An old roadster bicycle, 1.7 m long, facing -Z. Its wheels touch y = 0")
def roadster_bicycle():
    red = worn("#7a2a22", "#5a3020", 0.07, 2, 0.55, 0.8)
    r, back, front = 0.335, (0.335, 0.53), (0.335, -0.53)
    wheel(r, at=[0, back[0], back[1]])
    wheel(r, at=[0, front[0], front[1]])
    crank, seat, head_top, head_low = (0.29, 0.1), (0.74, 0.245), (0.86, -0.31), (0.7, -0.365)

    def bar(points, thick, sides=9, steps=1, color=red, rough=0.4):
        return tint(tube(points, thick, sides, steps=steps), color, rough)
    p = lambda a, x=0.0: (x, a[0], a[1])
    bar([p(crank), p(seat)], 0.0155)
    bar([p((0.72, 0.24)), p((0.835, -0.318))], 0.0145)
    bar([p(crank), p((0.715, -0.36))], 0.0165)
    bar([p((head_low[0] - 0.015, head_low[1] - 0.005)), p(head_top)], 0.02)
    for side in (-1, 1):
        bar([(side * 0.02, 0.29, 0.13), (side * 0.045, 0.32, 0.3), (side * 0.05, back[0], back[1])], 0.0085, 7, 2)
        bar([(side * 0.016, 0.7, 0.24), (side * 0.045, 0.58, 0.35), (side * 0.05, back[0], back[1])], 0.0075, 7, 2)
        bar([(side * 0.03, 0.69, -0.37), (side * 0.043, 0.6, -0.4), (side * 0.048, 0.42, -0.475), (side * 0.048, front[0], front[1])], [0.0115, 0.011, 0.0085, 0.007], 7, 2)
        steel(cylinder(0.011, 0.012, [side * 0.052, back[0], back[1]], 0.002, 6, [0, 0, -90 * side]), "#8a8a88")
        steel(cylinder(0.009, 0.012, [side * 0.05, front[0], front[1]], 0.002, 6, [0, 0, -90 * side]), "#8a8a88")
    bar([(-0.035, 0.7, -0.367), (0.035, 0.7, -0.367)], 0.014)
    for y, z in ((0.685, -0.37), (0.865, -0.309)):
        steel(place(cylinder(0.024, 0.014, round=0.003, sides=12), [0, y, z], [-19, 0, 0]), "#8a8a88")
    # Mudguards, with their stays.
    for z, low, high in ((back[1], -100, 62), (front[1], -62, 100)):
        n = 14
        rows = []
        for i in range(n + 1):
            a = math.radians(low + (high - low) * i / n)
            far = r + 0.018
            rows.append([[x, back[0] + math.cos(a) * (far - drop), z - math.sin(a) * (far - drop)] for x, drop in ((-0.027, 0.014), (-0.02, 0.003), (0, 0), (0.02, 0.003), (0.027, 0.014))])
        guard = mesh([q for row in rows for q in row], [(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(n) for j in range(4)], "guard", 70)
        solid = guard.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.0025
        kit.apply(guard)
        tint(guard, red, 0.4)
        a = math.radians(-88 if z > 0 else -56)
        for side in (-1, 1):
            steel(tube([(side * 0.05, back[0], z), (side * 0.026, back[0] + math.cos(a) * (r + 0.006), z - math.sin(a) * (r + 0.006))], 0.0023, 4, steps=1), "#8a8a88")
    # Handlebar, brakes and bell.
    steel(tube([(0, 0.86, -0.31), (0, 0.95, -0.336)], 0.0125, 10, steps=1), "#a4a4a0")
    steel(tube([(0, 0.93, -0.325), (0, 0.955, -0.385)], 0.0135, 8, steps=1), "#a4a4a0")
    steel(tube([(-0.29, 0.945, -0.15), (-0.275, 0.955, -0.22), (-0.22, 0.975, -0.325), (-0.1, 0.965, -0.375), (0, 0.957, -0.385), (0.1, 0.965, -0.375), (0.22, 0.975, -0.325), (0.275, 0.955, -0.22), (0.29, 0.945, -0.15)], 0.011, 8, steps=3), "#a4a4a0")
    for side in (-1, 1):
        grain(tube([(side * 0.277, 0.954, -0.215), (side * 0.29, 0.945, -0.15), (side * 0.293, 0.941, -0.105)], [0.0165, 0.0155, 0.017], 9, steps=2), "#3b2417", "leather", 0.6, 0.06)
        steel(tube([(side * 0.255, 0.935, -0.265), (side * 0.27, 0.922, -0.2), (side * 0.285, 0.91, -0.12)], [0.005, 0.0045, 0.004], 5, steps=2), "#a4a4a0")
    steel(tube([(0, 0.93, -0.35), (0, 0.8, -0.385), (0, 0.69, -0.41)], 0.003, 4, steps=1), "#8a8a88")
    steel(lathe([[0, 0], [0.022, 0], [0.024, 0.006], [0.019, 0.02], [0.008, 0.027], [0, 0.028]], [0.09, 0.978, -0.372], 14), "#b8b8b4")
    # Lamp.
    steel(place(lathe([[0, 0], [0.02, 0.004], [0.036, 0.03], [0.042, 0.055], [0.044, 0.058], [0.041, 0.063], [0, 0.064]], sides=16), [0, 0.845, -0.38], [-90, 0, 0]), "#8f8f8c")
    tint(place(cylinder(0.037, 0.004, round=0.002, sides=16), [0, 0.845, -0.443], [-90, 0, 0]), "#e9e2c8", 0.3)
    # Saddle on its springs.
    steel(tube([(0, 0.72, 0.238), (0, 0.84, 0.28)], 0.011, 8, steps=1), "#a4a4a0")

    def seat_at(j, i):
        z = 0.12 + 0.265 * j
        wide = 0.02 + 0.082 * ease(0.25, 0.85, j) * (1 - 0.35 * ease(0.93, 1.0, j)) + 0.006 * j
        a = math.pi * (i - 0.5)
        high = 0.905 - 0.02 * math.sin(math.pi * j) + 0.012 * ease(0.7, 1, j) - 0.012 * (1 - ease(0, 0.15, j))
        drop = abs(math.sin(a)) ** 3 * (0.055 - 0.02 * j)
        return [wide * math.sin(a), high - drop, z]
    top = grid(8, 9, lambda u, v: seat_at(1 - v, u))
    solid = top.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.005
    kit.apply(top)
    grain(top, lambda q, n: mix("#5a3621", "#2f1c12", ease(0.3, 0.75, speck(q, 0.05, 7))), "leather", 0.5, 0.08)
    for side in (-1, 1):
        steel(tube([(side * 0.012, 0.875, 0.15), (side * 0.03, 0.852, 0.25), (side * 0.06, 0.852, 0.35), (side * 0.06, 0.868, 0.372)], 0.004, 5, steps=2), "#8a8a88")
        coil = [(side * 0.06 + 0.014 * math.cos(k * 1.257), 0.845 + 0.0022 * k, 0.36 + 0.014 * math.sin(k * 1.257)) for k in range(21)]
        steel(tube(coil, 0.0025, 4, steps=1), "#8a8a88")
    # Chain wheel, cranks, pedals and chain case.
    steel(place(lathe([[0.066, -0.003], [0.085, -0.003], [0.085, 0.003], [0.066, 0.003], [0.066, -0.003]], sides=24), [0.042, crank[0], crank[1]], [0, 0, 90]), "#8a8a88")
    for i in range(5):
        a = math.tau * i / 5
        steel(tube([(0.042, crank[0], crank[1]), (0.042, crank[0] + 0.07 * math.cos(a), crank[1] + 0.07 * math.sin(a))], 0.005, 5, steps=1), "#8a8a88")
    steel(cylinder(0.021, 0.075, [-0.0375, crank[0], crank[1]], 0.003, 14, [0, 0, -90]), "#8a8a88")
    steel(cylinder(0.026, 0.008, [0.03, back[0], back[1]], 0.001, 14, [0, 0, -90]), "#6a6a68")
    for y0, y1 in ((0.085, 0.026), (-0.085, -0.026)):
        tint(tube([(0.042, crank[0] + y0, crank[1]), (0.036, back[0] + y1, back[1])], 0.004, 4, steps=1), "#4a4540", 0.5)
    for side, a in ((1, 2.4), (-1, 2.4 + math.pi)):
        y, z = crank[0] + 0.165 * math.cos(a), crank[1] + 0.165 * math.sin(a)
        x = side * 0.058
        steel(tube([(x, crank[0], crank[1]), (x + side * 0.008, y, z)], [0.01, 0.0075], 7, steps=1), "#a4a4a0")
        steel(tube([(x, y, z), (x + side * 0.1, y, z)], 0.0045, 6, steps=1), "#8a8a88")
        for dz in (-0.024, 0.024):
            tint(box([0.085, 0.018, 0.016], [x + side * 0.06, y - 0.009, z + dz], 0.004), "#22201e", 0.8)


@model("A mechanic's creeper on casters, 1.15 long with its head at -X")
def creeper():
    ash = lambda p, n: mix("#9a6c38", "#4f3a24", ease(0.45, 0.8, speck(p, 0.11, 3)))
    for z in (-0.195, 0.195): # Long rails with their ends rounded.
        rail = slab([(-0.575, 0), (-0.56, -0.012), (0.56, -0.012), (0.575, 0), (0.575, 0.022), (0.565, 0.03), (-0.565, 0.03), (-0.575, 0.022)], 0.05, [0, 0.082, z], 0.004)
        grain(rail, "#8a5a2a", rough=0.6)
    for k, x in enumerate((-0.53, -0.3, 0.02, 0.34, 0.53)):
        grain(box([0.07, 0.022, 0.425], [x, 0.0645, 0], 0.004), "#74491f", rough=0.6)
    for z in (-0.125, -0.0415, 0.0415, 0.125):
        grain(box([0.86, 0.018, 0.072], [0.13, 0.092, z], 0.006, 2), ash, rough=0.6)
        for x in (-0.29, 0.02, 0.34, 0.53):
            screw([x, 0.1095, z], (0, 0, 0), 0.0045, "#8a8a88")
    pad = cushion([0.235, 0.066, 0.36], [-0.43, 0.095, 0], 0.32, [0, 0, 3], 5)
    grain(pad, worn("#7a1f18", "#54140f", 0.05, 1, 0.45, 0.8), "leather", 0.45, 0.1)
    for i in range(6): # Studs along the pad.
        for z in (-0.176, 0.176):
            brass(ball(0.011, (-0.52 + i * 0.036, 0.107, z), 7, 4))
    for x in (-0.5, 0.0, 0.5):
        for z in (-0.18, 0.18):
            steel(box([0.05, 0.004, 0.045], [x, 0.059, z], 0.001), "#8a8a88")
            for s in (-1, 1):
                steel(box([0.026, 0.036, 0.003], [x, 0.027, z + s * 0.013], 0.001), "#8a8a88")
            tint(lathe([[0, -0.009], [0.024, -0.009], [0.029, -0.005], [0.029, 0.005], [0.024, 0.009], [0, 0.009]], [x + 0.004, 0.029, z], 14, [90, 0, 0]), "#1b1b1b", 0.7)
            steel(cylinder(0.005, 0.034, [x + 0.004, 0.029, z - 0.017], 0.001, 6, [90, 0, 0]), "#a4a4a0")


@model("A pump car for the railway, without its beam. The beam and one wheel are apart")
def handcar():
    plank = lambda p, n: mix("#7a5a34", "#4a3520", ease(0.4, 0.75, speck((p.x * 0.15, p.y, p.z * 2), 0.09, 6)))
    timber = lambda p, n: mix("#5f4223", "#3d2a17", ease(0.4, 0.75, speck(p, 0.12, 8)))
    for i in range(13): # The deck.
        x = -1.066 + i * 0.1777
        grain(box([0.168, 0.045, 1.5 - 0.012 * (i % 3)], [x, 0.745, 0.002 * (i % 2)], 0.006), plank, rough=0.7, tile=0.35)
        for z in (-0.6, 0.6):
            tint(cylinder(0.008, 0.003, [x, 0.789, z], 0.001, 6), "#3a3330", 0.6)
    for z in (-0.6, 0.6):
        grain(box([2.4, 0.15, 0.12], [0, 0.595, z], 0.008), timber, rough=0.7, tile=0.35)
        for x in (-0.6, 0.6): # Axle boxes.
            iron(box([0.2, 0.05, 0.13], [x, 0.555, z], 0.008), "#3a332f")
            iron(box([0.13, 0.13, 0.1], [x, 0.435, z], 0.02, 2), "#3a332f")
            for dx in (-0.075, 0.075):
                bolt([x + dx, 0.605, z + 0.066 * (1 if z > 0 else -1)], [90 if z > 0 else -90, 0, 0], 0.013, "#4a423c")
    for x in (-1.06, 1.06):
        grain(box([0.1, 0.13, 1.3], [x, 0.605, 0], 0.008), timber, rough=0.7, tile=0.35)
    for x in (-0.6, 0.6):
        steel(cylinder(0.03, 1.5, [x, 0.5, -0.75], 0.004, 14, [90, 0, 0]), "#6a645e", 0.45)
    for z in (-0.13, 0.13): # The gallows that carry the beam, bolted to cast shoes.
        for s in (-1, 1):
            leg = box([0.1, 0.72, 0.075], [0, 0, 0], 0.01)
            grain(place(leg, [s * 0.225, 0.79, z], [0, 0, s * 13.0]), timber, rough=0.6, tile=0.35)
            iron(box([0.19, 0.018, 0.12], [s * 0.225, 0.788, z], 0.004), "#3a332f")
            iron(box([0.13, 0.09, 0.09], [s * 0.222, 0.795, z], 0.012), "#3a332f")
            bolt([s * 0.293, 0.806, z], (0, 0, 0), 0.011, "#4a423c")
        iron(slab([(-0.16, 0.0), (0.16, 0.0), (0.09, 0.15), (0.05, 0.19), (-0.05, 0.19), (-0.09, 0.15)], 0.016, [0, 1.335, z + (0.046 if z > 0 else -0.046)], 0.004), "#33191a", 0.45)
        for dx, dy in ((-0.09, 0.04), (0.09, 0.04)):
            bolt([dx, 1.335 + dy, z + (0.054 if z > 0 else -0.054)], [90 if z > 0 else -90, 0, 0], 0.012, "#4a423c")
        steel(cylinder(0.04, 0.03, [0, 1.45, z + (0.05 if z > 0 else -0.08)], 0.006, 16, [90, 0, 0]), "#8a7a5a")
        iron(tube([(-0.2, 1.0, z), (0.2, 1.0, z)], 0.012, 8, steps=1), "#3a332f")
    steel(cylinder(0.024, 0.34, [0, 1.45, -0.17], 0.004, 12, [90, 0, 0]), "#8f8a80")
    steel(tube([(0.36, 1.43, 0), (0.33, 1.0, 0), (0.3, 0.6, 0)], 0.017, 10, steps=1), "#8f8a80") # The rod down to the crank.
    steel(cylinder(0.034, 0.05, [0.36, 1.43, -0.025], 0.006, 12, [90, 0, 0]), "#8f8a80")
    iron(slab([(math.cos(a) * (0.17 if k % 2 else 0.155), math.sin(a) * (0.17 if k % 2 else 0.155)) for k, a in enumerate(math.tau * i / 40 for i in range(40))], 0.03, [0.22, 0.56, 0.02], 0), "#3a332f")
    iron(box([0.03, 0.34, 0.05], [0.8, 0.79, -0.62], 0.006), "#3a332f") # The brake.
    tint(ball((0.05, 0.05, 0.05), (0.8, 1.14, -0.62), 10, 7), "#7a2018", 0.4)
    # Lantern on the front.
    at = Vector((1.0, 0.79, 0.55))
    red = worn("#7a2018", "#4a1a14", 0.04, 3, 0.5, 0.8)
    lamp_parts = [tint(box([0.17, 0.02, 0.17], [0, 0, 0], 0.004), red, 0.45), tint(box([0.145, 0.15, 0.145], [0, 0.02, 0], 0.008), red, 0.45),
                  tint(loft([[[x * w, y, z * w] for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))] for y, w in ((0.17, 0.08), (0.18, 0.08), (0.215, 0.035))], smooth=20), red, 0.45),
                  tint(cylinder(0.034, 0.03, [0, 0.21, 0], 0.004, 12), red, 0.45), tint(cylinder(0.044, 0.008, [0, 0.238, 0], 0.003, 12), red, 0.45),
                  steel(tube([(0, 0.2, -0.062), (0, 0.285, -0.05), (0, 0.3, 0), (0, 0.285, 0.05), (0, 0.2, 0.062)], 0.0035, 6, steps=3), "#8a8a88"),
                  brass(lathe([[0.046, 0], [0.056, 0], [0.058, 0.012], [0.054, 0.018], [0.046, 0.018]], [0.071, 0.095, 0], 20, [0, 0, -90]))]
    lens = lathe([[0, 0], [0.048, 0], [0.044, 0.009], [0.025, 0.016], [0, 0.019]], [0.073, 0.095, 0], 18, [0, 0, -90])
    paint(lens, "#ffd9a0", 0.2, glow=2.0)
    for thing in [*lamp_parts, lens]:
        place(thing, at)
    beam = slab([(-0.85, -0.03), (-0.2, -0.05), (0, -0.058), (0.2, -0.05), (0.85, -0.03), (0.85, 0.03), (0.2, 0.05), (0, 0.058), (-0.2, 0.05), (-0.85, 0.03)], 0.075, [0, 0, 0], 0.01)
    parts = [grain(beam, timber, rough=0.6, tile=0.35)]
    parts.append(iron(box([0.24, 0.09, 0.09], [0, -0.045, 0], 0.01), "#33191a", 0.45))
    for end in (-1, 1):
        parts.append(iron(box([0.13, 0.085, 0.088], [end * 0.815, -0.0425, 0], 0.01), "#33191a", 0.45))
        parts.append(steel(tube([(end * 0.83, 0.02, -0.4), (end * 0.83, 0.02, 0.4)], 0.0175, 12, steps=1), "#a49f94"))
        for z in (-1, 1):
            parts.append(grain(lathe([[0, 0], [0.021, 0], [0.024, 0.02], [0.0225, 0.12], [0.024, 0.22], [0.02, 0.236], [0, 0.238]], [end * 0.83, 0.02, z * 0.4], 12, [-90 * z, 0, 0]), "#5f4223"))
    for thing in parts:
        place(thing, [0, 1.45, 0])
    turning = [steel(lathe([[0.165, -0.035], [0.2, -0.035], [0.212, -0.028], [0.216, 0.02], [0.238, 0.024], [0.24, 0.036], [0.165, 0.036], [0.165, -0.035]], sides=32, turn=(90, 0, 0)), lambda p, n: "#9a958c" if math.hypot(p.x, p.y) > 0.205 and abs(n.z) < 0.5 else "#5a4a40", 0.4)]
    turning.append(iron(lathe([[0, -0.05], [0.05, -0.05], [0.055, -0.03], [0.055, 0.035], [0.045, 0.045], [0, 0.045]], sides=16, turn=(90, 0, 0)), "#7a2a20"))
    for i in range(8):
        a = math.tau * i / 8
        spoke = tube([(0.04 * math.cos(a), 0.04 * math.sin(a), 0), (0.175 * math.cos(a), 0.175 * math.sin(a), 0)], [0.017, 0.012], 7, steps=1)
        turning.append(iron(spoke, "#7a2a20"))
    for thing in turning: # The flange runs inside the rail.
        place(thing, turn=[0, 180, 0])
        place(thing, [0.6, 0.5, 0.72])
    return {"Beam": parts, "Wheel": turning}


def main() -> None:
    chosen = sys.argv[1:] or list(MADE)
    for name in chosen:
        start()
        make, description, more = MADE[name]
        save(name, description, parts=make(), **more)


if __name__ == "__main__":
    main()
