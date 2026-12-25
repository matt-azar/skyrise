"""Paradiso 88, Mercury: the still pond under the silver dome. See tools/finale/land/d88.py."""
import math

from finale_kit import *

SHADER = "res://game/props/finale/paradiso/d88_stone.gdshader"


def at(turn, r):
    """A place by the compass, 0 north and 90 east, and the yaw of whoever stands there and faces the middle."""
    a = math.radians(turn)
    return (round(math.sin(a) * r, 3), round(-math.cos(a) * r, 3)), (-turn) % 360


def build():
    land = [{"model": f"d88_{name}", "rock": "hotel_marble_white", "shader": SHADER, "solid": name != "drum"} for name in ("shore", "drum", "kneel", "island")]
    ground = look(88, land, above=("#9fb2d6", 0.36), below=("#2c4488", 0.30), key_a={"at": [0, 27, 0], "reach": 60, "color": "#f4efe2", "energy": 1.15},
                  key_b={"at": [0, 2.4, 1.5], "reach": 24, "color": "#ffc677", "energy": 0.8}, air="#0b1430", glow=0.55)
    back, back_yaw = at(180, 24.6)
    canto = lambda n, turn, r, more=0: P(f"canto_{n}", "finale_canto", *at(turn, r)[0], (at(turn, r)[1] + more) % 360, part="paradiso", canto=n)
    # Yaw 0 looks north, 90 west.
    seen = lambda name, turn, r, yaw, pitch, eye=1.67, **more: (name, at(turn, r)[0], yaw, pitch, eye, more)
    looks(88, seen("start", 180, 22.6, 0, 2), seen("kneel", 180, 17.6, 0, -8, 0.55), seen("east", 98, 20.5, 75, 8), seen("throne", 6, 18.6, 188 - 185, 14), seen("up", 200, 20, -20, 48), seen("frieze", 52, 17.7, -52, 21, fov=48),
          seen("frieze_b", 230, 17.7, 130, 21, fov=48), seen("floor", 214, 23.2, -30, -22), seen("island", 180, 7.2, 0, 6, 1.2), seen("laws", 0, 20.75, 0, -26), seen("bowl", 231, 18.95, 118, -14), seen("armillary", 125, 18.9, -128, -4),
          seen("low", 150, 18.2, 22, 0, 0.4),
          seen("done_start", 180, 21.0, 0, 0, done=True), seen("done_path", 180, 14.5, 0, -14, 1.2, done=True), seen("done_back", 180, 3.4, 180, 3, 1.62, done=True), seen("done_up", 180, 11, 0, 62, 1.2, done=True))
    level(88, 30, [], [], [ground, gate(88, -1, back, 180), gate(88, 1, (0, -0.6), 0, -0.06), P("act", "d88_pond", 0, 0), P("finds", "d88_finds", 0, 0),
                           canto(5, 157, 23.4), canto(6, 24, 23.4), canto(7, 268, 23.4)], [],
          kinds={"d88_pond": {"script": "res://game/props/finale/paradiso/d88_pond.gd", "boxes": []}, "d88_finds": {"script": "res://game/props/finale/paradiso/d88_finds.gd", "boxes": []}})
