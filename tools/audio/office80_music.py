#!/usr/bin/env python3
"""Composes the radio music of the 1986 office into art/sounds. Original tunes.

  tools/audio/office80_music.py                      Make all of them again
  tools/audio/office80_music.py loop_office80_pop    Only one

A pattern is a list of bars, and a bar a list of (beat, MIDI number, beats long).
"""
import sys

from synth import *


def lay(bars, per_bar, loud=0.7, up=0, first=0):
    return [((first + i) * per_bar + b, n + up, l, loud) for i, bar in enumerate(bars) for b, n, l in bar]


def saws(f, t, detune=(0.994, 1.0, 1.006), top=12):
    out = 0
    for d in detune:
        for k in range(1, top + 1):
            if f * k * d < 9000:
                out = out + np.sin(2 * np.pi * f * d * k * t + d * 40 * k) / k
    return out / len(detune)


def pad(note, seconds, loud):
    t = times(seconds + 0.7)
    return shape(band(saws(hertz(note), t, top=8), high=1500) * loud * 0.45, min(0.3, seconds / 3), 0.65)


def lead(note, seconds, loud):
    """A breathy synth reed: bright at first, with vibrato once it is held."""
    t = times(seconds + 0.12)
    f = hertz(note) * (1 + 0.006 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.25) / 0.3, 0, 1))
    f[: int(0.04 * RATE)] *= np.linspace(0.975, 1, int(0.04 * RATE))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(np.sin(phase * k) * w for k, w in ((1, 1), (2, 0.55), (3, 0.42), (4, 0.2), (5, 0.16), (6, 0.07)))
    x = x + band(noise(len(t) / RATE + 0.01)[: len(t)], 1500, 5000) * 0.05
    return shape(x * loud * 0.42 * (0.75 + 0.25 * np.exp(-t * 5)), 0.02, 0.1)


def synth_bass(note, seconds, loud):
    t = times(seconds + 0.05)
    f = hertz(note)
    x = np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 9) * np.sin(2 * np.pi * f * t)) + 0.3 * np.sin(4 * np.pi * f * t) * np.exp(-t * 7)
    return shape(x * np.exp(-t * 1.8) * loud, 0.004, 0.04)


def arpeggio(note, seconds, loud):
    t = times(seconds + 0.5)
    return shape(band(saws(hertz(note), t, (0.997, 1.003), 10), high=2600) * np.exp(-t * 6) * loud * 0.6, 0.002, 0.3)


def bells(note, seconds, loud):
    t = times(max(seconds, 0.6) + 1.4)
    f = hertz(note)
    return shape(np.sin(2 * np.pi * f * t + 1.4 * np.exp(-t * 3) * np.sin(2 * np.pi * f * 3.5 * t)) * np.exp(-t * 2.2) * loud * 0.6, 0.002, 0.8)


def flute(note, seconds, loud):
    t = times(seconds + 0.1)
    f = hertz(note)
    wobble = 0.09 * np.sin(2 * np.pi * 5 * t) * np.minimum(t / 0.5, 1)
    x = np.sin(2 * np.pi * f * t + wobble) + 0.18 * np.sin(4 * np.pi * f * t + wobble * 2) + 0.05 * np.sin(6 * np.pi * f * t)
    return shape((x + band(noise(len(t) / RATE + 0.01)[: len(t)], 1800, 4500) * 0.05) * loud * 0.6, 0.06, 0.09)


def gated_snare(loud):
    burst = band(noise(0.24), 700, 6500)
    return shape(burst * np.linspace(1, 0.55, len(burst)), 0.001, 0.015) * loud * 0.55 + decay(sine(185, 0.24), 0.1) * loud * 0.6


def hat(loud, open_=False):
    return decay(band(noise(0.28 if open_ else 0.07), 6500, 12000), 0.24 if open_ else 0.04) * loud


def tom(pitch, loud):
    return decay(sine(slide(pitch * 1.5, pitch, 0.35, 0.4), 0.35), 0.3) * loud


def drums(hits, tempo, beats):
    """Lays (beat, sound) pairs on a strip whose tails wrap round."""
    beat = 60.0 / tempo
    total = int(beats * beat * RATE)
    out = np.zeros(total * 2)
    for start, x in hits:
        i = int(start * beat * RATE)
        out[i:i + len(x)] += x
    return out[:total] + out[total:]


def chorus_effect(x):
    """The slow shimmer of every keyboard in 1986. Whole cycles, so it still loops."""
    n = np.arange(len(x))
    span = len(x)
    out = x * 0.7
    for turns, deep in ((29, 0.0022), (41, 0.0031)):
        late = (0.012 + deep * np.sin(2 * np.pi * turns * n / span)) * RATE
        out = out + np.interp((n - late) % span, n, x, period=span) * 0.4
    return out


