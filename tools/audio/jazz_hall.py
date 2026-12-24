#!/usr/bin/env python3
"""Makes the sounds of the jazz club's hall in art/sounds.

  tools/audio/jazz_hall.py          Make whatever is missing
  tools/audio/jazz_hall.py NAME     Make these again

The two loop_jazz_hall_foxtrot and _lindy keep time for the dancing lesson when the band
is resting. Their tempos are in game/props/jazz_club/hall/dance.gd too.
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.002):
    return decay(band(noise(seconds), low, high), fade, attack)


def jazz_hall_strike():
    """The carbons touch, spit and draw apart into a steady arc."""
    spit = band(noise(1.6), 900, 9000) * (dice.random(int(1.6 * RATE)) > 0.985) * np.exp(-times(1.6) * 3)
    hum = band(np.sign(sine(120, 1.6)) * 0.5 + noise(1.6) * 0.3, 90, 2600)
    return mix(1.7, (0, burst(0.1, 1200, 9000, 0.05), 1), (0, ring(620, METAL, 0.4), 0.35), (0.03, spit, 1.6), (0.05, shape(hum, 0.05, 0.9), 0.4))


def loop_jazz_hall_arc():
    t = times(5)
    x = band(np.sign(np.sin(2 * np.pi * 120 * t)) * 0.25 + noise(5) * 0.5, 100, 3400) * (1 + 0.15 * np.sin(2 * np.pi * 1.3 * t))
    x += band(noise(5), 2500, 9000) * (dice.random(len(t)) > 0.9995) * 14
    return seamless(x, 0.8)


def jazz_hall_shutter():
    """Thin steel leaves snapping."""
    return mix(0.3, (0, burst(0.05, 1500, 8000, 0.02), 1), (0.012, ring(1450, METAL, 0.2), 0.5), (0.05, burst(0.05, 900, 5000, 0.02), 0.6))


def jazz_hall_gel():
    """A sheet of colored gelatin dropping into its frame."""
    x = band(noise(0.35), 1800, 9000) * np.interp(times(0.35), [0, 0.05, 0.16, 0.35], [0, 1, 0.3, 0]) * (1 + 0.6 * np.sign(sine(slide(38, 70, 0.35), 0.35)))
    return mix(0.45, (0, x, 0.7), (0.22, ring(900, METAL, 0.15), 0.5), (0.22, burst(0.04, 300, 3000, 0.02), 0.8))


def jazz_hall_shimmer():
    """Sequins catching a light."""
    out = silence(2.2)
    for i in range(34):
        when = dice.beta(1.4, 3) * 1.5
        out = mix(2.2, (0, out, 1), (when, ring(dice.uniform(3800, 9200), [(1, 1, 0.12), (1.51, 0.5, 0.08)], 0.3), dice.uniform(0.1, 0.5)))
    return room(shape(out, 0.02, 0.4), 1.0, 0.3, 9000)


def jazz_hall_hum():
    """Somebody humming four bars close to the mouthpiece, lips shut."""
    tune = [(0, 62, 1.4), (1.5, 65, 0.7), (2.25, 64, 0.7), (3.0, 60, 2.0), (5.2, 62, 1.2), (6.5, 57, 2.6)]
    n = int(9.8 * RATE)
    pitch, loud = np.zeros(n), np.zeros(n)
    for at, note, long in tune:
        i, j = int(at * RATE), int((at + long) * RATE)
        pitch[i:] = 440 * 2 ** ((note - 69) / 12)
        m = j - i
        loud[i:j] = np.minimum(np.linspace(0, 6, m), 1) * np.minimum(np.linspace(4, 0, m), 1)
    pitch[: int(0.01 * RATE)] = pitch[int(0.02 * RATE)]
    pitch = lfilter([0.0012], [1, -0.9988], pitch - pitch[0]) + pitch[0] # Slides from note to note.
    t = np.arange(n) / RATE
    pitch = pitch * (1 + 0.008 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(loud * 1.2, 1))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    x = sum(np.sin(phase * k) / k ** 2.1 for k in range(1, 9))
    x = band(x, 170, 1100) * loud + band(noise(n / RATE + 0.001)[:n], 300, 1800) * 0.035
    return band(x, 280, 3000)


def jazz_hall_swish():
    """A full skirt going round."""
    x = band(noise(0.75), 500, 5200) * np.interp(times(0.75), [0, 0.22, 0.4, 0.75], [0, 1, 0.7, 0])
    return x + band(noise(0.75), 120, 500) * np.interp(times(0.75), [0, 0.25, 0.75], [0, 0.5, 0])


def jazz_hall_slide():
    """Leather sole over a waxed floor."""
    x = band(noise(0.28), 700, 4600) * np.interp(times(0.28), [0, 0.04, 0.16, 0.28], [0, 1, 0.5, 0])
    return mix(0.36, (0, x, 0.6), (0.2, ring(190, WOOD, 0.14), 0.8), (0.2, burst(0.05, 150, 1800, 0.03), 0.6))


def jazz_hall_flip():
    """A long sign turning over on its spindle."""
    return mix(1.3, (0, burst(0.08, 200, 2500, 0.05), 0.8), (0.05, shape(band(noise(0.55), 90, 900), 0.1, 0.2), 0.7), (0.62, ring(140, WOOD, 0.4), 1.2), (0.62, ring(480, METAL, 0.6), 0.4), (0.7, burst(0.1, 80, 600, 0.09), 1))


def jazz_hall_tick():
    """A bakelite switch."""
    return mix(0.1, (0, burst(0.03, 1200, 7000, 0.01), 1), (0.004, ring(720, WOOD, 0.06), 0.6))


# The lesson's own rhythm section: brushes, a walking bass and a guitar on every beat.

def pluck(note, seconds, loud):
    f, t = 440 * 2 ** ((note - 69) / 12), times(seconds)
    x = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (2.2 + k * 1.6)) / k ** 1.25 for k in range(1, 7))
    return (x + burst(seconds, 300, 1600, 0.02) * 0.25) * np.minimum(t / 0.004, 1) * np.minimum((seconds - t) / 0.03, 1) * loud


def strum(notes, loud):
    out = silence(0.32)
    for i, note in enumerate(notes):
        f, t = 440 * 2 ** ((note - 69) / 12), times(0.24)
        out = mix(0.32, (0, out, 1), (i * 0.006, sum(np.sin(2 * np.pi * f * k * t) / k ** 1.4 for k in range(1, 6)) * np.exp(-t * 17), loud))
    return out


def rhythm(tempo, swing, chords, lively):
    """`chords` has one [root, third, fifth, seventh] for each bar."""
    beat = 60 / tempo
    long = len(chords) * 4 * beat
    out = silence(long)

    def put(when, x, loud):
        nonlocal out
        i, n = int((when % long) * RATE), len(x)
        spots = (i + np.arange(n)) % len(out) # What rings on past the end goes round to the start.
        np.add.at(out, spots, x * loud)

    for bar, chord in enumerate(chords):
        after = chords[(bar + 1) % len(chords)][0]
        root = chord[0]
        walk = [root, chord[1], chord[2], after + (1 if after < chord[2] else -1)]
        for i in range(4):
            when = (bar * 4 + i) * beat
            put(when, pluck(walk[i], min(beat * 1.05, 0.62), 1), 0.62)
            put(when, strum([q + 24 for q in chord[1:]] + [root + 36], 1), 0.075 if i % 2 == 0 else 0.11)
            brush = band(noise(0.22), 1500, 8000) * np.interp(times(0.22), [0, 0.03, 0.22], [0, 1, 0]) ** 1.5
            put(when, brush, 0.10 if i % 2 == 0 else 0.22)
            if i % 2 == 1:
                put(when + swing * beat, burst(0.06, 3000, 9000, 0.03), 0.10)
                put(when, burst(0.05, 5000, 11000, 0.02), 0.12)
            if lively:
                put(when, burst(0.3, 5200, 12000, 0.16), 0.05)
    return echo_loop(out, 0.7, 0.18, 5000)


def loop_jazz_hall_foxtrot():
    f, d, g, c = [41, 45, 48, 52], [38, 42, 45, 48], [43, 46, 50, 53], [36, 40, 43, 46]
    return rhythm(112, 0.62, [f, f, d, d, g, c, f, c], False)


def loop_jazz_hall_lindy():
    b, e, f = [46, 50, 53, 56], [39, 43, 46, 49], [41, 45, 48, 51]
    return rhythm(168, 0.64, [b, e, b, b, e, e, b, b, f, e, b, f], True)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("jazz_hall", "loop_jazz_hall"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
