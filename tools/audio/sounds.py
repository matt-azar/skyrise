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


# Office 1986: brandt

def office80_putt():
    return mix(0.25, (0, ring(1650, WOOD, 0.2), 1), (0, decay(band(noise(0.05), 1500, 7000), 0.012), 0.7), (0.002, ring(3900, METAL, 0.2), 0.15))


def office80_cup_drop():
    knocks = [(0.03 + 0.075 * i ** 0.8, ring(560 + 90 * dice.random(), WOOD, 0.2), 0.9 * 0.62 ** i) for i in range(6)]
    return room(mix(0.7, (0, decay(sine(slide(210, 120, 0.12), 0.12), 0.09), 0.8), *knocks), 0.25, 0.3, 1800)


def office80_cup_lip():
    return mix(0.3, (0, ring(880, WOOD, 0.2), 0.8), (0.03, ring(960, WOOD, 0.2), 0.5), (0.075, ring(820, WOOD, 0.2), 0.3))


def office80_ball_tock():
    return mix(0.2, (0, ring(720, WOOD, 0.18), 1), (0, decay(band(noise(0.05), 300, 2500), 0.02), 0.5))


def office80_ball_return():
    """A little motor, then the spring that throws the ball."""
    t = times(1.1)
    motor = (np.sign(sine(slide(70, 128, 1.1, 0.4), 1.1)) * 0.3 + band(noise(1.1), 400, 2600) * 0.3) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * t))
    return mix(1.6, (0, shape(band(motor, 120, 3000), 0.08, 0.06), 0.5), (1.08, decay(band(noise(0.1), 200, 2600), 0.05), 1), (1.08, ring(150, METAL, 0.5), 0.9), (1.1, ring(410, METAL, 0.4), 0.3))


def loop_office80_ball_roll():
    return seamless(band(noise(2.6), 90, 620) * (0.8 + band(noise(2.6), high=16) * 5), 0.5)


def office80_dial_tick():
    return mix(0.06, (0, decay(band(noise(0.03), 2500, 9000), 0.006), 1), (0.001, ring(3400, METAL, 0.05), 0.25))


def office80_dial_catch():
    return mix(0.16, (0, decay(band(noise(0.05), 700, 4000), 0.015), 1), (0.004, ring(1150, METAL, 0.15), 0.6))


def office80_safe_locked():
    return mix(0.35, (0, ring(230, METAL, 0.3), 0.8), (0, decay(band(noise(0.08), 200, 1800), 0.03), 1), (0.09, ring(260, METAL, 0.2), 0.4))


def office80_safe_bolts():
    slab = lambda f: mix(0.7, (0, ring(f, METAL, 0.6), 0.7), (0, decay(band(noise(0.1), 100, 1500), 0.05), 1))
    slide_in = shape(band(noise(0.28), 700, 3500), 0.05, 0.05) * 0.35
    return room(mix(1.2, (0, slide_in, 1), (0.26, slab(118), 1), (0.33, slab(96), 0.8)), 0.4, 0.2, 2500)


def office80_safe_door():
    groan = sine(slide(92, 71, 1.0), 1.0) * (0.4 + 0.6 * np.abs(band(noise(1.0), high=30)) * 5) + band(noise(1.0), 200, 900) * 0.3
    return mix(1.3, (0, shape(band(groan, 60, 1400), 0.12, 0.3), 1))


def office80_cradle():
    return mix(0.2, (0, ring(4100, METAL, 0.18), 1), (0, ring(6300, GLASS, 0.1), 0.3), (0, decay(noise(0.01), 0.004), 0.4))


def office80_card_flip():
    return mix(0.14, (0, decay(band(noise(0.1), 900, 6000), 0.035), 1), (0.045, decay(band(noise(0.05), 500, 3000), 0.015), 0.9))


def office80_pull_chain():
    return mix(0.32, *[(0.012 * i, decay(band(noise(0.02), 3500, 9000), 0.006), 0.25) for i in range(6)], (0.09, ring(1900, METAL, 0.1), 0.7),
               (0.09, decay(band(noise(0.04), 900, 5000), 0.012), 1), (0.17, decay(band(noise(0.03), 1500, 6000), 0.008), 0.6))


def office80_drawer_open():
    rail = shape(band(noise(0.42), 180, 1600), 0.05, 0.1) * (0.7 + 0.3 * sine(31, 0.42))
    return mix(0.65, (0, decay(band(noise(0.04), 300, 2500), 0.02), 0.5), (0.02, rail, 0.6), (0.42, ring(170, WOOD, 0.2), 1))


def office80_drawer_close():
    rail = shape(band(noise(0.3), 180, 1600), 0.04, 0.05)
    return mix(0.6, (0, rail, 0.5), (0.28, ring(130, WOOD, 0.3), 1), (0.28, decay(band(noise(0.08), 100, 1400), 0.04), 0.9))


