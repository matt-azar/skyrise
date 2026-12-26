"""The Grand Carousel, its band organ, and the Captive Airships above them.

The parts that turn are models from tools/pier_carousel. This lays out what stands still.
"""
from pier_kit import *

X, Z = 0.0, 8.5 # The middle of the well.


def frame():
    """What the carousel stands on and in. Its origin is the well's middle."""
    ply = []
    # The ramp up to the deck, with cleats and side rails
    slope = math.degrees(math.atan2(0.3, 1.0))
    ply += [b(1.08, 0.05, 1.05, 2.5, 0.125, -3.86, WOOD, turn=[-slope, 0, 0], solid=True)]
    ply += [b(1.0, 0.015, 0.035, 2.5, 0.02 + 0.3 * (i + 0.5) / 6 + 0.012, -4.36 + (i + 0.5) / 6, "#5d5346 r0.9", turn=[-slope, 0, 0]) for i in range(6)]
    for x in (1.9, 3.1):
        ply += [s(0.06, 0.95, 0.06, x, 0, z, CREAM, r=0.012) for z in (-4.46, -3.55)]
        ply += [s(0.05, 0.05, 0.9, x, 0.93, -4.0, RUSTY["teal"]), b(0.04, 0.04, 0.9, x, 0.5, -4.0, RUSTY["teal"]), hit(0.06, 1.05, 0.95, x, 0, -4.0)]
        ply.append(sph(0.1, 0.1, 0.1, x, 0.96, -3.55, GOLD, sides=8))
    # Oil and dust under the edge
    ply.append(cyl(8.6, 0.004, 0, 0.001, 0, "#3a332b r0.95"))
    return prop(ply, merge=True)


def lever_stand():
    parts = [s(0.34, 0.86, 0.26, 0, 0, 0, RUSTY["coral"], r=0.02), s(0.4, 0.04, 0.32, 0, 0.86, 0, GOLD, r=0.012),
             b(0.05, 0.02, 0.14, 0, 0.9, 0, IRON), cyl(0.13, 0.03, 0.08, 0.6, 0.135, GOLD, turn=[90, 0, 0]), cyl(0.09, 0.034, 0.08, 0.62, 0.135, "#e6dcc0 r0.5", turn=[90, 0, 0]),
             b(0.012, 0.05, 0.004, 0.085, 0.63, 0.155, "#8f2f2a r0.6", turn=[0, 0, 35])]
    return prop(parts, merge=True)


def ring_board():
    """Where the brass rings that somebody caught are hung."""
    parts = [s(0.05, 1.55, 0.05, x, 0, 0, CREAM, r=0.01) for x in (-0.24, 0.24)]
    parts += [s(0.56, 0.44, 0.03, 0, 1.13, 0.0, "pier_wall_teal"), b(0.6, 0.035, 0.05, 0, 1.56, 0, GOLD, r=0.01), b(0.6, 0.035, 0.05, 0, 1.1, 0, GOLD, r=0.01)]
    parts += [tube([[x, y + 0.045, 0.01], [x, y + 0.035, 0.05], [x, y + 0.05, 0.06]], 0.005, GOLD, sides=5) for x in (-0.13, 0, 0.13) for y in (1.42, 1.29)]
    return prop(parts, merge=True)


def ring_arm():
    """A post whose wooden arm holds out the rings. The arm reaches toward -X."""
    parts = [cyl(0.34, 0.05, 0, 0, 0, IRON, solid=True), lathe([[0.07, 0], [0.055, 0.1], [0.045, 0.5], [0.06, 0.55], [0.045, 0.6], [0.04, 2.1], [0.07, 2.16], [0.05, 2.24], [0, 2.3]], 0, 0.04, 0, RUSTY["coral"], sides=14, solid=True),
             b(0.62, 0.11, 0.07, -0.33, 1.98, 0, CAR["teal"], r=0.02), b(0.3, 0.2, 0.12, -0.14, 1.95, 0, CREAM, r=0.03), b(0.14, 0.03, 0.045, -0.7, 2.035, 0, GOLD, r=0.008), b(0.14, 0.02, 0.045, -0.7, 1.99, 0, GOLD, r=0.006),
             tube([[-0.02, 1.5, 0], [-0.25, 1.75, 0], [-0.42, 1.98, 0]], 0.014, IRON), cyl(0.09, 0.32, -0.12, 2.12, 0, GOLD),
             prism([[-0.16, 0], [0.16, 0], [0.16, 0.2], [0, 0.28], [-0.16, 0.2]], 0.016, 0, 1.3, 0.07, "pier_wall_cream")]
    return prop(parts, merge=True)


