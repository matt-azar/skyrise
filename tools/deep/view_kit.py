"""What tools/deep/views.py builds and renders its panoramas with: a camera that sees a whole
circle, haze, water, land, and houses and trees by the hundred. Blender's own axes are used:
+x is east, +y is north, +z is up, and 0 is the middle of the chamber at the height of its floor."""
import math
import random
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

CACHE = Path.home() / ".cache/skyrise-tools/deep_views"
EYE = 1.7
WIDE, HIGH = 6144, 1024
REACH = math.radians(165)  # The picture runs this far to either side of south.
LOW, TOP = -.30, .66  # Its lower and upper edge, as height over distance.
NEAR, MIDDLE = 70, 320  # Where one layer ends and the next begins.
LAYERS = ("near", "middle", "far")
dice = random.Random(1609)


# --- Shader arithmetic

class V:
    """A value in a material's nodes, which can be reckoned with like a number."""
    def __init__(self, tree, socket): self.t, self.s = tree, socket

    def _do(self, kind, other=None, third=None, flip=False):
        n = self.t.nodes.new("ShaderNodeMath"); n.operation = kind
        for i, v in enumerate((other, self) if flip else (self, other, third)):
            if v is None: continue
            if isinstance(v, V): self.t.links.new(v.s, n.inputs[i])
            else: n.inputs[i].default_value = v
        return V(self.t, n.outputs[0])

    def __add__(a, b): return a._do("ADD", b)
    __radd__ = __add__
    def __sub__(a, b): return a._do("SUBTRACT", b)
    def __rsub__(a, b): return a._do("SUBTRACT", b, flip=True)
    def __mul__(a, b): return a._do("MULTIPLY", b)
    __rmul__ = __mul__
    def __truediv__(a, b): return a._do("DIVIDE", b)
    def __rtruediv__(a, b): return a._do("DIVIDE", b, flip=True)
    def __gt__(a, b): return a._do("GREATER_THAN", b)
    def __lt__(a, b): return a._do("LESS_THAN", b)
    def __pow__(a, b): return a._do("POWER", b)
    def floor(a): return a._do("FLOOR")
    def fract(a): return a._do("FRACT")
    def abs(a): return a._do("ABSOLUTE")
    def sin(a): return a._do("SINE")
    def exp(a): return a._do("EXPONENT")
    def low(a, b): return a._do("MINIMUM", b)
    def high(a, b): return a._do("MAXIMUM", b)
    def step(a, lo, hi):
        n = a.t.nodes.new("ShaderNodeMapRange"); n.interpolation_type = "SMOOTHSTEP"
        a.t.links.new(a.s, n.inputs[0]); n.inputs[1].default_value = lo; n.inputs[2].default_value = hi
        return V(a.t, n.outputs[0])


