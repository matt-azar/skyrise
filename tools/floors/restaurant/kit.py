"""What the rooms of the restaurant share when they are laid out: colors, light and the
curves of 1900.

  from kit import *      (which brings in all of tools/floor_kit.py too)
"""
from floor_kit import *

# Fixed to the world: walls, floors and big still things.
CARPET, MOSAIC, CEMENT = "rest_carpet", "rest_mosaic", "rest_cement" # Floors: dining rooms, public tile, kitchens.
PAPER, PLASTER, TILE, BRICK = "rest_paper", "rest_plaster", "rest_tile", "rest_brick" # Walls: guests, plain, kitchens, cellar.
CEILING, GLASS_ROOF = "rest_ceiling", "rest_glass" # The stained glass glows and repeats every 2 m from [0, 0].
WOOD, VELVET = "rest_wood", "rest_velvet"
# The same for things that are small, repeated or moving.
WOOD_, VELVET_, LINEN = "rest_wood_loose", "rest_velvet_loose", "rest_linen"
GILT, BRONZE, SILVER = "#b08a45 r0.34 m0.85", "#5d4a30 r0.45 m0.8", "#c9c8c2 r0.22 m0.95"
COPPER, ZINC, IRON, STEEL = "#b8663c r0.28 m0.85", "#8f9698 r0.36 m0.8", "#1e1f21 r0.55 m0.5", "#a9adae r0.3 m0.85"
CHINA, OPAL, GLASS = "#efeadd r0.22", "#ffe6b8 r0.4 g1.3", "#dcebe4 r0.05 a0.28"
PEACOCK, PLUM, INK, CREAM = "#14565c r0.5", "#4b2440 r0.6", "#1d1a18 r0.8", "#e4d8bb r0.7"
MIRROR = "#c9cfca r0.04 m1" # The room's reflection probe is what it shows.
LAMP, DAY, FIRE = "#ffd49a", "#93aede", "#ff9a4e" # Colors of light: lamps, windows at blue hour, flames.


_sizes = {}


def shaped(part, x=0, y=0, z=0, yaw=0, scale=1.0, file="rest_things"):
    """A part of the model from tools/assets/rest_things.py, or another file of single parts, merged with a prop's
    boxes. Its foot is at y."""
    if file not in _sizes:
        model = json.loads((R / f"art/models/{file}/{file}.gltf").read_text())
        spots = {n["name"]: model["accessors"][model["meshes"][n["mesh"]]["primitives"][0]["attributes"]["POSITION"]] for n in model["nodes"] if "mesh" in n}
        _sizes[file] = {name: [spot["max"][0] - spot["min"][0], spot["max"][1], spot["max"][2] - spot["min"][2]] for name, spot in spots.items()}
    made = {"shape": "model", "scene": f"res://art/models/{file}/{file}.gltf", "only": part, "size": [round(v * scale, 5) for v in _sizes[file][part]], "at": [rn(x), rn(y), rn(z)], "material": "none", "solid": False}
    return {**made, "turn": [0, yaw, 0]} if yaw else made


def glow(id, x, z, y=2.4, e=0.9, r=6.0, c=LAMP, rep=None):
    """The baked light of a lamp. Costs nothing while playing."""
    return Lt(id, x, z, y, (0.15, 0.15), e, r, c, panel=False, rep=rep)


def paper(id, x, z, yaw, y, text, **k):
    """Something to read: `text` is "<file>/<id>" in data/documents."""
    return P(id, "document", x, z, yaw, y, text=text, **k)


def bend(*points, steps=6):
    """A smooth path through 2D or 3D points, for tubes."""
    points = [points[0], *points, points[-1]]
    out = []
    for a, b_, c, d in zip(points, points[1:], points[2:], points[3:]):
        for i in range(steps):
            t = i / steps
            out.append([0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s_) * t * t + (3 * q - p - 3 * r + s_) * t ** 3) for p, q, r, s_ in zip(a, b_, c, d)])
    return out + [list(points[-2])]


