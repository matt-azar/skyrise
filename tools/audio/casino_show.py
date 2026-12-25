#!/usr/bin/env python3
"""Makes the sounds of the Perihelion Room, and all of its midnight show. Name some to make only those again.

casino_show_revue is one recording of three numbers, played by the house band:
  a roll and a fanfare, "Open All Night" (swing), "Perihelion" (a ballad, hummed by Dinah Vale)
  and "Till It Comes Back" (the finale).
Its times are also in game/props/casino/show_cues.gd: change both together.
"""
import sys

from synth import *

SONG_1, BAR_1, BARS_1 = 8.6, 240 / 168, 38
SONG_2, BAR_2, BARS_2 = 67.0, 240 / 76, 18
SONG_3, BAR_3, BARS_3 = 128.4, 240 / 176, 41
LENGTH = 191.0
SWING = 0.15 # An offbeat comes this much of a beat late.

CHORDS = {"": (0, 4, 7), "6": (0, 4, 7, 9), "7": (0, 4, 7, 10), "9": (0, 4, 10, 2), "m": (0, 3, 7), "m6": (0, 3, 7, 9), "m7": (0, 3, 7, 10),
          "maj7": (0, 4, 7, 11), "dim": (0, 3, 6, 9), "sus": (0, 5, 7, 10), "7b9": (1, 4, 7, 10)}
NAMES = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def chord(name):
    """Root and the pitch classes of a chord such as "Bbm7"."""
    root = name[:2] if name[1:2] == "b" else name[:1]
    r = NAMES[root]
    return r, [(r + i) % 12 for i in CHORDS[name[len(root):]]]


def under(lead, name, voices):
    """The lead note with chord notes close beneath it, as a section plays it."""
    classes = chord(name)[1]
    notes, n = [lead], lead - 2
    while len(notes) < voices:
        if n % 12 in classes:
            notes.append(n)
            n -= 1
        n -= 1
    return notes


# --- The players

def horn(note, seconds, loud, bright=1.0, soft=0.02):
    """Brass: bright as it is blown hard, with a small scoop into the note."""
    f, t = hertz(note), times(seconds + 0.07)
    f *= 1 + dice.uniform(-0.003, 0.003)
    bend = f * (1 - 0.03 * np.exp(-t * 45)) * (1 + 0.004 * np.sin(2 * np.pi * 5.4 * t + dice.uniform(0, 6)) * np.clip((t - 0.25) / 0.3, 0, 1))
    phase = 2 * np.pi * np.cumsum(bend) / RATE
    cut = (1.6 + 6.5 * loud * bright * np.minimum(t / 0.035, 1) * (0.55 + 0.45 * np.exp(-t * 7))) * (260 / f) ** 0.45
    x = sum(np.sin(k * phase + k) * np.exp(-k / cut) / k ** 0.35 for k in range(1, min(18, int(10000 / f)) + 1))
    return shape(x * loud * 0.85, soft, 0.06)


def sax(note, seconds, loud):
    """A reed: rounder, with breath in it and a wide shake."""
    f, t = hertz(note), times(seconds + 0.08)
    f *= 1 + dice.uniform(-0.003, 0.003)
    bend = f * (1 - 0.025 * np.exp(-t * 30)) * (1 + 0.007 * np.sin(2 * np.pi * 5.0 * t + dice.uniform(0, 6)) * np.clip((t - 0.12) / 0.3, 0, 1))
    phase = 2 * np.pi * np.cumsum(bend) / RATE
    x = 0
    for k in range(1, min(15, int(8000 / f)) + 1):
        body = 1 / (1 + ((k * f - 620) / 420) ** 2) + 0.45 / (1 + ((k * f - 1700) / 700) ** 2) + 0.22 / k
        x = x + np.sin(k * phase + k * k) * body
    breath = band(noise(len(t) / RATE + 0.01)[: len(t)], 1200, 5000) * 0.05
    return shape((x * 1.0 + breath) * loud, 0.022, 0.07)


