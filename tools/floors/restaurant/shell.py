"""The restaurant's rooms and walls, and the furniture that more than one room uses."""
from kit import *

H, LOW = 3.7, 3.3 # Rooms for guests, and rooms for work.
# id, [west, north, east, south], floor, ceiling, height
ROOMS = [
    room("foyer", [-6, 1.3, 8, 5.5], MOSAIC, CEILING), room("cloakroom", [-12, 1.3, -6, 5.5], WOOD, CEILING), room("washroom", [-20, 1.3, -12, 5.5], MOSAIC, CEILING),
    room("bar", [-20, 5.5, -12, 15], MOSAIC, CEILING), room("dining", [-12, 5.5, 12, 15], CARPET, CEILING),
    room("salon", [12, 1.3, 20, 7], CARPET, CEILING), room("garden", [12, 7, 20, 15], MOSAIC, CEILING),
    room("passage", [8, -5, 12, 5.5], CEMENT, CEILING, LOW), room("kitchen", [-8, -15, 12, -5], CEMENT, CEILING, LOW), room("pastry", [12, -15, 20, -5], CEMENT, CEILING, LOW),
    room("larder", [12, -5, 20, 1.3], CEMENT, CEILING, LOW), room("cellar", [-20, -15, -8, -5], "deep_flags", CEILING, LOW), room("office", [-20, -5, -8, 1.3], WOOD, CEILING, LOW),
]


def pane(id, at, w=2.1, h=2.6, sill=0.45):
    return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}


def panes(wall_start, *middles, **k):
    return [pane(f"window_{i + 1}", m - wall_start, **k) for i, m in enumerate(middles)]


WALLS = [
    wall("bar_south", [-20, 15], [-12, 15], PAPER, panes(-20, -18, -14.5), thickness=0.3),
    wall("dining_south", [-12, 15], [12, 15], PAPER, panes(-12, -10, -6, -2, 2, 6, 10), thickness=0.3),
    wall("garden_south", [12, 15], [20, 15], PLASTER, panes(12, 13.6, 16, 18.4, w=2.0, h=3.0, sill=0.3), thickness=0.3),
    wall("garden_east", [20, 7], [20, 15], PLASTER, panes(7, 8.6, 11, 13.4, w=2.0, h=3.0, sill=0.3), thickness=0.3),
    wall("salon_east", [20, 1.3], [20, 7], PAPER, panes(1.3, 4.15), thickness=0.3),
    wall("larder_east", [20, -5], [20, 1.3], TILE, thickness=0.3),
    wall("pastry_east", [20, -15], [20, -5], TILE, panes(-15, -12.5, -8, w=1.8, h=1.7, sill=1.2), thickness=0.3),
    wall("pastry_north", [12, -15], [20, -15], TILE, panes(12, 16, w=1.8, h=1.7, sill=1.2), thickness=0.3),
    wall("kitchen_north", [-8, -15], [12, -15], TILE, panes(-8, -5.5, -1, 3.5, 8, w=1.8, h=1.5, sill=1.4), thickness=0.3),
    wall("cellar_north", [-20, -15], [-8, -15], BRICK, thickness=0.3), wall("cellar_west", [-20, -15], [-20, -5], BRICK, thickness=0.3),
    wall("office_west", [-20, -5], [-20, 1.3], PLASTER, panes(-5, -1.85), thickness=0.3),
    wall("washroom_west", [-20, 1.3], [-20, 5.5], PLASTER, thickness=0.3), wall("bar_west", [-20, 5.5], [-20, 15], PAPER, panes(5.5, 8, 12.5), thickness=0.3),
    # Around the elevator.
    wall("core_south", [-8, 1.3], [8, 1.3], PAPER, [gap("elevator", 8, 1.2, 2.2)]), wall("core_west", [-8, -5], [-8, 1.3], PLASTER), wall("core_east", [8, -5], [8, 1.3], TILE),
    wall("core_north", [-8, -5], [8, -5], TILE),
    # Between rooms.
    wall("foyer_south", [-12, 5.5], [12, 5.5], PAPER, [gap("dining", 12, 4.0, 2.95), door("passage", 22, 1.1, 2.2)]),
    wall("foyer_west", [-6, 1.3], [-6, 5.5], PAPER, [{"id": "hatch", "kind": "window", "at": 1.35, "width": 1.7, "height": 1.25, "sill": 1.0}, door("cloakroom", 3.45, 0.9)]),
    wall("foyer_east", [8, 1.3], [8, 5.5], PAPER, [door("passage", 2.1)]),
    wall("office_south", [-20, 1.3], [-8, 1.3], PLASTER, [door("cloakroom", 10)]), wall("cloak_west", [-12, 1.3], [-12, 5.5], PLASTER),
    wall("washroom_south", [-20, 5.5], [-12, 5.5], PAPER, [door("washroom", 6)]),
    wall("bar_east", [-12, 5.5], [-12, 15], PAPER, [gap("dining", 5, 3.2, 2.95)]),
    wall("salon_west", [12, 1.3], [12, 7], PAPER, [door("passage", 2.4)]), wall("garden_west", [12, 7], [12, 15], PAPER, [gap("dining", 4, 3.2, 2.95)]),
    wall("salon_south", [12, 7], [20, 7], PAPER, [door("garden", 4, 1.1, 2.2)]),
    wall("larder_west", [12, -5], [12, 1.3], TILE, [door("passage", 3.5, 1.1)]), wall("larder_south", [12, 1.3], [20, 1.3], TILE),
    wall("kitchen_east", [12, -15], [12, -5], TILE, [door("pastry", 6.5, 1.1)]), wall("passage_north", [8, -5], [12, -5], TILE, [door("kitchen", 2, 1.2, 2.2)]),
    wall("larder_north", [12, -5], [20, -5], TILE, [door("pastry", 4)]), wall("cellar_east", [-8, -15], [-8, -5], TILE, [door("kitchen", 5.5, 1.1)]),
    wall("cellar_south", [-20, -5], [-8, -5], BRICK, [door("office", 6)]),
]