def wow(x, amount):
    n = np.arange(len(x))
    bend = amount * RATE * (np.sin(2 * np.pi * 17 * n / len(x)) + 0.25 * np.sin(2 * np.pi * 131 * n / len(x)))
    return np.interp((n + bend) % len(x), n, x, period=len(x))


def level(x, loud):
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * loud


def loop_office80_pop():
    """Soft pop for driving nowhere. Verse, chorus, a step sideways, chorus."""
    tempo, beats = 114, 128
    verse_chords = [(41, [57, 60, 64, 67]), (43, [59, 62, 64, 67]), (40, [55, 59, 62, 67]), (45, [57, 60, 64, 71]),
                    (38, [53, 57, 60, 64]), (43, [53, 59, 64, 69]), (36, [52, 55, 59, 62]), (36, [52, 55, 58, 62])]
    chorus_chords = [(41, [57, 60, 64, 69]), (43, [59, 62, 67, 69]), (40, [55, 59, 62, 67]), (45, [55, 60, 64, 67]),
                     (38, [53, 57, 60, 65]), (43, [53, 57, 59, 65]), (36, [52, 55, 59, 64]), (36, [52, 57, 60, 65])]
    bridge_chords = [(44, [55, 60, 63, 67]), (46, [58, 62, 65, 67]), (43, [58, 62, 65, 70]), (48, [58, 63, 67, 70]),
                     (44, [55, 60, 63, 68]), (46, [58, 62, 65, 70]), (43, [60, 62, 65, 67]), (43, [59, 62, 65, 67])]
    verse = [[(.5, 76, .5), (1, 79, 1), (2, 76, .5), (2.5, 72, 1.4)], [(.5, 74, .5), (1, 76, .5), (1.5, 74, .5), (2, 71, 1.8)],
             [(.5, 71, .5), (1, 74, 1), (2, 71, .5), (2.5, 67, 1.4)], [(1, 69, .5), (1.5, 71, .5), (2, 72, 1.8)],
             [(.5, 77, .5), (1, 76, .5), (1.5, 74, .5), (2, 72, .5), (2.5, 69, 1.4)], [(.5, 71, .5), (1, 72, .5), (1.5, 74, 1), (2.5, 77, 1.4)],
             [(0, 76, 3)], [(2, 79, .5), (2.5, 81, .5), (3, 83, .5), (3.5, 84, .5)]]
    chorus = [[(.0, 84, 1.5), (1.5, 83, .5), (2, 81, 1), (3, 79, .5), (3.5, 81, .5)], [(0, 83, 1.5), (1.5, 81, .5), (2, 79, 1.4), (3.5, 76, .5)],
              [(0, 79, 1.5), (1.5, 76, .5), (2, 74, 1), (3, 76, .5), (3.5, 79, .5)], [(0, 81, 3), (3.5, 84, .5)],
              [(0, 81, 1), (1, 77, .5), (1.5, 81, 1), (2.5, 84, 1.4)], [(0, 83, 1), (1, 81, .5), (1.5, 79, 1), (2.5, 77, .5), (3, 74, 1)],
              [(0, 76, 1.5), (1.5, 79, .5), (2, 84, 1.9)], []]
    under = [[(0, 81, 1.5), (1.5, 79, .5), (2, 77, 1), (3, 76, .5), (3.5, 77, .5)], [(0, 79, 1.5), (1.5, 77, .5), (2, 74, 1.4), (3.5, 72, .5)],
             [(0, 76, 1.5), (1.5, 72, .5), (2, 71, 1), (3, 72, .5), (3.5, 74, .5)], [(0, 76, 3), (3.5, 81, .5)],
             [(0, 77, 1), (1, 74, .5), (1.5, 77, 1), (2.5, 81, 1.4)], [(0, 79, 1), (1, 77, .5), (1.5, 74, 1), (2.5, 74, .5), (3, 71, 1)],
             [(0, 72, 1.5), (1.5, 76, .5), (2, 79, 1.9)], []]
    bridge = [[(0, 84, 2), (2, 82, .5), (2.5, 79, 1.4)], [(0, 86, 2), (2, 84, .5), (2.5, 82, 1.4)], [(0, 82, 1.5), (1.5, 79, .5), (2, 77, 1.9)], [(0, 79, 3)],
              [(.5, 75, .5), (1, 79, .5), (1.5, 80, 1), (2.5, 84, 1.4)], [(.5, 77, .5), (1, 82, .5), (1.5, 84, 1), (2.5, 86, 1.4)], [(0, 84, 3.8)], [(0, 83, 3.8)]]
    chords = verse_chords + chorus_chords + bridge_chords + chorus_chords
    keys, low, wash, sparkle, hits = [], [], [], [], []
    for bar, (root, notes) in enumerate(chords):
        b, big = bar * 4, bar // 8 in (1, 3)
        for start, long, loud in ((0, 1.2, .3), (1.5, .4, .22), (2.5, 1.2, .27)):
            keys += [(b + start, n, long, loud) for n in notes]
        wash += [(b, n + (12 if big else 0), 3.8, .3) for n in notes]
        for i, step in enumerate((0, 0, 12, 0, 0, 12, 7, 12)):
            if big or i not in (1, 4):
                low.append((b + i / 2, root + step - (12 if root > 46 else 0), .42, .8 if i % 4 == 0 else .55))
        if bar // 8 == 2:
            sparkle += [(b + i / 2, sorted(notes)[(0, 2, 1, 3)[i % 4]] + 24, .4, .22) for i in range(8)]
        hits += [(b, kick(.9)), (b + 2.5, kick(.7)), (b + 1, gated_snare(.55)), (b + 3, gated_snare(.6))]
        if big:
            hits.append((b + 2, kick(.6)))
        for i in range(16):
            hits.append((b + i / 4, hat((.12, .05, .08, .05)[i % 4])))
        hits.append((b + 3.5, hat(.13, True)))
        if bar % 8 == 7:
            hits += [(b + 2 + i / 4, tom((220, 220, 175, 175, 140, 140, 110, 110)[i], .5)) for i in range(8)]
    tune = lay(verse, 4, .62) + lay(chorus, 4, .75, first=8) + lay(bridge, 4, .66, first=16) + lay(chorus, 4, .75, first=24)
    second = lay(under, 4, .4, first=24)
    x = level(chorus_effect(play(electric_piano, keys, tempo, beats)), .10) + level(chorus_effect(play(pad, wash, tempo, beats)), .055)
    x = x + level(play(synth_bass, low, tempo, beats), .11) + level(play(lead, tune, tempo, beats), .105) + level(play(lead, second, tempo, beats), .025)
    x = x + play(bells, sparkle, tempo, beats) * .12 + drums(hits, tempo, beats) * .38
    return np.tanh(echo_loop(x, 1.3, .16, 5000) * 1.5)


