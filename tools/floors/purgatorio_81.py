"""81, the terrace of the envious: a bare ledge of livid stone in a gray morning, broken in the middle."""
import math
import sys
from pathlib import Path

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale"))
from p81_plan import FILL, GATE_BACK, GATE_ON, SUN, Slabs

FOLDER = "res://game/props/finale/purgatorio/"
GRAY = {"sea": -60, "high": "#8f9cb2", "middle": "#aeb8c8", "low": "#d3d9e0", "band": "#f2e6d8", "band_bright": 0.12, "band_high": 0.22, "bright": 0.92, "sun_way": list(SUN), "sun_color": "#fff4e4", "sun_bright": 0.35,
        "cirrus": 1.0, "heaps": 0.35, "heaps_high": 0.09, "cloud_light": "#d9dee6", "cloud_shade": "#8c97aa", "drift": 1.5, "water": "#33475a", "steep": 0.8, "glitter": 0.55, "haze": 0.00045}
SUNNY = {**GRAY, "high": "#2f64a8", "middle": "#7fb0da", "low": "#ffe2bd", "band": "#ffb469", "band_bright": 0.65, "band_high": 0.16, "bright": 1.0, "sun_color": "#ffe6b8", "sun_bright": 1.0,
         "cirrus": 0.42, "heaps": 0.6, "heaps_high": 0.10, "cloud_light": "#fff2dc", "cloud_shade": "#a393a8", "water": "#0f4a66", "glitter": 1.3, "haze": 0.00022}


OPEN = {"tell": ["p81_eyes", "force", False]}
SHUT = {"tell": ["p81_eyes", "force", True]}


def build():
    stone = {"rock": "deep_rock", "second": "reststop_grass", "second_tint": "#7d8a78", "second_meters": 2.2, "second_depth": 0.4, "meters": 3.4, "depth": 0.9, "bright": 1.25, "shine": 0.05, "shader": FOLDER + "p81_stone.gdshader"}
    ground = look(81, [{"model": "p81", **stone}, {"model": "p81_low", **stone}, {"model": "p81_far", **stone, "meters": 9, "second_meters": 7}],
                  above=("#c3cddf", 0.95), below=("#7f879c", 0.45), key_a={"sun": True, "at": list(SUN), "color": "#e9edf4", "energy": 1.05}, key_b={"sun": True, "at": list(FILL), "color": "#aab6cc", "energy": 0.55},
                  fog={"color": "#c4ccd8", "density": 0.0035, "energy": 1.0}, air="#c4ccd8", glow=0.6, exposure=1.0, heavens=GRAY, heavens_after=SUNNY,
                  light_after={"key_a": ["#ffd39a", 3.3], "key_b": ["#e8b79a", 0.5], "above": ["#9fc0ea", 0.85], "below": ["#c79a80", 0.55], "fog": "#f0d9c0"})
    slabs = Slabs()

    def on(step, turn=0, pitch=-6, eye=1.67, **more):
        """Over the thread, looking on along it."""
        (x, z), (ax, az) = slabs.line[step], slabs.line[min(step + 5, len(slabs.line) - 1)]
        return (float(x), float(z)), math.degrees(math.atan2(-(ax - x), -(az - z))) + turn, pitch, eye, more

    looks(81, ("start", (-4.6, 38.2), -14, -3), ("row", (0.4, 28.5), 42, -9), ("faces", (-1.3, 20.2), 60, -20), ("face", (-2.05, 13.2), 90, -38), ("pool", (4.3, 15.4), 92, -22),
          ("lip", (3.4, 7.0), 4, -9), ("over", (6.5, 5.2), 25, -16), ("shut", *on(178, 0, -14, 1.67, **SHUT)), ("shut_row", (0.5, 24), 40, -6, 1.67, SHUT), ("middle", *on(230, 0, -10, 1.67, **OPEN)),
          ("back", (-1.0, -33.0), 180, -6), ("gate", (-0.6, -34.5), 8, 2), ("stone_shut", (0.0, -37.5), -48, -4, 1.67, SHUT), ("sea", (6.0, 20.0), -48, -12, 1.67, OPEN),
          ("high", (14, 10), 30, -28, 9.0),
          ("done_over", (3.4, 7.0), 4, -9, 1.67, {"done": True}), ("done_gate", (-0.6, -34.5), 8, 2, 1.67, {"done": True}), ("done_row", (0.4, 28.5), 42, -9, 1.67, {"done": True}),
          ("done_sea", (3.0, -35.0), -42, -4, 1.67, {"done": True}), ("done_back", (-1.0, -33.0), 200, -6, 1.67, {"done": True}))
    props = [ground, heavens(), gate(81, -1, GATE_BACK, 180), gate(81, 1, GATE_ON, 0), P("act", "p81_trust", 0, 0), P("row", "p81_row", 0, 0), P("pools", "p81_pool", 0, 0), P("voices", "p81_voices", 0, 0),
             P("canto_13", "finale_canto", 2.4, 29.4, -22, part="purgatorio", canto=13, stone="#8d93a6"), P("canto_14", "finale_canto", 6.9, 9.2, -30, part="purgatorio", canto=14, stone="#8d93a6"),
             P("canto_15", "finale_canto", 2.5, -35.2, -24, part="purgatorio", canto=15, stone="#8d93a6")]
    level(81, 30, [], [], props, [], kinds={kind: {"script": FOLDER + kind + ".gd", "boxes": []} for kind in ("p81_trust", "p81_row", "p81_pool", "p81_voices")})
