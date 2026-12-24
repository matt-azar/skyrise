#!/usr/bin/env python3
"""Makes the sounds of the Pequod's deck: the try-works, the windlass and its shanty, and the rest.

  tools/audio/moby_works.py             All of them
  tools/audio/moby_works.py NAME ...    Only these

The shanty is "Sally Brown". The words are the ones Captain Marryat wrote down from a crew heaving
up an anchor in 1837 (Diary in America, 1839), and the tune is the traditional one. The singers are
the synthetic voices of tools/audio/voices.py, which speak each word. `sing` then moves it to its
notes, so this needs kokoro-onnx and its two files in $KOKORO, like voices.py.
"""
import os
import sys

from scipy.signal import resample_poly

from synth import *

BEAT = 0.5 # Seconds. The hands heave on every second beat. The same in game/props/moby/works_windlass.gd.
INTRO, VERSE = 8, 32 # Beats
KEY = -17 # From the tune as written, in C, down to where a deckhand sings.


# --- Speech moved onto notes

def frames(x, rate):
    """Pitch (0 where there is none) and loudness of speech, every 10 ms."""
    hop, size = rate // 100, rate // 25
    x = np.concatenate([np.zeros(size // 2), x, np.zeros(size)])
    pitch, loud = [], []
    low, high = rate // 330, rate // 65
    for i in range(0, len(x) - 2 * size, hop):
        a = x[i:i + size] - np.mean(x[i:i + size])
        full = x[i:i + size + high]
        power = np.sum(a * a)
        loud.append(np.sqrt(power / size))
        if power < 1e-5 * size:
            pitch.append(0)
            continue
        scores = np.array([np.dot(a, full[k:k + size]) / np.sqrt(power * np.sum(full[k:k + size] ** 2) + 1e-9) for k in range(low, high)])
        best = np.max(scores)
        if best < 0.55:
            pitch.append(0)
            continue
        first = next((k for k in range(1, len(scores) - 1) if scores[k] > best * 0.88 and scores[k] >= scores[k - 1] and scores[k] >= scores[k + 1]), int(np.argmax(scores)))
        pitch.append(rate / (first + low))
    return np.array(pitch), np.array(loud)


def smooth(x, n):
    return np.convolve(np.pad(x, n, "edge"), np.ones(2 * n + 1) / (2 * n + 1), "same")[n:-n]


def sing(x, rate, syllables, wobble=1.0):
    """`syllables` is a list of [(hertz, seconds), ...], one list for each syllable of the word."""
    loud = np.abs(x) > 0.012 * np.max(np.abs(x))
    x = x[np.argmax(loud): len(x) - np.argmax(loud[::-1])]
    x = x / np.max(np.abs(x))
    pitch, power = frames(x, rate)
    count = len(pitch)
    # Where each syllable starts: the quietest place near its even share.
    cuts = [0]
    soft = smooth(power, 2)
    for k in range(1, len(syllables)):
        middle, reach = count * k / len(syllables), count / len(syllables) * 0.32
        near = np.arange(int(middle - reach), int(middle + reach) + 1)
        cuts.append(int(near[np.argmin(soft[near])]))
    cuts.append(count)
    lengths = []
    for k, notes in enumerate(syllables):
        a, z = cuts[k], cuts[k + 1]
        want = sum(n[1] for n in notes) * 100
        steady = (pitch[a:z] > 0) * (power[a:z] / (np.max(power[a:z]) + 1e-9)) ** 2
        own = np.ones(z - a)
        if want > z - a and np.sum(steady) > 0:
            own += steady * (want - (z - a)) / np.sum(steady)
        else:
            own *= want / (z - a)
        lengths.append(own)
    ends = np.cumsum(np.concatenate(lengths)) / 100 # When each frame of speech has been sung.
    begins = np.concatenate([[0], ends[:-1]])
    length = ends[-1]
    # The pitch to sing, gliding a little between notes.
    t = np.arange(int(length * 100) + 2) / 100
    aim, now = np.zeros(len(t)), 0
    for hz, seconds in (n for notes in syllables for n in notes):
        aim[(t >= now - 1e-6)] = np.log2(hz)
        since = np.clip(t - now - 0.22, 0, 0.3) / 0.3
        aim += np.where((t >= now) & (t < now + seconds), since * 0.013 * wobble * np.sin(2 * np.pi * 5.1 * t), 0)
        now += seconds
    aim = 2 ** smooth(aim, 3)
    voiced = pitch > 0
    typical = np.median(pitch[voiced]) if np.any(voiced) else 110
    filled = np.where(voiced, pitch, typical)
    # A mark on the strongest point of each cycle.
    marks, at = [], 0.0
    body = band(np.concatenate([x, np.zeros(400)]), None, 900)
    while at < len(x) - 1:
        f = min(int(at / rate * 100), count - 1)
        period = rate / filled[f]
        if voiced[f]:
            a = int(max(0, at - period * 0.25))
            at = a + int(np.argmax(body[a:int(at + period * 0.25) + 1]))
        marks.append((at, period, voiced[f]))
        at += period if voiced[f] else rate * 0.005
    where = np.array([m[0] for m in marks]) / rate
    padded = np.concatenate([np.zeros(rate), x, np.zeros(rate)])
    out = np.zeros(int((length + 0.1) * rate) + rate)
    now = 0.0
    while now < length:
        f = min(int(np.searchsorted(ends, now)), count - 1)
        source = (f + min((now - begins[f]) / max(ends[f] - begins[f], 1e-6), 1)) / 100
        at, period, sung = marks[int(np.argmin(np.abs(where - source)))]
        half = int(period if sung else rate * 0.005)
        grain = padded[rate + int(at) - half: rate + int(at) + half] * np.hanning(2 * half)
        i = int(now * rate) - half + rate // 2
        out[i:i + len(grain)] += grain
        now += 1 / aim[min(int(now * 100), len(aim) - 1)] if sung else 0.005
    return out[rate // 2: rate // 2 + int(length * rate)]


SOLO_1 = [(0, 1.5), (4, .5), (7, 1), (12, .5), (11, .5), (9, 1), (7, 1), (4, .5), (5, .5), (7, 1)]
SOLO_2 = [(16, 1), (14, 1), (12, 1), (9, 1), (7, 1), (4, 1), (2, .5), (0, 1.5)]
CHORUS_1 = [("oh", [[(12, 2)]]), ("Sally", [[(14, 1.5)], [(12, .5)]]), ("Brown", [[(16, 1), (14, 1), (12, 2)]])]
CHORUS_2 = [("oh", [[(7, 2)]]), ("Sally", [[(7, 1)], [(7, 1)]]), ("Brown", [[(9, 1), (11, 1), (12, 2)]])]
# Each solo line: words, and how many notes of the line each syllable takes.
VERSES = [
    ([("Sally", 1, 1), ("Brown", 1), ("oh", 2), ("my", 1), ("dear", 1), ("Sally", 2, 1)],
     [("Sally", 1, 1), ("Brown", 1), ("of", 1), ("Booble", 1, 1), ("Alley", 1, 1)]),
    ([("Seven", 1, 1), ("years", 1), ("I", 2), ("courted", 1, 1), ("Sally", 2, 1)],
     [("Seven", 1, 1), ("more", 1), ("of", 1), ("shilly", 1, 1), ("shally", 1, 1)]),
    ([("I", 1), ("went to", 1, 0), ("town", 1), ("to", 1), ("get", 1), ("some", 1), ("toddy", 3, 1)],
     [("Twasn't", 1, 1), ("fit", 1), ("for", 1), ("any", 1, 1), ("body", 1, 1)]),
]
_kokoro = None
_spoken = {}


def say(word, voice, speed=0.85):
    global _kokoro
    if (word, voice) not in _spoken:
        if _kokoro is None:
            from kokoro_onnx import Kokoro
            folder = os.path.expanduser(os.environ.get("KOKORO", "~/.cache/skyrise-tools"))
            _kokoro = Kokoro(folder + "/kokoro-v1.0.onnx", folder + "/voices-v1.0.bin")
        _spoken[word, voice] = _kokoro.create(word, voice=voice, speed=speed, lang="en-gb" if voice[0] == "b" else "en-us")
    return _spoken[word, voice]


def note_hertz(step, down=0):
    return hertz(60 + KEY + step - down)


def line_of(words, voice, start, shift=0, drag=0.0, down=0):
    """Words on their notes, as (seconds, sound, loudness)."""
    placed, beat = [], start
    for word, syllables in words:
        x, rate = say(word, voice)
        notes = [[(note_hertz(step + shift, down), beats * BEAT) for step, beats in notes] for notes in syllables]
        sung = sing(np.asarray(x, dtype=float), rate, notes)
        sung = resample_poly(sung, 147, 80) if rate == 24000 else sung
        length = sum(n[1] for notes in syllables for n in notes)
        placed.append((max(0, beat * BEAT - 0.05 + drag), shape(sung, 0.004, 0.05), 1.0))
        beat += length
    return placed


def solo_words(line, notes):
    out, i = [], 0
    for word, *shares in line:
        syllables = []
        for share in shares:
            if share:
                syllables.append(notes[i:i + share])
                i += share
        out.append((word, syllables))
    assert i == len(notes), (line, i)
    return out


def reed(note, seconds, loud):
    """One button of a concertina: two brass reeds a hair apart."""
    f, t = hertz(note), times(seconds)
    x = sum(sum(np.sin(2 * np.pi * f * d * k * t + k) / k ** 0.9 for k in range(1, 9) if f * k < 9000) for d in (0.9985, 1.0015))
    return shape(band(x, 200, 5200), min(0.03, seconds / 4), min(0.05, seconds / 3)) * loud * 0.22


def fiddle(note, seconds, loud):
    f, t = hertz(note), times(seconds)
    shake = 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.15) / 0.2, 0, 1)
    turn = 2 * np.pi * np.cumsum(f * (1 + shake)) / RATE
    x = sum(np.sin(k * turn) / k for k in range(1, 16) if f * k < 11000)
    x = x + band(noise(seconds), 2000, 6000) * 0.12
    x = band(x, 250, 7000) + 0.8 * band(x, 900, 1500) + 0.5 * band(x, 2500, 3600)
    return shape(x, 0.045, 0.06) * loud * 0.24


def moby_works_shanty():
    """Eight beats of concertina, then three verses."""
    total = (INTRO + VERSE * len(VERSES)) * BEAT
    voices, crew, band_ = [], [], []
    chords = {"G": (43, 55, 59, 62), "C": (48, 55, 60, 64), "D": (50, 54, 57, 62), "e": (40, 55, 59, 64), "a": (45, 57, 60, 64)}
    turns = ["G", "G", "C", "G", "e", "a", "G", "G", "G", "C", "G", "D", "D", "D", "D", "G"] # One for every two beats
    tune = SOLO_1 + [n for _, s in CHORUS_1 for q in s for n in q] + SOLO_2 + [n for _, s in CHORUS_2 for q in s for n in q]
    for beat in range(0, INTRO, 2):
        name = "GCDG"[beat // 2]
        band_ += [(beat * BEAT, reed(chords[name][0], 0.42, 1.0), 1.0)] + [((beat + 1) * BEAT, reed(n, 0.3, 0.7), 1.0) for n in chords[name][1:]]
    for v, (first, second) in enumerate(VERSES):
        start = INTRO + v * VERSE
        for i, name in enumerate(turns):
            at = (start + i * 2) * BEAT
            band_ += [(at, reed(chords[name][0], 0.42, 0.9), 1.0)] + [(at + BEAT, reed(n, 0.28, 0.5), 1.0) for n in chords[name][1:]]
        beat = start
        for n, (step, long) in enumerate(tune):
            answering = 8 <= beat - start < 16 or beat - start >= 24
            if answering or v == 1:
                band_.append((beat * BEAT, fiddle(60 + KEY + 12 + step, long * BEAT * 0.96, 0.9 if answering else 0.55), 1.0))
            band_.append((beat * BEAT, reed(60 + KEY + 12 + step, long * BEAT * 0.9, 0.55), 1.0))
            beat += long
        voices += line_of(solo_words(first, SOLO_1), "am_fenrir", start) + line_of(solo_words(second, SOLO_2), "am_fenrir", start + 16)
        for part, at in ((CHORUS_1, 8), (CHORUS_2, 24)):
            for k, (who, drag, down) in enumerate([("bm_george", 0.0, 0), ("am_onyx", 0.018, 0), ("bm_lewis", -0.014, 12), ("am_michael", 0.03, 0), ("am_adam", 0.011, 12), ("bm_daniel", -0.008, 0)]):
                crew += line_of(part, who, start + at, 0.12 * ((k * 5) % 7 - 3) / 3, drag, down)
    long = total + 1.5
    one, all_, music = mix(long, *voices), mix(long, *crew), mix(long, *band_)
    even = lambda x: x / (np.percentile(np.abs(x[np.abs(x) > 1e-3]), 95) + 1e-9)
    x = even(one) * 0.8 + room(even(all_), 0.9, 0.35, 3000, tail=False) * 0.95 + even(music) * 0.3
    return room(x, 0.7, 0.16, 4000, tail=False)[: int(total * RATE)]


# --- The try-works

def thud(low, seconds, loud=1.0, top=900):
    return (decay(sine(slide(low * 1.5, low, seconds, 0.3), seconds), seconds * 0.6) + decay(band(noise(seconds), 80, top), seconds * 0.4) * 0.6) * loud


def crackle(seconds, rate, low=900, high=7000):
    x = silence(seconds)
    for _ in range(int(seconds * rate)):
        snap = decay(band(noise(0.05), low, high), dice.uniform(0.004, 0.03), 0.0005) * dice.uniform(0.15, 1) ** 2
        i = dice.integers(0, len(x) - len(snap))
        x[i:i + len(snap)] += snap
    return x


def loop_moby_works_fire():
    """A greasy fire under iron: a roar, a flutter and fat snapping."""
    t = times(9)
    flutter = 0.7 + 0.3 * smooth(noise(9)[::441], 6).repeat(441)[: len(t)] * 3
    return seamless(band(noise(9), 40, 300) * flutter * 1.1 + band(noise(9), 300, 1400) * 0.13 * flutter + crackle(9, 26) * 0.8)


def bubble(f, seconds):
    return decay(sine(slide(f, f * dice.uniform(1.3, 1.9), seconds, 1.6), seconds), seconds * 0.8, 0.004)


def loop_moby_works_boil():
    x = band(noise(8), 200, 900) * 0.1
    for _ in range(240):
        b_ = bubble(dice.uniform(140, 620), dice.uniform(0.04, 0.16)) * dice.uniform(0.1, 0.9)
        i = dice.integers(0, len(x) - len(b_))
        x[i:i + len(b_)] += b_
    return seamless(x + crackle(8, 60, 2500, 9000) * 0.12)


def moby_works_light():
    """Shavings catch: a scrape, a small flame, then the draught takes it."""
    t = times(2.4)
    return mix(2.6, (0, decay(band(noise(0.25), 2500, 9000), 0.15), 0.5), (0.25, band(noise(2.3), 60, 500) * np.clip(times(2.3) / 1.4, 0, 1) ** 2 * np.clip((2.3 - times(2.3)) / 0.6, 0, 1), 1.2), (0.4, crackle(2.0, 22), 0.8))


def moby_works_stoke():
    return mix(1.5, (0, decay(band(noise(0.4), 300, 3000), 0.15), 0.6), (0.08, thud(90, 0.3), 0.7), (0.15, crackle(1.3, 70) * np.linspace(1, 0, int(1.3 * RATE)), 1.0), (0.1, shape(band(noise(1.3), 60, 600), 0.1, 0.9), 0.7))


def moby_works_door():
    """An iron furnace door on a dry hinge."""
    f = slide(320, 470, 0.45) * (1 + 0.05 * np.sin(2 * np.pi * 23 * times(0.45)))
    screech = shape(band(np.sign(sine(f, 0.45)), 500, 3500), 0.1, 0.1)
    return room(mix(1.2, (0, screech, 0.22), (0.42, ring(142, METAL, 0.8), 1), (0.43, decay(band(noise(0.1), 400, 3000), 0.04), 0.7)), 0.4, 0.15)


def moby_works_hatch():
    drag = shape(band(noise(0.9), 120, 900), 0.1, 0.1) * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * times(0.9)))
    return mix(1.9, (0, drag, 0.6), (0.95, thud(62, 0.5), 1.1), (1.05, thud(88, 0.3), 0.6))


def moby_works_drop():
    """Blubber into hot oil."""
    hiss = band(noise(1.9), 1800, 9000) * np.exp(-times(1.9) * 1.7)
    return mix(2.0, (0, bubble(130, 0.18), 1.0), (0.02, decay(band(noise(0.2), 200, 1500), 0.1), 0.7), (0.05, shape(hiss, 0.05, 0.4), 0.75), (0.1, crackle(1.6, 60, 2000, 9000) * np.linspace(1, 0.1, int(1.6 * RATE)), 0.8))


def moby_works_skim():
    return mix(1.3, (0, shape(band(noise(0.5), 500, 2600), 0.15, 0.2), 0.4), (0.3, ring(610, METAL, 0.5), 0.3), (0.55, crackle(0.7, 60, 1500, 6000), 0.7), (0.6, bubble(300, 0.1), 0.4))


def pouring(seconds, low=250, high=2200, glug=260):
    x = band(noise(seconds), low, high) * 0.35
    now = 0.0
    while now < seconds - 0.2:
        g = bubble(dice.uniform(glug * 0.7, glug * 1.5), dice.uniform(0.05, 0.12)) * dice.uniform(0.3, 1)
        i = int(now * RATE)
        x[i:i + len(g)] += g
        now += dice.uniform(0.025, 0.09)
    return shape(x, 0.08, 0.2)


def moby_works_ladle():
    return mix(2.0, (0, ring(480, METAL, 0.5), 0.35), (0.05, bubble(180, 0.16), 0.6), (0.5, pouring(1.3), 1.0))


def moby_works_cask_fill():
    x = pouring(3.0, 180, 1500, 170)
    return x + band(x, 200, 420) * np.linspace(0.2, 2.0, len(x))


def rap(f, loud=1.0):
    return mix(0.3, (0, ring(f, WOOD, 0.3), loud), (0, decay(band(noise(0.08), 300, 2500), 0.02), loud))


def moby_works_hoops():
    """Every sailor is a cooper: rap, rap, all round the hoops."""
    hits = [(i * 0.17 + dice.uniform(-0.02, 0.02) + 0.03, rap(dice.uniform(240, 330)) + ring(dice.uniform(700, 900), METAL, 0.3) * 0.25, dice.uniform(0.5, 1)) for i in range(11)]
    return room(mix(2.4, *hits), 0.4, 0.15)


def moby_works_water():
    """A bucket on hot coals."""
    x = band(noise(2.6), 900, 8000) * np.exp(-times(2.6) * 1.5)
    return mix(2.7, (0, decay(band(noise(0.4), 300, 3000), 0.25), 0.9), (0.08, shape(x, 0.03, 0.6), 1.0))


def moby_works_slice():
    return mix(0.6, (0, shape(band(noise(0.25), 1500, 6000), 0.08, 0.08), 0.4), (0.2, thud(120, 0.2), 0.8), (0.33, decay(band(noise(0.15), 200, 900), 0.08), 0.5))


def moby_works_luff():
    """The low hum of sails, just beginning to shake in the wind."""
    x = silence(3.2)
    now = 0.3
    while now < 2.7:
        flap = decay(band(noise(0.3), 70, 900), 0.13, 0.015) * dice.uniform(0.4, 1)
        i = int(now * RATE)
        x[i:i + len(flap)] += flap
        now += dice.uniform(0.07, 0.16)
    return shape(x + band(noise(3.2), 60, 260) * 0.7, 0.8, 0.9)


# --- The windlass and capstan

def pawl(f):
    return room(mix(0.7, (0, ring(f, METAL, 0.6), 1), (0.005, decay(band(noise(0.1), 300, 4000), 0.03), 0.9), (0.06, ring(f * 0.8, METAL, 0.3), 0.4), (0, thud(70, 0.25), 0.7)), 0.5, 0.15)


def moby_works_pawl_0():
    return pawl(205)


def moby_works_pawl_1():
    return pawl(222)


def moby_works_pawl_2():
    return pawl(188)


def moby_works_slip():
    """A handspike comes out of time and jars in its hole."""
    return mix(0.7, (0, rap(150), 1), (0.09, rap(190), 0.6), (0.2, ring(260, METAL, 0.3), 0.4))


def links(seconds, rate, f=420):
    x = silence(seconds)
    for _ in range(int(seconds * rate)):
        c = ring(dice.uniform(0.7, 1.5) * f, METAL, 0.2) * dice.uniform(0.2, 1)
        i = dice.integers(0, len(x) - len(c))
        x[i:i + len(c)] += c
    return x


def moby_works_chain():
    return shape(links(0.9, 16), 0.05, 0.3) + shape(band(noise(0.9), 100, 700), 0.1, 0.3) * 0.5


def moby_works_anchor_up():
    """It breaks out of the water and knocks against the bow."""
    drip = silence(4.5)
    for _ in range(40):
        b_ = bubble(dice.uniform(500, 1500), 0.05) * dice.uniform(0.1, 0.5)
        i = int((0.8 + 3.0 * dice.uniform(0, 1) ** 1.5) * RATE)
        drip[i:i + len(b_)] += b_
    wash = shape(band(noise(2.6), 150, 2500), 0.25, 2.0)
    return room(mix(4.5, (0, wash, 0.9), (0, drip, 1), (0.6, links(1.4, 12, 300), 0.6), (1.7, ring(74, METAL, 2.2), 1.0), (1.7, thud(48, 0.8), 1.2), (2.5, ring(78, METAL, 1.4), 0.45)), 0.9, 0.2)


def moby_works_anchor_down():
    run = shape(links(3.0, 34, 380), 0.05, 0.8) + shape(band(noise(3.0), 80, 1200), 0.05, 0.8)
    return room(mix(4.6, (0, ring(200, METAL, 0.4), 0.8), (0.15, run, 0.8), (0.7, shape(band(noise(2.6), 100, 2600), 0.03, 2.2), 0.9), (0.7, thud(45, 0.7), 1)), 0.8, 0.2)


# --- Small things on deck

def moby_works_coin():
    return ring(2950, [(1, 1, 0.9), (1.52, 0.5, 0.6), (2.31, 0.4, 0.4), (3.1, 0.2, 0.2)], 1.2) * 0.8


def loop_moby_works_stone():
    """Sandstone turning in its trough, with a wet squeak in the axle."""
    t = times(6)
    turn = 0.75 + 0.25 * np.sin(2 * np.pi * t)
    squeak = band(np.sign(np.sin(2 * np.pi * 610 * t + 4 * np.sin(2 * np.pi * t))), 500, 2500) * np.clip(np.sin(2 * np.pi * t + 1), 0, 1) ** 6
    return seamless(band(noise(6), 100, 700) * turn + squeak * 0.05)


def loop_moby_works_grind():
    t = times(5)
    x = band(noise(5), 1800, 9000) * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * t))
    return seamless(x + sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 7 * t)) for f in (2300, 3480, 5170)) * 0.07)


