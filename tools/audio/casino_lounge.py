#!/usr/bin/env python3
"""Makes the sounds of the Tail Light Lounge and the Chuck Wagon, and the lounge trio's records.

  tools/audio/casino_lounge.py [names]     makes what is missing, or only what is named

Each tune of the trio is four recordings of equal length (vibes, bass, drums and lead), so that
the player can take over an instrument, and data/casino/lounge_set.json says which note falls
when, so that the instruments on the stage move with it. The vibes, bass and drums are the same
recordings the playable instruments use.
"""
import json
import sys

from synth import *

SCORE = OUT.parent.parent / "data" / "casino" / "lounge_set.json"


# --- Small sounds

def casino_lounge_count():
    """One half ounce: a wooden tick."""
    return ring(1560, WOOD, 0.12) + decay(band(noise(0.12), 2500, 7000), 0.02) * 0.2


def casino_lounge_shake():
    """Ice thrown against tin, once."""
    out = band(noise(0.2), 2200, 9000) * np.exp(-times(0.2) * 38) * 0.5
    return mix(0.24, (0, out, 1), *[(0.008 + 0.014 * i, ring(dice.uniform(1900, 3900), GLASS, 0.1), 0.24) for i in range(6)], (0.02, ring(880, METAL, 0.14), 0.25))


def casino_lounge_toss():
    return band(noise(0.55), 500, 2600) * (np.sin(np.linspace(0, 3 * np.pi, int(0.55 * RATE))) ** 2) * np.linspace(1, 0.4, int(0.55 * RATE))


def casino_lounge_catch():
    return mix(0.4, (0, decay(band(noise(0.1), 200, 1500), 0.06), 0.9), (0.01, ring(1240, GLASS, 0.35), 0.35))


def casino_lounge_flame():
    """A peel squeezed over a match: a soft rush of fire."""
    x = band(noise(0.9), 120, 1700) * np.exp(-times(0.9) * 5) * np.minimum(times(0.9) / 0.03, 1)
    return mix(1.0, (0, x, 1.0), (0.02, band(noise(0.3), 3000, 9000) * np.exp(-times(0.3) * 18), 0.3))


def casino_lounge_dice():
    """Five dice in a leather cup, then on the bar."""
    placed = [(0.05 * i + dice.uniform(0, 0.03), ring(dice.uniform(700, 1500), WOOD, 0.1), 0.35) for i in range(14)]
    placed += [(0.85 + dice.uniform(0, 0.35) ** 1.3, ring(dice.uniform(1500, 2900), WOOD, 0.12), 0.8) for _ in range(12)]
    return room(mix(1.5, *placed), 0.3, 0.12)


def casino_lounge_knob():
    """The cigarette machine: a long pull, a clunk, and a small box falling."""
    pull = band(noise(0.3), 300, 2500) * np.linspace(0.2, 1, int(0.3 * RATE)) * 0.3
    return room(mix(1.2, (0, pull, 1), (0.3, ring(230, METAL, 0.3), 0.8), (0.33, decay(band(noise(0.2), 100, 900), 0.09), 0.9), (0.66, decay(band(noise(0.2), 300, 1800), 0.05), 0.9), (0.72, ring(520, WOOD, 0.1), 0.6)), 0.3, 0.15)


def casino_lounge_scoop():
    """A spoon goes into something soft and comes out again."""
    n = int(0.35 * RATE)
    return mix(0.6, (0, band(noise(0.35), 250, 1300) * np.sin(np.linspace(0, np.pi, n)) ** 2, 0.7), (0.3, decay(band(noise(0.2), 90, 500), 0.08), 1.0), (0.34, ring(1700, GLASS, 0.2), 0.12))


def casino_lounge_jiggle():
    t = times(0.8)
    return np.sin(2 * np.pi * np.cumsum(120 + 55 * np.sin(2 * np.pi * 8 * t) * np.exp(-t * 3)) / RATE) * np.exp(-t * 5) * 0.8 + band(noise(0.8), 200, 700) * np.exp(-t * 9) * 0.3


