"""The six tunes that the band at the Lull plays: changes, melodies, solos and words, and who has what.

The melodies and changes of "St. Louis Blues" (1914), "After You've Gone" (1918) and "Royal Garden Blues"
(1919) were taken from the printed sheet music, which is in the public domain in the United States. "When the
Saints Go Marching In" is traditional. The arrangements, the solos, "The Lull" and "Blues for Nobody in
Particular" are ours.

A line of music is a string. Each word is a note and its length in eighths, 1 if left out:
  Bb4:3   three eighths    r:2  a rest       _:4  the last note goes on    A4+C5  a chord
  (A4 B4 C5)  a triplet in the time of two    |  a bar line, which must fall on a bar
Marks after a note: / scoop up to it, ^ fall off it, ~ shake or wide vibrato, ' short, > loud, * hardly there.
"""
import re

from jazz_club_samples import STEP, midi

PARTS = ["piano", "bass", "drums", "guitar", "trumpet", "tenor", "clarinet", "trombone"]

QUALITY = {  # tones, and notes that always fit
    "": ([0, 4, 7], [0, 2, 4, 7, 9]), "6": ([0, 4, 7, 9], [0, 2, 4, 7, 9]), "maj7": ([0, 4, 7, 11], [0, 2, 4, 7, 9, 11]),
    "7": ([0, 4, 7, 10], [0, 2, 4, 7, 9, 10]), "9": ([0, 4, 7, 10, 2], [0, 2, 4, 7, 9, 10]), "7b9": ([0, 4, 7, 10, 1], [0, 1, 4, 7, 10]), "7+5": ([0, 4, 8, 10], [0, 2, 4, 8, 10]),
    "m": ([0, 3, 7], [0, 2, 3, 5, 7]), "m6": ([0, 3, 7, 9], [0, 2, 3, 5, 7, 9]), "m7": ([0, 3, 7, 10], [0, 2, 3, 5, 7, 10]), "dim": ([0, 3, 6, 9], [0, 3, 6, 9]),
}


def chord(name):
    letter, sign, kind = re.fullmatch(r"([A-G])([#b]?)(.*)", name).groups()
    root = (STEP[letter] + {"#": 1, "b": -1, "": 0}[sign]) % 12
    tones, scale = QUALITY[kind]
    return {"name": name, "root": root, "tones": [(root + t) % 12 for t in tones], "scale": sorted((root + t) % 12 for t in scale), "kind": kind}


def line(text, bar=0, pickup=False, shift=0):
    """[(beat, note, beats, marks)], from the first beat of `bar`. With `pickup`, the first bar is the one before."""
    out, at, last = [], -8.0 if pickup else 0.0, []
    for word in re.findall(r"\([^)]*\)(?::[\d.]+)?|\S+", text):
        if word == "|":
            assert abs(at / 8 - round(at / 8)) < 1e-6, f"bar line at {at} eighths, bar {at / 8 + 1:.2f}: {text}"
            continue
        if word[0] == "(":
            inside, _, total = word[1:].partition(")")
            names, each = inside.split(), (float(total[1:]) if total else 2.0) / len(inside.split())
            group = [(q, each) for q in names]
        else:
            m = re.fullmatch(r"([^:/^~'>*]+)(?::([\d.]+))?([/^~'>*]*)", word)
            m2 = re.fullmatch(r"([^:/^~'>*]+)([/^~'>*]*)(?::([\d.]+))?([/^~'>*]*)", word)
            group = [(m2[1] + m2[2] + m2[4], float(m2[3] or 1))]
        for name, length in group:
            name, marks = re.fullmatch(r"([^/^~'>*]+)([/^~'>*]*)", name).groups()
            if name == "_":
                for q in last:
                    q[2] += length / 2
                    q[3] += marks
            elif name != "r":
                last = [[bar * 4 + at / 2, midi(n) + shift, length / 2, marks] for n in name.split("+")]
                out += last
            else:
                last = []
            at += length
    assert abs(at / 8 - round(at / 8)) < 1e-6, f"ends at {at} eighths: {text}"
    return [tuple(q) for q in out]


def changes(text):
    """"G7 | C7 F7 | ..." as bars of [(beat, name)]."""
    bars = []
    for bar in text.split("|"):
        names = bar.split()
        bars.append([(4 * i / len(names), n) for i, n in enumerate(names)])
    return bars


# ---------------------------------------------------------------- St. Louis Blues

STL_A = "G7 | C7 | G7 | G7 | C7 | C7 | G6 | G6 | D7 | D7+5 | G6 | G6"
STL_B = "Gm | Cm C#dim | D7 | D7 | D7 | D7 | Gm | Gm | Gm | Cm C#dim | D7 | D7 | D7 | D7 | Gm A7 | D7"
STL_SOLO = "G7 | C7 | G7 | G7 | C7 | C#dim | G7 | E7 | Am7 | D7 | G7 | D7"
STL_C = "G6 | G6 | G6 | G7 | C7 | C7 | G6 | G6 | G6 | D7 | G6 | G6"
STL_TUNE_A = """B4/ D5 B4 G4:5 | r D#4 E4 G4 Bb4:3 A4 | G4:8 | _:4 r:4 | r E4 G4 A4:5 | r E4 G4 A4 Bb4:3 A4 | G4:8 | _:4 r:4 |
 F#4 A4 F#4 D4:3 D4:2 | r:2 Bb4 Bb4 Bb4:3 A4 | G4:8 | _:5 r:3"""
STL_TUNE_B = """r:5 D5 D5 D5 | D5 D5:7 | r C5 C5 C#5 D5 Bb4:3 | A4:8 | _:5 C5 C5 C5 | C5 C5:7 | r:2 C5 C#5 D5 A4:3 | G4:8 | _:4 r:2 D5 D5 |
 D5 D5:7 | r C5 C5 C#5 D5 Bb4:3 | A4:8 | _:4 r:2 C5 C5 | C5 C5:2 C5:5 | r:2 C5 C#5 D5:2 A4:2 | G4:4 A4:4 | D5:6~ r:2"""
STL_TUNE_C = """r:6 A#4/ B4 | G4:2 A#4 B4 G4:2 A#4 B4 | G4:2 A#4 B4 G4 A#4 B4 G4 | _:8 | _:6 A#4/ B4 | A4:2 G4 E4 G4:2 A4 Bb4 | A4:2 G4 E4 G4 A#4 B4 G4 | _:8 | _:6 A#4/ B4 |
 D5:2> A#4 B4 D4 A#4 B4 C4 | _ A#4 B4 D4 _ A#4 B4 G4 | _:8 | _:6~ r:2"""

