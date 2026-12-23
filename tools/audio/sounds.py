#!/usr/bin/env python3
"""Makes the sounds in art/sounds that are not recordings.

  tools/audio/sounds.py           Make whatever is missing
  tools/audio/sounds.py gumball   Make these again

Needs numpy, scipy, soundfile and ffmpeg. Each function's name is its file's
name. Names that start with loop_ repeat without a seam.
"""
import sys

from office80_wire import over_wire, typed_key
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


# Office 1986: voice

def office80_phone_ring():
    x = silence(2.6)
    for i in range(38):
        gong, part = (1420, BELL) if i % 2 else (1130, BELL)
        x += mix(2.6, (0.02 + i * 0.05, ring(gong, part, 0.7), 0.5), (0.02 + i * 0.05, decay(band(noise(0.02), 1500, 6000), 0.006), 0.15))
    return band(x, 500)


def loop_office80_dial_tone():
    return sine(350, 2.0) + sine(440, 2.0)


def office80_ringback():
    return shape(band((sine(440, 1.8) + sine(480, 1.8)) + noise(1.8) * 0.03, 300, 3000), 0.01, 0.03)


def office80_busy():
    x = shape(sine(480, 0.5) + sine(620, 0.5), 0.005, 0.01)
    return mix(4.0, *[(i, x, 1) for i in range(4)])


def office80_reorder():
    x = shape(sine(480, 0.25) + sine(620, 0.25), 0.005, 0.01)
    return mix(3.0, *[(i * 0.5, x, 1) for i in range(6)])


def office80_hook():
    return mix(0.3, (0, decay(band(noise(0.08), 500, 3500), 0.02), 1), (0.05, ring(260, WOOD, 0.2), 0.8), (0.09, decay(band(noise(0.05), 1500, 6000), 0.01), 0.5))


def office80_connect():
    return mix(0.5, (0, decay(band(noise(0.05), 300, 2600), 0.012), 1), (0.03, shape(band(noise(0.4), 500, 2600), 0.02, 0.35), 0.10), (0.06, decay(sine(190, 0.1), 0.03), 0.5))


def office80_line_key():
    return mix(0.16, (0, decay(band(noise(0.04), 900, 5000), 0.01), 1), (0.012, ring(520, WOOD, 0.12), 0.7), (0.075, decay(band(noise(0.03), 1500, 7000), 0.006), 0.4))


def office80_beep():
    return shape(sine(1000, 0.7), 0.005, 0.02)


def office80_someone():
    """The room, and somebody in it: cloth, a step, a breath let go."""
    breath = shape(band(noise(1.6), 400, 2200), 0.7, 0.8)
    step = mix(0.3, (0, decay(band(noise(0.2), 60, 400), 0.09), 1), (0.03, decay(band(noise(0.1), 800, 3000), 0.03), 0.15))
    cloth = shape(band(noise(0.7), 1200, 5000), 0.3, 0.35)
    return mix(6.5, (0, band(noise(6.5), 90, 700), 0.10), (0.9, cloth, 0.05), (1.7, step, 0.7), (2.5, step, 0.9), (3.7, breath, 0.12)) * np.minimum(np.minimum(times(6.5), 6.5 - times(6.5)) * 4, 1)


def loop_office80_static():
    crackle = band((dice.random(int(5 * RATE)) > 0.9996) * 1.0, 800, 7000) * 14
    whine = sine(2300, 5) * 0.03 * (1 + sine(0.4, 5))
    return seamless(band(noise(5), 300, 6500) * (0.7 + band(noise(5), high=3) * 6) + crackle + whine, 0.6)


def office80_chimes():
    """The numbers station's call sign: Vesper Mutual's jingle, on a music box."""
    return room(mix(5.0, *[(s, ring(hertz(n), GLASS, 1.2), 0.6) for s, n in ((0, 84), (0.5, 88), (1.0, 91), (1.5, 89), (2.25, 86), (3.0, 84))]), 0.8, 0.2)


def office80_tape_key():
    return mix(0.35, (0, decay(band(noise(0.06), 250, 2500), 0.03), 1), (0.03, ring(340, WOOD, 0.2), 0.9), (0.06, ring(900, METAL, 0.15), 0.25))


def office80_tape_stop():
    return mix(0.4, (0, ring(300, WOOD, 0.2), 1), (0.07, decay(band(noise(0.06), 400, 4000), 0.02), 0.9), (0.14, ring(210, WOOD, 0.2), 0.5))


def office80_tape_in():
    rattle = [(0.03 * i, decay(band(noise(0.03), 1500, 6000), 0.008), 0.4) for i in range(4)]
    return mix(0.8, *rattle, (0.2, ring(700, WOOD, 0.1), 0.6), (0.42, decay(band(noise(0.1), 200, 2000), 0.05), 1), (0.45, ring(240, WOOD, 0.2), 1))


