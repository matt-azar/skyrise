#!/usr/bin/env python3
"""Makes the sounds of the page of Jupiter: art/sounds/finale_p92_*.ogg and loop_finale_p92_*.ogg

  python3 tools/audio/finale_p92.py [NAME...]
"""
import sys

from synth import *

CHORD = (146.83, 220.0, 293.66, 369.99, 440.0, 554.37) # D, open and bright.


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def curve(seconds, *points):
    return np.interp(times(seconds), [p[0] for p in points], [p[1] for p in points])


def wings(seconds, count, beat=(9, 15), low=700, high=4200):
    """Many small birds: soft bursts of air, each at its own beat, coming and going."""
    out = silence(seconds)
    t = times(seconds)
    for _ in range(count):
        rate, phase = dice.uniform(*beat), dice.uniform(0, 6.28)
        beats = np.clip(np.sin(2 * np.pi * rate * t + phase), 0, 1) ** 3
        near = np.exp(-((t - dice.uniform(0, seconds)) / dice.uniform(0.4, 1.4)) ** 2)
        base = dice.uniform(low, high * 0.5)
        out += band(noise(seconds), base, base * 2.4) * beats * near * dice.uniform(0.2, 1)
    return out


def voices(seconds, notes, bright=6, vowel=(420, 1000, 2500)):
    """A choir that sings one open vowel, a little out of step with itself."""
    out = silence(seconds)
    for f0 in notes:
        for _ in range(3):
            f = f0 * dice.uniform(0.996, 1.004) * (1 + 0.004 * np.sin(2 * np.pi * dice.uniform(4.4, 5.6) * times(seconds) + dice.uniform(0, 6)))
            phase = 2 * np.pi * np.cumsum(f) / RATE
            raw = sum(np.sin(phase * k + dice.uniform(0, 6)) / k ** 1.15 for k in range(1, bright + 1))
            out += raw * slow(seconds, 0.6, 1, int(seconds * 1.2) + 3)
    shaped = 0.5 * band(out, 90, 500) + sum(w * band(out, v * 0.86, v * 1.16) for v, w in zip(vowel, (1.0, 0.8, 0.35)))
    return shaped / max(len(notes), 1)


def bell(pitch, seconds=2.4):
    return ring(pitch, [(1, 1, seconds * 0.8), (2.0, 0.5, seconds * 0.5), (3.01, 0.28, seconds * 0.3), (4.2, 0.16, seconds * 0.18), (0.5, 0.35, seconds * 0.9)], seconds)


def loop_wings():
    s = 14
    return seamless(wings(s, 60) + 0.35 * wings(s, 16, (5, 8), 300, 1500), 2)


def stroke(k):
    """A broad nib on vellum."""
    s = 0.34 + 0.06 * k
    x = band(noise(s), 900 + 250 * k, 5200) * curve(s, (0, 0), (0.03, 1), (0.13 + 0.03 * k, 0.45), (0.2, 0.9), (s, 0))
    grain = np.clip(np.sin(2 * np.pi * (140 + 30 * k) * times(s)), 0, 1)
    return x * (0.55 + 0.45 * grain) + 0.25 * band(noise(s), 200, 700) * curve(s, (0, 0), (0.04, 1), (s, 0))


def rise():
    """The whole flock leaves the page."""
    s = 5.0
    up = band(noise(s), 150, 1400) * curve(s, (0, 0), (0.5, 1), (2.2, 0.6), (s, 0))
    return room(mix(s, (0, wings(s, 70) * curve(s, (0, 0), (0.6, 1), (3, 0.7), (s, 0)), 1.0), (0, up, 0.8),
                    (0.2, voices(4.6, CHORD[:3]) * curve(4.6, (0, 0), (2.4, 1), (4.6, 0)), 0.5)), 2.6, 0.4, 5000)


def word():
    """It forms: a run of bells up into a chord that stays."""
    s = 7.0
    run = [(0.22 * i + 0.3, bell(f * 2, 2.0), 0.30) for i, f in enumerate(CHORD)]
    return room(mix(s, *run, (0.6, voices(6.0, CHORD) * curve(6.0, (0, 0), (2.4, 1), (4.2, 0.9), (6, 0)), 1.0)), 3.2, 0.45, 5000)


