"""Things any room of the Merrow House can have: gas brackets, candles and the spirit lanterns."""
import math

from floor_kit import *
import haunted_house as plan

BRASS, IRON, WAX, WOOD = "haunted_brass", "haunted_iron", "haunted_wax", "haunted_wood"


def bracket():
    """A gas bracket. The origin is on the wall, at the plate's middle."""
    parts = [cyl(0.13, 0.02, 0, -0.01, 0.01, BRASS, turn=[90, 0, 0]), cyl(0.07, 0.03, 0, -0.015, 0.025, BRASS, turn=[90, 0, 0])]
    parts.append(tube([[0, 0.12, 0.02], [0, 0.08, 0.09], [0, 0.05, 0.16], [0, 0.09, 0.21], [0, 0.17, 0.21]], 0.008, BRASS, y=-0.12))
    parts.append(tube([[0, 0.05, 0.16], [0, 0.02, 0.12], [0, 0.05, 0.09], [0, 0.08, 0.11]], 0.005, BRASS, y=-0.12))
    parts.append(lathe([[0, 0], [0.04, 0.005], [0.045, 0.012], [0.014, 0.02], [0.012, 0.03], [0, 0.03]], 0, 0.05, 0.21, BRASS))
    return parts


PROPS = {
    "haunted_house_bracket": prop(bracket(), script="haunted/bracket", merge=True),
    "haunted_house_candle": prop([lathe([[0, 0], [0.05, 0], [0.056, 0.012], [0.05, 0.014], [0.02, 0.01], [0.016, 0.03], [0.014, 0.05], [0, 0.05]], 0, 0, 0, BRASS)], script="haunted/candle"),
    "haunted_house_picture": prop([], script="haunted/picture"),
    "haunted_house_lantern": prop([b(0.2, 0.32, 0.02, 0, -0.16, 0.01, WOOD, r=0.008), tube([[0, 0.02, 0.02], [0, 0.0, 0.1], [0, 0.03, 0.12]], 0.006, IRON, y=0.1)], script="haunted/lantern_hook"),
}
# One lantern by the elevator on each level.
PLACED = [
    *on(0, P("house_lantern_cellar", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
    *on(1, P("house_lantern_yard", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
    *on(2, P("house_lantern_upstairs", "haunted_house_lantern", -1.0, 1.38, 0, y=1.5)),
    *on(3, P("house_lantern_attic", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
]


# --- Pictures


SIDES = {"north": ("x", 1, 1, 0), "south": ("x", 3, -1, 180), "west": ("z", 0, 1, 90), "east": ("z", 2, -1, -90)} # Axis, edge, inward, yaw.


def hang(work, room, side, at, long=0.8, frame="black", y=1.75, tilt=0, follows=False):
    """A picture on a room's wall, with its middle at `at` along it."""
    storey = next(s for s, rooms in plan.ROOMS.items() if room in rooms)
    rect = plan.ROOMS[storey][room][0]
    axis, edge, inward, yaw = SIDES[side]
    _, line, _, _, _, off, holes = next(e for e in plan.edges(storey, rect) if e[0] == axis and e[1] == rect[edge])
    for o in holes: # Never over a door or a window.
        gap = abs(o["at"] - at) - o["width"] / 2 - 0.1
        assert gap > long * 0.35 or y > o.get("sill", 0) + o["height"] + long / 2, f"{work} in {room} covers {o['id']}"
    out = line + inward * (off + 0.002)
    more = {k: v for k, v in (("tilt", tilt), ("follows", follows)) if v}
    x, z = (at, out) if axis == "x" else (out, at)
    return on(storey, P(f"house_picture_{work.removeprefix('print_')}", "haunted_house_picture", rn(x), rn(z), yaw, y=y, work=work, long=long, frame=frame, **more))


PICTURES = [
    # Ground floor
    hang("print_fire_mark", "yard", "south", 1.05, 0.42, "black", y=2.0),
    hang("print_notice", "hall", "north", -3.6, 0.56),
    hang("lady_1861", "parlor", "west", 14.2, 0.85, "gilt", follows=True),
    hang("memorial_walter", "parlor", "west", 13.4, 0.42, "oval", y=2.5),
    hang("print_seance", "parlor", "north", -10.9, 0.62),
    hang("violin", "music", "north", -17.1, 0.95, "walnut"),
    hang("cameron_julia", "music", "east", 9, 0.55, "black", follows=True, y=2.25),
    hang("oval_lady", "music", "east", 13.6, 0.4, "oval", follows=True),
    hang("vanitas", "library", "north", -12.4, 0.85, "black"),
    hang("writing_master", "library", "south", -16.9, 0.95, "gilt"),
    hang("print_prices", "showroom", "south", -12.2, 0.75),
    hang("mortuary", "showroom", "south", -11.4, 0.55, "black", tilt=-2),
    hang("snow", "showroom", "west", -12.9, 0.55, "walnut"),
    hang("memorial_mary", "chapel", "south", -5.4, 0.5, "oval"),
    hang("ruins", "chapel", "west", -12.4, 0.6, "black"),
    hang("strangler", "chapel", "south", 5.4, 0.65, "black"),
    hang("haunting", "secret", "east", -4.2, 0.6, "black"),
    hang("heron", "dining", "north", 5, 0.95, "gilt"),
    hang("amazone", "dining", "west", 14.1, 0.95, "gilt", tilt=-1.8),
    hang("fruit", "dining", "south", 8.0, 0.95, "walnut"),
    hang("north_cape", "back_hall", "south", 17.5, 0.75, "walnut"),
    hang("curfew", "kitchen", "south", 17.2, 0.5, "walnut", y=2.5),
    hang("moths", "conservatory", "north", 17.0, 0.6, "black"),
    # Upstairs
    hang("oval_gentleman", "gallery", "north", -1.2, 0.42, "oval", follows=True, y=2.5),
    hang("sibylle", "gallery", "north", 3.6, 0.55, "gilt"),
    hang("milkel", "mistress", "north", -10.9, 0.8, "gilt"),
    hang("pronoia", "mistress", "east", 13.5, 0.95, "gilt"),
    hang("girl_grapes", "nursery", "north", -17.7, 0.85, "walnut"),
    hang("print_card", "nursery", "east", 9.5, 0.42, "black"),
    hang("old_lady", "corridor", "north", -10.7, 0.9, "gilt", y=1.7, follows=True),
    hang("phoenix", "corridor", "north", -0.7, 0.8, "gilt", y=1.7, tilt=2, follows=True),
    hang("signora", "corridor", "north", 8.8, 0.85, "gilt", y=1.7, follows=True),
    hang("owls", "corridor", "south", -17.4, 0.6, "black", y=1.7),
    hang("gargoyle", "corridor", "south", -4.5, 0.6, "black", y=1.7, tilt=-2.5),
    hang("raven", "corridor", "south", 3.6, 0.65, "black", y=1.7),
    hang("sleep_of_reason", "north", "south", -2.0, 0.6, "black"),
    hang("waterfall", "north", "west", -11.0, 0.8, "gilt"),
    hang("cameron_carlyle", "north_east", "south", 2.2, 0.55, "black"),
    hang("moonlight_marine", "north_east", "east", -11.4, 0.7, "gilt"),
    hang("cameron_elaine", "lodger", "west", -10.6, 0.6, "walnut"),
    hang("mary_arthur", "sewing", "south", 17.2, 0.85, "walnut"),
    hang("oval_girl", "dolls", "north", 17.2, 0.42, "oval", follows=True, y=2.5),
    hang("thinker", "guest", "north", 5.2, 0.95, "walnut"),
    # Top and bottom
    hang("print_galvanic", "laboratory", "east", 8.8, 0.72, y=2.25),
    hang("print_finch", "studio", "east", 9.4, 0.6),
]
PLACED += [p for one in PICTURES for p in one]
