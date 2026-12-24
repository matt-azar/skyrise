"""The secret lab's crate store, briefing room and colonel's office.

What moves is in game/props/secret_lab/files_*.gd. The crates that open are lab_files_crate,
each with an `inside` from files_in_<name>.gd. The words are in data/documents/lab_files.json,
the voices in data/voices/lab_files.json, and the film's timing in data/secret_lab/files_film.json.
"""
import random

from lab_kit import *

S = "secret_lab/files_"
PINE, PINED, WALNUT = "lab_files_pine", "lab_files_pine_dark", "lab_files_walnut"
BRASS, LEATHER, OXBLOOD, FELT = "#b08d4a r0.35 m0.85", "#3d2a1e r0.5", "#4e2a20 r0.45", "#3d4a3c r0.95"
W, N, E_, SO = -19.85, 9.4, -9.6, 14.85 # Faces of the crate store's walls
MARKS = [] # Stencils on the crates that stay shut: [x, y, z, yaw, width, which]
SPREAD = random.Random(1947)
WORDS = 64 # The first stencil that isn't a number


def crate(w, h, d, x, y, z, faces=(1,), marks=True, front=None):
    """A nailed crate. `faces` says which of its long sides show, +1 for south."""
    mat, trim = SPREAD.choice([(PINE, PINED), (PINED, PINE), (PINE, PINE), (PINE, PINED)])
    parts = [s(w - 0.03, h - 0.01, d - 0.03, x, y, z, mat)]
    brace = SPREAD.random() < 0.45
    for f in faces:
        face = z + f * (d / 2 - 0.008)
        parts += [b(w, 0.075, 0.022, x, q, face, trim) for q in (y, y + h - 0.085)]
        parts += [b(0.075, h - 0.15, 0.02, x + k * (w / 2 - 0.0375), y + 0.07, face, trim) for k in (-1, 1)]
        if brace:
            long = math.hypot(w - 0.15, h - 0.15)
            parts.append(b(long, 0.07, 0.014, x, y + h / 2 - 0.035, face, trim, turn=[0, 0, SPREAD.choice([-1, 1]) * math.degrees(math.atan2(h - 0.15, w - 0.15))]))
        if marks and w > 0.5:
            wide = min(w * 0.6, 0.62)
            yaw = 0 if f > 0 else 180
            MARKS.append([x, y + h * 0.62, z + f * (d / 2 + 0.006), yaw, wide, SPREAD.randrange(64)])
            if SPREAD.random() < 0.7:
                MARKS.append([x, y + h * 0.62 - wide * 0.3, z + f * (d / 2 + 0.006), yaw, wide, WORDS + SPREAD.randrange(64)])
    parts += [b(0.02, 0.075, d, x + k * (w / 2 - 0.008), q, z, trim) for k in (-1, 1) for q in (y, y + h - 0.085)]
    return parts


def pallet(w, d, x, y, z):
    return [b(w, 0.02, 0.11, x, y + 0.1, z + (i - 2) * (d - 0.12) / 4, PINED) for i in range(5)] + [b(0.08, 0.09, d, x + k * (w / 2 - 0.05), y, z, PINED) for k in (-1, 0, 1)] + [hit(w, 0.12, d, x, y, z)]


LEVELS = [0.14, 1.22, 2.28]


def rack(x0, x1, back, f, bays, keep, tops):
    """Steel racking against a wall, facing `f`, with crates everywhere but in the `keep` spans of the
    middle shelf, which hold those that open. All in the floor's own coordinates."""
    depth = 0.84
    z, front = back + f * depth / 2, back + f * depth
    parts = []
    step = (x1 - x0) / bays
    for i in range(bays + 1):
        x = x0 + i * step
        parts += [b(0.07, 3.3, 0.06, x, 0, q, SAND, solid=True) for q in (back + f * 0.05, front - f * 0.03)]
        parts += [b(0.02, 0.03, depth - 0.1, x, y, z, SAND) for y in (0.5, 1.6, 2.7)] + [b(0.13, 0.01, 0.12, x, 0, front - f * 0.03, SAND)]
    for y in LEVELS:
        parts += [b(x1 - x0, 0.09, 0.035, (x0 + x1) / 2, y - 0.09, q, "#8f7a52 r0.5" if y > 1 else SAND) for q in (back + f * 0.06, front - f * 0.02)]
        parts.append(s(x1 - x0, 0.02, depth - 0.06, (x0 + x1) / 2, y - 0.02, z, PINED))
        for k in range(bays): # Shelf numbers
            parts.append(b(0.2, 0.06, 0.004, x0 + (k + 0.5) * step, y - 0.075, front + f * 0.0, IVORY))
    for level, y in enumerate(LEVELS):
        room_ = (LEVELS[level + 1] - 0.14 if level < 2 else tops) - y
        x = x0 + 0.06
        while x < x1 - 0.34:
            w = SPREAD.choice([0.46, 0.6, 0.72, 0.86, 0.95, 1.15])
            if level == 1:
                block = next((q for q in keep if x < q[1] + 0.02 and x + w > q[0] - 0.02), None)
                if block:
                    if block[0] - x > 0.36:
                        w = block[0] - x - 0.02
                    else:
                        x = block[1] + 0.02
                        continue
            post = next((x0 + i * step for i in range(1, bays) if x < x0 + i * step + 0.04 and x + w > x0 + i * step - 0.04), None) if level != 1 else None
            if post:
                if post - x > 0.4:
                    w = post - x - 0.05
                else:
                    x = post + 0.05
                    continue
            w = min(w, x1 - 0.06 - x)
            if w < 0.3:
                break
            h = min(room_, SPREAD.uniform(0.42, 0.92))
            d = SPREAD.uniform(0.55, 0.74)
            zz = front - f * (d / 2 + SPREAD.uniform(0.03, 0.1))
            parts += crate(w, h, d, x + w / 2, y, zz, (f,))
            if room_ - h > 0.32 and w > 0.5 and SPREAD.random() < 0.75: # A small one on top
                w2, h2 = w * SPREAD.uniform(0.5, 0.85), min(room_ - h - 0.03, SPREAD.uniform(0.2, 0.4))
                parts += crate(w2, h2, d * 0.8, x + w / 2 + SPREAD.uniform(-0.05, 0.05), y + h, zz, (f,))
            x += w + SPREAD.uniform(0.015, 0.07)
    parts.append(hit(x1 - x0, 1.0, depth - 0.1, (x0 + x1) / 2, 0, z)) # Nobody squeezes in between
    return parts


