#!/usr/bin/env python3
"""Makes the theater's sounds and the sampled pianos.

  uv run --with numpy tools/theater/sounds.py          Make whatever is missing
  uv run --with numpy tools/theater/sounds.py --all    Make everything again

Machines and mechanisms are drawn as waveforms here, so they are our own work.
The instruments are CC0 recordings from the Versilian Community Sample Library.
Needs ffmpeg.
"""
import json
import re
import subprocess
import sys
import urllib.parse
import urllib.request
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent.parent
SOUNDS = ROOT / "art" / "sounds"
PIANOS = ROOT / "art" / "sounds" / "piano"
WORK = ROOT / "out" / "sounds"
RATE = 44100
VCSL = "https://raw.githubusercontent.com/sgossner/VCSL/master/"
TREE = "https://api.github.com/repos/sgossner/VCSL/git/trees/master?recursive=1"
STRUCK = "Idiophones/Struck Idiophones/"
# Our name: the recording, its longest useful length, and loudness.
FOLEY = {
    "foley_slapstick": (STRUCK + "Slapstick/slapstick_rr1.wav", 1.2, 0.9),
    "foley_ratchet": (STRUCK + "Ratchet/Ratchet1_Crank_rr1_Mid.wav", 3, 0.7),
    "foley_gong": (STRUCK + "Gong 1/gong_f.wav", 9, 0.8),
    "foley_flexatone": (STRUCK + "Flexatone/flexatone_long.wav", 4, 0.7),
    "foley_bowed": (STRUCK + "Suspended Cymbal 1/susCymb1_bow_13.wav", 7, 0.6),
    "foley_siren": ("Aerophones/Free Aerophones/Siren/Main_SirenWhistle-005.wav", 5, 0.6),
    "foley_train": ("Aerophones/Edge-blown Aerophones/Train Whistle, Toy/Main_TrainLow_Double-001.wav", 4, 0.6),
}
random = np.random.default_rng(7)


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def noise(length):
    return random.uniform(-1, 1, int(length * RATE))


def band(signal, low, high):
    """Keeps only the frequencies from low to high, with soft edges."""
    spectrum = np.fft.rfft(signal)
    pitch = np.fft.rfftfreq(len(signal), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(pitch, 1)) ** 6) / (1 + (pitch / high) ** 6)
    return np.fft.irfft(spectrum * keep, len(signal))


def knock(pitch, length, hardness=1.0, dull=0.02):
    """Something hard hitting something: a few dying tones and a click."""
    t = seconds(length)
    body = sum(np.sin(2 * np.pi * pitch * ratio * t + i) * np.exp(-t / (dull / ratio ** 0.5)) / (i + 1)
               for i, ratio in enumerate((1, 1.62, 2.41, 3.9)))
    return body * 0.5 + band(noise(length), 900, 9000) * np.exp(-t / 0.004) * hardness


def mix(length, *parts):
    """Each part is (start in seconds, signal, volume)."""
    total = np.zeros(int(length * RATE))
    for start, signal, volume in parts:
        at = max(int(start * RATE), 0)
        signal = signal[:max(len(total) - at, 0)]
        total[at:at + len(signal)] += signal * volume
    return total


def seamless(signal, fade=0.5):
    """Folds the end over the beginning, so that it can repeat."""
    count = int(fade * RATE)
    ramp = np.sqrt(np.linspace(0, 1, count))
    body = signal[:-count].copy()
    body[:count] = body[:count] * ramp + signal[-count:] * ramp[::-1]
    return body


def projector():
    # The claw pulls a frame down 16 times a second, over the motor.
    length = 4.0
    t = seconds(length)
    parts = [(0, np.sin(2 * np.pi * 100 * t) * 0.05 + band(noise(length), 200, 1400) * 0.10, 1)]
    for i in range(int(length * 16)):
        parts.append((i / 16 + random.normal(0, 0.0008), knock(620 + random.normal(0, 25), 0.05, 0.9, 0.006), random.uniform(0.5, 0.62)))
        parts.append((i / 16 + 0.026, knock(1150, 0.03, 0.6, 0.004), 0.28))
    return mix(length, *parts)


