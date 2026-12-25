#!/usr/bin/env python3
"""Arranges, plays and records the band at the Lull.

  tools/audio/jazz_club_band.py                 Every tune, the single notes and the drum hits
  tools/audio/jazz_club_band.py saints notes    Only these
  tools/audio/jazz_club_band.py --check         Measure what is there: lengths, levels, pitches and time

The tunes, solos and forms are in jazz_club_tunes.py and the recorded notes in jazz_club_samples.py. This
file is the players: what the bass walks, how the piano and guitar comp, what the drums and the horns behind
a soloist do, and how each instrument sounds a note. Every part of a tune is its own mono recording,
art/sounds/jazz_band/<tune>_<part>.ogg, all alike in length to the sample. data/jazz_club/tunes.json says
what is played when. Nothing here is random from one run to the next.
"""
import json
import sys
import tempfile
import zlib
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve

import jazz_club_samples as rec
from jazz_club_samples import RATE, filt, instrument, play, resample_poly, soundfile, subprocess
from jazz_club_tunes import PARTS, TUNES, changes, chord, line, verses

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/sounds/jazz_band"
OUT_RATE = 32000
LEAD = 0.12  # Seconds before the first beat.
TAIL = 2.6
HORNS = ["trumpet", "tenor", "clarinet", "trombone"]
RANGE = {"piano": (36, 88), "bass": (28, 57), "guitar": (43, 81), "trumpet": (55, 84), "tenor": (46, 75), "clarinet": (52, 89), "trombone": (41, 72)}


class Score:
    """One tune laid out in beats: chords, sections and time."""

    def __init__(self, tune):
        self.tune, self.id = tune, tune["id"]
        self.dice = np.random.default_rng(zlib.crc32(self.id.encode()))
        self.sections, self.bars, at = [], [], 0
        for id, name, form, how in tune["sections"]:
            bars = changes(form)
            solos = how.get("solos") or ([(how["solo"], 0, len(bars))] if "solo" in how else [])
            self.sections.append({"id": id, "name": name, "bar": at, "bars": len(bars), "feel": how.get("feel", "swing"), "back": how.get("back", ""), "how": how,
                                  "solos": [{"part": p, "bar": at + a, "bars": b - a} for p, a, b in solos], "lead": how.get("lead", "")})
            self.bars += bars
            at += len(bars)
        self.total = at * 4
        beat = 60.0 / tune["tempo"]
        lengths = np.full(self.total + 1, beat)
        if tune["id"] == "the_lull":  # It slows into the last chord.
            lengths[self.total - 12:self.total - 8] *= [1.04, 1.1, 1.2, 1.35]
        self.times = LEAD + np.concatenate([[0], np.cumsum(lengths)])[: self.total + 1]
        self.seconds = float(self.times[-1] + TAIL)
        self.chords = [(b * 4 + at, chord(name)) for b, bar in enumerate(self.bars) for at, name in bar]
        self.notes = {p: [] for p in PARTS}  # [beat, note, beats, loudness 0 to 1, marks]
        self.busy = {p: [] for p in PARTS}  # Beats in which a part has something written.

    def chord_at(self, beat):
        found = self.chords[0][1]
        for at, q in self.chords:
            if at > beat + 0.01:
                break
            found = q
        return found

    def section_at(self, bar):
        return next(s for s in self.sections if s["bar"] <= bar < s["bar"] + s["bars"])

    def time(self, beat):
        """Seconds at a beat, with the second half of the beat late, as swing is. Triplets are where they are written."""
        whole = int(np.floor(beat + 1e-6))
        part = beat - whole
        s = self.tune["swing"]
        if min(abs(part - q) for q in (1 / 3, 2 / 3)) > 0.02:
            part = part * s / 0.5 if part <= 0.5 else s + (part - 0.5) * (1 - s) / 0.5
        whole = max(whole, 0)
        i = min(whole, self.total - 1)
        return self.times[i] + (self.times[i + 1] - self.times[i]) * (part + whole - i)

    def add(self, part, beat, note, beats, loud, marks=""):
        self.notes[part].append([beat, note, beats, loud, marks])

    def solo_at(self, bar):
        for s in self.section_at(bar)["solos"]:
            if s["bar"] <= bar < s["bar"] + s["bars"]:
                return s["part"]
        return ""


def fit(note, low, high):
    while note < low:
        note += 12
    while note > high:
        note -= 12
    return note


# ---------------------------------------------------------------- What is written

def written(score):
    for entry in score.tune["lines"]:
        part, section, bar, text, loud, *rest = entry
        pickup, shift = (rest + [False, 0])[:2] if len(rest) == 2 else ((rest[0], 0) if rest else (False, 0))
        start = next(s["bar"] for s in score.sections if s["id"] == section)
        notes = line(text, start + bar, pickup, shift)
        for beat, note, beats, marks in notes:
            k = loud + (0.08 if ">" in marks else 0) - (0.25 if "*" in marks else 0)
            score.add(part, beat, note, beats * (0.5 if "'" in marks and beats <= 1 else 1), k, marks)
        if notes:
            score.busy[part].append((notes[0][0] - 0.5, notes[-1][0] + notes[-1][2]))


def is_busy(score, part, beat, beats=4.0):
    return any(a < beat + beats and b > beat for a, b in score.busy[part])


# ---------------------------------------------------------------- Bass

