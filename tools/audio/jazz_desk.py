#!/usr/bin/env python3
"""Makes the sounds of the arranger's room at the Lull: jazz_desk_* in art/sounds.

  tools/audio/jazz_desk.py          Make whatever is missing
  tools/audio/jazz_desk.py tick     Make these again, by the part after jazz_desk_
"""
import sys

from synth import *


def pencil():
    x = band(noise(0.16), 1500, 6500) * (0.6 + 0.4 * np.sin(np.linspace(0, 30, int(0.16 * RATE))))
    return shape(x, 0.02, 0.07)


def eraser():
    x = silence(0.5)
    for i in range(4):
        x += mix(0.5, (i * 0.11, shape(band(noise(0.1), 500, 2600), 0.03, 0.04), 0.7))
    return x


def tick():
    return mix(0.12, (0, ring(1500, WOOD, 0.1), 0.8), (0, decay(band(noise(0.03), 900, 5000), 0.012), 0.6))


def tock():
    return mix(0.12, (0, ring(1180, WOOD, 0.1), 0.8), (0, decay(band(noise(0.03), 700, 4000), 0.012), 0.6))


def fork():
    """An A. He keeps it where he can see it."""
    t = times(6)
    hum = np.sin(2 * np.pi * 440 * t) * np.exp(-t * 0.75) + np.sin(2 * np.pi * 2750 * t) * np.exp(-t * 9) * 0.25
    return shape(hum, 0.002, 0.8)


def sharpen():
    x = silence(1.3)
    for i in range(5):
        x += mix(1.3, (i * 0.24, shape(band(noise(0.22), 700, 3800) * (0.55 + 0.45 * np.sign(np.sin(np.linspace(0, 90, int(0.22 * RATE))))), 0.05, 0.08), 0.8))
    return x


def crumple():
    return mix(0.8, *[(0.7 * dice.random() ** 1.3, decay(band(noise(0.05), 1200, 8000), 0.02), 0.2 + 0.8 * dice.random()) for _ in range(46)])


def stamp():
    return mix(0.35, (0, decay(sine(slide(170, 70, 0.15), 0.15), 0.1), 0.8), (0, decay(band(noise(0.1), 200, 2400), 0.05), 0.7), (0.16, shape(band(noise(0.08), 900, 3000), 0.02, 0.03), 0.2))


def wheel():
    return mix(0.3, (0, decay(band(noise(0.05), 900, 3500), 0.02), 0.7), (0.03, shape(band(noise(0.22), 500, 1800), 0.04, 0.1), 0.35))


def drawer():
    return mix(0.7, (0, shape(band(noise(0.55), 160, 1100), 0.08, 0.2), 0.7), (0.5, decay(band(noise(0.15), 80, 600), 0.08), 0.9))


def pour():
    x = band(noise(1.8), 400, 2600) * (0.6 + 1.6 * np.abs(band(noise(1.8), high=14)))
    glug = sine(slide(260, 520, 1.8) + 40 * np.sin(np.linspace(0, 110, int(1.8 * RATE))), 1.8) * 0.18
    return shape(x + glug, 0.1, 0.3)


def sip():
    x = band(noise(0.5), 900, 4200) * (0.5 + 0.5 * np.sign(sine(slide(26, 40, 0.5), 0.5)))
    return shape(x, 0.08, 0.12)


def chalk():
    x = silence(0.9)
    for i in range(6):
        x += mix(0.9, (i * 0.14 + dice.random() * 0.03, mix(0.12, (0, decay(band(noise(0.03), 900, 5000), 0.015), 0.9), (0.01, shape(band(noise(0.09), 2200, 6500), 0.01, 0.04), 0.35)), 0.8))
    return x


def send():
    """Paper slid across a stand, and a chair or two pulled in."""
    return room(mix(1.4, (0, shape(band(noise(0.5), 800, 5000), 0.1, 0.2), 0.5), (0.5, decay(band(noise(0.2), 120, 900), 0.08), 0.7), (0.8, shape(band(noise(0.3), 200, 700), 0.05, 0.15), 0.35)), 0.6, 0.2)


SOUNDS = {"jazz_desk_" + n: f for n, f in list(globals().items()) if callable(f) and getattr(f, "__module__", "") == "__main__"}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        wanted = [w for w in sys.argv[1:] if name.endswith("_" + w)]
        if wanted or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
