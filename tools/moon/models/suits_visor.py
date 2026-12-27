#!/usr/bin/env python3
"""What the wearer of the suit sees of the helmet: the edge of the visor, its seal and the padding, with the middle left clear.

  python3 tools/moon/models/suits_visor.py

It writes art/textures/moon_suit/visor.webp, which suits_helmet.gd stretches over the view.
"""
from suits_kit import *
from kit import start
import os
from PIL import Image, ImageFilter

WIDE, HIGH = 1920, 1080
A, B = 9.6, 5.4 # Half the view, in the model's units


def around(k, n=192):
    """The opening, `k` times its size: between an oval and a box."""
    out = []
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        reach = (abs(c) ** 3.2 + abs(s) ** 3.2) ** (-1 / 3.2)
        out.append((c * reach * A * k, s * reach * B * k))
    return out


def band(profile_, finish):
    """Strips round the opening. Each pair is how far out and how near the eye."""
    rows = [[(x + (x / A) * off, z, -y - (y / B) * off) for x, y in around(1.0)] for off, z in profile_]
    n = len(rows[0])
    # `solid` takes the game's coordinates. Here z is toward the eye.
    points = [p for row in rows for p in row]
    thing = solid(points, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rows) - 1) for i in range(n)], finish, close=False)
    for face in thing.data.polygons:
        face.use_smooth = True
    return thing


def build():
    turn_ = lambda r, x, z, a, b, n=10: [(x + r * math.cos(math.radians(a + (b - a) * k / n)), z + r * math.sin(math.radians(a + (b - a) * k / n))) for k in range(n + 1)]
    out = [band(turn_(.10, .06, .0, 200, 20), "#141716 r0.55")]
    out += [band([(.12, -.02), (.15, .10), (.18, .13), (.40, .16), (.43, .14), (.45, .02)], "#b9bebd r0.32 m0.9")]
    out += [band(turn_(.075, .50, .06, 190, -10), "#1b1f1e r0.6")]
    # Padding, in quilted cloth
    cloth = band([(.52 + .16 * k, .02 + .62 * math.sin(min(1, k / 14) * math.pi / 2) + (.10 * abs(math.sin(math.pi * k / 7))) + k * .02) for k in range(29)], "#8d8c82 r0.95")
    def quilt_(p):
        a = math.atan2(p.y / B, p.x / A)
        p.z += -.10 * math.exp(-((math.sin(a * 14)) / .10) ** 2) + .05 * noise.noise(p * 1.4)
        return p
    for v in cloth.data.vertices:
        v.co = quilt_(v.co.copy())
    out.append(cloth)
    for i in range(28): # Screws in the metal band
        a = math.tau * (i + .5) / 28
        c, s = math.cos(a), math.sin(a)
        reach = (abs(c) ** 3.2 + abs(s) ** 3.2) ** (-1 / 3.2)
        x, y = c * reach * A, s * reach * B
        out.append(lathe([(0, .03), (.045, .025), (.055, 0)], "#8b9194 r0.35 m0.9", sides=14))
        out[-1].matrix_world = Matrix.Translation((x + x / A * .29, y + y / B * .29, .145)) # Toward the eye
    return out


if __name__ == "__main__":
    start()
    build()
    for one in bpy.data.materials: # The colors are in the points.
        one.use_nodes = True
        color = one.node_tree.nodes.new("ShaderNodeVertexColor")
        color.layer_name = "Color"
        one.node_tree.links.new(color.outputs[0], one.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    scene = bpy.context.scene
    camera = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2 * A * .985
    camera.location = (0, 0, 20)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for place, power, size in (((-3, 9, 7), 560, 5), ((6, 7, 5), 220, 3), ((0, -6, 6), 90, 5), ((0, 0, -4), 500, 9)):
        light = bpy.data.objects.new("light", bpy.data.lights.new("light", "AREA"))
        light.data.energy, light.data.size = power, size
        light.location = place
        light.rotation_euler = (Vector((0, 0, 0)) - Vector(place)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(light)
    world = bpy.data.worlds.new("dim")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.05, .055, .06, 1)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = "CPU", 40, False
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = WIDE, HIGH
    scene.render.filepath = "/tmp/suits/visor.png"
    scene.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)
    picture = Image.open("/tmp/suits/visor.png").convert("RGBA").filter(ImageFilter.GaussianBlur(1.6)) # It is too near to be sharp.
    # A little shade on the glass beside the seal
    alpha = picture.getchannel("A")
    near_ = alpha.filter(ImageFilter.GaussianBlur(34)).point(lambda v: int(v * .42))
    shade_ = Image.merge("RGBA", [Image.new("L", picture.size, 0)] * 3 + [near_])
    done = Image.alpha_composite(shade_, picture)
    out = kit.ROOT / "art/textures/moon_suit/visor.webp" if hasattr(kit, "ROOT") else Path(__file__).resolve().parents[3] / "art/textures/moon_suit/visor.webp"
    done.save(out, quality=86, method=6)
    print(out, os.path.getsize(out))
