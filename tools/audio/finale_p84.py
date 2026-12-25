#!/usr/bin/env python3
"""Makes the sounds of the fifth terrace: art/sounds/p84_*.ogg and loop_p84_*.ogg

  tools/audio/finale_p84.py [NAME...]
"""
import sys

from finale import circle, hill, swell
from synth import *

own = np.random.default_rng(84)


def wander(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), own.uniform(low, high, points))


def grains(seconds, count, low, high, length=0.004):
    """Many small dry ticks, as of sand."""
    out = silence(seconds)
    for _ in range(count):
        n = length * own.uniform(0.5, 2)
        x = band(own.uniform(-1, 1, max(24, int(n * RATE))), low, high) * np.hanning(max(24, int(n * RATE)))
        i = own.integers(0, max(1, len(out) - len(x)))
        out[i:i + len(x)] += x * own.uniform(0.1, 1) ** 2
    return out


FORMANTS = {"o": [(430, 90, 1.0), (820, 110, 0.5), (2500, 200, 0.10), (3300, 250, 0.05)], "a": [(700, 110, 1.0), (1150, 130, 0.6), (2600, 220, 0.14), (3400, 260, 0.07)],
            "e": [(420, 80, 1.0), (1950, 180, 0.35), (2650, 220, 0.18), (3500, 260, 0.08)], "i": [(310, 70, 1.0), (2150, 180, 0.28), (2900, 240, 0.16), (3600, 280, 0.08)]}


def voices(note, seconds, vowels, people=5):
    """Several people on one note, who start and sway each in their own time. `vowels` is [(from second, vowel), ...]."""
    out = silence(seconds + 1.2)
    t = times(seconds + 1.2)
    for _ in range(people):
        late, off = own.uniform(0, 0.09), own.uniform(-7, 7)
        f0 = hertz(note) * 2 ** (off / 1200)
        sway = 0.0065 * np.sin(2 * np.pi * own.uniform(4.6, 5.8) * t + own.uniform(0, 6)) * np.clip((t - 0.3) / 0.8, 0, 1) + 0.0025 * wander(seconds + 1.2, -1, 1, int(seconds * 5) + 3)
        f = f0 * (1 + sway)
        phase = 2 * np.pi * np.cumsum(f) / RATE
        x = np.zeros_like(t)
        for k in range(1, int(min(30, 4200 / f0)) + 1):
            strength = np.zeros_like(t)
            starts = [v[0] for v in vowels] + [seconds + 9]
            for (start, vowel), end in zip(vowels, starts[1:]):
                share = np.clip((t - start) / 0.12 + 0.5, 0, 1) * np.clip((end - t) / 0.12 + 0.5, 0, 1)
                strength += share * sum(loud / (1 + ((f0 * k - at) / (wide * 1.3)) ** 2) for at, wide, loud in FORMANTS[vowel])
            x += np.sin(phase * k + own.uniform(0, 6)) * strength / k ** 0.35
        x += band(own.uniform(-1, 1, len(t)), 1500, 5000) * 0.012
        gain = np.clip((t - late) / 0.16, 0, 1) * np.clip((seconds + own.uniform(-0.05, 0.05) - t) / 0.35, 0, 1)
        out += x * gain
    return out / people


def gloria():
    """The cry of the whole mountain: Gloria in excelsis Deo, in four parts, far off and near."""
    # Chords from low to high, how long, and the vowels.
    song = [((43, 50, 59, 67), 0.9, "o"), ((43, 50, 62, 71), 0.7, "i"), ((43, 55, 62, 74), 1.5, "a"), ((48, 55, 64, 76), 0.9, "i"), ((45, 57, 64, 76), 0.8, "e"), ((50, 57, 66, 78), 0.8, "e"), ((52, 59, 67, 79), 1.3, "i"),
            ((48, 60, 67, 76), 1.5, "e"), ((50, 57, 66, 74), 1.0, "e"), ((43, 55, 62, 71), 4.2, "o")]
    placed, at = [], 1.1
    for notes, long, vowel in song:
        for note, loud in zip(notes, (0.9, 0.7, 0.75, 0.85)):
            placed.append((at, voices(note, long + 0.12, [(0, vowel)], 5), loud))
        at += long
    x = mix(at + 3.0, *placed)
    x = room(x, 4.5, 0.85, 3200)
    save("p84_gloria", shape(x, 0.4, 2.5), 0.72, 4)


