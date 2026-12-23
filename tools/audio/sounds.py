#!/usr/bin/env python3
"""Makes the sounds in art/sounds that are not recordings.

  tools/audio/sounds.py           Make whatever is missing
  tools/audio/sounds.py gumball   Make these again

Needs numpy, scipy, soundfile and ffmpeg. Each function's name is its file's
name. Names that start with loop_ repeat without a seam.
"""
import sys

from synth import *


# Food court

def order_bell():
    return room(ring(2100, BELL, 1.4), 0.6, 0.2)


def loop_soda():
    x = band(noise(2.4), 500, 5200) * (0.6 + 0.4 * band(noise(2.4), high=14) * 6)
    return seamless(x + band(noise(2.4), 90, 300) * 0.8, 0.4)


def ice_drop():
    return mix(0.9, *[(0.05 + 0.5 * dice.random(), ring(dice.uniform(1800, 4200), GLASS, 0.25), 0.5) for _ in range(9)],
               *[(0.05 + 0.5 * dice.random(), decay(band(noise(0.1), 300, 2000), 0.05), 0.6) for _ in range(6)])


def slurp():
    x = band(noise(0.7), 700, 3800) * (0.5 + 0.5 * np.sign(sine(slide(24, 38, 0.7), 0.7)))
    return shape(x, 0.08, 0.15)


def bite():
    return mix(0.45, *[(i * 0.045 + dice.random() * 0.02, decay(band(noise(0.08), 900, 5000), 0.04), 0.5 + dice.random() * 0.5) for i in range(7)])


def gumball():
    parts = [(i * 0.09, decay(band(noise(0.05), 800, 4000), 0.02), 0.8) for i in range(6)]
    parts += [(0.62 + i * 0.085 * (0.93 ** i), ring(900 + 60 * dice.random(), WOOD, 0.2), 0.9 - i * 0.07) for i in range(9)]
    return mix(1.8, *parts, (1.55, ring(1500, METAL, 0.25), 0.5))


def camera_flash():
    whine = sine(slide(3000, 9000, 0.9, 0.6), 0.9) * np.linspace(0.0, 0.12, int(0.9 * RATE))
    return mix(1.2, (0, decay(noise(0.12), 0.05), 1.0), (0.02, decay(band(noise(0.3), 100, 900), 0.2), 0.8), (0.25, shape(whine, 0.1, 0.1), 1))


def printer():
    x = silence(1.8)
    for i in range(24):
        x += mix(1.8, (i * 0.07, shape(band(noise(0.05), 900, 5000) + sine(620 + 80 * (i % 3), 0.05), 0.004, 0.01), 0.5))
    return x


def loop_ride():
    t = times(4)
    x = band(np.sign(np.sin(2 * np.pi * 50 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * t)), high=420)
    tune = [(0, 72, 0.9, .5), (1, 76, .9, .5), (2, 79, .9, .5), (3, 84, .9, .5), (4, 83, .9, .5), (5, 79, .9, .5), (6, 76, .9, .5), (7, 74, .9, .5)]
    return x * 0.25 + play(lambda n, s, l: decay(np.sign(np.sin(2 * np.pi * hertz(n) * times(s))), s) * l, tune, 120, 8)[: len(t)] * 0.4


def pager_buzz():
    one = shape(np.sign(sine(155, 0.35)) * 0.5 + band(noise(0.35), 100, 900) * 0.4, 0.01, 0.03)
    return mix(1.5, (0, one, 1), (0.5, one, 1), (1.0, one, 1))


def loop_sizzle():
    return seamless(band(noise(5), 2500, 9000) * (0.7 + 2.5 * np.abs(band(noise(5), high=20))) +
                    band((dice.random(int(5 * RATE)) > 0.9993) * 1.0, 1000, 6000) * 12, 0.5)


def splat():
    return mix(0.35, (0, decay(band(noise(0.2), 150, 1200), 0.09), 1), (0.01, decay(sine(slide(240, 90, 0.15), 0.15), 0.1), 0.6))


def breaker():
    return mix(0.4, (0, decay(band(noise(0.06), 400, 3500), 0.03), 1), (0.015, ring(320, METAL, 0.3), 0.5))


def wrong():
    return shape(np.sign(sine(130, 0.35)) * 0.4, 0.01, 0.05)


def right():
    return mix(0.7, (0, ring(1318, GLASS, 0.5), 0.6), (0.1, ring(1760, GLASS, 0.6), 0.7))


def click():
    return mix(0.12, (0, decay(band(noise(0.05), 1200, 6000), 0.012), 1), (0.03, decay(band(noise(0.05), 900, 4000), 0.01), 0.5))


