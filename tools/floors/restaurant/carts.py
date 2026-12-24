"""What stands on wheels in the dining room: the duck press, crêpes Suzette, the cheese and the
desserts. The still parts are here. Everything that moves, opens or burns is in
game/props/restaurant/carts/, where trolley.gd draws the wheels and does the pushing.

A trolley's top is at 0.84, its front faces +Z, and nothing on it may reach past its edge.
"""
from kit import *

TOP = 0.84
VERDE, ENAMEL, FROST = "#1f3a35 r0.14", "#0f4a50 r0.18 m0.1", "#e8f2ec r0.06 a0.09"
MARBLE = "#cfc8b6 r0.22" # Under the cheese.
SILVER = "#dcdad2 r0.2 m0.82" # Less of a mirror than the kit's, as these stand far from the reflection's middle.
DARK = "#2a1a12 r0.4"


def cart(w, d, under=()):
    """A trolley w long: two shelves on four stems that curl, enamel aprons and a bar to push."""
    a, c = w / 2, d / 2
    parts = [b(w, 0.03, d, 0, TOP - 0.03, 0, WOOD_, r=0.012), b(w - 0.05, 0.003, d - 0.05, 0, TOP - 0.0015, 0, VERDE),
             b(w - 0.12, 0.026, d - 0.06, 0, 0.3, 0, WOOD_, r=0.01), b(w - 0.06, 0.012, 0.012, 0, TOP - 0.022, c, GILT, r=0.005)]
    for z in (-1, 1): # An apron on each long side, with a stem running through it.
        parts += [b(w - 0.16, 0.12, 0.012, 0, TOP - 0.15, z * (c - 0.035), ENAMEL, r=0.005),
                  tube(bend([-a + 0.1, TOP - 0.14, z * (c - 0.026)], [-a * 0.6, TOP - 0.06, z * (c - 0.024)], [-a * 0.25, TOP - 0.13, z * (c - 0.024)], [0, TOP - 0.05, z * (c - 0.024)],
                            [a * 0.25, TOP - 0.13, z * (c - 0.024)], [a * 0.6, TOP - 0.06, z * (c - 0.024)], [a - 0.1, TOP - 0.14, z * (c - 0.026)], steps=5), 0.005, GILT, sides=5)]
        parts += [sph(0.05, 0.022, 0.012, i * a * 0.42, TOP - 0.105, z * (c - 0.026), GILT, sides=8) for i in (-1, 1)]
    for x in (-1, 1):
        for z in (-1, 1):
            px, pz = x * (a - 0.06), z * (c - 0.04)
            parts += [tube(bend([px - x * 0.02, 0.1, pz], [px + x * 0.025, 0.22, pz], [px - x * 0.015, 0.45, pz], [px + x * 0.02, 0.68, pz], [px, TOP - 0.02, pz]), 0.015, WOOD_, sides=7),
                      tube(bend([px - x * 0.02, 0.44, pz], [px - x * 0.09, 0.56, pz], [px - x * 0.11, 0.66, pz], [px - x * 0.06, 0.69, pz], [px - x * 0.05, 0.65, pz]), 0.006, GILT, sides=5),
                      sph(0.045, 0.045, 0.045, px, TOP - 0.004, pz, GILT, sides=10)]
        parts.append(b(0.02, 0.03, d - 0.08, x * (a - 0.08), 0.1, 0, IRON, r=0.006)) # The axle's beam.
    # A low rail behind, and the bar at the end.
    parts += [tube([[-a + 0.06, TOP + 0.05, -c + 0.03], [a - 0.06, TOP + 0.05, -c + 0.03]], 0.006, GILT, sides=6)]
    parts += [cyl(0.008, 0.05, -a + 0.06 + (w - 0.12) * i / 6, TOP, -c + 0.03, GILT) for i in range(7)]
    parts += [tube(bend([a - 0.02, TOP - 0.03, -c + 0.09], [a + 0.05, TOP - 0.02, -c + 0.09], [a + 0.1, TOP + 0.07, -c + 0.09], [a + 0.11, TOP + 0.09, -c + 0.13], [a + 0.11, TOP + 0.09, c - 0.13],
                        [a + 0.1, TOP + 0.07, c - 0.09], [a + 0.05, TOP - 0.02, c - 0.09], [a - 0.02, TOP - 0.03, c - 0.09], steps=5), 0.011, GILT, sides=7)]
    parts += [hit(w, TOP - 0.1, d, 0, 0.1, 0), hit(0.12, 0.12, d - 0.16, a + 0.06, TOP - 0.02, 0)]
    return parts + list(under)