def loop_office80_strings():
    """A waltz for elevators and long division."""
    tempo, beats = 100, 96
    first = [[(0, 74, 2), (2, 79, 1)], [(0, 78, 2), (2, 74, 1)], [(0, 76, 2), (2, 79, 1)], [(0, 74, 2.8)],
             [(0, 72, 1), (1, 76, 1), (2, 81, 1)], [(0, 81, 1.5), (1.5, 79, .5), (2, 78, 1)], [(0, 79, 2.8)], [(0, 78, 1), (1, 76, 1), (2, 74, 1)]]
    again = first[:4] + [[(0, 72, 1), (1, 76, 1), (2, 84, 1)], [(0, 83, 1.5), (1.5, 81, .5), (2, 78, 1)], [(0, 79, 2.8)], [(0, 79, 1.8)]]
    middle = [[(0, 83, 2), (2, 81, 1)], [(0, 83, 2), (2, 78, 1)], [(0, 79, 2), (2, 78, 1)], [(0, 76, 2.8)],
              [(0, 84, 2), (2, 83, 1)], [(0, 84, 1), (1, 81, 1), (2, 75, 1)], [(0, 74, 1.5), (1.5, 79, .5), (2, 83, 1)], [(0, 81, 2.8)]]
    a = [(43, [59, 62, 66]), (47, [57, 62, 66]), (48, [59, 64, 67]), (47, [59, 62, 67]), (45, [60, 64, 67]), (50, [60, 66, 69]), (43, [59, 62, 66]), (50, [60, 64, 66])]
    b = [(40, [59, 64, 67]), (39, [59, 63, 67]), (38, [59, 62, 67]), (37, [57, 61, 67]), (48, [59, 64, 67]), (48, [57, 63, 67]), (50, [59, 62, 67]), (50, [60, 66, 69])]
    answers = {3: [(1, 79, .5), (1.5, 83, .5), (2, 86, 1)], 6: [(1, 74, .5), (1.5, 78, .5), (2, 81, 1)], 11: [(1, 79, .5), (1.5, 83, .5), (2, 86, 1)],
               14: [(1, 83, .5), (1.5, 81, .5), (2, 79, 1)], 19: [(.5, 81, .5), (1, 85, .5), (1.5, 88, 1.4)], 23: [(1, 78, .5), (1.5, 81, .5), (2, 84, 1)],
               27: [(1, 79, .5), (1.5, 83, .5), (2, 86, 1)], 30: [(0, 83, 1), (1, 86, 1), (2, 91, 1)]}
    low, harp, bed, hits = [], [], [], []
    for bar, (root, notes) in enumerate(a + a + b + a):
        t = bar * 3
        low += [(t, root, 1.6, .8), (t + 2, root + 7 if root < 45 else root - 5, .8, .4)]
        bed += [(t, n, 2.8, .4) for n in notes]
        spread = notes + [n + 12 for n in notes]
        harp += [(t + i / 2, spread[i], 1.2, .4) for i in range(6)]
        hits += [(t + 1, brush(.14, .3)), (t + 2, brush(.14, .24)), (t, brush(.05, .12)), (t + 2.5, brush(.05, .1))]
    tune = lay(first, 3) + lay(again, 3, first=8) + lay(middle, 3, .8, first=16) + lay(again, 3, .8, first=24)
    x = level(play(strings, tune, tempo, beats), .13) + level(play(strings, [(s, n - 12, l, v) for s, n, l, v in tune if s >= 48], tempo, beats), .05)
    x = x + level(play(strings, bed, tempo, beats), .06) + level(play(bass, low, tempo, beats), .09)
    x = x + level(play(pluck, harp, tempo, beats), .045) + drums(hits, tempo, beats) * .22
    x = x + level(play(flute, [(bar * 3 + s, n, l, .6) for bar, notes in answers.items() for s, n, l in notes], tempo, beats), .035)
    x = x + level(play(vibes, [q for q in tune if q[0] >= 72], tempo, beats), .03)
    return echo_loop(x, 2.2, .38, 4200)


