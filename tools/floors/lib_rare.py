"""Miss Sorrel's rare books room. Scripts are game/props/lib/rare_*.gd, and the desks extend LibRareBench."""
import math

from lib_kit import *

GREEN, FELT = "#4a6b60 r0.6 m0.4", "#d8cdb2 r1"
GLASS, SHADE = "#dfeaf0 r0.05 a0.1", "#2f56b0 r0.2 g0.7"


def slope(w, points, x, z, mat=OAK):
    """A board with this side view, as [z, y], back to front, running along x."""
    return prism([[-p[0], p[1]] for p in points], w, x, 0, z, mat, turn=[0, 90, 0])


def desk(w, d, angle, high, at_z, deep, flat=None, drawers=2):
    """A table whose top has a sloping board: its surface passes through [z at_z, y high] and is `deep` long."""
    rise = math.tan(math.radians(angle))
    top = flat or high - deep / 2 * rise - 0.02
    back, front = at_z - deep / 2, at_z + deep / 2
    q = [hit(w, top, d, 0, 0, 0), b(w, 0.035, d, 0, top - 0.035, 0, OAK, r=0.006), b(w - 0.1, 0.12, d - 0.08, 0, top - 0.155, 0, OAK_DARK),
         slope(w - 0.12, [[back, top], [front, top], [front, high - deep / 2 * rise], [back, high + deep / 2 * rise]], 0, 0)]
    for x in (-1, 1):
        for z in (-1, 1):
            q.append(lathe([[0, 0], [0.028, 0], [0.03, 0.03], [0.02, 0.06], [0.034, 0.12], [0.02, top * 0.45], [0.036, top - 0.2], [0.036, top - 0.04], [0, top - 0.04]], x * (w / 2 - 0.07), 0, z * (d / 2 - 0.06), OAK_DARK, sides=12))
        q.append(b(0.035, 0.035, d - 0.12, x * (w / 2 - 0.07), 0.14, 0, OAK_DARK))
    for i in range(drawers):
        x = (i - (drawers - 1) / 2) * (w - 0.2) / drawers
        q += [b((w - 0.26) / drawers, 0.085, 0.012, x, top - 0.14, d / 2 - 0.04, OAK), sph(0.024, 0.024, 0.024, x, top - 0.11, d / 2 - 0.02, BRASS, sides=10)]
    return q


def lamp(x, y, z, s=1.0):
    """A low brass lamp under a lapis glass shade."""
    return [lathe([[0, 0], [0.075 * s, 0], [0.078 * s, 0.012], [0.03 * s, 0.03], [0.011, 0.05], [0.011, 0.26 * s], [0.02, 0.28 * s], [0, 0.29 * s]], x, y, z, BRASS, sides=20),
            lathe([[0.118 * s, 0], [0.122 * s, 0.004], [0.1 * s, 0.055 * s], [0.05 * s, 0.09 * s], [0.022, 0.1 * s], [0, 0.1 * s]], x, y + 0.235 * s, z, SHADE, sides=24), sph(0.05, 0.06, 0.05, x, y + 0.235 * s, z, GLOW, sides=10),
            sph(0.02, 0.028, 0.02, x, y + 0.333 * s, z, BRASS, sides=8)]


def lattice(w, y0, y1, z, step=0.16, r=0.0045):
    """Slanted wires both ways inside a frame w wide."""
    q, tall = [], y1 - y0
    c = -tall
    while c < w:
        for way in (1, -1):
            a, e = max(0, c), min(w, c + tall)
            if e - a > 0.03:
                q.append(tube([[way * (a - w / 2), y0 + a - c, 0], [way * (e - w / 2), y0 + e - c, 0]], r, GREEN, z=z, sides=5))
        c += step
    return q


