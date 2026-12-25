#!/usr/bin/env python3
"""Builds the pipes of the cathedral's great organ, by adding up their partials.

  python3 tools/audio/cathedral_organ.py [RANK...]          writes art/sounds/cathedral_organ/<rank>.tres
  python3 tools/audio/cathedral_organ.py --check            measures what is there: seams, tuning, peaks
  python3 tools/audio/cathedral_organ.py --small            the bench's and the desk's small sounds

The stops, their loudness and which of them are recorded together are in data/cathedral/organ_stops.json.
A rank has a pipe for every fourth key. Each one speaks (the higher partials and a puff of wind come before
the ground note, as in real flue pipes) and goes over into a stretch that repeats exactly: every partial has a
whole number of waves in it, so there is no seam. Stops recorded together are out of tune with each other by
a fraction of a wave a second, as in a real chorus. A short, early echo of the loft is part of each pipe, since
it gives every note its own color. The long echo is the game's.
"""
import base64
import ctypes
import json
import subprocess
import sys
import tempfile
import zlib
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/sounds/cathedral_organ"
SPEC = json.loads((ROOT / "data/cathedral/organ_stops.json").read_text())
RATE, EVERY = 44100, 4
LOUD = -27.0 # Weighted loudness of a stop at 0 dB, in dB below full scale. The engine sets the final level.
HIGHEST = 112 # Pipes above this break back an octave.
CLEAN = 33 # The least distance in dB between a pipe and what packing it adds.
EARLY = 0.32 # Seconds of echo in a pipe.

# Families: keys sound this many semitones higher (16-foot ranks are written an octave up), what they are.
FLUES = {"principal": 0, "geigen": 0, "gamba": 0, "viole": 0, "dulciana": 0, "flute": 0, "gedeckt": 0, "bourdon": -12, "wood": -12, "echo": 0}
REEDS = {"trumpet": 0, "cornopean": 0, "oboe": 0, "cremona": 0, "vox": 0, "chamade": 0, "bombarde": -12}
# Mixtures: from this key on, which partial-like intervals sound. Ratios are pure.
MIXTURES = {
    "mixture": [(0, (3, 4, 6, 8)), (48, (2, 3, 4, 6)), (60, (1.5, 2, 3, 4)), (72, (1.5, 2, 3, 4)), (84, (1, 1.5, 2, 3))],
    "plein_jeu": [(0, (4, 6, 8)), (48, (4, 6, 8)), (60, (3, 4, 6)), (72, (2, 3, 4)), (84, (1.5, 2, 3))],
    "pedal_mixture": [(0, (3, 4, 6)), (52, (2, 3, 4))],
}


