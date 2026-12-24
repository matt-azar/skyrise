#!/usr/bin/env python3
"""Makes the sounds of the three earlier tries at the white room, in art/sounds.

  tools/audio/white_room_attempts.py          Make whatever is missing
  tools/audio/white_room_attempts.py NAME     Make these again
"""
import sys

from synth import *

GLASS = [(1, 1, 1.0), (2.32, 0.5, 0.7), (4.25, 0.3, 0.4), (6.63, 0.16, 0.25), (9.38, 0.08, 0.15)]


def wander(seconds, speed, low, high):
    points = max(4, int(seconds * speed) + 3)
    return low + (high - low) * np.interp(np.linspace(0, points - 1, int(seconds * RATE)), np.arange(points), dice.uniform(0, 1, points))


def thud(pitch, seconds, dull=900):
    return decay(sine(slide(pitch * 1.7, pitch, seconds, 0.4), seconds), seconds * 0.8) + decay(band(noise(seconds), 120, dull), seconds * 0.35) * 0.6


def creak(seconds, pitch, speed):
    """Wood or metal that sticks and slips."""
    pulses = np.cumsum(wander(seconds, 5, pitch * 0.6, pitch * 1.4)) / RATE
    clicks = np.diff(np.floor(pulses), prepend=0) * dice.uniform(0.4, 1.0, len(pulses))
    body = sum(band(clicks, f * 0.93, f * 1.07) * w for f, w in ((310, 1), (742, 0.8), (1330, 0.5), (2480, 0.25)))
    return body * np.sin(np.linspace(0, np.pi, len(body))) ** 0.5 * wander(seconds, speed, 0.3, 1)


def white_room_attempts_knock():
    """A block of something that is not quite a material."""
    hit = thud(172, 0.16, 1400) + ring(431, [(1, 0.4, 0.05), (1.7, 0.3, 0.04), (2.6, 0.15, 0.03)], 0.2)[: int(0.16 * RATE)]
    return room(mix(0.5, (0.0, hit, 1.0), (0.17, hit, 0.8)), 0.5, 0.2, 2500)


def white_room_attempts_place():
    return room(thud(128, 0.18, 1100), 0.5, 0.25, 2200)


def white_room_attempts_think():
    hum = sine(slide(90, 220, 0.7, 1.6), 0.7) + 0.4 * sine(slide(180, 440, 0.7, 1.6), 0.7)
    return room(mix(0.9, (0.0, shape(hum, 0.25, 0.1), 1.0), (0.62, ring(660, [(1, 1, 0.3), (2, 0.3, 0.2)], 0.17), 0.7)), 0.7, 0.3)


def white_room_attempts_ring():
    """One ring, as described by somebody who had only read about it."""
    t = times(1.5)
    beat = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 19 * t))
    bell = sum(np.sin(2 * np.pi * f * t) * w for f, w in ((612, 1), (771, 0.8), (1224, 0.3)))
    return room(np.concatenate([band(bell * beat, 300, 2600) * np.minimum(1, (1.5 - t) * 30), silence(0.4)]), 0.9, 0.3, 2600)


def white_room_attempts_agreed():
    return room(mix(2.4, *[(i * 0.13, ring(hertz(n), GLASS, 1.8), 0.6) for i, n in enumerate((67, 74, 79, 83))]), 1.8, 0.4, 5000)


def white_room_attempts_doubt():
    return room(mix(1.4, (0.0, ring(hertz(62), GLASS, 0.8), 0.7), (0.24, ring(hertz(61), GLASS, 1.0), 0.8)), 1.2, 0.35, 3000)


def white_room_attempts_spoon():
    big = ring(196, [(1, 1, 1.6), (2.76, 0.7, 1.1), (5.4, 0.45, 0.7), (8.93, 0.25, 0.4)], 2.0)
    return room(mix(2.4, (0.0, band(noise(0.35), 300, 1500) * np.linspace(0, 0.4, int(0.35 * RATE)), 0.5), (0.42, big, 0.8), (0.55, big, 0.35), (0.63, big, 0.2)), 1.2, 0.3, 5000)


def white_room_attempts_glass():
    t = times(4.5)
    x = sum(np.sin(2 * np.pi * f * t + i) * np.exp(-t * d) * w for i, (f, w, d) in enumerate(((174, 1, 0.8), (175.3, 0.8, 0.9), (402, 0.5, 1.3), (741, 0.3, 2.0), (1190, 0.15, 3.0))))
    return room(x * np.minimum(t / 0.003, 1) + mix(4.5, (0, decay(band(noise(0.05), 1500, 7000), 0.03), 0.4)), 2.0, 0.4, 5000)


def white_room_attempts_creak():
    return room(mix(1.7, (0.0, creak(1.0, 38, 6), 1.0), (0.92, thud(74, 0.4, 700), 0.9)), 0.9, 0.3, 3000)


def white_room_attempts_push():
    """Someone's whole weight, on something that has not decided."""
    long = 1.2
    x = band(noise(long), 90, 420) * np.linspace(0, 1, int(long * RATE)) ** 1.5 * 0.5
    return x / np.max(np.abs(x)) * 0.4 + creak(long, 22, 4) / 3