class Paint:
    """A material being made."""
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True
        self.t = self.m.node_tree; self.t.nodes.clear()

    def node(self, kind, **settings):
        n = self.t.nodes.new("ShaderNode" + kind)
        for k, v in settings.items(): setattr(n, k, v)
        return n

    def link(self, a, b): self.t.links.new(a.s if isinstance(a, V) else a, b)

    def xyz(self, socket):
        n = self.node("SeparateXYZ"); self.link(socket, n.inputs[0])
        return [V(self.t, o) for o in n.outputs]

    def join(self, x, y, z=0.0):
        n = self.node("CombineXYZ")
        for i, v in enumerate((x, y, z)):
            if isinstance(v, V): self.link(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[0]

    @property
    def place(self): return self.node("NewGeometry").outputs["Position"]

    @property
    def uv(self): return self.xyz(self.node("UVMap").outputs[0])

    @property
    def one(self):
        """A number that is different for every object."""
        return V(self.t, self.node("ObjectInfo").outputs["Random"])

    def noise(self, at, scale, detail=3.0, rough=.55):
        n = self.node("TexNoise"); self.link(at, n.inputs["Vector"])
        n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough
        return V(self.t, n.outputs[0])

    def hash(self, *of):
        n = self.node("TexWhiteNoise", noise_dimensions="3D"); self.link(self.join(*of), n.inputs[0])
        return V(self.t, n.outputs["Value"])

    def mix(self, a, b, by):
        n = self.node("Mix", data_type="RGBA")
        for v, i in ((by, 0), (a, 6), (b, 7)):
            if isinstance(v, V): self.link(v, n.inputs[i])
            elif i == 0: n.inputs[0].default_value = v
            elif isinstance(v, (str, tuple)): n.inputs[i].default_value = (*color(v), 1)
            else: self.link(v, n.inputs[i])
        return n.outputs[2]

    def tint(self, c, hue=.5, full=1.0, bright=1.0):
        n = self.node("HueSaturation"); self.link(c, n.inputs["Color"])
        for k, v in (("Hue", hue), ("Saturation", full), ("Value", bright)):
            if isinstance(v, V): self.link(v, n.inputs[k])
            else: n.inputs[k].default_value = v
        return n.outputs[0]

    def end(self, base, rough=.8, metal=0.0, glow=None, glow_by=1.0, bump=None, bump_by=.3, clear=None, through=None):
        """Finishes it: the surface, then the haze between it and the eye."""
        n = self.node("BsdfPrincipled")
        for name, v in (("Base Color", base), ("Roughness", rough), ("Metallic", metal), ("Emission Color", glow), ("Emission Strength", glow_by if glow is not None else None)):
            if v is None: continue
            if isinstance(v, (str, tuple)): n.inputs[name].default_value = (*color(v), 1)
            elif isinstance(v, (int, float)): n.inputs[name].default_value = v
            else: self.link(v, n.inputs[name])
        if bump is not None:
            b = self.node("Bump"); b.inputs["Strength"].default_value = 1; b.inputs["Distance"].default_value = bump_by
            self.link(bump, b.inputs["Height"]); self.link(b.outputs[0], n.inputs["Normal"])
        out = n.outputs[0]
        if through is not None:  # Light through leaves.
            leaf = self.node("BsdfTranslucent"); self.link(through, leaf.inputs[0])
            m = self.node("MixShader"); m.inputs[0].default_value = .35; self.link(out, m.inputs[1]); self.link(leaf.outputs[0], m.inputs[2]); out = m.outputs[0]
        self.close(out, clear)
        return self.m

    def close(self, shader, clear=None):
        g = self.node("Group"); g.node_tree = haze(); self.link(shader, g.inputs[0]); shader = g.outputs[0]
        if clear is not None:
            m = self.node("MixShader"); self.link(clear, m.inputs[0]); self.link(self.node("BsdfTransparent").outputs[0], m.inputs[1]); self.link(shader, m.inputs[2]); shader = m.outputs[0]
        self.link(shader, self.node("OutputMaterial").inputs[0])


def color(c):
    if not isinstance(c, str): return c
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in (int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)))


AIR = {"clear": 1500, "color": (.5, .55, .6), "sun_color": (1, .7, .4), "sun": (1, 0, .1), "thick": 0.95}


def haze():
    """Things far off fade into the air, warmer toward the sun."""
    g = bpy.data.node_groups.get("Haze")
    if g: return g
    g = bpy.data.node_groups.new("Haze", "ShaderNodeTree")
    g.interface.new_socket("Shader", in_out="INPUT", socket_type="NodeSocketShader"); g.interface.new_socket("Shader", in_out="OUTPUT", socket_type="NodeSocketShader")
    p = Paint.__new__(Paint); p.t = g
    into, out = g.nodes.new("NodeGroupInput"), g.nodes.new("NodeGroupOutput")
    path = p.node("LightPath")
    far = 1 - (V(g, path.outputs["Ray Length"]) * (-1 / AIR["clear"])).exp()
    by = far * V(g, path.outputs["Is Camera Ray"]) * AIR["thick"]
    dot = p.node("VectorMath", operation="DOT_PRODUCT"); p.link(p.node("NewGeometry").outputs["Incoming"], dot.inputs[0])
    s = Vector(AIR["sun"]).normalized(); dot.inputs[1].default_value = (-s.x, -s.y, -s.z)
    toward = V(g, dot.outputs["Value"]).high(0) ** 6
    glow = p.node("Emission"); p.link(p.mix(AIR["color"], AIR["sun_color"], toward), glow.inputs[0])
    m = p.node("MixShader"); p.link(by, m.inputs[0]); g.links.new(into.outputs[0], m.inputs[1]); p.link(glow.outputs[0], m.inputs[2]); g.links.new(m.outputs[0], out.inputs[0])
    return g


# --- The world, the camera and the pictures

