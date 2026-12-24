#!/usr/bin/env python3
"""Makes the records of the radio station floor.

  tools/audio/radio_music.py                       Make whatever is missing
  tools/audio/radio_music.py moth_lagoon           Make these again
  tools/audio/radio_music.py --old                 Fetch and cut the 1920s records in OLD
  tools/audio/radio_music.py --check               Measure every finished record

Each album function's name is the "slug" of its record in data/radio/records.json
and its file's name in art/music/radio. Melodies are written as "A4/1.5 -/1": a
note and its length in beats, with - for a rest.
"""
import json
import re
import subprocess
import sys
import tempfile
import urllib.request
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import soundfile
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

from synth import RATE, band, brush, decay, hertz, noise, silence, sine, slide, times
import synth

ROOT = Path(__file__).resolve().parents[2]
MUSIC = ROOT / "art" / "music" / "radio"
MUSIC_RATE = 32000
MOST_BYTES = 700_000
LOUDNESS = {"rain_one_note": -23.0, "room_four_am": -31.0} # These two are nearly silence.
TAU = 2 * np.pi


# Writing music down.

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUALITIES = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
    "m9": (0, 3, 7, 10, 14), "maj9": (0, 4, 7, 11, 14), "9": (0, 4, 7, 10, 14), "13": (0, 4, 10, 14, 21),
    "m6": (0, 3, 7, 9), "m7b5": (0, 3, 6, 10), "7b9": (0, 4, 7, 10, 13), "7b13": (0, 4, 10, 13, 20),
    "7sus": (0, 5, 7, 10, 14), "maj7#11": (0, 4, 7, 11, 18), "add9": (0, 4, 7, 14), "dim": (0, 3, 6),
}


def pitch(name):
    """The MIDI number of "Bb3"."""
    step = STEPS[name[0]] + name.count("#") - name[1:].count("b")
    return step + 12 * (int(name.lstrip("ABCDEFG#b")) + 1)


def line(text, start=0.0, loud=0.7, up=0, beats=None):
    """Reads a melody into (beat, note, beats long, loudness). A ! accents a note, a ? softens it."""
    notes, at = [], start
    for word in text.replace("|", " ").split():
        name, length = word.split("/")
        weight = 1.2 if "!" in length else 0.7 if "?" in length else 1.0
        length = float(length.strip("!?"))
        if name != "-":
            notes.append((at, pitch(name) + up, length, loud * weight))
        at += length
    if beats is not None and abs(at - start - beats) > 1e-6:
        raise ValueError(f"{at - start} beats, not {beats}: {text[:60]}")
    return notes


def chord(name):
    """The bass note (0 to 11) and the intervals of "F#m7b5" or "D/F#"."""
    name, _, under = name.partition("/")
    root, kind = re.match(r"([A-G][#b]?)(.*)", name).groups()
    root = pitch(root + "4") % 12
    return (pitch(under + "4") % 12 if under else root), root, QUALITIES[kind]


def changes(text, bar=4):
    """Reads "Dm9 | Em7b5 A7" into (beat, chord, beats long)."""
    out = []
    for i, names in enumerate(text.split("|")):
        names = names.split()
        for k, name in enumerate(names):
            out.append((i * bar + k * bar / len(names), name, bar / len(names)))
    return out


def voicings(progression, low=50, high=68, voices=4, rootless=True):
    """Chooses for each chord the notes that move least from the chord before."""
    out, last = [], None
    for start, name, length in progression:
        _, root, kind = chord(name)
        tones = [(root + k) % 12 for k in kind]
        if rootless and len(tones) > voices:
            tones = tones[1:]
        tones = tones[:voices] if len(tones) > voices else tones
        best, best_cost = None, 1e9
        spots = [[n for n in range(low, high + 1) if n % 12 == tone] for tone in tones]
        for first in np.ndindex(*[len(s) for s in spots]):
            notes = sorted(s[i] for s, i in zip(spots, first))
            gaps = np.diff(notes)
            if len(gaps) and (gaps.min() < 1 or notes[0] < 53 and gaps[0] < 3):
                continue
            cost = 0.5 * abs(np.mean(notes) - (low + high) / 2) + 0.4 * max(0, notes[-1] - notes[0] - 15) + 1.5 * sum(gaps == 1)
            if last:
                cost += sum(min(abs(n - m) for m in last) for n in notes) + 0.5 * abs(notes[-1] - last[-1])
            if cost < best_cost:
                best, best_cost = notes, cost
        out.append((start, best, length))
        last = best
    return out


class Score:
    """A piece being put together: strips of sound by name, and where beats fall."""

    def __init__(self, beats, tempo, swing=0.5, tail=4.0, slowing=None, lead=0.0, seed=1):
        # `slowing` is [(beat, tempo), ...], followed in straight lines.
        self.dice = np.random.default_rng(seed)
        synth.dice = np.random.default_rng(seed + 100)
        self.swing = swing
        self.grid = np.arange(0, beats + 16, 0.05)
        points = [(0, tempo)] + (slowing or [])
        tempi = np.interp(self.grid, [p[0] for p in points], [p[1] for p in points])
        self.seconds = lead + np.concatenate([[0], np.cumsum(60 / tempi * 0.05)[:-1]])
        self.length = self.when(beats) + tail
        self.strips = {}

    def when(self, beat):
        whole = np.floor(beat + 1e-9)
        part = beat - whole
        part = part * 2 * self.swing if part < 0.5 else self.swing + (part - 0.5) * 2 * (1 - self.swing)
        return float(np.interp(whole + part, self.grid, self.seconds))

    def strip(self, name):
        if name not in self.strips:
            self.strips[name] = silence(self.length)
        return self.strips[name]

    def put(self, name, sound, seconds, loud=1.0):
        out, i = self.strip(name), max(int(seconds * RATE), 0)
        n = min(len(sound), len(out) - i)
        if n > 0:
            out[i:i + n] += sound[:n] * loud

    def play(self, name, instrument, notes, loose=0.009, late=0.0, loud=1.0):
        """Struck and plucked notes, each a little early or late and never twice as loud."""
        for beat, note, length, force in notes:
            start = self.when(beat) + late + float(np.clip(self.dice.normal(0, loose), -0.025, 0.025))
            seconds = max(self.when(beat + length) - self.when(beat), 0.05)
            force = float(np.clip(force * self.dice.normal(1, 0.07), 0.05, 1.2))
            self.put(name, instrument(note, seconds, force), start, loud)

    def chords(self, name, instrument, voiced, rhythm, loud=0.4, strum=0.012, loose=0.008):
        """Plays voiced chords in a rhythm of (beat in the chord, beats long, weight)."""
        for start, notes, length in voiced:
            for beat, held, weight in rhythm:
                if beat >= length:
                    continue
                when = self.when(start + beat) + float(self.dice.normal(0, loose))
                seconds = self.when(start + min(beat + held, length)) - self.when(start + beat)
                for i, note in enumerate(notes):
                    force = loud * weight * float(self.dice.normal(1, 0.08)) * (0.85 + 0.15 * (i == len(notes) - 1))
                    self.put(name, instrument(note, seconds, force), when + i * strum)

    def curves(self, notes, glide=0.012, attack=0.05, release=0.07, vibrato=(5.2, 0.25), scoop=0.0, late=0.0, wander=0.04):
        """Pitch (hertz) and loudness over time for one player who breathes between phrases."""
        size = int(self.length * RATE)
        height, force = np.zeros(size), np.zeros(size)
        shake = np.zeros(size)
        placed = []
        for beat, note, length, loud in notes:
            begin = self.when(beat) + late + float(np.clip(self.dice.normal(0, 0.012), -0.03, 0.03))
            placed.append([begin, self.when(beat + length) + late, note, loud * float(self.dice.normal(1, 0.05))])
        for i, (begin, end, note, loud) in enumerate(placed):
            follows = i + 1 < len(placed) and placed[i + 1][0] - end < 0.06
            if follows:
                end = placed[i + 1][0]
            a = max(int((begin - (0 if i and placed[i - 1][1] >= begin - 0.06 else 0.05)) * RATE), 0)
            b = min(int(((placed[i + 1][0]) if i + 1 < len(placed) else self.length) * RATE), size)
            if b <= a:
                continue
            height[a:b] = note
            t = np.arange(b - a) / RATE
            if scoop:
                height[a:b] -= scoop * np.exp(-t / 0.06)
            shake[a:b] = np.clip((t - 0.22) / 0.5, 0, 1)
            s, e = max(int(begin * RATE), 0), min(int((end - (0.012 if follows else 0.02)) * RATE), size)
            if e <= s:
                continue
            u = np.linspace(0, 1, e - s)
            force[s:e] = loud * (0.86 + 0.2 * np.sin(np.pi * u ** 0.8)) * (1 - 0.18 * u)
        if placed:
            height[: max(int((placed[0][0]) * RATE), 0)] = placed[0][2]
        # Two gentle filters each: no corners, so no clicks.
        for seconds in (glide, glide / 2):
            c = 1 - np.exp(-1 / (seconds * RATE))
            height = lfilter([c], [1, c - 1], height - height[0]) + height[0]
        rising = lfilter([1 - np.exp(-1 / (attack / 2.5 * RATE))], [1, -np.exp(-1 / (attack / 2.5 * RATE))], force)
        c = np.exp(-1 / (release / 4 * RATE))
        force = lfilter([1 - c], [1, -c], rising)
        t = np.arange(size) / RATE
        rate, depth = vibrato
        drift = np.interp(t, np.arange(0, self.length + 1, 0.7), self.dice.normal(0, wander, len(np.arange(0, self.length + 1, 0.7))))
        height = height + depth * shake * np.sin(TAU * rate * t + 0.6 * np.sin(TAU * 0.23 * t) + self.dice.uniform(0, 6)) + drift
        return 440.0 * 2 ** ((height - 69) / 12), force

    def mix(self, levels):
        out = silence(self.length)
        for name, loud in levels.items():
            if name in self.strips:
                x = self.strips[name]
                strength = np.sqrt(np.mean(x[np.abs(x) > 1e-4] ** 2)) if np.any(np.abs(x) > 1e-4) else 1
                out += x / strength * loud
        return out


# Instruments of our own. Those that sing one line at a time take its curves.

