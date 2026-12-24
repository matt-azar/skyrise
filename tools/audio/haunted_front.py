#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's yard, hall, gallery and scaffold.

  tools/audio/haunted_front.py                      Make whatever is missing
  tools/audio/haunted_front.py haunted_front_gate   Make these again
"""
import sys

from synth import *


def creak(low, high, seconds, rough=1.0):
    """Wood or iron that sticks and slips: a buzz that slides in pitch, through a body."""
    t = times(seconds)
    rate = low + (high - low) * np.sin(np.pi * np.linspace(0, 1, len(t)) ** 0.8) * (1 + 0.15 * np.sin(2 * np.pi * 3.1 * t))
    phase = np.cumsum(rate) / RATE
    pulses = np.where(np.diff(np.floor(phase), prepend=0) > 0, 1.0, 0.0) * dice.uniform(0.5, 1, len(t))
    body = band(pulses, 300, 900) + 0.7 * band(pulses, 1100, 2100) + 0.25 * rough * band(pulses, 2600, 5000)
    return shape(body / np.max(np.abs(body)), 0.05, 0.2)


def haunted_front_gate():
    return room(mix(2.3, (0, creak(60, 210, 1.7, 1.6), 0.9), (1.75, ring(330, METAL, 0.5), 0.6), (1.75, decay(band(noise(0.08), 300, 3000), 0.03), 0.6)), 1.0, 0.25)


def haunted_front_shutter():
    return mix(1.4, (0, creak(35, 95, 1.0), 0.8), (1.05, ring(170, WOOD, 0.2), 0.9), (1.05, decay(band(noise(0.08), 200, 1800), 0.03), 0.6))


def haunted_front_creak():
    return creak(22, 60, 1.3, 0.6)


def haunted_front_knock():
    hit = lambda g: (0, mix(0.4, (0, ring(145, WOOD, 0.3), 1), (0, ring(820, METAL, 0.12), 0.35), (0, decay(band(noise(0.06), 150, 1500), 0.02), 0.7)), g)
    one = [mix(0.4, hit(g)) for g in (0.8, 0.9, 1.0)]
    return room(mix(1.6, (0, one[0], 0.8), (0.42, one[1], 0.9), (0.84, one[2], 1)), 0.8, 0.2)


def haunted_front_answer():
    hit = mix(0.5, (0, ring(98, WOOD, 0.4), 1), (0, decay(band(noise(0.08), 80, 600), 0.03), 0.8))
    return room(mix(2.8, (0, hit, 0.7), (0.75, hit, 0.85), (1.6, hit, 1)), 1.6, 0.4, 1200)


def haunted_front_bell():
    x = silence(2.6)
    for i in range(11):
        x += mix(2.6, (0.11 * i + 0.01 * dice.random(), ring(1870 + 25 * (i % 2), [(1, 1, 0.9), (2.4, 0.5, 0.5), (3.9, 0.3, 0.25)], 0.9), 0.95 ** i * (1 - i * 0.07)))
    return x


def haunted_front_flap():
    return mix(0.5, (0, creak(150, 260, 0.2), 0.3), (0.2, ring(900, METAL, 0.18), 0.9), (0.2, decay(band(noise(0.05), 400, 4000), 0.015), 0.7), (0.29, ring(860, METAL, 0.12), 0.3))


def haunted_front_little_bell():
    return mix(1.8, *[(at, ring(3150, [(1, 1, 0.9), (2.7, 0.4, 0.4), (5.1, 0.2, 0.15)], 1.0), g) for at, g in ((0, 0.7), (0.22, 0.5), (0.47, 0.8))])


def haunted_front_spade():
    return mix(1.2, (0, ring(610, METAL, 0.9), 0.9), (0, decay(band(noise(0.12), 500, 6000), 0.04), 0.7), (0.1, decay(band(noise(0.4), 1500, 7000), 0.12), 0.2))


def haunted_front_cloth():
    x = band(noise(0.9), 300, 3500) * (0.55 + 0.45 * band(noise(0.9), None, 9) / 0.02).clip(0, 1.5)
    return shape(x, 0.12, 0.4)


def haunted_front_windlass():
    return mix(2.4, *[(i * 0.16, mix(0.15, (0, ring(480 + 60 * (i % 2), METAL, 0.09), 0.7), (0, decay(band(noise(0.04), 300, 3000), 0.012), 0.7)), 0.8) for i in range(14)], (0, creak(25, 50, 2.3), 0.25))


def haunted_front_rivet():
    x = [(0.9 + d, ring(p, METAL, 0.25), g) for d, p, g in ((0, 1900, 0.5), (0.35, 2100, 0.35), (0.55, 2050, 0.2), (0.66, 2150, 0.12))]
    return room(mix(2.4, *x), 1.6, 0.5)


def haunted_front_thirteen():
    stroke = ring(147, [(1, 1, 2.8), (2.0, 0.6, 2.0), (2.98, 0.5, 1.3), (4.17, 0.3, 0.8), (5.4, 0.2, 0.4)], 3.0)
    hits = [(i * 1.15, stroke, 0.55 + 0.03 * i) for i in range(12)]
    return room(mix(19.0, *hits, (14.9, ring(98, [(1, 1, 3.6), (2.0, 0.6, 2.6), (2.76, 0.6, 1.8), (4.1, 0.3, 0.9)], 3.8), 1.1)), 1.8, 0.3)


def haunted_front_pop():
    return mix(0.4, (0, decay(sine(slide(300, 700, 0.08), 0.08), 0.06), 0.8), (0.0, decay(band(noise(0.05), 800, 6000), 0.02), 0.4))


def loop_haunted_front_moon():
    x = sine(120, 3.0) * 0.5 + sine(240, 3.0) * 0.3 + sine(360, 3.0) * 0.12 + band(noise(3.0), 2000, 5000) * 0.05
    return seamless(x)


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("haunted_front", "loop_haunted_front")) and (name in sys.argv[1:] or not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), 0.6)
            print(name)