def casino_lounge_topple():
    """A tall plate gives up."""
    placed = [(0.1 * i + dice.uniform(0, 0.05), decay(band(noise(0.25), 90, 700), 0.1), 0.9) for i in range(6)]
    placed += [(0.35, ring(1450, GLASS, 0.6), 0.5), (0.52, ring(1720, GLASS, 0.5), 0.35), (0.7, ring(1210, GLASS, 0.7), 0.3)]
    return room(mix(1.5, *placed), 0.5, 0.15)


def casino_lounge_slice():
    t = times(0.45)
    return band(noise(0.45), 900, 4200) * np.abs(np.sin(2 * np.pi * 3.4 * t)) * np.sin(np.linspace(0, np.pi, len(t))) * 0.7


def casino_lounge_record():
    """The house beaten: a fanfare on a bicycle horn and a triangle."""
    horn = lambda f, d: shape(sum(np.sin(2 * np.pi * f * k * times(d)) / k ** 0.8 for k in range(1, 9)), 0.02, 0.05) * 0.2
    return room(mix(2.4, (0, horn(294, 0.16), 1), (0.2, horn(294, 0.16), 1), (0.4, horn(392, 0.6), 1), (1.05, ring(2400, BELL, 1.2), 0.6)), 0.9, 0.25)


def casino_lounge_dialing():
    """One pull of a rotary dial and its way back."""
    ticks = [(0.32 + 0.09 * i, ring(1900, WOOD, 0.06), 0.6) for i in range(8)]
    return mix(1.2, (0, band(noise(0.3), 700, 2600) * np.linspace(0.3, 1, int(0.3 * RATE)), 0.25), *ticks)


def loop_casino_lounge_spray():
    """The dish pit's sprayer."""
    return seamless(band(noise(3.0), 900, 7000) + band(noise(3.0), 200, 700) * 0.6, 0.6)


def loop_casino_lounge_soft_serve():
    t = times(3.0)
    return seamless(sum(np.sin(2 * np.pi * 58 * k * t) / k for k in (1, 2, 3, 5)) * 0.4 + band(noise(3.0), 150, 600) * 0.5, 0.6)


# --- The trio

SAMPLES = {}


def sample(name, pitch=1.0, seconds=None):
    """One of the playable instruments' own recordings, faster or slower."""
    if name not in SAMPLES:
        x, rate = soundfile.read(OUT / f"{name}.ogg")
        SAMPLES[name] = x if x.ndim == 1 else x.mean(axis=1)
    x = SAMPLES[name]
    x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    if seconds and len(x) > seconds * RATE:
        x = shape(x[: int(seconds * RATE)], 0.0005, min(0.12, seconds * 0.4))
    return x


def vibe(note, seconds, loud):
    near = min((53, 59, 65, 71, 77, 83, 89), key=lambda s: abs(s - note))
    x = sample(f"radio_vibe_{near}", 2 ** ((note - near) / 12), seconds + 0.5)
    return x * loud * (1 + 0.18 * np.sin(2 * np.pi * 5.1 * np.arange(len(x)) / RATE))


def upright(note, seconds, loud):
    near = min((28, 33, 38, 43, 48), key=lambda s: abs(s - note))
    return sample(f"radio_bass_{near}", 2 ** ((note - near) / 12), seconds + 0.08) * loud


KIT = {"kick": ("radio_drum_kick", 1.0, 0.55), "snare": ("radio_drum_snare", 1.0, 0.5), "sweep": ("radio_drum_sweep", 1.0, 0.4), "hat": ("radio_drum_hat", 1.0, 0.3),
       "open": ("radio_drum_open", 1.0, 0.25), "ride": ("radio_drum_ride", 1.0, 0.3), "tom": ("radio_drum_tom", 1.25, 0.5), "floor": ("radio_drum_tom", 0.8, 0.6), "crash": ("radio_drum_crash", 1.0, 0.3)}
