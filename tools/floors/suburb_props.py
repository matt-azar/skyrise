"""The props of Evening Acres and where they stand. Used by suburb.py."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TRIM, SHINGLE = "#f3f0e7 r0.5", "suburb_shingle"
PEN = "#2b2d33 r0.5"


def script(name, boxes=None, **k): return prop(boxes, script="suburb/" + name, **k)


def slab(w, h, d, x, y, z, mat, pitch=0.0, **k): return b(w, h, d, x, y, z, mat, turn=[pitch, 0, 0] if pitch else None, **k)


def gable(wide, deep, eaves, rise, siding, over=0.35, middle=0.0):
    """A roof whose ridge runs along x: two slopes, the filled ends, fascia and gutters."""
    half = deep / 2
    run = half + 0.42
    drop = rise * run / half
    long = math.hypot(run, drop)
    lean = math.degrees(math.atan2(drop, run))
    parts = []
    for side in (-1, 1):
        parts.append(slab(wide + 2 * over, 0.09, long, 0, eaves + rise - drop / 2 - 0.02, middle + side * run / 2, SHINGLE, side * lean))
        parts.append(b(wide + 2 * over, 0.17, 0.03, 0, eaves + rise - drop - 0.13, middle + side * (run + 0.01), TRIM))
        parts.append(b(wide + 2 * over, 0.075, 0.1, 0, eaves + rise - drop - 0.02, middle + side * (run + 0.07), "#e8e5dc r0.35 m0.2", r=0.03))
        parts.append(b(wide + 2 * over, 0.02, 0.44, 0, eaves + rise - drop - 0.12, middle + side * (half + 0.2), TRIM)) # Soffit.
        for end in (-1, 1):
            parts.append(b(0.035, 0.17, long, end * (wide / 2 + over), eaves + rise - drop / 2 - 0.12, middle + side * run / 2, TRIM, turn=[side * lean, 0, 0]))
        parts.append(prism([[-half, 0], [half, 0], [0, rise]], 0.08, side * (wide / 2 + 0.04), eaves - 0.05, middle, siding, turn=[0, 90, 0]))
    parts.append(b(wide + 2 * over, 0.05, 0.22, 0, eaves + rise + 0.005, middle, SHINGLE))
    return parts


def frame(x, sill, w, h, z=0.0, shutters=None, bars=(2, 2)):
    """Trim round a window that faces +z, with bars across the glass."""
    t, parts = 0.09, []
    parts += [b(t, h + 2 * t, 0.04, x + side * (w / 2 + t / 2), sill - t, z + 0.02, TRIM) for side in (-1, 1)]
    parts += [b(w + 2 * t + 0.06, t + 0.02, 0.06, x, sill + h, z + 0.03, TRIM), b(w + 2 * t + 0.08, 0.05, 0.1, x, sill - 0.06, z + 0.05, TRIM)]
    parts += [b(0.022, h, 0.03, x + w * (i / bars[0] - 0.5), sill, z + 0.0, TRIM) for i in range(1, bars[0])]
    parts += [b(w, 0.022 if i * 2 != bars[1] else 0.045, 0.03, x, sill + h * i / bars[1] - 0.01, z + 0.0, TRIM) for i in range(1, bars[1])]
    if shutters:
        for side in (-1, 1):
            at = x + side * (w / 2 + t + 0.2)
            parts.append(b(0.34, h + 0.12, 0.03, at, sill - 0.06, z + 0.015, shutters))
            parts += [b(0.27, 0.02, 0.02, at, sill + 0.02 + k * (h - 0.05) / 9, z + 0.033, shutters, turn=[28, 0, 0]) for k in range(10)]
    return parts


def corner(x, tall, z=0.0): return b(0.13, tall, 0.13, x, 0, z - 0.045, TRIM)


SHUTTERS = {"butter": "#4d6a5c r0.55", "mint": "#59463f r0.55", "blue": "#f3f0e7 r0.5", "pink": "#4a5670 r0.55"}


def house_shell(siding, back=True):
    """What the siding walls lack: roof, trim, shutters and stoop. x runs along the front, which faces +z."""
    mat, wood = "suburb_siding_" + siding, SHUTTERS[siding]
    parts = gable(9.8, 8.4, 5.55, 1.75, mat, 0.32, -4.2)
    parts += [corner(-4.9, 5.55), corner(4.9, 5.55), b(9.9, 0.2, 0.05, 0, 2.86, 0.095, TRIM), b(9.9, 0.16, 0.05, 0, 5.38, 0.095, TRIM), b(9.86, 0.14, 0.03, 0, 0, 0.09, "suburb_concrete")]
    for x in (3.0, -3.0): parts += frame(x, 0.7, 1.2, 1.4, 0.08, wood)
    for x in (3.0, 0.0, -3.0): parts += frame(x, 3.7, 1.2, 1.3, 0.08, wood)
    # The stoop: two posts holding up very little.
    parts += [b(1.9, 0.02, 1.25, 0.5, 0.0, 0.7, "suburb_concrete"), b(2.1, 0.16, 1.35, 0.5, 2.42, 0.68, TRIM), prism([[-1.12, 0], [1.12, 0], [0, 0.42]], 1.4, 0.5, 2.58, 0.68, SHINGLE)]
    parts += [prism([[-0.95, 0], [0.95, 0], [0, 0.32]], 0.03, 0.5, 2.6, 1.39, TRIM)]
    for side in (-1, 1):
        x = 0.5 + side * 0.85
        parts += [s(0.13, 2.42, 0.13, x, 0, 1.22, TRIM), b(0.19, 0.1, 0.19, x, 0, 1.22, TRIM), b(0.19, 0.08, 0.19, x, 2.34, 1.22, TRIM), b(0.09, 2.25, 0.03, 0.5 + side * 0.545, 0, 0.095, TRIM)]
    parts += [b(1.2, 0.1, 0.05, 0.5, 2.16, 0.1, TRIM)]
    if back: # The end that faces the yards: its windows and the kitchen door.
        def end(q): # Turned to face +x at x = 4.9.
            q = dict(q); (w, h, d), (x, y, z) = q["size"], q["at"]
            q["turn"] = [q.get("turn", [0, 0, 0])[0] * 0, 90, 0]
            if "turn" in q and q["turn"][0] == 0 and d == 0.02 and h == 0.02: return None
            q["at"] = [rn(4.9 + z), y, rn(-x)]
            return q
        for x, sill, h in ((2.2, 0.75, 1.35), (6.3, 3.7, 1.3)):
            parts += [q for q in map(end, frame(x, sill, 1.2, h, 0.08)) if q]
        parts += [corner(4.9, 5.55, -8.4), b(0.05, 0.2, 8.5, 4.995, 2.86, -4.2, TRIM), b(0.05, 0.16, 8.5, 4.995, 5.38, -4.2, TRIM)]
        parts += [b(0.05, 2.2, 0.09, 5.0, 0, -6.3 + side * 0.52, TRIM) for side in (-1, 1)] + [b(0.05, 0.1, 1.2, 5.0, 2.12, -6.3, TRIM), b(1.0, 0.02, 1.2, 5.45, 0, -6.3, "suburb_concrete")]
    return parts


def four_shell():
    """The house over the elevator. The origin is under its front door, facing south; z = 0 is the plan's z = 0."""
    mat = "suburb_siding_blue"
    parts = gable(9.2, 7.5, 5.55, 1.6, mat, 0.32, -0.85)
    parts = [{**q, "at": [rn(q["at"][0] + 2.6), q["at"][1], q["at"][2]]} for q in parts]
    parts += [corner(-2.0, 5.55, 2.98), corner(7.2, 5.55, 2.98)]
    parts = [q if q["size"] != [0.13, 5.55, 0.13] else {**q, "size": [0.13, 2.55, 0.13], "at": [q["at"][0], 3.0, q["at"][2]]} for q in parts]
    parts += [b(9.3, 0.3, 0.12, 2.6, 2.6, 2.92, TRIM), b(9.3, 0.18, 0.05, 2.6, 2.88, 3.0, TRIM), b(9.3, 0.16, 0.05, 2.6, 5.38, 3.0, TRIM)]
    for i in range(6): parts += frame(-1.0 + i * 1.44, 3.7, 1.1, 1.3, 2.98, None, (2, 2))
    for x in (-1.92, 1.92, 4.55, 7.12): # The porch posts.
        parts += [s(0.13, 2.6, 0.13, x, 0, 2.82, TRIM), b(0.2, 0.14, 0.2, x, 0, 2.82, TRIM), b(0.2, 0.09, 0.2, x, 2.51, 2.82, TRIM)]
        for side in (-1, 1): parts.append(prism([[0, 0], [side * 0.3, 0.3], [0, 0.3]] if side > 0 else [[-0.3, 0.3], [0, 0], [0, 0.3]], 0.04, x + side * 0.06, 2.3, 2.82, TRIM))
    parts += frame(2.2, 0.8, 0.9, 1.3, 1.4)
    parts += [b(0.09, 2.2, 0.03, 4.0 + side * 0.53, 0, 1.41, TRIM) for side in (-1, 1)] + [b(1.15, 0.1, 0.04, 4.0, 2.1, 1.415, TRIM)]
    # Around the elevator, the house pretends to have a front door.
    parts += [b(0.14, 2.42, 0.05, side * 0.8, 0, 1.42, TRIM) for side in (-1, 1)] + [b(1.94, 0.13, 0.07, 0, 2.42, 1.43, TRIM), prism([[-0.97, 0], [0.97, 0], [0, 0]], 0.02, 0, 2.5, 1.43, TRIM)]
    return parts


