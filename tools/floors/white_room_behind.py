"""The staff's side: the gallery behind the mirror, the stores and the drawing office."""
from floor_kit import *
from made_things import carton, file_box, nearest_cover, standing_book

DARK, MID, PALE, GOLD = "#3a464e r0.55", "#56656e r0.5", "#98a5a8 r0.6", "#b89c62 r0.35 m0.35"
WHITE, TOP, WARM, COOL = "#e6e8e0 r0.45", "#b7c1c1 r0.55", "#ffdcae", "#cfe2f2"
HANG = 2.55  # The height of the hanging lamps' rims.


def script(name):
    return f"white_room/behind_{name}"


def leg(x, z, h, mat=MID, w=0.045):
    return b(w, h, w, x, 0, z, mat, r=0.012)


def table(w, d, h, mat=TOP, extra=(0.12, 0.0)):
    """A table with the usual four legs, and a fifth."""
    legs = [(x * (w / 2 - 0.08), z * (d / 2 - 0.08)) for x in (-1, 1) for z in (-1, 1)] + [extra]
    return [s(w, 0.04, d, 0, h - 0.04, 0, mat, r=0.014), b(w - 0.1, 0.07, d - 0.1, 0, h - 0.11, 0, DARK), *[leg(x, z, h - 0.05) for x, z in legs]]


def shelves(w, h, d, heights, mat=MID):
    return [s(0.04, h, d, x, 0, 0, mat, r=0.008) for x in (-w / 2, w / 2)] + [s(w, 0.03, d, 0, y - 0.03, 0, mat, r=0.006) for y in heights] + [b(w, h, 0.02, 0, 0, -d / 2 + 0.01, DARK)]


# The script puts a title on each spine, in this order.
TITLES = ["#7a2f2a", "#2f4a66", "#4b5a3a", "#4b5a3a", "#23272c", "#a8402c", "#b59a68", "#3f7a86", "#5a4a66", "#7d7a6c", "#8a5a34", "#39424a"]


def stock():
    """Two rows of books. Their sizes and places are also in behind_books.gd."""
    parts = []
    for row in range(2):
        for i in range(len(TITLES) * 2):
            k = (i * 5 + row * 7) % len(TITLES)
            parts += standing_book(0.041, round(0.22 + 0.05 * (k * 0.37 % 1.0), 4), 0.17, (i - len(TITLES) + 0.5) * 0.043, (0.92, 1.38)[row], 0.03, nearest_cover(TITLES[k]), "plain" if k % 3 else "bands")
    return parts


def crate(x, y, z, w=0.64, h=0.3, d=0.48):
    wood = "#8a8578 r0.85"
    parts = [s(w, 0.02, d, x, y, z, wood)]
    for i in range(3):
        for side in (-1, 1):
            parts += [b(w, 0.08, 0.016, x, y + 0.01 + i * 0.097, z + side * d / 2, wood), b(0.016, 0.08, d, x + side * w / 2, y + 0.01 + i * 0.097, z, wood)]
    parts += [b(0.03, h, 0.03, x + a * (w / 2 - 0.02), y, z + c * (d / 2 - 0.02), wood) for a in (-1, 1) for c in (-1, 1)]
    return parts + [hit(w, h, d, x, y, z)]


