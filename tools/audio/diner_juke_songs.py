"""The jukebox's own fifteen songs: chords, tunes and arrangements. diner_juke.py cuts them.

Written for this game in the manner of 1953 to 1957. Each is a function that fills a `Song`.
Tunes are words like "E5:1.5~": a note (or a step above the chord's root), its beats, and
how it is played: ! hard, ~ shaken, ^ scooped into, _ falling off the end. r rests.
"""
import re

import numpy as np

from diner_juke_band import *

CHORDS = {"": (0, 4, 7), "7": (0, 4, 7, 10), "m": (0, 3, 7), "m7": (0, 3, 7, 10), "6": (0, 4, 7, 9), "9": (0, 4, 10, 14), "maj7": (0, 4, 7, 11), "dim": (0, 3, 6, 9),
          "m6": (0, 3, 7, 9), "+": (0, 4, 8), "m9": (0, 3, 10, 14), "7b9": (0, 4, 10, 13)}
BLUES = "{0}7 {3}7 {0}7 {0}7 {3}7 {3}7 {0}7 {0}7 {4}7 {3}7 {0}7 {4}7"


class Song:
    def __init__(self, tempo, swing=0.5, bar=4, lead=0.5, tail=4.0):
        self.tempo, self.swing, self.bar, self.lead, self.tail = tempo, swing, bar, lead, tail
        self.sections = []  # (name, first beat, chords by bar)
        self.beats = 0
        self.parts = {}
        self.dance = "jitterbug"

    def form(self, *sections):
        """Lays out ("verse", "C Am F G7") one after another. Two chords share a bar as F,G."""
        for name, chords in sections:
            self.sections.append((name, self.beats, chords.split()))
            self.beats += len(chords.split()) * self.bar
        self.size = int((self.at(self.beats) + self.tail) * RATE)

    def at(self, beat):
        whole = np.floor(beat + 1e-6)
        part = beat - whole
        if abs(part - 1 / 3) > 0.02 and abs(part - 2 / 3) > 0.02:  # Triplets stay where they are.
            part = part * 2 * self.swing if part < 0.5 else self.swing + (part - 0.5) * 2 * (1 - self.swing)
        return self.lead + (whole + part) * 60 / self.tempo

    def long(self, beat, beats):
        return self.at(beat + beats) - self.at(beat)

    def put(self, part, beat, x, loose=0.006, late=0.0):
        out = self.parts.setdefault(part, np.zeros(self.size))
        i = max(int((self.at(beat) + late + float(np.clip(dice.normal(0, loose), -0.02, 0.02))) * RATE), 0)
        n = min(len(x), self.size - i)
        if n > 0:
            out[i: i + n] += x[:n]

    def bars(self, *names):
        """(first beat, chord, next chord, bar number in its section, section's length) of every bar in these sections, or in all."""
        every = [(s, name, i, chords) for name, s, chords in self.sections for i in range(len(chords))]
        for k, (s, name, i, chords) in enumerate(every):
            if names and name not in names:
                continue
            following = every[k + 1][3][every[k + 1][2]] if k + 1 < len(every) else chords[i]
            yield s + i * self.bar, chords[i], following.split(",")[0], i, len(chords)

    def start(self, name):
        return [s for n, s, _ in self.sections if n == name]


def root(chord, low):
    """The chord's root as the first MIDI number from `low` up."""
    found = re.match(r"[A-G][#b]?", chord)[0]
    note = midi(found + "0") % 12
    return low + (note - low) % 12


def tones(chord, low):
    kind = chord[len(re.match(r"[A-G][#b]?", chord)[0]):]
    return [root(chord, low) + n for n in CHORDS[kind]]


def close(chord, low):
    """The chord's notes packed into the octave above `low`."""
    return sorted(low + (n - low) % 12 for n in tones(chord, low))


def words(text, base=None):
    """Reads a tune: (beat, note, beats, marks)."""
    beat = 0.0
    for word in text.split():
        note, long = word.split(":")
        marks = re.sub(r"[\d./]", "", long)
        beats = re.sub(r"[^\d./]", "", long)
        beats = float(beats.split("/")[0]) / float(beats.split("/")[1]) if "/" in beats else float(beats)
        if note != "r":
            yield beat, (base + int(note)) if base is not None else midi(note), beats, marks
        beat += beats


def play(song, part, start, text, how, base=None, loud=0.75, up=0, **more):
    """Plays a tune on an instrument made by `how(note, seconds, loud, marks)`."""
    for beat, note, beats, marks in words(text, base):
        strong = loud * (1.25 if "!" in marks else 1.0) * dice.uniform(0.9, 1.06)
        song.put(part, start + beat, how(note + up, song.long(start + beat, beats) * (0.6 if "'" in marks else 0.95), min(strong, 1.0), marks), **more)


