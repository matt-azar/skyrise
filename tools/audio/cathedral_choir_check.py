#!/usr/bin/env python3
"""Measures the choir's files, since nobody can listen to them in a test: is every note in tune, where the
game expects it, as loud as its neighbors, and can it be held without a bump?

  python3 tools/audio/cathedral_choir_check.py [OUT]     OUT: a folder for each piece put together as the game does
"""
import json
import sys
from pathlib import Path

import numpy as np
import soundfile

ROOT = Path(__file__).resolve().parents[2]
data = json.loads((ROOT / "data/cathedral/choir_pieces.json").read_text())
NOTE, OUT_AT, FADE = data["note"], data["hold_at"], data["fade"]


def pitch_error(x, rate, midi):
    """Cents between the middle of a group's sound and the note, from its first three harmonics."""
    size = 2 ** 18
    power = np.abs(np.fft.rfft(x * np.hanning(len(x)), size)) ** 2
    hertz = np.fft.rfftfreq(size, 1 / rate)
    f0, found = 440 * 2 ** ((midi - 69) / 12), []
    for k in (1, 2, 3):
        near = np.abs(1200 * np.log2(np.maximum(hertz, 1) / (f0 * k))) < 70
        found.append((power[near].sum(), 1200 * np.log2((hertz[near] * power[near]).sum() / power[near].sum() / (f0 * k))))
    return sum(p * c for p, c in found) / sum(p for p, _ in found)


def level(x): return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)


worst = 0
for piece, about in data["pieces"].items():
    mix, beat = None, 60 / about["pace"]
    for part, sung in about["parts"].items():
        x, rate = soundfile.read(ROOT / f"art/sounds/cathedral_choir_{piece}_{part}.ogg")
        want = len(sung["notes"]) * NOTE + sum(e[2] for e in sung["ends"])
        assert abs(len(x) / rate - want) < 0.03, (piece, part, len(x) / rate, want)
        ramp = np.sin(np.linspace(0, np.pi / 2, int(FADE * rate)))
        cents, levels, seams = [], [], []
        strip = np.zeros(int((about["beats"] * beat + 9) * rate))
        for i, (at, long, midi, BACK) in enumerate(sung["notes"]):
            one = x[int(i * NOTE * rate):int((i + 1) * NOTE * rate)]
            held = one[int(BACK * rate):int((OUT_AT + FADE) * rate)]
            cents.append(pitch_error(held, rate, midi))
            levels.append(level(held))
            a, b = one[int(OUT_AT * rate):][:len(ramp)], one[int(BACK * rate):][:len(ramp)]
            seams.append(level(a * ramp[::-1] + b * ramp) - level(held))
            # As the game does it: hold the note, then fade into the next.
            need = int((long * beat + FADE) * rate)
            while len(one) < need:
                keep = len(one) - int((NOTE - OUT_AT - FADE) * rate)
                tail = one[keep - len(ramp):keep] * ramp[::-1]
                fresh = x[int((i * NOTE + BACK) * rate):int((i + 1) * NOTE * rate)].copy()
                fresh[:len(ramp)] = fresh[:len(ramp)] * ramp + tail
                one = np.concatenate([one[:keep - len(ramp)], fresh])
            one = one[:need].copy()
            edge = np.sin(np.linspace(0, np.pi / 2, int(0.07 * rate)))
            one[-len(edge):] *= edge[::-1]
            if at not in (0, *about["ends"]):
                one[:len(edge)] *= edge
            start = int(at * beat * rate)
            strip[start:start + len(one)] += one
        for at, where, long in sung["ends"]:
            one = x[int(where * rate):int((where + long) * rate)]
            start = int((at * beat + FADE - 0.07) * rate) if at == about["beats"] else int(at * beat * rate)
            strip[start:start + len(one)] += one[:len(strip) - start]
        worst = max(worst, np.abs(cents).max())
        print(f"{piece:9}{part:7} cents {np.mean(cents):+5.1f} worst {max(cents, key=abs):+5.1f} | loudness from {min(levels):.1f} to {max(levels):.1f} dB | held seam {min(seams):+.1f} to {max(seams):+.1f} dB | peak {np.abs(x).max():.2f}")
        mix = strip if mix is None else mix + strip
    if len(sys.argv) > 1:
        soundfile.write(Path(sys.argv[1]) / f"{piece}.wav", mix / np.abs(mix).max() * 0.8, rate)
print(f"worst note {worst:.1f} cents")