def screen(w):
    n = 3
    q = [hit(w, 2.3, 0.09, 0, 0, 0), b(w, 0.16, 0.09, 0, 0, 0, OAK_DARK), b(w, 0.05, 0.07, 0, 0.84, 0, OAK), b(w + 0.06, 0.05, 0.13, 0, 2.25, 0, OAK, r=0.01), b(w, 0.09, 0.07, 0, 2.16, 0, OAK_DARK)]
    for i in range(n + 1):
        x = (i / n - 0.5) * (w - 0.08)
        q += [b(0.08, 2.2, 0.08, x, 0, 0, OAK), sph(0.09, 0.09, 0.09, x, 2.3, 0, GILT, sides=12)]
    for i in range(n):
        x, bay = ((i + 0.5) / n - 0.5) * (w - 0.08), (w - 0.08) / n - 0.08
        q += [b(bay, 0.7, 0.025, x, 0.15, 0, OAK), b(bay - 0.16, 0.5, 0.04, x, 0.25, 0, OAK_DARK, r=0.008)]
        for wire in lattice(bay, 0.89, 2.16, 0):
            wire["at"][0] = rn(wire["at"][0] + x)
            q.append(wire)
        q.append(cyl(0.2, 0.012, x, 1.5, 0, GILT, turn=[90, 0, 0]))
        q.append(cyl(0.165, 0.016, x, 1.498, 0, LAPIS_DARK, turn=[90, 0, 0]))
        q += [b(0.045, 0.07, 0.022, x, 1.468, 0, GILT), b(0.07, 0.01, 0.026, x, 1.455, 0, GILT), b(0.07, 0.01, 0.026, x, 1.54, 0, GILT)]
    return q


def panels(w, h=1.08):
    n = max(1, round(w / 0.62))
    q = [b(w, h, 0.02, 0, 0, 0.002, OAK), b(w, 0.14, 0.035, 0, 0, 0, OAK_DARK), b(w, 0.05, 0.06, 0, h, 0.005, OAK_DARK, r=0.01)]
    for i in range(n):
        x = ((i + 0.5) / n - 0.5) * w
        q.append(b(w / n - 0.13, h - 0.38, 0.016, x, 0.25, 0.012, OAK_DARK, r=0.006))
    return q


island = [hit(1.5, 0.9, 1.5, 0, 0, 0), slope(1.5, [[-0.75, 0], [0.75, 0], [0.75, 0.03], [0.25, 0.155], [-0.25, 0.155], [-0.75, 0.03]], 0, 0)]
island[-1]["at"][1] = 0.83
island += [b(1.56, 0.04, 1.56, 0, 0.79, 0, OAK_DARK, r=0.01), b(1.36, 0.12, 1.36, 0, 0.68, 0, OAK), b(1.34, 0.06, 1.34, 0, 0.0, 0, OAK_DARK), b(1.1, 0.62, 1.1, 0, 0.06, 0, OAK)]
for sx in (-1, 1):
    for sz in (-1, 1):
        island.append(lathe([[0, 0], [0.06, 0], [0.065, 0.05], [0.04, 0.1], [0.055, 0.3], [0.036, 0.55], [0.06, 0.66], [0.06, 0.73], [0, 0.73]], sx * 0.64, 0.06, sz * 0.64, OAK_DARK, sides=16))
    for k in (-0.27, 0.27):
        island += [b(0.44, 0.42, 0.02, k, 0.15, sx * 0.555, OAK_DARK), b(0.02, 0.42, 0.44, sx * 0.555, 0.15, k, OAK_DARK)]
island += lamp(-0.45, 0.985, 0) + lamp(0.45, 0.985, 0) + [b(0.36, 0.006, 0.3, 0, 0.985, 0, LAPIS)]

lectern = [hit(1.75, 1.1, 0.4, 0, 0, -0.02), b(1.8, 0.1, 0.5, 0, 0, 0, OAK_DARK), b(1.7, 0.05, 0.42, 0, 0.42, -0.02, OAK), slope(1.8, [[-0.2, 1.10], [0.22, 0.86], [0.25, 0.9], [0.23, 0.93], [-0.18, 1.165]], 0, 0), b(1.8, 0.4, 0.04, 0, 1.0, -0.21, OAK, r=0.01), b(1.8, 0.05, 0.1, 0, 1.4, -0.2, OAK_DARK, r=0.015)]
for x in (-0.87, 0.87):
    lectern += [b(0.06, 1.12, 0.4, x, 0, -0.02, OAK), b(0.05, 0.05, 0.34, x, 0.6, 0.15, GREEN)]