ST_LOUIS = {
    "id": "st_louis_blues", "title": "St. Louis Blues", "composer": "W. C. Handy", "year": 1914, "tempo": 128, "key": "G", "swing": 0.655,
    "sections": [
        ("intro", "Intro", "Gm | Cm C#dim | D7 | D7", {"feel": "tango", "lead": "trumpet"}),
        ("verse", "The verse", STL_A, {"feel": "two", "solo": "trumpet"}),
        ("tango", "The tango", STL_B, {"feel": "tango", "solo": "tenor"}),
        ("first_solos", "Solos", STL_SOLO, {"solos": [("trombone", 0, 4), ("clarinet", 4, 8), ("piano", 8, 12)], "back": "riff"}),
        ("second_solos", "Solos", STL_SOLO, {"solos": [("guitar", 0, 4), ("bass", 4, 8), ("drums", 8, 12)], "back": "none"}),
        ("chorus", "Everybody", STL_C, {"feel": "shout", "lead": "trumpet"}),
        ("ending", "Ending", "Eb7 D7 | G6", {"feel": "end"}),
    ],
    "lines": [
        ("trumpet", "intro", 0, "D5> D5:7 | r C5 C5 C#5 D5 Bb4:3 | A4:8 | _:4 r:4", 0.8),
        ("tenor", "intro", 0, "Bb4> Bb4:7 | r G4 G4 G4 Bb4 G4:3 | F#4:8 | _:4 r:4", 0.55),
        ("trombone", "intro", 0, "G3>:2 r:2 Bb3:4 | C4:4 C#4:4 | D4:8 | _:4 D4:2 C4:2", 0.6),
        ("clarinet", "intro", 0, "G5> G5:7 | r Eb5 Eb5 E5 G5 E5:3 | D5:8 | _:4 r:4", 0.5),
        ("trumpet", "verse", 0, STL_TUNE_A, 0.8),
        ("clarinet", "verse", 2, "r:2 D5 G5 Bb5 A5 G5 D5 | F5:2 D5 Bb4 G4:2 r:2", 0.55),
        ("clarinet", "verse", 6, "r:2 (G4 Bb4 D5) G5:2 F5 D5 | B4 D5 G4:4 r:2", 0.55),
        ("clarinet", "verse", 10, "r:2 B4 D5 G5:2 E5 D5 | Bb4 A4 G4:3 r:3", 0.5),
        ("trombone", "verse", 2, "r:4 G3:2/ Bb3:2 | B3:3^ r:5", 0.5),
        ("trombone", "verse", 6, "r:4 D4:2/ B3:2 | G3:3^ r:5", 0.5),
        ("tenor", "tango", 0, STL_TUNE_B, 0.78, True, -12),
        ("clarinet", "tango", 2, "r:2 F#4 A4 C5:2 A4 F#4 | D4:4 r:4", 0.45), ("clarinet", "tango", 6, "r:2 G4 Bb4 D5:2 Bb4 G4 | D4:4 r:4", 0.45), ("clarinet", "tango", 10, "r:2 A4 C5 Eb5:2 D5 C5 | A4:4 r:4", 0.45),
        ("trumpet", "tango", 14, "Bb4:4 C#5:4 | D5:6 r:2", 0.45), ("trombone", "tango", 14, "D4:4 E4:4 | F#4:6 r:2", 0.45),
        ("trombone", "first_solos", 0, "r B3/ D4:2 B3 G3:3 | r Bb3 D4 E4:2/ D4 Bb3 G3 | r:2 D4/ D4 D4 Bb3 G3:2 | r F3 G3 Bb3 B3 D4:3^", 0.85),
        ("clarinet", "first_solos", 4, "r E5 G5 Bb5:2 A5 G5 E5 | C#5 E5 G5 A#5 G5:3 E5 | (D6 B5 G5) F5 D5 B4 G4 B4 D5 | G#4 B4 D5 F5 E5 D5 B4 G#4", 0.8),
        ("piano", "first_solos", 8, "(A4 C5 E5) G5:2 E5 C5 A4:2 | F#4 A4 C5 D#5 F#5 E5 D5 C5 | B4 D5 (G5 A5 Bb5) B5:2 G5 D5 | C5 A4 F#4 D4 G4:2 r:2", 0.85),
        ("guitar", "second_solos", 0, "r D4 G4 A#4 B4 D5:3 | r E4 G4 Bb4 A4 G4 E4 C4 | B3 D4 F4 A4 G4 F4 D4 B3 | r G4 (A#4 B4 D5) F5:2 D5 B4", 0.85),
        ("bass", "second_solos", 4, "C3:2 E3 G3 A3 G3 E3 C3 | C#3:2 E3 G3 (Bb3 G3 E3) C#3:2 | G2 B2 D3 F3 E3:2 D3 B2 | G#2:2 B2 D3 E3 D3 B2 E2", 0.95),
        ("trumpet", "chorus", 0, STL_TUNE_C, 0.92, True),
        ("trumpet", "ending", 0, "Bb4>' r Bb4:2> A4>' r C5:2> | B4>:6~ r:2", 0.9), ("clarinet", "ending", 0, "G5>' r G5:2> F#5>' r F#5:2> | G5>:6~ r:2", 0.7),
        ("tenor", "ending", 0, "Eb4>' r Eb4:2> D4>' r D4:2> | E4>:6~ r:2", 0.7), ("trombone", "ending", 0, "G3>' r G3:2> F#3>' r F#3:2> | G3>:6 r:2", 0.75),
    ],
    "song": [("verse", STL_TUNE_A, False, "I hate to see the eve- ning sun go down | Hate to see the eve- ning sun go down | 'Cause my ba- by he's gone and left this town"),
             ("chorus", STL_TUNE_C, True, "Got the St. Lou- is Blues just as blue as _ I _ can be | That _ man got a heart like a rock cast _ in the _ sea | Or _ else he _ would- n't have gone so _ far from _ me")],
}

# ---------------------------------------------------------------- After You've Gone

AYG = "F6 | Fm6 | C6 | A7 | D7 | G7 | C6 | C7 | F6 | Fm6 | C6 | A7 | Dm A7 | Dm Fm6 | C6 E7 | Am D7 | C6 A7 | Dm7 G7 | C6 | C6 C7"
AYG_TUNE = """A4 C5 D5 E5:5 | r D5 E5 D5 E5 D5:3 | E4 G4 A4 B4:5 | r A4 B4 A4 B4 A4:3 | A4 E5:2 E5:5 | A4 D5:2 D5:5 | r G4 A4 G4 B4 G4 A4 G4 | C5 E4:2 G4:5 |
 A4 C5 D5 E5:5 | r D5 E5 D5 E5 D5:3 | E4 G4 A4 B4:5 | r A4 B4 A4 B4 A4:3 | F5:4> E5:4> | D5 G#4 A4 E5:3 D5:2 | r D#5 E5 C5 D5 C#5 D5 B4 | C5 D#4 E4 B4:3 A4:2 |
 G4 A4 C5 E5:5~ | r F4 G4 B4 D5:2 E5:2 | E5 C5:5 r:2 | r:8"""
AYG_WORDS = """Af- ter you've gone and left me cry- ing | Af- ter you've gone there's no de- ny- ing | You'll feel blue you'll feel sad | You'll miss the best- est pal you've ev- er had |
 There'll come a time now don't for- get it | There'll come a time when you'll re- gret it | Oh Babe think what you're do- ing | You know my love for you will drive me to ru- in |
 Af- ter you've gone af- ter you've gone a- way _"""

