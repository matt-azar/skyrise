"""80, pride: a beach before dawn, Peter's gate, and the first terrace with its wall of reliefs.

The land is carved by tools/finale/land/p80.py, and tools/finale/p80_plan.py has the numbers both use.
"""
from finale_kit import *

sys.path.insert(0, str(R / "tools/finale"))
import p80_plan as plan
from land.p80 import on_gate

MARBLE = "res://game/props/finale/purgatorio/purgatorio_marble.gdshader"
SAND = "res://game/props/finale/purgatorio/p80_sand.gdshader"


def on(s, out):
    x, z = plan.on(s, out)
    return rn(float(x)), rn(float(z))


def build():
    rock = {"rock": "hotel_marble_cream", "shader": MARBLE, "second": "reststop_grass", "tint": "#f3ebdf", "meters": 5, "second_meters": 1.6, "second_tint": "#a9b070"}
    ground = look(80, [
        {"model": "p80_shore", **rock}, {"model": "p80_terrace", **rock}, {"model": "p80_far", **{**rock, "meters": 17}, "solid": False},
        {"model": "p80_way", **rock, "bright": 0.96, "solid": False}, {"model": "p80_rift", **rock, "solid": False}, {"model": "p80_porch", **rock, "bright": 1.05}, {"model": "p80_portal", **rock, "bright": 1.05},
        {"model": "p80_sand", "rock": "greenhouse_sand", "shader": SAND, "tint": "#f6ead6", "meters": 1.6}],
        above=("#6c8ad6", .62), below=("#8a7d9c", .26), air="#1a2850", glow=.55, exposure=1.0,
        key_a={"sun": True, "at": [round(float(v), 4) for v in plan.SUN], "color": "#ffb067", "energy": 0}, key_b={"sun": True, "at": [round(float(v), 4) for v in plan.GLOW], "color": "#ffa58a", "energy": .52},
        fog={"color": "#8b86ad", "density": .0011, "energy": .6},
        heavens={"sea": plan.SEA, "four_way": [.52, .47, .82], "moon_bright": 0.0, "steep": .55, "wide": 26.0, "glitter": 1.0})
    x, z, y = plan.GATE
    step = lambda s, out, turn=0.0: (*on(s, out), rn(float(plan.yaw(s)) + turn))
    canto = lambda n, s, out, turn=0.0: P(f"canto_{n}", "finale_canto", *step(s, out, turn), plan.HIGH, part="purgatorio", canto=n)
    props = [ground, heavens(), P("shore", "p80_shore", 0, 0), P("gate", "p80_gate", x, z, 0, y), P("act", "p80_pride", 0, 0), gate(80, 1, *on_gate(), plan.HIGH),
             P("canto_1", "finale_canto", 4.1, 3.0, -25, -.08, part="purgatorio", canto=1), P("canto_2", "finale_canto", 7.4, 6.4, -62, -.2, part="purgatorio", canto=2),
             P("canto_9", "finale_canto", -10.3, 3.3, 55, 7.93, part="purgatorio", canto=9),
             canto(10, 1.55, .55, 60), canto(11, 44.6, 4.9, 215), canto(12, 47.2, 4.9, 235)]
    eye = lambda y: y + 1.67
    T = lambda s, out, turn, pitch, h=1.67, **more: (on(s, out), float(np_deg(s)) + turn, pitch, plan.HIGH + h, more)
    looks(80, ("door", (0, 1.1), 180, 2), ("out", (0, 3.6), 197, 2), ("beach", (3.6, 9.4), 215, -4), ("east", (5.5, 9.0), 262, -2), ("back", (6.5, 14.5), 24, 14), ("cato", (-.4, 10.9), 150, 0, eye(.2)), ("cantos", (1.6, 6.8), -52, -6), ("wash", (-3.2, 8.4), 20, -22),
          ("path", (-6.8, 14.0), 40, 14, eye(2.1)), ("gate", (-8.6, 8.4), -4, 14, eye(7.4)), ("steps", (-8.0, 5.0), 0, 8, eye(7.95)), ("doors", (-7.8, 3.4), 0, 6, eye(8.2)),
          ("arrive", *T(.6, 2.7, 4, 2)), ("stones", *T(1.2, 2.0, -20, -12)), ("angel", *T(8.5, 3.6, 60, 6)), ("ark", *T(18, 4.0, 40, 6)), ("floor", *T(6.0, 2.6, 0, -50)), ("bent", *T(14.0, 2.6, -38, -4)),
          ("trajan", *T(31, 4.2, 52, 6)), ("floor_far", *T(24.0, 2.6, 0, -48, 1.12)), ("place", *T(43.0, 2.6, 30, -4)), ("way_on", *T(44.6, 2.2, 0, 2)),
          ("marks", (-8.0, 2.3), 0, 4, eye(8.6), {"as_player": True}), ("carried", *T(13.0, 2.6, 0, -42, act=["show_carrying"], as_player=True)), ("carried_far", *T(5.0, 2.8, 0, -34, act=["show_carrying"], as_player=True)), ("gold", *T(14.5, 4.6, 30, 6, act=["show_gold", 24.0])),
          ("rift", (-8.0, -.3), 0, 12, eye(8.6), {"done": True}), ("sun", *T(45, 2.6, 198, 5, done=True)), ("sun_wall", *T(22, 4.3, 45, 7, done=True)), ("sun_trajan", *T(33, 4.0, 80, 7, done=True)), ("sun_sea", *T(24, 2.0, 230, 3, done=True)), ("sun_on", *T(43.5, 2.8, 5, 6, done=True)),
          ("sun_beach", (2.5, 12.5), 20, 16, None, {"done": True}))
    kinds = {k: {"script": f"res://game/props/finale/purgatorio/{k}.gd", "boxes": []} for k in ("p80_shore", "p80_gate", "p80_pride")}
    level(80, 3.6, [], elevator_core("hotel_marble_cream"), props, [], kinds=kinds)


def np_deg(s):
    """The way along the terrace at s, as a turn in degrees."""
    return s / plan.RADIUS * 57.29578