def plates(x, z, n, y=0.326, r=0.13):
    """A pile of plates: one body and a rim for each."""
    out = [lathe([[0, 0], [0.07, 0], [r, 0.014], [r, 0.0165 * n], [r - 0.01, 0.0165 * n - 0.002], [0.08, 0.0165 * n - 0.008], [0, 0.0165 * n - 0.008]], x, y, z, "#d9d3c4 r0.35", sides=24)]
    return out + [lathe([[r - 0.012, 0.004], [r + 0.004, 0.009], [r + 0.0045, 0.0115], [r - 0.012, 0.012]], x, y + 0.0165 * i + 0.004, z, "#efeadd r0.22" if i % 4 else "#1f6468 r0.35", sides=24) for i in range(n)]


def linen(x, z, n, y=0.326, w=0.2, d=0.15):
    return [b(w, 0.014, d, x + 0.003 * (i % 3 - 1), y + 0.0145 * i, z, "#eee8da r0.9" if i % 3 else "#dfe6e0 r0.9", r=0.006) for i in range(n)]


def cloche(x, z, r=0.13, y=0.326):
    return [lathe([[r + 0.008, 0], [r + 0.01, 0.006], [r, 0.012], [r * 0.99, 0.05], [r * 0.86, r * 0.62], [r * 0.55, r * 0.92], [0.014, r * 1.05], [0.01, r * 1.05 + 0.014], [0.02, r * 1.05 + 0.03], [0, r * 1.05 + 0.042]], x, y, z, SILVER, sides=28)]


def pan(x, z, r, h, y=0.326, turn=20):
    """A copper pan hung up to nobody's use, on the lower shelf."""
    s_, c = math.sin(math.radians(turn)), math.cos(math.radians(turn))
    return [lathe([[0, 0], [r - 0.006, 0], [r, 0.006], [r, h], [r + 0.004, h + 0.003], [r - 0.004, h + 0.003], [r - 0.005, 0.006], [0, 0.005]], x, y, z, COPPER, sides=28),
            tube([[r * c, h * 0.8, r * s_], [(r + 0.05) * c, h, (r + 0.05) * s_], [(r + 0.17) * c, h + 0.012, (r + 0.17) * s_]], 0.007, BRONZE, x=x, y=y, z=z, sides=6)]


# --- The duck press, in silver. Its drum stands at the middle of the trolley.

PRESS_Z = -0.06