STRINGS = (28, 33, 38, 43)


class Tune:
    def __init__(self, title, tempo, bars, swing):
        self.title, self.beat, self.bars, self.swing = title, 60 / tempo, bars, swing
        self.parts = {"vibes": [], "bass": [], "drums": [], "trumpet": [], "organ": []}

    def add(self, part, bar, notes, loud=0.8, up=0):
        """Notes are (beat in the bar, MIDI number or drum, beats long)."""
        for beat, what, long in notes:
            self.parts[part].append((bar * 4 + beat, what if isinstance(what, str) else what + up, long, loud * dice.uniform(0.9, 1.06)))

    def when(self, beat):
        whole, part = divmod(beat, 1)
        if self.swing and abs(part - 0.5) < 0.01:
            part = 0.5 + self.swing
        return 0.4 + (whole + part) * self.beat

    def seconds(self):
        return self.when(self.bars * 4) + 2.6

    def stem(self, names):
        out = silence(self.seconds() + 1)
        play_ = {"vibes": vibe, "bass": upright, "trumpet": muted_trumpet, "organ": organ}
        for name in names:
            for beat, what, long, loud in self.parts[name]:
                late = dice.uniform(-0.006, 0.008) + (0.018 if name == "trumpet" else 0)
                if name == "drums":
                    kind, pitch, level = KIT[what]
                    x = sample(kind, pitch) * level * loud
                else:
                    x = play_[name](what, self.when(beat + long) - self.when(beat), loud)
                    x = x * {"trumpet": 0.85, "organ": 0.3}.get(name, 1.0)
                i = int((self.when(beat) + late) * RATE)
                n = min(len(x), len(out) - i)
                out[i:i + n] += x[:n]
        wet = room(out, 1.1, {"bass": 0.06, "drums": 0.14}.get(names[0], 0.22), 3600, tail=False)[: int(self.seconds() * RATE)]
        fade = int(1.5 * RATE)
        wet[-fade:] *= np.linspace(1, 0, fade)
        return wet

    def score(self):
        """What the stage needs to move: when, and which bar, string or drum."""
        bass = []
        for beat, note, _, _ in self.parts["bass"]:
            string = max(i for i in range(4) if STRINGS[i] <= note)
            bass.append([round(self.when(beat), 3), string, note - STRINGS[string]])
        return {"title": self.title, "seconds": round(self.seconds(), 2), "vibes": sorted([round(self.when(b), 3), n] for b, n, _, _ in self.parts["vibes"]),
                "bass": sorted(bass), "drums": sorted([round(self.when(b), 3), n] for b, n, _, _ in self.parts["drums"])}


CHORDS = {  # Root, then the vibes' and organ's voicing around middle C.
    "F": (41, [57, 64, 67]), "F6": (41, [57, 62, 67]), "D7": (38, [54, 60, 63]), "Gm": (43, [58, 65, 69]), "C7": (36, [58, 64, 69]), "Am": (33, [55, 60, 64]), "Cm": (36, [58, 63, 67]),
    "F7": (41, [57, 63, 67]), "Bb": (34, [57, 62, 65]), "Dm": (38, [53, 60, 64]), "G7": (43, [53, 59, 64]), "Fm": (41, [56, 63, 67]), "Ab7": (44, [54, 60, 65]), "C7b": (36, [58, 64, 68]),
    "Am9": (33, [55, 60, 64, 71]), "D9": (38, [54, 60, 64]), "Bm5": (35, [57, 62, 65]), "E7": (40, [56, 62, 65]), "Dm9": (38, [53, 60, 64]), "G13": (43, [53, 59, 64]), "C": (36, [55, 59, 64]), "Fj": (41, [57, 60, 64])}


