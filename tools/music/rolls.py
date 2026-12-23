#!/usr/bin/env python3
"""Punches the piano rolls in data/music from the notes written out below.

  python3 tools/music/rolls.py

All of these works are in the public domain. The notes are typed in here, not
copied from an edition or a recording. Pieces marked "arranged" keep the tune
and give it a left hand of our own.

One string is one hand, or one voice, for one bar: "E4:1 C5+E5:2 r" means E4 for
one step, a chord for two, and a rest as long as the note before it.
"""
import json
import re
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent.parent / "data" / "music"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return 12 * (int(octave) + 1) + STEP[letter] + {"#": 1, "b": -1, "": 0}[sign]


def voice(text, steps):
    """The notes of one bar as (start, length, midi), checked to fill it."""
    at, length, notes = 0.0, 1.0, []
    for word in text.split():
        name, _, given = word.partition(":")
        length = float(given) if given else length
        if name != "r":
            notes += [(at, length, midi(n)) for n in name.split("+")]
        at += length
    assert abs(at - steps) < 1e-6, f"{at} steps, not {steps}: {text}"
    return notes


class Roll:
    def __init__(self, title, composer, year, steps, seconds_per_step, note=""):
        self.about = {"title": title, "composer": composer, "year": year, "note": note}
        self.steps, self.pace, self.now = steps, seconds_per_step, 0.0
        self.notes, self.pedal, self.bars = [], [], []

    def bar(self, voices, loud=(0.6, 0.4, 0.4), pedal=(), pace=None, up=0, short=1.0):
        """Adds one bar. `pedal` lists the steps where the pedal is changed."""
        pace = pace or self.pace
        self.bars.append(round(self.now, 3))
        for i, text in enumerate(voices):
            for at, length, note in voice(text, self.steps):
                # Lean a little on the first beat, so it breathes.
                force = loud[min(i, len(loud) - 1)] * (1.06 if at == 0 else 1.0)
                shift = up if i == 0 else 0
                self.notes.append([self.now + at * pace, max(length * pace * short - 0.02, 0.05), note + shift, min(force, 1.0)])
        marks = list(pedal) + [self.steps]
        for a, b in zip(marks, marks[1:]):
            self.pedal.append([round(self.now + a * pace + 0.04, 3), round(self.now + b * pace - 0.02, 3)])
        self.now += self.steps * pace

    def save(self, name):
        self.notes.sort()
        # A key has to come up before it can go down again.
        last = {}
        kept = []
        for note in self.notes:
            before = last.get(note[2])
            if before and before[0] + 0.03 > note[0]:
                before[1], before[3] = max(before[1], note[1]), max(before[3], note[3])
                continue
            if before and before[0] + before[1] > note[0] - 0.03:
                before[1] = max(note[0] - before[0] - 0.03, 0.03)
            last[note[2]] = note
            kept.append(note)
        assert all(21 <= n[2] <= 108 for n in kept)
        rows = [[round(a, 3), round(b, 3), c, round(d, 2)] for a, b, c, d in kept]
        about = self.about | {"seconds": round(self.now, 2), "bars": self.bars, "pedal": self.pedal}
        text = json.dumps(about, ensure_ascii=False)[:-1] + ', "notes": [\n'
        text += ",\n".join(", ".join(json.dumps(r, separators=(",", ":")) for r in rows[i:i + 8]) for i in range(0, len(rows), 8))
        (OUT / f"{name}.json").write_text(text + "\n]}\n")
        print(f"{name}: {len(self.bars)} bars, {len(rows)} notes, {self.now:.0f} s")


