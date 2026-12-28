"""B16, the seventh circle: the boiler hall under everything, and the wood that has grown out of it.

Five boilers of 1931 stand along the east side with fire behind their doors. The pipes that leave them fork and branch
over the hall like boughs and come down as trunks in the west. A channel of slag runs through the wood between brass
rails and goes over the edge of the shaft. The shapes come from tools/inferno_models/b16_boilers.py, which also says
where the trunks, rails and bridges are.
"""
import sys
from pathlib import Path

from floor_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "inferno_models"))
import b16_plan as plan

LOOK = {"floor": "inferno_b16_floor", "ceiling": "basement_brick", "wall": "inferno_b16_wall", "stairs": "plant_iron", "rail": "inferno_b16_steel"}
UP = plan.DECK
ART = "res://art/models/inferno_b16/"
DECKS = [ # The iron floor, 15 cm up, on both sides of the channel.
    (-17.95, -4.95, -13.4, 28.95), (-12.4, 1.45, -8.3, 26.7), (-12.4, -4.95, -8.1, 1.45), (-8.3, 23.1, -2.6, 26.7), (-1.6, 23.1, 12.3, 26.7), (12.3, 24.75, 17.95, 26.7), (-13.4, 27.7, 17.95, 28.95)]


def art(*names, boxes=(), **k):
    return prop(list(boxes), [{"scene": f"{ART}{name}.glb", "at": [0, 0, 0]} for name in names], **k)


def slope(x0, z0, x1, z1, out, high=UP + .01, run=.5):
    """Nothing seen, but the player walks up it: no step can be climbed. `out` is where the edge goes down to."""
    tilt = math.degrees(math.atan2(high, run))
    nx, ny = high / math.hypot(high, run) * .05, run / math.hypot(high, run) * .05
    if out in "ew":
        way = 1 if out == "e" else -1
        return b(math.hypot(high, run), .1, z1 - z0, x0 + way * (run / 2 - nx), high / 2 - ny - .05, (z0 + z1) / 2, "none", solid=True, turn=[0, 0, rn(-way * tilt)])
    way = 1 if out == "s" else -1
    return b(x1 - x0, .1, math.hypot(high, run), (x0 + x1) / 2, high / 2 - ny - .05, z0 + way * (run / 2 - nx), "none", solid=True, turn=[rn(way * tilt), 0, 0])


def rails():
    boxes = []
    for (x0, z0), (x1, z1) in plan.RAILS:
        boxes.append(hit(max(x1 - x0, .08), 1.0, max(z1 - z0, .08), (x0 + x1) / 2, UP, (z0 + z1) / 2))
    for z in plan.BRIDGES_W:
        boxes += [hit(1.5, .1, 1.3, -12.9, .08, z), hit(1.5, .95, .06, -12.9, UP, z - .65), hit(1.5, .95, .06, -12.9, UP, z + .65)]
    for x in plan.BRIDGES_S:
        boxes += [hit(1.3, .1, 1.5, x, .08, 27.2), hit(.06, .95, 1.5, x - .65, UP, 27.2), hit(.06, .95, 1.5, x + .65, UP, 27.2)]
    return [*boxes, hit(1.2, .1, 3.6, -2.1, .08, 24.9), hit(.5, 1.05, 1.7, 15.45, 0, 27.2), hit(1.36, 1.2, .46, -12.9, 0, -3.85)]


PROPS = {
    "inferno_b16_hall": prop([], script="inferno/b16_hall"),
    "inferno_b16_shell": art("ceiling", "walls"),
    "inferno_b16_channel": art("channel", boxes=rails()),
    "inferno_b16_deck": prop([*[s(x1 - x0 - .01, UP, z1 - z0 - .01, (x0 + x1) / 2, 0, (z0 + z1) / 2, "inferno_b16_deck") for x0, z0, x1, z1 in DECKS],
                              *[b(max(x1 - x0, .06), UP + .01, max(z1 - z0, .06), (x0 + x1) / 2, 0, (z0 + z1) / 2, "hotel_brass") for x0, z0, x1, z1 in ((-8.33, 1.45, -8.27, 23.1), (-8.3, 23.07, -2.7, 23.13), (-1.5, 23.07, 12.3, 23.13))],
                              slope(-8.27, 1.45, -8.27, 23.1, "e"), slope(-8.3, 23.07, -2.7, 23.07, "n"), slope(-1.5, 23.07, 12.3, 23.07, "n"), slope(12.3, 23.1, 12.3, 24.75, "e"), slope(12.3, 24.75, 17.95, 24.75, "n")], merge=True),
    "inferno_b16_wood": art("wood_west_north", "wood_west_middle", "wood_west_south", "wood_south", "wood_north", "wood_east", boxes=[hit(r * 1.8, 2.0, r * 1.8, x, 0, z) for x, z, r in plan.trunks()]),
    "inferno_b16_boiler": prop([hit(4.24, 3.9, 5.0, 0, 0, -2.45)], [{"scene": f"{ART}boiler.glb", "at": [0, 0, 0]}], script="inferno/b16_boiler"),
    "inferno_b16_gauges": prop([b(3.1, 1.7, .06, 0, 1.25, .03, "marble_black"), b(3.2, .07, .1, 0, 1.2, .05, "hotel_brass"), b(3.2, .07, .1, 0, 2.93, .05, "hotel_brass"), b(.07, 1.75, .1, -1.57, 1.22, .05, "hotel_brass"), b(.07, 1.75, .1, 1.57, 1.22, .05, "hotel_brass"),
                                *[tube([[x, .15, .09], [x, 1.2, .09]], .018, "hotel_brass") for x in (-1.2, -.7, 0, .7, 1.2)]], script="inferno/b16_gauges"),
}