def garage_shell():
    """x = 0 is the middle of the garage, z = 0 its front."""
    parts = gable(5.0, 5.9, 2.85, 1.35, "suburb_siding_blue", 0.25, -2.95)
    parts += [corner(-2.5, 2.9), b(5.2, 0.16, 0.05, 0, 2.72, 0.095, TRIM), b(5.1, 0.12, 0.03, 0, 0, 0.09, "suburb_concrete")]
    parts += [b(0.12, 2.3, 0.05, side * 1.41, 0, 0.1, TRIM) for side in (-1, 1)] + [b(2.94, 0.12, 0.05, 0, 2.2, 0.1, TRIM)]
    parts = [q for q in parts if not (q["material"] == "suburb_concrete" and q["size"][1] == 0.12)]
    return parts


def fence(wide, height=0.95, gap=0.115, mat=TRIM):
    """Pickets with pointed tops, facing +z."""
    n = int(wide / gap)
    parts = [prism([[-0.036, 0], [0.036, 0], [0.036, height - 0.05], [0, height], [-0.036, height - 0.05]], 0.018, (i + 0.5) * wide / n - wide / 2, 0.05, 0.03, mat) for i in range(n)]
    parts += [b(wide, 0.06, 0.035, 0, y, 0, mat) for y in (0.25, height - 0.24)] + [b(0.08, height + 0.1, 0.08, side * (wide / 2 - 0.04), 0, 0, mat) for side in (-1, 1)]
    return parts + [hit(wide, height + 0.2, 0.08, 0, 0, 0)]


def boards(wide, height=1.75):
    n = int(wide / 0.145)
    tones = ["#a98a63 r0.9", "#9c7e59 r0.9", "#b2946c r0.9"]
    parts = [b(0.138, height - 0.02 * (i * 7 % 3), 0.02, (i + 0.5) * wide / n - wide / 2, 0.02, 0.03, tones[i * 5 % 3]) for i in range(n)]
    return parts + [b(wide, 0.08, 0.04, 0, y, 0, tones[1]) for y in (0.3, height - 0.35)] + [hit(wide, height, 0.08, 0, 0, 0)]


def panel(wide, high, holes, z, thick, mat):
    """A flat wall facing +z with openings, as boxes. Each hole is [left, right, bottom, top]."""
    xs = sorted({-wide / 2, wide / 2, *[q for h in holes for q in h[:2]]})
    parts = []
    for left, right in zip(xs, xs[1:]):
        low = 0
        for h in sorted([h for h in holes if h[0] <= left and h[1] >= right], key=lambda h: h[2]):
            if h[2] > low: parts.append(b(right - left, h[2] - low, thick, (left + right) / 2, low, z, mat))
            low = h[3]
        if high > low: parts.append(b(right - left, high - low, thick, (left + right) / 2, low, z, mat))
    return parts


def bar(a, c, w, d, mat):
    """A straight timber between two points in the plane of z, as a box."""
    (x1, y1, z1), (x2, y2, z2) = a, c
    long = math.dist(a, c)
    if abs(x1 - x2) < 0.001: turn = [math.degrees(math.atan2(z2 - z1, y2 - y1)), 0, 0]
    else: turn = [0, 0, math.degrees(math.atan2(x1 - x2, y2 - y1))]
    return b(w, long, d, (x1 + x2) / 2, (y1 + y2) / 2 - long / 2, (z1 + z2) / 2, mat, turn=turn)


STUD, PINK = "suburb_stud", "suburb_siding_pink"
FRONT_HOLES = [[2.4, 3.6, 0.7, 2.1], [-3.6, -2.4, 0.7, 2.1], [0.025, 0.975, 0, 2.1], [2.4, 3.6, 3.7, 5.0], [-0.6, 0.6, 3.7, 5.0], [-3.6, -2.4, 3.7, 5.0]]


def false_front():
    """Number 10: the front of the same house, a hand's width deep, with props behind."""
    parts = panel(9.8, 5.55, FRONT_HOLES, 0.04, 0.08, PINK) + panel(9.8, 5.55, FRONT_HOLES, -0.015, 0.03, "suburb_ply")
    shell = [q for q in house_shell("pink", False) if q["at"][2] > -0.75 and not (q["size"][2] > 3 and q["material"] in (SHINGLE, TRIM))]
    parts += [q for q in shell if q.get("shape") != "prism" or q["material"] != PINK]
    for q in parts: q.pop("solid", None)
    parts += [slab(10.44, 0.09, 1.0, 0, 5.88, 0.03, SHINGLE, 22.6), b(10.44, 0.17, 0.03, 0, 5.3, 0.46, TRIM)]
    for x in (-4.6, -2.0, 1.4, 4.6): # Studs, and the braces that keep it up.
        parts += [b(0.05, 5.5, 0.09, x, 0, -0.075, STUD), bar((x + 0.06, 3.9, -0.1), (x + 0.06, 0.05, -2.3), 0.045, 0.09, STUD), b(0.045, 0.09, 2.3, x + 0.06, 0.02, -1.2, STUD)]
        parts += [b(0.5, 0.13, 0.3, x + 0.06, 0.02 + 0.12 * k, -2.25, "#a39a80 r0.95", r=0.05) for k in range(2)]
    for y in (0.35, 2.75, 5.3): parts.append(b(9.7, 0.09, 0.05, 0, y, -0.14, STUD) if y > 1 else b(3.0, 0.09, 0.05, -2.6, y, -0.14, STUD))
    parts += [hit(4.9, 5.5, 0.2, -2.43, 0, 0), hit(3.92, 5.5, 0.2, 2.94, 0, 0), hit(1.0, 3.3, 0.2, 0.5, 2.1, 0)]
    parts += [hit(0.12, 1.6, 2.3, x + 0.06, 0, -1.2) for x in (-4.6, -2.0, 1.4, 4.6)]
    return parts