NORTH_KEEP = [(-19.62, -18.72), (-18.62, -17.72), (-17.52, -16.62), (-16.4, -15.5), (-15.36, -14.46), (-14.36, -13.46)]
SOUTH_KEEP = [(-19.66, -18.66), (-18.5, -17.6), (-17.44, -16.54), (-16.36, -15.46), (-15.1, -13.72), (-13.5, -12.5), (-12.3, -11.4)]
EGG = (-16.55, 0.8, 11.95)


def middle():
    """Stacks on pallets down the middle, with a face to each aisle."""
    parts = []
    x = -18.35
    for w in (1.15, 1.1, 1.3):
        m = x + w / 2
        parts += pallet(w, 1.18, m, 0, 12.25)
        y = 0.12
        while y < 2.45:
            h = SPREAD.uniform(0.5, 0.86)
            if abs(m - EGG[0]) < 0.3: # Room for the egg on the north side
                h = {0.12: EGG[1] - 0.12}.get(rn(y), 0.72 if rn(y) == EGG[1] else h)
                if rn(y) == EGG[1]:
                    parts += crate(w - 0.02, h, 0.56, m, y, 12.54, (1,))
                    parts += crate(0.13, h, 0.56, m - w / 2 + 0.07, y, 11.95, (-1,), False)
                    y += h
                    continue
            if SPREAD.random() < 0.5:
                parts += crate(w - 0.02, h, 1.14, m, y, 12.25, (1, -1))
            else:
                q = w * SPREAD.uniform(0.42, 0.58)
                parts += crate(q - 0.02, h, 1.14, x + q / 2, y, 12.25, (1, -1)) + crate(w - q - 0.02, h * SPREAD.uniform(0.85, 1.0), 1.1, x + q + (w - q) / 2, y, 12.25, (1, -1))
            y += h
        x += w + 0.03
    # Strapping round one of the stacks
    parts += [b(0.02, 2.3, 0.004, -17.9, 0.12, 12.25 + k * 0.578, STEEL) for k in (-1, 1)]
    return parts


STILL = [("lab_files_rack_north", rack(W + 0.1, -13.3, N + 0.02, 1, 3, NORTH_KEEP, 3.3)), ("lab_files_rack_south", rack(W + 0.1, -11.25, SO - 0.02, -1, 4, SOUTH_KEEP, 3.3)), ("lab_files_stacks", middle()),
         ("lab_files_corner", pallet(1.2, 0.95, -10.35, 0, 14.32) + crate(0.42, 0.5, 0.6, -9.9 + 0.02, 0.12, 14.42, (-1,)))]


def moved(parts, x, z): # From the floor's coordinates to a prop's own
    out = []
    for q in parts:
        q = dict(q)
        q["at"] = [rn(q["at"][0] - x), q["at"][1], rn(q["at"][2] - z)]
        out.append(q)
    return out


CENTERS = {"lab_files_rack_north": (-16.5, 9.84), "lab_files_rack_south": (-15.5, 14.4), "lab_files_stacks": (-16.4, 12.25), "lab_files_corner": (-10.3, 14.4)}


def gate():
    """The way to the other aisles, on the west wall, facing +Z here."""
    p = [b(0.09, 2.35, 0.14, k * 0.66, 0, 0.07, SAND, r=0.008, solid=True) for k in (-1, 1)] + [b(1.41, 0.12, 0.14, 0, 2.23, 0.07, SAND, r=0.008), b(1.41, 0.3, 0.03, 0, 2.42, 0.03, IVORY, r=0.008), hit(1.3, 2.25, 0.16, 0, 0, 0.09)]
    return prop(p, script=S + "gate")


