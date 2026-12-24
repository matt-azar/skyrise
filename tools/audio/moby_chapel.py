#!/usr/bin/env python3
"""Makes the Whaleman's Chapel's sounds: tools/audio/moby_chapel.py [NAME...]

The hymns are played here on a reed organ and hummed by a congregation, all from arithmetic.
WINDHAM is Daniel Read's tune of 1785 and OLD HUNDREDTH is Louis Bourgeois's of 1551. Only the
melodies are theirs. The other voices are worked out below. The notes also go to
data/moby_dick/chapel_tunes.json, so that the organ's keys can follow the recording.
"""
import json
import sys
from pathlib import Path

import numpy as np

import synth
from synth import METAL, RATE, WOOD, band, decay, hertz, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times

ROOT = Path(__file__).resolve().parents[2]
dice = np.random.default_rng(1851)

# --- The organ's reeds -------------------------------------------------------

REEDS = {"reed": lambda k: k ** -0.75 * (1.0 if k % 2 else 0.72) * np.exp(-k / 14), "flute": lambda k: {1: 1.0, 2: 0.22, 3: 0.12, 4: 0.03, 5: 0.03}.get(k, 0.0)}


def reed_tone(f, seconds, kind, whole=False):
    """A free reed, two close together. `whole` makes every wave fit the loop exactly."""
    t = times(seconds)
    x = np.zeros_like(t)
    for n, off in enumerate((0.0, 0.5 if whole else f * 0.0016)):
        own = round((f + off) * seconds) / seconds if whole else f + off
        for k in range(1, 30):
            loud = REEDS[kind](k)
            if own * k > 9000 or loud < 0.004:
                break
            x += loud * (1 - (0.72 if whole else 0.35) * n) * np.sin(2 * np.pi * own * k * t + k * k * 0.7 + n)
    return x


def reeds():
    for kind in REEDS:
        for note in range(29, 90, 6):
            x = reed_tone(hertz(note), 2.0, kind, whole=True)
            x = x / np.sqrt((x ** 2).mean()) * (0.16 if note < 50 else 0.16 * 0.985 ** (note - 50))
            save(f"loop_moby_chapel_{kind}_{note}", x, peak=float(min(np.abs(x).max(), 0.95)), quality=1)


# --- Hymns ---------------------------------------------------------------------

LINE = [(0, 1), (1, .5), (1.5, .5), (2, 1), (3, 1), (4, .5), (4.5, .5), (5, 1)] # Beats from the line's first note
LAST = [(0, 1), (1, .5), (1.5, .5), (2, .5), (2.5, .5), (3, 1), (4, 1), (5, 1.5)]
D, F, G, A, BB, E = 62, 65, 67, 69, 70, 64
WINDHAM = [ # Notes and the chord under each
    ([D, F, G, A, A, F, E, D], "Dm Dm C F Dm Dm A Dm", LINE), ([D, F, E, F, A, G, F, E], "Dm Dm A Dm F C Dm A", LINE),
    ([E, F, G, A, 74, 74, 73, 74], "A Dm C F Bb Gm A Dm", LINE), ([A, A, BB, A, G, F, E, D], "Dm Dm Gm F C Bb A Dm", LAST)]
HUNDREDTH = [
    ([67, 67, 66, 64, 62, 67, 69, 71], "G G D Em G G D G", None), ([71, 71, 71, 69, 67, 72, 71, 69], "G G G D Em C G D", None),
    ([67, 69, 71, 69, 67, 64, 66, 67], "G D G D Em Am D G", None), ([74, 71, 67, 69, 72, 71, 69, 67], "G G Em D Am G D G", None)]
CHORDS = {"Dm": (2, 5, 9), "C": (0, 4, 7), "F": (5, 9, 0), "A": (9, 1, 4), "Bb": (10, 2, 5), "Gm": (7, 10, 2), "D": (2, 6, 9), "G": (7, 11, 2), "Em": (4, 7, 11), "Am": (9, 0, 4)}