def loop_office80_rewind():
    t = times(1.5)
    chatter = band(np.sign(np.sin(2 * np.pi * 46 * t)), 400, 3500) * 0.25
    return (sum(np.sin(2 * np.pi * f * t) * a for f, a in ((820, 0.5), (1640, 0.25), (412, 0.3))) * (1 + 0.2 * np.sin(2 * np.pi * 4 * t))
            + chatter + seamless(band(noise(1.9), 1200, 6000), 0.4) * 0.5)


def loop_office80_tape_run():
    t = times(2)
    return seamless(band(noise(2.5), 1500, 8000), 0.5) * 0.35 + np.sin(2 * np.pi * 120 * t) * 0.3 + decay(band(noise(2), 300, 1500), 0.02) * 0.3


def office80_tick():
    return mix(0.12, (0, ring(2100, WOOD, 0.08), 0.7), (0.004, decay(band(noise(0.03), 2000, 8000), 0.005), 1), (0.05, ring(1500, WOOD, 0.05), 0.35))


def office80_glass_tap():
    return mix(0.4, (0, ring(1250, GLASS, 0.3), 0.5), (0, decay(band(noise(0.03), 700, 3000), 0.01), 1), (0.16, ring(1250, GLASS, 0.3), 0.4), (0.16, decay(band(noise(0.03), 700, 3000), 0.01), 0.8))


def office80_buzzer():
    x = band(np.sign(sine(118, 0.75)) * (1 + 0.3 * sine(59, 0.75)), 150, 3200)
    return shape(x, 0.005, 0.04)


def office80_room_reception():
    bells = band(office80_phone_ring(), 500, 2500)
    wrapper = [(5.2 + 0.09 * i + dice.random() * 0.05, decay(band(noise(0.08), 2500, 8000), 0.02), 0.25 + 0.3 * dice.random()) for i in range(14)]
    return over_wire(room(mix(8.0, (0.2, bells, 0.6), (3.0, bells * (times(2.6) < 0.7), 0.6), (3.8, office80_hook(), 0.8), *wrapper), 0.7, 0.3))


def office80_room_brandt():
    putt = mix(0.4, (0, ring(780, WOOD, 0.2), 1), (0, ring(1900, METAL, 0.2), 0.3))
    roll = band(noise(4.2), 120, 900) * np.linspace(1, 0.35, int(4.2 * RATE)) * (1 + 0.5 * sine(slide(17, 6, 4.2), 4.2))
    cup = [(6.0 + d, ring(620, WOOD, 0.15), 0.8 * 0.7 ** i) for i, d in enumerate((0, 0.12, 0.2, 0.26, 0.3))]
    return over_wire(room(mix(8.0, (1.2, putt, 1), (1.3, roll, 0.35), *cup), 0.4, 0.2))


def office80_room_typing():
    parts = []
    for typist, quits in enumerate((3.2, 4.4, 5.6, 6.6, 7.5)):
        at = dice.random() * 0.3
        while at < quits:
            parts.append((at, typed_key(), dice.uniform(0.35, 0.8)))
            at += dice.uniform(0.08, 0.2) if dice.random() < 0.93 else 0.5
        if typist % 2 == 0:
            parts.append((quits - 0.5, ring(2300, BELL, 0.6), 0.35))
    return over_wire(room(mix(9.5, *parts), 0.6, 0.3))


def office80_room_computer():
    hum = sum(sine(f, 9) * a for f, a in ((60, 0.3), (120, 0.5), (400, 0.12), (803, 0.08)))
    burst = shape(band(noise(0.16), 1200, 5000) + sine(1050, 0.16) * 0.4, 0.004, 0.02)
    lines = [(1.0 + i * 0.2 + (1.4 if i > 11 else 0), burst, 0.6) for i in range(20)]
    spin = shape(sine(slide(300, 620, 1.2), 1.2) + band(noise(1.2), 800, 3000) * 0.4, 0.2, 0.3)
    return over_wire(mix(9, (0, hum + band(noise(9), 200, 2500) * 0.35, 0.3), (6.6, spin, 0.3), (8.0, spin[::-1], 0.3), *lines))


def office80_room_archive():
    step = mix(0.3, (0, decay(band(noise(0.2), 70, 900), 0.07), 1), (0.02, decay(band(noise(0.1), 1500, 4000), 0.02), 0.3))
    walk = [(2.4 + i * 0.62, step, 0.12 * 1.33 ** i) for i in range(8)]
    drawer = shape(band(noise(1.0), 200, 1800) * (1 + 0.4 * sine(38, 1.0)), 0.1, 0.05)
    return over_wire(room(mix(9, (0.2, drawer, 0.35), (1.2, ring(170, METAL, 0.5), 0.6), *walk, (8.0, shape(band(noise(0.9), 500, 2400), 0.4, 0.45), 0.25)), 1.4, 0.45))


def office80_room_here():
    return over_wire(room(mix(7, (0.3, office80_buzzer(), 0.35), (2.6, mix(0.3, (0, decay(band(noise(0.2), 70, 700), 0.08), 1)), 0.6), (3.5, shape(band(noise(1.3), 500, 2200), 0.6, 0.6), 0.10)), 0.6, 0.3))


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