def hertz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def partials(kind, f, dice):
    """Loudness in dB of partials 1, 2, 3... of a pipe at f hertz."""
    n = np.arange(1, max(2, int(min(11000 / f, 90))) + 1)
    at = n * f
    note = 69 + 12 * np.log2(f / 440)
    slope = np.interp(note, [24, 48, 60, 84, 108], [4.6, 5.6, 7.0, 10.0, 13.0]) # dB lost in each octave of partials.
    log = np.log2(n)
    odd = n % 2 == 1
    if kind in ("principal", "dulciana", "geigen"):
        a = -slope * {"principal": 1.0, "dulciana": 1.12, "geigen": 0.8}[kind] * log - 3.0 * (at / 3000) ** 1.1
        a[1] += {"principal": 1.0, "dulciana": -1.0, "geigen": 2.5}[kind]
    elif kind in ("gamba", "viole"):
        a = -slope * (0.62 if kind == "gamba" else 0.5) * log - 3.0 * (at / (4200 if kind == "gamba" else 5200)) ** 1.2
        a[0] -= np.interp(note, [36, 60, 84], [9, 5, 1]) * (0.7 if kind == "gamba" else 1.0)
    elif kind in ("flute", "echo"):
        a = -11.5 * log - 5.0 * (n > 2) - 4.0 * (at / 2600) ** 1.1
        a[1] += np.interp(note, [40, 84], [3, -4])
    elif kind in ("gedeckt", "bourdon"):
        third = np.interp(note, [24, 48, 72, 96], [-5, -10, -17, -26])
        a = np.where(odd, third - 7.5 * (log - np.log2(3)), -27 - 6 * log) - 3.0 * (at / 3000)
        a[0] = 0
    elif kind == "wood":
        a = -7.5 * log - 3.0 * (n > 2) - 5.0 * (at / 900)
    else:
        peak, rise, fall = {"trumpet": (1250, 3.6, 10), "cornopean": (900, 4.0, 11), "oboe": (1100, 6.5, 14), "cremona": (950, 1.5, 9.5),
                            "vox": (560, 2.0, 5.5), "chamade": (1900, 4.6, 8), "bombarde": (480, 4.4, 8.5)}[kind]
        x = np.log2(at / peak)
        a = np.where(x < 0, rise * x, -fall * x)
        if kind == "cremona": # A cylinder closed at the reed: the even partials are nearly missing in the bass.
            a -= np.where(odd, 0, 17 * np.exp(-n / 9))
        if kind == "vox": # A short tube with the vowel of a voice.
            for middle, high, wide in ((560, 5, 0.25), (1050, 7, 0.22), (2500, 9, 0.25)):
                a += high * np.exp(-(np.log2(at / middle) / wide) ** 2)
        if kind == "oboe":
            a += 6 * np.exp(-(np.log2(at / 2700) / 0.3) ** 2)
    rough = dice.normal(0, 1.2, len(n)) # No two pipes are alike.
    rough[0] *= 0.4
    return a + rough


def loft(dice):
    """The first echoes of the stone round the pipes."""
    t = np.arange(int(EARLY * RATE)) / RATE
    x = dice.normal(0, 1, len(t)) * np.exp(-t * 6.9 / 0.9) * np.minimum(t / 0.018, 1) * np.minimum((EARLY - t) / 0.12, 1)
    X = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / RATE)
    x = np.fft.irfft(X / (1 + (hz / 3200) ** 2), len(x))
    x *= 0.36 / np.sqrt(np.sum(x ** 2))
    x[0] = 1.0
    return x


def weight(hz):
    """How much of each pitch the ear counts, roughly as in BS.1770, with less bass than that."""
    return (hz / 90) ** 2 / (1 + (hz / 90) ** 2) * (1 + 0.6 * (hz / 1800) ** 2 / (1 + (hz / 1800) ** 2))


def heard(loop):
    """Weighted loudness in dB of one turn of a loop."""
    return 10 * np.log10(np.sum(np.abs(np.fft.rfft(loop) * 2 / len(loop) * weight(np.fft.rfftfreq(len(loop), 1 / RATE))) ** 2) / 2)


def ramp(t, start, long):
    return np.sin(np.clip((t - start) / long, 0, 1) * np.pi / 2) ** 2


