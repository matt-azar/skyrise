#!/usr/bin/env python3
"""Makes the sounds of the Lapwing's boxing room and studio, and the studio's two tapes.

  python3 tools/audio/gym_ring.py            All of them
  python3 tools/audio/gym_ring.py gong       Only those with "gong" in their name
"""
import sys

from synth import *

only = sys.argv[1] if len(sys.argv) > 1 else ""


def keep(name, make, peak=0.7, quality=2):
    full = name.replace("loop_", "loop_gym_ring_") if name.startswith("loop_") else "gym_ring_" + name
    if only in full:
        save(full, make(), peak, quality)
        print(full)


def thud(pitch, seconds, slap, weight=1.0):
    """Leather on sand: a drop in pitch with a slap on top."""
    body = decay(sine(slide(pitch * 1.9, pitch, seconds, 0.4), seconds), seconds * 0.7, 0.001) * weight
    skin = decay(band(noise(seconds), 500, 3200), 0.045, 0.0008) * slap
    sand = decay(band(noise(seconds), 90, 500), seconds * 0.45, 0.002) * 0.7
    return room(body + skin + sand, 0.5, 0.16, 2600)


def struck(pitch, partials, seconds, beat=0.0):
    """A long metal or crystal note. Each partial is two, a little apart, so it beats."""
    out = silence(seconds)
    for ratio, loud, fade in partials:
        for side in (-1, 1):
            out += decay(sine(pitch * ratio + side * beat * ratio ** 0.5, seconds, dice.uniform(0, 6)), fade, 0.004) * loud / 2
    return out


def bell():
    clap = decay(band(noise(1.9), 2500, 9000), 0.02) * 0.3
    return room(struck(1175, [(1, 1, 1.7), (2.02, 0.7, 1.1), (2.76, 0.5, 0.8), (4.1, 0.35, 0.4), (5.43, 0.25, 0.25)], 1.9, 1.4) + clap, 0.7, 0.15)


def gong():
    seconds = 9.0
    out = silence(seconds)
    t = times(seconds)
    for i in range(46): # Low ones start at once, high ones bloom and go first.
        ratio = 1 + i * 0.37 + dice.uniform(-0.12, 0.12)
        swell = 1 - np.exp(-t / (0.02 + 0.012 * i))
        out += np.sin(2 * np.pi * 68 * ratio * t + dice.uniform(0, 6)) * swell * np.exp(-t * (0.42 + 0.055 * i)) * (1 + 0.3 * np.sin(2 * np.pi * dice.uniform(0.4, 2.6) * t)) / (1 + i * 0.09)
    return shape(room(out, 1.4, 0.2, 5000, tail=False), 0.004, 1.2)


def bowl():
    return shape(struck(261.6, [(1, 1, 5.6), (2.83, 0.24, 2.4), (5.4, 0.07, 0.8)], 6.0, 0.7), 0.006, 0.8)


def bowl_sings():
    t = times(5.0)
    x = np.sin(2 * np.pi * 261.6 * t) * (1 + 0.25 * np.sin(2 * np.pi * 1.4 * t)) + 0.12 * np.sin(2 * np.pi * 740.2 * t) + 0.015 * band(noise(5.0), 900, 2600)
    return seamless(x, 1.0)


def rattle(count, pitch, seconds, spread):
    return mix(seconds, *[(dice.uniform(0, spread), ring(pitch * dice.uniform(0.7, 1.5), METAL, 0.25), dice.uniform(0.2, 1)) for _ in range(count)])


def whoosh(seconds, low, high):
    x = band(noise(seconds), low, high)
    return x * np.sin(np.linspace(0, np.pi, len(x))) ** 2


def bounce():
    return decay(sine(slide(150, 72, 0.5, 0.3), 0.5), 0.3, 0.004) + decay(band(noise(0.5), 300, 1400), 0.05, 0.002) * 0.35


def speed_bag(pitch):
    return room(ring(pitch, WOOD, 0.3) + decay(band(noise(0.3), 200, 1800), 0.05, 0.0008) * 0.8, 0.35, 0.18, 3000)