def prelude():
    roll = Roll("Prelude in C", "Johann Sebastian Bach", 1722, 16, 0.215)
    chords = """C4 E4 G4 C5 E5|C4 D4 A4 D5 F5|B3 D4 G4 D5 F5|C4 E4 G4 C5 E5|C4 E4 A4 E5 A5|C4 D4 F#4 A4 D5
B3 D4 G4 D5 G5|B3 C4 E4 G4 C5|A3 C4 E4 G4 C5|D3 A3 D4 F#4 C5|G3 B3 D4 G4 B4|G3 Bb3 E4 G4 C#5|F3 A3 D4 A4 D5
F3 Ab3 D4 F4 B4|E3 G3 C4 G4 C5|E3 F3 A3 C4 F4|D3 F3 A3 C4 F4|G2 D3 G3 B3 F4|C3 E3 G3 C4 E4|C3 G3 Bb3 C4 E4
F2 F3 A3 C4 E4|F#2 C3 A3 C4 Eb4|Ab2 F3 B3 C4 D4|G2 F3 G3 B3 D4|G2 E3 G3 C4 E4|G2 D3 G3 C4 F4|G2 D3 G3 B3 F4
G2 Eb3 A3 C4 F#4|G2 E3 G3 C4 G4|G2 D3 G3 C4 F4|G2 D3 G3 B3 F4|C2 C3 G3 Bb3 E4""".replace("\n", "|").split("|")
    assert len(chords) == 32
    for i, chord in enumerate(chords):
        a, b, c, d, e = chord.split()
        half = f"r:2 {c}:1 {d} {e} {c} {d} {e}"
        swell = 0.42 + 0.16 * (1 - abs(i % 16 - 8) / 8)
        roll.bar([f"{half} {half}", f"{a}:8 {a}:8", f"r:1 {b}:7 r:1 {b}:7"], (swell, swell, swell - 0.04), (0, 8))
    roll.bar(["r:2 F3:1 A3 C4 F4 C4 A3 C4 A3 F3 A3 F3 D3 F3 D3", "C2:16", "r:1 C3:15"], (0.45, 0.45, 0.4), (0,), 0.225)
    roll.bar(["r:2 G4:1 B4 D5 F5 D5 B4 D5 B4 G4 B4 D4 F4 E4 D4", "C2:16", "r:1 B2:15"], (0.42, 0.42, 0.38), (0,), 0.25)
    roll.bar(["E4+G4+C5:16", "C2+C3:16"], (0.4, 0.4), (0,))
    roll.save("prelude_in_c")


def gymnopedie():
    roll = Roll("Gymnopédie No. 1", "Erik Satie", 1888, 3, 0.8, "abridged")
    g, d = ("G2:3", "r:1 B3+D4+F#4:2"), ("D2:3", "r:1 A3+C#4+F#4:2")
    first = ["r:1 F#5 A5", "G5:1 F#5 C#5", "B4:1 C#5 D5", "A4:3"]
    lines = [None] * 4 + first + ["F#4:12"] + [None] * 3 + first
    lines += ["C#5:3", "F#5:3", "E4:6", None] + first + ["F#4:12"] + [None] * 3
    under = [g, d] * 8 + [("F#2:3", "r:1 A3+C#4+F#4:2"), ("B1:3", "r:1 B3+D4+F#4:2"), ("E2:3", "r:1 G3+B3+E4:2"), ("E2:3", "r:1 G3+B3+D4:2")]
    under += [g, d] * 4
    assert len(lines) == len(under)
    for line, (bass, chord) in zip(lines, under):
        roll.bar([bass, chord], (0.4, 0.26), (0,))
        if line:  # Long notes are held past the bar.
            start = roll.now - 3 * roll.pace
            total = sum(float(w.partition(":")[2] or 1) for w in line.split())
            for at, length, note in voice(line, total):
                roll.notes.append([start + at * roll.pace, length * roll.pace - 0.03, note, 0.55])
    roll.bar(["D2:3", "A3+D4+F#4:3"], (0.3, 0.25), (0,), 1.1)
    roll.save("gymnopedie_1")