def walk(tune, bar, names, following):
    """Four quarter notes: root, third, fifth, and a half step into what comes next."""
    if len(names) == 2:
        a, b = CHORDS[names[0]][0], CHORDS[names[1]][0]
        line = [a, a + (7 if a + 7 < 50 else -5), b, None]
    else:
        root, voicing = CHORDS[names[0]]
        third = root + (4 if any((v - root) % 12 == 4 for v in voicing) else 3)
        line = [root, third, root + 7, None] if bar % 2 == 0 else [root + (12 if root < 38 else 0), root + 7, third, None]
    goal = CHORDS[following][0]
    line[3] = goal + (1 if bar % 3 else -1)
    if line[3] < 28:
        line[3] += 12
    tune.add("bass", bar, [(i, max(n, 28), 0.95) for i, n in enumerate(line)], 0.85)


def swinging(tune, bar, fill=False):
    tune.add("drums", bar, [(0, "ride", 1), (1, "ride", 1), (1.5, "ride", 1), (2, "ride", 1), (3, "ride", 1), (3.5, "ride", 1)], 0.8)
    tune.add("drums", bar, [(1, "hat", 1), (3, "hat", 1), (0, "sweep", 1), (2, "sweep", 1)], 0.8)
    tune.add("drums", bar, [(0, "kick", 1)], 0.35)
    if fill:
        tune.add("drums", bar, [(2, "snare", 1), (2.5, "tom", 1), (3, "tom", 1), (3.5, "floor", 1)], 0.6)
    elif bar % 4 == 1:
        tune.add("drums", bar, [(2.5, "snare", 1)], 0.35)