def letter():
    """All letters but one go out; the one that stays rings low."""
    s = 5.0
    fall = [(0.16 * i, bell(f * 2, 1.4), 0.2) for i, f in enumerate(reversed(CHORD))]
    return room(mix(s, *fall, (0, wings(3.0, 34), 0.5), (1.6, bell(146.83, 3.2), 0.9), (1.6, voices(3.2, CHORD[:2]) * curve(3.2, (0, 0), (1.2, 1), (3.2, 0)), 0.8)), 3.0, 0.45, 4500)


def eagle():
    """Two great wings open."""
    s = 8.0
    air = band(noise(s), 50, 520) * curve(s, (0, 0), (1.6, 0.5), (3.0, 1), (4.2, 0.35), (s, 0)) * 2.2
    silk = band(noise(s), 900, 4200) * curve(s, (0, 0), (1.8, 0.3), (3.2, 0.6), (4.5, 0.12), (s, 0))
    low = sine(73.4, s) * curve(s, (0, 0), (3, 0.8), (6, 0.5), (s, 0))
    song = voices(s, tuple(f * 1.0 for f in CHORD) + (587.33, 739.99), 8) * curve(s, (0, 0), (1, 0.15), (3.8, 1), (6, 0.8), (s, 0))
    return room(mix(s, (0, air, 0.8), (0, silk, 0.5), (0, low, 0.45), (0, song, 1.3)), 3.6, 0.45, 5000)


def lower():
    """One wing comes down and lies on the page."""
    s = 6.5
    air = band(noise(s), 60, 700) * curve(s, (0, 0), (2.2, 0.8), (4.3, 1), (4.9, 0.2), (s, 0)) * 2.0
    lie = decay(band(noise(1.4), 90, 1500), 1.0, 0.08)
    return room(mix(s, (0, air, 0.8), (4.6, lie, 0.9), (4.6, sine(55, 1.6) * curve(1.6, (0, 0), (0.1, 1), (1.6, 0)), 0.7), (4.7, bell(293.66, 1.8), 0.4), (4.9, bell(440, 1.6), 0.3)), 3.2, 0.4, 4500)


def voice():
    """Many voices that speak as one: the beginning of a word, never quite a word."""
    s = 6.0
    t = times(s)
    words = np.clip(np.sin(2 * np.pi * 0.95 * t) * 0.5 + 0.6 + 0.25 * np.sin(2 * np.pi * 2.3 * t), 0, 1) * curve(s, (0, 0), (0.3, 1), (4.8, 0.9), (s, 0))
    a = voices(s, (110.0, 146.83, 220.0), 12, (600, 1100, 2600))
    b = voices(s, (110.0, 146.83, 220.0), 12, (360, 1900, 2700))
    sway = 0.5 + 0.5 * np.sin(2 * np.pi * 0.7 * t + 1)
    return room((a * sway + b * (1 - sway)) * words, 3.4, 0.5, 4500)


def lift():
    return room(mix(1.8, (0, wings(1.6, 14) * curve(1.6, (0, 0), (0.3, 1), (1.6, 0)), 0.9), (0.1, bell(587.33, 1.2), 0.3), (0.35, bell(880, 1.1), 0.25)), 1.8, 0.35, 5000)


def snail():
    n = 0.35
    return room(mix(0.9, (0, shape(sine(slide(520, 190, n), n), 0.02, 0.1), 0.5), (0.02, band(noise(0.3), 500, 2200) * curve(0.3, (0, 0), (0.05, 1), (0.3, 0)), 0.4), (0.3, ring(1320, [(1, 1, 0.3), (2.7, 0.4, 0.2)], 0.5), 0.35)), 1.2, 0.3, 4000)


SOUNDS = dict(loop_wings=loop_wings, stroke_1=lambda: stroke(1), stroke_2=lambda: stroke(2), stroke_3=lambda: stroke(3), rise=rise, word=word, letter=letter, eagle=eagle, lower=lower, voice=voice,
              lift=lift, bell=lambda: room(bell(440, 2.4), 2.4, 0.35, 5000), snail=snail)
for name, make in SOUNDS.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    loops = name.startswith("loop_")
    save(("loop_finale_p92_" + name[5:]) if loops else "finale_p92_" + name, make(), 0.5 if loops else 0.75, 2)
