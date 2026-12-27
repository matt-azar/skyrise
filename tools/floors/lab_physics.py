"""The secret lab's physics rooms: the laboratory itself, the centrifuge and the test cell.

The machines are modeled by tools/secret_lab/physics_models.py. Scripts are
game/props/secret_lab/physics_*.gd. What is printed comes from
tools/assets/lab_physics.py, sounds from tools/audio/lab_physics.py. The kinds arm, cab,
cab_door, bucket, ring_*, thing_*, wheel, counter and drawer_* are only used by scripts,
so run the whole scripts/generate after changing one.
"""
from lab_kit import *

SCRIPTS = "secret_lab/physics_"
BRASS, COPPER = "#b08a45 r0.28 m0.95", "#b0713c r0.3 m0.95"
SLATE, WOOD = "#25332d r0.85", "#96693c r0.55"
CREAM = "#e9e4d2 r0.5"
T = math.tau
_box = b


def b(w, h, d, x, y, z, mat, r=None, **k):
    """Rounds an edge only where it shows: a rounded box is 25 times as many triangles."""
    return _box(w, h, d, x, y, z, mat, r if r and r >= 0.008 and min(w, h, d) >= 0.025 else None, **k)


def cyl(dia, h, x, y, z, mat, solid=False, turn=None):
    """With no more sides than its size needs."""
    if solid: return _box(dia, h, dia, x, y, z, mat, solid=True, turn=turn, shape="cylinder")
    return lathe([(0, 0), (dia / 2, 0), (dia / 2, h), (0, h)], x, y, z, mat, 6 if dia < 0.02 else 8 if dia < 0.05 else 14 if dia < 0.15 else 24 if dia < 0.6 else 40, turn=turn)


