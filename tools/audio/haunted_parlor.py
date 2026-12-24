#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's parlor and music room, and writes out Mademoiselle Odile's waltz.

  tools/audio/haunted_parlor.py            Make everything
  tools/audio/haunted_parlor.py haunted_parlor_rap   Make these again

The waltz and the quartet were composed for Skyrise. The waltz goes to
data/haunted_parlor_waltz.json for the piano, which plays it key by key, and
tools/assets/haunted_parlor.py draws the sheet music from the same score.
"""
import json
import re
import sys

from synth import *

BEAT = 0.44
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
STOPS_AFTER = 40 # Bars. The last page starts here.
STRIPS = 6 # Of two bars each.

# One bar of right hand each, as "note:beats".
TUNE = """E5:3|C6:2 B5:1|A5:2 F5:1|E5:3|D5:1 E5:1 F5:1|E5:2 C5:1|B4:1 C5:1 D5:1|E5:2 G#4:1
E5:3|C6:2 B5:1|D6:2 C6:1|A5:3|C6:1 B5:1 A5:1|E5:1 F5:1 G#5:1|A5:3|r:3
G5:1 E5:1 G5:1|C6:2 G5:1|F5:1 D5:1 F5:1|B5:2 F5:1|E5:1 G5:1 C6:1|E6:2 C6:1|D6:1 C6:1 A5:1|B5:3
G5:1 E5:1 G5:1|C6:2 G5:1|A5:1 F5:1 A5:1|D6:2 C6:1|C6:1 A5:1 E5:1|D5:1 F5:1 B5:1|G#5:3|r:1 B4:1 D5:1
E5:3|C6:2 B5:1|A5:2 F5:1|E5:3|D5:1 E5:1 F5:1|E5:2 C5:1|B4:1 C5:1 D5:1|E5:1 F5:1 G#5:1
A5:2 B5:1|C6:3|C6:1 D6:1 E6:1|F6:3|E6:2 C6:1|B5:1 C6:1 D6:1|C6:2 G5:1|A5:1 G5:1 F5:1|E5:1 F5:1 D5:1|E5:2 G#4:1|A4:1 C#5:1 E5:1|A5:3""".replace("\n", "|").split("|")
# The left hand: a low note, then a chord twice.
CHORDS = {
    "Am": ("A2", "C4+E4"), "AmE": ("E2", "A3+C4+E4"), "AmG": ("G2", "C4+E4"), "Dm": ("D3", "A3+D4+F4"), "DmF": ("F2", "A3+D4"), "F": ("F2", "A3+C4"),
    "E7": ("E2", "G#3+B3+D4"), "E7B": ("B2", "G#3+D4+E4"), "Bd": ("B2", "D4+F4"), "C": ("C3", "G3+C4+E4"), "CG": ("G2", "C4+E4"),
    "G7": ("G2", "F3+B3+D4"), "G7D": ("D3", "G3+B3+F4"), "D7": ("D3", "F#3+C4"), "G": ("G2", "B3+D4"), "A": ("A2", "C#4+E4"), "last": ("A1+A2", "")}
UNDER = """Am AmE F E7 Dm Am Bd E7 Am AmG Dm DmF AmE E7 Am AmE
C CG G7D G7 C Am D7 G C CG F Dm Am DmF E7 E7B
Am AmE F E7 Dm Am Bd stop
Am AmG F Dm AmE E7 C F Dm E7 A last""".split()
assert len(TUNE) == len(UNDER) == STOPS_AFTER + 2 * STRIPS

QUARTET = [
    "A5:3 G5:1|A#5:2 A5:1 G5:1|E5:3 F5:1|F5:4|D5:2 F5:2|A#5:3 A5:1|G5:2 E5:1 C#5:1|D5:4|C6:3 A5:1|G5:2 E5:2|D5:2 A#5:2|A5:2 G5:1 E5:1",
    "F4:4|D5:4|C#5:4|D5:2 A4:2|A#4:4|D5:4|C#5:2 A4:2|A4:4|F5:4|C5:4|A#4:4|C#5:4",
    "D4:4|A#3:4|G4:4|A3:4|F4:4|G4:4|E4:4|F4:4|A4:4|G4:4|G4:4|E4:4",
    "D3:2 D2:2|G2:4|C#3:4|D3:2 C3:2|A#2:4|G2:4|A2:4|D3:4|F2:4|E3:4|G2:4|A2:4"]


def midi(name):
    letter, sharp, octave = re.fullmatch(r"([A-G])(#?)(\d)", name).groups()
    return 12 * (int(octave) + 1) + STEP[letter] + bool(sharp)


def words(text):
    """(beat, beats, [notes]) of one bar."""
    at = 0.0
    for word in text.split():
        name, _, long = word.partition(":")
        yield at, float(long), [] if name == "r" else name.split("+")
        at += float(long)