AFTER = {
    "id": "after_youve_gone", "title": "After You've Gone", "composer": "Turner Layton and Henry Creamer", "year": 1918, "tempo": 160, "key": "C", "swing": 0.635,
    "sections": [
        ("intro", "Intro", "C6 | G7 | C6 Ab7 | G7 C7", {"feel": "shout", "lead": "trumpet"}),
        ("head", "The song", AYG, {"feel": "two", "solo": "trumpet"}),
        ("first_solos", "Solos", AYG, {"solos": [("tenor", 0, 8), ("clarinet", 8, 16), ("trombone", 16, 20)], "back": "pad"}),
        ("second_solos", "Solos", AYG, {"solos": [("piano", 0, 8), ("guitar", 8, 12), ("bass", 12, 16), ("drums", 16, 20)], "back": "none"}),
        ("out", "Everybody", AYG, {"feel": "shout", "lead": "trumpet"}),
        ("ending", "Ending", "C6 A7 | D7 G7 | C6 F7 | C6", {"feel": "end", "hits": True}),
    ],
    "lines": [
        ("trumpet", "intro", 0, "G4 A4 C5 E5:5 | r F4 G4 B4 D5:2 E5:2 | E5 C5:3 C5:2' r:2 | B4:2'> r:2 C5:2'> r:2", 0.85),
        ("tenor", "intro", 0, "E4 E4 G4 C5:5 | r D4 D4 G4 B4:2 B4:2 | C5 G4:3 Gb4:2' r:2 | F4:2'> r:2 E4:2'> r:2", 0.6),
        ("clarinet", "intro", 0, "r:3 G5:5 | r B4 D5 F5 G5:2 B5:2 | G5 E5:3 Eb5:2' r:2 | D5:2'> r:2 Bb4:2'> r:2", 0.6),
        ("trombone", "intro", 0, "C3:2 E3:2 G3:4/ | G3:4 F3:2 D3:2 | C3:4 Ab3:2' r:2 | G3:2'> r:2 G3:2'> r:2", 0.65),
        ("trumpet", "head", 0, AYG_TUNE, 0.8),
        ("clarinet", "head", 0, "r:4 A4 C5 F5:2 | Ab5:3 F5 D5:2 r:2 | r:4 G4 B4 E5:2 | G5:3 E5 C#5:2 r:2 | r:4 F#5 A5 C6 A5 | G5 F5 D5 B4 G5:4 | E5:8 | r:2 E5 G5 Bb5 G5 E5:2", 0.45),
        ("trombone", "head", 0, "F3:4/ A3:4 | Ab3:8 | G3:4/ E3:4 | E3:4 G3:4 | F#3:4/ A3:4 | F3:4 B3:4 | C4:8 | Bb3:2 A3:2 G3:2 E3:2", 0.42),
        ("tenor", "head", 8, "C4:8 | D4:8 | C4:8 | C#4:8 | D4:4 E4:4 | F4:4 F4:4 | E4:4 E4:4 | E4:4 F#4:4 | E4:4 E4:4 | F4:4 F4:4 | E4:4 r:4 | r:8", 0.4),
        ("clarinet", "head", 18, "r:2 G5 A5 C6 A5 G5 E5 | C5:2 r:6", 0.6),
        ("tenor", "first_solos", 0, """r A3 C4 F4 A4:2 G4 F4 | Ab4:3 G4 F4 D4 C4 Ab3 | G3 C4 E4 G4 A4 G4 E4 C4 | C#4 E4 G4 Bb4 A4:2 G4 E4 | F#4:3/ A4 C5 A4 F#4 D4 |
         B3 D4 F4 A4 Ab4 G4 F4 D4 | E4 G4 (C5 D5 C5) A4 G4 E4 C4 | Bb3 C4 E4 G4 Bb4:2~ r:2""", 0.85),
        ("clarinet", "first_solos", 8, """C6:3/ A5 F5 A5 C6 A5 | Ab5 F5 D5 F5 Ab5:2 F5 D5 | E5 G5 C6 B5 G5 E5 C5 E5 | (C#5 E5 G5) Bb5 A5 G5 E5 C#5 A4 | D5 F5 A5 D6 C#6 A5 E5 G5 |
         F5 A5 D6:2 Ab5 F5 D5 C5 | E5 G5 C6 E6 D6 B5 G#5 E5 | C6 B5 A5 E5 F#5 A5 C6 A5""", 0.8),
        ("trombone", "first_solos", 16, "G3:2/ E4:3 D4 C4 A3 | F3 A3 C4 D4:2 B3 G3 F3 | E3:2 G3 C4 E4:2/ D4 C4 | Bb3 G3 E3 C3 Bb3:4^", 0.85),
        ("piano", "second_solos", 0, """F5 A5 C6 A5 F5 D5 C5 A4 | Ab4 C5 D5 F5 Ab5:2 F5 D5 | E5+C6:2 r E5+C6 r:2 (G5 A5 G5) | E5 G5 C#6 E6 C#6 Bb5 A5 G5 | F#5:2 A5 F#5 D5 C5 A4 F#4 |
         G4 B4 D5 F5 Ab5 G5 F5 D5 | C5:2 E5+C6:2 E5+C6 G5 E5 C5 | (C5 D5 Eb5) E5 G5 Bb5:2 r:2""", 0.85),
        ("guitar", "second_solos", 8, "r A4 C5 F5 E5 C5 A4 F4 | Ab4 C5 D5:2 C5 Ab4 F4 D4 | E4 G4 B4 D5 C5 G4 E4 C4 | C#4 E4 G4 A4 Bb4 A4 G4 E4", 0.85),
        ("bass", "second_solos", 12, "D3 F3 A3 F3 C#3 E3 A2 C#3 | D3:2 A2 D3 F3 D3 Ab2 F2 | G2 C3 E3 G3 E3 D3 B2 G#2 | A2:2 C3 E3 F#3 D3 C3 A2", 0.95),
        ("trumpet", "out", 0, AYG_TUNE.replace("r:8", "r:4 G4 A4 C5 D5"), 0.95),
        ("trumpet", "ending", 0, "E5:4/> C#5:4 | D5 F4 G4 B4 D5:2 E5:2 | C5:2'> r:2 A4:2'> r:2 | C5:6>~ r:2", 0.95),
        ("clarinet", "ending", 0, "G5 C6 E6:2 C#6 A5 G5 E5 | F#5 A5 C6 A5 B5 G5 F5 D5 | E5:2'> r:2 Eb5:2'> r:2 | G5:6>~ r:2", 0.7),
        ("tenor", "ending", 0, "C5:4 G4:4 | F#4:4 F4:4 | G4:2'> r:2 C4:2'> r:2 | E4:6>~ r:2", 0.65), ("trombone", "ending", 0, "C4:4/ A3:4 | D3:4/ G3:4 | C4:2'> r:2 F3:2'> r:2 | G3:6> r:2", 0.75),
    ],
    "song": [("head", AYG_TUNE, False, AYG_WORDS), ("out", AYG_TUNE, False, AYG_WORDS)],
}

# ---------------------------------------------------------------- Royal Garden Blues

RGB_B = "F6 | F6 | F6 | F7 | Bb7 | Bb7 | F6 | F6 G7 | C7 | C7 | F6 | F6"
RGB_C = "Bb6 | Bb6 | Bb6 | Bb7 | Eb7 | Ebm6 | Bb6 | G7 | C7 | F7 | Bb6 | F7"
RGB_TUNE_B = """(C5> D5 C5) A4:1.5 F4:0.5 Eb4:2 r:2 | (C5> D5 C5) A4:1.5 F4:0.5 Eb4:2 r:2 | (C5> D5 C5) A4:1.5 F4:0.5 Eb4:2 r:2 | r:8 | r:2 G4:1.5 F4:0.5 G4:2 r:2 | r C#4 D4 F4 Ab4 G4:3 | F4:8 |
 _ G4 G#4 A4 E5/ D5:3 | C5:8 | _ D#4 E4 Bb4:3 A4:2 | F4:8 | _:6 r:2"""
CALL = "Bb4:2> r:2 Bb4 C5 C#5 D5 | Bb4 Bb4:2 Bb4:3 r:2 | "
RGB_TUNE_C = CALL * 3 + "Bb4:2> r:2 Bb4 C5 C#5 D5 | G4 G4:2 G4:3 r:2 | G4:2> r:2 Bb4 C5 C#5 D5 | F4 F4:2 F4:3 r:2 | Bb4:2> r:2 Bb4:2> r:2 | Bb4:2'> Bb4:2'> Bb4:2'> r:2"
RGB_HIGH = ("D5:2> r:2 Bb4 C5 C#5 D5 | F5 F5:2 D5:3 r:2 | " * 2 + "Eb5:2> r:2 Bb4 C5 C#5 D5 | Eb5 Eb5:2 C5:3 r:2 | F5:2> r:2 Bb4 C5 C#5 D5 | F5 F5:2 D5:3 r:2 | "
            "E5:2> r:2 Bb4 C5 C#5 D5 | Eb5 Eb5:2 C5:3 r:2 | D5:2> r:2 F5:2> r:2 | Bb5:6~> r:2")
TUTTI = "F4:2 F4:2 G4 A4:3 | F4:2 F4:2 G4 A4:3 | F4:2 F4:2 G4 A4:3 | "

