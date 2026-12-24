#!/usr/bin/env python3
"""Makes the ward's sounds: beds, heartbeats, sleepers, and the music on the pillow.

  python3 tools/audio/hospital_ward.py          All of them
  python3 tools/audio/hospital_ward.py radio    Only those with "radio" in their name

The hospital radio plays Erik Satie's first Gymnopedie (1888) and the lullaby is
Johannes Brahms's Op. 49 No. 4 (1868), both long out of copyright, played by this script.
"""
import sys

from synth import *

only = sys.argv[1] if len(sys.argv) > 1 else ""


def keep(name, make, peak=0.7, quality=2):
    full = name.replace("loop_", "loop_hospital_ward_") if name.startswith("loop_") else "hospital_ward_" + name
    if only in full:
        save(full, make(), peak, quality)
        print(full)


def crank():
    out = silence(1.3)
    for i in range(15):
        at = 0.02 + i * 0.078
        tooth = ring(620 + 40 * (i % 3), METAL, 0.12, 0.02) * 0.4 + decay(band(noise(0.12), 900, 5000), 0.02) * 0.6
        out = mix(1.3, (0, out, 1), (at, tooth, 0.8 if i % 2 else 1))
    groan = band(noise(1.3), 160, 420) * (0.4 + 0.6 * np.sin(2 * np.pi * 2.6 * times(1.3)) ** 2)
    return room(out + shape(groan, 0.1, 0.3) * 0.25, 0.7, 0.16)


def beat():
    a = decay(sine(slide(74, 44, 0.3, 0.5), 0.3), 0.2, 0.012)
    b = decay(sine(slide(82, 54, 0.22, 0.5), 0.22), 0.13, 0.01)
    return band(mix(0.6, (0, a, 1), (0.2, b, 0.55)), high=220)


def thanks():
    out = silence(1.8)
    for i, note in enumerate((79, 84)):
        out = mix(1.8, (0, out, 1), (i * 0.16, vibes(note, 0.8, 0.6), 1))
    return room(out, 1.0, 0.25)


def call():
    return room(ring(1320, [(1, 1, 0.8), (2.01, 0.4, 0.5), (2.9, 0.2, 0.3)], 1.0), 0.8, 0.2)


def castors():
    t = times(1.25)
    rattle = band(noise(1.25), 300, 2600) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * (11 * t - 3.4 * t * t))))
    squeak = np.sin(2 * np.pi * np.cumsum(1500 + 160 * np.sin(2 * np.pi * 3.5 * t)) / RATE) * np.maximum(0, np.sin(2 * np.pi * 2.6 * t)) ** 6 * 0.12
    return room(shape(rattle * 0.5 + squeak + band(noise(1.25), 60, 220) * 0.8, 0.04, 0.8), 0.6, 0.12)


def sleeper(seconds, breath, seed_shift, bright):
    """Somebody asleep: in, a little pause, out."""
    t = times(seconds)
    turn = (t / breath + seed_shift) % 1
    rise = np.where(turn < 0.4, np.maximum(0, np.sin(np.pi * turn / 0.4)) ** 1.5 * 0.6, np.where((turn > 0.47) & (turn < 0.95), np.maximum(0, np.sin(np.pi * np.clip((turn - 0.47) / 0.48, 0, 1) ** 0.7)) ** 1.3, 0))
    air = np.where(turn < 0.45, 1.0, 0.0)
    return (band(noise(seconds), bright * 1.4, bright * 4) * air + band(noise(seconds), bright, bright * 2.6) * (1 - air)) * rise


def breaths():
    """Ten sleepers, not quite together. It repeats after 40 seconds."""
    seconds = 40.0
    out = silence(seconds)
    for i in range(10):
        out += np.roll(sleeper(seconds, seconds / (8 + i % 4), i * 0.137, 260 + 55 * (i * 3 % 7)), 0) * (0.4 + 0.6 * ((i * 7) % 10) / 10)
    return echo_loop(out, 1.6, 0.3, 2500)


def dream():
    """Lamps going by overhead, then higher air."""
    seconds = 27.0
    t = times(seconds)
    out = silence(seconds + 3)
    for start, notes in ((1.5, (50, 57, 62, 66)), (7.5, (47, 54, 62, 69)), (13.5, (43, 55, 62, 71)), (19.5, (50, 57, 66, 74))):
        for i, note in enumerate(notes):
            out = mix(seconds + 3, (0, out, 1), (start + i * 0.25, strings(note, 6.4, 0.5) , 0.32))
    for i in range(16):
        out = mix(seconds + 3, (0, out, 1), (13.8 + i * 0.82, vibes([81, 86, 78, 90, 83, 88][i % 6], 0.6, 0.35), 0.22))
    wheels = np.concatenate([band(noise(seconds), 80, 300) * smooth(t, 1.5, 4) * (1 - smooth(t, 11, 15)) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.4 * t)), silence(3)])
    return shape(room(out + wheels * 0.12, 2.4, 0.4, 3000, tail=False), 0.8, 3.5)


def smooth(t, a, c):
    x = np.clip((t - a) / (c - a), 0, 1)
    return x * x * (3 - 2 * x)


def played(notes, seconds, bpm, voice):
    out = silence(seconds)
    for start, note, long, loud in notes:
        out = mix(seconds, (0, out, 1), (start * 60 / bpm, voice(note, long * 60 / bpm, loud), 1))
    return out


def music_box(note, seconds, loud):
    f, t = hertz(note), times(2.4)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2) + 0.3 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 7) + 0.12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 16)
    return shape(x * loud, 0.001, 0.4)