def waltz():
    """The piano's score: when each bar starts, and notes as [start, length, midi, force]."""
    bars, notes, now = [], [], 0.0
    for i, (tune, under) in enumerate(zip(TUNE, UNDER)):
        beat = BEAT
        if i >= STOPS_AFTER: # She slows down once she knows where it goes.
            beat *= 1.0 + 0.055 * (i - STOPS_AFTER) if i < 51 else 2.0
        elif i % 8 == 7:
            beat *= 1.12
        loud = 0.5 + 0.1 * (16 <= i < 32) + 0.06 * (i % 8 in (1, 2)) + 0.14 * (STOPS_AFTER <= i < 46)
        bars.append(round(now, 3))
        for at, long, names in words(tune):
            for name in names:
                notes.append([now + at * beat, long * beat * 0.97, midi(name), loud * (1.08 if at == 0 else 1.0)])
        if under == "stop": # The bar where she has never known what comes next.
            notes.append([now, 2.6 * beat, midi("E2"), 0.34])
        else:
            low, high = CHORDS[under]
            for name in low.split("+"):
                notes.append([now, beat * (3 if high else 4), midi(name), 0.42])
            if high:
                for turn in (1, 2):
                    for name in high.split("+"):
                        notes.append([now + turn * beat, beat * 0.7, midi(name), 0.26])
            else:
                for k, name in enumerate(("E4", "A4", "C#5", "E5", "C#6")):
                    notes.append([now + 0.05 * k, beat * 4, midi(name), 0.36])
        now += 3 * beat
    notes.sort()
    kept, last = [], {}
    for note in notes: # A key has to come up before it can go down again.
        before = last.get(note[2])
        if before and before[0] + before[1] > note[0] - 0.03:
            before[1] = max(note[0] - before[0] - 0.03, 0.04)
        last[note[2]] = note
        kept.append(note)
    return {"title": "Waltz for an Empty House", "composer": "Mlle. Odile Garance", "year": 1902, "stops_after": STOPS_AFTER, "strips": STRIPS,
            "seconds": round(now + 1.5, 2), "bars": bars, "notes": [[round(a, 3), round(b, 3), c, round(d, 2)] for a, b, c, d in kept]}


# --- Instruments

def bowed(note, seconds, loud, body=(280, 460, 1100, 2700)):
    """A string under a bow, with a wooden box around it."""
    f, n = hertz(note), int((seconds + 0.25) * RATE)
    t = np.arange(n) / RATE
    wobble = 0.0045 * np.sin(2 * np.pi * 5.4 * t + dice.uniform(0, 6)) * np.clip((t - 0.25) / 0.5, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * (1 + wobble)) / RATE
    x = sum(np.sin(phase * k + k) / k for k in range(1, 22) if f * k < 9000)
    x = x + band(noise(n / RATE + 0.01)[:n], 1500, 6000) * 0.1
    y = x * 0.25
    for peak in body:
        y = y + band(x, peak * 0.82, peak * 1.22) * 0.9
    swell = np.minimum(t / 0.13, 1) * (0.78 + 0.22 * np.sin(np.pi * np.clip(t / max(seconds, 0.1), 0, 1)))
    return shape(y * swell * loud, 0.02, 0.24)


def boxed(note, seconds, loud):
    """One tooth of a music box."""
    f, t = hertz(note), times(1.9)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + 0.35 * np.sin(2 * np.pi * f * 2.01 * t) * np.exp(-t * 6) + 0.3 * np.sin(2 * np.pi * f * 5.42 * t) * np.exp(-t * 18)
    return shape(x * loud, 0.001, 0.4)


def harp(note):
    f, t = hertz(note), times(3.2)
    x = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + 0.0002 * k * k) * t) * np.exp(-t * (1.1 + 0.55 * k + f / 700)) * abs(np.sin(np.pi * k * 0.4)) / k ** 0.9 for k in range(1, 14) if f * k < 12000)
    return shape(x + mix(3.2, (0, decay(band(noise(0.04), 400, 2500), 0.02), 0.2)), 0.002, 0.8)


def haunted_parlor_harp_48(): return harp(48)
def haunted_parlor_harp_60(): return harp(60)
def haunted_parlor_harp_72(): return harp(72)
def haunted_parlor_harp_84(): return harp(84)


def haunted_parlor_violin(): return room(bowed(69, 1.1, 1.0, (300, 480, 1200, 3000)), 0.6, 0.15)
def haunted_parlor_cello(): return room(bowed(45, 1.3, 1.0, (110, 220, 420, 1500)), 0.6, 0.15)
def haunted_parlor_viola(): return room(bowed(60, 1.2, 1.0, (220, 380, 900, 2200)), 0.6, 0.15)