ROYAL = {
    "id": "royal_garden_blues", "title": "Royal Garden Blues", "composer": "Clarence Williams and Spencer Williams", "year": 1919, "tempo": 212, "key": "Bb", "swing": 0.6,
    "sections": [
        ("intro", "Intro", "F6 | F6 | F7 | C7", {"feel": "stop", "lead": "trumpet"}),
        ("breaks", "The breaks", RGB_B, {"feel": "breaks", "solo": "trumpet"}),
        ("interlude", "Everybody", "F7 | F7 | F7 | F7", {"feel": "stop", "lead": "trumpet"}),
        ("riff", "The riff", RGB_C, {"feel": "two", "lead": "trumpet"}),
        ("tenor", "Tenor solo", RGB_C, {"solos": [("tenor", 0, 12)], "back": "none"}),
        ("clarinet", "Clarinet solo", RGB_C, {"solos": [("clarinet", 0, 12)], "back": "pad"}),
        ("trombone", "Trombone solo", RGB_C, {"solos": [("trombone", 0, 12)], "back": "riff"}),
        ("piano", "Piano solo", RGB_C, {"solos": [("piano", 0, 12)], "back": "none"}),
        ("fours", "Fours", RGB_C, {"solos": [("guitar", 0, 4), ("bass", 4, 8), ("drums", 8, 12)], "back": "none"}),
        ("riff_out", "The riff", RGB_C, {"feel": "shout", "lead": "trumpet"}),
        ("riff_last", "Everybody", RGB_C.replace("Bb6 | F7", "Bb6 | Bb6"), {"feel": "shout", "lead": "trumpet"}),
        ("ending", "Ending", "Bb6 F7 | Bb6", {"feel": "end"}),
    ],
    "lines": [
        ("trumpet", "intro", 0, TUTTI + "G4:2'> r:6", 0.85), ("tenor", "intro", 0, TUTTI + "E4:2'> r:6", 0.6, False, -12), ("clarinet", "intro", 0, TUTTI + "Bb4:2'> r:6", 0.6, False, 12), ("trombone", "intro", 0, TUTTI + "C4:2'> r:2 C4 B3 Bb3 A3", 0.7, False, -12),
        ("trumpet", "breaks", 0, RGB_TUNE_B, 0.85),
        ("trombone", "breaks", 3, "C3:2> F3:1 G3:2 A3:1 C4:2 | D4:2 r:2 D4:2/ r:2 | r:4 Db4:4 | C4:2 r:2 A3:2 C4:2 | F4:4/ D4:4 | E4:4 C4:4 | G3:4 E3:4 | F3:2 r:2 C4:2/ A3:2 | F3:3^ r:5", 0.55),
        ("clarinet", "breaks", 6, "r:2 C5 F5 A5:2 G5 F5 | C6:4 B5:4 | r:2 G5 Bb5 E6:2 D6 C6 | Bb5 G5 E5 G5 Bb5:2 G5:2 | A5 F5 C5 A4 F5:4 | r:2 C5 F5 A5:2 r:2", 0.5),
        ("tenor", "breaks", 4, "D4:2 r:2 F4:2 r:2 | F4:4 Bb3:4 | A3:8 | A3:4 B3:4 | Bb3:8 | Bb3:4 C4:4 | A3:8 | _:6 r:2", 0.42),
        ("trumpet", "interlude", 0, TUTTI + "F4:2'> r:2 A5>:2' r:2", 0.9), ("tenor", "interlude", 0, "Eb4:2 Eb4:2 Eb4 Eb4:3 | D4:2 D4:2 D4 D4:3 | Db4:2 Db4:2 Db4 Db4:3 | C4:2'> r:2 Eb4>:2' r:2", 0.65),
        ("clarinet", "interlude", 0, "A5:2 A5:2 C6 Eb6:3 | Bb5:2 Bb5:2 D6 F6:3 | A5:2 A5:2 Db6 F6:3 | A5:2'> r:2 C6>:2' r:2", 0.6), ("trombone", "interlude", 0, "F3:2 F3:2 F3 F3:3/ | F3:2 F3:2 F3 F3:3/ | F3:2 F3:2 F3 F3:3/ | F3:2'> r:2 F3>:2' r:2", 0.7),
        ("trumpet", "riff", 0, RGB_TUNE_C, 0.8),
        ("trombone", "riff", 0, """r:2 F3:4/ r:2 | r:6 F3:2/ | Bb3:4 r:4 | r:8 | r:2 G3:4/ r:2 | r:8 | r:2 F3:4/ r:2 | r:6 B3:2/ | r:2 C4:4 r:2 | r:8 | r:2 D4:2 r:2 D4:2 | Bb3:2 r:4 r:2""", 0.55),
        ("clarinet", "riff", 0, "r:8 | r:8 | r:8 | r:6 (F5 G5 Ab5) | Bb5:4 r:4 | r:5 Gb5 Eb5 C5 | D5:4 r:4 | r:8 | E5:4 r:4 | r:5 A5 C6 Eb6 | D6:2 r:2 D6:2 r:2 | Bb5:2 r:6", 0.55),
        ("tenor", "riff", 0, "r:8 | r:6 (Bb3 D4 F4) | r:8 | r:8 | r:8 | r:8 | r:8 | F4:4 r:4 | r:8 | Eb4:4 r:4 | F4:2 r:2 F4:2 r:2 | D4:2 D4:2 D4:2 r:2", 0.5),
        ("tenor", "tenor", 0, """D4:2 F4 G4 Bb4:3/ G4 | F4 D4 Bb3 D4 F4:4 | r G4 Bb4 B4 C5 Bb4 G4 F4 | Ab4 F4 D4 Bb3 Ab3:3 r | G3 Bb3 Eb4 G4 Bb4:2 G4 Eb4 | Gb4 Eb4 C4 Bb3 Gb4:3 F4 |
         D4 F4 Bb4 D5 C5 Bb4 G4 F4 | B3 D4 F4 Ab4 G4:2 F4 D4 | E4:3 G4 Bb4 G4 E4 C4 | A3 C4 Eb4 G4 F4 Eb4 C4 A3 | Bb3 D4 F4 G4 Bb4:3~ G4 | Bb4:3^ r:5""", 0.85),
        ("clarinet", "clarinet", 0, """F5 Bb5 D6:4 C6 Bb5 | D6 Bb5 F5 D5 F5 Bb5 D6 F6 | G6:2~ F6 D6 Bb5 G5 F5 D5 | Ab5 F5 D5 Bb4 D5 F5 Ab5 C6 | Bb5 G5 Eb5 G5 Bb5:2 Db6:2 | C6 Gb5 Eb5 Gb5 C6 Bb5 Gb5 Eb5 |
         (D5 F5 Bb5) D6 Bb5 F5 D5 F5 Bb5 | Ab5 G5 F5 D5 B4 D5 F5 G5 | E5 G5 Bb5 C6:3 Bb5 G5 | A5 C6 Eb6 C6 A5 F5 Eb5 C5 | D5 F5 Bb5 D6 F6:3 D6 | Bb5:2 r:6""", 0.8),
        ("trombone", "trombone", 0, """Bb3:2/ Bb3 D4 F4:3 D4 | Bb3 G3 F3:6 | r:2 Bb3/ D4 F4:2 G4 F4 | Ab4:4/ F4 D4 Bb3:2 | G4:3 Eb4 Bb3 G3 Eb3:2 | Gb3 Bb3 Eb4 Gb4:3 Eb4:2 | F4:2 D4 Bb3 F3 Bb3 D4:2 |
         G3 B3 D4 F4:3 D4:2 | E4 C4 G3 E3 C3:2 E3 G3 | A3 C4 Eb4:2 D4 C4 A3 F3 | Bb3 D4 F4:2 Bb4:4~ | _:2 F4 D4 Bb3:2^ r:2""", 0.85),
        ("piano", "piano", 0, """D5+Bb5:2 r D5+Bb5 C#5 D5 F5 G5 | Bb5 G5 F5 D5 Bb4:2 r:2 | D5+Bb5:2 r D5+Bb5 C#5 D5 F5 G5 | Ab5 F5 D5 B4 Bb4:2 r:2 | (G5 Bb5 G5) Eb5 C5 Bb4 G4 Bb4 C5 | Eb5 Gb5 A5 C6 Bb5 Gb5 Eb5 C5 |
         D5 F5 Bb5 D6 F6:2 D6 Bb5 | G5 F5 D5 B4 Ab4 G4 B4 D5 | (E5 F5 E5) C5 Bb4 G4 Bb4 C5 E5 | F5 A5 C6 Eb6 D6 C6 A5 F5 | Bb5+D6:2 F5 G5 (Bb5 C6 Bb5) G5 F5 | D5+Bb5:2 r:6""", 0.85),
        ("guitar", "fours", 0, "F4 G4 Bb4 C#5 D5 Bb4 G4 F4 | D4 F4 Bb4:2 D5:2 Bb4 G4 | (F4 G4 F4) D4 Bb3 D4 F4 G4 Bb4 | Ab4 F4 D4 B3 Bb3:2 r:2", 0.85),
        ("bass", "fours", 4, "Eb3 G3 Bb3 G3 Eb3 D3 C3 Bb2 | Gb2 Bb2 Eb3 Gb3 F3 Eb3 C3 A2 | Bb2:2 D3 F3 G3 F3 D3 Bb2 | G2 B2 D3 F3 D3:2 G2:2", 0.95),
        ("trumpet", "riff_out", 0, RGB_TUNE_C.replace("Bb4:2'> Bb4:2'> Bb4:2'> r:2", "Bb4:2> F4:2 A4:2 C5:2"), 0.92), ("trumpet", "riff_last", 0, RGB_HIGH, 1.0),
        ("trumpet", "ending", 0, "D5:2'> r Bb4 r:2 C5:2> | D5:6>~ r:2", 1.0), ("clarinet", "ending", 0, "F5:2'> r D5 r:2 A5:2> | Bb5:6>~ r:2", 0.75),
        ("tenor", "ending", 0, "Bb4:2'> r F4 r:2 Eb4:2> | F4:6>~ r:2", 0.7), ("trombone", "ending", 0, "Bb3:2'> r Bb3 r:2 F3:2> | Bb3:6>~ r:2", 0.8),
    ],
    "song": [("breaks", RGB_TUNE_B, False, "What's that fa- mil- iar strain | That true blue note re- frain | It's driv- in' me in- sane | Can't keep still though it's a- gainst my will | I'm on my P's and Q's | I just can't re- fuse"),
             ("riff", RGB_TUNE_C, False, """Hon don't you hear that trom- bone moan | Just lis- ten to that sax- o- phone | Gee hear that clar- i- net and flute | Cor- net a jazz- in' with a mute |
              Makes me just throw my- self a- way | When I hear 'em play""")],
}