def begin(sky, turn, light, air, samples=48, shine=None):
    """`turn` moves the sky's sun around, in degrees. `air` says how the haze looks. `shine` adds to a
    sun that clouds have dimmed: where it stands, how high, how strong and its color."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    KEPT.clear(); AIR.update(air)
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Sky"); scene.world = world; world.use_nodes = True
    t = world.node_tree; t.nodes.clear()
    p = Paint.__new__(Paint); p.t = t
    at = p.node("Mapping"); at.inputs["Rotation"].default_value[2] = math.radians(turn)
    p.link(p.node("TexCoord").outputs["Generated"], at.inputs[0])
    image = p.node("TexEnvironment"); image.image = bpy.data.images.load(str(CACHE / f"ph/hdr/{sky}.hdr")); p.link(at.outputs[0], image.inputs[0])
    out = p.node("Background"); p.link(image.outputs[0], out.inputs[0]); out.inputs[1].default_value = light
    p.link(out.outputs[0], p.node("OutputWorld").inputs[0])
    world.cycles.sampling_method = "MANUAL"; world.cycles.sample_map_resolution = 2048
    if shine:
        l = bpy.data.lights.new("Sun", "SUN"); l.energy, l.color, l.angle = shine[2], shine[3], .012; o = bpy.data.objects.new("Sun", l); scene.collection.objects.link(o)
        a, b = math.radians(shine[0]), math.radians(shine[1]); o.rotation_euler = Vector((-math.cos(a) * math.cos(b), -math.sin(a) * math.cos(b), -math.sin(b))).to_track_quat("-Z", "Y").to_euler()
    eye = bpy.data.cameras.new("Eye"); node = bpy.data.objects.new("Eye", eye); scene.collection.objects.link(node); scene.camera = node
    node.location = (0, 0, EYE); node.rotation_euler = (math.pi / 2, 0, math.pi)  # Looking south.
    eye.type = "PANO"; eye.panorama_type = "CENTRAL_CYLINDRICAL"; eye.clip_end = 30000
    eye.central_cylindrical_range_u_min, eye.central_cylindrical_range_u_max = -REACH, REACH
    eye.central_cylindrical_range_v_min, eye.central_cylindrical_range_v_max = LOW, TOP
    eye.central_cylindrical_radius = 1
    scene.render.engine = "CYCLES"
    c = scene.cycles; c.samples = samples; c.use_denoising = True; c.denoiser = "OPENIMAGEDENOISE"; c.denoising_prefilter = "ACCURATE"
    c.max_bounces = 4; c.diffuse_bounces = 2; c.glossy_bounces = 2; c.transparent_max_bounces = 12; c.sample_clamp_indirect = 4; c.use_adaptive_sampling = True; c.adaptive_threshold = .03
    c.caustics_reflective = c.caustics_refractive = False
    scene.render.threads_mode = "FIXED"; scene.render.threads = 4
    scene.render.image_settings.file_format = "OPEN_EXR"; scene.render.image_settings.color_mode = "RGBA"; scene.render.image_settings.color_depth = "16"
    scene.view_settings.view_transform = "Raw"


def render(name, size=1.0, layers=LAYERS):
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = int(WIDE * size), int(HIGH * size); scene.render.resolution_percentage = 100
    for layer in layers:
        for o in scene.objects:
            if o.type == "MESH": o.visible_camera = o.get("layer", "far") == layer
        scene.render.film_transparent = layer != "far"
        scene.render.filepath = str(CACHE / f"out/{name}_{layer}.exr")
        bpy.ops.render.render(write_still=True)
    if "far" in layers: mask(name, size)


def mask(name, size):
    """Where open water shows, so that the shader can make it glitter."""
    scene = bpy.context.scene
    for m in bpy.data.materials:
        if m.node_tree is None: continue
        t = m.node_tree; out = next((n for n in t.nodes if n.type == "OUTPUT_MATERIAL"), None)
        if out is None: continue
        light = t.nodes.new("ShaderNodeEmission"); light.inputs[0].default_value = (1, 1, 1, 1) if m.name.startswith("water") else (0, 0, 0, 1); t.links.new(light.outputs[0], out.inputs[0])
    for o in scene.objects:
        if o.type == "MESH": o.visible_camera = True
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0
    c = scene.cycles; c.samples = 8; c.use_denoising = False; c.max_bounces = 0
    scene.render.resolution_x, scene.render.resolution_y = int(WIDE * size / 3), int(HIGH * size / 3)
    scene.render.film_transparent = False; scene.render.filepath = str(CACHE / f"out/{name}_water.exr"); bpy.ops.render.render(write_still=True)


GROUNDS = []
def edges(name):
    """Where the ground of the two farther layers begins, as slopes down from the eye. views_grade.py
    carries it on below that, because whoever walks to the side looks under the nearer layer's edge."""
    ways = [math.radians(-90 + 165 * (1 - 2 * (i + .5) / 1536)) for i in range(1536)]
    lines = [[min((1.7 - max(g(r * math.cos(a), r * math.sin(a)) for g in GROUNDS)) / r for r in (deep, deep + 1.0)) for a in ways] for deep in (NEAR - 1.5, MIDDLE - 6)]
    np.save(CACHE / f"out/{name}_edges.npy", np.array(lines, np.float32))