def moonlight():
    roll = Roll("Moonlight Sonata", "Ludwig van Beethoven", 1801, 12, 0.375, "opening of the first movement")
    home = "G#3:1 C#4 E4 "

    def turns(*groups):
        return " ".join(f"{a}:1 {b} {c}" for a, b, c in (g.split() for g in groups))

    opening = [
        ([home * 4, "C#2+C#3:12"], (0,)),
        ([home * 4, "B1+B2:12"], (0,)),
        ([turns("A3 C#4 E4", "A3 C#4 E4", "A3 D4 F#4", "A3 D4 F#4"), "A1+A2:6 F#1+F#2:6"], (0, 6)),
        ([turns("G#3 B#3 F#4", "G#3 C#4 E4", "G#3 C#4 D#4", "F#3 B#3 D#4").replace("B#3", "C4"), "G#1+G#2:6 G#1+G#2:6"], (0, 3, 6, 9)),
    ]
    song = opening + [
        ([turns("E3 G#3 C#4") + " " + home * 3, "C#2+G#2+C#3:12", "r:9 G#4:2.25 G#4:0.75"], (0,)),
        ([turns(*["G#3 D#4 F#4"] * 4), "G#1+D#2+G#2:12", "G#4:9 G#4:2.25 G#4:0.75"], (0,)),
        ([turns("G#3 C#4 E4", "G#3 C#4 E4", "A3 C#4 F#4", "A3 C#4 F#4"), "C#2+C#3:6 F#1+F#2:6", "G#4:6 A4:6"], (0, 6)),
        ([turns("G#3 B3 E4", "G#3 B3 E4", "A3 B3 D#4", "A3 B3 D#4"), "B1+B2:6 B1+B2:6", "G#4:6 F#4:3 B4:3"], (0, 6, 9)),
        ([turns(*["G#3 B3 E4"] * 4), "E1+E2:12", "E4:12"], (0,)),
    ] + opening
    for voices, pedal in song:
        roll.bar(voices, (0.27, 0.36, 0.5), pedal)
    roll.bar(["E3+G#3+C#4:12", "C#2+G#2:12"], (0.25, 0.3), (0,), 0.42)
    roll.save("moonlight")


def mountain_king():
    roll = Roll("In the Hall of the Mountain King", "Edvard Grieg", 1875, 8, 0.27, "arranged")
    low = ["B2:1 C#3 D3 E3 F#3 D3 F#3:2", "F3:1 C#3 F3:2 E3:1 C3 E3:2", "B2:1 C#3 D3 E3 F#3 D3 F#3 B3", "A3:1 F#3 D3 F#3 A3:4"]
    high = ["F#3:1 G#3 A#3 B3 C#4 A#3 C#4:2", "D4:1 A#3 D4:2 C#4:1 A#3 C#4:2", "F#3:1 G#3 A#3 B3 C#4 A#3 C#4:2", "D4:1 A#3 D4:2 C#4:4"]
    plain = {"low": ["B1:2 F#2 B1 F#2"] * 3 + ["D2:2 A2 D2 A2"], "high": ["F#1:2 C#2 F#1 C#2"] * 4}
    chords = {
        "low": ["B1:1 F#3+B3 F#2 F#3+B3 B1 F#3+B3 F#2 F#3+B3"] * 3 + ["D2:1 F#3+A3 A1 F#3+A3 D2 F#3+A3 A1 F#3+A3"],
        "high": ["F#1:1 F#3+A#3 C#2 F#3+A#3 F#1 F#3+A#3 C#2 F#3+A#3"] * 4,
    }
    order = ["low", "low", "high", "high", "low", "low"]
    count = 0
    for turn in range(3):
        for part in order:
            tune = low if part == "low" else high
            for i in range(4):
                along = count / 71
                pace = 0.27 * (0.42 ** along)
                force = 0.34 + 0.6 * along
                under = plain[part][i] if turn == 0 else chords[part][i]
                voices = [tune[i], under]
                if turn == 2:  # Octaves for the last time round.
                    voices.append(re.sub(r"([A-G]#?)(\d)", lambda m: m[1] + str(int(m[2]) + 2), tune[i]))
                roll.bar(voices, (force, force * 0.8, force), (), pace, 12 if turn else 0, 0.6)
                count += 1
    stab = "B3+D4+F#4+B4"
    for _ in range(2):
        roll.bar([f"{stab}:1 r:7", "B1+B2:1 r:7"], (0.95, 0.95), (), 0.13)
        roll.bar(["F#4:1 G#4 A#4 B4 C#5 A#4 C#5:2", "F#1+F#2:2 r F#1+F#2 r"], (0.8, 0.8), (), 0.115)
    roll.bar([f"{stab}:1 r:3 {stab}:1 r:3", "B1+B2:1 r:3 B1+B2:1 r:3"], (0.95, 0.95), (), 0.13)
    roll.bar([" ".join(["B3+D4:0.5 F#4+B4"] * 8), " ".join(["B1:0.5 B2"] * 8)], (0.7, 0.7), (0,), 0.2)
    roll.bar(["B4+D5+F#5+B5:1 r:7", "B1+F#2+B2:1 r:7"], (1.0, 1.0), (), 0.2)
    roll.save("mountain_king")


