#!/usr/bin/env python3
"""Paints the two oil paintings in Brandt's office: the founder, and a golf hole.

Each scene is first worked out as plain light and color, then laid on in brush strokes from
broad to fine. The height of the paint becomes a normal map. Needs numpy, scipy and pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = Path(__file__).resolve().parents[2] / "art/textures/office80_brandt"
dice = np.random.default_rng(26)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cloud(h, w, size, seed):
    d = np.random.default_rng(seed)
    out = np.zeros((h, w))
    for k in range(4):
        out += gaussian_filter(d.normal(0, 1, (h, w)), size / 2 ** k) * size / 2 ** k / 2 ** k
    return out / (np.abs(out).max() + 1e-9)


def color(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)])


# The founder: a few solids, seen by a small ray marcher.

def ball(p, c, r):
    """Roughly the distance to an ellipsoid."""
    r = np.array(r, float)
    q = p - np.array(c, float)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def rod(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * (b - a)), axis=-1) - (ra + (rb - ra) * t)


def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def cut(a, b, k):
    return -join(-a, b, k)


def turned(p, yaw, tilt=0.0):
    c, s = np.cos(yaw), np.sin(yaw)
    x, z = p[..., 0] * c - p[..., 2] * s, p[..., 0] * s + p[..., 2] * c
    ct, st = np.cos(tilt), np.sin(tilt)
    return np.stack([x * ct - p[..., 1] * st, x * st + p[..., 1] * ct, z], -1)


def founder(p):
    """Distances to each material: skin, hair, white linen, coat, waistcoat, eyes, gold, chair."""
    h = turned(p - np.array([0, 0, 0]), -.38, .02)
    both = np.stack([np.abs(h[..., 0]), h[..., 1], h[..., 2]], -1)
    skin = ball(h, (0, .06, -.02), (.80, 1.02, .92))
    skin = join(skin, ball(h, (0, -.52, .16), (.58, .56, .62)), .28)     # jaw
    skin = join(skin, ball(h, (0, -.86, .52), (.24, .16, .2)), .16)      # chin
    skin = join(skin, ball(both, (.40, -.2, .56), (.24, .19, .2)), .16)  # cheeks
    skin = join(skin, rod(both, (.12, .27, .84), (.5, .24, .66), .085, .07), .1)  # brow
    skin = cut(skin, ball(both, (.31, .08, .93), (.2, .135, .17)), .1)   # sockets
    skin = join(skin, rod(h, (0, .2, .86), (0, -.16, 1.12), .062, .1), .1)  # nose
    skin = join(skin, ball(both, (.095, -.19, 1.0), (.075, .065, .1)), .05)
    skin = join(skin, ball(both, (.31, .172, .815), (.19, .07, .1)), .03)  # lids
    skin = join(skin, ball(both, (.31, -.035, .80), (.18, .062, .09)), .03)
    skin = join(skin, ball(both, (.83, -.02, -.02), (.07, .23, .15)), .05)  # ears
    skin = join(skin, ball(h, (0, -.60, .80), (.2, .05, .1)), .05)  # lip
    skin = join(skin, rod(p, (0, -.6, -.12), (0, -1.4, -.2), .44, .5), .12)
    eyes = ball(both, (.31, .075, .74), (.125, .125, .125))
    ripple = .011 * np.sin(np.abs(h[..., 0]) * 34 + h[..., 1] * 9 + 2 * np.sin(h[..., 1] * 6)) + .006 * np.sin(h[..., 2] * 40 + h[..., 1] * 12)
    hair = ball(h, (0, .27, -.2), (.88, .98, .9)) + ripple
    hair = np.maximum(hair, (h[..., 2] - .12 - .55 * np.maximum(.75 - h[..., 1], 0) * 0 - .16 * h[..., 1]))
    hair = np.maximum(hair, -.12 - h[..., 1])
    side = join(rod(both, (.77, .2, .16), (.66, -.62, .34), .11, .17), rod(both, (.66, -.6, .36), (.46, -.74, .62), .16, .1), .1) + ripple
    lip = rod(both, (.05, -.41, 1.0), (.43, -.60, .74), .10, .05) + ripple
    brows = rod(both, (.15, .315, .93), (.5, .30, .73), .04, .028) + ripple * .5
    hair = np.minimum(np.minimum(hair, side), np.minimum(lip, brows))
    body = turned(p, -.2)
    wide = np.stack([np.abs(body[..., 0]), body[..., 1], body[..., 2]], -1)
    trunk = join(ball(body, (0, -2.75, -.3), (1.5, 1.35, .86)), rod(wide, (.55, -1.62, -.3), (1.42, -2.02, -.34), .3, .42), .3)
    trunk = join(trunk, rod(wide, (1.5, -2.1, -.3), (1.86, -3.6, .0), .42, .4), .2)
    front = np.abs(body[..., 0]) - .10 - .42 * np.clip((body[..., 1] + 3.4) / 1.9, 0, 1)
    linen = np.minimum(rod(p, (0, -1.05, -.14), (0, -1.38, -.12), .57, .6), np.maximum(trunk - .015, front + .06))
    linen = np.maximum(linen, p[..., 1] + .98 + .16 * np.clip(p[..., 2], 0, 1))
    vest = np.maximum(trunk - .035, np.maximum(front, body[..., 1] + 1.95 - .6 * np.abs(body[..., 0])))
    coat = np.maximum(trunk - .06, -front + .02)
    lapel = np.maximum(trunk - .11, np.maximum(-front - .0, front - .3))
    coat = np.minimum(coat, np.maximum(lapel, body[..., 1] + 1.45))
    tie = join(ball(body, (0, -1.5, .5), (.17, .13, .14)), ball(wide, (.25, -1.5, .47), (.2, .15, .09)), .04)
    gold = np.minimum(ball(body, (.05, -1.5, .66), (.045, .045, .045)), np.minimum(np.minimum(rod(body, (-.42, -2.62, .70), (-.22, -2.8, .74), .016, .016), rod(body, (-.22, -2.8, .74), (.12, -2.84, .75), .016, .016)), rod(body, (.12, -2.84, .75), (.4, -2.66, .72), .016, .016)))
    chair = ball(p, (.05, -2.3, -1.5), (1.75, 2.0, .3))
    return np.stack([skin, hair, linen, coat, vest, eyes, gold, chair, tie], -1)


def portrait(h, w):
    y, x = np.mgrid[0:h, 0:w]
    u, v = (x + .5) / w - .5, .5 - (y + .5) / h
    look = np.stack([u * .44, v * .44 * h / w, -np.ones_like(u)], -1)
    look /= np.linalg.norm(look, axis=-1, keepdims=True)
    eye = np.array([.05, -.72, 9.4])
    far = np.full(u.shape, 7.0)
    for _ in range(70):
        far += np.clip(founder(eye + look * far[..., None]).min(-1), -.1, .5) * .8
        far = np.minimum(far, 20)
    p = eye + look * far[..., None]
    d = founder(p)
    kind = d.argmin(-1)
    there = d.min(-1) < .03
    normal = np.zeros(p.shape)
    for axis in range(3):
        step = np.zeros(3)
        step[axis] = .012
        normal[..., axis] = founder(p + step).min(-1) - founder(p - step).min(-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True) + 1e-9
    key = np.array([-.62, .52, .62])
    key /= np.linalg.norm(key)
    shade = np.ones(u.shape)
    way = p + normal * .04
    walk = np.full(u.shape, .05)
    for _ in range(22):
        near = founder(way + key * walk[..., None]).min(-1)
        shade = np.minimum(shade, np.clip(.5 + 7 * near / walk, 0, 1))
        walk += np.clip(near, .04, .3)
    hollow = np.clip(founder(p + normal * .16).min(-1) / .16, 0, 1)
    lit = np.clip(normal @ key, 0, 1) * smooth(0, 1, shade)
    fill = np.clip(normal @ np.array([.8, .1, .55]), 0, 1)
    rim = np.clip(normal @ np.array([.93, .25, -.25]), 0, 1) ** 2
    paints = np.array([color(c) for c in ("#d79a72", "#cfc6b4", "#e6dcc4", "#2b2622", "#5a4630", "#e4d9c6", "#e0b050", "#6a2a1e", "#1c1a1d")])
    base = paints[kind]
    q = turned(p, -.38, .02)
    blush = np.exp(-(((np.abs(q[..., 0]) - .42) / .2) ** 2 + ((q[..., 1] + .2) / .16) ** 2)) + .9 * np.exp(-((q[..., 0] / .13) ** 2 + ((q[..., 1] + .16) / .12) ** 2)) * (q[..., 2] > .8)
    skin = kind == 0
    base = np.where(skin[..., None], base * (1 - blush[..., None] * np.array([.02, .24, .26])), base)
    mouth = np.exp(-((q[..., 0] / .2) ** 2 + ((q[..., 1] + .615) / .035) ** 2)) * skin * (q[..., 2] > .5)
    base = base * (1 - mouth[..., None] * np.array([.25, .5, .5]))
    # Eyes: gray-blue iris, pupil, and a point of light. They look at whoever is looking.
    for side in (-1, 1):
        cx, cy = side * .31, .075
        r = np.hypot(q[..., 0] - cx - .03, q[..., 1] - cy + .005)
        on = kind == 5
        on &= np.sign(q[..., 0]) == side
        base = np.where((on & (r < .07))[..., None], color("#5c6f78"), base)
        base = np.where((on & (r < .034))[..., None], color("#15110f"), base)
    out = base * (lit[..., None] * np.array([1.22, 1.06, .84]) + (.10 + .16 * fill * hollow)[..., None] * np.array([.72, .74, .84]) + rim[..., None] * .10) * (.45 + .55 * hollow[..., None])
    half = key + np.array([0, 0, 1])
    half /= np.linalg.norm(half)
    shine = np.clip(normal @ half, 0, 1)
    out += (np.where(kind == 6, 1.2, np.where(kind == 5, .9, np.where(skin, .10, .03))) * shine ** np.where(kind == 5, 120, np.where(kind == 6, 20, 18)) * shade)[..., None]
    # Behind him: a dark curtain, and a window with the city at dusk.
    back = np.ones(p.shape) * color("#2a1f16") * (1.1 - .8 * np.hypot(u + .1, v - .1))[..., None]
    folds = .5 + .5 * np.sin(u * 95 + 3 * np.sin(v * 3 + u * 9))
    curtain = color("#5b2318") * (.25 + .65 * folds[..., None]) * (.75 - .5 * v[..., None] * 0)
    back = np.where((u < -.2)[..., None] & True, curtain * (.6 + .5 * smooth(-.5, -.2, u))[..., None], back)
    wx0, wx1, wy0, wy1 = .185, .455, -.10, .44
    inside = (u > wx0) & (u < wx1) & (v > wy0) & (v < wy1)
    t = np.clip((v - wy0) / (wy1 - wy0), 0, 1)[..., None]
    sky = color("#c08a5a") * (1 - t) ** 2 + color("#4a5a66") * t + color("#7a6a62") * (2 * t * (1 - t))
    sky = sky * .8 + cloud(h, w, 34, 5)[..., None] * .10
    for left, right, top, tone in ((.18, .235, .10, "#3a3a40"), (.225, .262, .02, "#2f3036"), (.29, .372, .27, "#33353c"), (.36, .40, .06, "#2a2c33"), (.395, .46, .15, "#383a42")):
        sky = np.where(((u > left) & (u < right) & (v < top))[..., None], color(tone) * (1.15 - .5 * t), sky)
    point = (np.abs(u - .331) < .012 * np.clip((.33 - v) / .06, 0, 1)) & (v > .26) & (v < .33)
    sky = np.where(point[..., None], color("#33353c"), sky)
    back = np.where(inside[..., None], sky, back)
    bars = inside & ((np.abs(u - .32) < .006) & False | (np.abs(v - .17) < .006))
    frame = ((u > wx0 - .02) & (u < wx1 + .02) & (v > wy0 - .025) & (v < wy1 + .02)) & ~inside
    back = np.where((frame | bars)[..., None], color("#4a3322") * (.7 + .4 * smooth(.1, .5, u))[..., None], back)
    out = np.where(there[..., None], out, back)
    return np.clip(out, 0, 1)


def golf(h, w):
    y, x = np.mgrid[0:h, 0:w]
    u, v = (x + .5) / w, 1 - (y + .5) / h
    puffs = cloud(h, w, 46, 9)
    out = color("#9db4bc") * (1 - v[..., None]) * .7 + color("#5f86a0") * v[..., None] + .32
    out = out + (np.clip(puffs, 0, 1) ** .7 * .35)[..., None]
    far = .60 + .035 * np.sin(u * 9) + .02 * np.sin(u * 23 + 1)
    out = np.where((v < far)[..., None], color("#6d8a80") * (.8 + .5 * (v / far))[..., None], out)
    sea = (v < .555) & (v > .5)
    out = np.where(sea[..., None], color("#4f7f8c") + .08 * np.sin(v * 900 + u * 30)[..., None], out)
    rough = v < .515 + .02 * np.sin(u * 7 + 2)
    out = np.where(rough[..., None], color("#5b7a35") * (.55 + 1.0 * v[..., None]) + cloud(h, w, 10, 3)[..., None] * .10, out)
    middle = .56 + .16 * np.sin((.5 - v) * 7)
    fair = rough & (np.abs(u - middle) < .05 + .52 * (.5 - v))
    out = np.where(fair[..., None], color("#8dab4c") * (.75 + .55 * v[..., None]) + (.03 * np.sign(np.sin((u - middle) / (.06 + .5 * (.5 - v)) * 14)))[..., None], out)
    green = ((u - .57) / .17) ** 2 + ((v - .43) / .035) ** 2 < 1
    out = np.where(green[..., None], color("#a9c860") * .95, out)
    for cx, cy, a, b in ((.36, .39, .075, .022), (.79, .41, .06, .018), (.25, .27, .11, .03)):
        sand = ((u - cx) / a) ** 2 + ((v - cy) / b) ** 2
        out = np.where((sand < 1)[..., None], color("#e6d4a0") * (.72 + .28 * smooth(.3, -.6, (v - cy) / b))[..., None], out)
    for cx, base, tall, wide in ((.08, .36, .5, .13), (.93, .33, .58, .15), (.17, .42, .26, .07), (.845, .45, .2, .05)):
        out = np.where(((np.abs(u - cx - .01 * np.sin(v * 25)) < .010 * wide / .1) & (v > base) & (v < base + tall * .7))[..., None], color("#4a3524"), out)
        for k in range(16):
            d = np.random.default_rng(int(cx * 1000) + k)
            px, py = cx + d.normal(0, wide * .45), base + tall * d.uniform(.5, 1)
            r = wide * d.uniform(.25, .45)
            blob = ((u - px) / r) ** 2 + ((v - py) / (r * .75)) ** 2
            light = .55 + .5 * smooth(-1, 1, ((v - py) / r - (u - px) / r))
            out = np.where((blob < 1)[..., None], color("#4a6a30") * light[..., None], out)
    out = np.where(((np.abs(u - .60) < .0022) & (v > .43) & (v < .60))[..., None], color("#efe9d8"), out)
    out = np.where(((u > .60) & (u < .652 - .3 * np.abs(v - .585)) & (np.abs(v - .585) < .02))[..., None], color("#c8482a"), out)
    # One figure, a long way off, with no shadow.
    out = np.where((((u - .50) / .0045) ** 2 + ((v - .455) / .022) ** 2 < 1)[..., None], color("#2a2a30"), out)
    out = np.where((((u - .50) / .004) ** 2 + ((v - .484) / .007) ** 2 < 1)[..., None], color("#c9a080"), out)
    return np.clip(out, 0, 1)


def paint(plain, layers, loose=.05):
    """Lays strokes along the forms, broad ones first, only where they are still needed."""
    h, w, _ = plain.shape
    canvas = np.ones(plain.shape) * color("#3a2a1c")
    height = np.zeros((h, w))
    first = True
    for radius, keep in layers:
        soft = np.stack([gaussian_filter(plain[..., i], radius * .5) for i in range(3)], -1)
        gray = gaussian_filter(soft.mean(-1), max(radius * .6, 1.2))
        gy, gx = np.gradient(gray)
        # A broad flow, for places without any edge to follow.
        calm = gaussian_filter(dice.normal(0, 1, (h, w)), radius * 6)
        calm = calm / np.abs(calm).max() * 2.6
        weak = np.exp(-np.hypot(gx, gy) * 160)
        angle = np.arctan2(gx, -gy)
        ax, ay = np.cos(angle) * (1 - weak) + np.cos(calm) * weak, np.sin(angle) * (1 - weak) + np.sin(calm) * weak
        gap = max(int(radius * .8), 1)
        spots = [(sx, sy) for sy in range(0, h, gap) for sx in range(0, w, gap)]
        dice.shuffle(spots)
        for sx, sy in spots:
            sx = int(np.clip(sx + dice.normal(0, gap * .5), 0, w - 1))
            sy = int(np.clip(sy + dice.normal(0, gap * .5), 0, h - 1))
            tone = soft[sy, sx]
            if not first and np.abs(canvas[sy, sx] - tone).sum() < keep:
                continue
            length = radius * dice.uniform(1.8, 4.2)
            a = np.arctan2(ay[sy, sx], ax[sy, sx])
            reach = int(length + radius) + 1
            x0, x1, y0, y1 = max(sx - reach, 0), min(sx + reach + 1, w), max(sy - reach, 0), min(sy + reach + 1, h)
            yy, xx = np.mgrid[y0:y1, x0:x1]
            along = (xx - sx) * np.cos(a) + (yy - sy) * np.sin(a)
            across = -(xx - sx) * np.sin(a) + (yy - sy) * np.cos(a)
            t = along / length
            body = (np.abs(t) < 1) * np.clip((1 - np.abs(across) / (radius * (1 - .35 * t * t))) * radius * .8, 0, 1)
            body = body * np.clip((1 - np.abs(t)) * length * .5, 0, 1)
            bristle = .5 + .5 * np.sin(across * 2.4 + dice.uniform(0, 6)) * np.cos(across * 1.1 + dice.uniform(0, 6))
            alpha = (body * (.80 + .2 * bristle))[..., None]
            tint = np.clip(tone * (1 + dice.normal(0, loose)) + dice.normal(0, loose * .22, 3), 0, 1)
            canvas[y0:y1, x0:x1] = canvas[y0:y1, x0:x1] * (1 - alpha) + tint * alpha
            thick = (.35 + .65 * bristle) * (.4 + tone.mean()) * min(radius, 5) / 5
            height[y0:y1, x0:x1] = height[y0:y1, x0:x1] * (1 - body) + (height[y0:y1, x0:x1] * .4 + thick) * body
        first = False
    yy, xx = np.mgrid[0:h, 0:w]
    height = gaussian_filter(height, .6) + .10 * np.sin(xx * np.pi / 1.5) * np.sin(yy * np.pi / 1.5)
    # Old varnish: warm, and dark in the corners.
    corner = 1 - .30 * np.clip(np.hypot((xx / w - .5) * 1.3, (yy / h - .5) * 1.3), 0, 1) ** 2
    canvas = canvas * np.array([1.0, .95, .84]) * corner[..., None] + .012
    return np.clip(canvas, 0, 1), height


def write(name, canvas, height):
    Image.fromarray((canvas * 255).astype("uint8")).save(OUT / f"{name}.jpg", quality=88)
    gy, gx = np.gradient(height)
    normal = np.stack([-gx * 1.6, gy * 1.6, np.ones_like(gx)], -1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    Image.fromarray(((normal * .5 + .5) * 255).astype("uint8")).save(OUT / f"{name}_normal.jpg", quality=80)


OUT.mkdir(parents=True, exist_ok=True)
if "plain" in sys.argv:
    Image.fromarray((portrait(420, 336) * 255).astype("uint8")).save("/tmp/brandt/plain.png")
    Image.fromarray((golf(300, 380) * 255).astype("uint8")).save("/tmp/brandt/plain_golf.png")
else:
    write("founder", *paint(portrait(960, 768), [(20, 0), (10, .13), (5.5, .13), (2.8, .15), (1.6, .24)]))
    write("golf", *paint(golf(480, 608), [(12, 0), (7, .14), (3.6, .15), (2, .24)], .08))