def bass(note, seconds, loud):
    """An upright bass, with enough wood in it to be heard on small speakers."""
    f, t = hertz(note), times(seconds + 0.1)
    x = sum(np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * (1.2 + k * 1.3)) * w for k, w in ((1, 0.4), (2, 0.6), (3, 0.4), (4, 0.22), (5, 0.12), (6, 0.08)))
    return shape(x, 0.005, 0.08) * loud * 0.6


def kick(loud=0.8):
    return decay(sine(slide(130, 55, 0.18, 0.4), 0.18), 0.12) * loud * 0.4


def tom(pitch, loud):
    return mix(0.4, (0, decay(sine(slide(pitch * 1.5, pitch, 0.4, 0.3), 0.4), 0.3), loud * 0.45), (0, decay(band(noise(0.05), 300, 3000), 0.03), loud * 0.25))


def ride(loud):
    x = band(noise(0.5), 5000, 13000) * 0.5 + ring(3150, [(1, 0.2, 0.4), (1.34, 0.2, 0.3), (1.79, 0.15, 0.25)], 0.5)
    return decay(x, 0.32) * loud


def crash(loud, seconds=2.4):
    return decay(band(noise(seconds), 2500, 14000), seconds * 0.75) * loud


def hat(loud):
    return decay(band(noise(0.06), 7000, 15000), 0.045) * loud


def roll(seconds, start, end):
    """A snare roll that swells or fades."""
    out, t = silence(seconds + 0.3), 0.0
    while t < seconds:
        i = int(t * RATE)
        x = snare(start + (end - start) * t / seconds)[: len(out) - i]
        out[i:i + len(x)] += x
        t += 0.042 * dice.uniform(0.85, 1.15)
    return out


def humming(notes, length):
    """One voice without words. notes: (seconds, MIDI number, seconds long, loudness, how open 0..1)."""
    t = times(length)
    pitch, loud, mouth = np.zeros_like(t), np.zeros_like(t), np.zeros_like(t)
    last = notes[0][1]
    for start, note, long, strength, wide in notes:
        a, b = int(start * RATE), min(int((start + long) * RATE), len(t))
        local = np.arange(b - a) / RATE
        glide = note + (last - note) * np.exp(-local * 22) - 0.35 * np.exp(-local * 14)
        shake = 0.32 * np.sin(2 * np.pi * 5.3 * local) * np.clip((local - 0.35) / 0.6, 0, 1)
        pitch[a:] = note
        pitch[a:b] = glide + shake
        loud[a:b] = strength * np.minimum(local / 0.09, 1) * np.minimum((local[-1] - local) / 0.12, 1) * (0.8 + 0.2 * np.sin(np.pi * local / local[-1]))
        mouth[a:b] = wide
        last = note
    pitch[: int(notes[0][0] * RATE)] = notes[0][1]
    smooth = lambda x, s: lfilter([1 - np.exp(-1 / (s * RATE))], [1, -np.exp(-1 / (s * RATE))], x)
    mouth, loud = smooth(mouth, 0.08), smooth(loud, 0.015)
    f = 440.0 * 2 ** ((pitch - 69) / 12)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    first, second = 330 + 380 * mouth, 850 + 330 * mouth
    out = np.zeros_like(t)
    for k in range(1, 20):
        h = f * k
        gain = 1 / (1 + ((h - first) / 95) ** 2) + (0.12 + 0.35 * mouth) / (1 + ((h - second) / 130) ** 2) + 0.05 / (1 + ((h - 2700) / 260) ** 2) + 0.012
        out += np.sin(k * phase) * gain / k ** 0.55
    air = band(noise(length)[: len(t)], 1800, 6000) * 0.02 * (0.4 + mouth)
    return (out + air) * loud


# --- The numbers. Everything is laid on one strip.

class Strip:
    def __init__(self):
        self.parts = {"dry": silence(LENGTH), "wet": silence(LENGTH)}

    def put(self, at, x, loud=1.0, bus="dry"):
        i = int(at * RATE)
        n = min(len(x), int(LENGTH * RATE) - i)
        if n > 0:
            self.parts[bus][i:i + n] += x[:n] * loud


