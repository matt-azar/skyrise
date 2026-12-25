"""B15, heresy: the burning cemetery inside the walls of Dis."""
import sys

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale/land"))
import b15 as land

HERE = "res://game/props/finale/inferno/"


def build():
    own = {"shader": HERE + "b15_land.gdshader"}
    ground = look(-15, [{"model": "b15", "rock": "museum_gravel", "meters": 1.7, "tint": "#8f7c72", "depth": 1.3, "bright": 0.8, "shine": 0.10, **own},
                        {"model": "b15_walls", "rock": "basement_rust", "meters": 3.2, "tint": "#a08a86", "depth": 0.5, "bright": 2.4, "shine": 0.55, **own},
                        {"model": "b15_vault", "rock": "basement_rust", "meters": 6.0, "tint": "#8a7a7a", "depth": 0.4, "bright": 1.8, "shine": 0.5, "solid": False, **own},
                        {"model": "b15_below", "rock": "cathedral_ashlar", "meters": 2.2, "tint": "#8e979e", "depth": 0.9, "bright": 0.75, "shine": 0.05}],
                  above=("#2a1410", 0.35), below=("#5a1c0c", 0.5), key_a={"at": [0, 9, -6], "reach": 75, "color": "#ff5a26", "energy": 1.6}, key_b={"at": list(land.KEYS[1].at), "reach": 24, "color": "#a9bccb", "energy": 3.2},
                  fog={"color": "#3a0f07", "density": 0.004, "energy": 0.5}, air="#050100", glow=0.7)
    x, z = land.TOMB
    looks(-15,
          # Close to somebody.
          ("by_farinata", (5.3, 4.0), -137, 8, None, {"fov": 40}), ("by_cavalcante", (6.3, 4.1), -165, -22, None, {"fov": 50}),
          ("farinata", (5.3, 4.0), -137, 2), ("path", (2.8, 1.8), 14, -4), ("pool", (0.1, -7.4), -6, -10), ("dark", (0.9, -9.4), -2, -30), ("tomb_near", (1.6, 14.6), -75, -14), ("writing", (-1.9, -8.35), 84, -24), ("writing_read", (-1.9, -8.35), 84, -24, None, {"tell": ["b15_writing", "wipe"], "wait": 9.0}), ("furies", (-6.0, 29.0), 33, 30, 3.4, {"fov": 34}),
          ("behind", (2.0, 4.0), 180, 6), ("across", (18.0, -18.0), 60, 2), ("wall", (-24.0, 2.0), 25, 8), ("high", (12, 20), 40, -16, 13.0), ("up", (0, 10), 20, 50),
          ("down", (x, z - 4.6), 0, -20, -2.6, {"done": True}), ("below", (x, -21.4), 0, 0, land.FLOOR + 1.67, {"done": True}), ("back", (x, -31), 180, 14, land.FLOOR + 1.67, {"done": True}))
    level(-15, 38, [], [], [ground, P("field", "b15_field", 0, 0), gate(-15, -1, land.GATE_BACK, 180, land.LEDGE, stone="#4a3a36"), gate(-15, 1, land.GATE_ON, 0, land.FLOOR, guards=False, stone="#7c8488"),
                            P("act", "b15_burial", 0, 0),
                            P("farinata", "b15_farinata", 0, 0), P("writing", "b15_writing", 0, 0), P("pushed", "b15_pushed", 0, 0),
                            P("canto_9", "finale_canto", 3.2, 33.6, -68, land.LEDGE, part="inferno", canto=9, key_a=0.9, key_b=0.0),
                            P("canto_10", "finale_canto", 5.0, 3.0, -14, 0, part="inferno", canto=10, key_a=0.9, key_b=0.0),
                            P("canto_11", "finale_canto", x + 1.35, -31.2, -90, land.FLOOR, part="inferno", canto=11, key_a=0.0, key_b=0.5),
                            ], [],
          kinds={f"b15_{name}": {"script": HERE + f"b15_{name}.gd", "boxes": []} for name in ("field", "burial", "farinata", "writing", "pushed")})
