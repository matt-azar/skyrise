#!/usr/bin/env python3
"""Makes the sounds between the library's walls, and finishes the voices heard there.

  tools/audio/lib_walls.py          The sounds
  tools/audio/lib_walls.py voices   After voices.py has recorded lib_walls: ages Augusta's cylinders and adds
                                    their crackle, and turns what goes down the speaking tube into whispers
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile

from synth import *

VOICES = Path(__file__).resolve().parents[2] / "art/voices/lib_walls"


def sounds():
    knock = lambda pitch, fade: ring(pitch, [(1, 1, fade), (1.9, .5, fade * .7), (3.4, .3, fade * .4)], .5) + .5 * decay(band(noise(.5), 300, 2400), .03)
    save("lib_walls_knock", mix(.8, (0, knock(240, .05), .9), (.21, knock(236, .05), .8)))
    hollow = lambda p: ring(p, [(1, 1, .3), (1.52, .6, .22), (2.31, .35, .16), (3.7, .2, .06)], .8) + .35 * decay(band(noise(.8), 150, 1400), .06)
    save("lib_walls_knock_hollow", mix(1.4, (0, hollow(98), .9), (.24, hollow(95), .8)))
    save("lib_walls_plate", mix(.5, (0, ring(1450, METAL, .4) * .4 + decay(band(noise(.4), 900, 6000), .02), .7), (.11, ring(420, METAL, .35) + decay(band(noise(.35), 200, 2500), .04), .9)))
    n = 3.3; t = times(n)
    env = np.minimum(t / .3, 1) * np.minimum((n - t) / .5, 1)
    roll = band(noise(n), 60, 420) * (1 + .5 * np.sin(2 * np.pi * 7.5 * t)) + .25 * band(noise(n), 1500, 3800) * (np.sin(2 * np.pi * 7.5 * t) > .75)
    save("lib_walls_roll", mix(3.9, (0, roll * env, .8), (3.2, ring(150, WOOD, .5) + decay(band(noise(.5), 100, 900), .08), .9)))
    n = 2.2; t = times(n); pitch = 310 + 60 * np.sin(2 * np.pi * .45 * t) + 25 * np.sin(2 * np.pi * 3.1 * t)
    stick = np.maximum(0, np.sin(2 * np.pi * np.cumsum(28 + 18 * np.sin(2 * np.pi * .4 * t)) / RATE)) ** 6
    save("lib_walls_creak", shape(band((sine(pitch, n) + .5 * sine(pitch * 2.02, n) + .3 * sine(pitch * 3.1, n)) * stick, 200, 3500) + .04 * band(noise(n), 300, 1500), .15, .5))
    n = .9
    save("lib_walls_gas_on", shape(decay(band(noise(n), 200, 1800), .18) + .5 * decay(sine(slide(150, 70, n), n), .16) + .06 * band(noise(n), 2500, 7000), .004, .4))
    save("lib_walls_cover", shape(band(noise(.32), 1800, 7000) * np.hanning(int(.32 * RATE)), .01, .05) * .6 + np.pad(ring(2100, METAL, .1) * .4, (int(.22 * RATE), 0))[:int(.32 * RATE)])
    n = 6.0; t = times(n) # Whole turns, so that it repeats without a seam
    hum = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((50, 1), (100, .6), (150, .25), (201, .12), (43, .4))) * (1 + .12 * np.sin(2 * np.pi * t * 2))
    raw = band(noise(n + 1), 80, 500); k = RATE; raw[:k] = raw[:k] * np.linspace(0, 1, k) + raw[-k:] * np.linspace(1, 0, k)
    save("loop_lib_walls_shaft", hum * .4 + raw[:len(t)] * 1.2 * (1 + .3 * np.sin(2 * np.pi * t * 3)))
    save("lib_walls_settle", mix(1.2, (0, ring(82, METAL, 1.0) + decay(band(noise(1.0), 50, 500), .14), .9), (.35, ring(640, METAL, .5), .12)))
    save("lib_walls_bell", mix(3.0, (0, ring(1180, BELL, 2.8), .8), (.16, ring(1186, BELL, 2.6), .7), (.31, ring(1178, BELL, 2.5), .6), (.45, ring(1184, BELL, 2.4), .45)))
    save("lib_walls_push", mix(.25, (0, decay(band(noise(.1), 800, 5000), .012), .6), (.09, ring(900, WOOD, .1), .4)))
    save("lib_walls_grit", shape(band(noise(.5), 900, 6000) * np.hanning(int(.5 * RATE)) * (dice.random(int(.5 * RATE)) > .6), .02, .2))
    save("lib_walls_springs", mix(1.6, *[(i * .13 + .02 * dice.random(), ring(230 + 60 * dice.random(), METAL, .5), .35 / (1 + i * .4)) for i in range(7)], (0, band(noise(.9), 100, 700) * np.hanning(int(.9 * RATE)), .5)))
    save("lib_walls_chain", mix(.6, *[(i * .035, ring(3200 + 500 * dice.random(), GLASS, .15), .2) for i in range(6)], (.26, ring(700, METAL, .2) + decay(band(noise(.2), 800, 5000), .02), .7)))
    save("lib_walls_drawer", mix(.8, (0, band(noise(.5), 150, 1300) * np.hanning(int(.5 * RATE)), .8), (.44, ring(190, WOOD, .3), .8)))
    s = band(noise(.55), 900, 3800) * np.hanning(int(.55 * RATE)) * (1 + .6 * sine(23, .55))
    save("lib_walls_sip", mix(1.2, (0, s, .5), (.75, ring(520, GLASS, .3), .25)))


def write(path, x, rate, filters):
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x / np.abs(x).max() * .8, rate)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af", filters, "-ar", "24000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2", str(path)], check=True)


def whisper(x, rate): # The shape of each sound is kept, and the voice's own tone is replaced by breath.
    size, hop = 512, 128
    x = np.concatenate([np.zeros(size), x, np.zeros(size)]); window = np.hanning(size)
    breath, out, total = dice.standard_normal(len(x)), np.zeros(len(x)), np.zeros(len(x))
    freqs = np.fft.rfftfreq(size, 1 / rate); lift = np.clip(freqs / 900, .12, 1) * (1 + np.clip((freqs - 1500) / 2500, 0, 1.2))
    for i in range(0, len(x) - size, hop):
        loud = np.abs(np.fft.rfft(x[i:i + size] * window)); smooth = np.convolve(np.pad(loud, 4, "edge"), np.hanning(11)[1:-1] / np.hanning(11).sum(), "valid")
        out[i:i + size] += np.fft.irfft(np.fft.rfft(breath[i:i + size] * window) * smooth * lift) * window; total[i:i + size] += window ** 2
    out = (out / np.maximum(total, .1))[size:-size]
    return out / np.abs(out).max() + .05 * x[size:-size] / np.abs(x).max()


def voices():
    for path in sorted(VOICES.glob("*.ogg")):
        x, rate = soundfile.read(path)
        if path.stem.startswith("cylinder"): # An older throat, a narrow horn and a worn groove
            t = np.arange(len(x) + rate) / rate
            crackle = (dice.random(len(t)) > .99955) * dice.uniform(-1, 1, len(t)) * .5
            thump = .03 * np.sin(2 * np.pi * 62 * t) * np.maximum(0, np.sin(2 * np.pi * 2.6 * t)) ** 8
            wobble = 1 + .16 * np.sin(2 * np.pi * 5.6 * t[:len(x)]) * np.clip(np.sin(2 * np.pi * .31 * t[:len(x)]), 0, 1) # Her voice shakes a little
            y = np.concatenate([x / np.abs(x).max() * wobble, np.zeros(rate)]) * .8
            write(path, y + np.convolve(crackle, [1, .6, .3, .1], "same") + thump + .012 * dice.standard_normal(len(t)), rate, "rubberband=pitch=0.9:formant=preserved,highpass=f=260,lowpass=f=3600,acompressor=threshold=-20dB:ratio=4,loudnorm=I=-19:TP=-2")
        elif path.stem.startswith(("you_", "they_")):
            write(path, whisper(x, rate), rate, ("aecho=0.8:0.6:38|71:0.35|0.2,highpass=f=300,lowpass=f=5200," if path.stem.startswith("they") else "") + "loudnorm=I=-22:TP=-2")
        print("finished", path.stem)


if "voices" in sys.argv[1:]:
    voices()
else:
    sounds()
