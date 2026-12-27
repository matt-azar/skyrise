"""B14, wrath: the Styx at night, between a tower on the near shore and the iron walls of Dis."""
import math

from finale_kit import *

HERE = "res://game/props/finale/inferno/"


def build():
    land = {"shader": HERE + "b14_land.gdshader", "rock": "moby_rock", "second": "greenhouse_soil", "second_tint": "#8f8c74", "second_meters": 1.9}
    ground = look(-14, [{"model": "b14_shore", "tint": "#8d9088", "meters": 2.6, "depth": 1.0, "bright": 1.05, "roughness": 1.0, **land},
                        {"model": "b14_cliff", "tint": "#7d807c", "meters": 6, "depth": 1.2, "shine": 0.3, "bright": 0.85, "roughness": 0.0, **land},
                        {"model": "b14_tower", "tint": "#94958c", "meters": 1.7, "depth": 0.8, "bright": 1.15, "roughness": 0.25, **land},
                        {"model": "b14_quay", "tint": "#7d7a76", "meters": 2.2, "depth": 1.0, "bright": 0.6, "roughness": 0.3, **land}],
                  above=("#5a7058", 2.7), below=("#1d2618", 0.4),
                  key_a={"at": [34, 40, 27], "reach": 135, "color": "#a4cf9c", "energy": 7.0}, key_b={"at": [0, 15, -82], "reach": 155, "color": "#ff2408", "energy": 2.6},
                  fog={"color": "#0c140d", "density": 0.012, "energy": 1.0}, air="#040604", sky=HERE + "b14_sky.gdshader", glow=0.7)
    act = lambda *a: {"act": ["show_at", *a]}
    made = json.loads((R / "data/finale/b14.json").read_text())["way"]

    def aboard(share, turn, pitch, x=0.0, z=-0.3, eye=1.75, first=0):
        """A view from the boat, as the player has it. `share` of the crossing, and `turn` to the left of ahead."""
        n = len(made)
        steps = [math.dist(made[i], made[(i + 1) % n]) for i in range(n)]
        want = sum(steps[:n // 2]) * share
        i = 0
        while want > steps[i]:
            want -= steps[i]
            i += 1
        a, b = made[i], made[(i + 1) % n]
        at = [p + (q - p) * want / steps[i] for p, q in zip(a, b)]
        a, b = made[i - 1], made[(i + 2) % n]
        way = [(q - p) / math.dist(a, b) for p, q in zip(a, b)]
        return (at[0] + way[0] * z + way[1] * x, at[1] + way[1] * z - way[0] * x), math.degrees(math.atan2(-way[0], -way[1])) + turn, pitch, eye, act("crossing", share)
    looks(-14,
          ("start", (0, 34.4), 0, 0, 2.67, act("dark")), ("shore", (1.6, 20), 4, 0, 2.2, act("dark")), ("tower", (1.5, 26.5), 52, 9, 2.5, act("dark")), ("stair", (-5.6, 27.6), 48, 3, 2.6, act("dark")),
          ("top", (-8.9, 20.8), 2, -3, 9.75, act("lit")), ("jetty", (4, 12.5), 0, -2, 2.25, act("coming", 0.1)), ("wait", (4, 7.6), 24, -6, 2.25, act("coming", 0.55)), ("near", (4, 7.6), 40, -12, 2.25, act("coming", 0.93)),
          ("faces", (4, 7.2), 20, -48, 2.25, act("coming", 0.98)), ("bell", (5.6, 19.2), -16, -8, 2.5, act("coming", 0.98)), ("shoe", (0.9, 17.3), 8, -58, 1.7, act("dark")), ("back", (6.4, -13), 158, 6, 1.7, act("coming", 0.4)), ("people", (22.4, -27.8), -5, 1, 1.72, act("coming", 0.2)), ("fight", (20.9, -15.6), 114, -4, 1.72, act("coming", 0.2)),
          ("aboard", *aboard(0.25, 0, -3)), ("grip", *aboard(0.5, -52, -26)), ("rower", *aboard(0.5, 180, 2, z=0.9)), ("ahead", *aboard(0.68, -8, 8)), ("walls", *aboard(0.86, -30, 12)), ("quay", (0, -66.8), 0, 12, 2.25, act("crossing", 0.8)), ("gate", (0, -71), 0, 4, 2.45, {"done": True}), ("over", (0.4, -67.2), 184, 0, 2.25, {"done": True}))
    script = lambda id, **more: {"script": HERE + id + ".gd", "boxes": [], **more}
    level(-14, 40, [], [], [ground, P("marsh", "b14_marsh", 0, 0), *footed(gate(-14, -1, (0, 36), 180, 1.0, stone="#4b4f4a")), gate(-14, 1, (0, -75.9), 0, 1.0, stone="#2b211d"), P("act", "b14_ferry", 0, 0), P("finds", "b14_finds", 0, 0),
                            P("canto_8", "finale_canto", 3.2, 29.6, 335, 0.95, part="inferno", canto=8, stone="#a0a698", ink="#f4f8e6")], [],
          kinds={id: script(id) for id in ("b14_marsh", "b14_ferry", "b14_finds")})