def bones():
    """The Hollis again, as studs. The front faces +z, as house_shell has it."""
    parts = []
    def run(a, c, gaps=(), y=0.0, tall=2.55, solid=True):
        (x1, z1), (x2, z2) = a, c
        n = math.dist(a, c)
        along = abs(x2 - x1) > abs(z2 - z1)
        def at(t): return x1 + (x2 - x1) * t / n, z1 + (z2 - z1) * t / n
        marks = [i * 0.6 for i in range(int(n / 0.6) + 1)] + [n]
        for t in marks:
            if any(lo < t < hi for lo, hi in gaps): continue
            x, z = at(t); parts.append(b(0.045 if along else 0.09, tall, 0.09 if along else 0.045, x, y, z, STUD))
        for lo, hi in gaps:
            for t in (lo, hi): x, z = at(t); parts.append(b(0.045 if along else 0.09, tall, 0.09 if along else 0.045, x, y, z, STUD))
            x, z = at((lo + hi) / 2); parts.append(b(hi - lo if along else 0.09, 0.14, 0.09 if along else hi - lo, x, y + 2.12, z, STUD))
        edges = [0, *[q for g in gaps for q in g], n]
        for lo, hi in zip(edges[::2], edges[1::2]):
            x, z = at((lo + hi) / 2); w = hi - lo
            if w < 0.05: continue
            parts.append(b(w if along else 0.09, 0.045, 0.09 if along else w, x, y, z, STUD))
            if solid and y == 0: parts.append(hit(w if along else 0.1, 2.6, 0.1 if along else w, x, 0, z))
        x, z = at(n / 2)
        parts.append(b(n if along else 0.09, 0.07, 0.09 if along else n, x, y + tall, z, STUD))
    W, D = 4.9, -8.4
    run((-W, 0), (W, 0), [(5.0, 6.0)]); run((-W, D), (W, D)); run((-W, 0), (-W, D)); run((W, 0), (W, D), [(5.8, 6.8)])
    run((1.15, 0), (1.15, D), [(1.0, 2.3), (6.4, 7.4)]); run((-1.15, 0), (-1.15, D), [(0.25, 1.2), (6.9, 7.7)])
    run((1.15, -4.3), (W, -4.3), [(1.0, 2.5)]); run((-W, -4.3), (-1.15, -4.3))
    for i in range(17): parts.append(b(0.045, 0.2, 8.4, -W + i * W / 8, 2.63, D / 2, STUD) if i not in (6, 7) else b(0.045, 0.2, 3.4, -W + i * W / 8, 2.63, -1.7, STUD))
    for a, c in (((-W, 0), (W, 0)), ((W, 0), (W, D)), ((-W, 0), (-W, D))): run(a, c, y=2.86, tall=2.4, solid=False)
    return parts


WHITE, OAK, FABRIC = "#f0ece0 r0.45", "suburb_oak", "#7d8f6b r0.95"


def legs(w, d, tall, mat, t=0.045): return [b(t, tall, t, x * (w / 2 - t), 0, z * (d / 2 - t), mat, r=0.01) for x in (-1, 1) for z in (-1, 1)]
def carcass(w, h, d, mat=WHITE, y=0.0, back=True):
    """An open box that a door or drawers close. Its front is at +z."""
    return [b(0.02, h, d, side * (w / 2 - 0.01), y, 0, mat) for side in (-1, 1)] + [b(w, 0.02, d, 0, y, 0, mat), b(w, 0.02, d, 0, y + h - 0.02, 0, mat), b(w, h, 0.012, 0, y, -d / 2 + 0.006, mat)] + [hit(w, h, d, 0, y, 0)]


def chest(w, h, d, rows, holds, mat=WHITE, columns=1, foot=0.08, script_name="drawers"):
    face_h, face_w = (h - foot - 0.06) / rows, (w - 0.05) / columns
    faces = [[rn(face_w - 0.015), rn(face_h - 0.015), rn((c - (columns - 1) / 2) * face_w), rn(foot + 0.02 + face_h * (r + 0.5)), rn(d / 2 - 0.01)] for r in range(rows) for c in range(columns)]
    boxes = [b(0.02, h - foot, d - 0.02, side * (w / 2 - 0.01), foot, -0.01, mat) for side in (-1, 1)] + [b(w + 0.03, 0.025, d + 0.03, 0, h - 0.025, 0, mat, r=0.006), b(w, h - foot - 0.02, 0.012, 0, foot, -d / 2 + 0.006, mat), b(w, 0.02, d - 0.02, 0, foot, -0.01, mat), hit(w, h, d, 0, 0, 0)]
    if foot: boxes += legs(w, d, foot, mat)
    return prop(boxes, script="suburb/" + script_name), dict(faces=faces, deep=rn(d - 0.06), holds=holds, **({} if mat == WHITE else {"material": mat if mat.startswith("#") else "#8a6440 r0.5"}))


CHESTS = {
    "dresser": chest(1.0, 0.86, 0.45, 3, ["cloth"] * 6, columns=2), "nightstand": chest(0.42, 0.55, 0.38, 2, ["paper", ""]), "console": chest(0.9, 0.78, 0.28, 1, ["keys", "paper"], "wood", 2, 0.55),
    "sideboard": chest(1.4, 0.82, 0.42, 2, ["cloth", "cloth", "forks", "forks"], "wood", 2, 0.12), "files": chest(0.45, 1.1, 0.5, 3, ["paper"] * 3, "#7f8a80 r0.4 m0.4", foot=0.02),
}


def cushions(w, seats, mat):
    """A sofa or an armchair with its back at -z."""
    arm = 0.16
    parts = [b(w, 0.3, 0.8, 0, 0.09, 0, mat, r=0.05), b(w, 0.52, 0.2, 0, 0.34, -0.32, mat, r=0.08), hit(w, 0.42, 0.8, 0, 0, 0), hit(w, 0.8, 0.2, 0, 0, -0.32)]
    parts += [b(arm, 0.32, 0.78, side * (w / 2 - arm / 2), 0.28, 0, mat, r=0.06) for side in (-1, 1)] + legs(w - 0.1, 0.7, 0.1, "wood")
    each = (w - 2 * arm) / seats
    parts += [b(each - 0.015, 0.14, 0.62, (i - (seats - 1) / 2) * each, 0.35, 0.07, mat, r=0.05) for i in range(seats)] + [b(each - 0.02, 0.36, 0.14, (i - (seats - 1) / 2) * each, 0.46, -0.18, mat, r=0.06, turn=[-10, 0, 0]) for i in range(seats)]
    return prop(parts, seats=[{"at": [rn((i - (seats - 1) / 2) * each), 0.49, 0.1], "size": [rn(each), 0.95, 0.75]} for i in range(seats)])


def dining_chair():
    parts = legs(0.42, 0.42, 0.44, OAK, 0.035) + [b(0.42, 0.035, 0.42, 0, 0.42, 0, OAK, r=0.012), hit(0.42, 0.9, 0.42, 0, 0, 0)]
    parts += [b(0.035, 0.48, 0.03, side * 0.175, 0.45, -0.19, OAK, turn=[-6, 0, 0]) for side in (-1, 1)] + [b(0.4, 0.07, 0.025, 0, y, -0.2 - (y - 0.6) * 0.1, OAK, r=0.008) for y in (0.62, 0.74, 0.86)]
    return prop(parts, seats=[{"at": [0, 0.455, 0.02], "size": [0.46, 0.95, 0.5]}])


