"""The secret lab's hangar and its control gallery: the bay doors, the lifting field and what it lifts,
the crane, the benches, and the porch under the gallery.

What moves is in game/props/secret_lab/hangar_*.gd. The scripts of the crane, the loose things, the
wall signs and the doors keep their places by the plan, so move things there and here together.
"""
from lab_kit import *

HAZARD, WOOD, OLDWOOD, WHITE = "lab_hangar_hazard", "#8a6a45 r0.8", "#6f5233 r0.85", "#e9e4d4 r0.6"
CRAFT = (-9, -8.6)
UP = GALLERY
script = lambda name: f"secret_lab/hangar_{name}"


def sculpted(name, x=0, y=0, z=0, yaw=0):
    """A model of tools/secret_lab/hangar_models.py among a prop's boxes."""
    return made(name, x, y, z, yaw, kit="lab_hangar")


def ngon(cx, cz, r, start, end, n): return [(cx + r * math.sin(math.radians(a)), cz - r * math.cos(math.radians(a)), a) for a in (start + (end - start) * (i + .5) / n for i in range(n))]


# --- The hall itself, laid out round the plan's (-8, -8.6)
def roof():
    ox, oz = -8, -8.6
    p = []
    for x in (-18.4, -14.7, -11.6, -6.2, -3.9, .5, 3.2): # Lattice trusses, over the crane
        X = x - ox
        for dx in (-.045, .045):
            p += [b(.05, .06, 12.7, X + dx, 7.12, 0, STONE), b(.05, .06, 12.7, X + dx, 6.84, 0, STONE)]
        for k in range(16):
            z = -5.9 + k * .787
            p.append(b(.03, .4, .035, X, 6.82, z, STONE, turn=[62 if k % 2 else -62, 0, 0]))
        for z in (-6.24, 6.22): p.append(b(.2, .36, .06, X, 6.8, z, STEEL))
    for z in (-4.3, 0, 4.3): p.append(b(23.7, .05, .07, 0, 7.14, z, STONE))
    for z, side in ((-6.02, -1), (6.02, 1)): # The crane's runways, on brackets
        p += [b(20.2, .02, .16, -1.9, 6.24, z, SAND), b(20.2, .14, .03, -1.9, 6.26, z, SAND), b(20.2, .02, .16, -1.9, 6.385, z, SAND), b(20.2, .03, .04, -1.9, 6.4, z, STEEL)]
        for x in (-11.7, -8.2, -4.6, 0, 4.4, 7.9):
            depth = .22
            p.append(b(.12, .07, depth, x, 6.17 if side > 0 else 6.21, z + side * depth / 2, STEEL))
            if side > 0: p.append(b(.05, .04, .4, x, 6.02, z + .1, STEEL, turn=[52, 0, 0]))
        for x in (-11.95, 8.15): p.append(b(.06, .2, .2, x, 6.42, z, HAZARD))
    for x, z in ((-16.5, -12), (-16.5, -5), (-9, -8.6), (-2, -5), (-1.6, -12)): # Floodlight housings
        X, Z = x - ox, z - oz
        for dx, dz, w, d in ((-.4, 0, .02, .82), (.4, 0, .02, .82), (0, -.4, .82, .02), (0, .4, .82, .02)): p.append(b(w, .3, d, X + dx, 6.84, Z + dz, SAND))
        for k in (-1, 0, 1): p.append(b(.8, .012, .012, X, 6.85, Z + k * .2, STEEL))
    X = 3.35 - ox # Air duct over the gallery
    p += [b(.55, .5, 12.4, X, 5.95, 0, "#a5a9a9 r0.45 m0.6")] + [b(.59, .54, .04, X, 5.93, -6 + k * 1.5, "#8f9494 r0.45 m0.6") for k in range(9)]
    for z in (-3.6, -.4, 2.8):
        p.append(b(.02, .3, .7, X - .285, 6.05, z, DARK))
        p += [b(.02, .02, .66, X - .295, 6.08 + k * .055, z, "#c4c7c6 r0.4 m0.7", turn=[0, 0, 25]) for k in range(5)]
        p.append(b(.02, .02, .02, X, 5.94, z, STEEL))
    Z = -10 - oz # The gallery's tube light hangs here
    p += [b(1.35, .1, .4, 2.1 - ox, 5.41, Z, IVORY)] + [cyl(.012, 1.7, 2.1 - ox + dz, 5.5, Z, STEEL) for dz in (-.5, .5)]
    # A cable tray down the west side, with drops
    X = -19.7 - ox
    p += [b(.24, .012, 12.4, X, 5.5, 0, STEEL), b(.012, .06, 12.4, X - .12, 5.5, 0, STEEL), b(.012, .06, 12.4, X + .12, 5.5, 0, STEEL)]
    p += [tube([[X - .07 + k * .045, 5.53 + (k % 2) * .012, -6.1], [X - .06 + k * .04, 5.53, 0], [X - .07 + k * .045, 5.53, 6.1]], .014, m, sides=5) for k, m in enumerate((RUBBER, RUBBER, "#5a4a3a r0.8", RUBBER))]
    for z in (-1.95, 2.55): p += [cyl(.035, 4.0 if z < 0 else 4.2, X - .1, 1.5 if z < 0 else 1.3, z, STEEL)] # Down to the benches
    p += [b(.3, .04, .04, X, 5.46, z, STEEL) for z in (-5.5, -2.7, 0, 2.7, 5.5)]
    # Conduits along the south wall, over the way in
    for k in range(3): p.append(tube([[-11.6, 4.35 + k * .07, 6.24], [11.6, 4.35 + k * .07, 6.24]], .017, STEEL, sides=6))
    p += [b(.05, .24, .05, x, 4.32, 6.27, STEEL) for x in (-10, -6, -2, 2, 6, 10)] + [b(.22, .3, .1, x, 4.28, 6.24, STONE) for x in (-8.2, 4.4)]
    return prop(p, merge=True)


