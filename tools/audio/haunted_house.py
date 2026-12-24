#!/usr/bin/env python3
"""Makes the sounds every room of the Merrow House shares: gas, the lantern's shutter, a
spirit coming to rest, what the house does by itself, and the waltz at the wake.

  tools/audio/haunted_house.py                 Make whatever is missing
  tools/audio/haunted_house.py haunted_breath  Make this again

The waltz was written for Skyrise. Whispers are the synthetic voice from voices.py with
its tone taken out, and need its two files in $KOKORO.
"""
import os
import sys
from pathlib import Path

from scipy.signal import istft, stft

from synth import *


def haunted_shutter():
    return mix(0.3, (0, decay(band(noise(0.09), 1800, 7000), 0.05), 0.5), (0.05, ring(1900, METAL, 0.2), 0.3), (0.09, ring(640, WOOD, 0.1), 0.5))


def haunted_gas_on():
    return mix(1.1, (0, ring(1500, METAL, 0.1), 0.25), (0.12, shape(band(noise(0.9), 900, 6000), 0.02, 0.6), 0.25), (0.3, decay(band(noise(0.35), 90, 600), 0.2, 0.02), 1.2))


def haunted_gas_off():
    return mix(0.6, (0, shape(band(noise(0.25), 700, 4000), 0.01, 0.2), 0.3), (0.18, ring(1300, METAL, 0.12), 0.3))


def haunted_rested():
    """A long breath out, and one bell a long way off."""
    breath = shape(band(noise(3.0), 300, 1400), 0.9, 1.9) * 0.35
    return room(mix(5.0, (0, breath, 1), (1.2, ring(392, BELL, 3.6), 0.5), (1.26, ring(588, BELL, 3.0), 0.2)), 0.8, 0.4)


# --- What the house does by itself


def _step(i):
    """One slow foot on the boards of the room above."""
    heel = decay(band(noise(0.3), 45, 260), 0.12, 0.004) * 2.2 + decay(sine(slide(82 - i * 4, 52, 0.3), 0.3), 0.13) * 0.8
    toe = decay(band(noise(0.2), 60, 380), 0.07, 0.004)
    give = shape(sine(slide(210 + i * 17, 170 + i * 9, 0.22) * (1 + 0.02 * np.sin(2 * np.pi * 23 * times(0.22))), 0.22), 0.05, 0.12) * (0.1 if i % 2 else 0.02)
    return room(band(mix(0.7, (0, heel, 0.6), (0.13, toe, 0.7), (0.16, give, 1)), None, 900), 0.5, 0.35, 900)


def _groan(low, high, seconds, slow):
    """Old timber taking weight: a run of tiny slips, close together where it hurts."""
    n = int(seconds * RATE)
    t = np.arange(n) / n
    rate = low + (high - low) * np.sin(np.pi * t) ** 2 * (1 + 0.3 * np.sin(2 * np.pi * slow * t))
    ticks = np.diff(np.floor(np.cumsum(rate * (1 + 0.25 * dice.uniform(-1, 1, n))) / RATE), prepend=0)
    x = np.zeros(n)
    for f, w in ((310, 1), (520, 0.8), (870, 0.5), (1430, 0.25)):
        x += band(ticks, f * 0.86, f * 1.16) * w * 14
    return room(shape(x * (0.3 + 0.7 * np.sin(np.pi * t)), 0.06, 0.3), 0.7, 0.35, 2200)


def haunted_breath():
    """Close, cold, and just behind the ear."""
    inward = shape(band(noise(1.1), 900, 3800), 0.7, 0.3) * 0.35
    out = shape(band(noise(2.2), 260, 1700), 0.35, 1.6)
    out *= 1 + 0.25 * np.sin(2 * np.pi * 5.5 * times(2.2)) * np.linspace(0, 1, len(out))
    return room(mix(3.8, (0, inward, 1), (1.25, out, 1)), 0.4, 0.15)