def kitchen():
    """The still parts of the counter. kitchen.gd puts the rest on it."""
    lo, hi, d = -1.2, 1.08, 0.6
    parts = [b(hi - lo, 0.04, 0.63, (lo + hi) / 2, 0.88, 0.0, "#d9c8a4 r0.35")] if False else []
    # The counter goes round the sink, which is at x = -0.38.
    for left, right in ((lo, -0.6), (-0.16, hi)): parts.append(b(right - left, 0.04, 0.63, (left + right) / 2, 0.88, 0.0, "#d9c8a4 r0.35"))
    parts += [b(0.44, 0.04, 0.14, -0.38, 0.88, z, "#d9c8a4 r0.35") for z in (-0.245, 0.245)]
    parts += [b(0.44, 0.012, 0.35, -0.38, 0.72, 0, "chrome")] + [b(0.44, 0.19, 0.012, -0.38, 0.72, z, "chrome") for z in (-0.17, 0.17)] + [b(0.012, 0.19, 0.35, -0.38 + x, 0.72, 0, "chrome") for x in (-0.22, 0.22)]
    parts += [b(hi - lo, 0.42, 0.012, (lo + hi) / 2, 0.92, -0.294, "suburb_tile")]
    parts += [b(0.02, 0.88, d, x, 0, 0, WHITE) for x in (lo + 0.01, -0.62, 0.0, 0.62, hi - 0.01)] + [b(hi - lo, 0.02, d, (lo + hi) / 2, 0.08, 0, WHITE), b(hi - lo, 0.08, d - 0.08, (lo + hi) / 2, 0, -0.03, "#4a4640 r0.7")]
    parts += [b(0.6, 0.12, 0.02, 0.31, 0.76, 0.3, "#e6e0d0 r0.3"), b(0.62, 0.02, 0.62, 0.31, 0.91, 0.0, "#e6e0d0 r0.3"), b(0.56, 0.5, 0.012, 0.31, 0.16, -0.25, "#2a2826 r0.6"), b(0.54, 0.008, 0.5, 0.31, 0.42, 0, "chrome")]
    parts += [hit(hi - lo, 0.92, 0.6, (lo + hi) / 2, 0, 0), hit(0.62, 1.78, 0.66, 1.42, 0, 0)]
    # The fridge, open at the front, with shelves and milk.
    f = "#e3ecdf r0.3"
    parts += [b(0.025, 1.74, 0.6, 1.42 + side * 0.298, 0.04, 0, f, r=0.01) for side in (-1, 1)] + [b(0.62, 0.05, 0.6, 1.42, y, 0, f, r=0.02) for y in (0.04, 1.73)] + [b(0.6, 1.7, 0.02, 1.42, 0.06, -0.29, f)]
    parts += [b(0.56, 0.01, 0.5, 1.42, y, -0.02, "#c9d2d2 r0.2") for y in (0.45, 0.85, 1.25)]
    parts += [b(0.09, 0.2, 0.09, 1.25 + 0.12 * i, 0.86, 0.05, "#f4f2ea r0.4") for i in range(3)] + [cyl(0.08, 0.1, 1.56, 1.26, 0, "#b5382c r0.4"), b(0.2, 0.06, 0.14, 1.36, 1.26, 0, "#e9d27a r0.6", r=0.01), b(0.3, 0.07, 0.2, 1.42, 0.46, 0, "#efe8d6 r0.8", r=0.02)]
    # Cupboards over the stove.
    parts += [q for q in carcass(0.9, 0.62, 0.3, WHITE, 1.62) if q["material"] != "none"][0:0]
    return parts


def cup_shelf(w, h, d, rows=(0.5,)):
    """A cupboard with cups and plates in it."""
    parts = carcass(w, h, d)
    for k in rows:
        parts.append(b(w - 0.04, 0.012, d - 0.03, 0, h * k, 0, WHITE))
        parts += [cyl(0.07, 0.08, (i - 1.5) * (w - 0.12) / 4, h * k + 0.012, 0, "#f4f1e6 r0.3") for i in range(4)]
    return parts + [cyl(0.2, 0.012 * 3, (w * 0.2), 0.02, 0, "#f4f1e6 r0.3")]


def shut(w, h, d, title="cupboard", mat=WHITE, right=False, y=0.0):
    """What a hinged door over a carcass needs set."""
    return dict(door=[rn(w), rn(h), 0.022], at=[0, rn(y + h / 2), rn(d / 2 + 0.01)], material=mat, title=title, right=right)


HOUSE_PICTURE = [b(0.66, 0.5, 0.025, 0, 0, 0.0125, "wood", r=0.004), b(0.58, 0.42, 0.004, 0, 0.04, 0.026, "#e9b9a4 r0.7"), b(0.58, 0.13, 0.005, 0, 0.04, 0.0265, "#6aa84a r0.8"), b(0.26, 0.15, 0.006, 0.06, 0.13, 0.027, "#f0dfa8 r0.7"),
    prism([[-0.16, 0], [0.16, 0], [0, 0.08]], 0.007, 0.06, 0.28, 0.0275, "#6d6a72 r0.8"), b(0.03, 0.04, 0.008, 0.12, 0.2, 0.028, "#ffd27a r0.6"), b(0.03, 0.04, 0.008, 0.0, 0.2, 0.028, "#4a5058 r0.4"), b(0.035, 0.07, 0.008, 0.06, 0.13, 0.028, "#8c2f2b r0.6"), b(0.05, 0.07, 0.005, 0.06, 0.04, 0.028, "#c9c4b8 r0.8")]


def desk(w, d):
    return prop([b(w, 0.035, d, 0, 0.72, 0, "wood", r=0.008), *legs(w, d, 0.72, "wood"), b(w - 0.1, 0.12, 0.02, 0, 0.6, -d / 2 + 0.05, "wood"), hit(w, 0.75, d, 0, 0, 0)])


def for_sale():
    return [b(0.09, 1.75, 0.09, -0.42, 0, 0, TRIM), b(1.0, 0.07, 0.07, 0.03, 1.55, 0, TRIM), b(0.66, 0.46, 0.025, 0.06, 1.0, 0, "#f4f1e6 r0.5"), b(0.7, 0.025, 0.03, 0.06, 1.46, 0, "#8c2f2b r0.5"), b(0.7, 0.025, 0.03, 0.06, 0.975, 0, "#8c2f2b r0.5")] + [b(0.01, 0.1, 0.01, x, 1.47, 0, "chrome") for x in (-0.2, 0.32)] + [b(0.24, 0.08, 0.32, -0.42, 1.0, 0.18, "#8c2f2b r0.5"), hit(0.12, 1.75, 0.12, -0.42, 0, 0)]


def workbench():
    parts = [b(1.8, 0.05, 0.6, 0, 0.84, 0, "wood"), *legs(1.8, 0.6, 0.84, STUD, 0.08), b(1.6, 0.03, 0.5, 0, 0.2, 0, "suburb_ply"), hit(1.8, 0.89, 0.6, 0, 0, 0)]
    parts += [b(1.2, 0.012, 0.012, 0, 1.0, -0.3, STUD)][0:0]
    parts += [b(0.16, 0.14, 0.16, -0.7 + 0.2 * i, 0.23, 0, ["#a9c0d9 r0.4", "#f0dfa8 r0.4", "#a3cdb4 r0.4", "#e8b8b4 r0.4"][i]) for i in range(4)] # House paint.
    parts += [b(0.13, 0.12, 0.2, 0.72, 0.89, 0.12, "#5d6a63 r0.4 m0.5", r=0.01), b(0.13, 0.12, 0.05, 0.72, 0.89, 0.27, "#5d6a63 r0.4 m0.5", r=0.01), cyl(0.02, 0.2, 0.72, 0.86, 0.36, "chrome", turn=[90, 0, 0])] # Vise.
    return parts