def tail():
    # The end of the film slapping round on the full reel.
    return mix(4.0, *[(i * 0.25, knock(260, 0.12, 1.4, 0.012), 0.7 + 0.2 * (i % 2)) for i in range(16)],
               (0, band(noise(4), 150, 900) * 0.12, 1))


def switch():
    return mix(0.3, (0, knock(380, 0.2, 1.0, 0.012), 0.7), (0.045, knock(240, 0.2, 0.6, 0.018), 0.9))


def lamp():
    t = seconds(1.8)
    buzz = np.sign(np.sin(2 * np.pi * 120 * t)) * band(noise(1.8), 1500, 8000) * np.exp(-t / 0.3)
    hum = np.sin(2 * np.pi * 120 * t) * 0.15 * np.minimum(t * 6, 1) * np.minimum((1.8 - t) * 2, 1)
    return mix(1.8, (0, knock(300, 0.2), 0.8), (0.06, buzz, 0.7), (0.06, hum, 0.8))


def curtain():
    length = 5.0
    t = seconds(length)
    motor = sum(np.sin(2 * np.pi * f * t) for f in (58, 116, 233)) * 0.07
    rings = band(noise(length), 2500, 9000) * (0.4 + 0.6 * band(noise(length), 1, 14) / 0.02).clip(0, 1.4) * 0.14
    cloth = band(noise(length), 200, 1800) * 0.3
    return (motor + rings + cloth) * np.minimum(t * 5, 1) * np.minimum((length - t) * 2, 1)


def reel():
    # A metal can of film set down.
    return mix(0.9, (0, knock(410, 0.6, 0.8, 0.07), 0.7), (0.05, knock(660, 0.5, 0.5, 0.06), 0.4), (0.13, knock(430, 0.4, 0.3, 0.05), 0.3))


def pop(pitch):
    return mix(0.12, (0, knock(pitch, 0.1, 1.6, 0.007), 0.9))


def warmer():
    length = 3.5
    return seamless(band(noise(length), 300, 5000) * 0.10 + band(noise(length), 60, 200) * 0.3)


def pour():
    length = 3.5
    t = seconds(length)
    bubbles = np.zeros(len(t))
    for i in range(420):
        at = random.uniform(0, length - 0.06)
        pitch = random.uniform(500, 1900)
        s = seconds(0.04)
        blip = np.sin(2 * np.pi * (pitch + 6000 * s) * s) * np.exp(-s / 0.009)
        start = int(at * RATE)
        bubbles[start:start + len(blip)] += blip * random.uniform(0.1, 0.4)
    return seamless(band(noise(length), 1200, 9000) * 0.16 + bubbles)


def fizz():
    t = seconds(2.5)
    return band(noise(2.5), 4000, 15000) * np.exp(-t / 0.8) * 0.5


def ice():
    return mix(0.8, *[(random.uniform(0, 0.35), knock(random.uniform(1900, 3400), 0.2, 0.3, 0.02), 0.4) for _ in range(7)])


def crunch():
    return mix(0.45, *[(random.uniform(0, 0.25), band(noise(0.05), 900, 6000) * np.exp(-seconds(0.05) / 0.012), random.uniform(0.4, 1)) for _ in range(9)])


def flash():
    t = seconds(1.6)
    whine = np.sin(2 * np.pi * np.cumsum(2500 + 5200 * (1 - np.exp(-t / 0.7))) / RATE) * 0.05 * np.minimum(t * 3, 1) * (1.6 - t) / 1.6
    return mix(1.6, (0, band(noise(0.25), 400, 12000) * np.exp(-seconds(0.25) / 0.03), 1.0), (0.02, knock(210, 0.2), 0.7), (0.1, whine, 1))