def loop_water_tap():
    return seamless(band(noise(3.5), 700, 6000) * (0.8 + 2 * band(noise(3.5), high=9)) + band(noise(3.5), 120, 400) * 0.6, 0.5)


def crack():
    return mix(0.3, *[(i * 0.03, decay(band(noise(0.06), 1500, 7000), 0.02), 1 - i * 0.2) for i in range(4)])


def loop_freezer():
    t = times(6)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 1), (120, .7), (180, .25), (240, .3)))
    return x * 0.5 + seamless(band(noise(7), 100, 700), 1.0) * 0.5


def loop_muzak():
    """A slow bossa for nobody, over tired ceiling speakers."""
    chords = [(48, [64, 67, 71, 74]), (45, [64, 67, 72, 76]), (50, [65, 69, 72, 76]), (43, [65, 69, 71, 76]),
              (52, [62, 67, 71, 74]), (45, [61, 67, 70, 76]), (50, [65, 69, 72, 77]), (43, [62, 65, 69, 71])] * 2
    keys, low, lead, drums = [], [], [], []
    melody = [(0, 79, 1.5), (1.5, 76, .5), (2, 74, 2), (4, 76, 1), (5, 72, 2.5), (8, 77, 1.5), (9.5, 76, .5), (10, 72, 2), (12.5, 71, .5), (13, 74, 2.5),
              (16, 74, 1.5), (17.5, 71, .5), (18, 67, 2), (20, 70, 1), (21, 73, 1), (22, 76, 1.5), (24, 77, 1), (25, 76, 1), (26, 72, 1.5), (28, 71, 3)]
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        for start in (0, 1.5, 3):
            keys += [(b + start, n, 0.9, 0.28) for n in notes]
        low += [(b, root, 1.4, .8), (b + 1.5, root + 7, .5, .6), (b + 2, root + 7, 1.4, .7), (b + 3.5, root, .5, .6)]
    lead += [(s, n, l, 0.6) for s, n, l in melody] + [(s + 32, n + (12 if s > 15 else 0), l, 0.5) for s, n, l in melody]
    beats, tempo = 64, 96
    x = play(electric_piano, keys, tempo, beats) + play(bass, low, tempo, beats) * 0.6 + play(vibes, lead, tempo, beats) * 0.7
    beat = 60 / tempo
    for i in range(beats * 2):
        loud = 0.16 if i % 2 else 0.1
        x += mix(len(x) / RATE, (i * beat / 2, brush(0.05, loud), 1.0))
    t = np.arange(len(x)) / RATE
    # A worn tape: the pitch wanders by whole cycles, so it still loops.
    span = len(x) / RATE
    wander = 0.0022 * np.sin(2 * np.pi * 9 * t / span) + 0.0006 * np.sin(2 * np.pi * 61 * t / span)
    x = np.interp((t + wander) % span, t, x)
    return band(echo_loop(x, 1.6, 0.35, 2600), 220, 4200)


# Office 1986: film

def _click(pitch=1.0, body=180):
    return mix(0.2, (0, decay(band(noise(0.06), 1500 * pitch, 7000), 0.012), 1), (0.004, decay(sine(body * pitch, 0.12), 0.04), 0.5), (0.03, decay(band(noise(0.05), 900, 4000), 0.012), 0.35))


def _whir(seconds, low, high, tooth):
    """A small motor and its gears, from one speed to another and back."""
    n = int(seconds * RATE)
    rise = np.interp(np.linspace(0, 1, n), [0, 0.15, 0.8, 1], [low, high, high, low])
    x = np.sign(sine(rise, seconds)) * 0.12 + sine(rise * 2.01, seconds) * 0.2
    return shape(band(x, 120, 2600) + band(noise(seconds), 1800, 6000) * 0.1 * (1 + np.sin(2 * np.pi * np.cumsum(rise * tooth) / RATE)), 0.06, 0.15)


_click.__module__ = _whir.__module__ = "parts"  # So main() does not take them for sounds.


def office80_reader_switch():
    return _click()


def office80_film_box():
    return mix(0.45, (0, shape(band(noise(0.16), 500, 3800), 0.03, 0.08), 0.5), (0.14, decay(band(noise(0.1), 150, 1600), 0.05), 1), (0.19, ring(900, METAL, 0.2), 0.12))


def office80_film_thread():
    flaps = [(0.95 + i * 0.05 * 0.96 ** i, decay(band(noise(0.04), 900, 5200), 0.016), 0.5 - i * 0.02) for i in range(16)]
    return mix(3.4, (0, _click(0.7, 120), 0.9), (0.28, ring(1300, METAL, 0.3), 0.25), (0.5, _click(1.2), 0.7), (0.72, shape(band(noise(0.3), 2500, 8000), 0.05, 0.1), 0.35),
               *flaps, (1.7, _click(0.9), 0.6), (1.75, _whir(1.6, 60, 190, 0.31), 0.9))