SEAT_RED = "#a8503c r0.95"
wprops("suburb", {
    "suburb_town": script("town"), "suburb_sky": script("sky"), "suburb_light": script("light"), "suburb_curtain": script("curtain"),
    "suburb_tree": script("tree", [hit(0.24, 2.0, 0.24, 0, 0, 0)]), "suburb_hedge": script("tree", [hit(2.4, 0.8, 0.6, 0, 0, 0)]),
    "suburb_shrub": script("tree"),
    "suburb_house_butter": prop(house_shell("butter")), "suburb_house_mint": prop(house_shell("mint")),
    "suburb_house_four": prop(four_shell()), "suburb_garage_shell": prop(garage_shell()),
    "suburb_fence": prop(fence(2.4)), "suburb_boards": prop(boards(2.4)), "suburb_front": prop(false_front()), "suburb_bones": prop(bones()),
    "suburb_mailbox": script("mailbox", [b(0.09, 0.94, 0.09, 0, 0, -0.05, TRIM), b(0.13, 0.04, 0.4, 0, 0.9, 0.0, TRIM), b(0.2, 0.012, 0.45, 0, 0.94, 0.01, "#e9e6dd r0.35")] + [b(0.008, 0.12, 0.45, side * 0.095, 0.94, 0.01, "#e9e6dd r0.35") for side in (-1, 1)]
        + [b(0.045, 0.007, 0.45, math.cos(math.pi * (i + 0.5) / 7) * 0.096, 1.05 + math.sin(math.pi * (i + 0.5) / 7) * 0.083, 0.01, "#e9e6dd r0.35", turn=[0, 0, math.degrees(math.pi * (i + 0.5) / 7) - 90]) for i in range(7)] + [b(0.18, 0.15, 0.008, 0, 0.95, -0.21, "#e9e6dd r0.35"), hit(0.16, 1.15, 0.4, 0, 0, 0)]),
    "suburb_lantern": script("lantern"), "suburb_street_lamp": script("lantern", [hit(0.16, 3.0, 0.16, 0, 0, 0)]),
    "suburb_swings": script("swings", [hit(0.1, 2.1, 0.1, x, 0, z) for x in (-1.5, 1.5) for z in (-0.75, 0.75)]),
    "suburb_sprinkler": script("sprinkler"), "suburb_laundry": script("laundry", [hit(0.08, 2.0, 0.08, 0, 0, 0)]), "suburb_dog": script("dog", [hit(0.8, 0.85, 0.95, 0, 0, 0)]),
    "suburb_tricycle": script("tricycle", [hit(0.4, 0.4, 0.55, 0, 0, 0)]),
    "suburb_lemonade": script("lemonade", [b(1.3, 0.03, 0.5, 0, 0.75, 0, "#f4f1e6 r0.6"), b(1.24, 0.68, 0.02, 0, 0.06, 0.23, "#f3e3a0 r0.7"), *legs(1.3, 0.48, 0.75, STUD), b(1.36, 0.3, 0.02, 0, 1.28, 0.3, "#f3e3a0 r0.7"), b(0.035, 1.6, 0.035, -0.62, 0, 0.27, STUD), b(0.035, 1.6, 0.035, 0.62, 0, 0.27, STUD), hit(1.3, 0.78, 0.5, 0, 0, 0)]),
    "suburb_mower": script("mower", [hit(0.55, 0.45, 0.62, 0, 0, 0)]), "suburb_garage_door": script("garage_door"), "suburb_sky_desk": script("sky_desk"), "suburb_trolley": script("trolley"),
    "suburb_tv": script("television", [hit(0.8, 1.0, 0.44, 0, 0, 0)]), "suburb_phone": script("phone"), "suburb_kitchen": script("kitchen", kitchen()),
    "suburb_dinner": script("dinner", [b(0.95, 0.04, 1.7, 0, 0.705, 0, OAK, r=0.012), *legs(0.9, 1.6, 0.7, OAK, 0.06), hit(0.95, 0.74, 1.7, 0, 0, 0)]),
    "suburb_bed": script("bed"), "suburb_moving_box": script("moving_box"), "suburb_height_marks": script("height_marks"), "suburb_blind": script("blind"), "suburb_blank_door": script("blank_door"),
    "suburb_radio": script("radio"), "suburb_tape": script("tape"), "suburb_model": script("model"), "suburb_paint": script("paint"), "suburb_bath": script("bath"), "suburb_chimes": script("chimes"),
    "suburb_label": script("label"), "suburb_tap": prop([], script="tap"),
    **{"suburb_" + k: v[0] for k, v in CHESTS.items()},
    "suburb_sofa": cushions(1.9, 3, FABRIC), "suburb_armchair": cushions(0.86, 1, SEAT_RED), "suburb_chair": dining_chair(),
    "suburb_coffee_table": prop([b(1.05, 0.035, 0.5, 0, 0.36, 0, "wood", r=0.012), *legs(1.0, 0.46, 0.36, "wood"), b(0.9, 0.02, 0.4, 0, 0.14, 0, "wood"), hit(1.05, 0.4, 0.5, 0, 0, 0)]),
    "suburb_rug": prop([b(2.2, 0.012, 1.5, 0, 0.002, 0, "#b0705c r0.98"), b(2.04, 0.013, 1.34, 0, 0.002, 0, "#e3d5b8 r0.98"), b(1.8, 0.014, 1.1, 0, 0.002, 0, "#7d8f8b r0.98"), b(1.2, 0.015, 0.6, 0, 0.002, 0, "#e3d5b8 r0.98")]),
    "suburb_picture": prop(HOUSE_PICTURE), "suburb_table": desk(1.3, 0.75), "suburb_desk": desk(1.0, 0.5),
    "suburb_toilet": prop([{"size": [0.4, 0.4, 0.4], "at": [0, 0, 0.14], "material": "#f0eee8 r0.15", "solid": False, "shape": "lathe", "points": [[0, 0], [0.11, 0], [0.1, 0.12], [0.13, 0.25], [0.19, 0.36], [0.2, 0.4], [0.15, 0.4], [0.12, 0.28], [0.05, 0.2], [0, 0.19]]}, {"size": [0.4, 0.34, 0.17], "at": [0, 0.4, -0.2], "material": "#f0eee8 r0.15", "radius": 0.02, "solid": False}, {"size": [0.42, 0.03, 0.19], "at": [0, 0.74, -0.2], "material": "#f0eee8 r0.15", "radius": 0.01, "solid": False}, {"size": [0.05, 0.012, 0.05], "at": [0, 0.77, -0.2], "material": "chrome", "solid": False, "shape": "cylinder"}, {"size": [0.2, 0.38, 0.25], "at": [0, 0, -0.12], "material": "#f0eee8 r0.15", "radius": 0.03, "solid": False}, {"size": [0.4, 0.4, 0.7], "at": [0, 0, 0], "material": "none"}, {"size": [0.1, 0.1, 0.1], "at": [0.45, 0.6, 0.1], "material": "#f4f2ec", "turn": [0, 0, 90], "solid": False, "shape": "cylinder"}], script="toilet", seats=[{"at": [0, 0.42, 0.14], "size": [0.42, 0.45, 0.45]}]),
    "suburb_basin": prop([b(0.62, 0.05, 0.46, 0, 0.8, 0, "#f4f2ec r0.15", r=0.015)][0:0] + [b(0.62, 0.1, 0.07, 0, 0.76, z, "#f4f2ec r0.15", r=0.012) for z in (-0.19, 0.19)] + [b(0.1, 0.1, 0.44, x, 0.76, 0, "#f4f2ec r0.15", r=0.012) for x in (-0.26, 0.26)] + [b(0.46, 0.02, 0.34, 0, 0.74, 0, "#e6e4dc r0.2"), lathe([[0, 0], [0.12, 0], [0.07, 0.1], [0.065, 0.6], [0.14, 0.76]], 0, 0, -0.02, "#f4f2ec r0.15"), hit(0.62, 0.86, 0.46, 0, 0, 0)], script="tap"),
    "suburb_cabinet": prop(cup_shelf(0.5, 0.6, 0.16), script="hinged"), "suburb_linen": prop(carcass(0.7, 1.9, 0.42) + [b(0.66, 0.014, 0.38, 0, y, 0, WHITE) for y in (0.5, 0.95, 1.4)] + [b(0.3, 0.1, 0.3, x, y + 0.014 + 0.1 * k, 0, m, r=0.03) for y in (0.5, 0.95) for x, m in ((-0.16, "#a9c0d9 r0.95"), (0.16, "#f1efe8 r0.95")) for k in range(2)], script="hinged"),
    "suburb_wardrobe": prop(carcass(1.0, 1.95, 0.55) + [b(0.95, 0.02, 0.02, 0, 1.75, 0, "chrome")] + [b(0.05, 0.85, 0.4, -0.36 + 0.09 * i, 0.86, 0, "#f1efe8 r0.95", r=0.02) for i in range(9)] + [b(0.02, 1.9, 0.05, 0, 0.02, 0.25, WHITE)], script="hinged"),
    "suburb_cup_cupboard": prop(cup_shelf(0.55, 0.62, 0.3), script="hinged"), "suburb_door_only": script("hinged") | {"script": "res://game/props/hinged.gd"},
    "suburb_for_sale": script("label", for_sale()), "suburb_workbench": prop(workbench()), "suburb_bench_drawers": script("drawers"),
    "suburb_board_sign": script("label", [b(2.6, 0.5, 0.04, 0, 0, 0, "#f4f1e6 r0.5", r=0.01), b(2.66, 0.035, 0.05, 0, 0.485, 0, "#8c2f2b r0.5"), b(2.66, 0.035, 0.05, 0, -0.02, 0, "#8c2f2b r0.5")]),
    "suburb_easel": script("label", [b(0.62, 0.95, 0.025, 0, 0.06, 0.1, "#f4f1e6 r0.5", turn=[-10, 0, 0]), b(0.62, 0.95, 0.025, 0, 0.06, -0.1, "#f4f1e6 r0.5", turn=[10, 0, 0]), hit(0.62, 1.0, 0.3, 0, 0, 0)]),
    "suburb_sawhorse": prop([b(1.1, 0.09, 0.05, 0, 0.66, 0, STUD), *[bar((x, 0.7, 0.0), (x, 0.0, z), 0.05, 0.05, STUD) for x in (-0.45, 0.45) for z in (-0.25, 0.25)], hit(1.1, 0.75, 0.4, 0, 0, 0)]),
    "suburb_cartons": prop([b(0.52, 0.4, 0.42, 0, 0, 0, "#b98f5e r0.9"), b(0.52, 0.4, 0.42, 0.56, 0, 0.05, "#b48a5a r0.9"), b(0.46, 0.36, 0.4, 0.2, 0.4, 0.02, "#be9563 r0.9", turn=[0, 8, 0]), b(0.05, 0.002, 0.42, 0, 0.4, 0, "#d9c08c r0.4"), hit(1.1, 0.78, 0.46, 0.27, 0, 0)]),
})