CHAIR = 0.63  # A little too high.
KINDS = {
    "wr_behind_chair": prop([
        b(0.36, 0.05, 0.4, 0, CHAIR - 0.05, 0, "#4b6a72 r0.85", r=0.022), hit(0.36, CHAIR, 0.4, 0, 0, 0),
        *[leg(x, z, CHAIR - 0.04, PALE, 0.03) for x, z in ((-0.15, -0.17), (0.15, -0.17), (-0.15, 0.17), (0.15, 0.17), (0.0, 0.02))],
        *[b(0.03, 0.98, 0.03, x, CHAIR - 0.03, -0.185, PALE, r=0.01) for x in (-0.15, 0.15)],
        *[b(0.28, 0.05, 0.02, 0, CHAIR + y, -0.185, PALE, r=0.008) for y in (0.24, 0.44, 0.64, 0.84)],
        *[b(0.3, 0.02, 0.02, 0, 0.22, z, PALE) for z in (-0.17, 0.17)],
    ], seats=[{"at": [0, CHAIR, 0.02], "size": [0.52, 1.5, 0.52]}]),
    "wr_behind_console": prop([
        s(3.4, 0.62, 0.34, 0, 0.06, -0.04, DARK, r=0.02), b(3.3, 0.06, 0.28, 0, 0, -0.04, "#1c2328 r0.8"), s(3.4, 0.05, 0.5, 0, 0.66, 0.0, MID, r=0.015),
        *[b(0.02, 0.5, 0.012, x, 0.12, 0.135, MID) for x in (-1.12, -0.57, 0.0, 0.57, 1.12)],
        *[b(0.3, 0.016, 0.01, x, 0.5, 0.135, GOLD) for x in (-1.4, -0.84, -0.28, 0.28, 0.84, 1.4)],
        prism([[-0.22, 0], [0.22, 0], [0.22, 0.02], [-0.22, 0.17]], 0.04, -1.66, 0.7, 0.02, DARK, turn=[0, 90, 0]), prism([[-0.22, 0], [0.22, 0], [0.22, 0.02], [-0.22, 0.17]], 0.04, 1.66, 0.7, 0.02, DARK, turn=[0, 90, 0]),
        b(3.3, 0.14, 0.03, 0, 0.7, -0.17, DARK),
    ], script=script("console"), merge=True),
    "wr_behind_paper": prop([], script=script("paper"), merge=False),
    "wr_behind_model": prop([*table(1.36, 1.46, 0.9, DARK, (0.2, 0.1)), b(1.24, 0.004, 1.38, 0, 0.892, 0, "#20282d r0.8")], script=script("model"), merge=True),
    "wr_behind_pendant": prop([lathe([[0.2, 0], [0.19, 0.03], [0.07, 0.14], [0.03, 0.17], [0, 0.17]], 0, HANG, 0, DARK, sides=20), cyl(0.012, 3.75 - HANG - 0.16, 0, HANG + 0.16, 0, "#15191c r0.6"),
                               sph(0.13, 0.09, 0.13, 0, HANG - 0.015, 0, "#fff0d4 g3", sides=12)], merge=True),
    "wr_behind_locker": prop([s(0.5, 1.95, 0.42, 0, 0, 0, MID, r=0.012), b(0.45, 1.8, 0.012, 0, 0.09, 0.212, DARK, r=0.005), *[b(0.26, 0.012, 0.01, 0, 1.6 + i * 0.045, 0.221, PALE) for i in range(4)],
                              *[b(0.02, 0.1, 0.03, x, 0.95, 0.226, GOLD, r=0.006) for x in (-0.17, 0.17)]], merge=True),
    "wr_behind_bench": prop([s(1.7, 0.05, 0.36, 0, 0.55, 0, "#4b6a72 r0.85", r=0.02), *[leg(x, z, 0.55, PALE, 0.035) for x in (-0.78, -0.26, 0.26, 0.78) for z in (-0.13, 0.13)]],
                             seats=[{"at": [x, 0.6, 0], "size": [0.6, 1.0, 0.5]} for x in (-0.5, 0.5)]),
    # The drawing office.
    "wr_behind_drafting": prop([
        s(1.5, 0.035, 0.92, 0, 0.89, 0, TOP, r=0.01, turn=[11.46, 0, 0]), b(1.5, 0.03, 0.03, 0, 0.845, 0.47, GOLD),
        *[leg(x, z, 0.84 + (0.1 if z < 0 else -0.04), DARK) for x in (-0.62, 0.62) for z in (-0.3, 0.3)], leg(0.18, 0.05, 0.86, DARK),
        *[b(1.24, 0.03, 0.03, 0, 0.2, z, DARK) for z in (-0.3, 0.3)], hit(1.5, 0.9, 0.8, 0, 0, 0),
        # A lamp on an arm with one elbow more than needed.
        cyl(0.1, 0.02, 0.64, 0.985, -0.36, DARK), tube([[0.64, 0.99, -0.36], [0.68, 1.25, -0.4], [0.5, 1.36, -0.34], [0.52, 1.52, -0.3], [0.38, 1.5, -0.2]], 0.009, PALE),
        lathe([[0.075, 0], [0.03, 0.08], [0, 0.08]], 0.36, 1.42, -0.17, DARK, turn=[18, 0, 0]), sph(0.05, 0.03, 0.05, 0.36, 1.42, -0.165, "#fff0d4 g3", sides=10),
        # A ruler, pencils and an eraser that has been used very little.
        b(0.5, 0.004, 0.035, 0.38, 0.842, 0.41, "#c9b98a r0.7", turn=[11.46, 4, 0]), *[b(0.16, 0.007, 0.007, -0.5 + i * 0.03, 0.846, 0.4 - i * 0.018, c + " r0.5", turn=[11.46, 12 * i - 20, 0]) for i, c in enumerate(("#a8402c", "#2f4a66", "#c49c3c"))],
    ], merge=True),
    "wr_behind_plan": prop([], script=script("plan"), merge=False),
    "wr_behind_wall": prop([], script=script("wall"), merge=False),
    "wr_behind_catalog": prop([s(1.24, 1.44, 0.42, 0, 0, 0, MID, r=0.012), s(1.3, 0.035, 0.47, 0, 1.44, 0.0, PALE, r=0.012), b(1.18, 0.66, 0.012, 0, 0.74, 0.206, "#14191d r0.9"), b(1.1, 0.56, 0.012, 0, 0.12, 0.208, DARK)],
                              script=script("catalog"), merge=True),
    "wr_behind_viewer": prop([cyl(0.07, 1.36, 0, 0.06, 0, PALE, solid=True), *[b(0.36, 0.05, 0.06, 0.17 * math.cos(math.radians(a)), 0, -0.17 * math.sin(math.radians(a)), DARK, turn=[0, a, 0]) for a in (18, 90, 162, 234, 306)],
                              sph(0.13, 0.1, 0.13, 0, 1.38, 0, DARK, sides=14)], script=script("viewer"), merge=True),
    "wr_behind_program": prop([s(0.78, 0.55, 0.5, 0, 0.755, 0, "#4a5a5c r0.5", r=0.05), b(0.58, 0.45, 0.02, -0.07, 0.795, 0.25, "#12171a r0.5", r=0.008), b(0.09, 0.2, 0.012, 0.29, 0.82, 0.25, "#20282c r0.7", r=0.005),
                               *[b(0.07, 0.006, 0.006, 0.29, 0.84 + i * 0.022, 0.258, PALE) for i in range(7)], *table(0.9, 0.6, 0.755, DARK, (0.1, 0.08))], script=script("program"), merge=True),
    "wr_behind_asker": prop([s(0.9, 0.96, 0.4, 0, 0, 0, MID, r=0.03), s(0.9, 0.9, 0.3, 0, 0.94, -0.05, MID, r=0.03), b(0.8, 0.16, 0.24, 0, 0.92, 0.12, DARK, r=0.03, turn=[28, 0, 0]), b(0.7, 0.36, 0.05, 0, 0.56, 0.2, DARK, r=0.012),
                             b(0.84, 0.4, 0.03, 0, 1.3, 0.1, DARK, r=0.01), b(0.84, 0.4, 0.09, 0, 1.3, 0.155, DARK, r=0.01), b(0.5, 0.03, 0.02, 0, 1.76, 0.1, GOLD)], script=script("asker"), merge=True),
    "wr_behind_handles": prop([b(1.52, 1.1, 0.03, 0, 0.84, 0.0, DARK, r=0.01), b(1.56, 0.04, 0.05, 0, 1.94, 0.0, MID)], script=script("handles"), merge=False),
    "wr_behind_calm": prop([b(1.86, 0.78, 0.02, 0, 1.42, 0.0, DARK, r=0.008), s(1.2, 0.04, 0.42, 0, 0.9, 0.17, TOP, r=0.012), *[leg(x, z, 0.88) for x in (-0.54, 0.54) for z in (0.02, 0.33)], leg(0.16, 0.2, 0.88)], script=script("calm"), merge=True),
    "wr_behind_cabinet": prop([s(1.1, 0.95, 0.6, 0, 0, 0, MID, r=0.012), *[b(1.02, 0.13, 0.012, 0, 0.06 + i * 0.148, 0.302, DARK, r=0.005) for i in range(6)], *[b(0.08, 0.014, 0.02, x, 0.12 + i * 0.148, 0.312, GOLD) for i in range(6) for x in (-0.24, 0.24)],
                               # Rolled plans, standing in a jar and lying about.
                               *[cyl(0.05, 0.7, -0.3 + i * 0.075, 0.625 + 0.02 * (i % 2), -0.08 + 0.05 * (i % 3), "#d9e0dc r0.9", turn=[0, 6 * i, 90]) for i in range(3)], lathe([[0.1, 0], [0.13, 0.24], [0.12, 0.24], [0.09, 0.01], [0, 0.01]], 0.32, 0.95, 0, DARK),
                               *[cyl(0.045, 0.62, 0.32 + 0.05 * math.cos(i * 1.3), 0.97, 0.05 * math.sin(i * 1.3), "#8fb0c6 r0.9" if i % 2 else "#d9e0dc r0.9", turn=[7 * math.sin(i * 1.3), 0, -7 * math.cos(i * 1.3)]) for i in range(5)]], merge=True),
    "wr_behind_rug": prop([b(3.0, 0.012, 2.2, 0, 0, 0, "#33505a r0.98"), b(2.7, 0.014, 1.9, 0, 0, 0, "#3d5f69 r0.98")], merge=True),
    # The stores.
    "wr_behind_busts": prop(shelves(4.0, 2.55, 0.4, [0.14 + i * 0.585 for i in range(4)] + [2.55]), script=script("busts"), merge=True),
    "wr_behind_pears": prop([*crate(0, 0.0, 0), *crate(0, 0.31, 0), *crate(0, 0.62, 0), *crate(-0.72, 0, 0.06), *crate(-0.72, 0.31, 0.06), *crate(0.72, 0, -0.04), *crate(0.72, 0.31, -0.04)], script=script("pears"), merge=True),
    "wr_behind_packets": prop(shelves(2.34, 1.9, 0.36, [0.08, 0.46, 0.92, 1.38, 1.9]) + [b(0.34, 0.3, 0.3, x, 0.08, 0, "#7d8c92 r0.9") for x in (-0.95, -0.55, -0.1, 0.3, 0.8)], script=script("packets"), merge=True),
    "wr_behind_books": prop(shelves(1.12, 1.9, 0.28, [0.08, 0.46, 0.92, 1.38, 1.9]) + [p for x, y, tone in ((-0.28, 0.08, "brown"), (0.14, 0.08, "gray"), (-0.1, 0.46, "gray"), (0.32, 0.46, "tan")) for p in file_box(0.38, 0.27, 0.24, x, y, 0.01, tone=tone)] + stock(), script=script("books"), merge=True),
    "wr_behind_lamps": prop(shelves(1.16, 1.9, 0.34, [0.08, 0.46, 0.92, 1.38, 1.9]), script=script("lamps"), merge=True),
    "wr_behind_doors": prop([hit(4.12, 2.2, 0.06, 0, 0, 0.03), b(4.12, 0.03, 0.16, 0, 0, 0.08, DARK), *[b(0.09, 2.14, 0.1, x * 1.02, 0, 0.06, WHITE, r=0.008) for x in (-2, -1, 0, 1, 2)], b(4.17, 0.1, 0.1, 0, 2.06, 0.06, WHITE, r=0.008),
                             *[b(0.93, 2.06, 0.01, (i - 1.5) * 1.02, 0, 0.005, "#8f9a94 r0.9") for i in range(4)]], script=script("doors"), merge=True),
    "wr_behind_chairs": prop([hit(1.0, 1.0, 0.9, 0, 0, 0)], script=script("chairs"), merge=False),
    "wr_behind_copier": prop([s(1.5, 0.9, 0.62, 0, 0.04, 0, MID, r=0.03), b(1.4, 0.05, 0.54, 0, 0, 0, "#1c2328 r0.8"), s(1.54, 0.05, 0.66, 0, 0.93, 0, DARK, r=0.015),
                              *[b(0.44, 0.012, 0.44, x, 0.98, 0.06, PALE, r=0.005) for x in (-0.42, 0.42)], *[b(0.46, 0.05, 0.012, x, 0.98, z, DARK) for x in (-0.42, 0.42) for z in (-0.17, 0.29)], *[b(0.012, 0.05, 0.46, x + dx, 0.98, 0.06, DARK) for x in (-0.42, 0.42) for dx in (-0.23, 0.23)],
                              *[b(0.5, 0.02, 0.01, 0, 0.3 + i * 0.05, 0.312, DARK) for i in range(8)]], script=script("copier"), merge=True),
    "wr_behind_ladder": prop([*[b(0.05, 2.5, 0.07, x, 0, 0.0, PALE, r=0.01, turn=[-7, 0, 0]) for x in (-0.24, 0.24)], *[b(0.46, 0.03, 0.06, 0, 0.25 + i * 0.27, 0.155 - 0.033 * i - 0.0, PALE, r=0.008) for i in range(8)], b(0.46, 0.03, 0.06, 0, 0.36, 0.14, PALE, r=0.008)], merge=True),
    "wr_behind_boxes": prop([hit(0.7, 0.45, 0.5, 0, 0, 0), hit(0.55, 0.4, 0.45, 0.04, 0.45, -0.02), hit(0.4, 0.32, 0.4, 0.62, 0, 0.05), *carton(0.7, 0.45, 0.5, 0, 0, 0, tone="gray"), *carton(0.55, 0.4, 0.45, 0.04, 0.45, -0.02, seed=0),
                             *file_box(0.4, 0.32, 0.4, 0.62, 0, 0.05, tone="gray")], merge=True),
}