SAUCER = [[0, 0], [0.02, 0], [0.075, 0.008], [0.125, 0.02], [0.127, 0.023], [0.08, 0.012], [0, 0.009]]


def chair():
    """A guest's chair: bent wood, a back like two stems, and a peacock velvet seat."""
    wood = [tube(bend([i * 0.2, 0, -0.24], [i * 0.19, 0.25, -0.2], [i * 0.2, 0.46, -0.2], [i * 0.215, 0.72, -0.235], [i * 0.17, 0.93, -0.275], [0, 0.99, -0.285]), 0.017, WOOD_, sides=6) for i in (-1, 1)]
    wood += [tube(bend([i * 0.03, 0.47, -0.2], [i * 0.1, 0.62, -0.225], [i * 0.035, 0.78, -0.25], [i * 0.1, 0.9, -0.272]), 0.011, WOOD_, sides=6) for i in (-1, 1)]
    wood += [tube(bend([i * 0.22, 0, 0.22], [i * 0.195, 0.2, 0.2], [i * 0.2, 0.42, 0.2]), 0.018, WOOD_, sides=6) for i in (-1, 1)]
    wood += [b(0.46, 0.05, 0.44, 0, 0.4, 0, WOOD_, r=0.02), b(0.44, 0.055, 0.42, 0, 0.44, 0.005, VELVET_, r=0.026), hit(0.44, 0.48, 0.42, 0, 0, 0), hit(0.42, 0.5, 0.06, 0, 0.48, -0.23)]
    return prop(wood, merge=True, lods=True, seats=[{"at": [0, 0.49, 0.02], "size": [0.48, 1.0, 0.5]}])