def floor_marks():
    ox, oz = -8, -8.6
    p = []
    paint = "#d9a91a r0.7"
    def line(x0, z0, x1, z1, w=.08, m=paint): p.append(b(abs(x1 - x0) + w, .003, abs(z1 - z0) + w, (x0 + x1) / 2 - ox, .001, (z0 + z1) / 2 - oz, m))
    for x, z, a in ngon(*CRAFT, 5.62, 0, 360, 40): # The striped tape round the Article, open toward the ramp
        if abs(a - 180) > 13: p.append(b(.89, .004, .1, x - ox, .001, z - oz, HAZARD, turn=[0, -a, 0]))
    for x in (-10.7, -7.3): line(x, -3.2, x, -2.45)
    for k in range(5): line(-10.2 + k * .6, -2.95, -9.9 + k * .6, -2.95, .1)
    line(-14.6, -14.55, -3.4, -14.55, .1, "#a81f6b r0.7")
    for x0, z0, x1, z1 in ((-19.4, -3.95, -18, -2.6), (-16.85, -3.95, -15.75, -2.75), (-2.2, -7.0, -.8, -5.6), (-4.35, -4.95, -1.1, -3.05)): # Where the loads and the tractor stand
        for a in ((x0, z0, x1, z0), (x0, z1, x1, z1), (x0, z0, x0, z1), (x1, z0, x1, z1)): line(*a, .06)
    for k in range(4): p += sculpted("cable_ramp", -3.22 + k - ox, 0, -8.6 - oz) # Over the coils' cables, on their way to the gallery
    for k in range(3): p.append(tube([[.24 - ox, .02, -8.68 + k * .08 - oz], [.3 - ox, .4, -8.68 + k * .08 - oz], [.3 - ox, 2.95, -8.68 + k * .08 - oz]], .022, RUBBER, sides=6))
    # Drains and a plate or two, so the slab isn't bare
    for x, z in ((-16.6, -7.4), (-1.0, -11.4)):
        p.append(b(.36, .004, .36, x - ox, 0, z - oz, STEEL)); p += [b(.3, .006, .018, x - ox, 0, z - oz - .13 + k * .043, DARK) for k in range(7)]
    return prop(p, merge=True)


# --- Furniture
def console(): return prop([*sculpted("console"), hit(5.54, 1.1, .64, 0, 0, 0)], merge=True, lods=True, script=script("console"))


def chair():
    return prop([hit(.44, .45, .44, 0, 0, 0), *seat("steno_olive")], merge=True, seats=[{"at": [0, .48, .02], "size": [.52, .95, .52]}])


