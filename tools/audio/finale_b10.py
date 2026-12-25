#!/usr/bin/env python3
"""Makes the sounds of Limbo: the wood, the great gate and the ferry. art/sounds/b10_*.ogg

  python3 tools/audio/finale_b10.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def thud(pitch, seconds):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.35), seconds), seconds * 0.7)


def groan(seconds, pitch, grains):
    """Old oak under a load."""
    out, at = silence(seconds), 0.02
    while at < seconds - 0.06:
        t = at / seconds
        here = pitch * (1 + 0.3 * np.sin(t * 4) + dice.uniform(-0.05, 0.05))
        x = decay(sine(here, 0.04, dice.uniform(0, 6)) + 0.6 * sine(here * 2.7, 0.04) + 0.3 * sine(here * 4.1, 0.04), 0.03, 0.001)
        i = int(at * RATE)
        out[i:i + len(x)] += x * np.sin(np.pi * t) ** 0.7 * dice.uniform(0.4, 1)
        at += dice.uniform(0.5, 1.5) * seconds / grains
    return band(out, 90, 3500)


def drops(seconds, count, low=700, high=2600):
    out = silence(seconds)
    for _ in range(count):
        pitch = dice.uniform(low, high)
        x = decay(sine(slide(pitch * 0.7, pitch, 0.06, 0.6), 0.06), 0.035, 0.001) * dice.uniform(0.2, 1)
        i = int(dice.uniform(0, seconds - 0.08) * RATE)
        out[i:i + len(x)] += x
    return out


def take(): return room(mix(1.0, (0, groan(0.5, 260, 24), 0.5), (0.28, thud(120, 0.25), 0.9), (0.3, band(decay(noise(0.12), 0.06), 400, 3000), 0.4)), 0.8, 0.2)
def board(): return room(mix(2.2, (0, thud(62, 0.6), 1.0), (0.05, groan(1.2, 170, 40), 0.6), (0.35, band(noise(1.5), 200, 1500) * np.exp(-times(1.5) * 2.4), 0.35), (0.5, drops(1.4, 9), 0.18)), 1.6, 0.35)


def stroke():
    # The pole goes in, grates on the bottom, and the water runs along the boat.
    entry = band(decay(noise(0.5), 0.22), 250, 2400)
    run = band(noise(2.6), 160, 1100) * np.sin(np.pi * np.clip(times(2.6) / 2.6, 0, 1)) ** 1.5 * slow(2.6, 0.5, 1, 16)
    grate = band(noise(0.5), 90, 420) * np.exp(-times(0.5) * 7)
    return room(mix(3.4, (0, entry, 0.8), (0.12, thud(70, 0.3), 0.5), (0.18, grate, 0.6), (0.3, run, 0.75), (2.0, drops(1.2, 12), 0.22)), 1.8, 0.35)


def step(): return room(mix(0.9, (0, decay(sine(slide(300, 640, 0.12, 0.5), 0.12), 0.08, 0.002), 0.5), (0.0, band(decay(noise(0.2), 0.09), 500, 3000), 0.35), (0.09, drops(0.6, 5, 1200, 3200), 0.25)), 1.2, 0.3)
def creak(): return room(groan(dice.uniform(1.0, 1.7), dice.uniform(150, 230), 50), 1.4, 0.3)
def door(): return room(mix(7.4, (0, groan(2.5, 95, 60), 1.0), (0.1, groan(2.2, 210, 50), 0.4), (3.0, groan(4.0, 82, 80), 0.8), (7.0, thud(58, 0.35), 0.6)), 3.0, 0.5, 1700)


def lamp():
    ring = sum(sine(p, 1.4, dice.uniform(0, 6)) * np.exp(-times(1.4) * f) * a for p, f, a in ((1890, 5, 1), (3140, 7, 0.5), (4720, 11, 0.3)))
    return room(mix(1.5, (0, ring, 0.35), (0.16, ring[:RATE], 0.16), (0, band(decay(noise(0.1), 0.04), 900, 5000), 0.3)), 1.0, 0.25)


def quake():
    t = times(9)
    swell = np.clip(t / 1.3, 0, 1) ** 2 * np.exp(-np.clip(t - 2.4, 0, None) * 0.55)
    deep = band(noise(9), 18, 70) * 1.6 + band(noise(9), 60, 190) * slow(9, 0.2, 1, 70) * 0.8
    stones = silence(9)
    for _ in range(26):
        x = thud(dice.uniform(60, 180), 0.3) * dice.uniform(0.1, 0.5) + 0.2 * decay(band(noise(0.3), 200, 1800), 0.12) * dice.uniform(0, 1)
        i = int(dice.uniform(0.8, 6.0) * RATE)
        stones[i:i + len(x)] += x
    blast = band(noise(9), 140, 900) * np.clip((t - 1.0) / 1.2, 0, 1) * np.exp(-np.clip(t - 2.4, 0, None) * 0.7) * slow(9, 0.4, 1, 26)
    return room((deep + 0.5 * blast) * swell + stones * swell, 3.5, 0.45, 1400)


def loop_river():
    x = band(noise(14), 70, 420) * slow(14, 0.5, 1, 18) * 0.7 + band(noise(14), 400, 1500) * slow(14, 0.05, 0.35, 40) + 0.15 * drops(14, 34, 400, 1300)
    return seamless(x, 2)


def loop_wind():
    x = band(noise(16), 70, 340) * slow(16, 0.35, 1, 12) + band(noise(16), 380, 900) * slow(16, 0, 0.3, 14)
    return seamless(x + 0.12 * mix(16, (3.2, groan(1.8, 130, 40), 1), (10.6, groan(2.2, 105, 46), 1)), 2)


def loop_sighs():
    # "Sighs, complaints, and ululations loud": breath and distant throats, never a word.
    out = silence(17)
    for _ in range(46):
        long = dice.uniform(1.3, 3.4)
        pitch = dice.choice([98, 110, 123, 147, 165, 196, 220]) * dice.uniform(0.97, 1.03)
        t = times(long)
        glide = pitch * (1.06 - 0.16 * t / long + 0.008 * np.sin(t * 28))
        voice = sum(np.sin(2 * np.pi * np.cumsum(glide * k) / RATE) / k for k in range(1, 9))
        voice = band(voice, 280, 1000) + 1.3 * band(noise(long), 350, 1700)[:len(voice)] * 0.7
        voice = voice * np.sin(np.pi * t / long) ** 1.6 * dice.uniform(0.15, 1)
        i = int(dice.uniform(0, 17 - long - 0.05) * RATE)
        out[i:i + len(voice)] += voice
    return seamless(room(out, 3.8, 0.75, 1500)[:17 * RATE], 2)


def loop_company():
    # Open fifths, as soft as a glass that is stroked.
    t = times(12)
    x = sum(np.sin(2 * np.pi * p * t + dice.uniform(0, 6)) * a * slow(12, 0.4, 1, 7) for p, a in ((110, 1), (165, 0.7), (220, 0.6), (330, 0.4), (440, 0.25), (495, 0.2), (660, 0.12)))
    return seamless(room(x, 3, 0.6)[:12 * RATE], 2)


if __name__ == "__main__":
    made = {"take": take, "board": board, "stroke": stroke, "door": door, "lamp": lamp, "quake": quake, **{f"creak_{i}": creak for i in range(3)}, **{f"step_{i}": step for i in range(3)},
            "loop_river": loop_river, "loop_wind": loop_wind, "loop_sighs": loop_sighs, "loop_company": loop_company}
    for name in sys.argv[1:] or made:
        x = made[name]()
        save("loop_b10_" + name[5:] if name.startswith("loop_") else "b10_" + name, x)