PATH = R / "data/props/suburb.json" # A prop that is a scene, which wprops doesn't write.
PATH.write_text(PATH.read_text().replace('  "props": {', '  "props": {\n    "suburb_front_door": {"scene": "res://game/props/suburb/front_door.tscn"},', 1))


def windows(put, who):
    front = [("living", 5.5, 0, 0.62, 2.2), ("dining", 11.5, 0, 0.62, 2.2), ("bed_front", 5.5, 1, 0.58, 2.12), ("up_hall", 8.5, 1, 0.58, 2.12), ("bed_side", 11.5, 1, 0.58, 2.12)]
    cloth = {"bed_front": "#dfe6ee", "bed_side": "#f0dcd2"}
    for id, z, s, low, high in front:
        put(id + "_curtain", "suburb_curtain", -11.1, z, 270, storey=s, lamp_id=f"{who}_{id}", bottom=low, top=high, cloth=cloth.get(id, "#efe6d2"))
    put("living_side_curtain", "suburb_curtain", -13.2, 3.7, 0, lamp_id=f"{who}_living", bottom=0.67, top=2.2)
    # Each lamp, and its switch from there: x, height, z and the way it faces, as the west house stands.
    turned = -1 if who == "e" else 1
    for id, x, z, s, (sx, sy, sz), yaw in (
            ("living", -13.2, 5.5, 0, (-0.15, 1.2, 1.79), 180), ("kitchen", -17.3, 5.5, 0, (0.1, 1.2, 1.79), 180), ("dining", -13.2, 11.5, 0, (0.75, 1.2, -1.79), 0),
            ("bath", -17.3, 11.5, 0, (-0.45, 1.2, -1.79), 0), ("hall", -11.9, 8.1, 0, (0.4, 1.2, -0.69), 0),
            ("bed_front", -13.2, 5.5, 1, (-0.2, 1.2, 1.79), 180), ("bed_back", -17.3, 5.5, 1, (-0.2, 1.2, 1.79), 180), ("bed_side", -13.2, 11.5, 1, (0.9, 1.2, -1.79), 0),
            ("up_bath", -16.8, 11.5, 1, (-1.34, 1.2, 0.7), 90), ("up_hall", -18.1, 8.5, 1, (0.3, 1.2, -1.09), 0)):
        put(id + "_light", "suburb_light", x, z, 0, storey=s, lamp_id=f"{who}_{id}", height=UP if s else 2.6, switch_at=[sx, sy, sz], switch_yaw=yaw)


UP = 2.4