def entertainer():
    roll = Roll("The Entertainer", "Scott Joplin", 1902, 8, 0.165, "first strain")
    for octave in (6, 5):
        run = f"D{octave}:1 E{octave} C{octave} A{octave - 1}:2 B{octave - 1}:1 G{octave - 1}:2"
        roll.bar([run], (0.65,))
        roll.notes += [[a, b, n - 12, v] for a, b, n, v in roll.notes[-6:]]
    roll.bar(["D4:1 E4 C4 A3:2 B3:1 A3 Ab3", "D3:1 E3 C3 A2:2 B2:1 A2 Ab2"], (0.65, 0.6))
    roll.bar(["G3:2 r B4+D5+G5:2 D4:1 D#4", "G2:2 r G2+G3:2 r"], (0.65, 0.6))
    c, c7 = "C3:2 E3+G3+C4", "Bb2:2 E3+G3+C4"
    f, g7 = "A2:2 F3+A3+C4", "G2:2 F3+G3+B3"
    cg, d7 = "G2:2 E3+G3+C4", "D3:2 F#3+A3+C4"
    one = ["E4:1 C5:2 E4:1 C5:2 E4:1 C5", "C5:4 r:1 C6 D6 D#6", "E6:1 C6 D6 E6:2 B5:1 D6:2"]
    tune = one + ["C6:6 D4:1 D#4", one[0], "C5:6 A5:1 G5", "F#5:1 A5 C6 E6:2 D6:1 C6 A5", "D6:6 D4:1 D#4"]
    tune += one + ["C6:6 C6:1 D6", "E6:1 C6 D6 E6:2 C6:1 D6 C6", "E6:1 C6 D6 E6:2 C6:1 D6 C6", one[2], "C6:4 r:2 D4:1 D#4"]
    under = [(c, c7), (f, c), (cg, g7), (c, c), (c, c7), (f, c), (d7, d7), ("G2:2 F3+G3+B3", "G2:2 r")]
    under += [(c, c7), (f, c), (cg, g7), (c, c), (c, c7), (f, "Ab2:2 F3+Ab3+C4"), (cg, g7), (c, "C3:2 r")]
    for turn in range(2):
        for i, (line, (a, b)) in enumerate(zip(tune, under)):
            held = i > 0 and line.startswith("C5:")  # Tied over from the bar before.
            if held:
                last = max((n for n in roll.notes if n[2] == midi("C5")), key=lambda n: n[0])
                length = float(line.split()[0][3:])
                last[1] += length * roll.pace
                line = f"r:{length:g} " + " ".join(line.split()[1:])
            if turn == 1 and i == 15:
                line, b = "C6:4 C5+E5+G5+C6:2 r", "C2+C3:2 r"
            roll.bar([line, f"{a}:2 {b}:2" if not b.endswith("r") else f"{a}:2 {b}"], (0.62 + 0.08 * turn, 0.42), short=0.92)
    roll.save("entertainer")