def play_bass(score):
    dice, last, up = score.dice, 36, 1
    for bar in range(len(score.bars)):
        section = score.section_at(bar)
        beat, feel, first = bar * 4, section["feel"], bar - section["bar"]
        if is_busy(score, "bass", beat):
            last = 40
            continue
        if section["solos"] and score.solo_at(bar) == "drums":
            if feel == "street":
                continue
            if first in (8, 10, 16, 18, 6):  # Stop time behind the drums.
                score.add("bass", beat, fit(24 + score.chord_at(beat)["root"], 30, 42), 0.6, 0.85)
            continue
        after = score.chord_at(beat + 4) if bar + 1 < len(score.bars) else score.chord_at(beat)
        if feel == "end":
            for lead in [q for q in score.notes["trombone"] if beat <= q[0] < beat + 4]:
                c = score.chord_at(lead[0])
                score.add("bass", lead[0], fit(24 + c["root"], 30, 41), min(lead[2], 3), 0.8)
            continue
        if feel in ("stop", "breaks") and (feel == "stop" or first < 4):
            root = fit(24 + score.chord_at(beat)["root"], 30, 42)
            if feel == "breaks" and first == 3:
                for i, q in enumerate((0, 2, 4, 6)):
                    score.add("bass", beat + i, root + q, 0.9, 0.8)
            else:
                score.add("bass", beat, root, 0.5, 0.9)
                if feel == "breaks":
                    score.add("bass", beat + 3, root, 0.5, 0.9)
                elif first == 3:
                    score.add("bass", beat + 2, root, 0.5, 0.9)
            continue
        if feel == "tango":  # Handy's habanera.
            c = score.chord_at(beat)
            low = fit(24 + c["root"], 31, 42)
            fifth = low + 7
            score.add("bass", beat, low, 1.4, 0.85)
            score.add("bass", beat + 1.5, fifth, 0.5, 0.65)
            two = score.chord_at(beat + 2)
            high = low + 12 if two is c else fit(24 + two["root"], 31, 45)
            score.add("bass", beat + 2, high, 0.95, 0.75)
            score.add("bass", beat + 3, fifth if two is c else high, 0.9, 0.7)
            continue
        if feel in ("two", "ballad"):
            c, two = score.chord_at(beat), score.chord_at(beat + 2)
            low = fit(24 + c["root"], 28, 40)
            other = fit(24 + two["root"], 28, 43) if two is not c else (low + 7 if low + 7 <= 45 and dice.random() < 0.6 else low - 5 if low - 5 >= 28 else low + 7)
            if two is c and c["kind"] in ("dim", "7+5"):
                other = low + (6 if c["kind"] == "dim" else 8)
            score.add("bass", beat, low, 1.8, 0.85)
            score.add("bass", beat + 2, other, 1.5, 0.75)
            goal = fit(24 + after["root"], 28, 43)
            if dice.random() < (0.55 if feel == "two" else 0.4):
                score.add("bass", beat + 3.5, goal + int(dice.choice([-1, 1, 2, -2])), 0.45, 0.6)
            elif dice.random() < 0.4:
                score.add("bass", beat + 3, goal + int(dice.choice([-1, 1])), 0.9, 0.65)
            last = other
            continue
        # Walking: the root on one, a step into the next root on four, and chord notes on the way there.
        goal = min((r for r in range(28, 52) if r % 12 == after["root"]), key=lambda r: abs(r - last - 5 * up) + (3 if r > 47 else 0))
        c, line_ = score.chord_at(beat), []
        start = min((r for r in range(28, 50) if r % 12 == c["root"]), key=lambda r: abs(r - last))
        if first > 0 and score.chord_at(beat - 1) is not None and score.chord_at(beat - 1)["name"] == c["name"] and dice.random() < 0.6:
            start = min((r for r in range(28, 50) if r % 12 in c["tones"][:3]), key=lambda r: abs(r - last) + (4 if r == last else 0))
        line_.append(start)
        half = score.chord_at(beat + 2)
        if half["name"] != c["name"]:
            goal2 = min((r for r in range(28, 50) if r % 12 == half["root"]), key=lambda r: abs(r - start))
            line_ += [goal2 + int(dice.choice([-1, 1])), goal2]
        else:
            way = np.sign(goal - start) or up
            steps = [r for r in range(28, 53) if r % 12 in set(c["scale"]) | set(c["tones"])]
            tones = [r for r in range(28, 53) if r % 12 in c["tones"]]
            middle = (start + goal) / 2 + way * dice.choice([0, 2, 4, 5])
            two = min((r for r in (tones if dice.random() < 0.6 else steps) if r != start), key=lambda r: abs(r - (start + way * dice.choice([3, 4, 5]))))
            three = min((r for r in tones if r not in (two, start)), key=lambda r: abs(r - middle) + 0.3 * abs(r - two))
            line_ += [two, three]
        near = [goal - 1, goal + 1, goal + 7 if goal + 7 < 50 else goal - 5, goal + 2, goal - 2]
        four = min((r for r in near if r != line_[-1] and r >= 28), key=lambda r: abs(r - line_[-1]) * 0.6 + dice.random() * 3)
        line_.append(four)
        for i, note in enumerate(line_):
            score.add("bass", beat + i, note, 0.94, 0.78 + 0.07 * (i % 2) + (0.05 if i == 0 else 0))
        if score.tune["tempo"] < 170 and dice.random() < 0.18:
            score.add("bass", beat + 3.5, four, 0.4, 0.5, "*")
        last, up = line_[-1], np.sign(line_[-1] - line_[0]) or -up


# ---------------------------------------------------------------- Chords

ROOTLESS = {  # Left-hand shapes over the root, as pianists of the time and a little later played them.
    "": [4, 7, 9], "6": [4, 7, 9, 14], "maj7": [4, 7, 11, 14], "7": [4, 9, 10, 14], "9": [4, 9, 10, 14], "7b9": [4, 7, 10, 13], "7+5": [4, 8, 10, 14], "m": [3, 7, 12], "m6": [3, 7, 9, 14], "m7": [3, 7, 10, 14], "dim": [0, 3, 6, 9],
}


def voicing(c, near, low=52, high=72):
    """The chord's notes placed to move as little as they can from `near`."""
    notes = [(c["root"] + q) % 12 for q in ROOTLESS[c["kind"]]]
    best = None
    for turn in range(len(notes)):
        for octave in range(3, 6):
            put, at = [], octave * 12
            for q in notes[turn:] + notes[:turn]:
                while at % 12 != q:
                    at += 1
                put.append(at)
            if put[0] < low or put[-1] > high:
                continue
            cost = abs(np.mean(put) - np.mean(near)) + 0.4 * abs(put[-1] - near[-1])
            if best is None or cost < best[0]:
                best = (cost, put)
    return best[1] if best else [fit(60 + q, low, high) for q in notes]


COMPS = {  # Beats in two bars where the piano speaks, and for how long.
    "swing": [[(0, 1.2), (1.5, 0.4), (5.5, 0.4), (7, 0.5)], [(1.5, 0.5), (4, 0.4), (5.5, 1.5)], [(0, 0.4), (1.5, 1.6), (5.5, 0.4)], [(1, 0.35), (3.5, 1.2), (6.5, 0.4)], [(1.5, 0.4), (3, 0.35), (5.5, 0.4), (7.5, 0.45)], [(0, 2.5), (5.5, 0.4)]],
    "light": [[(1.5, 0.4)], [(1.5, 0.4), (5.5, 0.4)], [(3.5, 0.5)], [(5, 0.35)], [(0, 0.4), (5.5, 0.5)]],
    "two": [[(1, 0.4), (3, 0.4), (5, 0.4), (7, 0.4)], [(1, 0.4), (3, 0.4), (5, 0.4), (6.5, 0.8)], [(1, 0.4), (2.5, 0.4), (5, 0.4), (7, 0.4)]],
    "shout": [[(0, 0.4), (1.5, 0.4), (3, 0.4), (4.5, 0.4), (6, 0.4), (7.5, 0.4)], [(1, 0.4), (2.5, 0.6), (5, 0.4), (6.5, 0.6)], [(0, 0.6), (1.5, 1.0), (4, 0.6), (5.5, 1.0)]],
    "ballad": [[(0, 3.8), (4, 3.8)], [(0, 1.8), (2, 1.8), (4, 3.8)], [(0.5, 3.2), (4.5, 1.4), (6, 1.8)]],
}


