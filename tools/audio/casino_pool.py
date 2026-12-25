#!/usr/bin/env python3
"""Makes the sounds of the Oasis Deck and the Porthole bar. Name some to make only those again."""
import sys

from synth import *


def marimba(note, seconds, loud):
    f = hertz(note)
    return ring(f, [(1, 1, 0.55 * (440 / f) ** 0.4), (3.93, 0.28, 0.12), (9.2, 0.08, 0.04)], 0.9) * loud


def guiro(seconds=0.22, loud=0.2):
    x = band(noise(seconds), 2500, 8000) * (0.4 + 0.6 * (np.sin(2 * np.pi * 70 * times(seconds)) > 0))
    return shape(x, 0.03, 0.06) * loud


def conga(pitch=200, loud=0.4):
    return mix(0.3, (0, decay(sine(slide(pitch * 1.25, pitch, 0.3, 0.3), 0.3), 0.2), loud), (0, decay(band(noise(0.05), 800, 3000), 0.02), loud * 0.4))


def lay(tempo, beats, *drums):
    """Hits at beats: (sound maker, [beats])."""
    beat = 60 / tempo
    out = silence(beats * beat)
    for hit, places in drums:
        for place in places:
            x, i = hit(), int(place * beat * RATE)
            n = min(len(x), len(out) - i)
            out[i:i + n] += x[:n]
    return out


def same(*tracks):
    n = min(len(t) for t in tracks)
    return sum(t[:n] for t in tracks)


def casino_pool_waltz():
    """The mermaid's waltz: 32 bars of vibes over plucked strings, a swell, and a last chord. 132 beats a minute."""
    chords = [(48, 64, 67, 71), (45, 64, 67, 72), (50, 65, 69, 72), (43, 65, 69, 71), (48, 64, 67, 71), (40, 62, 67, 71), (41, 64, 69, 72), (43, 65, 69, 71)]
    tune = [(0, 79, 2), (2, 76, 1), (3, 72, 3), (6, 77, 2), (8, 74, 1), (9, 71, 3), (12, 76, 1), (13, 79, 1), (14, 83, 1), (15, 83, 2), (17, 79, 1), (18, 81, 2), (20, 77, 1), (21, 74, 3)]
    second = [(0, 84, 3), (3, 81, 2), (5, 79, 1), (6, 81, 2), (8, 77, 1), (9, 79, 3), (12, 76, 2), (14, 79, 1), (15, 74, 3), (18, 77, 1), (19, 76, 1), (20, 74, 1), (21, 71, 3)]
    melody, plucks, low, pads = [], [], [], []
    for part in range(4):
        for beat, note, long in (second if part == 2 else tune):
            melody.append((part * 24 + beat, note + (12 if part == 3 and note < 80 else 0), long, 0.5))
        for bar, chord in enumerate(chords):
            at = part * 24 + bar * 3
            low.append((at, chord[0], 1.6, 0.55))
            plucks += [(at + 1, n, 0.8, 0.3) for n in chord[1:]] + [(at + 2, n, 0.8, 0.22) for n in chord[1:]]
            if part:
                pads += [(at, n, 3, 0.12) for n in chord[1:]]
    end = 96
    melody += [(end, n, 5, 0.4) for n in (72, 76, 79, 83, 86)]
    low.append((end, 36, 4, 0.6))
    out = same(play(vibes, melody, 132, 104), play(pluck, plucks, 132, 104) * 0.7, play(bass, low, 132, 104) * 0.7, play(strings, pads or [(0, 60, 1, 0)], 132, 104))
    return shape(room(out, 1.6, 0.35)[: int(48.5 * RATE)], 0.01, 1.5)


def loop_casino_pool_marimba():
    """Marimba Moon: slow and swaying, 16 bars."""
    chords = [(45, 60, 64, 67), (50, 60, 65, 69), (43, 59, 65, 69), (48, 59, 64, 67)] * 4
    tune = [(0, 76, 1.5, .5), (1.5, 74, .5, .4), (2, 72, 1, .5), (3, 69, 1, .4), (4, 77, 1.5, .5), (5.5, 76, .5, .4), (6, 74, 2, .5), (8.5, 71, .5, .4), (9, 74, .5, .4), (9.5, 77, .5, .5), (10, 79, 1, .5), (11, 77, 1, .4), (12, 76, 3, .5)]
    melody = [(b + k * 16, n + (0, 0, 5, 0)[k] - (0, 0, 0, 0)[k], l, v) for k in range(4) for b, n, l, v in tune]
    rolls = [(bar * 4 + i * 0.5, chords[bar][1 + (i * 2) % 3] , 0.4, 0.24 + 0.08 * (i % 2 == 0)) for bar in range(16) for i in range(8)]
    low = [(bar * 4 + b, c[0] + d, 1.2, .55) for bar, c in enumerate(chords) for b, d in ((0, 0), (1.5, 7), (3, 0))]
    drums = lay(92, 64, (lambda: conga(180, .3), [b + s for b in range(0, 64, 4) for s in (1, 3.5)]), (lambda: conga(260, .22), [b + s for b in range(0, 64, 4) for s in (1.5, 3)]), (lambda: brush(.07, .12), [b * .5 for b in range(128)]))
    return echo_loop(same(play(marimba, melody, 92, 64), play(marimba, rolls, 92, 64), play(bass, low, 92, 64) * .8, drums), 1.6, .35)