def ease(x, attack=0.002, release=0.05):
    a, r = max(int(attack * RATE), 2), min(int(release * RATE), len(x) // 2)
    x[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    x[-r:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, r))
    return x


def rhodes(note, seconds, loud):
    """A tine piano: a bark when struck hard, a bell on top, a long round body."""
    f, t = hertz(note), times(seconds + 0.5)
    bark = (0.35 + 1.5 * loud) * np.exp(-t * 3.0) * min(1.0, 330 / f + 0.35)
    body = np.sin(TAU * f * t + bark * np.sin(TAU * f * t)) + 0.35 * np.sin(TAU * f * 1.0015 * t + 0.4 * bark * np.sin(TAU * 2 * f * t))
    tine = np.sin(TAU * min(f * 7.03, 7000) * t) * np.exp(-t * 16) * 0.16 * loud
    x = (body * np.exp(-t * (0.55 + f / 1100)) + tine) * loud
    return ease(x, 0.003, 0.4)


def vibraphone(note, seconds, loud):
    f, t = hertz(note), times(seconds + 1.6)
    bar = np.sin(TAU * f * t) * np.exp(-t * (0.8 + f / 1500))
    bar += 0.22 * loud * np.sin(TAU * f * 4 * t) * np.exp(-t * 5) + 0.07 * loud * np.sin(TAU * f * 9.9 * t) * np.exp(-t * 26)
    fan = 1 - 0.3 * (0.5 + 0.5 * np.sin(TAU * 4.6 * t + note))
    return ease(bar * fan * loud, 0.002, 1.2)


def upright(note, seconds, loud):
    """A plucked bass string that starts a hair sharp and thumps the board."""
    f, t = hertz(note), times(seconds + 0.12)
    turn = TAU * f * (t + 0.006 * (1 - np.exp(-t * 18)) / 18 * 6)
    x = sum(w * np.sin(k * turn + k) * np.exp(-t * (1.0 + k * 0.9)) for k, w in ((1, 1), (2, 0.75), (3, 0.42), (4, 0.24), (5, 0.14), (6, 0.08), (7, 0.05)))
    n = min(int(0.05 * RATE), len(x))
    thump = band(noise(0.05), 120, 1400)[:n] * np.linspace(1, 0, n) ** 2
    x[:n] += thump * 0.5
    return ease(x * loud, 0.005, 0.1)


def electric_bass(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.04)
    x = sum(np.sin(TAU * f * k * t + k * 0.7) * np.exp(-t * (0.7 + k * k * 0.35)) / k ** 0.9 * abs(np.sin(k * 0.62)) for k in range(1, 11))
    return ease(np.tanh(x * loud * 1.5), 0.004, 0.035)


def nylon(note, seconds, loud, soft=0.35):
    """A plucked gut string: noise going round a loop, tuned between samples."""
    period = RATE / hertz(note) - 1.0
    whole = int(period)
    part = period - whole
    n = int((seconds + 0.5) * RATE)
    burst = np.zeros(n)
    pick = synth.dice.uniform(-1, 1, whole)
    pick = sosfilt(butter(1, 1400 + 2600 * loud, "low", fs=RATE, output="sos"), pick)
    pick -= pick.mean()
    burst[:whole] = pick / (np.abs(pick).max() + 1e-9)
    # The string is plucked a fifth of the way along.
    comb = max(int(whole * 0.2), 1)
    burst[comb:] -= 0.6 * burst[:-comb].copy()
    lose = 0.999 ** (whole / 100)
    taps = np.convolve([soft / 2, 1 - soft, soft / 2], [1 - part, part]) * lose * 0.997
    a = np.zeros(whole + len(taps))
    a[0] = 1
    a[whole:whole + len(taps)] = -taps
    x = lfilter([1], a, burst)
    x = x / (np.abs(x[: int(0.2 * RATE)]).max() + 1e-9)
    return ease(x * loud, 0.002, 0.25)


def grand(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.45)
    x = np.zeros(len(t))
    for k in range(1, 12):
        partial = f * k * np.sqrt(1 + 0.00035 * k * k)
        if partial > 8000:
            break
        weight = abs(np.sin(np.pi * k / 8.3)) / k ** (1.75 - 0.6 * loud)
        fade = 0.65 * np.exp(-t * (2.2 + k * 0.6 + f / 300)) + 0.35 * np.exp(-t * (0.4 + k * 0.16 + f / 1200))
        x += weight * fade * (np.sin(TAU * partial * t + k) + 0.6 * np.sin(TAU * partial * 1.0007 * t))
    n = min(int(0.03 * RATE), len(x))
    x[:n] += band(noise(0.03), 150, 1500)[:n] * np.linspace(1, 0, n) ** 2 * 0.12
    return ease(x * loud, 0.002, 0.35)


def tines(note, seconds, loud):
    """A music box: a thin steel tooth let go by a pin."""
    f, t = hertz(note), times(3.0)
    x = np.sin(TAU * f * t) * np.exp(-t * (1.1 + f / 1500)) + 0.3 * np.sin(TAU * f * 2.003 * t) * np.exp(-t * 5)
    x += 0.2 * np.sin(TAU * min(f * 6.27, 12000) * t) * np.exp(-t * 14)
    click = band(noise(0.012), 2500, 9000)
    x[: len(click)] += click * np.linspace(1, 0, len(click)) ** 2 * 0.25
    return ease(x * loud, 0.001, 0.5)


def toy_piano(note, seconds, loud):
    f, t = hertz(note), times(1.4)
    x = sum(w * np.sin(TAU * f * r * t) * np.exp(-t * d) for r, w, d in ((1, 1, 4), (2.76, 0.45, 7), (5.4, 0.25, 13), (2.0, 0.2, 6)) if f * r < 13000)
    knock = band(noise(0.02), 700, 4000)
    x[: len(knock)] += knock * np.linspace(1, 0, len(knock)) ** 2 * 0.4
    return ease(x * loud, 0.0015, 0.3)


def pipes(note, seconds, loud, stops=((1, 1.0), (2, 0.45), (3, 0.12), (4, 0.16)), chiff=0.05, drift=0.0):
    """Organ pipes: each rank is its own pipe, so none agrees exactly."""
    f, t = hertz(note), times(seconds + 0.25)
    x = np.zeros(len(t))
    for rank, weight in stops:
        own = f * rank * (1 + synth.dice.normal(0, 0.0006))
        sag = drift * np.clip(t - 3, 0, None) ** 1.3 / 30
        turn = TAU * np.cumsum(own * 2 ** (-sag / 12)) / RATE + synth.dice.uniform(0, 6)
        breath = 1 + 0.012 * np.sin(TAU * 0.7 * t + rank)
        x += weight * breath * (np.sin(turn) + 0.12 * np.sin(2 * turn) + 0.1 * np.sin(3 * turn))
    puff = band(noise(0.1), f * 1.5, min(f * 5, 12000))
    x[: len(puff)] += puff * np.linspace(1, 0, len(puff)) * chiff * 4
    return ease(x * loud, 0.06, 0.22)


def reeds(curves, weights, bright=1.0, breath=0.02, low=None, high=6500):
    """A blown line: louder notes grow more overtones, and there is air in it."""
    f, force = curves
    turn = TAU * np.cumsum(f) / RATE
    x = np.zeros(len(f))
    ready = np.clip(force, 0, 1.2)
    for k, weight in weights:
        room_left = np.clip((high * 1.4 - f * k) / 2000, 0, 1)
        x += weight * ready ** (1 + bright * (k - 1) / 6) * room_left * np.sin(k * turn + 0.3 * k)
    x += band(synth.dice.uniform(-1, 1, len(f)), 900, 5000) * ready * breath
    return band(x, low, high) if low else band(x, None, high)


CLARINET = ((1, 1.0), (2, 0.05), (3, 0.42), (4, 0.05), (5, 0.24), (6, 0.05), (7, 0.13), (9, 0.08), (11, 0.04))
TRUMPET = ((1, 0.45), (2, 0.65), (3, 0.8), (4, 0.75), (5, 0.7), (6, 0.5), (7, 0.36), (8, 0.27), (9, 0.18), (10, 0.12), (12, 0.06))


def clarinet_line(score, name, notes, late=0.0, breath=0.02):
    score.put(name, reeds(score.curves(notes, 0.012, 0.055, 0.08, (5.0, 0.1), late=late), CLARINET, 0.8, breath), 0)


def trumpet_line(score, name, notes):
    """With a Harmon mute: thin, close, and all edge."""
    x = reeds(score.curves(notes, 0.016, 0.05, 0.09, (5.1, 0.22), scoop=0.7), TRUMPET, 1.2, 0.05, 260, 7000)
    score.put(name, x + 1.3 * band(x, 1300, 2600) - 0.3 * band(x, 500, 900), 0)


def bowed(score, name, notes, players=6, swell=0.14, bright=2600):
    """A section of strings, each with its own tuning, hand and patience."""
    for i in range(players):
        f, force = score.curves(notes, 0.03, swell, 0.22, (4.7 + 0.25 * i, 0.16), late=0.012 * (i - players / 2) / players * 3, wander=0.05)
        f = f * 2 ** (score.dice.normal(0, 0.05) / 12)
        step = f / RATE
        turn = (np.cumsum(step) + score.dice.uniform()) % 1
        saw = 2 * turn - 1
        # Rounds off the corner of the wave, so high notes don't whistle.
        edge = turn < step
        u = turn[edge] / step[edge]
        saw[edge] -= u + u - u * u - 1
        edge = turn > 1 - step
        u = (turn[edge] - 1) / step[edge]
        saw[edge] -= u * u + u + u + 1
        x = band(saw, None, bright, 1) * force
        x = x + 0.5 * band(x, 380, 700, 1) - 0.25 * band(x, 1200, 1900, 1)
        score.put(name, band(x, 120, 6000), 0, 1 / np.sqrt(players))


# Drums and noises.

def hat(loud=0.3, seconds=0.05):
    x = band(noise(seconds + 0.03), 6500, 14000)
    return ease(decay(x, seconds, 0.001) * loud, 0.001, 0.01)


def dry_kick(loud=0.8):
    x = decay(sine(slide(130, 48, 0.28, 0.35), 0.28), 0.22, 0.003)
    x[: int(0.01 * RATE)] += band(noise(0.01), 1000, 4000) * np.linspace(1, 0, int(0.01 * RATE)) * 0.2
    return ease(x * loud, 0.002, 0.03)


def dry_snare(loud=0.5):
    x = decay(band(noise(0.18), 1200, 8000), 0.11) + 0.8 * decay(sine(slide(215, 180, 0.18), 0.18), 0.09)
    return ease(x * loud, 0.001, 0.03)


def hand_drum(note, seconds, loud):
    f, t = hertz(note), times(0.7)
    x = np.sin(TAU * f * (t + 0.012 * (1 - np.exp(-t * 30)))) * np.exp(-t * 7) + 0.4 * np.sin(TAU * f * 1.6 * t) * np.exp(-t * 14)
    slap = band(noise(0.03), 600, 3000)
    x[: len(slap)] += slap * np.linspace(1, 0, len(slap)) ** 2 * 0.4 * loud
    return ease(x * loud, 0.002, 0.1)


def block(note=84, loud=0.6):
    f, t = hertz(note), times(0.25)
    x = np.sin(TAU * f * t) * np.exp(-t * 38) + 0.6 * np.sin(TAU * f * 1.52 * t) * np.exp(-t * 55)
    return ease(x * loud, 0.0012, 0.05)


def rim(loud=0.4):
    return ease((decay(band(noise(0.06), 1500, 6000), 0.03) + 0.7 * decay(sine(1750, 0.06), 0.03)) * loud, 0.0008, 0.01)


def brushes(score, name, first, bars, bar=4, taps=True, loud=1.0):
    """Wire brushes stirred round a snare, with a pat on the off beats."""
    for beat in np.arange(first, first + bars * bar):
        a, b = score.when(beat), score.when(beat + 1)
        n = int((b - a) * 1.25 * RATE)
        u = np.linspace(0, 1, n)
        stir = band(score.dice.uniform(-1, 1, n), 1800, 7500) * np.sin(np.pi * u ** 0.75) ** 1.6
        back = (beat - first) % 2 == 1
        score.put(name, stir * (0.32 if back else 0.22) * score.dice.normal(1, 0.1), a - 0.02, loud)
        if taps and (back or bar == 3 and (beat - first) % 3):
            score.put(name, brush(0.09, 0.42 * score.dice.normal(1, 0.12)), a + score.dice.normal(0.004, 0.006), loud)
        if taps and bar == 4 and back and score.dice.uniform() < 0.6:
            score.put(name, brush(0.05, 0.2), score.when(beat + 0.5), loud)


def walk(progression, busy=0.0, low=28, high=45, dice=None, loud=0.75):
    """A bass player: the root, somewhere useful, then a step into the next chord."""
    notes, last = [], 36
    for i, (start, name, length) in enumerate(progression):
        under, root, kind = chord(name)
        near = [n for n in range(low, high + 1) if n % 12 == under]
        here = min(near, key=lambda n: abs(n - last))
        after = chord(progression[(i + 1) % len(progression)][1])[0]
        fifth = here + (7 if here + 7 <= high else -5) if 7 in kind or len(kind) > 4 else here + 6
        third = here + kind[1]
        target = min((n for n in range(low, high + 1) if n % 12 == after), key=lambda n: abs(n - fifth))
        step = target + (1 if dice.uniform() < 0.5 else -1)
        if length >= 4 and dice.uniform() < busy:
            for k, note in enumerate((here, third, fifth, step)):
                notes.append((start + k, note, 0.95, loud * (1 if k in (0, 2) else 0.85)))
            last = step
        elif length >= 4:
            notes += [(start, here, 1.9, loud), (start + 2, fifth, 1.4, loud * 0.85), (start + 3.5, step, 0.5, loud * 0.6)]
            last = step
        else:
            notes.append((start, here, length * 0.75, loud))
            notes.append((start + length - 0.5, step, 0.5, loud * 0.6))
            last = step
    return notes


# The room, the record and the finish.

def hall(x, seconds, wet, warm=3500, before=0.018, rough=0.25, seed=5):
    """A real-ish room: a few early walls, then a tail whose highs die first."""
    dice = np.random.default_rng(seed)
    n = int(seconds * 1.3 * RATE)
    t = np.arange(n) / RATE
    tail = np.zeros(n)
    middle = min(1600, warm * 0.6)
    for low, high, share in ((90, 400, 1.1), (400, middle, 1.0), (middle, warm, 0.7), (warm, min(warm * 2.2, 15000), 0.35)):
        tail += band(dice.uniform(-1, 1, n), low, high) * np.exp(-t * 6.9 / (seconds * share))
    tail *= np.clip(t / 0.03, 0, 1)
    tail /= np.sqrt(np.sum(tail ** 2))
    for delay in dice.uniform(0.008, 0.06, 7):
        tail[int(delay * RATE)] += rough * dice.choice([-1, 1]) * dice.uniform(0.2, 0.5)
    late = np.concatenate([np.zeros(int(before * RATE)), tail])
    return x + fftconvolve(x, late)[: len(x)] * wet


def surface(x, dust=1.0, rpm=33.3, seed=9):
    """A hint of the record itself: hiss, a turning rumble and some dust."""
    dice = np.random.default_rng(seed)
    t = np.arange(len(x)) / RATE
    strength = np.sqrt(np.mean(x ** 2))
    turn = 1 + 0.35 * np.sin(TAU * rpm / 60 * t)
    x = x + band(dice.uniform(-1, 1, len(x)), 300, 7000, 1) * turn * strength * 0.012 * dust
    x += band(dice.uniform(-1, 1, len(x)), 30, 90) * strength * 0.02 * dust
    specks = np.zeros(len(x))
    spots = dice.integers(0, len(x), int(len(x) / RATE * 2.2 * dust))
    specks[spots] = dice.choice([-1, 1], len(spots)) * dice.exponential(1.0, len(spots)).clip(0, 4)
    return x + band(specks, 700, 6000) * strength * 0.7


def loudness(x, rate=RATE):
    """Programme loudness in LUFS (BS.1770), close enough to ffmpeg's to set a level."""
    w = TAU * 1681.97 / rate
    a, c, q = 10 ** (3.99984 / 40), np.cos(w), np.sin(w) / (2 * 0.70718)
    r = 2 * np.sqrt(a) * q
    y = lfilter([a * ((a + 1) + (a - 1) * c + r), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - r)],
            [(a + 1) - (a - 1) * c + r, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - r], x)
    y = sosfilt(butter(2, 38.1, "high", fs=rate, output="sos"), y)
    n, hop = int(0.4 * rate), int(0.1 * rate)
    total = np.concatenate([[0], np.cumsum(y ** 2)])
    power = (total[n::hop] - total[:-n:hop][: len(total[n::hop])]) / n
    power = power[power > 10 ** ((-70 + 0.691) / 10)]
    power = power[power > power.mean() / 10]
    return -0.691 + 10 * np.log10(power.mean())


