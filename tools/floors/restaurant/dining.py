"""The dining room: the laylight, the tables, and the two places where hands have work."""
from kit import *
from shell import dado
import kit

TOP = 0.76 # The top of a table's cloth.
FORK = [[-0.006, 0], [0.006, 0], [0.0035, 0.07], [0.0035, 0.12], [0.012, 0.135], [0.012, 0.19], [0.008, 0.19], [0.007, 0.15], [0.0025, 0.15], [0.002, 0.19], [-0.002, 0.19], [-0.0025, 0.15], [-0.007, 0.15], [-0.008, 0.19], [-0.012, 0.19], [-0.012, 0.135], [-0.0035, 0.12], [-0.0035, 0.07]]
KNIFE = [[-0.006, 0], [0.006, 0], [0.0045, 0.09], [0.01, 0.1], [0.0105, 0.18], [0.004, 0.205], [-0.005, 0.21], [-0.0045, 0.09]]
SPOON = [[-0.006, 0], [0.006, 0], [0.0035, 0.07], [0.0035, 0.12], [0.012, 0.132], [0.0175, 0.152], [0.0155, 0.172], [0.006, 0.186], [-0.006, 0.186], [-0.0155, 0.172], [-0.0175, 0.152], [-0.012, 0.132], [-0.0035, 0.12], [-0.0035, 0.07]]


def bend(*points, steps=4):
    return kit.bend(*points, steps=steps)


def lean(props):
    """Takes away the roundness that nobody would see: the room has a great many small parts."""
    for kind in props.values():
        for q in kind["boxes"]:
            if q.get("shape") == "tube":
                q["sides"] = min(q["sides"], 4 if q["radius"] < 0.0125 else 5 if q["radius"] < 0.021 else 6)
            elif "shape" not in q and "radius" in q and (max(q["size"]) < 0.25 or sorted(q["size"])[1] < 0.07):
                del q["radius"]
    return props


def flat(points, thick, x, y, z, mat, yaw=0):
    """A cut-out lying down, its underside at y. Its outline's top points to -z before it is turned."""
    h = max(p[1] for p in points)
    return prism(points, thick, x, y + thick / 2 - h / 2, z, mat, turn=[-90, yaw, 0])


def turned(yaw, x, z):
    a = math.radians(yaw)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def cover(yaw, away, y=TOP, full=True):
    """One guest's china, silver and glasses, for somebody who sits at `yaw` from the middle."""
    parts = []

    def at(x, z):
        return turned(yaw, x, z + away)

    x, z = at(0, 0)
    parts += [lathe([[0, 0], [0.09, 0], [0.148, 0.01], [0.15, 0.013], [0.1, 0.006], [0, 0.005]], x, y, z, CHINA, sides=18),
              lathe([[0.145, 0.013], [0.127, 0.0105]], x, y, z, "#1f6468 r0.35", sides=18)]
    for outline, dx, dz in [(FORK, -0.172, 0.01), (FORK, -0.202, 0.015), (KNIFE, 0.172, 0.01), (SPOON, 0.205, 0.015)]:
        x, z = at(dx, dz)
        parts.append(flat(outline, 0.003, x, y + 0.001, z, SILVER, yaw))
    x, z = at(0.13, -0.17)
    parts.append(lathe([[0, 0], [0.032, 0.0], [0.034, 0.002], [0.006, 0.006], [0.004, 0.08], [0.02, 0.09], [0.036, 0.12], [0.034, 0.165], [0.0325, 0.165], [0.034, 0.12], [0.018, 0.093], [0, 0.088]], x, y, z, GLASS, sides=9))
    x, z = at(0.205, -0.13)
    parts.append(lathe([[0, 0], [0.028, 0.0], [0.03, 0.002], [0.005, 0.006], [0.004, 0.06], [0.018, 0.068], [0.029, 0.09], [0.026, 0.13], [0.0245, 0.13], [0.027, 0.09], [0.016, 0.071], [0, 0.066]], x, y, z, GLASS, sides=9))
    if full:
        x, z = at(-0.235, -0.13)
        parts += [lathe([[0, 0], [0.05, 0], [0.078, 0.008], [0.079, 0.01], [0.05, 0.004], [0, 0.003]], x, y, z, CHINA, sides=12)]
    return parts


def bloom(x, y, z, size, mat, turn):
    """An open lily, looking up before it is turned."""
    s_ = size
    return [lathe([[0, 0], [0.08 * s_, 0.05 * s_], [0.13 * s_, 0.35 * s_], [0.3 * s_, 0.72 * s_], [0.5 * s_, 0.85 * s_], [0.3 * s_, 0.78 * s_], [0.1 * s_, 0.4 * s_], [0, 0.15 * s_]], x, y, z, mat, sides=6, turn=turn)]


def flowers(x, y, z, r, h, seed=0, mats=("#f3ead6 r0.6", "#e6c3cf r0.6", "#8a3f6c r0.6"), n=14, size=0.17):
    """A bouquet of lilies on stems that lean out from (x, y, z), h high and 2r wide."""
    parts = []
    for i in range(n):
        a = i * 2.39996 + seed
        lean = r * math.sqrt((i + 0.4) / n)
        up = h * (1 - 0.55 * (lean / r) ** 2) * (0.92 + 0.08 * math.sin(i * 5.1 + seed))
        tx, tz = lean * math.cos(a), lean * math.sin(a)
        parts.append(tube(bend([x + tx * 0.08, y, z + tz * 0.08], [x + tx * 0.35, y + up * 0.6, z + tz * 0.35], [x + tx, y + up, z + tz], steps=4), 0.0045 + size * 0.008, "#4d6b3c r0.6", sides=4))
        tilt = 55 * lean / r
        parts += bloom(x + tx, y + up - size * 0.12, z + tz, size, mats[i % len(mats)], [tilt * math.sin(a), 0, -tilt * math.cos(a)])
    for i in range(n):
        a = i * 2.39996 + 1.3 + seed
        lean = r * (0.55 + 0.5 * (i % 3) / 2)
        up = h * (0.3 + 0.12 * (i % 4))
        parts.append(b(size * 0.32, 0.004, size * 2.1, x + lean * 0.8 * math.sin(a), y + up, z + lean * 0.8 * math.cos(a), "#3f6340 r0.55" if i % 2 else "#57784a r0.55", turn=[18 - 40 * (i % 3) / 2, math.degrees(a), 12]))
    return parts