def racks(): return prop([*sculpted("racks"), hit(2.08, 2.06, .58, 0, 0, 0)], merge=True, lods=True, script=script("racks"))


def table(): return prop([*sculpted("table"), hit(1.5, .76, .62, 0, 0, 0)], merge=True, lods=True)


def binders():
    p = [*sculpted("bookcase"), hit(1.03, 1.9, .3, 0, 0, 0)]
    kinds = (("gray", .06), ("blue", .075), ("brown", .05), ("green", .065), ("gray", .06))
    for row in range(4):
        x, k = -.475, row
        while True:
            name, w = kinds[(k * 3 + row) % 5]
            if x + w > .475: break
            if (k * 7 + row) % 6: p += sculpted(f"binder_{name}", x + w / 2, .1005 + row * .4, .004 + (k * 5 % 3) * .006)
            x += w + .003; k += 1
    return prop(p, merge=True, lods=True)


def scrap_bench():
    p = [*sculpted("scrap_bench"), hit(2.1, .92, .78, 0, 0, 0), hit(2.1, .82, .06, 0, .92, -.36), hit(.54, 1.3, .3, 1.37, 0, -.2)]
    p += stored("crate_dark", .42, .24, .34, -.6, .3, 0) + file_box(.34, .22, .28, -.12, .3, .02, tone="gray") + stored("tool_box_green", .42, .2, .2, .42, .3, .02)
    return prop(p, merge=True, lods=True, script=script("scrap"))


def workbench():
    p = [*sculpted("workbench"), *sculpted("percolator_glass", -.52, .92 + .066 + .226, .02), hit(2.2, .92, .72, 0, 0, 0), hit(2.2, .9, .06, 0, .95, -.34)]
    for x, z, yaw in ((-.71, -.23, 70), (-.62, -.27, 200)): p += made("basement_mug_white", x, .92, z, yaw, .9, kit="basement_mug_white")
    p += stored("tool_box_green", .40, .2, .2, -.66, .272, .02, 4) + file_box(.3, .2, .26, -.24, .272, 0, tone="gray") + stored("crate_dark", .36, .24, .3, .34, .272, 0) + stored("tool_box_red", .40, .2, .2, .76, .272, .03, -6)
    return prop(p, merge=True, lods=True, script=script("workbench"))


def chest(): return prop([*sculpted("chest_body"), hit(.88, 1.12, .5, 0, 0, -.03)], merge=True, lods=True, script=script("chest"))


def locker(n):
    p = [*sculpted("locker_body"), hit(.44, 1.9, .44, 0, 0, -.01)]
    if n == 0: return prop(p + made("coat_rain", .02, 1.44, -.04, 78, .72), [model("basement_boots_black", 0, .114, .02), model("basement_thermos_red", -.1, 1.564, -.02)], merge=True, script=script("locker"))
    for row in range(5): p += carton(.19, .15, .19, -.097, .114 + row * .152, -.08, seed=0) + (carton(.19, .15, .19, .099, .114 + row * .152, -.08, seed=0) if row < 4 else [])
    return prop(p + stored("file_gray", .34, .2, .28, 0, 1.564, -.02), merge=True, script=script("locker"))


def trolley(): return prop([*sculpted("trolley"), hit(.95, .86, .55, 0, 0, 0), hit(.12, .95, .5, -.53, 0, 0)], merge=True, lods=True)


def scale():
    return prop([*sculpted("scale"), b(1.5, .044, 1.5, 0, 0, 0, "none", solid=True), hit(.26, 1.7, .5, -1.0, 0, 0)], merge=True, lods=True, script=script("scale"))


def tractor():
    p = [*sculpted("tractor"), hit(1.26, .62, 2.6, 0, 0, .02), hit(.72, .46, 1.2, 0, .6, .6), hit(.5, .5, .1, 0, .62, -.9)]
    return prop(p, merge=True, lods=True, script=script("tractor"), seats=[{"at": [0, .76, -.6], "size": [.96, 1.2, .8]}])