def press():
    """The still part: a foot like a lily pad, two stems, the drum, and the beam the screw runs through."""
    z, y = PRESS_Z, TOP
    p = [b(0.42, 0.022, 0.3, 0, y + 0.028, z, SILVER, r=0.01), b(0.37, 0.014, 0.25, 0, y + 0.048, z, SILVER, r=0.006)]
    for x in (-1, 1):
        for k in (-1, 1):
            p += [sph(0.05, 0.04, 0.05, x * 0.17, y, z + k * 0.11, SILVER, sides=12)]
        # Columns that swell and narrow, with a leaf at the foot and one under the beam.
        p += [lathe([[0, 0], [0.036, 0], [0.038, 0.012], [0.024, 0.03], [0.02, 0.06], [0.026, 0.1], [0.018, 0.2], [0.0165, 0.36], [0.022, 0.44], [0.017, 0.47], [0.03, 0.5], [0.032, 0.52], [0, 0.52]], x * 0.15, y + 0.06, z, SILVER, sides=18)]
        for t in range(5):
            u = 2 * math.pi * t / 5
            p += [tube(bend([0.024 * math.cos(u), 0.04, 0.024 * math.sin(u)], [0.03 * math.cos(u), 0.1, 0.03 * math.sin(u)], [0.036 * math.cos(u), 0.15, 0.036 * math.sin(u)], [0.05 * math.cos(u), 0.17, 0.05 * math.sin(u)], steps=4), 0.005, SILVER, x=x * 0.15, y=y + 0.05, z=z, sides=5)]
        # The brace from the column to the beam: the whiplash line, in silver.
        p += [tube(bend([x * 0.15, 0.36, 0], [x * 0.215, 0.42, 0], [x * 0.235, 0.52, 0], [x * 0.19, 0.6, 0], [x * 0.17, 0.57, 0]), 0.0075, SILVER, y=y, z=z, sides=7)]
    beam = arc(0, 0.5, 0.2, 200, 340, 1)
    top = [[-0.19, 0.0], [0.19, 0.0], [0.2, 0.03], [0.14, 0.055], [0.06, 0.095], [-0.06, 0.095], [-0.14, 0.055], [-0.2, 0.03]]
    p += [prism(top, 0.06, 0, y + 0.575, z, SILVER), prism([[q[0] * 0.8, q[1] * 0.7] for q in top], 0.07, 0, y + 0.586, z, GILT)]
    p += [lathe([[0, 0], [0.034, 0], [0.038, 0.01], [0.03, 0.03], [0.03, 0.11], [0.04, 0.12], [0.04, 0.13], [0.0, 0.13]], 0, y + 0.56, z, SILVER, sides=20)]
    # The drum, with its ribs, and the lip the juice runs from.
    p += [lathe([[0, 0], [0.095, 0], [0.1, 0.008], [0.092, 0.02], [0.088, 0.03], [0.088, 0.2], [0.095, 0.206], [0.097, 0.214], [0.09, 0.218], [0.082, 0.214], [0.081, 0.03], [0, 0.028]], 0, y + 0.075, z, SILVER, sides=32)]
    for t in range(20):
        u = 2 * math.pi * t / 20
        p += [cyl(0.007, 0.15, 0.089 * math.cos(u), y + 0.112, z + 0.089 * math.sin(u), SILVER if t % 2 else "#6f6f6c r0.4 m0.9")]
    p += [lathe([[0.0885, 0.0], [0.0925, 0.004], [0.0925, 0.012], [0.0885, 0.016]], 0, y + 0.2, z, GILT, sides=32)]
    p += [tube(bend([0, 0.105, 0.08], [0, 0.102, 0.12], [0, 0.098, 0.15], [0, 0.082, 0.17], steps=4), 0.011, SILVER, y=y, z=z, sides=9), hit(0.46, 0.85, 0.3, 0, y, z)]
    return p


def burner(x, z):
    """A spirit lamp under a ring that carries a pan at 0.12 above the top."""
    p = [lathe([[0, 0], [0.06, 0], [0.066, 0.006], [0.062, 0.03], [0.04, 0.045], [0.026, 0.05], [0.026, 0.06], [0, 0.06]], x, TOP, z, COPPER, sides=24), lathe([[0, 0], [0.018, 0], [0.018, 0.012], [0, 0.012]], x, TOP + 0.06, z, GILT, sides=12)]
    for k in range(3):
        u = math.radians(90 + 120 * k + 60)
        c, s_ = math.cos(u), math.sin(u)
        p += [tube(bend([0.12 * c, 0.0, 0.12 * s_], [0.1 * c, 0.03, 0.1 * s_], [0.112 * c, 0.07, 0.112 * s_], [0.095 * c, 0.112, 0.095 * s_], steps=4), 0.006, GILT, x=x, y=TOP, z=z, sides=6)]
    ring = [[0.095 * math.cos(2 * math.pi * k / 24), 0.114, 0.095 * math.sin(2 * math.pi * k / 24)] for k in range(25)]
    return p + [tube(ring, 0.0045, GILT, x=x, y=TOP, z=z, sides=5)]


DUCK_W, DUCK_D = 1.9, 0.62
duck = cart(DUCK_W, DUCK_D, press() + burner(-0.52, 0.02) + plates(0.35, 0, 14) + plates(0.62, 0.02, 9) + linen(0.02, 0.0, 8) + cloche(-0.42, 0, 0.13)
            + [hit(0.7, 0.1, 0.4, 0.5, TOP, 0)])

SUZETTE_W, SUZETTE_D = 1.4, 0.62
suzette = cart(SUZETTE_W, SUZETTE_D, burner(0, 0.02) + plates(0.42, 0, 11) + pan(0.05, 0, 0.12, 0.05) + cloche(-0.38, 0.0, 0.12))

CHEESE_W, CHEESE_D, DOME_Z, DOME_R = 1.46, 0.8, -0.13, 0.25


