#!/usr/bin/env python3
"""Turns Starbuck's orders into whispers: "the lowest possible but intensest concentrated whisper".

Run it after `voices.py moby_chase` has recorded them again. The shape of each sound
is kept, and the voice's own tone is replaced by breath.
"""
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import soundfile

FOLDER = Path(__file__).resolve().parent.parent.parent / "art" / "voices" / "moby_chase"
WHISPERED = ["starbuck_give_way", "starbuck_pull", "starbuck_strong", "starbuck_seethe", "starbuck_spring", "starbuck_look_out", "starbuck_duty"]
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
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af", "loudnorm=I=-21:TP=-2",
                        "-ar", "24000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2", str(path)], check=True)
    print("whispered", name)