def table(d):
    """A round table under two cloths that fall to the floor. The top is at 0.76."""
    r = d / 2
    return prop([lathe([[r - 0.02, 0.0], [r - 0.045, 0.3], [r - 0.012, 0.66], [r, 0.7], [r - 0.012, 0.715], [0, 0.72]], 0, 0.04, 0, LINEN, sides=28), hit(d - 0.12, 0.76, d - 0.12, 0, 0, 0)], merge=True, lods=True)


def sconce():
    """Three opal lilies on a bronze stem. Hang it at 1.7. Its light is a glow() 0.4 m in front."""
    parts = [lathe([[0, 0], [0.05, 0.004], [0.06, 0.012], [0, 0.02]], 0, 0.1, 0.0, GILT, sides=12, turn=[90, 0, 0])]
    for i, (x, y, z) in enumerate(((-0.15, 0.3, 0.14), (0, 0.42, 0.2), (0.15, 0.3, 0.14))):
        parts += [tube(bend([0, 0, 0.02], [x * 0.3, 0.08, 0.1], [x * 0.9, y * 0.5, z + 0.02], [x, y - 0.03, z]), 0.008, GILT, sides=6),
                  lathe([[0, 0], [0.02, 0.0], [0.034, 0.03], [0.036, 0.065], [0.062, 0.11], [0.058, 0.111], [0.03, 0.07], [0, 0.03]], x, y - 0.03, z, OPAL, sides=12)]
    return prop(parts, merge=True)


def dado(w, h=0.95):
    """Wood paneling for the foot of a wall, w long and flat at the back. Stand it 0.08 from the wall's middle line."""
    parts = [b(w, h, 0.02, 0, 0, 0, WOOD), b(w, 0.05, 0.05, 0, h, 0.012, WOOD, r=0.012), b(w, 0.14, 0.035, 0, 0, 0.008, WOOD, r=0.008)]
    for i in (-1, 1):
        parts.append(tube(bend([i * w * 0.44, 0.2, 0.016], [i * w * 0.46, h * 0.55, 0.016], [i * w * 0.4, h * 0.84, 0.016], [i * w * 0.2, h * 0.9, 0.016], [0, h * 0.8, 0.016]), 0.012, WOOD, sides=5))
    parts.append(tube([[-w * 0.44, 0.2, 0.016], [w * 0.44, 0.2, 0.016]], 0.01, WOOD, sides=5))
    return prop(parts, merge=True)


PROPS = {
    "rest_dado_100": dado(1.0), "rest_dado_200": dado(2.0),
    "rest_chair": chair(), "rest_table_90": table(0.9), "rest_table_120": table(1.2),
    "rest_sconce": sconce(), "rest_column": prop(column(H), merge=True, lods=True),
    "rest_arch_40": prop(frame(4.0, 2.75), merge=True), "rest_arch_32": prop(frame(3.2, 2.75), merge=True), "rest_door_frame": prop(frame(1.0, 2.12, thick=0.03), merge=True),
    "rest_dish_stand": prop([], script="restaurant/place"),
}


def arch(id, kind, x, z, yaw):
    return P(id, kind, x, z, yaw)


PLACES = [
    arch("arch_foyer", "rest_arch_40", 0, 5.41, 180), arch("arch_dining", "rest_arch_40", 0, 5.59, 0),
    arch("arch_bar_west", "rest_arch_32", -12.09, 10.5, -90), arch("arch_bar_east", "rest_arch_32", -11.91, 10.5, 90),
    arch("arch_garden_west", "rest_arch_32", 11.91, 11, -90), arch("arch_garden_east", "rest_arch_32", 12.09, 11, 90),
]
LIGHTS = [glow("arrival", 0, 2.6, 3.0, 0.8, 6)]
VIEWS = [{"name": f"restaurant_{id}", "level": 3, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch} for id, x, z, yaw, pitch in (
    ("arrival", 0, 2.0, 180, 3), ("dining_wide", -11, 14, -55, 2), ("dining_east", 11, 6.5, 120, 2), ("kitchen_wide", -7, -5.8, -50, -4), ("bar_wide", -13, 14, 30, 0), ("garden_wide", 13, 14, -40, 0))]