def limit(x, top=0.75):
    """Turns down only the moments that are too loud."""
    n = int(0.004 * RATE)
    need = np.minimum(1, top / (maximum_filter1d(np.abs(x), 2 * n + 1) + 1e-9))
    return x * uniform_filter1d(-maximum_filter1d(-need, 2 * n + 1), 2 * n + 1)


def finish(slug, x):
    x = np.nan_to_num(sosfilt(butter(2, 32, "high", fs=RATE, output="sos"), x))
    # Ends when the last echo has.
    level = np.sqrt(uniform_filter1d(x ** 2, RATE // 4).clip(0))
    x = x[: np.flatnonzero(level > level.max() * 0.0045)[-1] + RATE // 2]
    x = ease(x, 0.02, 0.8)
    goal = LOUDNESS.get(slug, -18.0)
    for _ in range(3):
        x = limit(x * 10 ** ((goal - loudness(x)) / 20))
    write(slug, x, RATE)


def write(slug, x, rate, most=MOST_BYTES):
    MUSIC.mkdir(parents=True, exist_ok=True)
    path = MUSIC / f"{slug}.ogg"
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, rate, subtype="PCM_24")
        # The best that fits. Busy cymbals cost most, and lose least by a lower rate.
        for hertz_, quality in ((MUSIC_RATE, 2), (MUSIC_RATE, 1.5), (MUSIC_RATE, 1), (MUSIC_RATE, 0.5), (MUSIC_RATE, 0), (24000, 1), (24000, 0), (22050, -0.5), (22050, -1)):
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-ar", str(hertz_), "-ac", "1", "-map_metadata", "-1",
                            "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)
            if path.stat().st_size < most:
                break
    print(f"made {slug}: {len(x) / rate:.0f} s, {path.stat().st_size // 1024} KB, quality {quality}", flush=True)


# The records.

# Five notes that settle on every chord and resolve on none.
SIGNATURE = "A4/.5 C5/.5 E5/1.5! D5/.5 G4/3"


def blue_hour_standing():
    s = Score(128, 66, swing=0.6, tail=4.5, slowing=[(118, 66), (128, 52)], seed=3)
    a = "Dm9 | Fmaj9 | Bbmaj9 | A7sus A7b13 | Dm9 | Fmaj9 | Gm9 C13 | Fmaj9 Em7b5"
    b = "Gm9 | C13 | Am7 | D7b9 | Gm9 | Bbm6 | Am7 D7b9 | Gm9 A7b13"
    form = "Dm9 | Fmaj9 | Dm9 | Fmaj9 |" + a + "|" + b + "|" + a + "| Dm9 | Fmaj9 | Bbmaj9 A7sus | Dm9"
    song = changes(form)
    voiced = voicings(song, 52, 67)
    s.chords("keys", rhodes, voiced[:4], [(0, 3.8, 1.0)], 0.42, 0.03)
    s.chords("keys", rhodes, voiced[4:-1], [(0, 2.4, 1.0), (2.5, 1.4, 0.62)], 0.34, 0.014)
    s.chords("keys", rhodes, voiced[-1:], [(0, 4, 1.0)], 0.4, 0.06)
    first = "A4/.5 C5/.5 | E5/1.5! D5/.5 G4/5 A4/.5 C5/.5 | E5/1.5! D5/.5 C5/1 A4/1 | D5/1.5 C#5/1.5 A4/.5 C5/.5 |" \
            "E5/1.5! D5/.5 G4/2 | -/1 A4/1 G4/.5 A4/.5 C5/1 | D5/1.5 Bb4/.5 A4/1.5 G4/.5 | A4/2.5 G4/1.5"
    s.play("theme", rhodes, line(first, 15, 0.62, beats=33))
    again = "A4/.5 C5/.5 | E5/1.5! D5/.5 G4/5 A4/.5 C5/.5 | E5/1.5! G5/.5 F5/1 D5/1 | E5/1.5 C#5/1.5 A4/.5 C5/.5 |" \
            "E5/1.5! D5/.5 G4/2 | -/1 A4/1 C5/.5 D5/.5 E5/1 | F5/1.5 D5/.5 E5/1.5 D5/.5 | C5/2.5 A4/.5 C5/.5 -/.5"
    s.play("theme", rhodes, line(again, 79, 0.66, beats=33))
    # The last time it is said, the fifth note is left for the listener.
    s.play("theme", rhodes, line("E5/1.5 D5/.5 G4/5 A4/.5? C5/.5? | E5/2? D5/2? | -/4", 112, 0.5, beats=16))
    answers = [(16, "-/4 | -/1 C6/.5? A5/.5 E5/1 G5/1"), (28, "-/2 E5/.5? G5/.5 Bb5/1"), (36, "-/2 E5/.5? A5/.5 G5/1"),
               (44, "-/1 E5/.5? G5/.5 D6/1 Bb5/1"), (84, "-/1 C6/.5? A5/.5 E5/1 B5/1"), (92, "-/2 F5/.5? Bb5/.5 A5/1"), (112, "-/4 | -/1 C6/.5? A5/.5 G5/2")]
    for start, text in answers:
        s.play("vibes", vibraphone, line(text, start, 0.45))
    middle = "Bb5/1.5 A5/.5 F5/1 D5/1 | E5/2.5 D5/.5 C5/1 | G5/1.5 E5/.5 C5/1 E5/1 | F#5/2 Eb5/1 C5/1 |" \
             "Bb5/1 C6/.5 D6/1.5! Bb5/1 | Db6/1.5! Bb5/.5 G5/2 | E5/1 G5/1 F#5/1 Eb5/1 | D5/2 C#5/2"
    s.play("vibes", vibraphone, line(middle, 48, 0.62, beats=32))
    s.play("vibes", vibraphone, line("D5/1.5? C5/.5? A4/1? F4/1? | G4/2.5? E4/1.5? | E5/1.5? C5/.5? A4/2? | A4/2? F#4/2? | D5/2? F5/2? | F5/2? Db5/2? | C5/2? C5/2? | Bb4/2? A4/2?", 48, 0.4, beats=32))
    s.play("bass", upright, [(8, 38, 3.6, 0.6), (12, 41, 3.4, 0.6)] + walk(song[4:-1], 0.35, dice=s.dice) + [(124, 38, 4, 0.7), (124, 26 + 7, 4, 0.35)], 0.011, 0.012)
    brushes(s, "brushes", 8, 29)
    t = np.arange(len(s.strip("keys"))) / RATE
    shimmer = 1 - 0.2 * (0.5 + 0.5 * np.sin(TAU * 4.1 * t))
    s.strips["keys"] = s.strips["keys"] * shimmer
    s.strips["theme"] = s.strips["theme"] * shimmer
    x = s.mix({"keys": 0.42, "theme": 0.62, "vibes": 0.4, "bass": 0.5, "brushes": 0.085})
    return surface(hall(np.tanh(x * 0.5) * 2, 1.7, 0.3, 3000), 1.2)


def bossa_empty_pool():
    s = Score(208, 118, tail=5, slowing=[(200, 118), (208, 92)], seed=11)
    a = "Am9 | D9 | Gmaj9 | Cmaj9 | F#m7b5 | B7b9 | Em9 | E7b9"
    a2 = "Am9 | D9 | Gmaj9 | Cmaj9 | F#m7b5 | B7b9 | Em9 | Em9"
    b = "Cmaj9 | Cm6 | Bm7 | E7b9 | Am9 | D9 | Gmaj9 | F#m7b5 B7b9"
    song = changes("Am9 | D9 | Gmaj9 | B7b9 |" + "|".join([a, a2, b, a, a2, "Am9 | D9 | Gmaj9 | Cmaj9 | Am9 | D9 | Gmaj9 | Gmaj9"]))
    for start, notes, length in voicings(song, 55, 71):
        side = int(start / 4) % 2
        beats = [(0, 1.3, 1), (1.5, 1.3, 0.8), (3, 0.9, 0.95)] if side == 0 else [(1, 1.3, 0.85), (2.5, 1.4, 0.95)]
        if start >= 204:
            beats = [(0, 4, 1)]
        s.chords("guitar", nylon, [(start, notes, length)], beats, 0.55, 0.007, 0.006)
    s.play("bass", upright, [n for start, name, length in song for n in bossa_bass(start, name, length)], 0.007)
    tune = "C4/3 B3/.5 A3/.5 | E4/2.5 -/.5 F#4/1 | D4/3 B3/1 | E4/1.5 D4/.5 B3/2 | A3/1.5 C4/.5 E4/2 | D#4/2.5 C4/.5 B3/1 | G3/3 F#3/1 | G#3/2 B3/1 D4/1 |"
    tune2 = "C4/3 D4/.5 E4/.5 | F#4/2.5! E4/.5 C4/1 | D4/1.5 F#4/.5 B4/2! | A4/1.5 G4/.5 E4/2 | E4/1.5 C4/.5 A3/2 | B3/1.5 D#4/.5 F#4/2 | E4/3 B3/1 | G3/3 -/1"
    bridge = "-/1 G4/1 E4/1 G4/1 | A4/1.5! G4/.5 Eb4/2 | -/1 F#4/1 D4/1 F#4/1 | G#4/1.5! F4/.5 D4/2 | -/1 E4/1 C4/1 E4/1 | F#4/1.5 E4/.5 C4/2 | B3/3 A3/1 | A3/2 D#4/2"
    clarinet_line(s, "clarinet", line(tune + tune2, 16, 0.7, beats=64) + line(bridge, 80, 0.75, beats=32)
            + line(tune2, 144, 0.75, beats=32)
            + line("C4/3 D4/.5 E4/.5 | F#4/3 E4/1 | D4/6 -/2 | C4/3 D4/.5 E4/.5 | F#4/2 A4/2 | B4/7? -/1", 176, 0.6, beats=32), breath=0.03)
    # The guitarist takes the tune up an octave while the clarinet rests.
    s.play("solo", nylon, line(tune, 112, 0.85, up=12, beats=32), 0.012)
    s.play("solo", nylon, line("E5/4? | F#5/2? E5/2? | D5/4? | D#5/4?", 0, 0.7, beats=16), 0.012)
    for eighth in np.arange(16, 204, 0.5):
        s.put("shaker", hat(0.24 if eighth % 1 else 0.13, 0.045 if eighth % 1 else 0.03), s.when(eighth) + s.dice.normal(0, 0.004), s.dice.normal(1, 0.1))
    for bars in range(16, 200, 8):
        for beat in (0, 1.5, 3, 5, 6.5):
            s.put("rim", rim(0.4), s.when(bars + beat) + s.dice.normal(0, 0.004))
    x = s.mix({"guitar": 0.36, "bass": 0.42, "clarinet": 0.5, "solo": 0.4, "shaker": 0.05, "rim": 0.055})
    x = hall(x, 2.6, 0.32, 5200, 0.03, 0.5)
    far = silence(s.length)
    drop = decay(band(noise(1.4), 350, 3800), 1.1, 0.03) + 0.6 * decay(sine(slide(140, 60, 1.4, 0.5), 1.4), 0.3)
    for k in range(9):
        plip = decay(sine(slide(500 + 90 * k, 1100 + 60 * k, 0.07), 0.07), 0.06)
        drop[int((0.35 + 0.09 * k) * RATE):][: len(plip)] += plip * 0.12
    at = int(s.when(189) * RATE)
    far[at:at + len(drop)] += drop * 0.13
    return surface(x + hall(far, 3.2, 1.2, 4500, 0.05), 1.0)


def bossa_bass(start, name, length):
    under, _, kind = chord(name)
    low = 28 + (under - 4) % 12
    fifth = low + (6 if 6 in kind else 7)
    if length < 4:
        return [(start, low, 1.3, 0.75), (start + 1.5, low, 0.45, 0.5)]
    return [(start, low, 1.4, 0.8), (start + 1.5, fifth, 0.45, 0.5), (start + 2, fifth, 1.4, 0.75), (start + 3.5, low, 0.45, 0.5)]


def coat_check_waltz():
    s = Score(153, 84, tail=4, slowing=[(66, 84), (84, 74), (87, 84), (138, 84), (153, 56)], seed=21)
    a = "Em | Em7 | Cmaj7 | B7 | Em | Am | D7 | G | C | Am6 | Em | Em7 | F#m7b5 | B7b9 | Em | Em"
    b = "G | Gmaj7 | Em7 | A7 | Am7 | D7 | G | B7b9"
    tune = "B4/2 E5/1 | D5/2 B4/1 | E5/1.5! D5/.5 C5/1 | B4/3 | B4/1 E5/1 G5/1! | F#5/1.5 E5/.5 C5/1 | D5/1 F#5/1 A5/1! | G5/3 |" \
           "E5/2 G5/1 | F#5/2 E5/1 | G5/2! F#5/1 | E5/2 B4/1 | A4/1 C5/1 E5/1 | D#5/2 F#5/1 | E5/3"
    middle = "D5/2 B4/1 | D5/2 F#5/1 | G5/1.5! F#5/.5 E5/1 | C#5/3 | C5/1 E5/1 A5/1! | G5/1.5 F#5/.5 D5/1 | B4/3 | D#5/2 F#5/1"
    intro = changes("Em | Am6 | Em | B7b9", 3)
    rise = [(beat + 87, name, length) for beat, name, length in changes(a[: a.rindex("| Em |")] + "| Em | Am6 | Em | B7b9 | Em | Em | Em", 3)]
    first = [(beat + 12, name, length) for beat, name, length in changes(a + "|" + b, 3)]
    for part, up in ((intro + first, 0), (rise, 1)):
        for beat, name, length in part:
            under, _, kind = chord(name)
            root = 40 + (under - 4) % 12 + up
            s.play("piano", grand, [(beat, root - 12, 2.4, 0.5), (beat, root, 1.4, 0.3)])
        s.chords("piano", grand, [(at, [n + up for n in notes], length) for at, notes, length in voicings(part, 55, 69, 3, False)],
                [(1, 0.55, 1.0), (2, 0.5, 0.8)], 0.26, 0.004)
        under = voicings(part, 55, 71, 3, False)
        for voice in range(3):
            if up:
                part_notes = [(at, notes[voice] + up, length, 0.34) for at, notes, length in under]
            else:
                part_notes = [(at, notes[voice], length, 0.32) for at, notes, length in under if at >= 12]
            bowed(s, "under", part_notes, 3, 0.3, 1700)
    solo = line(tune, 12, 0.7, beats=45) + line("-/3 |" + middle, 57, 0.75, beats=27)
    bowed(s, "melody", solo, 6)
    bowed(s, "melody", line(tune + "| E5/2 F#5/1 | G5/3 | F#5/2 D#5/1 | E5/6", 87, 0.78, 1, beats=60), 7)
    bowed(s, "low", line(tune + "| E5/2 F#5/1 | G5/3 | F#5/2 D#5/1 | E5/6", 87, 0.5, -11, beats=60), 4, bright=1800)
    s.play("vibes", vibraphone, line("B5/1? G5/1? E5/1? | F#5/2? E5/1? | B5/1? G5/1? E5/1? | D#5/3?", 0, 0.45, beats=12))
    s.play("vibes", vibraphone, line("G5/2 F#5/1 | E5/2 B4/1 | A4/1 C5/1 E5/1 | D#5/2 F#5/1 | E5/3 | E5/2 F#5/1 | G5/3 | F#5/2 D#5/1 | E5/3 | E6/3?", 117, 0.6, 1, beats=30))
    # Ticket 41 is called, and nobody comes.
    x = s.mix({"piano": 0.3, "under": 0.26, "melody": 0.6, "low": 0.24, "vibes": 0.24})
    x = hall(x, 1.9, 0.34, 3400)
    # The dancers stop: even the room's echo is let go before the next bar.
    a, b = s.when(84) + 0.12, s.when(87) - 0.02
    t = np.arange(len(x)) / RATE
    hush = np.interp(t, [a, a + 1.0, b - 0.01, b], [1, 0.02, 0.02, 1])
    return surface(x * hush, 1.1)


def last_cab_no_fare():
    s = Score(104, 56, swing=0.62, tail=6, slowing=[(94, 56), (104, 44)], seed=31)
    head = "Cm9 | Abmaj9 | Dm7b5 | G7b9 | Cm9 | Abmaj9 | Dm7b5 G7b9 | Cm9"
    bridge = "Fm9 | Bb13 | Ebmaj9 | Abmaj9 | Dm7b5 | G7b13 | Cm9 | Dm7b5 G7b9"
    song = [(beat + 16, name, length) for beat, name, length in changes(head + "|" + bridge + "| Cm9 | Abmaj9 | Dm7b5 | G7b9 | Cm9 | Dm7b5 G7b9")]
    voiced = voicings(song, 51, 66)
    s.chords("keys", rhodes, voiced, [(0, 3.4, 1.0)], 0.4, 0.035)
    s.chords("keys", rhodes, voiced[2::3], [(2.5, 1.2, 0.6)], 0.32, 0.01)
    trumpet = "-/1 G4/.5 C5/.5 Eb5/2! | D5/.5 C5/.5 G4/2.5 -/.5 | -/1 F4/.5 Ab4/.5 C5/1 Bb4/.5 Ab4/.5 | B4/.75 Ab4/.25 G4/2 -/1 |" \
              "Eb5/1.5! D5/.5 G4/1 -/1 | C5/1 Eb5/.5 G5/1.5! -/1 | F5/1 Eb5/.5 D5/.5 C5/1 Ab4/1 | B4/1.5 Ab4/.5 G4/1 -/1 |" \
              "-/1 G4/.5 C5/.5 Eb5/1 F5/.5 Gb5/.5 | F5/.5 Eb5/.5 C5/2 -/1 | -/.5 D5/.5 F5/.5 Ab5/.5! G5/.5 F5/.5 D5/.5 B4/.5 | C5/2.5 -/1.5 |" \
              "-/2 Ab4/.5 C5/.5 Eb5/1 | D5/2 -/1 F4/.5 Bb4/.5 | D5/1.5! C5/.5 Bb4/1 G4/1 | C5/2 -/2 |" \
              "-/.5 F5/.5 Eb5/.5 D5/.5 C5/.5 Bb4/.5 Ab4/1 | G4/.5 B4/.5 Eb5/1.5! D5/.5 -/1 | Eb5/.5 D5/.5 C5/.5 Bb4/.5 G4/1 -/1 | -/4 |" \
              "-/1 G4/.5 C5/.5 Eb5/2! | D5/.5 C5/.5 G4/2 -/1 | -/1 F4/.5 Ab4/.5 C5/1.5 Bb4/.5 | Ab4/.5 G4/2.5 -/1 | -/1 G4/.5? C5/.5? Eb5/2? | D5/1? C5/1? B4/2?"
    trumpet_line(s, "trumpet", line(trumpet, 0, 0.72, beats=104))
    s.play("bass", upright, walk(song[:-2], 0.25, dice=s.dice) + [(100, 38, 1.8, 0.6), (102, 31, 2, 0.6)], 0.012, 0.015)
    brushes(s, "brushes", 16, 21, loud=0.9)
    x = s.mix({"trumpet": 0.55, "keys": 0.33, "bass": 0.45, "brushes": 0.075})
    x = hall(x, 2.2, 0.36, 3600, 0.025)
    # Rain on the windows, a long way off.
    return surface(x + band(noise(s.length), 1500, 6000)[: len(x)] * 0.005, 1.3)


def thirds(notes, down=2, seventh=11):
    """The same tune, two steps lower in the white-key scale, or with a `seventh` of 10, B flat."""
    scale = [n for n in range(24, 108) if n % 12 in (0, 2, 4, 5, 7, 9, seventh)]
    return [(b, scale[scale.index(n) - down], l, v * 0.8) for b, n, l, v in notes]


def bird(notes, lift=24, wild=1.0, tempo=0.13, seed=1):
    """A whistle that may or may not be singing the tune."""
    dice = np.random.default_rng(seed)
    out = []
    for note in notes:
        n = int(tempo * dice.uniform(0.85, 1.3) * RATE)
        u = np.linspace(0, 1, n)
        bend = wild * dice.choice([-1, 1]) * 5 * u ** 1.5 + wild * 1.2 * np.sin(TAU * 6 * u)
        f = hertz(note + lift) * 2 ** (bend / 12)
        out += [np.sin(TAU * np.cumsum(f) / RATE) * np.sin(np.pi * u) ** 1.5, np.zeros(int(dice.uniform(0.02, 0.05) * RATE))]
    return np.concatenate(out)


def moth_lagoon():
    s = Score(144, 76, tail=5, slowing=[(136, 76), (144, 62)], seed=41)
    form = "Fmaj7#11 | Fmaj7#11 |" + "|".join(["Fmaj7#11 | G7/F | Fmaj7#11 | G7/F | Dm9 | Em7 | Fmaj7#11 | G7/F"] * 2
            + ["Dm9 | Am7 | Dm9 | Am7 | Bbmaj7#11 | Bbmaj7#11 | Gm9 | C13"] + ["Fmaj7#11 | G7/F | Fmaj7#11 | G7/F | Dm9 | Em7 | Fmaj7#11 | Fmaj7#11 | Fmaj7#11 | Fmaj7#11"])
    song = changes(form)
    for start, notes, _ in voicings(song, 57, 74):
        order = [0, 2, 1, 3, 2, 1, 3, 1]
        s.play("vibes", vibraphone, [(start + i * 0.5, notes[k % len(notes)], 0.9, 0.5 if i in (0, 3, 6) else 0.32) for i, k in enumerate(order)], 0.007)
    s.play("bass", upright, [n for start, name, _ in song for n in
            [(start, 29 + (chord(name)[0] - 5) % 12, 2.4, 0.75), (start + 2.5, 29 + (chord(name)[0] - 5) % 12 + 7, 0.9, 0.5), (start + 3.5, 29 + (chord(name)[0] - 5) % 12, 0.5, 0.45)]])
    for bar in range(0, 142, 4):
        s.play("drums", hand_drum, [(bar + b, n, 0.4, v) for b, n, v in ((0, 41, 0.9), (1, 53, 0.35), (1.5, 48, 0.6), (2.5, 41, 0.7), (3, 53, 0.4), (3.5, 48, 0.55))], 0.007)
        if bar % 16 == 12:
            s.play("drums", hand_drum, line("F3/.25 F3/.25 C3/.5", bar + 3, 0.5))
    tune = "C5/1.5! B4/.5 A4/2 | D5/3 -/1 | E5/1! D5/.5 C5/.5 A4/2 | B4/3 -/1 | A4/1 C5/1 E5/1.5! D5/.5 | B4/1.5 G4/.5 B4/2 | C5/1.5 B4/.5 A4/1 E4/1 | G4/3 -/1"
    again = "C5/1.5! B4/.5 A4/2 | D5/3 -/1 | E5/1! G5/.5 E5/.5 C5/2 | D5/3 -/1 | F5/1 E5/1 C5/1.5 A4/.5 | B4/1.5 D5/.5 E5/2 | C5/1.5 B4/.5 A4/1 G4/1 | A4/3 -/1"
    other = "-/1 F4/.5 A4/.5 C5/1 E5/1 | D5/1.5 C5/.5 A4/2 | -/1 F4/.5 A4/.5 C5/1 E5/1 | G5/1.5! E5/.5 C5/2"
    flat = "D5/1.5 E5/.5 F5/2 | E5/1.5 D5/.5 C5/2 | Bb4/1.5 A4/.5 D5/2 | E5/1 D5/1 C5/1 -/1"
    lead = line(tune, 8, 0.7, beats=32) + line(again, 40, 0.75, beats=32) + line(other, 72, 0.7, beats=16)
    end = line(tune, 104, 0.7, beats=32)
    clarinet_line(s, "clarinet", lead + line(flat, 88, 0.72, beats=16) + end)
    clarinet_line(s, "second", [n for n in thirds(lead) if n[0] >= 40] + thirds(line(flat, 88, 0.7), seventh=10) + thirds(end), 0.015)
    birds = silence(s.length)
    motif = [pitch(n) for n in ("C5", "B4", "A4", "D5")]
    # Wild at first. By the end they have learned it.
    spots = [(3, 1), (13.5, 1), (22, 1), (31, 0.9), (39, 0.8), (54, 0.65), (62.5, 0.5), (78, 0.4), (87, 0.3), (101, 0.18), (109, 0.1), (117, 0.05), (125, 0.0), (133, 0.0), (138, 0.0), (143, 0.0)]
    for k, (beat, wild) in enumerate(spots):
        dice = np.random.default_rng(k)
        notes = [m + int(round(wild * dice.integers(-7, 8))) for m in motif[: 4 if wild < 0.7 else dice.integers(2, 6)]]
        call = bird(notes, 24, wild, 0.12 + 0.16 * (1 - wild), k)
        i = int(s.when(beat) * RATE)
        n = min(len(call), len(birds) - i)
        birds[i:i + n] += call[:n] * dice.uniform(0.5, 1)
    t = np.arange(len(birds)) / RATE
    wave = np.clip(np.sin(TAU * t / 9.5 - 1.2) * 0.6 + 0.4 + 0.15 * np.sin(TAU * t / 6.1), 0.08, 1) ** 1.8
    surf = band(noise(s.length), 250, 3200, 1)[: len(t)] * wave
    x = s.mix({"vibes": 0.38, "bass": 0.4, "drums": 0.3, "clarinet": 0.42, "second": 0.27})
    x += birds * 0.09 + surf * 0.055
    return surface(hall(x, 2.4, 0.34, 4200), 0.9)


def chorale():
    """(soprano, bass, chord, beats): the inner voices are found, obeying the old rules."""
    outline = [("Bb4", "G3", "Gm", 1), ("A4", "F#3", "D", 1), ("G4", "G3", "Gm", 1), ("G4", "Eb3", "Cm", 1), ("F#4", "D3", "D", 2.5),
               ("Bb4", "G3", "Gm", 1), ("C5", "Eb3", "Cm", 1), ("A4", "F3", "F", 1), ("Bb4", "Bb2", "Bb", 2.5),
               ("Bb4", "Eb3", "Eb", 1), ("C5", "A3", "F", 1), ("D5", "G3", "Gm", 1.5), ("Eb5", "C3", "Cm", 0.5), ("D5", "Bb2", "Gm", 1), ("A4", "D3", "D", 2.5),
               ("Bb4", "G3", "Gm", 1), ("C5", "C3", "Am7b5", 1), ("A4", "D3", "D", 1), ("G4", "Eb3", "Eb", 1.5), ("G4", "C3", "Cm", 1), ("G4", "D3", "Gm", 1), ("F#4", "D3", "D", 1.5)]
    options = []
    for top, low, name, _ in outline:
        _, root, kind = chord(name)
        tones = {(root + k) % 12 for k in kind}
        top, low = pitch(top), pitch(low)
        found = [(top, a, t, low) for a in range(55, top) for t in range(max(48, low), a)
                 if a % 12 in tones and t % 12 in tones and top - a <= 12 and a - t <= 12
                 and {(root + kind[1]) % 12, root} <= {n % 12 for n in (top, a, t, low)}]
        options.append(found)
    costs = [{v: (abs(v[1] - 64) * 0.1, None) for v in options[0]}]
    for found in options[1:]:
        row = {}
        for v in found:
            best = (1e9, None)
            for u, (cost, _) in costs[-1].items():
                move = abs(v[1] - u[1]) + abs(v[2] - u[2]) + 2 * (len({n % 12 for n in v}) < 3)
                for i in range(4):
                    for j in range(i + 1, 4):
                        if (u[i] - u[j]) % 12 == (v[i] - v[j]) % 12 and (u[i] - u[j]) % 12 in (0, 7) and u[i] != v[i]:
                            move += 40
                if cost + move < best[0]:
                    best = (cost + move, u)
            row[v] = best
        costs.append(row)
    path = [min(costs[-1], key=lambda v: costs[-1][v][0])]
    for row in reversed(costs[1:]):
        path.append(row[path[-1]][1])
    return [(v, beats) for v, (_, _, _, beats) in zip(reversed(path), outline)]


def evening_office():
    s = Score(66, 50, tail=26, slowing=[(56, 50), (66, 36)], seed=51)
    flutes = ((1, 1.0), (2, 0.25))
    full = ((1, 1.0), (2, 0.6), (3, 0.16), (4, 0.3), (6, 0.08), (8, 0.06))
    pedal = ((0.5, 0.6), (1, 1.0), (2, 0.3), (3, 0.1))
    at = 2.0
    s.play("organ", lambda n, d, v: pipes(n, d, v, pedal), [(0, 43, 2.0, 0.5)], 0)
    for verse, stops, loud in ((0, flutes, 0.5), (1, full, 0.75)):
        for v, beats in chorale():
            held = beats - (0.35 if beats >= 2 else 0.0)
            stretch = 0.02 if beats < 2 else 0.0
            for voice, note in enumerate(v):
                # Nobody's four fingers land together.
                make = (lambda n, d, x: pipes(n, d, x, pedal)) if voice == 3 else (lambda n, d, x: pipes(n, d, x, stops))
                s.play("organ", make, [(at + stretch * voice, note, held, loud * (1.15 if voice == 0 else 1.0))], 0.012)
            if verse and beats >= 1:
                s.play("organ", lambda n, d, x: pipes(n, d, x, pedal), [(at, v[3] - 12, held, 0.5)], 0.01)
            at += beats
    end = s.when(at) + 0.1
    for note in (67, 62, 58, 55, 43):
        s.put("organ", pipes(note, 20, 0.7, full if note > 50 else pedal), end)
    # The pipe that is not counted.
    s.put("low", ease(pipes(31, 20.6, 1.0, ((1, 1.0), (2, 0.8), (3, 0.35)), 0.02, drift=0.9), 1.5, 0.5), end)
    n = min(int((end + 24.5) * RATE), len(s.strip("organ")))
    x = s.mix({"organ": 0.5}) + s.strip("low") * 0.36
    wind = band(noise(s.length), 200, 1500)[: len(x)] * 0.004
    return surface(hall(x + wind, 4.0, 0.55, 2600, 0.04)[:n], 0.9)


def small_hours_tock():
    slowing = [(48, 84), (72, 62), (84, 44), (91, 24), (93, 13)]
    s = Score(94, 88, tail=11.5, slowing=slowing, lead=4.6, seed=61)
    tune = "E6/2 D6/1 | C6/2 G5/1 | A5/1 C6/1 E6/1 | D6/3 | E6/2 D6/1 | C6/2 Ab5/1 | G5/1 B5/1 D6/1 | C6/3 |" \
           "G6/2 F6/1 | E6/2 C6/1 | F6/1 E6/1 D6/1 | G5/3 | Ab5/1 C6/1 F6/1 | E6/2 C6/1 | D6/1 B5/1 G5/1 | C6/3"
    under = ["C4 G4 E5", "E4 G4 C5", "F4 A4 C5", "G4 B4 D5", "C4 G4 E5", "F4 Ab4 C5", "G4 D5 F5", "C4 G4 E5",
             "E4 G4 C5", "A4 C5 E5", "D4 A4 F5", "G4 B4 F5", "F4 Ab4 C5", "C4 G4 E5", "G4 D5 F5", "C4 E5 G4"]
    notes = line(tune, 0, 0.75, beats=48) + line(tune, 48, 0.75, beats=48)
    for bar in range(32):
        notes += [(bar * 3 + k, pitch(n), 1, 0.4 if k else 0.5) for k, n in enumerate(under[bar % 16].split())]
    # It has breath for most of the second time through.
    notes = [n for n in notes if n[0] <= 91]
    s.play("box", tines, notes, 0.005)
    stop = s.when(91) + 6.2
    for i, name in enumerate(("E6", "D6", "B5")):
        s.put("box", tines(pitch(name), 1, 0.6 - 0.1 * i), stop + (0, 1.05, 2.5)[i])
    # Winding, then the little governor turning.
    for turn in range(3):
        for tooth in range(11):
            click = decay(band(noise(0.03), 1800, 7000), 0.018) + 0.6 * decay(sine(2300 + 40 * tooth, 0.03), 0.02)
            s.put("gears", ease(click, 0.0008, 0.005), 0.25 + turn * 1.25 + tooth * 0.075, 0.5 + 0.03 * tooth)
    for tick in np.arange(0, 91, 0.25):
        s.put("gears", ease(decay(band(noise(0.012), 3000, 9000), 0.008), 0.0008, 0.003), s.when(tick), 0.07 * s.dice.uniform(0.5, 1.3))
    x = s.mix({"box": 0.5}) + s.strip("gears") * 0.32
    return surface(hall(x, 0.9, 0.22, 5000), 1.4)[: int((stop + 6) * RATE)]


def phaser(x, rate=0.21):
    """Four notches that drift up and down, done in short overlapping pieces."""
    size, hop = 4096, 1024
    window = np.hanning(size + 1)[:-1]
    frames = np.lib.stride_tricks.sliding_window_view(np.pad(x, (size, size)), size)[::hop]
    freqs = np.fft.rfftfreq(size, 1 / RATE)[None, :]
    centre = 700 * 2 ** (1.4 * np.sin(TAU * rate * np.arange(len(frames)) * hop / RATE))[:, None]
    turn = ((1 - 1j * freqs / centre) / (1 + 1j * freqs / centre)) ** 4
    pieces = np.fft.irfft(np.fft.rfft(frames * window) * 0.5 * (1 + 0.85 * turn), size) * window
    out = np.zeros(len(frames) * hop + size)
    for k in range(4): # Every fourth piece doesn't overlap, so they can be laid together.
        part = pieces[k::4]
        flat = part.reshape(-1)
        out[k * hop:k * hop + len(flat)] += flat
    return out[size:size + len(x)] / 1.5


def both_lanes():
    s = Score(200, 104, swing=0.52, tail=1.5, seed=71)
    riff = [(0, "E2", .7, 1), (.75, "E2", .2, .6), (1.5, "G2", .45, .8), (2, "A2", .45, .8), (2.5, "B2", .9, .95), (3.5, "D3", .4, .75),
            (4, "E2", .7, 1), (4.75, "E2", .2, .6), (5.5, "D3", .45, .8), (6, "B2", .45, .8), (6.5, "A2", .45, .75), (7, "G2", .45, .8), (7.5, "D2", .4, .8)]
    chords_of = {0: "Em9", 1: "Em9", 2: "Cmaj9", 3: "Em9", 4: "Am9", 5: "Em9"}
    shift = {"Em9": 0, "Cmaj9": -4, "Am9": 5}
    plan = [0, 0, 1, 1, 0, 0, 2, 3, 0, 0, 2, 3, 4, 4, 5, 5, 0, 0, 2, 3, 4, 5, 0, 0, 0] # Two bars each.
    for k, which in enumerate(plan):
        name, start = chords_of[which], k * 8
        for b, n, l, v in riff:
            note = pitch(n) + shift[name]
            if name == "Cmaj9" and n in ("G2", "D3", "D2"): # Keeps the riff inside the key.
                note = {"G2": 40, "D3": 35, "D2": 31}[n]
            s.play("bass", electric_bass, [(start + b, note, l, v * 0.85)], 0.004)
        if k >= 1:
            for beat in range(8):
                if beat % 4 in (0,) or beat == 6:
                    s.put("drums", dry_kick(0.95 if beat % 4 == 0 else 0.7), s.when(start + beat + (0.5 if beat == 6 else 0)))
                if beat % 2 == 1:
                    s.put("drums", dry_snare(0.55 * s.dice.normal(1, 0.05)), s.when(start + beat) + 0.006)
                for sixteenth in range(4):
                    force = (0.3, 0.1, 0.22, 0.12)[sixteenth] * s.dice.normal(1, 0.12)
                    s.put("hats", hat(force, 0.035 if sixteenth != 2 else 0.05), s.when(start + beat + sixteenth / 4) + s.dice.normal(0, 0.003))
        if k % 4 == 3:
            for beat, force in ((7.25, 0.3), (7.5, 0.4), (7.75, 0.5)):
                s.put("drums", dry_snare(force), s.when(start + beat))
        voiced = voicings([(start, name, 8)], 57, 72)
        if k >= 2:
            rhythm = [(0.5, 0.3, 1), (2.75, 0.2, 0.7), (4.5, 0.3, 0.95), (5.25, 0.2, 0.6), (6.5, 0.9, 0.8)] if k % 2 else [(0.5, 0.3, 1), (3.75, 0.4, 0.85), (6.5, 0.6, 0.8)]
            s.chords("stabs", rhodes, voiced, rhythm, 0.62, 0.002, 0.004)
        if k % 2 == 0 and k >= 2 and k + 1 < len(plan):
            # Something comes the other way, fills the car with light, and is gone.
            top = voicings([(start, name, 16)], 52, 71)[0][1]
            begin, long = s.when(start), s.when(start + 16) - s.when(start)
            u = np.linspace(0, 1, int(long * RATE))
            swell = np.exp(-((u - 0.62) / 0.16) ** 2)
            t = np.arange(len(u)) / RATE
            # The pitch falls a shade as it passes, as it should.
            bend = 2 ** (-0.25 / 12 * (1 / (1 + np.exp(-(u - 0.62) * 40)) - 0.5))
            pad = np.zeros(len(u))
            for note in top:
                for detune in (0.996, 1.003):
                    turn = np.cumsum(hertz(note) * detune * bend) / RATE
                    pad += sum(np.sin(TAU * h * turn) / h for h in (1, 2, 3, 4, 5, 6))
            s.put("pad", (band(pad, None, 900, 1) * (1 - swell) + band(pad, None, 3800, 1) * swell) * swell, begin)
    licks = [(40, "-/1 B4/.5 D5/.5 E5/1.5 D5/.5 | B4/.5 A4/.5 G4/1 A4/2"), (72, "-/1 E5/.5 G5/.5 A5/1.5 G5/.5 | E5/.5 D5/.5 B4/3"),
             (104, "E5/1.5 D5/.5 C5/1 A4/1 | C5/.5 D5/.5 E5/3"), (136, "-/1 B4/.5 D5/.5 E5/1.5 D5/.5 | B4/.5 A4/.5 G4/1 A4/2"), (168, "-/1 E5/.5 G5/.5 A5/1.5 G5/.5 | E5/.5 D5/.5 B4/3")]
    for start, text in licks:
        s.play("lead", rhodes, line(text, start, 0.75, beats=8), 0.006)
        s.play("lead", rhodes, line(text, start + 8, 0.45, beats=8), 0.006)
    s.strips["stabs"] = phaser(s.strips["stabs"])
    x = s.mix({"bass": 0.5, "drums": 0.42, "hats": 0.12, "stabs": 0.3, "pad": 0.3, "lead": 0.34})
    road = band(noise(s.length), 60, 400, 1)[: len(x)] * 0.02
    x = hall(np.tanh((x + road) * 0.6) / 0.6, 0.7, 0.14, 4500)
    # It does not arrive. It gets too far away to hear.
    t = np.arange(len(x)) / RATE
    return surface(x * np.clip((s.when(200) - t) / 9, 0, 1) ** 1.3, 0.8)


def rain_one_note():
    seconds = 118
    s = Score(4, 60, tail=seconds - 4, seed=81)
    t = np.arange(int(s.length * RATE)) / RATE
    slow = np.interp(t, np.arange(0, seconds + 6, 5), s.dice.uniform(0.8, 1.15, len(np.arange(0, seconds + 6, 5))))
    wash = band(noise(s.length), 350, 9000, 1) * 0.5 + band(noise(s.length), 90, 500, 1) * 0.9
    # Drops on the flat roof: thousands of small ones, some large.
    drops = np.zeros(len(t))
    for count, low, high, size in ((26000, 1800, 9000, 0.7), (5200, 700, 3000, 1.0), (900, 250, 1100, 1.6)):
        ticks = np.zeros(len(t))
        ticks[s.dice.integers(0, len(t), count)] = s.dice.exponential(1, count) * s.dice.choice([-1, 1], count)
        drops += band(ticks, low, high) * size
    x = (wash * 0.05 + drops * 0.11) * slow
    at = 1.3
    while at < seconds - 1: # The gutter.
        f = s.dice.uniform(700, 1250)
        plink = decay(sine(slide(f, f * 1.5, 0.09), 0.09), 0.07, 0.003) + 0.3 * decay(band(noise(0.09), 1500, 5000), 0.02)
        i = int(at * RATE)
        x[i:i + len(plink)] += plink[: len(x) - i] * s.dice.uniform(0.03, 0.09)
        at += s.dice.choice([0.42, 0.85, 0.87, 1.3]) * s.dice.uniform(0.9, 1.1)
    roll = band(noise(9), 28, 130) * np.interp(times(9), [0, 0.7, 1.6, 2.4, 4, 9], [0, 1, 0.5, 0.85, 0.35, 0]) ** 1.5
    i = int(47 * RATE)
    x[i:i + len(roll)] += roll * 0.55
    keys, at, last = silence(s.length), 8.0, 0
    while at < 112:
        note = 50 if last == 6 else 57 # Once, near the end, it is a fifth lower.
        sound = rhodes(note, 5.5, 0.4)
        i = int(at * RATE)
        n = min(len(sound), len(keys) - i)
        keys[i:i + n] += sound[:n]
        at += s.dice.uniform(11, 19)
        last += 1
    return surface(x + hall(keys, 2.4, 0.5, 2200) * 0.05, 0.5)


def know_your_equipment():
    out = silence(104)

    def put(x, at, loud=1.0):
        i = int(at * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n] * loud

    def jingle(at, up=0, last=True):
        for k, notes in enumerate(("C5 E5 G5", "F5 A5 C6", "G5 B5 D6")):
            for j, name in enumerate(notes.split()):
                put(vibraphone(pitch(name) + up, 0.5, 0.6), at + k * 0.34 + j * 0.012, 0.34)
        if last:
            put(vibraphone(pitch("C6") + up, 1.2, 0.7), at + 1.02, 0.45)
            put(upright(pitch("C3") + up, 0.8, 0.6), at + 1.02, 0.4)
        put(upright(pitch("C3") + up, 0.3, 0.6), at, 0.4)

    def side(x, delay, dull):
        """On one speaker a side can only be suggested: by the wall it bounces from."""
        late = np.concatenate([np.zeros(int(delay * RATE)), x])[: len(x)]
        return band(x + 0.35 * late, None, dull, 1)

    tone = lambda seconds, f=440.0: ease(sine(f, seconds), 0.03, 0.06)
    jingle(0.3)
    put(side(tone(6), 0.0009, 9000), 3.0, 0.2)
    jingle(9.8)
    put(side(tone(6), 0.0004, 3000), 12.4, 0.2)
    jingle(19.2)
    put(tone(6), 21.8, 0.25)
    jingle(28.6, 2)
    sweep = sine(60 * (8000 / 60) ** np.linspace(0, 1, int(19 * RATE)), 19)
    put(ease(sweep, 0.1, 0.1), 31.4, 0.2)
    jingle(51.2, 2)
    # Footsteps of a click, from one side of the room to the other and nearly back.
    for k in range(22):
        across = k / 15 if k <= 15 else (30 - k) / 15
        click = decay(band(noise(0.03), 1200 - 500 * across, 7000 - 4200 * across), 0.018) + 0.5 * decay(sine(1500 - 500 * across, 0.03), 0.02)
        put(hall(np.concatenate([click, silence(0.35)]), 0.35, 0.15 + 0.5 * across), 54.2 + k * 0.5, 0.5)
    jingle(66.0, 5)
    for k in range(6):
        white = np.fft.rfft(noise(0.9))
        pink = np.fft.irfft(white / np.sqrt(np.arange(len(white)) + 40))
        put(ease(pink / np.abs(pink).max(), 0.02, 0.05), 68.8 + k * 1.5, 0.3)
    jingle(78.4, 5, last=False)
    # Band 4 is behind you.
    n = int(21 * RATE)
    fade = np.interp(times(21), [0, 3, 17, 21], [0, 1, 1, 0])
    behind = (sine(220, 21) + sine(220.31, 21) + 0.4 * sine(329.2, 21) + 0.4 * sine(329.9, 21)) * fade
    put(behind[:n], 81.6, 0.045)
    return surface(out, 0.8)


def captain_button():
    s = Score(160, 112, swing=0.54, tail=6, slowing=[(148, 112), (152, 86)], seed=91)
    scale = [pitch(n) for n in "G4 A4 B4 C5 D5 E5 F5 G5 A5 B5 C6 D6 E6 F6 G6".split()]
    harmony = ["C", "G", "C", "F", "C", "F", "G", "C", "G", "C"]

    def oompah(start, name, beats=4):
        under, _, _ = chord(name)
        root = 36 + under if under < 9 else 24 + under
        up = voicings([(0, name, 4)], 60, 72, 3, False)[0][1]
        for beat in range(0, beats, 2):
            s.play("bass", nylon, [(start + beat, root if beat % 4 == 0 else root - 5, 0.7, 0.9)], 0.006)
            s.play("comp", nylon, [(start + beat + 1, n, 0.3, 0.5) for n in up], 0.005)
        for beat in range(beats):
            s.put("drums", dry_kick(0.5) if beat % 2 == 0 else brush(0.08, 0.6), s.when(start + beat))

    def climb(start, first):
        for stair in range(10):
            at, k = start + stair * 4, stair + 3
            step = [scale[k], scale[k + 1], scale[k], scale[k - 1], scale[k]]
            tune = [(at + b, n, l, v) for n, (b, l, v) in zip(step, ((0, .5, .8), (.5, .5, .6), (1, .5, .7), (1.5, .5, .6), (2, .9, .85)))]
            s.play("toy", toy_piano, tune, 0.006)
            if not first:
                players.extend([(b, n - 12, l * 0.9, v) for b, n, l, v in tune])
            oompah(at, harmony[stair])
            s.put("knock", block(79, 0.9), s.when(at + 3))
            s.put("knock", block(72, 0.5), s.when(at + 3) + 0.004)
        turn = line("E6/.5 D6/.5 C6/.5 B5/.5 A5/.5 G5/.5 F5/.5 D5/.5 | C5/1 G4/1 C5/1 -/1", start + 40, 0.75, beats=8)
        s.play("toy", toy_piano, turn, 0.006)
        oompah(start + 40, "G")
        oompah(start + 44, "C")

    refrain = "G4/1 C5/1 E5/1.5! C5/.5 | D5/1 B4/1 G4/2 | A4/1 C5/1 F5/1.5! E5/.5 | D5/3 -/1 | G4/1 C5/1 E5/1 G5/1! | A5/1! F5/1 D5/1 F5/1 | E5/1 C5/1 D5/1 B4/1 | C5/2 -/2"
    players = []
    for bar, name in enumerate(("C", "G")):
        oompah(bar * 4, name)
    s.play("toy", toy_piano, line("C5/.5 D5/.5 E5/.5 F5/.5 G5/1 G5/1 | G5/.5 F5/.5 E5/.5 D5/.5 G4/1 -/1", 0, 0.75, beats=8), 0.006)
    climb(8, True)
    for bar, name in enumerate("C G F G C F C C".split()):
        oompah(56 + bar * 4, name)
    players += line(refrain, 56, 0.8, beats=32)
    s.play("toy", toy_piano, thirds_above(line(refrain, 56, 0.45, up=0)), 0.006)
    climb(88, False)
    for bar, name in enumerate("C F G C".split()):
        oompah(136 + bar * 4, name)
    last = "G4/1 C5/1 E5/1 G5/1! | A5/1! F5/1 D5/1 F5/1 | E5/1 C5/1 D5/1 B4/1 | C5/2 -/2"
    players += line(last, 136, 0.85, beats=16)
    s.play("toy", toy_piano, line(last, 136, 0.6, up=12), 0.006)
    clarinet_line(s, "clarinet", sorted(players), breath=0.015)
    # One more than there are stairs.
    s.put("knock", block(77, 0.75), s.when(152) + 3.1)
    s.put("knock", block(70, 0.5), s.when(152) + 3.105)
    x = s.mix({"toy": 0.34, "clarinet": 0.36, "bass": 0.4, "comp": 0.2, "drums": 0.12, "knock": 0.2})
    return surface(hall(x, 0.8, 0.2, 4500), 1.2)[: int((s.when(152) + 6) * RATE)]


def thirds_above(notes):
    return thirds(notes, -2)


def room_four_am():
    seconds = 108
    s = Score(4, 60, tail=seconds - 4, seed=101)
    t = np.arange(int(s.length * RATE)) / RATE
    x = band(noise(s.length), 40, 220, 1) * 0.05 + band(noise(s.length), 200, 2500, 1) * 0.008
    x += (np.sin(TAU * 60 * t) + 0.5 * np.sin(TAU * 120 * t + 1)) * 0.004 * (1 + 0.3 * np.sin(TAU * t / 13))
    x = x[: len(t)]
    far = silence(s.length)

    def put(strip, sound, at, loud):
        i = int(at * RATE)
        n = min(len(sound), len(strip) - i)
        strip[i:i + n] += sound[:n] * loud

    for k in range(int(seconds)): # A clock, two rooms away.
        f = 1500 if k % 2 else 1250
        put(far, ease(decay(sine(f, 0.05), 0.02) + decay(band(noise(0.05), 600, 2500), 0.015), 0.001, 0.01), 0.4 + k * 1.0, 0.1)
    for at in (9.2, 9.9, 11.4, 33.1, 34.6, 37.9, 62.3, 63.0, 95.5): # The radiator, cooling.
        put(x, ease(sum(decay(sine(f, 0.4), d) for f, d in ((2140, 0.12), (3370, 0.08), (5210, 0.05))), 0.001, 0.05), at, 0.011 * s.dice.uniform(0.6, 1.3))
    for at in (21.0, 71.5): # The building settles.
        thud = decay(sine(slide(70, 42, 0.8), 0.8), 0.5, 0.02) + 0.3 * decay(band(noise(0.8), 80, 350), 0.2, 0.01)
        put(far, thud, at, 0.05)

    def creak(long, low, high, loud, at):
        """Wood slipping and catching: a row of small snaps that speeds up and slows."""
        n = int(long * RATE)
        u = np.linspace(0, 1, n)
        rate = low + (high - low) * np.sin(np.pi * u ** 0.7)
        turn = np.cumsum(rate) / RATE
        snaps = np.zeros(n)
        hits = np.flatnonzero(np.diff(np.floor(turn)) > 0)
        snaps[hits] = s.dice.uniform(0.5, 1, len(hits))
        wood = band(snaps, 350, 700) + 0.8 * band(snaps, 900, 1400) + 0.4 * band(snaps, 2000, 3200)
        put(x, ease(wood * np.sin(np.pi * u) ** 0.6, 0.01, 0.03), at, loud)

    creak(0.55, 45, 130, 1.6, 50.0) # One floorboard.
    creak(0.9, 30, 95, 1.7, 80.0) # And a chair takes someone's weight.
    sit = decay(band(noise(0.7), 90, 700), 0.35, 0.06) + 0.5 * decay(sine(slide(85, 55, 0.7), 0.7), 0.3, 0.03)
    put(x, sit, 80.35, 0.055)
    creak(0.35, 60, 80, 0.9, 81.7)
    q = Score(4, 60, tail=seconds - 4, seed=102)
    for note in (38, 50, 57, 62, 65, 72): # Next door, perhaps.
        bowed(q, "strings", [(0, note, 11, 0.5)], 2, 2.2, 1500)
    chord_ = q.strips["strings"][: int(13 * RATE)] * np.interp(times(13), [0, 4.5, 7, 12, 13], [0, 1, 1, 0, 0])
    put(far, chord_, 90.5, 0.0032)
    return x + band(hall(far, 1.6, 0.9, 1500, 0.03), 60, 1800, 1)


ALBUMS = [blue_hour_standing, bossa_empty_pool, coat_check_waltz, last_cab_no_fare, moth_lagoon, evening_office, small_hours_tock, both_lanes,
          rain_one_note, know_your_equipment, captain_button, room_four_am]


# Real records, published in the United States in 1925 or earlier. Under the Music
# Modernization Act such recordings are in the public domain there.

LIBRARY = "https://tile.loc.gov/storage-services/master/mbrsrs/mbrsjukebox/{0}/{0}.wav"
OLD = {
    "three_oclock_1922": (LIBRARY.format("dlc_victor_18940_01_b26729_03"), 0.0, 170, 78),
    "riverboat_shuffle_1924": ("https://archive.org/download/78_riverbeat-shuffle_wolverine-orchestra-carmichael_gbia0009181a/"
                               "Riverbeat%20Shuffle%20-%20Wolverine%20Orchestra%20-%20Carmichael.flac", 0.6, 170, 78),
    "down_hearted_1923": (LIBRARY.format("ucsb_col_a3844_01_80863_05"), 1.6, 170, 78),
    "play_me_slow_1925": (LIBRARY.format("ucsb_col_292d_01_140357_03"), 1.6, 170, 78),
}


def old_record(slug, keep=None):
    """Fetches one, takes off the worst of the dust, and fades it before it runs long."""
    source, start, most, _ = OLD[slug]
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / ("raw" + Path(source).suffix)
        if keep and (Path(keep) / raw.with_stem(slug).name).exists():
            raw = Path(keep) / raw.with_stem(slug).name
        else:
            asked = urllib.request.Request(source, headers={"User-Agent": "asset-fetch/1.0"})
            raw.write_bytes(urllib.request.urlopen(asked, timeout=180).read())
        flat = Path(folder) / "flat.wav"
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", str(start), "-i", str(raw), "-t", str(most), "-ac", "1", "-ar", str(RATE),
                        "-af", "highpass=f=70,adeclick=w=55:o=75:t=3,afftdn=nr=7:nf=-38:tn=1,lowpass=f=7500", "-c:a", "pcm_f32le", str(flat)], check=True)
        x, _ = soundfile.read(flat)
    level = np.sqrt(uniform_filter1d(x ** 2, RATE // 2).clip(0))
    end = np.flatnonzero(level > level.max() * 0.03)[-1] + RATE
    cut = end < len(x)
    x = x[:end].copy()
    x = ease(x, 0.3, 2.0 if cut else 6.0)
    for _ in range(3):
        x = limit(x * 10 ** ((-18.0 - loudness(x)) / 20))
    write(slug, x, RATE, 900_000)


def make(slug):
    finish(slug, globals()[slug]())


def check():
    for path in sorted(MUSIC.glob("*.ogg")):
        x, rate = soundfile.read(path)
        said = subprocess.run(["ffmpeg", "-nostdin", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
        lufs = re.findall(r"I:\s+(-[\d.]+) LUFS", said)[-1]
        top = re.findall(r"Peak:\s+(-?[\d.]+) dBFS", said)[-1]
        n = rate // 4
        level = 20 * np.log10(np.sqrt(np.mean(x[: len(x) // n * n].reshape(-1, n) ** 2, 1)) + 1e-9)
        quiet = run = 0
        for value in level[:-4]:
            run = run + 1 if value < -55 else 0
            quiet = max(quiet, run)
        power = np.abs(np.fft.rfft(x)) ** 2
        freqs = np.fft.rfftfreq(len(x), 1 / rate)
        shares = [100 * power[(freqs >= a) & (freqs < b)].sum() / power.sum() for a, b in ((0, 120), (120, 500), (500, 2000), (2000, 6000), (6000, 16000))]
        print(f"{path.stem:24} {len(x) / rate:5.0f} s {path.stat().st_size // 1024:4} KB {lufs:>6} LUFS peak {top:>5} dB, quiet {quiet / 4:.1f} s, "
              + "bass/low/mid/high/air % " + " ".join(f"{v:.1f}" for v in shares))


def main():
    wanted = sys.argv[1:]
    if "--check" in wanted:
        return check()
    if "--old" in wanted:
        for slug in OLD:
            old_record(slug)
        return
    names = [album.__name__ for album in ALBUMS]
    todo = [n for n in names if (n in wanted if wanted else not (MUSIC / f"{n}.ogg").exists())]
    with Pool(2) as pool:
        list(pool.imap_unordered(make, todo))


if __name__ == "__main__":
    main()