SHEETS = {"bed": (-4.6, -11.9), "chair": (-2.0, -11.9), "suite": (-4.6, -9.0), "supper": (-2.0, -9.0)}
LAMPS = {  # x, z and how strong each hanging lamp is.
    "gallery_console": (18.2, 8.0, 0.55), "gallery_model": (19.1, 1.0, 1.1), "gallery_end": (18.6, 13.2, 0.8), "gallery_door": (18.5, -3.4, 0.6),
    "stores_shelves": (11.2, -13.3, 1.2), "stores_busts": (16.0, -13.0, 1.2), "stores_middle": (12.4, -9.9, 1.0), "stores_copier": (13.4, -6.7, 1.0), "stores_doors": (18.4, -12.0, 0.9),
    "office_west": (-3.3, -10.4, 1.3), "office_wall": (-2.0, -6.5, 1.3), "office_catalog": (2.6, -6.6, 1.1), "office_asker": (5.9, -12.6, 1.1), "office_program": (-6.4, -7.4, 0.7), "office_handles": (6.6, -7.2, 1.0),
}

PROPS = [
    # The gallery. Its console looks west into the suite.
    P("behind_console", "wr_behind_console", 17.72, 8.0, yaw=90),
    *[P(f"behind_seat_{i + 1}", "wr_behind_chair", 18.62, 7.05 + i * 0.95, yaw=-90) for i in range(3)],
    P("behind_log", "wr_behind_paper", 17.33, 10.35, yaw=90, y=1.42),
    P("behind_notice", "document", 17.32, 5.75, yaw=90, y=1.62, standing=True, text="white_room_behind/notice", fixed=True),
    P("behind_schedule", "document", 19.83, 8.0, yaw=-90, y=1.6, standing=True, text="white_room_behind/schedule", fixed=True),
    P("behind_model", "wr_behind_model", 19.1, 1.0),
    *[P(f"behind_locker_{i + 1}", "wr_behind_locker", 19.6, 11.2 + i * 0.52, yaw=-90) for i in range(6)],
    P("behind_bench", "wr_behind_bench", 17.75, 12.9, yaw=90),
    # The drawing office.
    P("behind_rug", "wr_behind_rug", -5.9, -6.8),
    *[P(f"behind_table_{name}", "wr_behind_drafting", x, z) for name, (x, z) in SHEETS.items()],
    *[P(f"behind_plan_{name}", "wr_behind_plan", x - 0.12, z - 0.0, y=0.935, picture=f"plan_{name}", lying=True, what=f"the plan of the {'room' if name == 'suite' else name}") for name, (x, z) in SHEETS.items()],
    *[P(f"behind_stool_{name}", "wr_behind_chair", x + 0.45, z + 0.95, yaw=170) for name, (x, z) in SHEETS.items()],
    P("behind_wall", "wr_behind_wall", -1.6, -5.14, yaw=180, y=1.75),
    P("behind_catalog", "wr_behind_catalog", 2.6, -5.35, yaw=180),
    P("behind_cabinet", "wr_behind_cabinet", 4.6, -5.45, yaw=180),
    P("behind_viewer", "wr_behind_viewer", 1.5, -14.0),
    P("behind_window_note", "document", 2.35, -14.6, y=0.95, text="white_room_behind/window"),
    P("behind_sill", "wr_behind_window_table", 2.35, -14.6),
    P("behind_program", "wr_behind_program", -7.4, -6.8, yaw=90),
    *[P(f"behind_program_seat_{i + 1}", "wr_behind_chair", -5.35, -7.4 + i * 1.1, yaw=-90 + (8 if i else -8)) for i in range(2)],
    P("behind_program_notes", "document", -7.6, -8.15, y=0.665, yaw=90, text="white_room_behind/program"),
    P("behind_program_stand", "wr_behind_stand", -7.6, -8.15),
    P("behind_calm", "wr_behind_calm", -7.88, -10.0, yaw=90),
    P("behind_asker", "wr_behind_asker", 6.6, -14.35),
    P("behind_handles", "wr_behind_handles", 7.88, -7.2, yaw=-90, y=0.0),
    # The stores.
    P("behind_packets", "wr_behind_packets", 9.75, -14.6),
    P("behind_books", "wr_behind_books", 11.6, -14.65),
    P("behind_lamps", "wr_behind_lamps", 12.85, -14.62),
    P("behind_busts", "wr_behind_busts", 15.8, -14.6),
    P("behind_doors", "wr_behind_doors", 19.84, -12.5, yaw=-90),
    P("behind_pears", "wr_behind_pears", 12.4, -10.2),
    P("behind_chairs", "wr_behind_chairs", 10.7, -7.9, yaw=-20),
    P("behind_copier", "wr_behind_copier", 13.4, -5.5, yaw=180),
    P("behind_inventory", "document", 11.9, -5.12, yaw=180, y=1.5, standing=True, text="white_room_behind/stores"),
    P("behind_ladder", "wr_behind_ladder", 18.35, -14.55),
    P("behind_boxes_1", "wr_behind_boxes", 8.6, -13.0, yaw=90),
    P("behind_boxes_2", "wr_behind_boxes", 14.7, -11.6, yaw=12),
    *[P(f"behind_lamp_{name}", "wr_behind_pendant", x, z) for name, (x, z, _) in LAMPS.items()],
]
KINDS["wr_behind_window_table"] = prop(table(0.5, 0.36, 0.948, DARK, (0.05, 0.02)))
KINDS["wr_behind_stand"] = prop(table(0.36, 0.36, 0.663, DARK, (0.05, 0.02)))

