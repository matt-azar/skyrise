"""81, the terrace of the envious: a bare ledge of livid stone in a gray morning, broken in the middle."""
import math
import sys
from pathlib import Path

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale"))
from p81_plan import FILL, GATE_BACK, GATE_ON, SUN, Slabs

FOLDER = "res://game/props/finale/purgatorio/"
GRAY = {"sea": -60, "high": "#66758d", "middle": "#97a4b7", "low": "#ccd3db", "band": "#fff3e0", "band_bright": 0.42, "band_high": 0.22, "bright": 0.92, "sun_way": list(SUN), "sun_color": "#fff4e4", "sun_bright": 0.8,
        "cirrus": 0.5, "deck": 1.0, "heaps": 0.55, "heaps_high": 0.10, "cloud_light": "#e8ebef", "cloud_shade": "#76849b", "drift": 1.5, "water": "#33475a", "steep": 0.8, "glitter": 1.6, "haze": 0.00045}
SUNNY = {**GRAY, "high": "#2f64a8", "middle": "#7fb0da", "low": "#ffe2bd", "band": "#ffb469", "band_bright": 0.65, "band_high": 0.16, "bright": 1.0, "sun_color": "#ffe6b8", "sun_bright": 1.0,
         "cirrus": 0.42, "deck": 0.0, "heaps": 0.6, "heaps_high": 0.10, "cloud_light": "#fff2dc", "cloud_shade": "#a393a8", "water": "#0f4a66", "glitter": 1.3, "haze": 0.00022}


OPEN = {"tell": ["p81_eyes", "force", False]}
SHUT = {"tell": ["p81_eyes", "force", True]}


def build():
    stone = {"rock": "deep_rock", "second": "reststop_grass", "second_tint": "#59645a", "second_meters": 2.2, "second_depth": 0.4, "meters": 3.4, "depth": 0.9, "bright": 1.0, "shine": 0.05, "shader": FOLDER + "p81_stone.gdshader"}
    ground = look(81, [{"model": "p81", **stone}, {"model": "p81_low", **stone}, {"model": "p81_far", **stone, "meters": 9, "second_meters": 7, "depth": 0.7}],
                  above=("#aebbd0", 0.62), below=("#7f879c", 0.30), key_a={"sun": True, "at": list(SUN), "color": "#f3f2ee", "energy": 1.7}, key_b={"sun": True, "at": list(FILL), "color": "#aab6cc", "energy": 0.4},
                  fog={"color": "#c4ccd8", "density": 0.0035, "energy": 1.0}, air="#c4ccd8", glow=0.6, exposure=1.0, heavens=GRAY, heavens_after=SUNNY,
                  light_after={"key_a": ["#ffe0b2", 2.7], "key_b": ["#e6cdbb", 0.42], "above": ["#8fb2e4", 0.72], "below": ["#cdb5a2", 0.5], "fog": "#eadfd2"})
    slabs = Slabs()

    def on(step, turn=0, pitch=-6, eye=1.67, **more):
        """Over the thread, looking on along it."""
        (x, z), (ax, az) = slabs.line[step], slabs.line[min(step + 5, len(slabs.line) - 1)]
        return (float(x), float(z)), math.degrees(math.atan2(-(ax - x), -(az - z))) + turn, pitch, eye, more

    looks(81, ("start", (-4.6, 38.2), -14, -3, 1.67, {"act": ["focus"], "wait": 5.0}), ("row", (0.4, 28.5), 42, -9), ("faces", (-0.6, 19.6), 62, -16, 1.3), ("face", (-0.9, 14.8), 74, -14, 1.1), ("eyes", (-1.2, 14.68), 74, -20, 1.12), ("pool", (3.4, 15.0), 92, -24),
          ("lip", (3.4, 7.0), 4, -9), ("over", (6.5, 5.2), 25, -16), ("shut", *on(178, 0, -14, 1.67, **SHUT)), ("shut_row", (0.5, 24), 40, -6, 1.67, SHUT), ("middle", *on(230, 0, -10, 1.67, **OPEN)),
          ("back", (-1.0, -33.0), 180, -6), ("gate", (-0.6, -34.5), 8, 2), ("angel", (-0.9, -42.6), -6, 4, 1.67, {"done": True}), ("stone_shut", (0.0, -37.5), -48, -4, 1.67, SHUT), ("sea", (6.0, 20.0), -48, -12, 1.67, OPEN),
          ("portrait", (-1.42, 14.62), 72, -14, 1.05, {**OPEN, "fov": 42}), ("first", *on(117, 0, -24, 1.67, **OPEN)), ("wires", (-1.42, 14.62), 72, -14, 1.05, {**OPEN, "fov": 42, "act": ["_shine", 0.56], "wait": 1.0}),
          ("wires_row", (1.0, 19.6), 48, -8, 1.5, {**OPEN, "act": ["_shine", 0.72], "wait": 1.0}), ("breaking", (3.0, -35.0), -42, 6, 1.67, {**OPEN, "act": ["_shine", 0.5], "wait": 1.0}),
          ("high", (14, 10), 30, -28, 9.0, {**OPEN, "act": ["_shine", 0.0], "wait": 0.5}),
          ("voice", (0.8, 17.0), 6, 2, 1.67, {**OPEN, "act": ["hold_voice", [-0.2, 0, 17], 0.40], "wait": 1.0}),
          ("voice_shut", (0.8, 17.0), 6, 2, 1.67, {**SHUT, "act": ["hold_voice", [-0.2, 0, 17], 0.40, 1.0], "wait": 1.0}),
          ("ground", (-4.6, 37.0), -25, -50, 1.67, OPEN), ("done_over", (3.4, 7.0), 4, -9, 1.67, {"done": True}), ("done_gate", (-0.6, -34.5), 8, 2, 1.67, {"done": True}), ("done_row", (0.4, 28.5), 42, -9, 1.67, {"done": True}),
          ("done_sea", (3.0, -35.0), -42, -4, 1.67, {"done": True}), ("mark", (0.6, -34.0), 20, -4, 1.67, {"done": True, "as_player": True, "act": ["let_mark_go"], "wait": 2.6}), ("done_back", (-1.0, -33.0), 200, -6, 1.67, {"done": True}))
    props = [ground, heavens(), gate(81, -1, GATE_BACK, 180), gate(81, 1, GATE_ON, 0), P("act", "p81_trust", 0, 0), P("row", "p81_row", 0, 0), P("pools", "p81_pool", 0, 0), P("voices", "p81_voices", 0, 0),
             P("canto_13", "finale_canto", 0.3, 38.0, -80, part="purgatorio", canto=13, stone="#8d93a6"), P("canto_14", "finale_canto", 6.9, 9.2, -30, part="purgatorio", canto=14, stone="#8d93a6"),
             P("canto_15", "finale_canto", 2.5, -35.2, -24, part="purgatorio", canto=15, stone="#8d93a6")]
    level(81, 30, [], [], props, [], kinds={kind: {"script": FOLDER + kind + ".gd", "boxes": []} for kind in ("p81_trust", "p81_row", "p81_pool", "p81_voices")})
