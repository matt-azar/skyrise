#!/usr/bin/env python3
"""Makes the sounds of the gymnastics and climbing hall, and the two tapes for floor routines.

  tools/audio/gym_hall.py          Make whatever is missing
  tools/audio/gym_hall.py NAME     Make these again
"""
import sys

import numpy as np

from synth import *


def tick(seconds, low, high, fade):
    return decay(band(noise(seconds), low, high), fade, 0.0004)


def thud(low, high, seconds, fade):
    return decay(sine(slide(high, low, seconds, 0.4), seconds), fade, 0.003)


def big(x, wet=0.16):
    return room(x, 1.3, wet, 3200)


def coil(pitch, seconds, count):
    """Many steel springs, each a little off, all at once."""
    out = silence(seconds)
    for i in range(count):
        start = dice.uniform(0, 0.03)
        out += mix(seconds, (start, ring(pitch * dice.uniform(0.75, 1.5), [(1, 1, 0.16), (2.31, 0.6, 0.1), (3.9, 0.35, 0.06)], seconds - 0.05), 1.0 / count))
    return out


def gym_hall_grab():
    return big(mix(0.3, (0, tick(0.12, 300, 2600, 0.045), 0.9), (0, thud(90, 170, 0.12, 0.06), 0.6), (0.02, tick(0.1, 2500, 7000, 0.05), 0.2)), 0.08)


def gym_hall_brush():
    return shape(band(noise(0.22), 1500, 6000), 0.05, 0.12)


def gym_hall_slip():
    return big(shape(band(noise(0.35), 700, 4200) * (1 + 0.5 * sine(38, 0.35)), 0.01, 0.2), 0.1)


def gym_hall_clip():
    return big(mix(0.5, (0, ring(2300, METAL, 0.3), 0.5), (0, tick(0.02, 2000, 9000, 0.006), 0.8), (0.11, ring(2900, METAL, 0.3), 0.6), (0.11, tick(0.02, 2500, 9000, 0.005), 0.9)), 0.1)


def gym_hall_bell():
    return room(ring(1480, BELL, 2.6) + 0.5 * np.concatenate([silence(0.19), ring(1484, BELL, 2.41)]) + 0.3 * np.concatenate([silence(0.36), ring(1478, BELL, 2.24)]), 1.6, 0.25, 6000)


def loop_gym_hall_belay():
    t = times(2.4)
    clicks = silence(2.4)
    for i in range(int(2.4 * 20)):
        clicks += mix(2.4, (i / 20, tick(0.02, 1500, 6000, 0.007), 0.5 + 0.1 * (i % 3)))
    return seamless(band(noise(2.4), 200, 1100) * 0.3 * (1 + 0.3 * np.sin(2 * np.pi * 10 * t)) + clicks, 0.4)


def gym_hall_bed_down():
    return big(mix(0.7, (0, thud(48, 95, 0.4, 0.22), 1.0), (0, tick(0.18, 150, 1200, 0.08), 0.5), (0.01, coil(520, 0.6, 24), 0.55)), 0.12)


def gym_hall_bed_up():
    zip_up = band(noise(0.3), 400, 2600) * np.linspace(0.2, 1, int(0.3 * RATE)) ** 2
    return big(mix(0.8, (0, shape(zip_up, 0.05, 0.08), 0.35), (0.12, coil(760, 0.6, 26), 0.8), (0.1, thud(70, 60, 0.25, 0.12), 0.6)), 0.12)


def gym_hall_mat():
    return big(mix(0.5, (0, thud(45, 105, 0.35, 0.16), 1.0), (0, tick(0.2, 120, 900, 0.09), 0.8), (0.03, shape(band(noise(0.3), 500, 2500), 0.02, 0.25), 0.12)), 0.14)


def gym_hall_whoosh():
    x = band(noise(0.6), 250, 1500) * np.sin(np.linspace(0, np.pi, int(0.6 * RATE))) ** 2
    return x + 0.4 * band(noise(0.6), 1200, 3600) * np.sin(np.linspace(0, np.pi, int(0.6 * RATE))) ** 5