def printer():
    parts = [(i * 0.055, knock(900 + 200 * (i % 3), 0.05, 1, 0.005), 0.5) for i in range(18)]
    return mix(1.4, *parts, (1.08, band(noise(0.16), 1500, 9000) * np.linspace(0.2, 1, int(0.16 * RATE)), 0.7))


def splice():
    return mix(0.5, (0, band(noise(0.07), 1500, 9000) * np.linspace(0.3, 1, int(0.07 * RATE)), 0.5), (0.08, knock(520, 0.25, 1, 0.02), 0.9))


def tile():
    return mix(0.2, (0, knock(1050, 0.12, 0.7, 0.008), 0.7), (0.03, knock(780, 0.1, 0.4, 0.008), 0.4))


def creak():
    length = 0.7
    t = seconds(length)
    pitch = 170 + 60 * np.sin(t * 7)
    ticks = (np.cumsum(pitch) / RATE) % 1
    return band(np.exp(-ticks * 9) * 2 - 0.3, 250, 3500) * np.sin(np.pi * t / length) ** 0.5 * 0.7


def crank():
    # A canvas drum turning on wooden slats: the old way to make wind.
    length = 7.0
    t = seconds(length)
    swell = np.sin(np.pi * t / length) ** 1.3 * (0.75 + 0.25 * np.sin(2 * np.pi * 0.45 * t))
    low = band(noise(length), 250, 800) * (1 - swell) * swell * 2
    return (low + band(noise(length), 500, 1700) * swell ** 2 * 1.4)


def thunder():
    # A hanging steel sheet, shaken.
    length = 6.0
    t = seconds(length)
    shake = 0.55 + 0.45 * np.sin(2 * np.pi * (5.5 * t - 0.25 * t * t))
    roar = band(noise(length), 35, 260) * 2.8 + band(noise(length), 260, 2200) * 0.35 * np.exp(-t / 0.9)
    return np.tanh(roar * shake * np.exp(-t / 1.9) * np.minimum(t * 40, 1) * 1.7) * 0.9


def rain():
    # Dried peas rolling in a drum.
    length = 6.0
    t = seconds(length)
    drops = np.zeros(len(t))
    for start in random.integers(0, len(t) - 400, 2600):
        s = np.arange(300) / RATE
        drops[start:start + 300] += np.sin(2 * np.pi * random.uniform(2200, 6500) * s) * np.exp(-s / 0.0012) * random.uniform(0.1, 0.8)
    return (drops * 0.5 + band(noise(length), 1500, 8000) * 0.16) * np.sin(np.pi * t / length) ** 0.4


def hooves():
    # Two halves of a coconut shell on a tray of gravel.
    parts = []
    for i in range(6):
        for beat, pitch in ((0, 640), (0.17, 560), (0.30, 760)):
            parts.append((i * 0.5 + beat, knock(pitch + random.normal(0, 18), 0.12, 0.25, 0.015), 0.75))
            parts.append((i * 0.5 + beat, band(noise(0.05), 1500, 6000) * np.exp(-seconds(0.05) / 0.015), 0.14))
    return mix(3.2, *parts)


def footsteps():
    parts = []
    for i in range(6):
        for heel in (0, 0.09):
            grit = band(noise(0.16), 700, 7000) * np.exp(-seconds(0.16) / 0.045)
            parts += [(i * 0.55 + heel, grit, 0.55), (i * 0.55 + heel, knock(120, 0.1, 0.1, 0.02), 0.5)]
    return mix(3.6, *parts)


def bell():
    t = seconds(4)
    tones = ((880, 1), (884, 0.6), (2430, 0.5), (4700, 0.25))
    return sum(np.sin(2 * np.pi * f * t) * np.exp(-t / (1.3 * 880 / f)) * a for f, a in tones) * 0.4


def door():
    # A heavy door, a long way down a hall.
    return mix(1.8, (0, knock(74, 0.9, 0.12, 0.13), 1.0), (0.02, band(noise(0.8), 60, 500) * np.exp(-seconds(0.8) / 0.14), 0.7),
               (0.06, knock(190, 0.4, 0.3, 0.04), 0.35))


