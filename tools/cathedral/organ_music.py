#!/usr/bin/env python3
"""Writes the music in the great organ's book to data/cathedral/organ_pieces.

  python3 -I tools/cathedral/organ_music.py [FOLDER]     FOLDER keeps the downloads, or a temporary one does

The notes come from the Mutopia Project (mutopiaproject.org), only from editions its volunteers have given to
the public domain. The canon is set here by hand. Which manual plays what, the stops, the tempo, the swell and
the part to learn are ours, and are in PIECES below.

A piece is {"notes": [[start, length, key, division], ...], "stops": [[second, [ids]], ...], "swell": [[second,
open], ...], "learn": {"melody": [...], "rest": [...]}}, with divisions 0 pedal, 1 choir, 2 great, 3 swell.
"""
import json
import re
import struct
import sys
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "data/cathedral/organ_pieces"
SPEC = json.loads((ROOT / "data/cathedral/organ_stops.json").read_text())
SITE = "https://www.mutopiaproject.org/ftp/"
PEDAL, CHOIR, GREAT, SWELL = range(4)
PISTONS = {name: of for name, of in SPEC["pistons"]}


def midi(path):
    """The notes of each track of a MIDI file as (beat, beats long, key)."""
    data = path.read_bytes()
    count, division = struct.unpack(">HH", data[10:14])
    at, tracks = 14, []
    for _ in range(count):
        size = struct.unpack(">I", data[at + 4:at + 8])[0]
        i, end, time, status, held, notes = at + 8, at + 8 + size, 0, 0, {}, []
        at = end

        def number():
            nonlocal i
            value = 0
            while True:
                byte = data[i]
                i += 1
                value = value << 7 | byte & 127
                if byte < 128:
                    return value
        while i < end:
            time += number()
            if data[i] & 128:
                status = data[i]
                i += 1
            if status == 255:
                i += 1
                size = number()
                i += size
            elif status in (240, 247):
                size = number()
                i += size
            elif status & 240 in (192, 208):
                i += 1
            else:
                key, force = data[i], data[i + 1]
                i += 2
                if status & 240 == 144 and force:
                    held.setdefault((status, key), []).append(time)
                elif status & 240 in (128, 144) and held.get((status | 16, key)):
                    start = held[status | 16, key].pop(0)
                    notes.append((start / division, (time - start) / division, key))
        tracks.append(sorted(notes))
    return tracks


def draw(piston, plus="", minus=""):
    """A piston's stops, with some more or fewer."""
    return [q for q in PISTONS[piston] if q not in minus.split()] + [q for q in plus.split() if q not in PISTONS[piston]] if piston else plus.split()