def play_piano(score):
    dice, near = score.dice, [57, 60, 64, 67]
    bar = 0
    while bar < len(score.bars):
        section = score.section_at(bar)
        feel, first, solo, beat = section["feel"], bar - section["bar"], score.solo_at(bar), bar * 4
        if feel == "end" or (feel in ("stop", "breaks") and (feel == "stop" or first < 4)):
            stabs = [q for q in score.notes["trombone"] if beat <= q[0] < beat + 4 and (feel == "end" or ">" in q[4])]
            if feel == "breaks":
                stabs = [[beat, 0, 0.4, 0, ""], [beat + 3, 0, 0.4, 0, ""]] if first < 3 else []
            for at, _, beats, _, _ in stabs:
                near = voicing(score.chord_at(at), near)
                for q in near:
                    score.add("piano", at, q, min(beats, 4), 0.7)
                for q in (36, 48):
                    score.add("piano", at, fit(q + score.chord_at(at)["root"], q - 4, q + 8), min(beats, 4), 0.7)
            bar += 1
            continue
        if solo == "drums":
            if feel not in ("street", "ballad") and first in (8, 10, 16, 18):
                near = voicing(score.chord_at(beat), near)
                for q in near:
                    score.add("piano", beat, q, 0.5, 0.65)
            bar += 1
            continue
        if solo == "piano":  # The left hand under its own solo.
            strides = score.id in ("royal_garden_blues", "saints", "after_youve_gone") and feel != "ballad"
            for half in (0, 2):
                c = score.chord_at(beat + half)
                near = voicing(c, [50, 53, 57, 60], 46, 63)
                if strides:
                    low = fit(24 + c["root"] + (7 if half and score.chord_at(beat) is c else 0), 31, 43)
                    score.add("piano", beat + half, low, 0.7, 0.62)
                    score.add("piano", beat + half, low + 12, 0.7, 0.5)
                    for q in near:
                        score.add("piano", beat + half + 1, q, 0.4, 0.5)
                elif feel == "ballad":
                    for i, q in enumerate([fit(24 + c["root"], 34, 45)] + near):
                        score.add("piano", beat + half + (0 if i == 0 else 0.5), q, 1.9, 0.42)
                elif half == 0 or c is not score.chord_at(beat):
                    at = beat + half + (0 if dice.random() < 0.5 else 0.5)
                    for q in near:
                        score.add("piano", at, q, 1.2, 0.5)
            bar += 1
            continue
        if feel == "tango":
            for at, beats in ((0, 0.5), (1.5, 0.4), (2, 0.5), (3, 0.5)):
                near = voicing(score.chord_at(beat + at), near)
                for q in near:
                    score.add("piano", beat + at, q, beats, 0.48 if at else 0.58)
            bar += 1
            continue
        kind = "ballad" if feel == "ballad" else "two" if feel in ("two", "breaks", "head") else "shout" if feel == "shout" else "light" if solo in ("guitar", "bass") or feel == "shout_low" else "swing"
        pattern = COMPS[kind][int(dice.integers(len(COMPS[kind])))]
        loud = {"ballad": 0.46, "two": 0.5, "shout": 0.62, "light": 0.42, "swing": 0.54}[kind]
        if score.tune["tempo"] > 200 and kind == "swing":
            pattern = [q for q in pattern if dice.random() < 0.8]
        for at, beats in pattern:
            b = beat + at
            if b >= score.total or int(b // 4) >= section["bar"] + section["bars"]:
                continue
            late = score.chord_at(b + (0.5 if at % 1 == 0.5 else 0))  # Off the beat, it is already the next chord.
            near = voicing(late, near)
            roll = kind == "ballad" and at % 4 == 0
            for i, q in enumerate(near):
                score.add("piano", b + (0.05 * i if roll else 0), q, beats, loud + dice.uniform(-0.05, 0.05) + (0.03 if i == len(near) - 1 else 0))
        end = first + 1 == section["bars"] - (1 if kind != "ballad" else 0)
        if end and kind in ("swing", "two", "shout") and solo != "piano" and dice.random() < 0.75:  # A run into the next chorus.
            c = score.chord_at(beat + 4)
            notes = [q for q in range(70, 90) if q % 12 in c["tones"]]
            for i in range(5):
                score.add("piano", beat + 5.5 + i * 0.5, notes[(4 - i) % len(notes)] if dice.random() < 0.7 else notes[i % len(notes)], 0.5, 0.55)
        bar += 2 if first + 1 < section["bars"] else 1


GRIPS = {"": [0, 9, 16], "6": [0, 9, 16], "maj7": [0, 11, 16], "7": [0, 10, 16], "9": [0, 10, 16], "7b9": [0, 10, 16], "7+5": [0, 10, 16, 20], "m": [0, 7, 15], "m6": [0, 9, 15], "m7": [0, 10, 15], "dim": [0, 9, 15]}


def play_guitar(score):
    """Four to the bar on three strings, short, and felt more than heard."""
    dice = score.dice
    for bar in range(len(score.bars)):
        section, beat = score.section_at(bar), bar * 4
        feel, first, solo = section["feel"], bar - section["bar"], score.solo_at(bar)
        if is_busy(score, "guitar", beat, 3.9) or solo == "drums" and feel != "shout":
            continue
        if feel in ("end", "stop") or feel == "breaks" and first < 4:
            hits = [q[0] for q in score.notes["trombone"] if beat <= q[0] < beat + 4 and (feel == "end" or ">" in q[4])] if feel != "breaks" else ([beat, beat + 3] if first < 3 else [])
            for at in hits:
                c = score.chord_at(at)
                for q in GRIPS[c["kind"]]:
                    score.add("guitar", at, fit(36 + c["root"], 41, 52) + q, 0.6 if feel != "end" else 1.6, 0.6)
            continue
        beats = [(0, 1.2, 0.5), (1.5, 0.4, 0.4), (2, 0.5, 0.45), (3, 0.5, 0.45)] if feel == "tango" else [(i, 0.42 if i % 2 else 0.6, (0.5 if i % 2 else 0.44)) for i in range(4)]
        if feel == "ballad":
            beats = [(i, 0.8, 0.36) for i in range(4)]
        for at, length, loud in beats:
            c = score.chord_at(beat + at)
            root = fit(36 + c["root"], 41, 52)
            for i, q in enumerate(GRIPS[c["kind"]]):
                score.add("guitar", beat + at + i * 0.012, root + q, length, loud + dice.uniform(-0.04, 0.04) + (0.06 if feel == "shout" else 0), "c")


# ---------------------------------------------------------------- Horns behind the others

RIFFS = [[(1.5, 0.45), (2, 0.4), (3.5, 1.2)], [(0, 0.4), (1.5, 1.4), (5.5, 0.4)], [(0, 0.45), (0.5, 0.45), (1.5, 0.9), (4.5, 0.4), (5.5, 1.0)], [(2, 0.4), (3.5, 0.4), (5.5, 1.2)]]


def spread(c, count, near):
    """Close harmony for the horns: chord notes under and over each other near the last ones."""
    tones = [(c["root"] + q) % 12 for q in ROOTLESS[c["kind"]]]
    out = []
    for i in range(count):
        out.append(min((q for q in range(near[i] - 5, near[i] + 6) if q % 12 in tones and q not in out), key=lambda q: abs(q - near[i]) + 0.01 * q, default=near[i]))
    return sorted(out, reverse=True)


def play_backs(score):
    dice = score.dice
    for section in score.sections:
        start, bars = section["bar"], section["bars"]
        if section["feel"] in ("shout", "shout_low") and section["lead"] == "trumpet":
            _shout(score, section)
        if not section["back"] or section["back"] == "none":
            continue
        near = {"trumpet": 69, "clarinet": 65, "tenor": 62, "trombone": 55}
        riff = RIFFS[int(dice.integers(len(RIFFS)))]
        for bar in range(start, start + bars, 2 if section["back"] == "riff" else 1):
            free = [p for p in ("clarinet", "trumpet", "tenor", "trombone") if not is_busy(score, p, bar * 4 - 1, 6 if section["back"] == "pad" else 9) and score.solo_at(bar) != p]
            free = free[:3]
            if not free:
                continue
            if section["back"] == "pad":
                last = None
                for half in (0, 2):
                    c = score.chord_at(bar * 4 + half)
                    if c is last:
                        continue
                    last = c
                    whole = 2 if half == 0 and score.chord_at(bar * 4 + 2) is not c else 4 - half
                    for p, q in zip(sorted(free, key=lambda p: -near[p]), spread(c, len(free), sorted((near[p] for p in free), reverse=True))):
                        near[p] = int(np.clip(q, RANGE[p][0] + 3, RANGE[p][1] - 6))
                        score.add(p, bar * 4 + half, near[p], whole - 0.1, 0.34, "p")
            else:
                for at, beats in riff:
                    b = bar * 4 + at
                    if b >= (start + bars) * 4:
                        continue
                    c = score.chord_at(b + (0.5 if at % 1 else 0))
                    for p, q in zip(sorted(free, key=lambda p: -near[p]), spread(c, len(free), sorted((near[p] for p in free), reverse=True))):
                        near[p] = int(np.clip(q, RANGE[p][0] + 3, RANGE[p][1] - 6))
                        score.add(p, b, near[p], beats, 0.42, "'" if beats < 0.6 else "")


def _shout(score, section):
    """Everybody at once: the tenor under the tune, the clarinet over it in eighths, the trombone sliding below."""
    dice, start, end = score.dice, section["bar"] * 4, (section["bar"] + section["bars"]) * 4
    lead = sorted(q for q in score.notes["trumpet"] if start - 1.5 <= q[0] < end)
    if not is_busy(score, "tenor", start, end - start):
        for beat, note, beats, loud, marks in lead:
            c = score.chord_at(max(beat, start))
            under = [q for q in range(note - 9, note - 2) if q % 12 in c["tones"]]
            score.add("tenor", beat, int(np.clip(max(under), 48, 74)) if under else note - 5, beats, loud - 0.24, marks.replace("/", ""))
    if not is_busy(score, "clarinet", start, end - start):
        up, at = 1, 77
        for bar in range(section["bar"], section["bar"] + section["bars"]):
            if bar - section["bar"] >= section["bars"] - 1:
                continue
            held = [q for q in lead if bar * 4 - 0.6 <= q[0] < bar * 4 + 4]
            open_ = max([q[2] for q in held], default=4) >= 2.5
            if dice.random() < 0.12:  # Breathe.
                continue
            count = 8 if open_ else 6
            for i in range(count):
                b = bar * 4 + i * 0.5
                c = score.chord_at(b)
                ladder = [q for q in range(66, 90) if q % 12 in (c["tones"] if i % 2 == 0 else c["scale"])]
                step = [q for q in ladder if (q - at) * up > 0]
                if not step or at > 86 or at < 69 or dice.random() < 0.08:
                    up = -1 if at > 77 else 1
                    step = [q for q in ladder if (q - at) * up > 0] or ladder
                at = min(step, key=lambda q: abs(q - at) + (0 if abs(q - at) > 1 else 0.5))
                score.add("clarinet", b, at, 0.5 if i < count - 1 else 1.0, 0.56 + (0.06 if i % 2 else 0))
    if not is_busy(score, "trombone", start, end - start):
        last = 58
        for bar in range(section["bar"], section["bar"] + section["bars"]):
            c, half = score.chord_at(bar * 4), score.chord_at(bar * 4 + 2)
            note = min((q for q in range(46, 66) if q % 12 in (c["root"], c["tones"][1])), key=lambda q: abs(q - last))
            shape = int(dice.integers(4))
            if shape == 0:
                score.add("trombone", bar * 4, note, 2, 0.66, "/")
                last = min((q for q in range(46, 66) if q % 12 in half["tones"]), key=lambda q: abs(q - note - 4))
                score.add("trombone", bar * 4 + 2, last, 1.9, 0.62)
            elif shape == 1:
                score.add("trombone", bar * 4, note, 1, 0.66)
                last = min((q for q in range(46, 66) if q % 12 in half["tones"]), key=lambda q: abs(q - note + 4))
                score.add("trombone", bar * 4 + 1, last, 1, 0.6)
                score.add("trombone", bar * 4 + 2, last, 1.5, 0.66, "/")
            elif shape == 2:
                score.add("trombone", bar * 4 + 1, note, 2.8, 0.7, "/")
                last = note
            else:
                for i, q in enumerate(c["tones"][:3]):
                    last = min((r for r in range(46, 66) if r % 12 == q), key=lambda r: abs(r - last))
                    score.add("trombone", bar * 4 + i, last, 0.8, 0.6)
                score.add("trombone", bar * 4 + 3, last, 0.9, 0.55, "/")


# ---------------------------------------------------------------- Drums

def play_drums(score):
    """Hits are [beat, name, _, loudness, marks]."""
    dice, brushes = score.dice, score.tune.get("brushes", False)

    def hit(beat, name, loud):
        if beat < score.total + 0.01:
            score.add("drums", beat, name, 0, loud * dice.uniform(0.88, 1.08))

    for bar in range(len(score.bars)):
        section, b = score.section_at(bar), bar * 4
        feel, first, solo = section["feel"], bar - section["bar"], score.solo_at(bar)
        left = section["bars"] - first
        if feel == "end":
            for at, _, beats, _, _ in [q for q in score.notes["trombone"] if b <= q[0] < b + 4]:
                hit(at, "kick", 0.7 if not brushes else 0.3)
                if brushes:
                    hit(at, "crash_soft" if at >= b and beats >= 3 else "brush_1", 0.18)
                elif beats >= 2.5:
                    hit(at, "crash", 0.75)
                    hit(at + 0.01, "snare", 0.6)
                else:
                    hit(at, "snare", 0.55)
                    hit(at, "ride_shoulder", 0.4)
            if first == section["bars"] - 1 and not brushes:  # A roll that swells out of the last chord.
                for i in range(26):
                    hit(b + 0.4 + i * 0.1, "ride_soft", 0.05 + 0.10 * np.sin(np.pi * i / 26))
            continue
        if feel in ("stop", "breaks") and (feel == "stop" or first < 4):
            if feel == "breaks" and first < 3:
                hit(b, "kick", 0.6), hit(b, "ride_shoulder", 0.4), hit(b + 3, "kick", 0.7), hit(b + 3, "snare", 0.55), hit(b + 3, "crash_soft", 0.4)
            elif feel == "stop" and first < 3:
                for i in range(4):
                    hit(b + i, "snare_soft", 0.28), hit(b + i, "kick", 0.45)
                hit(b + 2.5, "snare", 0.5), hit(b + 2.5, "crash_soft", 0.35)
            elif feel == "stop":
                hit(b, "kick", 0.7), hit(b, "snare", 0.6)
                for i, n in enumerate(("snare", "snare", "tom_high", "tom_high", "tom_low", "tom_low")):
                    hit(b + 1 + i * 0.5, n, 0.4 + 0.05 * i)
            else:
                for i, n in enumerate(("tom_low", "tom_mid", "tom_mid", "tom_high", "snare", "snare", "snare", "snare")):
                    hit(b + i * 0.5, n, 0.35 + 0.04 * i)
            continue
        if solo == "drums":
            _drum_solo(score, hit, bar, first, section, brushes)
            continue
        if brushes or feel == "ballad":
            for i in range(4):  # Round and round on the snare, with a tap on two and four.
                hit(b + i, "sweep", 0.20 if i % 2 else 0.15)
                if i % 2:
                    hit(b + i, "brush_1" if dice.random() < 0.5 else "brush_2", 0.17), hit(b + i, "hat_foot", 0.14)
                    if dice.random() < 0.5:
                        hit(b + i + 0.5, "brush_3", 0.08)
                hit(b + i, "kick_soft", 0.10 if i % 2 else 0.16)
            if left == 1:
                hit(b + 3, "brush_4", 0.15), hit(b + 3 + 1 / 3, "brush_4", 0.13), hit(b + 3 + 2 / 3, "brush_loud", 0.2)
            if first == 0 and bar:
                hit(b, "ride_soft", 0.2)
            continue
        if feel == "tango":
            for at, n, k in ((0, "kick", 0.5), (1.5, "tom_low", 0.4), (2, "kick", 0.35), (2, "tom_mid", 0.4), (3, "tom_mid", 0.32), (0, "rim", 0.16), (0.5, "side_stick", 0.12), (1, "side_stick", 0.12), (1.5, "side_stick", 0.22), (2, "side_stick", 0.13), (2.5, "side_stick", 0.13), (3, "side_stick", 0.22), (3.5, "side_stick", 0.12)):
                hit(b + at, n, k)
            if left == 1:
                hit(b + 3, "snare", 0.4), hit(b + 3 + 1 / 3, "snare", 0.35), hit(b + 3 + 2 / 3, "snare", 0.45)
            continue
        big = feel == "shout"
        quiet = solo in ("bass", "guitar", "piano") or feel == "shout_low"
        if first == 0 and bar and not quiet:
            hit(b, "crash" if big else "crash_soft", 0.6 if big else 0.42)
        if feel in ("two", "head") or quiet and solo != "bass":  # On the hats, shut on two and four.
            for i in range(4):
                hit(b + i, "hat", (0.22 if i % 2 else 0.3) * (0.8 if quiet else 1))
                if i % 2:
                    hit(b + i + 0.5, "hat_soft", 0.17)
                    hit(b + i, "hat_foot", 0.3)
                hit(b + i, "kick_soft" if i % 2 else "kick_2", 0.22)
        else:
            cymbal, k = ("ride_soft", 0.17) if quiet else ("ride", 0.42)
            for i in range(4):
                if not (first == 0 and i == 0):
                    hit(b + i, cymbal, k * (1.12 if i % 2 else 0.95))
                if i % 2 and dice.random() < 0.93:
                    hit(b + i + 0.5, cymbal, k * 0.72)
                if i % 2:
                    hit(b + i, "hat_foot", 0.34), hit(b + i, "snare_soft" if big else "side_stick", 0.24 if big else 0.0)
                hit(b + i, "kick_soft" if i % 2 else "kick_2", 0.24)
        if not quiet and feel != "head":  # The left hand talks to the soloist.
            for at in (0.5, 1.5, 2.5, 3.5):
                if dice.random() < (0.28 if big else 0.2):
                    hit(b + at, "snare_soft", dice.uniform(0.12, 0.3))
            if dice.random() < 0.12:
                hit(b + 3.5, "kick", 0.45)
        if left == 1 and not quiet:
            shape = int(dice.integers(3))
            if shape == 0:
                for i in range(3):
                    hit(b + 3 + i / 3, "snare", 0.32 + 0.08 * i)
            elif shape == 1:
                for i, n in enumerate(("snare", "tom_high", "tom_mid", "tom_low")):
                    hit(b + 2 + i * 0.5, n, 0.42)
            else:
                hit(b + 2.5, "snare", 0.45), hit(b + 3.5, "kick", 0.6), hit(b + 3.5, "snare", 0.5)


DRUM_WORDS = [  # One bar each, for solos.
    [(0, "snare", .5), (0.5, "snare", .3), (1, "tom_high", .5), (1.5, "snare", .3), (2, "tom_mid", .5), (2.5, "tom_mid", .4), (3, "tom_low", .6), (3.5, "kick", .6)],
    [(0, "rim", .5), (0.5, "snare", .25), (1, "snare", .3), (1.5, "rim", .55), (2, "snare", .25), (2.5, "snare", .3), (3, "rim", .55), (3.5, "snare", .3)],
    [(0, "snare", .5), (1 / 3, "snare", .3), (2 / 3, "snare", .3), (1, "tom_high", .5), (4 / 3, "tom_high", .4), (5 / 3, "tom_high", .4), (2, "tom_mid", .5), (7 / 3, "tom_mid", .4), (8 / 3, "tom_mid", .4), (3, "tom_low", .6), (10 / 3, "tom_low", .5), (11 / 3, "tom_low", .5)],
    [(0, "kick", .7), (0, "crash", .5), (1, "snare", .4), (1.5, "snare", .5), (2.5, "tom_low", .6), (3, "kick", .6), (3.5, "snare", .55)],
    [(0, "tom_low", .6), (0.5, "tom_low", .4), (1, "tom_mid", .5), (1.5, "tom_low", .4), (2, "tom_high", .55), (2.5, "tom_low", .4), (3, "snare", .6), (3.5, "tom_low", .4)],
    [(0.5, "snare", .5), (1, "kick", .6), (1.5, "snare", .5), (2, "kick", .6), (2.5, "tom_mid", .55), (3, "tom_mid", .45), (3.5, "tom_low", .6)],
]


def _drum_solo(score, hit, bar, first, section, brushes):
    b, dice = bar * 4, score.dice
    if brushes:
        shapes = [[(0, .3), (0.5, .18), (1, .26), (1.5, .16), (2, .3), (7 / 3, .2), (8 / 3, .2), (3, .3), (3.5, .2)], [(0, .3), (1 / 3, .18), (2 / 3, .2), (1, .3), (1.5, .25), (2.5, .3), (3, .2), (10 / 3, .24), (11 / 3, .3)]]
        for at, k in shapes[bar % 2]:
            hit(b + at, ("brush_1", "brush_2", "brush_3", "brush_4")[int(dice.integers(4))], k)
        hit(b, "sweep", 0.16), hit(b + 1, "sweep", 0.2), hit(b + 2, "sweep", 0.16), hit(b + 3, "sweep", 0.2), hit(b + 1, "hat_foot", 0.2), hit(b + 3, "hat_foot", 0.2)
        return
    hit(b + 1, "hat_foot", 0.4), hit(b + 3, "hat_foot", 0.4)
    if section["feel"] == "street":  # A parade: bass drum and a rolling snare.
        for at in (0, 1.5, 2.5) if bar % 2 == 0 else (0, 2, 3):
            hit(b + at, "kick", 0.7)
        for i in range(8):
            hit(b + i * 0.5, "snare", (0.5 if i in (0, 3, 6) else 0.24) * (1 if bar % 2 == 0 else 1.05))
        for i in range(4):
            hit(b + 3 + i * 0.25, "snare", 0.2 + 0.06 * i)
        if first == 3:
            hit(b, "crash", 0.45)
        return
    word = DRUM_WORDS[(bar * 5 + len(score.id)) % len(DRUM_WORDS)] if first % 2 == 0 or first < 8 else DRUM_WORDS[(bar * 3 + 2) % len(DRUM_WORDS)]
    for at, name, k in word:
        hit(b + at, name, k * 1.15)
    for i in range(4):
        hit(b + i, "kick_soft", 0.2)


# ---------------------------------------------------------------- Sounding the notes

LOUD = {"piano": 0.88, "bass": 1.1, "drums": 0.78, "guitar": 0.64, "trumpet": 0.92, "tenor": 1.0, "clarinet": 0.98, "trombone": 0.98}
ROOMS = {"piano": 0.10, "bass": 0.03, "drums": 0.07, "guitar": 0.08, "trumpet": 0.15, "tenor": 0.13, "clarinet": 0.14, "trombone": 0.15}
FEEL = {"piano": (0.0, 0.005), "bass": (-0.004, 0.004), "drums": (0.0, 0.003), "guitar": (0.0, 0.004), "trumpet": (0.012, 0.007), "tenor": (0.018, 0.008), "clarinet": (0.010, 0.006), "trombone": (0.016, 0.008)}
VIBRATO = {"trumpet": (5.6, 0.16), "tenor": (5.2, 0.24), "clarinet": (5.7, 0.11), "trombone": (5.3, 0.2)}


def bend_for(part, seconds, marks, dice):
    """How a horn's pitch moves over a note, as semitones over time."""
    speed, deep = VIBRATO[part]
    speed *= dice.uniform(0.95, 1.05)
    phase, drift = dice.uniform(0, 6.28), dice.uniform(-0.05, 0.05)
    wait = 0.28 if seconds > 0.7 else 9.0
    if "~" in marks:
        deep, wait = deep * 2.2, 0.12
    scoop = {"trombone": 2.6, "tenor": 1.4, "trumpet": 1.0, "clarinet": 1.6}[part] if "/" in marks else dice.uniform(0.0, 0.25)
    slide = {"trombone": 0.16, "clarinet": 0.12}.get(part, 0.08) if "/" in marks else 0.03
    fall = min(0.28, seconds * 0.45) if "^" in marks else 0.0

    def bend(t):
        out = drift - scoop * np.exp(-t / (slide / 3))
        out = out + deep * np.clip((t - wait) / 0.35, 0, 1) * np.sin(2 * np.pi * speed * t + phase)
        if fall:
            out = out - 5.5 * np.clip((t - seconds + fall) / fall, 0, 1.6) ** 1.7
        return out

    return bend


def sound_horn(score, part, out):
    """One line, one breath at a time: notes that touch are slurred, off the beat onto it as they tongue it."""
    notes, dice = sorted(score.notes[part], key=lambda q: q[0]), np.random.default_rng(zlib.crc32((score.id + part).encode()))
    kept = []
    for q in notes:  # One note at a time.
        if kept and q[0] < kept[-1][0] + 0.05:
            continue
        if kept and kept[-1][0] + kept[-1][2] > q[0]:
            kept[-1] = kept[-1][:2] + [max(q[0] - kept[-1][0], 0.1)] + kept[-1][3:]
        kept.append(list(q))
    recorded = instrument(part)
    late, wander = FEEL[part]
    ending = -1.0
    for i, (beat, note, beats, loud, marks) in enumerate(kept):
        note = fit(note, *RANGE[part])
        start = score.time(beat) + late + dice.normal(0, wander)
        stop = score.time(beat + beats)
        after = kept[i + 1][0] if i + 1 < len(kept) else 1e9
        joined = after - (beat + beats) < 0.02
        before = i > 0 and beat - (kept[i - 1][0] + kept[i - 1][2]) < 0.02
        slurred = before and beat % 1 == 0 and kept[i - 1][0] % 1 != 0 and "/" not in marks and ">" not in marks
        if before and i > 0 and abs(note - kept[i - 1][1]) == 0:
            slurred = False
        length = stop - start
        if "'" in marks:
            length = min(length, 0.17)
        elif joined:
            length += 0.012
        elif beats >= 1:
            length -= 0.05
        length = max(length, 0.07)
        k = np.clip(loud + dice.normal(0, 0.03) + (0.03 if beat % 1 else 0.0), 0.12, 1.05)
        pad = "p" in marks
        x = play(recorded, note, length, 10 ** ((k - 0.8) * 26 / 20), bend_for(part, length, marks, dice), skip=0.075 if slurred else 0.0,
                 attack=0.05 if pad else 0.018 if slurred else 0.005, release=0.09 if pad or not joined else 0.03, bright=float(np.clip(0.35 + k * 0.75, 0.3, 1.0)))
        t = np.arange(len(x)) / RATE
        swell = 1 + 0.12 * np.sin(np.pi * np.clip(t / max(length, 0.3), 0, 1)) - (0.18 * np.clip((t - 0.15) / 0.5, 0, 1) if beats >= 2 and not pad else 0)
        x = x * swell
        if "^" in marks:
            x *= np.clip(1 - np.clip((t - length * 0.6) / (length * 0.5 + 0.05), 0, 1), 0, 1) ** 0.7
        if part == "trombone" and score.id == "st_louis_blues" and score.section_at(int(max(beat, 0) // 4))["id"] == "first_solos" and score.solo_at(int(beat // 4)) == "trombone":
            x = plunger(x, t, length)
        if part == "trumpet" and score.section_at(int(max(beat, 0) // 4))["id"] in ("bridge", "tango"):
            x = 1.05 * filt(filt(x, 420), None, 3600) + 0.65 * filt(x, 1100, 2300)
        put(out, start, x)
        ending = start + length


def plunger(x, t, length):
    """A rubber plunger over the bell: shut, then open. Wah."""
    shut = 1.3 * filt(x, 280, 750)
    open_ = np.clip((t - 0.05) / min(0.16, length * 0.5), 0, 1)
    open_ = open_ * (1 - 0.6 * np.clip((t - length * 0.75) / (length * 0.3), 0, 1))
    return 0.8 * (shut * (1 - open_) + (x + 0.5 * filt(x, 700, 1500)) * open_)


def put(out, seconds, x):
    i = max(int(round(seconds * RATE)), 0)
    n = min(len(x), len(out) - i)
    if n > 0:
        out[i:i + n] += x[:n]


def sound_plucked(score, part, out):
    dice, recorded = np.random.default_rng(zlib.crc32((score.id + part).encode())), instrument(part)
    late, wander = FEEL[part]
    notes = sorted(score.notes[part], key=lambda q: q[0])
    jitter = {}
    for i, (beat, note, beats, loud, marks) in enumerate(notes):
        together = jitter.setdefault(round(beat, 2), dice.normal(0, wander))
        start = score.time(beat) + late + together + dice.uniform(0, 0.003)
        length = max(score.time(beat + beats) - start, 0.06)
        note = fit(note, *RANGE[part]) if part != "guitar" or "c" not in marks else note
        k = np.clip(loud + dice.normal(0, 0.025), 0.1, 1.05)
        if part == "bass":
            after = next((q[0] for q in notes[i + 1:] if q[0] > beat + 0.05), beat + beats)
            length = min(score.time(min(after, beat + max(beats, 0.9))) - start, 2.6)
            x = play(recorded, note, max(length, 0.1), 10 ** ((k - 0.8) * 20 / 20), None, attack=0.002, release=0.05, bright=min(0.5 + k * 0.5, 1.0))
            x = x + 0.25 * filt(x, 700, 2400)  # The finger, so that it's heard through the band.
        elif part == "guitar":
            solo = "c" not in marks
            x = play(recorded, note, length, 10 ** ((k - 0.8) * 24 / 20) * (2.3 if solo else 1.0), (lambda t: 0.1 * np.sin(2 * np.pi * 5 * t) * np.clip((t - 0.2) * 4, 0, 1)) if solo else None, attack=0.0015, release=0.05 if solo else 0.045)
        else:
            x = play(recorded, note, min(length, 5.0), 10 ** ((k - 0.8) * 34 / 20), None, attack=0.001, release=0.12, bright=float(np.clip(0.25 + k, 0.3, 1.0)))
        put(out, start, x)
    if part == "guitar":  # A carved top and a small valve amplifier.
        out[:] = np.tanh(filt(filt(out, 95), None, 3800) * 2.2) / 2.2
        out += 0.4 * filt(out, 500, 1200)


def sound_drums(score, out):
    kit, dice = rec.drums(), np.random.default_rng(5)
    gain = {"kick": 1.0, "kick_2": 0.9, "kick_soft": 0.9, "snare": 0.62, "snare_soft": 0.55, "side_stick": 0.6, "rim": 0.6, "tom_high": 0.9, "tom_mid": 0.9, "tom_low": 1.0, "crash": 0.42, "crash_soft": 0.42,
            "ride": 0.5, "ride_soft": 0.36, "ride_shoulder": 0.45, "ride_bell": 0.4, "hat": 0.42, "hat_soft": 0.45, "hat_foot": 0.5, "sweep": 0.7}
    for beat, name, _, loud, _ in sorted(score.notes["drums"], key=lambda q: q[0]):
        if loud <= 0:
            continue
        x = kit[name]
        if score.tune.get("brushes"):
            loud *= 1.7
        if dice.random() < 0.7:  # No two hits quite alike.
            x = np.interp(np.arange(0, len(x) - 1, dice.uniform(0.985, 1.015)), np.arange(len(x)), x)
        if loud < 0.35 and "ride" not in name:
            x = filt(x, None, 3500 + 22000 * loud, 1)
        put(out, score.time(beat) + dice.normal(0, FEEL["drums"][1]), x * loud * gain.get(name, 0.6))


def room(x, wet):
    """A small room with velvet in it."""
    dice = np.random.default_rng(9)
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    tail = filt(filt(dice.normal(size=n), 180), None, 3600) * np.exp(-t * 11) * np.clip(t / 0.012, 0, 1)
    tail /= np.sqrt(np.sum(tail ** 2))
    for at, k in ((0.011, 0.5), (0.017, -0.38), (0.026, 0.3), (0.037, 0.22)):
        tail[int(at * RATE)] += k
    return x + wet * fftconvolve(x, tail)[: len(x)]


def arrange(tune):
    score = Score(tune)
    written(score)
    play_backs(score)
    for how in (play_bass, play_guitar, play_piano, play_drums):
        how(score)
    return score


def record(score):
    stems = {}
    for part in PARTS:
        out = np.zeros(int(round(score.seconds * RATE / 441)) * 441)
        if part in HORNS:
            sound_horn(score, part, out)
        elif part == "drums":
            sound_drums(score, out)
        else:
            sound_plucked(score, part, out)
        stems[part] = room(filt(out, 30), ROOMS[part]) * LOUD[part]
    return stems


def write_ogg(path, x, rate=OUT_RATE, quality=1.0):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, rate, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)


def finish(score, stems):
    whole = sum(stems.values())
    rms = np.sqrt(np.mean(whole ** 2))
    up = min(0.115 / rms, 1.0 / np.percentile(np.abs(whole), 99.998))
    for part, x in stems.items():
        x = resample_poly(x * up, 320, 441)
        x = np.where(np.abs(x) > 0.7, np.sign(x) * (0.7 + 0.29 * np.tanh((np.abs(x) - 0.7) / 0.29)), x)
        n = int(0.8 * OUT_RATE)
        x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
        write_ogg(OUT / f"{score.id}_{part}.ogg", x, quality=2 if part == "drums" else 1.0)


def about(score):
    """What the game needs to know of a tune."""
    tune = score.tune
    return {
        "title": tune["title"], "composer": tune["composer"], "year": tune["year"], "ours": tune.get("ours", False), "tempo": tune["tempo"], "key": tune["key"], "bars": len(score.bars),
        "seconds": round(int(round(score.seconds * RATE / 441)) * 0.01, 3), "swing": tune["swing"],
        "beats": [round(float(t), 4) for t in score.times],
        "chords": [[[at, name] for at, name in bar] for bar in score.bars],
        "sections": [{"id": s["id"], "name": s["name"], "bar": s["bar"], "bars": s["bars"], "lead": s["lead"], "solos": s["solos"]} for s in score.sections],
        "words": [[[round(b, 3), round(n, 3), q, w] for b, n, q, w in words] for words in verses(tune)],
        "melody": sorted([round(q[0], 3), round(q[2], 3), q[1]] for q in melody(score)),
    }


def melody(score):
    for section in score.sections:
        lead = section["lead"] or (section["solos"][0]["part"] if len(section["solos"]) == 1 else "")
        if section["id"] in ("verse", "tango", "chorus", "head", "out", "last", "breaks", "riff", "riff_out", "riff_last", "first", "bridge") and lead:
            a, b = section["bar"] * 4, (section["bar"] + section["bars"]) * 4
            yield from (q for q in score.notes[lead] if a - 1.6 <= q[0] < b and not q[4].count("p"))


def chords():
    """Every chord's notes, so that the game needs no theory."""
    names = {name for tune in TUNES for _, _, form, _ in tune["sections"] for bar in changes(form) for _, name in bar}
    return {n: {"root": chord(n)["root"], "tones": chord(n)["tones"], "scale": chord(n)["scale"]} for n in sorted(names)}


# ---------------------------------------------------------------- Single notes

def single_notes():
    """Every third note of each instrument, for playing live. Horns are held for the time recorded; the game lets them go."""
    spans = {"bass": (28, 57), "guitar": (41, 80), "trumpet": (52, 85), "tenor": (44, 77), "clarinet": (50, 90), "trombone": (40, 73)}
    for part, (low, high) in spans.items():
        recorded = instrument(part)
        for note in range(low, high + 1, 3):
            dice = np.random.default_rng(note)
            seconds = 2.6 if part in HORNS else 1.9
            if part in HORNS:
                x = play(recorded, note, seconds, 1.0, bend_for(part, seconds, "", dice), release=0.35)
            else:
                x = play(recorded, note, seconds, 1.4 if part == "guitar" else 1.3, None, attack=0.0015, release=0.5)
                if part == "guitar":
                    x = np.tanh(filt(filt(x, 95), None, 3800) * 2.2) / 2.2
            x = room(np.concatenate([x, np.zeros(RATE // 4)]), ROOMS[part]) * LOUD[part]
            x = resample_poly(x, 320, 441)
            write_ogg(OUT / f"note_{part}_{note}.ogg", x * 0.34 / (np.sqrt(np.mean(x[1600:OUT_RATE] ** 2)) + 1e-9) * (0.45 if part in HORNS else 0.35), quality=1.5)
    for note in range(48, 80, 3):
        write_ogg(OUT / f"note_voice_{note}.ogg", resample_poly(hum(note, 2.8), 320, 441) * 0.3, quality=1.5)
    kit = rec.drums()
    for name in ("snare", "snare_soft", "rim", "side_stick", "kick", "tom_high", "tom_mid", "tom_low", "ride", "ride_bell", "crash", "hat", "hat_foot", "hat_splash", "brush_1", "sweep"):
        x = room(np.concatenate([kit[name], np.zeros(RATE // 5)]), 0.07)
        write_ogg(OUT / f"hit_{name}.ogg", resample_poly(x, 320, 441) * (0.5 if name.startswith(("ride", "crash", "hat")) else 0.75), quality=2)


def hum(note, seconds):
    """Somebody singing "oo" with a shut-in, warm voice: a buzz through the shape of a mouth."""
    n = int(seconds * RATE)
    t, dice = np.arange(n) / RATE, np.random.default_rng(note)
    wobble = 0.28 * np.sin(2 * np.pi * 5.3 * t + 1) * np.clip((t - 0.3) / 0.5, 0, 1) + 0.04 * filt(dice.normal(size=n), None, 3) * 30 - 0.6 * np.exp(-t * 28)
    pitch = rec.hertz(note + np.clip(wobble, -1, 1))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    x, base = np.zeros(n), rec.hertz(note)
    for k in range(1, int(5200 / base)):
        f = base * k
        shape = sum(g / (1 + ((f - c) / w) ** 2) for c, w, g in ((370, 110, 1.0), (780, 130, 0.42), (2450, 200, 0.05), (3300, 260, 0.04)))
        x += shape * np.sin(k * phase + dice.uniform(0, 6.28)) / k ** 0.35
    breath = filt(dice.normal(size=n), 500, 3000) * 0.03 * np.max(np.abs(x))
    x = (x + breath) * np.clip(t / 0.09, 0, 1) * np.clip((seconds - t) / 0.4, 0, 1)
    return room(x / np.max(np.abs(x)), 0.14)


# ---------------------------------------------------------------- Checking

def crackle(seconds=6.0):
    """The surface of an old record: a soft hiss with ticks in it, one loud one each time round."""
    dice = np.random.default_rng(44)
    n = int(seconds * 32000)
    x = np.fft.irfft(np.fft.rfft(dice.normal(0, 1, n)) * (lambda f: (f > 300) * (f < 5000) / np.sqrt(np.maximum(f, 300)))(np.fft.rfftfreq(n, 1 / 32000)), n)
    x *= 0.012 / np.sqrt(np.mean(x ** 2))
    tick = np.exp(-np.arange(200) / 18.0) * np.sin(np.arange(200) * 0.55)
    for at, loud in [*((dice.integers(0, n), dice.exponential(0.05)) for _ in range(int(seconds * 26))), *((int((k + 0.3) * 32000 * 0.75), 0.3) for k in range(int(seconds / 0.75)))]:
        x[(at + np.arange(200)) % n] += tick * loud * dice.choice([-1, 1])
    write_ogg(ROOT / "art/sounds/loop_jazz_band_crackle.ogg", np.clip(x, -0.8, 0.8).astype("float32"))


def check():
    book = json.loads((ROOT / "data/jazz_club/tunes.json").read_text())["tunes"]
    size = sum(f.stat().st_size for f in OUT.glob("*.ogg")) / 1e6
    for tune in TUNES:
        score, mix, lengths, levels = arrange(tune), 0, set(), {}
        stems = {}
        for part in PARTS:
            x, rate = soundfile.read(OUT / f"{tune['id']}_{part}.ogg")
            stems[part] = x
            lengths.add((len(x), rate))
            loud = rec.levels(x, rate // 10)
            levels[part] = (round(20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9), 1), round(20 * np.log10(np.percentile(loud, 90)), 1), round(float(np.abs(x).max()), 2))
            mix = mix + x
        print(f"\n{tune['id']}: {lengths}, {len(x) / rate:.2f} s, says {book[tune['id']]['seconds']}; mix peak {np.abs(mix).max():.2f}, rms {20 * np.log10(np.sqrt(np.mean(mix ** 2))):.1f} dB, last 10 ms {np.abs(mix[-320:]).max():.4f}")
        print("  rms, loud tenth, peak:", levels)
        for part in HORNS + ["bass"]:  # Does each horn sound the note that is written?
            right, tried, off = 0, 0, []
            notes = sorted(score.notes[part], key=lambda q: q[0])
            for q, after in zip(notes, notes[1:] + [[1e9]]):
                if after[0] - q[0] < 0.4 or q[2] < 0.45 or "^" in q[4]:
                    continue
                a, b = score.time(q[0]), score.time(q[0] + min(q[2], after[0] - q[0]))
                cut = stems[part][int((a + (b - a) * 0.35) * rate):int((a + (b - a) * 0.95) * rate)]
                if len(cut) < 1200:
                    continue
                tried += 1
                f = rec.pitch_of(resample_poly(cut, 441, 320), None, 35, 1700)
                if not f > 0:
                    continue
                cents = 1200 * np.log2(f / rec.hertz(fit(q[1], *RANGE[part])))
                cents = (cents + 600) % 1200 - 600
                right += abs(cents) < 60
                off.append(cents)
            print(f"  {part}: {right} of {tried} notes in tune, middle error {np.median(off):.0f} cents, spread {np.std([c for c in off if abs(c) < 60]):.0f}")
        # Is the beat where it is said to be? Compare the drums' starts with the beats.
        d = stems["drums"]
        e = np.diff(np.log(rec.levels(d, rate // 200) + 1e-4))
        times = np.array(book[tune["id"]]["beats"][:-8])
        near = [(np.argmax(e[int((t - 0.04) * 200):int((t + 0.05) * 200)]) - 8) * 5 for t in times[1:] if int((t + 0.05) * 200) < len(e)]
        print(f"  beats: drums start {np.median(near):.0f} ms from the beat, spread {np.std(near):.0f}")
    print(f"\nall files {size:.1f} MB")


def main():
    asked = [a for a in sys.argv[1:] if not a.startswith("-")]
    if "--check" in sys.argv:
        check()
        return
    path = ROOT / "data/jazz_club/tunes.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    book = {"chords": chords(), "tunes": {}}
    for tune in TUNES:
        score = arrange(tune)
        book["tunes"][tune["id"]] = about(score)
        if (not asked and "--data" not in sys.argv) or tune["id"] in asked:
            print(tune["id"], len(score.bars), "bars", round(score.seconds, 1), "s", flush=True)
            finish(score, record(score))
    path.write_text(json.dumps(book, separators=(",", ":"), ensure_ascii=False).replace('"sections"', '\n"sections"').replace('"chords":[', '\n"chords":[').replace('"words"', '\n"words"').replace('"melody"', '\n"melody"').replace('"beats"', '\n"beats"').replace('},"', '},\n"') + "\n")
    if (not asked and "--data" not in sys.argv) or "notes" in asked:
        single_notes()
        crackle()


if __name__ == "__main__":
    main()