# ---------------------------------------------------------------- When the Saints Go Marching In

SAINTS_FORM = "Bb6 | Bb6 | Bb6 | Bb6 | Bb6 | G7 | F7 | F7 | Bb6 | Bb7 | Eb6 | Ebm6 | Bb6 | F7 | Bb6 | Bb6 F7"
SAINTS_TUNE = """r:2 Bb4:2 D5:2 Eb5:2 | F5:8 | _:2 Bb4:2 D5:2 Eb5:2 | F5:8 | _:2 Bb4:2 D5:2 Eb5:2 | F5:4 D5:4 | Bb4:4 D5:4 | C5:8 | _:2 D5:2 D5:2 C5:2 | Bb4:6 Bb4:2 | D5:4 F5:2 F5:2 | F5:2 Eb5:6 | _:4 D5:2 Eb5:2 | F5:4 D5:4 | Bb4:4 C5:4 | Bb4:8 | """
SAINTS_WORDS = "Oh when the saints go march- ing in | Oh when the saints go march- ing in | Oh Lord I want to be in that num- ber | When the saints go march- ing in"

SAINTS = {
    "id": "saints", "title": "When the Saints Go Marching In", "composer": "Traditional", "year": 0, "tempo": 194, "key": "Bb", "swing": 0.605,
    "sections": [
        ("intro", "Street beat", "Bb6 | Bb6 | Bb6 | Bb6", {"feel": "street", "solo": "drums"}),
        ("head", "The song", SAINTS_FORM, {"feel": "two", "solo": "trumpet"}),
        ("clarinet", "Clarinet solo", SAINTS_FORM, {"solos": [("clarinet", 0, 16)], "back": "none"}),
        ("horns", "Solos", SAINTS_FORM, {"solos": [("trombone", 0, 8), ("tenor", 8, 16)], "back": "riff"}),
        ("rhythm", "Solos", SAINTS_FORM, {"solos": [("piano", 0, 8), ("guitar", 8, 12), ("bass", 12, 16)], "back": "none"}),
        ("out", "Everybody", SAINTS_FORM, {"feel": "shout", "lead": "trumpet"}),
        ("last", "Everybody", SAINTS_FORM.replace("Bb6 F7", "Bb6"), {"feel": "shout", "lead": "trumpet"}),
        ("ending", "Ending", "Bb6 G7 | C7 F7 | Bb6 | Bb6", {"feel": "end", "hits": True}),
    ],
    "lines": [
        ("trumpet", "head", 0, SAINTS_TUNE + "_:2 r:6", 0.85, True),
        ("clarinet", "head", 0, """D5 F5 Bb5 D6 C6 Bb5 F5:2 | r:8 | F5 Bb5 D6 F6 D6 Bb5 G5:2 | r:8 | D6 Bb5 F5 D5 F5 Bb5 D6:2 | B5 G5 F5 D5 G5 F5 D5:2 | Eb5 F5 A5 C6 Eb6 C6 A5 F5 | Eb5:2 r:6 |
         D5 F5 Bb5 F5 D6 Bb5 F5 D5 | Ab5 F5 D5 F5 Ab5:4 | G5 Bb5 Eb6 Bb5 G5 Bb5 G5 Eb5 | Gb5:4 r:4 | F5 Bb5 D6 Bb5 F5 D5 F5 Bb5 | A5 F5 Eb5 C5 A4 C5 Eb5 F5 | D5 F5 Bb5:4 r:2 | r:8""", 0.5),
        ("trombone", "head", 0, """Bb3:4 F3:4/ | Bb3:2 r:6 | D4:4/ Bb3:4 | F3:2 A3:2 Bb3:2 r:2 | D4:4 Bb3:4 | B3:4/ G3:4 | A3:4/ C4:4 | F4:4/ Eb4:4 | D4:4 Bb3:4 | Ab3:4/ F3:4 | G3:4/ Bb3:4 | Gb3:4/ Eb3:4 | F3:4 Bb3:4 | A3:4/ F3:4 |
         Bb3:2 D4:2 F4:2/ D4:2 | Bb3:4^ r:4""", 0.5),
        ("tenor", "head", 0, "F4:8 | F4:4 r:4 | F4:8 | G4:4 r:4 | Bb4:4 F4:4 | F4:4 F4:4 | Eb4:8 | Eb4:2 r:6 | F4:8 | F4:8 | G4:8 | Gb4:4 r:4 | F4:8 | Eb4:8 | D4:8 | _:2 r:6", 0.38),
        ("clarinet", "clarinet", 0, """D5 F5 Bb5 D6 C6 Bb5 G5 F5 | D5 F5 G5 Bb5:3 r:2 | F5 G5 Bb5 C6 D6 C6 Bb5 G5 | F5:3 D5 Bb4:2 r:2 | (F5 Bb5 D6) F6:2 D6 Bb5 G5 F5 | B4 D5 F5 Ab5 G5 F5 D5 B4 | C5 Eb5 G5 Bb5 A5 F5 Eb5 C5 | A4 C5 Eb5 F5:3 r:2 |
         D5:2 F5 Bb5 D6:2 Bb5 F5 | Ab5 F5 D5 F5 Ab5 C6 Ab5 F5 | G5 Bb5 Eb6:4 D6 C6 | Bb5 Gb5 Eb5 Gb5 Bb5 C6 Bb5 Gb5 | F5 Bb5 D6 F6 D6 Bb5 F5 D5 | Eb5 F5 A5 C6 Eb6 C6 A5 F5 | Bb5:2 D6:2 F6:4~ | _:2 D6 Bb5 r:4""", 0.8),
        ("trombone", "horns", 0, "F3:2/ Bb3:2 D4:3 Bb3 | G3 F3 D3:2 r:4 | Bb3:2/ D4:2 F4:3 G4 | F4 D4 Bb3:2 r:4 | F4:4/ D4:2 Bb3:2 | B3 D4 F4:2 D4:2 G3:2 | A3:2 C4 Eb4 F4:3 Eb4 | C4:2 A3 F3 F4:2^ r:2", 0.85),
        ("tenor", "horns", 8, "Bb3 D4 F4 G4 Bb4 G4 F4 D4 | Ab3 Bb3 D4 F4 Ab4:3 F4 | G4 Bb4 D5 C5 Bb4 G4 Eb4 Bb3 | Gb3 Bb3 Eb4 Gb4 Bb4:2 Gb4:2 | F4 D4 Bb3 D4 F4 Bb4 D5:2 | C5 A4 F4 Eb4 C4 Eb4 F4 A4 | Bb4:3~ G4 F4 D4 Bb3:2 | r:2 F4 D4 Bb3:2 r:2", 0.85),
        ("piano", "rhythm", 0, """Bb4+D5:2 F5:2 D5+Bb5:2 G5:2 | F5 D5 Bb4 D5 F5:2 r:2 | (Bb5 C6 Bb5) G5 F5 D5 F5 Bb5:2 | D6 Bb5 G5 F5 D5:2 r:2 | F5 G5 Bb5 D6 F6 D6 Bb5 G5 | F5 D5 B4 D5 G5 F5 D5 B4 | C5+Eb5 F5 A5 C6 Eb6:2 C6 A5 | F5 Eb5 C5 A4 F4:2 r:2""", 0.85),
        ("guitar", "rhythm", 8, "r F4 Bb4 D5 F5 D5 Bb4 F4 | Ab4 Bb4 D5 F5 Ab5:2 F5 D5 | Eb5 D5 Bb4 G4 Eb4 G4 Bb4 D5 | Gb5:2 Eb5 Bb4 Gb4 Eb4 r:2", 0.85),
        ("bass", "rhythm", 12, "Bb2 D3 F3 G3 F3 D3 Bb2 F2 | A2 C3 Eb3 F3 Eb3 C3 A2 F2 | Bb2:2 F3:2 D3 F3 G3 F3 | Bb2:2 r:6", 0.95),
        ("trumpet", "out", 0, SAINTS_TUNE + "_:2 Bb4:2 D5:2 Eb5:2", 0.92, True),
        ("trumpet", "last", 0, """F5:3> G5 F5:4 | _:2 Bb4:2 D5:2 Eb5:2 | F5:2> Bb5:2~ G5 F5:3 | _:2 Bb4:2 D5:2 Eb5:2 | F5:2> F5:2 D5:4 | Bb4:2 Bb4:2 D5:4 | C5:3 D5 C5:4~ | _:2 D5:2 D5:2 C5:2 | Bb4:6 Bb4:2 | D5:4 F5:2 F5:2 | G5:3/> F5 Eb5:4 | _:4 D5:2 Eb5:2 |
         F5:4> D5:4 | Bb4:4 C5:4 | Bb4:8 | _:2 r:2 D5:2 Eb5:2""", 1.0),
        ("trumpet", "ending", 0, "F5:4> D5:4 | Bb4:4 C5:4 | Bb4:2'> r:2 F5:2'> r:2 | Bb5:6>~ r:2", 1.0), ("clarinet", "ending", 0, "D6 Bb5 F5 D5 G5 F5 D5 B4 | E5 G5 Bb5 C6 A5 C6 Eb6 C6 | D6:2'> r:2 D6:2'> r:2 | F6:6>~ r:2", 0.72),
        ("tenor", "ending", 0, "Bb4:4 F4:4 | E4:4 Eb4:4 | D4:2'> r:2 Bb4:2'> r:2 | D4:6>~ r:2", 0.68), ("trombone", "ending", 0, "Bb3:4/ B3:4/ | C4:4/ F3:4 | Bb3:2'> r:2 F4:2'> r:2 | Bb3:6>~ r:2", 0.8),
    ],
    "song": [("head", SAINTS_TUNE + "_:2 r:6", True, SAINTS_WORDS), ("out", SAINTS_TUNE + "_:2 r:6", True, SAINTS_WORDS)],
}

