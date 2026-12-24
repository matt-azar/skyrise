#!/usr/bin/env python3
"""Makes the sounds of the cars at the Comet Drive-In: two dance records nobody ever cut,
the static between stations, and the motor of the folding top. The horn, doors and engine are the garage's.

  tools/audio/diner_cars.py                       Make whatever is missing
  tools/audio/diner_cars.py loop_diner_cars_slow  Make these again
"""
import sys

from synth import *


def am(x, hiss=.02):
    """What a dashboard loudspeaker leaves of it."""
    x = band(np.tanh(x / np.abs(x).max() * 1.6), 190, 4300)
    n = len(x); t = np.arange(n) / RATE; long = n / RATE
    fade = 1 - .12 * (.5 + .5 * np.sin(2 * np.pi * 2 * t / long)) # The signal comes and goes, in whole waves.
    crackle = np.fft.irfft(np.fft.rfft(dice.normal(size=n)) * ((np.fft.rfftfreq(n, 1 / RATE) > 1200) & (np.fft.rfftfreq(n, 1 / RATE) < 5200)), n)
    return x / np.abs(x).max() * fade + crackle / np.abs(crackle).max() * hiss


def voices_(note, seconds, loud, vowel=(480, 980)):
    """Somebody in the back going "ooh"."""
    f, t = hertz(note), times(seconds + .15); out = 0
    for d in (.996, 1.0, 1.005):
        wob = .011 * np.sin(2 * np.pi * (5.1 + d) * t + d * 9) * np.minimum(t / .35, 1)
        out = out + sum(np.sin(2 * np.pi * f * d * k * t + k * wob * 7) / k ** 1.25 for k in range(1, 12))
    out = band(out, vowel[0] * .7, vowel[0] * 1.3) + .5 * band(out, vowel[1] * .85, vowel[1] * 1.15) + .10 * band(out, 2300, 3000)
    return shape(out / 6 * loud, .09, .16)


def ahh(note, seconds, loud): return voices_(note, seconds, loud, (690, 1130))


def snap(_, seconds, loud): return decay(band(noise(.07), 1300, 5200), .035) * loud


def drum(note, seconds, loud): return snare(loud) if note else kick(loud)


def tick(_, seconds, loud): return brush(.05, loud)


def together(tempo, beats, *parts):
    x = [play(how, notes, tempo, beats) for how, notes, _ in parts]; n = min(map(len, x))
    return sum(a[:n] * w for a, (_, _, w) in zip(x, parts))


def loop_diner_cars_slow():
    """A slow dance in 12/8. Four voices, one piano, and a tenor who has been left before."""
    # C, A minor, F, G7, twice over, a middle part, and round again. Twelve eighths are counted as four beats.
    turn = [(48, 64, 67, 72), (45, 64, 69, 72), (41, 65, 69, 72), (43, 65, 71, 74)]
    bars = turn * 2 + [(41, 65, 69, 72), (41, 65, 68, 72), (48, 64, 67, 72), (48, 64, 70, 72), (41, 65, 69, 72), (41, 65, 68, 72), (50, 66, 69, 72), (43, 65, 71, 74)] + turn
    keys, low, oohs, kit, hat, tune = [], [], [], [], [], []
    for i, (root, *c) in enumerate(bars):
        t = i * 4
        keys += [(t + k / 3, n + 0, .28, .42 if k % 3 == 0 else .27) for k in range(12) for n in c]
        low += [(t, root, .9, .9), (t + 1 + 2 / 3, root, .3, .5), (t + 2, root + 7 if root < 45 else root - 5, .9, .8), (t + 3 + 2 / 3, root + 4, .3, .5)]
        oohs += [(t, n, 3.7, .5) for n in c] if i % 4 != 3 else [(t, n, 1.5, .55) for n in c] + [(t + 2, n + 2 if n < 70 else n, 1.6, .5) for n in c]
        kit += [(t, 0, .2, .55), (t + 1, 1, .2, .28), (t + 2, 0, .2, .5), (t + 3, 1, .2, .30)]
        hat += [(t + k / 3, 0, .1, .16 if k % 3 else .24) for k in range(12)]
    line = [(0, 76, 2.6), (2.67, 74, .33), (3, 72, .9), (4, 72, 1.6), (5.67, 71, .33), (6, 69, 1.9), (8, 69, 1.3), (9.33, 72, .67), (10, 77, 1.6), (11.67, 76, .33), (12, 74, 3.4),
            (16, 76, 1.6), (17.67, 79, .33), (18, 79, 1.6), (19.67, 76, .33), (20, 76, 1.3), (21.33, 74, .67), (22, 72, 1.8), (24, 69, 1), (25, 72, 1), (26, 74, 1), (27, 76, 1), (28, 74, 3.6)]
    mid = [(32, 81, 2.6), (34.67, 79, .33), (35, 77, .9), (36, 80, 2.6), (38.67, 79, .33), (39, 77, .9), (40, 79, 3.6), (44, 76, 1), (45, 74, 1), (46, 72, 1.8), (48, 81, 2.6), (50.67, 79, .33), (51, 77, .9), (52, 80, 1.6), (54, 77, 1.8), (56, 78, 2), (58, 74, 1.8), (60, 79, 3.7)]
    end = [(b + 64, n, l) for b, n, l in line[:11]]
    def tenor(note, seconds, loud): # A saxophone, breathing.
        f, t = hertz(note), times(seconds + .1)
        scoop = f * (1 - .045 * np.exp(-t * 16)) * (1 + .006 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(t / .5, 1)); p = 2 * np.pi * np.cumsum(scoop) / RATE
        x = sum(np.sin(k * p) * w for k, w in zip(range(1, 11), (1, .8, .9, .55, .5, .35, .3, .2, .14, .1)))
        return shape(np.tanh((band(x, 220, 3600) + .06 * band(noise(len(t) / RATE + .01), 900, 5000)[: len(t)]) * .6) * loud, .035, .09)
    x = together(66, len(bars) * 4, (piano, keys, .55), (bass, low, .95), (voices_, oohs, .62), (drum, kit, .6), (tick, hat, .6), (tenor, [(b, n - 12, l, .5) for b, n, l in line + mid + end], .52))
    return am(echo_loop(x, 1.4, .30))