def tail_light():
    tune = Tune("Tail Light", 132, 64, 1 / 6)
    a = [["F"], ["D7"], ["Gm"], ["C7b"], ["Am", "D7"], ["Gm", "C7"], ["F6"], ["Gm", "C7"]]
    b = [["Cm"], ["F7"], ["Bb"], ["Bb"], ["Dm"], ["G7"], ["Gm"], ["C7"]]
    head = [[(0, 69, .5), (.5, 72, .5), (1, 76, 1.5), (2.5, 72, .5), (3, 69, 1)], [(0, 75, 1.5), (1.5, 72, .5), (2, 69, .5), (2.5, 66, 1.5)],
            [(0, 67, .5), (.5, 70, .5), (1, 74, 1.5), (2.5, 70, .5), (3, 67, 1)], [(0, 73, 1.5), (1.5, 70, .5), (2, 67, .5), (2.5, 64, 1.5)],
            [(0, 67, 1), (1, 72, .5), (1.5, 76, 1), (2.5, 75, .5), (3, 72, 1)], [(0, 74, 1), (1, 70, .5), (1.5, 67, 1), (2.5, 64, .5), (3, 67, 1)],
            [(0, 65, 2.5), (3, 60, .5), (3.5, 62, .5)], [(0, 65, .5), (.5, 69, .5), (1, 67, 2)]]
    close = head[:6] + [[(0, 65, 3.5)], []]
    bridge = [[(0, 75, 2), (2, 74, .5), (2.5, 72, .5), (3, 70, 1)], [(0, 69, 3), (3.5, 70, .5)], [(0, 74, 2), (2, 72, .5), (2.5, 70, .5), (3, 69, 1)], [(0, 65, 3)],
              [(0, 77, 2), (2, 76, .5), (2.5, 74, .5), (3, 72, 1)], [(0, 71, 3), (3.5, 72, .5)], [(0, 74, 1), (1, 70, 1), (2, 67, 1), (3, 65, 1)], [(0, 64, 1.5), (1.5, 67, .5), (2, 70, 1), (3, 72, 1)]]
    solo = [[(.5, 72, .5), (1, 74, .5), (1.5, 72, .5), (2, 77, 1.5), (3.5, 76, .5)], [(0, 75, .5), (.5, 72, .5), (1, 69, .5), (1.5, 66, .5), (2, 69, 2)],
            [(.5, 70, .5), (1, 72, .5), (1.5, 74, .5), (2, 77, 1), (3, 74, .5), (3.5, 70, .5)], [(0, 70, .5), (.5, 67, .5), (1, 64, .5), (1.5, 67, .5), (2, 72, 2)],
            [(.5, 76, .5), (1, 76, .5), (1.5, 72, .5), (2, 75, .5), (2.5, 74, .5), (3, 72, .5), (3.5, 69, .5)], [(0, 70, 1), (1.5, 74, .5), (2, 73, .5), (2.5, 72, .5), (3, 70, .5), (3.5, 67, .5)],
            [(0, 69, 1.5), (1.5, 65, 2)], [],
            [(0, 81, 2), (2, 79, .5), (2.5, 77, .5), (3, 76, 1)], [(0, 78, 1.5), (1.5, 75, .5), (2, 74, .5), (2.5, 72, 1.5)],
            [(0, 74, .5), (.5, 77, .5), (1, 79, .5), (1.5, 82, 1.5), (3, 79, 1)], [(0, 76, 1.5), (1.5, 73, .5), (2, 72, .5), (2.5, 70, 1.5)],
            [(0, 67, .5), (.5, 69, .5), (1, 72, .5), (1.5, 76, 1), (2.5, 75, .5), (3, 74, .5), (3.5, 72, .5)], [(0, 70, .5), (.5, 69, .5), (1, 67, .5), (1.5, 70, 1), (2.5, 64, .5), (3, 67, 1)], [(0, 65, 3)], []]
    form = (a + a + b + a) * 2
    for bar, names in enumerate(form):
        if bar == 63:
            names = ["F6"]
        walk(tune, bar, names, form[(bar + 1) % 64][0])
        swinging(tune, bar, bar % 8 == 7 and bar != 63)
        second = bar >= 32
        for i, name in enumerate(names):
            at = 2 * i
            for note in CHORDS[name][1]:
                if second and bar < 48:
                    tune.add("vibes", bar, [(at + (.5 if bar % 2 else 1.5), note, .5)], 0.3)
                tune.add("organ", bar, [(at, note, 3.8 / len(names))], 0.35 if second else 0.25)
    for start, line in ((0, head), (8, close), (16, bridge), (24, close), (48, bridge), (56, close)):
        for i, notes in enumerate(line):
            tune.add("vibes", start + i, notes, 0.8)
    for i, notes in enumerate(solo):
        tune.add("trumpet", 32 + i, notes, 0.8)
    for i, notes in enumerate(close):
        tune.add("trumpet", 56 + i, notes, 0.6)
    tune.add("vibes", 63, [(0, 77, 2), (0, 81, 2), (0, 84, 3)], 0.5)
    tune.add("drums", 63, [(0, "crash", 1)], 0.6)
    return tune


