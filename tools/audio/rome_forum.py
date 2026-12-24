#!/usr/bin/env python3
"""Makes the Forum's crowd, footsteps, water and clock bell in art/sounds.

  tools/audio/rome_forum.py          Make whatever is missing
  tools/audio/rome_forum.py NAME     Make these again

The crowd is the citizens' own lines (art/voices/rome_forum_crowd), laid over each other until
no word can be made out.
"""
import sys

import soundfile
from scipy.signal import resample

from synth import *

CITIZENS = ["tyrant", "blest", "reason", "wrong", "poor_soul", "will", "traitors", "piteous", "noble", "revenged", "most_noble", "never", "fire", "none", "live", "let_him", "compare"]


def voices(names):
    found = []
    for name in names:
        x, rate = soundfile.read(OUT.parent / "voices" / "rome_forum_crowd" / f"{name}.ogg")
        x = resample(x, int(len(x) * RATE / rate))
        found.append(x / (np.max(np.abs(x)) + 1e-9))
    return found


def crowd(seconds, people, names, low, high, swell):
    clips, out = voices(names), silence(seconds)
    for _ in range(people):
        x = clips[dice.integers(len(clips))]
        x = resample(x, int(len(x) * dice.uniform(0.86, 1.22))) # Higher or lower, and faster or slower with it.
        start = dice.uniform(0, seconds)
        far = dice.uniform(0.25, 1)
        x = band(x, 90, 900 + 3600 * far) * far
        i = int(start * RATE) # What runs over the end comes back at the beginning.
        n = np.arange(i, i + len(x)) % len(out)
        np.add.at(out, n, x)
    out *= np.interp(np.linspace(0, 12, len(out)), np.arange(13), np.append(s := dice.uniform(1 - swell, 1, 12), s[0]))
    return echo_loop(band(out, low, high), 1.6, 0.6, 2500)


def loop_rome_forum_murmur():
    return crowd(14, 90, [n for n in CITIZENS if n not in ("never", "live", "will", "fire")], 100, 1100, 0.45)


def loop_rome_forum_uproar():
    return crowd(12, 190, ["traitors", "revenged", "most_noble", "never", "live", "will", "fire", "never"], 140, 4200, 0.35)


def rome_forum_cheer():
    """What a thrown cap gets: a short shout from a good many people."""
    x = crowd(3.4, 70, ["live", "live", "never", "noble", "peace"], 160, 4000, 0.1)
    return x * np.interp(np.arange(len(x)) / RATE, [0, 0.35, 1.2, 3.3], [0, 1, 0.7, 0])


def rome_forum_flare():
    x = band(noise(2.6), 70, 1800) * np.interp(times(2.6), [0, 0.12, 0.5, 2.6], [0, 1, 0.5, 0])
    return x + mix(2.6, *[(dice.uniform(0.1, 1.8), decay(band(noise(0.05), 1200, 8000), 0.02), dice.uniform(0.3, 1)) for _ in range(20)])


def rome_forum_strike():
    """The water clock's bell: a bronze bowl hit with a small hammer."""
    return room(ring(392, [(1, 1, 2.4), (2.71, 0.5, 1.3), (5.2, 0.3, 0.6), (0.5, 0.15, 2.6)], 2.8, 0.004) + mix(2.8, (0, decay(band(noise(0.04), 1000, 6000), 0.012), 0.5)), 1.2, 0.2)


def loop_rome_forum_steps():
    """A dozen people in sandals on stone, not in step."""
    long, out = 8.0, silence(8.0)
    for _ in range(12):
        gap, at, loud, tone = dice.uniform(0.5, 0.62), dice.uniform(0, 0.5), dice.uniform(0.3, 1), dice.uniform(500, 1300)
        while at < long - 0.2:
            step = decay(band(noise(0.12), 120, tone), 0.05) + decay(band(noise(0.12), 1500, 5000), 0.09) * 0.25
            out = mix(long, (0, out, 1), (at + dice.uniform(-0.02, 0.02) if at > 0.1 else at, step, loud))
            at += gap
    return seamless(out, 0.8)


def loop_rome_forum_water():
    """A thin spout into a stone basin."""
    out = band(noise(8), 500, 5000) * 0.05
    for _ in range(420):
        long, pitch = dice.uniform(0.02, 0.07), dice.uniform(500, 1900)
        out = mix(8, (0, out, 1), (dice.uniform(0, 7.9), decay(sine(slide(pitch, pitch * 1.5, long), long), long), dice.uniform(0.05, 0.3)))
    return seamless(out, 1.0)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_", "loop_rome"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