def loop_office80_tape():
    """The cassette somebody left in the machine: slow, and a little stretched."""
    tempo, beats = 78, 64
    chords = [(38, [57, 62, 65, 69, 76]), (34, [58, 62, 65, 69, 74]), (41, [57, 60, 65, 69, 72]), (36, [55, 60, 64, 67, 74]),
              (38, [57, 62, 65, 69, 76]), (34, [58, 62, 65, 69, 74]), (43, [58, 62, 65, 67, 74]), (45, [57, 61, 64, 67, 73]),
              (34, [58, 62, 65, 70, 74]), (36, [58, 60, 64, 67, 72]), (45, [57, 60, 64, 67, 72]), (38, [57, 62, 65, 69, 72]),
              (34, [58, 62, 65, 69, 74]), (36, [55, 60, 64, 67, 76]), (41, [57, 60, 65, 69, 77]), (45, [57, 61, 64, 67, 73])]
    tune = [[(0, 81, 2), (2.5, 79, .5), (3, 77, 1)], [(0, 77, 1.5), (1.5, 76, .5), (2, 74, 2)], [(1, 72, 1), (2, 77, 1), (3, 79, 1)], [(0, 79, 1.5), (1.5, 77, .5), (2, 76, 2)],
            [(0, 81, 2), (2.5, 79, .5), (3, 77, 1)], [(0, 82, 1.5), (1.5, 81, .5), (2, 77, 2)], [(0, 79, 1), (1, 77, 1), (2, 74, 2)], [(0, 76, 3.5)],
            [(0, 74, 1), (1, 77, 1), (2, 82, 2)], [(0, 81, .5), (.5, 79, 1.5), (2, 76, 2)], [(0, 76, 1), (1, 79, 1), (2, 84, 2)], [(0, 81, 3.5)],
            [(0, 82, 1.5), (1.5, 81, .5), (2, 77, 2)], [(0, 79, 1.5), (1.5, 81, .5), (2, 84, 2)], [(0, 81, 3)], [(0, 79, 1.5), (1.5, 77, .5), (2, 76, 2)]]
    low, arps, wash, hits = [], [], [], []
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        low += [(b, root, 1.4, .8), (b + 1.5, root, .4, .5), (b + 2, root + 12, .9, .55), (b + 3, root + 7, .9, .5)]
        arps += [(b + i / 4, notes[(0, 2, 4, 3, 1, 3, 4, 2)[i % 8]] + 12, .3, .35 if i % 4 else .5) for i in range(16)]
        wash += [(b, n, 3.8, .4) for n in notes[:4]]
        if bar >= 4:
            hits += [(b, kick(.8)), (b + 2.75, kick(.5)), (b + 2, gated_snare(.5))]
            hits += [(b + i / 2, hat(.1 if i % 2 else .06)) for i in range(8)]
    x = level(chorus_effect(play(arpeggio, arps, tempo, beats)), .06) + level(chorus_effect(play(pad, wash, tempo, beats)), .085)
    x = x + level(play(synth_bass, low, tempo, beats), .09) + level(play(bells, lay(tune, 4, .7), tempo, beats), .075) + drums(hits, tempo, beats) * .3
    hiss = noise(len(x) / RATE + .01)[: len(x)]
    return band(wow(echo_loop(x, 2.4, .35, 4000), .0011) + band(hiss, 2500, 9000) * .006, 90, 7000)


if __name__ == "__main__":
    made = {k: v for k, v in list(globals().items()) if k.startswith("loop_office80_")}
    for name in sys.argv[1:] or made:
        save(name, made[name](), .75, 1)
        print("made", name)
