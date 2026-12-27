#!/usr/bin/env python3
"""Streets on top of streets: the cut side of the dig on B9, with its layers as the digger's notebook lists them.

  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_strata.py

Draws the face, 5.6 by 2.75 m, as color and height: asphalt, setts in sand, soil, plank ends, black soil, oyster
shells, soil, clay, and rubble of an older wall. The soil is a photograph from Poly Haven (CC0). The larger forms are
in the mesh, and the smaller ones in the picture of its bumps.
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kit  # Brings Blender.
import bpy
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from deep_cornerstone import noise, smooth
from deep_stone import fetched

OUT = kit.ROOT / "art/textures/deep_strata"
WIDE, HIGH = 5.6, 2.75
DOTS = 2048 / WIDE
W, H = 2048, 1024
# From the top: name, thickness, how far it stands out, color.
LAYERS = [("asphalt", .20, .105, (.085, .085, .09)), ("setts", .30, .085, (.20, .17, .13)), ("soil", .28, .06, (.22, .165, .115)), ("planks", .15, .075, (.13, .105, .08)), ("black", .34, .05, (.085, .066, .05)),
          ("shells", .22, .07, (.24, .20, .15)), ("soil", .42, .05, (.19, .14, .10)), ("clay", .24, .07, (.27, .245, .20)), ("rubble", .60, .045, (.10, .08, .063))]


def main():
    y, x = np.mgrid[0:H, 0:W]
    x, y = (x + .5) / DOTS - WIDE / 2, HIGH - (y + .5) / H * HIGH
    n = lambda size, seed, octaves=4, sx=1.0, sy=1.0: noise(np.stack([x.ravel() * sx, y.ravel() * sy], 1), size, seed, octaves).reshape(H, W)
    chance = random.Random(4)
    main_ = fetched("excavated_soil_wall", True)
    soil = np.asarray(Image.open(main_).convert("RGB"), np.float32) / 255
    bumps = np.asarray(Image.open(main_.with_name("height.jpg")).convert("L"), np.float32) / 255
    tile = lambda a: a[((HIGH - y) / 1.6 * a.shape[0]).astype(int) % a.shape[0], ((x + 3) / 1.6 * a.shape[1]).astype(int) % a.shape[1]]
    soil, bumps = tile(soil), tile(bumps)
    soil = soil.mean(2, keepdims=True) * .55 + soil * .45
    soil = soil / soil.mean((0, 1)).mean()
    bumps = bumps - gaussian_filter(bumps, 40)

    color, high = np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.float32)
    top = np.full((H, W), HIGH + .1)
    level = HIGH
    spots = {}
    for i, (name, thick, out, tone) in enumerate(LAYERS):
        level -= thick
        flat = .25 if name in ("asphalt", "setts") else 1
        low = level + (noise(np.stack([x[0], np.full(W, i * 3.0)], 1), .9, 40 + i, 4) * .055 * flat + noise(np.stack([x[0], np.full(W, i * 3.0)], 1), .08, 60 + i, 3) * .012 * flat)[None] if i < len(LAYERS) - 1 else np.full((H, W), -1.0)
        here = (y < top) & (y >= low)
        spots[name + str(i)] = (level, level + thick)
        inward = np.minimum(top - y, y - low)
        body = out + bumps * .05 + .012 * n(.25, 80 + i) - .018 * np.exp(-np.clip(inward, 0, 1) / .012)
        high = np.where(here, body, high)
        color = np.where(here[..., None], np.array(tone) * (soil ** (1.0 if name not in ("asphalt", "clay") else .35)) * (1 + .22 * n(.3, 90 + i))[..., None], color)
        top = low

    def stamp(cx, cy, w, h, turn, rise, tone, round_=2.0, rings=False, base=None):
        """One thing pressed into the face."""
        reach = max(w, h) * .75
        i0, i1 = int((cx - reach + WIDE / 2) * DOTS), int((cx + reach + WIDE / 2) * DOTS) + 1
        k0, k1 = int((HIGH - cy - reach) / HIGH * H), int((HIGH - cy + reach) / HIGH * H) + 1
        i0, i1, k0, k1 = max(i0, 0), min(i1, W), max(k0, 0), min(k1, H)
        if i1 <= i0 or k1 <= k0:
            return
        u, v = x[k0:k1, i0:i1] - cx, y[k0:k1, i0:i1] - cy
        c, s = np.cos(turn), np.sin(turn)
        u, v = (u * c + v * s) / (w / 2), (-u * s + v * c) / (h / 2)
        edge = grain[k0:k1, i0:i1]
        far = (np.abs(u) ** round_ + np.abs(v) ** round_) ** (1 / round_) + edge * .10
        inside = far < 1
        up = (1 - np.clip(far, 0, 1) ** 4) ** .5
        level_ = (base if base is not None else high[k0:k1, i0:i1].mean()) + rise * up + edge * .006
        put = inside & (level_ > high[k0:k1, i0:i1] - .004)
        shade = 1 + .25 * edge + .12 * v
        if rings:
            shade = shade * (.86 + .22 * np.abs(((np.hypot(u * w, (v + rings) * h) / .012 + edge * 1.5) % 1) - .5) * 2)
        part = color[k0:k1, i0:i1]
        part[put] = (np.array(tone)[None, None] * shade[..., None] * (.45 + .55 * np.clip((1 - far) * 6, 0, 1))[..., None])[put]
        high[k0:k1, i0:i1] = np.where(put, level_, high[k0:k1, i0:i1])

    grain = n(.03, 7, 4)
    # Setts, side by side, with sand under them.
    low, up = spots["setts1"]
    at = -WIDE / 2
    while at < WIDE / 2:
        w = chance.uniform(.13, .21)
        tone = np.array((.21, .205, .20)) * chance.uniform(.65, 1.15) * np.array((chance.uniform(.95, 1.08), 1, chance.uniform(.93, 1.05)))
        stamp(at + w / 2, up - .095 + chance.uniform(-.012, .008), w - .012, .175, chance.uniform(-.05, .05), .035, tone, 4.5, base=.085)
        at += w
    for _ in range(170):
        stamp(chance.uniform(-2.8, 2.8), low + chance.uniform(.01, .10), chance.uniform(.02, .055), chance.uniform(.015, .035), chance.uniform(-.6, .6), .012, np.array((.26, .24, .21)) * chance.uniform(.6, 1.2))
    # Planks, cut across.
    low, up = spots["planks3"]
    at = -WIDE / 2
    while at < WIDE / 2:
        w = chance.uniform(.2, .3)
        stamp(at + w / 2, low + .075 + chance.uniform(-.012, .012), w - .014, .125, chance.uniform(-.03, .03), .016, np.array((.22, .15, .09)) * chance.uniform(.6, 1.1), 7, chance.uniform(.8, 2.2), base=.075)
        at += w
    # Oyster shells, thrown down in heaps.
    low, up = spots["shells5"]
    for _ in range(1100):
        w = chance.uniform(.045, .105)
        cy = low + (up - low) * min(1.05, max(-.12, chance.gauss(.5, .30)))
        pale = chance.uniform(.55, 1.05)
        stamp(chance.uniform(-2.85, 2.85), cy, w, w * chance.uniform(.14, .42), chance.gauss(0, .38), chance.uniform(.008, .02), np.array((.50, .475, .43)) * pale * np.array((1, chance.uniform(.95, 1), chance.uniform(.88, 1.02))), 2, base=.055 + chance.uniform(0, .022))
    # Stones here and there, and the top of a wall.
    for _ in range(120):
        w = chance.uniform(.02, .07)
        cy = chance.choice((chance.uniform(1.95, 2.2), chance.uniform(1.5, 1.75), chance.uniform(.9, 1.2), chance.uniform(0, .6)))
        stamp(chance.uniform(-2.8, 2.8), cy, w, w * chance.uniform(.5, .9), chance.uniform(-1, 1), .015, np.array((.24, .22, .19)) * chance.uniform(.6, 1.2))
    for row in range(3):
        at = -1.9 + row * .12
        while at < 1.2 - row * .3:
            w = chance.uniform(.24, .46)
            stamp(at + w / 2, .50 - row * .185 + chance.uniform(-.012, .012), w - .02, .17, chance.uniform(-.04, .04), .05, np.array((.27, .245, .205)) * chance.uniform(.75, 1.1), 4.5, base=.06)
            at += w

    # Ragged at the sides and below the street, where it meets the rock.
    side = np.minimum(np.minimum(x + WIDE / 2, WIDE / 2 - x), HIGH - y) + n(.3, 33, 5) * .07
    fade = smooth(0, .09, side)
    high = high * fade - .03 * (1 - fade)
    hollow = np.clip((gaussian_filter(high, 14) - high) * 22, 0, 1) * .55 + np.clip((gaussian_filter(high, 3) - high) * 60, 0, 1) * .35
    color = color * (1 - hollow)[..., None] * (.55 + .45 * fade)[..., None]
    encoded = np.clip(color, 0, 1) ** (1 / 2.2)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((encoded * 255 + .5).astype(np.uint8)).save(OUT / "color.webp", quality=86, method=6)
    broad = gaussian_filter(high, 9)  # This much is in the mesh.
    fine = gaussian_filter(high, .7) - broad
    right, down = np.gradient(fine, axis=1) * DOTS, np.gradient(fine, axis=0) * H / HIGH
    way = np.stack([-right, down, np.ones_like(right)], 2)
    way /= np.linalg.norm(way, axis=2, keepdims=True)
    Image.fromarray(((way * .5 + .5) * 255 + .5).astype(np.uint8)).save(OUT / "normal.webp", quality=88, method=6)

    kit.start()
    nx, ny = 112, 56
    points, uvs, faces = [], [], []
    for k in range(ny + 1):
        for i in range(nx + 1):
            u, v = i / nx, k / ny
            z = broad[min(H - 1, int((1 - v) * (H - 1))), min(W - 1, int(u * (W - 1)))]
            points.append(kit.game((u - .5) * WIDE, v * HIGH, z - .1))
            uvs.append((u, v))
    for k in range(ny):
        for i in range(nx):
            a = k * (nx + 1) + i
            faces.append((a, a + 1, a + nx + 2, a + nx + 1))
    mesh = bpy.data.meshes.new("Strata")
    mesh.from_pydata(points, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    thing = bpy.data.objects.new("Strata", mesh)
    bpy.context.scene.collection.objects.link(thing)
    kit.modify(thing, "TRIANGULATE")
    kit.modify(thing, "DECIMATE", ratio=.4)
    thing.data.materials.append(bpy.data.materials.new("deep_strata"))
    thing.data.shade_smooth()
    kit.export("art/models/deep_rock/strata.glb", {"Strata": [thing]}, baked=True)


if __name__ == "__main__":
    main()