def daisy_bell():
    roll = Roll("Daisy Bell", "Harry Dacre", 1892, 3, 0.34, "chorus, arranged")
    tune = """G5:3|E5:3|C5:3|G4:3|A4:1 B4 C5|A4:2 C5:1|G4:3|r:3|D5:3|G5:3|E5:3|C5:3|A4:1 B4 C5|D5:2 E5:1|D5:3|r:2 E5:1
F5:1 E5 D5|G5:2 E5:1|D5:1 C5:2|r:2 D5:1|E5:2 C5:1|A4:2 C5:1|A4:1 G4:2|r:2 G4:1|C5:2 E5:1|D5:2 G4:1|C5:2 E5:1|D5:1 E5 F5
G5:1 E5 C5|D5:2 G4:1|C5:3|r:3""".replace("\n", "|").split("|")
    names = "C C C C F F C C G G C C D7 D7 G G7 G7 C C C C F C C C G7 C G7 C G7 C C".split()
    shapes = {"C": ("C3", "G2", "E3+G3+C4"), "F": ("F2", "C3", "F3+A3+C4"), "G": ("G2", "D3", "G3+B3+D4"),
              "G7": ("G2", "D3", "F3+G3+B3"), "D7": ("D3", "A2", "F#3+A3+C4")}
    assert len(tune) == len(names) == 32
    for turn in range(2):
        for i, (line, name) in enumerate(zip(tune, names)):
            low, other, chord = shapes[name]
            bass = other if i and names[i - 1] == name and i % 2 else low
            end = turn == 1 and i == 31
            voices = [line, "C2+C3:1 r:2" if end else f"{bass}:1 {chord} {chord}"]
            if turn == 1:  # A music box joins in for the second time.
                voices.append(re.sub(r"([A-G])(\d)", lambda m: m[1] + str(int(m[2]) + 1), line))
            if end:
                voices[0] = "G4+C5+E5:1 r:2"
                voices[2] = "r:3"
            pace = 0.34 if turn == 0 or i < 28 else 0.42
            before = len(roll.notes)
            roll.bar(voices, (0.6, 0.34, 0.34), (), pace)
            if line.startswith("r:"):  # The note before is held through the rest.
                held[1] += float(line[2]) * pace
            sung = [n for n in roll.notes[before:before + len(voice(line, 3))]]
            held = sung[-1] if sung else held
    roll.save("daisy_bell")


def fur_elise():
    roll = Roll("Für Elise", "Ludwig van Beethoven", 1810, 6, 0.2, "first section")
    a, e, no = "A2:1 E3 A3 r:3", "E2:1 E3 G#3 r:3", "r:6"
    sigh = ("E5:1 D#5 E5 B4 D5 C5", no)
    first = [sigh, ("A4:2 r:1 C4 E4 A4", a), ("B4:2 r:1 E4 G#4 B4", e), ("C5:2 r:1 E4 E5 D#5", a), sigh,
             ("A4:2 r:1 C4 E4 A4", a), ("B4:2 r:1 E4 C5 B4", e)]
    middle = [("A4:2 r:1 B4 C5 D5", a), ("E5:3 G4:1 F5 E5", "C3:1 G3 C4 r:3"), ("D5:3 F4:1 E5 D5", "G2:1 G3 B3 r:3"),
              ("C5:3 E4:1 D5 C5", a), ("B4:2 r:1 E4 E5 r", "E2:1 E3 E4 r:3"), ("r:1 E5 E6 r r D#5", no), ("E5:1 r r D#5 E5 D#5", no)]
    back = [("A4:4 E5:1 D#5", a)]
    song = [("r:4 E5:1 D#5", no)] + first + back + first + middle + first
    for right, left in song:
        roll.bar([right, left], (0.48, 0.36), () if left == no else (0,))
    roll.bar(["A4:6", "A2:1 E3 A3:4"], (0.4, 0.34), (0,), 0.26)
    roll.save("fur_elise")


OUT.mkdir(parents=True, exist_ok=True)
for piece in (prelude, gymnopedie, moonlight, mountain_king, entertainer, daisy_bell, fur_elise):
    piece()