def cheese_cart():
    """Under a glass roll top, whose moving half is in the script. In front of it is a ledge for the plate."""
    p = [b(CHEESE_W - 0.06, 0.02, 0.52, 0, TOP, DOME_Z, WOOD_, r=0.006), b(CHEESE_W - 0.14, 0.006, 0.47, 0, TOP + 0.018, DOME_Z, MARBLE, r=0.002)]
    side = [[-DOME_R, 0]] + [[-DOME_R * math.cos(t * math.pi / 16), DOME_R * math.sin(t * math.pi / 16)] for t in range(1, 16)] + [[DOME_R, 0]]
    for x in (-1, 1):
        px = x * (CHEESE_W / 2 - 0.05)
        p += [prism(side, 0.005, px, TOP + 0.02, DOME_Z, FROST, turn=[0, 90, 0]), tube([[0, q[1], q[0]] for q in side], 0.007, GILT, x=px, y=TOP + 0.022, z=DOME_Z, sides=6),
              tube(bend([0, 0.0, 0.1], [0, 0.08, 0.04], [0, 0.13, 0.08], [0, 0.17, 0.0], [0, 0.12, -0.03], [0, 0.1, 0.01], steps=5), 0.004, GILT, x=px, y=TOP + 0.022, z=DOME_Z, sides=5)]
    # The fixed back half of the glass.
    back = [[-DOME_R * math.cos(t * math.pi / 16), DOME_R * math.sin(t * math.pi / 16)] for t in range(0, 9)]
    inner = [[q[0] * 0.985, q[1] * 0.985] for q in back]
    p += [prism(back + inner[::-1], CHEESE_W - 0.11, 0, TOP + 0.022, DOME_Z, FROST, turn=[0, -90, 0])]
    p += [tube([[-CHEESE_W / 2 + 0.05, DOME_R, 0], [CHEESE_W / 2 - 0.05, DOME_R, 0]], 0.006, GILT, y=TOP + 0.022, z=DOME_Z, sides=6)]
    return p + [hit(CHEESE_W - 0.06, 0.24, 0.5, 0, TOP, DOME_Z)]


cheese = cart(CHEESE_W, CHEESE_D, cheese_cart() + plates(0.4, 0.1, 16) + plates(0.1, 0.1, 12, r=0.1) + linen(-0.25, 0.1, 9) + plates(0.4, -0.2, 8) + linen(0.02, -0.2, 5))

SWEETS_W, SWEETS_D = 1.4, 0.64


def stand(x, z, h, r=0.15, y=TOP):
    """A footed glass-and-silver stand for a cake."""
    return [lathe([[0, 0], [r * 0.55, 0], [r * 0.56, 0.005], [r * 0.2, 0.014], [0.014, h * 0.45], [0.018, h * 0.7], [0.03, h - 0.012], [r, h - 0.006], [r + 0.004, h], [r + 0.003, h + 0.003], [r - 0.004, h + 0.001], [0, h + 0.001]], x, y, z, SILVER, sides=32)]


sweets = cart(SWEETS_W, SWEETS_D, stand(-0.45, -0.04, 0.07, 0.17) + stand(0.45, -0.04, 0.07, 0.17) + stand(0, -0.13, 0.15, 0.15) + plates(-0.35, 0, 12, r=0.1) + plates(-0.08, 0, 8, r=0.1) + linen(0.25, 0, 7)
              + [lathe([[0, 0], [0.045, 0], [0.05, 0.006], [0.02, 0.016], [0.05, 0.05], [0.06, 0.12], [0.056, 0.12], [0.046, 0.05], [0, 0.03]], 0.47, 0.326, 0.05, SILVER, sides=20), hit(1.3, 0.06, 0.36, 0, TOP, -0.1)])