# --- The laylight. It stands at y 3.2 with its middle at (0, 11).
def laylight():
    y, wide, deep = 0.14, 8.0, 3.0
    parts = [b(15.6, 0.02, 5.6, 0, 0.38, 0, GLASS_ROOF)]
    for i in (-1, 1): # A beam on every side, hollowed toward the glass, and a gilt line along it.
        parts += [b(16.4, 0.36, 0.42, 0, y, i * (deep - 0.21), WOOD, r=0.05), b(0.42, 0.355, 5.3, i * (wide - 0.21), y, 0, WOOD, r=0.05),
                  tube([[-8.2, y + 0.02, i * (deep + 0.005)], [8.2, y + 0.02, i * (deep + 0.005)]], 0.024, GILT, sides=6), b(16.44, 0.05, 0.09, 0, y + 0.31, i * (deep + 0.02), WOOD, r=0.02), b(0.06, 0.1, 6.0, i * (wide + 0.01), y + 0.16, 0, WOOD, r=0.02)]
        inner_x, inner_z = wide - 0.45, deep - 0.45
        parts += [tube([[-inner_x, y + 0.05, i * inner_z], [inner_x, y + 0.05, i * inner_z]], 0.02, GILT, sides=6), tube([[i * inner_x, y + 0.05, -inner_z], [i * inner_x, y + 0.05, inner_z]], 0.02, GILT, sides=6)]
        for j in (-1, 1): # Corners that sweep round like leaves.
            r, n = 1.25, 10
            curve = [[r - r * math.sin(t), r - r * math.cos(t)] for t in (math.pi / 2 * k / n for k in range(n + 1))]
            cx, cz = i * inner_x, j * inner_z
            pts = [[-i * p[0], p[1]] for p in [[0, 0], *curve]]
            h = max(p[1] for p in pts)
            parts.append(prism(pts, 0.05, cx, y + 0.12 - h / 2, cz - j * h / 2, WOOD, turn=[90 if j < 0 else -90, 0, 0]))
            parts.append(tube([[cx - i * p[0], y + 0.1, cz - j * p[1]] for p in curve], 0.016, GILT, sides=6))
            curl = [[0.18, 0.12], [0.42, 0.16], [0.6, 0.3], [0.56, 0.44], [0.44, 0.42], [0.45, 0.33]]
            for flip in (0, 1):
                parts.append(tube(bend(*[[cx - i * (p[flip]), y + 0.1, cz - j * p[1 - flip]] for p in curl], steps=4), 0.009, GILT, sides=5))
    for i in (-1, 1): # Along the beams' faces, stems that lash out from a lily.
        for k in range(8):
            x, z = -7 + 2 * k, i * (deep + 0.012)
            for f in (-1, 1):
                parts += [tube(bend([x + f * 0.03, y + 0.05, z], [x + f * 0.3, y + 0.1, z], [x + f * 0.62, y + 0.25, z], [x + f * 0.86, y + 0.22, z], [x + f * 0.84, y + 0.1, z], [x + f * 0.72, y + 0.12, z]), 0.011, GILT, sides=5)]
            parts += [b(0.035, 0.13, 0.016, x + 0.034 * j, y + 0.1 - 0.01 * abs(j), z + i * 0.012, GILT, turn=[0, 0, -20 * j]) for j in (-2, -1, 0, 1, 2)]
    for k in range(-3, 4): # Ribs, bowed like a leaf's.
        x = k * 2.0
        parts += [b(0.05, 0.05, 5.2, x, 0.33, 0, WOOD), tube(bend([x, y + 0.04, -2.55], [x, 0.27, -1.7], [x, 0.325, 0], [x, 0.27, 1.7], [x, y + 0.04, 2.55]), 0.022, GILT, sides=6)]
        parts += [sph(0.13, 0.08, 0.13, x, 0.27, z, GILT, sides=10) for z in (-1, 1)]
    for z in (-1, 1):
        parts += [b(15.2, 0.05, 0.05, 0, 0.33, z, WOOD), tube([[-7.55, 0.33, z], [7.55, 0.33, z]], 0.014, GILT, sides=5)]
    return prop(parts, merge=True)


def chandelier():
    """Hangs from the laylight at 3.5. The origin is at that height less its own 1.1 m."""
    parts = [tube([[0, 0.35, 0], [0, 1.1, 0]], 0.012, GILT, sides=6), lathe([[0, 1.02], [0.03, 1.02], [0.08, 1.08], [0.08, 1.1], [0, 1.1]], 0, 0, 0, GILT, sides=14),
             lathe([[0, 0], [0.02, 0.01], [0.035, 0.05], [0.015, 0.09], [0.06, 0.16], [0.085, 0.24], [0.04, 0.33], [0.02, 0.45], [0, 0.46]], 0, 0, 0, GILT, sides=14)]
    for k in range(6):
        c, s_ = math.cos(k * math.pi / 3), math.sin(k * math.pi / 3)

        def out(r, y, side=0.0):
            return [r * c - side * s_, y, r * s_ + side * c]
        parts += [tube(bend(out(0.05, 0.2), out(0.18, 0.08, 0.04), out(0.36, 0.14, 0.03), out(0.42, 0.3), out(0.33, 0.36, -0.03), out(0.29, 0.28, -0.03)), 0.009, GILT, sides=6),
                  tube(bend(out(0.03, 0.42), out(0.14, 0.62, 0.03), out(0.24, 0.6, 0.05), out(0.23, 0.5, 0.05)), 0.006, GILT, sides=5)]
        x, y, z = out(0.42, 0.29)
        parts += [lathe([[0, 0], [0.028, 0.004], [0.034, 0.03], [0, 0.032]], x, y, z, GILT, sides=10), lathe([[0, 0], [0.03, 0], [0.046, 0.04], [0.05, 0.08], [0.09, 0.14], [0.085, 0.141], [0.045, 0.085], [0, 0.03]], x, y + 0.03, z, OPAL, sides=12)]
    return prop(parts, merge=True, lods=True)