MADE = {
    "loop_projector": projector, "loop_film_tail": tail, "loop_warmer": warmer, "loop_pour": pour,
    "switch": switch, "lamp_strike": lamp, "curtain": curtain, "film_can": reel, "pop_0": lambda: pop(700),
    "pop_1": lambda: pop(950), "pop_2": lambda: pop(560), "fizz": fizz, "ice": ice, "crunch": crunch, "flash": flash,
    "splice": splice, "tile": tile, "creak": creak, "foley_wind": crank, "foley_thunder": thunder,
    "foley_rain": rain, "foley_hooves": hooves, "foley_steps": footsteps, "foley_bell": bell, "foley_door": door,
}


def encode(source, target, *filters):
    target.parent.mkdir(parents=True, exist_ok=True)
    command = ["ffmpeg", "-v", "error", "-y", "-i", str(source), "-ac", "1"]
    if filters:
        command += ["-af", ",".join(filters)]
    subprocess.run([*command, "-ar", str(RATE), "-c:a", "libvorbis", "-q:a", "3", str(target)], check=True)


def make(name):
    signal = MADE[name]()
    signal = signal / max(np.abs(signal).max(), 1e-6) * 0.7
    if not name.startswith("loop_"):
        signal[-200:] *= np.linspace(1, 0, 200)
    path = WORK / (name + ".wav")
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes((signal * 32767).astype("<i2").tobytes())
    encode(path, SOUNDS / (name + ".ogg"))


def fetch(place):
    path = WORK / re.sub(r"[^A-Za-z0-9.]", "_", place)
    if not path.exists():
        with urllib.request.urlopen(VCSL + urllib.parse.quote(place), timeout=120) as reply:
            path.write_bytes(reply.read())
    return path


def foley(name):
    place, longest, volume = FOLEY[name]
    path = fetch(place)
    encode(path, SOUNDS / (name + ".ogg"), "silenceremove=start_periods=1:start_threshold=-50dB",
           f"atrim=end={longest}", f"afade=t=out:st={longest * 0.7}:d={longest * 0.3}", "loudnorm=I=-18:TP=-2", f"volume={volume}")


def piano_jobs():
    """Every fourth note. The game shifts these by at most two semitones."""
    with urllib.request.urlopen(TREE, timeout=60) as reply:
        places = [item["path"] for item in json.load(reply)["tree"]]
    steps = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
    kinds = {
        "upright": (r"Upright Piano, Knight/Sustains/Player_vl2_rr1_([A-G]#?)(-?\d)\.wav", ("A", "C#", "F"), 2),
        "grand": (r"Grand Piano, Steinway B/Sus/.*_([A-G]#?)(\d)_vl3_rr1\.wav", ("C", "E", "G#"), 1),
    }
    for kind, (pattern, notes, shift) in kinds.items():
        for place in places:
            found = re.search(pattern, place)
            if found and found[1] in notes:
                yield kind, 12 * (int(found[2]) + shift) + steps[found[1]], place


def piano(job):
    kind, note, place = job
    longest = float(np.interp(note, [24, 60, 96], [11, 8, 3]))
    # Keep the notes' own differences in loudness, so the keyboard stays even.
    encode(fetch(place), PIANOS / f"{kind}_{note}.ogg", "silenceremove=start_periods=1:start_threshold=-46dB",
           f"atrim=end={longest}", f"afade=t=out:st={longest * 0.5}:d={longest * 0.5}", "volume=2.0", "alimiter=limit=0.9")


def main():
    again = "--all" in sys.argv
    WORK.mkdir(parents=True, exist_ok=True)
    (ROOT / "out" / ".gdignore").touch()
    for name in MADE:
        if again or not (SOUNDS / (name + ".ogg")).exists():
            make(name)
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(foley, [name for name in FOLEY if again or not (SOUNDS / (name + ".ogg")).exists()]))
        if again or not PIANOS.exists():
            list(pool.map(piano, piano_jobs()))


main()
