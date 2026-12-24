"""Real posters and prints of about 1900 on the walls of every room, and a folder of more.

tools/restaurant/prints.py fetches them. A place gives the wall it hangs on by its face: "N" is
a room's north wall, so its poster looks south.
"""
from kit import *

S = "restaurant/prints/"
FACING = {"N": 0, "E": -90, "S": 180, "W": 90}


def stand():
    """A sloping stand of bent wood, 1.1 wide, with a ledge along its foot. The folder is its script's."""
    turn, parts = [32, 0, 0], []
    lean = math.radians(32)
    def on(x, y, z): # From the middle of the slope.
        return x, 0.955 + y * math.cos(lean) - z * math.sin(lean), y * math.sin(lean) + z * math.cos(lean)
    def board(w, h, d, x, y, z, mat, r=None): # Boxes turn round their middle.
        px, py, pz = on(x, y + h / 2, z)
        return b(w, h, d, px, py - h / 2, pz, mat, r=r, turn=turn)
    parts += [board(1.12, 0.024, 0.74, 0, -0.036, 0, WOOD_, 0.008), board(1.12, 0.06, 0.022, 0, -0.03, 0.365, WOOD_, 0.008)]
    parts += [board(0.51, 0.01, 0.68, i * 0.258, -0.011, 0, "#14565c r0.6", 0.003) for i in (-1, 1)] # The folder's covers, and its cloth corners.
    parts += [board(0.09, 0.0115, 0.09, i * 0.472, -0.0115, j * 0.299, "#4b2440 r0.7", 0.003) for i in (-1, 1) for j in (-1, 1)]
    for i in (-1, 1):
        front, back = on(i * 0.44, -0.05, 0.27), on(i * 0.44, -0.05, -0.27)
        parts.append(tube(bend([i * 0.5, 0.0, 0.33], [i * 0.45, 0.2, 0.25], [i * 0.42, 0.48, 0.17], [i * 0.45, front[1] - 0.08, front[2] - 0.03], [i * 0.44, front[1], front[2]]), 0.021, WOOD_))
        parts.append(tube(bend([i * 0.5, 0.0, -0.33], [i * 0.45, 0.25, -0.24], [i * 0.42, 0.7, -0.15], [i * 0.45, back[1] - 0.12, back[2] + 0.02], [i * 0.44, back[1], back[2]]), 0.021, WOOD_))
        parts.append(tube(bend([i * 0.437, 0.3, 0.215], [i * 0.43, 0.4, 0.05], [i * 0.43, 0.34, -0.1], [i * 0.44, 0.36, -0.21]), 0.012, WOOD_, sides=6))
        parts += [sph(0.055, 0.03, 0.07, i * 0.5, 0.0, j * 0.33, GILT, sides=10) for j in (-1, 1)]
        for k in (-1, 1): # Ribbons that tie the folder shut.
            x, y, z = on(i * 0.514, -0.004, k * 0.16)
            parts.append(tube(bend([i * 0.51, y, z], [i * 0.555, y - 0.01, z], [i * 0.575, y - 0.09, z + 0.01], [i * 0.565, y - 0.2, z + 0.02]), 0.004, PLUM, sides=5))
    parts.append(tube(bend([-0.43, 0.38, 0.03], [-0.2, 0.46, 0.03], [0, 0.4, 0.03], [0.2, 0.46, 0.03], [0.43, 0.38, 0.03]), 0.014, WOOD_, sides=6))
    parts += [hit(1.12, 0.9, 0.62, 0, 0, 0)]
    return prop(parts, script=S + "portfolio", merge=True)


PROPS = {
    "rest_prints_poster": prop([], script=S + "poster"),
    "rest_prints_pasted": prop([], script=S + "pasted"),
    "rest_prints_portfolio": stand(),
}


def hang(id, kind, wall, x, z, y, name, **k):
    return P(f"prints_{id}", f"rest_prints_{kind}", x, z, FACING[wall], y, print=name, **k)


