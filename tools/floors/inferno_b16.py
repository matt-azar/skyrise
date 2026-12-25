"""B16, violence: a red river, the wood of the suicides and the burning sand, round an abyss."""
import json

from finale_kit import *

HERE = "res://game/props/finale/inferno/"


def build():
    land = {"rock": "moby_rock", "second": "greenhouse_sand", "shader": HERE + "b16_land.gdshader", "tint": "#a39c98", "second_tint": "#a8947f", "second_meters": 2.2, "depth": 1.0, "second_depth": 0.7, "bright": 1.3, "shine": 0.02}
    cliff = {"shader": HERE + "b16_land.gdshader", "second": "greenhouse_sand", "rock": "moby_rock", "tint": "#a39c98", "second_tint": "#8a5c40", "depth": 1.8, "bright": 1.7, "shine": 0.03}
    ground = look(-16, [{"model": "b16", "meters": 3.6, **land}, {"model": "b16_west", "meters": 5, **land}, {"model": "b16_east", "meters": 5, **land}, {"model": "b16_far", "meters": 5, **land},
                        {"model": "b16_deep", "meters": 7, **cliff}, {"model": "b16_shelf", "meters": 4, **cliff, "bright": 3.0}],
                  above=("#645e5a", 0.24), below=("#3c2c25", 0.18),
                  key_a={"at": [0, 46, -112], "reach": 260, "color": "#ffb587", "energy": 9.0}, key_b={"at": [0, 3.0, 19], "reach": 46, "color": "#ff6430", "energy": 0.5},
                  low={"at": [0, -196, -112], "reach": 200, "color": "#ff9350", "energy": 9}, fog={"color": "#443229", "density": 0.0085, "energy": 0.30}, air="#0a0402", glow=0.7)
    looks(-16,
          # Close to somebody.
          ("by_chiron", (-2.36, 11.49), 58, -2, 1.82, {"fov": 52}), ("by_minotaur", (2.3, 54.61), -53, 13, 18.62, {"fov": 52}), ("by_lying", (-3.05, -19.46), 54, -29, -0.45, {"fov": 52}), ("by_usurer", (-4.59, -57.19), 45, -19, -0.4, {"fov": 52}), ("by_brunetto", (-0.85, -26.14), 58, -9, -0.4, {"fov": 52}), ("by_sitting", (-6.69, -38.01), -62, -22, -0.52, {"fov": 52}), ("by_boiling", (-2.78, 17.48), 11, -20, 0.26, {"fov": 52}), ("start", (0, 58.8), 0, -11, 19.67), ("scree", (-2.6, 47), -8, -10, 12.6), ("loose", (-3.6, 48.0), -20, -38, 14.6), ("minotaur", (-0.6, 56.6), -52, 0, 19.3), ("ford", (1.2, 28.6), 0, -4, 1.95), ("river", (1, 20), 62, -6, 1.0), ("bank", (1, 8.6), 150, 0, 1.75),
          ("centaurs", (0.8, 14.5), -18, 3, 1.1), ("wood", (-0.6, 7.4), 14, 6, 1.7), ("thorn", (-2.3, 1.9), -62, 4, 1.7), ("harpy", (-2.4, 3.4), 24, 24, 1.7), ("out", (0.6, -7.5), 0, 0, 1.5), ("desert", (1, -17), 38, -3, 1.4), ("dike", (0.9, -26), 0, -3, 1.4),
          ("flakes", (0.6, -36), -42, 6, 1.4), ("brunetto", (0.4, -26.0), 108, -22, 1.4), ("usurers", (-3.6, -57.0), 62, -14, 0.3), ("ledge", (1, -58.5), 0, -6, 1.4), ("edge", (1.0, -65.9), -6, -52, 1.4), ("fall", (0.4, -65.6), -70, -28, 1.4), ("back", (1, -60), 180, 3, 1.4),
          ("berth", (0.2, -64.6), 40, -18, 1.4, {"done": True}), ("face", (3.8, -67.2), 120, -6, 0.2, {"done": True}), ("shelf", (-6, -70.5), 0, -4, -126.3, {"done": True}), ("gate", (-4.2, -75.4), 168, 4, -126.3, {"done": True}),
          ("air", (-20, -90), -100, -30, -30), ("deep", (0, -100), 178, 6, -100), ("low", (10, -85), 30, -42, -92))
    data = json.loads((R / "data/finale/b16.json").read_text())
    twig = data["twig"]
    scripts = {id: {"script": f"{HERE}{id}.gd", "boxes": []} for id in ("b16_scene", "b16_ledge", "b16_thorn", "b16_scree")}
    stones = [(12, 2.9, 57.6, 205, 18.0, {}), (13, -4.2, 9.6, 140, 0.1, {}), (14, -1.7, -12.4, 110, -0.3, {}), (15, -0.55, -24.0, 90, -0.33, {}), (16, -0.75, -47.0, 90, -0.33, {}), (17, -10.6, -69.6, 150, -128.05, {})]
    cantos = [P(f"canto_{n}", "finale_canto", x, z, yaw, y, part="inferno", canto=n, **more) for n, x, z, yaw, y, more in stones]
    level(-16, 40, [], [], [ground, P("scene", "b16_scene", 0, 0), gate(-16, -1, (0, 60.4), 180, 18.0, stone="#5c4a40"), gate(-16, 1, (-6.0, -66.0), 180, -128.0, stone="#5c4a40"),
                            P("act", "b16_ledge", 0, 0), P("thorn", "b16_thorn", 0, 0), P("scree", "b16_scree", 0, 0), *cantos], [], kinds=scripts)