def gym_hall_foam():
    grains = silence(0.8)
    for i in range(26):
        grains += mix(0.8, (dice.uniform(0, 0.5), shape(band(noise(0.09), 200, 1600), 0.02, 0.06), dice.uniform(0.2, 1)))
    return grains * np.linspace(1, 0.1, len(grains))


def gym_hall_bar():
    # A steel bar and its wires, bending.
    t = times(0.6)
    creak = np.sin(2 * np.pi * np.cumsum(230 + 60 * np.sin(2 * np.pi * 3 * t)) / RATE) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 46 * t))) * np.exp(-t * 9)
    return big(mix(0.7, (0, ring(178, [(1, 1, 0.4), (2.76, 0.7, 0.25), (5.4, 0.4, 0.14), (8.9, 0.2, 0.08)], 0.6), 0.7), (0.02, band(creak, 200, 2500), 0.5)), 0.12)


def gym_hall_strap():
    t = times(0.7)
    rate = 34 - 16 * t
    grain = np.maximum(np.sin(2 * np.pi * np.cumsum(rate) / RATE), 0) ** 8
    return big(shape(band(noise(0.7) * grain, 350, 1900) + 0.3 * band(noise(0.7) * grain, 1900, 5000), 0.08, 0.25), 0.1)


def gym_hall_rope_hand():
    t = times(0.4)
    grain = np.maximum(np.sin(2 * np.pi * 55 * t), 0) ** 4
    return big(mix(0.45, (0, tick(0.1, 250, 1800, 0.04), 0.7), (0.05, shape(band(noise(0.33) * grain[: int(0.33 * RATE)], 400, 2600), 0.05, 0.15), 0.9)), 0.08)


def gym_hall_rope_slide():
    return big(shape(band(noise(1.9), 500, 3200) * (1 + 0.4 * sine(slide(20, 70, 1.9), 1.9)), 0.15, 0.4), 0.1)


def gym_hall_knock():
    return big(mix(0.6, (0, ring(150, WOOD, 0.3), 1.0), (0, tick(0.05, 200, 1800, 0.02), 0.7), (0.2, ring(155, WOOD, 0.3), 0.8), (0.2, tick(0.05, 200, 1800, 0.02), 0.5)), 0.2)


def gym_hall_beam():
    return big(mix(0.35, (0, ring(105, [(1, 1, 0.12), (2.6, 0.4, 0.06), (4.9, 0.2, 0.03)], 0.3), 1.0), (0, tick(0.08, 200, 1300, 0.035), 0.6)), 0.09)


def gym_hall_board():
    return big(mix(0.6, (0, thud(75, 160, 0.3, 0.12), 1.0), (0, ring(240, WOOD, 0.25), 0.9), (0.01, coil(640, 0.4, 10), 0.35), (0.05, ring(215, WOOD, 0.25), 0.5)), 0.16)


def gym_hall_run():
    return big(mix(0.25, (0, thud(60, 120, 0.14, 0.07), 1.0), (0, tick(0.09, 300, 1800, 0.035), 0.5)), 0.1)


def gym_hall_roll():
    beats = [(0.05 + i * 0.13, thud(50, 90, 0.16, 0.09), 0.8 - 0.1 * i) for i in range(5)]
    return big(mix(1.0, *beats, (0, shape(band(noise(0.8), 200, 1300), 0.1, 0.4), 0.3)), 0.1)


def gym_hall_wood():
    return big(mix(0.3, (0, ring(310, WOOD, 0.2), 1.0), (0, tick(0.04, 300, 2500, 0.015), 0.5)), 0.12)


def gym_hall_chalk():
    x = silence(0.8)
    for i in range(7):
        x += mix(0.8, (0.02 + i * 0.09, shape(band(noise(0.1), 1200, 5200), 0.03, 0.05), 0.5 + 0.4 * (i % 2)))
    return x + mix(0.8, (0.05, ring(900, [(1, 1, 0.05), (2.2, 0.5, 0.03)], 0.1), 0.12))


