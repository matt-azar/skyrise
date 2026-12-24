"""The doll room, on the far side of the house from the nursery."""
import math

from floor_kit import *

from haunted.nursery import BRASS, CEILING, CREAM, IRON, WARM, WOOD, hide, leg, legs, rug, table

W, E, N, S = 12.075, 19.85, 5.075, 14.85 # Faces of the walls.
LACE = "#d8d0bc r1"


def shelves(wide, boards, top):
    """A dresser for dolls: a cupboard base, boards with lace edges, and a cornice."""
    first = boards[0]
    out = [hit(wide, top, 0.36, 0, 0, 0), b(wide, top - 0.04, 0.02, 0, 0, -0.165, "#2c2a30 r0.95"), b(wide, first - 0.1, 0.34, 0, 0.07, 0, WOOD, r=0.006), b(wide + 0.04, 0.07, 0.38, 0, 0, 0, WOOD, r=0.008),
           b(wide + 0.1, 0.04, 0.44, 0, top - 0.05, 0.01, WOOD, r=0.014), b(wide + 0.05, 0.03, 0.4, 0, top - 0.08, 0.0, WOOD, r=0.008)]
    panels = max(2, round(wide / 0.62))
    for i in range(panels):
        w = wide / panels
        x = (i + 0.5) * w - wide / 2
        out += [b(w - 0.09, first - 0.2, 0.012, x, 0.12, 0.172, WOOD, r=0.005), b(w - 0.2, first - 0.31, 0.012, x, 0.175, 0.18, WOOD, r=0.005)]
    for side in (-1, 1):
        out.append(b(0.035, top - first, 0.34, side * (wide / 2 - 0.0175), first - 0.03, 0, WOOD, r=0.005))
    for y in boards:
        out.append(b(wide - 0.04, 0.028, 0.35, 0, y - 0.028, 0.005, WOOD, r=0.004))
        n = int((wide - 0.06) / 0.07)
        for i in range(n):
            out.append(cyl(0.068, 0.002, (i + 0.5) * 0.07 - n * 0.035, y - 0.02 - 0.034, 0.184, LACE, turn=[90, 0, 0]))
        out.append(b(wide - 0.06, 0.022, 0.003, 0, y - 0.024, 0.183, LACE))
    return out


