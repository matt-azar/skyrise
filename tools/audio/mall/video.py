"""Makes the sounds of level 17's east side: the video store, the travel agency and the salon. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def click(low=900, high=5000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade)


def thud(pitch=120, fade=0.08):
    return decay(sine(slide(pitch * 1.6, pitch, 0.2, 0.4), 0.2), fade)


def saw(note, seconds, loud=1.0, detune=0.004):
    f, t = hertz(note), times(seconds)
    x = sum(2 * np.mod(f * d * t + k * 0.37, 1) - 1 for k, d in enumerate((1 - detune, 1, 1 + detune)))
    return x * loud / 3


# Tapes ---------------------------------------------------------------------

def mall_v_tape_take():
    return mix(0.35, (0, click(600, 3500, 0.02), 0.8), (0.05, decay(band(noise(0.12), 1200, 5000), 0.05), 0.35), (0.09, ring(420, WOOD, 0.1), 0.4))


def mall_v_tape_in():
    motor = shape(band(sine(slide(90, 140, 0.7), 0.7) + 0.4 * noise(0.7), 80, 1400), 0.05, 0.1)
    return mix(1.3, (0, click(500, 3000, 0.03), 0.9), (0.18, motor, 0.35), (0.86, thud(95), 0.9), (0.87, click(800, 4000), 0.7), (1.05, click(1500, 6000), 0.4))


def mall_v_tape_out():
    motor = shape(band(sine(slide(150, 90, 0.6), 0.6) + 0.4 * noise(0.6), 80, 1400), 0.05, 0.1)
    return mix(1.1, (0, click(1500, 6000), 0.5), (0.1, thud(105), 0.7), (0.15, motor, 0.35), (0.75, click(500, 3000, 0.03), 0.9))


def mall_v_tape_click():
    return mix(0.2, (0, click(700, 5000, 0.015), 1), (0.03, thud(160, 0.04), 0.5))


def loop_mall_v_tape_wind():
    t = times(4)
    x = band(noise(4), 500, 4500) * (0.5 + 0.2 * np.sin(2 * np.pi * 11 * t)) + 0.5 * np.sin(2 * np.pi * 310 * t + 3 * np.sin(2 * np.pi * 11 * t)) + 0.25 * np.sin(2 * np.pi * 620 * t)
    return seamless(band(x, 180, 5000))


def mall_v_horn():
    x = sum(sine(f, 0.45) + 0.4 * sine(f * 2, 0.45) + 0.25 * sine(f * 3, 0.45) for f in (660, 830))
    gate = np.concatenate([np.ones(int(0.14 * RATE)), np.zeros(int(0.07 * RATE)), np.ones(int(0.24 * RATE))])
    return shape(np.tanh(x[: len(gate)]) * gate[: len(x)], 0.01, 0.05)


def mall_v_flap():
    return mix(0.7, (0, ring(230, METAL, 0.3), 0.5), (0, click(400, 3000, 0.03), 0.8), (0.17, ring(210, METAL, 0.2), 0.35), (0.3, ring(215, METAL, 0.2), 0.18), (0.35, thud(90), 0.6))


def mall_v_fanfare():
    notes = [(0, 60), (0.13, 64), (0.26, 67), (0.4, 72), (0.4, 64), (0.4, 67)]
    return room(mix(2.0, *[(t, shape(band(saw(n, 0.12 if t < 0.4 else 0.9), 200, 5000), 0.01, 0.08), 0.4) for t, n in notes]), 0.8, 0.25)


def mall_v_cart():
    return mix(0.4, (0, click(500, 3000, 0.02), 0.7), (0.09, thud(130, 0.06), 0.9), (0.09, ring(520, WOOD, 0.12), 0.8), (0.1, click(1500, 6000), 0.5))


def mall_v_blow():
    x = band(noise(0.75), 350, 3800) * np.interp(np.linspace(0, 1, int(0.75 * RATE)), [0, 0.12, 0.3, 0.7, 1], [0, 1, 0.75, 0.6, 0])
    return x + 0.4 * band(noise(0.75), 90, 300) * np.linspace(1, 0, len(x))


def mall_v_candy():
    return mix(0.5, *[(0.02 + dice.random() * 0.35, ring(1500 + dice.random() * 1500, WOOD, 0.05), 0.25 + 0.4 * dice.random()) for _ in range(22)], (0, click(700, 5000, 0.04), 0.4))


def mall_v_cardboard():
    return mix(0.9, *[(i * 0.17, mix(0.2, (0, thud(75 + i * 6, 0.09), 0.9), (0, decay(band(noise(0.15), 200, 1500), 0.05), 0.7)), 0.7 ** i) for i in range(4)])


def mall_v_register():
    keys = [(i * 0.07, click(800, 5000), 0.5) for i in range(3)]
    return room(mix(1.4, *keys, (0.3, ring(1870, BELL, 1.0), 0.6), (0.31, ring(2350, BELL, 0.8), 0.25), (0.42, click(300, 2000, 0.05), 0.9), (0.46, thud(110, 0.1), 0.7)), 0.4, 0.12)


def mall_v_drawer():
    return mix(0.45, (0, shape(band(noise(0.2), 300, 1800), 0.03, 0.05), 0.35), (0.19, thud(100, 0.09), 1), (0.19, ring(330, METAL, 0.2), 0.35), *[(0.2 + i * 0.02, ring(3200 + i * 300, METAL, 0.08), 0.1) for i in range(4)])


def mall_v_phone_up():
    return mix(0.4, (0, click(600, 4000, 0.02), 0.9), (0.06, ring(700, WOOD, 0.1), 0.6), (0.16, click(1500, 6000), 0.25))


def mall_v_phone_down():
    return mix(0.6, (0, thud(150, 0.06), 0.9), (0, click(500, 3500, 0.025), 0.9), (0.07, ring(640, WOOD, 0.1), 0.5), (0.08, ring(1900, BELL, 0.4), 0.06))


# The trailers' music. Four or eight bars each, made to repeat.

def loop_mall_v_trailer_horror():
    x = mix(12, *[(i * 3, shape(saw(n, 3.6, 1, 0.012), 0.8, 0.8), 0.3) for i, n in enumerate((29, 30, 29, 27))])
    x = band(x, 40, 700)
    beats = [(i * 1.5 + j * 0.28, decay(sine(slide(80, 42, 0.3, 0.4), 0.3), 0.25), 0.9 - j * 0.3) for i in range(8) for j in range(2)]
    notes = [(0.75, 68), (3.75, 69), (5.2, 68), (6.75, 74), (9.75, 73), (10.5, 69)]
    return echo_loop(x + mix(12, *beats, *[(t, vibes(n, 1.6, 0.6), 0.25) for t, n in notes]), 1.6, 0.4, 2500)


def loop_mall_v_trailer_scifi():
    step = 60 / 126 / 4
    line = [45, 45, 57, 45, 52, 45, 57, 60, 45, 45, 57, 45, 55, 52, 50, 48]
    total = step * 64
    run = [(i * step, shape(band(saw(line[i % 16] + [0, 0, -4, -2][i // 16], step * 0.95), 90, 700 + 1500 * abs(np.sin(i * 0.1))), 0.004, 0.03), 0.6) for i in range(64)]
    pad = [(b * 16 * step, shape(band(sum(saw(n, 16 * step, 0.4) for n in chord), 200, 2400), 0.4, 0.4), 0.35) for b, chord in enumerate(((57, 60, 64), (57, 60, 64), (53, 57, 60), (55, 59, 62)))]
    drums = [(i * step * 4, kick(0.9), 0.8) for i in range(16)] + [(i * step * 8 + step * 4, snare(0.6), 0.6) for i in range(8)]
    return echo_loop(mix(total, *run, *pad, *drums), 1.2, 0.22)


def loop_mall_v_trailer_romance():
    tempo, beats = 72, 16
    chords = [(60, 64, 67, 71), (57, 60, 64, 67), (62, 65, 69, 72), (55, 59, 62, 65)]
    notes = [(b * 4 + i * 0.5, chords[b][[0, 1, 2, 3, 2, 1, 2, 3][i]], 1.0, 0.55) for b in range(4) for i in range(8)]
    tune = [(0, 79, 1.5, 0.6), (1.5, 76, 0.5, 0.5), (2, 74, 2, 0.5), (4, 76, 1.5, 0.6), (5.5, 72, 0.5, 0.5), (6, 71, 2, 0.5), (8, 72, 1, 0.5), (9, 74, 1, 0.5), (10, 77, 2, 0.6), (12, 74, 3, 0.6)]
    low = [(b * 4, chords[b][0] - 24, 3.5, 0.6) for b in range(4)]
    return echo_loop(play(electric_piano, notes, tempo, beats) * 0.5 + play(strings, tune, tempo, beats) * 0.6 + play(bass, low, tempo, beats) * 0.5, 1.4, 0.3)


def loop_mall_v_trailer_action():
    step = 60 / 144 / 4
    total = step * 64
    riff = [40, 40, 52, 40, 40, 51, 40, 50, 40, 40, 47, 40, 43, 45, 46, 47]
    run = [(i * step, shape(np.tanh(band(saw(riff[i % 16] + (5 if i // 16 == 2 else 0), step * 0.9), 70, 1800) * 3), 0.003, 0.02), 0.4) for i in range(64)]
    stabs = [(b * 16 * step + o * step, shape(band(sum(saw(n + (5 if b == 2 else 0), 0.3) for n in (52, 59, 64, 68)), 200, 4000), 0.005, 0.2), 0.45) for b in range(4) for o in (0, 6, 12)]
    drums = [(i * step * 2, kick(0.9) if i % 4 == 0 or i % 8 == 3 else silence(0.1), 0.9) for i in range(32)] + [(i * step * 8 + step * 4, room(snare(0.9), 0.3, 0.5), 0.7) for i in range(8)] + [(i * step * 2, brush(0.04, 0.5), 0.4) for i in range(32)]
    return echo_loop(mix(total, *run, *stabs, *drums), 0.8, 0.15)


def loop_mall_v_trailer_comedy():
    tempo, beats = 132, 16
    low = [(i, [43, 50, 43, 50, 48, 55, 48, 55, 50, 57, 50, 57, 43, 50, 47, 50][i], 0.4, 0.8) for i in range(16)]
    tune = [(0, 67, .5, .8), (.5, 71, .5, .7), (1, 74, .5, .8), (2, 71, .5, .7), (2.5, 74, .5, .7), (3, 79, 1, .8), (4, 76, .5, .8), (4.5, 72, .5, .7), (5, 76, .5, .7), (6, 72, .5, .7), (7, 67, 1, .7),
            (8, 69, .5, .8), (8.5, 72, .5, .7), (9, 78, .5, .8), (10, 74, .5, .7), (10.5, 72, .5, .7), (11, 69, 1, .7), (12, 71, .5, .8), (12.5, 69, .5, .7), (13, 67, .5, .7), (14, 74, .25, .7), (14.5, 67, .5, .8)]
    x = play(clarinet, tune, tempo, beats) * 0.7 + play(bass, low, tempo, beats) * 0.9
    beat = 60 / tempo
    x += mix(beats * beat, *[(i * beat + beat / 2, brush(0.06, 0.6), 0.5) for i in range(16)])[: len(x)]
    return echo_loop(x, 0.6, 0.15)


def loop_mall_v_trailer_workout():
    step = 60 / 124 / 4
    total = step * 64
    line = [36, 48, 36, 48, 36, 48, 36, 48]
    low = [(i * step * 2, shape(band(saw(line[i % 8] + [0, 0, 5, 7][i // 8], step * 1.7), 50, 900), 0.004, 0.05), 0.75) for i in range(32)]
    stabs = [(b * 16 * step + o * step, shape(band(sum(saw(n + [0, 0, 5, 7][b], 0.16) for n in (60, 63, 67)), 300, 5000), 0.004, 0.09), 0.4) for b in range(4) for o in (0, 3, 6, 10, 12)]
    drums = [(i * step * 4, kick(1), 1) for i in range(16)] + [(i * step * 8 + step * 4, snare(0.7), 0.7) for i in range(8)] + [(i * step * 4 + step * 2, brush(0.05, 0.6), 0.6) for i in range(16)]
    return echo_loop(mix(total, *low, *stabs, *drums), 0.7, 0.14)


def loop_mall_v_trailer_training():
    tempo, beats = 96, 16
    chords = [(60, 64, 67), (65, 69, 72), (62, 65, 69), (67, 71, 74)]
    notes = [(b * 4 + o, n, 0.4, 0.5) for b in range(4) for o in (0, 1.5, 3) for n in chords[b]]
    low = [(b * 4 + o, chords[b][0] - 24, 0.9, 0.7) for b in range(4) for o in (0, 2)]
    tune = [(0, 84, 1, .4), (2, 83, 1, .4), (4, 81, 1, .4), (8, 81, 1, .4), (10, 79, 1, .4), (12, 74, 2, .4)]
    return echo_loop(play(organ, notes, tempo, beats) * 0.35 + play(bass, low, tempo, beats) * 0.6 + play(vibes, tune, tempo, beats) * 0.4, 0.5, 0.12)


# Travel ----------------------------------------------------------------------

def loop_mall_v_flaps():
    hits = [(dice.random() * 3.9, decay(band(noise(0.03), 900 + dice.random() * 1500, 6500), 0.006 + 0.004 * dice.random()), 0.2 + 0.5 * dice.random()) for _ in range(620)]
    return seamless(mix(4.0, *hits), 0.4)


def mall_v_keys():
    return mix(1.7, *[(0.02 + i * 0.075 + 0.03 * dice.random(), mix(0.08, (0, click(700, 5000, 0.01), 0.7), (0, thud(200, 0.02), 0.3)), 0.6 + 0.4 * dice.random()) for i in range(20)])


def mall_v_ticket():
    grab = shape(band(noise(0.35), 300, 3500) * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * times(0.35))), 0.02, 0.05)
    return mix(1.2, (0, grab, 0.4), (0.45, thud(85, 0.12), 1), (0.45, click(400, 4000, 0.03), 0.8), (0.72, grab[::-1], 0.35))


def loop_mall_v_cabin():
    t = times(9)
    x = band(noise(9), 50, 420) * 1.0 + band(noise(9), 900, 5000) * 0.09
    x += 0.12 * np.sin(2 * np.pi * 116 * t) + 0.08 * np.sin(2 * np.pi * 117.4 * t) + 0.05 * np.sin(2 * np.pi * 234 * t)
    return seamless(x, 1.5)


def loop_mall_v_hold():
    tempo, beats = 104, 32
    chords = [(60, 64, 67, 71), (57, 61, 64, 67), (62, 65, 69, 72), (55, 59, 65, 69)]
    back = [(b * 4 + o, n, 0.3, 0.4) for b in range(8) for o in (1, 2.5) for n in chords[b % 4]]
    low = [(b * 4 + o, chords[b % 4][0] - 24 + (7 if o == 2 else 0), 1.2, 0.7) for b in range(8) for o in (0, 2)]
    tune = [(0, 76, 1.5, .6), (1.5, 79, .5, .5), (2, 77, 1, .5), (3, 76, 1, .5), (4, 73, 3, .6), (8, 74, 1.5, .6), (9.5, 77, .5, .5), (10, 76, 1, .5), (11, 74, 1, .5), (12, 71, 3, .6),
            (16, 76, 1, .6), (17, 74, 1, .5), (18, 72, 1, .5), (19, 71, 1, .5), (20, 69, 3, .6), (24, 77, 1, .6), (25, 76, 1, .5), (26, 74, 1.5, .5), (28, 72, 3, .6)]
    x = play(electric_piano, back, tempo, beats) * 0.4 + play(bass, low, tempo, beats) * 0.6 + play(clarinet, tune, tempo, beats) * 0.5
    return echo_loop(band(x, 280, 3200), 0.4, 0.1) # As it sounds down a telephone.


def mall_v_pin():
    return mix(0.2, (0, ring(980, WOOD, 0.08), 0.8), (0, click(1800, 7000, 0.008), 0.6))


def mall_v_rack():
    return mix(1.6, *[(i * 0.1 + i * i * 0.003, ring(2400 + 400 * dice.random(), METAL, 0.12), 0.25 * 0.94 ** i) for i in range(14)], (0, band(noise(1.5), 700, 3000) * np.linspace(0.12, 0, int(1.5 * RATE)), 1))


def mall_v_slide():
    return mix(0.3, (0, click(900, 5000, 0.012), 0.7), (0.07, ring(860, WOOD, 0.1), 0.8), (0.075, click(500, 3000, 0.02), 0.8))


def mall_v_scale():
    return mix(1.0, (0, thud(80, 0.12), 0.9), (0.02, ring(190, METAL, 0.4), 0.4), *[(0.1 + i * 0.13, ring(1300, METAL, 0.06), 0.15 * 0.75 ** i) for i in range(6)])


def mall_v_whoosh():
    x = noise(1.1) * np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 2
    return band(x, 250, 1800)


def mall_v_latch():
    return mix(0.4, (0, ring(1200, METAL, 0.12), 0.5), (0, click(900, 6000, 0.012), 0.9), (0.12, ring(1050, METAL, 0.12), 0.4), (0.12, click(900, 6000, 0.012), 0.8))


def mall_v_shade():
    x = band(noise(0.35), 600, 4000) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 45 * times(0.35))))
    return mix(0.45, (0, shape(x, 0.02, 0.05), 0.5), (0.33, thud(180, 0.05), 0.8))


def mall_v_stamp():
    return mix(0.35, (0, thud(95, 0.09), 1), (0, click(400, 3500, 0.02), 0.8), (0.12, ring(300, METAL, 0.15), 0.2))


# Salon -----------------------------------------------------------------------

def loop_mall_v_hood():
    t = times(7)
    x = band(noise(7), 120, 2600) + 0.35 * np.sin(2 * np.pi * 119 * t) + 0.2 * np.sin(2 * np.pi * 238 * t) + 0.12 * np.sin(2 * np.pi * 359 * t)
    return seamless(x, 1.2)


def loop_mall_v_clippers():
    t = times(3)
    x = np.sign(np.sin(2 * np.pi * 120 * t)) * 0.4 + np.sin(2 * np.pi * 240 * t) * 0.3 + band(noise(3), 1500, 6000) * 0.25
    return seamless(band(x, 100, 5000) * (1 + 0.06 * np.sin(2 * np.pi * 3 * t)), 0.5)


def loop_mall_v_static():
    t = times(8)
    hiss = band(noise(8), 400, 5000) * (0.5 + 0.2 * np.sin(2 * np.pi * 0.25 * t) + 0.1 * np.sin(2 * np.pi * 0.625 * t))
    return seamless(hiss + 0.05 * np.sin(2 * np.pi * 950 * t) * (np.sin(2 * np.pi * 0.375 * t) > 0.6), 1.0)


def loop_mall_v_salon():
    step = 60 / 108 / 4
    total = step * 128
    chords = [(57, 60, 64, 67), (53, 57, 60, 64), (48, 55, 60, 64), (55, 59, 62, 67)] * 2
    pad = [(b * 16 * step, shape(band(sum(saw(n, 16 * step, 0.4) for n in c), 200, 1900), 0.2, 0.3), 0.35) for b, c in enumerate(chords)]
    low = [(b * 16 * step + o * step, shape(band(saw(c[0] - 24, step * 2.4), 50, 700), 0.004, 0.06), 0.65) for b, c in enumerate(chords) for o in (0, 3, 6, 10, 14)]
    tune = [(0, 76, 3), (3, 74, 3), (6, 72, 6), (16, 72, 3), (19, 74, 3), (22, 76, 8), (32, 79, 3), (35, 76, 3), (38, 74, 6), (48, 74, 3), (51, 72, 3), (54, 71, 8),
            (64, 76, 3), (67, 79, 3), (70, 81, 6), (80, 79, 3), (83, 76, 3), (86, 74, 8), (96, 72, 4), (100, 74, 4), (104, 76, 6), (112, 74, 12)]
    lead = [(s * step, vibes(n, d * step, 0.7), 0.4) for s, n, d in tune]
    drums = [(i * step * 8, kick(0.8), 0.8) for i in range(16)] + [(i * step * 8 + step * 4, room(snare(0.7), 0.3, 0.5), 0.55) for i in range(16)] + [(i * step * 2, brush(0.04, 0.4), 0.35) for i in range(64)]
    x = echo_loop(mix(total, *pad, *low, *lead, *drums), 1.2, 0.25)
    return band(x, 160, 5500)


def mall_v_snip():
    return mix(0.22, (0, band(shape(noise(0.07), 0.01, 0.02), 2500, 9000), 0.45), (0.06, ring(3100, METAL, 0.1), 0.4), (0.06, click(2500, 9000, 0.008), 0.8))


def mall_v_spray():
    return shape(band(noise(0.45), 1800, 9000), 0.02, 0.18)


def mall_v_sizzle():
    x = band(noise(0.5), 3000, 9000) * (dice.random(int(0.5 * RATE)) > 0.75)
    return shape(x, 0.05, 0.2)


def mall_v_pump():
    return mix(0.5, (0, shape(band(noise(0.25), 200, 1600), 0.05, 0.1), 0.35), (0, sine(slide(130, 190, 0.25), 0.25), 0.3), (0.24, thud(110, 0.06), 0.8), (0.24, click(500, 3000, 0.02), 0.5))


def mall_v_hiss():
    x = band(noise(1.1), 700, 7000) * np.exp(-times(1.1) * 2.5)
    return mix(1.2, (0, shape(x, 0.01, 0.2), 0.6), (0.95, thud(80, 0.1), 0.6))


def mall_v_chair_spin():
    return mix(1.1, (0, band(noise(1.0), 200, 1200) * np.linspace(0.4, 0, int(RATE * 1.0)), 1), *[(i * 0.12 + i * i * 0.006, ring(380, METAL, 0.06), 0.1) for i in range(8)])


def mall_v_hair():
    return shape(band(noise(0.5), 1200, 6000), 0.08, 0.3) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * times(0.5)))


def mall_v_broom():
    return mix(1.4, *[(i * 0.42, shape(band(noise(0.32), 900, 5500), 0.08, 0.18), 0.8) for i in range(3)])


def mall_v_switch():
    return mix(0.2, (0, click(700, 4500, 0.012), 1), (0.02, thud(170, 0.03), 0.6))


def mall_v_brush():
    return shape(band(noise(0.3), 1500, 5000), 0.1, 0.12)


def mall_v_can():
    return mix(0.3, (0, ring(1450, METAL, 0.15), 0.6), (0, click(1200, 6000), 0.5), (0.08, ring(1500, METAL, 0.1), 0.3))


if __name__ == "__main__":
    for name, make in list(globals().items()):
        if name.startswith(("mall_v_", "loop_mall_v_")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            save(name, make())
            print(name)