def _knocks(count, gap, deep):
    hits = [(i * gap + dice.uniform(0, 0.02), ring(deep * dice.uniform(0.97, 1.03), WOOD, 0.4) + decay(band(noise(0.4), 80, 700), 0.05), 0.9 - 0.12 * i) for i in range(count)]
    return room(mix(count * gap + 0.4, *hits), 0.6, 0.3, 1800)


def haunted_knock_three(): return _knocks(3, 0.42, 150)


def haunted_knock_one(): return _knocks(1, 0.4, 120)


def haunted_bounce():
    """A rubber ball on a wooden stair."""
    x = decay(sine(slide(250, 150, 0.2, 0.5), 0.2), 0.08) + decay(band(noise(0.2), 200, 1300), 0.03) * 0.7 + ring(420, WOOD, 0.2) * 0.3
    return room(x, 0.6, 0.25, 2600)


def haunted_laugh():
    """A child, two rooms off. Mostly breath."""
    x = silence(2.2)
    for i, (at, f) in enumerate(((0, 620), (0.17, 690), (0.33, 640), (0.5, 560), (0.92, 700), (1.07, 610))):
        note = sine(slide(f * 1.12, f * 0.9, 0.12), 0.12) * 0.5 + sine(slide(f * 2.24, f * 1.8, 0.12), 0.12) * 0.25 + band(noise(0.12), 1200, 4200)[: int(0.12 * RATE)] * 0.5
        x = mix(2.2, (0, x, 1), (at, shape(note, 0.02, 0.07), 1 - i * 0.1))
    return band(room(x, 1.6, 1.1, 2200), 250, 2600)


def _far_piano(notes, tempo=60):
    x = silence(max(at + long for at, _, long, _ in notes) * 60 / tempo + 1)
    for at, note, long, loud in notes:
        x = mix(len(x) / RATE, (0, x, 1), (at * 60 / tempo, piano(note, long * 60 / tempo, loud), 1))
    return band(room(x, 2.6, 1.3, 1700), 90, 2100)


def haunted_far_note_0(): return _far_piano([(0, 62, 3, 0.8)])


def haunted_far_note_1(): return _far_piano([(0, 69, 2, 0.6), (1.4, 68, 3, 0.7)])


def haunted_far_note_2(): return _far_piano([(0, 69, 1.9, 0.6), (2, 74, 0.9, 0.6), (3, 77, 1.9, 0.7), (5, 76, 3, 0.5)], 96) # How the waltz begins.


def haunted_hum():
    """Somebody happy at their work, two rooms away."""
    x, at = silence(9.5), 0.2
    for note, beats in ((69, 2), (74, 1), (78, 2), (76, 1), (74, 2), (71, 1), (67, 3)):
        long = beats * 0.55
        f = hertz(note - 12) * (1 + 0.006 * np.sin(2 * np.pi * 5.1 * times(long + 0.12)) * np.minimum(times(long + 0.12) / 0.5, 1))
        tone = sum(sine(f * k, long + 0.12) * w for k, w in ((1, 1), (2, 0.35), (3, 0.12), (4, 0.04)))
        tone += band(noise(long + 0.12), 200, 900)[: len(tone)] * 0.05
        x = mix(9.5, (0, x, 1), (at, shape(tone, 0.09, 0.14), 0.8))
        at += long
    return band(room(x, 1.4, 0.7, 1500), 120, 1500)


def loop_haunted_shaft():
    """Wind in the elevator shaft around the house, and a cable far above."""
    t = times(27)
    x = noise(27)
    gust = 0.55 + 0.3 * np.sin(2 * np.pi * t / 13) + 0.2 * np.sin(2 * np.pi * t / 6.5 + 1)
    low = band(x, 60, 240) * 1.2
    howl = sum(band(x, f * 0.97, f * 1.03) * w * (0.5 + 0.5 * np.sin(2 * np.pi * t / p + q)) for f, w, p, q in ((196, 3.2, 9, 0), (294, 2.4, 13, 2), (392, 1.2, 6.5, 4)))
    made = (low + howl) * gust
    for at, f in ((4.2, 92), (15.5, 74), (21.0, 110)):
        made = mix(27, (0, made, 1), (at, ring(f, METAL, 3.0, 0.01), 0.05))
    return seamless(room(made, 1.8, 0.5, 1200, tail=False), 3)