PROPS = {
    "pier_carousel_ride": prop([], script="pier/carousel_ride"),
    "pier_carousel_organ": prop([hit(2.36, 2.7, 0.8, 0, 0, -0.03)], script="pier/carousel_organ"),
    "pier_carousel_airships": prop([], script="pier/carousel_airships"),
    "pier_carousel_frame": frame(),
    "pier_carousel_stand": lever_stand(),
    "pier_carousel_rings": ring_board(),
    "pier_carousel_arm": ring_arm(),
    "pier_carousel_gate": prop(gate(1.2), merge=True),
    # Fence pieces by length.
    **{f"pier_carousel_fence_{n}": prop(fence(length), merge=True) for n, length in (("west", 8.0), ("east", 9.0), ("south", 11.0), ("organ", 2.3), ("gate", 1.25), ("lever", 1.0), ("end", 0.3))},
    # The airships' gate stands before the railing.
    "pier_carousel_mooring": prop([q for x in (-0.72, 0.72) for q in (s(0.09, 1.9, 0.09, x, 0, 0, CREAM, r=0.015), sph(0.13, 0.13, 0.13, x, 1.88, 0, GOLD, sides=10), b(0.13, 0.05, 0.13, x, 0, 0, IRON))]
                                  + [b(1.4, 0.05, 0.05, 0, 1.78, 0, RUSTY["coral"]), *bulbs(-0.6, 0.6, 1.75, 0.03, 0.2)], merge=True),
}


def place():
    F = "pier_carousel_fence_"
    ground = [
        P("carousel_ride", "pier_carousel_ride", X, Z), P("carousel_frame", "pier_carousel_frame", X, Z),
        P("carousel_organ", "pier_carousel_organ", -4.2, 4.42, 180),
        P("carousel_gate", "pier_carousel_gate", 0, 4.0, 180),
        P("carousel_fence_organ", F + "organ", -1.75, 4.0), P("carousel_fence_gate", F + "gate", 1.25, 4.0),
        P("carousel_fence_lever", F + "lever", 3.63, 4.0), P("carousel_fence_end", F + "end", 5.362, 4.002),
        P("carousel_fence_west", F + "west", -5.5, 9.0, 90), P("carousel_fence_east", F + "east", 5.5, 8.5, 90), P("carousel_fence_south", F + "south", 0.002, 13.002),
        P("carousel_lever", "pier_carousel_stand", 4.35, 4.2, 180), P("carousel_rings", "pier_carousel_rings", 4.95, 3.96, 180),
        P("carousel_arm", "pier_carousel_arm", 3.79, 5.32, 40),
        sign("carousel_ride_sign", 0, 4.02, 180, 1.14, "THE GRAND CAROUSEL", 1.14, 0.3, small="FREE  ·  CATCH THE BRASS RING", bulbs=False),
        sign("carousel_rings_sign", 4.95, 3.93, 180, 1.6, "BRASS RINGS", 0.6, 0.16, bulbs=False, board="pier_wall_teal"),
    ]
    air = [
        P("carousel_airships", "pier_carousel_airships", X, Z),
        P("carousel_mooring", "pier_carousel_mooring", 0, 13.24),
        P("carousel_airships_lever", "pier_carousel_stand", 1.55, 13.36),
        sign("carousel_airships_sign", 0, 13.24, 0, 1.86, "CAPTIVE AIRSHIPS", 1.9, 0.46, small="SIX FLYING SHIPS  ·  1904"),
    ]
    lights = [
        Lt("carousel_front", 0, 4.3, 3.3, (0.2, 0.2), 0.9, 5, WARM, panel=False, rep=(2, 1, 4.6, 0)),
        Lt("carousel_under", 0, 8.5, 2.9, (0.3, 0.3), 0.8, 6, WARM, panel=False),
    ]
    high = [Lt(f"carousel_well_{n}", 0, 8.5, 2.6, (0.4, 0.4), 1.2, 9, WARM if n != 2 else ROSE, panel=False) for n in (1, 2)]
    return {"props": ground + on(2, *air), "lights": lights + on(1, high[0]) + on(2, high[1]) + on(3, Lt("carousel_top", 0, 8.5, 4.6, (0.4, 0.4), 1.2, 8, WARM, panel=False))}


VIEWS = [
    {"name": "arrival", "level": 35, "at": [0, 1.67, 1.9], "yaw": 180, "pitch": 6},
    {"name": "horses", "level": 35, "at": [-1.2, 1.67, 3.55], "yaw": 195, "pitch": -2},
    {"name": "organ", "level": 35, "at": [-3.6, 1.67, 2.2], "yaw": 165, "pitch": 6},
    {"name": "deck", "level": 35, "at": [1.9, 1.97, 6.3], "yaw": 95, "pitch": -4},
    {"name": "rider", "level": 35, "station": "Generated/Props/CarouselRide/Seat", "use": True, "at": [0, 1.67, 3.4], "yaw": 180, "pitch": 0},
    {"name": "running", "level": 35, "at": [2.6, 1.67, 3.0], "yaw": 160, "pitch": 4},
    {"name": "above", "level": 36, "at": [0, 1.67, 3.3], "yaw": 180, "pitch": -14},
    {"name": "airship_rider", "level": 37, "station": "Generated/Props/CarouselAirships/Seat", "use": True, "at": [0, 1.67, 14], "yaw": 0, "pitch": 0},
    {"name": "airships", "level": 37, "at": [-2.4, 1.67, 14.2], "yaw": -20, "pitch": 10},
]