def folding_chair():
    seat, metal = "#9a8a68 r0.6", "#8b8672 r0.4 m0.5"
    p = [b(0.41, 0.022, 0.4, 0, 0.435, 0.02, seat, r=0.01), b(0.41, 0.17, 0.018, 0, 0.7, -0.205, seat, r=0.008, turn=[-10, 0, 0]), hit(0.36, 0.44, 0.34, 0, 0, 0)]
    for x in (-0.21, 0.21):
        p += [tube([[0, 0.01, 0.23], [0, 0.44, -0.12], [0, 0.88, -0.235]], 0.0105, metal, x, sides=6), tube([[0, 0.01, -0.26], [0, 0.42, 0.13]], 0.0105, metal, x * 0.93, sides=6), b(0.03, 0.02, 0.04, x, 0, 0.23, RUBBER), b(0.03, 0.02, 0.04, x * 0.93, 0, -0.26, RUBBER)]
    p += [tube([[-0.21, 0.88, -0.235], [0.21, 0.88, -0.235]], 0.0105, metal, sides=6), tube([[-0.2, 0.1, 0.16], [0.2, 0.1, 0.16]], 0.007, metal, sides=5), tube([[-0.19, 0.12, -0.17], [0.19, 0.12, -0.17]], 0.007, metal, sides=5)]
    return prop(p, seats=[{"at": [0, 0.457, 0.02], "size": [0.46, 0.92, 0.5]}])


def projector_table():
    p = [b(1.5, 0.03, 0.56, 0, 0.86, 0, "#8a7c60 r0.6", r=0.008), b(1.52, 0.012, 0.58, 0, 0.848, 0, STEEL), b(1.4, 0.02, 0.5, 0, 0.32, 0, IVORY), hit(1.5, 0.88, 0.54, 0, 0, 0)]
    for x in (-0.7, 0.7):
        for z in (-0.23, 0.23):
            p += [b(0.03, 0.8, 0.03, x, 0.06, z, IVORY), cyl(0.06, 0.02, x, 0.02, z, RUBBER, turn=[0, 0, 90])]
    p += [b(0.36, 0.1, 0.3, -0.45, 0.34, 0, "#6d6a5e r0.5 m0.4", r=0.01), b(0.24, 0.2, 0.3, 0.3, 0.34, 0, "#5a4a36 r0.8", r=0.01), b(0.02, 0.17, 0.25, 0.42, 0.34, 0.02, "#8a3f2e r0.8")] # An amplifier and old reports
    p += [cyl(0.03, 0.02, -0.55 + i * 0.07, 0.38, 0.155, BAKELITE, turn=[90, 0, 0]) for i in range(4)]
    return prop(p)


def screen():
    p = [b(3.44, 0.12, 0.12, 0, 3.18, 0.08, SAND, r=0.03), b(3.3, 2.38, 0.006, 0, 0.82, 0.09, "#dedbd0 r0.95"), b(3.32, 0.03, 0.03, 0, 0.79, 0.09, SAND, r=0.01)]
    p += [b(0.05, 2.4, 0.008, k * 1.64, 0.81, 0.09, "#161616 r0.9") for k in (-1, 1)] + [b(3.32, 0.05, 0.008, 0, q, 0.0905, "#161616 r0.9") for q in (0.81, 3.15)] + [b(0.05, 0.18, 0.06, k * 1.6, 3.22, 0.03, STEEL) for k in (-1, 1)]
    return prop(p, script=S + "screen")


def map_board():
    p = [b(4.0, 0.05, 0.05, 0, 0.0, 0.025, WALNUT, r=0.008), b(4.0, 0.05, 0.05, 0, 2.0, 0.025, WALNUT, r=0.008), b(0.05, 2.0, 0.05, -1.975, 0.025, 0.025, WALNUT, r=0.008), b(0.05, 2.0, 0.05, 1.975, 0.025, 0.025, WALNUT, r=0.008), b(3.94, 1.98, 0.02, 0, 0.04, 0.012, "#a88b5e r0.95"),
         b(0.5, 0.025, 0.09, 1.2, -0.06, 0.05, WALNUT, r=0.006)]
    return prop(p, script=S + "map")


def lectern():
    p = [b(0.62, 1.02, 0.42, 0, 0.05, 0, WALNUT, r=0.012, solid=True), b(0.68, 0.06, 0.48, 0, 0, 0, WALNUT, r=0.012), b(0.66, 0.03, 0.5, 0, 1.09, 0.0, WALNUT, r=0.01, turn=[-14, 0, 0]), b(0.6, 0.02, 0.02, 0, 1.045, -0.23, WALNUT), b(0.5, 0.8, 0.006, 0, 0.16, 0.212, "#6b5138 r0.5", r=0.002)]
    return prop(p, script=S + "lectern")


def side_table(w=0.62, d=0.42):
    p = [s(w, 0.03, d, 0, 0.72, 0, WALNUT, r=0.008), b(w - 0.06, 0.07, d - 0.06, 0, 0.65, 0, WALNUT), hit(w - 0.06, 0.7, d - 0.06, 0, 0, 0)]
    return p + [b(0.035, 0.66, 0.035, x * (w / 2 - 0.04), 0, z * (d / 2 - 0.04), WALNUT) for x in (-1, 1) for z in (-1, 1)]


