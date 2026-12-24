#!/usr/bin/env python3
"""Makes the sounds of the Lapwing Athletic Club's training floor, cardio floor and track.

  tools/audio/gym_training.py                       Make whatever is missing
  tools/audio/gym_training.py gym_training_plate    Make these again
"""
import sys

from synth import *


def _thump(low=80, seconds=0.2, bright=600):
    return mix(seconds + 0.05, (0, decay(band(noise(seconds), 50, bright), seconds * 0.6), 0.8), (0, decay(sine(slide(low * 1.7, low, seconds), seconds), seconds), 1))


def _tick(low=1200, high=6000, fade=0.012):
    return decay(band(noise(0.06), low, high), fade, 0.0005)


IRON = [(1, 1, 0.5), (1.41, 0.8, 0.42), (2.23, 0.6, 0.3), (2.92, 0.5, 0.2), (4.1, 0.35, 0.12), (5.7, 0.25, 0.07)]


def gym_training_plate():
    """An iron plate slides onto the sleeve and meets the one before."""
    slide_on = shape(band(noise(0.18), 1200, 5000), 0.03, 0.08)
    return room(mix(0.9, (0, slide_on, 0.18), (0.16, ring(610, IRON, 0.7), 0.7), (0.16, _thump(120, 0.09, 1500), 0.9), (0.2, ring(730, IRON, 0.5), 0.25)), 0.5, 0.18)


def gym_training_bar():
    """The bar drops back into its hooks: one end, then the other."""
    return room(mix(1.1, (0, ring(480, IRON, 0.8), 0.6), (0, _thump(95, 0.12, 1300), 1), (0.055, ring(520, IRON, 0.7), 0.5), (0.055, _thump(100, 0.1, 1300), 0.7), (0.16, ring(900, IRON, 0.3), 0.12)), 0.6, 0.2)


def gym_training_stack():
    return room(mix(0.5, (0, ring(820, METAL, 0.35), 0.35), (0, _thump(140, 0.08, 2200), 1)), 0.4, 0.15)


def gym_training_pin():
    return mix(0.2, (0, _tick(2000, 9000), 0.6), (0.06, ring(2100, METAL, 0.12), 0.5), (0.06, _tick(900, 4000, 0.02), 1))


def gym_training_thud():
    """A heavy leather ball on rubber."""
    return room(_thump(62, 0.26, 420), 0.5, 0.2, 1500)


def gym_training_catch():
    return mix(0.25, (0, decay(band(noise(0.15), 300, 2600), 0.06), 1), (0, _thump(130, 0.12, 700), 0.8))


def gym_training_spray():
    return shape(band(noise(0.4), 2800, 12000) * slide(1, 0.6, 0.4), 0.012, 0.12)


def gym_training_wipe():
    rub = band(noise(0.55), 700, 4200) * np.abs(sine(4.2, 0.55)) ** 0.6
    return mix(0.6, (0, shape(rub, 0.04, 0.1), 0.7), (0.24, shape(sine(slide(900, 1250, 0.14) + 30 * sine(70, 0.14), 0.14), 0.03, 0.06), 0.06))


def gym_training_bell():
    """The interval bell: one clean stroke."""
    return room(mix(2.6, (0, ring(1320, BELL, 2.4), 1), (0, _tick(1500, 7000), 0.6)), 1.0, 0.25)


def gym_training_chalk():
    clap = decay(band(noise(0.12), 500, 3500), 0.035)
    puff = shape(band(noise(0.5), 300, 2000), 0.03, 0.35)
    return mix(0.9, (0, clap, 1), (0.02, puff, 0.12), (0.32, clap, 0.7), (0.34, puff, 0.1))


def gym_training_beam():
    return mix(0.2, (0, ring(1500, METAL, 0.16), 0.35), (0, _tick(1500, 6000), 1))


def gym_training_tick():
    return mix(0.12, (0, _tick(2500, 9000, 0.006), 1), (0.004, ring(3400, METAL, 0.06), 0.2))


def gym_training_stroke():
    """A pull on the rowing machine: chain, then the wheel takes the air."""
    chain = band(noise(0.7), 1500, 6000) * (0.5 + 0.5 * np.sign(sine(slide(26, 48, 0.7), 0.7))) * np.linspace(1, 0.6, int(0.7 * RATE))
    air = shape(band(noise(1.3), 180, 1300) * np.sin(np.linspace(0, np.pi, int(1.3 * RATE))) ** 0.8, 0.15, 0.5)
    return mix(1.4, (0, shape(chain, 0.02, 0.15), 0.22), (0.05, air, 1))


