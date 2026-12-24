#!/usr/bin/env python3
"""Makes the sounds of the diner's yard on level 57: the night, the playground, the
short-wave radio and the telephone.

  tools/audio/diner_yard.py                      Make whatever is missing
  tools/audio/diner_yard.py diner_yard_beep      Make these again
"""
import sys

from synth import *


def slow(seconds, below=0.5):
    """A wandering level between 0 and 1."""
    x = band(np.concatenate([noise(3), noise(seconds)]), high=below)[int(3 * RATE):][: int(seconds * RATE)]
    return (x - x.min()) / (x.max() - x.min() + 1e-9)


def moving(x, cuts, seconds=0.05):
    """A low filter whose limit moves: `cuts` is an array of hertz as long as x."""
    out, state, step = np.zeros(len(x)), 0.0, int(seconds * RATE)
    for i in range(0, len(x), step):
        a = 1 - np.exp(-2 * np.pi * cuts[i] / RATE)
        out[i:i + step], last = lfilter([a], [1, a - 1], x[i:i + step], zi=[state])
        state = last[0]
    return out


# The satellite. One beep and its rest are 0.6 s, so it can be played over and over.


def beep(bend=0.0):
    t = times(0.3)
    pitch = 1000 + bend + 7 * np.exp(-t * 24) - 5 * t
    x = shape(sine(pitch, 0.3) + 0.05 * sine(pitch * 2, 0.3), 0.007, 0.012)
    return np.concatenate([x, silence(0.6)[: int(0.6 * RATE) - len(x)]])


def diner_yard_beep():
    return beep()


def loop_diner_yard_beep():
    """Ten of them, drifting a few hertz as it goes by. It repeats without a seam."""
    return np.concatenate([beep(9 * np.sin(2 * np.pi * i / 10)) for i in range(10)])


# The night


def cricket(pitch, chirps, gap):
    t = times(0.04)
    one = shape(np.sin(2 * np.pi * pitch * t) * (1 + 0.3 * np.sin(2 * np.pi * 190 * t)), 0.008, 0.018)
    return mix(chirps * gap + 0.1, *[(i * gap, one, 0.6 + 0.4 * i / chirps) for i in range(chirps)])


def loop_diner_yard_night():
    """October crickets, slow with the cold, a tree cricket's trill and a little air."""
    s = 24
    parts = [(0, band(noise(s), 90, 420) * (0.3 + 0.7 * slow(s, 0.25)), 0.10)]
    for pitch, pause, loud in ((3900, 1.35, 0.8), (4150, 1.7, 0.4), (3700, 1.15, 0.22), (4400, 2.1, 0.15)):
        at = dice.uniform(0, 1)
        while at < s - 0.5:
            parts.append((at, cricket(pitch * dice.uniform(0.996, 1.004), 3, 0.062), loud * dice.uniform(0.7, 1)))
            at += pause * dice.uniform(0.9, 1.15) + (4 if dice.random() < 0.06 else 0)
    t = times(s)
    trill = np.sin(2 * np.pi * 2750 * t) * np.maximum(np.sin(2 * np.pi * 38 * t), 0) ** 2 * smooth_gate(s, [(3, 9), (13, 21)])
    parts.append((0, trill, 0.05))
    return seamless(room(mix(s, *parts), 0.7, 0.2, 6000, tail=False), 1.5)


def smooth_gate(seconds, spans, edge=0.6):
    t = times(seconds)
    return sum(np.clip(np.minimum(t - a, b - t) / edge, 0, 1) for a, b in spans)


def loop_diner_yard_inside():
    """Indoors: the cooler's motor through a wall, two lamps, and the crickets shut out."""
    s = 14
    t = times(s)
    motor = sum(np.sin(2 * np.pi * f * t + f) * w for f, w in ((29, 0.35), (58, 0.8), (116, 0.4), (174, 0.16), (232, 0.1))) * (0.85 + 0.15 * slow(s, 0.8))
    lamps = band(np.tanh(3 * np.sin(2 * np.pi * 120 * t)), 300, 2400) * 0.06
    return seamless(motor + lamps + band(noise(s), 60, 500) * 0.5, 1.5)