# --- Furniture
def back(w, z, face):
    """A buttoned back: a row of soft panels."""
    n = round(w / 0.3)
    return [b(w / n - 0.008, 0.5, 0.12, (k + 0.5) * w / n - w / 2, 0.5, z, VELVET, r=0.05, turn=[-8 * face, 0, 0]) for k in range(n)]


def banquette(w):
    """Against a wall. Its back is at z -0.02 and its front at 0.62."""
    parts = [b(w, 0.34, 0.5, 0, 0.06, 0.32, WOOD, r=0.02), b(w, 0.06, 0.44, 0, 0, 0.3, WOOD), b(w - 0.02, 0.12, 0.54, 0, 0.36, 0.34, VELVET, r=0.05), b(w, 1.0, 0.05, 0, 0, 0.03, WOOD), b(w + 0.08, 0.05, 0.1, 0, 1.0, 0.05, WOOD, r=0.02), *back(w, 0.13, 1), hit(w, 0.46, 0.6, 0, 0, 0.32), hit(w, 1.02, 0.1, 0, 0, 0.05)]
    for i in (-1, 1): # Each end curls over like a wave.
        parts += [tube(bend([i * w / 2, 0.0, 0.58], [i * w / 2, 0.3, 0.6], [i * w / 2, 0.55, 0.52], [i * w / 2, 0.66, 0.3], [i * w / 2, 0.9, 0.16], [i * w / 2, 1.04, 0.06]), 0.026, WOOD, sides=8), b(0.03, 0.56, 0.5, i * w / 2, 0, 0.3, WOOD), hit(0.05, 0.62, 0.55, i * w / 2, 0, 0.32)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.48, 0.36], "size": [0.7, 1.05, 0.55]} for x in (-w / 4, w / 4)])


def double_banquette(w):
    """Two back to back, and between them a screen of etched glass in curling wood."""
    parts = [b(w, 0.06, 1.0, 0, 0, 0, WOOD), b(w, 1.04, 0.08, 0, 0, 0, WOOD), b(w + 0.08, 0.05, 0.18, 0, 1.03, 0, WOOD, r=0.02), hit(w, 1.75, 0.12, 0, 0, 0)]
    for f in (-1, 1):
        parts += [b(w, 0.34, 0.46, 0, 0.06, f * 0.3, WOOD, r=0.02), b(w - 0.02, 0.12, 0.5, 0, 0.36, f * 0.35, VELVET, r=0.05), *back(w, f * 0.13, f), hit(w, 0.46, 0.52, 0, 0, f * 0.34)]
    parts.append(b(w - 0.14, 0.6, 0.012, 0, 1.08, 0, "#dfeee6 r0.35 a0.34"))
    for i in (-1, 1):
        parts += [tube(bend([i * w / 2, 0, 0], [i * w / 2, 0.8, 0], [i * (w / 2 + 0.03), 1.25, 0], [i * (w / 2 - 0.02), 1.6, 0], [i * (w / 2 - 0.3), 1.76, 0], [0, 1.7, 0]), 0.034, WOOD, sides=8), sph(0.1, 0.1, 0.1, i * w / 2, 1.0, 0, GILT, sides=10)]
        for f in (-1, 1):
            parts += [tube(bend([i * w / 2, 0.0, f * 0.58], [i * w / 2, 0.3, f * 0.6], [i * w / 2, 0.55, f * 0.5], [i * w / 2, 0.66, f * 0.3], [i * w / 2, 0.88, f * 0.16], [i * w / 2, 1.04, f * 0.05]), 0.026, WOOD, sides=8), b(0.03, 0.56, 0.5, i * w / 2, 0, f * 0.3, WOOD)]
        # Stems etched and leaded across the glass: they start together and lash apart.
        for a, high in ((0.2, 0.52), (0.45, 0.42), (0.7, 0.28)):
            parts.append(tube(bend([i * 0.02, 1.1, 0], [i * a * 0.5, 1.12 + high * 0.35, 0], [i * a, 1.1 + high, 0], [i * (a + 0.1), 1.08 + high, 0], [i * (a + 0.09), 1.0 + high, 0], [i * (a + 0.03), 1.02 + high, 0]), 0.0075, GILT, sides=5))
        parts += [b(0.05, 0.14, 0.016, 0.04 * k * i, 1.5 - 0.012 * k, 0, "#e8dcc2 r0.4", r=0.007, turn=[0, 0, -20 * k * i]) for k in (0.5, 1.5)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.48, f * 0.37], "size": [0.7, 1.05, 0.5], **({"yaw": 180} if f < 0 else {})} for f in (1, -1) for x in (-w / 4, w / 4)])


