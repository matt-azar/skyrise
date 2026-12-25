"""87, the Moon: the last piece of the garden of Eden, on the inside of a pearl. See docs/divine_comedy.md.

The land is carved by tools/finale/land/d87.py. Angles are in degrees from south toward east, round the
middle of the gallery.
"""
import math

from finale_kit import *

GALLERY, MIDDLE = 26.0, 21.5
SCRIPTS = "res://game/props/finale/paradiso/"
STONES = {1: 29, 2: 57, 3: 85, 4: 113, 5: 141}


def ring(degrees, out):
    """A place on the gallery, and the yaw that looks at its middle."""
    a = math.radians(degrees)
    return (math.sin(a) * out, MIDDLE + math.cos(a) * out), (degrees + 180) % 360


def build():
    ground = look(87, [
        {"model": "d87", "rock": "hotel_marble_white", "tint": "#f2efe8", "meters": 2.6, "depth": 0.9, "bright": 0.95, "second": "suburb_turf", "second_tint": "#cbe295", "second_meters": 1.7, "second_depth": 0.4, "shine": 0.0},
        {"model": "d87_pearl", "shader": SCRIPTS + "d87_shell.gdshader", "solid": False},
        {"model": "d87_gallery", "shader": SCRIPTS + "d87_gallery.gdshader"}],
        above=("#7f93d8", 0.12), below=("#1b2f80", 0.22), air="#16244d", glow=0.45,
        key_a={"at": [0, 40, 25], "reach": 72, "color": "#f3f3ff", "energy": 1.2}, key_b={"at": [2.6, 8.5, 15.5], "reach": 24, "color": "#ffe9b8", "energy": 2.3},
        fog={"color": "#33447e", "density": 0.0035, "energy": 0.6})
    act, scene = P("act", "d87_moon", 0, 0), P("scene", "d87_scene", 0, 0)
    gate_at, gate_yaw = (0, 6.5), 0
    mirrors_at, _ = ring(-90, 13.1)
    stones = []
    for canto, degrees in STONES.items():
        at, yaw = ring(degrees, 16.6)
        stones.append(P(f"canto_{canto}", "finale_canto", *at, yaw, GALLERY, part="paradiso", canto=canto))
    e = lambda y: y + 1.67

    def before(degrees, far, out=16.6, turn=0, pitch=-6):
        """A view of something on the gallery from `far` meters before it."""
        at, _ = ring(degrees, out - far)
        return at, degrees + 180 + turn, pitch, e(GALLERY)

    looks(87, ("first", (0, 1.9), 184, 3), ("arrive", (0, 3), 180, 4), ("up", (0, 4.5), 180, 47), ("tongue", (0.2, 8.4), 180, -12, 2.0), ("down", (1.1, 12.5), 180, -62, 2.3), ("back", (1.2, 12.5), 10, 3, 2.3),
          ("core", (-2.4, 5.8), -20, 6, 1.9), ("laurel", (-0.8, 7.4), 48, 4, 1.9), ("stream", (1.2, 6.2), 205, -14, 1.8), ("turf", (0.3, 6.2), 160, -38, 1.7),
          ("rest", (0, 17.8), 180, 4, e(-15)), ("rest_up", (0, 17.8), 180, 62, e(-15)), ("rest_west", (0, 17.8), 95, 0, e(-15)), ("rising", (0.4, 16.6), 0, -6, e(4)), ("cloud", (0, 18.5), 150, 25, e(15.6)), ("above_cloud", (0, 21), 0, 20, e(23)),
          ("gallery", (0, 36.2), 0, -4, e(GALLERY), {"done": True}), ("look_down", (0, 33.0), 0, -44, e(GALLERY)), ("ring", (13, 26), 35, -5, e(GALLERY)), ("floor", (-10, 31.5), 60, -40, e(GALLERY)), ("on", (0, 12.8), 0, 0, e(GALLERY)),
          ("stones", *before(66, 6, 17, 30, -3)), ("stone_1", *before(29, 1.9)), ("sister", *before(-38, 3.4, 18.2, 0, -4)), ("sister_bright", *before(-38, 3.4, 18.2, 0, 2), {"as_player": True}), ("sister_gone", *before(-38, 1.0, 18.2, 0, 2), {"as_player": True}), ("ribbon", (-7.4, 30.6), 144, 5, e(GALLERY)), ("mirrors", (-13.1, 21.5), 90, -2, e(GALLERY)), ("dome", (0, 31), 0, 55, e(GALLERY)))
    level(87, 3.4, [], elevator_core("cathedral_ashlar"),
          [ground, scene, act, gate(87, 1, gate_at, gate_yaw, GALLERY), P("beads", "d87_beads", 0, 0), P("sisters", "d87_sisters", 0, 0), P("ribbon", "d87_ribbon", 0, 0), P("mirrors", "d87_mirrors", *mirrors_at, 270, GALLERY), *stones], [],
          kinds={k: {"script": SCRIPTS + k + ".gd", "boxes": []} for k in ("d87_moon", "d87_scene", "d87_beads", "d87_sisters", "d87_ribbon", "d87_mirrors")})
