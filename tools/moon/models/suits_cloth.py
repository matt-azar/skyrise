#!/usr/bin/env python3
"""Sculpts the moon base's space suit: cloth that has buckled over a body, with its folds, seams and
dust painted into one sheet, and hard parts of metal and rubber on it.

  python3 tools/moon/models/suits_cloth.py [--fresh]

It writes art/models/moon_suit/suit.glb, whose nodes are the parts, and the sheet in
art/textures/moon_suit/. Folds come from Blender's cloth, which takes a few minutes. They are kept in
/tmp/suits/w, and --fresh works them out again. The suit stands on y = 0 and faces +Z. Needs bpy,
scikit-image and fast-simplification.
"""
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parent), str(Path(__file__).resolve().parents[2] / "assets")]
from suits_kit import *
import numpy as np
import fast_simplification
from skimage.measure import marching_cubes
from PIL import Image, ImageFilter
from pier_story_models import ball, bar, bend, chain, cut, smin

KEEP = Path("/tmp/suits/w")
KEEP.mkdir(parents=True, exist_ok=True)
SHEET = 2048
OUT = "art/models/moon_suit/suit.glb"
PICTURES = ROOT / "art/textures/moon_suit"
rng = np.random.default_rng(7)

SHOULDER, ELBOW, WRIST = (0.215, 1.37, -0.01), (0.345, 1.09, 0.02), (0.375, 0.865, 0.135)
HAND = (0.383, 0.76, 0.175)
HIP, KNEE, ANKLE = (0.105, 0.90, 0.0), (0.135, 0.52, 0.035), (0.145, 0.17, -0.005)
HEAD = (0, 1.625, 0.005)


def side(p): return np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)


def speckle(p, scale, seed, octaves=2):
    """Soft noise from 0 to 1, on a grid of random values."""
    out, weight = 0, 0
    for o in range(octaves):
        grid = np.random.default_rng(seed + o).random((32, 32, 32))
        q = p * scale * 2 ** o + 100
        i = np.floor(q).astype(int)
        f = q - i
        f = f * f * (3 - 2 * f)
        v = 0
        for c in range(8):
            d = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
            w = np.prod(np.where(d, f, 1 - f), axis=1)
            v = v + w * grid[tuple(((i + d) % 32).T)]
        out, weight = out + v / 2 ** o, weight + 1 / 2 ** o
    return out / weight


def block(p, at, size, r):
    q = np.abs(p - np.array(at)) - np.array(size) / 2 + r
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def ringed(p, at, way, radius, thick, tall, soft=0.003):
    way = np.array(way, float) / np.linalg.norm(way)
    q = p - np.array(at)
    h = q @ way
    r = np.linalg.norm(q - h[:, None] * way, axis=1)
    a = np.stack([np.abs(r - radius) - thick, np.abs(h) - tall], 1)
    return np.linalg.norm(np.maximum(a, 0), axis=1) + np.minimum(a.max(1), 0) - soft


def march(field, low, high, step):
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    values = np.concatenate([field(part) for part in np.array_split(grid.reshape(-1, 3), 24)])
    p, i, _, _ = marching_cubes(values.reshape(grid.shape[:3]).astype(np.float32), 0.0)
    return p * step + np.array(low), i


def thin(p, i, most):
    if len(i) <= most:
        return p, i
    return fast_simplification.simplify(p.astype(np.float32), i.astype(np.int32), 1 - most / len(i))


def thing_of(name, p, i, finish="moon_canvas #ffffff"):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).tolist(), [], i.tolist())
    made = kit._add(name, mesh, finish)
    made.name = name
    return tidy(made)


def points_of(thing):
    co = np.empty(len(thing.data.vertices) * 3)
    thing.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)


# --- The body under the cloth

