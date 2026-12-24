#!/usr/bin/env python3
"""Makes the sounds of the makers' rooms behind the suite in art/sounds, and the waltz
they play for their guest: "The Blue Danube", Johann Strauss II, 1866, public domain.

  tools/audio/white_room_behind.py          Make whatever is missing
  tools/audio/white_room_behind.py NAME     Make these again
"""
import sys

from synth import *

D, A7, G = (50, (62, 66, 69)), (45, (61, 64, 67)), (43, (62, 67, 71))
# The first waltz: (note, beats) from its pickup, 32 bars. 0 is a rest.
TUNE = [(62, 1),
        (62, 1), (66, 1), (69, 1), (69, 2), (81, 1), (81, 1), (0, 1), (78, 1), (78, 1), (0, 1), (62, 1),
        (62, 1), (66, 1), (69, 1), (69, 2), (81, 1), (81, 1), (0, 1), (79, 1), (79, 1), (0, 1), (61, 1),
        (61, 1), (64, 1), (71, 1), (71, 2), (83, 1), (83, 1), (0, 1), (79, 1), (79, 1), (0, 1), (61, 1),
        (61, 1), (64, 1), (71, 1), (71, 2), (83, 1), (83, 1), (0, 1), (78, 1), (78, 1), (0, 1), (62, 1),
        (62, 1), (66, 1), (69, 1), (74, 2), (86, 1), (86, 1), (0, 1), (81, 1), (81, 1), (0, 1), (62, 1),
        (62, 1), (66, 1), (69, 1), (74, 2), (86, 1), (86, 1), (0, 1), (83, 1), (83, 1), (0, 1), (64, 1),
        (64, 1), (67, 1), (71, 1), (71, 3), (71, 1), (68, 1), (69, 1), (78, 3), (74, 2), (66, 1), (66, 2), (64, 1), (71, 2), (69, 1), (62, 2)]
CHORDS = [D] * 6 + [A7] * 8 + [D] * 8 + [G] * 5 + [D] * 2 + [A7] * 2 + [D]


def music_box(note, seconds, loud):
    f = hertz(note + 12)
    t = times(2.4)
    x = sum(np.sin(2 * np.pi * f * r * t) * w * np.exp(-t * d) for r, w, d in ((1, 1, 2.2), (2.01, 0.3, 4), (3.02, 0.12, 7), (6.27, 0.1, 18)) if f * r < 15000)
    return shape(x * loud, 0.001, 0.4)


def loop_white_room_behind_waltz():
    tune, at = [], -1
    for note, long in TUNE:
        if note:
            tune.append((at % 96, note, long, 0.8 if long > 1 or note > 77 else 1.0))
        at += long
    low, chords = [], []
    for bar, (root, chord) in enumerate(CHORDS):
        low.append((bar * 3, root, 0.9, 0.7))
        chords += [(bar * 3 + beat, note, 0.55, 0.32) for beat in (1.0, 2.0) for note in chord]
    long_notes = [n for n in tune if n[1] < 78]
    answers = [n for n in tune if n[1] >= 78]
    beats, tempo = 96, 150
    first = play(music_box, tune, tempo, beats) * 0.8 + play(bass, low, tempo, beats) * 0.25 + play(pluck, chords, tempo, beats) * 0.35
    second = (play(strings, long_notes, tempo, beats) + play(strings, [(s, n + 12, b, v * 0.4) for s, n, b, v in long_notes], tempo, beats)
              + play(music_box, answers, tempo, beats) * 0.7 + play(clarinet, answers, tempo, beats) * 0.35
              + play(bass, low, tempo, beats) * 0.6 + play(strings, chords, tempo, beats) * 0.45)
    return echo_loop(np.concatenate([first / np.max(np.abs(first)), second / np.max(np.abs(second))]), 2.4, 0.35, 4200)


def white_room_behind_bell():
    x = ring(1240, [(1, 1, 2.4), (2.76, 0.4, 1.2), (5.4, 0.2, 0.5), (0.5, 0.25, 2.8)], 3.0)
    return room(x, 1.6, 0.3)


def white_room_behind_shutter():
    out = silence(1.3)
    for i in range(11):
        out += mix(1.3, (0.06 + i * 0.085, ring(dice.uniform(300, 420), METAL, 0.3) * 0.35 + decay(band(noise(0.3), 500, 4500), 0.05), 0.5))
    return out + mix(1.3, (1.05, decay(sine(slide(120, 60, 0.2), 0.2), 0.12), 1.2))


