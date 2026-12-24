#!/usr/bin/env python3
"""Makes the sounds of the white room's passage, slab, bed and floor in art/sounds.

  tools/audio/white_room.py          Make whatever is missing
  tools/audio/white_room.py NAME     Make these again
"""
import sys

from synth import *


def drift(seconds, speed, low, high):
    """Slow wandering between two loudnesses."""
    points = max(4, int(seconds * speed) + 3)
    curve = np.interp(np.linspace(0, points - 1, int(seconds * RATE)), np.arange(points), dice.uniform(0, 1, points))
    return low + (high - low) * curve


def voice(pitch, seconds, vowel=(520, 1050, 2500)):
    """One held voice in a choir, never quite steady."""
    t = times(seconds)
    wobble = pitch * (1 + 0.004 * np.sin(2 * np.pi * dice.uniform(4.2, 5.6) * t + dice.uniform(0, 6)) + 0.004 * (drift(seconds, 0.8, -1, 1)))
    phase = 2 * np.pi * np.cumsum(wobble) / RATE
    x = sum(np.sin(k * phase + dice.uniform(0, 6)) / k ** 1.1 for k in range(1, 14) if k * pitch < 6000)
    return sum(band(x, f * 0.82, f * 1.18) * w for f, w in zip(vowel, (1.0, 0.5, 0.16))) + x * 0.04


def cluster(low, high, count, seconds, moving=0.35):
    """Many voices on neighboring notes, coming and going."""
    out = silence(seconds)
    for i in range(count):
        note = low + (high - low) * i / (count - 1) + dice.uniform(-0.25, 0.25)
        out += voice(hertz(note), seconds) * drift(seconds, moving, 0.05, 1.0)
    return out


def loop_white_room_slab():
    x = cluster(50, 74, 22, 17) + cluster(38, 45, 4, 17) * 1.2
    return seamless(room(x, 3.0, 0.7, 3500, tail=False), 3.0)


def loop_white_room_passage():
    t = times(13)
    low = sum(np.sin(2 * np.pi * f * t + i) * w for i, (f, w) in enumerate(((41.2, 1), (61.8, 0.6), (82.6, 0.5), (123.9, 0.25))))
    rush = band(noise(13), 180, 900) * drift(13, 0.7, 0.05, 0.5)
    glass = sum(sine(f, 13, i) * drift(13, 0.6, 0, 1) for i, f in enumerate((659.0, 743.0, 987.0, 1109.0, 1318.0))) * 0.05
    return seamless(low * drift(13, 0.5, 0.6, 1.0) * 0.5 + rush + glass, 2.5)


def loop_white_room_floor():
    """The hum of a great many lamps under glass."""
    t = times(8)
    x = sum(np.sin(2 * np.pi * 60 * k * t + k * k) * w for k, w in ((2, 1), (4, 0.35), (6, 0.2), (10, 0.08)))
    return seamless(x * drift(8, 0.4, 0.8, 1.0) + band(noise(8), 3000, 9000) * 0.05, 1.0)


def loop_white_room_breath():
    """Somebody old, asleep. 4.6 seconds each."""
    out = silence(13.8)
    for i in range(3):
        rise = band(noise(1.7), 500, 1900) * np.sin(np.linspace(0, np.pi, int(1.7 * RATE))) ** 1.6
        fall = band(noise(2.1), 260, 1100) * np.sin(np.linspace(0, np.pi, int(2.1 * RATE)) ** 0.9) ** 1.4
        rattle = 1 + 0.35 * np.sin(2 * np.pi * 27 * times(2.1))
        out += mix(13.8, (0.2 + i * 4.6, rise, 0.55), (2.1 + i * 4.6, fall * rattle, 0.8 + 0.1 * i))
    return out


def white_room_journey():
    long = 7.8
    t = times(long)
    share = t / long
    rush = band(noise(long), 200, 5000) * share ** 1.7 * 0.8
    climb = sum(sine(slide(f, f * 3.2, long, 2.2), long, i) for i, f in enumerate((55, 58.3, 82.4, 87.3, 110, 116.5))) * 0.16 * (0.3 + share)
    choir = cluster(45, 76, 16, long, 0.8) 
    choir = choir / np.max(np.abs(choir)) * share ** 1.2 * 0.8
    whole = (rush + climb + choir) * np.minimum(1, (long - t) / 0.35)
    return room(np.concatenate([whole, silence(0.4)]), 2.4, 0.5, 6000)


def white_room_stars():
    """A chord that takes most of a minute to finish opening."""
    long = 42
    t = times(long)
    out = silence(long)
    notes = [(0, 26, 1.0), (1, 38, 0.9), (4, 45, 0.8), (7, 50, 0.7), (10, 57, 0.7), (13, 62, 0.6), (16, 66, 0.6), (19, 69, 0.55), (22, 74, 0.5), (25, 78, 0.4), (28, 81, 0.35)]
    for start, note, loud in notes:
        length = long - start
        x = strings(note, length - 0.5, 1.0) + strings(note + 0.06, length - 0.5, 0.6)
        swell = np.minimum(times(len(x) / RATE) / 7.0, 1) ** 1.3
        n = min(len(swell), len(x))
        out += mix(long, (start, x[:n] * swell[:n], loud))
    for i in range(46):
        note = dice.choice([74, 78, 81, 86, 90, 93])
        out += mix(long, (dice.uniform(12, 37), ring(hertz(note), GLASS, 2.0), dice.uniform(0.03, 0.12)))
    out *= np.minimum(1, (long - t) / 9.0)
    return room(out, 3.2, 0.5, 6000)


def white_room_sheets():
    x = band(noise(0.9), 500, 5200) * np.abs(drift(0.9, 14, 0, 1)) * np.sin(np.linspace(0, np.pi, int(0.9 * RATE)))
    return x + band(noise(0.9), 60, 200) * np.exp(-times(0.9) * 8) * 1.5


QUIET = {"loop_white_room_floor": 0.35}
MADE = [f for name, f in list(globals().items()) if name.startswith(("white_room_", "loop_white_room_"))]
if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), QUIET.get(name, 0.7))
            print(name)