def coin():
    tail = [(0.0, 1), (0.09, 0.5), (0.15, 0.35), (0.19, 0.2)]
    return mix(0.7, *[(at, ring(3100 * dice.uniform(0.95, 1.06), METAL, 0.4), loud) for at, loud in tail], (0.0, ring(1500, GLASS, 0.5), 0.5))


def spit():
    wet = band(noise(0.12), 1200, 6000)
    return mix(0.8, (0, shape(wet, 0.004, 0.09), 0.5), (0.34, ring(620, METAL, 0.4), 0.8), (0.34, decay(band(noise(0.2), 500, 3000), 0.05), 0.4))


def fountain():
    x = band(noise(5.0), 700, 5200) * 0.12
    for _ in range(170):
        at, pitch = dice.uniform(0, 4.8), dice.uniform(500, 1700)
        drop = decay(sine(slide(pitch, pitch * 1.5, 0.07), 0.07), 0.05, 0.004)
        i = int(at * RATE)
        x[i:i + len(drop)] += drop * dice.uniform(0.1, 0.5)
    return seamless(x, 0.6)


def tune(beats, tempo, notes, length=None):
    """notes: (instrument, beat, MIDI number, beats long, loudness)."""
    beat = 60 / tempo
    out = silence(beats * beat + 3)
    for play, at, note, long, loud in notes:
        x = play(note, long * beat, loud)
        i = int(at * beat * RATE)
        out[i:i + len(x)] += x[: len(out) - i]
    whole = int(beats * beat * RATE) # What rings past the end belongs to the beginning.
    out[: len(out) - whole] += out[whole:]
    return out[:whole]


def morning_class():
    """Bright and unhurried, in G: electric piano, vibes and a walking bass."""
    chords = [(43, [59, 62, 66, 69]), (40, [59, 62, 67, 71]), (45, [60, 64, 67, 71]), (38, [60, 64, 66, 69]),
              (43, [59, 62, 66, 69]), (47, [62, 66, 69, 71]), (48, [60, 64, 67, 71]), (38, [60, 62, 66, 69])]
    lead = [(0, 74, 1.5), (1.5, 78, .5), (2, 76, 2), (4.5, 74, .5), (5, 71, 1), (6, 69, 2), (8, 72, 1.5), (9.5, 76, .5), (10, 79, 1.5), (12, 78, 1), (13, 76, 1), (14, 74, 2),
            (16, 74, 1), (17, 78, 1), (18, 81, 2), (20.5, 79, .5), (21, 78, 1), (22, 74, 2), (24, 76, 1), (25, 79, 1), (26, 83, 2), (28, 81, 1.5), (29.5, 78, .5), (30, 74, 2)]
    notes = []
    for lap in range(3):
        for i, (low, high) in enumerate(chords):
            at = lap * 32 + i * 4
            notes += [(bass, at, low, 1.6, .75), (bass, at + 2, low + 7, .9, .5), (bass, at + 3, low + 12, .8, .4)]
            for k, note in enumerate(high):
                notes += [(electric_piano, at + k * .02, note, 1.4, .23), (electric_piano, at + 1.5 + k * .01, note, .5, .15), (electric_piano, at + 2.5, note, 1.2, .18)]
                if lap == 1:
                    notes.append((strings, at, note, 4, .07))
        if lap != 1:
            notes += [(vibes, lap * 32 + at, note, long, .34) for at, note, long in lead]
        else:
            notes += [(electric_piano, 32 + at, note, long, .36) for at, note, long in lead if at % 1 == 0]
    x = tune(96, 88, notes)
    beat = 60 / 88
    for i in range(192): # Brushes.
        hit = decay(band(noise(0.12), 4000, 11000), 0.06 if i % 4 != 2 else 0.11) * (0.035 if i % 2 else 0.06)
        at = int(i * beat / 2 * RATE)
        x[at:at + len(hit)] += hit[: len(x) - at]
    return echo_loop(x, 1.0, 0.16, 5000)