def stand():
    """The rolling work stand. Its steps are walked on as a slope."""
    lean, side = [0, 0, 41.4], .44
    p = [*sculpted("stand"), hit(.96, 1.202, .9, .62, 0, 0), {**hit(1.82, .05, .84, -.5035, .556, 0), "turn": lean}, hit(.55, .5, .84, -.1, 0, 0)]
    p += [hit(.96, 1.0, .04, .62, 1.2, s * side) for s in (-1, 1)] + [hit(.04, 1.0, .9, 1.09, 1.2, 0)] + [{**hit(1.7, .9, .04, -.76, .45, s * side), "turn": lean} for s in (-1, 1)]
    return prop(p, merge=True, lods=True)


def steelwork():
    """What holds up the gallery. Its columns stand at x -1.7, z -3.72, .52 and 3.72 of its middle."""
    return prop([*sculpted("steelwork"), *(hit(.15, 2.68, .15, -1.7, 0, z) for z in (-3.72, .52, 3.72))], merge=True, lods=True)


def flood(): return prop([*sculpted("flood_stand"), hit(.3, 2.1, .3, 0, 0, 0)], merge=True, lods=True, script=script("flood"))


def porch():
    """A house front with nothing behind it. The wall is at z = 0 and the porch comes toward +z."""
    p, door, siding = [], .55, "#d9dccf r0.7"
    left, right = -1.8, 1.8
    for k in range(17):
        y = .03 + k * .155
        for x0, x1 in ((left, door - .53), (door + .53, right)) if y < 2.12 else ((left, right),): p.append(b(x1 - x0, .165, .016, (x0 + x1) / 2, y, .04 + .006, siding, turn=[-4, 0, 0]))
    p += [b(3.6, 2.68, .02, 0, 0, .012, "#8f9187 r0.9")] # Behind the boards, and in the doorway
    p += [b(.09, 2.14, .1, door + k * .5, .02, .06, WHITE) for k in (-1, 1)] + [b(1.18, .1, .11, door, 2.1, .06, WHITE), b(1.0, .03, .14, door, .02, .07, OLDWOOD)]
    # A window with its lamp lit
    p += [b(.8, 1.05, .02, -1.0, .95, .055, "#ffdf9f g1.1"), b(.02, 1.05, .03, -1.0, .95, .065, WHITE), b(.8, .03, .03, -1.0, 1.47, .065, WHITE)] + [b(.07, 1.19, .05, -1.0 + k * .43, .88, .07, WHITE) for k in (-1, 1)] + [b(.93, .07, .05, -1.0, y, .07, WHITE) for y in (.88, 2.0)] + [b(1.0, .03, .12, -1.0, .86, .09, WHITE)]
    p += [b(.16, 1.02, .012, -1.0 + k * .31, .96, .069, "#efe6d2 r0.9") for k in (-1, 1)] + [b(.14, .56, .05, -1.0 + k * .56, 1.0 + j * .58, .07, "#3f5a4a r0.6") for k in (-1, 1) for j in (0,)] + [b(.14, .5, .05, -1.0 + k * .56, 1.6, .07, "#3f5a4a r0.6") for k in (-1, 1)]
    # Boards underfoot, posts, rail and a strip of roof
    p += [b(3.6, .02, .13, 0, 0, .1 + k * .138, "#8c8f88 r0.75" if k % 3 else "#84877f r0.75") for k in range(13)]
    for x in (-1.72, 1.72): p += [b(.1, 2.6, .1, x, .02, 1.78, WHITE, r=.008), b(.15, .08, .15, x, .02, 1.78, WHITE), b(.15, .06, .15, x, 2.5, 1.78, WHITE), hit(.12, 2.6, .12, x, 0, 1.78)]
    p += [b(3.6, .12, .08, 0, 2.58, 1.78, WHITE), b(1.3, .05, .06, -1.05, .78, 1.78, WHITE), b(1.3, .04, .05, -1.05, .14, 1.78, WHITE)] + [cyl(.032, .62, -1.6 + k * .11, .17, 1.78, WHITE) for k in range(11)] + [b(.08, .84, .08, -.4, .02, 1.78, WHITE), hit(1.35, .84, .08, -1.05, 0, 1.78)]
    for row in range(5): p += [b(.294, .02, .3, -1.65 + k * .3 + (row % 2) * .04, 2.645 + row * .032, 1.86 - row * .22, ("#6e5a4c r0.95", "#63503f r0.95", "#75614f r0.95")[(k * 5 + row * 2) % 3], turn=[8, 0, 0]) for k in range(12)]
    # The light, its switch, the bell, a mat and the mail
    X = door + .82
    p += [b(.1, .16, .02, X, 1.93, .065, "#a9712e r0.35 m0.8"), tube([[X, 2.03, .08], [X, 2.13, .16], [X, 2.13, .27]], .011, "#a9712e r0.35 m0.8"), lathe([[.1, 0], [.105, .01], [.05, .06], [.02, .08], [0, .08]], X, 2.03, .27, "#a9712e r0.35 m0.8", sides=20)]
    p += [b(.08, .13, .012, door + .62, 1.135, .064, "#efe6d2 r0.4", r=.004), b(.012, .03, .02, door + .62, 1.185, .07, "#efe6d2 r0.4"), b(.1, .025, .003, door + .62, 1.255, .07, "#c9b177 r0.9", turn=[0, 0, 6])]
    p += [b(.055, .1, .014, door - .6, 1.15, .064, "#a9712e r0.35 m0.8", r=.004), cyl(.022, .012, door - .6, 1.19, .073, IVORY, turn=[90, 0, 0])]
    p += [b(.8, .014, .46, door, .02, .62, "#7d6a45 r0.98"), b(.7, .003, .36, door, .034, .62, "#8d7950 r0.98")]
    p += [b(.3, .2, .1, 1.42, 1.1, .11, "#3f5a4a r0.4 m0.3", r=.01), b(.32, .015, .12, 1.42, 1.3, .115, "#3f5a4a r0.4 m0.3")]
    # A small table with a glass on it, set out every evening
    p += [lathe([[.14, 0], [.14, .015], [.025, .03], [.02, .5], [.2, .52], [.2, .54], [0, .54]], -.35, .02, 1.0, WHITE, sides=22), cyl(.06, .12, -.4, .56, .97, "#cfd6d2 r0.08"), cyl(.054, .09, -.4, .565, .97, "#e8d480 r0.1"), hit(.3, .56, .3, -.35, 0, 1.0)]
    return prop(p, merge=True, lods=True, script=script("porch"))


