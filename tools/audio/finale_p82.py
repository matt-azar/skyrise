#!/usr/bin/env python3
"""Makes the sounds of the smoke, the knot and the free air of 82. art/sounds/finale_p82_*.ogg

  python3 tools/audio/finale_p82.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def thud(pitch, seconds):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.35), seconds), seconds * 0.7)


def fibre(seconds, pitch, grains, rising=0.0):
    """Rope that is wound tight: many small slips."""
    out, at = silence(seconds), 0.01
    while at < seconds - 0.05:
        t = at / seconds
        here = pitch * (1 + rising * t) * dice.uniform(0.92, 1.08)
        x = decay(sine(here, 0.045, dice.uniform(0, 6)) + 0.5 * sine(here * 2.31, 0.045) + 0.4 * band(noise(0.045), 500, 2600), 0.03, 0.0008)
        i = int(at * RATE)
        out[i:i + len(x)] += x * np.sin(np.pi * min(t * 1.2, 1)) ** 0.6 * dice.uniform(0.25, 1)
        at += dice.uniform(0.3, 1.7) * seconds / grains
    return band(out, 80, 3200)


def throat(pitch, seconds, vowel, wobble=0.006):
    """One voice on one note. `vowel` is a pair of formants."""
    t = times(seconds)
    line = pitch * (1 + wobble * np.sin(2 * np.pi * dice.uniform(4.6, 5.6) * t + dice.uniform(0, 6)) * np.clip(t - 0.3, 0, 1) + 0.004 * slow(seconds, -1, 1, 9))
    raw = sum(np.sin(2 * np.pi * np.cumsum(line * k) / RATE + dice.uniform(0, 6)) / k ** 1.1 for k in range(1, 22))
    return band(raw, vowel[0] * 0.8, vowel[0] * 1.25) + 0.45 * band(raw, vowel[1] * 0.85, vowel[1] * 1.15) + 0.15 * band(raw, None, pitch * 1.5)


def swell(x, power=1.0):
    return x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** power


def take(): return room(mix(0.9, (0, band(decay(noise(0.25), 0.12), 300, 2400), 0.7), (0.06, fibre(0.5, 210, 22), 0.6), (0.02, thud(110, 0.2), 0.5)), 1.0, 0.25)
def strain(): return room(mix(1.6, (0, fibre(1.3, 128, 60, 0.5), 1.0), (0.1, fibre(1.1, 72, 40, 0.4), 0.8)), 1.8, 0.35, 2600)


def free():
    whip = band(noise(0.7), 260, 2600) * np.clip(times(0.7) / 0.4, 0, 1) ** 2 * np.exp(-np.clip(times(0.7) - 0.4, 0, None) * 22)
    return room(mix(2.2, (0, whip, 0.6), (0.40, thud(74, 0.6), 1.0), (0.42, band(decay(noise(0.4), 0.2), 200, 1800), 0.5), (0.5, fibre(1.2, 160, 34, -0.4), 0.35)), 2.2, 0.35, 2600)


def coil():
    parts = [(0.09 * i + dice.uniform(0, 0.04), mix(0.4, (0, thud(dice.uniform(80, 130), 0.25), 0.8), (0, band(decay(noise(0.3), 0.12), 220, 1900), 0.5)), 0.95 ** i) for i in range(9)]
    return room(mix(1.7, *parts), 1.2, 0.28)


def gust():
    t = times(5.5)
    rise = np.clip(t / 0.7, 0, 1) ** 2 * np.exp(-np.clip(t - 0.9, 0, None) * 0.85)
    x = band(noise(5.5), 90, 500) * slow(5.5, 0.5, 1, 20) + 0.6 * band(noise(5.5), 500, 1900) * slow(5.5, 0.1, 1, 26)
    shine = sum(sine(hertz(n), 5.5, dice.uniform(0, 6)) * a for n, a in ((62, 1), (69, 0.7), (74, 0.6), (78, 0.4), (81, 0.3)))
    return room(x * rise + 0.10 * shine * np.clip(t / 1.4, 0, 1) * np.exp(-np.clip(t - 1.6, 0, None) * 0.9), 3.0, 0.4)


def rush():
    t = times(13)
    rise = np.clip(t / 3.2, 0, 1) ** 1.6 * np.exp(-np.clip(t - 4.5, 0, None) * 0.42)
    deep = band(noise(13), 26, 130) * slow(13, 0.5, 1, 30)
    x = band(noise(13), 120, 700) * slow(13, 0.5, 1, 40) + 0.55 * band(noise(13), 700, 2600) * slow(13, 0.1, 1, 60)
    chord = silence(13)
    for i, n in enumerate((38, 45, 50, 57, 62, 66, 69, 74, 78)):
        voice = throat(hertz(n), 8.4, (620, 1080), 0.004)
        k = int((2.6 + 0.12 * i) * RATE)
        chord[k:k + len(voice)] += swell(voice, 0.7) / np.max(np.abs(voice)) * 0.9 ** i
    return room(x * rise + deep * rise * 0.9 + 0.20 * chord, 4.0, 0.45)


def vision():
    t = times(4.5)
    x = silence(4.5)
    for n in (57, 64, 69, 71, 76):
        x += sine(hertz(n) * (1 + 0.003 * np.sin(t * dice.uniform(1, 3))), 4.5, dice.uniform(0, 6)) * slow(4.5, 0.2, 1, 12)
    return room(swell(x * 0.3 + 0.35 * band(noise(4.5), 900, 3200) * slow(4.5, 0.1, 1, 24), 1.3), 3.5, 0.6)


def burst():
    pop = decay(sine(slide(420, 1500, 0.07, 0.6), 0.07), 0.04, 0.001)
    spray = silence(1.2)
    for _ in range(40):
        p = dice.uniform(1400, 4600)
        x = decay(sine(slide(p * 0.8, p, 0.03), 0.03), 0.02, 0.001) * dice.uniform(0.1, 0.6)
        i = int(dice.uniform(0.02, 0.9) ** 1.6 * RATE)
        spray[i:i + len(x)] += x
    return room(mix(1.6, (0, pop, 0.9), (0.0, band(decay(noise(0.3), 0.14), 700, 4000), 0.35), (0.03, spray, 0.35)), 2.0, 0.4)


def bell():
    x = ring(246, [(0.5, 0.6, 9), (1, 1, 7), (1.19, 0.6, 5), (1.5, 0.35, 4), (2, 0.7, 4), (2.51, 0.25, 2.2), (2.67, 0.3, 2), (3.01, 0.22, 1.6), (4.1, 0.2, 1.0), (5.4, 0.12, 0.6)], 8, 0.002)
    return room(mix(8, (0, x, 1), (0, band(decay(noise(0.05), 0.02), 900, 5000), 0.25)), 3.0, 0.3)


def voice():
    # A breath, and a low voice that hums the first notes of a chant.
    out = silence(7)
    for start, long, n in ((0.5, 1.3, 45), (1.7, 1.0, 47), (2.6, 1.6, 48), (4.0, 0.9, 47), (4.8, 1.9, 45)):
        x = throat(hertz(n), long, (380, 760))
        i = int(start * RATE)
        out[i:i + len(x)] += swell(x, 0.5) / np.max(np.abs(x))
    return room(out + 0.15 * mix(7, (0, swell(band(noise(0.7), 500, 2600)), 1)), 3.2, 0.5, 2400)


def loop_rope():
    x = 0.6 * fibre(6, 170, 330) + band(noise(6), 260, 1700) * (0.55 + 0.45 * np.sin(2 * np.pi * times(6) * 5 / 6)) * slow(6, 0.6, 1, 30) * 0.5
    return seamless(x, 0.8)


def loop_smoke():
    x = band(noise(18), 30, 150) * slow(18, 0.5, 1, 16) + 0.25 * band(noise(18), 150, 420) * slow(18, 0, 1, 20) + 0.05 * band(noise(18), 1500, 4000) * slow(18, 0, 1, 60)
    return seamless(x, 2.5)


def loop_prayer():
    # "One word there was in all, and metre one, so that all harmony appeared among them."
    tune = [(57, 1.6), (59, 1.0), (60, 1.6), (59, 0.8), (57, 0.8), (55, 1.4), (57, 2.6), (None, 1.6), (57, 1.2), (60, 1.2), (62, 1.8), (60, 0.8), (59, 0.8), (57, 1.0), (59, 1.2), (57, 2.8), (None, 2.0)]
    whole = sum(d for _, d in tune)
    out = silence(whole)
    for singer in range(9):
        down = dice.choice([0, -12, -12, -5 if singer > 6 else 0])
        at = 0.0
        for k, (n, d) in enumerate(tune):
            if n is not None:
                vowel = [(700, 1150), (420, 900), (480, 1700), (360, 800)][k % 4]
                x = throat(hertz(n + down) * dice.uniform(0.997, 1.003), d + 0.25, vowel)
                i = int((at + dice.uniform(0, 0.10)) * RATE)
                x = shape(x / np.max(np.abs(x)), 0.14, 0.24) * dice.uniform(0.5, 1)
                n_ = min(len(x), len(out) - i)
                out[i:i + n_] += x[:n_]
            at += d
    return echo_loop(band(out, 90, 1900), 4.5, 0.75, 1500)


def loop_lark():
    # No two phrases alike: trills and slides without a stop, high up.
    out, at = silence(15), 0.05
    while at < 14.4:
        p, long = dice.uniform(2600, 4600), dice.uniform(0.05, 0.16)
        for _ in range(dice.integers(2, 9)):
            if at + long > 14.6:
                break
            x = sine(slide(p, p * dice.choice([0.78, 1.0, 1.22, 1.35]), long, dice.uniform(0.5, 1.8)) * (1 + 0.02 * np.sin(2 * np.pi * 38 * times(long))), long)
            x = np.sin(np.pi * np.linspace(0, 1, len(x))) ** 0.8 * x * dice.uniform(0.4, 1)
            i = int(at * RATE)
            out[i:i + len(x)] += x
            at += long * dice.uniform(1.02, 1.3)
        at += dice.uniform(0.02, 0.12)
    return seamless(room(out, 1.6, 0.25, 7000)[:15 * RATE], 0.5)


if __name__ == "__main__":
    made = {"take": take, "strain": strain, "free": free, "coil": coil, "gust": gust, "rush": rush, "vision": vision, "burst": burst, "bell": bell, "voice": voice,
            "loop_rope": loop_rope, "loop_smoke": loop_smoke, "loop_prayer": loop_prayer, "loop_lark": loop_lark}
    for name in sys.argv[1:] or made:
        x = made[name]()
        save("loop_finale_p82_" + name[5:] if name.startswith("loop_") else "finale_p82_" + name, x)