def gym_hall_clap():
    return room(mix(0.4, (0, tick(0.08, 600, 3200, 0.022), 1.0), (0.004, tick(0.06, 1200, 5000, 0.014), 0.6), (0.012, shape(band(noise(0.35), 2000, 7000), 0.02, 0.3), 0.08)), 1.6, 0.3, 4500)


def gym_hall_card():
    return mix(0.3, (0, shape(band(noise(0.13), 1500, 6000), 0.06, 0.04), 0.4), (0.13, tick(0.05, 700, 5000, 0.012), 1.0), (0.13, ring(1250, WOOD, 0.1), 0.4))


def gym_hall_desk_bell():
    return room(mix(1.8, (0, tick(0.02, 2000, 8000, 0.005), 0.4), (0.01, ring(2650, [(1, 1, 1.3), (2.72, 0.35, 0.6), (5.2, 0.15, 0.25)], 1.7), 1.0)), 1.2, 0.2, 7000)


def gym_hall_tape_key():
    return mix(0.3, (0, tick(0.04, 500, 3500, 0.012), 1.0), (0, ring(420, WOOD, 0.15), 0.6), (0.07, tick(0.03, 900, 5000, 0.008), 0.6), (0.07, ring(900, METAL, 0.12), 0.15))


def gym_hall_tape_reel():
    flutter = [(0.45 + i * 0.045, tick(0.03, 1800, 6500, 0.012), 0.5 - 0.03 * i) for i in range(12)]
    return mix(1.3, (0, ring(700, METAL, 0.2), 0.3), (0, tick(0.04, 500, 4000, 0.015), 0.8), *flutter, (1.05, tick(0.04, 500, 4000, 0.012), 0.9), (1.05, ring(520, WOOD, 0.15), 0.6))


def gym_hall_hoop_drop():
    hits, at, gap = [], 0.0, 0.2
    while gap > 0.018:
        hits.append((at, ring(640, [(1, 1, 0.05), (2.4, 0.6, 0.03), (4.3, 0.3, 0.02)], 0.1), min(1, gap * 5)))
        at += gap
        gap *= 0.82
    return big(mix(1.3, *hits), 0.12)


def gym_hall_ribbon():
    x = band(noise(3.2), 900, 5200)
    t = times(3.2)
    return x * (0.25 + 0.75 * np.maximum(np.sin(2 * np.pi * 1.45 * t), 0) ** 2) * np.sin(np.pi * t / 3.2) ** 0.5


def gym_hall_club():
    return big(mix(0.2, (0, ring(480, [(1, 1, 0.05), (1.9, 0.6, 0.04), (3.4, 0.3, 0.02)], 0.15), 1.0), (0, tick(0.05, 400, 2800, 0.02), 0.8)), 0.08)


def gym_hall_clubs_fall():
    hits = [(dice.uniform(0, 0.55), ring(dice.uniform(380, 560), [(1, 1, 0.07), (1.9, 0.6, 0.05), (3.4, 0.3, 0.03)], 0.2), dice.uniform(0.3, 1)) for _ in range(9)]
    return big(mix(0.9, *hits), 0.14)


def gym_hall_box():
    return mix(0.5, (0, ring(980, METAL, 0.12), 0.3), (0, tick(0.03, 800, 5000, 0.01), 0.9), (0.04, shape(band(sine(slide(820, 990, 0.3), 0.3) ** 3, 700, 4000), 0.05, 0.15), 0.12))


def chord_notes(root, quality):
    return [root + i for i in {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 10), "m7": (0, 3, 10), "M7": (0, 4, 11), "6": (0, 4, 9), "o": (0, 3, 6)}[quality]]