def white_room_attempts_clunk():
    big = thud(52, 0.7, 1500) * 1.2 + ring(118, [(1, 0.6, 0.5), (2.3, 0.4, 0.3), (3.9, 0.2, 0.2)], 0.7)
    return room(mix(1.6, (0.0, decay(band(noise(0.06), 800, 5000), 0.03), 0.6), (0.012, big, 1.0)), 1.6, 0.4, 3000)


def white_room_attempts_die():
    out = []
    at = 0.0
    for i in range(8):
        out.append((0.62 + at, thud(210 - 8 * i + dice.uniform(-20, 20), 0.12, 2200), 0.9 * 0.74 ** i))
        at += 0.24 * 0.8 ** i
    return room(mix(2.2, *out), 0.8, 0.25, 3000)


def white_room_attempts_wool():
    x = band(noise(0.6), 80, 700) * np.sin(np.linspace(0, np.pi, int(0.6 * RATE))) ** 1.5
    return x * wander(0.6, 20, 0.5, 1)


def chime(notes):
    out = silence(3.4)
    for i, note in enumerate(notes):
        for k in range(3):
            out += mix(3.4, (0.02 + i * 0.05 + k * dice.uniform(0.11, 0.3) + dice.uniform(0, 0.05), ring(hertz(note) * dice.uniform(0.994, 1.006), GLASS, 1.4), 0.5 * 0.6 ** k * dice.uniform(0.5, 1)))
    return room(out, 2.2, 0.4, 8000)


def white_room_attempts_chime_1():
    return chime((88, 91, 95, 98, 100, 103))


def white_room_attempts_chime_2():
    return chime((86, 90, 93, 98, 102, 105))


def white_room_attempts_chime_3():
    return chime((84, 91, 96, 98, 103, 108))


def white_room_attempts_pour():
    """A bottle emptying into a glass that fills."""
    long = 2.0
    out = silence(long)
    at = 0.02
    while at < long - 0.12:
        share = at / long
        f = 480 + 900 * share + dice.uniform(-90, 90)
        blip = decay(sine(slide(f, f * 1.25, 0.05), 0.05), 0.04)
        out += mix(long, (at, blip, dice.uniform(0.2, 0.7)))
        at += dice.uniform(0.012, 0.035)
    gulp = mix(long, *[(0.1 + i * 0.27, decay(sine(slide(150, 230, 0.13), 0.13), 0.11), 1.0) for i in range(7)])
    return shape(out * 0.7 + gulp * 0.5 + band(noise(long), 2500, 7000) * 0.05, 0.05, 0.2)


def white_room_attempts_sip():
    x = band(noise(0.35), 1200, 5000) * np.sin(np.linspace(0, np.pi, int(0.35 * RATE))) ** 2 * wander(0.35, 60, 0.2, 1)
    return mix(1.0, (0.0, x, 0.8), (0.5, decay(sine(slide(130, 210, 0.12), 0.12), 0.1), 1.0), (0.72, decay(sine(slide(120, 180, 0.1), 0.1), 0.09), 0.6))


def white_room_attempts_pages():
    out = silence(1.5)
    for i in range(9):
        flick = band(noise(0.16), 900 + 120 * i, 6500) * np.sin(np.linspace(0, np.pi, int(0.16 * RATE))) ** 3
        out += mix(1.5, (0.05 + i * 0.09, flick, dice.uniform(0.4, 0.8)))
    return room(out + mix(1.5, (0.95, thud(105, 0.2, 900), 0.9)), 0.4, 0.15)


def white_room_attempts_turn():
    """A whole room, going over slowly on something well greased."""
    long = 8.0
    t = times(long)
    swell = np.sin(np.pi * np.minimum(t / 7.2, 1)) ** 0.7
    low = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.18 * swell)) / RATE + i) * w for i, (f, w) in enumerate(((36, 1), (54, 0.7), (72.6, 0.5), (109, 0.25), (145, 0.12))))
    air = band(noise(long), 90, 500) * wander(long, 1.2, 0.3, 1) * 0.5
    x = (low * 0.6 + air) * swell
    for at in (1.1, 2.3, 3.2, 4.4, 5.6): # The furniture, holding on.
        x += mix(long, (at, creak(0.9, dice.uniform(18, 40), 6), 0.9))
    for at in (1.8, 2.9, 3.6, 4.1, 5.0):
        x += mix(long, (at, ring(hertz(dice.choice([88, 91, 95, 98])), GLASS, 1.2), 0.06))
    return room(x, 2.4, 0.35, 3500)


def white_room_attempts_settle():
    return room(mix(1.8, (0.0, thud(48, 0.6, 500), 1.0), (0.16, thud(92, 0.2, 1200), 0.35), (0.25, thud(120, 0.15, 1500), 0.2), (0.1, ring(hertz(95), GLASS, 1.0), 0.08)), 1.6, 0.4, 3000)


MADE = [f for name, f in list(globals().items()) if name.startswith("white_room_attempts_")]
if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