lectern += [tube([[-0.9, 0.62, 0.3], [0.9, 0.62, 0.3]], 0.011, IRON), sph(0.05, 0.05, 0.05, -0.91, 0.595, 0.3, IRON), sph(0.05, 0.05, 0.05, 0.91, 0.595, 0.3, IRON), b(1.7, 0.03, 0.03, 0, 0.885, 0.24, OAK_DARK)]
for i in range(3): # Books lying on the shelf below, too worn to stand
    lectern.append(b(0.26, 0.07, 0.32, -0.5 + i * 0.5, 0.47, -0.02, LEATHER, r=0.01))

vitrine = [hit(2.2, 0.98, 0.64, 0, 0, 0), b(2.2, 0.08, 0.62, 0, 0, 0, OAK_DARK), b(2.24, 0.06, 0.66, 0, 0.76, 0, OAK, r=0.008), b(2.16, 0.03, 0.58, 0, 0.82, 0, LAPIS_DARK), b(2.18, 0.004, 0.6, 0, 0.978, 0, GLASS)]
vitrine += [b(2.22, 0.14, 0.018, 0, 0.82, z, OAK) for z in (-0.311,)] + [b(2.22, 0.022, 0.022, 0, 0.962, z, BRASS) for z in (-0.31, 0.31)] + [b(0.022, 0.022, 0.62, x, 0.962, 0, BRASS) for x in (-1.1, 1.1)]
vitrine += [b(2.18, 0.14, 0.004, 0, 0.82, 0.311, GLASS), b(0.004, 0.14, 0.62, -1.1, 0.82, 0, GLASS), b(0.004, 0.14, 0.62, 1.1, 0.82, 0, GLASS)]
for x in (-1.04, 0, 1.04):
    for z in (-0.25, 0.25):
        vitrine.append(lathe([[0, 0], [0.04, 0], [0.028, 0.08], [0.036, 0.3], [0.024, 0.5], [0.042, 0.68], [0, 0.68]], x, 0.08, z, OAK, sides=12))
vitrine += [b(0.31, 0.006, 0.43, -0.78, 0.85, 0.0, FELT), b(0.24, 0.006, 0.37, -0.1325, 0.85, 0.0, FELT)]

sorrel = [hit(1.3, 0.77, 0.58, 0, 0, 0), b(1.34, 0.035, 0.62, 0, 0.735, 0, OAK, r=0.006), b(1.26, 0.13, 0.02, 0, 0.6, -0.28, OAK_DARK), b(0.77, 0.15, 0.54, -0.23, 0.575, 0, OAK), b(0.06, 0.15, 0.54, 0.61, 0.575, 0, OAK), b(1.26, 0.02, 0.56, 0, 0.56, 0, OAK_DARK), b(0.55, 0.006, 0.36, 0.2, 0.77, 0.05, LAPIS)]
for x in (-0.58, 0.58):
    for z in (-0.23, 0.23):
        sorrel.append(lathe([[0, 0], [0.03, 0], [0.02, 0.06], [0.034, 0.3], [0.022, 0.45], [0.036, 0.57], [0, 0.57]], x, 0, z, OAK_DARK, sides=12))
sorrel += lamp(-0.5, 0.77, -0.16, 0.9) + [cyl(0.07, 0.09, 0.52, 0.77, -0.18, LAPIS)] + [cyl(0.006, 0.17, 0.51 + i * 0.012, 0.78, -0.19 + i % 2 * 0.02, "#b08c46 r0.6", turn=[4 * i - 6, 0, 8 - 5 * i]) for i in range(4)]

