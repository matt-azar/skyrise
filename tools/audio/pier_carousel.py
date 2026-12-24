#!/usr/bin/env python3
"""Makes the Grand Carousel's band organ and the noises of both rides. Name some to make only those again.

The tunes are in the public domain and arranged here for a small organ whose pipes have not
been tuned since 1961. One string is two bars, or one: "G4:4 F#4:1 G4" means G for four
beats, then two notes of one beat.
"""
import json
import re
import sys

from synth import *

SCALE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {"G": "G2 D3 B3 D4 G4", "C": "C3 G2 C4 E4 G4", "D7": "D3 A2 C4 D4 F#4", "Am": "A2 E3 A3 C4 E4", "E7": "E3 B2 B3 D4 G#4", "A7": "A2 E3 A3 C#4 G4", "Em": "E3 B2 B3 E4 G4",
          "B7": "B2 F#3 A3 D#4 F#4", "Bo": "B2 F3 B3 D4 F4", "F": "F2 C3 A3 C4 F4", "Gm": "G2 D3 Bb3 D4 G4", "C7": "C3 G2 Bb3 C4 E4"}
# Every pipe has its own idea of its note, in cents.
OUT_OF_TUNE = {n: float(d) for n, d in zip(range(24, 110), np.random.default_rng(1961).normal(0, 8, 86))}
WHEEZE = {55, 62, 69, 74, 79, 83, 86} # Pipes with a split lip.