def gym_hall_music_floor():
    """Floor, No. 2. A brisk rag in F for upright piano, brushes and bass, by nobody else."""
    F, G, A, Bb, C, D = 53, 55, 57, 58, 60, 62
    a_chords = [(F, ""), (F, ""), (D, "7"), (D, "7"), (G, "7"), (C - 12, "7"), (F, "6"), (C - 12, "7")]
    a_end = a_chords[:4] + [(G, "7"), (C - 12, "7"), (F, ""), (F, "")]
    b_chords = [(Bb, ""), (Bb, ""), (F, ""), (F, ""), (G, "7"), (G, "7"), (C - 12, "7"), (C - 12, "7")]
    # Tunes in eighths, two bars of four beats to a line. None is a rest, "-" holds.
    a_tune = [
        [77, 76, 77, 81, "-", 77, 72, "-", 74, 77, "-", 81, 84, "-", 81, "-"],
        [78, 81, "-", 84, "-", 81, 78, 74, 78, "-", 81, "-", 84, 86, 84, 81],
        [83, "-", 79, 83, "-", 86, 83, 79, 82, "-", 79, 76, "-", 72, 74, 76],
        [77, "-", 74, 77, "-", 81, 79, 77, 76, 79, 82, 79, 76, "-", None, None]]
    a_close = a_tune[:3] + [[77, 81, 84, 89, "-", 84, 81, 84, 77, "-", None, 72, 77, "-", None, None]]
    b_tune = [
        [74, "-", 77, 82, "-", "-", 81, 82, 86, "-", 82, "-", 77, "-", 74, "-"],
        [72, "-", 77, 81, "-", "-", 80, 81, 84, "-", 81, "-", 77, "-", 72, "-"],
        [71, "-", 74, 79, "-", "-", 78, 79, 83, "-", 79, "-", 77, "-", 74, "-"],
        [72, 76, 79, 82, 84, "-", 88, "-", 91, "-", 88, 84, 82, 79, 76, 74]]
    form = [(a_chords, a_tune, 0), (a_end, a_close, 0), (b_chords, b_tune, 0), (a_end, a_close, 0), (b_chords, b_tune, 0), (a_chords, a_tune, 2), (a_end, a_close, 2)]
    tempo, beat, right, left, low, drums = 176, 0.0, [], [], [], []
    for chords, tune, lift in form:
        for bar, (root, quality) in enumerate(chords):
            notes = chord_notes(root + lift, quality)
            for half in (0, 2):
                bottom = root + lift - 12 + (7 if half else 0)
                bottom = bottom - 12 if bottom > 50 else bottom
                low.append((beat + bar * 4 + half, bottom, 0.9, 0.75))
                left.append((beat + bar * 4 + half, bottom, 0.8, 0.5))
                left += [(beat + bar * 4 + half + 1, n, 0.4, 0.34) for n in notes]
        for line, eighths in enumerate(tune):
            for i, note in enumerate(eighths):
                if isinstance(note, int):
                    long = 1
                    while i + long < 16 and eighths[i + long] == "-":
                        long += 1
                    at = beat + line * 8 + i / 2
                    loud = 0.62 + (0.14 if i % 4 == 0 else 0) + dice.uniform(-0.04, 0.04)
                    right.append((at, note + lift, long / 2 * 0.92, loud))
                    if long >= 2 and note + lift > 76:
                        right.append((at, note + lift - 12, long / 2 * 0.9, loud * 0.5))
        beat += 32
    # The ending: up the keyboard, and stuck.
    for i, note in enumerate((67, 70, 74, 79, 82, 86, 91)):
        right.append((beat + i / 2, note, 0.5, 0.6 + i * 0.03))
    for at in (4.0, 5.0):
        right += [(beat + at, n, 0.3 if at == 4 else 1.6, 0.85) for n in (79, 83, 86, 91)]
        left += [(beat + at, n, 0.3 if at == 4 else 1.6, 0.8) for n in (31, 43, 55, 59)]
    total = beat + 9
    length = total * 60 / tempo
    strip = play(piano, right, tempo, total) * 0.9 + play(piano, left, tempo, total) * 0.62 + play(bass, low, tempo, total) * 0.4
    for i in range(int(beat)):
        drums.append((i * 60 / tempo, brush(0.1, 0.16 if i % 2 else 0.07), 1.0))
    strip += mix(length + 1, *drums)[: len(strip)]
    return old_tape(room(strip, 0.7, 0.16, 5000))