def loop_casino_pool_chacha():
    """Cha-Cha Mirage: organ and trumpet, with the three steps at the end of each bar."""
    chords = [(45, 57, 60, 64), (45, 57, 60, 64), (50, 57, 62, 65), (40, 56, 62, 64)] * 4
    stabs = [(bar * 4 + b, n, .3, .3) for bar, c in enumerate(chords) for b in (0, 1.5, 2.5, 3, 3.5) for n in c[1:]]
    low = [(bar * 4 + b, c[0] + d, .7, .65) for bar, c in enumerate(chords) for b, d in ((0, 0), (1.5, 7), (2.5, 12), (3, 7))]
    tune = [(0, 76, .5, .5), (.5, 76, .5, .4), (1, 77, .5, .5), (1.5, 76, 1, .5), (3, 72, .5, .4), (3.5, 74, .5, .5), (4, 76, 2, .5), (7, 69, .5, .4), (7.5, 72, .5, .5), (8, 74, .5, .5), (8.5, 74, .5, .4), (9, 76, .5, .5), (9.5, 77, 1.5, .5), (11, 76, .5, .4), (11.5, 74, .5, .4), (12, 71, 1, .5), (13, 74, 1, .5), (14, 68, 2, .5)]
    lead = [(b + k * 16, n, l, v) for k in (0, 1, 3) for b, n, l, v in tune]
    answer = [(32 + b, n - 12, l, v * .8) for b, n, l, v in tune]
    drums = lay(118, 64, (lambda: guiro(.24, .22), [b + 0. for b in range(0, 64, 2)]), (lambda: guiro(.09, .16), [b + s for b in range(1, 64, 2) for s in (0, .5)]), (lambda: conga(210, .34), [b + s for b in range(0, 64, 4) for s in (1, 3, 3.5)]), (lambda: ring(1150, [(1, 1, .09), (1.5, .6, .06)], .15) * .14, range(64)))
    return echo_loop(same(play(muted_trumpet, lead, 118, 64), play(clarinet, answer, 118, 64), play(organ, stabs, 118, 64) * .7, play(bass, low, 118, 64) * .8, drums), 1.0, .25)


def loop_casino_pool_slow():
    """Slow Boat to Barstow: steel strings that slide, over brushes."""
    def slide_guitar(note, seconds, loud):
        t = times(seconds + .5)
        bend = hertz(note) * 2 ** (-(np.exp(-t * 9)) * 1.6 / 12) * (1 + .004 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(t / .5, 1))
        x = sum(sine(bend * k, seconds + .5) / k ** 1.9 for k in (1, 2, 3, 4))
        return shape(x * np.exp(-t * .7) * loud, .03, .4)
    chords = [(41, 57, 60, 65), (43, 58, 62, 67), (48, 58, 64, 67), (41, 57, 60, 65), (46, 58, 62, 65), (41, 57, 60, 65), (48, 58, 64, 67), (41, 57, 60, 65)] * 2
    tune = [(0, 69, 2, .5), (2, 72, 1, .4), (3, 74, 1, .4), (4, 74, 3, .5), (7, 72, 1, .4), (8, 70, 2, .5), (10, 67, 2, .4), (12, 69, 4, .5), (16, 74, 2, .5), (18, 77, 2, .5), (20, 76, 1, .4), (21, 74, 1, .4), (22, 72, 2, .5), (24, 70, 2, .4), (26, 72, 1, .4), (27, 64, 1, .4), (28, 65, 4, .5)]
    strum = [(bar * 4 + b + i * .03, n, 1, .3) for bar, c in enumerate(chords) for b in (1, 3) for i, n in enumerate(c[1:])]
    low = [(bar * 4 + b, c[0] + d, 1.6, .5) for bar, c in enumerate(chords) for b, d in ((0, 0), (2, 7 if c[0] < 46 else -5))]
    drums = lay(76, 64, (lambda: brush(.2, .16), [b + 0. for b in range(1, 64, 2)]), (lambda: brush(.06, .08), [b + .66 for b in range(64)]))
    return echo_loop(same(play(slide_guitar, tune + [(b + 32, n, l, v) for b, n, l, v in tune], 76, 64), play(pluck, strum, 76, 64) * .8, play(bass, low, 76, 64) * .8, drums), 1.8, .35)