def body(p, more=0.0):
    q = side(p)
    d = bar(p, (0, 1.00, -0.005), (0, 1.29, -0.01), 0.172, 0.190, (1.10, 1, 0.80))
    d = smin(d, bar(p, (-0.15, 1.375, -0.015), (0.15, 1.375, -0.015), 0.095, 0.095, (1, 1, 1.05)), 0.07)
    d = smin(d, ball(p, (0, 0.93, -0.01), (0.190, 0.13, 0.155)), 0.06)
    arm = bend([SHOULDER, (0.30, 1.24, 0.0), ELBOW, WRIST], 6)
    d = smin(d, chain(q, arm, np.interp(np.linspace(0, 1, len(arm)), [0, .33, .62, 1], [0.100, 0.090, 0.077, 0.058]), 0.03), 0.04)
    leg = bend([HIP, (0.124, 0.72, 0.022), KNEE, ANKLE], 6)
    d = smin(d, chain(q, leg, np.interp(np.linspace(0, 1, len(leg)), [0, .33, .62, 1], [0.118, 0.110, 0.092, 0.078]), 0.03), 0.045)
    return cut(d, bar(p, (0, 1.43, 0), (0, 1.62, 0), 0.118, 0.13), 0.02) - more


def fold(name, field, low, high, step, grow, pins, seconds=1.7, gap=0.010, stiff=1.6, fall=True):
    """Lets cloth that is too large settle on a body. Gives its points and faces."""
    kept = KEEP / f"{name}.npz"
    if kept.exists() and "--fresh" not in sys.argv:
        read = np.load(kept)
        return read["p"], read["i"]
    start()
    p, i = march(field, low, high, step)
    p, i = thin(p, i, 26000)
    under = thing_of("under", p, i)
    p, i = march(lambda q: field(q) - gap, low, high, step * .72)
    p, i = thin(p, i, 62000)
    cloth = thing_of("cloth", p, i)
    where = points_of(cloth)
    scene = bpy.context.scene
    scene.render.fps = 24
    if not fall:
        scene.gravity = (0, 0, 0)
    under.modifiers.new("Hit", "COLLISION")
    under.collision.thickness_outer = 0.004
    under.collision.cloth_friction = 12
    sim = cloth.modifiers.new("Cloth", "CLOTH")
    s = sim.settings
    s.quality, s.mass, s.air_damping = 7, .18, 3
    s.tension_stiffness = s.compression_stiffness = 14
    s.shear_stiffness, s.bending_stiffness = 6, stiff
    s.shrink_min, s.shrink_max = -grow, 0.0 # Larger than the body, but for where it is held.
    held = cloth.vertex_groups.new(name="Held")
    pin = cloth.vertex_groups.new(name="Pin")
    for k, w in enumerate(np.clip(pins(where), 0, 1)):
        if w > .02:
            held.add([k], float(w), "REPLACE")
        if w > .97:
            pin.add([k], 1.0, "REPLACE")
    s.vertex_group_shrink = "Held"
    s.vertex_group_mass = "Pin"
    sim.collision_settings.distance_min = 0.004
    sim.collision_settings.use_self_collision = False
    sim.point_cache.frame_end = round(seconds * 24)
    for frame in range(1, round(seconds * 24) + 1):
        scene.frame_set(frame)
    seen = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(cloth.evaluated_get(seen))
    cloth.modifiers.clear()
    cloth.data = mesh
    mesh.calc_loop_triangles()
    p = points_of(cloth)
    i = np.array([t.vertices[:] for t in mesh.loop_triangles])
    np.savez(kept, p=p, i=i)
    return p, i


def near(x, at, wide): return np.exp(-((x - at) / wide) ** 2)