def film_rack():
    p = [b(0.9, 0.03, 0.4, 0, y, 0, "#7f7a60 r0.45 m0.2", r=0.006) for y in (0.08, 0.5, 0.92, 1.36)] + [b(0.03, 1.4, 0.4, k * 0.44, 0, 0, "#7f7a60 r0.45 m0.2", r=0.006) for k in (-1, 1)] + [b(0.88, 1.36, 0.012, 0, 0.03, -0.19, "#6b6751 r0.5 m0.2"), hit(0.9, 1.38, 0.38, 0, 0, -0.01)]
    tin = "#8d9091 r0.35 m0.75"
    for level, y in enumerate((0.11, 0.53)): # Cans on edge that nobody has labeled
        for i in range(12):
            if (i * 7 + level * 3) % 9:
                p.append(b(0.31, 0.034, 0.31, -0.37 + i * 0.066, y + 0.14, 0, tin if i % 4 else "#5f6468 r0.4 m0.7", turn=[0, 0, 90], shape="cylinder", sides=20))
    return prop(p, script=S + "film_rack")


def flag_stand():
    p = [lathe([[0, 0], [0.16, 0], [0.16, 0.02], [0.05, 0.05], [0.03, 0.09], [0, 0.09]], 0, 0, 0, BRASS), cyl(0.024, 2.1, 0, 0.08, 0, WALNUT), sph(0.05, 0.07, 0.05, 0, 2.17, 0, BRASS, sides=12), hit(0.2, 1.2, 0.2, 0, 0, 0)]
    return prop(p, script=S + "flag")


def desk():
    """The front, where a visitor stands, is +Z. Its drawers are on the other side."""
    p = [b(1.7, 0.045, 0.86, 0, 0.72, 0, WALNUT, r=0.012, solid=True), b(1.62, 0.66, 0.025, 0, 0.05, 0.36, WALNUT), hit(1.6, 0.72, 0.5, 0, 0, 0.12)]
    for k in (-1, 1): # Pedestals, open at the back where the drawers go in
        p += [b(0.022, 0.66, 0.74, k * 0.79, 0.06, 0, WALNUT), b(0.022, 0.66, 0.74, k * 0.36, 0.06, 0, WALNUT), b(0.45, 0.02, 0.74, k * 0.575, 0.06, 0, WALNUT), b(0.45, 0.06, 0.7, k * 0.575, 0, 0, "#22170f r0.6"), s(0.43, 0.6, 0.42, k * 0.575, 0.08, 0.14, "#22170f r0.9")]
        p += [b(0.36, 0.4, 0.012, k * 0.575, 0.22, 0.378, "#5f4630 r0.5", r=0.004)]
    p += [b(0.72, 0.012, 0.02, 0, 0.705, -0.41, BRASS), b(0.78, 0.004, 0.5, 0, 0.765, -0.1, FELT), b(0.04, 0.008, 0.5, -0.37, 0.766, -0.1, LEATHER), b(0.04, 0.008, 0.5, 0.37, 0.766, -0.1, LEATHER)]
    # A tray of papers, a pen stand and a nameplate
    p += [b(0.26, 0.012, 0.34, -0.66, 0.766, 0.12, WALNUT, r=0.004), *[b(0.012, 0.05, 0.34, -0.66 + k * 0.125, 0.766, 0.12, WALNUT) for k in (-1, 1)], *[b(0.21, 0.004, 0.28, -0.66 + (i % 3) * 0.004, 0.78 + i * 0.0045, 0.12 - (i % 2) * 0.006, PAPER, turn=[0, (i * 37) % 7 - 3, 0]) for i in range(6)]]
    p += [b(0.2, 0.02, 0.09, 0.02, 0.766, 0.3, "#1c1712 r0.3", r=0.006), cyl(0.009, 0.15, -0.03, 0.776, 0.3, BAKELITE, turn=[20, 0, 22]), cyl(0.009, 0.15, 0.07, 0.776, 0.3, BAKELITE, turn=[20, 0, -22])]
    return prop(p, script=S + "desk")


def swivel():
    p = [b(0.56, 0.1, 0.52, 0, 0.42, 0.0, OXBLOOD, r=0.04), b(0.54, 0.62, 0.09, 0, 0.54, -0.27, OXBLOOD, r=0.04, turn=[-7, 0, 0]), cyl(0.05, 0.3, 0, 0.12, 0, STEEL), hit(0.5, 0.45, 0.46, 0, 0, 0)]
    for i in range(5):
        a = math.tau * i / 5
        p += [tube([[0, 0.15, 0], [0.27 * math.cos(a), 0.075, 0.27 * math.sin(a)]], 0.016, WALNUT, sides=6), cyl(0.05, 0.05, 0.27 * math.cos(a), 0.0, 0.27 * math.sin(a), RUBBER)]
    for k in (-1, 1):
        p += [tube([[0, 0.45, -0.2], [0, 0.66, -0.2], [0, 0.68, 0.14], [0, 0.46, 0.16]], 0.014, WALNUT, k * 0.31, sides=6), b(0.06, 0.03, 0.3, k * 0.31, 0.665, -0.03, OXBLOOD, r=0.012)]
    p += [sph(0.014, 0.014, 0.01, x * 0.13, 0.6 + y * 0.15, -0.222 - y * 0.0185, BRASS, sides=6) for x in (-1.5, -0.5, 0.5, 1.5) for y in range(4)]
    return prop(p, seats=[{"at": [0, 0.52, 0], "size": [0.6, 1.15, 0.6]}])