def casino_pool_chip():
    """The gold chip comes up: water, and a run of small bells."""
    return room(mix(2.4, (0, decay(band(noise(.6), 400, 2500), .4), .25), *[(.12 + i * .09, ring(n, BELL, 1.4), .45) for i, n in enumerate((784, 988, 1175, 1568, 1976))]), 1.4, .3)


def casino_pool_lever():
    return mix(.4, (0, ring(320, METAL, .3), .3), (.0, ring(170, WOOD, .2), .8), (.13, ring(240, WOOD, .15), .5), (.13, band(noise(.02), 1500, 6000), .3))


def casino_pool_ratchet():
    return mix(1.0, *[(i * .055 + .0008 * i * i, ring(1500 + 60 * (i % 3), METAL, .05), .5) for i in range(14)], *[(i * .055 + .0008 * i * i, ring(420, WOOD, .04), .5) for i in range(14)])


def casino_pool_cue():
    return room(mix(.8, (0, ring(1568, BELL, .7), .6), (.07, ring(2093, BELL, .6), .4)), .8, .2)


def casino_pool_applause():
    """Forty pairs of hands behind glass."""
    out = silence(5.0)
    for _ in range(40):
        t, gap, own = dice.uniform(0, .5), dice.uniform(.17, .27), dice.uniform(900, 1900)
        while t < 4.6:
            clap = decay(band(noise(.05), own * .6, own * 1.8), .022) * dice.uniform(.3, 1) * min(1, t * 2 + .3) * max(0, 1 - (t / 4.8) ** 3)
            i = int(t * RATE)
            out[i:i + len(clap)] += clap
            t += gap * dice.uniform(.88, 1.12)
    return room(out, 1.1, .35, 3000)


def casino_pool_mug():
    return mix(.35, (0, ring(410, WOOD, .3), .8), (.01, ring(980, GLASS, .2), .25))


def casino_pool_blender():
    n = 1.75
    pitch = np.concatenate([slide(60, 230, .35), slide(230, 215, n - .55), slide(215, 50, .2)])
    motor = sum(sine(pitch * k, n)[: len(pitch)] / k for k in (1, 2, 3, 5, 7))
    crunch = band(noise(n), 700, 5000)[: len(pitch)] * (.4 + .6 * np.abs(band(noise(n), None, 18)[: len(pitch)]) / .03).clip(0, 1.4)
    return shape(motor * .3 + crunch * .4, .04, .12)


def casino_pool_push():
    return mix(1.3, (0, ring(210, WOOD, .2), .7), (.02, shape(band(noise(1.2), 300, 1800), .05, 1.0), .16))


def casino_pool_clack():
    return mix(.3, (0, ring(980, WOOD, .2), 1), (0, ring(2300, WOOD, .1), .5))


def casino_pool_gas():
    return shape(mix(.9, (0, band(noise(.25), 2000, 7000), .2), (.22, decay(band(noise(.6), 80, 900), .5, .03), 1)), .01, .1)


def casino_pool_sizzle():
    n = 1.1
    pops = silence(n)
    for t in dice.uniform(0, n - .05, 26):
        i = int(t * RATE)
        pop = decay(band(noise(.02), 1500, 8000), .008)
        pops[i:i + len(pop)] += pop * dice.uniform(.3, 1)
    return shape(band(noise(n), 3000, 9000) * .15 + pops, .1, .4)


def casino_pool_ice():
    n = 1.3
    bits = silence(n)
    for t in dice.uniform(.05, n - .1, 60):
        i = int(t * RATE)
        bit = ring(dice.uniform(1500, 4200), GLASS, .06)
        bits[i:i + len(bit)] += bit * dice.uniform(.1, .5)
    return shape(bits * .5 + band(noise(n), 900, 4500) * .3 * (1 + .5 * np.sin(2 * np.pi * 27 * times(n))) + sine(98, n) * .12, .05, .2)


def casino_pool_tune():
    n = .9
    whistle = sine(slide(2600, 700, n, .6) + 250 * np.sin(2 * np.pi * 3 * times(n)), n) * .22
    return shape(band(noise(n), 700, 5000) * .4 + whistle, .02, .15)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") or name.endswith("waltz") else 0.7, quality=1)
            print("made", name)