def harmonize(line):
    """Bass on the root and two middle voices that move as little as they can."""
    notes, chords, _ = line
    out, bass, middle = [], 45, (57, 62)
    for high, name in zip(notes, chords.split()):
        chord = CHORDS[name]
        bass = min((n for n in range(38, 56) if n % 12 == chord[0]), key=lambda n: abs(n - bass) + abs(n - 47) * 0.4)
        best = None
        for t in range(50, 65):
            for a in range(55, high + 1):
                if t % 12 in chord and a % 12 in chord and t < a <= high and t > bass:
                    missing = len(set(chord) - {t % 12, a % 12, high % 12, bass % 12})
                    cost = abs(t - middle[0]) + abs(a - middle[1]) + missing * 9 + (4 if a == high else 0)
                    if best is None or cost < best[0]:
                        best = (cost, t, a)
        middle = best[1:]
        out.append((bass, middle[0], middle[1], high))
    return out


# The vowel of every syllable, so that the humming nearly has words.
VOWELS = {"a": ((750, 1), (1150, .6), (2600, .12)), "e": ((530, 1), (1750, .35), (2500, .15)), "i": ((320, 1), (2250, .22), (2950, .12)),
          "o": ((480, 1), (880, .55), (2500, .06)), "u": ((340, 1), (780, .3), (2350, .04))}
SUNG = ["e i a e o i e a  a o o e i i a u  a o a a i a o a  a i i i e i a u", "a o i o i a o e  i e e a a o o e  i a e a i a e e  o a o u i u e e",
        "i a i e a o a a  e a u a e i i a  i a i i u a e e  o o e a i e a a", "i i i u u a i i  a o a e i a i o  a u e i a i i o  e e o a e i e o",
        "a o o e e a e o  a e i e a o u a  a i e o i u a o  i o e e i a e a"]


def singer(f, seconds, vowel, k):
    t = times(seconds + 0.12)
    drift = 1 + 0.0035 * np.sin(2 * np.pi * (4.6 + 0.25 * k) * t + k * 2) * np.minimum(t / 0.5, 1) - 0.02 * np.exp(-t * 14)
    phase = 2 * np.pi * np.cumsum(f * drift) / RATE
    x = np.zeros_like(t)
    for n in range(1, int(3600 / f) + 1):
        h = f * n
        loud = sum(w * np.exp(-((h - c) / (90 + c * 0.07)) ** 2) for c, w in VOWELS[vowel]) + 0.02 / n
        x += loud * np.sin(n * phase + k * n * 1.7)
    return shape(x + 0.02 * band(noise(len(t) / RATE + 0.01)[:len(t)], 500, 3000), 0.07, 0.12)


def hymn(name, lines, verses, beat_of, sung, last_chord=None):
    total, plan = 1.2, []
    for v in range(verses):
        beat = beat_of(v)
        for l, line in enumerate(lines):
            rhythm = line[2] or ([(i, 1) for i in range(7)] + [(7, 1.6)])
            plan.append((total, beat, v, l, line, rhythm))
            total += beat * (rhythm[-1][0] + rhythm[-1][1]) + (0.9 if l == 3 else 0.12)
    organ, choir = silence(total + 5), silence(total + 5)
    notes, starts = [], []
    loose = lambda x, at, where, loud: where.__setitem__(slice(int(at * RATE), int(at * RATE) + len(x)), where[int(at * RATE):int(at * RATE) + len(x)] + x * loud)
    for start, beat, v, l, line, rhythm in plan:
        starts.append([round(start, 2), v, l])
        words = SUNG[v].split("  ")[l].split() if sung else None
        parts = harmonize(line)
        for i, ((at, long), chord) in enumerate(zip(rhythm, parts)):
            finish = v == verses - 1 and l == 3 and i == 7
            when, held = start + at * beat, long * beat * (2.2 if finish else 1.0)
            if finish and last_chord:
                chord = last_chord
            thin = sung and v == 0 # The first verse is the tune alone over one low note.
            for p, n in enumerate(chord):
                if thin and p in (1, 2):
                    continue
                reed = 0.0 if thin else 0.05 + 0.012 * v
                x = reed_tone(hertz(n), held + 0.05, "flute") * 0.13
                if reed:
                    x = x + reed_tone(hertz(n), held + 0.05, "reed") * reed
                if sung and v >= 3 or not sung and v == 1: # Exultation
                    x = x + reed_tone(hertz(n + 12), held + 0.05, "flute") * 0.05 + (reed_tone(hertz(n - 12), held + 0.05, "flute") * 0.12 if p == 0 else 0)
                loose(shape(x, 0.05, 0.07), when, organ, 1.0)
                notes.append([round(when, 2), int(n), round(held - 0.04, 2)])
                if sung:
                    low = p < 2 or v == 0 # Men, and everyone in the first verse
                    crowd = 4 if v < 3 else 6
                    for k in range(crowd):
                        # Nobody comes in exactly together or quite in tune.
                        voice = singer(hertz(n - (12 if p == 3 and k % 3 == 0 else 0)) * 2 ** (dice.normal(0, 11) / 1200), held * dice.uniform(0.86, 0.96), words[i], k + p * 7)
                        loose(voice, when + max(dice.normal(0.02, 0.025), 0), choir, (0.030 + 0.007 * v) * (1.0 if low else 0.85))
    x = organ * 0.75 + (room(choir, 1.6, 0.5, 3200, tail=False) if sung else 0)
    x = room(x, 1.9, 0.3, 3500, tail=False)
    creak = band(noise(len(x) / RATE + 0.01)[:len(x)], 200, 900) * 0.004
    save(f"moby_chapel_{name}", x + creak, 0.8, quality=1)
    return {"seconds": round(len(x) / RATE, 1), "lines": starts, "notes": sorted(notes)}


