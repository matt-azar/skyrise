#!/usr/bin/env python3
"""The sounds of the bowling lanes: some cut from recordings, some made here.

  tools/audio/bowling_lanes.py                 Make whatever is missing
  tools/audio/bowling_lanes.py bowling_foul    Make these again

The recordings are in the public domain or CC0. docs/assets.csv has their pages.
"""
import subprocess
import sys

from synth import *

ALLEY = "https://archive.org/download/aporee_50788_57922/01BowlingAlley.mp3"
MACHINE_ROOM = "https://archive.org/download/aporee_52897_60444/598ORTFANGERSBowlingmachineroomatColisee190821004.flac"
ROLLING = "https://opengameart.org/sites/default/files/qbr-prev.wav_.mp3"
CLEAN = "highpass=f=55,afftdn=nr=14:nf=-38"
# Our name: recording, start and length in seconds, fade at the end, and filters.
CUTS = {
    "bowling_ball_down": (ALLEY, 1196.21, 0.62, 0.35, CLEAN),
    "bowling_return": (ALLEY, 794.23, 0.6, 0.35, "highpass=f=70,lowpass=f=1500"),
    "bowling_strike_0": (ALLEY, 1737.9, 1.45, 0.6, CLEAN),
    "bowling_strike_1": (ALLEY, 1222.2, 1.4, 0.6, CLEAN),
    "bowling_strike_2": (ALLEY, 1019.32, 1.35, 0.6, CLEAN),
    "bowling_hit_0": (ALLEY, 31.65, 1.0, 0.45, CLEAN),
    "bowling_hit_1": (ALLEY, 4162.77, 1.1, 0.5, CLEAN),
    "bowling_hit_2": (ALLEY, 3956.15, 1.1, 0.5, CLEAN),
    "bowling_bar": (MACHINE_ROOM, 38.2, 0.7, 0.4, "highpass=f=80"),
    "bowling_sweep": (MACHINE_ROOM, 46.55, 1.6, 0.5, "highpass=f=80"),
    "bowling_table": (MACHINE_ROOM, 54.85, 1.5, 0.7, "highpass=f=80"),
    "loop_bowling_machine": (MACHINE_ROOM, 23.6, 9.0, 0, "highpass=f=50"),
    "loop_bowling_roll": (ROLLING, 4.6, 2.2, 0, "highpass=f=45,lowpass=f=5000,acompressor=threshold=0.1:ratio=6:attack=0.1:release=40"),
    "loop_bowling_return": (ROLLING, 4.6, 2.2, 0, "asetrate=30000,aresample=44100,highpass=f=50,lowpass=f=420"),
}


def loop_bowling_dryer():
    x = band(noise(4.5), 250, 5200) * 0.6 + band(noise(4.5), 700, 1500) * 0.5
    t = times(4.5)
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((118, 0.16), (236, 0.1), (472, 0.05), (1190, 0.02)))
    return seamless(x + hum, 0.5)


def pin(pitch):
    body = ring(pitch, [(1, 1, 0.11), (2.63, 0.6, 0.06), (4.1, 0.3, 0.035), (6.4, 0.2, 0.02)], 0.35, 0.02)
    return body + decay(band(noise(0.35), 900, 6000), 0.012) * 0.9


def bowling_pin_0():
    return pin(720)


def bowling_pin_1():
    return pin(860)


def bowling_pin_2():
    return mix(0.45, (0, pin(790), 1), (0.09, pin(930), 0.45))


def bowling_pin_3():
    return pin(640)


def bowling_clack():
    knock = ring(1450, [(1, 1, 0.035), (1.9, 0.6, 0.02), (3.4, 0.3, 0.012)], 0.3)
    return mix(0.35, (0, knock + decay(band(noise(0.3), 1500, 7000), 0.006), 1), (0.002, decay(sine(150, 0.3), 0.05), 0.5))


def bowling_gutter():
    drop = decay(sine(slide(150, 80, 0.5, 0.5), 0.5), 0.16) + ring(310, METAL, 0.5) * 0.25 + decay(band(noise(0.5), 200, 2500), 0.03)
    return mix(0.8, (0, drop, 1), (0.13, drop, 0.35), (0.21, drop, 0.15))


def bowling_whoosh():
    t = np.linspace(0, 1, int(0.4 * RATE))
    return band(noise(0.4), 250, 1600) * np.sin(np.pi * t) ** 3


def bowling_foul():
    """A small, polite buzzer."""
    t = times(0.42)
    x = band(np.sign(np.sin(2 * np.pi * 165 * t)) + 0.5 * np.sign(np.sin(2 * np.pi * 330.7 * t)), 140, 1700)
    return shape(x, 0.012, 0.06)


def pencil(strokes):
    parts, at = [], 0.0
    for long, bright in strokes:
        t = np.linspace(0, 1, int(long * RATE))
        grain = 0.55 + 0.45 * band(noise(long + 0.01), high=70)[: len(t)] * 5
        parts.append((at, band(noise(long + 0.01), 1300, bright)[: len(t)] * np.sin(np.pi * t) ** 0.7 * grain, 1))
        at += long + 0.035
    return mix(at + 0.05, *parts) + mix(at + 0.05, (0, decay(band(noise(0.04), 300, 1500), 0.012), 0.5))


def bowling_pencil_0():
    return pencil([(0.13, 6500), (0.12, 5600)])


def bowling_pencil_1():
    return pencil([(0.09, 5200), (0.07, 6800), (0.11, 6000)])


def bowling_pencil_2():
    return pencil([(0.2, 5600)])


def bowling_pencil_3():
    return pencil([(0.08, 6200), (0.14, 5200)])


def cut(name):
    source, start, long, fade, filters = CUTS[name]
    raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-ss", str(start), "-t", str(long), "-i", source,
                          "-af", filters, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    return seamless(x, min(0.5, long / 4)) if name.startswith("loop_") else shape(x, 0.004, fade)


def main():
    wanted = sys.argv[1:]
    made = {name: made for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name.startswith(("bowling_", "loop_"))}
    for name in [*CUTS, *made]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, cut(name) if name in CUTS else made[name](), 0.8, 3)
            print("made", name)


if __name__ == "__main__":
    main()