def last_class():
    """Slow, in E flat, for lying down: strings that breathe four beats in and four out."""
    chords = [[39, 58, 63, 67], [36, 58, 63, 67], [44, 60, 63, 67], [41, 56, 60, 68], [39, 58, 62, 67], [36, 55, 63, 70], [44, 60, 63, 72], [46, 56, 62, 65]]
    lead = [(2, 79, 3), (10, 77, 2), (12, 75, 4), (18, 72, 2), (20, 75, 4), (28, 70, 4), (34, 79, 2), (36, 82, 4), (44, 80, 2), (46, 79, 2), (50, 75, 4), (58, 74, 5)]
    notes = []
    for lap in range(2):
        for i, chord in enumerate(chords):
            at = lap * 64 + i * 8
            for k, note in enumerate(chord):
                notes += [(strings, at, note, 7.5, .16 if k else .22), (electric_piano, at + k * .5, note + (12 if k else 0), 5, .13)]
        notes += [(vibes, lap * 64 + at, note - (12 if lap else 0), long, .26) for at, note, long in lead]
    return echo_loop(tune(128, 80, notes), 2.2, 0.35, 3500)


for i, pitch in enumerate((96, 84, 74)):
    keep(f"punch_{i}", lambda: thud(pitch, 0.42, 0.7 - i * 0.12))
keep("punch_big", lambda: thud(52, 0.75, 0.9, 1.4), 0.9)
keep("slap", lambda: thud(150, 0.25, 1.2, 0.6))
keep("canvas", lambda: thud(62, 0.4, 0.15))
keep("bell", bell, 0.8)
keep("clapper", lambda: mix(0.6, *[(at, ring(900, WOOD, 0.2), 1) for at in (0, 0.14, 0.28)]))
keep("chain", lambda: rattle(9, 1900, 0.6, 0.35), 0.35)
keep("rope", lambda: shape(band(noise(0.5), 160, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * slide(26, 12, 0.5).cumsum() / RATE)), 0.05, 0.25), 0.35)
keep("whoosh", lambda: whoosh(0.22, 500, 3500), 0.4)
keep("swing", lambda: whoosh(0.4, 200, 1400), 0.6)
keep("skip", lambda: mix(0.35, (0.0, whoosh(0.2, 900, 5000), 0.4), (0.16, decay(band(noise(0.15), 600, 4000), 0.03), 0.9)), 0.4)
keep("trip", lambda: mix(0.6, *[(at, decay(band(noise(0.2), 300, 2500), 0.05), loud) for at, loud in ((0, 1), (0.09, 0.6), (0.2, 0.4))]), 0.5)
for i, pitch in enumerate((230, 285)):
    keep(f"speed_{i}", lambda: speed_bag(pitch))
keep("bounce", bounce, 0.6)
keep("coin", coin, 0.4)
keep("spit", spit, 0.4)
keep("stopwatch", lambda: ring(3800, WOOD, 0.12), 0.35)
keep("scale", lambda: mix(0.7, (0, ring(700, METAL, 0.3), 0.6), (0.2, ring(660, METAL, 0.3), 0.35), (0.38, ring(640, METAL, 0.3), 0.2)), 0.35)
keep("mat", lambda: shape(band(noise(0.7), 150, 1100) * np.linspace(1, 0.3, int(0.7 * RATE)), 0.05, 0.35), 0.35)
keep("key", lambda: mix(0.35, (0, ring(420, WOOD, 0.2), 1), (0.03, ring(1500, METAL, 0.2), 0.3)), 0.45)
keep("tick", lambda: ring(1250, WOOD, 0.15), 0.5)
keep("gong", gong, 0.8)
keep("bowl", bowl, 0.6)
keep("hoop", lambda: whoosh(0.3, 700, 2600) + rattle(7, 2600, 0.3, 0.2) * 0.06, 0.3)
keep("step", lambda: vibes(72, 0.4, 1.0), 0.5)
keep("loop_bowl", bowl_sings, 0.5)
keep("loop_fountain", fountain, 0.4)
keep("loop_reel_morning", morning_class, 0.6, 1)
keep("loop_reel_last", last_class, 0.6, 1)