def wood_chair():
    p = [b(0.44, 0.035, 0.42, 0, 0.44, 0.01, WALNUT, r=0.012), b(0.4, 0.03, 0.36, 0, 0.47, 0.01, OXBLOOD, r=0.012), hit(0.4, 0.45, 0.38, 0, 0, 0), b(0.42, 0.07, 0.025, 0, 0.86, -0.235, WALNUT, r=0.01, turn=[-8, 0, 0]), b(0.4, 0.05, 0.02, 0, 0.62, -0.205, WALNUT, r=0.008, turn=[-8, 0, 0])]
    p += [b(0.035, 0.44, 0.035, k * 0.19, 0, 0.19, WALNUT, r=0.006) for k in (-1, 1)] + [tube([[0, 0, -0.2], [0, 0.45, -0.18], [0, 0.93, -0.25]], 0.018, WALNUT, k * 0.19, sides=6) for k in (-1, 1)] + [b(0.02, 0.3, 0.012, x * 0.1, 0.6, -0.212, WALNUT, turn=[-8, 0, 0]) for x in (-1, 0, 1)]
    return prop(p, seats=[{"at": [0, 0.5, 0.01], "size": [0.5, 0.95, 0.5]}])


def couch():
    p = [b(1.76, 0.2, 0.78, 0, 0.1, 0, LEATHER, r=0.03), b(1.76, 0.5, 0.2, 0, 0.34, -0.3, LEATHER, r=0.07, turn=[-8, 0, 0]), hit(1.76, 0.42, 0.76, 0, 0, 0), hit(1.76, 0.4, 0.16, 0, 0.42, -0.34)]
    for k in (-1, 1):
        p += [b(0.18, 0.4, 0.76, k * 0.82, 0.2, 0.0, LEATHER, r=0.06), b(0.72, 0.15, 0.56, k * 0.37, 0.29, 0.08, LEATHER, r=0.045), *[cyl(0.045, 0.1, k * 0.78, 0, z, WALNUT) for z in (-0.3, 0.3)]]
        p += [sph(0.02, 0.02, 0.014, k * (0.13 + i * 0.22), 0.6, -0.208, BRASS, sides=6) for i in range(4)]
    # A gray blanket, folded square, and a pillow. He has slept here.
    p += [b(0.4, 0.05, 0.46, -0.5, 0.44, 0.06, "#7c7a70 r0.95", r=0.02), b(0.402, 0.012, 0.05, -0.5, 0.48, 0.2, IVORY), b(0.36, 0.1, 0.3, -0.5, 0.49, 0.02, "#d8d2c0 r0.95", r=0.045)]
    return prop(p, seats=[{"at": [0.1, 0.44, 0.08], "size": [0.6, 0.95, 0.8]}, {"at": [0.58, 0.44, 0.08], "size": [0.4, 0.95, 0.8]}])


def liquor():
    p = [b(1.1, 0.03, 0.46, 0, 0.86, 0, WALNUT, r=0.008), b(1.06, 0.8, 0.018, 0, 0.06, -0.21, WALNUT), b(1.06, 0.02, 0.42, 0, 0.06, 0, WALNUT), b(1.02, 0.018, 0.36, 0, 0.44, -0.02, WALNUT), hit(1.06, 0.85, 0.4, 0, 0, -0.03)]
    p += [b(0.02, 0.8, 0.42, k * 0.53, 0.06, 0, WALNUT) for k in (-1, 1)] + [b(0.04, 0.06, 0.04, x * 0.5, 0, z * 0.18, WALNUT) for x in (-1, 1) for z in (-1, 1)]
    return prop(p, script=S + "liquor")


def pedestal():
    p = [b(0.7, 0.03, 0.44, 0, 0.8, 0, WALNUT, r=0.008), b(0.6, 0.72, 0.36, 0, 0.08, 0, WALNUT, r=0.006, solid=True), b(0.66, 0.08, 0.42, 0, 0, 0, "#2b1d13 r0.6", r=0.006)]
    return prop(p, script=S + "model")


def cabinet():
    p = [b(0.46, 1.36, 0.02, 0, 0, -0.27, SAND), b(0.46, 0.02, 0.56, 0, 1.34, 0, SAND, r=0.004), b(0.46, 0.04, 0.56, 0, 0, 0, SAND)] + [b(0.014, 1.34, 0.56, k * 0.223, 0.01, 0, SAND) for k in (-1, 1)] + [hit(0.46, 1.36, 0.5, 0, 0, -0.03)]
    return prop(p, script=S + "cabinet")


def safe():
    drab = "#5c5b4e r0.5 m0.3"
    p = [b(0.62, 0.05, 0.58, 0, 0.03, 0, drab, r=0.01), b(0.62, 0.05, 0.58, 0, 0.83, 0, drab, r=0.012), b(0.62, 0.8, 0.05, 0, 0.05, -0.265, drab), b(0.5, 0.014, 0.44, 0, 0.45, 0, "#3b3a33 r0.7"), hit(0.62, 0.88, 0.5, 0, 0, -0.04)] + [b(0.05, 0.8, 0.58, k * 0.285, 0.05, 0, drab) for k in (-1, 1)] + [cyl(0.07, 0.03, x * 0.24, 0, z * 0.22, RUBBER) for x in (-1, 1) for z in (-1, 1)]
    p.append(b(0.52, 0.78, 0.01, 0, 0.07, -0.235, "#3b3a33 r0.7"))
    return prop(p, script=S + "safe")