def moby_works_dip():
    return mix(1.0, (0, bubble(210, 0.14), 0.8), (0.05, decay(band(noise(0.3), 500, 3500), 0.15), 0.5), (0.45, bubble(700, 0.05), 0.4), (0.6, bubble(900, 0.05), 0.3))


def moby_works_drink():
    gulps = [(0.15 + i * 0.42, mix(0.14, (0, decay(sine(slide(190, 120, 0.14), 0.14), 0.1), 1), (0, bubble(320, 0.09), 0.4)), 0.8) for i in range(3)]
    return mix(1.9, (0, shape(band(noise(0.2), 900, 4000), 0.05, 0.08), 0.25), *gulps, (1.45, shape(band(noise(0.4), 500, 2500), 0.05, 0.3), 0.3))


def moby_works_wedge():
    return room(mix(0.5, (0, rap(260), 1), (0, thud(80, 0.25), 0.6)), 0.4, 0.2)


def moby_works_answer():
    """Three knocks from under the hatch, unhurried."""
    x = mix(3.0, *[(0.1 + i * 0.75, mix(0.4, (0, thud(58, 0.4, top=400), 1), (0, rap(120), 0.4)), 1 - 0.1 * i) for i in range(3)])
    return room(band(x, None, 700), 1.2, 0.5, 900)