# ---------------------------------------------------------------- The Lull

LULL_A = "Ebmaj7 | Fm7 Bb7 | Gm7 | C7b9 | Fm7 | Abm6 | Eb6 C7b9 | Fm7 Bb7"
LULL_B = "Abmaj7 | C#9 | Gm7 | C7b9 | F9 | F9 | Fm7 | Bb7b9"
LULL_TUNE_A = "G4:3 Bb4 D5:4 | C5:3 Bb4 Ab4:2 F4:2 | Bb4:3 D5 F5:4 | E5:3/ D5 Db5:2 Bb4:2 | C5:3 Ab4 F4:4 | B4:3 Ab4 F4:4 | G4:3 Bb4 E4:4 | F4:3 G4 F4:2"
LULL_LAST = "G4:3 Bb4 D5:4 | C5:3 Bb4 Ab4:2 F4:2 | Bb4:3 D5 F5:4 | E5:3/ D5 Db5:2 Bb4:2 | C5:3 Ab4 F4:4 | B4:3 Ab4 F4:4 | G4:2 C5:2 Bb4:2 F4:2 | Eb4:6 r:2"
LULL_TUNE_B = "Eb5:3/ C5 G5:4 | F5:3 Eb5 B4:4 | D5:3 Bb4 F5:4 | E5:2 Db5:2 Bb4:4 | A4:3 C5 G5:4 | F5:3 D5 C5:2 A4:2 | Ab4:3 C5 Eb5:4 | D5:4 B4:2 Bb4:2"