LIGHTS = [
    *[Lt(f"behind_{name}", x, z, HANG - 0.05, e=power * 2.2, r=5.5, c=WARM, panel=False, spot=58) for name, (x, z, power) in LAMPS.items()],
    # Spots from the ceiling onto what hangs on the walls or stands against them.
    *[Lt(f"behind_wall_{name}", x, z, 3.6, e=2.0 * power, r=6, c=WARM, panel=False, spot=spread, pitch=-48, yaw=yaw) for name, x, z, yaw, power, spread in (
        ("questions_1", -2.6, -7.0, 180, 1.0, 34), ("questions_2", -0.6, -7.0, 180, 1.0, 34), ("catalog", 2.8, -7.2, 180, 0.9, 34), ("calm", -6.0, -9.9, 90, 0.9, 32), ("handles", 6.2, -7.2, 270, 0.9, 32),
        ("asker", 6.6, -12.2, 0, 0.7, 30), ("shelves", 10.6, -12.6, 0, 1.2, 46), ("busts_1", 14.8, -12.5, 0, 1.1, 40), ("busts_2", 16.8, -12.5, 0, 1.1, 40), ("doors", 17.8, -12.5, 270, 0.8, 46), ("chairs", 11.8, -9.6, 145, 1.1, 40), ("copier", 13.4, -7.5, 180, 0.8, 34))],
    # A little light from everywhere, so that nothing is lost in the corners.
    Lt("behind_office_air", -4, -10, 3.2, e=0.3, r=9, c=COOL, panel=False, rep=(2, 1, 7.5, 0)),
    Lt("behind_stores_air", 11, -10, 3.2, e=0.3, r=9, c=COOL, panel=False, rep=(2, 1, 6, 0)),
    Lt("behind_gallery_air", 18.6, -1, 3.2, e=0.16, r=7, c=COOL, panel=False, rep=(1, 2, 0, 13)),
]