def mirror(w, h, y=0.95, glass=MIRROR):
    """A tall mirror in a gilt frame of stems. Its back is flat and its foot at y."""
    parts = [b(w + 0.08, h + 0.08, 0.016, 0, y - 0.04, 0.008, WOOD), b(w, h, 0.006, 0, y, 0.018, glass)]
    for i in (-1, 1):
        a = w / 2 + 0.03
        parts += [tube(bend([i * 0.02, y - 0.06, 0.03], [i * a * 0.6, y - 0.05, 0.03], [i * a, y + 0.1, 0.03], [i * (a - 0.02), y + h * 0.5, 0.03], [i * (a + 0.03), y + h * 0.88, 0.03], [i * a * 0.6, y + h + 0.06, 0.03], [0, y + h + 0.03, 0.03]), 0.026, GILT, sides=7),
                  tube(bend([i * a, y + h * 0.45, 0.045], [i * (a - 0.07), y + h * 0.65, 0.04], [i * (a - 0.02), y + h * 0.86, 0.04], [i * (a - 0.16), y + h * 0.95, 0.04], [i * (a - 0.2), y + h * 0.87, 0.04]), 0.009, GILT, sides=5)]
    parts += [b(0.045, 0.15, 0.018, 0.042 * i, y + h + 0.02 - 0.012 * abs(i), 0.05, GILT, r=0.007, turn=[0, 0, -22 * i]) for i in (-2, -1, 0, 1, 2)]
    return prop(parts, merge=True)


def window():
    """The carved frame and rod of a window 2.1 wide. The curtains are its script's."""
    parts = [*frame(2.42, 3.05, thick=0.035), tube([[-1.3, 3.02, 0.1], [1.3, 3.02, 0.1]], 0.016, GILT, sides=6)]
    for i in (-1, 1):
        parts += [sph(0.07, 0.07, 0.07, i * 1.32, 2.985, 0.1, GILT, sides=10), b(0.02, 0.03, 0.1, i * 1.2, 3.0, 0.05, GILT)]
    # A swag of velvet with a gilt fringe under the arch.
    for k in range(3):
        x = (k - 1) * 0.8
        for j in range(3):
            parts.append(tube(bend([x - 0.42, 3.0, 0.13], [x - 0.2, 2.92 - j * 0.055, 0.16 + 0.008 * j], [x + 0.2, 2.92 - j * 0.055, 0.16 + 0.008 * j], [x + 0.42, 3.0, 0.13], steps=3), 0.034, VELVET_, sides=6))
        parts.append(tube(bend([x - 0.42, 2.97, 0.15], [x - 0.2, 2.755, 0.19], [x + 0.2, 2.755, 0.19], [x + 0.42, 2.97, 0.15], steps=4), 0.012, GILT, sides=5))
    return prop(parts, merge=True, script="restaurant/dining/curtains")


def pedestal(h=0.8):
    return [lathe([[0, 0], [0.24, 0], [0.25, 0.04], [0.17, 0.09], [0.1, 0.18], [0.085, h * 0.5], [0.12, h * 0.8], [0.21, h - 0.05], [0.22, h], [0, h]], 0, 0, 0, WOOD, sides=20), hit(0.4, h, 0.4, 0, 0, 0)]


URN = [[0, 0], [0.09, 0], [0.1, 0.02], [0.05, 0.05], [0.06, 0.08], [0.15, 0.18], [0.17, 0.27], [0.12, 0.36], [0.13, 0.4], [0.16, 0.42], [0.14, 0.415], [0.1, 0.36], [0, 0.3]]


def grand():
    """The arrangement by each side door, taller than a waiter."""
    parts = [*pedestal(0.8), lathe(URN, 0, 0.8, 0, "#1f6468 r0.25", sides=22), lathe([[0.153, 0.2], [0.176, 0.25], [0.176, 0.275], [0.16, 0.3]], 0, 0.8, 0, GILT, sides=22), hit(0.3, 0.4, 0.3, 0, 0.8, 0)]
    return prop(parts + flowers(0, 1.18, 0, 0.6, 0.95, n=26, size=0.2), merge=True, lods=True)


def jardiniere():
    """A bronze stand with a fern in it."""
    parts = [lathe([[0, 0.5], [0.1, 0.5], [0.17, 0.58], [0.19, 0.7], [0.175, 0.72], [0.15, 0.66], [0, 0.66]], 0, 0, 0, "#1f6468 r0.25", sides=18), hit(0.32, 0.72, 0.32, 0, 0, 0)]
    for k in range(3):
        c, s_ = math.cos(k * 2.094 + 0.5), math.sin(k * 2.094 + 0.5)
        parts.append(tube(bend([0.2 * c, 0, 0.2 * s_], [0.14 * c, 0.1, 0.14 * s_], [0.07 * c, 0.3, 0.07 * s_], [0.15 * c, 0.52, 0.15 * s_], [0.2 * c, 0.68, 0.2 * s_], [0.17 * c, 0.74, 0.17 * s_]), 0.012, BRONZE, sides=6))
    return prop(parts, models=[{"scene": "res://art/models/fern_02/fern_02.gltf", "at": [0.02, 0.69, 0], "scale": 0.8, "only": ["fern_02_b"]}], merge=True)


