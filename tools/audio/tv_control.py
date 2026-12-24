#!/usr/bin/env python3
"""Makes the sounds of Vesper Television's control room.

  tools/audio/tv_control.py            Make whatever is missing
  tools/audio/tv_control.py tv_theme   Make these again

It works like sounds.py, which see.
"""
import sys

from synth import *


def brass(note, seconds, loud):
    """A bright section: three players a little apart, whose tone opens up."""
    f, t = hertz(note), times(seconds + 0.12)
    opening = np.minimum(t / 0.07, 1) * (0.72 + 0.28 * np.exp(-t * 3))
    wobble = 0.05 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(np.maximum(t - 0.25, 0) / 0.3, 1)
    x = 0
    for apart, late in ((0.996, 0.0), (1.0, 0.8), (1.0045, 1.9)):
        for k in range(1, 13):
            if f * k < 11000:
                x = x + np.sin(2 * np.pi * f * apart * k * t + k * wobble + late * k) / k ** 0.75 * np.exp(-(1 - opening) * k * 0.55)
    return shape(x * loud * 0.12, 0.018, 0.1)


def low_brass(note, seconds, loud):
    return band(brass(note, seconds, loud), high=1900) * 1.6


# "Stay with us": up a fourth, up to the sixth, and home by way of the seventh.
def theme(tempo=126):
    beats = 13
    lead = [(0, 65, .45, .8), (.5, 70, .45, .8), (1, 74, .95, 1), (2, 72, .45, .8), (2.5, 74, .45, .8), (3, 77, 1.9, 1),
            (5, 75, .45, .8), (5.5, 74, .45, .8), (6, 72, .7, .9), (6.75, 70, .22, .7), (7, 72, .9, 1), (8, 74, 2.8, 1)]
    chords = [(0, [58, 62, 65], 1.9), (2, [57, 60, 65], .9), (3, [55, 62, 65, 70], 1.9), (5, [51, 58, 63, 67], .95), (6, [53, 60, 63, 69], 1.9),
              (8, [58, 65, 69, 72], 2.8)]
    low = [(0, 46, .9, .9), (1, 41, .9, .8), (2, 45, .9, .9), (3, 43, 1.8, .9), (5, 39, .9, .9), (6, 41, .9, .9), (7, 41, .9, .8), (8, 34, 2.8, 1)]
    middle = [(at, note, long, .45) for at, notes, long in chords for note in notes]
    x = play(brass, lead, tempo, beats) + play(brass, middle, tempo, beats) * 0.8 + play(low_brass, low, tempo, beats) * 0.9
    x += play(strings, [(at, note + 12, long, .16) for at, notes, long in chords for note in notes], tempo, beats)
    x += play(vibes, [(8 + i * .25, n, .5, .2) for i, n in enumerate((82, 86, 89, 93, 94))], tempo, beats)
    beat = 60 / tempo
    hits = [(b * beat, kick(), .7) for b in (0, 2, 3, 5, 6, 8)] + [(b * beat, snare(), .6) for b in (1, 4, 4.5, 4.75, 7, 7.5, 7.75)]
    hits += [(8 * beat, decay(band(noise(2.4), 3500, 12000), 1.6), .22), (0, decay(band(noise(1.2), 3500, 12000), .8), .14)]
    hits += [(b * beat / 2, brush(.05, .3), .5) for b in range(16)]
    return x + mix(len(x) / RATE, *hits)


def tv_theme():
    return room(theme(), 1.4, 0.3, 5000)


def loop_tv_bed():
    """A soft newsroom pulse to talk over."""
    chords = [(46, [62, 65, 69]), (43, [62, 65, 70]), (39, [58, 62, 67]), (41, [60, 63, 69])]
    keys, low = [], []
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        keys += [(b + i * .5, notes[i % 3] + (12 if i % 4 == 3 else 0), .4, .3) for i in range(8)]
        low += [(b, root, 1.4, .8), (b + 1.5, root, .4, .5), (b + 2.5, root + 7, 1.2, .6)]
    x = play(electric_piano, keys, 108, 16) + play(bass, low, 108, 16)
    x += play(strings, [(bar * 4, n, 3.9, .12) for bar, (_, notes) in enumerate(chords) for n in notes], 108, 16)
    return band(echo_loop(x, 1.0, 0.2, 3000), 90, 6000)