def hymns():
    tunes = {"windham": hymn("windham", WINDHAM, 5, lambda v: 1.18 if v < 3 else 0.98, True, (38, 57, 66, 74)),
             "hundredth": hymn("hundredth", HUNDREDTH, 2, lambda v: 0.92, False)}
    (ROOT / "data/moby_dick/chapel_tunes.json").write_text(json.dumps(tunes, separators=(",", ":")) + "\n")
    print({k: v["seconds"] for k, v in tunes.items()})


# --- Weather --------------------------------------------------------------------

def wander(seconds, low, high, pace):
    n = int(seconds * pace) + 4
    return np.interp(np.arange(int(seconds * RATE)) / RATE * pace, np.arange(n), dice.uniform(low, high, n))


def howl(seconds, low, high, pace, wide=0.06):
    """Air in a crack: noise around a pitch that wanders."""
    from scipy.signal import stft, istft
    x = noise(seconds)
    f, t, z = stft(x, RATE, nperseg=2048)
    pitch = np.interp(t, np.arange(int(seconds * pace) + 4) / pace, dice.uniform(low, high, int(seconds * pace) + 4))
    z *= np.exp(-((f[:, None] - pitch[None, :]) / (pitch[None, :] * wide)) ** 2)
    return istft(z, RATE, nperseg=2048)[1][:int(seconds * RATE)]


def wind():
    s = 26
    low = band(noise(s), 40, 320) * wander(s, 0.35, 1.0, 0.7)
    mid = band(noise(s), 300, 1100) * wander(s, 0.05, 0.5, 0.9) * 0.6
    x = low * 1.4 + mid + howl(s, 330, 620, 0.55) * wander(s, 0.2, 1.4, 0.5) * 2.2 + howl(s, 700, 1150, 0.7, 0.04) * wander(s, 0, 0.8, 0.6)
    save("loop_moby_chapel_wind", seamless(x, 3.0), 0.75, quality=0)
    s = 26 # Sleet on the glass
    x = silence(s)
    for _ in range(3800):
        at = dice.integers(0, len(x) - 2000)
        n = dice.integers(80, 260)
        x[at:at + n] += dice.uniform(-1, 1, n) * np.exp(-np.arange(n) / n * 5) * dice.uniform(0.1, 1) ** 2
    save("loop_moby_chapel_sleet", seamless(band(x, 1800, 9000) * wander(s, 0.3, 1, 0.8), 2.0), 0.5, quality=0)
    for i in range(2):
        s = 5.5
        swell = np.sin(np.linspace(0, np.pi, int(s * RATE))) ** 1.6
        x = (howl(s, 420, 900, 1.1) * 3 + howl(s, 850, 1500, 1.2, 0.04) * 1.6 + band(noise(s), 60, 500) * 0.8) * swell
        rattle = silence(s)
        for k in range(26):
            at = dice.uniform(1.6, 3.8)
            rattle += mix(s, (at, ring(dice.uniform(180, 420), WOOD, 0.12), dice.uniform(0.1, 0.5)))
        save(f"moby_chapel_gust_{i + 1}", shape(x + rattle * 0.5, 0.3, 0.6), 0.8, quality=1)


# --- Things ---------------------------------------------------------------------

