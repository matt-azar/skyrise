"""95, the Empyrean: a point of light, the white rose, and a window of the building. The lake's middle is at z = 50."""
from finale_kit import *


def build():
    ground = look(95, [], above=("#aab8e4", 0.05), below=("#ffe2b8", 0.03), key_a={"at": [0, 1.45, 50], "reach": 60, "color": "#fff0d4", "energy": 0.5},
                  key_b={"at": [0, 4.5, 91.5], "reach": 14, "color": "#ffd9a0", "energy": 1.3}, air="#02040c", glow=0.6)
    stone = lambda canto, x, z, yaw, **more: P(f"canto_{canto}", "finale_canto", x, z, yaw % 360, part="paradiso", canto=canto, **more)

    def moment(name, at, yaw, pitch, touched, seated=0.0, eye=None, given="", **more):
        return (name, at, yaw, pitch, eye, {"moment": [touched, seated, given], **more})

    chair = (0, 7.04)
    looks(95, ("enter", (0, 92.8), 0, 3), ("point", (0.6, 53.5), 8, 3),
          moment("river", (0.5, 53), 5, 12, 9.0), moment("bends", (0.5, 53), 20, 14, 13.0), moment("opens", (0.5, 53), 0, 14, 16.0),
          moment("rose", (0.5, 52), -48, 16, 30.0), moment("rose_up", (0, 46), 150, 34, 30.0), moment("seat", (0.8, 24), 2, 6, 30.0), moment("flowers", (19, 16.5), -32, -14, 30.0), moment("bernard", (2.1, 9.6), -48, 4, 30.0), moment("throne", (1.4, 11.2), 18, -3, 30.0),
          moment("sits", chair, 180, 10, 30.0, 0.0, 1.24), moment("circles", chair, 180, 8, 40.0, 7.6, 1.24), moment("goes", chair, 180, 8, 40.0, 11.0, 1.24), moment("dark", chair, 180, -5, 40.0, 19.0, 1.24),
          moment("one_light", chair, 180, -3, 40.0, 23.5, 1.24, "grand_library"), moment("one_light_own", chair, 180, -3, 40.0, 23.5, 1.24), moment("city", chair, 180, -5, 40.0, 39.0, 1.24), moment("room", (-1.6, 3.4), 208, -6, 40.0, 60.0),
          ("after", (1.5, 3.2), 190, 8, None, {"done": True}), ("after_lift", (0.9, 8.2), 14, 0, None), ("book", (0.75, 6.9), 205, -30, None), ("tower", (-0.1, 7.5), 203, -4, 1.3), ("after_far", (3, 40), 15, 8, None), ("after_rose", (0.5, 52), 130, 16, None),
          moment("lift", (0.9, 8.2), 14, 0, 40.0, 60.0, done=True))
    level(95, 7, [], [], [ground, gate(95, -1, (0, 94.6), 180, guards=False), P("act", "d95_return", 0, 0),
                          stone(28, -4.6, 89.6, 58), stone(29, 4.6, 89.6, -58),
                          stone(30, -5.3, 7.0, 75), stone(31, -4.9, 4.4, 55), stone(32, 4.9, 4.4, -55), stone(33, 5.3, 7.0, -75)], [],
          kinds={"d95_return": {"script": "res://game/props/finale/paradiso/d95_return.gd", "boxes": []}})
