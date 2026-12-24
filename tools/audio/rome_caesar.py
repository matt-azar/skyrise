#!/usr/bin/env python3
"""Makes the sounds of Caesar's house on the Julius Caesar floor in art/sounds.

  tools/audio/rome_caesar.py          Make whatever is missing
  tools/audio/rome_caesar.py NAME     Make these again
"""
import sys

from synth import *



def wobble(seconds, step, low, high):
    n = int(seconds / step) + 2
    return np.interp(times(seconds), np.arange(n) * step, dice.uniform(low, high, n))


def drops(seconds, count, low, high, loud=1.0):
    out = silence(seconds)
    for _ in range(count):
        pitch, long = dice.uniform(low, high), dice.uniform(0.02, 0.07)
        blip = decay(sine(slide(pitch, pitch * dice.uniform(1.2, 1.9), long), long), long * 0.8, 0.001)
        i = dice.integers(0, len(out) - len(blip))
        out[i: i + len(blip)] += blip * loud * dice.uniform(0.1, 1) ** 2
    return out


def loop_rome_caesar_rain():
    """Rain into a pool, indoors."""
    x = band(noise(12), 900, 7000) * 0.09 * wobble(12, 0.7, 0.7, 1) + band(noise(12), 200, 900) * 0.07
    return seamless(room(x + drops(12, 1500, 700, 2600, 0.28) + drops(12, 90, 300, 800, 0.5), 0.8, 0.25), 1.5)


def loop_rome_caesar_spouts():
    """A hundred thin jets into deep water."""
    x = band(noise(10), 400, 3800) * 0.35 * wobble(10, 0.4, 0.75, 1) + band(noise(10), 90, 400) * 0.6 * wobble(10, 0.3, 0.5, 1)
    return seamless(room(x + drops(10, 1400, 250, 1300, 0.5), 1.6, 0.35), 1.5)


def loop_rome_caesar_dream():
    """Low voices that are not voices, and something breathing."""
    t = times(24)
    x = silence(24)
    for pitch, loud, slow in ((55, 1, 0.05), (82.4, 0.6, 0.07), (110.4, 0.4, 0.06), (130.6, 0.32, 0.043), (164.6, 0.2, 0.09), (220.9, 0.12, 0.055)):
        x += sine(pitch * (1 + 0.003 * np.sin(2 * np.pi * slow * 2.1 * t)), 24) * loud * (0.55 + 0.45 * np.sin(2 * np.pi * slow * t + pitch))
    breath = band(noise(24), 250, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4.65)) ** 3 * 0.8
    glass = mix(24, *[(dice.uniform(0, 21), ring(dice.choice([523.3, 622.3, 784, 932.3]), GLASS, 2.6) * shape(np.ones(int(2.6 * RATE)), 0.6, 1.8), 0.05) for _ in range(9)])
    return seamless(room(x * 0.5 + breath * 0.4 + glass, 3.0, 0.5, 2500), 3.0)


def loop_rome_caesar_pipe():
    """A reed pipe in the courtyard, on a day when nothing happened."""
    scale = {"d": 293.7, "e": 329.6, "f": 349.2, "g": 392.0, "a": 440.0, "b": 493.9, "c": 523.3, "D": 587.3, "E": 659.3}
    tune = "d2 a3 g1 a2 f2 e4 d1 e1 f1 g1 a4 c2 b1 a1 g3 e1 f2 e1 d1 e6 .2 a2 D3 c1 b2 a2 g3 f1 e2 g2 a4 f1 e1 d1 c1 d2 e2 d6 .3".replace("c1 d2 e2 d6", "e1 d2 e2 d6")
    out, at = silence(34), 0.3
    for note in tune.split():
        long = int(note[1:]) * 0.36
        if note[0] != ".":
            n = long * 0.97 + 0.08
            pitch = scale[note[0]] * (1 + 0.006 * np.sin(2 * np.pi * 5.1 * times(n)) * np.clip(times(n) - 0.25, 0, 0.6))
            tone = sine(pitch, n) + 0.32 * sine(pitch * 2, n) + 0.2 * sine(pitch * 3, n) + 0.07 * sine(pitch * 5, n) + 0.05 * band(noise(n), 1500, 6000)[: int(n * RATE)]
            out = mix(34, (0, out, 1), (at, shape(tone, 0.05, 0.09), 0.5))
        at += long
    return seamless(room(out, 1.8, 0.35, 5000), 0.8)


def rome_caesar_notice():
    return room(shape(ring(392, GLASS, 2.6) + ring(588, GLASS, 2.6) * 0.5, 0.15, 1.2), 2.4, 0.5)


def rome_caesar_shine():
    x = silence(2.4)
    for i, pitch in enumerate((523.3, 659.3, 784)):
        x = mix(2.4, (0, x, 1), (i * 0.09, ring(pitch, GLASS, 1.8), 0.6))
    return room(x, 1.6, 0.3)


