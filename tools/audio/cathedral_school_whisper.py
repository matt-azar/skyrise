#!/usr/bin/env python3
"""Turns the voices in the whispering gallery into whispers that have come a long way.

Run it after `voices.py cathedral_school` has recorded them again. It is moby_chase_whisper.py with an echo.
"""
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import soundfile

FOLDER = Path(__file__).resolve().parent.parent.parent / "art" / "voices" / "cathedral_school"
WHISPERED = ["listening", "place", "stairs", "feet", "stones", "lean"]
SIZE, HOP = 512, 128
dice = np.random.default_rng(48)

for name in WHISPERED:
    path = FOLDER / f"{name}.ogg"
    x, rate = soundfile.read(path)
    x = np.concatenate([np.zeros(SIZE), x, np.zeros(SIZE)])
    window = np.hanning(SIZE)
    breath, out, total = dice.standard_normal(len(x)), np.zeros(len(x)), np.zeros(len(x))
    freqs = np.fft.rfftfreq(SIZE, 1 / rate)
    lift = np.clip(freqs / 900, 0.12, 1.0) * (1 + np.clip((freqs - 1500) / 2500, 0, 1.2))
    for i in range(0, len(x) - SIZE, HOP):
        loud = np.abs(np.fft.rfft(x[i:i + SIZE] * window))
        smooth = np.convolve(np.pad(loud, 4, "edge"), np.hanning(11)[1:-1] / np.hanning(11).sum(), "valid")
        b = np.fft.rfft(breath[i:i + SIZE] * window)
        out[i:i + SIZE] += np.fft.irfft(b * smooth * lift) * window
        total[i:i + SIZE] += window ** 2
    out = out / np.maximum(total, 0.1)
    out = out[SIZE:-SIZE] / np.abs(out).max() + 0.05 * x[SIZE:-SIZE] / np.abs(x).max()
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, out / np.abs(out).max() * 0.8, rate)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af", "adelay=120,aecho=0.8:0.6:70|160|270:0.35|0.22|0.12,loudnorm=I=-22:TP=-2",
                        "-ar", "24000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2", str(path)], check=True)
    print("whispered", name)