def pipe(kind, f, count, total, dice, away=0.0):
    """One pipe: `total` samples, of which the last ones repeat every `count`. `away` is hertz out of tune."""
    turns = max(1, round((f + away) * count / RATE))
    f = turns * RATE / count
    n_db = partials(kind, f, dice)
    n = np.arange(1, len(n_db) + 1)
    keep = (n * turns < count * 0.24) & (n_db > n_db.max() - 72)
    keep[0] = True
    reed = kind in REEDS
    t = np.arange(total) / RATE
    groups = [(1, 1), (2, 2), (3, 3), (4, 4), (5, 6), (7, 9), (10, 14), (15, 24), (25, 99)]
    speech = np.clip((11 if reed else {"viole": 26, "gamba": 23, "gedeckt": 13}.get(kind, 17)) / f, 0.014, 0.1 if reed else 0.32)
    out = np.zeros(total)
    steady = np.zeros(count // 2 + 1, complex)
    for low, high in groups:
        X = np.zeros(count // 2 + 1, complex)
        for i in n[(n >= low) & (n <= high) & keep]:
            a = 10 ** (n_db[i - 1] / 20) * np.exp(1j * dice.uniform(0, 2 * np.pi))
            X[i * turns] += a
            for d in (1, 2, 3): # The wind is never quite still.
                if i * turns - d > 0:
                    w = a * 0.011 / d * (0.6 if reed else 1.0) * np.sqrt(min(i, 6))
                    X[i * turns + d] += w * np.exp(1j * dice.uniform(0, 6.283))
                    X[i * turns - d] += w * np.exp(1j * dice.uniform(0, 6.283))
        if not X.any():
            continue
        steady += X
        wave = np.fft.irfft(X, count) * count / 2
        middle = np.sqrt(low * min(high, 40))
        if reed:
            rise = ramp(t, speech * 0.02 * middle, speech)
        else:
            long = speech * middle ** -0.35
            rise = ramp(t, speech * 0.28 if low == 1 else 0.0, long)
            jump = {2: 0.7, 3: 0.55, 4: 0.35}.get(low, 0.15) * (2.4 if kind in ("gedeckt", "bourdon") and low == 3 else 1.0)
            rise = rise * (1 + jump * np.exp(-((t - long * 0.8) / (long * 0.7)) ** 2))
        out += rise * wave[np.arange(total) % count]
    # The wind itself: a puff as the pipe speaks, then a breath under the tone.
    hz = np.fft.rfftfreq(count, 1 / RATE)
    middle = np.clip(f * 4.5, 500, 5200)
    breath = np.exp(-(np.log2(np.maximum(hz, 1) / middle) / 1.1) ** 2) * dice.normal(0, 1, len(hz)) * np.exp(1j * dice.uniform(0, 6.283, len(hz)))
    breath *= np.sqrt(np.sum(np.abs(steady) ** 2) / np.sum(np.abs(breath) ** 2)) * 10 ** ({"gedeckt": -41, "bourdon": -42, "flute": -40, "echo": -38, "viole": -44}.get(kind, -52 if reed else -46) / 20)
    puff = 1 + ({"gedeckt": 13, "bourdon": 9, "flute": 9}.get(kind, 4 if reed else 7)) * np.exp(-((t - speech * 0.35) / (speech * 0.4)) ** 2)
    out += np.fft.irfft(breath, count)[np.arange(total) % count] * count / 2 * puff * ramp(t, 0, speech * 0.4)
    # Every stop is as loud as the next at 0 dB, but the deepest pipes are not blown up to be heard.
    power = np.abs(steady) ** 2 / 2
    ear = 10 * np.log10(np.sum(power * weight(hz) ** 2))
    real = 10 * np.log10(np.sum(power))
    note = 69 + 12 * np.log2(f / 440)
    want = LOUD - 0.05 * max(note - 60, 0) + 0.03 * max(60 - note, 0)
    return out * 10 ** (min(want - ear, LOUD + 9 - real) / 20)


def members():
    """What to record: rank -> (lowest key, highest key, function of a key giving [(family, sounding note, dB)])."""
    found = {}
    alone = lambda kind: lambda key: [(kind, (key if kind in MIXTURES else key + {**FLUES, **REEDS}[kind]), 0.0)]
    for division in SPEC["divisions"].values():
        for stop in division["stops"]:
            if stop["rank"]:
                low, high, _ = found.get(stop["rank"], (999, 0, None))
                found[stop["rank"]] = (min(low, division["low"] + stop["up"]), max(high, min(division["high"] + stop["up"], HIGHEST)), alone(stop["rank"]))
        by_id = {q["id"]: q for q in division["stops"]}
        for group in division["together"]:
            found[group["id"]] = (division["low"], division["high"], lambda key, of=[by_id[i] for i in group["of"]]: [
                (q["rank"], fold(key + q["up"]) + (0 if q["rank"] in MIXTURES else {**FLUES, **REEDS}[q["rank"]]), q["db"]) for q in of])
    found["echo"] = (36, 96, alone("echo"))
    return found


def fold(key):
    while key > HIGHEST:
        key -= 12
    return key


def record(kinds, key, seed, long=None):
    """A sample for one key: (samples, where it starts to repeat, how many repeat). `long` is how many seconds repeat."""
    dice = np.random.default_rng(seed)
    ground = min(note for kind, note, _ in kinds)
    long = long or np.interp(ground, [24, 48, 72, 96], [2.0, 1.8, 1.3, 1.0])
    f = hertz(ground)
    count = round(round(long * f) * RATE / f)
    speech = np.clip(26 / f, 0.03, 0.42)
    start = int((speech + EARLY) * RATE) + 64
    total = start + count + 16
    dry, power = np.zeros(total), 0.0
    for i, (kind, note, db) in enumerate(kinds):
        away = 0.0 if i == 0 else dice.normal(0, 0.3) * min(1.0, (hertz(note) / 262) ** 0.5)
        if kind in MIXTURES:
            ratios = [r for k, r in MIXTURES[kind] if k <= key][-1]
            for j, ratio in enumerate(ratios):
                one = pipe("principal", hertz(note) * ratio, count, total, dice, dice.normal(0, 0.35)) * 10 ** ((db - 6 - 0.8 * j) / 20)
                dry, power = dry + one, power + 10 ** (heard(one[start:start + count]) / 10)
        else:
            one = pipe(kind, hertz(note), count, total, dice, away) * 10 ** (db / 20)
            dry, power = dry + one, power + 10 ** (heard(one[start:start + count]) / 10)
    wet = fftconvolve(dry, loft(dice))[:total]
    wet *= 10 ** ((10 * np.log10(power) - heard(wet[start:start + count])) / 20) # The echo and the beats may color a note, but not make it louder.
    wet[:90] *= np.linspace(0, 1, 90)
    return wet, start, count


def packer():
    folder = Path(tempfile.gettempdir()) / "cathedral_organ_qoa"
    folder.mkdir(exist_ok=True)
    source, library = ROOT / "tools/audio/cathedral_organ_qoa.c", folder / "qoa.so"
    if not library.exists() or library.stat().st_mtime < source.stat().st_mtime:
        subprocess.run(["cc", "-O3", "-shared", "-fPIC", "-o", str(library), str(source)], check=True)
    c = ctypes.CDLL(str(library))
    c.pack.restype = ctypes.c_long
    return c


def pack(x):
    whole = np.round(np.clip(x, -1, 1) * 32767).astype(np.int16)
    room = ctypes.create_string_buffer(len(whole) + 4096)
    size = packer().pack(whole.ctypes.data_as(ctypes.c_void_p), ctypes.c_uint(len(whole)), ctypes.c_uint(RATE), room)
    return room.raw[:size]


def unpack(data):
    out = np.zeros(int.from_bytes(data[4:8], "big"), np.int16)
    packer().unpack(data, out.ctypes.data_as(ctypes.c_void_p))
    return out / 32767


def build(rank):
    low, high, of = members()[rank]
    keys = list(range(low + 1, high + 1, EVERY)) # One key lower and two higher take their pipe from here.
    parts, notes, gains, whole = [], [], [], 0
    for key in keys:
        x, start, count = record(of(key), key, zlib.crc32(f"{rank}{key}".encode()))
        peak = np.max(np.abs(x))
        data, form = pack(x / peak * 0.8), 3
        lost = np.std(x) / peak * 0.8 / np.std(unpack(data) - x / peak * 0.8)
        if lost < 10 ** (CLEAN / 20): # Some high pipes pack badly. They are kept whole, and shorter.
            x, start, count = record(of(key), key, zlib.crc32(f"{rank}{key}".encode()), 0.55)
            peak = np.max(np.abs(x))
            data, form, whole = np.round(x / peak * 0.8 * 32767).astype("<i2").tobytes(), 1, whole + 1
        notes.append(key)
        gains.append(round(float(20 * np.log10(peak / 0.8)), 3))
        parts.append(f'[sub_resource type="AudioStreamWAV" id="k{key}"]\ndata = PackedByteArray("{base64.b64encode(data).decode()}")\n'
                     f'format = {form}\nloop_mode = 1\nloop_begin = {start}\nloop_end = {start + count}\nmix_rate = {RATE}\n')
    text = '[gd_resource type="Resource" script_class="CathedralOrganRank" format=4]\n\n[ext_resource type="Script" path="res://game/props/cathedral/organ_rank.gd" id="1"]\n\n'
    text += "\n".join(parts) + f'\n[resource]\nscript = ExtResource("1")\nkeys = PackedInt32Array({", ".join(map(str, notes))})\n'
    text += f'gains = PackedFloat32Array({", ".join(map(str, gains))})\npipes = Array[AudioStreamWAV]([{", ".join(f"SubResource(\"k{k}\")" for k in notes)}])\n'
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{rank}.tres").write_text(text)
    return f"{rank}: {len(keys)} pipes, keys {keys[0]} to {keys[-1]}, {whole} of them unpacked, {len(text) / 1e6:.2f} MB"


def read(rank):
    """The pipes in a rank's file: {key: (samples, start, end, gain in dB)}."""
    import re
    text = (OUT / f"{rank}.tres").read_text()
    gains = [float(v) for v in re.search(r"gains = PackedFloat32Array\((.*?)\)", text)[1].split(",")]
    found = re.findall(r'id="k(-?\d+)"\]\ndata = PackedByteArray\("(.*?)"\)\nformat = (\d)\nloop_mode = 1\nloop_begin = (\d+)\nloop_end = (\d+)', text)
    plain = lambda d, form: unpack(d) if form == "3" else np.frombuffer(d, "<i2") / 32767
    return {int(k): (plain(base64.b64decode(d), form), int(a), int(e), g) for (k, d, form, a, e), g in zip(found, gains)}


def check(rank):
    """Worst seam, tuning, loss in packing and level jumps of a rank."""
    low, high, of = members()[rank]
    seams, cents, noise, loud, peaks = [], [], [], [], []
    for key, (x, a, e, gain) in read(rank).items():
        # A seam shows as a step larger than the steps beside it, or as a turn the wave doesn't make elsewhere.
        joined = np.concatenate([x[e - 400:e], x[a:a + 400]])
        bend = np.abs(np.diff(joined, 2))
        seams.append(np.max(bend[396:402]) / np.max(np.abs(np.diff(x[a:e], 2))))
        noise.append(20 * np.log10(np.std(x[a:e]) / (np.std(x[e:e + 16] - x[a:a + 16]) + 1e-9)))
        peaks.append(np.max(np.abs(x)))
        kinds = of(key)
        ground = min(n for _, n, _ in kinds) if rank not in MIXTURES else None
        if ground is not None:
            f = hertz(ground)
            power = np.abs(np.fft.rfft(x[a:e])) ** 2
            hz = np.arange(len(power)) * RATE / (e - a)
            # The middle of each of the first partials, and of those the strongest.
            near = [(hz > i * f * 0.98) & (hz < i * f * 1.02) for i in (1, 2, 3)]
            i = int(np.argmax([np.sum(power[q]) for q in near]))
            cents.append(1200 * np.log2(np.sum(hz[near[i]] * power[near[i]]) / np.sum(power[near[i]]) / f / (i + 1)))
        loud.append(gain + 20 * np.log10(np.std(x[a:e])))
    return (f"{rank:18s} {len(seams):3d} pipes  seam {max(seams):.2f} of the wave's own bend  pitch off by at most {max(map(abs, cents), default=0):.2f} cents"
            f"  ends agree to {min(noise):.0f} dB  level {min(loud):.1f} to {max(loud):.1f} dB  peak {max(peaks):.2f}")


if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if not a.startswith("-")] or list(members())
    if "--small" in sys.argv:
        import cathedral_organ_small
        cathedral_organ_small.main()
    else:
        packer()
        with Pool(3) as pool:
            for line in pool.imap(check if "--check" in sys.argv else build, wanted):
                print(line, flush=True)