def quake():
    s = 7.5
    strong = np.interp(times(s), [0, 1.2, 3.0, 4.6, 6.2, 7.5], [0, 0.6, 1, 0.75, 0.2, 0])
    low = band(own.uniform(-1, 1, len(times(s))), 22, 75) * wander(s, 0.4, 1, 60) * 5
    mid = band(own.uniform(-1, 1, len(times(s))), 90, 420) * wander(s, 0.0, 1, 90) ** 2 * 1.3
    stones = mix(s, *[(own.uniform(1.0, 6.0), room(ring(own.uniform(240, 900), [(1, 1, 0.05), (2.3, 0.5, 0.03), (3.9, 0.3, 0.02)], 0.2) + decay(band(own.uniform(-1, 1, int(0.2 * RATE)), 300, 3000), 0.04), 0.7, 0.3), own.uniform(0.05, 0.3)) for _ in range(38)])
    sand = grains(s, 2600, 1800, 7500) * np.interp(times(s), [0, 1.8, 3.6, 7.5], [0, 0.6, 1, 0.1])
    save("p84_quake", shape((low + mid) * strong + stones + 0.7 * sand, 0.3, 0.8), 0.85, 3)


def flame():
    """A flame held under a hand: breath, and small cracks."""
    s = 7.0
    x = band(noise(s), 160, 900) * wander(s, 0.3, 1, 70) + 0.35 * band(noise(s), 2500, 7000) * wander(s, 0, 1, 90) ** 3
    for _ in range(26):
        i = own.integers(0, len(x) - 2000)
        x[i:i + 700] += decay(own.uniform(-1, 1, 700), 0.006) * own.uniform(0.3, 1.3)
    save("loop_p84_flame", seamless(x, 1.0), 0.6)


def out():
    """It goes out: a breath, and then hot stone that ticks as it cools."""
    s = 2.4
    breath = band(noise(s), 300, 3800) * np.interp(times(s), [0, 0.03, 0.25, 1.2, s], [0, 1, 0.45, 0.06, 0])
    low = decay(sine(slide(120, 52, 0.7, 0.5), 0.7), 0.4, 0.01) * 0.7
    ticks = mix(s, *[(0.5 + 1.7 * own.random() ** 1.5, ring(own.uniform(1800, 4200), GLASS, 0.08), own.uniform(0.03, 0.10)) for _ in range(11)])
    save("p84_out", room(mix(s, (0, breath, 0.8), (0.02, low, 0.9), (0, ticks, 1.0)), 1.4, 0.25), 0.75)


def bells(name, notes, gap, seconds, peak):
    x = mix(seconds, *[(i * gap, ring(hertz(n), [(1, 1, 1.4), (2.0, 0.35, 0.8), (3.01, 0.15, 0.4), (5.4, 0.05, 0.15)], 2.2), 0.6) for i, n in enumerate(notes)])
    air = band(noise(seconds), 2500, 8000) * np.interp(times(seconds), [0, seconds * 0.4, seconds], [0, 0.06, 0])
    save(name, shape(room(x + air, 2.2, 0.5, 5000), 0.02, 1.0), peak)


def rise():
    bells("p84_rise", (67, 74, 79, 83, 86), 0.42, 4.2, 0.5)


def catch():
    """A lamp takes fire."""
    s = 0.9
    whoof = band(noise(s), 180, 1600) * np.interp(times(s), [0, 0.05, 0.18, 0.5, s], [0, 0.5, 1, 0.2, 0])
    save("p84_catch", room(mix(s, (0, whoof, 1.0), (0.06, ring(hertz(79), GLASS, 0.8), 0.22)), 1.4, 0.3), 0.6)