frames = []
for i in range(8):
    x, y = (i % 4 - 1.5) * 0.38, (0.5 - i // 4) * 0.4
    frames += [b(0.29, 0.29, 0.012, x, y - 0.145, 0.004, LAPIS_DARK)] + [b(0.33, 0.025, 0.03, x, y + o, 0.015, GILT, r=0.004) for o in (0.14, -0.165)] + [b(0.025, 0.28, 0.03, x + o, y - 0.14, 0.015, GILT, r=0.004) for o in (-0.1525, 0.1525)]

stool = [hit(0.36, 0.5, 0.36, 0, 0, 0), lathe([[0, 0.46], [0.17, 0.46], [0.185, 0.475], [0.18, 0.5], [0.12, 0.515], [0, 0.518]], 0, 0, 0, LEATHER, sides=20)] + [tube([[0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.09 * math.cos(a), 0.47, 0.09 * math.sin(a)]], 0.014, OAK_DARK) for a in (0.8, 2.37, 3.94, 5.5)] + [tube([[0.13 * math.cos(a / 6 * math.pi), 0.2, 0.13 * math.sin(a / 6 * math.pi)] for a in range(13)], 0.008, GREEN, sides=6)]

lantern = [tube([[0, 0.42, 0], [0, 1.5, 0]], 0.006, IRON, sides=5), lathe([[0.02, 0.44], [0.12, 0.34], [0.15, 0.33], [0.14, 0.32], [0, 0.32]], 0, 0, 0, GREEN, sides=6), lathe([[0, 0], [0.09, 0.0], [0.11, 0.03], [0, 0.03]], 0, 0, 0, GREEN, sides=6), lathe([[0.075, 0.03], [0.115, 0.32]], 0, 0, 0, "#ffd9a0 r0.3 g1.1", sides=6)]
for k in range(6):
    a = k * math.pi / 3
    lantern.append(tube([[0.098 * math.sin(a), 0.03, 0.098 * math.cos(a)], [0.138 * math.sin(a), 0.325, 0.138 * math.cos(a)]], 0.005, GREEN, sides=5))

watermarks = desk(1.2, 0.62, 6, 0.846, 0.0, 0.5)
tilt = math.tan(math.radians(6))
watermarks += [slope(0.28, [[-0.18, 0.84], [0.18, 0.84], [0.18, 0.8535 - 0.18 * tilt], [-0.18, 0.8535 + 0.18 * tilt]], 0.12, 0, "#fff0cc r0.4 g1.4"), slope(0.29, [[-0.16, 0.84], [0.16, 0.84], [0.16, 0.8685 - 0.16 * tilt], [-0.16, 0.8685 + 0.16 * tilt]], -0.366, 0, "#cfbd90 r0.95"), slope(0.31, [[-0.17, 0.84], [0.17, 0.84], [0.17, 0.853 - 0.17 * tilt], [-0.17, 0.853 + 0.17 * tilt]], -0.366, 0, LAPIS)]
watermarks += [slope(0.24, [[-0.16, 0.84], [0.16, 0.84], [0.16, 0.858 - 0.16 * tilt + k * 0.003], [-0.16, 0.858 + 0.16 * tilt + k * 0.003]], 0.42 + k * 0.008, 0, "#d9c9a0 r0.95") for k in range(3)]

PROPS = {
    "lib_rare_island": prop(island), "lib_rare_codex": prop([], script="lib/rare_codex"), "lib_rare_screen": prop(screen(3.5)), "lib_rare_stool": prop(stool, seats=[{"at": [0, 0.52, 0], "size": [0.4, 0.6, 0.4]}]), "lib_rare_lantern": prop(lantern),
    "lib_rare_panel_long": prop(panels(4.0)), "lib_rare_panel": prop(panels(2.0)), "lib_rare_panel_low": prop(panels(1.0)),
    "lib_rare_case": case(3, 7), "lib_rare_grille": prop([], script="lib/rare_grille"),
    "lib_rare_palimpsest": prop(desk(1.05, 0.66, 16, 0.823, 0.02, 0.46, drawers=1) + [tube([[0.45, 0.72, -0.25], [0.45, 1.2, -0.25], [0.3, 1.24, -0.2]], 0.008, BRASS)], script="lib/rare_palimpsest"),
    "lib_rare_gilding": prop(desk(1.5, 0.72, 8, 0.784, 0.03, 0.52, drawers=3), script="lib/rare_gilding"), "lib_rare_frames": prop(frames, script="lib/rare_frames"),
    "lib_rare_mender": prop(desk(1.75, 0.72, 8, 0.784, 0.04, 0.52, drawers=3) + [slope(0.98, [[-0.22, 0.78], [0.3025, 0.7], [0.3025, 0.7862 - 0.26 * math.tan(math.radians(8))], [-0.22, 0.7862 + 0.26 * math.tan(math.radians(8))]], 0, 0, "#33473f r0.95")] + lamp(-0.74, 0.76, -0.18, 1.0), script="lib/rare_mender"),
    "lib_rare_sealing": prop([hit(0.95, 0.76, 0.56, 0, 0, 0), b(0.95, 0.035, 0.56, 0, 0.735, 0, OAK, r=0.006), b(0.88, 0.1, 0.48, 0, 0.635, 0, OAK_DARK), b(0.6, 0.005, 0.36, 0, 0.77, 0.04, "#33473f r0.95")] + [lathe([[0, 0], [0.026, 0], [0.018, 0.06], [0.03, 0.4], [0.034, 0.64], [0, 0.64]], x, 0, z, OAK_DARK, sides=12) for x in (-0.41, 0.41) for z in (-0.22, 0.22)], script="lib/rare_sealing"),
    "lib_rare_postbox": prop([hit(0.3, 0.42, 0.14, 0, -0.21, 0.07)], script="lib/rare_postbox"),
    "lib_rare_press": prop([hit(0.42, 0.92, 0.4, 0, 0, 0), b(0.44, 0.03, 0.4, 0, 0.89, 0, OAK, r=0.006), b(0.36, 0.1, 0.32, 0, 0.79, 0, OAK_DARK), b(0.36, 0.025, 0.32, 0, 0.3, 0, OAK)] + [b(0.03, 0.89, 0.03, x, 0, z, OAK_DARK) for x in (-0.18, 0.18) for z in (-0.155, 0.155)] + [b(0.2, 0.05, 0.26, 0.02, 0.325 + 0.05 * k, 0, m, r=0.006) for k, m in enumerate((LEATHER, LAPIS, "#5a2a1f r0.7", CREAM))], script="lib/rare_press"),
    "lib_rare_watermarks": prop(watermarks, script="lib/rare_watermarks"), "lib_rare_counter": prop([], script="lib/rare_counter"),
    "lib_rare_reading_desk": prop(desk(2.0, 0.78, 12, 0.79, 0.04, 0.56, drawers=3)),
    "lib_rare_lectern": prop(lectern, script="lib/rare_chained"), "lib_rare_vitrine": prop(vitrine, script="lib/rare_vitrine"), "lib_rare_sorrel": prop(sorrel, script="lib/rare_sorrel"),
    "lib_rare_visitors": prop([hit(0.6, 0.9, 0.42, 0, 0, 0), b(0.56, 0.05, 0.42, 0, 0, 0, OAK_DARK, r=0.01), lathe([[0, 0], [0.12, 0], [0.08, 0.06], [0.045, 0.14], [0.06, 0.4], [0.04, 0.6], [0.07, 0.8], [0, 0.8]], 0, 0.05, 0, OAK, sides=20), slope(0.62, [[-0.2, 0.84], [0.22, 0.84], [0.22, 0.877], [0.205, 0.90], [0.19, 0.872], [-0.2, 0.983]], 0, 0, OAK_DARK), sph(0.05, 0.04, 0.05, 0.27, 0.97, -0.14, LAPIS_DARK)], script="lib/rare_visitors"),
    "lib_rare_air": prop([], script="lib/rare_air"), "lib_rare_gate": prop([], script="lib/rare_gate"), "lib_rare_lamp": prop(lamp(0, 0, 0)),
    "lib_rare_chair": prop([hit(0.44, 0.45, 0.42, 0, 0, 0), b(0.44, 0.04, 0.42, 0, 0.42, 0, OAK, r=0.01), b(0.38, 0.03, 0.36, 0, 0.455, 0.01, LAPIS, r=0.012), b(0.4, 0.07, 0.03, 0, 0.93, -0.2, OAK, r=0.01), b(0.34, 0.04, 0.02, 0, 0.62, -0.2, OAK)] + [b(0.035, 0.98 if z < 0 else 0.42, 0.035, x, 0, z, OAK_DARK) for x in (-0.195, 0.195) for z in (-0.195, 0.185)] + [b(0.02, 0.28, 0.012, x, 0.65, -0.2, OAK_DARK) for x in (-0.1, 0, 0.1)], seats=[{"at": [0, 0.485, 0.02], "size": [0.46, 0.9, 0.46]}]),
    "lib_rare_beam": prop([b(11.9, 0.16, 0.18, 0, 0, 0, OAK_DARK), b(11.9, 0.03, 0.22, 0, -0.003, 0, OAK)]),
}


def codex(id, book, x, z, yaw, y=0.918, high=0.052, lean=14): return P(id, "lib_rare_codex", x, z, yaw, y=y, codex=book, lean=lean, high=high)


def place():
    out = [P("rare_island_west", "lib_rare_island", 12.3, -9.8), P("rare_island_east", "lib_rare_island", 15.9, -9.8),
        codex("rare_belles", "belles", 12.3, -9.3, 0), codex("rare_apocalypse", "apocalypse", 12.3, -10.3, 180), codex("rare_shahnama", "shahnama", 15.9, -9.3, 0), codex("rare_jeanne", "jeanne", 15.9, -10.3, 180)]
    # North wall, under the windows
    out += [P("rare_palimpsest", "lib_rare_palimpsest", 9.25, -14.4), P("rare_press", "lib_rare_press", 11.0, -14.5), P("rare_gilding", "lib_rare_gilding", 14.0, -14.36), P("rare_stool_gilding", "lib_rare_stool", 15.15, -14.3),
        P("rare_mender", "lib_rare_mender", 16.75, -14.36), P("rare_sealing", "lib_rare_sealing", 19.1, -14.4), P("rare_postbox", "lib_rare_postbox", 18.32, -14.85, y=1.45)]
    # West wall
    out += [P("rare_desk", "lib_rare_reading_desk", 8.55, -12.2, 90), codex("rare_voynich", "voynich", 8.59, -11.95, 90, y=0.785, high=0.05, lean=12), P("rare_solutions", "document", 8.55, -11.42, 90, y=0.8, text="lib_rare/solutions"),
        P("rare_counter", "lib_rare_counter", 8.55, -12.85, 90, y=0.78), P("rare_desk_lamp", "lib_rare_lamp", 8.26, -12.4, y=0.8), P("rare_stool_desk", "lib_rare_stool", 8.5, -13.5),
        P("rare_watermarks", "lib_rare_watermarks", 8.45, -10.3, 90), P("rare_frames", "lib_rare_frames", 8.1, -10.3, 90, y=1.95), P("rare_visitors", "lib_rare_visitors", 8.42, -6.2, 90)]
    # South wall
    out += [P("rare_gate", "lib_rare_gate", 9.6, -5.13), P("rare_air", "lib_rare_air", 11.25, -5.1, 180, y=1.85), P("rare_rules", "document", 11.25, -5.12, 180, y=1.45, text="lib_rare/rules", standing=True, fixed=False),
        P("rare_lectern", "lib_rare_lectern", 12.75, -5.35, 180), P("rare_chains", "document", 12.75, -5.13, 180, y=1.56, text="lib_rare/chains", standing=True), P("rare_vitrine", "lib_rare_vitrine", 15.05, -5.45, 180), P("rare_cases", "document", 15.05, -5.1, 180, y=1.35, text="lib_rare/cases", standing=True),
        P("rare_sorrel", "lib_rare_sorrel", 17.05, -6.0, 180), P("rare_sorrel_chair", "lib_rare_chair", 17.05, -5.42, 180)]
    # East wall, behind the screens
    out += [P("rare_screen_north", "lib_rare_screen", 17.95, -12.3, 90), P("rare_screen_south", "lib_rare_screen", 17.95, -7.2, 90)]
    for n, z in ((1, -11.9), (2, -7.1)):
        out += [P(f"rare_case_{n}", "lib_rare_case", 19.66, z, 270, bays=3, shelves=7, case_id=f"rare_case_{n}", number=40 + n), P(f"rare_grille_{n}", "lib_rare_grille", 19.45, z, 270, bays=3)]
    out += [P("rare_stool_aisle", "lib_rare_stool", 18.35, -5.6), P("rare_stool_west", "lib_rare_stool", 10.9, -9.8), P("rare_stool_middle", "lib_rare_stool", 14.1, -9.8)]
    # Oak along the walls, beams, and lanterns
    out += [P("rare_panel_north_1", "lib_rare_panel_long", 10.15, -14.85), P("rare_panel_north_2", "lib_rare_panel_long", 14.15, -14.85), P("rare_panel_north_3", "lib_rare_panel_long", 17.83, -14.85), P("rare_panel_west_1", "lib_rare_panel_long", 8.1, -12.85, 90), P("rare_panel_west_2", "lib_rare_panel_low", 8.1, -10.35, 90) , P("rare_panel_west_3", "lib_rare_panel_low", 8.1, -9.35, 90), P("rare_panel_west_4", "lib_rare_panel", 8.1, -6.1, 90),
        P("rare_panel_south_1", "lib_rare_panel_long", 13.0, -5.1, 180), P("rare_panel_south_2", "lib_rare_panel_long", 17.0, -5.1, 180), P("rare_panel_south_3", "lib_rare_panel_low", 19.35, -5.1, 180)]
    out += [P(f"rare_beam_{i}", "lib_rare_beam", 14.0, z, y=4.0) for i, z in enumerate((-13.2, -10.6, -8.0, -5.8))]
    out += [P(f"rare_lantern_{i}", "lib_rare_lantern", x, z, y=2.55) for i, (x, z) in enumerate(((10.2, -7.2), (14.1, -7.3), (14.1, -12.4), (18.7, -9.7)))]
    lights = [glow("rare_lamp_west", 12.3, -9.8, 1.5, 0.55, 3.4), glow("rare_lamp_east", 15.9, -9.8, 1.5, 0.55, 3.4), glow("rare_light_door", 10.2, -7.2, 2.4, 0.5, 4), glow("rare_light_south", 14.1, -7.3, 2.4, 0.5, 4), glow("rare_light_north", 14.1, -12.4, 2.4, 0.5, 4),
        glow("rare_light_aisle", 18.7, -9.7, 2.4, 0.6, 4.5), glow("rare_light_desk", 8.6, -12.4, 1.2, 0.35, 2), glow("rare_light_mender", 16.0, -14.4, 1.2, 0.3, 1.8), glow("rare_light_sorrel", 17.5, -5.9, 1.2, 0.3, 1.8)]
    return {"props": on(HIGH, *out), "lights": on(HIGH, *lights)}


def view(name, x, z, yaw, pitch=-8, **k): return {"name": name, "level": 29, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [view("door", 9.5, -5.7, 320), view("map_door", 8.6, -7.9, 290), view("east", 16.9, -9.6, 270, 0), view("north", 14.0, -8.2, 0), view("south", 14.0, -11.6, 180), view("west", 10.8, -11.5, 90), view("aisle", 18.7, -9.6, 0),
    view("mender_wall", 16.6, -12.2, 0, -14), view("seal_corner", 18.8, -12.8, 340, -14), view("gate", 10.4, -8.0, 170, -4), view("air", 11.2, -6.4, 180, 0), view("sorrel", 16.9, -7.4, 180, -24)]
NODES = {"belles": "RareBelles/Body", "apocalypse": "RareApocalypse/Body", "shahnama": "RareShahnama/Body", "jeanne": "RareJeanne/Body", "voynich": "RareVoynich/Body", "gilding": "RareGilding", "palimpsest": "RarePalimpsest", "mender": "RareMender", "sealing": "RareSealing",
    "press": "RarePress", "watermarks": "RareWatermarks", "counter": "RareCounter", "vitrine": "RareVitrine", "visitors": "RareVisitors"}
FIELDS = {**dict.fromkeys(("belles", "apocalypse", "shahnama", "jeanne", "voynich"), 40), "palimpsest": 44, "mender": 42, "counter": 42, "visitors": 44}
VIEWS += [{"name": f"use_{name}", "level": 29, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True, "fov": FIELDS.get(name, 46)} for name, node in NODES.items()]