def white_room_behind_moving():
    """Furniture being carried in on tiptoe, heard through a wall."""
    out = silence(3.4)
    for at in (0.2, 0.55, 0.9, 1.7, 2.05, 2.9):
        out += mix(3.4, (at, decay(sine(slide(95, 52, 0.25), 0.25), 0.16), dice.uniform(0.4, 0.9)))
    drag = band(noise(0.7), 90, 420) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE))) * (1 + 0.5 * np.sin(2 * np.pi * 23 * times(0.7)))
    out += mix(3.4, (1.05, drag, 0.8), (2.3, drag[::-1], 0.6), (3.05, band(ring(880, GLASS, 0.3), None, 900), 0.4))
    return band(out, None, 700)


def loop_white_room_behind_cutlery():
    """Somebody eating alone, slowly."""
    out = band(noise(17), 200, 900) * 0.006
    for at, pitch, loud in ((0.8, 2300, 0.5), (1.5, 2150, 0.3), (3.6, 2400, 0.4), (4.0, 2380, 0.2), (6.9, 1500, 0.45), (9.2, 2260, 0.5), (9.7, 2200, 0.35), (10.1, 2240, 0.3), (13.4, 2350, 0.4), (15.2, 1480, 0.5)):
        out += mix(17, (at, ring(pitch, GLASS, 0.6), loud * 0.5), (at, decay(band(noise(0.2), 2500, 7000), 0.03), loud * 0.4))
    scrape = band(noise(0.5), 2600, 5200) * np.sin(np.linspace(0, np.pi, int(0.5 * RATE)))
    return room(out + mix(17, (4.6, scrape, 0.1), (11.0, scrape, 0.12)), 1.2, 0.3, tail=False)


def loop_white_room_behind_program():
    """The program: people talking in a room, too far down to be words, and a laugh for every line."""
    out = silence(20)
    at = 0.3
    turn = 0
    while at < 15.5:
        base = (118, 205, 160)[turn % 3]
        for _ in range(dice.integers(4, 9)):
            long = dice.uniform(0.11, 0.26)
            t = times(long)
            f = base * dice.uniform(0.85, 1.25) * (1 - 0.12 * t / long)
            x = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 12))
            vowel = dice.uniform(380, 750)
            out += mix(20, (at, shape(band(x, vowel * 0.7, vowel * 2.4), 0.03, 0.05), 0.5))
            at += long + dice.uniform(0.0, 0.05)
        at += 0.35
        turn += 1
        if turn % 3 == 0:
            for _ in range(26):
                start, pitch = at + dice.uniform(0, 0.5), dice.uniform(150, 380)
                for h in range(5):
                    t = times(0.1)
                    x = sum(np.sin(2 * np.pi * pitch * (1 - h * 0.03) * k * t) / k for k in range(1, 7))
                    out += mix(20, (start + h * 0.17, shape(x, 0.02, 0.05), 0.07 * (1 - h * 0.15)))
            at += 1.7
    out += mix(20, *[(16.6 + i * 0.36, music_box(note - 12, 1, 1), 0.4) for i, note in enumerate((67, 71, 74, 79, 78, 74, 79))])
    return band(out, 260, 2600) + band(noise(20), 900, 5000) * 0.03


def white_room_behind_copy():
    """The copying machine thinks, and lets go."""
    t = times(3.2)
    hum = sum(np.sin(2 * np.pi * 58 * k * t) / k for k in (1, 2, 3, 5)) * np.minimum(t / 0.4, 1) * np.clip((2.7 - t) / 0.2, 0, 1)
    climb = sine(slide(300, 940, 3.2, 1.6), 3.2) * 0.12 * np.clip((2.7 - t) / 0.1, 0, 1)
    return hum * 0.3 + climb + mix(3.2, (0.05, ring(500, METAL, 0.4), 0.4), (2.75, ring(1480, GLASS, 0.45), 0.6), (2.75, decay(sine(80, 0.2), 0.1), 0.8))


def white_room_behind_think():
    out = silence(1.4)
    for i in range(9):
        out += mix(1.4, (i * 0.13, ring(dice.choice([620, 700, 830]), WOOD, 0.15), 0.6))
    return out + mix(1.4, (1.18, ring(1500, GLASS, 0.2), 0.4))


def white_room_behind_dial():
    return ring(420, METAL, 0.25) * 0.5 + decay(band(noise(0.25), 600, 5000), 0.03)


def white_room_behind_paste():
    t = times(0.5)
    wet = band(noise(0.5), 300, 1600) * np.abs(np.sin(2 * np.pi * 9 * t)) * np.sin(np.pi * t / 0.5)
    return wet + mix(0.5, (0.36, decay(sine(slide(240, 520, 0.12), 0.12), 0.05), 0.8))


MADE = [loop_white_room_behind_waltz, white_room_behind_bell, white_room_behind_shutter, white_room_behind_moving, loop_white_room_behind_cutlery,
        loop_white_room_behind_program, white_room_behind_copy, white_room_behind_think, white_room_behind_dial, white_room_behind_paste]

if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