SOFT = "stopped_diapason rohr_flute lieblich sub_bass bass_flute"
PLENUM = draw("Chorus", "great_to_pedal double_diapason pedal_mixture")
TUTTI = PISTONS["Full Organ"]
# id: title, composer, year, file, tracks {track: division}, tempo [(beat, bpm)], stops [(beat, ids)], swell [(beat, open)]
#   shift {track: semitones}, change [(beat, track, division)], learn (track, from beat, to beat, title), cut (last beat)
PIECES = {
    "toccata": dict(title="Toccata and Fugue in D minor", composer="J. S. Bach", year=1708, file="BachJS/BWV565/ToccataFugue/ToccataFugue.mid", tracks={1: GREAT, 2: GREAT, 3: PEDAL},
        tempo=[(0, 20), (.625, 40), (1, 26), (2, 21), (2.625, 42), (3, 30), (4, 18), (4.625, 38), (5, 28), (6, 44), (7, 38), (9, 40), (11, 60), (11.75, 88), (17, 80), (17.5, 74), (19.75, 90), (25, 80), (25.5, 74), (27.75, 92), (36, 80), (37, 58),
               (38, 46), (41.125, 52), (43, 40), (44, 46), (45.75, 74), (58, 62), (60, 56), (69, 60), (72, 52), (73, 60), (81.5, 62), (83, 50), (84, 40), (86.167, 78), (104, 66), (105, 54), (106, 46), (109.5, 54), (113.75, 42), (116, 40), (118.25, 78),
               (498, 72), (502, 60), (504, 40), (506.125, 66), (515, 52), (516, 40), (520, 36), (522.25, 52), (524.5, 34), (526, 40), (530.125, 82), (540, 60), (543, 48), (543.5, 80), (558, 64), (560, 48), (566, 38), (568, 26)],
        stops=[(0, PLENUM), (12, draw("Chorus", "swell_to_great")), (38, PLENUM + ["trumpet"]), (45.75, draw("Principals", "fifteenth")), (59.99, draw("Chorus")), (84, PLENUM), (106, PLENUM + ["trumpet", "bombarde"]), (118, draw("Chorus", "", "mixture plein_jeu choral_bass")),
               (238, draw("Chorus")), (330, draw("Principals", "fifteenth harmonic_flute")), (430, draw("Chorus", "great_to_pedal")), (504, PLENUM + ["trumpet", "swell_to_great", "cornopean"]), (543.5, TUTTI)],
        swell=[(0, 1)], learn=(1, 0, 10, "The opening"), mordents=[(0, 1), (0, 2), (2, 1), (2, 2), (4, 2)]),
    "canon": dict(title="Canon in D", composer="J. Pachelbel", year=1690, arranged=True, tempo=[(0, 54), (84, 44), (87, 34)], swell=[(0, .55), (32, .8), (56, 1), (84, .7)],
        stops=[(0, SOFT.split() + ["nason", "gemshorn"]), (32, SOFT.split() + ["nason", "gemshorn", "principal_4", "geigen", "octave"]), (56, draw("Principals", "fifteenth flageolet sub_bass"))], learn=(GREAT, 0, 40, "The first violin")),
    "heaven": dict(title="Come thou, Jesus, from heaven to earth", composer="J. S. Bach", year=1748, file="BachJS/BWV650/bwv650/bwv650.mid", tracks={2: GREAT, 4: SWELL, 1: PEDAL}, shift={1: -12}, tempo=[(0, 112), (288, 96), (291, 78)], swell=[(0, .85)],
        stops=[(0, "stopped_diapason harmonic_flute fifteenth geigen rohr_flute choral_bass octave".split())], learn=(1, 0, 60, "The tune, with the feet"), thin=1.5),
    "adorn": dict(title="Deck thyself, my soul", composer="J. S. Bach", year=1748, file="BachJS/BWV654/bwv654/bwv654.mid", tracks={1: CHOIR, 2: SWELL, 3: PEDAL}, tempo=[(0, 46), (380, 38), (384, 28)], swell=[(0, .5), (129, .65), (258, .5)],
        stops=[(0, "lieblich nason nazard tierce choir_tremulant viole rohr_flute sub_bass bass_flute".split()), (129, "cremona lieblich choir_tremulant viole rohr_flute gemshorn sub_bass bass_flute".split()), (258, "lieblich nason nazard tierce choir_tremulant viole voix_celeste sub_bass contra_bourdon bass_flute".split())]),
    "weep": dict(title="O Man, bewail thy grievous sin", composer="J. S. Bach", year=1715, file="BachJS/BWV622/OMenschMut/OMenschMut.mid", tracks={1: CHOIR, 2: SWELL, 3: SWELL, 4: PEDAL}, shift={3: 12, 4: 12}, tempo=[(0, 30), (86, 26), (92, 20)], swell=[(0, .55), (80, .7), (90, .35)],
        stops=[(0, "lieblich nason nazard choir_tremulant rohr_flute viole sub_bass bass_flute".split())]),
    "saviour": dict(title="Come now, Savior of the heathen", composer="J. S. Bach", year=1714, file="BachJS/BWV599/bwv599/bwv599.mid", tracks={1: GREAT, 2: GREAT, 3: PEDAL}, tempo=[(0, 44), (36, 36), (39, 26)], swell=[(0, .8)],
        stops=[(0, draw("Principals", "sub_bass"))]),
    "prelude": dict(title="Prelude, op. 18", composer="C. Franck", year=1862, file="FranckC/FWV30/PFMUT/PFMUT.mid", tracks={1: SWELL, 3: CHOIR, 4: PEDAL}, tempo=[(0, 60), (66, 54), (69, 60), (216, 50), (221, 36)], swell=[(0, .5), (30, .75), (60, .45), (110, .9), (150, .55), (205, .3)],
        stops=[(0, "oboe rohr_flute swell_tremulant lieblich dulciana sub_bass bass_flute".split())]),
    "finale": dict(title="Finale of the Sixth Sonata", composer="F. Mendelssohn", year=1845, file="Mendelssohn-BartholdyF/O65/Mendelssohn_op65_6/Mendelssohn_op65_6.mid", tracks={1: SWELL, 2: SWELL, 3: PEDAL}, tempo=[(0, 44), (100, 38), (105, 26)], swell=[(0, .5), (30, .9), (55, .5), (75, .85), (100, .3)],
        stops=[(0, "viole voix_celeste rohr_flute sub_bass bass_flute contra_bourdon".split())], shift={3: 12}),
    "rejoicing": dict(title="The Rejoicing", composer="G. F. Handel", year=1749, file="HandelGF/BWV351/LaRej/LaRej.mid", tracks={1: CHOIR, 2: GREAT, 3: PEDAL}, shift={1: -2}, tempo=[(0, 104), (76, 84)], swell=[(0, 1)],
        stops=[(0, draw("Trumpet", "", "open_wood") + ["mixture"])]),
    "passacaglia": dict(title="Passacaglia in C minor", composer="J. S. Bach", year=1712, file="BachJS/BWV582/bwv582/bwv582.mid", tracks={1: GREAT, 3: GREAT, 5: PEDAL}, tempo=[(0, 60), (24, 63), (120, 66), (400, 68), (490, 60), (504, 72), (853, 30), (854.5, 62), (869, 54), (872, 42), (874.5, 28)], swell=[(0, .4), (60, .7), (150, 1), (290, .6), (360, 1)],
        stops=[(0, "open_wood sub_bass octave viole rohr_flute geigen stopped_diapason swell_to_great".split()), (72.5, draw("Principals", "sub_bass")), (120.5, draw("Principals", "fifteenth sub_bass swell_to_great plein_jeu")), (192.5, draw("Chorus")), (264.5, "stopped_diapason harmonic_flute sub_bass bass_flute rohr_flute".split()),
               (360.5, draw("Principals", "fifteenth sub_bass")), (408.5, draw("Chorus", "great_to_pedal")), (456.5, PLENUM + ["trumpet", "bombarde"]), (504.5, draw("Chorus")), (700, draw("Chorus", "swell_to_great contra_fagotto great_to_pedal")), (800, PLENUM + ["trumpet", "bombarde", "swell_to_great", "cornopean"]), (854, TUTTI)], learn=(5, 0, 24, "The theme, with the feet")),
    "hundredth": dict(title="Old Hundredth", composer="G. Poulter's setting; tune 1551", year=1551, file="Anonymous/Old100-orig/Old100-orig.mid", tracks={1: GREAT, 2: GREAT}, feet=2, tempo=[(0, 190), (92, 130)], swell=[(0, 1)], stops=[(0, draw("Principals", "fifteenth"))], learn=(1, 0, 99, "The tune")),
    "greensleeves": dict(title="What Child Is This?", composer="Tune: Greensleeves, about 1580", year=1580, file="Traditional/greensleeves/greensleeves.mid", tracks={1: SWELL, 2: SWELL}, feet=2, tempo=[(0, 50), (46, 36)], swell=[(0, .6)], stops=[(0, "rohr_flute gemshorn viole sub_bass bass_flute swell_tremulant stopped_diapason harmonic_flute".split())], learn=(1, 0, 99, "The tune")),
    "rose": dict(title="Lo, how a rose", composer="M. Praetorius", year=1609, file="Anonymous/es_ist_ein_ros/es_ist_ein_ros.mid", tracks={1: SWELL, 2: SWELL}, feet=2, tempo=[(0, 84), (66, 60)], swell=[(0, .5)], stops=[(0, "viole voix_celeste rohr_flute sub_bass bass_flute stopped_diapason".split())], learn=(1, 0, 99, "The tune")),
    "praise": dict(title="Praise to the Lord", composer="Stralsund, 1665", year=1665, file="Anonymous/lobe_den_Herren/lobe_den_Herren.mid", tracks={1: GREAT, 2: GREAT}, feet=2, tempo=[(0, 112), (60, 84)], swell=[(0, 1)], stops=[(0, draw("Chorus", "great_to_pedal"))], learn=(1, 0, 99, "The tune")),
}
# Three violins and a bass. Each violin has these eight-beat strains, two bars after the last one.
GROUND = "D3:1 A2 B2 F#2 G2 D2 G2 A2"
STRAINS = [
    "F#5:1 E5 D5 C#5 B4 A4 B4 C#5",
    "D5:1 C#5 B4 A4 G4 F#4 G4 E4",
    "D4:.5 F#4 A4 G4 F#4 D4 F#4 E4 D4 B3 D4 A4 G4 B4 A4 G4",
    "F#4:.5 D4 E4 C#5 D5 F#5 A5 A4 B4 G4 A4 F#4 D4 D5 D5:.75 C#5:.25",
    "D5:.25 C#5 D5 D4 C#4 A4 E4 F#4 D4 D5 C#5 B4 C#5 F#5 A5 B5 G5 F#5 E5 G5 F#5 E5 D5 C#5 B4 A4 G4 F#4 E4 G4 F#4 E4",
    "A5:.5 F#5:.25 G5 A5:.5 F#5:.25 G5 A5 A4 B4 C#5 D5 E5 F#5 G5 F#5:.5 D5:.25 E5 F#5:.5 F#4:.25 G4 A4 B4 A4 G4 A4 F#4 G4 A4",
    "G4:.5 B4:.25 A4 G4:.5 F#4:.25 E4 F#4 E4 D4 E4 F#4 G4 A4 B4 G4:.5 B4:.25 A4 B4:.5 C#5:.25 D5 A4 B4 C#5 D5 E5 F#5 G5 A5",
    "F#5:1 E5 D5 C#5 B4 A4 B4 C#5",
]