def loop_diner_yard_neon():
    """A transformer behind a sign, holding its note."""
    s = 9
    t = times(s)
    x = np.tanh(2.2 * np.sin(2 * np.pi * 120 * t)) + 0.25 * np.sin(2 * np.pi * 360 * t) + 0.12 * np.sin(2 * np.pi * 600 * t + 1)
    spit = mix(s, *[(dice.uniform(1.2, 8), decay(band(noise(0.04), 2000, 9000), 0.012), dice.uniform(0.1, 0.35)) for _ in range(6)])
    return seamless(band(x, 100, 3000) + spit)


def diner_yard_train():
    """A freight a few miles off: the horn for the crossing, long, long, short, long."""
    s = 46
    t = times(s)
    near = np.exp(-((t - 25) / 9.5) ** 2)
    roll = moving(noise(s), 90 + 500 * near) * near * 4 + band(noise(s), 30, 90) * near * 1.6
    parts = [(0, roll, 0.8)]
    at = 11.0
    while at < 39: # Wheels over a joint, in pairs of pairs.
        loud = np.exp(-((at - 25) / 8) ** 2) * 0.35
        for i, gap in enumerate((0, 0.13, 0.42, 0.55)):
            parts.append((at + gap, decay(band(noise(0.12), 90, 900), 0.05), loud * (1 if i % 2 == 0 else 0.7)))
        at += 1.02
    horn = silence(s)
    for start, long in ((5.0, 2.3), (8.2, 2.2), (11.3, 0.8), (13.0, 3.6)):
        n = times(long)
        bend = 1 - 0.018 * np.exp(-n * 9)
        chord = sum(np.tanh(1.6 * sine(f * bend, long)) for f in (311.1, 370.0, 440.0, 554.4))
        horn = horn + mix(s, (start, shape(chord, 0.12, 0.35), 0.16))
    return shape(room(mix(s, *parts) + band(horn, 250, 1300), 2.6, 0.7, 1400, tail=False), 2, 5)


def bark(pitch):
    n = 0.2
    f = np.concatenate([slide(pitch * 0.8, pitch * 1.35, 0.05), slide(pitch * 1.35, pitch * 0.7, 0.16)])[: int(n * RATE)]
    x = sum(sine(f * k, n) / k ** 0.8 for k in range(1, 9)) + band(noise(n), 500, 2500) * 0.8
    return shape(band(x, 300, 2400), 0.012, 0.09)


def diner_yard_dog():
    """Somebody's dog, two farms over, with an answer that is only the echo."""
    parts = [(at, bark(p), loud) for at, p, loud in ((0.1, 330, 1), (0.62, 345, 0.9), (1.9, 325, 0.8), (3.2, 340, 0.9), (3.65, 350, 0.7))]
    return room(mix(5, *parts), 2.2, 0.8, 1500)


def diner_yard_highway():
    """One car on the highway, a long way past the fence."""
    s = 16
    t = times(s)
    swell = np.exp(-((t - 8) / 3.2) ** 2)
    pitch = 88 - 7 * np.tanh((t - 8.2) / 1.8)
    x = band(noise(s), 250, 1700) * swell * 0.8 + sum(sine(pitch * k, s) / k for k in (1, 2, 3)) * swell ** 1.5 * 0.08
    return shape(room(x, 1.8, 0.4, 1500, tail=False), 2, 3)


def diner_yard_moth():
    parts = []
    at = 0.0
    while at < 0.5:
        parts.append((at, decay(band(noise(0.03), 900, 5500), 0.007), dice.uniform(0.3, 1)))
        at += dice.uniform(0.022, 0.05)
    parts.append((0.3, ring(2900, GLASS, 0.15), 0.12))
    return mix(0.75, *parts)