def knock(pitch, loud=1.0, seconds=0.25):
    return ring(pitch, WOOD, seconds) * loud + decay(band(noise(seconds), 80, 1400), 0.05) * 0.4 * loud


def creak(seconds, low, high, rate=38):
    t = times(seconds)
    beat = np.cumsum(rate * (1 + 0.5 * np.sin(2 * np.pi * 1.7 * t + dice.uniform(0, 6))) / RATE)
    pulses = (np.diff(np.floor(beat), prepend=0) > 0).astype(float) * dice.uniform(0.4, 1, len(t))
    body = np.convolve(pulses, ring(low, [(1, 1, .03), (high / low, .7, .02), (2.9, .3, .01)], 0.05), "full")[:len(t)]
    return shape(body, 0.05, 0.08)


def small():
    save("moby_chapel_rung", mix(0.7, (0, knock(130), 0.7), (0.03, creak(0.5, 420, 900), 0.45)), 0.5)
    save("moby_chapel_haul", mix(1.2, (0, creak(0.8, 380, 760, 30), 0.6), (0.1, band(noise(0.7), 700, 4000) * np.hanning(int(0.7 * RATE)), 0.12), (0.72, knock(170), 0.6), (0.8, knock(240), 0.35)), 0.6)
    fall = [(0.10 * i + 0.012 * i * i * 0.2, knock(150 + 22 * (i % 4), seconds=0.3), 0.45 + 0.05 * i) for i in range(9)]
    save("moby_chapel_ladder_down", mix(2.0, *fall, (0.1, creak(0.9, 300, 700, 50), 0.25), (1.12, knock(92, seconds=0.4), 1.0)), 0.75)
    save("moby_chapel_pew_door", mix(0.9, (0, ring(900, METAL, 0.12), 0.12), (0.04, creak(0.55, 520, 1180, 46), 0.5), (0.6, knock(210), 0.5)), 0.45)
    save("moby_chapel_kneeler", mix(0.8, (0, creak(0.25, 340, 700), 0.4), (0.28, knock(105, seconds=0.4), 1)), 0.55)
    save("moby_chapel_leaf", mix(0.9, (0, band(noise(0.8), 1200, 7000) * np.hanning(int(0.8 * RATE)) ** 1.5 * (1 + 0.6 * np.sin(np.linspace(0, 60, int(0.8 * RATE)))), 1), (0.62, decay(band(noise(0.2), 200, 1500), 0.08), 0.5)), 0.4)
    boots = silence(6.0)
    for k in range(90):
        at = dice.uniform(0, 5.2)
        heavy = dice.random() < 0.7
        step = decay(band(noise(0.25), 50 if heavy else 500, 260 if heavy else 2200), 0.12) * (1 if heavy else 0.25)
        if heavy:
            step += knock(dice.uniform(80, 150)) * 0.35
        boots += mix(6.0, (at, step, dice.uniform(0.2, 1) * np.sin(np.pi * (at + 0.3) / 6)))
    boots += mix(6.0, (1.0, creak(1.2, 300, 700), 0.15), (3.1, creak(1.4, 240, 620), 0.18), (4.4, knock(120, seconds=.4), 0.5))
    save("moby_chapel_boots", room(boots, 1.4, 0.4, 2500), 0.6, quality=1)
    bell = ring(311, [(0.5, 0.5, 7), (1, 1, 6), (1.183, 0.7, 4.4), (1.506, 0.5, 3), (2, 0.8, 3.2), (2.514, 0.35, 1.8), (2.662, 0.3, 1.5), (3.011, 0.35, 1.2), (4.166, 0.25, 0.8), (5.433, 0.18, 0.5)], 8.0, 0.0006)
    bell += mix(8.0, (0, decay(band(noise(0.1), 900, 6000), 0.03), 1.2))
    save("moby_chapel_bell", room(bell, 2.0, 0.2, 3000, tail=False), 0.85)
    save("moby_chapel_rope", mix(1.3, (0, creak(1.0, 210, 480, 24), 0.7), (0.05, band(noise(1.0), 500, 2500) * np.hanning(int(RATE)), 0.15)), 0.4)
    coin = lambda p: ring(p, [(1, 1, .25), (1.51, .7, .2), (2.34, .6, .12), (3.6, .4, .08)], 0.5)
    save("moby_chapel_coin", mix(1.0, (0, ring(700, WOOD, .1), .3), (0.16, coin(4100), .5), (0.17, knock(260), .4), (0.27, coin(4300), .3), (0.34, coin(4200), .2)), 0.45)
    save("moby_chapel_match", mix(1.1, (0, decay(band(noise(0.2), 2500, 9000), 0.12, 0.02), 0.6), (0.14, shape(band(noise(0.7), 700, 7000) * np.exp(-times(0.7) * 5), 0.02, 0.2), 1)), 0.4)
    save("moby_chapel_snuff", shape(band(noise(0.35), 500, 3500) * np.exp(-times(0.35) * 9), 0.03, 0.1), 0.25)
    save("moby_chapel_stove_door", mix(1.2, (0, creak(0.4, 640, 1500, 60), 0.35), (0.42, ring(230, METAL, 0.7), 0.8), (0.44, knock(140), 0.7), (0.52, ring(410, METAL, 0.4), 0.3)), 0.6)
    save("moby_chapel_log", mix(1.6, (0, knock(160), 0.8), (0.12, knock(118, seconds=.4), 1), (0.2, ring(190, METAL, 0.5), 0.25), *[(0.3 + dice.uniform(0, 1), decay(band(noise(0.05), 1500, 8000), 0.012), dice.uniform(0.1, 0.5)) for _ in range(22)]), 0.6)
    fire = band(noise(14), 60, 420) * wander(14, 0.3, 0.9, 3) * 0.5
    for _ in range(150):
        n = dice.uniform(0.004, 0.02)
        fire += mix(14, (dice.uniform(0, 13.9), decay(band(noise(0.06), 900, 7000), n), dice.uniform(0.1, 1) ** 3 * 2))
    save("loop_moby_chapel_fire", seamless(fire, 1.0), 0.6, quality=0)
    save("moby_chapel_number", mix(0.4, (0, band(noise(0.16), 900, 5000) * np.hanning(int(0.16 * RATE)), 0.4), (0.13, knock(420, seconds=0.2), 0.9)), 0.4)
    for i in range(3):
        p = [2300, 2480, 2210][i]
        save(f"moby_chapel_chisel_{i + 1}", mix(0.8, (0, ring(p, [(1, 1, .12), (1.62, .6, .08), (2.7, .4, .05)], 0.3), 0.5), (0, knock(330, seconds=0.2), 0.8), *[(0.08 + dice.uniform(0, 0.45), decay(band(noise(0.03), 2500, 9000), 0.008), dice.uniform(0.05, 0.3)) for _ in range(9)]), 0.55)
    t = times(1.6)
    glug = sum(mix(1.6, (0.1 + 0.13 * k + dice.uniform(0, .04), decay(sine(slide(330 + 25 * k, 520 + 30 * k, 0.1), 0.1), 0.07, 0.01), 0.7)) for k in range(9))
    save("moby_chapel_pour", glug + band(noise(1.6), 900, 5000)[:len(t)] * np.hanning(len(t)) * 0.18, 0.4)
    save("moby_chapel_drip", mix(0.5, (0, decay(sine(slide(900, 1700, 0.05), 0.05), 0.04), 1), (0.05, decay(band(noise(0.06), 2000, 7000), 0.02), 0.2)), 0.3)
    save("moby_chapel_pump", mix(0.9, (0, band(noise(0.75), 150, 900) * np.hanning(int(0.75 * RATE)), 0.8), (0.0, creak(0.35, 260, 560, 20), 0.25), (0.6, knock(95, seconds=0.25), 0.3)), 0.35)
    save("moby_chapel_stop", mix(0.3, (0, knock(300, seconds=0.2), 0.7), (0.05, knock(520, seconds=0.15), 0.4)), 0.4)
    save("moby_chapel_wool", band(noise(0.6), 300, 2500) * np.hanning(int(0.6 * RATE)), 0.2)
    save("moby_chapel_chain", mix(1.6, *[(dice.uniform(0, 1.1), ring(dice.uniform(1500, 3400), METAL, 0.15), dice.uniform(0.05, 0.3)) for _ in range(12)], (0.1, creak(1.2, 380, 830, 14), 0.4)), 0.3)


ALL = {"reeds": reeds, "hymns": hymns, "wind": wind, "small": small}
for name in sys.argv[1:] or ALL:
    ALL[name]()
    print("made", name)
