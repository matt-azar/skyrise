#!/usr/bin/env python3
"""Makes the sounds of the first terrace of Purgatorio: art/sounds/finale_p80_*.ogg and loop_finale_p80_*.ogg

  python3 tools/audio/finale_p80.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def swell(seconds, rise, peak=None):
    t = times(seconds)
    return np.clip(t / rise, 0, 1) ** 1.5 * np.clip((seconds - t) / (seconds - (peak or rise)), 0, 1) ** 1.6


def voice(pitch, seconds, vowel=((520, 90, 1.0), (900, 110, 0.5), (2500, 200, 0.12))):
    """Several people on one note, a little apart from each other."""
    out = silence(seconds)
    for _ in range(5):
        f = pitch * 2 ** (dice.normal(0, 5) / 1200) * (1 + 0.004 * np.sin(times(seconds) * dice.uniform(4.6, 5.8) + dice.uniform(0, 6)) + 0.002 * slow(seconds, -1, 1, int(seconds * 3) + 2))
        phase = 2 * np.pi * np.cumsum(f) / RATE + dice.uniform(0, 6)
        x = sum(np.sin(phase * k) / k ** 1.1 for k in range(1, 16))
        out += sum(band(x, c - w, c + w) * a for c, w, a in vowel) + 0.25 * band(x, 80, 400)
    return out / 5


def wash():
    """Small waves that run up on sand and draw back, each through its own bubbles."""
    s = 24
    out = 0.05 * band(noise(s), 60, 500) * slow(s, 0.5, 1, 14)
    at = 0.4
    while at < s - 5.2:
        n = dice.uniform(3.6, 5.0)
        t = times(n) / n
        up = band(noise(n), 300, 2600) * np.clip(t / 0.22, 0, 1) ** 2 * np.clip((0.55 - t) / 0.33, 0, 1)
        back = band(noise(n), 1800, 8000) * np.exp(-((t - 0.62) / 0.17) ** 2) * (0.6 + 0.4 * slow(n, 0, 1, 60))
        i = int(at * RATE)
        out[i:i + len(t)] += (up * 0.8 + back * 0.32) * dice.uniform(0.45, 1.0)
        at += dice.uniform(2.6, 4.2)
    return seamless(out, 2.0)


def air():
    s = 26
    low = band(noise(s), 90, 420) * slow(s, 0.2, 1, 9) ** 1.5
    high = band(noise(s), 1500, 5200) * slow(s, 0.0, 1, 12) ** 2 * 0.12
    return seamless(low + high, 3.0)


def song():
    """Far over the water, more than a hundred together: a slow chant in fifths."""
    line = [(146.8, 2), (164.8, 1), (174.6, 2), (164.8, 1), (146.8, 2), (130.8, 1), (146.8, 3), (174.6, 1), (196.0, 2), (220.0, 2), (196.0, 1), (174.6, 1), (164.8, 2), (146.8, 3)]
    beat, whole = 0.95, sum(b for _, b in line)
    out = silence(whole * beat)
    at = 0.0
    for f, b in line:
        n = b * beat + 0.5
        x = (voice(f, n) + 0.55 * voice(f * 1.5, n) + 0.5 * voice(f * 2, n)) * shape(np.ones(int(n * RATE)), 0.3, 0.5)
        i = int(at * RATE)
        x = x[:len(out) - i]
        out[i:i + len(x)] += x
        at += b * beat
    return echo_loop(band(out, 100, 2200), 3.5, 0.65, 1800)


def reed():
    out = silence(0.9)
    for i in range(9):
        n = dice.uniform(0.03, 0.12)
        x = shape(band(noise(n), dice.uniform(1200, 2200), 7000), 0.004, n * 0.7) * dice.uniform(0.2, 0.7)
        k = int(dice.uniform(0, 0.55) * RATE)
        out[k:k + len(x)] += x
    pop = decay(sine(slide(420, 900, 0.06), 0.06) + band(noise(0.06), 800, 5000), 0.05)
    return room(mix(1.0, (0, out, 0.8), (0.3, pop, 0.9)), 0.8, 0.15)


def grow():
    s = 2.0
    x = band(noise(s), 1500, 6500) * slow(s, 0, 1, 70) ** 3 * swell(s, 0.7)
    tone = sum(sine(slide(f, f * 1.12, s), s) * a for f, a in ((392, 1), (588, 0.5), (784, 0.35))) * swell(s, 1.0) * 0.12
    return room(x * 0.8 + tone, 1.6, 0.4)


def dew():
    drops = []
    for i in range(46):
        n = dice.uniform(0.03, 0.09)
        p = dice.uniform(700, 2300)
        drops.append((abs(dice.normal(0.8, 0.8)), decay(sine(slide(p * 0.7, p, n), n), n * 0.8, 0.002), dice.uniform(0.08, 0.5)))
    rub = band(noise(1.6), 500, 4200) * swell(1.6, 0.35) * (0.5 + 0.5 * np.sin(times(1.6) * 13)) * 0.6
    return room(mix(3.4, (0.1, rub, 0.8), *[d for d in drops if d[0] < 3]), 0.7, 0.18)


def key():
    click = lambda p, a: decay(ring(p, [(1, 1, 0.09), (2.7, 0.7, 0.05), (4.4, 0.6, 0.03)], 0.2) + 0.5 * band(noise(0.2), 1500, 7000) * np.exp(-times(0.2) * 90), 0.18)
    turn = band(noise(0.7), 700, 3800) * slow(0.7, 0, 1, 50) ** 2 * swell(0.7, 0.3) * 0.5
    return room(mix(1.8, (0.0, click(940, 1), 0.4), (0.15, turn, 1.0), (0.78, click(620, 1), 1.0), (0.8, decay(sine(slide(170, 95, 0.3), 0.3), 0.25), 0.9)), 2.2, 0.35, 3500)


def doors():
    """"The hinges roared": strong metal that has not turned for a long time."""
    s = 5.6
    t = times(s)
    f = np.interp(t, [0, 0.5, 1.6, 3.2, 4.6, s], [52, 74, 66, 88, 61, 48]) * (1 + 0.02 * slow(s, -1, 1, 60))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    stick = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(slow(s, 14, 34, 24)) / RATE)) * slow(s, 0.3, 1, 40)
    groan = sum(np.sin(phase * k + 0.7 * np.sin(phase * 0.5)) / k ** 0.7 for k in (1, 2, 3, 4, 5, 7, 9, 11, 14, 17))
    groan = (band(groan, 60, 900) + 0.5 * band(groan, 1100, 2600)) * stick * swell(s, 0.7, 2.8)
    stone = band(noise(s), 40, 300) * slow(s, 0.4, 1, 40) * swell(s, 0.4, 3.4) * 2.2
    chord = sum(voice(p, s) for p in (110.0, 164.8, 220.0, 329.6)) * swell(s, 3.2) * 0.35
    knock = decay(sine(slide(95, 40, 0.8, 0.4), 0.8), 0.7) * 1.6
    return room(mix(7.0, (0, groan, 0.42), (0, stone, 0.8), (1.2, chord, 0.8), (0.05, knock, 1.0), (4.9, knock, 1.3)), 4.5, 0.5, 2600)


def cut():
    s = 4.4
    parts = []
    for i in range(7):
        scratch = band(noise(0.3), 2500, 9000) * swell(0.3, 0.06) * 0.5
        x = decay(ring(1174.7 * 2 ** ([0, 2, 3, 5, 7, 8, 10][i] / 12), [(1, 1, 0.9), (2.01, 0.4, 0.5), (3.03, 0.2, 0.3)], 1.4), 1.3) * 0.5
        parts += [(1.1 + i * 0.36, x, 0.6), (1.1 + i * 0.36, scratch, 0.6)]
    draw = band(noise(1.2), 1800, 8000) * swell(1.2, 0.5) * 0.4 + sine(slide(1900, 2300, 1.2), 1.2) * swell(1.2, 0.4) * 0.08
    return room(mix(s, (0, draw, 0.8), *parts), 2.6, 0.45)


def touch():
    x = sum(ring(p, [(1, 1, 2.2), (2.76, 0.35, 1.2), (5.4, 0.15, 0.6)], 3.0) * a for p, a in ((523.3, 1), (784, 0.6), (1046.5, 0.35)))
    return room(shape(x, 0.03, 0.8), 3.0, 0.5)


def lift():
    grind = band(noise(0.9), 120, 1500) * slow(0.9, 0.1, 1, 50) ** 1.5 * swell(0.9, 0.3)
    breath_ = band(noise(0.8), 500, 2600) * swell(0.8, 0.15) * 0.35
    thud = decay(sine(slide(110, 48, 0.5, 0.4), 0.5), 0.45)
    return room(mix(1.9, (0, grind, 1.0), (0.7, thud, 1.1), (0.75, breath_, 0.8)), 1.2, 0.22, 2500)


def put():
    thud = decay(sine(slide(120, 36, 0.9, 0.35), 0.9), 0.85) * 1.5
    crack = decay(band(noise(0.15), 300, 3500), 0.1)
    grit = band(noise(1.0), 900, 5000) * np.exp(-times(1.0) * 5) * slow(1.0, 0, 1, 70) ** 3
    return room(mix(1.8, (0, thud, 1.0), (0, crack, 0.8), (0.05, grit, 0.5)), 2.4, 0.35, 2200)


def breath(which):
    dice_ = [(0.75, 0.95), (0.85, 1.1), (0.65, 1.0)][which]
    into, out = dice_
    a = band(noise(into), 700, 3600) * swell(into, into * 0.75) * 0.5
    b = band(noise(out), 300, 2000) * swell(out, 0.12) + 0.05 * band(sum(sine(105 * k, out) / k for k in range(1, 9)), 90, 900) * swell(out, 0.1)
    return mix(into + out + 0.3, (0, a, 0.8), (into + 0.12, b, 1.0))


def sun():
    """The sun comes up: low notes first, then the whole chord opens upward and rings on."""
    s = 15.0
    notes = [(73.4, 0.0, 1.0), (110.0, 0.4, 0.9), (146.8, 1.2, 0.9), (220.0, 2.4, 0.8), (293.7, 3.4, 0.8), (370.0, 4.4, 0.85), (440.0, 5.2, 0.6), (587.3, 5.8, 0.5), (740.0, 6.4, 0.3)]
    out = silence(s)
    for f, at, loud in notes:
        n = s - at
        t = times(n)
        x = voice(f, n, ((620, 120, 1.0), (1080, 140, 0.6), (2700, 240, 0.18))) + 0.35 * sum(sine(f * k, n) / k ** 2 for k in (1, 2, 3))
        x *= np.clip(t / 3.2, 0, 1) ** 1.4 * np.clip((n - t) / 5.0, 0, 1) ** 1.3
        i = int(at * RATE)
        out[i:i + len(x)] += x[:len(out) - i] * loud
    bells = [(6.0 + i * 0.42 + dice.uniform(0, 0.1), decay(ring(f, [(1, 1, 2.0), (2.76, 0.3, 1.0)], 3.0), 2.6) * 0.5, 0.35) for i, f in enumerate((587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0))]
    return room(mix(s, (0, out, 0.8), *bells), 4.0, 0.5, 5000)


SOUNDS = {"loop_finale_p80_wash": wash, "loop_finale_p80_air": air, "loop_finale_p80_song": song, "finale_p80_reed": reed, "finale_p80_grow": grow, "finale_p80_dew": dew, "finale_p80_key": key,
          "finale_p80_doors": doors, "finale_p80_cut": cut, "finale_p80_touch": touch, "finale_p80_lift": lift, "finale_p80_set": put, "finale_p80_sun": sun,
          **{f"finale_p80_breath_{i}": (lambda i=i: breath(i)) for i in range(3)}}

if __name__ == "__main__":
    for name in sys.argv[1:] or SOUNDS:
        save(name, SOUNDS[name]())
        print(name)