def loop_diner_yard_lot():
    """People on the lot, all looking up. Nobody says anything you could write down."""
    s = 22
    out = silence(s)
    for voice in range(22):
        high = dice.random() < 0.55
        base = dice.uniform(170, 260) if high else dice.uniform(85, 140)
        at = dice.uniform(0, 3)
        while at < s - 3:
            long = dice.uniform(0.7, 2.2)
            n = int(long * RATE)
            pitch = base * (1 + 0.16 * (slow(long, 3) - 0.5)) * np.linspace(1.05, 0.92, n)
            buzz = sum(sine(pitch * k, long) / k for k in range(1, 14))
            beats = np.clip(np.sin(2 * np.pi * dice.uniform(3.4, 4.6) * times(long) + dice.uniform(0, 6)) + 0.45, 0, 1)
            vowel = band(buzz, *[(320, 620), (480, 900), (650, 1250), (280, 2200)][dice.integers(4)])
            out += mix(s, (at, shape(vowel * beats, 0.08, 0.2), dice.uniform(0.2, 1)))
            at += long + dice.uniform(0.8, 4)
    ooh = sum(shape(band(sum(sine(f * k * (1 + 0.01 * np.sin(2 * np.pi * 4 * times(3.2) + f)), 3.2) / k ** 1.3 for k in range(1, 7)), 250, 900), 1.1, 1.6) for f in (131, 147, 165, 196, 220, 247, 262))
    out += mix(s, (6.5, ooh, 0.22), (15.5, ooh, 0.16))
    return seamless(room(out, 1.8, 0.8, 1700, tail=False), 2)


# The playground


def creak(low, high, seconds, rough=1.0):
    pitch = slide(low, high, seconds) * (1 + 0.02 * rough * (slow(seconds, 14) - 0.5))
    x = sum(sine(pitch * k, seconds) / k for k in (1, 2, 3.02, 4.1, 6))
    grit = np.abs(np.sin(np.cumsum(pitch / 9) / RATE * np.pi))
    return shape(band(x * grit, 350, 6000), 0.05, 0.1)


def diner_yard_swing():
    return room(mix(0.9, (0, creak(690, 820, 0.4), 0.5), (0.38, creak(540, 480, 0.22), 0.25), (0.1, ring(1900, METAL, 0.3), 0.06)), 0.5, 0.15)


def diner_yard_seesaw():
    return room(mix(0.8, (0, creak(300, 380, 0.42), 0.4), (0.42, ring(120, WOOD, 0.3), 1), (0.42, decay(band(noise(0.15), 80, 600), 0.07), 0.9)), 0.4, 0.15)


def loop_diner_yard_round():
    """The merry-go-round's bearing: a rumble, and one dry ball that comes by."""
    s = 8
    rumble = band(noise(s), 60, 300) * (0.7 + 0.3 * np.sin(2 * np.pi * 2 * times(s)))
    parts = [(0, rumble, 1.0)] + [(i * 0.5, creak(880, 940, 0.16), 0.10 if i % 2 == 0 else 0.05) for i in range(16)]
    return seamless(mix(s, *parts))


def diner_yard_slide():
    n = 1.5
    x = moving(noise(n), slide(600, 3000, n)) * np.concatenate([np.linspace(0, 1, int(0.5 * n * RATE)), np.ones(int(n * RATE) - int(0.5 * n * RATE))])
    booms = [(at, ring(f, [(1, 1, 0.3), (2.3, 0.4, 0.2)], 0.4), 0.35) for at, f in ((0.1, 92), (0.7, 104), (1.3, 80))]
    return shape(mix(1.9, (0, x, 0.8), *booms, (1.5, decay(band(noise(0.25), 200, 2200), 0.12), 0.8)), 0.03, 0.1)