def plot(): return prop([*sculpted("plot"), hit(1.98, 1.1, .5, 0, 0, -.2), hit(1.7, .5, .7, 0, 0, .2)], merge=True, lods=True, script=script("plot"))


def transit(): return prop([*sculpted("transit_stand"), hit(.3, 1.2, .3, 0, 0, 0)], merge=True, lods=True, script=script("transit"))


def cartons():
    p = [*sculpted("shelving"), hit(1.6, 1.95, .5, 0, 0, 0)]
    for y in (.18, .78, 1.38):
        for k in range(5):
            if (k + int(y * 10)) % 5: p += carton(.28, .3 + (k % 2) * .06, .36, -.62 + k * .31, y, (k * 3 % 5) * .007 - .014, (k * 7 + int(y * 10)) % 5 - 2, tone=(None, "white", None)[(k + int(y * 3)) % 3], seed=(2, 0, 1)[(k + int(y * 10)) % 3] * 2)
    return prop(p, merge=True, lods=True)


def board(): return prop([b(1.5, .95, .03, 0, 1.15, .015, "#a5835a r0.95"), *(b(1.56, .05, .05, 0, y, .025, OLDWOOD) for y in (1.12, 2.08)), *(b(.05, .95, .05, x, 1.15, .025, OLDWOOD) for x in (-.76, .76))], merge=True)


def bare(**k): return prop([hit(.1, .1, .1, 0, 0, 0)], **k) if k.pop("solid", False) else prop([], **k)


def recorder(): return prop(sculpted("recorder"), merge=True, lods=True, script=script("tape"))