PLACES = [
    P("b16_hall", "inferno_b16_hall", 0, 0), P("b16_shell", "inferno_b16_shell", 0, 0), P("b16_deck", "inferno_b16_deck", 0, 0), P("b16_channel", "inferno_b16_channel", 0, 0), P("b16_wood", "inferno_b16_wood", 0, 0),
    *[P(f"b16_boiler_{i + 1}", "inferno_b16_boiler", plan.FRONT, z, -90, number=i + 1) for i, z in enumerate(plan.BOILERS)],
    P("b16_gauges_west", "inferno_b16_gauges", -5.0, 1.6), P("b16_gauges_east", "inferno_b16_gauges", 5.0, 1.6, first=5),
    P("b16_coal_1", "plant_coal_heap", 11.6, 6.45, 0, size=[1.9, .75, 1.7], shape_seed=3), P("b16_coal_2", "plant_coal_heap", 11.5, 15.45, 0, size=[2.1, .9, 1.8], shape_seed=8), P("b16_coal_3", "plant_coal_heap", 15.6, .1, 0, size=[4.2, 1.7, 3.6], shape_seed=5),
    *[P(f"b16_lamp_shade_{i}", "plant_lamp_long", x, z, 0, 2.7) for i, (x, z, e) in enumerate(((-6.4, 24.5, 1.2), (0, 5.0, 2.4), (-9.4, 12.6, 1.2), (10.6, .9, 1.2)))],
    P("b16_barrow", "plant_barrow", 10.9, 19.9, 64), P("b16_ash_cart", "plant_ash_cart", 11.5, 10.9, 24), P("b16_shovels", "plant_shovels", 10.2, -4.72), P("b16_buckets", "plant_fire_buckets", -9.6, -4.72, 0, UP),
    P("b16_bench", "plant_bench", 13.8, -4.3, 0), P("b16_chair", "plant_old_chair", 10.9, 1.6, 205),
]

FIRE, SLAG, LAMP = "#ff7a22", "#ff5216", "#ffb46a"
LIGHTS = [
    *[Lt(f"b16_fire_{i + 1}", 11.7, z, 1.35, (.3, .3), 1.5, 8.5, FIRE, panel=False) for i, z in enumerate(plan.BOILERS)],
    *[Lt(f"b16_slag_{i}", x, z, .8, (.3, .3), 1.35, 8.5, SLAG, panel=False) for i, (x, z) in enumerate(((-12.9, 1.0), (-12.9, 9.0), (-12.9, 17.5), (-11.5, 26.4), (-2.1, 25.6), (5.5, 27.2)))],
    *[Lt(f"b16_lamp_{i}", x, z, 2.86, (.26, .26), e, 7.5, LAMP) for i, (x, z, e) in enumerate(((-6.4, 24.5, 1.2), (0, 5.0, 2.4), (-9.4, 12.6, 1.2), (10.6, .9, 1.2)))],
]

VIEWS = [
    ("arrive", (7.4, 11.0), 262, -2), ("boilers", (9.4, 23.6), 340, 1), ("boilers_south", (8.9, 4.4), 205, 1), ("boiler", (10.2, 8.7), 270, 2), ("south", (8.8, 24.6), 88, -2), ("bridge", (.9, 25.4), 78, -14),
    ("wood", (-6.4, 24.9), 80, 2), ("wood_west", (-9.6, 20.6), 32, 3), ("wood_in", (-10.8, 11.8), 78, -4), ("wood_deep", (-16.0, 21.4), 338, 0), ("river", (-11.7, 5.0), 160, -12), ("gallery_west", (-9.4, 6.6), 184, 2), ("north", (8.6, 5.2), 84, 2),
    ("lobby", (0, 6.6), 0, 2), ("fall", (.5, 19.4), 140, -18, 3.4), ("over", (7.45, 15.5), 88, -22, 6.67), ("up", (-10.0, 14.0), 60, 34), ("coal", (9.6, 3.0), 305, -8),
]
