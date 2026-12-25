#!/usr/bin/env python3
"""Makes the sounds of Mercury's pond: art/sounds/d88_*.ogg and loop_d88_*.ogg

  python3 tools/audio/finale_d88.py [NAME...]
"""
import sys

from synth import *

SOFT = [(1, 1, 2.4), (2.003, 0.32, 1.4), (3.01, 0.10, 0.8), (5.4, 0.04, 0.25)]
BOWL = [(1, 1, 7.0), (1.004, 0.7, 7.5), (2.71, 0.55, 4.5), (2.722, 0.35, 4.2), (5.15, 0.3, 2.4), (8.3, 0.14, 1.1), (12.1, 0.06, 0.5)]
SCALE = [293.66, 329.63, 369.99, 440.0, 493.88, 587.33, 659.26, 739.99] # D, with neither a fourth nor a seventh.


def swell(x, up, down):
    t = np.arange(len(x)) / RATE
    return x * np.clip(t / up, 0, 1) ** 1.5 * np.clip((len(x) / RATE - t) / down, 0, 1) ** 1.5


def drop(pitch):
    n = 0.16
    return decay(sine(slide(pitch * 0.8, pitch * 1.6, n, 0.6), n), 0.11, 0.004)


def touch(i):
    p = SCALE[[0, 3, 5, 2, 4][i]] * 2
    return room(mix(2.4, (0, drop(620 + 90 * i), 0.35), (0.03, ring(p, SOFT, 2.2), 0.6)), 3.2, 0.7, 3000)


def stone(i):
    """A step on the path, or a stone that is laid: glass, touched softly, over a low note."""
    p = SCALE[i]
    return room(mix(3.0, (0, ring(p, SOFT, 3.0), 0.8), (0.0, ring(p * 2, [(1, 0.4, 1.2), (2.32, 0.12, 0.5)], 2.0), 0.6), (0, decay(sine(p / 2, 2.0), 1.6, 0.03), 0.3)), 3.4, 0.7, 3500)


def bowl():
    x = ring(207.0, BOWL, 9.0, 0.0006)
    knock = decay(band(noise(0.05), 600, 5000), 0.02)
    return room(mix(9.0, (0, knock, 0.5), (0, x, 1.0)), 3.5, 0.6, 5000)


def turned():
    """Small brass wheels, and thin rings that hum as they go round."""
    s = 5.2
    out = silence(s)
    t = 0.0
    while t < s - 0.6:
        x = ring(dice.uniform(2300, 3100), [(1, 1, 0.03), (1.7, 0.5, 0.02)], 0.06)
        i = int(t * RATE)
        out[i:i + len(x)] += x * dice.uniform(0.25, 0.5) * (1 - t / s)
        t += 0.07 + 0.11 * (t / s) ** 2
    hum = swell(sum(sine(p * (1 + 0.002 * np.sin(times(s) * 3)), s) for p in (587.3, 881.0, 1174.0)) * 0.12, 1.2, 3.0)
    return room(out * 0.5 + hum, 2.6, 0.5, 4500)


def voices(chord, s, vowel=(500, 1100), slow_=0.25):
    """Many far voices on open vowels: sines with a little drift, through two soft bands."""
    out = silence(s)
    for p in chord:
        for _ in range(5):
            f = p * (1 + 0.0035 * np.sin(2 * np.pi * dice.uniform(0.08, 0.3) * times(s) + dice.uniform(0, 6)) + dice.uniform(-0.002, 0.002))
            phase = 2 * np.pi * np.cumsum(f) / RATE + dice.uniform(0, 6)
            x = sum(np.sin(phase * k) / k ** 1.4 for k in range(1, 7))
            out += x * (0.7 + 0.3 * np.sin(2 * np.pi * slow_ * dice.uniform(0.3, 1) * times(s) + dice.uniform(0, 6)))
    return 0.6 * band(out, None, vowel[0]) + 0.5 * band(out, vowel[0], vowel[1])


def dome():
    s = 9.0
    rise = silence(s)
    for i, p in enumerate((146.8, 220, 293.7, 440, 587.3, 740, 880)):
        x = swell(voices([p], s - i * 0.8, (900, 2400)), 1.4, 4.0)
        n = int(i * 0.8 * RATE)
        rise[n:n + len(x)] += x[: len(rise) - n] * 0.16
    bells = mix(s, *[(0.8 * i + 0.1, ring(p * 2, SOFT, 3.0), 0.5) for i, p in enumerate(SCALE[:7])])
    return room(rise + bells * 0.8, 4.5, 0.8, 5000)


def hush():
    s = 3.5
    return room(swell(band(noise(s), 200, 900) * 0.3 + voices([146.8, 220], s) * 0.12, 0.5, 2.8), 3.0, 0.6, 1800)


def pond():
    s = 26
    return seamless(voices([73.4, 110, 146.8, 220], s, (400, 800), 0.1) * 0.5 + 0.10 * band(noise(s), 100, 500), 4)


def near():
    """What is heard while they come: higher, and as if from under the water."""
    s = 22
    shimmer = sum(sine(p * (1 + 0.001 * np.sin(times(s) * q)), s) * (0.5 + 0.5 * np.sin(2 * np.pi * times(s) * q * 0.07 + q)) for p, q in ((587.3, 1.1), (740, 1.7), (880, 2.3), (1174.7, 1.3))) * 0.10
    return seamless(voices([293.7, 370, 440], s, (700, 1500), 0.2) * 0.4 + shimmer, 3)


def breath():
    s = 1.3
    return shape(band(noise(s), 500, 3500) * np.interp(times(s), [0, 0.15, 0.6, s], [0, 1, 0.5, 0]), 0.02, 0.2)


def leave():
    """Words that rise from a page: dry whispers, going up into small bells."""
    s = 5.0
    out = silence(s)
    for i in range(60):
        x = shape(band(noise(0.09), 2500, 8000), 0.02, 0.05) * dice.uniform(0.1, 0.4)
        n = int(dice.uniform(0, 3.4) * RATE)
        out[n:n + len(x)] += x
    return room(out * 0.5 + mix(s, *[(0.3 * i + 0.2, ring(SCALE[i % 8] * 4, SOFT, 1.5), 0.16) for i in range(11)]), 2.8, 0.6, 6000)


SOUNDS = {**{f"d88_touch_{i}": (lambda i=i: touch(i), 0.5) for i in range(5)}, **{f"d88_stone_{i}": (lambda i=i: stone(i), 0.6) for i in range(8)},
          "d88_bowl": (bowl, 0.8), "d88_turn": (turned, 0.6), "d88_dome": (dome, 0.8), "d88_hush": (hush, 0.5), "d88_breath": (breath, 0.4), "d88_leave": (leave, 0.5),
          "loop_d88_pond": (pond, 0.6), "loop_d88_near": (near, 0.6)}

if __name__ == "__main__":
    for name in sys.argv[1:] or SOUNDS:
        make, peak = SOUNDS[name]
        save(name, make(), peak)
        print(name)
