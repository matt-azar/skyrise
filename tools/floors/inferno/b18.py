"""B18, Treachery: the lobby of B10 again, frozen, with the giant in the ice under the shaft.

The room is lobby.py's, in its frosted materials. The giant, his wings and the loose ice are made by
tools/inferno/b18_giant.py and b18_ice.py. He faces south. The last flight arrives in the east.
"""
from floor_kit import *
import lobby

M, HIGH = lobby.FROST, 9.7
LOOK = {"floor": "inferno_b18_lake", "ceiling": "inferno_b18_travertine", "wall": "inferno_b18_travertine", "outer": "inferno_b18_travertine", "stairs": "inferno_b18_black", "rail": "inferno_b18_brass"}
ICE = "res://art/models/inferno_b18_ice/"
COLD = "#a9d4f2"


def ice(name, boxes=(), turn=None, scale=None, **more):
    return prop(list(boxes), [{"scene": ICE + name + ".glb", "at": [0, 0, 0], **({"turn": turn} if turn else {}), **({"scale": scale} if scale else {})}], **more)


def beam(long, m=M, w=.34, h=.52):
    """A piece of the building's steel, with its rivets."""
    made = [s(w, .05, long, 0, 0, 0, m["steel"]), s(w, .05, long, 0, h - .05, 0, m["steel"]), s(.035, h, long, 0, 0, 0, m["steel"])]
    made += [b(w, .02, .6, 0, y, z * (long / 2 - .35), m["steel"]) for y in (.05, h - .07) for z in (-1, 1)]
    made += [cyl(.045, .03, x, h - .01, z * long / 12, m["steel"]) for x in (-.11, .11) for z in range(-5, 6)]
    return made


