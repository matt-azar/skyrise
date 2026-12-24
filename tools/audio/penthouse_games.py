#!/usr/bin/env python3
"""Makes the sounds of the penthouse's game room. Run it to make them all again."""
from synth import *


def penthouse_ball():
    """Two billiard balls."""
    x = ring(2350, [(1, 1, 0.045), (1.83, 0.7, 0.03), (2.9, 0.5, 0.02), (4.3, 0.3, 0.012)], 0.14)
    return x + decay(band(noise(0.14), 1500, 8000), 0.006) * 0.8


def penthouse_cushion():
    return mix(0.3, (0, decay(sine(slide(150, 85, 0.25), 0.25), 0.12), 1), (0, decay(band(noise(0.2), 120, 900), 0.05), 0.7))


def penthouse_pocket():
    return mix(0.9, (0, decay(band(noise(0.15), 100, 700), 0.09), 1), (0.05, decay(sine(slide(170, 95, 0.2), 0.2), 0.12), 0.7),
               (0.3, ring(1250, WOOD, 0.15), 0.4), (0.42, ring(1900, WOOD, 0.1), 0.25), *[(0.34 + i * 0.03, decay(band(noise(0.04), 200, 1200), 0.03), 0.16) for i in range(12)])


def penthouse_cue():
    return mix(0.2, (0, ring(1050, [(1, 1, 0.03), (2.1, 0.6, 0.02), (3.7, 0.4, 0.01)], 0.12), 1), (0, decay(band(noise(0.1), 300, 2500), 0.015), 0.8))


def penthouse_rack():
    """Balls rolled together into the triangle."""
    return mix(1.3, *[(0.05 + 0.8 * dice.random() ** 1.6, ring(dice.uniform(2000, 2700), [(1, 1, 0.03), (1.83, 0.6, 0.02)], 0.1), dice.uniform(0.2, 0.7)) for _ in range(22)],
               (0.0, shape(band(noise(0.9), 150, 900), 0.1, 0.4), 0.35), (0.95, ring(900, WOOD, 0.2), 0.8))


def penthouse_chess():
    """A weighted piece set down on a marble board."""
    return mix(0.35, (0, ring(780, WOOD, 0.2), 0.9), (0.0, decay(band(noise(0.05), 600, 5000), 0.012), 0.8), (0.055, ring(1150, WOOD, 0.1), 0.3), (0, decay(sine(170, 0.15), 0.06), 0.5))


def penthouse_dart():
    return mix(0.3, (0, decay(band(noise(0.1), 200, 1600), 0.03), 1), (0, decay(sine(slide(260, 140, 0.15), 0.15), 0.07), 0.9), (0.01, decay(sine(47, 0.28) * band(noise(0.28), 300, 900), 0.2), 0.7))


def penthouse_dart_pull():
    return mix(0.8, *[(0.05 + i * 0.22, decay(band(noise(0.09), 500, 3500), 0.05, 0.02), 0.7) for i in range(3)], *[(0.12 + i * 0.22, ring(3100 + i * 160, METAL, 0.15), 0.2) for i in range(3)])


def penthouse_dart_throw():
    return shape(band(noise(0.28), 500, 2600), 0.12, 0.14)


def penthouse_glass():
    return mix(0.7, (0, ring(2650, GLASS, 0.6), 0.7), (0, ring(420, WOOD, 0.15), 0.6), (0, decay(band(noise(0.03), 1000, 6000), 0.01), 0.5))


def penthouse_sip():
    x = band(noise(0.4), 500, 2600) * (0.6 + 0.4 * sine(slide(16, 30, 0.4), 0.4))
    return mix(0.75, (0, shape(x, 0.12, 0.12), 0.7), (0.46, decay(sine(slide(190, 330, 0.09), 0.09), 0.06, 0.02), 0.5))


def penthouse_card():
    return mix(0.2, (0, shape(band(noise(0.09), 1800, 9000), 0.05, 0.03), 0.5), (0.08, decay(band(noise(0.06), 500, 5000), 0.012), 1))


def penthouse_shuffle():
    riffle = [(0.05 + 0.55 * (i / 40) ** 0.8, decay(band(noise(0.02), 900, 7000), 0.008), 0.4 + 0.4 * dice.random()) for i in range(40)]
    return mix(1.7, *riffle, *[(s + 0.7, x, l) for s, x, l in riffle], (1.52, decay(band(noise(0.08), 200, 2000), 0.03), 1))


def loop_penthouse_pour():
    x = band(noise(2.4), 350, 1800) * (0.6 + 2.2 * np.abs(band(noise(2.4), high=11)))
    for _ in range(38):
        i = int(dice.random() * 2.1 * RATE)
        blip = decay(sine(slide(dice.uniform(420, 900), dice.uniform(900, 1500), 0.05), 0.05), 0.035)
        x[i:i + len(blip)] += blip * dice.uniform(0.1, 0.5)
    return seamless(x, 0.3)


def loop_penthouse_shaker():
    """Ice thrown from end to end of a tin, five times a second."""
    x = silence(1.6)
    for i in range(8):
        for _ in range(5):
            start = i * 0.2 + dice.random() * 0.04
            x += mix(1.6, (start, ring(dice.uniform(900, 2600), METAL, 0.1), 0.35), (start, decay(band(noise(0.06), 700, 6000), 0.02), 0.6))
        x += mix(1.6, (i * 0.2, shape(band(noise(0.18), 500, 3000), 0.06, 0.08), 0.25))
    return x


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("penthouse_", "loop_")) and callable(make):
            save(name, make(), 0.7)
            print(name)