LULL = {
    "id": "the_lull", "title": "The Lull", "composer": "Cornelius Vane", "year": 1928, "tempo": 84, "key": "Eb", "swing": 0.66, "ours": True, "brushes": True,
    "sections": [
        ("intro", "Intro", "Ebmaj7 Cm7 | Fm7 Bb7 | Ebmaj7 C7b9 | Fm7 Bb7", {"solo": "piano", "feel": "ballad"}),
        ("first", "The song", LULL_A, {"solo": "tenor", "feel": "ballad"}),
        ("second", "The song", LULL_A, {"solos": [("clarinet", 0, 4), ("trombone", 4, 8)], "feel": "ballad", "back": "none"}),
        ("bridge", "The bridge", LULL_B, {"solo": "trumpet", "feel": "ballad", "back": "pad"}),
        ("third", "Solos", LULL_A, {"solos": [("guitar", 0, 4), ("bass", 4, 6), ("drums", 6, 8)], "feel": "ballad", "back": "none"}),
        ("last", "The song", LULL_A.replace("Eb6 C7b9 | Fm7 Bb7", "Eb6 Bb7 | Eb6"), {"lead": "tenor", "feel": "ballad", "back": "pad"}),
        ("ending", "Ending", "Ab6 Abm6 | Eb6 | Eb6", {"feel": "end", "slow": True}),
    ],
    "lines": [
        ("piano", "intro", 0, "r:2 (G5 Bb5 D6) C6:2 Bb5:2 | Ab5 C6 Eb6 C6 Ab5:2 F5 D5 | G5:3 Bb5 E5:2 Bb5:2 | Ab5:2 G5 F5 D5:2 Bb4:2", 0.7),
        ("tenor", "first", 0, LULL_TUNE_A + " r:2", 0.75, False, -12),
        ("clarinet", "second", 0, "G4:2 (Ab4 A4 Bb4) D5:4 | C5 D5 C5 Bb4 Ab4 G4 F4:2 | Bb4:2 (C5 C#5 D5) F5:4 | E5:2/ D5 Db5 Bb4 G4 E4:2", 0.72),
        ("trombone", "second", 4, "C4:3/ Ab3 F3:4 | B3:3/ Ab3 F3:2 Eb4:2~ | G3:2 Bb3:2 C4 Bb3 E3:2 | F3:3 G3 Ab3:2 Bb3:2", 0.72),
        ("trumpet", "bridge", 0, LULL_TUNE_B, 0.72),
        ("guitar", "third", 0, "r G4 Bb4 D5 F5:2 Eb5 D5 | C5:2 Ab4 F4 D4 F4 Ab4 C5 | (Bb4 D5 F5) A5:2 G5 F5 D5 Bb4 | E5 Db5 Bb4 G4 E4:2 r:2", 0.75),
        ("bass", "third", 4, "F2:2 C3 Eb3 Ab3:2 G3 F3 | Ab2 B2 Eb3 F3 Ab3:2 F3 Eb3", 0.9),
        ("tenor", "last", 0, LULL_LAST, 0.82, False, -12),
        ("clarinet", "last", 1, "r:4 Eb5:2 D5:2 | D5:4 r:4 | r:4 E5:2 G5:2 | Ab5:4 r:4 | r:4 B4 Eb5 Ab5:2 | G5:4 F5:2 D5:2 | Bb4:4 r:4", 0.4),
        ("tenor", "ending", 0, "r:2 C4:2 Eb4:2 F4:2 | G4:8~ | r:8", 0.7), ("clarinet", "ending", 0, "Eb5:4 B4:4 | D5:8 | r:8", 0.4), ("trumpet", "ending", 0, "Ab4:4 Ab4:4 | F4:8 | r:8", 0.36), ("trombone", "ending", 0, "C4:4 B3:4 | C4:8 | r:8", 0.4),
    ],
    "song": [("first", LULL_TUNE_A + " r:2", False, "Hear the lull when the band rests | hear the rain drum- ming its best | Ten min- utes that was all | we were told long a- go"),
             ("bridge", LULL_TUNE_B, False, "No one left yet the chairs | still are warm and the stairs | keep a step I al- most know | So I hum soft and low"),
             ("last", LULL_LAST, False, "Hear the lull at the song's end | take my hand stay a- while friend | Let it ring let it fade | that was all they played")],
}

# ---------------------------------------------------------------- Blues for Nobody in Particular

NOBODY_FORM = "F7 | Bb7 | F7 | F7 | Bb7 | Bdim | F7 | D7 | Gm7 | C7 | F7 | C7"
NOBODY_TUNE = """r:2 C5 D5 F5:2> D5 C5 | Ab4:2 F4 r:5 | r:2 C5 D5 F5:2> D5 C5 | Ab4 A4 C5 F4:3 r:2 | r:2 C5 D5 F5:2> D5 C5 | Ab4:2 F4 r:5 | r:2 C5 D5 F5:2> D5 C5 | Ab4 A4 C5 F4:3 r:2 |
 G4 Bb4 D5 F5 E5:2> D5 Bb4 | C5 C#5 C5 Bb4 G4:2 E4:2 | F4:2 r F5:2> r:3 | r:8"""
NOBODY_RIFF = "F4>' r C4 F4 G#4 A4:2 r | r:8 | " * 5 + "F4>' r C4 F4 G#4 A4:2 r | r:8"