def buffet():
    """A dresser for the waiters, 1.7 wide. Its doors, drawers and candles are its script's."""
    w, d = 1.7, 0.48
    parts = [b(w, 0.08, d - 0.06, 0, 0, -0.01, WOOD), b(w, 0.02, d - 0.02, 0, 0.08, 0, WOOD), b(w, 0.8, 0.02, 0, 0.08, -d / 2 + 0.01, WOOD), b(w + 0.08, 0.035, d + 0.04, 0, 0.88, 0, "#d8d2c4 r0.18", r=0.012), b(w, 0.03, d - 0.02, 0, 0.67, 0, WOOD), b(0.03, 0.8, d - 0.02, 0, 0.08, 0, WOOD), hit(w, 0.91, d, 0, 0, 0)]
    for i in (-1, 1):
        parts += [b(0.04, 0.8, d - 0.02, i * (w / 2 - 0.02), 0.08, 0, WOOD), tube(bend([i * (w / 2 + 0.04), 0, d / 2], [i * (w / 2), 0.25, d / 2 - 0.01], [i * (w / 2 + 0.01), 0.6, d / 2], [i * (w / 2 + 0.04), 0.88, d / 2 + 0.01]), 0.028, WOOD, sides=7)]
        # Shelves for plates, on stems.
        parts.append(tube(bend([i * (w / 2 - 0.03), 0.9, -0.12], [i * (w / 2 - 0.08), 1.2, -0.13], [i * (w / 2 - 0.02), 1.5, -0.13], [i * (w / 2 - 0.2), 1.75, -0.16], [i * 0.3, 1.8, -0.18], [0, 1.74, -0.18]), 0.024, WOOD, sides=7))
    parts += [b(w - 0.12, 0.02, 0.18, 0, 1.3, -0.14, WOOD, r=0.006), b(w - 0.16, 0.85, 0.012, 0, 0.9, -0.225, MIRROR)]
    for k in range(5): # Plates that lean, and a soup tureen.
        parts.append(lathe([[0, 0], [0.07, 0], [0.12, 0.014], [0.12, 0.016], [0.07, 0.004], [0, 0.004]], (k - 2) * 0.29, 1.43, -0.18, CHINA, sides=18, turn=[78, 0, 0]))
        parts.append(lathe([[0.115, 0.0155], [0.099, 0.0112]], (k - 2) * 0.29, 1.4305, -0.178, "#1f6468 r0.35", sides=18, turn=[78, 0, 0]))
    parts += [lathe([[0, 0], [0.07, 0], [0.08, 0.02], [0.05, 0.035], [0.14, 0.09], [0.15, 0.14], [0.13, 0.15], [0.1, 0.19], [0.02, 0.215], [0.025, 0.235], [0, 0.245]], 0, 0.915, 0, CHINA, sides=22), lathe([[0.146, 0.128], [0.1515, 0.142], [0.133, 0.151]], 0, 0.915, 0, "#1f6468 r0.35", sides=22)]
    parts += [tube(bend([i * 0.13, 1.0, 0], [i * 0.19, 1.04, 0], [i * 0.185, 1.0, 0], [i * 0.14, 0.99, 0]), 0.007, CHINA, sides=5) for i in (-1, 1)]
    return prop(parts, merge=True, script="restaurant/dining/buffet")


def set_table(covers, away, middle=True):
    parts = [q for yaw in covers for q in cover(yaw, away)]
    rolls = []
    for yaw in covers:
        x, z = turned(yaw, -0.235, -0.13 + away)
        rolls.append(model("food_roll", x, TOP + 0.004, z, yaw + 25, 0.85))
    return prop([*parts, *(flowers(-0.13, TOP + 0.09, 0.02, 0.08, 0.1, n=6, size=0.055) + [lathe([[0, 0], [0.022, 0], [0.032, 0.03], [0.022, 0.07], [0.028, 0.1], [0.024, 0.1], [0, 0.04]], -0.13, TOP, 0.02, "#1f6468 r0.2", sides=12)] if middle else [])], merge=True, lods=True, models=rolls, script="restaurant/dining/setting")