def office80_pour():
    """The note climbs as the glass fills."""
    n = 1.7
    t = times(n)
    glug = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(slide(7, 10, n)) / RATE)
    x = sine(slide(430, 900, n), n) * 0.25 * band(noise(n), high=25) * 8 + band(noise(n), 700, 4500) * 0.5
    return shape(x * glug, 0.06, 0.18)


def office80_glass():
    return mix(0.7, (0, ring(2300, GLASS, 0.6), 1), (0.012, ring(2920, GLASS, 0.4), 0.3))


def office80_tongs_ice():
    return mix(0.8, (0, ring(3100, METAL, 0.12), 0.25), (0.3, ring(2500, GLASS, 0.4), 1), (0.37, ring(3050, GLASS, 0.3), 0.6), (0.46, ring(2700, GLASS, 0.3), 0.35))


def office80_siphon():
    return shape(band(noise(1.0), 1600, 9000) * (0.8 + 0.2 * band(noise(1.0), high=30) * 6), 0.02, 0.25)


def office80_club_swing():
    rush = noise(0.5)
    bell = np.exp(-((times(0.5) - 0.24) / 0.085) ** 2)
    return band(rush, 350, 1500) * bell + band(noise(0.5), 1500, 4000) * bell ** 3 * 0.7


def office80_clock_tick():
    return room(mix(0.2, (0, ring(980, WOOD, 0.12), 1), (0, decay(band(noise(0.03), 1200, 5000), 0.007), 0.7), (0.012, ring(210, WOOD, 0.15), 0.8)), 0.2, 0.25, 1600)


def office80_clock_wind():
    return mix(1.5, *[(0.065 * i + (0.2 if i > 9 else 0), decay(band(noise(0.03), 800, 5000), 0.01) + ring(620, METAL, 0.03) * 0.4, 0.6 + 0.3 * dice.random()) for i in range(19)])


def office80_clock_stop():
    return room(mix(1.8, (0, shape(band(noise(0.5), 300, 1500), 0.2, 0.1), 0.2), (0.5, ring(196, BELL, 1.3), 0.7)), 0.7, 0.3)


def office80_glass_tap():
    return mix(0.2, (0, ring(1350, GLASS, 0.08), 0.7), (0, decay(band(noise(0.03), 400, 3000), 0.012), 1), (0.13, ring(1300, GLASS, 0.06), 0.5))


def office80_crumple():
    return shape(mix(0.75, *[(0.6 * dice.random(), decay(band(noise(0.05), 1200 + 1500 * dice.random(), 9000), 0.006 + 0.02 * dice.random()), 0.2 + 0.8 * dice.random()) for _ in range(75)]), 0.03, 0.1)


def office80_paper_hit():
    return mix(0.18, (0, decay(band(noise(0.1), 500, 5000), 0.02), 1), (0.02, decay(band(noise(0.1), 1500, 7000), 0.03), 0.5))


def office80_paper_in():
    return mix(0.5, (0, decay(band(noise(0.1), 500, 5000), 0.03), 0.7), (0.0, ring(420, METAL, 0.4), 0.6), (0.07, ring(390, METAL, 0.3), 0.3))


def loop_office80_steel_roll():
    return seamless(band(noise(2.4), 380, 2400) * (0.75 + band(noise(2.4), high=22) * 5) + band(noise(2.4), 90, 240) * 0.7, 0.4)


def office80_steel_tick():
    return mix(0.08, (0, ring(2100, WOOD, 0.06), 1), (0, ring(5200, METAL, 0.05), 0.2))


def office80_maze_drop():
    return mix(0.7, (0, ring(800, WOOD, 0.1), 0.6), (0.11, ring(330, WOOD, 0.2), 1), (0.24, ring(350, WOOD, 0.2), 0.5), (0.3, shape(band(noise(0.35), 250, 1100), 0.02, 0.25), 0.3))


def office80_slosh():
    return mix(0.6, (0, shape(band(noise(0.22), 250, 1300), 0.08, 0.1), 1), (0.24, shape(band(noise(0.25), 250, 1100), 0.08, 0.12), 0.9), (0.3, decay(sine(slide(240, 480, 0.1), 0.1), 0.08), 0.25))


def loop_office80_globe():
    return seamless(band(noise(2.6), 250, 900) * 0.4 + band(sine(38, 2.6) * noise(2.6), 100, 700) * 0.5, 0.6)


def office80_chalk():
    return mix(0.22, (0, decay(band(noise(0.05), 900, 5000), 0.012), 0.8), (0.015, shape(band(noise(0.15), 2500, 8000), 0.02, 0.05), 0.35))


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
