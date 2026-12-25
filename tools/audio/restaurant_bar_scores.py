#!/usr/bin/env python3
"""Reads the notes of the violin machine's rolls out of the OpenScore Lieder corpus (CC0).

  tools/audio/restaurant_bar_scores.py    Fetch them again into restaurant_bar_notes.json

All three works are in the public domain, and only the notes are used:
Satie, Je te veux (1903) and La diva de l'Empire (1904); Fauré, Après un rêve (1877).
"""
import json
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from fractions import Fraction as F
from pathlib import Path

FROM = "https://raw.githubusercontent.com/OpenScore/Lieder/main/scores/"
OUT = Path(__file__).resolve().parent / "restaurant_bar_notes.json"
LONG = {"whole": F(4), "half": F(2), "quarter": F(1), "eighth": F(1, 2), "16th": F(1, 4), "32nd": F(1, 8), "64th": F(1, 16)}
GRACE = {"acciaccatura", "appoggiatura", "grace4", "grace8", "grace16", "grace32", "grace8after", "grace16after"}
# id: [path, first bar, last bar], counted from 1 as they stand in the file.
PIECES = {
    "je_te_veux": ["Satie,_Erik/_/Je_te_veux/lc6986302.mscx", 1, 72],
    "diva": ["Satie,_Erik/_/La_diva_de_“L’Empire”/lc6987705.mscx", 1, 60],
    "reve": ["Fauré,_Gabriel/3_Songs,_Op.7/1_Après_un_rêve/lc6810863.mscx", 1, 48],
}


def read(root, first, last):
    """The bars' starts in quarter notes, and for each staff its notes as [start, length, midi]."""
    staves, starts = [], []
    for staff in root.find("Score").findall("Staff"):
        notes, open_ties, at, size = [], {}, F(0), F(3)
        starts = []
        for number, bar in enumerate(staff.findall("Measure"), 1):
            for sign in bar.iter("TimeSig"):
                size = F(int(sign.find("sigN").text) * 4, int(sign.find("sigD").text))
            long = F(bar.get("len")) * 4 if bar.get("len") else size
            inside = first <= number <= last
            if inside:
                starts.append(at)
            for voice in bar.findall("voice"):
                now, tuplets = at, []
                for thing in voice:
                    if thing.tag == "Tuplet":
                        tuplets.append(F(int(thing.find("normalNotes").text), int(thing.find("actualNotes").text)))
                    elif thing.tag == "endTuplet":
                        tuplets.pop()
                    elif thing.tag == "location" and thing.find("fractions") is not None:
                        now += F(thing.find("fractions").text) * 4
                    elif thing.tag in ("Chord", "Rest"):
                        if GRACE & {part.tag for part in thing}:
                            continue
                        kind = thing.find("durationType").text
                        length = size if kind == "measure" else LONG[kind]
                        dots = int(thing.findtext("dots", "0"))
                        length *= 2 - F(1, 2 ** dots)
                        for ratio in tuplets:
                            length *= ratio
                        for note in thing.findall("Note"):
                            pitch = int(note.find("pitch").text)
                            ends = [s for s in note.findall("Spanner") if s.get("type") == "Tie"]
                            comes, goes = any(s.find("prev") is not None for s in ends), any(s.find("next") is not None for s in ends)
                            if comes and pitch in open_ties:
                                open_ties[pitch][1] += length
                                if not goes:
                                    del open_ties[pitch]
                            elif inside:
                                made = [now, length, pitch]
                                notes.append(made)
                                if goes:
                                    open_ties[pitch] = made
                        now += length
            if number <= last:
                at += long
        staves.append(notes)
    zero = starts[0]
    return [float(s - zero) for s in starts], [sorted([round(float(a - zero), 4), round(float(b), 4), c] for a, b, c in notes) for notes in staves]


if __name__ == "__main__":
    data = {}
    for name, (path, first, last) in PIECES.items():
        if len(sys.argv) > 1: # A folder with the files already in it.
            text = (Path(sys.argv[1]) / path.split("/")[-1]).read_bytes()
        else:
            text = urllib.request.urlopen(FROM + urllib.parse.quote(path)).read()
        bars, staves = read(ET.fromstring(text), first, last)
        data[name] = {"bars": bars, "staves": staves}
    OUT.write_text("{\n" + ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in data.items()) + "\n}\n")