def lectern():
    """A slender bent wood stand for the book of numbers. Its slope is at 1.02, tilted 25 degrees to the reader."""
    p = [lathe([[0, 0], [0.05, 0], [0.055, 0.02], [0.03, 0.05], [0.022, 0.2], [0.028, 0.45], [0.02, 0.7], [0.034, 0.92], [0, 0.94]], 0, 0.06, 0, WOOD_, sides=16)]
    for k in range(3):
        u = math.radians(90 + 120 * k)
        c, s_ = math.cos(u), math.sin(u)
        p += [tube(bend([0.02 * c, 0.3, 0.02 * s_], [0.09 * c, 0.2, 0.09 * s_], [0.14 * c, 0.08, 0.14 * s_], [0.23 * c, 0.02, 0.23 * s_], [0.25 * c, 0.045, 0.25 * s_]), 0.014, WOOD_, sides=7),
              tube(bend([0.02 * c, 0.6, 0.02 * s_], [0.08 * c, 0.68, 0.08 * s_], [0.07 * c, 0.84, 0.07 * s_], [0.16 * c, 0.93, 0.16 * s_]), 0.007, GILT, sides=6)]
    p += [b(0.56, 0.022, 0.38, 0, 0.99, 0, WOOD_, r=0.008, turn=[25, 0, 0]), b(0.5, 0.02, 0.02, 0, 0.925, 0.185, GILT, r=0.006, turn=[25, 0, 0])]
    p += [tube(bend([x * 0.27, 1.07, -0.16], [x * 0.31, 1.15, -0.19], [x * 0.24, 1.2, -0.21], [x * 0.22, 1.14, -0.2]), 0.006, GILT, sides=6) for x in (-1, 1)]
    return p + [hit(0.5, 1.0, 0.34, 0, 0, 0)]


def tube_mouth():
    """The end of a speaking tube, on the wall. The kitchen has the other end. Hang it at 1.4."""
    return [lathe([[0, 0], [0.055, 0], [0.06, 0.006], [0.05, 0.014], [0.0, 0.016]], 0, 0, 0.0, WOOD_, sides=20, turn=[90, 0, 0]),
            tube(bend([0, -0.02, 0.01], [0, -0.03, 0.08], [0, 0.02, 0.12], [0, 0.075, 0.14], steps=5), 0.013, GILT, sides=9),
            tube([[0, 0, 0.012], [0, -0.45, 0.012]], 0.012, GILT, y=-0.02, sides=8)]


PROPS = {
    "rest_carts_duck": prop(duck, script="restaurant/carts/duck", merge=True, lods=True),
    "rest_carts_suzette": prop(suzette, script="restaurant/carts/suzette", merge=True, lods=True),
    "rest_carts_cheese": prop(cheese, script="restaurant/carts/cheese", merge=True, lods=True),
    "rest_carts_sweets": prop(sweets, script="restaurant/carts/sweets", merge=True, lods=True),
    "rest_carts_book": prop(lectern(), script="restaurant/carts/book", merge=True, lods=True),
    "rest_carts_tube": prop(tube_mouth(), script="restaurant/carts/tube", merge=True),
}
Z = 6.1
PLACES = [
    P("carts_duck", "rest_carts_duck", -9.55, Z), P("carts_book", "rest_carts_book", -7.85, 5.98), P("carts_tube", "rest_carts_tube", -7.35, 5.56, 0, 1.4),
    P("carts_suzette", "rest_carts_suzette", -5.75, Z), P("carts_cheese", "rest_carts_cheese", 5.05, Z + 0.1), P("carts_sweets", "rest_carts_sweets", 7.35, Z, look=True),
]
LIGHTS = [] # The sconces of the dining room are right above.


def at(prop_, **k):
    return {"at": [0, 1.67, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{prop_}/Station", "use": True, **k}


VIEWS = [
    {"name": "west", "at": [-6.6, 1.67, 9.0], "yaw": 18, "pitch": -8}, {"name": "east", "at": [6.2, 1.67, 9.2], "yaw": 0, "pitch": -8},
    {"name": "duck_front", "at": [-9.3, 1.67, 7.75], "yaw": 5, "pitch": -14}, {"name": "sweets_front", "at": [7.35, 1.67, 7.35], "yaw": 0, "pitch": -28},
    {"name": "sweets_close", "at": [7.35, 1.6, 6.95], "yaw": 0, "pitch": -40},
    {"name": "book", **at("CartsBook")},
    {"name": "book_far", "at": [-7.6, 1.67, 7.3], "yaw": 5, "pitch": -16},
    *({"name": f"duck_{m}", **at("CartsDuck", call=["moment", m])} for m in ("whole", "carved", "press", "sauce", "flare", "done")),
    *({"name": f"suzette_{m}", **at("CartsSuzette", call=["moment", m])} for m in ("start", "caramel", "folded", "flames")),
    *({"name": f"cheese_{m}", **at("CartsCheese", call=["moment", m])} for m in ("open", "plate")),
]
