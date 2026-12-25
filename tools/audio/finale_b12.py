#!/usr/bin/env python3
"""Makes the sounds of the third circle: art/sounds/finale_b12_*.ogg and loop_finale_b12_*.ogg

  python3 tools/audio/finale_b12.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def drops(seconds, count, low, high, length):
    out = silence(seconds)
    for _ in range(count):
        x = decay(sine(slide(dice.uniform(low, high) * 0.7, dice.uniform(low, high), length), length) + 0.5 * band(noise(length), low, high * 2), length * 0.8, 0.001)
        i = dice.integers(0, len(out) - len(x))
        out[i:i + len(x)] += x * dice.uniform(0.1, 1) ** 2
    return out


def thump(pitch, seconds=0.4):
    return decay(sine(slide(pitch * 1.7, pitch, seconds, 0.4), seconds), seconds * 0.9)


def squelch(seconds, low=250, high=2200, pops=30):
    """Thick mud: soft bubbles that open one after another."""
    out = band(noise(seconds), low, high) * slow(seconds, 0, 1, int(seconds * 22)) ** 2 * 0.5
    for _ in range(pops):
        n = dice.uniform(0.02, 0.07)
        p = dice.uniform(low * 0.6, low * 2.2)
        x = shape(sine(slide(p, p * dice.uniform(1.4, 2.4), n), n), 0.004, 0.01)
        i = dice.integers(0, max(1, int((seconds - n) * RATE)))
        out[i:i + len(x)] += x[: len(out) - i] * dice.uniform(0.2, 0.8)
    return out


def throat(seconds, pitch, rough=26, breath=0.35):
    """A very large animal's voice, made of pulses that never come quite evenly."""
    f = pitch * (1 + 0.05 * np.sin(times(seconds) * 5) + 0.06 * slow(seconds, -1, 1, int(seconds * 14) + 3))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    pulses = sum(np.sin(phase * k + k * k) / k ** 0.55 for k in range(1, 22))
    pulses *= 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(slow(seconds, rough * 0.7, rough * 1.3, int(seconds * 9) + 3)) / RATE)
    x = pulses + breath * 9 * band(noise(seconds), 150, 1800)
    return band(x, 45, 420) + 0.5 * band(x, 500, 900) + 0.22 * band(x, 1300, 2300)


def rain():
    s = 15
    x = band(noise(s), 500, 7000) * slow(s, 0.6, 1, 22) + 0.9 * band(noise(s), 90, 500) * slow(s, 0.5, 1, 16)
    return seamless(0.35 * x + 0.5 * drops(s, 900, 700, 2600, 0.03) + 0.35 * drops(s, 160, 250, 800, 0.06), 2)


def growl():
    s = 12
    return seamless(sum(throat(s, p, r) * slow(s, 0.1, 1, 9) for p, r in ((38, 21), (47, 27), (55, 24))), 1.5)


def bark():
    x = throat(0.62, 74, 40, 0.7) * np.minimum(times(0.62) / 0.03, 1) * np.exp(-times(0.62) * 5.5)
    return room(mix(0.9, (0, np.tanh(x * 0.5), 1.0), (0, thump(60, 0.3), 1.2)), 2.4, 0.5, 1500)


def snap():
    return room(mix(0.8, (0, decay(noise(0.05), 0.03), 0.9), (0.005, ring(410, [(1, 1, 0.12), (2.4, 0.7, 0.07), (4.1, 0.5, 0.04)], 0.2), 1.0), (0, thump(75, 0.35), 1.6), (0.06, squelch(0.4, 250, 1800, 14), 0.5)), 1.8, 0.4, 2500)


def gnaw():
    return room(mix(2.0, *[(i * 0.42 + dice.uniform(0, 0.1), decay(band(noise(0.18), 200, 1700), 0.14, 0.02) + 0.6 * squelch(0.18, 200, 1200, 5), 1.0) for i in range(4)], (0, throat(2.0, 42, 18) * 0.05, 1.0)), 1.2, 0.3, 1800)


def sink():
    return room(mix(2.2, (0, throat(1.3, 44, 15, 1.0) * np.linspace(1, 0, int(1.3 * RATE)) * 0.12, 1), (1.0, thump(42, 0.9), 2.2), (1.0, squelch(1.0, 180, 1500, 50), 0.9)), 2.4, 0.4, 1200)


def lie():
    s = 6.0
    sigh = band(noise(s), 90, 700) * np.interp(times(s), [0, 0.8, 2.6, 6], [0, 1, 0.35, 0]) * 1.2
    slide_ = band(noise(s), 40, 320) * np.interp(times(s), [0, 1, 3.2, 3.8, 6], [0, 0.6, 1, 0.3, 0]) * 1.8
    return room(mix(s, (0, sigh, 1), (0, slide_, 1), (3.3, thump(31, 1.8), 3.2), (3.3, squelch(1.6, 140, 1400, 110), 1.1), (4.3, drops(1.5, 70, 300, 1500, 0.05), 0.5)), 3.2, 0.5, 1200)


def take(): return mix(0.75, (0, squelch(0.6, 260, 2000, 26), 1), (0.38, decay(band(noise(0.25), 500, 3500), 0.12), 0.5))
def throw(): return shape(band(noise(0.32), 300, 1900) * np.sin(np.linspace(0, np.pi, int(0.32 * RATE))) ** 2, 0.02, 0.08)
def splat(): return mix(0.6, (0, decay(band(noise(0.2), 150, 2600), 0.09), 1), (0, thump(95, 0.15), 0.9), (0.03, squelch(0.4, 300, 2200, 16), 0.6))
def mud_pull(): return squelch(1.9, 170, 1300, 70) * np.interp(times(1.9), [0, 0.3, 1.2, 1.9], [0, 1, 0.8, 0])
def mud_fall(): return mix(1.6, (0.0, squelch(1.0, 170, 1300, 24), 0.4), (0.8, thump(70, 0.3), 1), (0.8, squelch(0.7, 200, 1800, 34), 1))
def cup(): return room(mix(0.6, (0, ring(880, [(1, 1, 0.3), (2.76, 0.6, 0.2), (5.4, 0.3, 0.1)], 0.5), 0.5), (0.02, squelch(0.3, 300, 2000, 10), 0.6)), 0.6, 0.15)
def pour(): return mix(1.1, (0, shape(band(noise(0.9), 500, 3000) * slow(0.9, 0.3, 1, 20), 0.05, 0.3), 0.6), (0.1, drops(0.9, 60, 500, 1800, 0.04), 0.9))
def wipe(): return shape(band(noise(0.7), 300, 2200) * slow(0.7, 0.3, 1, 9), 0.08, 0.2) + 0.4 * squelch(0.7, 300, 1600, 12)
def ice(): return mix(0.4, (0, ring(2300, [(1, 1, 0.06), (1.9, 0.5, 0.04)], 0.15), 0.6), (0.01, decay(band(noise(0.15), 1500, 6000), 0.06), 0.5))


SOUNDS = dict(loop_rain=rain, loop_growl=growl, bark=bark, snap=snap, gnaw=gnaw, sink=sink, lie=lie, take=take, throw=throw, splat=splat, mud_pull=mud_pull, mud_fall=mud_fall,
              cup=cup, pour=pour, wipe=wipe, ice=ice)
for name, make in SOUNDS.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    loops = name.startswith("loop_")
    save(("loop_finale_b12_" + name[5:]) if loops else "finale_b12_" + name, make(), 0.5 if loops else 0.75, 2)