def jingles(seconds, rate, fade=True):
    x = silence(seconds)
    for _ in range(int(seconds * rate)):
        c = ring(dice.uniform(3800, 7600), [(1, 1, 0.12), (1.41, 0.6, 0.08), (2.0, 0.3, 0.05)], 0.16) * dice.uniform(0.2, 1)
        i = int(dice.uniform(0, 1) ** (2 if fade else 1) * (len(x) - len(c)))
        x[i:i + len(c)] += c
    return x


def moby_works_tambourine():
    head = mix(0.3, (0, decay(sine(slide(230, 170, 0.3, 0.4), 0.3), 0.14), 1), (0, decay(band(noise(0.1), 200, 2000), 0.03), 0.6))
    return mix(0.7, (0, head, 0.9), (0.005, jingles(0.5, 90), 0.35))


def moby_works_tambourine_shake():
    return mix(0.45, (0, jingles(0.32, 110, False) * np.hanning(int(0.32 * RATE)), 1))


def moby_works_lock():
    """A flintlock that has nothing in it."""
    return mix(1.2, (0, ring(900, METAL, 0.15), 0.4), (0.13, ring(1100, METAL, 0.15), 0.5), (0.65, decay(band(noise(0.1), 1200, 8000), 0.025), 1), (0.655, ring(1500, METAL, 0.3), 0.5))