def loop_haunted_parlor_glass():
    """A wet finger on a rim, at A4."""
    n = 5.0
    x = sum(np.sin(2 * np.pi * 440 * k * times(n) + 0.1 * np.sin(2 * np.pi * 4 * times(n))) * w for k, w in ((1, 1), (2.0, 0.12), (2.756, 0.05), (4.0, 0.03)))
    return seamless(x * (0.8 + 0.2 * np.sin(2 * np.pi * 4.0 * times(n))) + band(noise(n), 2500, 7000) * 0.012, 1.0)


def haunted_parlor_drum():
    """A drum under black cloth."""
    return room(mix(1.4, (0, decay(sine(slide(92, 58, 1.2, 0.3), 1.2), 0.75), 1), (0, decay(band(noise(0.2), 80, 700), 0.07), 0.8)), 0.7, 0.2, 1200)


def loop_haunted_parlor_quartet():
    beat, total = 60 / 63, 48
    out = np.zeros(int(total * beat * RATE) * 2)
    bodies = [(300, 480, 1200, 3000), (300, 470, 1100, 2700), (220, 380, 900, 2200), (110, 220, 420, 1500)]
    for part, (line, body) in enumerate(zip(QUARTET, bodies)):
        now = 0.0
        for bar in line.split("|"):
            for at, long, names in words(bar):
                for name in names:
                    x = bowed(midi(name), long * beat, (0.62, 0.36, 0.34, 0.6)[part], body)
                    i = int((now + at) * beat * RATE) + int(dice.uniform(0, 0.03) * RATE)
                    out[i:i + len(x)] += x[: len(out) - i]
            now += 4
    half = len(out) // 2
    return echo_loop(out[:half] + out[half:], 1.1, 0.22, 3000)


def loop_haunted_parlor_box():
    """The first half of the waltz on a small steel comb, and a breath."""
    notes = [(i * 3 + at, midi(n) + 12, long, 0.6) for i, bar in enumerate(TUNE[:16]) for at, long, names in words(bar) for n in names]
    notes += [(i * 3 + k, midi(CHORDS[c][1].split("+")[k - 1]) + 12, 1, 0.28) for i, c in enumerate(UNDER[:15]) for k in (1, 2)]
    return play(boxed, notes, 60 / 0.5, 48)


def haunted_parlor_practice():
    """The waltz's first eight bars as wax remembers them."""
    score = waltz()
    end = score["bars"][8]
    x = silence(end + 1.6)
    for start, long, note, loud in score["notes"]:
        if start < end - 0.01:
            y = piano(note, long, loud)
            i = int(start * RATE)
            x[i:i + len(y)] += y[: len(x) - i]
    x = np.tanh(band(x / np.max(np.abs(x)), 380, 2600, 3) * 3)
    drift = np.interp(times(len(x) / RATE - 0.02) + 0.006 * np.sin(2 * np.pi * 1.9 * times(len(x) / RATE - 0.02)), np.arange(len(x)) / RATE, x)
    return drift + band(noise(len(drift) / RATE + 0.01), 500, 4000)[: len(drift)] * 0.02


# --- The parlor

def haunted_parlor_rap():
    return room(mix(0.4, (0, ring(150, WOOD, 0.3), 1), (0, ring(410, WOOD, 0.15), 0.5), (0, decay(band(noise(0.05), 200, 1800), 0.02), 0.7)), 0.4, 0.15, 1500)


def haunted_parlor_glide():
    x = band(noise(0.45), 250, 1500) * np.sin(np.linspace(0, np.pi, int(0.45 * RATE))) ** 0.7
    return x * (1 + 0.4 * sine(23, 0.45)[: len(x)])


def haunted_parlor_groan():
    """An old table leaning on two feet."""
    n = 1.6
    pitch = 90 + 45 * np.sin(np.linspace(0, 4, int(n * RATE))) + 14 * band(noise(n), high=8) * 30
    x = sum(sine(pitch * k, n) / k for k in (1, 2, 3, 5)) * (np.abs(sine(17, n)) ** 3 * 0.7 + 0.3)
    return shape(band(x, 120, 1800) + band(noise(n), 300, 1200) * 0.12, 0.15, 0.5)


def haunted_parlor_thump():
    return mix(0.6, (0, decay(sine(slide(95, 60, 0.4), 0.4), 0.25), 1), (0, ring(210, WOOD, 0.2), 0.7), (0.05, decay(band(noise(0.1), 200, 1600), 0.05), 0.5))


def jingles(count, length):
    return mix(length + 0.4, *[(dice.uniform(0, length) ** 1.4, ring(dice.uniform(5200, 8800), METAL, 0.3), dice.uniform(0.2, 0.7)) for _ in range(count)])


