#!/usr/bin/env python3
"""Shapes the hotel band's violin and double bass, each standing up with its bow beside it. Everything keeps the
places of the stands in data/props/hotel.json: the body starts at `low`, and the front looks toward +z."""
from tint_kit import *

WANT = sys.argv[1:]
VARNISH, LIGHT, EBONY = "#7a3411", "#b8682a", "#17120f"
# Half of the outline, bottom to top, for a body 1 long. A break is a corner.
LOWER = [[0, 0], [0.13, 0.004], [0.235, 0.045], [0.3, 0.115], [0.318, 0.2], [0.3, 0.285], [0.262, 0.335], [0.268, 0.375]]
WAIST = [[0.268, 0.375], [0.222, 0.4], [0.198, 0.455], [0.194, 0.51], [0.206, 0.565], [0.244, 0.6]]
UPPER = [[0.244, 0.6], [0.232, 0.63], [0.246, 0.69], [0.254, 0.765], [0.24, 0.85], [0.195, 0.925], [0.12, 0.975], [0.04, 0.993], [0, 0.995]]
SLOPING = [[0.244, 0.6], [0.232, 0.63], [0.243, 0.68], [0.243, 0.74], [0.218, 0.81], [0.165, 0.88], [0.1, 0.945], [0.045, 0.985], [0, 0.995]] # A bass has falling shoulders.


def curve(points, steps):
    out = []
    n = len(points)
    for i in range(n - 1):
        p0, p1, p2, p3 = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, n - 1)]
        for k in range(steps):
            t = k / steps
            out.append([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)])
    return out


