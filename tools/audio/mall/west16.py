"""Makes the music and sounds of the west side of level 16: records, electronics, photos.
Run it to make them again, or name some: west16.py loop_mall_rec_toll. All tunes are our own."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


# --- Instruments. Each takes a MIDI note, seconds and loudness. ---

def saws(f, t, spread=0.006, count=3):
    return sum(2 * ((f * (1 + spread * (i - (count - 1) / 2)) * t + i * 0.37) % 1) - 1 for i in range(count)) / count


def pad(note, seconds, loud):
    t = times(seconds + 0.5)
    return shape(band(saws(hertz(note), t, 0.008, 5), 120, 1900) * loud * 0.5, min(0.3, seconds / 3), 0.5)


def brass(note, seconds, loud):
    t = times(seconds + 0.12)
    x = saws(hertz(note), t, 0.007, 4)
    bright = band(x, None, 4200)
    dull = band(x, None, 1100)
    e = np.exp(-t * 5)
    return shape(bright * e + dull * (1 - e) * 0.9, 0.012, 0.1) * loud * 0.55


def synth_bass(note, seconds, loud):
    t = times(seconds + 0.04)
    f = hertz(note)
    x = saws(f, t, 0.004, 2) * 0.7 + np.sin(2 * np.pi * f * t) * 0.6
    e = np.exp(-t * 11)
    return shape(band(x, None, 1500) * e + band(x, None, 380) * (1 - e), 0.004, 0.03) * loud


def slap(note, seconds, loud):
    t = times(seconds + 0.05)
    f = hertz(note)
    x = np.sin(2 * np.pi * f * t + 2.6 * np.exp(-t * 16) * np.sin(2 * np.pi * f * 2 * t))
    x[:300] += noise(0.01)[:300] * 0.3
    return shape(x * np.exp(-t * 3) * loud, 0.002, 0.04)


def bell(note, seconds, loud):
    t = times(seconds + 1.0)
    f = hertz(note)
    return shape(np.sin(2 * np.pi * f * t + 2.2 * np.exp(-t * 3) * np.sin(2 * np.pi * f * 3.5 * t)) * np.exp(-t * 2.6) * loud * 0.6, 0.002, 0.4)


def lead(note, seconds, loud):
    t = times(seconds + 0.08)
    f = hertz(note)
    wobble = 0.35 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(t / 0.3, 1)
    x = np.sign(np.sin(2 * np.pi * f * t + wobble)) * 0.4 + saws(f, t, 0.004, 2) * 0.4
    return shape(band(x, 200, 3200) * loud * 0.6, 0.012, 0.08)


def guitar(note, seconds, loud):
    """A distorted fifth and octave."""
    t = times(seconds + 0.08)
    f = hertz(note)
    x = sum(saws(f * r, t, 0.003, 2) for r in (1, 1.4983, 2.0))
    x = np.tanh(band(x, 90, 4500) * 3.2)
    return shape(band(x, 110, 3600) * np.exp(-t * 0.8) * loud * 0.42, 0.003, 0.06)


def solo_guitar(note, seconds, loud):
    t = times(seconds + 0.1)
    f = hertz(note) * (1 + 0.006 * np.sin(2 * np.pi * 5.8 * t) * np.minimum(t / 0.25, 1)) * (1 - 0.03 * np.exp(-t * 26))
    x = np.tanh(2 * ((np.cumsum(f) / RATE) % 1) * 3 - 3)
    return shape(band(x, 300, 3000) * loud * 0.42, 0.006, 0.09)


def clean(note, seconds, loud):
    """A bright chorused guitar."""
    a, b = pluck(note, seconds, loud), pluck(note + 0.09, seconds, loud)
    n = min(len(a), len(b))
    return band(a[:n] + b[:n], 200, 7000) * 0.8


def skank(note, seconds, loud):
    return band(pluck(note, 0.09, loud), 400, 5000) * 1.4


def air(note, seconds, loud):
    t = times(seconds + 1.4)
    f = hertz(note)
    x = sum(np.sin(2 * np.pi * f * k * t + k) / k ** 2 * (1 + 0.3 * np.sin(2 * np.pi * (0.13 * k) * t + k)) for k in (1, 2, 3)) + band(noise(seconds + 1.4), f * 0.96, f * 1.04)[:len(t)] * 0.6
    return shape(x * loud * 0.5, min(1.2, seconds / 2), 1.3)


def tubes(note, seconds, loud):
    """A wooden marimba."""
    return ring(hertz(note), [(1, 1, .5), (3.93, .4, .12), (9.2, .12, .04)], 0.7) * loud


# --- Drums, as short strips. ---

BOOM = lambda l=1: decay(np.sin(2 * np.pi * np.cumsum(42 + 90 * np.exp(-times(0.6) * 30)) / RATE), 0.55) * l
THUD = lambda l=1: decay(np.sin(2 * np.pi * np.cumsum(50 + 150 * np.exp(-times(0.25) * 38)) / RATE), 0.2) * l
HAT = lambda l=.25: decay(band(noise(0.06), 7000, None), 0.035) * l
OPEN = lambda l=.25: decay(band(noise(0.3), 6500, None), 0.22) * l
RIM = lambda l=.5: ring(1700, [(1, 1, .03), (1.6, .6, .02)], 0.06) * l
COWBELL = lambda l=.3: decay(band(np.sign(sine(540, 0.25)) + np.sign(sine(800, 0.25)), 400, 4000), 0.16) * l * 0.5
SHAKE = lambda l=.15: shape(band(noise(0.07), 5000, 11000), 0.03, 0.03) * l


def clap(l=.6):
    x = silence(0.25)
    for at in (0, 0.012, 0.024):
        x += mix(0.25, (at, decay(band(noise(0.2), 900, 5000), 0.03 if at < 0.02 else 0.13), 1))
    return x * l


def big_snare(l=.8):
    x = decay(band(noise(0.32), 700, 8000), 0.6) + decay(sine(180, 0.32), 0.1)
    return shape(room(x, 0.3, 0.8, tail=False), 0.001, 0.03) * l * 0.6


def tom(pitch, l=.7):
    return decay(np.sin(2 * np.pi * np.cumsum(pitch * (1 + 0.8 * np.exp(-times(0.35) * 24))) / RATE), 0.3) * l


def drums(tempo, beats, parts):
    """parts: [(sound, loudness, [beats...]), ...]. Every hit is made anew only once."""
    out = np.zeros(int(beats * 60 / tempo * RATE) * 2)
    for make, loud, places in parts:
        hit = make(loud)
        for at in places:
            i = int(at * 60 / tempo * RATE)
            out[i:i + len(hit)] += hit[:len(out) - i]
    half = len(out) // 2
    return out[:half] + out[half:]


def every(step, beats, start=0.0, skip=()):
    return [start + i * step for i in range(int((beats - start) / step + 1e-6)) if round((start + i * step) % 4, 3) not in skip]


def bars(pattern, beats, length=4):
    return [b + p for b in range(0, beats, length) for p in pattern]


def chords(list_, each, loud, length=None):
    return [(i * each, n, length or each, loud) for i, c in enumerate(list_) for n in c]


def song(tempo, beats, parts, echo=0.9, wet=0.18):
    out = 0
    for part in parts:
        x = part[1] if isinstance(part[1], np.ndarray) else play(part[0], part[1], tempo, beats, part[3] if len(part) > 3 else 0.0)
        out = out + x * part[2]
    return echo_loop(np.tanh(out / (np.max(np.abs(out)) + 1e-9) * 1.7), echo, wet)


D = None

# --- The records. About 20 seconds each. ---

def loop_mall_rec_toll():
    # Night drive in A minor.
    prog = [(57, 60, 64), (53, 57, 60), (48, 52, 55), (55, 59, 62)] * 2
    root = [33, 29, 36, 31] * 2
    arp = [(b * 4 + i * 0.5, prog[b][[0, 1, 2, 1][i % 4]] + (24 if i % 8 > 3 else 12), 0.4, .5) for b in range(8) for i in range(8)]
    low = [(b * 4 + i * 0.5, root[b] + (12 if i % 2 else 0), 0.42, .8) for b in range(8) for i in range(8)]
    tune = [(16, 76, 1.5, .8), (17.5, 74, .5, .7), (18, 72, 2, .8), (20, 69, 1.5, .7), (21.5, 72, .5, .7), (22, 77, 2, .8), (24, 76, 3, .8), (27, 79, 1, .7), (28, 74, 3, .8), (31, 71, 1, .6)]
    return song(98, 32, [(pad, chords(prog, 4, .4), .8), (bell, arp, .5), (synth_bass, low, .8), (lead, tune, .5),
                (D, drums(98, 32, [(THUD, 1, every(1, 32)), (big_snare, .8, bars([1, 3], 32)), (HAT, .3, every(.5, 32, .25)), (tom, 0, []),]), .9)])

def loop_mall_rec_door():
    # An electro cipher in D.
    low = [(b * 4 + p, n + (0 if b % 4 < 2 else (-2 if b % 4 == 2 else 3)), .3, .9) for b in range(8) for p, n in ((0, 38), (.75, 38), (1.5, 50), (2, 38), (2.75, 41), (3.25, 43))]
    stab = [(b * 4 + p, n, .2, .8) for b in range(0, 8, 2) for p in (1.5, 3.5) for n in (62, 65, 69)]
    whistle = [(16 + b * 8 + p, n, .24, .7) for b in range(2) for p, n in ((0, 86), (.5, 84), (1, 81), (1.5, 84), (2.25, 86), (3, 89), (4, 86), (4.5, 81), (5, 79), (6, 81))]
    return song(112, 32, [(synth_bass, low, .9), (brass, stab, .7), (lead, whistle, .35),
                (D, drums(112, 32, [(BOOM, 1.1, bars([0, .75, 2.5], 32)), (clap, .8, bars([1, 3], 32)), (HAT, .3, every(.25, 32, 0, (1, 3))), (COWBELL, .4, bars([.5, 1.5, 1.75, 2.5, 3.25], 32)), (OPEN, .2, bars([3.5], 32))]), 1)], 0.6, 0.12)

def loop_mall_rec_aunt():
    # A power ballad in E flat that never quite reaches its chorus.
    prog = [(63, 67, 70), (62, 67, 70), (60, 63, 68), (58, 62, 65)] * 2
    root = [39, 38, 44, 46] * 2
    keys = [(b * 4 + i, prog[b][i % 3] + 12, 1, .55) for b in range(8) for i in range(4)] + chords(prog, 4, .5)
    tune = [(0, 79, 1.5, .7), (1.5, 77, .5, .6), (2, 75, 2, .7), (5, 74, 1, .6), (6, 75, 1, .6), (7, 77, 1, .7), (8, 79, 1, .8), (9, 80, 1, .8), (10, 84, 2, .9), (12, 82, 3.5, .9),
            (16, 87, 2, .9), (18, 86, 1, .8), (19, 82, 1, .8), (20, 86, 3, .9), (24, 84, 1, .8), (25, 82, 1, .8), (26, 80, 1, .8), (27, 79, 1, .8), (28, 77, 4, .9)]
    return song(74, 32, [(electric_piano, keys, .7), (strings, [(a, n - 12, d, l) for a, n, d, l in chords(prog, 4, .6)], .5), (bass, [(i * 4 + p, r, 1.8, .8) for i, r in enumerate(root) for p in (0, 2.5)], .8), (solo_guitar, tune, .55),
                (D, drums(74, 32, [(THUD, 1, bars([0, 2.5], 32)), (big_snare, 1.1, bars([1, 3], 32)), (HAT, .25, every(.5, 32)), (lambda l: tom(110, l), .8, [31, 31.25]), (lambda l: tom(80, l), .9, [31.5, 31.75])]), .9)], 1.6, 0.3)

def loop_mall_rec_mezz():
    # City pop with a parking space.
    prog = [(65, 69, 72, 76), (64, 67, 71, 74), (62, 65, 69, 72), (60, 64, 67, 71), (65, 69, 72, 76), (64, 68, 71, 74), (57, 60, 64, 67), (58, 62, 65, 68)]
    root = [41, 40, 38, 36, 41, 40, 45, 46]
    stab = [(b * 4 + p, n, d, .5) for b in range(8) for p, d in ((0, .4), (1.5, .3), (2.5, 1)) for n in prog[b]]
    low = [(b * 4 + p, root[b] + o, .3, .8) for b in range(8) for p, o in ((0, 0), (.75, 12), (1.5, 0), (2, 7), (2.5, 12), (3.25, 10), (3.5, 12))]
    horn = [(b + p, n, d, .7) for b in (6, 14, 22, 30) for p, d in ((0, .2), (.5, .2), (.75, .6)) for n in (77, 81, 84)]
    tune = [(0, 84, 1, .6), (1, 81, .5, .5), (1.5, 83, 1.5, .6), (4, 79, .5, .5), (4.5, 81, 1.5, .6), (8, 77, 1, .6), (9, 81, .5, .5), (9.5, 84, 2, .6), (12, 83, 1, .5), (13, 79, 1, .5),
            (16, 88, 1, .6), (17, 86, .5, .5), (17.5, 84, 1.5, .6), (20, 83, .5, .5), (20.5, 80, 1.5, .6), (24, 81, 2, .6), (28, 82, 1, .5), (29, 80, 1, .5)]
    return song(108, 32, [(electric_piano, stab, .5), (slap, low, .8), (brass, horn, .35), (vibes, tune, .6), (skank, [(i * .5 + .25, prog[int(i // 8)][3] + 12, .1, .5) for i in range(64)], .25),
                (D, drums(108, 32, [(THUD, 1, every(1, 32)), (clap, .6, bars([1, 3], 32)), (HAT, .22, every(.25, 32)), (OPEN, .25, every(1, 32, .5))]), .75)], 0.8, 0.15)

def loop_mall_rec_alarm():
    # Nervous new wave in E minor.
    riff = [(b * 4 + i * .5, n, .4, .7) for b in range(8) for i, n in enumerate([(64, 71, 67, 71, 76, 71, 67, 71), (62, 69, 66, 69, 74, 69, 66, 69), (60, 67, 64, 67, 72, 67, 64, 67), (59, 66, 63, 66, 71, 66, 63, 66)][b // 2 % 4])]
    low = [(i * .5, [40, 38, 36, 35][i // 16 % 4], .4, .85) for i in range(64)]
    tune = [(16, 83, .5, .8), (16.5, 83, .5, .8), (17, 79, 1, .7), (18.5, 81, .5, .7), (19, 78, 1, .7), (20, 76, 3, .8), (24, 79, .5, .8), (24.5, 79, .5, .8), (25, 76, 1, .7), (26.5, 78, .5, .7), (27, 75, 1, .7), (28, 71, 3, .8)]
    return song(152, 32 + 16, [(clean, riff + [(a + 32, n, d, l) for a, n, d, l in riff[:32]], .7), (synth_bass, low + [(a + 32, n, d, l) for a, n, d, l in low[:32]], .8), (lead, tune, .4), (organ, [(32 + a, n, d, .5) for a, n, d, _ in chords([(76, 79, 83), (74, 78, 81), (72, 76, 79), (71, 75, 78)], 4, .5)], .5),
                (D, drums(152, 48, [(THUD, 1, bars([0, 2, 2.5], 48)), (snare, .9, bars([1, 3], 48)), (HAT, .3, every(.5, 48)), (OPEN, .2, bars([3.5], 48))]), .9)], 0.5, 0.12)

def loop_mall_rec_fern():
    # Nothing in particular happens, slowly.
    prog = [(48, 55, 64, 71), (45, 57, 60, 67), (53, 60, 64, 69), (43, 55, 62, 71)]
    drops = [(p, n, 1, l) for p, n, l in ((1.3, 88, .5), (3.6, 83, .4), (5.2, 91, .35), (8.4, 84, .5), (9.9, 79, .4), (13.1, 88, .35), (14.7, 86, .4))]
    return song(40, 16, [(air, chords(prog, 4, .7), 1), (bell, drops, .28), (tubes, [(p + .5, n - 24, 1, .4) for p, n, _, _ in drops], .4)], 3.0, 0.7)

def loop_mall_rec_kath():
    # Heavy metal for low ceilings.
    riff = [(0, 40), (.5, 40), (.75, 40), (1, 43), (1.5, 40), (2, 45), (2.5, 40), (2.75, 40), (3, 46), (3.5, 45)]
    chug = [(b * 4 + p, n + (0 if b % 4 != 3 else 3) + 0, .32, .9) for b in range(8) for p, n in riff]
    tune = [(16, 76, .5, .9), (16.5, 79, .5, .9), (17, 83, 1, .9), (18, 82, .5, .8), (18.5, 79, .5, .8), (19, 76, 1, .8)] + [(20 + i * .25, [88, 83, 79, 83][i % 4] - (i // 8), .24, .7) for i in range(16)] + [(24, 86, 2, .9), (26, 83, 1, .8), (27, 82, 1, .8), (28, 79, 1.5, .9), (29.5, 78, .5, .8), (30, 76, 2, .9)]
    return song(138, 32, [(guitar, chug, .9), (synth_bass, [(a, n - 12, d, l) for a, n, d, l in chug], .5), (solo_guitar, tune, .5),
                (D, drums(138, 32, [(THUD, 1.1, bars([0, .5, .75, 2, 2.5, 2.75], 32)), (big_snare, 1, bars([1, 3], 32)), (OPEN, .3, every(1, 32)), (lambda l: tom(90, l), 1, [15, 15.5, 31, 31.25, 31.5, 31.75])]), 1)], 0.9, 0.2)

def loop_mall_rec_gino():
    # Italian disco with nobody on the line.
    prog = [(57, 60, 64), (57, 60, 65), (55, 59, 62), (55, 60, 64)] * 2
    root = [33, 29, 31, 36] * 2
    low = [(b * 4 + i * .5, root[b] + (12 if i % 2 else 0), .4, .85) for b in range(8) for i in range(8)]
    ringing = [(b + i * .125, 88 if i % 2 else 84, .1, .5) for b in (6, 14, 22) for i in range(12)]
    tune = [(b * 16 + a, n, d, .8) for b in range(2) for a, n, d in ((0, 81, .75), (.75, 81, .25), (1, 84, .5), (1.5, 83, .5), (2, 81, 1), (4, 77, .75), (4.75, 77, .25), (5, 81, .5), (5.5, 79, .5), (6, 77, 1), (8, 79, .75), (8.75, 79, .25), (9, 83, .5), (9.5, 81, .5), (10, 79, 1), (12, 76, 2.5))]
    return song(122, 32, [(synth_bass, low, .9), (brass, [(b * 4 + p, n + 12, .3, .6) for b in range(8) for p in (0, 1.5, 3) for n in prog[b]], .5), (lead, tune, .5), (vibes, ringing, .35),
                (D, drums(122, 32, [(THUD, 1.1, every(1, 32)), (clap, .8, bars([1, 3], 32)), (OPEN, .3, every(1, 32, .5)), (HAT, .2, every(.25, 32)), (lambda l: tom(160, l), .5, [15.5, 15.75, 31.5]), (lambda l: tom(120, l), .5, [31.75])]), .9)], 0.8, 0.15)

def loop_mall_rec_five():
    # Bossa nova by a fountain.
    prog = [(62, 65, 69, 72), (59, 65, 67, 74), (60, 64, 67, 71), (57, 61, 67, 70), (62, 65, 69, 72), (59, 65, 67, 71), (60, 64, 67, 69), (60, 64, 67, 71)]
    root = [38, 43, 36, 33, 38, 43, 36, 36]
    comp = [(b * 4 + p, n, .4, .45) for b in range(8) for p in (0, 1.5, 3) for n in prog[b]]
    tune = [(.5, 77, .5, .7), (1, 76, .5, .7), (1.5, 74, 1.5, .7), (4.5, 72, .5, .6), (5, 74, .5, .6), (5.5, 71, 1.5, .7), (8.5, 72, .5, .6), (9, 71, .5, .6), (9.5, 67, 1.5, .7), (13, 70, 1, .6), (14, 73, 1.5, .7),
            (16, 77, 1.5, .8), (17.5, 81, 1, .7), (18.5, 79, 1.5, .7), (21, 77, .5, .6), (21.5, 76, .5, .6), (22, 74, 1.5, .7), (24, 76, 3, .8), (28.5, 72, .5, .6), (29, 71, .5, .6), (29.5, 67, 1.5, .6)]
    return song(116, 32, [(clean, comp, .5), (bass, [(b * 4 + p, root[b] + o, .9, .8) for b in range(8) for p, o in ((0, 0), (1.5, 7), (2, 7), (3.5, 0))], .9), (clarinet, tune, .55), (vibes, [(a + 2, n - 5, d, .4) for a, n, d, _ in tune[::3]], .4),
                (D, drums(116, 32, [(RIM, .35, bars([0, 1.5, 3, 5, 6.5], 32, 8)), (SHAKE, .3, every(.5, 32)), (THUD, .35, bars([0, 2], 32))]), .8)], 1.4, 0.3)

def loop_mall_rec_leak():
    # Dub, with water in it.
    low = [(b * 8 + p, n + (0 if b % 2 == 0 else -2), d, .95) for b in range(4) for p, n, d in ((0, 45, .7), (1, 45, .4), (1.5, 48, .7), (3, 52, .7), (4.5, 50, .4), (5, 48, .7), (6, 45, 1.2))]
    chop = [(b * 4 + p, n, .1, .8) for b in range(8) for p in (1, 3) for n in ((69, 72, 76) if b // 2 % 2 == 0 else (67, 71, 74))]
    beat = 60 / 72
    dry = play(skank, chop, 72, 32) + play(organ, [(a + .5, n - 12, .12, .4) for a, n, _, _ in chop], 72, 32)
    tail = sum(np.roll(band(dry, 400, 2400), int(RATE * beat * .75 * k)) * .55 ** k for k in range(1, 6))
    drip = sum(mix(32 * beat, (at * beat, decay(sine(slide(600, 1500, .1), .1), .06), .5)) for at in (6.5, 13, 14.75, 22.5, 29, 30.5))
    return song(72, 32, [(D, dry, .6), (D, tail, .6), (bass, low, 1.2), (D, sum(np.roll(drip, int(RATE * beat * .75 * k)) * .6 ** k for k in range(5)), .5), (clarinet, [(8, 76, 1.5, .6), (9.5, 74, .5, .5), (10, 72, 2, .6), (24, 79, 1, .6), (25, 76, 1, .5), (26, 74, 3, .6)], .4),
                (D, drums(72, 32, [(BOOM, .9, bars([2], 32)), (RIM, .7, bars([2], 32)), (HAT, .3, every(.5, 32)), (OPEN, .2, bars([1.5, 3.5], 32))]), .9)], 1.6, 0.25)


# --- Machines and small things. ---

def loop_mall_beat_1():
    return drums(110, 8, [(THUD, 1, every(1, 8)), (clap, .7, bars([1, 3], 8)), (HAT, .3, every(.5, 8, .25)), (OPEN, .2, every(1, 8, .5))])
def loop_mall_beat_2():
    return drums(92, 8, [(BOOM, 1, bars([0, 1.75, 2.5], 8)), (big_snare, .8, bars([1, 3], 8)), (HAT, .3, every(.25, 8)), (COWBELL, .3, bars([1.5, 3.25], 8))])
def loop_mall_beat_3():
    return drums(124, 8, [(RIM, .6, bars([0, 1.5, 3, 5, 6.5], 8, 8)), (SHAKE, .35, every(.5, 8)), (THUD, .5, bars([0, 2], 8)), (lambda l: tom(210, l), .4, [3.5, 7, 7.5])])
def mall_synth_brass():
    return brass(60, 1.8, 1)
def mall_synth_bell():
    return bell(60, 1.4, 1)
def mall_synth_choir():
    t = times(2.6)
    x = band(saws(hertz(60), t, .012, 6) + saws(hertz(72), t, .01, 4) * .3, 300, 1100) + band(saws(hertz(60), t, .012, 6), 2300, 3000) * .5
    return shape(x, .12, .6)
def mall_synth_bass():
    return synth_bass(60, 1.0, 1)
def loop_mall_crackle():
    x = band(noise(6), 100, 5000) * .012
    for _ in range(70):
        x += mix(6, (dice.uniform(0, 5.9), decay(band(noise(.02), 900, 7000), .004), dice.uniform(.05, .5) ** 2))
    return seamless(x + sine(27, 6) * .01, .5)
def mall_needle_drop():
    return mix(.6, (0, decay(band(noise(.2), 60, 900), .08), .8), (.05, decay(band(noise(.4), 700, 6000), .12), .25), (.02, decay(sine(70, .3), .1), .8))
def mall_needle_lift():
    return mix(.4, (0, decay(band(noise(.1), 400, 5000), .03), .7), (.12, ring(900, METAL, .2), .1))
def mall_flip():
    return mix(.22, (0, shape(band(noise(.12), 500, 4500), .04, .05), .4), (.08, decay(band(noise(.1), 120, 1400), .035), 1))
def mall_register():
    return mix(1.6, (0, decay(band(noise(.06), 500, 4000), .02), .6), (.09, ring(2350, [(1, 1, .8), (2.4, .4, .4), (2.72, .3, .3)], 1.3), .5), (.16, decay(band(noise(.3), 80, 900), .12), .8), (.34, decay(band(noise(.2), 200, 3000), .05), .7), (.36, ring(3100, [(1, 1, .1), (1.31, .8, .08), (1.72, .6, .06)], .2), .2))
def mall_tape_clunk():
    return mix(.4, (0, decay(band(noise(.1), 200, 2600), .025), 1), (.11, decay(band(noise(.12), 120, 1800), .04), .8), (.12, ring(640, WOOD, .1), .3))
def loop_mall_tape_whir():
    t = times(3)
    return seamless(band(noise(3), 300, 2600) * .3 * (1 + .3 * np.sin(2 * np.pi * 13 * t)) + sine(410, 3) * .12 + sine(1230, 3) * .04, .4)
def tone(a, b, seconds=.16):
    return shape(sine(a, seconds) + sine(b, seconds), .004, .01)
def loop_mall_dial():
    return tone(350, 440, 2.0)[:int(2 * RATE)]
def mall_phone_ring():
    t = times(1.5)
    x = np.where((t * 22).astype(int) % 2 == 0, np.sin(2 * np.pi * 1480 * t), np.sin(2 * np.pi * 1850 * t))
    return room(shape(band(np.tanh(x * 2), 700, 7000), .01, .04), .4, .1)
def mall_phone_busy():
    return np.concatenate([np.concatenate([tone(480, 620, .45), silence(.45)]) for _ in range(3)])
def loop_mall_static():
    t = times(5)
    x = band(noise(5), 300, 5500) * (.7 + .3 * band(noise(5), None, 3) * 40).clip(.3, 1.4) + sine(1200 + 500 * np.sin(2 * np.pi * .4 * t), 5) * .05
    return seamless(x, .6)
def mall_beep():
    x = shape(np.sign(sine(4096, .07)), .002, .004)
    return band(mix(.3, (0, x, 1), (.13, x, 1)), 2000, 9000)
def mall_key():
    return shape(band(np.sign(sine(2100, .05)), 900, 7000), .002, .01)
def mall_shutter():
    return mix(.3, (0, decay(band(noise(.04), 800, 6000), .012), 1), (.045, decay(band(noise(.05), 500, 5000), .018), .9), (.02, ring(1500, WOOD, .08), .3))
def mall_wind():
    return mix(1.1, *[(i * .036 + .01 * np.sin(i), decay(band(noise(.02), 900, 5000), .008), .5 + .3 * (i % 2)) for i in range(26)])
def loop_mall_minilab():
    t = times(4)
    x = band(noise(4), 100, 700) * .5 + sine(118, 4) * .3 + sine(236.6, 4) * .12
    for i in range(16):
        x += mix(4, (i * .25, decay(band(noise(.1), 300, 2200), .03), .35))
    return seamless(x * (1 + .1 * np.sin(2 * np.pi * 2 * t)), .5)
def mall_print_drop():
    return mix(.3, (0, shape(band(noise(.14), 900, 7000), .05, .06), .3), (.12, decay(band(noise(.1), 200, 2500), .03), .8))
def mall_blind():
    return mix(1.3, (0, shape(band(noise(1.0), 200, 2200) * (1 + .6 * np.sign(sine(19, 1.0))), .1, .2), .4), (1.0, decay(band(noise(.2), 90, 900), .08), 1))
def loop_mall_robot():
    t = times(2)
    x = band(np.sign(sine(94, 2)) * .5, 200, 2400) * (1 + .4 * np.sin(2 * np.pi * 4 * t))
    for i in range(8):
        x += mix(2, (i * .25, decay(band(noise(.06), 400, 3000), .02), .9))
    return x
def loop_mall_plasma():
    x = band(np.sign(sine(120, 3)), 900, 6000) * .2 + band(noise(3), 3000, 9000) * .1
    for _ in range(40):
        x += mix(3, (dice.uniform(0, 2.9), decay(band(noise(.03), 2500, 9000), .01), dice.uniform(.1, .5)))
    return seamless(x, .3)
def mall_channel():
    return mix(.35, (0, decay(band(noise(.04), 300, 3000), .012), 1), (.02, shape(band(noise(.28), 700, 8000), .01, .2), .3))
def mall_slosh():
    return mix(.9, *[(i * .14, shape(band(noise(.35), 250 + i * 120, 1800 + i * 200), .1, .2), .5) for i in range(4)])
def mall_timer():
    return mix(.9, *[(i * .28, shape(sine(980, .18), .01, .03), .8) for i in range(3)])


for i, (row, col) in enumerate([(941, 1336), (697, 1209), (697, 1336), (697, 1477), (770, 1209), (770, 1336), (770, 1477), (852, 1209), (852, 1336), (852, 1477)]):
    globals()[f"mall_dial_{i}"] = lambda row=row, col=col: tone(row, col)

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("loop_mall_", "mall_")) and callable(make) and (not wanted or name in wanted):
            music = name.startswith("loop_mall_rec")
            save(name, make(), quality=1 if music else 2, filters="lowpass=12000" if music else "anull")
            print(name)