def loop_haunted_still():
    """An old house at night: hardly anything, and a tick in the wood now and then."""
    t = times(33)
    x = band(noise(33), 70, 320) * (0.22 + 0.06 * np.sin(2 * np.pi * t / 11)) + band(noise(33), 1500, 5000) * 0.008
    for at, f in ((3.1, 700), (9.7, 480), (10.0, 510), (18.4, 820), (25.2, 390)):
        x = mix(33, (0, x, 1), (at, ring(f, WOOD, 0.3), dice.uniform(0.05, 0.12)))
    for at, a, b in ((13.6, 20, 60), (28.1, 26, 85)):
        x = mix(33, (0, x, 1), (at, _groan(a, b, 1.6, 2), 0.05))
    return seamless(room(x, 0.9, 0.3, 1500, tail=False), 3)


def loop_haunted_cellar():
    """Water finding its way down, and the ground under the city."""
    t = times(29)
    x = band(noise(29), 35, 110) * (1.0 + 0.25 * np.sin(2 * np.pi * t / 14.5))
    for i in range(17):
        at, f = i * 1.55 + dice.uniform(0, 1.0), dice.choice([920, 1180, 1460, 760])
        drop = decay(sine(slide(f, f * 1.5, 0.09, 0.6), 0.09), 0.05) + decay(band(noise(0.09), 2000, 6000), 0.01) * 0.2
        x = mix(29, (0, x, 1), (at, room(drop, 1.4, 0.9, 3000), dice.uniform(0.06, 0.22)))
    return seamless(room(x, 1.6, 0.35, 1500, tail=False), 3)


def loop_haunted_rafters():
    """Under the roof: the timbers work and the wind leans on the slates."""
    t = times(31)
    x = band(noise(31), 120, 500) * (0.25 + 0.2 * np.sin(2 * np.pi * t / 15.5) ** 2)
    for at, a, b, long, loud in ((2.0, 14, 70, 2.4, 0.16), (9.5, 22, 110, 1.3, 0.1), (16.8, 10, 48, 3.0, 0.18), (23.4, 18, 90, 1.7, 0.12)):
        x = mix(31, (0, x, 1), (at, _groan(a, b, long, 3), loud))
    return seamless(room(x, 0.8, 0.3, 2000, tail=False), 3)


# --- The wake

Dm, Gm, A7, Bb, F, C7, D7 = (38, [62, 65, 69]), (43, [62, 67, 70]), (45, [61, 64, 67]), (46, [62, 65, 70]), (41, [60, 65, 69]), (36, [58, 64, 67]), (38, [60, 66, 69])
Bbm, D, G, Bm = (46, [61, 65, 70]), (38, [62, 66, 69]), (43, [62, 67, 71]), (47, [62, 66, 71])
INTRO = [Dm, A7, Dm, A7]
PART_A = [Dm, Dm, Gm, Gm, A7, A7, Dm, Dm, Bb, Bb, F, F, Gm, A7, Dm, Dm]
PART_B = [F, F, C7, C7, C7, C7, F, F, D7, D7, Gm, Gm, Bbm, C7, F, A7]
PART_D = [D, D, G, G, A7, A7, D, D, Bm, Bm, G, Gm, D, A7, D, D7]
CODA = [G, Gm, D, Bm, A7, A7, D, D]
#         (beat, note, beats)
TUNE_A = [(0, 69, 2), (2, 74, 1), (3, 77, 2), (5, 76, 1), (6, 74, 2), (8, 70, 1), (9, 67, 2.8), (12, 64, 1), (13, 67, 1), (14, 73, 1), (15, 76, 2), (17, 73, 1), (18, 74, 2.8), (21, 74, 1.4), (23, 69, 1),
          (24, 70, 2), (26, 74, 1), (27, 77, 2), (29, 79, 1), (30, 81, 2), (32, 79, 1), (33, 77, 2.8), (36, 79, 1), (37, 77, 1), (38, 74, 1), (39, 73, 1), (40, 74, 1), (41, 76, 1), (42, 74, 4.5)]