def coat_stand():
    p = [lathe([[0, 0], [0.17, 0], [0.17, 0.025], [0.04, 0.06], [0, 0.06]], 0, 0, 0, WALNUT), cyl(0.036, 1.7, 0, 0.05, 0, WALNUT), sph(0.06, 0.06, 0.06, 0, 1.74, 0, WALNUT, sides=10), hit(0.26, 1.7, 0.26, 0, 0, 0)]
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        x, z = math.cos(a), math.sin(a)
        p.append(tube([[0, 1.55, 0], [0.1 * x, 1.56, 0.1 * z], [0.15 * x, 1.64, 0.15 * z]], 0.01, WALNUT, sides=6))
    return prop(p, script=S + "coat")


def bench():
    p = [s(1.5, 0.05, 0.6, 0, 0.86, 0, PINED, r=0.008), b(1.4, 0.03, 0.5, 0, 0.25, 0, PINED), hit(1.45, 0.86, 0.5, 0, 0, -0.03), b(1.5, 0.12, 0.02, 0, 0.91, -0.29, PINED)] + [b(0.07, 0.86, 0.07, x * 0.68, 0, z * 0.24, PINED) for x in (-1, 1) for z in (-1, 1)]
    p += [lathe([[0, 0], [0.034, 0], [0.034, 0.13], [0.02, 0.15], [0.012, 0.16], [0, 0.16]], -0.62 + i * 0.085, 0.91, -0.18, c) for i, c in enumerate(("#26201c r0.5", "#26201c r0.5", "#7a2a22 r0.5"))]
    p += [b(0.3, 0.16, 0.36, -0.4, 0.28, 0, "#5f6a5a r0.6", r=0.01), b(0.26, 0.1, 0.3, 0.1, 0.28, 0, PINE), *[b(0.36, 0.004, 0.12, 0.5, 0.282 + i * 0.005, 0.02 * i, "#a9a18a r0.7") for i in range(5)]] # A toolbox and used stencils
    return prop(p, script=S + "stencils")


def rug():
    return prop([b(2.5, 0.008, 1.9, 0, 0, 0, "#5a3a2e r0.98", r=0.003), b(2.3, 0.009, 1.7, 0, 0, 0, "#8a7348 r0.98", r=0.003), b(2.2, 0.0095, 1.6, 0, 0, 0, "#4c4136 r0.98", r=0.003)])


PROPS = {
    **{kind: prop(moved(parts, *CENTERS[kind]), merge=True) for kind, parts in STILL},
    "lab_files_marks": prop([], script=S + "marks"),
    "lab_files_crate": prop([], script=S + "crate"),
    "lab_files_crowbar": prop([b(0.16, 0.05, 0.015, 0, 0, 0.0, SAND, r=0.004), b(0.02, 0.02, 0.06, -0.03, 0.01, 0.03, STEEL), b(0.02, 0.02, 0.06, 0.03, 0.01, 0.03, STEEL)], script=S + "crowbar"),
    "lab_files_gate": gate(), "lab_files_bench": bench(),
    "lab_files_stool": prop([lathe([[0, 0], [0.17, 0], [0.18, 0.015], [0.17, 0.05], [0, 0.058]], 0, 0.62, 0, OXBLOOD), hit(0.3, 0.6, 0.3, 0, 0, 0)] + [tube([[0.1 * x, 0.62, 0.1 * z], [0.17 * x, 0, 0.17 * z]], 0.012, STEEL, sides=6) for x in (-1, 1) for z in (-1, 1)] + [b(0.27, 0.012, 0.012, 0, 0.24, k * 0.14, STEEL) for k in (-1, 1)] + [b(0.012, 0.012, 0.27, k * 0.14, 0.24, 0, STEEL) for k in (-1, 1)], seats=[{"at": [0, 0.69, 0], "size": [0.4, 0.72, 0.4]}]),
    "lab_files_chair": folding_chair(), "lab_files_projector_table": projector_table(), "lab_files_projector": prop([], script=S + "projector"), "lab_files_slides": prop([], script=S + "slide_projector"),
    "lab_files_screen": screen(), "lab_files_map": map_board(), "lab_files_lectern": lectern(), "lab_files_film_rack": film_rack(), "lab_files_flag": flag_stand(),
    "lab_files_dimmer": prop([b(0.12, 0.18, 0.02, 0, -0.09, 0.01, IVORY, r=0.008)], script=S + "dimmer"),
    "lab_files_counter": prop([b(1.0, 0.44, 0.04, 0, -0.22, 0.02, "#2b2a27 r0.6", r=0.01), b(1.04, 0.48, 0.02, 0, -0.24, 0.01, WALNUT, r=0.008)], script=S + "counter"),
    "lab_files_water": prop(side_table(0.7, 0.45), script=S + "water"),
    "lab_files_table": prop(side_table(0.5, 0.4), merge=True),
    "lab_files_desk": desk(), "lab_files_swivel": swivel(), "lab_files_wood_chair": wood_chair(), "lab_files_couch": couch(), "lab_files_liquor": liquor(), "lab_files_model": pedestal(), "lab_files_cabinet": cabinet(), "lab_files_safe": safe(),
    "lab_files_globe": prop([lathe([[0, 0], [0.2, 0], [0.2, 0.02], [0.07, 0.06], [0.03, 0.12], [0.025, 0.62], [0, 0.62]], 0, 0, 0, WALNUT), hit(0.36, 0.6, 0.36, 0, 0, 0)], script=S + "globe"),
    "lab_files_porch": prop([b(0.14, 0.24, 0.02, 0, -0.12, 0.01, "#1d1c1a r0.5", r=0.01)], script=S + "porch"),
    "lab_files_coat": coat_stand(), "lab_files_barometer": prop([b(0.15, 0.5, 0.02, 0, -0.25, 0.01, WALNUT, r=0.02), lathe([[0, 0], [0.105, 0], [0.11, 0.02], [0.095, 0.03], [0, 0.03]], 0, -0.03, 0.02, BRASS, turn=[90, 0, 0])], script=S + "barometer"),
    "lab_files_watch": prop([lathe([[0, 0], [0.075, 0], [0.075, 0.012], [0.06, 0.022], [0, 0.022]], 0, 0, 0, WALNUT)], script=S + "watch"),
    "lab_files_rug": rug(),
}