def office80_film_end():
    slaps = [(0.75 + i * 0.075 * 1.07 ** i, decay(band(noise(0.06), 600, 4200), 0.025), 0.8 * 0.88 ** i) for i in range(12)]
    return mix(2.4, (0, _whir(0.9, 120, 260, 0.31), 0.7), *slaps)


def loop_office80_film_wind():
    t = times(2)
    gear = np.sign(np.sin(2 * np.pi * 95 * t)) * 0.18 + np.sin(2 * np.pi * 190 * t) * 0.2 + np.sin(2 * np.pi * 47.5 * t) * 0.3
    tick = np.maximum(np.sin(2 * np.pi * 24 * t), 0) ** 12
    hiss = seamless(band(noise(2.5), 1500, 6500), 0.5)
    return band(gear, 80, 3000) + hiss * (0.12 + 0.5 * tick)


def loop_office80_reader_fan():
    t = times(4)
    return seamless(band(noise(5), 140, 1300), 1.0) * 0.6 + np.sin(2 * np.pi * 120 * t) * 0.09 + np.sin(2 * np.pi * 60 * t) * 0.06


def office80_film_print():
    roll = shape(band(noise(1.3), 700, 4200) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 21 * times(1.3)))), 0.05, 0.2)
    return mix(3.0, (0, _click(0.8), 1), (0.12, ring(520, METAL, 0.3), 0.3), (0.2, _whir(2.4, 50, 130, 0.2), 0.8), (0.25, shape(sine(3100, 0.5), 0.1, 0.3), 0.05),
               (0.9, roll, 0.5), (2.35, decay(band(noise(0.2), 400, 3000), 0.08), 0.5), (2.6, _click(0.6, 110), 0.6))


def office80_film_drawer_open():
    roll = band(noise(0.5), 200, 2600) * np.linspace(0.4, 1, int(0.5 * RATE)) * (0.7 + 0.3 * np.sin(2 * np.pi * 46 * times(0.5)))
    return mix(0.95, (0, _click(0.6, 140), 0.7), (0.04, shape(roll, 0.03, 0.06), 0.4), (0.46, ring(260, METAL, 0.4), 0.6), (0.47, decay(band(noise(0.1), 200, 1800), 0.05), 0.7))


def office80_film_drawer_shut():
    roll = band(noise(0.32), 200, 2600) * (0.7 + 0.3 * np.sin(2 * np.pi * 60 * times(0.32)))
    return mix(0.95, (0, shape(roll, 0.04, 0.02), 0.4), (0.31, ring(190, METAL, 0.5), 0.9), (0.31, decay(band(noise(0.15), 120, 1500), 0.07), 1), (0.36, _click(0.7), 0.3))


def office80_slide_change():
    """Down, across, and the next one drops: the sound of every meeting of 1986."""
    clunk = mix(0.3, (0, decay(band(noise(0.12), 140, 1700), 0.045), 1), (0, decay(sine(slide(170, 85, 0.15), 0.15), 0.07), 0.9), (0.01, ring(640, METAL, 0.2), 0.18))
    return mix(0.95, (0, _click(0.8), 0.5), (0.05, clunk, 0.75), (0.17, shape(band(noise(0.16), 900, 3600), 0.02, 0.05), 0.22), (0.36, clunk, 1.0), (0.42, _click(0.6, 130), 0.4))


def loop_office80_projector_fan():
    t = times(4)
    blades = 1 + 0.12 * np.sin(2 * np.pi * 29 * t)
    return seamless(band(noise(5), 180, 2400), 1.0) * blades * 0.6 + np.sin(2 * np.pi * 118 * t) * 0.12 + np.sin(2 * np.pi * 59 * t) * 0.1 + np.sin(2 * np.pi * 236 * t) * 0.03


def office80_slide_beep():
    return shape(sine(1000, 0.32), 0.008, 0.03) * 0.8


def office80_projector_switch():
    return mix(1.6, (0, _click(0.6, 110), 1), (0.05, shape(band(noise(1.4), 180, 2000), 0.9, 0.3), 0.25), (0.1, ring(2600, GLASS, 0.3), 0.08))


SHORT = 0.7
QUIET = {"loop_muzak": 0.5, "loop_freezer": 0.4}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name != "main"]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, SHORT))
            print("made", name)


if __name__ == "__main__":
    main()