def gym_training_slide():
    """The seat rolls back down its rail."""
    return shape(band(noise(0.7), 250, 1600) * (0.7 + 0.3 * sine(38, 0.7)), 0.08, 0.2)


def gym_training_step():
    """One tread of the climber sinks on its piston."""
    hiss = shape(band(noise(0.32), 1500, 6500), 0.05, 0.18)
    return mix(0.4, (0, _thump(105, 0.1, 700), 0.9), (0.04, hiss, 0.14))


def gym_training_buzz():
    """The lap clock's buzzer."""
    x = np.sign(sine(392, 0.42)) * 0.5 + np.sign(sine(394.5, 0.42)) * 0.5
    return room(shape(band(x, 200, 3200), 0.006, 0.05), 0.8, 0.25)


def gym_training_split():
    return shape(ring(1180, GLASS, 0.5), 0.002, 0.2)


def gym_training_breath():
    """Out, with effort."""
    x = band(noise(0.55), 500, 2600) * np.sin(np.linspace(0, np.pi, int(0.55 * RATE))) ** 1.4
    return shape(x + 0.4 * band(x, 900, 1400), 0.05, 0.2)


def gym_training_flip():
    """A folding seat."""
    return mix(0.3, (0, shape(band(noise(0.12), 900, 3000), 0.03, 0.05), 0.25), (0.11, _thump(150, 0.09, 1400), 1))


def gym_training_lever():
    return mix(0.2, (0, _tick(500, 3800, 0.02), 1), (0.03, ring(300, WOOD, 0.15), 0.6))


def gym_training_card():
    return mix(0.15, (0, _tick(1500, 6000, 0.02), 1), (0.03, _tick(700, 3000, 0.03), 0.6))


# Loops

def loop_gym_training_belt():
    """A treadmill's motor, its belt and the seam coming round."""
    n = 5.0
    hum = sum(sine(60 * k, n) / k ** 1.3 for k in (1, 2, 3, 4, 6)) * 0.3
    rub = band(noise(n), 200, 1500) * (0.6 + 0.2 * sine(3.0, n))
    seam = mix(n, *[(i * 0.5, _thump(90, 0.06, 900), 0.35) for i in range(10)])
    return seamless(hum + rub * 0.6 + seam, 1.0)


def loop_gym_training_fan():
    """The bicycle's wheel is a fan. This is most of the wind indoors."""
    n = 5.0
    air = band(noise(n), 150, 1100) * (0.75 + 0.25 * sine(8.0, n))
    chain = band(noise(n), 2500, 7000) * (sine(16.0, n) > 0.75) * 0.12
    return seamless(air + chain, 1.0)


def loop_gym_training_shaker():
    """The belt machine, which has never helped anybody."""
    n = 3.0
    x = band(noise(n), 60, 700) * np.abs(sine(12.0, n)) + 0.5 * sine(48, n) * np.abs(sine(12, n)) + 0.25 * np.sign(sine(120, n)) * 0.4
    return seamless(band(x, 50, 1800), 0.5)


def _clavinet(note, seconds, loud):
    x = pluck(note, seconds, loud)
    return shape(band(np.tanh(x * 2.5), 300, 4500), 0.001, 0.05)


def _brass(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.08)
    fall = 1 + 0.004 * sine(5.5, len(t) / RATE + 0.01)[: len(t)] * np.minimum(t / 0.3, 1)
    phase = 2 * np.pi * np.cumsum(f * fall) / RATE
    bright = np.minimum(t / 0.05, 1)
    x = sum(np.sin(phase * k) * bright ** (k * 0.4) / k ** 0.9 for k in range(1, 9))
    return shape(band(x, high=4200) * loud * 0.28, 0.018, 0.06)