def frame(w, h, mat=WOOD, depth=0.07, thick=0.045, leaves=True):
    """A nouveau frame round an opening w by h: stems that rise at the sides, cross in a low
    arch over it and curl. Its underside is at 0 and the opening's middle at x = 0."""
    parts, a = [], w / 2 + thick
    for i in (-1, 1):
        parts.append(tube(bend([i * (a + 0.05), 0, 0], [i * (a + 0.01), h * 0.18, 0], [i * a, h * 0.5, 0], [i * (a + 0.02), h * 0.82, 0], [i * (a * 0.8), h + 0.1, 0], [i * a * 0.35, h + 0.17, 0], [0, h + 0.14, 0]), thick, mat, sides=8))
        parts.append(tube(bend([i * (a + 0.03), h * 0.55, 0.02], [i * (a + 0.07), h * 0.75, 0.03], [i * (a + 0.02), h * 0.95, 0.03], [i * a * 0.7, h + 0.02, 0.03], [i * a * 0.55, h + 0.09, 0.03], [i * a * 0.66, h + 0.13, 0.03]), thick * 0.4, GILT, sides=6))
        parts.append(b(thick * 2.6, 0.16, depth * 1.6, i * (a + 0.04), 0, 0, mat, r=0.02))
        if leaves:
            parts.append(sph(0.035, 0.12, 0.02, i * (a + 0.05), h * 0.5, 0.03, GILT, sides=8))
    if leaves: # A lily over the middle.
        parts += [b(0.05, 0.15, 0.018, 0.045 * i, h + 0.13 - 0.012 * abs(i), 0.05, GILT, turn=[0, 0, -22 * i]) for i in (-2, -1, 0, 1, 2)]
    return parts


def turned_leg(foot, head, mat, thick=0.022):
    """A leg turned on a lathe, from [x, z] on the floor to [x, y, z] under the top."""
    (fx, fz), (hx, hy, hz) = foot, head
    shape = [(0, 0.55), (0.02, 0.8), (0.07, 0.62), (0.1, 0.86), (0.13, 0.66), (0.3, 0.98), (0.44, 1.1), (0.52, 0.7), (0.56, 1.05), (0.6, 0.72), (0.66, 1.0), (0.9, 0.95), (1.0, 0.7)]
    long = math.dist((fx, 0, fz), (hx, hy, hz))
    lean = [math.degrees(math.atan2(hz - fz, hy)), 0, -math.degrees(math.atan2(hx - fx, math.hypot(hy, hz - fz)))]
    out = lathe([[0, 0]] + [[thick * r, long * y] for y, r in shape] + [[0, long]], 0, 0, 0, mat, sides=10, turn=lean)
    # A part turns about the middle of its box.
    out["at"] = [rn((fx + hx) / 2), rn(hy / 2 - long / 2), rn((fz + hz) / 2)]
    return out


def turned_stool(high, r, wood, seat):
    """A round seat, dished and with a molded edge, on four turned legs with a ring of stretchers."""
    under = high - 0.04
    parts = [lathe([[0, 0], [r - 0.02, 0], [r, 0.008], [r + 0.004, 0.02], [r - 0.004, 0.026], [r, 0.034], [r - 0.012, 0.042], [r * 0.6, 0.038], [0, 0.034]], 0, under - 0.002, 0, seat, sides=24)]
    spots = []
    for a in (0.785, 2.356, 3.927, 5.498):
        head, foot = [r * 0.62 * math.cos(a), under, r * 0.62 * math.sin(a)], [r * 0.98 * math.cos(a), r * 0.98 * math.sin(a)]
        parts.append(turned_leg(foot, head, wood))
        spots.append([foot[0] + (head[0] - foot[0]) * 0.34, under * 0.34, foot[1] + (head[2] - foot[1]) * 0.34])
    for i, p in enumerate(spots):
        q = spots[(i + 1) % 4]
        up = 0.05 if i % 2 else 0.0
        parts.append(tube([[p[0], p[1] + up, p[2]], [(p[0] + q[0]) / 2, p[1] + up, (p[2] + q[2]) / 2], [q[0], q[1] + up, q[2]]], 0.009, wood, sides=6))
    return parts


def column(h, r=0.07, mat=GILT):
    """A slender iron column that opens into a lily under the ceiling."""
    stems = [tube(bend([0.03 * math.cos(t), h * 0.72, 0.03 * math.sin(t)], [0.07 * math.cos(t), h * 0.84, 0.07 * math.sin(t)], [0.2 * math.cos(t), h * 0.95, 0.2 * math.sin(t)], [0.34 * math.cos(t), h - 0.03, 0.34 * math.sin(t)]), 0.014, mat, sides=6) for t in (math.pi / 4 * k for k in range(8))]
    return [lathe([[0, 0], [r * 2.6, 0], [r * 2.7, 0.05], [r * 1.9, 0.09], [r * 1.5, 0.22], [r * 1.05, 0.4], [r * 0.85, h * 0.5], [r * 0.8, h * 0.72], [r * 1.3, h * 0.74], [r * 0.85, h * 0.77], [r * 1.2, h * 0.9], [r * 2.2, h - 0.04], [0, h - 0.04]], 0, 0, 0, mat, sides=16), *stems, hit(r * 3, h, r * 3, 0, 0, 0)]