# --- Meshes

class Form:
    """Faces put together into one object. `uv` is in meters, along and up each face."""
    def __init__(self): self.v, self.f, self.u, self.m, self.names = [], [], [], [], []

    def slot(self, name):
        if name not in self.names: self.names.append(name)
        return self.names.index(name)

    def face(self, points, paint, uv=None):
        i = len(self.v); self.v += [tuple(p) for p in points]; self.f.append(tuple(range(i, i + len(points)))); self.m.append(self.slot(paint))
        if uv is None:
            a = Vector(points[0]); along = (Vector(points[1]) - a).normalized(); n = along.cross(Vector(points[-1]) - a); up = n.cross(along).normalized() if n.length > 1e-9 else Vector((0, 0, 1))
            uv = [((Vector(p) - a).dot(along), (Vector(p) - a).dot(up)) for p in points]
        self.u += uv

    def block(self, x0, y0, z0, x1, y1, z1, paint, top=None, sides="nsew", bottom=False):
        """A box whose walls carry on their pattern around the corners."""
        ring = {"s": ((x0, y0), (x1, y0), 0), "e": ((x1, y0), (x1, y1), x1 - x0), "n": ((x1, y1), (x0, y1), x1 - x0 + y1 - y0), "w": ((x0, y1), (x0, y0), 2 * (x1 - x0) + y1 - y0)}
        for k in sides:
            (ax, ay), (bx, by), along = ring[k]; w = math.hypot(bx - ax, by - ay)
            self.face([(ax, ay, z0), (bx, by, z0), (bx, by, z1), (ax, ay, z1)], paint, [(along, z0), (along + w, z0), (along + w, z1), (along, z1)])
        if top is not False: self.face([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], top or paint)
        if bottom: self.face([(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], paint)

    def beam(self, a, b, wide, paint, thick=None):
        """A squared bar from one point to another."""
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); side = d.cross(Vector((0, 0, 1)) if abs(d.z) < .95 else Vector((1, 0, 0))).normalized(); up = side.cross(d)
        s, u = side * wide / 2, up * (thick or wide) / 2
        c = [(-s - u), (s - u), (s + u), (-s + u)]
        for i in range(4): self.face([a + c[i], a + c[(i + 1) % 4], b + c[(i + 1) % 4], b + c[i]], paint)
        self.face([a + v for v in c[::-1]], paint); self.face([b + v for v in c], paint)

    def spun(self, outline, paint, sides=12, at=(0, 0, 0), turn=0.0):
        """An outline of (radius, height), from the bottom up, turned around."""
        for (r0, z0), (r1, z1) in zip(outline, outline[1:]):
            for i in range(sides):
                a, b = (2 * math.pi * k / sides + turn for k in (i, i + 1))
                p = [(r0, a, z0), (r0, b, z0), (r1, b, z1), (r1, a, z1)]
                p = [(at[0] + r * math.cos(t), at[1] + r * math.sin(t), at[2] + z) for r, t, z in p]
                if r1 < 1e-6: p = p[:3]
                elif r0 < 1e-6: p = p[1:]
                self.face(p, paint)

    def tube(self, path, radius, paint, sides=6):
        """A round bar along a path. `radius` may be a list."""
        rings = []
        for i, p in enumerate(path):
            p = Vector(p); d = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
            s = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))).normalized(); u = s.cross(d); r = radius[i] if isinstance(radius, (list, tuple)) else radius
            rings.append([p + (s * math.cos(2 * math.pi * k / sides) + u * math.sin(2 * math.pi * k / sides)) * r for k in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides): self.face([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]], paint)

    def made(self, name, smooth=False):
        mesh = bpy.data.meshes.new(name); mesh.from_pydata(self.v, [], self.f)
        for n in self.names: mesh.materials.append(paint(n))
        mesh.polygons.foreach_set("material_index", self.m); mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for p in self.u for c in p])
        if smooth: mesh.polygons.foreach_set("use_smooth", [True] * len(self.f))
        mesh.update(); return mesh