STAND = [lathe([[0, 0], [0.15, 0], [0.16, 0.02], [0.04, 0.05], [0.018, 0.12], [0.016, 0.62], [0.03, 0.64], [0, 0.64]], 0, 0, 0, SILVER, sides=18)]
PROPS = {
    "rest_dining_laylight": laylight(), "rest_dining_chandelier": chandelier(),
    "rest_dining_banquette": banquette(1.7), "rest_dining_double": double_banquette(1.8),
    "rest_dining_mirror_90": mirror(0.9, 2.05, 0.75, "#c9cfca r0.04 m0.9 g0.1"), "rest_dining_mirror_180": mirror(1.7, 1.7, 1.15),
    "rest_dining_window": window(), "rest_dining_pier": dado(1.85), "rest_dining_under": dado(2.05, 0.4), "rest_dining_dado_150": dado(1.5), "rest_dining_dado_60": dado(0.6),
    "rest_dining_grand": grand(), "rest_dining_fern": jardiniere(), "rest_dining_buffet": buffet(),
    "rest_dining_set_two": set_table((0, 180), 0.27), "rest_dining_set_three": set_table((90, 180, 270), 0.41),
    "rest_dining_lamp": prop([lathe([[0, 0], [0.05, 0], [0.055, 0.008], [0.02, 0.025], [0.009, 0.06], [0.008, 0.16], [0.018, 0.17], [0, 0.172]], 0, 0, 0, GILT, sides=14), *[tube(bend([0.045 * math.cos(a), 0.012, 0.045 * math.sin(a)], [0.02 * math.cos(a + 0.6), 0.07, 0.02 * math.sin(a + 0.6)], [0.03 * math.cos(a + 1.2), 0.15, 0.03 * math.sin(a + 1.2)], [0.06 * math.cos(a + 1.4), 0.185, 0.06 * math.sin(a + 1.4)], steps=4), 0.003, GILT, sides=5) for a in (0, 2.094, 4.189)]], merge=True, script="restaurant/dining/table_lamp"),
    "rest_dining_seven": prop(cover(0, 0.27, full=False), merge=True, script="restaurant/dining/table_seven"),
    "rest_dining_tube": prop([], script="restaurant/dining/tube"),
    "rest_dining_laying": prop([ # A cloth with nothing on it, and a tray on a folding stand.
        hit(1.08, TOP, 1.08, 0, 0, 0),
        b(0.46, 0.012, 0.62, 0.86, 0.73, 0.04, SILVER, r=0.006), *[tube([[0.86 + i * 0.2, 0, 0.04 + j * 0.25], [0.86 - i * 0.2, 0.73, 0.04 + j * 0.25]], 0.012, WOOD_, sides=6) for i in (-1, 1) for j in (-1, 1)],
        tube(bend([0.63, 0.745, -0.27], [0.86, 0.76, -0.29], [1.09, 0.745, -0.27], [1.1, 0.745, 0.04], [1.09, 0.745, 0.35], [0.86, 0.76, 0.37], [0.63, 0.745, 0.35], [0.62, 0.745, 0.04], [0.63, 0.745, -0.27]), 0.008, GILT, sides=6), hit(0.5, 0.74, 0.64, 0.86, 0, 0.04)], merge=True, models=[model("table_cloth_120")], script="restaurant/dining/laying"),
    "rest_dining_folding": prop([ # A board under linen to fold on, a pile of squares and a plate for what is made.
        b(1.3, 0.04, 0.62, 0, 0.72, 0, WOOD, r=0.015), b(1.18, 0.12, 0.5, 0, 0.6, 0, WOOD), hit(1.3, TOP, 0.62, 0, 0, 0), b(0.62, 0.006, 0.56, -0.02, 0.759, 0, PEACOCK, r=0.003),
        *[tube(bend([i * 0.6, 0, j * 0.27], [i * 0.56, 0.2, j * 0.22], [i * 0.57, 0.5, j * 0.23], [i * 0.6, 0.72, j * 0.25]), 0.024, WOOD, sides=7) for i in (-1, 1) for j in (-1, 1)],
        *[tube(bend([i * 0.58, 0.4, 0.24], [i * 0.42, 0.52, 0.25], [i * 0.2, 0.56, 0.25], [i * 0.08, 0.5, 0.25], [i * 0.14, 0.46, 0.25]), 0.01, GILT, sides=5) for i in (-1, 1)],
        *[b(0.2, 0.008, 0.2, -0.49 + 0.002 * (k % 3), 0.762 + 0.0085 * k, -0.12, LINEN, r=0.003, turn=[0, 2 * (k % 2), 0]) for k in range(12)],
        lathe([[0, 0], [0.09, 0], [0.138, 0.012], [0.14, 0.015], [0.09, 0.006], [0, 0.006]], 0.48, TOP, 0.0, CHINA, sides=28), lathe([[0.135, 0.0152], [0.118, 0.0118]], 0.48, TOP, 0, "#1f6468 r0.35", sides=28)], merge=True, script="restaurant/dining/folding"),
    "rest_dining_lectern": prop([
        lathe([[0, 0], [0.2, 0], [0.21, 0.03], [0.1, 0.07], [0.05, 0.16], [0.036, 0.6], [0.05, 0.9], [0.09, 1.0], [0, 1.0]], 0, 0, 0, WOOD, sides=18), b(0.6, 0.03, 0.7, 0, 1.13, 0, WOOD, r=0.012, turn=[38, 0, 0]), hit(0.5, 0.95, 0.36, 0, 0, 0), # Below the page, whose lines are used.
        *[tube(bend([i * 0.04, 0.55, 0.02], [i * 0.16, 0.75, 0.04], [i * 0.2, 0.95, 0.05], [i * 0.1, 1.02, 0.05], [i * 0.08, 0.95, 0.05]), 0.012, GILT, sides=6) for i in (-1, 1)]], merge=True, script="restaurant/dining/lectern"),
    "rest_dining_violin": prop([ # A music stand of bronze stems, and a stool with an open case.
        *[tube(bend([0.25 * math.cos(a), 0.0, 0.25 * math.sin(a)], [0.12 * math.cos(a), 0.06, 0.12 * math.sin(a)], [0, 0.25, 0]), 0.012, BRONZE, sides=6) for a in (0.5, 2.6, 4.7)], tube([[0, 0.2, 0], [0, 1.05, 0]], 0.012, BRONZE, sides=8),
        *[tube(bend([0, 1.0, 0], [i * 0.12, 1.1, 0.03], [i * 0.22, 1.25, -0.03], [i * 0.17, 1.42, -0.09], [i * 0.05, 1.4, -0.09], [i * 0.08, 1.3, -0.06]), 0.009, BRONZE, sides=6) for i in (-1, 1)], b(0.46, 0.02, 0.06, 0, 1.08, 0.045, BRONZE, r=0.006), b(0.46, 0.33, 0.006, 0, 1.095, -0.025, BRONZE, turn=[-20, 0, 0]), hit(0.4, 1.3, 0.2, 0, 0, 0),
        *[b(0.72, 0.03, 0.34, 0.72, 0.5, 0.05, WOOD_, r=0.01)], *[tube(bend([0.72 + i * 0.3, 0, 0.05 + j * 0.13], [0.72 + i * 0.27, 0.25, 0.05 + j * 0.1], [0.72 + i * 0.3, 0.5, 0.05 + j * 0.13]), 0.016, WOOD_, sides=6) for i in (-1, 1) for j in (-1, 1)], hit(0.72, 0.53, 0.34, 0.72, 0, 0.05),
        b(0.7, 0.05, 0.27, 0.72, 0.53, 0.07, "#1c1a1c r0.7", r=0.02), b(0.66, 0.012, 0.235, 0.72, 0.572, 0.07, "#6d2f45 r0.9"), b(0.7, 0.25, 0.04, 0.72, 0.56, -0.085, "#1c1a1c r0.7", r=0.015, turn=[-14, 0, 0]), b(0.65, 0.21, 0.006, 0.72, 0.58, -0.062, "#6d2f45 r0.9", turn=[-14, 0, 0])], merge=True, script="restaurant/dining/violin"),
    "rest_dining_bucket": prop([*STAND, *[tube(bend([0.02 * math.cos(a), 0.55, 0.02 * math.sin(a)], [0.09 * math.cos(a), 0.6, 0.09 * math.sin(a)], [0.12 * math.cos(a), 0.68, 0.12 * math.sin(a)]), 0.006, SILVER, sides=5) for a in (0, 1.57, 3.14, 4.71)],
        lathe([[0, 0.64], [0.085, 0.64], [0.11, 0.8], [0.125, 0.83], [0.127, 0.836], [0.108, 0.825], [0.095, 0.79], [0, 0.79]], 0, 0, 0, SILVER, sides=22), *[b(0.035, 0.035, 0.035, 0.065 * math.cos(k * 2.4) * (0.5 + k % 3 / 4), 0.775 + 0.012 * (k % 2), 0.065 * math.sin(k * 2.4) * (0.5 + k % 3 / 4), "#e4f2f6 r0.06 a0.55", r=0.006, turn=[k * 40, k * 70, 20]) for k in range(11)], hit(0.24, 0.8, 0.24, 0, 0, 0)], merge=True, script="restaurant/dining/bucket"),
    "rest_dining_gueridon": prop([ # A little table for a waiter's things.
        lathe([[0, 0], [0.18, 0], [0.19, 0.02], [0.05, 0.06], [0.022, 0.15], [0.02, 0.6], [0.05, 0.68], [0, 0.7]], 0, 0, 0, WOOD_, sides=16), lathe([[0, 0], [0.24, 0], [0.25, 0.012], [0.24, 0.025], [0, 0.025]], 0, 0.7, 0, "#d8d2c4 r0.18", sides=24), tube([[0.25 * math.cos(math.tau * k / 24), 0.72, 0.25 * math.sin(math.tau * k / 24)] for k in range(25)], 0.007, GILT, sides=5), hit(0.44, 0.725, 0.44, 0, 0, 0)], merge=True, script="restaurant/dining/gueridon"),
}