def loop_diner_yard_rocket():
    """The rocket's motor and its music box, which has one tune: up a scale and never down."""
    tune = [(i * 0.5, n, 0.5, 0.8) for i, n in enumerate((72, 76, 79, 84, 74, 77, 81, 86, 76, 79, 83, 88, 77, 81, 84, 89))] + [(i, n, 0.9, 0.5) for i, n in enumerate((48, 55, 50, 57, 52, 59, 53, 60))]
    x = play(vibes, tune, 104, 8)
    t = np.arange(len(x)) / RATE
    whole = 8 * 60 / 104
    motor = sum(np.sin(2 * np.pi * round(f * whole) / whole * t) * w for f, w in ((60, 1), (120, 0.5), (180, 0.3), (31, 0.6)))
    return x / np.max(np.abs(x)) * 0.8 + motor * 0.10


def diner_yard_coin():
    return mix(0.9, (0, ring(3100, METAL, 0.2), 0.5), (0.16, ring(2700, METAL, 0.2), 0.4), (0.3, ring(1500, BELL, 0.5), 0.7), (0.52, ring(150, WOOD, 0.2), 0.5))


def diner_yard_sand():
    x = band(noise(0.7), 1200, 7000) * (0.3 + 0.7 * slow(0.7, 12))
    return shape(x, 0.05, 0.3)


# The radio


def loop_diner_yard_static():
    """Short wave between stations: hiss that breathes, and lightning in another country."""
    s = 17
    x = band(noise(s), 300, 4200) * (0.35 + 0.65 * slow(s, 0.7))
    parts = [(0, x, 0.7)] + [(dice.uniform(0, 16), decay(band(noise(0.2), 200, 5000), dice.uniform(0.01, 0.1)), dice.uniform(0.3, 1)) for _ in range(38)]
    return seamless(mix(s, *parts))


def loop_diner_yard_whistle():
    """A carrier's whistle at 1000 Hz. The radio bends it with the dial."""
    t = times(4)
    return np.sin(2 * np.pi * 1000 * t) + 0.03 * np.sin(2 * np.pi * 2000 * t)


def loop_diner_yard_time():
    """A time station's tick for each second, over a tone that comes and goes."""
    s = 20
    t = times(s)
    x = 0.28 * np.sin(2 * np.pi * 440 * t) * smooth_gate(s, [(1, 10)], 0.02)
    ticks = [(i, shape(np.sin(2 * np.pi * 1000 * times(0.005)), 0.0004, 0.0004), 1.0) for i in range(s) if i != 19]
    low = 0.03 * np.sin(2 * np.pi * 120 * t)
    return x + low + mix(s, *ticks)


def morse(words, unit, pitch):
    code = {"C": "-.-.", "Q": "--.-", "D": "-..", "E": ".", "W": ".--", "8": "---..", "N": "-.", "O": "---", "L": ".-..", "K": "-.-", "U": "..-", "P": ".--.", "R": ".-.", "Y": "-.--", "B": "-...", "T": "-", "S": "...", "I": "..", "A": ".-", "H": "....", "V": "...-", "M": "--", "9": "----."}
    parts, at = [], 0.4
    for word in words.split():
        for letter in word:
            for mark in code[letter]:
                long = unit * (3 if mark == "-" else 1)
                parts.append((at, shape(np.sin(2 * np.pi * pitch * times(long)), 0.005, 0.006), 1))
                at += long + unit
            at += unit * 2
        at += unit * 4
    return mix(at + 1.5, *parts)


def loop_diner_yard_morse():
    """A ham in the next state, asking everybody the same thing: LOOK UP."""
    return morse("CQ CQ DE W8OVN LOOK UP LOOK UP K", 0.075, 680)


