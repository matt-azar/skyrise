#!/usr/bin/env python3
"""Makes the sounds of the field at Philippi in art/sounds.

  tools/audio/rome_field.py          Make whatever is missing
  tools/audio/rome_field.py NAME     Make these again
"""
import sys

from synth import *


def brass(pitch, seconds, bright=1.0):
    """A long horn of bronze: it speaks late, brightens as it is blown, and is never quite steady."""
    t = times(seconds)
    swell = np.interp(t, [0, 0.12, 0.35, seconds - 0.25, seconds], [0, 0.55, 1, 0.8, 0])
    lip = pitch * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * t) * swell - 0.03 * np.exp(-t / 0.05))
    out = sum(np.sin(2 * np.pi * np.cumsum(lip * k) / RATE) * swell ** (0.6 + k * 0.35 / bright) / k ** 0.85 for k in range(1, 13))
    return (out + band(noise(seconds), 300, 2500) * 0.12 * swell) * swell


def call(*notes):
    end = max(s + l for s, _, l in notes)
    return mix(end + 0.1, *[(s, brass(p, l), 1) for s, p, l in notes])


def rome_field_horn():
    """Ours: three rising notes."""
    return room(call((0, 174.6, 0.45), (0.45, 233.1, 0.45), (0.9, 293.7, 1.5)), 2.2, 0.35, 2200)


def rome_field_horn_low():
    """Theirs, across the valley."""
    return room(band(call((0, 155.6, 0.7), (0.75, 116.5, 1.7)), high=1100), 3, 0.8, 1200)


def drum(pitch, seconds=0.6):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.25), seconds), 0.32) + decay(band(noise(seconds), 200, 1500), 0.05) * 0.5


def rome_field_drum():
    return room(mix(1.0, (0, drum(74), 1), (0.24, drum(74), 0.6), (0.36, drum(78), 0.7), (0.6, drum(70), 1)), 1.4, 0.3, 1800)


def rome_field_drum_one():
    return room(drum(72, 0.7), 1.2, 0.3, 1600)


def rome_field_march():
    """A model legion pushed across the table: a slide of wood and small feet."""
    x = band(noise(0.55), 300, 2200) * np.interp(times(0.55), [0, 0.1, 0.45, 0.55], [0, 0.5, 0.35, 0])
    return x + mix(0.55, *[(0.05 + i * 0.085, ring(dice.uniform(900, 1300), WOOD, 0.08), 0.5) for i in range(5)])


def rome_field_clash():
    return room(mix(0.7, *[(0.02 + i * 0.045 + dice.random() * 0.02, ring(dice.uniform(1500, 3400), METAL, 0.3), dice.uniform(0.25, 0.7)) for i in range(5)],
                    *[(i * 0.06, ring(dice.uniform(420, 700), WOOD, 0.12), 0.9) for i in range(4)]), 0.5, 0.2)


def rome_field_fall():
    return mix(0.5, *[(0.02 + i * 0.06, ring(dice.uniform(500, 1100), WOOD, 0.15), 0.9 - i * 0.12) for i in range(6)])


def voices(seconds, count, low, high):
    """A crowd, too far off for words: throats, each with two bands of a vowel."""
    out = silence(seconds)
    for _ in range(count):
        t = times(seconds)
        pitch = dice.uniform(low, high) * np.interp(t, [0, seconds * 0.3, seconds], [0.9, 1.12, 0.92]) * (1 + 0.01 * np.sin(2 * np.pi * dice.uniform(4, 6) * t))
        buzz = 2 * ((np.cumsum(pitch) / RATE + dice.random()) % 1) - 1
        start = dice.uniform(0, 0.25) * seconds
        swell = np.interp(t, [0, start, start + 0.2 * seconds, 0.75 * seconds, seconds], [0, 0, 1, 0.7, 0])
        vowel = dice.uniform(0.9, 1.12)
        out += (band(buzz, 560 * vowel, 860 * vowel) + 0.5 * band(buzz, 1000 * vowel, 1350 * vowel)) * swell
    return out


def rome_field_cheer():
    """Shouting for joy, half a mile away."""
    return room(band(voices(3.2, 26, 120, 260), 150, 1700), 2.6, 0.9, 1300)


def rome_field_alarum():
    """Low alarums: voices, metal and drums under the hill."""
    x = band(voices(5, 14, 90, 170), 120, 900) * 0.7
    parts = [(dice.uniform(0, 4.3), band(ring(dice.uniform(900, 2400), METAL, 0.3), high=2200), dice.uniform(0.1, 0.5)) for _ in range(26)]
    return room(mix(5, (0, x, 1), *parts, *[(i * 0.62, band(drum(66), high=400), 1.6) for i in range(8)]), 2.6, 0.8, 1100)


def loop_rome_field_wind():
    """Wind over open ground, and the grass in it."""
    slow = np.interp(times(14), np.linspace(0, 14, 15), dice.uniform(0.25, 1, 15))
    x = band(noise(14), 90, 420) * slow + band(noise(14), 1800, 6000) * slow ** 3 * 0.1
    return seamless(x, 2.0)


def rome_field_crow():
    """One caw."""
    n = 0.34
    pitch = np.interp(times(n), [0, 0.05, n], [430, 560, 380])
    rasp = np.sign(sine(pitch, n)) * (0.6 + 0.4 * sine(71, n)) + noise(n) * 0.5
    return room(shape(band(rasp, 900, 3300), 0.02, 0.12), 1.4, 0.3)


def rome_field_wings():
    return mix(0.9, *[(i * 0.12, shape(band(noise(0.1), 250, 2200), 0.03, 0.05), 0.9 - i * 0.08) for i in range(7)])


def rome_field_stylus():
    """A point pressed into wax, with a small click of the wood under it."""
    return mix(0.25, (0, shape(band(noise(0.09), 900, 3500), 0.02, 0.04), 0.4), (0.08, ring(1250, WOOD, 0.1), 1))


def rome_field_cloth():
    return shape(band(noise(0.8), 200, 2600) * np.interp(times(0.8), [0, 0.1, 0.3, 0.5, 0.8], [0, 1, 0.3, 0.7, 0]), 0.02, 0.2)


def rome_field_banner():
    """A heavy cloth snapping, and a pole set down."""
    return mix(0.9, *[(i * 0.11, shape(band(noise(0.09), 180, 1600), 0.01, 0.05), 0.8) for i in range(4)], (0.55, decay(band(noise(0.2), 60, 500), 0.12), 1.6))


def rome_field_sword():
    """A blade set in the ground, gently."""
    return mix(1.4, (0, shape(band(noise(0.25), 200, 1800), 0.05, 0.1), 0.8), (0.14, ring(1130, METAL, 1.2) * 0.25, 0.6), (0.1, decay(band(noise(0.2), 60, 300), 0.1), 1.5))


def rome_field_hinge():
    return shape(sine(np.interp(times(0.5), [0, 0.2, 0.5], [180, 260, 210]) * (1 + 0.1 * band(noise(0.5), high=60) * 8), 0.5) * band(noise(0.5), 100, 900) * 3, 0.03, 0.15)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_field", "loop_rome_field"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.6 if name.startswith("loop") else 0.75)
        print(name)