lean(PROPS)

# --- Where everything stands
FLIP = 180
WEST, EAST, NORTH, SOUTH = -11.89, 11.89, 5.61, 14.84
PLACES = [P("dining_laylight", "rest_dining_laylight", 0, 11, 0, 3.2)]
PLACES += [P(f"dining_chandelier_{n}", "rest_dining_chandelier", x, 10, 0, 2.38) for n, x in (("west", -6), ("east", 6))]
PLACES += [P(f"dining_column_{'n' if z < 10 else 's'}{k + 1}", "rest_column", x, z) for z in (8.4, 13.79) for k, x in enumerate((-7.75, -4, 4, 7.75))]
# Banquettes back to back, a small table at each.
for side, s_ in (("west", -1), ("east", 1)):
    PLACES.append(P(f"dining_double_{side}", "rest_dining_double", s_ * 5.9, 10.2, 90))
    for n, off in (("outer", 1), ("inner", -1)):
        x = s_ * (5.9 + off * 1.02)
        out = 90 if s_ * off > 0 else -90
        id = f"dining_{side}_{n}"
        folds = {"west_outer": "mitre", "west_inner": "lily", "east_outer": "fan", "east_inner": "mitre"}[f"{side}_{n}"]
        served = n == "inner"
        PLACES += [P(id + "_table", "rest_table_90", x, 10.2), P(id + "_chair", "rest_chair", s_ * (5.9 + off * 1.68), 10.2, out + 180),
                   P(id + "_set", "rest_dining_set_two", x, 10.2, out, covers="0 180", fold=folds, away=0.27, beside="0" if served else ""), P(id + "_lamp", "rest_dining_lamp", x + 0.02, 10.2 + 0.13, 20, TOP)]
        if served:
            ox, oz = turned(out, 0, 0.27)
            PLACES.append(P(id + "_place", "rest_dish_stand", x + ox, 10.2 + oz, out, TOP + 0.008))
# Rounds by the windows.
for side, s_ in (("west", -1), ("east", 1)):
    id, x = f"dining_{side}_window", s_ * 5.9
    PLACES += [P(id + "_table", "rest_table_120", x, 13.1), P(id + "_set", "rest_dining_set_three", x, 13.1, 0, covers="90 180 270", fold="swan" if s_ < 0 else "lily", away=0.41, beside="180"), P(id + "_lamp", "rest_dining_lamp", x, 13.24, 0, TOP),
               P(id + "_place", "rest_dish_stand", x, 13.1 - 0.41, 180, TOP + 0.008)]
    PLACES += [P(f"{id}_chair_{k}", "rest_chair", x + dx, 13.1 + dz, yaw) for k, dx, dz, yaw in (("north", 0, -0.82, 0), ("east", 0.82, 0, -90), ("west", -0.82, 0, 90))]
    # A corner with a banquette along the wall.
    id, x = f"dining_{side}_corner", s_ * 10.92
    PLACES += [P(id + "_banquette", "rest_dining_banquette", s_ * 11.87, 13.7, -s_ * 90), P(id + "_table", "rest_table_90", x, 13.7), P(id + "_chair", "rest_chair", x - s_ * 0.66, 13.7, s_ * 90),
               P(id + "_set", "rest_dining_set_two", x, 13.7, 90, covers="0 180", fold="fan" if s_ < 0 else "mitre", away=0.27), P(id + "_lamp", "rest_dining_lamp", x + 0.02, 13.83, 40, TOP)]
# Table seven, at the end of the way in.
PLACES += [P("dining_seven_table", "rest_table_90", 0, 13.0), P("dining_seven", "rest_dining_seven", 0, 13.0), P("dining_seven_chair", "rest_chair", 0, 13.68, FLIP),
           P("dining_seven_lamp", "rest_dining_lamp", 0.17, 12.76, 0, TOP, live=True), P("dining_tube", "rest_dining_tube", 0.74, SOUTH - 0.03, FLIP, 1.4),
           P("dining_bucket", "rest_dining_bucket", 0.82, 13.55), P("dining_gueridon", "rest_dining_gueridon", -0.95, 13.6)]