PROPS = {
    "lab_hangar_roof": roof(), "lab_hangar_floor": floor_marks(), "lab_hangar_marks": bare(script=script("marks")), "lab_hangar_doors": bare(script=script("doors")),
    "lab_hangar_door_post": prop([*sculpted("post"), hit(.4, .84, .3, 0, 0, 0)], merge=True, script=script("door_box")), "lab_hangar_door_wall": prop([cyl(.034, 1.2, 0, 1.56, .03, STEEL), *(b(.07, .02, .05, 0, y, .025, STEEL, r=.004) for y in (1.7, 2.6))], script=script("door_box")),
    "lab_hangar_steelwork": steelwork(), "lab_hangar_stand": stand(),
    "lab_hangar_console": console(), "lab_hangar_chair": chair(), "lab_hangar_racks": racks(), "lab_hangar_table": table(), "lab_hangar_binders": binders(), "lab_hangar_tape": recorder(), "lab_hangar_transit": transit(),
    "lab_hangar_loose": bare(script=script("loose")), "lab_hangar_crane": bare(script=script("crane")), "lab_hangar_scale": scale(), "lab_hangar_scrap": scrap_bench(), "lab_hangar_workbench": workbench(), "lab_hangar_chest": chest(),
    "lab_hangar_locker_0": locker(0), "lab_hangar_locker_1": locker(1), "lab_hangar_trolley": trolley(), "lab_hangar_tractor": tractor(), "lab_hangar_flood": flood(), "lab_hangar_tarp": bare(script=script("tarp")),
    "lab_hangar_porch": porch(), "lab_hangar_plot": plot(), "lab_hangar_cartons": cartons(), "lab_hangar_board": board(), "lab_hangar_days": prop([b(1.16, .7, .025, 0, 1.95, .015, DARK), b(.14, .16, .04, 0, 1.42, .02, STONE, r=.01), cyl(.05, .02, 0, 1.475, .05, MAGENTA, turn=[90, 0, 0]), b(.025, .4, .02, 0, 1.56, .012, STEEL)], merge=True, script=script("days")),
    "lab_hangar_extinguisher": prop(sculpted("bracket"), merge=True, script=script("extinguisher")),
}


def doc(id, text, x, z, yaw=0, y=0, up=False): return P(f"hangar_{id}", "document", x, z, yaw, y=y, text=f"lab_hangar/{text}", **({"standing": True} if up else {}))


def place():
    west, south, north = -19.85, -2.3, -14.85
    locks = {"door": [.4, 1.74, .02], "at": [0, 1.0, .235]}
    return {
        "props": [
            P("hangar_doors", "lab_hangar_doors", -9, -15), P("hangar_console", "lab_hangar_console", .72, -9.4, 90, y=UP), P("hangar_loose", "lab_hangar_loose", 0, 0), P("hangar_crane", "lab_hangar_crane", 0, 0),
            P("hangar_roof", "lab_hangar_roof", -8, -8.6), P("hangar_floor", "lab_hangar_floor", -8, -8.6), P("hangar_marks", "lab_hangar_marks", 0, 0),
            P("hangar_door_post", "lab_hangar_door_post", .72, -6.2, 90, y=UP), P("hangar_door_wall", "lab_hangar_door_wall", -16.2, north, 0, hangs=True),
            # The gallery
            P("hangar_seat_north", "lab_hangar_chair", 1.72, -10.75, -90, y=UP), P("hangar_seat_south", "lab_hangar_chair", 1.72, -8.0, -100, y=UP), P("hangar_racks", "lab_hangar_racks", 3.58, -11.6, -90, y=UP),
            P("hangar_table", "lab_hangar_table", 3.55, -8.9, -90, y=UP), P("hangar_tape", "lab_hangar_tape", 3.55, -9.0, -90, y=UP + .76), P("hangar_binders", "lab_hangar_binders", 3.72, -6.9, -90, y=UP), P("hangar_transit", "lab_hangar_transit", .85, -12.85, 90, y=UP),
            doc("checklist", "checklist", 3.45, -8.45, -90, UP + .765),
            # Along the west wall
            P("hangar_scrap", "lab_hangar_scrap", west + .42, -5.9, 90), P("hangar_chest", "lab_hangar_chest", west + .31, -8.01, 90), P("hangar_workbench", "lab_hangar_workbench", west + .4, -9.6, 90),
            P("hangar_locker_a", "lab_hangar_locker_0", west + .25, -11.1, 90, title="Rourke's locker", **locks), P("hangar_locker_b", "lab_hangar_locker_1", west + .25, -11.55, 90, title="the spare bulbs", **locks),
            P("hangar_tarp", "lab_hangar_tarp", -18.55, -13.5), P("hangar_scale", "lab_hangar_scale", -16.6, -10.6), doc("scrap_log", "scrap_log", west + .5, -5.12, 90, .925),
            # South wall
            P("hangar_flood", "lab_hangar_flood", -14.9, -4.6, 124), P("hangar_board", "lab_hangar_board", -14.2, south, 180), P("hangar_extinguisher", "lab_hangar_extinguisher", -12.85, south, 180), P("hangar_days", "lab_hangar_days", -4.1, south, 180),
            doc("rules", "rules", -13.98, south - .036, 180, 1.62, True), doc("crane_card", "crane_card", -14.42, south - .036, 180, 1.6, True),
            P("hangar_tractor", "lab_hangar_tractor", -2.7, -4.0, -90), P("hangar_trolley", "lab_hangar_trolley", -1.6, -9.4), P("hangar_stand", "lab_hangar_stand", -16.45, -7.0),
            # Under the gallery
            P("hangar_steelwork", "lab_hangar_steelwork", 2.08, -9.5), P("hangar_porch", "lab_hangar_porch", 3.9, -11.1, -90), P("hangar_plot", "lab_hangar_plot", 3.1, -7.25, -90), P("hangar_cartons", "lab_hangar_cartons", 3.05, -14.55, 0),
            doc("plot_note", "plot_note", 3.9 - .012, -5.4, -90, 1.6, True),
        ],
        "lights": [desk_glow("hangar_porch_glow", 3.3, -10.0, 1.9, .5, 3.2), tubes("hangar_under_light", 1.2, -6.9, 2.8, .5, 4), desk_glow("hangar_bench_glow", -19.3, -5.6, 1.6, .35, 2.2)],
        "walls": [],
    }


