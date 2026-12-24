#!/usr/bin/env python3
"""The cars of the drive-in, and the lot they stand on. Run through diner.py. See there.

The models come from tools/diner/cars.py, the pictures from tools/diner/car_art.py and the
sounds from tools/audio/diner_cars.py. Scripts: game/props/diner/cars_*.gd.
"""
from diner_kit import *

COLUMNS, ROWS = (-17.7, -14.5, -11.3, -8.1, -4.9), (-2.7, 6.4)
HUMP = -1.47 # As in cars_lot.gd
LENS, CONCRETE = "#ffdf9c r0.4 g2.4", "#cfcabb r0.9"
kinds = {}


def spot(space): return COLUMNS[(space - 1) % 5], ROWS[(space - 1) // 5]


def car(space, model, owner, paint, second, plate, dust, glove, rust=0.0, **k):
    return P(f"cars_space_{space}", "diner_cars_car", *spot(space), 180, model=model, space=space, bay=str(space), owner_of=owner, paint=paint, second=second, plate=plate,
             dust=dust, rust=rust, glove=glove, key="in", **k)


def post(x, z):
    """A low lamp in the shape of a rocket's nose, which a car can't pass and a person can."""
    return [lathe([[.105, 0], [.105, .05], [.078, .075], [.070, .42]], x, 0, z, CREAM, 14), lathe([[.082, 0], [.090, .03], [.082, .06]], x, .42, z, CHERRY, 14),
            lathe([[.062, 0], [.066, .05], [.060, .10]], x, .48, z, LENS, 14), lathe([[.112, 0], [.118, .012], [.070, .055], [.024, .115], [.006, .17], [0, .175]], x, .575, z, TURQUOISE, 14),
            hit(.2, .72, .2, x, 0, z)]


def posts(name, spots):
    kinds["diner_cars_posts_" + name] = prop([q for x, z in spots for q in post(x, z)], merge=True, lods=True)


EAST, WEST, SOUTH = -2.6, (-20, -15.5), (-7.5, -2.6)
posts("forecourt", [(0, z) for z in (2.7, 4.5, 6.3, 8.1, 9.9, 11.7, 13.4)])
posts("yard", [(0, z) for z in (-4.4, -6.2, -8.0, -9.8, -11.6, -13.4)])
posts("corners", [(x, 0) for x in (-18.5, -17.0, -5.9, -4.25)])

kinds["diner_cars_lot"] = prop([], script="diner/cars_lot")
stop_ = [s(1.7, .13, .15, 0, 0, 0, CONCRETE, r=.03), b(.34, .004, .152, -.5, .128, 0, "#d8b13a r0.8"), b(.34, .004, .152, .5, .128, 0, "#d8b13a r0.8"), cyl(.03, .02, -.72, .125, 0, STEEL), cyl(.03, .02, .72, .125, 0, STEEL)]
kinds["diner_cars_wheel_stop"] = prop(stop_, merge=True)
kinds["diner_cars_bin"] = prop([
    lathe([[.23, 0], [.235, .02], [.225, .04], [.232, .30], [.238, .32], [.232, .34], [.232, .60], [.238, .62], [.232, .64], [.228, .74]], 0, 0, 0, TURQUOISE, 28),
    lathe([[.234, 0], [.234, .10]], 0, .43, 0, CREAM, 28), lathe([[.236, 0], [.244, .015], [.236, .03]], 0, .735, 0, STEEL, 28),
    lathe([[.225, 0], [.218, .10], [.19, .19], [.13, .255], [.05, .285], [0, .29]], 0, .76, 0, CREAM, 28), sph(.05, .05, .05, 0, 1.04, 0, CHERRY),
    b(.40, .24, .10, 0, .80, .165, TURQUOISE, r=.02), hit(.44, 1.0, .44, 0, 0, 0)], script="waste_bin", merge=True, lods=True)
kinds["diner_cars_car"] = prop([], script="diner/cars_car")
wprops("diner_cars", kinds)

PROPS = [
    P("cars_lot", "diner_cars_lot", -11.3, -2.7),
    P("cars_posts_forecourt", "diner_cars_posts_forecourt", EAST, 0), P("cars_posts_yard", "diner_cars_posts_yard", EAST, 0), P("cars_posts_corners", "diner_cars_posts_corners", 0, 11.4),
    *[P(f"cars_stop_{n}", "diner_cars_wheel_stop", spot(n)[0], spot(n)[1] + HUMP - .66) for n in (1, 4, 6, 9, 10)],
    P("cars_bin_tower", "diner_cars_bin", -2.92, -.4, -90, slot=[0, .92, .225]), P("cars_bin_booth", "diner_cars_bin", -15.2, 11.1, 180, slot=[0, .92, .225]), P("cars_bin_west", "diner_cars_bin", -19.7, 1.9, 90, slot=[0, .92, .225]),
    # The car the player may drive.
    car(3, "star57", "yours", "2f9f98", "efe5cd", "CMT-057", .06, "The registration. The name on it is yours, in somebody's handwriting. Paid in full.", drives=True, tuned=0),
    car(1, "woodie49", "family", "5a2020", "e6dcc4", "4H-7721", .22, "A map of the whole country. The Comet is circled, and so is home, and there is no road between them.", tuned=2),
    car(4, "stepside51", "skip", "5f8288", "e6dcc4", "T-30418", .48, "Fuses, a spatula, and an unopened letter from a restaurant in Chicago.", rust=.34, tuned=4),
    car(6, "dome48", "sweet", "6a5a44", "6a5a44", "1M-2206", .30, "A roll of dimes and two tickets. The second feature is circled.", rust=.10, tuned=0),
    car(9, "hardtop57", "letterman", "a51d27", "f1e7d0", "GO-CATS", .10, "A ring box, empty, and a speech in pencil. The last line says: well?", tuned=1),
    car(10, "dome48", "ivy", "23414a", "d9d2bd", "IV-1004", .03, "Two forks in a napkin. One is worn. The other has never been used.", tuned=3),
]
LIGHTS = [glow("cars_forecourt_posts", -2.9, 4.6, .7, .5, 3.6, BUTTER_LIGHT := "#ffdf9c", rep=(1, 2, 0, 6.4)), glow("cars_yard_posts", -2.9, -8.6, .7, .5, 4.0, BUTTER_LIGHT),
          glow("cars_corner_west", -17.7, 11.0, .7, .5, 3.4, BUTTER_LIGHT), glow("cars_corner_east", -5.0, 11.0, .7, .5, 3.4, BUTTER_LIGHT)]
VIEWS = [
    view("cars_lot", -3.4, 10.8, 52, -9, y=2.9), view("cars_star", -8.3, -6.6, 142, -14, y=1.75), view("cars_star_back", -13.9, 1.7, -38, -14, y=1.7), view("cars_seat", -11.72, -2.45, 0, -6, y=1.44),
    view("cars_dash", -11.72, -2.45, -8, -32, y=1.42), view("cars_woodie", -15.4, -6.2, 145, -10), view("cars_pickup", -5.6, 1.4, 38, -12), view("cars_ivy", -7.4, 2.6, 212, -12), view("cars_red", -10.6, 2.8, 212, -12), view("cars_hump", -6.6, -5.4, 215, -12, y=.8), view("cars_things", -8.72, 6.5, 0, -30, y=1.35), view("cars_ivy_in", -4.5, 6.9, 0, -18, y=1.45), view("cars_truck_in", -8.52, -2.3, 0, -20, y=1.6), view("cars_front", -11.3, -9.4, 180, -8),
]
