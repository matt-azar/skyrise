"""85, the orchard: Dante's tree with the water that rises, and the open earth. The land is tools/finale/land/p85.py."""
import json

from finale_kit import *

KEY_A = "#ffb765", 4.6 # The sun, low in the west.
KEY_B = "#ffcf9e", 0.42 # What the lit cliff throws back.


def build():
    data = json.loads((R / "data/finale/p85.json").read_text())
    marble = {"rock": "basement_rock", "second": "odd_moss", "shader": "res://game/props/finale/purgatorio/p85_land.gdshader", "second_tint": "#b8a878"}
    ground = look(85, [{"model": "p85_ground", **marble, "rock": "deep_flags", "tint": "#e8dcc8", "meters": 3.6, "second_meters": 2.4, "depth": 1.0, "shine": 0.10, "roughness": 0.75},
                       {"model": "p85_cliff", **marble, "tint": "#e8dcc8", "meters": 3.4, "second_meters": 1.8, "depth": 0.9, "shine": 0.06},
                       {"model": "p85_far", **marble, "tint": "#e6d8c4", "meters": 16.0, "second_meters": 14.0, "depth": 1.0},
                       {"model": "p85_low", **marble, "tint": "#e6d8c4", "meters": 40.0, "second_meters": 30.0, "depth": 1.0}],
                  above=("#9fabc6", 0.52), below=("#c99a6a", 0.34),
                  key_a={"sun": True, "at": data["sun"], "color": KEY_A[0], "energy": KEY_A[1]}, key_b={"sun": True, "at": [0.86, 0.22, -0.46], "color": KEY_B[0], "energy": KEY_B[1]},
                  fog={"color": "#e8a870", "density": 0.0012, "energy": 0.8, "sky": 0.0}, air="#e9a86c", exposure=1.0, glow=0.55,
                  heavens={"sea": -300, "sun_way": data["sun"], "high": "#26407c", "middle": "#a88a94", "low": "#eda660", "band": "#ff8428", "band_bright": 0.95, "band_high": 0.26, "bright": 1.0, "sun_color": "#ffcf86", "sun_bright": 1.0,
                           "cirrus": 0.50, "heaps": 0.72, "heaps_high": 0.15, "cloud_light": "#ffd294", "cloud_shade": "#8d7191", "water": "#0c3f52", "glitter": 2.4, "haze": 0.000035})
    on, back = data["gate_on"], data["gate_back"]
    tree = data["tree"]

    def seen(name, at, toward, eye=1.67, **more):
        """From one place, looking at another: x, y and z."""
        dx, dz = toward[0] - at[0], toward[2] - at[1]
        yaw = math.degrees(math.atan2(-dx, -dz))
        pitch = math.degrees(math.atan2(toward[1] - eye, math.hypot(dx, dz)))
        return (name, at, round(yaw, 1), round(pitch, 1), eye, more)

    def on_(s, out): # As in tools/finale/land/p85.py.
        return 110.0 - (97.0 + out) * math.cos(s / 104.0), (97.0 + out) * math.sin(s / 104.0)

    a = math.radians(back[3])
    start = (back[0] + math.sin(a) * 1.1, back[2] + math.cos(a) * 1.1)
    ring = data["ring"]
    looks(85, seen("start", start, (tree[0], 4.6, tree[2])), seen("tree", (tree[0] + 1.6, tree[2] - 9.0), (tree[0], 4.9, tree[2])), seen("under", (tree[0] + 0.2, tree[2] - 4.2), (tree[0], 6.0, tree[2])),
          seen("sea", (tree[0] - 1.0, tree[2] + 7.5), (-60, -4, 40)), seen("cliff", (-1.5, 4.0), (13.5, 5.0, 2.0)), seen("ring", (ring[0] - 5.0, ring[2] - 5.0), (ring[0] + 1.5, 2.6, ring[2] + 1)),
          seen("gate", (ring[0] - 2.5, ring[2] - 7.5), (on[0], 7.6, on[2])), seen("back", (tree[0] + 1, tree[2] + 17.5), (tree[0], 4.0, tree[2])),
          seen("begging", (tree[0] - 1.0, tree[2] - 6.4), (tree[0] - 2.2, 1.7, tree[2])), seen("apple", (-4.6, -22.6), (data["trees"][0][1], 2.6, data["trees"][0][3])),
          seen("offered", (tree[0] - 1.7, tree[2] - 4.9), (tree[0] - 0.7, 1.7, tree[2]), as_player=True),
          seen("rises", (tree[0] + 7.4, tree[2] - 6.6), (tree[0] - 0.6, 6.6, tree[2])),
          seen("south", on_(16.0, 19.5), (60, 14, 130)), seen("north", on_(-20.0, 15.5), (60, 14, -130)), seen("pool", (tree[0] + 4.6, tree[2] - 3.4), (tree[0] - 9.0, 0.6, tree[2] + 7.0)),
          *[("plant_" + stage, (ring[0], ring[2]), 0, 0, 1.67, {"station": "Generated/Props/Act/Station", "use": True, "call": ["show_at", stage]}) for stage in ("dig", "lay", "close", "pour", "fruit")],
          *[("offer_" + name, (ring[0], ring[2]), 0, 0, 1.67, {"station": "Generated/Props/Act/Station", "use": True, "call": ["show_at", "offer", much]}) for name, much in (("ripe", 1.0), ("small", 0.6))],
          *[(f"grow_{g}", (ring[0], ring[2]), 0, 0, 1.67, {"station": "Generated/Props/Act/Station", "use": True, "call": ["show_at", "grow", g / 100]}) for g in (6, 22, 45, 80, 90)],
          seen("done_ring", (ring[0] - 5.0, ring[2] - 10.4), (ring[0], 6.4, ring[2]), done=True), seen("done_stair", (ring[0] - 4.4, ring[2] - 4.2), (ring[0] + 0.6, 3.2, ring[2]), done=True))
    cantos = [P(f"canto_{n}", "finale_canto", x, z, yaw, y, part="purgatorio", canto=n) for n, x, y, z, yaw in data["cantos"]]
    level(85, 30, [], [], [ground, heavens(), gate(85, -1, (back[0], back[2]), back[3], 0), *footed(gate(85, 1, (on[0], on[2]), on[3], on[1])), P("orchard", "p85_orchard", 0, 0), P("finds", "p85_finds", 0, 0), P("act", "p85_planting", 0, 0), *cantos], [],
          kinds={"p85_orchard": {"script": "res://game/props/finale/purgatorio/p85_orchard.gd", "boxes": []}, "p85_finds": {"script": "res://game/props/finale/purgatorio/p85_finds.gd", "boxes": []}, "p85_planting": {"script": "res://game/props/finale/purgatorio/p85_planting.gd", "boxes": []}})