def loop_diner_yard_band():
    """A dance band across an ocean. The tune is our own."""
    tempo, beats = 96, 32
    chords = [(60, 64, 67, 69), (57, 60, 64, 67), (62, 65, 69, 72), (55, 59, 62, 65)] * 2
    tune = [(0, 76, 1.5, .8), (1.5, 74, .5, .6), (2, 72, 2, .8), (4, 69, 1.5, .7), (5.5, 72, .5, .6), (6, 76, 2, .8), (8, 77, 1.5, .8), (9.5, 76, .5, .6), (10, 74, 1, .7), (11, 69, 1, .7), (12, 71, 3.5, .8),
            (16, 76, 1.5, .8), (17.5, 74, .5, .6), (18, 72, 2, .8), (20, 81, 1.5, .8), (21.5, 79, .5, .6), (22, 76, 2, .7), (24, 74, 1.5, .8), (25.5, 77, .5, .7), (26, 74, 1, .7), (27, 71, 1, .7), (28, 72, 3.5, .9)]
    comp = [(bar * 4 + beat, n, 0.4, 0.35) for bar, chord in enumerate(chords) for beat in (1, 3) for n in chord]
    low = [(bar * 4 + beat, chord[0] - 24 + (7 if beat == 2 else 0), 1.2, 0.9) for bar, chord in enumerate(chords) for beat in (0, 2)]
    pad = [(bar * 4, n, 4, 0.22) for bar, chord in enumerate(chords) for n in chord]
    x = play(clarinet, tune, tempo, beats, 0.12) * 0.8 + play(piano, comp, tempo, beats) * 0.5 + play(bass, low, tempo, beats) * 0.5 + play(strings, pad, tempo, beats) * 0.35
    x += play(lambda n, s, l: brush(0.09, l), [(i, 0, 0.1, 0.12 if i % 2 else 0.05) for i in range(beats)], tempo, beats)
    return echo_loop(band(x, 220, 3400), 1.0, 0.25, 2600)


def diner_yard_knob():
    return mix(0.12, (0, decay(band(noise(0.05), 900, 5000), 0.01), 0.8), (0, ring(620, WOOD, 0.1), 0.5))


# The telephone


def diner_yard_bell():
    """A bell telephone, one long ring of two gongs."""
    n = 2.1
    out = silence(n + 1.2)
    for i in range(int(1.9 * 22)):
        out += mix(n + 1.2, (i / 22, ring((1180, 1490)[i % 2], [(1, 1, 0.7), (2.7, 0.5, 0.35), (5.2, 0.25, 0.12)], 0.9), dice.uniform(0.8, 1)))
    return out


def diner_yard_dial():
    """The finger wheel running home: ten clicks a second. It is cut to the number dialed."""
    n = 1.3
    parts = [(0, band(noise(n), 400, 1800) * 0.05, 1)] + [(0.05 + i * 0.1, decay(band(noise(0.03), 700, 5000), 0.008), 1) for i in range(12)]
    return mix(n, *parts)


def diner_yard_hook():
    return mix(0.4, (0, ring(310, WOOD, 0.2), 0.9), (0.02, ring(1700, METAL, 0.3), 0.2), (0.05, decay(band(noise(0.05), 300, 3000), 0.02), 0.6))


# The office and the store room


def diner_yard_breaker():
    return mix(0.5, (0, ring(140, WOOD, 0.3), 1), (0, ring(900, METAL, 0.2), 0.25), (0.015, decay(band(noise(0.06), 300, 5000), 0.015), 1))


def diner_yard_stars_out():
    """A long relay letting go, one bank after another."""
    parts = [(i * 0.16, diner_yard_breaker(), 1 - i * 0.13) for i in range(6)]
    hum = sum(sine(slide(120 * k, 70 * k, 2.4), 2.4) / k for k in (1, 2, 3)) * np.linspace(1, 0, int(2.4 * RATE)) ** 1.5
    return room(mix(2.8, *parts, (0, hum, 0.18)), 1.2, 0.3)


def diner_yard_pencil():
    x = band(noise(0.9), 1800, 7000) * np.abs(np.sin(2 * np.pi * 3.6 * times(0.9))) * (0.5 + 0.5 * slow(0.9, 9))
    return shape(x, 0.02, 0.1)


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("diner_yard_", "loop_diner_yard_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.6)
            print("made", name)


if __name__ == "__main__":
    main()