PLACES = [
    # The dining room, in the gaps between its sconces.
    hang("dining_west", "poster", "N", -9.85, 5.602, 2.48, "odette_dulac", gilt=True), hang("dining_champagne", "poster", "N", -7.07, 5.602, 2.12, "france_champagne", gilt=True),
    hang("dining_east", "poster", "N", 7.07, 5.602, 2.12, "jardin_de_paris", gilt=True),
    # The bar. The cat hangs over the saucer.
    hang("bar_moulin", "poster", "W", -19.848, 10.25, 2.33, "moulin_rouge"), hang("bar_chat", "poster", "S", -16.25, 14.848, 1.98, "chat_noir"),
    hang("bar_absinthe", "poster", "E", -12.102, 13.6, 1.98, "absinthe"), hang("bar_divan", "poster", "N", -12.8, 5.602, 1.95, "divan_japonais"),
    # The foyer and the washroom.
    hang("foyer_glace", "poster", "S", 5.35, 5.398, 2.15, "palais_de_glace", gilt=True), hang("foyer_cocoa", "poster", "N", 6.45, 1.402, 2.28, "van_houten", gilt=True),
    hang("foyer_zodiaque", "poster", "N", -4.17, 1.402, 1.95, "zodiaque", gilt=True),
    hang("washroom_powder", "poster", "S", -16.2, 5.398, 2.08, "diaphane", gilt=True), hang("washroom_cologne", "poster", "S", -12.75, 5.398, 1.95, "boldoot", gilt=True),
    # The salon, whose north wall has a second skin of paper, and the winter garden.
    hang("salon_silence", "poster", "N", 16, 1.422, 1.95, "heure_du_silence", gilt=True), hang("garden_flowers", "poster", "N", 14.35, 7.102, 1.92, "sagot", shrink=0.58),
    # The office.
    hang("office_ink", "poster", "S", -15.75, 1.198, 1.95, "marquet"), hang("office_bicycle", "pasted", "N", -17.95, -4.898, 2.2, "etendard", tilt=-1.0, tacks=True),
    P("prints_portfolio", "rest_prints_portfolio", -9.95, -4.5),
    # The kitchen and the passage.
    hang("kitchen_consomme", "pasted", "S", 4.6, -5.102, 1.95, "consomme", tilt=0.8), hang("kitchen_noodles", "pasted", "W", -7.898, -6.95, 1.95, "ferrari", tilt=-0.7),
    hang("kitchen_milk", "pasted", "E", 11.898, -12.2, 1.98, "lait", tilt=1.2),
    hang("passage_cats", "pasted", "W", 8.102, 0, 1.75, "bodiniere", tilt=-1.4, tacks=True), hang("passage_theater", "pasted", "S", 8.75, 5.398, 1.98, "assommoir", tilt=0.6),
    # The pastry kitchen.
    hang("pastry_klaus", "pasted", "E", 19.848, -10.25, 2.35, "klaus", tilt=-0.6), hang("pastry_rascal", "pasted", "N", 18.1, -14.848, 1.95, "petit_coquin", tilt=1.0),
    hang("pastry_tea", "pasted", "N", 19.2, -14.848, 1.85, "chocolats", tilt=-1.6, tacks=True), hang("pastry_almonds", "poster", "W", 12.102, -6.5, 2.0, "amandines"),
    # Plates from a book, over the ice cream churn.
    hang("larder_fish", "poster", "N", 17.24, -4.898, 1.86, "fishes"), hang("larder_crabs", "poster", "N", 17.72, -4.898, 1.86, "decapoda"), hang("larder_shells", "poster", "N", 18.2, -4.898, 1.86, "shells"),
]
LIGHTS = []


def view(name, x, z, yaw, pitch=2, y=1.67, **k):
    return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def used(name, x, z, yaw, node):
    return view(name, x, z, yaw, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    view("dining_west", -8.4, 8.6, 0, 6), view("dining_east", 7.1, 8.4, 0, 6), view("bar_west", -16.9, 10.3, 90, 4), view("bar_south", -15.6, 12.2, 170, 2), view("bar_east", -14.6, 12.8, -100, 2), view("bar_north", -13.4, 8.2, -15, 2),
    view("foyer_south", 5.0, 2.8, 185, 4), view("foyer_north", 5.6, 4.3, -15, 4), view("foyer_west", -3.6, 4.3, 12, 2), view("washroom", -15.0, 2.9, 170, 4), view("salon", 16, 6.0, 0, 0), view("garden", 14.9, 9.4, 10, 0),
    view("office_south", -15.6, -0.6, 180, 0), view("office_north", -17.0, -1.2, 15, 6), view("portfolio", -10.6, -2.6, -20, -14),
    view("kitchen_south", 4.6, -7.4, 180, 2), view("kitchen_west", -5.4, -7.6, 80, 0), view("kitchen_east", 9.6, -12.4, -90, 0), view("passage", 10.9, 1.2, 60, 0), view("passage_south", 9.4, 3.0, 165, 0),
    view("pastry_east", 17.0, -10.0, -90, 4), view("pastry_north", 18.0, -12.0, -12, 0), view("pastry_west", 14.8, -7.0, 90, 2), view("larder", 17.4, -2.4, -5, 0),
    used("cat", -16.25, 13.0, 180, "PrintsBarChat"), used("folder", -9.95, -3.6, 0, "PrintsPortfolio"),
]
