#!/usr/bin/env python3
"""Makes the sounds of the moon base's laboratory. Name some to make only those again."""
import sys

from synth import *


def _loop(x, seam=0.25):
    """Fades the end into the beginning, so that it repeats without a click."""
    n = int(seam * RATE)
    out = x[:-n].copy()
    ramp = np.linspace(0, 1, n)
    out[:n] = out[:n] * ramp + x[-n:] * (1 - ramp)
    return out


def _put(out, at, x, loud=1.0):
    i = int(at * RATE)
    out[i:i + len(x)] += x[: max(len(out) - i, 0)] * loud


def moon_lab_tongs():
    out = silence(0.5)
    _put(out, 0, ring(2100, [(1, 1, 0.12), (2.7, 0.5, 0.07), (4.3, 0.3, 0.04)], 0.3), 0.4)
    _put(out, 0.12, decay(band(noise(0.15), 300, 1800), 0.05), 0.8)
    return out


def moon_lab_rock():
    out = silence(0.45)
    for at, loud, low in ((0, 1, 240), (0.055, 0.45, 330), (0.1, 0.2, 420)):
        _put(out, at, decay(band(noise(0.2), low, low * 7), 0.045), loud)
        _put(out, at, decay(sine(low * 0.8, 0.2), 0.05), loud * 0.7)
    return out


def moon_lab_slide():
    out = silence(0.4)
    _put(out, 0, ring(3300, GLASS, 0.25), 0.25)
    _put(out, 0.09, ring(4100, GLASS, 0.25), 0.3)
    _put(out, 0.05, decay(band(noise(0.1), 3000, 9000), 0.06), 0.15)
    return out


def loop_moon_lab_saw():
    t = 2.4
    x = 0.45 * np.sign(sine(118, t)) * 0.3 + 0.4 * sine(946, t) + 0.25 * sine(1892, t) + 0.12 * sine(2838, t)
    x *= 1 + 0.12 * sine(23.75, t)
    return _loop(x + band(noise(t), 2500, 9000) * 0.35)


def loop_moon_lab_pump():
    out = silence(2.25)
    for i in range(9):
        _put(out, i * 0.25, decay(band(noise(0.24), 80, 600), 0.12) * 1.1 + decay(sine(62, 0.24), 0.14) * 0.9)
        _put(out, i * 0.25 + 0.12, decay(band(noise(0.1), 900, 3000), 0.05) * 0.22)
    return _loop(out + band(noise(2.25), 90, 250) * 0.2)


def moon_lab_air():
    x = band(noise(1.9), 700, 6000)
    return shape(x * np.linspace(1, 0, len(x)) ** 1.6, 0.02, 0.3)


def moon_lab_hammer():
    out = silence(0.7)
    _put(out, 0, ring(720, [(1, 1, 0.22), (2.76, 0.6, 0.12), (5.4, 0.3, 0.06)], 0.5), 0.7)
    _put(out, 0, decay(band(noise(0.1), 200, 3000), 0.03), 0.9)
    _put(out, 0.21, ring(740, [(1, 1, 0.1), (2.76, 0.5, 0.06)], 0.3), 0.25)
    return out


def loop_moon_lab_drum():
    out = silence(4.0)
    for i in range(8):
        _put(out, i * 0.5, decay(ring(1900 if i % 2 else 1650, WOOD, 0.1), 0.03), 0.5)
    return out + band(noise(4.0), 2500, 7000) * 0.02


def moon_lab_print():
    out = silence(1.7)
    for i in range(34):
        _put(out, i * 0.045, decay(band(noise(0.05), 700, 4500), 0.02), 0.6 + 0.3 * (i % 3 == 0))
    return out + shape(band(sine(130, 1.7) + noise(1.7) * 0.3, 90, 900) * 0.25, 0.05, 0.2)


def loop_moon_lab_picture():
    t = 4.0
    tone = 1500 + 420 * np.repeat(dice.random(int(t * 40)), RATE // 40 + 1)[: int(t * RATE)] - 150
    x = sine(tone, t) * 0.4 + band(noise(t), 500, 4000) * 0.22
    for i in range(int(t * 5)):
        _put(x, i / 5, shape(sine(1200, 0.012), 0.002, 0.004), 0.7)
    return _loop(band(x, 350, 3200), 0.05)


def loop_moon_lab_servo():
    t = 1.5
    return _loop((np.sign(sine(190, t)) * 0.25 + sine(760, t) * 0.2) * (0.75 + 0.25 * np.sign(sine(16, t))) + band(noise(t), 900, 2600) * 0.12, 0.1)


def loop_moon_lab_centrifuge():
    t = 3.0
    return _loop(sine(170, t) * 0.5 + sine(341, t) * 0.25 + sine(513, t) * 0.12 + band(noise(t), 200, 1400) * 0.4 * (1 + 0.2 * sine(8, t)))


def moon_lab_drawer():
    x = band(noise(0.42), 220, 2400) * np.hanning(int(0.42 * RATE)) * 0.6
    out = silence(0.55)
    _put(out, 0, x)
    _put(out, 0.36, decay(band(noise(0.15), 120, 1500), 0.04), 1.0)
    return out


def moon_lab_wipe():
    out = silence(1.4)
    for i in range(4):
        n = int(0.34 * RATE)
        _put(out, i * 0.33, band(noise(0.34), 600, 5200) * np.hanning(n), 0.5)
    return out


def moon_lab_swish(): # What comes up the arms and into the suit.
    n = int(0.45 * RATE)
    return band(noise(0.45), 250, 1400) * np.hanning(n) ** 2


def moon_lab_golf():
    out = silence(0.5)
    _put(out, 0, ring(980, [(1, 1, 0.09), (2.4, 0.7, 0.05), (4.9, 0.4, 0.03)], 0.3), 0.9)
    _put(out, 0, decay(band(noise(0.08), 500, 6000), 0.015), 1.0)
    _put(out, 0, decay(sine(150, 0.3), 0.09), 0.8)
    return out


def moon_lab_cup():
    out = silence(1.1)
    for i, at in enumerate((0, 0.16, 0.27, 0.35, 0.41, 0.45)):
        _put(out, at, ring(1250 + 40 * i, [(1, 1, 0.12), (2.9, 0.5, 0.07)], 0.3), 0.8 * 0.72 ** i)
    return out


def moon_lab_thump():
    out = silence(2.4)
    _put(out, 0, decay(sine(slide(70, 34, 1.4), 1.4), 0.7), 1.0)
    _put(out, 0, decay(band(noise(0.3), 60, 700), 0.07), 1.0)
    return out + decay(band(noise(2.4), 30, 110), 1.7) * 0.5


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("moon_lab_", "loop_moon_lab_")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            save(name, make())
            print(name)