PLACES += [P("dining_laying", "rest_dining_laying", -2.05, 10.3, FLIP), P("dining_folding", "rest_dining_folding", 2.15, 10.3, FLIP)]
PLACES += [P("dining_lectern", "rest_dining_lectern", -2.95, 6.75, FLIP - 20), P("dining_violin", "rest_dining_violin", 2.65, 6.75, 0)]
PLACES += [P("dining_grand_west", "rest_dining_grand", -9.55, 10.5), P("dining_grand_east", "rest_dining_grand", 9.55, 11.0, 60)]
PLACES += [P("dining_buffet_west", "rest_dining_buffet", WEST + 0.29, 7.2, 90), P("dining_buffet_east", "rest_dining_buffet", EAST - 0.29, 7.9, -90)]
PLACES += [P(f"dining_fern_{k}", "rest_dining_fern", x, z, 50 * k) for k, (x, z) in enumerate(((-8, 14.5), (8, 14.5), (-11.4, 6.15), (11.4, 6.15)))]
# Walls.
PLACES += [P(f"dining_window_{k + 1}", "rest_dining_window", x, SOUTH - 0.02, FLIP) for k, x in enumerate((-10, -6, -2, 2, 6, 10))]
PLACES += [P(f"dining_under_{k + 1}", "rest_dining_under", x, SOUTH, FLIP) for k, x in enumerate((-10, -6, -2, 2, 6, 10))]
PLACES += [P(f"dining_pier_{k + 1}", "rest_dining_pier", x, SOUTH, FLIP) for k, x in enumerate((-8, -4, 0, 4, 8))]
PLACES += [P("dining_pier_mirror", "rest_dining_mirror_90", 0, SOUTH - 0.02, FLIP)]
PLACES += [P(f"dining_dado_nw_{k + 1}", "rest_dado_200", -10.9 + 2 * k, NORTH) for k in range(4)] + [P("dining_dado_nw_5", "rest_dado_100", -3.4, NORTH), P("dining_dado_nw_6", "rest_dining_dado_60", -2.6, NORTH)]
PLACES += [P("dining_dado_ne_1", "rest_dining_dado_60", 2.6, NORTH)] + [P(f"dining_dado_ne_{k + 2}", "rest_dado_200", 3.9 + 2 * k, NORTH) for k in range(3)] + [P("dining_dado_ne_5", "rest_dado_100", 11.3, NORTH)]
PLACES += [P("dining_door_frame", "rest_door_frame", 10, 5.62)]
PLACES += [P("dining_dado_w1", "rest_dado_200", WEST, 6.6, 90), P("dining_dado_w2", "rest_dado_100", WEST, 8.1, 90), P("dining_dado_w3", "rest_dado_200", WEST, 13.75, 90),
           P("dining_dado_e1", "rest_dado_200", EAST, 6.6, -90), P("dining_dado_e2", "rest_dining_dado_150", EAST, 8.35, -90), P("dining_dado_e3", "rest_dado_200", EAST, 13.8, -90)]
PLACES += [P("dining_mirror_west", "rest_dining_mirror_180", -4.4, NORTH, 0), P("dining_mirror_east", "rest_dining_mirror_180", 4.4, NORTH, 0)]
SCONCES = [(-8.4, NORTH, 0), (-5.75, NORTH, 0), (-2.9, NORTH, 0), (3.0, NORTH, 0), (5.75, NORTH, 0), (8.4, NORTH, 0), (WEST, 13.7, 90), (EAST, 13.7, -90),
           (-8, SOUTH, FLIP), (-4, SOUTH, FLIP), (4, SOUTH, FLIP), (8, SOUTH, FLIP)]
PLACES += [P(f"dining_sconce_{k + 1}", "rest_sconce", x, z, yaw, 1.7) for k, (x, z, yaw) in enumerate(SCONCES)]

LIGHTS = [glow(f"dining_glass_{r}{k}", x, z, 3.25, 0.75, 5.5, "#ffe3b0") for r, z in (("a", 9.6), ("b", 12.4)) for k, x in enumerate((-6, -2, 2, 6))]
LIGHTS += [glow("dining_chandelier_west", -6, 10, 2.2, 0.8, 5), glow("dining_chandelier_east", 6, 10, 2.2, 0.8, 5), glow("dining_seven", 0, 12.8, 1.7, 0.7, 3.5)]
LIGHTS += [glow(f"dining_wall_{k}", x, z, 2.1, 0.6, 4) for k, (x, z) in enumerate(((-9.85, 6.05), (-4.3, 6.05), (4.4, 6.05), (8.4, 6.05), (-11.4, 13.6), (11.4, 13.8), (-4, 14.35), (4, 14.35), (-8, 14.35), (8, 14.35)))]
LIGHTS += [glow(f"dining_day_{k}", x, 14.6, 1.9, 0.5, 4, DAY) for k, x in enumerate((-10, -2, 2, 10))]


def look(name, x, z, yaw, pitch=0, y=1.67):
    return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


def using(name, node):
    return {"name": name, "at": [0, 1.67, 9], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True}


VIEWS = [look("entrance", 0, 5.2, 180, 4), look("west", 2.8, 9.0, 80, 2), look("east", -2.8, 12.2, -78, 4), look("glass", 0, 9.0, 180, 48), look("seven", 0.9, 11.9, 150, -20), look("corner", -8.6, 12.0, 128, -8),
         look("north", 0.6, 12.0, 20, 0), look("buffet", -9.6, 8.6, 60, -14), look("lectern", -2.45, 5.75, 155, -28), look("violin", 2.9, 8.3, -10, -20), look("banquette", 3.2, 11.8, -60, -10), look("window", -4.2, 11.9, 145, -4),
         using("laying", "DiningLaying"), using("folding", "DiningFolding")]