def slow_fuse():
    tune = Tune("Slow Fuse", 74, 24, 1 / 6)
    form = ["Cm", "Fm", "Cm", "C7b", "Fm", "Fm", "Cm", "Cm", "Ab7", "G7", "Cm", "G7"] * 2
    t = 1 / 3
    head = [[(0, 67, .5), (.5, 72, .5), (1, 75, 1.5), (2.5, 74, .5), (3, 72, 1)], [(0, 68, .5), (.5, 72, .5), (1, 77, 1.5), (2.5, 75, .5), (3, 72, 1)],
            [(0, 67, .5), (.5, 72, .5), (1, 75, 1), (2, 78, .5), (2.5, 77, .5), (3, 75, 1)], [(0, 72, 3)], [(0, 68, .5), (.5, 72, .5), (1, 75, 1.5), (2.5, 74, .5), (3, 72, 1)], [(0, 68, 3)],
            [(0, 67, .5), (.5, 70, .5), (1, 72, 1.5), (2.5, 70, .5), (3, 67, 1)], [(0, 63, 3)], [(0, 72, 1), (1, 75, .5), (1.5, 78, 1.4), (3, 75, 1)], [(0, 74, 1), (1, 71, .5), (1.5, 68, 1.4), (3, 67, 1)], [(0, 60, 3.4)], []]
    fills = {1: [(3.5, 80, .5)], 3: [(1, 76, .5), (1.5, 79, .5), (2, 82, 1), (3, 80, .5), (3.5, 79, .5)], 5: [(1, 75, .5), (1.5, 77, .5), (2, 80, 1.5)], 7: [(1, 79, .5), (1.5, 78, .5), (2, 77, .5), (2.5, 75, .5), (3, 72, 1)],
             10: [(1, 75, .5), (1.5, 79, .5), (2, 84, 2)], 11: [(0, 83, 1), (1, 80, .5), (1.5, 77, .5), (2, 74, 1), (3, 71, 1)]}
    solo = [[(0, 79, 1.5), (1.5, 78, .5), (2, 77, .5), (2.5, 75, .5), (3, 72, 1)], [(0, 75, .5), (.5, 77, .5), (1, 80, 2), (3, 79, 1)], [(.5, 72, .5), (1, 75, .5), (1.5, 78, .5), (2, 79, 1), (3, 82, 1)], [(0, 84, 1.5), (1.5, 82, .5), (2, 80, .5), (2.5, 79, .5), (3, 76, 1)],
            [(0, 77, 1), (1, 75, .5), (1.5, 72, .5), (2, 68, 2)], [(.5, 72, .5), (1, 74, .5), (1.5, 75, .5), (2, 77, 1), (3, 80, 1)], [(0, 79, 1.5), (1.5, 75, .5), (2, 72, 2)], [(1, 67, .5), (1.5, 70, .5), (2, 72, 2)]]
    for bar, name in enumerate(form):
        root, voicing = CHORDS[name]
        after = CHORDS[form[(bar + 1) % 24]][0]
        tune.add("bass", bar, [(0, root, 1.9), (2, root + 7 if root < 42 else root - 5, 1.4), (3.5, after + 1, .45)], 0.9)
        tune.add("organ", bar, [(0, note, 3.9) for note in voicing], 0.6)
        tune.add("drums", bar, [(i, "sweep", 1) for i in range(4)] + [(1, "hat", 1), (3, "hat", 1), (0, "kick", 1)], 0.6)
        if bar % 4 == 3:
            tune.add("drums", bar, [(3, "snare", 1), (3.5, "tom", 1)], 0.45)
    for i, notes in enumerate(head):
        tune.add("trumpet", i, notes, 0.85)
        if i >= 8:
            tune.add("trumpet", 12 + i, notes, 0.75)
    for i, notes in fills.items():
        tune.add("vibes", i, notes, 0.6)
    for i, notes in enumerate(solo):
        tune.add("vibes", 12 + i, notes, 0.8)
    tune.add("vibes", 22, [(1, 72, 1), (1.5, 75, 1), (2, 79, 1), (2.5, 82, 3), (3, 86, 3)], 0.55)
    tune.parts["bass"] = [n for n in tune.parts["bass"] if n[0] < 92]
    tune.parts["organ"] = [n for n in tune.parts["organ"] if n[0] < 92]
    tune.parts["drums"] = [n for n in tune.parts["drums"] if n[0] < 92]
    tune.add("bass", 23, [(0, 36, 3)], 0.8)
    tune.add("organ", 23, [(0, n, 3.5) for n in (55, 58, 63, 65)], 0.6)
    return tune


