#!/usr/bin/env python3
"""What hangs on the walls of levels 8 and 9: writes data/props/bowling_decor.json.

  tools/floors/bowling_decor.py && scripts/generate

The pictures are drawn by bowling_concourse_art.py and the neon by bowling_bar_art.py.
Everything stands on its lower edge, against a wall, facing +Z.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

BRASS, BLACK, CREAM = "#b08a3c r0.28 m1", "#141416 r0.5", "#efe2c6 r0.5"
SCRIPTS = "bowling/"
# Name: width, height, what looking is called, and what is said.
PICTURES = {
    "photo_night_1962": (0.5, 0.406, "photograph", "Opening night. Ivy is on the end."),
    "photo_night_1969": (0.5, 0.406, "photograph", "Ivy is on the end. Same shoes."),
    "photo_night_1976": (0.5, 0.406, "photograph", "The others stand closer together now. Ivy is on the end."),
    "photo_night_1983": (0.5, 0.406, "photograph", "Only Ivy came. Somebody held the camera."),
    "poster_pell": (0.6, 0.9, "poster", ""), "poster_highball": (0.6, 0.9, "poster", ""), "poster_dance": (0.6, 0.9, "poster", ""),
    "poster_eight": (0.6, 0.9, "poster", ""), "poster_perfect": (0.6, 0.9, "poster", ""),
    "shirt_pin_pals": (0.62, 0.682, "shirt", "Pin Pals, 1971. It still smells of popcorn."),
    "shirt_late_elevator": (0.62, 0.682, "shirt", "Late Elevator, 1974. Four were ordered. Four were collected."),
    "art_kites": (1.2, 0.6, "painting", ""), "art_moons": (1.2, 0.6, "painting", ""), "art_skyline": (1.2, 0.6, "painting", "One floor is lit. It is this one."),
}


def framed(w, h, wood):
    q = [b(w + 0.05, 0.03, 0.03, 0, y, 0.016, wood, r=0.006) for y in (0, h + 0.03)]
    q += [b(0.03, h + 0.06, 0.03, side * (w / 2 + 0.015), 0, 0.016, wood, r=0.006) for side in (-1, 1)]
    q += [b(w, h, 0.006, 0, 0.03, 0.005, CREAM)]
    q += [b(w + 0.004, 0.004, 0.006, 0, y, 0.022, BRASS) for y in (0.03, h + 0.026)] + [b(0.004, h, 0.006, side * w / 2, 0.03, 0.022, BRASS) for side in (-1, 1)]
    return q


def scene(name, w, h, noun, words):
    path = R / f"game/props/bowling/decor_{name}.tscn"
    path.write_text(f'''[gd_scene format=3]

[ext_resource type="Script" path="res://game/props/bowling/office_picture.gd" id="1"]

[node name="Picture" type="Node3D"]
script = ExtResource("1")
art = "{name}"
size = Vector2({w}, {h})
title = "Look at the {noun}"
words = "{words}"
''')
    return "res://" + str(path.relative_to(R))


props = {}
for name, (w, h, noun, words) in PICTURES.items():
    wood = "bowling_walnut" if noun != "photograph" else BLACK
    props["bowling_" + name] = prop(framed(w, h, wood), merge=True, node={"scene": scene(name, w, h, noun, words), "at": [0, 0.03, 0.012]})
props["bowling_pennant"] = prop([], script=SCRIPTS + "decor_pennant")
props["bowling_banner"] = prop([], script=SCRIPTS + "decor_banner")
props["bowling_signed_pins"] = prop([b(1.5, 0.03, 0.19, 0, 0, 0.1, "bowling_walnut", r=0.008), b(1.5, 0.006, 0.01, 0, 0.012, 0.197, BRASS),
                                     b(0.03, 0.12, 0.14, -0.6, -0.12, 0.075, "bowling_walnut"), b(0.03, 0.12, 0.14, 0.6, -0.12, 0.075, "bowling_walnut")], script=SCRIPTS + "decor_signed_pins")
for name, w, h in (("billiards", 2.0, 0.62), ("cocktails", 1.7, 0.72), ("dancing", 1.7, 0.42)):
    rim = [[x * (w / 2 - 0.02), y, 0.052] for x, y in ((-1, 0.02), (1, 0.02), (1, h - 0.02), (-1, h - 0.02), (-1, 0.02))]
    props["bowling_neon_" + name] = prop([b(w, h, 0.05, 0, 0, 0.025, "#231512 r0.35", r=0.012), tube(rim, 0.006, BRASS)], script=SCRIPTS + "decor_neon")

if __name__ == "__main__":
    wprops("bowling_decor", props)