def view(name, x, y, z, yaw, pitch, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


E = 1.67
VIEWS = [
    view("wide", -1, 2.4, -3.0, 62, 2), view("arrival", -9, E, -1.2, 0, 8), view("west", -11.5, E, -3.2, 78, 0), view("scrap", -17.9, E, -5.6, 90, -18), view("bench", -17.6, E, -9.4, 90, -10), view("tarp", -16.3, E, -11.9, 48, -14), view("scale", -14.6, 1.8, -9.4, 60, -12),
    view("south", -14.6, E, -7.0, 180, 2), view("southeast", -3.6, E, -7.4, 160, 2), view("east", -3.7, E, -7.6, 270, 2), view("porch", -.4, E, -11.2, 270, -4), view("porch_near", 2.1, E, -10.4, 280, -4), view("plot", 1.2, E, -7.2, 270, -14),
    view("gallery", 2.6, UP + E, -13.7, 150, -14), view("gallery_back", 1.5, UP + E, -6.2, 335, -8), view("over", 1.6, UP + E, -9, 78, -20), view("chairs", -2.4, E, -12.6, 200, -12), view("roof", -12, E, -5, 320, 38),
    view("doors", -5, E, -10.5, 20, 4),
    view("up_0", 0, 5, 0, 0, 0, station="Generated/Props/HangarConsole/Field", call=["start_up", 1.0]), view("up_east", -5.5, E, -5.2, 290, 6), view("up_west", -11.5, E, -4.2, 85, 6), view("up_over", 1.0, UP + E, -5.9, 70, -14), view("up_tarp", -16.0, E, -11.6, 48, -4),
    view("crane", -5.2, E, -4, 180, 0, station="Generated/Props/HangarCrane/Station", use=True, call=["restore", {"hook": [-13.6, 3.4, -5.2], "carried": 0, "loads": [[-13.6, 2.4, -5.2], [-18.7, 0, -3.3], [-1.5, 0, -6.3]]}]), view("scrap_use", -17.9, E, -5.6, 90, -18, station="Generated/Props/HangarScrap/Station", use=True, call=["work", 0.5]),
    view("dash", -2.1, 1.55, -4.0, 90, -38), view("tractor", -4.9, 1.5, -5.6, 230, -18), view("tractor_back", -.4, 1.5, -5.2, 60, -18), view("stand", -18.4, E, -4.6, 325, -8), view("stairs", -1.6, E, -9.4, 335, -2), view("loads", -17.2, 1.5, -5.4, 180, -16), view("gallery_edge", -3.2, E, -4.6, 300, 4),
    view("power", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Power", use=True), view("coils", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Coils", use=True),
    view("tuning", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Tuning", use=True), view("field", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Field", use=True, call=["start_up", 1.0]),
]