def cluck(f, seconds):
    t = times(seconds)
    pitch = f * (1 + 0.35 * np.sin(np.pi * t / seconds)) * (1 + 0.03 * np.sin(2 * np.pi * 70 * t))
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    x = sum(np.sin(k * turn) / k ** 0.8 for k in range(1, 9))
    return shape(band(x, 500, 4500), 0.012, seconds * 0.4)


def moby_works_hen_0():
    return mix(1.6, *[(a, cluck(f, s_), l) for a, f, s_, l in ((0, 430, 0.09, 0.6), (0.24, 450, 0.08, 0.6), (0.5, 420, 0.1, 0.7), (0.85, 520, 0.3, 1.0))])


def moby_works_hen_1():
    return mix(1.5, *[(a, cluck(f, s_), l) for a, f, s_, l in ((0, 380, 0.4, 0.6), (0.6, 400, 0.1, 0.5), (0.85, 360, 0.45, 0.6))])


def moby_works_swab():
    a = shape(band(noise(0.45), 300, 2800), 0.12, 0.2)
    return mix(1.2, (0, a, 0.9), (0.1, bubble(400, 0.05), 0.2), (0.55, a[::-1], 0.8))


def moby_works_lay():
    """A fake of manila laid down on the one before."""
    return mix(0.35, (0, shape(band(noise(0.22), 500, 3200), 0.05, 0.12), 0.7), (0.13, thud(110, 0.15), 0.4))