def ring(r, y, rad, mat, n=40, a0=0.0, a1=360.0, sides=8):
    """A round bar lying flat."""
    return tube([[r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y, r * math.sin(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)], rad, mat, sides=sides)


def xcyl(dia, long, x, y, z, mat, **k): return cyl(dia, long, x, y - long / 2, z, mat, turn=[0, 0, 90], **k) # Lying along x, by its middle
def zcyl(dia, long, x, y, z, mat, **k): return cyl(dia, long, x, y - long / 2, z, mat, turn=[90, 0, 0], **k)
def fence(r, h, n=16): return [b(2 * r * math.sin(math.pi / n) + 0.02, h, 0.05, r * math.sin(T * i / n), 0, r * math.cos(T * i / n), "none", solid=True, turn=[0, 360 * i / n, 0]) for i in range(n)]
def own(name, boxes=(), also=(), **k):
    """A prop that is a model from tools/secret_lab/physics_models.py, with what is solid or clear in it as boxes."""
    return prop(list(boxes), models=[{"scene": f"res://art/models/lab_physics/{one}.glb", "at": [0, 0, 0]} for one in (name, *also)], **k)



# --- The centrifuge

def centrifuge():
    return own("centrifuge", fence(2.92, 1.1, 20) + [cyl(1.0, 1.1, 0, 0, 0, "none", solid=True), hit(0.16, 0.3, 0.16, 3.02, 0.99, -0.72)], script=SCRIPTS + "centrifuge")


def arm(): return own("arm")


def cab():
    """Origin: the middle of its floor. It faces -Z, and +X is outward. The middle of the outer side is the door."""
    return own("cab", [b(0.006, 0.3, 0.71, -0.485, 0.975, -0.05, GLASS)])


def cab_door():
    """Hinged on z 0, reaching to z 0.84."""
    return own("cab_door", [b(0.006, 0.21, 0.47, 0, 1.055, 0.42, GLASS)])


def bucket(): return own("bucket") # Hangs from y 0.42


def desk(name, wide):
    """The console under a window. Its instruments are on a slope, made by the script."""
    return own(name, [hit(wide, 0.93, 0.41, 0, 0, -0.067)], script=SCRIPTS + name)


# --- The test cell

def cradle():
    return own("cradle", [ring(2.02, 0.004, 0.012, YELLOW, 56, sides=4), s(0.9, 1.0, 0.9, 0, 0, 0, "none")], script=SCRIPTS + "cell")


def things():
    k = {}
    k["feather"] = prop([prism([(-0.004, 0), (0.004, 0), (0.018, 0.05), (0.022, 0.1), (0.016, 0.16), (0.002, 0.2), (-0.014, 0.165), (-0.021, 0.11), (-0.016, 0.055)], 0.003, 0, -0.092, 0, "#efece2 r0.95", turn=[90, 0, 0]), b(0.003, 0.003, 0.2, 0, 0.009, 0, "#b9ad8e r0.8")], merge=True)
    k["ball"] = prop([sph(0.05, 0.05, 0.05, 0, 0, 0, "#f3f1ea r0.4", 18)], merge=True)
    k["apple"] = prop(models=[model("food_apple_01", 0, 0, 0)], merge=True)
    k["hammer"] = own("hammer")
    k["mug"] = prop([lathe([(0, 0), (0.036, 0), (0.04, 0.006), (0.04, 0.094), (0.037, 0.098), (0.034, 0.094), (0.034, 0.05), (0, 0.05)], 0, 0, 0, "#f2efe6 r0.25"), cyl(0.066, 0.002, 0, 0.066, 0, "#2a1a10 r0.1"),
                     tube([[0.038, 0.078, 0], [0.06, 0.078, 0], [0.068, 0.06, 0], [0.064, 0.036, 0], [0.039, 0.024, 0]], 0.005, "#f2efe6 r0.25"), b(0.05, 0.004, 0.08, 0, 0.074, 0, "#3f6a8a r0.3")], merge=True)
    k["mug"]["boxes"].pop() # No stripe after all: it is a plain one
    k["brick"] = prop([b(0.2, 0.062, 0.095, 0, 0, 0, "#9c4a34 r0.95", 0.004), b(0.14, 0.004, 0.05, 0, 0.06, 0, "#7e3a28 r0.95", 0.001)], merge=True)
    k["chair"] = prop(stored("chair_oak", 0.4, 0.84, 0.42, 0, 0, 0), merge=True)
    k["anvil"] = own("anvil")
    return {"lab_physics_thing_" + n: v for n, v in k.items()}


def cage():
    """Round the space where down may vary. From the cradle's middle: x -2.35 to 2.3, z -2.95 to 2.72."""
    west, north, east, south, high = -2.35, -2.95, 2.3, 2.72, 3.5
    o = [s(0.06, 1.12, south - north, west, 0, (north + south) / 2, "none"), s(east - west, 1.12, 0.06, (west + east) / 2, 0, south, "none")]
    # The posts, and the mesh above the rail wherever it isn't left open
    o += [hit(0.06, high - 1.12, south - north, west, 1.12, (north + south) / 2), hit(1.09, high - 1.12, 0.06, -1.835, 1.12, south), hit(0.94, high - 1.12, 0.06, 1.83, 1.12, south)]
    return own("cage", o)


# --- The bench, and what stands on it

def island(): return own("island", [hit(3.4, 0.92, 0.84, 0, 0, 0)])


def wall_bench(): return own("wall_bench", [hit(5.4, 0.92, 0.66, 0, 0, 0)])


def shelf(long):
    """On the wall: two boards of jars, boxes and books. Origin on the wall at its lower board."""
    o = []
    dice = __import__("random").Random(5)
    for y in (0, 0.36): o.append(b(long, 0.022, 0.24, 0, y, 0.12, WOOD, 0.004))
    for x in (-long / 2 + 0.1, 0, long / 2 - 0.1): o += [b(0.022, 0.62, 0.02, x, -0.12, 0.01, STEEL), b(0.018, 0.016, 0.22, x, -0.016, 0.12, STEEL), b(0.018, 0.016, 0.22, x, 0.344, 0.12, STEEL)]
    books = ["red", "green", "blue", "buff", "brown", "gray"]
    for y in (0.022, 0.382):
        x = -long / 2 + 0.06
        while x < long / 2 - 0.16:
            kind = dice.random()
            if kind < 0.45: # A few books, one leaning
                for i in range(dice.randint(3, 6)):
                    w, h = dice.uniform(0.022, 0.045), dice.uniform(0.2, 0.27)
                    if x + w > long / 2 - 0.05: break
                    o += standing_book(w, h, 0.17, x + w / 2, y, 0.12, dice.choice(books), ("bands", "plain")[i % 2])
                    x += w + 0.002
                x += 0.05
            elif kind < 0.75: # Jars
                for i in range(dice.randint(2, 3)):
                    if x + 0.1 > long / 2: break
                    h, m = dice.uniform(0.12, 0.17), dice.choice(["#6a3a1c r0.12", "#d9d6c8 r0.3", "#4a5a4a r0.15"])
                    o += [lathe([(0, 0), (0.04, 0), (0.042, 0.005), (0.042, h - 0.03), (0.024, h - 0.012), (0.024, h), (0, h)], x + 0.045, y, 0.11, m, 14), cyl(0.054, 0.022, x + 0.045, y + h, 0.11, BAKELITE), b(0.05, 0.045, 0.002, x + 0.045, y + h * 0.3, 0.153, PAPER)]
                    x += 0.1
                x += 0.03
            else: # A box of slides or a meter
                w = dice.uniform(0.14, 0.2)
                o += [b(w, 0.13, 0.16, x + w / 2, y, 0.11, dice.choice([IVORY, STONE, "#6d5a3e r0.8"]), 0.006), b(w * 0.5, 0.04, 0.003, x + w / 2, y + 0.05, 0.191, PAPER), b(0.03, 0.012, 0.01, x + w / 2, y + 0.02, 0.193, BRASS)]
                x += w + 0.05
    return prop(o)


def chamber():
    return own("chamber", [lathe([(0.163, 0), (0.166, 0.07)], 0, 0.196, 0, "#cfe0e0 r0.05 a0.14", 32), b(0.52, 0.27, 0.42, 0, 0, 0, "none", solid=True)], script=SCRIPTS + "chamber")


def pendulums(): return own("pendulums", script=SCRIPTS + "pendulums")


def newton(): return own("newton", script=SCRIPTS + "newton")


def gyro(): return own("gyro", script=SCRIPTS + "gyro")


def wheel(): return own("wheel") # Its axle lies along x


def fall(): return own("fall", script=SCRIPTS + "fall")


def magnet(): return own("magnet", script=SCRIPTS + "magnet")


def double(): return own("double", script=SCRIPTS + "double")


def rule(): return own("rule", script=SCRIPTS + "rule")


def elements():
    w, h = 1.5, 0.9375
    return prop([b(w, h, 0.01, 0, -h / 2, 0.005, CREAM), xcyl(0.035, w + 0.08, 0, h / 2 + 0.01, 0.018, WOOD), xcyl(0.035, w + 0.08, 0, -h / 2 - 0.01, 0.018, WOOD)] + [sph(0.045, 0.045, 0.045, x * (w / 2 + 0.05), y * (h / 2 + 0.01) - 0.022, 0.018, BRASS, 12) for x in (-1, 1) for y in (-1, 1)]
                + [tube([[-0.3, h / 2 + 0.02, 0.018], [0, h / 2 + 0.16, 0.012], [0.3, h / 2 + 0.02, 0.018]], 0.002, "#d8d2c0 r0.9", sides=4)], script=SCRIPTS + "elements")


def spectra(): return own("spectra", script=SCRIPTS + "spectra")


def tunnel():
    return own("tunnel", [b(1.24, 0.5, 0.006, 0, 1.07, 0.205, GLASS), hit(1.4, 1.62, 0.5, 0, 0, 0), hit(0.86, 0.26, 0.2, 0, 0.71, 0.275), hit(3.2, 1.78, 0.8, 0, 0, -0.03)], script=SCRIPTS + "tunnel")


def generator():
    return own("generator", [cyl(1.98, 1.0, 0, 0, 0, "none", solid=True), hit(0.44, 1.0, 0.24, 0, 0, 1.0)], script=SCRIPTS + "generator")


def board():
    w, h, y = 2.6, 1.15, 1.55
    o = [b(w, h, 0.02, 0, y - h / 2, 0.018, SLATE), b(w + 0.12, 0.06, 0.04, 0, y + h / 2, 0.02, WOOD, 0.008), b(w + 0.12, 0.06, 0.04, 0, y - h / 2 - 0.06, 0.02, WOOD, 0.008), b(w + 0.12, 0.014, 0.1, 0, y - h / 2 - 0.07, 0.07, WOOD, 0.004), b(w + 0.12, 0.02, 0.01, 0, y - h / 2 - 0.06, 0.118, WOOD)]
    o += [b(0.06, h, 0.04, x, y - h / 2, 0.02, WOOD, 0.006) for x in (-w / 2 - 0.03, w / 2 + 0.03)]
    o += [xcyl(0.011, 0.07 - 0.008 * i, -0.9 + 0.13 * i, y - h / 2 - 0.05, 0.07, ["#f1efe4 r0.95", "#f1efe4 r0.95", "#efd76a r0.95", "#e79a9a r0.95", "#9cc3e0 r0.95"][i]) for i in range(5)] + [b(0.13, 0.03, 0.05, 0.7, y - h / 2 - 0.056, 0.07, "#3b3d44 r0.95", 0.004), b(0.13, 0.014, 0.05, 0.7, y - h / 2 - 0.026, 0.07, WOOD, 0.003)]
    return prop(o, script=SCRIPTS + "board")


def vail_desk():
    o = [hit(1.62, 0.1, 0.78, 0, 0.66, 0), hit(0.44, 0.66, 0.68, 0.54, 0, 0), hit(0.44, 0.66, 0.68, -0.54, 0, 0)]
    return own("vail_desk", o, ["desk_things"], script=SCRIPTS + "desk")


def rack(): return own("rack", [hit(0.52, 1.98, 0.5, 0, 0, 0)], script=SCRIPTS + "rack")


def stool(): return own("stool", [s(0.32, 0.62, 0.32, 0, 0, 0, "none")], seats=[{"at": [0, 0.64, 0], "size": [0.42, 0.75, 0.42]}])


def chair():
    return prop([s(0.4, 0.42, 0.4, 0, 0, 0, "none"), *seat("steno_oxblood")], merge=True, seats=[{"at": [0, 0.47, 0.01], "size": [0.5, 0.95, 0.5]}])


def counter(): return own("counter")


def castle():
    """A cave of lead bricks on a table, for what must be handled through tongs."""
    return own("castle", [hit(1.19, 0.875, 0.54, 0, 0, 0), hit(1.0, 0.45, 0.42, 0, 0.875, -0.02)])


def bottles(): return own("bottles", [hit(1.0, 1.5, 0.34, 0, 0, 0)])


def tray(long):
    """Cables overhead, and what hangs from it."""
    o = [b(long, 0.012, 0.3, 0, 0, 0, STONE)] + [b(long, 0.06, 0.012, 0, 0, z, STONE) for z in (-0.15, 0.15)] + [xcyl(0.024 + 0.008 * (i % 3), long, 0, 0.032, -0.11 + 0.042 * i, [RUBBER, "#6b2f28 r0.7", "#4f5a4a r0.7"][i % 3]) for i in range(6)]
    o += [cyl(0.012, 0.35, x, 0.02, z, STEEL) for x in (-long * 0.4, 0, long * 0.4) for z in (-0.15, 0.15)]
    return prop(o)


def pipes(long):
    return prop([xcyl(d, long, 0, y, 0.05, m) for d, y, m in ((0.05, 0, "#8f8d80 r0.5"), (0.035, 0.09, COPPER), (0.028, 0.15, ALUMINUM))] + [b(0.02, 0.24, 0.09, long * k, -0.05, 0.03, STEEL) for k in (-0.45, -0.15, 0.15, 0.45)])


PROPS = {"lab_physics_" + name: made for name, made in {
    "centrifuge": centrifuge(), "arm": arm(), "cab": cab(), "cab_door": cab_door(), "bucket": bucket(),
    "spin_desk": desk("spin_desk", 2.3), "cell_desk": desk("cell_desk", 2.2),
    "cradle": cradle(), "ring_1": own("ring_1"), "ring_2": own("ring_2"), "ring_3": own("ring_3"), "cage": cage(),
    "island": island(), "wall_bench": wall_bench(), "shelf": shelf(2.3), "chamber": chamber(), "pendulums": pendulums(), "newton": newton(),
    "gyro": gyro(), "wheel": wheel(), "fall": fall(), "magnet": magnet(), "double": double(), "rule": rule(), "elements": elements(), "spectra": spectra(),
    "tunnel": tunnel(), "generator": generator(), "board": board(), "desk": vail_desk(), "drawer_1": own("drawer_1"), "drawer_2": own("drawer_2"), "rack": rack(), "stool": stool(), "chair": chair(),
    "counter": counter(), "geiger_rest": prop([b(0.24, 0.02, 0.34, 0, 0, 0, WOOD, 0.005)], script=SCRIPTS + "geiger_rest"), "castle": castle(), "bottles": bottles(),
    "tray": tray(7.2), "pipes": pipes(5.0), "clipboard": own("clipboard"), "holder": own("holder"), "log_stand": own("log_stand", [hit(0.62, 0.9, 0.44, 0, 0, 0)]), "sign": prop([], script=SCRIPTS + "sign"),
}.items()} | things()

BENCH = 0.92
SPIN, CELL, SPARK = (7.1, -11.8), (17.55, -12.0), (13.2, -5.1) # The middles of the three large machines


def place():
    k = lambda id, kind, x, z, yaw=0, y=None, **st: P("physics_" + id, "lab_physics_" + kind, x, z, yaw, y, **st)
    sign = lambda id, name, width, x, z, yaw, y, **st: k("sign_" + id, "sign", x, z, yaw, y, sign_name=name, width=width, **st)
    paper = lambda id, text, x, z, yaw, y, standing=False: P("physics_" + id, "document", x, z, yaw, y, text="lab_physics/" + text, **({"standing": True} if standing else {}))
    def guard(turn, out=1.0145):
        """A place on the plates in the generator's rail."""
        return SPARK[0] + out * math.sin(math.radians(turn)), SPARK[1] + out * math.cos(math.radians(turn))
    south, east, north = -2.305, 19.845, -7.895 # The walls' faces
    props = [
        # The laboratory: the wall with the windows
        k("rack", "rack", 4.42, -7.62), k("spin_desk", "spin_desk", 6.6, -7.62), k("cell_desk", "cell_desk", 17.45, -7.62), k("rack_east", "rack", 19.5, -2.6, 180),
        k("board", "board", 12.5, north, area=[2.602, 1.152]), k("holder_spin", "holder", 8.3, north, 0, 1.6), paper("ride_card", "ride", 8.3, north + 0.0105, 0, 1.57, True), sign("expect", "expect", 0.42, 8.92, north, 0, 1.6),
        k("holder_cell", "holder", 15.95, north, 0, 1.6), paper("cell_card", "cell", 15.95, north + 0.0105, 0, 1.57, True),
        sign("arm_door", "arm", 0.26, 9.42, north, 0, 1.6), sign("cell_door", "down", 0.26, 15.5, north, 0, 1.6), sign("radiation", "radiation", 0.26, 13.86, -8.105, 180, 1.6),
        # The bench in the middle
        k("island", "island", 7.7, -5.0), k("chamber", "chamber", 6.4, -4.98, 0, BENCH), k("pendulums", "pendulums", 7.62, -4.98, 0, BENCH), k("gyro", "gyro", 9.12, -5.05, 180, BENCH), k("newton", "newton", 8.52, -4.8, 0, BENCH),
        paper("tracks", "tracks", 6.86, -4.78, 8, BENCH + 0.002), k("stool_1", "stool", 6.86, -4.36), k("stool_2", "stool", 8.54, -4.3), k("stool_3", "stool", 6.8, -5.72),
        # Along the south wall
        k("wall_bench", "wall_bench", 8.3, -2.6, 180), k("fall", "fall", 10.35, -2.62, 180, BENCH), k("magnet", "magnet", 9.45, -2.6, 180, BENCH), k("rule", "rule", 7.0, -2.62, 180, BENCH), k("spectra", "spectra", 8.52, -2.62, 180, BENCH), k("geiger", "geiger_rest", 5.86, -2.6, 180, BENCH),
        k("double", "double", 8.5, south, 180, 2.02), k("shelf", "shelf", 6.75, south, 180, 1.72), k("pipes", "pipes", 9.0, south, 180, 3.1),
        k("tunnel", "tunnel", 15.95, -2.765, 180),
        # The generator, and the desk
        k("generator", "generator", *SPARK), sign("volts", "volts_sign", 0.24, *guard(-45), -45, 0.757),
        k("desk", "desk", 19.42, -5.5, -90), k("chair", "chair", 18.62, -5.4, 100), k("elements", "elements", east, -5.35, -90, 1.92), 
        paper("notebook", "notebook", 19.3, -5.55, -86, 0.762), paper("cabinet", "cabinet", 19.42, -5.86, -98, 0.762), k("tray", "tray", 11.9, -6.9, 0, 3.12),
        # The centrifuge
        k("centrifuge", "centrifuge", *SPIN), sign("arm", "arm", 0.26, SPIN[0] + 2.958, SPIN[1], 90, 0.72), k("bottles", "bottles", 11.7, -14.62), k("tray_spin", "tray", 8.3, -14.4, 0, 3.12), k("log_stand", "log_stand", 11.86, -8.34, 180), k("clip_log", "clipboard", 11.98, -8.4, 172, 0.9), paper("ride_log", "ride_log", 11.98, -8.4, 172, 0.908),
        sign("arm_wall", "arm", 0.36, 12.395, -11.75, -90, 1.65), sign("expect_wall", "expect", 0.5, 12.395, -11.15, -90, 1.65),
        # The test cell
        k("cradle", "cradle", *CELL), k("cage", "cage", *CELL), sign("wall", "wall", 0.8, CELL[0] + 2.184, CELL[1] - 0.73, -90, 1.74, plate=False), sign("down", "down", 0.34, CELL[0] - 2.387, CELL[1] + 0.9, -90, 1.6), sign("down_south", "down", 0.34, CELL[0] - 1.32, CELL[1] + 2.757, 0, 1.6),
        k("castle", "castle", 12.85, -12.2, 90), k("bottles_cell", "bottles", 13.2, -14.62), sign("radiation_cell", "radiation", 0.34, 12.605, -10.6, 90, 1.7), k("tray_cell", "tray", 16.2, -8.45, 0, 3.12),
    ]
    props.append(paper("sparks", "sparks", *guard(45, 1.0165), 45, 0.755, True))
    return {"props": props, "lights": [desk_glow("physics_desk_glow", 19.2, -5.1, 1.35, 0.5, 2.6), tubes("physics_cell_tube", 18.4, -10.2, H - 0.12, 0.8, 5.5), tubes("physics_cell_tube_west", 14.0, -11.8, e=0.6, r=5), tubes("physics_spin_tube", 11.2, -11.6, e=0.7, r=5.5, yaw=90), Lt("physics_tunnel_glow", 15.95, -3.0, 1.5, (0.8, 0.1), 0.4, 1.6, WARM, panel=False)]}


def view(name, x, z, yaw, pitch, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def using(name, prop_name, call=None, look=None, station="Station", **k):
    v = {**view(name, 0, 0, 0, 0), "station": f"Generated/Props/Physics{prop_name}/{station}", "use": True, **k}
    if call: v["call"] = call
    if look: v["look"] = look
    return v


VIEWS = [
    view("room", 4.8, -2.9, 295, -10), view("room_east", 19.0, -7.2, 125, -10), view("bench", 7.7, -3.5, 0, -22), view("south", 8.3, -4.1, 180, -14), view("generator", 11.0, -3.1, 312, -2),
    view("board", 12.5, -5.6, 0, -2), view("desk", 17.5, -4.6, 250, -12), view("spin", 11.9, -9.2, 50, -8), view("spin_gate", 11.6, -11.6, 90, -4), view("cell", 14.2, -9.0, 315, -4), view("windows", 6.6, -5.9, 0, -6),
    using("ride", "Centrifuge", ["hold", 1.0], station="Seat"), using("ride_fast", "Centrifuge", ["hold", 4.8, 100], [0, 0], station="Seat"), using("ride_side", "Centrifuge", ["hold", 3.0, 200], [-70, 8], station="Seat"), using("spin_use", "SpinDesk"),
    using("cell_use", "CellDesk", ["demo", 61]), using("chamber_use", "Chamber", ["demo", 1, True]), using("tunnel_use", "Tunnel", ["demo", 3, 8]), using("rule_use", "Rule"), using("generator_use", "Generator", ["demo"]), using("elements_use", "Elements"),
    view("cell_on", 14.3, -10.2, 300, -2), view("cell_near", 17.6, -8.85, 0, -2), # After cell_use, which leaves the field on
]