TUNE_B = [(0, 72, 1), (1, 77, 1), (2, 81, 1), (3, 81, 2), (5, 79, 1), (6, 79, 1), (7, 76, 1), (8, 72, 1), (9, 70, 2.8), (12, 72, 1), (13, 76, 1), (14, 79, 1), (15, 82, 2), (17, 81, 1), (18, 81, 1), (19, 77, 1), (20, 72, 1), (21, 69, 2.8),
          (24, 74, 1), (25, 78, 1), (26, 81, 1), (27, 84, 2), (29, 81, 1), (30, 82, 2), (32, 79, 1), (33, 74, 2.8), (36, 73, 1), (37, 77, 1), (38, 82, 1), (39, 79, 2), (41, 76, 1), (42, 77, 2.8), (45, 73, 1), (46, 76, 1), (47, 79, 1)]
TUNE_D = [(0, 69, 2), (2, 74, 1), (3, 78, 2), (5, 76, 1), (6, 74, 2), (8, 71, 1), (9, 67, 2.8), (12, 64, 1), (13, 67, 1), (14, 73, 1), (15, 76, 2), (17, 73, 1), (18, 78, 2.8), (21, 74, 1.4), (23, 69, 1),
          (24, 71, 2), (26, 74, 1), (27, 78, 2), (29, 79, 1), (30, 83, 2), (32, 79, 1), (33, 82, 2.8), (36, 81, 1), (37, 78, 1), (38, 74, 1), (39, 73, 1), (40, 74, 1), (41, 76, 1), (42, 74, 2.8), (45, 72, 1), (46, 74, 1), (47, 78, 1)]
TUNE_END = [(0, 79, 2), (2, 78, 1), (3, 79, 1), (4, 82, 2), (6, 81, 3), (9, 78, 3), (12, 76, 1), (13, 73, 1), (14, 69, 1), (15, 67, 1.5), (16.5, 73, 1.5), (18, 74, 6)]
OVER = [(0, 81, 6), (6, 79, 3), (9, 83, 3), (12, 79, 6), (18, 81, 3), (21, 78, 3), (24, 78, 6), (30, 79, 3), (33, 79, 3), (36, 78, 3), (39, 79, 3), (42, 78, 3), (45, 78, 3)] # A second fiddle at the end.