VIEWS = [
    ("behind_console", [19.4, 1.67, 9.9], 62, -14, {}),
    ("behind_console_close", [18.45, 1.45, 8.0], 90, -28, {}),
    ("behind_log", [18.1, 1.55, 10.35], 90, -8, {}),
    ("behind_model", [18.2, 1.67, 2.1], 320, -32, {}),
    ("behind_gallery_south", [18.5, 1.67, 4.4], 180, -6, {}),
    ("behind_office", [5.0, 1.67, -9.6], 100, -10, {}),
    ("behind_office_back", [-6.8, 1.67, -13.6], 230, -8, {}),
    ("behind_plan", [-4.6, 1.67, -10.9], 0, -38, {}),
    ("behind_wall", [-1.6, 1.67, -7.4], 180, 0, {}),
    ("behind_catalog", [2.6, 1.6, -6.7], 180, -16, {}),
    ("behind_asker", [6.6, 1.6, -12.9], 0, -12, {}),
    ("behind_program", [-5.6, 1.4, -6.8], 90, -6, {}),
    ("behind_calm", [-6.3, 1.6, -10.0], 90, -10, {}),
    ("behind_handles", [6.5, 1.5, -7.2], 270, -4, {}),
    ("behind_viewer", [2.6, 1.6, -12.4], 40, -6, {}),
    ("behind_stores", [8.8, 1.67, -9.2], 300, -6, {}),
    ("behind_stores_back", [18.9, 1.67, -11.0], 100, -8, {}),
    ("behind_packets", [10.6, 1.5, -13.0], 10, -8, {}),
    ("behind_lamps", [12.6, 1.5, -13.2], 0, -8, {}),
    ("behind_busts", [15.8, 1.6, -11.9], 0, -6, {}),
    ("behind_doors", [17.4, 1.6, -12.5], 270, -6, {}),
    ("behind_pears", [12.4, 1.6, -8.8], 0, -24, {}),
    ("behind_chairs", [11.6, 1.67, -9.9], 155, 6, {}),
    ("behind_copier", [13.4, 1.6, -7.2], 180, -16, {}),
    ("behind_drawer_use", [0, 1.6, -13], 0, 0, {"station": "Generated/Props/BehindCatalog/Drawer2", "use": True}),
    ("behind_viewer_use", [0, 1.6, -13], 0, 0, {"station": "Generated/Props/BehindViewer/Station", "use": True}),
]
