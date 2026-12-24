#!/usr/bin/env python3
"""Makes the sounds of the recording booth at the Lull: jazz_booth_* in art/sounds.

  tools/audio/jazz_booth.py          Make whatever is missing
  tools/audio/jazz_booth.py relay    Make these again, by the part after jazz_booth_
"""
import sys

from synth import *


def click(pitch=1800, seconds=0.05):
    return decay(band(noise(seconds), pitch * 0.5, pitch * 2.2), seconds * 0.5)


def loop_motor():
    """A heavy platter and its rubber wheel."""
    t = times(4)
    x = band(noise(4), 40, 190) * 0.8 + np.sin(2 * np.pi * 60 * t) * 0.16 + np.sin(2 * np.pi * 120 * t) * 0.05
    return seamless(x * (1 + 0.16 * np.sin(2 * np.pi * 1.25 * t)), 0.6)


def loop_cutting():
    """Lacquer coming away in one long thread."""
    t = times(4)
    x = band(noise(4), 2600, 8200) * 0.5 + band(noise(4), 900, 2000) * 0.16
    return seamless(x * (1 + 0.2 * np.sin(2 * np.pi * 1.25 * t)), 0.6)


def loop_wire():
    t = times(3)
    return seamless(band(noise(3), 300, 1500) * 0.2 + np.sin(2 * np.pi * 120 * t) * 0.09 + np.sin(2 * np.pi * 31 * t) * band(noise(3), 200, 700) * 0.3, 0.5)


def loop_line():
    return seamless(band(noise(4), 400, 3000) * 0.4 * (1 + band(noise(4), high=3) * 9) + sine(1000, 4) * 0.01, 0.6)


def loop_amp():
    t = times(3)
    return np.sin(2 * np.pi * 120 * t) * 0.5 + np.sin(2 * np.pi * 60 * t) * 0.3 + np.sin(2 * np.pi * 240 * t) * 0.12


def drop():
    return mix(0.7, (0, decay(sine(slide(130, 62, 0.25), 0.25), 0.18), 0.7), (0.0, click(1400, 0.06), 0.5), (0.05, shape(band(noise(0.6), 2400, 8000), 0.05, 0.4), 0.3))


def lift():
    return mix(0.6, (0, shape(band(noise(0.18), 2600, 9000), 0.01, 0.12), 0.4), (0.12, ring(720, METAL, 0.3), 0.35), (0.14, click(1200), 0.5))


def brush():
    x = silence(0.7)
    for i in range(3):
        x += mix(0.7, (i * 0.19, shape(band(noise(0.17), 1800, 7000), 0.05, 0.08), 0.7 - i * 0.12))
    return x


def snarl():
    return mix(0.5, *[(0.02 + 0.45 * dice.random(), decay(band(noise(0.02), 2500, 9000), 0.01), 0.3 + 0.6 * dice.random()) for _ in range(26)])


def blank():
    """A disc set down on felt."""
    return mix(0.6, (0, ring(610, [(1, 1, 0.12), (1.52, 0.6, 0.1), (2.3, 0.4, 0.07)], 0.3), 0.35), (0.02, decay(band(noise(0.2), 90, 600), 0.12), 0.9), (0.26, decay(band(noise(0.15), 120, 900), 0.07), 0.4))


def label():
    """Paper pressed down with a thumb."""
    return mix(0.7, (0, shape(band(noise(0.35), 1200, 6000), 0.08, 0.15), 0.3), (0.36, decay(band(noise(0.2), 80, 700), 0.1), 0.9))


def gold():
    notes = [(0, 58), (0.12, 62), (0.24, 65), (0.36, 70), (0.5, 74)]
    return room(mix(3.2, *[(t, vibes(n, 2.6, 0.5), 0.6) for t, n in notes]), 1.2, 0.3)


def needle():
    return mix(0.7, (0, decay(sine(slide(150, 70, 0.2), 0.2), 0.12), 0.8), (0.02, decay(band(noise(0.5), 900, 5000), 0.2), 0.35), (0.3, click(2600, 0.02), 0.3), (0.46, click(3000, 0.02), 0.2))


def sleeve():
    return shape(band(noise(0.45), 700, 4200) * (0.5 + 0.5 * np.sin(np.linspace(0, 9, int(0.45 * RATE)))), 0.08, 0.2)


def break_():
    parts = [(0, decay(band(noise(0.1), 300, 5000), 0.05), 1)]
    parts += [(0.03 + dice.random() ** 2 * 0.7, ring(dice.uniform(700, 2300), [(1, 1, 0.05), (1.6, 0.5, 0.04)], 0.15), 0.5 * dice.random()) for _ in range(16)]
    return mix(1.1, *parts)


def switch():
    return mix(0.25, (0, click(1500, 0.05), 0.9), (0.03, ring(420, METAL, 0.1), 0.25), (0.075, click(1000, 0.05), 0.6))


def relay():
    return mix(0.2, (0, click(2400, 0.03), 0.8), (0.018, click(1700, 0.04), 0.6))


def knob():
    return mix(0.12, (0, click(1300, 0.04), 0.6), (0.02, decay(sine(210, 0.05), 0.04), 0.4))


def talkback():
    return mix(0.6, (0, click(1200, 0.05), 0.8), (0.04, shape(band(noise(0.5), 400, 3000), 0.02, 0.3), 0.14))


def phones():
    return mix(0.6, (0, shape(band(noise(0.25), 300, 2200), 0.05, 0.1), 0.5), (0.22, ring(900, METAL, 0.2), 0.25), (0.3, decay(band(noise(0.15), 80, 500), 0.08), 0.6))


def tube_():
    return mix(0.45, (0, ring(2900, GLASS, 0.3), 0.18), (0.02, shape(band(noise(0.1), 1500, 5000), 0.02, 0.05), 0.4), (0.12, click(1300, 0.05), 0.8))


def solder():
    return shape(band(noise(1.6), 3500, 11000) * (0.35 + 0.65 * np.abs(band(noise(1.6), high=22)) * 6), 0.02, 0.8)


def mumble():
    """One syllable of a voice that has been on a wire."""
    t = times(0.11)
    buzz = np.sign(np.sin(2 * np.pi * 128 * t)) * 0.5
    return shape(band(buzz, 420, 900) + band(buzz, 1100, 2300) * 0.6, 0.015, 0.04)


def reply_all():
    """Seven of the band, one note each, and a trumpet who was late."""
    who = [(piano, 58), (bass, 34), (None, 0), (pluck, 58), (clarinet, 65), (clarinet, 53), (organ, 46)]
    parts = [(i * 0.3, (decay(band(noise(0.3), 3000, 9000), 0.2) if f is None else f(n, 0.5, 0.6)), 0.7) for i, (f, n) in enumerate(who)]
    return room(mix(4.4, *parts, (3.2, muted_trumpet(70, 0.8, 0.6), 0.7)), 0.9, 0.25)


def reply_drums():
    return room(shape(band(noise(1.6), 4200, 12000), 0.02, 1.4) * np.exp(-times(1.6) * 2.6) * 0.8, 0.8, 0.2)


SOUNDS = {("jazz_booth_" if not n.startswith("loop_") else "loop_jazz_booth_") + n.removeprefix("loop_").strip("_"): f for n, f in list(globals().items())
          if callable(f) and getattr(f, "__module__", "") == "__main__" and n not in ("click",)}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        wanted = [w for w in sys.argv[1:] if name.endswith("_" + w)]
        if wanted or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