def midi(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return 12 * (int(octave) + 1) + SCALE[letter] + {"#": 1, "b": -1, "": 0}[sign]


def pipe(note, seconds, loud, reeds, attack=0.02, wind=0.05, cents=0.0):
    """One pipe: a few harmonics, a chiff when it speaks, and air."""
    f, t = hertz(note) * 2 ** ((OUT_OF_TUNE[note] + cents) / 1200), times(seconds + 0.05)
    shake = 0.0016 * np.sin(2 * np.pi * 5.6 * t + note)
    late = 1 - 0.02 * np.exp(-t * 45) # It speaks a little flat.
    phase = 2 * np.pi * f * np.cumsum(late * (1 + shake)) / RATE
    x = sum(np.sin(k * phase + k) * w for k, w in reeds if f * k < 11000)
    air = band(dice.uniform(-1, 1, len(t)), min(f * 1.5, 6000), min(f * 5, 12000))
    x = x + air * (wind * (4 if note in WHEEZE else 1)) + air * np.exp(-t * 55) * 0.35
    return shape(x * loud, attack, 0.045)


FLUTE = ((1, 1), (2, 0.22), (3, 0.1))
STOPPED = ((1, 1), (3, 0.28), (5, 0.08))
VIOLIN = ((1, 0.6), (2, 0.55), (3, 0.42), (4, 0.3), (5, 0.2), (6, 0.12))
TRUMPET = ((1, 0.5), (2, 0.6), (3, 0.6), (4, 0.45), (5, 0.35), (6, 0.25), (7, 0.18), (8, 0.12))


def drum(loud=1.0):
    return (decay(sine(slide(92, 52, 0.4, 0.5), 0.4), 0.3) + decay(band(noise(0.4), 60, 380), 0.12) * 0.8) * loud


def tap(loud=0.5):
    return (decay(band(noise(0.13), 1300, 8000), 0.09) + decay(sine(215, 0.13), 0.05) * 0.5) * loud


def cymbal(loud=0.3):
    return decay(band(noise(0.9), 4200, 14000), 0.55) * loud


def steel(note, loud):
    return ring(hertz(note), [(1, 1, 0.7), (2.76, 0.45, 0.3), (5.4, 0.2, 0.12)], 0.8) * loud


class Organ:
    def __init__(self, bars, seconds):
        """`bars` is how many, and `seconds` how long one lasts."""
        self.bar, self.beat, self.length = seconds, seconds / 3, bars * seconds
        self.strip = np.zeros(int((self.length + 2) * RATE))

    def put(self, at, x):
        i = int(at * RATE)
        n = min(len(x), len(self.strip) - i)
        self.strip[i:i + n] += x[:n]

    def tune(self, at, note, long, full):
        self.put(at, pipe(note, long, 0.55, FLUTE, 0.018, 0.07) + pipe(note, long, 0.32, VIOLIN, 0.03, 0.03, 7))
        self.put(at, pipe(min(note + 12, 108), long, 0.2, FLUTE, 0.012, 0.1, -5))
        if full:
            self.put(at, pipe(note, long, 0.3, TRUMPET, 0.025, 0.02, -6))
            self.put(at, steel(min(note + 12, 104), 0.24))

    def march(self, bar, chord, last, full):
        """Oom-pah-pah, with the drums."""
        low, fifth, *hand = [midi(n) for n in CHORDS[chord].split()]
        at = bar * self.bar
        bass_ = low if bar % 2 == 0 else fifth
        self.put(at, pipe(bass_, self.beat * 0.85, 0.7, ((1, 1), (2, 0.5), (3, 0.3), (4, 0.15)), 0.02, 0.04))
        self.put(at, pipe(bass_ + 12, self.beat * 0.8, 0.25, STOPPED, 0.02, 0.04))
        self.put(at, drum(0.75))
        if bar % 8 == 0:
            self.put(at, cymbal(0.3))
        for k in (1, 2):
            when = at + k * self.beat + dice.uniform(0, 0.012)
            for n in hand:
                self.put(when, pipe(n, self.beat * 0.5, 0.2, STOPPED, 0.012, 0.05))
            self.put(when, tap(0.32 if k == 1 else 0.24))
        if last or bar % 8 == 7: # A roll into the next line
            for k in range(8):
                self.put(at + self.beat * (1 + k / 4), tap(0.1 + 0.02 * k))

    def done(self, name):
        n = int(self.length * RATE)
        x = self.strip[:n].copy()
        x[: len(self.strip) - n] += self.strip[n:]
        t = np.arange(n) / RATE
        turns = lambda hz: round(hz * self.length) / self.length # So that it meets itself again.
        wow = 0.0011 * np.sin(2 * np.pi * turns(0.55) * t) + 0.0006 * np.sin(2 * np.pi * turns(1.7) * t + 1) # A tired bellows
        x = np.interp(np.arange(n) + wow * RATE, np.arange(n), x, period=n)
        x *= 1 + 0.07 * np.sin(2 * np.pi * turns(1.7) * t)
        x = band(np.concatenate([x, x]), 70, 7500)[n:]
        save(name, np.tanh(echo_loop(x, 0.5, 0.18) * 0.45), 0.62, quality=2)
        print("made", name, "%.1f s" % self.length)


def arrange(name, parts, seconds):
    """`parts` are (lines, chords, steps up, full organ). A line holds one bar for each 3 beats."""
    total = sum(len(chords.split()) for _, chords, _, _ in parts)
    organ_, bar = Organ(total, seconds), 0
    for lines, chords, up, full in parts:
        at, chords = bar * seconds, chords.split()
        long = 1.0
        for word in " ".join(lines.split("|")).split():
            note, _, given = word.partition(":")
            long = float(given) if given else (1.0 if note != "r" else long)
            if note != "r":
                organ_.tune(at, midi(note) + up, long * organ_.beat * 0.93, full)
            at += long * organ_.beat
        assert abs(at - (bar + len(chords)) * seconds) < 1e-6, (name, at / seconds - bar, len(chords))
        for i, chord in enumerate(chords):
            organ_.march(bar + i, chord, i == len(chords) - 1, full)
        bar += len(chords)
    organ_.done(name)


def loop_pier_carousel_waves():
    """Over the Waves (Sobre las olas), Juventino Rosas, 1888."""
    start = "B3:3 A#3 B3 D4|G4:4 F#4 G4|A4 G4 F#4 G4 B3 D4|"
    a = start + "F#4:6|C4:3 B3 C4 D4|F#4:4 F4 F#4|G4 F#4 F4 F#4 C4 F#4|B3:6|" + start + "E4:6|E4:3 A4 C5 E5|D5:4 C5 B4|A4 G4 F#4 E4 F#4 A4|G4:6"
    b = ("B4 A#4 B4 G5 F#5:1.5 E5:0.5|G5:4 F#5 E5|B4 A#4 B4 E5 D5:1.5 C5:0.5|F#4:6|F#4 F4 F#4 E5 D5:1.5 C#5:0.5|E5:4 D5 C5|F#4 F4 F#4 C5 B4 A4|G4:6|"
         "B4 A#4 B4 G5 F#5:1.5 E5:0.5|G5:4 F#5 E5|B4 A#4 B4 E5 D5:1.5 C5:0.5|E4:6|E4 D#4 E4 C5 B4 A4|G4:4 F#4 F4|F#4 A4 C5 E5:2 D5|G4:6")
    d = ("F5:4 E5 F5|F5:4 G#4 A4|F5:4 E5 F5|Bb4:4 A4 Bb4|E5:4 D#5 E5|E5:4 A4 Bb4|E5:4 D#5 E5|A4:4 G#4 A4|"
         "F5:4 E5 F5|F5:4 G#4 A4|D5:4 C#5 D5|D4:4 C#4 D4|D5:4 C5 Bb4|A4:4 G4 F4|E4:4 D4 E4|F4:6")
    arrange("loop_pier_carousel_waves", [
        (a, "G G G G G G D7 D7 Am Am D7 D7 D7 D7 G G G G G G G G C C Am Am G G D7 D7 G G", 12, False),
        (b, "G G G G G G D7 D7 D7 D7 D7 D7 D7 D7 G G G G G G E7 E7 Am Am Am Am G G D7 D7 G G", 0, True),
        (d, "F F F F F F Gm Gm C7 C7 C7 C7 C7 C7 F F F F F F D7 D7 Gm Gm Gm Gm F F C7 C7 F F", 0, False)], 1.02)


def loop_pier_carousel_ball():
    """After the Ball, Charles K. Harris, 1892. The chorus, twice."""
    tune = ("B4 D5:1.5 B4:0.5|G4:2 E4|G4:3|D4:3|B4 D5:1.5 B4:0.5|G4:2 E4|F#4:6|C5 E5:1.5 C5:0.5|B4:2 A4|G#4:3|A4:3|A4 B4:1.5 A4:0.5|F#4:2 D4|D5:6|"
            "B4 D5:1.5 B4:0.5|G4:2 E4|G4:3|D4:3|E4 G#4 B4|E5:2 D5|C#5:6|D5 A4 A4|A4 B4 C5|B4:3|D4:3|E4:3|F#4:2 D4|G4:6")
    chords = "G C G G G C D7 D7 Am Am Bo Am D7 D7 G G G C G G E7 E7 A7 A7 D7 D7 G E7 A7 D7 G G"
    arrange("loop_pier_carousel_ball", [(tune, chords, 0, False), (tune, chords, 12, True)], 1.1)


def loop_pier_carousel_trapeze():
    """The Man on the Flying Trapeze, Gaston Lyle and George Leybourne, 1867."""
    chorus = "D4 G4 A4|B4 B4:1.5 B4:0.5|C5 E4 E4|A4:3|D4 F#4 G4|A4 B4 A4|A4 G4 E4|D4:3|D4 G4 A4|B4 B4:1.5 B4:0.5|C5 E4 E4|A4:2 D5|D5:2 F#4:0.5 G4:0.5|A4 B4 A4|G4:5"
    chords = "G G C Am D7 D7 G G G G C Am D7 D7 G G"
    verse = "|G4 F#4 E4|G4 F#4 E4|D#4 B4:4 E4:0.5 F#4:0.5|G4 F#4 E4|G4 F#4 E4|B3:5 E4:0.5 F#4:0.5|G4 F#4 E4|G4 F#4 E4|D#4 B4 B4|B4:2 B4:0.5 B4:0.5|B4 B4 B4|B4 B4 B4|B4:3|D4:2 D4"
    arrange("loop_pier_carousel_trapeze", [(chorus + " E4:0.5 F#4:0.5", chords, 12, False), (verse, "Em Em B7 B7 Em Em B7 B7 Em Em B7 B7 Em E7 A7 D7", 0, False), (chorus + " r:1", chords, 12, True)], 0.96)


def loop_pier_carousel_daisy():
    """Daisy Bell, Harry Dacre, 1892, from the piano roll in data/music."""
    roll = json.loads((OUT.parent.parent / "data/music/daisy_bell.json").read_text())
    organ_ = Organ(1, roll["seconds"])
    organ_.beat = 0.34
    for at, long, note, loud in roll["notes"]:
        if loud >= 0.5:
            organ_.tune(at, note, long * 0.95, at > roll["seconds"] / 2)
        else:
            organ_.put(at, pipe(note, long * 0.7, 0.4 if note < 50 else 0.2, STOPPED if note >= 50 else ((1, 1), (2, 0.5), (3, 0.3)), 0.015, 0.05))
    for i, at in enumerate(roll["bars"]):
        step = (roll["bars"] + [roll["seconds"]])[i + 1] - at
        organ_.put(at, drum(0.75))
        for k in (1, 2):
            organ_.put(at + step * k / 3, tap(0.3))
    organ_.done("loop_pier_carousel_daisy")


def loop_pier_carousel_run():
    """Bevel gears, cranks and a long wooden floor going round."""
    t = times(8)
    teeth = np.maximum(np.sin(2 * np.pi * 13 * t), 0) ** 10 * band(noise(8), 500, 2600)
    knock = mix(8, *[(k * 0.727 + dice.uniform(0, 0.03), ring(dice.uniform(130, 210), WOOD, 0.3), dice.uniform(0.3, 0.8)) for k in range(11)])
    squeal = mix(8, *[(k * 2.0 + 0.4, shape(sine(slide(980, 1130, 0.5), 0.5) * band(noise(0.5), 400, 3000), 0.15, 0.2), 0.16) for k in range(4)])
    return seamless(band(noise(8), 45, 240) * 0.9 + teeth * 0.35 + knock * 0.5 + squeal)


def loop_pier_carousel_airship():
    """Air going by, two small propellers and a cable that hums."""
    t = times(9)
    gust = 0.7 + 0.3 * np.sin(2 * np.pi * t / 4.0)
    blades = (0.5 + 0.5 * np.sin(2 * np.pi * 23 * t)) ** 3 * band(noise(9), 200, 1500)
    return seamless(band(noise(9), 250, 1400) * gust * 0.7 + blades * 0.8 + np.tanh(np.sin(2 * np.pi * 69 * t) * 2) * 0.05 + np.sin(2 * np.pi * 311 * t) * 0.012 * gust)


def pier_carousel_grab():
    """An iron ring pulled out of a spring."""
    return room(mix(0.9, (0, ring(1500, METAL, 0.4), 0.7), (0.03, ring(2350, METAL, 0.5), 0.6), (0.05, decay(band(noise(0.1), 800, 6000), 0.05), 0.5)), 0.6, 0.2)


def pier_carousel_brass():
    """The brass one."""
    return room(mix(1.9, (0, ring(1500, METAL, 0.4), 0.4), (0.05, ring(1320, BELL, 1.4), 0.8), (0.25, ring(1760, BELL, 1.5), 0.8), (0.45, ring(2217, BELL, 1.4), 0.7)), 0.9, 0.25)


def pier_carousel_ring():
    """The next ring slides down into the arm."""
    return mix(0.5, (0, decay(band(noise(0.25), 1800, 6000), 0.16, 0.05), 0.4), (0.2, ring(1900, METAL, 0.25), 0.7))


def pier_carousel_lever():
    return room(mix(0.8, (0, decay(band(noise(0.3), 300, 1800), 0.2, 0.05), 0.4), (0.24, ring(170, WOOD, 0.3), 1.0), (0.25, ring(420, METAL, 0.4), 0.7)), 0.6, 0.2)


def pier_carousel_gate():
    return room(mix(0.9, (0, ring(700, METAL, 0.2), 0.5), (0.08, decay(sine(slide(500, 640, 0.45), 0.45) * band(noise(0.45), 300, 3000), 0.4, 0.1), 0.6), (0.55, ring(520, METAL, 0.3), 0.8)), 0.5, 0.2)


def pier_carousel_book():
    """A folded music book pulled through and another put on."""
    flaps = [(k * 0.055, decay(band(noise(0.06), 500, 5000), 0.04), 0.5 + 0.3 * (k % 2)) for k in range(12)]
    return room(mix(1.2, *flaps, (0.8, ring(240, WOOD, 0.3), 0.8), (0.95, ring(900, METAL, 0.2), 0.4)), 0.4, 0.15)


def pier_carousel_horn():
    """A squeeze horn whose rubber has perished."""
    def honk(f, s):
        x = np.tanh(sum(np.sin(2 * np.pi * np.cumsum(slide(f * 0.94, f, s, 0.3)) / RATE * k) / k ** 0.6 for k in range(1, 9)) * 0.7)
        return shape(band(x, 250, 3200) + band(noise(s), 600, 3000) * 0.25, 0.02, 0.06)
    return room(mix(0.8, (0, honk(262, 0.3), 0.9), (0.36, honk(208, 0.3), 0.8)), 0.8, 0.25)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            sound = made()
            if sound is not None: # The tunes save themselves.
                save(name, sound, 0.5 if name.startswith("loop_") else 0.7, quality=1)
                print("made", name)
