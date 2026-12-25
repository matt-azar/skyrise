#!/usr/bin/env python3
"""What the store sells, each standing on its origin and facing +Z. Run with Blender's Python: [DIR to draw into] [names]."""
from parts import *

SHEET = 1024
PLAIN = ["orange", "yellow", "red", "teal", "tin", "cream", "wine", "paper"] # The row of plain colors on the sheet.


def spot(x, y):
    """A place on the sheet of tools/reststop/labels.py, in dots from its upper left."""
    return x / SHEET, 1 - y / SHEET


def printed(thing, place):
    """Lays the sheet on a thing: `place(at, normal)` gives a place on it in dots, from game places."""
    paint(thing, "reststop_goods")
    mesh = thing.data
    layer = mesh.uv_layers.get("UVMap") or mesh.uv_layers.new(name="UVMap")
    mesh.uv_layers.active = layer
    spin = thing.matrix_world.to_3x3()
    for face in mesh.polygons:
        n = spin @ face.normal
        n = Vector((n.x, n.z, -n.y))
        for i in face.loop_indices:
            at = thing.matrix_world @ mesh.vertices[mesh.loops[i].vertex_index].co
            layer.data[i].uv = spot(*place(Vector((at.x, at.z, -at.y)), n))
    return thing


def plain(color):
    x = 512 + PLAIN.index(color) * 64 + 32
    return lambda at, n: (x, 800)


def can(row):
    """The label runs once round, with its name in front and behind."""
    sides = 16
    wall = [(.0285, .0035), (.0322, .010), (.0325, .014), (.0325, .106), (.0315, .1095), (.0275, .1155)]
    points, faces = [], []
    for radius, y in wall: # One seam, so the sheet doesn't run backward over it.
        points += [(radius * math.sin(math.tau * k / sides), y, radius * math.cos(math.tau * k / sides)) for k in range(sides + 1)]
    m = sides + 1
    faces = [(i * m + k, i * m + k + 1, (i + 1) * m + k + 1, (i + 1) * m + k) for i in range(len(wall) - 1) for k in range(sides)]
    body = solid(points, faces, "reststop_goods", close=False)
    layer = body.data.uv_layers.get("UVMap") or body.data.uv_layers.new(name="UVMap")
    for loop in body.data.loops:
        i, k = divmod(loop.vertex_index, m)
        y = max(0, min(1, (wall[i][1] - .008) / .100))
        layer.data[loop.index].uv = spot((k / sides * 512 + 128) if k <= sides * .75 else (k / sides * 512 + 128), row * 256 + 2 + (1 - y) * 252)
    # The label starts a quarter turn round, so shift it back onto the strip.
    for face in body.data.polygons:
        if min(layer.data[i].uv.x for i in face.loop_indices) >= .4999:
            for i in face.loop_indices:
                layer.data[i].uv.x -= .5
    tin = "#c3c9ca r0.35 m0.8"
    ends = [lathe([(0, .008), (.020, .006), (.0245, .0), (.0265, .0), (.0288, .004)], tin, sides=sides)]
    ends += [lathe([(.0274, .1155), (.0282, .1185), (.0275, .1205), (.0262, .1200), (.0250, .1160), (0, .1165)], tin, sides=sides)]
    ends += [box((.010, .0012, .020), (0, .1172, .002), tin), box((.0055, .0016, .0055), (0, .1168, -.001), "#8b9394 r0.35 m0.8")]
    return {"Can": [body] + ends}


def pillow(wide, high, deep, x0, seed):
    """A filled bag with pressed ends."""
    nx, ny = 9, 12
    points, faces, front = [], [], []
    for q in (1, -1):
        for j in range(ny + 1):
            v = j / ny
            for i in range(nx + 1):
                u = i / nx
                a, b = 2 * u - 1, 2 * v - 1
                full = max(0, 1 - abs(a) ** 2.4) ** .75 * max(0, 1 - (abs(b) / .90) ** 2.6) ** .8 if abs(b) < .90 else 0
                pinch = 1 - .045 * (1 - b * b)
                bump = 1 + .30 * noise.noise(Vector((a * 1.9, b * 2.3, seed + q * 4))) + .16 * noise.noise(Vector((a * 6, b * 3, seed + q)))
                points.append((a * wide / 2 * pinch, v * high, q * (deep / 2 * 1.12 * full * bump + .0006)))
    m = nx + 1
    half = (ny + 1) * m
    for s in (0, 1):
        faces += [(s * half + j * m + i, s * half + j * m + i + 1, s * half + (j + 1) * m + i + 1, s * half + (j + 1) * m + i) for j in range(ny) for i in range(nx)]
    # Behind it shows the same picture. The bag stands on its lower seam, leaning on nothing.
    return printed(solid(points, faces, "reststop_goods", smooth=180, close=False), lambda at, n: (x0 + 3 + (at.x / wide + .5) * 250, 2 + (1 - at.y / high) * 316))


def chips():
    return {"Bag": [pillow(.135, .185, .062, 512, 1)]}