def second(song, part, start, text, how, base=None, loud=0.5, **more):
    """A second voice under a tune, always on a note of the chord."""
    bars = list(song.bars())
    for beat, note, beats, marks in words(text, base):
        first, chord, _, _, _ = bars[min(int((start + beat + 1e-6) // song.bar), len(bars) - 1)]
        halves = chord.split(",")
        name = halves[min(int((start + beat - first) * len(halves) / song.bar), len(halves) - 1)]
        fits = {n % 12 for n in tones(name, 48)}
        below = next(n for n in range(note - 3, note - 12, -1) if n % 12 in fits)
        song.put(part, start + beat, how(below, song.long(start + beat, beats) * (0.6 if "'" in marks else 0.95), loud * dice.uniform(0.9, 1.05), marks), 0.008, **more)


# How each player reads the marks

def lead_guitar(note, seconds, loud, marks):
    return guitar(note, seconds, loud, -1.0 if "^" in marks else 0.0, 0.3 if "~" in marks else 0.0)


def lead_sax(note, seconds, loud, marks, growl=0.0):
    return tenor(note, seconds, loud, 1.2 if "^" in marks else 0.25, growl + (0.5 if "!" in marks and growl else 0.0), 4.0 if "_" in marks else 0.0)


def honk(note, seconds, loud, marks):
    return lead_sax(note, seconds, loud, marks, 0.55)


def bells(note, seconds, loud, marks):
    return vibes(note, seconds, loud)


def tack_piano(note, seconds, loud, marks):
    return piano(note, seconds, loud, 0.09)


def singer(sound, size=1.0, **k):
    return lambda note, seconds, loud, marks: sing(sound, note, seconds, loud, size, scoop=1.6 if "^" in marks else 0.5, wobble=0.45 if "~" in marks else 0.25, **k)


# The rhythm section

def bass_line(song, style, *names, loud=0.8, click=0.2):
    for start, chord, following, i, count in song.bars(*names):
        halves = chord.split(",")
        for h, name in enumerate(halves):
            r = root(name, 28)
            r = r - 12 if r > 38 else r
            third = 3 if "m" in name[1:3] and "maj" not in name else 4
            after = root(halves[h + 1] if h + 1 < len(halves) else following, 28)
            after = after - 12 if after > 38 else after
            first = start + h * song.bar / len(halves)
            if style == "walk":
                up = [0, third, 7, 9] if i % 2 == 0 else [12, 10 if "7" in name else 9, 7, third]
                line = [(k, r + n, 1) for k, n in enumerate(up)][: song.bar // len(halves)]
                if after != r:  # Lean into the next chord from a half step away.
                    line[-1] = (line[-1][0], after + (1 if dice.random() < 0.5 else -1), 1)
            elif style == "boogie":
                up = [0, 0, 4, 4, 7, 7, 9, 9] if i % 2 == 0 else [10, 10, 9, 9, 7, 7, 4, 4]
                line = [(k * 0.5, r + n, 0.5) for k, n in enumerate(up)][: 8 // len(halves)]
            elif style == "two":
                line = [(0, r, 1.8), (2, r + 7 if r < 33 else r - 5, 1.6)][: 2 // len(halves) or 1]
                if i % 4 == 3 and len(halves) == 1:
                    line[-1:] = [(2, r + 7 if r < 33 else r - 5, 0.9), (3, after - 1, 0.9)]
            elif style == "ballad":
                line = [(0, r, 1.6), (1 + 2 / 3, r, 0.3), (2, r + 7 if r < 33 else r - 5, 1.5), (3 + 2 / 3, after + (2 if after < r else -1), 0.3)]
                if len(halves) > 1:
                    line = line[:2]
            elif style == "waltz":
                line = [(0, r if i % 2 == 0 else (r + 7 if r < 33 else r - 5), 2.2)]
            elif style == "cha":
                line = [(0, r, 1.2), (1.5, r + 7 if r < 33 else r - 5, 0.9), (3, r + 12 if r < 31 else r, 0.45), (3.5, after, 0.45)]
            elif style == "bo":
                line = [(0, r, .7), (.75, r, .7), (1.5, r, 1), (2.5, r + 10 if r > 29 else r + 12, .45), (3, r + 7 if r < 33 else r - 5, .9)]
            else:  # "drive": straight eighths, for the surf.
                line = [(k * 0.5, r if k < 6 or after == r else after - (1 if after > r else -1) * (8 - k), 0.5) for k in range(8)]
            for beat, note, beats in line:
                if note < 24:
                    note += 12
                song.put("bass", first + beat, slap_bass(note, song.long(first + beat, beats) * 0.93, loud * (1.0 if beat % 2 == 0 else 0.86) * dice.uniform(0.92, 1.05),
                                                         click * (1.6 if beat % 2 == 1 else 0.6)), 0.004, -0.004)


def drums(song, pattern, *names, fills=True, part="drums"):
    """`pattern` is {drum: steps}, a bar of x (hard), o (medium) and - (soft). 12 steps are triplets."""
    turn = 0
    for start, _, _, i, count in song.bars(*names):
        last = fills and i == count - 1
        if i == 0 and fills:
            song.put("cymbals", start, hit("crash", 0.5, turn))
        for name, steps in pattern.items():
            wide = song.bar / len(steps)
            for k, mark in enumerate(steps):
                turn += 1
                if mark == "." or (last and k * wide >= song.bar - 2 and name not in ("kick",)):
                    continue
                strong = {"x": 1.0, "o": 0.66, "-": 0.34}[mark] * dice.uniform(0.86, 1.05)
                where = "cymbals" if name in ("ride", "hat", "half", "open", "bell") else part
                song.put(where, start + k * wide, hit(name, strong, turn), 0.004, 0.005 if name in ("snare", "crack") else 0.0)
        if last:
            fill = [("snare", "ghost", "snare", "tom", "tom", "floor"), ("snare", "snare", "tom", "tom", "floor", "floor"), ("ghost", "snare", "crack", "snare", "floor", "crack")][int(dice.integers(3))]
            for k, name in enumerate(fill):
                song.put(part, start + song.bar - 2 + k / 3, hit(name, dice.uniform(0.6, 0.8) + 0.04 * k, k), 0.004)


SHUFFLE = {"kick": "x...x...", "crack": "..x...x.", "ride": "x.xox.xo", "ghost": "...-...-"}
ROCK = {"kick": "x...x.o.", "crack": "..x...x.", "half": "xoxoxoxo"}
TRIPLETS = {"kick": "x....ox.....", "snare": "...x.....x..", "hat": "xooxooxooxoo"}


def chops(song, *names, low=52, loud=0.6, beats=(1, 3), long=0.35, part="rhythm"):
    """Short guitar chords on the backbeat, strummed from the bottom."""
    for start, chord, _, _, _ in song.bars(*names):
        halves = chord.split(",")
        for beat in beats:
            for k, note in enumerate(close(halves[min(int(beat * len(halves) / song.bar), len(halves) - 1)], low)):
                song.put(part, start + beat, guitar(note, song.long(start + beat, long), loud * dice.uniform(0.85, 1.05)), 0.001, k * 0.006)


def shuffle_guitar(song, *names, loud=0.6, part="rhythm"):
    """Two strings, rocking between the fifth and the sixth."""
    for start, chord, _, i, _ in song.bars(*names):
        r = root(chord.split(",")[0], 40)
        for k in range(8):
            for note in (r, r + (7 if k % 4 < 2 else 9)):
                song.put(part, start + k * 0.5, guitar(note, song.long(start + k * 0.5, 0.42), loud * (1.0 if k % 2 == 0 else 0.72), mute=0.22), 0.004)


def arpeggios(song, *names, low=55, loud=0.55, part="rhythm", how=guitar):
    """Triplets up and down the chord, as every slow dance has."""
    for start, chord, _, _, _ in song.bars(*names):
        halves = chord.split(",")
        for h, name in enumerate(halves):
            n = close(name, low)[:3]
            climb = [root(name, low - 12), n[0], n[1], n[2], n[1], n[0]]
            for k in range(12 // len(halves)):
                beat = start + h * song.bar / len(halves) + k / 3
                song.put(part, beat, how(climb[k % 6], song.long(beat, 1.0), loud * (1.0 if k % 3 == 0 else 0.7)), 0.005)


def triplet_piano(song, *names, low=60, loud=0.4):
    for start, chord, _, _, _ in song.bars(*names):
        halves = chord.split(",")
        for k in range(song.bar * 3):
            for note in close(halves[min(int(k / 3 * len(halves) / song.bar), len(halves) - 1)], low):
                song.put("piano", start + k / 3, piano(note, song.long(start + k / 3, 0.33), loud * (1.0 if k % 3 == 0 else 0.68)), 0.005)


def choir(song, sound, *names, low=57, loud=0.6, beats=None, size=1.0, part="voices", voices=3):
    """The group behind the singer, each on a note of the chord."""
    for start, chord, _, _, _ in song.bars(*names):
        halves = chord.split(",")
        for h, name in enumerate(halves):
            for k, note in enumerate(close(name, low)[:voices]):
                first = start + h * song.bar / len(halves)
                for beat, long in beats or [(0, song.bar / len(halves))]:
                    song.put(part, first + beat, sing(sound, note, song.long(first + beat, long) * 0.97, loud, size * (1.0 + 0.04 * k)), 0.012)


def riff(song, part, steps, how, *names, low=57, loud=0.7, harmony=(0,), every=1, **more):
    """The same figure for each chord, moved to its root."""
    for start, chord, _, i, _ in song.bars(*names):
        if i % every == every - 1:
            for up in harmony:
                play(song, part, start, steps, how, root(chord.split(",")[0], low), loud, up, **more)


def finish(song, chord, low=40, late=0.0):
    """The last chord, everybody together."""
    end = song.beats
    song.put("bass", end, slap_bass(max(root(chord, 28) - 12, 28) if root(chord, 28) > 38 else root(chord, 28), 1.6, 0.9))
    for k, note in enumerate([root(chord, low)] + close(chord, 55)):
        song.put("rhythm", end, guitar(note, 2.4, 0.7), 0.001, k * 0.012)
    song.put("drums", end, hit("kick", 1.0))
    song.put("cymbals", end, hit("crash", 0.8))


def blues(key):
    scale = [root(key, 0) + n for n in (0, 2, 4, 5, 7, 9, 11)]
    name = lambda n: ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"][n % 12]
    return BLUES.format(*[name(n) for n in scale])


# The songs

def comet_hop():
    """Rock and roll in A: slapback guitar, slapped bass, two saxophones that answer."""
    song = Song(168, 0.6)
    b = blues("A")
    song.form(("intro", "A7 A7 A7 E7"), ("verse", b), ("sax", b), ("bridge", "D7 D7 A7 A7 B7 B7 E7 E7"), ("verse", b), ("stops", b), ("solo", b), ("out", b[:-2] + "A7"), ("tag", "D7 E7"))
    a, playing = 57, ("verse", "sax", "bridge", "solo", "out", "tag")
    bass_line(song, "walk", *playing, "intro", click=0.35)
    drums(song, SHUFFLE, *playing)
    shuffle_guitar(song, "verse", "sax", "solo", "out", loud=0.5)
    chops(song, "bridge", "sax", "tag", low=57)
    lick = "7:.5 9:.5 10:.5! 12:1^ 10:.5 9:.5 7:.5"
    for start in song.start("intro"):
        for i in range(3):
            play(song, "lead", start + i * 4, lick, lead_guitar, 57 + [0, 0, 12][i], 0.85)
        play(song, "lead", start + 12, "E5:.5! E5:.5 G5:.5 E5:.5 D5:.5 C#5:.5 B4:.5 G#4:.5", lead_guitar, None, 0.9)
    head = [(0, "A4:.5 C5:.5 C#5:.5 E5:1! r:.5 E5:.5 F#5:.5"), (4, "D5:1.5~ C5:.5 A4:1 r:1"), (8, "A4:.5 C5:.5 C#5:.5 E5:1! r:.5 G5:.5 F#5:.5"), (12, "E5:2.5~ r:1.5"),
            (16, "D5:.5 F5:.5 F#5:.5 A5:1! r:.5 A5:.5 B5:.5"), (20, "C6:1^ A5:.5 F#5:.5 D5:1 r:1"), (24, "A4:.5 C5:.5 C#5:.5 E5:1! r:.5 E5:.5 F#5:.5"), (28, "E5:1 C#5:.5 A4:1.5 r:1"),
            (32, "B4:.5 E5:.5 G#5:.5 B5:1! r:.5 A5:.5 G#5:.5"), (36, "A5:1 F#5:.5 D5:1.5 r:1"), (40, "A5:.5! G5:.5 E5:.5 D5:.5 C5:.5 C#5:.5 A4:1"), (44, "r:4")]
    for start in song.start("verse") + song.start("out"):
        for beat, text in head:
            play(song, "lead", start + beat, text, lead_guitar, None, 0.85)
    riff(song, "saxes", "r:1.5 12:.5! 10:.5' 12:1.5_", lambda *k: lead_sax(*k), "verse", "out", low=52, harmony=(0, 4), every=2, loud=0.6)
    # Saxophone chorus: honks on one note, then runs.
    solo = ["12:.5! 12:.5 12:.5 10:.5 12:1.5! r:.5", "7:.5 9:.5 10:.5 12:.5 15:.5 12:.5 10:.5 9:.5", "16:1^! 15:.5 12:.5 10:.5 9:.5 7:1", "0:.5 3:.5 4:.5 7:.5 9:.5 12:1.5~"]
    for start, chord, _, i, _ in song.bars("sax"):
        play(song, "sax", start, solo[i % 4], honk, root(chord, 57), 0.85)
    for start, chord, _, i, _ in song.bars("bridge"):
        play(song, "lead", start, ["0:.5 4:.5 7:.5 12:1.5! 9:1", "10:.5 9:.5 7:.5 4:1.5~ r:1"][i % 2], lead_guitar, root(chord, 57), 0.8)
    riff(song, "saxes", "0:2.5 r:1.5", lambda *k: lead_sax(*k), "bridge", low=50, harmony=(4, 10), loud=0.5)
    # The band stops, and the guitar fills the holes.
    for start, chord, _, i, _ in song.bars("stops"):
        if i < 8:
            for part, x in (("drums", hit("crack", 1.0)), ("drums", hit("kick", 1.0)), ("bass", slap_bass(root(chord, 28), 0.2, 0.9))):
                song.put(part, start, x, 0.002)
            for note in close(chord, 57):
                song.put("rhythm", start, guitar(note, 0.18, 0.8), 0.002)
            play(song, "lead", start, ["r:1 12:.5 12:.5 15:.5^ 12:.5 10:.5 7:.5", "r:1 10:.5^ 7:.5 3:.5 4:.5 0:1~", "r:1 7:1/3 9:1/3 10:1/3 12:1/3 15:1/3 16:1/3 19:1! ", "r:1 12:.5 10:.5 7:.5 4:.5 0:1"][i % 4], lead_guitar, root(chord, 57), 0.9)
            for k in (1, 2, 3):
                song.put("claps", start + k, hit("clap", 0.7, k + i), 0.012)
        else:
            play(song, "lead", start, "0:.5 4:.5 7:.5 9:.5 10:.5 9:.5 7:.5 4:.5", lead_guitar, root(chord, 57), 0.85)
            for k in range(4):
                song.put("drums", start + k, hit("snare" if k % 2 else "kick", 0.9, k), 0.003)
                song.put("bass", start + k, slap_bass(root(chord, 28) + (0, 4, 7, 9)[k], 0.3, 0.8), 0.003)
    licks = ["12:1/3 15:1/3 16:1/3 12:1/3 15:1/3 16:1/3 19:1! 16:1~", "19:.5 15:.5^ 12:.5 10:.5 12:1.5~ r:.5", "10:.5 12:.5 10:.5 7:.5 9:.5 7:.5 4:.5 3:.5", "4:.5 7:.5 9:.5 12:1^ 12:.5 r:1"]
    for start, chord, _, i, _ in song.bars("solo"):
        play(song, "lead", start, licks[(i + i // 4) % 4], lead_guitar, root(chord, 57), 0.92)
    for start in song.start("tag"):
        play(song, "lead", start, "D5:.5 F#5:.5 A5:1! F#5:.5 A5:.5 C6:1! E5:.5 G#5:.5 B5:1! G#5:.5 E5:.5 D5:.5 B4:.5", lead_guitar, None, 0.95)
    finish(song, "A6")
    return song, {"bass": -15, "drums": -14, "cymbals": -23, "rhythm": -21, "lead": -14, "saxes": -20, "sax": -14.5, "claps": -22}, {"lead": "slap", "rhythm": "amp"}


def route_57():
    """A guitar boogie in E for two hands and a road at night."""
    song = Song(152, 0.64)
    b = blues("E")
    song.form(("intro", "E7 E7 E7 B7"), ("a", b), ("b", b), ("bridge", "A7 A7 E7 E7 F#7 F#7 B7 B7"), ("a", b), ("trade", b), ("a", b[:-2] + "E7"), ("tag", "E7"))
    bass_line(song, "boogie", "a", "b", "trade", click=0.2)
    bass_line(song, "walk", "bridge", "tag")
    drums(song, SHUFFLE, "a", "b", "bridge", "trade")
    drums(song, {"kick": "x...x...", "stick": "..x...x."}, "intro", fills=False)
    boogie = ["0:.5 4:.5 7:.5 9:.5 10:.5 9:.5 7:.5 4:.5", "0:.5 4:.5 7:.5 9:.5 12:1! 10:.5 9:.5"]
    for name in ("intro", "a"):
        for start, chord, _, i, _ in song.bars(name):
            play(song, "lead", start, boogie[i % 2], lead_guitar, root(chord, 40), 0.85)
            play(song, "second", start, boogie[i % 2], lead_guitar, root(chord, 52), 0.55) if name == "a" else None
    chops(song, "b", "bridge", "trade", low=56, loud=0.65)
    tune = ["7:.5^ 9:.5 7:.5 4:.5 0:1 r:1", "3:.5^ 4:.5 7:.5 9:1 7:.5 r:1", "12:1^! 10:.5 9:.5 7:.5 9:.5 7:1", "4:.5 3:.5 0:.5 -3:.5 0:1.5~ r:.5"]
    for start, chord, _, i, _ in song.bars("b"):
        play(song, "lead", start, tune[i % 4], lead_guitar, root(chord, 60) if i % 4 != 2 else root(chord, 57), 0.85)
    for start, chord, _, i, _ in song.bars("bridge"):
        play(song, "lead", start, ["12:1/3 12:1/3 12:1/3 12:1! 10:.5 9:.5 7:1", "4:.5 7:.5 9:.5 10:.5 9:1~ r:1"][i % 2], lead_guitar, root(chord, 57), 0.85)
        play(song, "saxes", start, "0:3.5 r:.5", lead_sax, root(chord, 50) + 4, 0.5)
        play(song, "saxes", start, "0:3.5 r:.5", lead_sax, root(chord, 50) + 10, 0.5)
    for start, chord, _, i, _ in song.bars("trade"):
        if i % 4 < 2:
            play(song, "sax", start, ["12:.5! 10:.5 12:1^ r:.5 9:.5 7:1", "10:1/3 9:1/3 7:1/3 4:1 0:1.5_ r:.5"][i % 2], honk, root(chord, 57), 0.8)
        else:
            play(song, "lead", start, ["12:1/3 15:1/3 16:1/3 19:1! 16:.5 12:.5 10:1", "7:.5 9:.5 10:.5 12:1.5~ r:1"][i % 2], lead_guitar, root(chord, 57), 0.95)
    for start in song.start("tag"):
        play(song, "lead", start, "E3:.5 G#3:.5 B3:.5 C#4:.5 D4:.5 D#4:.5 E4:1!", lead_guitar, None, 0.95)
    finish(song, "E7")
    return song, {"bass": -15, "drums": -15, "cymbals": -23, "rhythm": -21, "lead": -13.5, "second": -20, "saxes": -21, "sax": -14.5}, {"lead": "slap", "second": "slap", "rhythm": "amp"}


def one_more_song():
    """A slow dance in C. One singer up front, three behind, and a bass who has said all he will."""
    song = Song(70, tail=5.0)
    song.dance = "slow"
    verse, middle = "C Am F G7 C Am F,G7 C", "F Fm C C7 F Fm D7 G7"
    song.form(("intro", "C Am F G7"), ("verse", verse), ("verse2", verse), ("bridge", middle), ("sax", "C Am F G7"), ("last", verse), ("tag", "F,Fm"))
    bass_line(song, "ballad", click=0.05)
    drums(song, TRIPLETS, "verse", "verse2", "bridge", "sax", "last")
    drums(song, {"hat": "xooxooxooxoo"}, "intro", fills=False)
    arpeggios(song, "intro", "verse", "verse2", "sax", "last", "tag", low=55)
    triplet_piano(song, "verse2", "bridge", "last", low=60, loud=0.36)
    choir(song, "ooh", "intro", "verse", "sax", low=57)
    choir(song, "doo", "verse2", "last", low=57, beats=[(0, 1.6), (1 + 2 / 3, 0.33), (2, 1.6), (3 + 2 / 3, 0.33)], loud=0.55)
    choir(song, "aah", "bridge", low=60, loud=0.62)
    for start, chord, _, i, _ in song.bars("verse", "verse2", "last"):  # The bass singer.
        r = root(chord.split(",")[0], 36)
        play(song, "low", start, "r:2 0:1/3 0:1/3 0:1/3 0:1/3 4:1/3 7:1/3" if i % 2 else "0:1 r:2 7:1/3 5:1/3 4:1/3", singer("dum", 0.9, breath=0.01), r, 0.7)
    tune = ("r:1 E5:1 G5:1.5~ E5:.5 A5:3~ G5:.5 E5:.5 C5:1.5 D5:.5 F5:1.5~ E5:.5 D5:3~ r:1 "
            "r:1 E5:1 G5:1.5~ C6:.5^ A5:2.5~ G5:.5 E5:1 A5:1^ G5:1/3 F5:1/3 E5:1/3 D5:1 B4:1 C5:3~ r:1")
    high = "C6:3~ A5:1 Ab5:2.5~ G5:.5 F5:1 E5:3~ G5:1 Bb5:2~ A5:1 G5:1 A5:3~ C6:1 C6:2^~ Ab5:1 F5:1 F#5:2~ A5:1 F#5:1 G5:2~ A5:2/3 B5:2/3 D6:2/3"
    for name, sound in (("verse", "ohh"), ("verse2", "aah"), ("last", "aah")):
        for start in song.start(name):
            play(song, "singer", start, tune, singer(sound, 1.1, breath=0.03), None, 0.85, late=0.02)
    play(song, "singer", song.start("bridge")[0], high, singer("aah", 1.12, breath=0.03), None, 0.95, late=0.02)
    play(song, "sax", song.start("sax")[0], "G4:.5^ E5:2.5~ D5:1/3 C5:1/3 B4:1/3 C5:2.5~ B4:.5 A4:1 C5:1/3 D5:1/3 F5:1/3 A5:2.5~! G5:.5 G5:1.5~ F5:.5 D5:2/3 B4:2/3 G4:2/3", lead_sax, None, 0.75)
    play(song, "singer", song.start("tag")[0], "A5:2~ Ab5:2~ G5:4~", singer("ooh", 1.12, breath=0.03), None, 0.85)
    for k, note in enumerate((48, 55, 60, 64, 67, 71)):
        song.put("rhythm", song.beats, guitar(note, 3.5, 0.6), 0.001, k * 0.05)
    choir_end = [sing("ooh", n, 3.2, 0.6) for n in (55, 60, 64)]
    for x in choir_end:
        song.put("voices", song.beats, x)
    song.put("bass", song.beats, slap_bass(36, 2.5, 0.8, 0.0))
    song.put("cymbals", song.beats, hit("ride", 0.7))
    return song, {"bass": -16, "drums": -19, "cymbals": -27, "rhythm": -20, "piano": -24, "voices": -19, "low": -19, "singer": -14, "sax": -14}, {"rhythm": "tremolo"}


def shoo_da_loo():
    """The same corner, a faster night: nonsense in F with handclaps."""
    song = Song(132, 0.64)
    a, middle = "F Dm Bb C7 F Dm Bb,C7 F", "Bb Bb F F G7 G7 C7 C7"
    song.form(("intro", "F F F C7"), ("a", a), ("a", a), ("b", middle), ("a", a), ("sax", a + " " + a), ("b", middle), ("a", a), ("tag", "Bb C7"))
    play(song, "low", 0, "F2:.5! F2:.5 F2:.5 A2:.5 C3:.5 C3:.5 D3:.5 C3:.5 F2:.5! F2:.5 F2:.5 A2:.5 C3:1 A2:1 F2:.5! F2:.5 F2:.5 A2:.5 C3:.5 C3:.5 D3:.5 C3:.5 C3:1 Bb2:1 A2:1 G2:1", singer("dum", 0.9, breath=0.01), None, 0.9)
    bass_line(song, "walk", "a", "b", "sax", "tag")
    drums(song, SHUFFLE, "a", "b", "sax")
    for start, _, _, i, _ in song.bars():
        for k in (1, 3):
            song.put("claps", start + k, hit("clap", 0.75, i + k), 0.01)
            song.put("claps", start + k, hit("clap", 0.5, i + k + 3), 0.014)
    chops(song, "a", "sax", "tag", low=57)
    triplet_piano(song, "b", low=62, loud=0.4)
    choir(song, "shoo", "a", low=57, beats=[(0, 0.95)], loud=0.7)
    choir(song, "doo", "a", low=57, beats=[(1, 0.5), (1.5, 0.5)], loud=0.6)
    choir(song, "wop", "a", low=57, beats=[(2, 1.0)], loud=0.75)
    choir(song, "aah", "b", low=60, loud=0.6)
    choir(song, "doo", "sax", low=57, beats=[(0.5, 0.45), (1.5, 0.45), (2.5, 0.45)], loud=0.55)
    for start, chord, _, i, _ in song.bars("a", "b"):
        play(song, "low", start, "0:.5! 0:.5 r:.5 0:.5 4:.5 7:.5 9:.5 7:.5" if i % 2 == 0 else "0:1! r:1 7:.5 5:.5 4:.5 2:.5", singer("dum", 0.9, breath=0.01), root(chord.split(",")[0], 38), 0.75)
    tune = "A4:.5 C5:.5 F5:1! F5:.5 E5:.5 D5:1 F5:.5 D5:.5 C5:1.5~ r:1.5 Bb4:.5 D5:.5 F5:1! G5:.5 F5:.5 D5:1 E5:.5 G5:.5 E5:1.5~ r:1.5 " \
           "A4:.5 C5:.5 F5:1! F5:.5 G5:.5 A5:1 A5:.5 F5:.5 D5:1.5~ r:1.5 D5:1 F5:1 E5:.5 D5:.5 C5:1 F5:2.5~ r:1.5"
    for k, start in enumerate(song.start("a")):
        play(song, "singer", start, tune, singer(["bah", "doo", "bah", "bah"][k % 4], 1.1), None, 0.85, late=0.01)
    for start in song.start("b"):
        play(song, "singer", start, "D5:2~ F5:2~ Bb5:3~ A5:1 A5:2~ F5:1 C5:1 F5:3~ r:1 B4:2~ D5:2 G5:3~ F5:1 E5:2~ G5:2 Bb5:1.5^~ G5:.5 E5:1 C5:1", singer("aah", 1.12), None, 0.9, late=0.02)
    solo = ["12:.5! 12:.5 9:.5 12:1^ 9:.5 7:.5 4:.5", "0:.5 3:.5 4:.5 7:.5 9:1~ 7:1", "7:.5 9:.5 12:.5 14:.5 16:1!~ 14:.5 12:.5", "9:1/3 12:1/3 9:1/3 7:.5 4:.5 2:.5 0:1.5_"]
    for start, chord, _, i, _ in song.bars("sax"):
        play(song, "sax", start, solo[i % 4], honk, root(chord.split(",")[0], 55), 0.85)
    play(song, "singer", song.start("tag")[0], "D5:.5 F5:.5 Bb5:1! A5:1 G5:1 E5:1! G5:1! C6:2!~", singer("bah", 1.1), None, 0.95)
    finish(song, "F6")
    for n in (57, 60, 65, 69):
        song.put("voices", song.beats, sing("wah", n, 1.8, 0.7))
    return song, {"bass": -16, "drums": -17, "cymbals": -25, "rhythm": -22, "piano": -24, "voices": -17.5, "low": -17.5, "singer": -14, "sax": -14, "claps": -21}, {"rhythm": "amp"}


def ten_cents():
    """Boogie piano in G, on a piano nobody has tuned since the Navy."""
    song = Song(160, 0.62)
    b = blues("G")
    song.form(("intro", "G7 G7 C7 D7"), ("one", b), ("two", b), ("breaks", b), ("bridge", "C7 C7 G7 G7 A7 A7 D7 D7"), ("three", b), ("four", b[:-2] + "G7"), ("tag", "C7 D7"))
    song.dance = "jitterbug"
    for start, chord, _, i, _ in song.bars("one", "two", "bridge", "three", "four"):  # The left hand.
        r = root(chord, 31)
        for k, n in enumerate((0, 4, 7, 9, 10, 9, 7, 4) if i % 2 == 0 else (0, 4, 7, 9, 12, 9, 7, 4)):
            song.put("left", start + k * 0.5, piano(r + n, song.long(start + k * 0.5, 0.45), 0.8 if k % 2 == 0 else 0.6, 0.07), 0.005)
            song.put("left", start + k * 0.5, piano(r + n + 12, song.long(start + k * 0.5, 0.4), 0.45, 0.07), 0.006)
    bass_line(song, "walk", "one", "two", "bridge", "three", "four", "tag", loud=0.7)
    drums(song, {"kick": "x.......", "ghost": "xoxoxoxo", "snare": "..o...o."}, "one", "two", "bridge", "three", "four")
    play(song, "right", 0, "G5:1/3 A#5:1/3 B5:1/3 D6:.5! B5:.5 G5:.5 E5:.5 D5:1 G4:1/3 A#4:1/3 B4:1/3 D5:.5 E5:.5 G5:1 r:1 E5:1/3 G5:1/3 C6:1/3 E6:.5! C6:.5 A#5:.5 G5:.5 E5:1 F#5:.5 A5:.5 C6:.5 D6:1! C6:.5 A5:.5 F#5:.5", tack_piano, None, 0.85)
    two = lambda *notes: notes
    figures = {
        "one": ["7:.5 9:.5 12:1! 9:.5 12:1 r:.5", "15:.5 16:.5 12:.5 9:.5 7:1 r:1", "7:.5 9:.5 12:1! 9:.5 12:1 r:.5", "16:.5 15:.5 12:.5 10:.5 9:.5 7:.5 4:1"],
        "two": ["12:1/3 16:1/3 19:1/3 12:1/3 16:1/3 19:1/3 12:1/3 16:1/3 19:1/3 22:1!", "19:.5 16:.5 15:.5 12:.5 10:1 r:1", "24:.5! 22:.5 19:.5 16:.5 15:1/3 16:1/3 12:1/3 9:1", "7:.5 9:.5 10:.5 12:1.5 r:1"],
        "three": ["19:.25 21:.25 19:.25 21:.25 19:.25 21:.25 19:.25 21:.25 19:1! 16:1", "15:.5 16:.5 19:.5 16:.5 12:1 9:1", "24:.5! 24:.5 22:.5 21:.5 19:.5 16:.5 12:1", "10:.5 9:.5 7:.5 4:.5 3:.5 4:.5 0:1"],
        "four": ["12:.5! 24:.5 12:.5 24:.5 10:.5 22:.5 9:.5 21:.5", "7:.5 19:.5 9:.5 21:.5 10:1! 22:1!", "16:1/3 15:1/3 12:1/3 16:1/3 15:1/3 12:1/3 16:1/3 15:1/3 12:1/3 9:1", "7:.5 10:.5 12:.5 16:1.5! r:1"],
        "bridge": ["12:.5 14:.5 16:1! 19:1 16:1", "15:.5 16:.5 12:1 9:1 r:1"],
    }
    for name, licks in figures.items():
        for start, chord, _, i, _ in song.bars(name):
            r = root(chord, 60)
            play(song, "right", start, licks[i % len(licks)], tack_piano, r, 0.8)
            if name in ("one", "bridge", "four"):  # Thick with a third below.
                second(song, "right", start, licks[i % len(licks)], tack_piano, r, 0.5)
            else:
                for beat in (1.5, 3.5):
                    for n in close(chord, 58)[1:3]:
                        song.put("right", start + beat, tack_piano(n, 0.12, 0.45, ""), 0.004)
    for start, chord, _, i, _ in song.bars("breaks"):
        r = root(chord, 60)
        if i % 4 < 3 and i < 8:
            for n in (r - 12, r - 24, r, r + 4, r + 10):
                song.put("right", start, tack_piano(n, 0.16, 0.9, ""), 0.003)
            song.put("drums", start, hit("crack", 0.8, i), 0.003)
            play(song, "right", start, ["r:1 19:.5 18:.5 17:.5 16:.5 12:1", "r:1 16:1/3 15:1/3 12:1/3 10:.5 9:.5 7:1", "r:1 12:.25 14:.25 15:.25 16:.25 19:.5 21:.5 24:1!"][i % 4], tack_piano, r, 0.9)
        else:
            for k, n in enumerate((0, 4, 7, 9, 10, 9, 7, 4)):
                song.put("left", start + k * 0.5, piano(r - 24 + n, 0.2, 0.75, 0.07), 0.004)
                song.put("left", start + k * 0.5, piano(r - 12 + n, 0.2, 0.6, 0.07), 0.004)
            play(song, "right", start, "12:.5 16:.5 19:.5 16:.5 22:.5! 19:.5 16:.5 12:.5", tack_piano, r, 0.8)
    # A thumb down the keys and out.
    for k, n in enumerate(range(96, 60, -1)):
        if n % 12 in (0, 2, 4, 5, 7, 9, 11):
            song.put("right", song.start("tag")[0] + 2 + k * 0.05, tack_piano(n, 0.12, 0.6, ""), 0.001)
    play(song, "right", song.start("tag")[0], "C5:.5! E5:.5 G5:.5 A5:.5 r:2 D5:.5! F#5:.5 A5:.5 C6:.5 D6:.5 C6:.5 A5:.5 F#5:.5", tack_piano, None, 0.9)
    for n in (31, 43, 59, 62, 64, 67, 71, 79):
        song.put("right", song.beats, tack_piano(n, 1.8, 0.85, ""), 0.003)
    song.put("bass", song.beats, slap_bass(31, 1.4, 0.9))
    song.put("cymbals", song.beats, hit("crash", 0.6))
    return song, {"left": -16.5, "right": -13, "bass": -18, "drums": -20, "cymbals": -26}, {}


def blue_plate():
    """A saxophone that is late for work, in B flat."""
    song = Song(144, 0.64)
    b = blues("Bb")
    song.form(("intro", "Bb7 Bb7 Eb7 F7"), ("head", b), ("head", b), ("solo", b), ("bridge", "Eb7 Eb7 Bb7 Bb7 C7 C7 F7 F7"), ("solo2", b), ("head", b[:-2] + "Bb7"), ("tag", "Eb7 F7"))
    bass_line(song, "walk", loud=0.85)
    drums(song, SHUFFLE, "head", "solo", "bridge", "solo2")
    drums(song, {"kick": "x...x...", "crack": "..x...x."}, "intro", "tag", fills=False)
    shuffle_guitar(song, "head", "solo", "solo2", loud=0.5)
    triplet_piano(song, "bridge", "solo2", low=62, loud=0.4)
    chops(song, "bridge", low=58)
    head = ["0:.5! 0:.5 r:.5 3:.5^ 4:.5 0:.5 r:1", "7:.5! 7:.5 r:.5 10:.5 9:.5 7:.5 r:1", "0:.5! 0:.5 r:.5 3:.5^ 4:.5 7:1.5~", "12:1! 10:.5 7:.5 4:.5 0:1.5_"]
    for start, chord, _, i, _ in song.bars("head"):
        play(song, "sax", start, head[i % 4], honk, root(chord, 53), 0.9)
        if i % 4 == 1:
            play(song, "lead", start, "r:2.5 12:.5^ 10:.5 7:.5", lead_guitar, root(chord, 57), 0.7)
    play(song, "sax", 0, "F4:.5! F4:.5 F4:.5 G4:.5 Bb4:1!~ r:1 F4:.5! F4:.5 F4:.5 G4:.5 Db5:1!^ Bb4:1 Eb4:.5 G4:.5 Bb4:.5 C5:.5 Db5:1! Bb4:1 F5:3!~ r:1", honk, None, 0.95)
    one = ["12:1.5! 12:.5 12:1/3 12:1/3 12:1/3 12:1_", "15:.5^ 12:.5 10:.5 7:.5 9:.5 7:.5 4:1", "r:.5 7:.5 9:.5 10:.5 12:.5 14:.5 15:.5 16:.5", "19:1.5!~ 16:.5 15:.5 12:.5 10:1", "7:1/3 9:1/3 7:1/3 4:.5 0:.5 -5:1 r:1"]
    two = ["0:.5! 12:.5! 0:.5! 12:.5! 0:.5! 12:1.5!", "10:1/3 12:1/3 10:1/3 7:1/3 9:1/3 7:1/3 4:1 0:1", "12:.5 16:.5 19:1.5!^ 19:.5 16:1_", "15:1/3 16:1/3 12:1/3 9:.5 12:.5 7:1.5~ r:.5"]
    for start, chord, _, i, _ in song.bars("solo"):
        play(song, "sax", start, one[i % 5], honk, root(chord, 55), 0.9)
    for start, chord, _, i, _ in song.bars("solo2"):
        play(song, "sax", start, two[i % 4], honk, root(chord, 55), 0.95)
    for start, chord, _, i, _ in song.bars("bridge"):
        play(song, "sax", start, ["4:2.5~ 7:.5 9:.5 10:.5", "9:1.5~ 7:.5 4:1 r:1"][i % 2], lead_sax, root(chord, 55), 0.8)
        for n in (4, 10):
            play(song, "voices", start, "0:.5 r:1 0:.5 r:2", singer("bah"), root(chord, 50) + n, 0.6)
    play(song, "sax", song.start("tag")[0], "Eb5:.5! Db5:.5 Bb4:.5 G4:.5 Eb4:1 r:1 F4:.5! A4:.5 C5:.5 Eb5:.5 F5:1!~ A4:.5 F4:.5 Bb4:2.5!~", honk, None, 0.95)
    finish(song, "Bb7")
    return song, {"bass": -15.5, "drums": -15, "cymbals": -23, "rhythm": -21, "lead": -18, "piano": -23, "sax": -12.5, "voices": -21}, {"lead": "slap", "rhythm": "amp"}


def after_the_dishes():
    """A blues in F for the last hour, when the chairs are up."""
    song = Song(68, tail=5.0)
    song.dance = "slow"
    b = "F7 Bb7 F7 F7 Bb7 Bb7 F7 D7 Gm7 C7 F7,Bb7 F7,C7"
    song.form(("intro", "Gm7 C7"), ("one", b), ("two", b), ("three", "F7 Bb7 F7 F7 Bb7 Bb7 F7 D7 Gm7 C7 F7 F7"))
    bass_line(song, "walk", click=0.03, loud=0.75)
    drums(song, {"kick": "x.....o.....", "ghost": "x..x..x..x..", "ride": "x..x.ox..x.o", "stick": "...o.....o.."}, "one", "two", "three", fills=False)
    for start, chord, _, i, _ in song.bars():
        halves = chord.split(",")
        for h, name in enumerate(halves):
            for beat in ((0, 1 + 2 / 3) if len(halves) == 1 else (0,)):
                for n in close(name, 58):
                    song.put("piano", start + h * 2 + beat, piano(n, 0.9 if beat == 0 else 1.4, 0.4), 0.012)
        if i % 2 == 1:
            play(song, "piano", start, "r:2 12:1/3 15:1/3 16:1/3 19:1", lambda n, s, l, m: piano(n, s, l), root(halves[0], 65), 0.5)
    chops(song, "two", "three", low=55, loud=0.4, long=0.2)
    lines = [
        ("one", ["r:1 C4:2/3^ Eb4:1/3 F4:2~", "Ab4:1/3^ F4:1/3 Eb4:1/3 F4:3~", "r:1 C5:2/3^ A4:1/3 F4:1/3 Eb4:1/3 C4:1/3 F4:1", "F4:2~ r:2",
                 "r:1 F4:1/3 Ab4:1/3 Bb4:1/3 Db5:2~^", "Bb4:2/3 Ab4:1/3 F4:1 Ab4:1/3 Bb4:1/3 Ab4:1/3 F4:1", "F4:2~ r:2", "C5:1.5~^ A4:.5 F#4:1 A4:1",
                 "Bb4:2~ D5:2/3 F5:1/3 D5:1", "C5:1.5~ Bb4:.5 G4:1/3 E4:1/3 Eb4:1/3 C4:1", "F4:3~ r:1", "r:4"]),
        ("two", ["F5:1.5!~^ Eb5:.5 C5:1/3 Ab4:1/3 F4:1/3 F4:1", "F4:1/3 Ab4:1/3 Bb4:1/3 Db5:1~ Bb4:2~", "C5:3~ r:1", "r:3 C5:1/3 Eb5:1/3 F5:1/3",
                 "Ab5:2!~^ F5:1 Db5:1", "Ab5:2/3^ F5:1/3 Db5:1 Bb4:2~", "Ab4:1/3 A4:1/3 C5:1/3 F5:2~ Eb5:1", "C5:1~^ A4:1 F#4:1/3 A4:1/3 C5:1/3 D5:1~",
                 "Bb5:2!~ A5:1/3 G5:1/3 F5:1/3 D5:1", "E5:1/3 G5:1/3 E5:1/3 C5:2~ Bb4:1", "A4:1.5~ F4:.5 Ab4:1/3 F4:1/3 Eb4:1/3 F4:1", "F4:2~ r:2"]),
        ("three", ["r:1 A4:1/3 C5:1/3 Eb5:1/3 F5:2~", "Ab4:1/3 Bb4:1/3 Db5:1/3 F5:3~", "C5:3~ r:1", "r:1 C5:1/3 A4:1/3 F4:1/3 Eb4:2~", "Db5:2~^ Bb4:1 Ab4:1", "F4:3~ r:1",
                   "C5:2~^ A4:1 F4:1", "F#4:2~ A4:1 C5:1", "Bb4:3~ D5:1", "C5:2~ G4:1 E4:1", "F4:3~ r:1", "C4:2/3 D4:1/3 F4:3~"]),
    ]
    play(song, "sax", 0, "D5:1.5~^ C5:.5 Bb4:1 G4:1 E4:2/3 G4:1/3 Bb4:1 C5:2~", lead_sax, None, 0.6)
    for name, text in lines:
        play(song, "sax", song.start(name)[0], " ".join(text), lead_sax, None, 0.72, late=0.03)
    for n in (41, 53, 57, 60, 63, 67):
        song.put("piano", song.beats, piano(n, 3.5, 0.45), 0.02)
    song.put("bass", song.beats, slap_bass(29, 2.8, 0.7, 0.0))
    song.put("cymbals", song.beats, hit("ride", 0.6))
    return song, {"bass": -16, "drums": -23, "cymbals": -28, "rhythm": -25, "piano": -20, "sax": -13}, {"rhythm": "amp"}


def cha_cha_lot():
    """One, two, cha-cha-cha, in D minor, for people who learned it from a diagram."""
    song = Song(122, 0.5)
    song.dance = "chacha"
    a, middle = "Dm A7 A7 Dm Dm A7 A7 Dm", "Gm C7 F Bb Gm A7 Dm,A7 Dm"
    song.form(("intro", "Dm Dm A7 A7"), ("a", a), ("a2", a), ("b", middle), ("a", a), ("breaks", "Dm A7 Dm A7 Dm A7 Dm A7"), ("b", middle), ("a2", a), ("tag", "Dm,A7 Dm"))
    every = ("intro", "a", "a2", "b", "breaks", "tag")
    bass_line(song, "cha", "a", "a2", "b", "breaks", "tag", click=0.05)
    turn = 0
    for start, chord, _, i, count in song.bars(*every):
        for beat, name, loud in [(0, "guiro_long", .8), (1, "guiro", .7), (1.5, "guiro", .6), (2, "guiro_long", .8), (3, "guiro", .7), (3.5, "guiro", .6)]:
            song.put("scrape", start + beat, hit(name, loud, turn)[: int(0.4 * RATE)], 0.004)
        for beat, name, loud in [(0, "conga_shut", .6), (.5, "conga_shut", .35), (1, "conga_shut", .9), (1.5, "conga_shut", .35), (2, "conga_shut", .5), (2.5, "conga_shut", .3), (3, "conga", .95), (3.5, "conga", .85)]:
            song.put("congas", start + beat, hit(name if not (i % 2 and beat == 1.5) else "tumba", loud, turn), 0.005)
            turn += 1
        for beat in (0, 1, 2, 3):
            song.put("bell", start + beat, hit("cowbell", (.75, .45, .65, .45)[beat], turn + beat), 0.004)
        if i == count - 1 or (count == 8 and i == 3):
            for k, name in enumerate(["timbale", "timbale", "timbale_low", "timbale", "timbale_low", "timbale_low"]):
                song.put("congas", start + 2 + k / 3, hit(name, 0.55 + 0.06 * k, k), 0.003)
    # The piano's montuno: hands in octaves, pushing over the bar line.
    for start, chord, _, i, _ in song.bars("a", "a2", "b", "breaks", "intro"):
        halves = chord.split(",")
        for k, beat in enumerate((0, 1, 1.5, 2.5, 3.5) if i % 2 == 0 else (0.5, 1.5, 2.5, 3, 3.5)):
            n = close(halves[min(int(beat * len(halves) / 4), len(halves) - 1)], 62)
            for note in ((n[0], n[0] + 12) if k % 2 == 0 else (n[1], n[2])):
                song.put("piano", start + beat, piano(note, 0.2, 0.7), 0.005)
    tune = "A5:1.5 F5:.5 D5:.5 E5:.5 F5:1 E5:1.5 C#5:.5 A4:2 r:.5 C#5:.5 E5:.5 G5:.5 Bb5:1 A5:.5 G5:.5 F5:1 r:1 D5:1/2 D5:1/2 D5:1! " \
           "A5:1.5 F5:.5 D5:.5 E5:.5 F5:1 G5:1.5 E5:.5 C#5:2 r:.5 A4:.5 C#5:.5 E5:.5 G5:.5 F5:.5 E5:.5 C#5:.5 D5:1! r:1 D5:1/2 D5:1/2 D5:1!"
    for name in ("a", "a2"):
        for start in song.start(name):
            play(song, "bells", start, tune, bells, None, 0.8)
            if name == "a2":
                second(song, "bells", start, tune, bells, None, 0.5)
    for name in ("b",):
        for start in song.start(name):
            answer = "D5:2.5~ Bb4:.5 G4:.5 A4:.5 Bb4:1.5~ G4:.5 E4:2 C5:2.5~ A4:.5 F4:.5 G4:.5 A4:1.5~ F4:.5 D4:2 Bb4:1 A4:.5 G4:1.5~ A4:1 C#5:1 E5:.5 G5:1.5!~ A4:1 F5:1 D5:.5 E5:.5 C#5:1 A4:1 D5:1! r:1 D5:.5' D5:.5' D5:1!"
            play(song, "sax", start, answer, lead_sax, None, 0.75)
            second(song, "sax", start, answer, lead_sax, None, 0.5)
    riff(song, "saxes", "r:2 0:.5!' 0:.5!' 0:1!", lambda *k: lead_sax(*k), "a2", "intro", low=57, harmony=(0, 7), every=2, loud=0.7)
    for start, chord, _, i, _ in song.bars("breaks"):  # Everybody shouts the feet.
        if i % 2 == 1:
            for n in (57, 61, 64):
                play(song, "voices", start, "r:2 0:.45! 0:.45! 0:.9!", singer("hey"), n, 0.8)
        else:
            play(song, "bells", start, "r:.5 12:.5 16:.5 14:.5 12:.5 7:.5 3:.5 0:.5", bells, 62, 0.8)
    play(song, "sax", song.start("tag")[0], "A4:.5 D5:.5 F5:1! E5:.5 C#5:.5 A4:1 D5:1! r:1 D5:.5!' D5:.5!' D5:1!", lead_sax, None, 0.9)
    for n in (38, 50, 62, 65, 69):
        song.put("piano", song.beats - 0.0, piano(n, 0.35, 0.8), 0.002)
    return song, {"bass": -16, "congas": -17, "scrape": -25, "bell": -27, "piano": -18, "bells": -14.5, "sax": -14.5, "saxes": -18, "voices": -17}, {}


def last_space():
    """What was left of a story when nobody would sing the words: A minor, then a half step up."""
    song = Song(88, tail=5.5)
    song.dance = "slow"
    a, middle = "Am F C G Am F E7 E7", "C G Am Em F C F E7"
    a2, end = "Bbm Gb Db Ab Bbm Gb F7 F7", "Gb Ebm Bbm Bbm"
    song.form(("intro", "Am Am"), ("a", a), ("a", a), ("b", middle), ("still", "Am F"), ("high", a2), ("end", end))
    beat_of_heart = {"kick": "x-......x-......"}
    drums(song, beat_of_heart, "intro", "still", "end", fills=False)
    drums(song, {"kick": "x..x....x.......", "snare": "....o.......o...", "hat": "x-o-x-o-x-o-x-o-"}, "a", "b", "high")
    bass_line(song, "two", "a", "b", "high", "end", click=0.05)
    for start, chord, _, i, _ in song.bars("intro", "a", "b", "high", "still", "end"):
        n = close(chord, 52)[:3]
        for k in range(8):
            song.put("rhythm", start + k * 0.5, guitar([root(chord, 40), n[0], n[1], n[2], n[1] + 12, n[2], n[1], n[0]][k], song.long(0, 1.4), 0.5 if k else 0.7), 0.006)
    # A twelve-string's worth of twang, low down, where the story is.
    tune = "A3:1.5 B3:.5 C4:1 E4:1 A4:3~ G4:.5 F4:.5 E4:2.5~ D4:.5 C4:1 D4:3~ r:1 A3:1.5 B3:.5 C4:1 E4:1 C5:2~^ B4:1 A4:1 G#4:3~ E4:1 E4:2~ r:2"
    for k, start in enumerate(song.start("a")):
        play(song, "lead", start, tune, lead_guitar, None, 0.85)
        if k:
            play(song, "lead", start, tune, lead_guitar, None, 0.45, 12)
    play(song, "lead", song.start("high")[0], tune, lead_guitar, None, 0.95, 1)
    play(song, "lead", song.start("high")[0], tune, lead_guitar, None, 0.6, 13)
    choir(song, "ooh", "a", low=57, loud=0.5)
    choir(song, "aah", "b", "high", low=60, loud=0.62, size=1.08)
    choir(song, "ooh", "still", "end", low=60, loud=0.5, size=1.1)
    play(song, "singer", song.start("b")[0], "E5:2.5~ G5:.5 C6:1^ B5:3~ D5:1 C5:1.5~ E5:.5 A5:2~ G5:3~ E5:1 F5:1.5~ A5:.5 C6:2~^ B5:1 G5:1 E5:2~ F5:1 A5:1 C6:1 D6:1 B5:2~ G#5:2~", singer("aah", 1.14, breath=0.03), None, 0.8)
    for start in song.start("intro") + song.start("still"):
        play(song, "bells", start, "E5:1 A5:1 C6:2 r:4", bells, None, 0.6)
    play(song, "bells", song.start("end")[0], "Bb5:2 Db6:2 Bb5:2 Gb5:2 F5:2 Db5:2 Bb4:4", bells, None, 0.6)
    # Far off, a horn.
    for start in song.start("still"):
        song.put("sax", start + 4, tenor(57, 1.6, 0.5), 0)
        song.put("sax", start + 4, tenor(61, 1.6, 0.5), 0)
    for k, n in enumerate((46, 53, 58, 61, 65, 70)):
        song.put("rhythm", song.beats, guitar(n, 4.0, 0.6), 0.001, k * 0.07)
    song.put("voices", song.beats, sing("ooh", 65, 3.6, 0.5, 1.1))
    return song, {"bass": -16, "drums": -18, "cymbals": -28, "rhythm": -20, "lead": -13.5, "voices": -19.5, "singer": -17, "bells": -19, "sax": -27}, {"lead": "deep", "rhythm": "tremolo"}


def two_forks():
    """A waltz in G for a table by the window."""
    song = Song(104, 0.62, bar=3, tail=5.0)
    song.dance = "waltz"
    a = "G Bm C D7 G Em Am D7"
    a_end, middle = "G Bm C Cm G D7 G G", "Em Bm C G Am Em A7 D7"
    song.form(("intro", "G C G D7"), ("a", a + " " + a_end), ("b", middle), ("sax", a + " " + a_end), ("b", middle), ("a", a + " " + a_end), ("tag", "C Cm G"))
    bass_line(song, "waltz", click=0.02)
    drums(song, {"ghost": "o.-.-.", "ride": "x.o.oo"}, "a", "b", "sax", fills=False)
    for start, chord, _, i, _ in song.bars():
        for beat in (1, 2):
            for k, n in enumerate(close(chord, 57)):
                song.put("rhythm", start + beat, guitar(n, 0.45, 0.5), 0.003, k * 0.008)
    tune = "D5:2 B4:1 D5:1 F#5:2 E5:2 C5:1 D5:1 A4:2 B4:2 G4:1 B4:1 E5:2 D5:1 C5:1 E5:1 F#5:3 D5:2 B4:1 D5:1 F#5:2 G5:2 E5:1 Eb5:1 G5:2 D5:2 G5:1 F#5:1 E5:1 A4:1 G4:3 r:3"
    for start in song.start("a"):
        play(song, "bells", start, tune, bells, None, 0.7)
    play(song, "sax", song.start("sax")[0], tune, lead_sax, None, 0.6, -12 + 12, late=0.03)
    for start in song.start("b"):
        play(song, "singer", start, "G5:2~ E5:1 F#5:2~ D5:1 E5:1 G5:1 C6:1 B5:3~ C6:2~ A5:1 G5:2~ B5:1 C#6:1 B5:1 G5:1 A5:2~ F#5:1", singer("ooh", 1.14, breath=0.03), None, 0.8)
        play(song, "bells", start, "r:3 r:1 D6:1 B5:1 r:3 r:1 D6:1 G6:1 r:3 r:1 B5:1 E6:1 r:3 F#6:1 D6:1 C6:1", bells, None, 0.4)
    choir(song, "ooh", "b", "sax", low=55, loud=0.5)
    play(song, "bells", song.start("intro")[0], "D6:1 B5:1 G5:1 E6:1 C6:1 G5:1 D6:1 B5:1 G5:1 F#5:1 A5:1 C6:1", bells, None, 0.5)
    play(song, "bells", song.start("tag")[0], "E5:2 G5:1 Eb5:2 G5:1 D5:1 G5:1 B5:1", bells, None, 0.55)
    for k, n in enumerate((43, 50, 55, 59, 62, 67)):
        song.put("rhythm", song.beats, guitar(n, 3.5, 0.5), 0.001, k * 0.06)
    song.put("bells", song.beats, vibes(74, 3.0, 0.5))
    song.put("bells", song.beats, vibes(79, 3.0, 0.5))
    song.put("bass", song.beats, slap_bass(31, 2.5, 0.7, 0.0))
    return song, {"bass": -16, "drums": -25, "cymbals": -28, "rhythm": -21, "bells": -14.5, "sax": -15, "singer": -15.5, "voices": -21}, {"rhythm": "amp"}


def beep(seconds=0.3, pitch=1010.0):
    t = np.arange(int(seconds * RATE)) / RATE
    return ends(np.sin(2 * np.pi * pitch * t) + 0.12 * np.sin(4 * np.pi * pitch * t), 0.004, 0.012)


def satellite():
    """A novelty in C. The beep keeps perfect time, and the band tries to."""
    song = Song(156, 0.6)
    a, middle = "C C F7 C C C G7 C", "F7 F7 C C D7 D7 G7 G7"
    song.form(("count", "C C"), ("a", a), ("a", a), ("b", middle), ("a", a), ("blast", blues("C")), ("stops", "C C F7 F7 C C G7 G7"), ("b", middle), ("a", a), ("tag", "F7 G7"), ("alone", "C C C C"))
    going = ("a", "b", "blast", "tag")
    bass_line(song, "walk", *going, click=0.35)
    drums(song, ROCK, *going)
    chops(song, *going, low=57)
    for start, _, _, i, _ in song.bars("count", "stops", "alone", "a"):
        name = next(n for n, s, c in reversed(song.sections) if s <= start)
        for beat in ((0, 1, 2, 3) if name != "a" else (3,) if i % 2 else ()):
            fade = 0.75 ** (start - song.start("alone")[0]) ** 0.5 if name == "alone" else 1.0
            song.put("beep", start + beat, beep(0.2 if name != "a" else 0.13) * fade, 0)
    tune = "G4:.5 C5:.5 E5:.5! E5:.5 E5:.5 D5:.5 C5:1 r:.5 G4:.5 C5:.5 E5:.5 G5:1! r:1 A5:.5! A5:.5 G5:.5 F5:.5 D#5:.5 F5:.5 A5:1 G5:1.5~ E5:.5 C5:1 r:1 " \
           "G4:.5 C5:.5 E5:.5! E5:.5 E5:.5 D5:.5 C5:1 r:.5 C5:.5 E5:.5 G5:.5 C6:1!^ r:1 B5:.5 A5:.5 G5:.5 F5:.5 D5:.5 B4:.5 G4:1 C5:1! r:.5 C5:.5 C5:1! r:1"
    for k, start in enumerate(song.start("a")):
        play(song, "singer", start, tune, singer("doo" if k % 2 == 0 else "bah", 1.12), None, 0.9)
        second(song, "second", start, tune, singer("doo" if k % 2 == 0 else "bah", 1.18), None, 0.6)
    # A theremin goes over the middle like something crossing the sky.
    for start in song.start("b"):
        there = [(0, 72, 0), (0.1, 72, .6), (2, 77, .8), (6, 81, .8), (8, 79, .8), (12, 76, .7), (15, 74, .6), (16, 78, .8), (20, 81, .85), (23, 84, .85), (24, 83, .9), (28, 79, .8), (30, 74, .8), (31.5, 67, .5), (32, 67, 0)]
        length = song.long(start, 33)
        song.put("theremin", start, theremin([(song.long(start, b), n, l) for b, n, l in there], length), 0)
    choir(song, "aah", "b", low=57, loud=0.55)
    licks = ["12:.5! 12:.5 15:.5^ 16:.5 12:1 r:1", "7:.5 9:.5 10:.5 12:.5 9:.5 7:.5 4:1", "0:1/3 4:1/3 7:1/3 9:1/3 12:1/3 14:1/3 16:1!~ r:1", "19:.5! 16:.5 12:.5 9:.5 7:1_ r:1"]
    for start, chord, _, i, _ in song.bars("blast"):
        if i < 6:
            play(song, "sax", start, licks[i % 4], honk, root(chord, 55), 0.9)
        else:
            play(song, "lead", start, licks[(i + 1) % 4], lead_guitar, root(chord, 57), 0.9)
    for start, chord, _, i, _ in song.bars("stops"):
        for n in close(chord, 55):
            song.put("rhythm", start, guitar(n, 0.2, 0.9), 0.002)
        song.put("drums", start, hit("crack", 1.0, i), 0.002)
        song.put("bass", start, slap_bass(root(chord, 28), 0.2, 0.9), 0.002)
        if i % 2:
            play(song, "low", start, "r:.5 0:.5 0:.5 4:.5 7:.5 9:.5 7:1", singer("dum", 0.9, breath=0.01), root(chord, 36), 0.9)
        else:
            play(song, "voices", start, "r:1 0:1 r:.5 0:1.5_", singer("wop", 1.1), root(chord, 60) + 4, 0.8)
            play(song, "voices", start, "r:1 0:1 r:.5 0:1.5_", singer("wop", 1.1), root(chord, 60), 0.8)
    play(song, "singer", song.start("tag")[0], "A5:.5! A5:.5 G5:.5 F5:.5 D#5:1 F5:1 G5:.5! G5:.5 A5:.5 B5:.5 D6:1! B5:1 C6:1.5!~", singer("bah", 1.12), None, 0.95)
    end = song.start("alone")[0]
    for n in (48, 55, 60, 64, 69):
        song.put("rhythm", end, guitar(n, 1.6, 0.8), 0.002)
    song.put("drums", end, hit("kick", 1.0))
    song.put("cymbals", end, hit("crash", 0.8))
    song.put("bass", end, slap_bass(36, 1.2, 0.9))
    for n in (60, 64, 67):
        song.put("voices", end, sing("wah", n, 1.6, 0.8))
    return song, {"bass": -15.5, "drums": -15.5, "cymbals": -24, "rhythm": -21, "lead": -14.5, "sax": -14.5, "singer": -14.5, "second": -18, "voices": -18, "low": -16, "theremin": -16, "beep": -23}, {"lead": "slap", "rhythm": "amp"}


def slow_orbit():
    """The other side of the satellite: nobody dances, everybody listens."""
    song = Song(84, 0.5, tail=6.0)
    song.dance = "slow"
    a, middle = "Dm9 Gm7 Dm9 A7b9 Dm9 Gm7 A7b9 Dm9", "Bbmaj7 F Gm7 Dm Bbmaj7 F Em7 A7"
    song.form(("intro", "Dm9 Dm9"), ("a", a), ("b", middle), ("a2", a), ("c", middle[:16] + " Em7 A7"), ("last", "Dm9 Gm7 A7b9 Dm9"), ("out", "Dm9 Dm9"))
    turn = 0
    for start, chord, _, i, _ in song.bars("a", "b", "a2", "c", "last", "intro"):
        for beat, name, loud in [(0, "tumba", .8), (.75, "conga_shut", .35), (1.5, "conga", .6), (2, "tumba", .55), (2.5, "conga", .45), (3, "conga_shut", .4), (3.5, "conga", .6)]:
            song.put("congas", start + beat, hit(name, loud, turn), 0.007)
            turn += 1
        if i % 2 == 0:
            song.put("bell", start + 2, hit("triangle", 0.5, i))
        r = root(chord, 28)
        r = r - 12 if r > 38 else r
        play(song, "bass", start, "0:1.5 7:.5 12:1 7:1", lambda n, s, l, m: slap_bass(n, s, l, 0.03), r if r > 24 else r + 12, 0.7)
        for k, n in enumerate(tones(chord, 53) + [root(chord, 65)]):
            song.put("bells", start + k * 0.5, vibes(n, 2.0, 0.5 - 0.04 * k), 0.008)
    lines = {
        "a": [(0, 69, .8), (3, 72, .8), (4, 74, .9), (7, 70, .8), (8, 69, .9), (12, 73, .8), (14, 76, .8), (16, 77, .9), (19, 76, .8), (20, 74, .9), (24, 70, .8), (26, 67, .8), (28, 69, .9), (31, 69, 0)],
        "b": [(0, 74, .8), (2, 77, .9), (4, 81, .9), (7, 79, .8), (8, 77, .9), (10, 74, .8), (12, 77, .9), (16, 74, .8), (18, 77, .9), (20, 84, .9), (23, 81, .8), (24, 79, .9), (26, 76, .8), (28, 73, .9), (31, 73, 0)],
        "last": [(0, 77, .8), (3, 76, .8), (4, 74, .8), (8, 73, .8), (10, 70, .8), (12, 69, .8), (13, 74, .9), (17, 74, .6), (22, 86, .4), (23.5, 86, 0)]}
    for name, points in lines.items():
        start = song.start(name)[0]
        points = [(song.long(start, b), n, l) for b, n, l in points]
        song.put("theremin", start, theremin([(0, points[0][1], 0)] + [(s + 0.05, n, l) for s, n, l in points], points[-1][0] + 0.5), 0)
    play(song, "sax", song.start("a2")[0], "A4:2.5~ C5:.5 D5:1~ F5:3~ D5:1 E5:1.5~ D5:.5 A4:2~ C#5:2 E5:1 G5:1 F5:3~ E5:.5 D5:.5 D5:2.5~ Bb4:.5 G4:1 A4:2~ C#5:1 Bb4:1 A4:3~ r:1", lead_sax, None, 0.6)
    choir(song, "ooh", "b", "a2", "c", "last", low=57, loud=0.5, size=1.08)
    play(song, "singer", song.start("c")[0], "D5:2~ F5:2~ A5:3~ G5:1 F5:2~ D5:2~ F5:3~ E5:1 G5:2~ E5:2~ C#5:2~ E5:2~", singer("aah", 1.14, breath=0.04), None, 0.7)
    for i in range(10):  # It goes on after everybody has gone home.
        song.put("beep", song.start("last")[0] + 8 + i * 2, beep(0.3) * min(1.0, (14 - i) / 10), 0)
    return song, {"bass": -16.5, "congas": -20, "bell": -31, "bells": -19, "theremin": -14.5, "sax": -15, "voices": -21, "singer": -17.5, "beep": -30}, {}


def undertow():
    """A guitar in E minor, picked as fast as it will go, with a whole swimming pool behind it."""
    song = Song(164, 0.5)
    a, middle = "Em Em Em Em Am Am Em Em", "Am G F# B7 Am G F# B7"
    song.form(("roll", "Em Em"), ("a", a), ("a", a), ("b", middle), ("a", a), ("sax", "Am Am Em Em C C B7 B7"), ("low", a), ("b", middle), ("a", a), ("tag", "Am B7"))
    going = ("a", "b", "sax", "low")
    bass_line(song, "drive", *going, "tag", click=0.25)
    drums(song, {"kick": "x..xx...", "crack": "..x...xx", "ride": "x.x.x.x."}, "a", "sax", "b")
    drums(song, {"kick": "x.x.x.x.", "floor": "xoxxoxxo", "crack": "..x...x."}, "low")
    drums(song, {"floor": "xoxoxoxoxoxoxoxo", "kick": "x...x..."}, "roll", fills=False)
    for start, chord, _, i, _ in song.bars(*going):
        for beat in (0, 1.5, 3) if i % 2 == 0 else (1, 2, 2.5):
            for k, n in enumerate(close(chord, 55)):
                song.put("rhythm", start + beat, guitar(n, 0.3, 0.6), 0.002, k * 0.004)
    # Every note is struck four times a beat.
    def picked(start, text, up=0, loud=0.8, part="lead"):
        for beat, note, beats, marks in words(text):
            strikes = max(int(round(beats * 4)), 1)
            if "~" in marks:
                song.put(part, start + beat, lead_guitar(note + up, song.long(start + beat, beats), loud, "~"), 0.003)
                continue
            for k in range(strikes):
                song.put(part, start + beat + k / 4, guitar(note + up, 60 / song.tempo / 4 * 1.25, loud * (1.0 if k % 2 == 0 else 0.78)), 0.003)
    slide = [guitar(76 - k, 0.05, 0.7 - 0.012 * k) for k in range(36)]  # The famous fall down the neck.
    for k, x in enumerate(slide):
        song.put("lead", 4 + k * 0.11, x, 0)
    tune = "E4:1 G4:.5 A4:.5 B4:1 E4:1 G4:.5 F#4:.5 E4:1 r:2 E4:1 G4:.5 A4:.5 B4:1 D5:1 B4:3~ r:1 A4:1 C5:.5 D5:.5 E5:1 A4:1 C5:.5 B4:.5 A4:1 r:2 E4:1 G4:.5 A4:.5 B4:1 G4:.5 F#4:.5 E4:3~ r:1"
    for k, start in enumerate(song.start("a")):
        picked(start, tune, 0 if k % 2 == 0 else 12)
        if k % 2:
            picked(start, tune, 0, 0.5)
    for start in song.start("b"):
        picked(start, "C5:1.5 B4:.5 A4:1 E5:1 B4:1.5 A4:.5 G4:1 D5:1 A#4:1.5 G#4:.5 F#4:1 C#5:1 B4:1 D#5:1 F#5:1 A5:1 C6:1.5 B5:.5 A5:1 E5:1 B5:1.5 A5:.5 G5:1 D5:1 A#5:1 G#5:1 F#5:1 E5:1 D#5:2~ B4:2~", 0, 0.85)
    play(song, "sax", song.start("sax")[0], "E5:1.5!~ D5:.5 C5:1 A4:1 C5:.5 D5:.5 E5:2~ r:1 G5:1.5!~ E5:.5 B4:1 G4:1 B4:.5 D5:.5 E5:2~ r:1 E5:1.5~ G5:.5 E5:1 C5:1 D5:.5 E5:.5 G5:2~ r:1 F#5:1.5!~ D#5:.5 B4:1 A4:1 B4:3~ r:1", honk, None, 0.85)
    picked(song.start("low")[0], tune, -12 + 0, 0.95)
    play(song, "lead", song.start("tag")[0], "A4:.5 C5:.5 E5:1! A5:1! E5:1 B4:.5 D#5:.5 F#5:1! B5:1! A5:.5 F#5:.5 E5:3!~", lead_guitar, None, 0.95)
    finish(song, "Em9")
    return song, {"bass": -15.5, "drums": -14.5, "cymbals": -25, "rhythm": -20.5, "lead": -13, "sax": -14.5}, {"lead": "deep", "rhythm": "deep"}


def main_street():
    """A stroll in G: two lines, and all night to get to the end of them."""
    song = Song(126, 0.66)
    song.dance = "stroll"
    b = "G7 G7 G7 G7 C7 C7 G7 G7 D7 C7 G7 D7"
    song.form(("intro", "G7 G7 G7 D7"), ("one", b), ("two", b), ("bridge", "C7 C7 G7 G7 A7 A7 D7 D7"), ("one", b), ("three", b[:-2] + "G7"), ("tag", "G7"))
    bass_line(song, "walk", loud=0.85)
    drums(song, {"kick": "x...x...", "crack": "..x...x.", "ride": "x.xox.xo"}, "one", "two", "bridge", "three")
    drums(song, {"kick": "x...x...", "stick": "..x...x."}, "intro", "tag", fills=False)
    for start, _, _, i, _ in song.bars():
        for k in (1, 3):
            song.put("claps", start + k, hit("clap", 0.7, i + k), 0.01)
    shuffle_guitar(song, "one", "two", "three", loud=0.45)
    triplet_piano(song, "two", "bridge", "three", low=59, loud=0.4)
    walk = ["7:1.5~ 9:.5 7:1 4:1", "2:.5 3:.5 4:1 0:1.5 r:.5", "7:1.5~ 9:.5 10:1 9:.5 7:.5", "4:3~ r:1"]
    for name in ("intro", "one", "three"):
        for start, chord, _, i, _ in song.bars(name):
            play(song, "sax", start, walk[i % 4], lead_sax, root(chord, 55), 0.75, late=0.015)
            if name == "three":
                second(song, "saxes", start, walk[i % 4], lead_sax, root(chord, 55), 0.5, late=0.02)
    licks = ["12:1.5^~ 10:.5 7:1 r:1", "3:.5^ 4:.5 7:.5 9:1 7:.5 r:1", "12:.5^ 12:.5 15:.5 12:.5 10:1~ r:1", "7:.5 4:.5 3:.5 0:1.5~ r:1"]
    for start, chord, _, i, _ in song.bars("two"):
        play(song, "lead", start, licks[i % 4], lead_guitar, root(chord, 57), 0.85)
        play(song, "saxes", start, "r:2 0:.5' 0:1.5_", lead_sax, root(chord, 50) + 4, 0.5)
        play(song, "saxes", start, "r:2 0:.5' 0:1.5_", lead_sax, root(chord, 50) + 10, 0.5)
    for start, chord, _, i, _ in song.bars("bridge"):
        play(song, "sax", start, ["12:2~! 10:.5 9:.5 7:1", "9:1.5~ 7:.5 4:1 r:1"][i % 2], honk, root(chord, 55), 0.8)
    choir(song, "ooh", "bridge", "three", low=55, loud=0.5)
    play(song, "sax", song.start("tag")[0], "D4:.5 E4:.5 G4:1 A#4:.5 B4:.5 D5:1 G4:3~", lead_sax, None, 0.8)
    finish(song, "G9")
    return song, {"bass": -15, "drums": -16, "cymbals": -24, "rhythm": -22, "piano": -24, "sax": -13, "saxes": -19, "lead": -14.5, "claps": -20, "voices": -22}, {"lead": "slap", "rhythm": "amp"}


def knee_slap():
    """Hambone, on one chord mostly, for hands that will not keep still."""
    song = Song(104, 0.52)
    song.dance = "hand_jive"
    vamp = "E E E E"
    song.form(("hands", "E E"), ("vamp", vamp), ("a", "E E E E A A E E"), ("a", "E E E E A A E E"), ("bridge", "A A E E A A B7 B7"), ("claps", vamp), ("solo", "E E E E A A E E"), ("bridge", "A A E E A A B7 B7"), ("a", "E E E E A A E E"), ("tag", "E"))
    hambone = [0, 0.75, 1.5, 2.5, 3]
    turn = 0
    for start, chord, _, i, count in song.bars():
        name = next(n for n, s, c in reversed(song.sections) if s <= start)
        for beat in hambone:
            turn += 1
            song.put("claps", start + beat, hit("clap", 0.9 if name in ("hands", "claps") else 0.6, turn), 0.008)
            song.put("congas", start + beat, hit("clave", 0.5, turn), 0.004)
            if name != "hands":
                song.put("drums", start + beat, hit("floor", 0.9, turn), 0.004)
                if name != "claps":
                    for k, n in enumerate([root(chord, 40), root(chord, 40) + 7] + close(chord, 52)):
                        song.put("rhythm", start + beat, guitar(n, 0.34 if beat != 1.5 else 0.7, 0.85), 0.002, k * 0.004)
        if name != "hands":
            for k in range(16):
                song.put("shake", start + k / 4, hit("tambourine", 0.7 if k % 4 == 2 else 0.35, k)[: int(0.16 * RATE)], 0.005)
                if k not in (0, 3, 6, 10, 12) and k % 2:
                    song.put("drums", start + k / 4, hit("tom" if k % 3 else "floor", 0.32, k), 0.005)
        if i == count - 1 and name not in ("hands", "tag"):
            for k in range(8):
                song.put("drums", start + 2 + k / 4, hit(["tom", "tom", "floor", "crack"][k % 4], 0.6 + 0.04 * k, k), 0.004)
    bass_line(song, "bo", "vamp", "a", "bridge", "solo", "tag", click=0.2)
    call = ["7:.5 7:.5 9:.5 7:.5 4:1 r:1", "r:4", "7:.5 7:.5 10:.5^ 7:.5 4:.5 0:.5 r:1", "r:4"]
    for start, chord, _, i, _ in song.bars("a"):
        play(song, "singer", start, call[i % 4], singer("bah", 1.02), root(chord, 52), 0.85)
        if i % 2:
            for n in (0, 4, 7):
                play(song, "voices", start, "0:.75! r:.75 0:1! r:.5 0:1!", singer("hey", 1.08), root(chord, 57) + n, 0.7)
    for start, chord, _, i, _ in song.bars("bridge"):
        play(song, "lead", start, ["12:1.5^~ 10:.5 9:.5 7:.5 4:1", "7:.75 9:.75 7:1 4:.5 0:1~"][i % 2], lead_guitar, root(chord, 57), 0.85)
    choir(song, "aah", "bridge", low=57, loud=0.6)
    for start, chord, _, i, _ in song.bars("solo"):
        play(song, "lead", start, ["0:.75! 0:.75 0:1 3:.5 4:1", "7:.25 9:.25 7:.25 4:.75 0:1~ r:1.5", "12:.75! 12:.75 12:1 10:.5 9:1", "7:.5 4:.5 3:.25 4:.25 0:1.5~ r:1"][i % 4], lead_guitar, root(chord, 52), 0.95)
    for start in song.start("claps"):
        play(song, "low", start, "0:.5! 0:.5 3:.5 4:.5 0:1 r:1 0:.5! 0:.5 7:.5 4:.5 0:1 r:1 " * 2, singer("dum", 0.92, breath=0.01), 40, 0.9)
    finish(song, "E7")
    for n in (56, 59, 64):
        song.put("voices", song.beats, sing("hey", n, 0.8, 0.9, 1.08))
    return song, {"bass": -16, "drums": -15.5, "shake": -26, "congas": -24, "claps": -17.5, "rhythm": -15.5, "singer": -14.5, "voices": -16.5, "low": -15, "lead": -14.5, "cymbals": -24}, {"rhythm": "shiver", "lead": "slap"}


SONGS = {f.__name__: f for f in (comet_hop, route_57, one_more_song, shoo_da_loo, ten_cents, blue_plate, after_the_dishes, cha_cha_lot, last_space, two_forks, satellite, slow_orbit, undertow, main_street, knee_slap)}