def rome_caesar_gust():
    x = band(noise(2.6), 120, 1100) * np.interp(times(2.6), [0, 0.7, 1.3, 2.6], [0, 1, 0.7, 0])
    whistle = sine(420 + 90 * np.sin(times(2.6) * 2.7), 2.6) * np.interp(times(2.6), [0, 1, 2.6], [0, 0.05, 0])
    return x + whistle


def cloth(seconds, low, high, moves):
    return sum(band(noise(seconds), low, high) * np.interp(times(seconds), [0, a, a + 0.07, a + b, seconds], [0, 0, 1, 0, 0]) for a, b in moves)


def rome_caesar_sheets():
    return cloth(1.1, 300, 4200, ((0.02, 0.45), (0.4, 0.55)))


def rome_caesar_cloth():
    return cloth(1.2, 180, 2600, ((0.03, 0.4), (0.36, 0.7)))


def rome_caesar_tile():
    return ring(1150, WOOD, 0.3) + ring(2380, WOOD, 0.3) * 0.5 + decay(band(noise(0.3), 2000, 8000), 0.012)


def rome_caesar_grind():
    x = band(noise(1.05), 90, 900) * wobble(1.05, 0.03, 0.3, 1) * np.interp(times(1.05), [0, 0.1, 0.85, 1.05], [0, 1, 0.8, 0])
    return mix(1.4, (0, x, 1), (0.98, ring(210, WOOD, 0.35), 1.4))


def pour(seconds, rise):
    x = band(noise(seconds), 500, 3000) * 0.3 + drops(seconds, int(420 * seconds), 350, 1100 * rise, 0.7)
    return shape(x, 0.06, 0.25)


def rome_caesar_pour():
    return pour(1.5, 1.3)


def rome_caesar_hiss():
    return band(noise(1.8), 2500, 9000) * np.interp(times(1.8), [0, 0.04, 0.4, 1.8], [0, 1, 0.35, 0])


def rome_caesar_clay():
    return ring(330, [(1, 1, 0.12), (2.4, 0.6, 0.08), (4.7, 0.3, 0.05)], 0.5) + shape(band(noise(0.5), 700, 3500) * wobble(0.5, 0.02, 0, 1), 0.02, 0.3) * 0.3


def rome_caesar_grain():
    x = silence(1.0)
    for _ in range(190):
        x = mix(1.0, (0, x, 1), (0.12 + abs(dice.normal(0, 0.18)), decay(band(noise(0.02), 2500, 9000), 0.006), dice.uniform(0.1, 0.9)))
    return x


def cluck(plan):
    """A hen: quick notes in the throat, some of them drawn out."""
    out = silence(sum(p[0] for p in plan) + 0.5)
    at = 0.05
    for gap, pitch, long in plan:
        f = pitch * (1 + 0.35 * np.sin(np.linspace(0, np.pi, int(long * RATE))) + 0.02 * np.sin(2 * np.pi * 55 * times(long)))
        x = sum(sine(f * k, long, k) * v for k, v in ((1, 0.5), (2, 1), (3, 0.8), (4, 0.5), (5, 0.35), (7, 0.15)))
        x = band(x + 0.5 * band(noise(long), 600, 3000), 380, 3300) * np.sin(np.linspace(0, np.pi, len(x))) ** 0.6
        out = mix(len(out) / RATE, (0, out, 1), (at, x, 0.6))
        at += gap
    return room(out, 0.3, 0.12)


def rome_caesar_cluck_1():
    return cluck([(0.24, 310, 0.09), (0.2, 330, 0.08), (0.3, 300, 0.1), (0.5, 420, 0.3)])


def rome_caesar_cluck_2():
    return cluck([(0.35, 270, 0.4), (0.22, 340, 0.08)])


def rome_caesar_cluck_3():
    return cluck([(0.17, 350, 0.07), (0.17, 340, 0.07), (0.17, 360, 0.07), (0.4, 320, 0.12)])


def rome_caesar_peck():
    x = cluck([(0.2, 350, 0.07), (0.16, 380, 0.07), (0.16, 340, 0.07), (0.2, 400, 0.08), (0.16, 350, 0.07), (0.3, 370, 0.1), (0.2, 390, 0.08), (0.3, 340, 0.1)])
    for _ in range(26):
        x = mix(len(x) / RATE, (0, x, 1), (dice.uniform(0, 1.9), ring(dice.uniform(700, 1300), WOOD, 0.08), dice.uniform(0.3, 1)))
    return x


def rome_caesar_wings():
    x = silence(2.4)
    for k in range(4):
        beat = dice.uniform(0.085, 0.12)
        for i in range(int(2.0 / beat)):
            x = mix(2.4, (0, x, 1), (i * beat + k * 0.03, shape(band(noise(0.06), 400, 2600), 0.02, 0.03), 0.4 * np.sin(np.pi * i * beat / 2.0)))
    return x