class Number:
    """Places notes by bar and beat, swung."""
    def __init__(self, strip, start, bar, swing=SWING):
        self.strip, self.start, self.beat, self.swing = strip, start, bar / 4, swing

    def time(self, bar, beat):
        if abs(beat % 1 - 0.5) < 0.01:
            beat += self.swing
        return self.start + (bar * 4 + beat) * self.beat

    def put(self, bar, beat, x, loud=1.0, late=0.008):
        self.strip.put(self.time(bar, beat) + dice.uniform(0, late), x, loud)

    def section(self, player, bar, line, name, voices, loud, **k):
        """line: (beat, lead note, beats long, loudness). Everybody under the lead."""
        for beat, note, long, strength in line:
            for i, n in enumerate(under(note, name(beat) if callable(name) else name, voices)):
                self.put(bar, beat, player(n, long * self.beat, strength, **k), loud * (1.0 if i == 0 else 0.62))

    def walk(self, bars, chords):
        """A bass line that steps from one root to the next, and a guitar that chops along."""
        low = 36
        for b, names in enumerate(chords):
            names = names if isinstance(names, tuple) else (names, names)
            for half in (0, 1):
                root, tones = chord(names[half])
                after = chords[(b + (half == 1)) % len(chords)]
                target = chord((after if isinstance(after, tuple) else (after, after))[1 - half])[0]
                near = min((n for n in range(29, 48) if n % 12 == root), key=lambda n: abs(n - low))
                goal = min((n for n in range(29, 48) if n % 12 == target), key=lambda n: abs(n - near))
                pass_ = goal - 1 if goal >= near else goal + 1
                if names[0] == names[1] and half == 1:
                    near = min((n for n in range(29, 48) if n % 12 in tones[1:3]), key=lambda n: abs(n - low))
                for i, n in enumerate((near, pass_ if half else min((n for n in range(29, 50) if n % 12 in tones and n != near), key=lambda n: abs(n - goal)))):
                    self.put(bars + b, half * 2 + i, bass(n, self.beat * 0.9, 0.95), 0.62)
                    low = n
                for i in (0, 1):
                    for n in under(64, names[half], 3):
                        self.put(bars + b, half * 2 + i, pluck(n, self.beat * 0.28, 0.5), 0.13)

    def swing_drums(self, first, last, push=1.0):
        for b in range(first, last):
            for beat, loud in ((0, 0.8), (1, 1.0), (1.5, 0.55), (2, 0.8), (3, 1.0), (3.5, 0.55)):
                self.put(b, beat, ride(loud), 0.32 * push)
            for beat in (1, 3):
                self.put(b, beat, hat(1.0), 0.5 * push)
                self.put(b, beat, snare(0.5), 0.16 * push)
            for beat in range(4):
                self.put(b, beat, kick(0.8), 0.28 * push)
            if b % 4 == 3:
                for beat in (2.5, 3, 3.5):
                    self.put(b, beat, snare(0.7), 0.4 * push)

    def comp(self, bars, chords):
        for b, names in enumerate(chords):
            names = names if isinstance(names, tuple) else (names, names)
            for beat, half in ((0.5, 0), (2, 1)) if b % 2 else ((1.5, 0), (3, 1)):
                for n in under(70, names[half], 4):
                    self.put(bars + b, beat, piano(n, 0.22, 0.7), 0.16)