def loop_gym_training_radio():
    """Lap of Honor: an upbeat tune for flutes that are not there. Original, for Skyrise."""
    tempo, bars = 116, 32
    beats = bars * 4
    # Two eight-bar strains, played A A B A. Chord: (bass, notes)
    A = [(41, (57, 60, 64, 67)), (41, (57, 60, 64, 67)), (46, (58, 62, 65, 69)), (46, (58, 62, 65, 69)),
         (43, (58, 62, 65, 69)), (48, (58, 62, 64, 69)), (41, (57, 60, 64, 67)), (48, (58, 62, 64, 67))]
    B = [(46, (58, 62, 65, 69)), (48, (58, 62, 64, 69)), (45, (55, 60, 64, 67)), (50, (57, 60, 66, 69)),
         (43, (58, 62, 65, 69)), (48, (58, 62, 64, 67)), (41, (57, 60, 63, 67)), (48, (58, 62, 64, 68))]
    chords = A + A + B + A
    keys, low, clav, air = [], [], [], []
    for i, (root, notes) in enumerate(chords):
        at = i * 4
        for beat, long in ((0, 0.9), (1.5, 0.4), (2.5, 0.9)):
            keys += [(at + beat, n, long, 0.42) for n in notes]
        low += [(at, root, 0.7, 0.9), (at + 0.75, root, 0.2, 0.5), (at + 1.5, root + 12, 0.3, 0.7), (at + 2, root, 0.4, 0.8), (at + 2.75, root + 7, 0.2, 0.6), (at + 3.5, root + 10 if root != 41 else root + 12, 0.35, 0.7)]
        clav += [(at + b, notes[1 + j % 3] + 12, 0.18, 0.5) for j, b in enumerate((0.25, 0.75, 1.0, 1.75, 2.25, 3.0, 3.25, 3.75))]
        if 16 <= i < 24 or i % 8 >= 6:
            air += [(at, n + 12, 3.8, 0.5) for n in notes[1:]]
    hook = [(0, 72, .5), (.5, 74, .5), (1, 76, 1), (2.5, 72, .5), (3, 69, 1), (4.5, 67, .5), (5, 69, .5), (5.5, 72, 1.5),
            (8, 74, .5), (8.5, 76, .5), (9, 77, 1), (10.5, 74, .5), (11, 70, 1), (12.5, 69, .5), (13, 70, .5), (13.5, 74, 1.5),
            (16, 77, .75), (17, 76, .75), (18, 74, 1), (19.5, 72, .5), (20, 74, .75), (21, 72, .75), (22, 70, 1), (23.5, 67, .5),
            (24, 69, 1), (25.5, 72, .5), (26, 77, 1.8), (29, 72, .5), (29.5, 74, .5), (30, 76, .5), (30.5, 77, .5), (31, 79, .8)]
    turn = [(0, 81, 1.5), (2, 79, .5), (2.5, 77, 1.2), (4, 76, 1.5), (6, 74, .5), (6.5, 72, 1.2), (8, 79, 1.5), (10, 77, .5), (10.5, 76, 1.2),
            (12, 74, .5), (12.5, 76, .5), (13, 78, .5), (14, 81, 1.6), (16, 82, 1), (17.5, 81, .5), (18, 79, 1.5), (20, 77, 1), (21.5, 76, .5), (22, 74, 1.5),
            (24, 75, 1), (25.5, 77, .5), (26, 79, 1.5), (28, 76, .5), (28.5, 77, .5), (29, 79, .5), (30, 80, 1.6)]
    vibe = [(b, n, l, .6) for s in (0, 32) for b0, n, l in hook for b in (b0 + s,)] + [(96 + b, n, l, .6) for b, n, l in hook]
    horn = [(32 + b, n - 12, l * .8, .5) for b, n, l in hook if b >= 16] + [(64 + b, n - 12, l * .85, .75) for b, n, l in turn] + [(96 + b, n - 12, l * .8, .6) for b, n, l in hook]
    drums = silence(beats * 60 / tempo + 0.01)
    beat = 60 / tempo
    hat, open_hat = brush(0.035, 0.5), brush(0.16, 0.4)
    parts = []
    for i in range(beats):
        parts += [(i * beat, kick(0.8), 0.85), ((i + 0.5) * beat, open_hat, 0.55), (i * beat, hat, 0.35), ((i + 0.25) * beat, hat, 0.22), ((i + 0.75) * beat, hat, 0.28)]
        if i % 2:
            parts.append((i * beat, snare(0.55), 0.8))
        if i % 32 >= 30:
            parts += [((i + q) * beat, snare(0.4), 0.5) for q in (0.25, 0.5, 0.75)]
    drums = mix(len(drums) / RATE, *parts)
    total = play(electric_piano, keys, tempo, beats)
    n = len(total)
    total = total * 0.55 + play(bass, low, tempo, beats)[:n] * 0.75 + play(_clavinet, clav, tempo, beats)[:n] * 0.3
    total += play(strings, air, tempo, beats)[:n] * 0.22 + play(vibes, vibe, tempo, beats)[:n] * 0.5 + play(_brass, horn, tempo, beats)[:n] * 0.6
    total += drums[:n] * 0.6
    # A small speaker in a plastic box.
    return band(np.tanh(echo_loop(total, 0.6, 0.12) * 0.9), 220, 5200)


if __name__ == "__main__":
    made = {k: v for k, v in globals().items() if k.startswith(("gym_training_", "loop_gym_training_"))}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.8 if "loop" not in name else 0.6, 3 if "radio" in name else 2)
        print(name)