def held_suit(p):
    q, y = side(p), p[:, 1]
    is_arm = q[:, 0] > 0.235 + 0.35 * np.clip(1.30 - y, 0, .1)
    w = np.where(y > 1.42, 1.0, 0.0) # The neck
    w = np.maximum(w, np.where(np.linalg.norm(q - np.array(WRIST), axis=1) < 0.072, 1.0, 0.0))
    w = np.maximum(w, np.where((y < 0.20), 1.0, 0.0))
    # Bands that hold it in: over the elbow, the waist, the thigh and below the knee.
    arm = np.linalg.norm(q - np.array([0.29, 1.235, 0.0]), axis=1) < 0.13
    w = np.maximum(w, 0.80 * near(y - (q[:, 0] - .3) * -.45, 1.235, .018) * arm)
    w = np.maximum(w, 0.55 * near(y, 1.02, .022) * ~is_arm)
    w = np.maximum(w, 0.70 * near(y, 0.385, .016))
    w = np.maximum(w, 0.45 * near(y, 0.70, .016) * ~is_arm)
    w = np.maximum(w, 0.55 * np.clip((y - 1.28) / .1, 0, 1) * (p[:, 2] < 0)) # The harness presses on the shoulders.
    return w


def garment(): return fold("garment", body, (-0.52, 0.10, -0.26), (0.52, 1.52, 0.30), 0.0115, 0.115, held_suit)


PACK = ((0, 1.18, -0.292), (0.47, 0.64, 0.235))
TOP = ((0, 1.605, -0.272), (0.45, 0.165, 0.19))


def pack_field(p): return np.minimum(block(p, *PACK, 0.05), block(p, *TOP, 0.035))


def held_pack(p):
    d = np.zeros(len(p))
    for (at, size) in (PACK, TOP): # The seams along its edges
        q = np.abs(p - np.array(at)) - np.array(size) / 2 - .008
        d = np.maximum(d, np.where(np.sort(q, axis=1)[:, 1] > -.030, .75, 0))
    return np.where(p[:, 2] > -0.19, 1.0, d)


def pack(): return fold("pack", pack_field, (-0.28, 0.82, -0.44), (0.28, 1.73, -0.13), 0.0085, 0.05, held_pack, 1.0, 0.008, 3.0)


# --- What isn't loose enough to fold by itself

def crumple(d, p, deep, size, seed): return d - deep * (np.abs(speckle(p, size, seed) - .5) * 2 - .3) - deep * .5 * speckle(p, size * 2.3, seed + 9)


def boots_field(p):
    q = side(p)
    x = ANKLE[0]
    d = bar(q, (x, 0.265, -0.012), (x, 0.11, -0.005), 0.094, 0.079)
    d = smin(d, bar(q, (x, 0.075, -0.045), (x + .004, 0.062, 0.12), 0.066, 0.064, (1, 0.95, 1)), 0.045)
    d = smin(d, ball(q, (x + .004, 0.072, 0.142), (0.069, 0.062, 0.078)), 0.03)
    folds = near(p[:, 1], .15, .06)
    d = d - 0.006 * folds * np.sin(p[:, 1] * 2 * np.pi / .036 + 5 * speckle(p, 9, 3) + p[:, 2] * 9)
    d = crumple(d, p, .005, 17, 21)
    d = np.maximum(d, 0.024 - q[:, 1])
    d = np.maximum(d, q[:, 1] - 0.268 - 0.004 * np.sin(q[:, 2] * 40))
    d = np.maximum(d, -(bar(q, (x, 0.20, -0.012), (x, 0.40, -0.012), 0.080, 0.088)))
    return np.minimum(d, ringed(q, (x, 0.262, -0.012), (0, 1, 0), 0.090, 0.005, 0.008, .004)) # A hem