def lullaby():
    C, D, E, F, G, A, B = 72, 74, 76, 77, 79, 81, 83
    tune = [(-1, E, .5), (-.5, E, .5), (0, G, 2), (2, E, .5), (2.5, E, .5), (3, G, 2), (5, E, .5), (5.5, G, .5), (6, C + 12, 1), (7, B, 1.5), (8.5, A, .5), (9, A, 1), (10, G, 1),
            (11, D, .5), (11.5, E, .5), (12, F, 1), (13, D, 1), (14, D, .5), (14.5, E, .5), (15, F, 2), (17, D, .5), (17.5, F, .5), (18, B, .5), (18.5, A, .5), (19, G, 1), (20, B, 1), (21, C + 12, 2),
            (23, C, .5), (23.5, C, .5), (24, C + 12, 2), (26, A, .5), (26.5, F, .5), (27, G, 2), (29, E, .5), (29.5, C, .5), (30, F, 1), (31, G, 1), (32, A, 1), (33, G, 2),
            (35, C, .5), (35.5, C, .5), (36, C + 12, 2), (38, A, .5), (38.5, F, .5), (39, G, 2), (41, E, .5), (41.5, C, .5), (42, F, 1), (43, E, 1), (44, D, 1), (45, C, 3)]
    chords = [(0, 48, 55), (3, 48, 55), (6, 48, 55), (9, 53, 48 + 12), (12, 50, 59), (15, 43 + 12, 59), (18, 43 + 12, 59), (21, 48, 55), (24, 53, 57), (27, 48, 55), (30, 53, 57), (33, 48, 55), (36, 53, 57), (39, 48, 55), (42, 43 + 12, 59), (45, 48, 64)]
    notes = []
    for start, note, long in tune: # Slowing at the end, as a spring does.
        late = max(0, start - 36) ** 2 * 0.03
        notes.append((start + 1 + late, note, long, 0.7))
    for start, low, high in chords:
        late = max(0, start - 36) ** 2 * 0.03
        notes += [(start + 1 + late, low + 12, 1, 0.34), (start + 2 + late, high + 12, 1, 0.24), (start + 3 + late, high + 12, 1, 0.2)]
    return shape(room(played(notes, 46, 72, music_box), 2.0, 0.35), 0.01, 2.0)


def radio():
    """The opening of the first Gymnopedie: at a sleepwalker's pace."""
    bpm = 74
    low = {0: (43, (59, 62, 66)), 1: (38, (57, 61, 66))}
    notes = []
    for bar in range(32):
        root, chord = low[bar % 2]
        notes.append((bar * 3, root, 3, 0.42))
        notes += [(bar * 3 + 1, n, 2, 0.2) for n in chord]
    fs, a, g, cs, b4, d, a4, f4, e4 = 78, 81, 79, 73, 71, 74, 69, 66, 64
    phrase = [(1, fs, 1), (2, a, 1), (3, g, 1), (4, fs, 1), (5, cs, 1), (6, b4, 1), (7, cs, 1), (8, d, 1), (9, a4, 3)]
    for start, tail in ((4, [(12, f4, 12)]), (12, [(12, f4, 12)]), (20, [(12, cs, 3), (15, fs, 3), (18, e4, 9)])):
        notes += [(start * 3 + at, n, long, 0.62) for at, n, long in phrase + tail]
    seconds = 32 * 3 * 60 / bpm
    out = silence(seconds + 6)
    for at, n, long, loud in notes:
        out = mix(seconds + 6, (0, out, 1), (at * 60 / bpm, electric_piano(n, long * 60 / bpm, loud), 1), (at * 60 / bpm, piano(n, long * 60 / bpm, loud), 0.25))
    n = int(seconds * RATE)
    whole = out[:n].copy()
    whole[: len(out) - n] += out[n:]
    whole = echo_loop(whole, 1.6, 0.25, 3000)
    return band(whole / np.max(np.abs(whole)), 140, 4200) + band(noise(seconds), 800, 3000)[:n] * 0.004


def stations():
    """A voice through a wall of static, saying what sound like the names of places."""
    seconds = 18.0
    t = times(seconds)
    out = silence(seconds)
    at = 0.4
    while at < seconds - 2.6:
        for _ in range(int(dice.integers(3, 6))): # Syllables: a buzz through two formants
            long = dice.uniform(0.12, 0.26)
            pitch = dice.uniform(92, 122)
            buzz = sum(np.sin(2 * np.pi * pitch * k * times(long)) / k for k in range(1, 24))
            low, high = dice.uniform(320, 720), dice.uniform(1000, 1900)
            voice = band(buzz, low * 0.8, low * 1.25) + 0.5 * band(buzz, high * 0.88, high * 1.14)
            out = mix(seconds, (0, out, 1), (at, shape(voice, 0.03, 0.05), 0.8))
            at += long + 0.03
        at += dice.uniform(0.7, 1.5)
    static = band(noise(seconds), 500, 4500) * (0.1 + 0.05 * np.sin(2 * np.pi * t / 6))
    return seamless(band(out, 250, 3000) + static, 0.5)


keep("crank", crank)
keep("beat", beat, 0.9)
keep("thanks", thanks, 0.6)
keep("call", call, 0.5)
keep("castors", castors)
keep("dream", dream, 0.7, 3)
keep("lullaby", lullaby, 0.7, 3)
keep("loop_radio", radio, 0.6, 3)
keep("loop_breath", breaths, 0.5)
keep("loop_stations", stations, 0.6)
