#!/usr/bin/env python3
"""Makes the sounds SkyOS uses, with the helpers in tools/audio.

  game/skyos/make_sounds.py            Make whatever is missing
  game/skyos/make_sounds.py key_tap    Make these again

Needs numpy, scipy, soundfile and ffmpeg. Each function's name is its file's name.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools" / "audio"))
from synth import *


def key_tap():
    down = decay(band(noise(0.05), 900, 5200), 0.016) + decay(sine(210, 0.05), 0.02) * 0.5
    return mix(0.16, (0, down, 1.0), (0.062, decay(band(noise(0.03), 1800, 7000), 0.009), 0.35))


def mouse_click():
    return mix(0.14, (0, decay(band(noise(0.03), 2200, 8000), 0.006), 1.0), (0.055, decay(band(noise(0.03), 1700, 6500), 0.005), 0.6))


def skyos_start():
    """Three soft notes going up, like lights coming on in a tower."""
    return room(mix(2.0, *[(i * 0.16, vibes(note, 1.0, loud), 1.0) for i, (note, loud) in enumerate([(57, 0.5), (64, 0.45), (71, 0.4)])],
                    (0.1, shape(strings(45, 1.2, 0.5), 0.4, 0.6), 0.35)), 1.2, 0.3, 3000)


def skyos_mail():
    return room(mix(0.7, (0, vibes(76, 0.2, 0.5), 0.8), (0.11, vibes(81, 0.3, 0.45), 0.8)), 0.5, 0.2)


def skyos_sent():
    return shape(band(noise(0.35), 700, 5000) * np.linspace(0.1, 1, int(0.35 * RATE)) ** 2, 0.05, 0.12)


def skyos_no():
    return mix(0.35, (0, vibes(52, 0.1, 0.6), 0.8), (0.09, vibes(51, 0.1, 0.5), 0.8))


def card():
    return mix(0.2, (0, decay(band(noise(0.12), 1400, 7500), 0.05, 0.012), 1.0), (0.05, decay(band(noise(0.05), 300, 1600), 0.02), 0.7))


if __name__ == "__main__":
    for name in ["key_tap", "mouse_click", "skyos_start", "skyos_mail", "skyos_sent", "skyos_no", "card"]:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name]())
            print("made", name)