def bench():
    """The hospital's workbench, 0.8 m high: spare arms, eyes in a tray and wigs on blocks, with a board behind."""
    out = [s(1.6, 0.035, 0.55, 0, 0.765, 0, WOOD, r=0.008), b(1.5, 0.1, 0.45, 0, 0.665, 0, WOOD, r=0.006), hit(1.6, 0.8, 0.55, 0, 0, 0), b(1.5, 0.02, 0.45, 0, 0.18, 0, WOOD, r=0.006), *legs(1.42, 0.4, 0.68, 0.07)]
    out += [b(1.6, 0.62, 0.02, 0, 0.8, -0.265, "#c8c0a8 r0.8"), b(1.64, 0.03, 0.05, 0, 1.42, -0.255, WOOD, r=0.008), b(0.6, 0.002, 0.3, 0.05, 0.801, 0.1, "#e4dcc8 r1")]
    skin = "#ecceBc r0.32"
    out.append(b(0.32, 0.02, 0.18, -0.56, 0.8, 0.12, "#8a7a5a r0.9", r=0.004)) # A tray of arms,
    for i in range(6):
        x = -0.68 + i * 0.047
        out += [tube([[x, 0.829, 0.05], [x + 0.004, 0.83, 0.12], [x, 0.829, 0.17]], 0.0085, skin), sph(0.018, 0.012, 0.024, x, 0.822, 0.185, skin, sides=8)]
    out += [b(0.22, 0.012, 0.15, 0.58, 0.8, 0.16, WOOD, r=0.004)] # a tray of eyes,
    for i in range(15):
        x, z = 0.5 + (i % 5) * 0.04, 0.12 + (i // 5) * 0.04
        glass = ["#3a62a0 r0.05", "#5a3a20 r0.05", "#3a6a48 r0.05", "#6a7078 r0.05"][(i * 7) % 4]
        out += [sph(0.02, 0.02, 0.02, x, 0.81, z, "#efece4 r0.05", sides=10), sph(0.011, 0.006, 0.011, x + 0.001 * (i % 3), 0.826, z, glass, sides=8), sph(0.005, 0.004, 0.005, x + 0.001 * (i % 3), 0.8295, z, "#050505 r0.05", sides=6)]
    for i, hair in enumerate(("#8a4422 r0.6", "#c8a050 r0.6", "#241a16 r0.6")): # and three wigs on blocks.
        x = 0.36 + i * 0.14
        out += [lathe([[0, 0], [0.045, 0], [0.045, 0.01], [0.014, 0.018], [0.012, 0.08], [0.02, 0.09], [0, 0.09]], x, 0.8, -0.14, WOOD, sides=14), sph(0.09, 0.11, 0.1, x, 0.88, -0.14, "#c8b08a r0.7"), sph(0.104, 0.085, 0.112, x, 0.915, -0.148, hair)]
        for k in range(7):
            a = math.radians(70 + k * 36.6)
            out.append(sph(0.028, 0.1, 0.028, x + 0.05 * math.cos(a) * 0.98, 0.842, -0.146 - 0.052 * math.sin(a), hair, sides=8))
    # On the board: tools on hooks, two spare legs, and heads that are not finished.
    for i in range(4):
        x = -0.68 + i * 0.1
        out += [tube([[x, 1.32, -0.25], [x, 1.2, -0.245]], 0.007, WOOD), tube([[x, 1.2, -0.245], [x + (0.02 if i % 2 else 0), 1.08, -0.24]], 0.003, IRON), cyl(0.012, 0.012, x, 1.325, -0.248, BRASS, turn=[90, 0, 0])]
    for i in range(3):
        x = 0.42 + i * 0.13
        out += [sph(0.085, 0.105, 0.09, x, 1.24, -0.215, "#ecd8ca r0.35"), sph(0.02, 0.014, 0.01, x - 0.018, 1.292, -0.173, "#1a1210 r1", sides=8), sph(0.02, 0.014, 0.01, x + 0.018, 1.292, -0.173, "#1a1210 r1", sides=8), sph(0.012, 0.014, 0.014, x, 1.27, -0.168, "#ecd8ca r0.35", sides=8), b(0.12, 0.012, 0.09, x, 1.228, -0.215, WOOD)]
    # Below: a basket of odd shoes and a box of sawdust.
    out += [b(0.4, 0.22, 0.32, -0.45, 0.2, 0, "#8a7250 r1", r=0.02), b(0.36, 0.01, 0.28, -0.45, 0.415, 0, "#b09468 r1"), lathe([[0, 0], [0.14, 0], [0.19, 0.18], [0.195, 0.2], [0.17, 0.2], [0.0, 0.1]], 0.35, 0.2, 0, "#7a6038 r1")]
    for i in range(7):
        a = i * 2.4
        out.append(sph(0.05, 0.03, 0.09, 0.35 + 0.09 * math.cos(a), 0.31 + 0.012 * (i % 3), 0.09 * math.sin(a), ["#17130f r0.3", "#6a2420 r0.4", CREAM][i % 3], sides=10))
    return out


def automaton_case():
    """The Writing Boy's cabinet, 0.72 high, with a window onto the wheels that work him."""
    out = [hit(0.62, 0.72, 0.5, 0, 0, 0), b(0.7, 0.07, 0.58, 0, 0, 0, WOOD, r=0.012), b(0.68, 0.035, 0.56, 0, 0.685, 0, WOOD, r=0.012), b(0.64, 0.03, 0.52, 0, 0.655, 0, WOOD, r=0.008), b(0.56, 0.58, 0.02, 0, 0.07, -0.22, WOOD), b(0.02, 0.58, 0.44, -0.28, 0.07, 0, WOOD), b(0.02, 0.58, 0.44, 0.28, 0.07, 0, WOOD), b(0.52, 0.56, 0.01, 0, 0.08, 0.0, "#141012 r0.9")]
    for side in (-1, 1):
        out += [b(0.07, 0.6, 0.05, side * 0.265, 0.06, 0.205, WOOD, r=0.01), leg(side * 0.265, 0.235, 0.6, 0.04, WOOD, 0.06)]
        for k in (-1, 1):
            out.append(sph(0.08, 0.05, 0.08, side * 0.3, -0.0, k * 0.24, WOOD))
    out += [b(0.5, 0.07, 0.04, 0, 0.07, 0.205, WOOD, r=0.006), b(0.5, 0.07, 0.04, 0, 0.59, 0.205, WOOD, r=0.006), b(0.46, 0.46, 0.004, 0, 0.135, 0.2, "#b8c8c8 r0.05 a0.14")]
    for x, y, r, teeth in ((-0.11, 0.28, 0.1, 22), (0.07, 0.36, 0.075, 17), (0.12, 0.22, 0.05, 12), (-0.02, 0.47, 0.05, 12), (-0.15, 0.45, 0.035, 9)):
        points = []
        for i in range(teeth * 2):
            a = math.tau * i / (teeth * 2)
            q = r if i % 2 else r * 0.9
            points.append([q * math.cos(a), q * math.sin(a) + r])
        out += [prism(points, 0.008, x, y - r, 0.08 - r * 0.4, BRASS), cyl(0.02, 0.06, x, y - 0.03, 0.08 - r * 0.4, IRON, turn=[90, 0, 0]), cyl(r * 1.25, 0.002, x, y, 0.0855 - r * 0.4, "#4a3416 r0.6 m0.6", turn=[90, 0, 0])]
    out += [lathe([[0, 0], [0.05, 0], [0.05, 0.004], [0.03, 0.006], [0.05, 0.03], [0.05, 0.034], [0, 0.034]], 0.14, 0.42, 0.08, BRASS, turn=[90, 0, 0])]
    return out


def trunk():
    """Mr. Pocket's trunk, 0.44 high, with labels from everywhere he has played."""
    out = [s(0.86, 0.42, 0.5, 0, 0.0, 0, "#2c2620 r0.7", r=0.012), s(0.88, 0.05, 0.52, 0, 0.39, 0, "#352c24 r0.7", r=0.014)]
    for x in (-0.3, 0, 0.3):
        out += [b(0.04, 0.43, 0.515, x, 0.004, 0, WOOD, r=0.006), b(0.045, 0.054, 0.53, x, 0.389, 0, WOOD, r=0.006)]
    for sx in (-1, 1):
        for y in (0, 0.33):
            out.append(b(0.07, 0.07, 0.52, sx * 0.405, y, 0, BRASS, r=0.01))
        out.append(tube([[sx * 0.44, 0.26, -0.08], [sx * 0.475, 0.23, -0.06], [sx * 0.475, 0.23, 0.06], [sx * 0.44, 0.26, 0.08]], 0.009, "#3a2618 r0.6"))
    out += [b(0.08, 0.1, 0.02, 0.0, 0.34, 0.262, BRASS, r=0.006)]
    for i, (x, y, w, h, c, t) in enumerate(((-0.15, 0.1, 0.16, 0.1, "#a8802e r0.9", 7), (0.14, 0.2, 0.14, 0.09, "#6a2a28 r0.9", -11), (0.17, 0.06, 0.11, 0.08, "#c8bc9c r0.9", 4), (-0.18, 0.24, 0.12, 0.08, "#2c4a5a r0.9", -5))):
        out += [b(w, h, 0.002, x, y, 0.252, c, turn=[0, 0, t]), b(w - 0.03, 0.012, 0.002, x, y + h / 2, 0.2532, "#e8dcc0 r0.9" if i != 2 else "#2a201a r0.9", turn=[0, 0, t]), b(w - 0.06, 0.006, 0.002, x, y + h / 2 - 0.018, 0.2532, "#e8dcc0 r0.9" if i != 2 else "#2a201a r0.9", turn=[0, 0, t])]
    return out


def card_house():
    """A house of cards on the floor that nobody has breathed on."""
    out = []
    card = "#e0d8c4 r0.7"
    y = 0.0
    for row, n in enumerate((4, 3, 2, 1)):
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.062
            for side in (-1, 1):
                out.append(b(0.0012, 0.088, 0.063, x + side * 0.015, y, 0, card, turn=[0, 0, side * 19]))
        if n > 1:
            out += [b(0.089, 0.0012, 0.063, (i - (n - 2) / 2) * 0.062, y + 0.0865, 0, "#7a2622 r0.7") for i in range(n - 1)]
        y += 0.0885
    return out


PROPS = {
    "haunted_nursery_dolls_wide": prop(shelves(2.5, [0.5, 1.12, 1.74], 2.42), script="haunted/nursery/doll_shelf"),
    "haunted_nursery_dolls_low": prop(shelves(2.2, [0.5, 1.12], 1.8), script="haunted/nursery/doll_shelf"),
    "haunted_nursery_dolls_tea": prop(script="haunted/nursery/tea_party"),
    "haunted_nursery_dolls_house": prop([*table(1.78, 1.36, 0.6, thick=0.09), b(1.72, 0.02, 1.3, 0, 0.6, 0, "#2c3a2c r1", r=0.006), hit(1.6, 0.7, 1.2, 0, 0.6, 0)], script="haunted/nursery/dollhouse"),
    "haunted_nursery_dolls_hospital": prop(bench(), script="haunted/nursery/hospital"),
    "haunted_nursery_dolls_pocket": prop(trunk(), script="haunted/nursery/dummy"),
    "haunted_nursery_dolls_writer": prop(automaton_case(), script="haunted/nursery/automaton"),
    "haunted_nursery_dolls_pram": prop(script="haunted/nursery/pram"),
    "haunted_nursery_dolls_rug": prop(rug(3.6, 3.2, "#4a2430 r1", "#a89060 r1", "#2c2a30 r1")),
    "haunted_nursery_dolls_armchair": prop(models=[model("ArmChair_01")], boxes=[hit(0.7, 0.42, 0.66, 0, 0, 0), hit(0.7, 0.6, 0.12, 0, 0.42, -0.3)], seats=[{"at": [0, 0.46, 0.05], "size": [0.55, 0.8, 0.5]}]),
    "haunted_nursery_dolls_tall_table": prop(models=[model("side_table_tall_01")], boxes=[hit(0.34, 0.76, 0.34, 0, 0, 0)]),
    "haunted_nursery_dolls_cards": prop(card_house()),
}

TEA = (15.9, 9.6)
PLACED = on(2,
    P("nursery_dolls_shelf_1", "haunted_nursery_dolls_wide", 15.6, N + 0.19, across=5, width=2.4, family=1, first=0),
    P("nursery_dolls_shelf_2", "haunted_nursery_dolls_low", W + 0.19, 9.7, 90, boards=[0.5, 1.12], across=4, width=2.1, family=2, first=15),
    P("nursery_dolls_tea", "haunted_nursery_dolls_tea", *TEA),
    P("nursery_dolls_invitation", "document", TEA[0] + 0.02, TEA[1] + 0.46, 176, y=0.605, text="haunted_nursery/invitation"),
    hide("nursery_dolls_under_tea", *TEA, 180, "tea", "dolls", "flap", "Lift the tablecloth", [0.62, 0.42, 0.02], [0, 0.36, 0.56], "#d8d0bc r1", [0, 0, 0.85], [0.18, 0.0, 0.6], "Seven crumbs, in a row, by size."),
    P("nursery_dolls_miniature", "haunted_nursery_dolls_house", 16.0, S - 0.72),
    P("nursery_dolls_hospital", "haunted_nursery_dolls_hospital", 18.6, N + 0.29),
    P("nursery_dolls_table", "haunted_nursery_dolls_tall_table", 17.42, N + 0.24),
    P("nursery_dolls_casebook", "document", 17.42, N + 0.24, 172, y=0.765, text="haunted_nursery/casebook"),
    P("nursery_dolls_writer", "haunted_nursery_dolls_writer", E - 0.32, 10.0, -90),
    P("nursery_dolls_pocket", "haunted_nursery_dolls_pocket", 19.0, 14.0, 225),
    P("nursery_dolls_pram", "haunted_nursery_dolls_pram", 13.3, 11.75, 60),
    P("nursery_dolls_rug", "haunted_nursery_dolls_rug", TEA[0] + 0.1, TEA[1] + 0.1),
    P("nursery_dolls_armchair", "haunted_nursery_dolls_armchair", 18.95, 12.2, -110),
    P("nursery_dolls_cards", "haunted_nursery_dolls_cards", 18.1, 8.6, 30),
    *[P(f"nursery_dolls_curtain_{i + 1}", "haunted_nursery_curtains", x, z, yaw, width=1.75, height=3.0, material="haunted_velvet_green", shut=shut) for i, (x, z, yaw, shut) in enumerate(((E, 8.0, -90, False), (E, 12.0, -90, False), (14.0, S, 180, False), (18.0, S, 180, False)))],
    P("nursery_dolls_bracket_1", "haunted_house_bracket", W, 7.5, 90, y=1.8, lit=True),
    P("nursery_dolls_bracket_2", "haunted_house_bracket", E, 10.75, -90, y=1.9, lit=True, shines=True, energy=0.5),
    P("nursery_dolls_bracket_3", "haunted_house_bracket", 17.42, N, y=1.75, lit=True),
    P("nursery_dolls_bracket_4", "haunted_house_bracket", 16.0, S, 180, y=1.95, lit=True),
    P("nursery_dolls_picture_1", "hotel_painting", W, 11.95, 90, y=1.75, work="two_sisters", long=0.85),
    P("nursery_dolls_picture_2", "hotel_painting", E, 6.45, -90, y=1.85, work="berceuse", long=0.8),
    P("nursery_dolls_web_1", "haunted_nursery_web_big", E - 0.01, N + 0.01, 270, y=CEILING - 0.14),
    P("nursery_dolls_web_2", "haunted_nursery_web", W + 0.01, S - 0.01, 90, y=CEILING - 0.14),
    P("nursery_dolls_veiled_words", "haunted_nursery_veiled", 13.0, S, 180, y=1.3, text="we counted you\nwhen you came in", height=0.07),
)
LIGHTS = on(2,
    Lt("nursery_dolls_glow_1", W + 0.35, 7.5, 2.0, e=0.45, r=5.5, c=WARM, panel=False),
    Lt("nursery_dolls_glow_2", E - 0.35, 10.75, 2.1, e=0.4, r=6, c=WARM, panel=False),
    Lt("nursery_dolls_glow_3", 17.42, N + 0.35, 2.0, e=0.5, r=5.5, c=WARM, panel=False),
    Lt("nursery_dolls_glow_4", 16.0, S - 0.35, 2.15, e=0.5, r=6, c=WARM, panel=False),
)
VIEWS = [{"name": "haunted_nursery_dolls", "level": 67, "at": [12.8, 1.67, 14.1], "yaw": -45, "pitch": -8, "fov": 80}, {"name": "haunted_nursery_dolls_back", "level": 67, "at": [18.6, 1.67, 7.0], "yaw": 146, "pitch": -10, "fov": 80}]