def furnish(put, who):
    west = who == "w"
    number = "6" if west else "8"
    put("shell", "suburb_house_butter" if west else "suburb_house_mint", -11, 8.5, 90)
    windows(put, who)
    put("front_door", "suburb_front_door", -11.0, 8.0, 90, address=number, paint="#8c2f2b" if west else "#2f5a78")
    put("lantern", "suburb_lantern", -10.92, 7.24, 90, 1.85, lamp_id="porch_" + number, porch=True, energy=1.0, reach=4.5)
    # The living room.
    put("sofa", "suburb_sofa", -13.3, 4.12, 0)
    put("rug", "suburb_rug", -13.3, 5.4, 0)
    put("coffee_table", "suburb_coffee_table", -13.3, 5.25, 0)
    put("brochure", "document", -13.1, 5.25, 12, 0.4, text="suburb/brochure")
    put("tv", "suburb_tv", -14.3, 7.03, 180, other=("E" if west else "W") + "Tv")
    put("armchair", "suburb_armchair", -14.75, 4.6, 60)
    put("picture_living", "suburb_picture", -15.25, 4.35, 90, 1.45)
    # The kitchen: the counter, and the doors that swing.
    KX, KZ = -19.0, 5.5
    put("kitchen", "suburb_kitchen", KX, KZ, 90, house=who)
    put("sink", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.56, 0.74, 0.6, "cupboard"), "at": [-0.91, 0.48, 0.31]})
    put("sink_doors", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.59, 0.74, 0.6, "cupboard", right=True), "at": [-0.31, 0.48, 0.31]})
    put("oven", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.58, 0.56, 0.6, "oven", "#e6e0d0 r0.3"), "at": [0.31, 0.42, 0.312], "drops": True, "angle": 88.0})
    put("low_cupboard", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.43, 0.74, 0.6, "cupboard"), "at": [0.85, 0.48, 0.31]})
    put("fridge", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.61, 1.7, 0.6, "fridge", "#e3ecdf r0.3", True), "at": [1.42, 0.91, 0.33]})
    put("tap", "suburb_tap", KX, KZ + 0.38, 90, spout=[0, 1.12, -0.02], fall=0.38)
    for i in range(2): put(f"cups_{i + 1}", "suburb_cup_cupboard", KX - 0.14, KZ - 0.05 - 0.56 * i, 90, 1.62, **shut(0.53, 0.6, 0.3, "cupboard", right=bool(i)))
    put("kitchen_note", "document", KX + 0.12, KZ - 0.88, 80, 0.922, text="suburb/note_kitchen")
    put("kitchen_bin", "waste_bin", -15.6, 7.05)
    # The hall.
    put("phone", "suburb_phone", -15.6, 7.4, 0, 1.35, number=number)
    put("console", "suburb_console", -14.45, 7.56, 0, **CHESTS["console"][1])
    put("hall_chair", "suburb_chair", -19.0, 8.45, 90)
    put("picture_hall", "suburb_picture", -19.3, 8.45, 90, 1.4)
    # The dining room.
    put("dinner", "suburb_dinner", -13.3, 11.6, 0)
    for i, (dx, dz) in enumerate(((0.62, -0.42), (0.62, 0.42), (-0.62, -0.42), (-0.62, 0.42))): put(f"chair_{i + 1}", "suburb_chair", -13.3 + dx, 11.6 + dz, 270 if dx > 0 else 90)
    put("sideboard", "suburb_sideboard", -15.02, 11.5, 90, **CHESTS["sideboard"][1])
    put("picture_dining", "suburb_picture", -15.25, 11.5, 90, 1.3)
    # The downstairs bathroom.
    put("toilet", "suburb_toilet", -18.5, 12.98, 180)
    put("basin", "suburb_basin", -17.2, 13.05, 180, spout=[0, 1.02, -0.02], fall=0.24)
    put("cabinet", "suburb_cabinet", -17.2, 13.26, 180, 1.35, **shut(0.48, 0.58, 0.16, "cabinet", "#cfdcdc r0.1 m0.3"))
    put("linen", "suburb_linen", -15.57, 11.6, 270, **shut(0.68, 1.88, 0.42, "cupboard"))
    # Upstairs.
    def up(id, kind, x, z, yaw=0, y=None, **more): put(id, kind, x, z, yaw, y, 1, **more)
    up("bed_double", "suburb_bed", -14.2, 5.4, 90, wide=1.4, cover="#6f93b5" if west else "#b58a9c")
    for i, z in enumerate((4.4, 6.4)): up(f"nightstand_{i + 1}", "suburb_nightstand", -15.02, z, 90, **CHESTS["nightstand"][1])
    up("dresser", "suburb_dresser", -12.4, 3.9, 0, **CHESTS["dresser"][1])
    up("wardrobe", "suburb_wardrobe", -14.35, 7.02, 180, **{**shut(0.48, 1.88, 0.55, "wardrobe"), "at": [-0.25, 0.975, 0.285]})
    up("wardrobe_right", "suburb_door_only", -14.35, 7.02, 180, **{**shut(0.48, 1.88, 0.55, "wardrobe", right=True), "at": [0.25, 0.975, 0.285]})
    up("picture_bed", "suburb_picture", -15.25, 5.4, 90, 1.5)
    up("blind", "suburb_blind", -19.3, 5.5, 90)
    up("back_side_curtain", "suburb_curtain", -17.3, 3.7, 0, lamp_id=who + "_bed_back", bottom=0.58, top=2.12, cloth="#cfe0d4")
    if west:
        up("bed_small", "suburb_bed", -16.4, 5.0, 270, wide=0.95, cover="#7aa38b")
        up("desk", "suburb_desk", -18.4, 3.95, 0)
        up("desk_chair", "suburb_chair", -18.4, 4.5, 180)
        up("homework", "document", -18.4, 3.98, 6, 0.756, text="suburb/homework")
        up("height_marks", "suburb_height_marks", -14.8, 7.4, 0)
        up("unmarked_words", "suburb_label", -18.85, 13.34, 180, 0, lines=[["PLEASE KNOCK", 0.035, 0.7, 1.5, 0.01, "#6a6258"]][0:0])
    else:
        up("moving_box", "suburb_moving_box", -17.0, 5.6, 40)
        up("cartons", "suburb_cartons", -16.2, 4.1, 0)
        up("cartons_two", "suburb_cartons", -18.7, 6.9, 180)
        up("blank_door", "suburb_blank_door", -18.8, 13.34, 180)
    up("bed_guest", "suburb_bed", -14.2, 11.9, 90, wide=0.95, cover="#c98a7d")
    up("nightstand_guest", "suburb_nightstand", -15.02, 11.1, 90, **CHESTS["nightstand"][1])
    up("reading_chair", "suburb_armchair", -11.75, 12.75, 225)
    up("dresser_guest", "suburb_dresser", -13.4, 9.95, 0, **CHESTS["dresser"][1])
    up("hall_seat", "suburb_chair", -17.0, 7.68, 0)
    up("bath", "suburb_bath", -15.72, 11.6, 90)
    up("up_toilet", "suburb_toilet", -17.3, 12.98, 180)
    up("up_basin", "suburb_basin", -16.9, 9.98, 0, spout=[0, 1.02, -0.02], fall=0.24)
    up("up_cabinet", "suburb_cabinet", -16.9, 9.78, 0, 1.35, **shut(0.48, 0.58, 0.16, "cabinet", "#cfdcdc r0.1 m0.3"))


RED_INK = "#8c2f2b"