def two_miles():
    tune = Tune("Two Miles of Neon", 122, 32, 0)
    a = ["Am9", "Am9", "D9", "D9", "Bm5", "E7", "Am9", "E7"]
    b = ["Dm9", "G13", "C", "Fj", "Bm5", "E7", "Am9", "E7"]
    head = [[(0, 76, 1.5), (1.5, 74, 1), (2.5, 72, .5), (3, 71, 1)], [(0, 69, 1), (1.5, 67, .5), (2, 69, 2)], [(0, 78, 1.5), (1.5, 76, 1), (2.5, 74, .5), (3, 72, 1)], [(0, 69, 1), (1.5, 66, .5), (2, 69, 2)],
            [(0, 77, 1.5), (1.5, 74, 1), (2.5, 72, .5), (3, 71, 1)], [(0, 68, 1), (1.5, 71, .5), (2, 74, 1), (3, 77, 1)], [(0, 76, 3.5)], [(2, 71, .5), (2.5, 74, .5), (3, 76, 1)]]
    bridge = [[(0, 77, 1.5), (1.5, 76, .5), (2, 74, 1), (3, 72, 1)], [(0, 76, 2), (2, 71, 2)], [(0, 74, 1.5), (1.5, 72, .5), (2, 71, 1), (3, 67, 1)], [(0, 72, 3)],
              [(0, 74, 1), (1, 72, 1), (2, 71, 1), (3, 69, 1)], [(0, 68, 1.5), (1.5, 71, .5), (2, 74, 2)], [(0, 72, 1.5), (1.5, 71, .5), (2, 69, 2)], [(2, 71, .5), (2.5, 74, .5), (3, 76, 1)]]
    form = a + a + b + a
    for bar, name in enumerate(form):
        if bar == 31:
            name = "Am9"
        root, voicing = CHORDS[name]
        fifth = root + 7 if root < 42 else root - 5
        tune.add("bass", bar, [(0, root, 1.4), (1.5, fifth, .5), (2, fifth, 1.4), (3.5, root, .5)] if bar < 31 else [(0, root, 3)], 0.85)
        clave = (0, 1.5, 3) if bar % 2 == 0 else (1, 2.5)
        comp = "organ" if bar < 8 or bar >= 24 else "vibes"
        if bar < 31:
            tune.add(comp, bar, [(at, note, .45) for at in clave for note in voicing[:3]], 0.6 if comp == "organ" else 0.3)
            tune.add("drums", bar, [(i / 2, "hat", 1) for i in range(8)], 0.55)
            tune.add("drums", bar, [(at, "snare", 1) for at in clave], 0.3)
            tune.add("drums", bar, [(0, "kick", 1), (1.5, "kick", 1), (2, "kick", 1), (3.5, "kick", 1)], 0.4)
        if bar % 8 == 7 and bar < 31:
            tune.add("drums", bar, [(3, "tom", 1), (3.5, "floor", 1)], 0.6)
    for i, notes in enumerate(head):
        tune.add("vibes", i, notes, 0.8)
        tune.add("organ", 8 + i, notes, 0.95, up=0)
        if i < 7:
            tune.add("vibes", 24 + i, notes, 0.8)
            tune.add("trumpet", 24 + i, notes, 0.45)
    for i, notes in enumerate(bridge):
        tune.add("trumpet", 16 + i, notes, 0.8)
    tune.add("vibes", 31, [(0, 69, 3), (.5, 72, 3), (1, 76, 3), (1.5, 83, 3)], 0.55)
    tune.add("drums", 31, [(0, "ride", 1), (0, "kick", 1)], 0.6)
    return tune


TUNES = {"tail_light": tail_light, "slow_fuse": slow_fuse, "two_miles": two_miles}

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
            if name in wanted or (not wanted and not (OUT / f"{name}.ogg").exists()):
                save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
                print("made", name)
    SCORE.parent.mkdir(exist_ok=True)
    scores = {}
    for name, write in TUNES.items():
        dice.bit_generator.state = np.random.default_rng(1962).bit_generator.state
        tune = write()
        scores[name] = tune.score()
        for stem, parts in {"vibes": ["vibes"], "bass": ["bass"], "drums": ["drums"], "lead": ["trumpet", "organ"]}.items():
            file = f"casino_lounge_{name}_{stem}"
            if name in wanted or (not wanted and not (OUT / f"{file}.ogg").exists()):
                save(file, tune.stem(parts), 0.7, quality=1)
                print("made", file)
    SCORE.write_text(json.dumps({"tunes": scores}, separators=(",", ":")) + "\n")
