#!/usr/bin/env python3
"""Makes the sounds of the hospital's lobby and wheelchair: tools/audio/hospital_front.py"""
from synth import *


def loop_hospital_front_roll():
    """Rubber tires on linoleum, a tick from the caster at each turn."""
    n = 3.0
    x = band(noise(n + 1), 60, 420) * 0.8 + band(noise(n + 1), 900, 2200) * 0.1
    x = seamless(x, 1.0)
    t = np.arange(len(x)) / RATE
    x = x * (0.85 + 0.15 * np.sin(2 * np.pi * t * 2 / (len(x) / RATE)))
    for i in range(6):
        tick = decay(band(noise(0.05), 700, 2600), 0.018) * 0.22
        at = int(i * len(x) / 6)
        x[at:at + len(tick)] += tick[:len(x) - at]
    return x


def hospital_front_stroke():
    """Palms on a steel rim, then letting go."""
    rub = band(noise(0.34), 350, 2400) * np.sin(np.linspace(0, np.pi, len(times(0.34)))) ** 1.5
    return mix(0.45, (0, rub, 0.5), (0.0, decay(band(noise(0.08), 120, 700), 0.03), 0.5), (0.31, ring(1450, METAL, 0.12), 0.06))


def hospital_front_bump():
    return mix(0.5, (0, decay(band(noise(0.3), 50, 320), 0.06), 1.0), (0.0, ring(410, METAL, 0.35), 0.22), (0.03, decay(band(noise(0.1), 800, 3000), 0.02), 0.25))


def hospital_front_squeak():
    pitch = slide(1350, 1720, 0.16) + 40 * np.sin(2 * np.pi * 31 * times(0.16))
    return shape(sine(pitch, 0.16) * 0.6 + sine(pitch * 2.01, 0.16) * 0.2, 0.03, 0.06)


def hospital_front_morning():
    """A soft chord that opens slowly, like a curtain."""
    out = []
    for i, (hz, loud) in enumerate(((130.8, .5), (196.0, .42), (261.6, .36), (329.6, .3), (392.0, .24), (493.9, .16), (587.3, .13))):
        t = times(11.0)
        swell = np.clip((t - i * 0.55) / 3.0, 0, 1) ** 1.5 * np.clip((11.0 - t) / 4.5, 0, 1) ** 1.3
        wave = sum(np.sin(2 * np.pi * hz * k * (1 + d) * t + k + d * 900) / k ** 2.2 for k in (1, 2, 3) for d in (-0.0011, 0.0013))
        out.append((0, wave * swell, loud * 0.5))
    return room(mix(11.0, *out), 2.5, 0.4)


def bird(rng, kind):
    """One phrase: a few whistles that bend."""
    notes = []
    at = 0.0
    base = {"robin": 2600, "wren": 4300, "thrush": 2100, "sparrow": 3700}[kind]
    for _ in range({"robin": 5, "wren": 12, "thrush": 4, "sparrow": 3}[kind]):
        long = {"robin": 0.17, "wren": 0.055, "thrush": 0.26, "sparrow": 0.09}[kind] * rng.uniform(0.8, 1.25)
        a, z = base * rng.uniform(0.82, 1.2), base * rng.uniform(0.82, 1.2)
        t = times(long)
        pitch = np.linspace(a, z, len(t)) + base * 0.05 * np.sin(2 * np.pi * rng.uniform(9, 26) * t)
        notes.append((at, shape(sine(pitch, long), 0.012, 0.03), rng.uniform(0.5, 1.0)))
        at += long + {"robin": 0.06, "wren": 0.012, "thrush": 0.12, "sparrow": 0.1}[kind]
    return mix(at + 0.1, *notes)


def loop_hospital_front_morning():
    """Birds on a roof, near and far, and hardly any air."""
    rng = np.random.default_rng(39)
    length = 24.0
    placed = []
    for i in range(30):
        kind = ["robin", "wren", "thrush", "sparrow", "robin"][int(rng.integers(5))]
        one = bird(rng, kind)
        far = rng.uniform(0.1, 1.0)
        if far < 0.4:
            one = band(one, None, 3200)
        placed.append((rng.uniform(0, length - 3.0), one, far * 0.4))
    x = room(mix(length, *placed), 1.6, 0.35, tail=False)
    return seamless(x[:int(length * RATE)] + band(noise(length), 200, 900)[:int(length * RATE)] * 0.012, 1.0)


if __name__ == "__main__":
    save("loop_hospital_front_roll", loop_hospital_front_roll(), 0.5)
    save("hospital_front_stroke", hospital_front_stroke(), 0.45)
    save("hospital_front_bump", hospital_front_bump(), 0.7)
    save("hospital_front_squeak", hospital_front_squeak(), 0.3)
    save("hospital_front_morning", hospital_front_morning(), 0.5)
    save("loop_hospital_front_morning", loop_hospital_front_morning(), 0.5)