def nuts():
    return {"Bag": [pillow(.105, .150, .044, 768, 7)]}


def pie():
    """A small carton with a tucked lid."""
    w, h, d = .125, .105, .036
    front = lambda at, n: (512 + (at.x / w + .5) * 384 if n.z > 0 else 896 - (at.x / w + .5) * 384, 320 + (1 - at.y / h) * 320) if abs(n.z) > .7 else (672, 800)
    out = [printed(box((w, h, d), (0, 0, 0), "#ffffff", r=.0016, steps=1), front)]
    out += [printed(box((w - .004, .0008, .012), (0, h - .0002, d / 2 - .008), "#ffffff"), plain("paper")), printed(box((.020, .0009, .0125), (0, h, d / 2 - .0075), "#ffffff"), plain("red"))]
    return {"Box": out}


def gum():
    """Five sticks in a sleeve, with the foil showing at the end."""
    w, h, d = .074, .020, .0125
    sleeve = box((w, h, d), (-.002, 0, 0), "#ffffff", r=.0018, steps=1)
    out = [printed(sleeve, lambda at, n: (512 + ((at.x + .002) / w + .5) * 384 if n.z > 0 else 896 - ((at.x + .002) / w + .5) * 384, 641 + (1 - at.y / h) * 110) if abs(n.z) > .5 else (736, 800))]
    out += [printed(box((.0035, h - .003, d - .002), (w / 2 - .001, .0015, 0), "#ffffff", r=.0008, steps=1), plain("tin"))]
    return {"Pack": out}


def dog():
    """A hot dog in its bun, lying along z."""
    n = 12
    bread = "#d29a52 r0.55"
    out = []
    for q in (-1, 1): # Two halves, joined below.
        path = [(q * .0135, .0225 + .001 * math.sin(i), -.076 + .152 * i / n) for i in range(n + 1)]
        full = [.0205 * max(.12, 1 - abs(2 * i / n - 1) ** 5) ** .5 * (1 + .03 * math.sin(i * 1.7 + q)) for i in range(n + 1)]
        half = limb(path, full, bread, sides=12, flat=.78)
        out += [tint(half, lambda at, c: c * (1.35 if at.x * q < .008 and at.y > .012 else 1.0 - .28 * max(0, min(1, (at.y - .018) / .02))))]
    path = [(.0015 * math.sin(i * .5), .0375 + .004 * (2 * i / 12 - 1) ** 2, -.088 + .176 * i / 12) for i in range(13)]
    meat = limb(path, [.0132 * max(.05, 1 - abs(2 * i / 12 - 1) ** 9) ** .5 for i in range(13)], "#98412a r0.35 m0.2", sides=12)
    out += [tint(meat, lambda at, c: c * (.72 if noise.noise(at * 60) > .18 and at.y > .04 else 1.05))]
    out += [tube([(.0050 * math.sin(i * 1.55), .0508 - .0016 * abs(math.sin(i * 1.55)) + .003 * (2 * i / 16 - 1) ** 2, -.064 + .128 * i / 16) for i in range(17)], .0030, "#d99a14 r0.35 m0.2", sides=6, smooth=2)]
    return {"Dog": out}


def sausage():
    """As it lies on the rollers: along x, around its middle."""
    path = [(-.092 + .184 * i / 14, .0016 * math.sin(i / 14 * math.pi), 0) for i in range(15)]
    meat = limb(path, [.0143 * max(.05, 1 - abs(2 * i / 14 - 1) ** 9) ** .5 for i in range(15)], "#9a4429 r0.35 m0.2", sides=14)
    def grill(at, c):
        return c * (.62 if abs((at.x * 26) % 1 - .5) < .16 and at.y > .003 else 1.0) * (1 + .18 * noise.noise(at * 45))
    return {"Sausage": [tint(meat, grill)]}


VIEWS = {n: [((.16, .16, .26), (0, .06, 0), 45)] for n in ("can_dusk", "can_aqua", "can_marker", "can_plain", "chips", "nuts", "pie", "gum", "dog", "sausage")}

if __name__ == "__main__":
    make = {f"can_{n}": ((lambda row: lambda: can(row))(i), False) for i, n in enumerate(("dusk", "aqua", "marker", "plain"))}
    make |= {n: (globals()[n], False) for n in ("chips", "nuts", "pie", "gum", "dog", "sausage")}
    if len(sys.argv) > 1 and "/" in sys.argv[1]: # Show the sheet itself in pictures.
        plain_material = kit.material
        def with_sheet(name):
            made, color = plain_material(name)
            if name == "reststop_goods" and not made.use_nodes or name == "reststop_goods" and "Sheet" not in made.node_tree.nodes:
                made.use_nodes = True
                image = made.node_tree.nodes.new("ShaderNodeTexImage")
                image.name = "Sheet"
                image.image = bpy.data.images.load(str(ROOT / "art/textures/reststop/goods.png"))
                made.node_tree.links.new(image.outputs[0], made.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
            return made, color
        kit.material = with_sheet
    run(make, VIEWS)
