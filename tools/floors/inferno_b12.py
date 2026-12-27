"""B12, the everlasting rain: a low field of mud, and the hound with three heads across its end."""
from finale_kit import *


def build():
    ground = look(-12, [{"model": "b12", "rock": "deep_rock", "tint": "#8f8f8a", "meters": 4.5, "depth": 1.1, "bright": 0.8},
                        {"model": "b12_mud", "rock": "greenhouse_soil", "tint": "#8f877a", "meters": 2.4, "depth": 0.9, "bright": 0.85, "second": "moby_snow", "second_tint": "#8d8069", "second_meters": 3.0}],
                  above=("#7a7060", 0.92), below=("#4a3726", 0.70),
                  key_a={"at": [0, 13.5, -42], "reach": 84, "color": "#d2c07c", "energy": 7}, key_b={"at": [3, 8.6, -2], "reach": 34, "color": "#97907c", "energy": 1.5},
                  fog={"color": "#4a4130", "density": 0.015, "energy": 0.55}, air="#0d0905", glow=0.6)
    looks(-12,
          # Close to somebody.
          ("by_elbows", (-0.94, 13.82), 50, -28, 1.14, {"fov": 52}), ("by_heap", (0.9, 15.14), -125, -24, 1.13, {"fov": 52}), ("by_guide", (-3.56, -8.99), 134, -4, 1.6, {"fov": 52}), ("by_ciacco", (-0.8, 2.73), 86, -25, 1.4, {"fov": 52}), ("by_paw", (-1.8, -6.57), 50, -15, 1.6, {"fov": 52}), ("start", (0, 21.8), 0, 1), ("canto", (2.95, 20.9), 335, -18), ("field", (1.2, 10), 4, 0), ("ciacco", (0.6, 4.2), 62, -14), ("hound", (0.6, -0.5), 0, 10), ("jaws", (2.4, -6.4), 18, 24), ("guide", (-2.4, -4.0), 36, 2), ("mover", (-1.6, -3.0), 40, -20), ("feast", (3.6, 5.0), 222, -34), ("face", (-2.4, 5.2), 40, -45), ("mud", (0.4, -5), 200, -30),
          ("before", (0.8, -4), 6, 16, None, {"as_player": True}), ("west", (-4, 2), 100, -6), ("back", (0, -5), 180, -2), ("lying", (1.2, -4), 0, 2, None, {"done": True}), ("foot", (1.8, -12.6), 0, 2, None, {"done": True}), ("over", (1.0, -26), 0, -4, 6.6, {"done": True}), ("ledge", (0, -36.5), 0, 8, 5.4, {"done": True}), ("far", (0, 17), 0, 0, None, {"done": True}))
    level(-12, 16, [], [], [ground, *footed(gate(-12, -1, (0, 23.5), 180, 0.12, stone="#6f675c")), gate(-12, 1, (0, -47.8), 0, 6.0, guards=False, stone="#7d7058"), P("act", "b12_feeding", 0, 0), P("people", "b12_people", 0, 0), P("feast", "b12_feast", 4.9, 6.3, 200),
                          P("canto_6", "finale_canto", 3.7, 19.3, 335, 0.1, part="inferno", canto=6, ink="#fff4dc", stone="#8a8478", key_a=0.35)], [],
          kinds={id: {"script": f"res://game/props/finale/inferno/{id}.gd", "boxes": []} for id in ("b12_feeding", "b12_people", "b12_feast")})