def gloves_field(p):
    q = side(p)
    wrist, hand = np.array(WRIST), np.array(HAND)
    way = (hand - wrist) / np.linalg.norm(hand - wrist)
    d = bar(q, wrist - way * .058, wrist + way * .030, 0.070, 0.052)
    d = np.maximum(d, -bar(q, wrist - way * .10, wrist - way * .02, 0.066, 0.056))
    d = np.maximum(d, -(q - (wrist - way * .062)) @ way)
    d = np.minimum(d, ringed(q, wrist - way * .056, way, 0.069, .004, .007, .004))
    palm = bar(q, hand - way * .03, hand + way * .022 + np.array([-.004, 0, .004]), 0.048, 0.047, (0.68, 1, 1))
    d = smin(d, palm, .018)
    for k, reach in enumerate((0.082, 0.094, 0.090, 0.072)):
        across = np.array([0.004, .012, .030]) * (1.15 - .77 * k) # Along the knuckles
        root = hand + way * .040 + across + np.array([-.002, 0, 0])
        curl = np.array([-0.55, -.30, .10])
        one = chain(q, [root - way * .02, root + way * reach * .34, root + way * reach * .68 + curl * reach * .20, root + way * reach * .86 + curl * reach * .52], [0.0168, 0.0162, 0.0152, 0.0132], 0.006)
        d = smin(d, one, 0.008)
    thumb = hand + np.array([-.016, .018, .040])
    d = smin(d, chain(q, [thumb, thumb + [-.018, -.026, .026], thumb + [-.030, -.058, .030]], [0.0215, 0.0178, 0.0148], 0.006), 0.012)
    return crumple(d, p, .003, 42, 31) - .0022 * np.sin((q @ way) * 2 * np.pi / .017) * near((q - wrist) @ way, .03, .03)


def helmet_field(p):
    """The outer helmet: a shell in cloth with blinders, open in front for the visors."""
    d = ball(p, HEAD, (0.172, 0.182, 0.182))
    d = smin(d, bar(p, (0, 1.478, -.005), (0, 1.55, -.005), 0.158, 0.160), 0.03)
    d = smin(d, block(p, (0, 1.70, 0.03), (0.28, .13, .25), .06), .03) # Where the eyeshade slides in
    for x in (-1, 1):
        d = smin(d, block(p, (x * .160, 1.632, 0.035), (0.036, .165, .155), .015), .012)
    d = np.maximum(d, 1.482 - p[:, 1])
    d = crumple(d, p, .0035, 14, 5)
    inside = np.minimum(ball(p, HEAD, (0.157, 0.167, 0.168)), bar(p, (0, 1.40, -.005), (0, 1.55, -.005), 0.142, 0.146))
    d = np.maximum(d, -inside)
    face = block(p, (0, 1.622, 0.20), (0.262, .172, .30), .055)
    return np.maximum(d, -face)


# --- The sheet: color, small relief and the folds

WHITE_CLOTH, SAGE_CLOTH, ORANGE_CLOTH, GREY_CLOTH, SILICONE, DUST = (np.array(kit._linear(c)) for c in ("#d8d6cc", "#8a9a8b", "#c8501c", "#8d8f8c", "#5f7065", "#827e76"))