NOBODY = {
    "id": "nobody_blues", "title": "Blues for Nobody in Particular", "composer": "Cornelius Vane", "year": 1946, "tempo": 230, "key": "F", "swing": 0.585, "ours": True,
    "sections": [
        ("intro", "Intro", "F7 | F7 | F7 | C7", {"feel": "street", "solo": "drums"}),
        ("head", "The tune", NOBODY_FORM, {"feel": "head", "lead": "trumpet"}),
        ("trumpet", "Trumpet solo", NOBODY_FORM, {"solos": [("trumpet", 0, 12)], "back": "none"}),
        ("tenor", "Tenor solo", NOBODY_FORM, {"solos": [("tenor", 0, 12)], "back": "none"}),
        ("clarinet", "Clarinet solo", NOBODY_FORM, {"solos": [("clarinet", 0, 12)], "back": "pad"}),
        ("trombone", "Trombone solo", NOBODY_FORM, {"solos": [("trombone", 0, 12)], "back": "riff"}),
        ("guitar", "Guitar solo", NOBODY_FORM, {"solos": [("guitar", 0, 12)], "back": "none"}),
        ("piano", "Piano solo", NOBODY_FORM, {"solos": [("piano", 0, 12)], "back": "riff"}),
        ("bass", "Bass and drums", NOBODY_FORM, {"solos": [("bass", 0, 8), ("drums", 8, 12)], "back": "none"}),
        ("riff", "The riff", NOBODY_FORM, {"feel": "shout_low", "lead": "trumpet"}),
        ("out", "The tune", NOBODY_FORM.replace("F7 | C7", "F7 | F7"), {"feel": "shout", "lead": "trumpet"}),
        ("ending", "Ending", "F7 Gb7 | F7", {"feel": "end"}),
    ],
    "lines": [
        ("trumpet", "head", 0, NOBODY_TUNE, 0.85), ("tenor", "head", 0, NOBODY_TUNE, 0.72, False, -12), ("clarinet", "head", 8, "G5:2 r:2 Bb5:2 r:2 | G5 Ab5 G5 E5 C5:2 Bb4:2 | A4:2 r A5:2> r:3 | r:8", 0.55),
        ("clarinet", "head", 1, "r:4 Ab5:2 F5 r | r:8 | r:8 | r:8 | r:4 Ab5:2 F5 r | r:8 | r:8", 0.55), ("trombone", "head", 0, "F3:2 r:6 | r:4 Bb3:2/ Ab3 r | F3:2 r:6 | r:8 | Bb3:2 r:6 | r:4 B3:2/ Ab3 r | A3:2 r:6 | r:4 F#3:2/ D3:2 | G3:8 | E3:4 C3:4 | F3:2 r F3:2> r:3 | r:8", 0.6),
        ("trumpet", "trumpet", 0, """r:2 F5:2/ Ab5 F5 Eb5 C5 | D5:3 F5:3^ r:2 | r C5 Eb5 F5 (Ab5 A5 C6) A5 F5 | Eb5 C5 A4 F4 Eb5:2 r:2 | D5:2 F5 D5 Bb4 D5 F5:2 | Ab5:2 F5 D5 B4:2 r:2 | C5 F5 A5:2 G5 F5 D5 C5 | F#5 A5 C6 A5 F#5 D5 C5 A4 |
         Bb4 D5 F5 A5 G5:2 F5 D5 | E5 G5 Bb5 G5 E5 C5 Db5 E5 | F5:2 A5:2 C6:4~ | _:2 Ab5 F5 C5:2^ r:2""", 0.88),
        ("tenor", "tenor", 0, """F4:2/ C4 Eb4 F4 Ab4:2 F4 | D4 F4 Bb4:2 Ab4 F4 D4 Bb3 | C4:2 r F4 A4 C5 D5 C5 | Eb5:3/ C5 A4 F4 Eb4:2 | D4 F4 Ab4 C5 Bb4 Ab4 F4 D4 | B3 D4 F4 Ab4:3 r:2 | A3 C4 F4 A4 C5 A4 G4 F4 | F#4 A4 C5 Eb5 D5 C5 A4 F#4 |
         G4 Bb4 D5:3 C5 Bb4 G4 | E4 G4 Bb4 Db5 C5 Bb4 G4 E4 | F4 A4 C5 D5 F4:2 Ab4:2 | F4:3~ r:5""", 0.88),
        ("clarinet", "clarinet", 0, """C6:2 A5 F5 C6:2 A5 F5 | D6 Bb5 F5 D5 Ab5 F5 D5 Bb4 | (C5 F5 A5) C6 F6:3 Eb6 C6 | A5 C6 Eb6 C6 A5 F5 Eb5 C5 | D6:4~ Bb5 Ab5 F5:2 | D6 B5 Ab5 F5 D5 F5 Ab5 B5 | C6:3 A5 F5 C5 A4 C5 | D5 F#5 A5 C6 Eb6 D6 C6 A5 |
         Bb5 G5 D5 G5 Bb5 D6 F6 D6 | E6:3 C6 Bb5 G5 E5 C5 | F5 A5 C6 F6:3 D6 C6 | A5 F5 r:6""", 0.82),
        ("trombone", "trombone", 0, """F3/ Ab3 A3 C4:3 r:2 | D4:2 Bb3 Ab3 F3:2 r:2 | r:2 C4 Eb4 F4:3/ Eb4 | C4 A3 F3:4 r:2 | Bb3 D4 F4:3 D4 Bb3 Ab3 | B3:2 D4 F4 Ab4:3^ r | F4 C4 A3 C4 F4:4 | F#3 A3 C4 D4:3 C4 A3 | G3 Bb3 D4 F4 D4 Bb3 G3:2 | C4:2 Bb3 G3 E3 G3 Bb3 C4 |
         A3 C4 F4:4~ Eb4:2 | C4:2 F3:2 r:4""", 0.88),
        ("guitar", "guitar", 0, """r C4 F4 G#4 A4 C5 D5 C5 | Bb4 D5 F5 D5 Ab4 F4 D4 F4 | A4 C5 (D5 Eb5 D5) C5 A4 F4 G4 | Eb4 G4 A4 C5 Eb5:2 C5 A4 | Bb4 Ab4 F4 D4 Bb3 D4 F4 Ab4 | B4 Ab4 F4 D4 B4:2 D5:2 | C5 F5 E5 Eb5 D5 C5 A4 F4 | F#4 A4 C5 D5 Eb5 C5 A4 F#4 |
         G4 Bb4 D5 F5 A5 G5 F5 D5 | E5 Db5 Bb4 G4 E4 G4 Bb4 C5 | A4:2 F4 C5:2 F4 A4 C5 | F5:2 r:6""", 0.88),
        ("piano", "piano", 0, """F5+A5:2 r Eb5+Ab5:2 r F5+A5:2 | D5 F5 Ab5 F5 D5 Bb4 Ab4 F4 | (A4 C5 F5) A5 F5 (A4 C5 F5) A5 F5 | Eb5 C5 A4 G4 F4 A4 C5 Eb5 | D5+F5+Bb5:2 r D5+F5+Ab5:3 r:2 | D5 F5 Ab5 B5 D6 B5 Ab5 F5 | C6 A5 F5 C5 D5 F5 A5 C6 | F#5 D5 C5 A4 F#4 A4 C5 Eb5 |
         D5 G5 Bb5 D6 F6 D6 Bb5 G5 | E5 G5 Bb5 Db6 C6 Bb5 G5 E5 | F5+A5:2 r F5+Ab5 F5+A5:2 C5 D5 | F5:2 r:6""", 0.88),
        ("bass", "bass", 0, """F2 A2 C3 D3 Eb3 D3 C3 A2 | Bb2 D3 F3 Ab3 F3:2 D3 Bb2 | (A2 C3 F3) A3 F3 C3 A2 C3 F3 | Eb3 C3 A2 F2 Eb3:2 F3:2 | Bb2:2 r Bb2 D3 F3 Ab3 F3 | B2 D3 F3 Ab3 F3 D3 B2 Ab2 | A2 C3 F3 G3 A3 F3 C3 A2 | F#2 A2 C3 D3 C3 A2 F#2 D2""", 0.95),
        ("trumpet", "riff", 0, NOBODY_RIFF, 0.85), ("tenor", "riff", 0, NOBODY_RIFF, 0.7, False, -12), ("trombone", "riff", 0, NOBODY_RIFF, 0.72, False, -12), ("clarinet", "riff", 0, NOBODY_RIFF, 0.6, False, 12),
        ("trumpet", "out", 0, NOBODY_TUNE, 0.98), ("tenor", "out", 0, NOBODY_TUNE, 0.8, False, -12),
        ("clarinet", "out", 0, "r:2 A5 C6 F6:2> C6 A5 | F6:2 D6 r:5 | r:2 A5 C6 F6:2> C6 A5 | F5 A5 C6 F5:3 r:2 | r:2 A5 C6 F6:2> D6 Bb5 | F6:2 D6 r:5 | r:2 A5 C6 F6:2> C6 A5 | F#5 A5 C6 F#5:3 r:2 | Bb5 D6 F6 D6 G5:2> Bb5 D6 | E6 F6 E6 C6 Bb5:2 G5:2 | A5:2 r A5:2> r:3 | r:8", 0.62),
        ("trombone", "out", 0, "F3:2 r:6 | r:4 Bb3:2/ Ab3 r | F3:2 r:6 | r:4 F4:2/ Eb4:2 | D4:2 r:6 | r:4 B3:2/ Ab3 r | A3:2 r:6 | r:4 F#3:2/ D3:2 | G3:8 | E3:4 C3:4 | F3:2 r F3:2> r:3 | r:4 C4:2/ Eb4:2", 0.72),
        ("trumpet", "ending", 0, "F5:2'> r F5' r:2 E5:2> | Eb5:6>~ r:2", 1.0), ("clarinet", "ending", 0, "A5:2'> r A5' r:2 Bb5:2> | A5:6>~ r:2", 0.72), ("tenor", "ending", 0, "Eb4:2'> r Eb4' r:2 Db4:2> | C4:6>~ r:2", 0.72), ("trombone", "ending", 0, "F3:2'> r F3' r:2 Gb3:2> | F3:6>~ r:2", 0.8),
    ],
    "song": [("head", NOBODY_TUNE, False, "No- bod- y's here but the moon | no- bod- y to play this lit- tle tune | No- bod- y's here but the light | no- bod- y to wish the room good night | This is a blues for no- bod- y in par- tic- u- lar at all")],
}

TUNES = [ST_LOUIS, AFTER, ROYAL, SAINTS, LULL, NOBODY]


def verses(tune):
    """What is sung: lines of [beat, beats, note, syllable], checked so that every note has one. "_" is a syllable that goes on."""
    out, starts, at = [], {}, 0
    for id, _, form, _ in tune["sections"]:
        starts[id] = at
        at += len(changes(form))
    for section, music, pickup, text in tune["song"]:
        notes = line(music, starts[section], pickup)
        count = len([w for w in text.split() if w != "|"])
        if len(notes) != count:
            raise ValueError(f"{tune['id']} {section}: {len(notes)} notes, {count} syllables")
        for words in text.split("|"):
            these, notes = notes[: len(words.split())], notes[len(words.split()):]
            out.append([[q[0], q[2], q[1], "" if w == "_" else w] for q, w in zip(these, words.split())])
    return out


if __name__ == "__main__":
    for tune in TUNES:
        bars = sum(len(changes(s[2])) for s in tune["sections"])
        print(tune["id"], bars, "bars", round(bars * 240 / tune["tempo"], 1), "s")
        lengths = {s[0]: len(changes(s[2])) for s in tune["sections"]}
        for part, section, bar, text, *rest in tune["lines"]:
            notes = line(text, bar, rest[1] if len(rest) > 1 else False)
            if notes and notes[-1][0] >= lengths[section] * 4:
                print("  too long:", part, section)
        try:
            verses(tune)
        except ValueError as error:
            print("  ", error)