PAINTS, KEPT = {}, {}


def paint(name):
    """A material by name. "#rrggbb r0.5" is plain paint."""
    if name in KEPT: return KEPT[name]
    if name.startswith("#"):
        w = name.split(); p = Paint(name); v = {x[0]: float(x[1:]) for x in w[1:]}
        made = p.end(w[0], v.get("r", .8), v.get("m", 0), w[0] if "g" in v else None, v.get("g", 1))
    elif ":" in name: made = PAINTS[name.split(":")[0]](Paint(name), *name.split(":")[1:])
    else: made = PAINTS[name](Paint(name))
    KEPT[name] = made; return made


def layer_of(x, y):
    d = math.hypot(x, y); return "near" if d < NEAR else "middle" if d < MIDDLE else "far"


def stand(mesh, x, y, z, turn=0.0, size=1.0, layer=None, tilt=(0, 0)):
    o = bpy.data.objects.new(mesh.name, mesh); bpy.context.scene.collection.objects.link(o)
    o.location = (x, y, z); o.rotation_euler = (*(math.radians(v) for v in tilt), math.radians(turn)); o.scale = (size,) * 3 if isinstance(size, (int, float)) else size
    o["layer"] = layer or layer_of(x, y); return o


# --- Models from Poly Haven, all CC0

def model(file, name, bright=1.0, full=1.0, hue=.5, vary=.0):
    """One object of a downloaded model as a mesh, with its materials made ready for the haze."""
    with bpy.data.libraries.load(str(CACHE / f"ph/blend/{file}/{file}.blend"), link=False) as (_, to): to.objects = [name]
    o = to.objects[0]; mesh = o.data; mesh.name = name
    for i, m in enumerate(mesh.materials):
        key = f"{m.name}:{bright}:{full}:{hue}"
        if key not in KEPT:
            find = lambda *w: next((n.image for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and any(x in n.image.name.lower() for x in w)), None)
            p = Paint(key); look = find("diff", "col"); over = find("alpha", "opac", "mask")
            image = p.node("TexImage", image=look); c = image.outputs[0]
            c = p.tint(c, p.one * vary + hue - vary / 2 if vary else hue, full, bright)
            clear = None
            if over: clear = p.node("TexImage", image=over).outputs[0]
            leafy = "lea" in m.name or "twig" in m.name or "grass" in m.name
            KEPT[key] = p.end(c, .75, clear=clear, through=c if leafy else None)
        mesh.materials[i] = KEPT[key]
    bpy.data.objects.remove(o); return mesh


# --- Land and water

def height(x, y, size, seed=0.0): return noise.noise(Vector((x / size, y / size, seed)))


def ring(name, r0, r1, step, high, what, layer, sides=360, sector=(0, 360)):
    """A ring of land or water around the middle. `high(x, y)` gives its height."""
    rows = [r0]
    while rows[-1] < r1: rows.append(min(rows[-1] * (1 + step), r1))
    n = sides; span = math.radians(sector[1] - sector[0]); start = math.radians(sector[0])
    v = []
    for r in rows:
        for i in range(n + 1):
            a = start + span * i / n; x, y = r * math.cos(a), r * math.sin(a); v.append((x, y, high(x, y)))
    f = [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for j in range(len(rows) - 1) for i in range(n)]
    mesh = bpy.data.meshes.new(name); mesh.from_pydata(v, [], f); mesh.materials.append(paint(what))
    mesh.polygons.foreach_set("use_smooth", [True] * len(f)); mesh.update()
    return stand(mesh, 0, 0, 0, layer=layer)


def rings(name, high, what, r0=8.0, r1=9000, step=.012, sides=720):
    """The same ground for all three layers."""
    GROUNDS.append(high)
    ring(name + "_near", r0, NEAR, step, high, what, "near", sides)
    ring(name + "_middle", NEAR, MIDDLE, step, high, what, "middle", sides)
    ring(name + "_far", MIDDLE, r1, step * 1.6, high, what, "far", sides)
    # Only seen, these lap over the edges, so that no gap shows between the layers.
    for r, wide, inner, outer in ((NEAR, 1.5, "near", "middle"), (MIDDLE, 6, "middle", "far")):
        for a, b, layer in ((r - .02, r + wide, inner), (r - wide, r + .02, outer)):
            o = ring(name + "_lap", a, b, .01, lambda x, y: high(x, y) + .012, what, layer, sides)
            o.visible_diffuse = o.visible_glossy = o.visible_shadow = o.visible_transmission = False