def loop_tv_tone():
    return sine(1000, 1.0)


def loop_tv_hum():
    """Somebody humming the theme, a long way down the wire."""
    tune = [(1, 53, .9), (2, 58, .9), (3, 62, 1.8), (5, 60, .9), (6, 62, .9), (7, 65, 2.6), (10.5, 63, .9), (11.5, 62, .9), (12.5, 60, 1.6), (14.2, 58, .5), (15, 60, 2.4)]

    def hum(note, seconds, loud):
        f, t = hertz(note), times(seconds + 0.25)
        drift = 0.12 * np.sin(2 * np.pi * 4.8 * t) * np.minimum(t / 0.5, 1) - 0.5 * np.exp(-t * 9)
        x = sum(np.sin(2 * np.pi * f * k * t + drift * k) * w for k, w in ((1, 1), (2, .5), (3, .16), (4, .07)))
        return shape((x + band(dice.uniform(-1, 1, len(t)), 300, 900) * 0.05) * loud, 0.12, 0.25)

    x = play(hum, [(at, n, long, .8) for at, n, long in tune], 84, 20)
    x = echo_loop(band(x, 260, 2200), 1.8, 0.5, 1800)
    hiss = seamless(band(noise(len(x) / RATE + 1.0), 400, 3000), 1.0)[: len(x)]
    return x / np.max(np.abs(x)) + hiss * 0.05


def loop_tv_air():
    """An empty studio with its microphones open."""
    x = band(noise(9), 60, 320) * 0.7 + band(noise(9), 300, 2400) * 0.1
    x = seamless(x, 1.0)
    for at in (2.1, 5.6):
        creak = shape(band(np.sign(sine(slide(70, 95, 0.4), 0.4)), 500, 2200), 0.1, 0.2) * 0.05
        i = int(at * RATE)
        x[i:i + len(creak)] += creak
    return x


def tv_buzz():
    return mix(0.75, (0, shape(band(np.sign(sine(200, 0.28)), 150, 2400), 0.01, 0.03), 0.7), (0.4, shape(band(np.sign(sine(200, 0.28)), 150, 2400), 0.01, 0.03), 0.7))


def tv_gong():
    x = ring(98, [(1, 1, 3.4), (1.52, .8, 2.8), (2.03, .7, 2.2), (2.74, .6, 1.8), (3.41, .5, 1.3), (4.6, .35, .9), (6.2, .25, .6)], 3.6, 0.004)
    return x + decay(band(noise(3.6), 200, 2500), 0.7) * 0.25


def tv_applause():
    claps = [(dice.uniform(0, 2.9) ** 1.0, decay(band(noise(0.06), dice.uniform(600, 1200), dice.uniform(2200, 4500)), 0.022), dice.uniform(.15, .5)) for _ in range(900)]
    x = mix(3.4, *claps)
    t = np.arange(len(x)) / RATE
    return room(x * np.minimum(t / 0.35, 1) * np.clip((3.3 - t) / 1.5, 0, 1), 0.7, 0.3, 4000)


def tv_thunder():
    """Rain, and a shaken sheet of tin."""
    rain = shape(band(noise(3.2), 1200, 8000), 0.4, 1.4) * 0.35
    tin = band(noise(3.2), 45, 420) * (0.6 + 0.6 * np.abs(band(noise(3.2), high=9)) * 14) * np.exp(-times(3.2) * 1.3)
    return rain + shape(tin, 0.05, 0.5)


def tv_hiss():
    return decay(band(noise(0.4), 2500, 9000), 0.25, 0.02)


SHORT = 0.7


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("tv_", "loop_tv_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), SHORT)
            print("made", name)


if __name__ == "__main__":
    main()
