#!/usr/bin/env python3
"""The bones of the Comet Diner: sky over the roofs, roofs, and lights to see by. See diner.py."""
from diner_kit import *

wprops("diner_shell", {
    "diner_sky_over_front": prop([b(.1, 4.02, 30, 0, 0, 0, SKY)]),
    "diner_roof_edge": prop([b(.5, .22, 30, 0, 0, 0, STEEL), b(.52, .05, 30, 0, .06, 0, CHERRY)]),
    "diner_sky_over_block": prop([b(8.1, .05, 3.7, 0, 0, 0, SKY)]),
    "diner_block_roof": prop([b(8.5, .16, 4.1, 0, 0, 0, STEEL), b(8.54, .05, 4.14, 0, .05, 0, TURQUOISE)]),
})
PROPS = [
    P("shell_sky", "diner_sky_over_front", 5.0, 0, y=3.6),
    P("shell_sky_block", "diner_sky_over_block", -11.5, 13.2, y=OPEN - 0.02),
    P("shell_roof_edge", "diner_roof_edge", 4.8, 0, y=3.55),
    P("shell_block_roof", "diner_block_roof", -11.5, 13.0, y=3.3),
]
# Every area adds its own lights. These only keep the building from being black.
LIGHTS = [
    Lt("shell_dining", 8.4, 1.0, 3.18, (.5, .5), .9, 7, WARM, rep=(1, 4, 0, 4.0)),
    Lt("shell_juke", 8.7, -6.2, 3.18, (.5, .5), .7, 7, WARM, rep=(1, 2, 0, -5.4)),
    Lt("shell_kitchen", 16.2, 4.4, 3.18, (1.2, .3), 1.1, 7, COOL, rep=(1, 2, 0, 6.2)),
    Lt("shell_store", 14.6, -2, 3.18, (1.2, .3), .7, 5, COOL), Lt("shell_walk_in", 18.4, -2, 2.58, (.6, .3), .6, 4, COOL),
    Lt("shell_office", 16.2, -8, 3.18, (.5, .5), .9, 6, WARM), Lt("shell_restroom", 16.2, -13, 3.18, (1.2, .3), .9, 6, COOL),
    Lt("shell_projection", -13.4, 13.4, 3.08, (.3, .3), .6, 4.5, WARM), Lt("shell_snack_bar", -9.4, 13.2, 3.08, (.5, .5), .9, 5, WARM),
    glow("shell_moon_lot", -11, -4, 7.0, .7, 16, COOL), glow("shell_moon_back", -11, 6, 7.0, .6, 14, COOL), glow("shell_moon_yard", 1, -9, 6.5, .6, 11, COOL),
    glow("shell_forecourt", 1.2, 8, 4.2, 1.0, 9, PINK),
]