def opening(strip):
    strip.put(0.2, roll(2.7, 0.08, 0.6), 0.75)
    strip.put(0.2, decay(sine(65, 3.0), 3.0, 1.5), 0.25)
    n = Number(strip, 3.0, 240 / 100, 0)
    for beat, note, long, name in ((0, 77, 0.3, "Bb"), (0.5, 77, 0.2, "Bb"), (0.75, 77, 0.2, "Bb"), (1, 82, 1.3, "Bb6"), (2.5, 80, 0.4, "Ab6"), (3, 82, 0.4, "Gb6"), (3.5, 84, 0.4, "Ab6"), (4, 86, 3.6, "Bb6")):
        n.section(horn, 0, [(beat, note, long, 0.95)], name, 5, 0.17)
        n.put(0, beat, bass(chord(name)[0] + 36, long * 0.6, 1.0), 0.6)
        n.put(0, beat, tom(82, 0.9), 0.5)
    strip.put(3.0, crash(0.8), 0.25)
    strip.put(5.4, crash(1.0, 3.0), 0.3)
    strip.put(5.5, roll(2.6, 0.12, 0.6), 0.6)
    for i in range(14): # A harp runs up into the first number.
        strip.put(7.2 + i * 0.085, pluck([58, 62, 65, 67][i % 4] + 12 * (i // 4), 1.2, 0.8), 0.3)


HEAD = ["Bb6", "G7", "Cm7", "F7", "Bb6", "Bb7", ("Eb6", "Edim"), ("Bb6", "F7")]
BRIDGE = ["D7", "D7", "G7", "G7", "C7", "C7", "F7", "F7"]
TUNE = [
    [(0.5, 65, .45, .7), (1, 70, .45, .8), (1.5, 74, .8, .9), (2.5, 77, 1.4, 1.0)],
    [(0.5, 77, .45, .8), (1, 74, .45, .8), (1.5, 71, .8, .9), (2.5, 74, 1.4, .9)],
    [(0.5, 72, .45, .7), (1, 75, .45, .8), (1.5, 79, .8, .9), (2.5, 82, 1.4, 1.0)],
    [(0.5, 81, .45, .8), (1, 79, .45, .8), (1.5, 77, .8, .9), (2.5, 75, 1.4, .9)],
    [(0.5, 74, .45, .8), (1, 77, .45, .8), (1.5, 82, .8, .9), (2.5, 86, 1.2, 1.0)],
    [(0.5, 86, .45, .9), (1, 84, .45, .8), (1.5, 80, .8, .9), (2.5, 77, 1.2, .9)],
    [(0, 79, .8, .9), (1, 79, .4, .8), (1.5, 79, .4, .8), (2, 82, .9, 1.0), (3, 79, .4, .8), (3.5, 76, .4, .8)],
    [(0, 77, .9, .9), (1.5, 74, .4, .8), (2, 70, 1.0, .9)],
]


def open_all_night(strip):
    n = Number(strip, SONG_1, BAR_1)
    form = ["Bb6", "Eb7", "Bb6", "F7"] + HEAD + HEAD + BRIDGE + HEAD
    n.walk(0, form)
    n.comp(4, form[4:])
    n.swing_drums(0, 36)
    strip.put(SONG_1, crash(1.0), 0.3)
    for b, lead in enumerate((77, 80, 77, 81)): # The band stamps its feet.
        n.section(horn, b, [(0, lead, .3, .9), (1.5, lead, .3, .9), (3, lead + 2, .5, 1.0)], form[b], 5, 0.13)
        n.section(sax, b, [(0.5, 58, .4, .7), (1, 62, .4, .7), (2, 65, .4, .8), (2.5, 67, .4, .8)], form[b], 2, 0.13)
    at = lambda names: (lambda beat: (names if isinstance(names, tuple) else (names, names))[int(beat >= 2)])
    for start, lift, brass in ((4, 0, False), (12, 0, True), (28, 0, True)):
        for b in range(8):
            n.section(sax, start + b, TUNE[b], at(HEAD[b]), 4, 0.15)
            if brass and b in (1, 3, 5):
                n.section(horn, start + b, [(0, 82 if b != 3 else 81, .3, .95), (3, 82 if b != 3 else 84, .35, .95), (3.5, 82 if b != 3 else 84, .4, 1.0)], at(HEAD[b]), 4, 0.12)
            if start == 28:
                n.section(horn, start + b, TUNE[b], at(HEAD[b]), 3, 0.11)
    for b, (name, lead) in enumerate(zip(BRIDGE, (81, 78, 83, 79, 84, 82, 81, 84))): # Brass on top, saxes beneath.
        n.section(horn, 20 + b, [(0, lead, 2.6, .8), (3, lead - 2 if b % 2 else lead, .4, .9)], name, 4, 0.12)
        n.section(sax, 20 + b, [(0.5, 62, .4, .8), (1, 65, .4, .8), (1.5, 69, .4, .8), (2.5, 67, .4, .8), (3, 65, .5, .8)], name, 3, 0.11)
    for t in (0, 1.5): # Two short, one long.
        n.section(horn, 36, [(t, 82, .3, 1.0)], "Bb6", 5, 0.16)
        n.section(sax, 36, [(t, 70, .3, 1.0)], "Bb6", 4, 0.12)
        n.put(36, t, snare(1.0), 0.6)
        n.put(36, t, bass(34, 0.25, 1.0), 0.6)
    for i in range(6):
        n.put(36, 2.5 + i * 0.25, tom(150 - i * 14, 0.9), 0.5)
    n.section(horn, 37, [(0, 86, 3.4, 1.0)], "Bb6", 6, 0.16)
    n.section(sax, 37, [(0, 74, 3.4, 0.9)], "Bb6", 4, 0.12)
    n.put(37, 0, crash(1.0, 3), 0.35)
    n.put(37, 0, bass(34, 1.3, 1.0), 0.7)
    n.put(37, 0, roll(1.2, 0.6, 0.2), 0.5)


SLOW = [("Ebmaj7", "Cm7"), ("Fm7", "Bb7"), "Ebmaj7", "Cm7", "Fm7", "Bb7", "Gm7", "C7b9", "Fm7", "Bb7", "Abmaj7", "Abm6", ("Gm7", "C7"), ("Fm7", "Bb7"), "Ebmaj7", ("Abm6", "Bb7"), "Eb6", "Eb6"]
HUM = [ # Bar, beat, note, beats long, how open.
    (2, 0, 67, 1.5, .1), (2, 1.5, 70, .5, .3), (2, 2, 75, 1.9, .8), (3, 0, 74, 1, .5), (3, 1, 72, 1, .4), (3, 2, 70, 1.8, .2),
    (4, 0, 68, 1.5, .2), (4, 1.5, 72, .5, .4), (4, 2, 77, 1.9, .9), (5, 0, 75, 1, .6), (5, 1, 74, 1, .4), (5, 2, 72, 1.8, .2),
    (6, 0, 74, 2.4, .8), (6, 2.5, 72, .5, .4), (6, 3, 70, .9, .3), (7, 0, 73, 1.9, .6), (7, 2, 70, 1.8, .2),
    (8, 0, 68, 1, .2), (8, 1, 72, 1, .4), (8, 2, 75, 1.8, .7), (9, 0, 74, 3.4, .5),
    (10, 0, 72, 1.5, .4), (10, 1.5, 75, .5, .6), (10, 2, 79, 1.9, 1), (11, 0, 80, 1.5, 1), (11, 1.5, 79, .5, .8), (11, 2, 75, 1.8, .6),
    (12, 0, 77, 1.9, .8), (12, 2, 76, 1.8, .7), (13, 0, 75, 1, .6), (13, 1, 72, 1, .4), (13, 2, 74, 1.8, .4),
    (14, 0, 75, 3.6, .5), (15, 0, 71, 1.4, .3), (15, 2, 74, 1.4, .3), (16, 0, 75, 6.5, .15)]


def perihelion(strip):
    n = Number(strip, SONG_2, BAR_2, 0.12)
    for b, names in enumerate(SLOW):
        halves = names if isinstance(names, tuple) else (names, names)
        for half, name in enumerate(halves):
            root, tones = chord(name)
            if b < 16:
                n.put(b, half * 2, bass(28 + (root - 4) % 12, n.beat * 1.7, 0.8), 0.5)
                up = sorted({m for m in range(51, 88) if m % 12 in tones})
                for i in range(4): # Vibes, a drop at a time.
                    n.put(b, half * 2 + i * 0.5, vibes(up[(i * 2 + half) % 7 + 2], 0.5, 0.6), 0.13)
            if half == 0 or halves[0] != halves[1]:
                long = n.beat * (4 if halves[0] == halves[1] else 2)
                for i, m in enumerate(under(74 if b % 2 else 72, name, 4) + [36 + root]):
                    n.put(b, half * 2, strings(m, long * 0.96, 0.6 if b < 10 else 0.75), 0.17)
                    if b >= 6:
                        n.put(b, half * 2, sax(m - 12, long * 0.9, 0.4), 0.05)
        if b < 16:
            for beat in (0, 1, 2, 3):
                n.put(b, beat, brush(0.32, 0.6), 0.22)
                n.put(b, beat + 0.5, brush(0.1, 0.5), 0.2)
            n.put(b, 0, kick(0.5), 0.25)
    for i in range(24): # A long run up at the start, and another at the end.
        notes = [m for m in range(51, 100) if m % 12 in (3, 7, 10, 2)]
        n.put(0, i * 0.09, pluck(notes[i % len(notes)], 1.6, 0.6), 0.2 if i < len(notes) else 0)
        n.put(16, 0.4 + i * 0.1, vibes(notes[i % len(notes)], 1.4, 0.5), 0.1 if i < len(notes) else 0)
    for b, line in ((3, [(3, 82, .8, .5)]), (5, [(2.5, 79, .5, .5), (3, 77, .9, .5)]), (9, [(2, 77, .5, .5), (2.5, 80, .5, .6), (3, 82, .9, .6)]), (13, [(3, 79, .9, .5)])):
        for beat, note, long, loud in line: # A trumpet with a hat over it answers.
            n.put(b, beat, muted_trumpet(note, long * n.beat, loud), 0.45)
    voice = humming([(n.time(b, beat) - SONG_2, note, long * n.beat, 1.0 if note > 73 else 0.85, wide) for b, beat, note, long, wide in HUM], BARS_2 * BAR_2 + 0.5)
    strip.put(SONG_2, voice / np.max(np.abs(voice)), 0.24)
    strip.put(SONG_2, voice / np.max(np.abs(voice)), 0.35, "wet")


DARK = ["Dm", "Dm", "Gm6", "Dm", "Bb7", "A7", "Dm", "A7"]
SHOUT = ["F6", "D7", "Gm7", "C7", "F6", "F7", ("Bb6", "Bdim"), ("F6", "C7")]


def till_it_comes_back(strip):
    n = Number(strip, SONG_3, BAR_3)
    for b in range(20): # Drums first, and they never quite stop.
        push = 0.6 + 0.4 * min(b / 3, 1) if b < 4 else 0.55
        for beat, pitch in ((0, 78), (0.5, 110), (1, 78), (1.5, 110), (2, 78), (2.5, 145), (3, 145), (3.5, 110)):
            n.put(b, beat, tom(pitch, 1.0 if beat % 1 == 0 else 0.7), 0.55 * push)
        for beat in range(4):
            n.put(b, beat, kick(1.0), 0.4)
            n.put(b, beat + 0.5, hat(0.7), 0.35)
    for b in range(1, 4):
        n.section(horn, b, [(0, 62, 3.6, 0.5 + b * 0.15)], "Dm", 3, 0.09)
    n.walk(4, DARK * 2)
    riff = [(0, 62, .4, .9), (0.5, 65, .4, .8), (1, 69, .9, .9), (2.5, 68, .4, .8), (3, 65, .5, .9)]
    for r in range(2):
        for b, name in enumerate(DARK):
            shift = {"Gm6": 5, "Bb7": 5, "A7": 4}.get(name, 0)
            tones = chord(name)[1]
            line = [(beat, min((m for m in range(note + shift - 3, note + shift + 4) if m % 12 in tones or m == note), key=lambda m: abs(m - note - shift)), long, loud) for beat, note, long, loud in riff]
            n.section(sax, 4 + r * 8 + b, line, name, 3, 0.15)
            if r == 1 or b in (3, 7):
                lead = {"Dm": 81, "Gm6": 82, "Bb7": 80, "A7": 79}[name]
                n.section(horn, 4 + r * 8 + b, [(1.5, lead, .3, .95), (3.5, lead, .35, 1.0)] if b % 2 == 0 else [(0, lead, 1.2, .85), (3, lead, .3, 1.0)], name, 4, 0.13)
    n.put(20, 0, crash(1.0, 3), 0.35)
    form = SHOUT * 2
    n.walk(20, form)
    n.comp(20, form)
    n.swing_drums(20, 36, 1.2)
    top = [
        [(0, 84, .9, 1), (1.5, 84, .4, .9), (2, 86, .9, 1), (3, 84, .8, .9)],
        [(0, 81, .4, .9), (0.5, 84, 1.2, 1), (2.5, 81, .4, .9), (3, 78, .8, .9)],
        [(0, 79, .9, .9), (1, 82, .4, .9), (1.5, 86, 1.2, 1), (3, 82, .8, .9)],
        [(0, 84, .4, .9), (0.5, 82, .4, .9), (1, 79, .4, .9), (1.5, 76, 1.2, .9), (3.5, 79, .4, .9)],
        [(0, 81, .9, 1), (1.5, 84, .4, .9), (2, 89, 1.6, 1)],
        [(0, 87, .9, 1), (1.5, 84, .4, .9), (2, 81, 1.4, .9)],
        [(0, 86, .9, 1), (1.5, 86, .4, .9), (2, 86, .9, 1), (3, 83, .8, .9)],
        [(0, 84, 1.4, 1), (2, 82, .4, .9), (2.5, 79, .9, .9)]]
    for r in range(2):
        for b, name in enumerate(SHOUT):
            names = name if isinstance(name, tuple) else (name, name)
            n.section(horn, 20 + r * 8 + b, top[b], lambda beat: names[int(beat >= 2)], 5, 0.135)
            n.section(sax, 20 + r * 8 + b, [(0.5, 65, .4, .8), (1, 69, .4, .8), (1.5, 72, .4, .8), (2, 74, .4, .9), (3, 72, .4, .8), (3.5, 69, .4, .8)] if b % 2 == 0 else [(0, 72, 1.8, .7), (2, 74, 1.8, .7)], lambda beat: names[int(beat >= 2)], 3, 0.1)
    for b, lead, name in ((36, 84, "F6"), (37, 86, "Bb6"), (38, 87, "Db6")): # Each step higher.
        for beat in (0, 1.5):
            n.section(horn, b, [(beat, lead, .9 if beat else .4, 1.0)], name, 5, 0.15)
            n.put(b, beat, snare(1.0), 0.6)
            n.put(b, beat, crash(0.7, 1.0), 0.2)
        n.section(sax, b, [(0, lead - 12, 3.2, .9)], name, 4, 0.1)
        n.put(b, 0, bass(chord(name)[0] + 36, 1.0, 1.0), 0.6)
        for i in range(8):
            n.put(b, 2 + i * 0.25, tom(165 - i * 11, 0.9), 0.5)
    n.section(horn, 39, [(0, 89, 6.6, 1.0)], "F6", 7, 0.16)
    n.section(sax, 39, [(0, 77, 6.6, 1.0)], "F6", 5, 0.12)
    n.put(39, 0, bass(29, 2.4, 1.0), 0.7)
    n.put(39, 0, crash(1.0, 3), 0.4)
    n.put(39, 0, roll(2.2, 0.35, 0.8), 0.6)
    for beat in (6.8,): # The button.
        n.section(horn, 39, [(beat, 89, .22, 1.0)], "F6", 7, 0.2)
        n.section(sax, 39, [(beat, 77, .22, 1.0)], "F6", 5, 0.14)
        n.put(39, beat, kick(1.0), 0.9)
        n.put(39, beat, snare(1.0), 0.8)
        n.put(39, beat, crash(1.0, 3), 0.35)
        n.put(39, beat, bass(29, 0.3, 1.0), 0.8)


def casino_show_revue():
    strip = Strip()
    opening(strip)
    open_all_night(strip)
    perihelion(strip)
    till_it_comes_back(strip)
    dry = strip.parts["dry"]
    dry = np.tanh(dry * 1.1) # The tape is a little full.
    x = room(dry + strip.parts["wet"] * 0.3, 1.7, 0.22, 5000, tail=False)
    return band(x, 45, 13000)


def claps(seconds, hands, swell=0.6, fall=2.5):
    """People clapping, each at their own pace."""
    out = silence(seconds)
    for _ in range(hands):
        pace, tone, near = dice.uniform(0.17, 0.27), dice.uniform(900, 2200), dice.uniform(0.25, 1.0)
        one = [decay(band(noise(0.05), tone * 0.6, tone * 2.2), dice.uniform(0.018, 0.035)) for _ in range(3)]
        t = dice.uniform(0.0, swell)
        stop = seconds - dice.uniform(0.2, fall)
        while t < stop:
            i = int(t * RATE)
            x = one[dice.integers(3)] * near * dice.uniform(0.7, 1.0)
            n = min(len(x), len(out) - i)
            out[i:i + n] += x[:n]
            t += pace * dice.uniform(0.9, 1.12)
    return room(out, 1.2, 0.3, 5000, tail=False)


def casino_show_applause():
    """A full house. A few whistle."""
    x = claps(9.0, 110)
    for at, low, high in ((1.2, 1500, 2300), (2.6, 1700, 2600), (4.0, 1400, 2100)):
        curve = np.concatenate([slide(low, high, 0.25), slide(high, low * 0.9, 0.35)])
        whistle = shape(sine(curve, 0.6), 0.03, 0.1)
        i = int(at * RATE)
        x[i:i + len(whistle)] += whistle * np.std(x) * 0.9
    return x


def casino_show_applause_few():
    """A handful of people, who mean it."""
    return claps(6.0, 7, 0.8, 2.0)


def casino_show_lever():
    return mix(0.35, (0, ring(320, METAL, 0.2), 0.4), (0.03, decay(band(noise(0.1), 200, 2500), 0.05), 1.0), (0.07, ring(900, METAL, 0.2), 0.25))


def casino_show_cue():
    """The small lamp's relay, and a tick from the buzzer."""
    return mix(0.2, (0, decay(sine(1240, 0.12), 0.08), 0.5), (0, decay(band(noise(0.03), 1500, 6000), 0.02), 0.6))


def casino_show_curtain():
    """Forty yards of velvet on brass rings."""
    swish = band(noise(2.6), 250, 3200) * np.sin(np.pi * np.linspace(0, 1, int(2.6 * RATE)) ** 0.7) ** 1.5
    x = mix(2.7, (0, swish, 0.6))
    for i in range(46):
        at = 0.2 + 2.0 * (i / 46) ** 0.85 + dice.uniform(0, 0.03)
        x += mix(2.7, (at, ring(dice.uniform(2200, 3600), METAL, 0.12), 0.05))
    return room(x, 0.9, 0.2)


def casino_show_fly():
    """Rope through blocks, and something big moving in the air."""
    air = band(noise(2.2), 90, 700) * np.sin(np.pi * np.linspace(0, 1, int(2.2 * RATE))) ** 1.2
    x = mix(2.3, (0, air, 0.8))
    for i in range(20):
        x += mix(2.3, (0.05 + i * 0.1, decay(band(noise(0.05), 400, 1600), 0.03), 0.12), (0.07 + i * 0.1, ring(520 + 30 * (i % 3), WOOD, 0.1), 0.08))
    return x


def casino_show_glitter():
    """What sequins sound like."""
    return room(mix(1.6, *[(dice.uniform(0, 0.9) ** 1.3, ring(dice.uniform(3800, 9000), GLASS, 0.4), dice.uniform(0.05, 0.25)) for _ in range(46)]), 0.8, 0.3, 9000)


def casino_show_powder():
    return decay(band(noise(0.3), 800, 4000), 0.16, 0.02)


def casino_show_spray():
    return mix(0.7, (0, shape(band(noise(0.22), 3500, 12000), 0.02, 0.12), 1.0), (0.32, shape(band(noise(0.25), 3500, 12000), 0.02, 0.14), 0.8))


def casino_show_lock():
    """A heavy lamp on its yoke."""
    return mix(0.3, (0, ring(410, METAL, 0.25), 0.5), (0.02, decay(band(noise(0.05), 300, 3000), 0.03), 0.8))


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.85 if "revue" in name else 0.7, quality=2 if "revue" in name else 1)
            print("made", name)