def old_tape(x):
    t = np.arange(len(x)) / RATE
    wow = np.interp(t + 0.0011 * np.sin(2 * np.pi * 0.55 * t) + 0.00016 * np.sin(2 * np.pi * 7.3 * t), t, x)
    wow = band(wow, 110, 6800)
    return wow / np.max(np.abs(wow)) + band(noise(len(x) / RATE + 0.01)[: len(x)], 1500, 7000) * 0.006


def gym_hall_music_ribbon():
    """Ribbon. A slow waltz in A flat for vibraphone, electric piano and strings, our own."""
    Ab, Bb, C, Db, Eb, F = 56, 58, 60, 61, 63, 65
    first = [(Ab, "M7"), (F - 12, "m7"), (Db, "M7"), (Eb, "7"), (C, "m7"), (F - 12, "m7"), (Bb, "m7"), (Eb, "7")]
    last = first[:6] + [(Eb, "7"), (Ab, "6")]
    bridge = [(Db, "M7"), (Db, "m7"), (C, "m7"), (F - 12, "7"), (Bb, "m7"), (Bb, "7"), (Eb, "7"), (Eb, "7")]
    # (beat in the bar, note, beats)
    a = [[(0, 72, 2), (2, 75, 1)], [(0, 80, 2.5), (2.5, 79, .5)], [(0, 77, 2), (2, 72, 1)], [(0, 73, 3)], [(0, 75, 2), (2, 79, 1)], [(0, 84, 2), (2, 80, 1)], [(0, 77, 1), (1, 80, 1), (2, 82, 1)], [(0, 79, 3)]]
    a2 = a[:6] + [[(0, 82, 1), (1, 79, 1), (2, 73, 1)], [(0, 72, 3)]]
    c = [[(0, 77, 1.5), (1.5, 80, .5), (2, 84, 1)], [(0, 82, 2), (2, 80, 1)], [(0, 79, 1.5), (1.5, 75, .5), (2, 79, 1)], [(0, 81, 3)], [(0, 82, 1.5), (1.5, 77, .5), (2, 73, 1)], [(0, 74, 2), (2, 77, 1)], [(0, 79, 1), (1, 82, 1), (2, 85, 1)], [(0, 87, 3)]]
    tempo, beat, lead, comp, low, pad = 126, 0, [], [], [], []
    for turn, (chords, tune) in enumerate([(first, a), (last, a2), (bridge, c), (last, a2), (bridge, c), (last, a2)]):
        for bar, ((root, quality), notes) in enumerate(zip(chords, tune)):
            at = beat + bar * 3
            tones = chord_notes(root, quality)
            low.append((at, root - 24 if root > 55 else root - 12, 2.6, 0.7))
            comp += [(at + 1, n, 0.8, 0.34) for n in tones] + [(at + 2, n, 0.8, 0.28) for n in tones]
            if turn >= 2:
                pad += [(at, n + 12, 3, 0.2) for n in tones]
            lead += [(at + b0, n + (12 if turn == 5 and bar < 6 else 0), d, 0.6) for b0, n, d in notes]
        beat += 24
    for i, n in enumerate((68, 72, 75, 79, 84, 87)):
        lead.append((beat + i * 0.5, n, 4, 0.4))
    pad += [(beat, n, 6, 0.22) for n in (56, 63, 68, 72)]
    low.append((beat, 32, 5, 0.7))
    total = beat + 9
    strip = play(vibes, lead, tempo, total) * 0.75 + play(electric_piano, comp, tempo, total) * 0.55 + play(bass, low, tempo, total) * 0.5 + play(strings, pad, tempo, total) * 0.35
    return old_tape(room(strip, 1.4, 0.22, 5000))


def main():
    wanted = sys.argv[1:]
    for name in [n for n in globals() if n.startswith(("gym_hall_", "loop_gym_hall_"))]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), 0.45 if name.startswith("loop_") else 0.7, 2 if "music" in name else 1)
            print("made", name)


if __name__ == "__main__":
    main()