def moby_works_kink():
    return mix(0.7, (0, pluck(38, 0.4, 1), 1), (0.05, decay(band(noise(0.2), 600, 2500), 0.1), 0.4))


def moby_works_vice():
    x = silence(1.0)
    for i in range(5):
        c = shape(band(np.sign(sine(slide(170 + i * 8, 210 + i * 8, 0.12), 0.12)), 200, 1800), 0.03, 0.04)
        x[int(i * 0.17 * RATE):][: len(c)] += c * 0.4
    return x + mix(1.0, (0.86, rap(210), 0.8))


def moby_works_file():
    stroke = shape(band(noise(0.32), 1500, 6500), 0.08, 0.1) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * 95 * times(0.32))))
    return mix(1.0, (0, stroke, 1), (0.5, stroke, 0.8))


def moby_works_heel():
    """Bone into an auger hole."""
    return mix(0.5, (0, rap(330), 1), (0.05, thud(75, 0.3), 0.8))


def moby_works_spit():
    """Sand out of the box, on a wet deck."""
    return shape(band(noise(0.8), 2500, 9000) * (0.6 + 0.4 * np.sin(2 * np.pi * 5 * times(0.8))), 0.1, 0.5)


def moby_works_clink():
    return mix(0.8, (0, ring(560, METAL, 0.6), 0.6), (0.004, ring(1330, METAL, 0.4), 0.4))


def moby_works_take():
    return mix(0.5, (0, rap(290), 0.6), (0.06, ring(1250, METAL, 0.4), 0.35), (0.12, shape(band(noise(0.15), 500, 2500), 0.03, 0.08), 0.3))


if __name__ == "__main__":
    mine = [name for name, thing in list(globals().items()) if name.startswith(("moby_works_", "loop_moby_works_")) and callable(thing)]
    for name in sys.argv[1:] or mine:
        save(name, globals()[name](), quality=4 if name.endswith("shanty") else 2)
        print(name)