def haunted_parlor_jingle(): return jingles(26, 0.5)
def haunted_parlor_jingle_drop(): return mix(1.4, (0, decay(sine(230, 0.3), 0.12) + decay(band(noise(0.3), 200, 2000), 0.05), 1), (0, jingles(30, 0.7), 0.7), (0.32, jingles(12, 0.4), 0.4))
def haunted_parlor_clatter(): return mix(1.5, *[(at, ring(740, [(1, 1, 0.3), (1.51, 0.8, 0.25), (2.3, 0.6, 0.18), (3.6, 0.5, 0.1), (5.2, 0.4, 0.06)], 0.5), loud) for at, loud in ((0, 1), (0.24, 0.6), (0.4, 0.35), (0.5, 0.2))])
def haunted_parlor_bell(): return ring(2100, BELL, 1.4)
def haunted_parlor_lever(): return mix(0.5, (0, shape(band(noise(0.2), 300, 1800), 0.04, 0.04), 0.35), (0.19, ring(520, METAL, 0.2), 0.6), (0.19, ring(180, WOOD, 0.15), 0.8))
def haunted_parlor_slide(): return mix(0.6, (0, shape(band(noise(0.26), 900, 4500), 0.03, 0.04), 0.4), (0.26, ring(1250, METAL, 0.15), 0.5), (0.27, ring(600, WOOD, 0.1), 0.8))
def haunted_parlor_tick(): return mix(0.12, (0, ring(1750, WOOD, 0.09), 1), (0, decay(band(noise(0.03), 1200, 6000), 0.008), 0.6))
def haunted_parlor_scrape(): return shape(bowed(62, 0.16, 1.0)[: int(0.3 * RATE)] + band(noise(0.32), 1800, 7000)[: int(0.3 * RATE)] * 0.7, 0.01, 0.16)


def haunted_parlor_bellows():
    n = 2.4
    return shape(band(noise(n), 180, 900) * np.sin(np.linspace(0, np.pi, int(n * RATE))) + band(noise(n), 900, 2600) * 0.08, 0.3, 0.8)


def loop_haunted_parlor_ball():
    n = 9.0
    x = sum(sine(f, n, k) * (0.6 + 0.4 * sine(s, n, k)) * w for k, (f, w, s) in enumerate(((196, 1, 0.11), (294.4, 0.6, 0.23), (392.6, 0.4, 0.17), (587, 0.25, 0.31), (880.5, 0.12, 0.13))))
    return seamless(x + band(noise(n), 400, 1200) * 0.12, 2.0)


def loop_haunted_parlor_lantern():
    n = 5.0
    return seamless(band(noise(n), 1200, 5000) * (0.5 + 0.15 * sine(2.1, n)) + band(noise(n), 90, 300) * 0.3, 1.0)


def loop_haunted_parlor_crackle():
    n = 6.0
    pops = [(dice.uniform(0, n - 0.1), decay(band(noise(0.03), 900, 6000), dice.uniform(0.002, 0.008)), dice.uniform(0.15, 1) ** 2) for _ in range(150)]
    turn = sum(np.where(np.abs(times(n) % 0.375 - 0.1) < 0.012, 1, 0) * band(noise(n), 300, 1800) for _ in range(1))
    return seamless(mix(n, *pops) + band(noise(n), 600, 4500) * 0.14 + turn * 0.25, 0.75)


def haunted_parlor_applause():
    """A small audience in gloves."""
    n, claps = 5.5, []
    for hand in range(11):
        at, pace = dice.uniform(0.0, 0.7), dice.uniform(0.21, 0.29)
        last = dice.uniform(3.2, 4.9)
        while at < last:
            claps.append((at, decay(band(noise(0.09), 180, dice.uniform(700, 1300)), 0.04), dice.uniform(0.4, 0.9)))
            at += pace * dice.uniform(0.92, 1.08)
    x = mix(n, *claps)
    return room(x * np.interp(times(n)[: len(x)], [0, 0.8, 3.0, n], [0.5, 1, 0.9, 0.2]), 0.7, 0.35, 2000)


def main():
    wanted = sys.argv[1:]
    if not wanted:
        score = waltz()
        head = json.dumps({k: v for k, v in score.items() if k != "notes"})
        rows = ["  " + ", ".join(json.dumps(n) for n in score["notes"][i:i + 8]) for i in range(0, len(score["notes"]), 8)]
        (OUT.parents[1] / "data/haunted_parlor_waltz.json").write_text(head[:-1] + ', "notes": [\n' + ",\n".join(rows) + "\n]}\n")
        print("the waltz:", score["seconds"], "s,", len(score["notes"]), "notes")
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_parlor_" in name and (not wanted or name in wanted):
            save(name, made(), 0.7)
            print("made", name)


if __name__ == "__main__":
    main()