def loop_diner_cars_fast():
    """Twelve bars, three times. The guitar has somewhere to be."""
    roots = [45] * 4 + [50] * 2 + [45] * 2 + [52, 50, 45, 52]
    low, kit, hat, chop, keys, lead = [], [], [], [], [], []
    for turn in range(3):
        for i, r in enumerate(roots):
            t = (turn * 12 + i) * 4
            low += [(t + k, r - 12 + n, .85, .9) for k, n in enumerate((0, 4, 7, 9))] if i % 2 == 0 else [(t + k, r - 12 + n, .85, .9) for k, n in enumerate((10, 9, 7, 4))]
            kit += [(t, 0, .2, .8), (t + 1, 1, .2, .5), (t + 2, 0, .2, .7), (t + 2.67, 0, .2, .4), (t + 3, 1, .2, .55)]
            hat += [(t + k + o, 0, .1, .30 if o == 0 else .18) for k in range(4) for o in (0, .67)]
            for k in range(4): # Two strings, back and forth.
                chop += [(t + k, r, .5, .55), (t + k, r + (7 if k % 2 == 0 else 9), .5, .5), (t + k + .67, r, .25, .35), (t + k + .67, r + (7 if k % 2 == 0 else 9), .25, .32)]
            if turn != 1: keys += [(t + k / 3, r + 24 + n, .25, .22) for k in range(12) for n in (4, 7)]
    riff = [(0, 69, .6), (.67, 72, .3), (1, 73, .9), (2, 76, .6), (2.67, 78, .3), (3, 76, .9), (4.67, 79, .3), (5, 78, .6), (5.67, 76, .3), (6, 73, .6), (6.67, 72, .3), (7, 69, .9)]
    for bar, up in ((0, 0), (4, 5), (6, 0)): lead += [(48 + bar * 4 + b, n + up, l, .7) for b, n, l in riff if bar != 4 or b < 8]
    lead += [(48 + 32 + b, n, l, .7) for b, n, l in ((0, 76, .6), (.67, 80, .3), (1, 83, 1.6), (3, 80, .9), (4, 74, .6), (4.67, 78, .3), (5, 81, 1.6), (7, 78, .9), (8, 81, .3), (8.33, 81, .3), (8.67, 81, .3), (9, 79, .6), (9.67, 78, .3), (10, 76, .6), (10.67, 73, .3), (11, 69, .9), (12, 76, 2.5))]
    lead += [(96 + b, n, l, .55) for b, n, l in riff] + [(96 + 32 + 8 + b, n, l, .6) for b, n, l in ((0, 81, .6), (1, 79, .6), (2, 76, .6), (3, 73, .6), (4, 76, 2.5))]
    def guitar(note, seconds, loud): return np.tanh(pluck(note, seconds, 1) * 2.4) * loud * .6
    x = together(168, 144, (bass, low, .95), (drum, kit, .8), (tick, hat, .7), (guitar, chop, .45), (piano, keys, .5), (guitar, lead, .75))
    return am(echo_loop(x, .5, .35), .015)


def loop_diner_cars_static():
    n = 11.0; t = times(n)
    x = band(noise(n), 500, 4200) * (.55 + .3 * np.sin(2 * np.pi * t * 2 / n) + .15 * np.sin(2 * np.pi * t * 5 / n))
    for _ in range(26): # Lightning a long way off.
        x += mix(n, (dice.uniform(.2, n - .5), decay(band(noise(.2), 300, 5000), dice.uniform(.01, .09)), dice.uniform(.5, 2.4)))
    whistle = sine(900 + 500 * np.sin(2 * np.pi * t / n), n) * .035 * (.5 + .5 * np.sin(2 * np.pi * 3 * t / n))
    return seamless(x * .5 + whistle, 1.0)


def diner_cars_top():
    """Four seconds of hydraulic pump and canvas, and a latch."""
    n = 4.6; t = times(4.0); load = 1 - .10 * np.sin(np.pi * t / 4) ** 2
    pump = sum(np.sin(2 * np.pi * np.cumsum(116 * k * load) / RATE) / k ** .9 for k in (1, 2, 3, 5, 7)) * .3 + band(noise(4.0), 500, 2600) * .22 * (1 + .4 * np.sin(2 * np.pi * 19 * t))
    cloth = band(noise(4.0), 200, 1500) * np.abs(band(noise(4.0), high=3)) * 26
    return room(mix(n, (0, shape(pump, .12, .2), .8), (0, shape(cloth, .3, .4), .8), (3.95, decay(sine(slide(150, 75, .15), .15), .1), 1.0), (3.95, ring(430, METAL, .25), .4), (4.12, ring(900, METAL, .12), .35)), .5, .15)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("diner_cars_", "loop_diner_cars_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                x = make(); save(name, x, quality=1 if name.startswith("loop") else 2)
                y = x / np.abs(x).max() * .7
                print(name, round(len(x) / RATE, 1), "s", round(20 * np.log10(np.sqrt(np.mean(y ** 2))), 1), "dB", (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