def gold():
    """Gold runs over marble."""
    s = 4.0
    x = silence(s)
    for i in range(46):
        at = 0.05 + 3.2 * (i / 46) + own.uniform(0, 0.06)
        x += mix(s, (at, ring(own.choice([1046, 1174, 1318, 1568, 1760, 2093, 2349]) * own.uniform(0.995, 1.005), METAL, 0.7), 0.10 + 0.12 * own.random()))
    save("p84_gold", room(x + 0.1 * band(noise(s), 3000, 9000) * np.interp(times(s), [0, 2, s], [0, 0.6, 0]), 1.8, 0.35, 7000), 0.55)


def pour():
    s = 3.6
    x = band(noise(s), 1400, 7000) * wander(s, 0.5, 1, 40) * np.interp(times(s), [0, 0.7, 1.0, 2.9, s], [0, 0, 1, 0.7, 0]) * 0.5 + grains(s, 2400, 1500, 8000) * np.interp(times(s), [0, 0.7, 1.0, s], [0, 0, 1, 0.3])
    cloth = band(noise(0.7), 250, 1400) * np.hanning(int(0.7 * RATE)) * 0.35
    save("p84_pour", mix(s, (0, x, 1.0), (0, cloth, 1.0)), 0.6)


def crumble():
    s = 1.1
    save("p84_crumble", grains(s, 700, 1800, 8500) * np.interp(times(s), [0, 0.08, s], [0, 1, 0]) + mix(s, (0, ring(2500, METAL, 0.25), 0.25)), 0.55)


def coin():
    save("p84_coin", room(mix(0.9, (0, ring(3150, METAL, 0.7), 0.8), (0.0, decay(band(noise(0.08), 900, 6000), 0.03), 0.4)), 0.8, 0.25, 7000), 0.55)


def keys():
    save("p84_keys", room(mix(1.2, *[(t, ring(p, METAL, 0.6), l) for t, p, l in ((0, 1240, 0.8), (0.07, 1730, 0.6), (0.17, 1100, 0.5), (0.31, 1840, 0.35), (0.44, 1290, 0.25))]), 0.9, 0.25, 6000), 0.55)


def adrian():
    """An old man's sigh, close to the ground."""
    s = 3.6
    t = times(s)
    breath = band(noise(s), 250, 1700) * np.interp(t, [0, 0.7, 1.1, 2.4, s], [0, 0.5, 0.15, 0.9, 0])
    f = np.interp(t, [0, 1.2, 1.7, 2.8, s], [96, 96, 118, 88, 80]) * (1 + 0.01 * wander(s, -1, 1, 30))
    p = 2 * np.pi * np.cumsum(f) / RATE
    hum = sum(np.sin(p * k) * sum(l / (1 + ((100 * k - a) / (w * 1.4)) ** 2) for a, w, l in FORMANTS["o"]) for k in range(1, 26)) * np.interp(t, [0, 1.2, 1.7, 2.5, 3.1, s], [0, 0, 0.8, 0.5, 0, 0])
    save("p84_adrian", room(breath * 0.5 + hum * 0.5, 1.6, 0.25, 2500), 0.6)


def dust():
    """Wind low over dry dust. Far off people murmur and weep, hardly to be heard."""
    s = 24.0
    x = circle(s, hill(120, 520), 5) * swell(s, 0.35, 6) + 0.30 * circle(s, hill(2600, 6500), 7) * swell(s, 0.0, 8, 9) ** 2
    crowd = silence(s)
    for _ in range(22):
        note = own.choice([45, 48, 50, 52, 55, 57, 60])
        long = own.uniform(1.4, 3.0)
        v = voices(note, long, [(0, own.choice(["o", "a", "e"]))], 2) * np.hanning(int((long + 1.2) * RATE) + 1)[: len(times(long + 1.2))]
        i = own.integers(0, len(crowd))
        n = np.arange(i, i + len(v)) % len(crowd)
        crowd[n] += v * own.uniform(0.2, 0.6)
    crowd = echo_loop(band(crowd, 120, 1100), 3.0, 0.9, 1400)
    save("loop_p84_dust", x * 0.5 + crowd / crowd.std() * 0.10, 0.5, 3)


ALL = {f.__name__: f for f in (gloria, quake, flame, out, rise, catch, gold, pour, crumble, coin, keys, adrian, dust)}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        ALL[name]()
        print(name)
