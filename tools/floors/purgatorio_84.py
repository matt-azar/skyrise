"""84, avarice: a shelf of marble dust at dusk, where the building lies drawn by its lit windows."""
from finale_kit import *

HERE = "res://game/props/finale/purgatorio/"
SUN, MOON = [-0.80, 0.20, 0.57], [0.88, 0.30, 0.36] # The same as in tools/finale/land/p84.py.


def looks_(number, stayed, *views):
    """The pictures show the building of somebody who has been everywhere, and longest on some floors."""
    looks(number, *((*view[:4], view[4] if len(view) > 4 else None, {**stayed, **(view[5] if len(view) > 5 else {})}) for view in views))


def build():
    land = {"rock": "moby_rock", "second": "greenhouse_sand", "shader": HERE + "p84_land.gdshader", "tint": "#e8dfd0", "second_tint": "#fff2e0", "second_meters": 1.7}
    ground = look(84, [{"model": "p84", "meters": 2.6, "depth": 1.0, "bright": 0.0, **land}, {"model": "p84_dust", "meters": 2.6, "depth": 0.6, "bright": 1.0, **land}, {"model": "p84_near", "meters": 1.5, "depth": 1.2, "bright": 0.0, **land}, {"model": "p84_far", "meters": 22, "depth": 1.4, "bright": 0.0, "solid": False, **land}],
                  above=("#6468a4", 0.62), below=("#5e5a62", 0.36), key_a={"sun": True, "at": SUN, "color": "#ff9c80", "energy": 1.45}, key_b={"sun": True, "at": MOON, "color": "#b9c8f0", "energy": 1.1},
                  fog={"color": "#4c4c7c", "density": 0.0022, "energy": 0.6}, air="#292c62", exposure=1.12, glow=0.7,
                  # The hour that 83 ends with, as the last line of EVERY in p83_hours.gd has it.
                  heavens={"sea": -240, "sun_way": [-0.9556, -0.2419, 0.1685], "moon_way": [0.9877, 0.1564, 0.0], "high": "#0b1238", "middle": "#292c62", "low": "#5d4b80", "band": "#c42a28", "band_bright": 0.42, "band_high": 0.07, "bright": 1.0, "sun_color": "#ff6a30", "sun_bright": 0.0,
                           "moon_color": "#fff0d2", "moon_bright": 1.35, "moon_size": 0.05, "stars": 0.9, "cirrus": 0.42, "heaps": 0.42, "cloud_light": "#8d86b8", "cloud_shade": "#23264f", "water": "#0a1230"})
    stayed = {"seconds": {"hotel": 9000, "amusement_park": 8200, "aquarium": 6400, "casino": 5200, "cathedral": 7100, "basement_subway": 4700, "grand_library": 3300, "mall": 2800, "arcade": 2500, "theater": 2100, "radio": 1500, "moon_base": 1900}, "given": "casino"}
    looks_(84, stayed, ("gate", (-20.7, -1.0), -90, -10, 8.17), ("tower", (-19.4, -0.4), -90, -24, 8.17), ("stair", (-13.0, -8.3), -78, -14, 5.1), ("foot", (-14.6, 0.6), -90, -9, 1.75), ("adrian", (-3.6, -4.5), -52, -16, 1.7),
          ("pope", (-2.2, -4.3), -48, -30, 1.6), ("face", (-2.0, -5.9), -80, -26, 0.95), ("hem", (2.6, -3.9), 38, -32, 1.6), ("start", (-15.6, 0.4), -90, -12, 1.7), ("covered", (5.4, -5.0), -28, -30, 1.6), ("flames", (-6.5, 2.4), -72, -16, 1.67), ("south", (3.0, 9.8), -118, -6, 1.8), ("reliefs", (2.6, -7.9), -28, 2, 1.7), ("midas", (8.6, -8.4), 0, 2, 1.7), ("west", (17.0, 1.0), 98, -4, 1.7), ("on", (17.2, -1.2), -52, 9, 1.7),
          ("done", (12.0, 0.2), -72, 3, 1.7, {"done": True}), ("statius", (16.4, -4.9), -115, -3, 1.65, {"done": True}), ("back", (29.2, -5.6), 98, -15, 6.4), ("done_back", (29.2, -5.6), 98, -15, 6.4, {"done": True}), ("sea", (6.0, 10.4), 172, -12, 1.8), ("up", (3.0, 5.0), 20, 30, 1.7), ("statius_near", (14.9, -4.9), -90, 0, 1.6, {"done": True}), ("canto", (-3.4, -6.8), 14, -10, 1.6))
    level(84, 60, [], [], [ground, heavens(), P("scenery", "p84_scenery", 0, 0), gate(84, -1, (-21.8, -1.0), 90, 6.5), gate(84, 1, (32.6, -6.6), 270, 4.7), P("people", "p84_people", 0, 0), P("act", "p84_sacrifice", 0, 0), P("finds", "p84_finds", 0, 0),
                           P("canto_19", "finale_canto", -19.7, 2.7, 195, 6.5, part="purgatorio", canto=19, key_a=0.02), P("canto_20", "finale_canto", -2.6, -9.9, 8, 0.03, part="purgatorio", canto=20, key_a=0.02), P("canto_21", "finale_canto", 18.0, -9.5, -20, 0.03, part="purgatorio", canto=21, key_a=0.02)], [],
          kinds={f"p84_{kind}": {"script": HERE + f"p84_{kind}.gd", "boxes": []} for kind in ("scenery", "people", "sacrifice", "finds")})