def fiddle(name, title, long, wide, low, deep, front, nut, neck_wide, bow, chin):
    """`front` is the belly's edge in z and `nut` is where the strings end in y."""
    start(4)
    u = long # Everything small follows the size of the body.
    right = curve(LOWER, 3) + curve(WAIST, 2) + curve(SLOPING if long > 0.6 else UPPER, 3) + [[0, 0.995]]
    whole = right + [[-x, y] for x, y in right[-2:0:-1]]

    def ring(f, z, edge=0.0):
        # Each inner ring draws in toward a spine, not one middle, so the waist keeps its shape.
        return [[x * f * wide / 0.636, low + long * (0.5 + (y - 0.5) * (1 - (1 - f) * 0.92)), z] for x, y in whole][::-1]

    back = front - deep
    arch = 0.055 * u
    rib = [ring(0.955, back + 0.008 * u), ring(0.955, front - 0.008 * u)]
    parts = [tint(loft(rib, caps=False, smooth=50), lambda p, n: mix(VARNISH, "#53210a", speck((p.x, p.y, 0), 0.05 * u)), 0.24)]

    def flame(p, n):
        # Darker toward the edges, as varnish wears, with the wood's grain down it.
        edge = min(abs((p.x / wide * 0.636)) / 0.3, 1)
        grain = noise.noise(Vector((p.x * 60 / u, p.y * 3 / u, 0))) * 0.5 + 0.5
        return mix(mix(LIGHT, "#a4551d", grain), VARNISH, 0.25 + 0.6 * edge ** 2)
    for side, z in ((1, front), (-1, back)):
        rings = [ring(0.955, z - side * 0.008 * u), ring(0.992, z - side * 0.007 * u), ring(1, z - side * 0.003 * u), ring(0.985, z)] + [ring(f, z + side * arch * h) for f, h in ((0.93, 0.03), (0.8, 0.3), (0.62, 0.66), (0.4, 0.9), (0.18, 0.99), (0.04, 1))]
        plate = loft(rings if side > 0 else [r[::-1] for r in rings], smooth=50)
        parts.append(tint(plate, flame, 0.22))
        # The line of black inlay near the edge.
        parts.append(tint(tube(ring(0.955, z + side * 0.0012 * u)[::2], 0.0022 * u, 3, closed=True, steps=1), EBONY, 0.4))

    def belly(x, y):
        """How far forward the front is, near its middle."""
        f = min(1, max(abs(x) * 0.636 / wide / 0.21, abs(y - 0.5) / 0.5))
        return front + arch * max(0, 1 - f ** 2.2)
    for s in (1, -1): # The f holes.
        path = [[0.062, 0.545], [0.052, 0.56], [0.043, 0.548], [0.05, 0.528], [0.07, 0.5], [0.088, 0.46], [0.108, 0.425], [0.116, 0.402], [0.105, 0.39], [0.095, 0.405]]
        at = [[s * x * u, low + y * u, belly(x * u, y) + 0.0] for x, y in path]
        parts.append(tint(tube(at, [0.0065 * u, 0.0055 * u, 0.0035 * u, 0.005 * u, 0.0075 * u, 0.008 * u, 0.006 * u, 0.0035 * u, 0.0055 * u, 0.0065 * u], 5, steps=2), "#0c0705", 0.9))
    # Neck, fingerboard, peg box and scroll.
    top = low + long
    lean = 0.035 * u
    board = front + arch + 0.045 * u
    n = neck_wide / 2

    def across(w, y, z, thick, bulge, count=6, flat=False):
        front_ = [[w * math.cos(math.pi * k / count), y, z + bulge * math.sin(math.pi * k / count)] for k in range(count + 1)]
        rear = [[-w, y, z - thick], [w, y, z - thick]] if flat else [[-w * math.cos(math.pi * k / 5), y, z - thick * math.sin(math.pi * k / 5)] for k in range(1, 5)]
        return front_ + rear
    lowest = low + 0.565 * long
    parts.append(tint(loft([across(n * 1.35, lowest, board + 0.012 * u, 0.012 * u, 0.012 * u, flat=True)[::-1], across(n, nut, board, 0.01 * u, 0.009 * u, flat=True)[::-1]], smooth=45), EBONY, 0.3))
    parts.append(tint(loft([r[::-1] for r in (across(n * 1.1, top - 0.02 * u, board - 0.012 * u, 0.16 * u, 0), across(n * 1.0, top + 0.02 * u, board - 0.012 * u, 0.095 * u, 0), across(n * 0.95, top + 0.08 * u, board - 0.011 * u, 0.06 * u, 0), across(n * 0.93, nut - 0.03 * u, board - 0.011 * u, 0.05 * u, 0), across(n * 0.95, nut + 0.01 * u, board - 0.006 * u, 0.06 * u, 0))], smooth=60), VARNISH, 0.26))
    box_long = 0.2 * u
    cheek = 0.011 * u
    for s in (1, -1):
        parts.append(tint(loft([[[s * (n * 0.93 - cheek), y, z1], [s * n * 0.93 * w, y, z1], [s * n * 0.93 * w, y, z0], [s * (n * 0.93 - cheek), y, z0]][::s] for y, z0, z1, w in ((nut, board - 0.062 * u, board, 1), (nut + box_long * 0.5, board - 0.085 * u, board - 0.022 * u, 0.95), (nut + box_long, board - 0.105 * u, board - 0.055 * u, 0.85))], smooth=40), VARNISH, 0.26))
    parts.append(tint(box([n * 1.7, box_long, 0.02 * u], [0, nut, board - 0.09 * u], 0.002 * u, 1, [-10, 0, 0]), "#4a1d09", 0.4))
    scroll = []
    radii = []
    for k in range(27):
        a = -0.2 + k / 26 * math.tau * 1.45
        r = 0.052 * u * (1 - 0.72 * k / 26)
        scroll.append([0, nut + box_long + 0.045 * u + r * math.sin(a - 1.2), board - 0.075 * u + 0.012 * u + r * math.cos(a - 1.2)])
        radii.append(0.019 * u * (1 - 0.3 * k / 26))
    curl = tube(scroll, radii, 7, steps=1)
    bend(curl, lambda x, y, z: [x * 1.75, y, z])
    parts.append(tint(curl, VARNISH, 0.26))
    parts.append(tint(ball([0.085 * u, 0.034 * u, 0.034 * u], [0, nut + box_long + 0.045 * u, board - 0.063 * u], 10, 6), VARNISH, 0.26))
    # Strings, and what holds them.
    bridge_y, bridge_top = low + 0.46 * u, front + arch + 0.098 * u
    plate = [[-0.062, 0], [-0.04, 0], [-0.036, 0.016], [-0.014, 0.026], [0.014, 0.026], [0.036, 0.016], [0.04, 0], [0.062, 0], [0.054, 0.045], [0.05, 0.088], [0.03, 0.099], [0, 0.103], [-0.03, 0.099], [-0.05, 0.088], [-0.054, 0.045]]
    parts.append(tint(place(slab([[x * u, y * u] for x, y in plate], 0.011 * u, round=0.002 * u, steps=1), [0, bridge_y, front + arch - 0.004 * u], [90, 0, 0]), "#d8b27c", 0.6))
    tail = [[-0.021, 0.0], [0.021, 0.0], [0.04, 0.3], [0.032, 0.315], [-0.032, 0.315], [-0.04, 0.3]]
    parts.append(tint(loft([across(w * u, low + y * u, front + z * u, 0.012 * u, 0.012 * u, flat=True)[::-1] for w, y, z in ((0.018, 0.02, 0.05), (0.024, 0.1, 0.09), (0.036, 0.28, 0.135), (0.033, 0.3, 0.137))], smooth=50), EBONY, 0.28))
    parts.append(tint(tube([[0, low - 0.004 * u, front - deep * 0.5], [0, low - 0.006 * u, front + 0.01 * u], [0, low + 0.03 * u, front + 0.05 * u]], 0.008 * u, 5, steps=2), EBONY, 0.4))
    for i in range(4):
        t = (i - 1.5) / 1.5
        way = [[t * 0.024 * u, low + 0.29 * u, front + 0.152 * u], [t * 0.036 * u, bridge_y, bridge_top - abs(t) * 0.008 * u], [t * n * 0.68, nut + 0.004 * u, board + 0.012 * u], [t * n * 0.4, nut + box_long * (0.25 + 0.17 * i), board - 0.045 * u]]
        parts.append(tint(tube(way, 0.0024 * u, 4, steps=1), "#d8d2c4", 0.3, 0.7))
        s = 1 if i % 2 else -1
        y = nut + box_long * (0.25 + 0.17 * i)
        peg = lathe([[0.006 * u, 0], [0.007 * u, 0.05 * u], [0.011 * u, 0.052 * u], [0.011 * u, 0.056 * u], [0.006 * u, 0.06 * u], [0.018 * u, 0.082 * u], [0.018 * u, 0.1 * u], [0, 0.108 * u]], sides=10)
        bend(peg, lambda x, y_, z: [x, y_, z * (0.45 if y_ > 0.06 * u else 1)])
        parts.append(tint(place(peg, [s * n * 0.6, y, board - 0.05 * u], [0, 0, -90 * s]), EBONY, 0.3))
    if chin:
        rest = ball([0.2 * u, 0.13 * u, 0.045 * u], [-0.15 * u, low + 0.075 * u, front + 0.045 * u], 14, 7, [0, 0, 18], lambda w: 1 - 0.25 * max(0, w.z) ** 3)
        parts.append(tint(rest, EBONY, 0.3))
        parts.append(tint(box([0.05 * u, 0.01 * u, deep + 0.05 * u], [-0.12 * u, low - 0.012 * u, front - deep / 2], 0.003 * u, 1), "#b8bcc0", 0.3, 0.9))
    # The bow: a stick that bends in to the hair, a tip and a frog.
    a, b = Vector(bow[0]), Vector(bow[1])
    length = (b - a).length
    k = length / 0.66
    stick = [[0, 0, 0], [0, length * 0.25, -0.004 * k], [0, length * 0.55, -0.0075 * k], [0, length * 0.85, -0.004 * k], [0, length, 0.004 * k]]
    made = [tint(tube(stick, [0.0044 * k, 0.0042 * k, 0.0038 * k, 0.0033 * k, 0.003 * k], 7, steps=3), "#6b2a0e", 0.3),
            tint(tube([[0, -0.02 * k, 0], [0, 0.004 * k, 0]], 0.005 * k, 8), "#c6c9cc", 0.25, 0.95),
            tint(tube([[0, 0.04 * k, 0], [0, 0.09 * k, -0.001 * k]], 0.0052 * k, 8), "#c6c9cc", 0.35, 0.9),
            tint(box([0.011 * k, 0.042 * k, 0.02 * k], [0, 0.002 * k, 0.012 * k], 0.003 * k, 1), EBONY, 0.3),
            tint(loft([[[x * k, y * k, z * k] for x, z in ((-w, 0), (w, 0), (w, d), (-w, d))] for y, w, d in ((length / k - 0.012, 0.003, 0.006), (length / k + 0.002, 0.0042, 0.022), (length / k + 0.008, 0.003, 0.024))]), "#6b2a0e", 0.3),
            tint(box([0.0085 * k, length - 0.04 * k, 0.0012 * k], [0, 0.04 * k, 0.0205 * k], 0.0003, 1), "#ece6d6", 0.6)]
    d = (b - a).normalized()
    turn = [math.degrees(math.atan2(d.z, d.y)), 0, -math.degrees(math.asin(d.x))]
    for thing in made:
        place(thing, list(a), turn)
    parts += made
    save(name, title, shade=0.5)


if not WANT or "hotel_violin" in WANT:
    fiddle("hotel_violin", "Violin with its bow", 0.329, 0.2, 0.46, 0.036, 0.062, 0.955, 0.024, [[0.13, 0.462, 0.07], [0.15, 1.1, 0.02]], True)
if not WANT or "hotel_double_bass" in WANT:
    fiddle("hotel_double_bass", "Double bass with its bow", 1.034, 0.64, 0.13, 0.19, 0.095, 1.72, 0.062, [[0.36, 0.06, 0.14], [0.31, 0.74, 0.1]], False)