def turned(boxes, x, y, z, turn):
    """The same boxes as one leaning thing: turned about x, y and z (degrees) and set down at a place."""
    def r(a, axis):
        c_, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
        return {"x": [[1, 0, 0], [0, c_, -s_], [0, s_, c_]], "y": [[c_, 0, s_], [0, 1, 0], [-s_, 0, c_]], "z": [[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]}[axis]
    mul = lambda a, c: [[sum(a[i][k] * c[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    whole = mul(r(turn[1], "y"), mul(r(turn[0], "x"), r(turn[2], "z"))) # Godot's order: y, x, z.
    done = []
    for q in boxes:
        own = q.get("turn", [0, 0, 0])
        middle = [q["at"][0], q["at"][1] + q["size"][1] / 2, q["at"][2]]
        m = [sum(whole[i][k] * middle[k] for k in range(3)) for i in range(3)]
        both = mul(whole, mul(r(own[1], "y"), mul(r(own[0], "x"), r(own[2], "z"))))
        ax = math.asin(max(-1, min(1, -both[1][2])))
        ay, az = math.atan2(both[0][2], both[2][2]), math.atan2(both[1][0], both[1][1])
        done.append({**q, "at": [rn(m[0] + x), rn(m[1] + y - q["size"][1] / 2), rn(m[2] + z)], "turn": [rn(math.degrees(v)) for v in (ax, ay, az)]})
    return done


def fallen_chandelier():
    whole = lobby.chandelier(M, broken=True)
    # It came down on its bowl and leans on the ice. The rings that would hang lowest have gone through.
    whole["boxes"] = turned(whole["boxes"], 0, 3.55, 0, (17, 0, -21)) + [hit(3.6, 1.2, 3.6, 0, 0, 0)]
    return whole




def club_chair(cloth):
    data = json.loads((R / "data/props/penthouse_library.json").read_text())["props"]["library_club_chair"]
    boxes = [{**q, "material": q["material"] if q["material"] == "none" else M["wood"] if q["size"][1] < .1 or "wal" in q["material"] else cloth} for q in data["boxes"]]
    return {k: v for k, v in data.items() if k not in ("script", "boxes")} | {"boxes": boxes}


def lintel_piece():
    """A length of the beam that carried the words, broken off and half in the ice."""
    made = lobby.lintel(M, 4.2)["boxes"]
    return prop(made, merge=True)


PROPS, PLACES = lobby.walls(18, "frost", M, HIGH, None)
PROPS |= {
    "inferno_b18_front": lobby.front(M, HIGH), "inferno_b18_ceiling": lobby.beams(M, HIGH, True), "inferno_b18_column": lobby.column(M, HIGH), "inferno_b18_desk": lobby.desk(M), "inferno_b18_clock": lobby.clock(M),
    "inferno_b18_surround": lobby.surround(M), "inferno_b18_doorway": lobby.surround(M, True), "inferno_b18_chandelier": fallen_chandelier(), "inferno_b18_lintel": lintel_piece(), "inferno_b18_chair": club_chair(M["cloth"]),
    # The giant. What can be walked into is a few unseen boxes round his body and arms.
    "inferno_b18_giant": prop([hit(5.4, 7.0, 3.4, 0, 0, -.2), hit(1.6, 4.2, 1.8, -3.3, 0, .2), hit(1.6, 4.2, 1.8, 3.3, 0, .2)], [{"scene": "res://art/models/inferno_b18_giant/giant.glb", "at": [0, 0, 0]}]),
    "inferno_b18_ridge": ice("ridge", [hit(1.3, 1.2, 2.8, -4.3, 0, .1), hit(1.3, 1.2, 2.8, 4.2, 0, .1), hit(5.0, 1.1, 1.0, 0, 0, 2.2), hit(5.0, 1.1, .8, 0, 0, -2.3)]),
    "inferno_b18_wing_west": ice("wing_west", [hit(.55, 4, .55, -6.1, 0, .1), hit(.55, 4, .55, -6.55, 0, -3.3), hit(.55, 4, .55, -5.0, 0, -6.3)]),
    "inferno_b18_wing_east": ice("wing_east", [hit(.55, 2, .55, 6.1, 0, -.1), hit(.55, 2, .55, 6.35, 0, -3.7), hit(.55, 2, .55, 3.7, 0, -6.3)]),
    "inferno_b18_icicles_long": ice("icicles_long"), "inferno_b18_icicles_short": ice("icicles_short"), "inferno_b18_icicles_bit": ice("icicles_bit"),
    **{f"inferno_b18_heap_{k}": ice(f"heap_{k}") for k in (1, 2, 3)},
    "inferno_b18_steel": prop(turned(beam(9.0), 0, 0, 0, (0, 0, 0)), merge=True),
    "inferno_b18_lamp": prop([s(.16, .5, .06, 0, 0, .03, M["brass"]), *[b(w, .15, d, 0, .08 + i * .155, .06 + d / 2, "#ffc27a r0.4 g3.2", r=.012) for i, (w, d) in enumerate(((.20, .10), (.27, .135), (.34, .17)))]], merge=True),
    "inferno_b18_snow": {"script": "res://game/props/inferno/b18_snow.gd", "boxes": []}, "inferno_b18_lift": {"script": "res://game/props/inferno/b18_lift.gd", "boxes": []}, "inferno_b18_sound": {"script": "res://game/props/inferno/b18_sound.gd", "boxes": []},
}
PROPS["inferno_b18_casing"] = lobby.casing(M, HIGH)
PLACES += [P(f"b18_casing_{i + 1}", "inferno_b18_casing", x, z) for i, (x, z) in enumerate(lobby.PIERS[:4])]
PLACES += [
    P("b18_giant", "inferno_b18_giant", 0, 15), P("b18_ridge", "inferno_b18_ridge", 0, 15), P("b18_wing_west", "inferno_b18_wing_west", 0, 15), P("b18_wing_east", "inferno_b18_wing_east", 0, 15),
    P("b18_front", "inferno_b18_front", 0, 1.4), P("b18_ceiling", "inferno_b18_ceiling", 0, 0), P("b18_clock", "inferno_b18_clock", 0, 1.44, y=4.55), P("b18_doorway", "inferno_b18_doorway", 0, 1.41),
    P("b18_lifts", "inferno_b18_surround", -5.7, 1.41, rep=(2, 1, 11.4, 0)),
    P("b18_columns_west", "inferno_b18_column", -13.2, 7.25, rep=(1, 4, 0, 5.167)), P("b18_columns_east", "inferno_b18_column", 13.2, 7.25, rep=(1, 4, 0, 5.167)),
    P("b18_desk", "inferno_b18_desk", -4.6, 6.3, y=-.26), P("b18_chandelier", "inferno_b18_chandelier", -4.6, 24.6, 35),
    P("b18_lintel", "inferno_b18_lintel", 4.4, 26.4, 14, y=-.72),
    P("b18_words", "raised_letters", 4.32, 26.07, 194, y=-.14, text="ALL HOPE", height=.62, material=M["brass"], depth=.05, font="deco", spacing=.05),
    P("b18_snow", "inferno_b18_snow", 0, 15), P("b18_sound", "inferno_b18_sound", 0, 15), P("b18_lift", "inferno_b18_lift", 0, 1.4),
    # The elevator's own two lamps are the only warm light here.
    P("b18_lamps", "inferno_b18_lamp", -1.555, 1.606, y=2.456, rep=(2, 1, 3.1, 0)),
]
for k, (side, z) in enumerate(((-1, 10.0), (-1, 20.2), (1, 10.0))):
    x, turn = side * 15.6, 90 * -side
    PLACES += [P(f"b18_seat_{k + 1}_a", "inferno_b18_chair", x + side * 1.15, z - 1.0, turn + 14 * side, y=-.16), P(f"b18_seat_{k + 1}_b", "inferno_b18_chair", x + side * 1.15, z + 1.0, turn - 12 * side, y=-.1 - .1 * k)]
PLACES += [P(f"b18_row_{k + 1}", "inferno_b18_chair", x, 27.6, 180 + v, y=-.12) for k, (x, v) in enumerate(((-1.55, -3), (0, 14)))]
# Heaps of broken ice where walls, columns and furniture stand in it.
for i, (x, z, yaw, kind) in enumerate(((-17.6, 3, 90, 3), (-17.6, 14.8, 90, 2), (-17.6, 25, 90, 3), (17.6, 1, -90, 3), (17.6, 15.6, -90, 3), (17.6, 26, -90, 2), (-12, 28.6, 180, 3), (9.6, 28.6, 180, 3), (-12.8, -4.6, 0, 3), (13.4, -4.6, 0, 2),
                                       (-13.2, 7.9, 0, 1), (-13.2, 11.8, 180, 2), (13.2, 18.2, 0, 1), (13.2, 6.7, 180, 2), (-13.2, 23.4, 0, 2), (-7.75, 7.8, 0, 1), (-7.75, 22.2, 180, 1), (7.75, 23.3, 0, 1), (-4.6, 5.6, 180, 1), (-6.6, 26.2, 20, 2), (5.8, 27.0, 14, 1))):
    PLACES.append(P(f"b18_heap_{i + 1}", f"inferno_b18_heap_{kind}", x, z, yaw))
# Icicles along the cornice and from the beams at the edge of the shaft.
for i, (x, z, yaw, y, kind, rep) in enumerate(((-17.45, 1.5, 90, 6.05, "short", (1, 7, 0, 4.4)), (17.45, 1.5, 90, 6.05, "short", (1, 7, 0, 4.4)), (-15.4, 28.45, 0, 6.05, "short", (8, 1, 4.4, 0)), (-5.9, 1.86, 0, 6.05, "short", (4, 1, 3.93, 0)),
                                               (-7.62, 9.5, 90, 9.3, "long", (1, 3, 0, 4.9)), (7.62, 9.5, 90, 9.3, "long", (1, 3, 0, 4.9)), (-5.4, 7.38, 0, 9.3, "long", (3, 1, 5.4, 0)), (-5.4, 22.62, 0, 9.3, "long", (3, 1, 5.4, 0)))):
    PLACES.append(P(f"b18_icicles_{i + 1}", f"inferno_b18_icicles_{kind}", x, z, yaw, y=y, rep=rep))
PLACES += [P("b18_icicles_clock", "inferno_b18_icicles_bit", 0, 1.62, y=3.52), P("b18_icicles_desk", "inferno_b18_icicles_bit", -5.6, 5.62, y=.80, rep=(3, 1, 1.0, 0)), P("b18_icicles_words", "inferno_b18_icicles_short", -13, 1.4, y=9.2, rep=(2, 1, 26, 0))]
# Steel that came down with the floors above and is held by the ice of his wings.
PLACES += [P("b18_steel_1", "inferno_b18_steel", -6.0, 10.6, 14, y=8.75), P("b18_steel_2", "inferno_b18_steel", 3.2, 9.2, 78, y=6.0)]

L = lambda id, x, z, y, e, r, c=COLD, **k: Lt("b18_" + id, x, z, y, (.3, .3), e, r, c, panel=False, **k)
LIGHTS = [
    L("above", 1.5, 19.5, 9.2, 5.0, 15, "#cfe6fa", spot=52, pitch=-66, yaw=0), L("face", 3.4, 21.8, 2.2, 2.2, 10, "#8fc4ea"), L("back", -2.0, 9.4, 6.4, 2.4, 10, "#7fb4e0"),
    L("west", -13.0, 8.5, 6.6, 2.0, 13), L("west_south", -13.0, 20.5, 6.6, 1.8, 13), L("east", 13.0, 8.5, 6.6, 1.8, 13), L("east_south", 12.4, 22.0, 6.6, 2.2, 13), L("south", 0, 26.6, 6.8, 1.8, 13),
    L("rooms", -13, -1.8, 6.4, 1.3, 9, rep=(2, 1, 26, 0)), L("lake", 0, 6.0, 7.2, 1.3, 11),
    L("lift", 0, 3.0, 2.8, 2.2, 7.5, "#ffb66a"),
]
VIEWS = [("arrive", (8.15, 11.4), 200, -10, 5 + 1.67), ("foot", (9.4, 21.2), 62, 7), ("face", (1.2, 25.6), 4, 10), ("near", (2.4, 19.6), 18, 26), ("side", (11.6, 15), 90, 8), ("round", (10.6, 8), 40, 2), ("lift", (-2.2, 9.8), -14, 4),
         ("back", (-1.5, 4.6), 188, 14), ("west", (-11.0, 24.5), -50, 5), ("chandelier", (-7.8, 28.0), -45, -8), ("desk", (-1.2, 3.6), 138, -10), ("above", (-2.6, 7.75), 190, -62, 20 + 1.67), ("deep", (-2.6, 7.78), 192, -72, 45 + 1.67)]