def rome_caesar_heartbeat():
    x = silence(3.4)
    for i in range(3):
        for d, loud in ((0, 1), (0.28, 0.7)):
            thud = decay(sine(slide(70, 42, 0.25), 0.25), 0.16, 0.012) + 0.25 * decay(band(noise(0.25), 60, 300), 0.05, 0.01)
            x = mix(3.4, (0, x, 1), (0.05 + i * 1.1 + d, thud, loud))
    return x


def rome_caesar_stir():
    return shape(band(noise(1.1), 200, 1300) * (0.5 + 0.5 * np.sin(times(1.1) * 11)), 0.1, 0.3) + mix(1.1, (0.2, ring(520, WOOD, 0.3), 0.3), (0.75, ring(480, WOOD, 0.3), 0.25))


def rome_caesar_bite():
    return mix(0.5, *[(0.02 + i * 0.07, decay(band(noise(0.08), 300, 4000), 0.03), 0.8 - i * 0.12) for i in range(4)])


def rome_caesar_door():
    """Two tall leaves on dry pivots, and the boom when they meet."""
    creak = silence(2.2)
    at = 0.05
    while at < 1.95:
        creak = mix(2.2, (0, creak, 1), (at, ring(dice.uniform(170, 230) * (1 + 0.2 * np.sin(at * 2)), [(1, 1, 0.05), (2.3, 0.7, 0.04), (3.9, 0.4, 0.03)], 0.1), dice.uniform(0.3, 1)))
        at += dice.uniform(0.012, 0.045)
    boom = decay(sine(slide(95, 48, 0.7), 0.7), 0.4) + decay(band(noise(0.7), 60, 900), 0.12)
    return room(mix(3.4, (0, creak * np.interp(times(2.2), [0, 0.3, 1.8, 2.2], [0.3, 1, 0.7, 0]), 0.35), (2.12, boom, 1.3)), 1.4, 0.3)


def rome_caesar_bar():
    return room(mix(1.3, (0, shape(band(noise(0.6), 150, 1500), 0.1, 0.3), 0.25), (0.7, ring(140, WOOD, 0.5), 1.4), (0.74, ring(310, METAL, 0.5), 0.35), (0.8, ring(120, WOOD, 0.4), 0.9)), 0.8, 0.25)


def rome_caesar_strike():
    """A bronze clock bell, eight times."""
    one = ring(415, BELL, 1.9)
    return room(mix(9.6, *[(i, one, 0.6) for i in range(8)]), 1.8, 0.3)


def rome_caesar_trumpet():
    """Straight bronze trumpets, out in the street."""
    out = silence(4.2)
    for at, long, pitch in ((0, 0.22, 233.1), (0.26, 0.22, 233.1), (0.52, 1.0, 349.2), (1.62, 0.22, 349.2), (1.88, 1.9, 466.2)):
        for voice in (1.0, 1.004, 0.748):
            n = long + 0.08
            f = pitch * voice * (1 - 0.05 * np.exp(-times(n) * 26))
            x = sum(sine(f * k, n) * v * np.interp(times(n), [0, 0.03 + 0.012 * k, n], [0, 1, 0.8]) for k, v in ((1, 0.6), (2, 1), (3, 0.9), (4, 0.6), (5, 0.45), (6, 0.3), (8, 0.15)))
            out = mix(4.2, (0, out, 1), (at, shape(x, 0.02, 0.07), 0.25))
    return room(band(out, 180, 3200), 2.4, 0.45)


def rome_caesar_click():
    return ring(1900, METAL, 0.12) * 0.4 + ring(900, WOOD, 0.12) + decay(band(noise(0.12), 2000, 9000), 0.006)


def rome_caesar_peg():
    return ring(1400, WOOD, 0.12) + 0.5 * decay(band(noise(0.12), 1500, 6000), 0.01)


def rome_caesar_stamp():
    return mix(0.6, (0, ring(180, WOOD, 0.3), 1.2), (0.0, decay(band(noise(0.2), 200, 2000), 0.03), 0.8), (0.28, shape(band(noise(0.2), 900, 4000), 0.05, 0.1), 0.15))


def rome_caesar_unlock():
    lift = shape(band(noise(1.2), 100, 900) * wobble(1.2, 0.03, 0.3, 1), 0.1, 0.4)
    return room(mix(2.6, (0, ring(700, METAL, 0.4), 0.8), (0.16, ring(480, METAL, 0.5), 1.0), (0.4, ring(160, WOOD, 0.3), 1.0), (0.6, lift, 0.6), (1.8, ring(130, WOOD, 0.5), 1.0)), 0.8, 0.2)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_caesar", "loop_rome_caesar"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