def opens(id, x, y, z, yaw, number, says, inside, size, note="", **k):
    return P(f"files_crate_{id}", "lab_files_crate", x, z, yaw, y=y, number=number, says=says, inside=inside, note=note, wide=size[0], tall=size[1], deep=size[2], **k)


def place():
    (R / "data/secret_lab").mkdir(exist_ok=True)
    (R / "data/secret_lab/files_marks.json").write_text(json.dumps({"marks": [[rn(v) for v in m] for m in MARKS]}) + "\n")
    shelf, small = LEVELS[1], (0.86, 0.68, 0.64)
    north, south = N + 0.02 + 0.84 - 0.36, SO - 0.02 - 0.84 + 0.36
    mid = lambda q: (q[0] + q[1]) / 2
    n, so = [mid(q) for q in NORTH_KEEP], [mid(q) for q in SOUTH_KEEP]
    props = [P(f"files_{kind.removeprefix('lab_files_')}", kind, *CENTERS[kind]) for kind, _ in STILL] + [
        P("files_marks", "lab_files_marks", -14.7, 12.1),
        opens("weather", n[0], shelf, north, 0, "51-012", "WEATHER, ONE DAY OF", "weather", small, "KEEP SHUT"),
        opens("cans", n[1], shelf, north, 0, "53-310", "APPLAUSE, CANNED", "cans", small, "AND RELATED"),
        opens("compasses", n[2], shelf, north, 0, "50-230", "COMPASSES (20)", "compasses", small, "WITHDRAWN"),
        opens("bulb", n[3], shelf, north, 0, "47-019", "BULB, LIT", "bulb", small, "WAS LIT WHEN PACKED"),
        opens("nested", n[4], shelf, north, 0, "47-001", "CRATE", "nested", small, "CONTENTS: CRATE"),
        opens("empty", n[5], shelf, north, 0, "48-017", "NOTHING", "empty", small, "FRAGILE"),
        opens("window", so[0], shelf, south, 180, "54-066", "WINDOW, ONE", "window", (0.96, 0.9, 0.6), "DO NOT LEAN OUT"),
        opens("tune", so[1], shelf, south, 180, "47-088", "WHAT IT HUMMED", "tune", small, "WIND GENTLY"),
        opens("saucer", so[2], shelf, south, 180, "52-009", "SAUCER, TIN", "saucer", small, "SAY SORRY TO BOY"),
        opens("rations", so[3], shelf, south, 180, "55-140", "FOOD, GUESSES AT", "rations", small, "DELL: NOT FOOD"),
        opens("explanations", so[4], shelf, south, 180, "56-002", "EXPLANATIONS, OFFICIAL", "explanations", (1.34, 0.8, 0.64), "USE ONE AT A TIME"),
        opens("practice", so[5], shelf, south, 180, "57-551", "VISITOR, PRACTICE", "practice", (0.96, 0.92, 0.62), "BE POLITE"),
        opens("list", so[6], shelf, south, 180, "62-199", "LIST OF CRATES", "list", (0.86, 0.6, 0.6), "INCLUDES THIS ONE"),
        opens("egg", -16.48, EGG[1], EGG[2], 180, "49-104", "EGG", "egg", (0.92, 0.72, 0.58), "NOT OURS"),
        opens("chair", -13.95, 0, 12.25, 90, "58-040", "CHAIR, 1 OF 40", "chair", (1.3, 1.62, 1.16), "FOR SITTING IN", angle=92),
        opens("hole", -10.75, 0.12, 14.32, 180, "60-007", "HOLE, PORTABLE", "hole", (0.86, 0.56, 0.76), "OPEN SIDE UP", lid=True),
        P("files_crowbar_door", "lab_files_crowbar", -10.95, N, 0, y=1.42), P("files_crowbar_gate", "lab_files_crowbar", W, 12.0, 90, y=1.42),
        P("files_gate", "lab_files_gate", W, 10.96, 90), P("files_bench", "lab_files_bench", -9.92, 10.45, -90), P("files_stool", "lab_files_stool", -10.6, 10.75, 90),
        P("files_inventory", "document", -9.92, 11.03, -90, y=0.912, text="lab_files/inventory"),
        # The briefing room
        P("files_screen", "lab_files_screen", -5.5, 7.4), P("files_table", "lab_files_projector_table", -5.5, 13.35),
        P("files_projector", "lab_files_projector", -5.82, 13.35, 180, y=0.89), P("files_slides", "lab_files_slides", -5.08, 13.35, 180, y=0.89),
        *[P(f"files_chair_{r * 4 + c + 1}", "lab_files_chair", x, 10.15 + r * 0.95, 180 + (r * 5 + c * 3) % 7 - 3) for r in range(3) for c, x in enumerate((-7.55, -6.9, -4.1, -3.45))],
        P("files_lounge", "lounge_chair", -5.5, 9.95, 180), P("files_map", "lab_files_map", -3.75, SO, 180, y=0.72), P("files_film_rack", "lab_files_film_rack", -7.7, 14.62, 180),
        P("files_lectern", "lab_files_lectern", -8.3, 8.6, 25), P("files_flag", "lab_files_flag", -8.95, 7.85, 0), P("files_dimmer", "lab_files_dimmer", -1.6, 9.65, -90, y=1.35), P("files_counter", "lab_files_counter", -9.4, 9.9, 90, y=2.0),
        P("files_water", "lab_files_water", -1.9, 13.2, -90), P("files_signin", "lab_files_table", -9.12, 11.15, 90), P("files_attendance", "document", -9.12, 11.15, 80, y=0.752, text="lab_files/attendance"),
        # The colonel's office
        P("files_rug", "lab_files_rug", 6.75, 10.4), P("files_desk", "lab_files_desk", 6.55, 12.5, 180), P("files_swivel", "lab_files_swivel", 6.55, 13.45, 176), P("files_visitor_chair", "lab_files_wood_chair", 6.95, 11.35, 8),
        P("files_couch", "lab_files_couch", 5.02, 11.15, 90), P("files_liquor", "lab_files_liquor", 8.66, 9.35, -90), P("files_model", "lab_files_model", 8.66, 10.7, -90),
        P("files_cabinet_left", "lab_files_cabinet", 8.6, 11.95, -90, which="left"), P("files_cabinet_right", "lab_files_cabinet", 8.6, 12.44, -90, which="right"), P("files_safe", "lab_files_safe", 8.5, 14.5, 180), P("files_globe", "lab_files_globe", 5.0, 14.4, 160),
        P("files_office_flag", "lab_files_flag", 7.75, 14.62, 180), P("files_porch", "lab_files_porch", 4.6, 9.55, 90, y=1.95), P("files_coat", "lab_files_coat", 8.5, 7.8, -50), P("files_barometer", "lab_files_barometer", 8.9, 8.35, -90, y=1.6),
        P("files_watch", "lab_files_watch", 8.62, 11.95, -90, y=1.36), P("files_watch_card", "document", 8.55, 12.45, -80, y=1.362, text="lab_files/watch_card"),
        P("files_label", "document", -5.45, 13.2, 0, y=0.892, text="lab_files/film_label"),
        P("files_roster", "document", 4.6, 11.15, 90, y=1.62, text="lab_files/roster", standing=True, fixed=True),
    ]
    lights = [Lt("files_aisle_north", -16.5, 10.95, H - 0.02, (1.25, 0.2), 0.45, 5, TUBE), Lt("files_aisle_south", -15.5, 13.45, H - 0.02, (1.25, 0.2), 0.45, 5, TUBE), desk_glow("files_desk_light", 6.0, 12.6, 1.25, 0.5, 2.6), desk_glow("files_porch_light", 4.95, 9.55, 1.9, 0.45, 2.4)]
    return {"props": props, "lights": lights}


VIEWS = [{"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k} for name, x, y, z, yaw, pitch, k in (
    ("aisle", -12.3, 1.67, 10.75, 88, -4, {}), ("south_aisle", -11.2, 1.67, 13.4, 95, -4, {}), ("far_corner", -19.4, 1.67, 12.9, 290, -4, {}), ("chair", -11.0, 1.67, 12.3, 95, -10, {}), ("bench", -11.6, 1.67, 10.7, 270, -14, {}),
    ("screen", -5.5, 1.67, 12.6, 0, 2, {}), ("briefing", -2.0, 1.67, 14.3, 48, -6, {}), ("projectors", -4.6, 1.6, 14.4, 40, -22, {}), ("map", -3.75, 1.75, 12.9, 180, 0, {}), ("lectern", -6.6, 1.67, 10.0, 48, -8, {}),
    ("desk", 6.75, 1.67, 9.3, 180, -10, {}), ("behind_desk", 7.4, 1.67, 14.3, 25, -14, {}), ("office_east", 5.6, 1.67, 11.2, 300, -10, {}), ("safe", 7.9, 1.5, 13.4, 215, -20, {}), ("office_west", 8.3, 1.67, 13.3, 60, -8, {}))]