def street(props, on):
    def put(*a, **k): props.append(P(*a, **k))
    props += [P("four_shell", "suburb_house_four", 0, 0), P("garage_shell", "suburb_garage_shell", -4.6, 1.3),
        P("tree_west", "suburb_tree", -7.6, 5.0), P("tree_west_two", "suburb_tree", -7.6, 11.8, 70), P("tree_east", "suburb_tree", 7.6, 12.0, 180), P("tree_east_two", "suburb_tree", 7.6, 5.2, 250),
    ]
    for who, turned in (("w", 1), ("e", -1)):
        for i, z in enumerate((4.4, 6.6, 10.4, 12.6)):
            props.append(P(f"{who}_shrub_{i + 1}", "suburb_shrub", turned * -10.5, z if turned > 0 else 17 - z, 90 * turned, hedge=[1.3, 0.62, 0.55]))
    for number, x, z, yaw in (("4", 2.75, 3.4, 0), ("6", -5.55, 9.15, 90), ("8", 5.3, 7.85, 270), ("10", 3.4, -8.95, 0)): put("mailbox_" + number, "suburb_mailbox", x, z, yaw, address=number, letter="suburb/letter_" + number)
    for i, (x, z) in enumerate(((-4.75, 5.2), (4.9, 11.6), (-6.4, -9.1), (9.2, -9.2))): put(f"street_lamp_{i + 1}", "suburb_street_lamp", x, z, lamp_id=f"street_{i + 1}")
    put("porch_lantern", "suburb_lantern", 1.12, 1.41, 0, 1.75, lamp_id="porch_4", porch=True, energy=0.9, reach=4.0)
    put("for_sale", "suburb_for_sale", -6.6, 6.5, 100, lines=[["FOR SALE", 0.13, 0.06, 1.33, 0.014, RED_INK, "serif_bold"], ["THE HOLLIS", 0.07, 0.06, 1.18, 0.014, "#2b2d33", "serif_bold"], ["one like this", 0.07, 0.06, 1.07, 0.014, "#2b2d33", "script"]])
    put("sale_brochure", "document", -6.37, 6.86, 100, 1.09, text="suburb/brochure")
    put("lemonade", "suburb_lemonade", 5.6, 5.4, 235)
    put("lemonade_words", "suburb_label", 5.6, 5.4, 235, lines=[["LEMONADE  5¢", 0.15, 0, 1.47, 0.312, RED_INK, "hand"]])
    put("sales_sign", "suburb_board_sign", 4.3, 3.07, 0, 2.5, lines=[["EVENING ACRES", 0.2, 0, 0.32, 0.022, RED_INK, "serif_bold"], ["SALES OFFICE  ·  A DUNMORE COMMUNITY", 0.075, 0, 0.11, 0.022, "#2b2d33", "sign"]])
    put("easel", "suburb_easel", 5.6, 3.35, 350, lines=[["MODEL", 0.13, 0, 0.83, 0.075, RED_INK, "serif_bold"], ["HOMES", 0.13, 0, 0.69, 0.1, RED_INK, "serif_bold"], ["walk right in", 0.08, 0, 0.52, 0.13, "#2b2d33", "script"]])
    put("tricycle", "suburb_tricycle", 2.5, 5.3)
    # The garage.
    put("garage_door", "suburb_garage_door", -4.6, 1.38, 0, button_at=[-1.75, 1.25, -0.27])
    put("mower", "suburb_mower", -3.0, -0.4, 170)
    put("workbench", "suburb_workbench", -6.8, -1.7, 90)
    put("bench_drawers", "suburb_bench_drawers", -6.8, -1.7, 90, faces=[[0.5, 0.14, -0.55, 0.75, 0.29], [0.5, 0.14, 0.0, 0.75, 0.29], [0.5, 0.14, 0.55, 0.75, 0.29]], deep=0.5, material="#8a6440 r0.6", holds=["tools", "paper", "keys"])
    put("radio", "suburb_radio", -6.85, -1.2, 80, 0.89)
    put("mower_note", "document", -6.8, -2.0, 95, 0.892, text="suburb/mower")
    put("garage_light", "suburb_light", -4.6, -1.6, 0, lamp_id="four_garage", height=2.7, bare=True, kept=True, switch_at=[2.48, 1.2, -0.6], switch_yaw=270)
    # The sales office.
    put("model", "suburb_model", 3.55, -0.75, 0)
    put("sales_desk", "suburb_table", 3.4, -3.3, 0)
    put("sales_chair", "suburb_chair", 3.4, -4.0, 0)
    put("sales_chair_a", "suburb_chair", 2.95, -2.6, 170)
    put("sales_chair_b", "suburb_chair", 3.85, -2.6, 190)
    put("tape", "suburb_tape", 3.0, -3.3, 10, 0.755)
    put("ledger", "document", 3.45, -3.25, 4, 0.756, text="suburb/sold")
    put("desk_brochure", "document", 3.8, -3.2, -12, 0.756, text="suburb/brochure")
    put("office_phone", "suburb_phone", 4.7, -4.5, 0, 1.35, number="4")
    put("office_files", "suburb_files", 5.5, -4.25, 0, **CHESTS["files"][1])
    put("office_bin", "waste_bin", 2.4, -4.2)
    put("office_picture", "suburb_picture", 2.0, -1.0, 90, 1.4)
    put("sales_light", "suburb_light", 3.9, -1.6, 0, lamp_id="four_sales", kept=True, energy=1.4, reach=6.0, switch_at=[0.85, 1.2, 2.73], switch_yaw=180)
    put("sales_curtain", "suburb_curtain", 4.2 - 2.0, 1.13, 180, lamp_id="four_sales", width=0.95, bottom=0.72, top=2.2, drawn=False)
    put("back_sofa", "suburb_sofa", 0.4, -4.1, 0)
    put("back_table", "suburb_coffee_table", 0.4, -3.0, 0)
    put("back_brochure", "document", 0.5, -3.0, 8, 0.4, text="suburb/brochure")
    put("back_picture", "suburb_picture", 0.4, -4.5, 0, 1.4)
    put("back_light", "suburb_light", 0.2, -3.4, 0, lamp_id="four_back", kept=True, switch_at=[-2.18, 1.2, 0.9], switch_yaw=90)
    # The yards.
    put("swings", "suburb_swings", -12.6, -12.2, 30)
    put("laundry", "suburb_laundry", -13.4, -5.9)
    put("dog", "suburb_dog", -17.9, -13.6, 20)
    for i, (x, z, yaw) in enumerate(((-18.7, -10.6, 0), (-16.25, -10.6, 0), (-15.05, -13.75, 270))): put(f"dog_fence_{i + 1}", "suburb_boards", x, z, yaw)
    put("dog_card", "document", -16.0, -10.55, 0, 1.25, text="suburb/note_dog", standing=True)
    put("sprinkler", "suburb_sprinkler", -15.5, -1.6, 0, tap_at=[1.0, 0.7, 5.12], tap_yaw=180.0)
    put("front_ten", "suburb_front", 0.6, -10.9)
    put("front_ten_door", "suburb_front_door", 1.1, -10.88, 0, address="10", paint="#c8a23a")
    put("front_ten_lantern", "suburb_lantern", 1.86, -10.8, 0, 1.85, lamp_id="porch_10", porch=True, energy=1.0, reach=4.5)
    put("front_ten_words", "suburb_label", 0.6, -10.95, 180, lines=[["No. 10", 0.3, 1.0, 1.5, 0.02, "#1d1d1f"], ["FRONT", 0.3, 1.0, 1.1, 0.02, "#1d1d1f"]])
    put("bones", "suburb_bones", 11.0, -2.1, 270)
    put("bones_door", "suburb_front_door", 11.0, -1.6, 270, address="12", paint="#b9b6ae")
    put("sawhorse_a", "suburb_sawhorse", 13.4, -0.4, 90)
    put("sawhorse_b", "suburb_sawhorse", 14.5, -0.4, 90)
    put("sawhorse_top", "suburb_label", 13.95, -0.4, 0, lines=[])
    put("plan", "document", 13.95, -0.4, 90, 0.8, text="suburb/plan")
    put("bones_chair", "suburb_chair", 13.2, 1.6, 200)
    for i, z in enumerate((-3.4, -1.0)): put(f"side_fence_{i + 1}", "suburb_fence", -11.0, z, 90)
    # Upstairs at number four.
    props.extend(on(1,
        P("sun_chair_a", "suburb_armchair", 3.0, 1.85, 0), P("sun_chair_b", "suburb_armchair", 4.4, 1.85, 0),
        P("sun_light", "suburb_light", 2.6, 2.1, 0, lamp_id="four_porch", kept=True, height=UP, energy=0.5, reach=4.0, switch_at=[-1.45, 1.2, -0.68], switch_yaw=0),
        P("closing_table", "suburb_table", 3.9, -2.3, 0), P("closing_chair", "suburb_chair", 3.9, -3.0, 0), P("closing_chair_b", "suburb_chair", 3.9, -1.6, 180),
        P("contract", "document", 3.85, -2.3, 3, 0.756, text="suburb/contract"), P("chimes", "suburb_chimes", 5.99, -1.6, 270), P("paint", "suburb_paint", 2.01, -1.2, 90),
        P("design_light", "suburb_light", 3.9, -1.8, 0, lamp_id="four_design", kept=True, height=UP, switch_at=[0.8, 1.2, 2.98], switch_yaw=180),
        P("sample_bed", "suburb_bed", -0.9, -3.4, 90, wide=1.4, cover="#c9b27a"), P("sample_light", "suburb_light", 0.4, -3.4, 0, lamp_id="four_samples", kept=True, height=UP, energy=0.7, switch_at=[1.5, 1.2, 1.08], switch_yaw=180),
        P("sample_curtain", "suburb_curtain", 4.6, -4.5, 0, lamp_id="four_design", width=1.7, bottom=0.58, top=2.12, drawn=False),
        # Behind the sky.
        P("sky_desk", "suburb_sky_desk", 0.9, 14.85, 180), P("sky_notes", "document", -0.35, 14.83, 180, 1.55, text="suburb/schedule", standing=True), P("sky_chair", "chair", -0.7, 14.4, 160),
        P("trolley", "suburb_trolley", 0, 14.85, 180),
        *[P(f"back_light_{i + 1}", "suburb_light", x, 14.3, 0, lamp_id=f"gallery_{i + 1}", bare=True, kept=True, height=3.1, energy=0.8, reach=5.0, switch_at=[0.5, 1.2, 0.54], switch_yaw=180) for i, x in enumerate((-17.2, -9.0, 0.5, 9.0, 17.2))],
        P("back_words", "suburb_label", 0, 13.67, 0, lines=[[w, h, x, y, 0.004, "#1d1d1f"] for w, h, x, y in (("SKY 1 OF 9", 0.22, -15.5, 1.7), ("SKY 5 OF 9", 0.22, 2.2, 1.7), ("SKY 9 OF 9", 0.22, 15.6, 1.7), ("EVENING SIDE", 0.14, -10.5, 1.8), ("THIS WAY UP", 0.14, 10.6, 1.8), ("DO NOT KNOCK", 0.09, 4.4, 1.35))]),
    ))
