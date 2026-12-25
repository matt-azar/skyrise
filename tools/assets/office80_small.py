#!/usr/bin/env python3
"""Shapes the pencil cup on the desks of the 1980s office: a ribbed cup of pencils and pens."""
from tint_kit import *

start(5)
cup = lathe([[0, 0], [0.034, 0], [0.0365, 0.002], [0.0375, 0.006], [0.0375, 0.012], [0.0365, 0.014], [0.0365, 0.086], [0.0378, 0.088], [0.0378, 0.097], [0.0365, 0.1], [0.0345, 0.1], [0.0338, 0.096], [0.0338, 0.012], [0, 0.01]], sides=28)
tint(cup, lambda p, n: mix("#2c1a10", "#6b4329", 0.3 if math.hypot(p.x, p.z) < 0.035 and p.y > 0.008 else 0.75 + 0.25 * speck(p, 0.02)), 0.55)


def leaning(things, foot, angle, lean):
    for thing in things:
        place(thing, [foot[0], 0.013, foot[1]], [lean * math.cos(angle), 0, -lean * math.sin(angle)])


def pencil(color, length, foot, angle, lean, tip=True):
    six = lambda r, y: [[r * math.cos(math.tau * k / 6), y, r * math.sin(math.tau * k / 6)] for k in range(6)][::-1]
    out = []
    if tip: # Point up.
        out.append(tint(loft([six(0.0036, 0), six(0.0036, length)], smooth=20), color, 0.4))
        out.append(tint(lathe([[0.0036, length], [0.0012, length + 0.013]], sides=9), "#dcb684", 0.85))
        out.append(tint(lathe([[0.0013, length + 0.0128], [0, length + 0.018]], sides=7), "#26262a", 0.5))
    else: # Rubber up.
        out.append(tint(loft([six(0.0036, 0), six(0.0036, length)], smooth=20), color, 0.4))
        out.append(tint(lathe([[0.0036, length], [0.0041, length + 0.001], [0.0041, length + 0.004], [0.0037, length + 0.005], [0.0041, length + 0.006], [0.0041, length + 0.011], [0.0035, length + 0.0115]], sides=12), "#c9b070", 0.35, 0.9))
        out.append(tint(lathe([[0.0035, length + 0.0115], [0.0036, length + 0.017], [0.0026, length + 0.019], [0, length + 0.0195]], sides=12), "#c9606a", 0.9))
    leaning(out, foot, angle, lean)


def pen(color, length, foot, angle, lean):
    out = [tint(lathe([[0, 0], [0.0045, 0.001], [0.0045, length - 0.045], [0.0051, length - 0.044], [0.0051, length - 0.003], [0.004, length], [0, length + 0.0005]], sides=12), color, 0.3),
           tint(tube([[0.0046, length - 0.002, 0], [0.0075, length - 0.0035, 0], [0.0075, length - 0.036, 0], [0.0058, length - 0.039, 0]], 0.0009, 5, steps=2), "#c4c6c8", 0.25, 0.95)]
    leaning(out, foot, angle, lean)


pencil("#dca928", 0.15, [-0.013, 0.0], 1.5, 11, False)
pencil("#dca928", 0.138, [0.002, -0.014], 5.4, 9)
pencil("#b03a24", 0.158, [0.016, 0.004], 4.3, 12)
pencil("#2f6a66", 0.147, [-0.004, 0.014], 2.6, 10, False)
pen("#1c1c22", 0.146, [0.01, -0.01], 6.1, 11)
pen("#243c78", 0.143, [0.008, 0.013], 3.4, 9)
save("office80_pencil_cup", "Cup of pencils and pens", shade=0.6)
