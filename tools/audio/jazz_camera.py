#!/usr/bin/env python3
"""Makes the sounds of the camera girl's studio at the Lull in art/sounds.

  tools/audio/jazz_camera.py          Make whatever is missing
  tools/audio/jazz_camera.py NAME     Make these again
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.002):
    return decay(band(noise(seconds), low, high), fade, attack)


def jazz_camera_pop():
    """A between-the-lens shutter and a flashbulb: a click, a soft crack and glass ticking as it cools."""
    out = mix(1.6, (0, burst(0.04, 1500, 8000, 0.01), 0.5), (0.012, burst(0.3, 120, 2600, 0.09), 1.0), (0.012, decay(sine(slide(190, 60, 0.2, 0.4), 0.2), 0.14), 0.8), (0.07, burst(0.05, 1200, 6000, 0.012), 0.35))
    for i in range(7):
        out = mix(1.6, (0, out, 1), (0.4 + i * 0.13 + dice.uniform(0, 0.08), ring(dice.uniform(3800, 5600), GLASS, 0.05), 0.03))
    return room(out, 0.7, 0.3)


def jazz_camera_slide():
    """A dark slide pushed in, the holder pulled, turned over and pushed home."""
    rub = lambda s, up: shape(band(noise(s), 500, 4200), 0.03, 0.04) * np.linspace(0.3, 1, int(s * RATE))[::1 if up else -1]
    return mix(1.0, (0, rub(0.2, True), 0.3), (0.2, burst(0.06, 200, 2400, 0.02), 0.9), (0.42, rub(0.18, False), 0.25), (0.68, burst(0.05, 300, 3000, 0.015), 0.6), (0.72, ring(420, WOOD, 0.15), 0.4))


def jazz_camera_raise():
    return mix(0.4, (0, burst(0.25, 200, 1600, 0.12, 0.05), 0.5), (0.16, ring(2300, METAL, 0.08), 0.12), (0.17, burst(0.05, 600, 3000, 0.02), 0.4))


def jazz_camera_set():
    """Something solid and small put down on wood."""
    return mix(0.35, (0, ring(180, WOOD, 0.25), 0.8), (0, burst(0.08, 120, 1500, 0.04), 0.8), (0.03, ring(1500, METAL, 0.1), 0.1))


def jazz_camera_trim():
    """A guillotine: a long bite through paper, and the blade meeting the board."""
    bite = shape(band(noise(0.24), 1200, 7000), 0.02, 0.02) * np.linspace(0.4, 1, int(0.24 * RATE))
    return mix(0.8, (0, bite, 0.55), (0.23, burst(0.1, 120, 1800, 0.05), 1.0), (0.23, ring(1700, METAL, 0.5), 0.3), (0.23, ring(210, WOOD, 0.2), 0.7))


def jazz_camera_press():
    """A heated plate brought down on card: a thump, a creak and a little steam."""
    creak = decay(np.sign(sine(slide(90, 60, 0.25), 0.25)) * band(noise(0.25), 400, 2000), 0.2, 0.05)
    return mix(1.1, (0, burst(0.2, 60, 500, 0.1), 1.2), (0.05, creak, 0.3), (0.15, shape(band(noise(0.7), 3000, 9000), 0.05, 0.55), 0.12))


def jazz_camera_bulb():
    """A rubber bulb squeezed, air in the hose, and the shutter it opens."""
    puff = shape(band(noise(0.22), 500, 2600), 0.03, 0.14)
    return mix(0.6, (0, puff, 0.5), (0, burst(0.15, 80, 300, 0.1, 0.02), 0.5), (0.2, burst(0.04, 1500, 7000, 0.01), 0.7), (0.29, burst(0.04, 1200, 6000, 0.012), 0.5))


def jazz_camera_wheels():
    """The delay on a shutter: little wheels running down."""
    out = silence(1.7)
    t = 0.05
    while t < 1.5:
        out = mix(1.7, (0, out, 1), (t, burst(0.02, 2500, 8000, 0.006), 0.35 * dice.uniform(0.7, 1)))
        t += 0.028 + 0.012 * t
    return mix(1.7, (0, out, 1), (1.55, burst(0.05, 800, 6000, 0.015), 1.0))


def jazz_camera_clunk():
    """The heavy switch of a studio lamp, and its element starting to sing."""
    return mix(0.9, (0, burst(0.06, 300, 3500, 0.02), 1.0), (0.01, ring(260, WOOD, 0.2), 0.7), (0.04, decay(sine(120, 0.8) + 0.4 * sine(240, 0.8), 0.6, 0.05), 0.08))


def jazz_camera_trunk():
    """A trunk's hinges."""
    n = 0.7
    groan = np.sign(sine(slide(55, 110, n, 0.7), n)) * band(noise(n), 300, 1500)
    return mix(1.0, (0, burst(0.05, 700, 4000, 0.02), 0.7), (0.08, shape(groan, 0.1, 0.25), 0.35), (0.72, burst(0.2, 80, 500, 0.1), 0.8))


def jazz_camera_flutter():
    out = silence(0.9)
    for i in range(6):
        out = mix(0.9, (0, out, 1), (i * 0.115, shape(band(noise(0.1), 500, 3800), 0.04, 0.05), 0.5 + 0.3 * (i % 2)))
    return out


def jazz_camera_coin():
    """A quarter dropped in a small metal dish."""
    out = silence(1.0)
    for start, loud in ((0, 1), (0.13, 0.6), (0.22, 0.4), (0.28, 0.25), (0.32, 0.18), (0.35, 0.12)):
        out = mix(1.0, (0, out, 1), (start, ring(3150, GLASS, 0.4) + 0.5 * ring(1240, METAL, 0.4), loud))
    return out


def strum(notes):
    out = silence(2.2)
    for i, note in enumerate(notes):
        out = mix(2.2, (0, out, 1), (i * 0.028 + dice.uniform(0, 0.006), pluck(note, 1.6, 0.8), 1.0))
    return room(band(out, 180, 6500), 0.5, 0.15)[: int(2.4 * RATE)]


MADE = [f for name, f in list(globals().items()) if name.startswith("jazz_camera_")]
for i, chord in enumerate(((67, 60, 64, 72), (69, 60, 64, 69), (69, 60, 65, 69), (67, 62, 65, 71))): # C, Am, F and G7, tuned G C E A.
    f = (lambda c: lambda: strum(c))(chord)
    f.__name__ = f"jazz_camera_uke_{i}"
    MADE.append(f)

wanted = sys.argv[1:]
for f in MADE:
    if f.__name__ in wanted or (not wanted and not (OUT / f"{f.__name__}.ogg").exists()):
        save(f.__name__, f(), 0.7)
        print(f.__name__)