def paint_sheet(at, kind, shut):
    """The color and the height, in meters, of places on the suit. `kind` says which part each belongs to."""
    q, y, z = side(at), at[:, 1], at[:, 2]
    color = np.tile(WHITE_CLOTH, (len(at), 1))
    high = np.zeros(len(at))
    arm = (kind == 0) & (q[:, 0] > 0.225 + 0.35 * np.clip(1.30 - y, 0, .1)) & (y > .8)
    leg = (kind == 0) & (y < 0.88) & ~arm

    def seam(d, on, stitch):
        """Cloth sewn over cloth: a small step, and thread along both sides of it."""
        nonlocal high, color
        high += np.where(on, -.0011 * near(d, 0, .0011) + .0005 * (d > 0) * near(d, .004, .006), 0)
        for off in (.0042, -.0042):
            thread = near(d, off, .0008) * (np.sin(stitch * 2 * np.pi / .0055) > -.25)
            high += np.where(on, .0004 * thread, 0)
            color = np.where((on & (thread > .4))[:, None], color * .84, color)
        color = np.where((on & (np.abs(d) < .0010))[:, None], color * .62, color)

    turn_arm = np.arctan2(z - .02, q[:, 0] - .3)
    band = y + (q[:, 0] - .3) * .45
    for level in (1.235, 1.155, 1.035):
        seam(band - level, arm, turn_arm * .085)
    for level in (0.79, 0.635, 0.425, 0.345):
        seam(y - level, leg, np.arctan2(z, q[:, 0] - .13) * .1)
    for level in (1.03, 0.975):
        seam(y - level, (kind == 0) & ~arm & (y > .9), np.arctan2(z, at[:, 0]) * .18)
    seam(z - .004 - .06 * (y - .5) * (y < .5), leg & (q[:, 0] > .13), y)
    seam(z + .012, arm & (y < 1.3), y)
    front = (kind == 0) & ~arm & (z > 0) & (y > .84)
    seam(at[:, 0] - .036, front & (y < 1.30), y) # The flap over the zipper
    seam(at[:, 0] + .012, front & (y < 1.40), y)
    stripe = arm & (np.abs(band - 1.195) < .024)
    stripe |= leg & (np.abs(y - .385) < .020)
    color[stripe] = ORANGE_CLOTH
    knee = leg & (np.abs(y - .53) < .085) & (z > .02)
    color[knee] = GREY_CLOTH * .5 + WHITE_CLOTH * .5
    elbow = arm & (np.abs(band - 1.095) < .055)
    color[elbow] = GREY_CLOTH * .4 + WHITE_CLOTH * .6
    # Boots: white uppers, a strap and a ribbed instep.
    boot = kind == 1
    strap = boot & (np.abs(y - .118 + .28 * z) < .013)
    color[strap] = GREY_CLOTH
    high += np.where(boot & (np.abs(np.abs(y - .118 + .28 * z) - .013) < .0012), -.0009, 0)
    seam(y - .052, boot, z)
    seam(at[:, 2] - .075, boot & (y > .05), at[:, 0])
    # Gloves: woven steel over the hand, silicone at the fingertips.
    glove = kind == 2
    way = np.array(HAND) - np.array(WRIST)
    way /= np.linalg.norm(way)
    down = (q - np.array(WRIST)) @ way
    color[glove & (down > .040)] = GREY_CLOTH * .95
    tips = glove & (down > .205 - .02 * np.abs(z - .185) / .05)
    tips |= glove & (q[:, 0] < HAND[0] - .036) & (z > HAND[2] + .045) & (down > .135)
    color[tips] = SILICONE
    seam(down - .040, glove, z)
    # The pack: an orange stripe, seams along its edges, a flap for the controls.
    back = kind == 3
    color[back & (np.abs(y - 1.605) < .018) & (z < -.33)] = ORANGE_CLOTH
    for d, s in ((at[:, 0] - .205, y), (at[:, 0] + .205, y), (y - .90, at[:, 0]), (y - 1.455, at[:, 0])):
        seam(d, back & (z < -.38), s)
    flap = np.maximum(np.abs(at[:, 0]) - .12, np.abs(y - 1.27) - .09)
    seam(flap, back & (z < -.36) & (np.abs(flap) < .02), at[:, 0] + y)
    # The helmet's cloth
    hood = kind == 4
    color[hood & (np.abs(at[:, 0]) < .017) & (y > 1.66)] = ORANGE_CLOTH
    seam(np.abs(at[:, 0]) - .058, hood & (y > 1.60), z + y)
    seam(y - 1.515, hood, np.arctan2(z, at[:, 0]) * .16)
    inside = hood & (ball(at, HEAD, (0.166, 0.176, 0.177)) < 0) & (block(at, (0, 1.622, 0.20), (0.275, .185, .30), .055) > .006)
    color[inside] = np.array(kit._linear("#2c3330"))
    # The weave of the cloth, uneven bleaching, shade in the folds, and dust from the ground up.
    weave = np.sin(at[:, 0] * 2 * np.pi / .0032) * np.sin(y * 2 * np.pi / .0032) * np.where(np.abs(z) >= 0, 1, 1)
    high += .00010 * weave
    color *= (.93 + .10 * speckle(at, 9, 40, 3))[:, None]
    dirt = np.clip(1.02 - (y - .02) / .34 + .75 * (speckle(at, 13, 50, 3) - .5), 0, 1) ** 1.3 * .72
    dirt = np.maximum(dirt, .55 * near(y, .52, .10) * (kind == 0) * ~arm * (z > 0) * speckle(at, 17, 60, 3))
    dirt = np.maximum(dirt, .42 * glove * speckle(at, 25, 70, 3))
    dirt = np.maximum(dirt, .5 * np.clip(speckle(at, 7, 80, 3) - .58, 0, 1) * 2)
    dirt = np.clip(dirt + .25 * (1 - shut) * (dirt > .02), 0, .9)[:, None]
    color = color * (1 - dirt) + DUST * dirt
    return color * (.30 + .70 * shut)[:, None], high