def strain(text, at, up=0):
    notes, long = [], 1.0
    for word in text.split():
        name, _, given = word.partition(":")
        long = float(given) if given else long
        letter, sharp, octave = re.fullmatch(r"([A-G])(#?)(\d)", name).groups()
        notes.append((at, long, 12 * (int(octave) + 1) + {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[letter] + len(sharp) + up))
        at += long
    return notes


def canon():
    roles = {PEDAL: [], CHOIR: [], GREAT: [], SWELL: []}
    for turn in range(11):
        roles[PEDAL] += strain(GROUND, turn * 8)
    for late, division in ((1, GREAT), (2, SWELL), (3, CHOIR)):
        for i, text in enumerate(STRAINS):
            if (late + i) < 11:
                roles[division] += strain(text, (late + i) * 8)
    roles[PEDAL] += [(88, 4, 38)]
    roles[GREAT] += [(88, 4, 74), (88, 4, 66)]
    roles[SWELL] += [(88, 4, 69), (88, 4, 62)]
    roles[CHOIR] += [(88, 4, 57)]
    return roles


def fetch(file, folder):
    path = folder / Path(file).name
    if not path.exists():
        for name in (file, file.removesuffix(".mid") + ".ly"):
            ask = urllib.request.Request(SITE + name, headers={"User-Agent": "asset-fetch/1.0"})
            (folder / Path(name).name).write_bytes(urllib.request.urlopen(ask, timeout=60).read())
    score = path.with_suffix(".ly").read_text(errors="replace")
    assert re.search(r'(copyright|license)\s*=\s*"Public Domain"', score), f"{file} is not given to the public domain"
    return midi(path)


def write(name, p, folder):
    def second(beat):
        total, marks = 0.0, p["tempo"] + [(1e9, 60)]
        for (a, pace), (z, _) in zip(marks, marks[1:]):
            if beat <= a:
                break
            total += (min(beat, z) - a) * 60 / pace
        return total
    if p.get("arranged"):
        by_track = canon()
        parts = {division: (division, notes) for division, notes in by_track.items()}
    else:
        tracks = fetch(p["file"], folder)
        parts = {t: (d, [(a, l, k + p.get("shift", {}).get(t, 0)) for a, l, k in tracks[t]]) for t, d in p["tracks"].items()}
    for beat, track in p.get("mordents", []): # The file leaves the bite out of the opening's long notes.
        division, notes = parts[track]
        for note in [q for q in notes if q[0] == beat]:
            notes.remove(note)
            notes += [(beat, .035, note[2]), (beat + .035, .035, note[2] - 2), (beat + .07, note[1] - .07, note[2])]
    if "feet" in p: # The bass of a hymn goes to the pedals too.
        division, notes = parts[p["feet"]]
        lowest = {}
        for a, l, k in notes:
            if a not in lowest or k < lowest[a][2]:
                lowest[a] = (a, l, k)
        parts["feet"] = (PEDAL, list(lowest.values()))
    # Every division has its own keys: one key can't be pressed twice at once.
    out, moved = [], 0
    for division in range(4):
        keys = {}
        for d, notes in parts.values():
            for a, l, k in notes if d == division else []:
                low, high = 36, 67 if division == PEDAL else 96
                fit = k
                while fit < low:
                    fit += 12
                while fit > high:
                    fit -= 12
                moved += fit != k
                start, end = second(a), second(a + l)
                keys.setdefault(fit, []).append([start, end])
        for k, spans in keys.items():
            spans.sort()
            for i, span in enumerate(spans):
                if i and span[0] - spans[i - 1][0] < 0.03: # The same note in two voices.
                    spans[i - 1][1] = max(span[1], spans[i - 1][1])
                    span[0] = -1
                    spans[i] = spans[i - 1]
                    continue
                if i and span[0] - spans[i - 1][1] < 0.07: # A key has to come up before it can go down again.
                    spans[i - 1][1] = max(span[0] - min(0.07, (span[0] - spans[i - 1][0]) * 0.4), spans[i - 1][0] + 0.03)
            for a, z in {id(s): s for s in spans if s[0] >= 0}.values():
                out.append([round(a, 3), round(max(z - a - 0.012, 0.03), 3), k, division])
    out.sort()
    data = {"title": p["title"], "composer": p["composer"], "year": p["year"], "source": "Set for Skyrise" if p.get("arranged") else "Mutopia Project, public domain", "seconds": round(max(n[0] + n[1] for n in out), 2),
            "stops": [[round(second(b), 2), ids] for b, ids in p["stops"]], "swell": [[round(second(b), 2), v] for b, v in p["swell"]]}
    if "learn" in p:
        track, first, last, about = p["learn"]
        division, notes = parts[track]
        top = {}
        for a, l, k in notes:
            if first <= a < last and (a not in top or k > top[a][1]):
                top[a] = (l, k)
        if p.get("mordents"):
            top = {a: q for a, q in top.items() if q[0] > .036 and round(a % 1, 3) != .035}
        melody = [[round(second(a), 3), round(second(a + l) - second(a), 3), k] for a, (l, k) in sorted(top.items())]
        end = melody[-1][0] + melody[-1][1]
        tune = {(m[0], m[2]) for m in melody}
        rest = [n for n in out if n[0] < end - 0.01 and not (n[3] == division and (n[0], n[2]) in tune) and n[0] >= melody[0][0] - (1e9 if p.get("arranged") or name == "heaven" else 0.01)]
        data["learn"] = {"name": about, "division": division, "melody": melody, "rest": rest}
    known = {q["id"] for d in SPEC["divisions"].values() for q in d["stops"]} | {q["id"] for q in SPEC["couplers"]}
    assert all(q in known for _, ids in p["stops"] for q in ids), [q for _, ids in p["stops"] for q in ids if q not in known]
    rows = lambda items: "[\n" + ",\n".join(", ".join(json.dumps(r, separators=(",", ":")) for r in items[i:i + 12]) for i in range(0, len(items), 12)) + "\n]"
    text = json.dumps({k: v for k, v in data.items() if k != "learn"}, ensure_ascii=False)[:-1]
    if "learn" in data:
        text += ', "learn": {' + f'"name": {json.dumps(data["learn"]["name"])}, "division": {data["learn"]["division"]}, "melody": {rows(data["learn"]["melody"])}, "rest": {rows(data["learn"]["rest"])}' + "}"
    (OUT / f"{name}.json").write_text(text + ', "notes": ' + rows(out) + "}\n")
    most = max(sum(1 for m in out if m[0] <= n[0] < m[0] + m[1]) for n in out[::7])
    print(f"{name:13s} {len(out):5d} notes, {data['seconds']:6.1f} s, at most {most} keys at once, {moved} moved by octaves, {len(data.get('learn', {}).get('melody', []))} to learn")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(tempfile.mkdtemp())
    folder.mkdir(exist_ok=True)
    for name, piece in PIECES.items():
        write(name, piece, folder)