def haunted_waltz():
    """A waltz in D minor that finds its way to D major. Ninety seconds, for a small band."""
    bars = INTRO + PART_A + PART_B + PART_D + CODA
    beats = len(bars) * 3
    pace = np.full(beats + 1, 60 / 122)
    pace[-24:] *= np.linspace(1.0, 1.55, 24) # It slows down to stop.
    pace[:12] *= np.linspace(1.12, 1.0, 12)
    lilt = np.array([0.0, -0.03, 0.02]) # The second beat a little early, as in Vienna.
    start = np.concatenate([[0], np.cumsum(pace)])
    when = lambda beat: float(np.interp(beat, np.arange(len(start)), start)) + (lilt[int(beat) % 3] if beat == int(beat) else 0)
    total = start[beats] + 4
    out = np.zeros(int(total * RATE))

    def add(instrument, notes, loud):
        for at, note, long, v in notes:
            x = instrument(note, when(min(at + long, beats)) - when(at), v * dice.uniform(0.92, 1.04)) * loud
            i = max(0, int((when(at) + dice.uniform(-0.006, 0.006)) * RATE))
            n = min(len(x), len(out) - i)
            out[i:i + n] += x[:n]

    tune = lambda at, part, v, up=0: [(at + b, n + up, l, v) for b, n, l in part]
    a, b, d, end = 12, 60, 108, 156
    add(bass, [(i * 3, c[0], 2.2, 0.8) for i, c in enumerate(bars)], 0.55)
    add(piano, [(i * 3, c[0] + 12, 1.0, 0.45) for i, c in enumerate(bars)], 0.4)
    last = len(bars) - 1
    add(piano, [(i * 3 + k, n, 0.7, 0.38) for i, c in enumerate(bars[:last]) for k in (1, 2) for n in c[1]], 0.3)
    add(piano, [(last * 3, n, 3, 0.6) for n in (50, 57, 62, 66, 69, 74)], 0.35)
    add(clarinet, tune(a, TUNE_A[:15], 0.7), 0.42)
    add(strings, tune(a, TUNE_A[15:], 0.8), 0.5)
    add(strings, tune(b, TUNE_B, 0.85), 0.5)
    add(clarinet, [(b + i * 3, c[1][1], 2.8, 0.4) for i, c in enumerate(PART_B)], 0.25)
    add(strings, tune(d, TUNE_D, 0.95), 0.5)
    add(piano, tune(d, TUNE_D, 0.6, 12), 0.22)
    add(clarinet, tune(d, OVER, 0.5, -12), 0.3)
    add(strings, tune(d, OVER, 0.45), 0.28)
    add(strings, tune(end, TUNE_END, 0.8), 0.5)
    add(clarinet, tune(end, TUNE_END[4:], 0.5, -12), 0.3)
    add(strings, [(i * 3, c[1][0] - 12, 2.9, 0.4) for i, c in enumerate(bars) if i >= 20], 0.26) # Cello.
    return band(room(out, 2.2, 0.55, 3600), 45, 7500)


# --- Whispers

WHISPERS = {"chapel": "The chapel.", "bedroom": "Her bedroom.", "laboratory": "The laboratory.", "kitchen": "The kitchen.",
    "nursery": "The nursery.", "music": "The music room.", "studio": "The attic.", "stay": "Stay.", "goodnight": "Good night."}


def whisper(words):
    """Speech with its tone swapped for breath. What the mouth does is kept."""
    from kokoro_onnx import Kokoro
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    voice, rate = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin")).create(words, voice="bf_emma", speed=0.72, lang="en-gb")
    voice = np.interp(np.arange(int(len(voice) * RATE / rate)) * rate / RATE, np.arange(len(voice)), voice)
    voice = np.concatenate([silence(0.1), voice, silence(0.3)])
    _, _, spoken = stft(voice, RATE, nperseg=1024)
    _, _, air = stft(noise(len(voice) / RATE + 0.1)[: len(voice)], RATE, nperseg=1024)
    loud = np.abs(spoken)
    smooth = np.stack([np.convolve(column, np.hanning(17) / 8, "same") for column in loud.T], 1) # Loses the pitch, keeps the vowels.
    tilt = np.clip(np.arange(loud.shape[0]) / 40, 0.12, 1)[:, None]
    _, made = istft(air / (np.abs(air) + 1e-9) * smooth * tilt, RATE, nperseg=1024)
    return room(band(made, 300, 9000), 0.9, 0.35, 5000)


def main():
    makers = {name: made for name, made in globals().items() if name.startswith(("haunted_", "loop_haunted_")) and callable(made)}
    makers |= {f"haunted_step_{i}": lambda i=i: _step(i) for i in range(4)}
    makers |= {f"haunted_groan_{i}": lambda a=a: _groan(*a) for i, a in enumerate(((16, 80, 1.7, 2), (24, 120, 1.1, 3), (11, 52, 2.6, 2)))}
    makers |= {f"haunted_whisper_{name}": lambda words=words: whisper(words) for name, words in WHISPERS.items()}
    wanted = sys.argv[1:] or [name for name in makers if not (OUT / f"{name}.ogg").exists()]
    for name in wanted:
        save(name, makers[name](), 0.7 if name != "haunted_waltz" else 0.85, 4 if name == "haunted_waltz" else 2)
        print("made", name)


if __name__ == "__main__":
    main()