def bake(low, highs, kinds):
    """Bakes the folds of `highs` onto `low`, whose UVs are laid already, and writes the sheet."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 3
    made = bpy.data.materials.new("sheet")
    made.use_nodes = True
    low.data.materials.clear()
    low.data.materials.append(made)
    tree = made.node_tree
    link = tree.links.new
    shader = tree.nodes["Principled BSDF"]
    out = tree.nodes["Material Output"]
    glow = tree.nodes.new("ShaderNodeEmission")

    def picture(name, color=False):
        one = bpy.data.images.new(name, SHEET, SHEET, float_buffer=True, alpha=True, is_data=not color)
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = one
        return node

    def run(node, kind, **k):
        for n in tree.nodes:
            n.select = False
        node.select = True
        tree.nodes.active = node
        bpy.ops.object.select_all(action="DESELECT")
        for h in k.pop("over", []):
            h.select_set(True)
            k["use_selected_to_active"] = True
        low.select_set(True)
        bpy.context.view_layer.objects.active = low
        bpy.ops.object.bake(type=kind, margin=6, use_clear=True, **k)
        return np.array(node.image.pixels[:], np.float32).reshape(-1, 4)

    link(glow.outputs[0], out.inputs["Surface"])
    where = tree.nodes.new("ShaderNodeNewGeometry")
    link(where.outputs["Position"], glow.inputs["Color"])
    at = run(picture("at"), "EMIT")
    tag = tree.nodes.new("ShaderNodeAttribute")
    tag.attribute_name = "kind"
    link(tag.outputs["Fac"], glow.inputs["Color"])
    kind = np.round(run(picture("kind"), "EMIT")[:, 0] * 10).astype(int)
    link(shader.outputs[0], out.inputs["Surface"])
    folds = picture("folds")
    run(folds, "NORMAL", over=highs, cage_extrusion=.012, max_ray_distance=.03)
    scene.cycles.samples = 24
    scene.world = scene.world or bpy.data.worlds.new("World")
    scene.world.light_settings.distance = .10
    shut = run(picture("shut"), "AO", over=highs, cage_extrusion=.012, max_ray_distance=.03)[:, 0]
    scene.cycles.samples = 1
    places = np.stack([at[:, 0], at[:, 2], -at[:, 1]], 1)
    color, high = paint_sheet(places, kind, np.clip(shut * 1.15, 0, 1))
    relief = picture("relief")
    data = np.ones((SHEET * SHEET, 4), np.float32)
    data[:, :3] = (high * 100 + .5)[:, None] # 1 is a centimeter.
    relief.image.pixels.foreach_set(data.ravel())
    turned_ = tree.nodes.new("ShaderNodeNormalMap")
    link(folds.outputs[0], turned_.inputs["Color"])
    bump = tree.nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .01
    bump.inputs["Strength"].default_value = 1.0
    link(relief.outputs[0], bump.inputs["Height"])
    link(turned_.outputs[0], bump.inputs["Normal"])
    link(bump.outputs[0], shader.inputs["Normal"])
    normal = run(picture("normal"), "NORMAL")
    PICTURES.mkdir(parents=True, exist_ok=True)

    def save(name, values, size, **k):
        grid = np.clip(values.reshape(SHEET, SHEET, 3)[::-1] * 255 + .5, 0, 255).astype(np.uint8)
        Image.fromarray(grid).resize((size, size), Image.LANCZOS).save(PICTURES / name, **k)
    srgb = np.where(color < .0031308, color * 12.92, 1.055 * np.clip(color, 0, 1) ** (1 / 2.4) - .055)
    save("cloth.jpg", srgb, SHEET, quality=88)
    save("cloth_normal.jpg", normal[:, :3], SHEET, quality=92)


def build():
    parts = []
    for kind, (name, make, most) in enumerate((("garment", garment, 11000), ("boots", None, 2600), ("gloves", None, 4200), ("pack", pack, 2600), ("hood", None, 2800))):
        if make:
            p, i = make()
            parts.append((name, kind, p, i, most))
    start()
    for name, kind, field, low, high, step, most in (
            ("boots", 1, boots_field, (-.25, .0, -.16), (.25, .30, .25), .0048, 2600), ("gloves", 2, gloves_field, (-.47, .56, .02), (.47, .96, .30), .0036, 4600),
            ("hood", 4, helmet_field, (-.22, 1.46, -.21), (.22, 1.84, .24), .0050, 3000)):
        parts.append((name, kind, *march(field, low, high, step), most))
    lows, highs = [], []
    for name, kind, p, i, most in parts:
        high = thing_of(name + "_high", *thin(p, i, 160000))
        if kind in (0, 3):
            modify(high, "SUBSURF", levels=1, render_levels=1)
        highs.append(high)
        low = thing_of(name, *thin(p, i, most))
        tag = low.data.attributes.new("kind", "FLOAT", "POINT")
        tag.data.foreach_set("value", [kind / 10] * len(low.data.vertices))
        low.data.shade_smooth()
        lows.append(low)
    for one in lows:
        one["part"] = one.name
        group = one.data.attributes.new("part", "INT", "FACE")
        group.data.foreach_set("value", [lows.index(one)] * len(one.data.polygons))
    whole = join(lows)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0025, area_weight=.3)
    bpy.ops.object.mode_set(mode="OBJECT")
    bake(whole, highs, None)
    for one in highs:
        bpy.data.objects.remove(one)
    # Apart again: a hood for the helmet, which can stand by itself, and gloves and a pack for the shelves.
    paint(whole, "moon_suit_cloth #ffffff")
    names = {0: "Cloth", 1: "Boots", 2: "Gloves", 3: "Pack", 4: "Hood"}
    order = {"garment": 0, "boots": 1, "gloves": 2, "pack": 3, "hood": 4}
    nodes = {}
    of = [order[p[0]] for p in parts]
    for index, kind in enumerate(of):
        twin = whole.copy()
        twin.data = whole.data.copy()
        bpy.context.collection.objects.link(twin)
        grid = bmesh.new()
        grid.from_mesh(twin.data)
        layer = grid.faces.layers.int["part"]
        bmesh.ops.delete(grid, geom=[f for f in grid.faces if f[layer] != index], context="FACES")
        grid.to_mesh(twin.data)
        grid.free()
        nodes[names[kind]] = [twin]
    bpy.data.objects.remove(whole)
    return nodes


if __name__ == "__main__":
    from suits_hard import hard_parts
    nodes = build()
    for name, things in hard_parts().items():
        nodes.setdefault(name, []).extend(things)
    export(OUT, nodes)
