#!/usr/bin/env python3
"""The sounds of the basketball court: bounces cut from recordings, the rest made here.

  tools/audio/gym_court.py                   Make whatever is missing
  tools/audio/gym_court.py gym_court_horn    Make these again

The recordings are in the public domain. docs/assets.csv has their pages.
"""
import subprocess
import sys

from synth import *

DRY = "https://archive.org/download/aporee_55183_63073/STE006amidonierbasketwav.mp3"
HALL = "https://archive.org/download/aporee_16824_19571/ustieditaporee.mp3"
# Our name: recording, start and length in seconds, fade at the end, and filters.
CUTS = {
    "bounce_a": (DRY, 172.625, 0.42, 0.3), "bounce_b": (DRY, 166.915, 0.42, 0.3), "bounce_c": (DRY, 45.795, 0.42, 0.3),
    "bounce_d": (DRY, 27.395, 0.4, 0.3), "far_a": (HALL, 25.425, 1.1, 0.7), "far_b": (HALL, 137.935, 1.1, 0.7), "far_c": (HALL, 112.975, 1.1, 0.7),
}
ROOM = dict(seconds=0.7, wet=0.16, bright=3200)


def cut(name):
    source, start, long, fade = CUTS[name]
    page = subprocess.run(["curl", "-sfL", source], check=True, capture_output=True).stdout
    raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", "pipe:0", "-ss", str(start), "-t", str(long + 0.06),
                          "-af", "highpass=f=60,afftdn=nr=12:nf=-40", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         input=page, check=True, capture_output=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    x = x[max(0, np.argmax(np.abs(x) > np.max(np.abs(x)) * 0.3) - int(0.003 * RATE)):] # Starts on the bounce.
    return shape(x / np.max(np.abs(x)), 0.002, fade)


def on_wood(name, pitch):
    """A recorded bounce with the give of a sprung maple floor under it."""
    boards = decay(sine(slide(pitch * 1.25, pitch, 0.4, 0.3), 0.4), 0.13, 0.003)
    slap = decay(band(noise(0.4), 700, 3600), 0.02)
    ping = decay(sine(pitch * 5.1, 0.4), 0.05) * 0.5
    return room(mix(0.5, (0, cut(name), 1), (0.001, boards, 0.7), (0, slap, 0.3), (0.001, ping, 0.16)), **ROOM)


def gym_court_bounce_0():
    return on_wood("bounce_a", 92)


def gym_court_bounce_1():
    return on_wood("bounce_b", 97)


def gym_court_bounce_2():
    return on_wood("bounce_c", 88)


def gym_court_bounce_3():
    return on_wood("bounce_d", 94)


def gym_court_far_0():
    return band(cut("far_a"), high=1500)


def gym_court_far_1():
    return band(cut("far_b"), high=1500)


def gym_court_far_2():
    return band(cut("far_c"), high=1500)


def iron(pitch, long):
    """The rim, and the bolts and springs behind it."""
    hoop = ring(pitch, [(1, 1, 0.34), (1.52, 0.7, 0.26), (2.31, 0.55, 0.2), (3.18, 0.4, 0.13), (4.7, 0.25, 0.08)], long, 0.01)
    springs = silence(long)
    at = 0.012
    for i in range(9):
        springs += mix(long, (at, decay(band(noise(0.06), 1400, 6500), 0.014), 0.5 * 0.74 ** i))
        at += 0.021 + 0.004 * i
    return hoop * 0.75 + springs + decay(band(noise(long), 200, 1800), 0.02) * 0.8 + decay(sine(pitch * 0.36, long), 0.09) * 0.7


def gym_court_rim_0():
    return room(iron(392, 0.7), **ROOM)


def gym_court_rim_1():
    return room(iron(431, 0.6), **ROOM)


def gym_court_rim_2():
    return room(iron(367, 0.8), **ROOM)


def gym_court_rim_soft():
    return room(iron(410, 0.4) * np.linspace(1, 0, int(0.4 * RATE)) + 0, **ROOM)


def gym_court_dunk():
    x = iron(350, 1.4)
    return room(mix(1.5, (0, x, 1), (0.09, iron(372, 0.8), 0.6), (0.2, iron(361, 0.7), 0.4), (0, decay(sine(slide(95, 60, 0.4), 0.4), 0.2), 1.2)), **ROOM)


def board(pitch):
    glass = ring(pitch, [(1, 1, 0.16), (1.62, 0.6, 0.1), (2.4, 0.45, 0.07), (3.7, 0.25, 0.04)], 0.5, 0.01)
    return room(glass + decay(band(noise(0.5), 300, 2600), 0.018) * 0.9 + decay(sine(74, 0.5), 0.12) * 0.8, **ROOM)


def gym_court_board_0():
    return board(146)


def gym_court_board_1():
    return board(158)


def net(long, bright, snap):
    """Cord sliding over leather, then the net flicking back up."""
    t = np.linspace(0, 1, int(long * RATE))
    cords = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * (34 + 30 * t) * t * long))
    rush = band(noise(long + 0.01), 900, bright)[: len(t)] * np.sin(np.pi * t ** 0.55) ** 2 * cords
    flick = decay(band(noise(0.1), 1800, 9000), 0.03)
    return room(mix(long + 0.12, (0, rush, 1), (long * 0.72, flick, snap)), 0.6, 0.12, 5000)


def gym_court_net_0():
    return net(0.3, 7500, 0.55)


def gym_court_net_1():
    return net(0.26, 8500, 0.7)


def gym_court_net_2():
    return net(0.36, 6500, 0.4)


def gym_court_pad():
    return room(decay(band(noise(0.35), 70, 600), 0.07) + decay(sine(slide(110, 62, 0.35), 0.35), 0.1), 0.5, 0.1, 2000)


def gym_court_catch():
    return decay(band(noise(0.14), 250, 3200), 0.026) + decay(sine(170, 0.14), 0.03) * 0.5


def gym_court_kick():
    return decay(band(noise(0.2), 150, 1600), 0.035) + decay(sine(120, 0.2), 0.06) * 0.8


def gym_court_horn():
    """A big electric horn bolted to a wall."""
    t = times(1.7)
    x = sum(np.sin(2 * np.pi * f * k * t + k) / k ** 0.75 for f in (233, 235.5, 311, 156) for k in range(1, 13))
    x = np.tanh(band(x, 180, 4000) * 0.5) * (0.9 + 0.1 * np.sin(2 * np.pi * 60 * t))
    return room(shape(x, 0.012, 0.05), 1.4, 0.2, 3200)


def gym_court_buzz():
    """The short one, for a miss."""
    t = times(0.35)
    return room(shape(band(np.sign(np.sin(2 * np.pi * 131 * t)), 120, 1600), 0.01, 0.06), 0.6, 0.15, 2500)


def gym_court_beep():
    return shape(sine(880, 0.12) + 0.3 * sine(1760, 0.12), 0.004, 0.05)


def pea(long, start=0.05):
    t = times(long)
    warble = 0.62 + 0.38 * np.sin(2 * np.pi * (31 + 6 * np.sin(2 * np.pi * 1.7 * t)) * t)
    pitch = 2950 + 90 * np.sin(2 * np.pi * 33 * t) + 150 * np.minimum(t / start, 1)
    x = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) + 0.45 * np.sin(2 * np.pi * np.cumsum(pitch * 1.071) / RATE)
    return shape((x * warble + band(noise(long + 0.01), 2000, 9000)[: len(t)] * 0.12), 0.015, 0.05)


def gym_court_whistle():
    return room(mix(1.15, (0, pea(0.16), 0.8), (0.24, pea(0.8), 1)), 1.4, 0.22, 7000)


def gym_court_relay():
    """The scoreboard's relays."""
    return mix(0.12, (0, decay(band(noise(0.05), 1200, 7000), 0.007), 1), (0.018, decay(band(noise(0.05), 700, 4000), 0.01), 0.7), (0, ring(620, WOOD, 0.1), 0.5))


def gym_court_lamp_on():
    t = times(1.4)
    hum = (np.sign(np.sin(2 * np.pi * 120 * t)) * 0.18 + np.sin(2 * np.pi * 120 * t)) * np.exp(-t * 2.2)
    return room(mix(1.5, (0, ring(210, METAL, 0.5), 0.7), (0, decay(band(noise(0.3), 200, 2500), 0.03), 1), (0.02, band(hum, 80, 1500), 0.35)), 1.4, 0.3, 2500)


def gym_court_lamp_off():
    return room(mix(0.5, (0, ring(180, METAL, 0.4), 0.5), (0, decay(band(noise(0.3), 150, 1800), 0.035), 1)), 1.2, 0.3, 2200)


def gym_court_crank():
    """A winch ratchet, a few teeth."""
    clicks = [(i * 0.085, mix(0.08, (0, decay(band(noise(0.06), 1500, 7000), 0.008), 1), (0, ring(910, METAL, 0.07), 0.4)), 1 - 0.05 * (i % 3)) for i in range(16)]
    return room(mix(1.45, *clicks, (0, shape(band(noise(1.4), 120, 500), 0.1, 0.2), 0.25)), 0.6, 0.15, 3500)


def gym_court_bleachers():
    """Steel rollers over boards, then the stops."""
    t = times(2.4)
    roll = band(noise(2.41), 70, 900)[: len(t)] * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t)) * np.minimum(1, np.minimum(t / 0.3, (2.4 - t) / 0.2))
    squeal = sine(1240 + 60 * np.sin(2 * np.pi * 3 * t), 2.4) * 0.05 * np.sin(np.pi * t / 2.4) ** 6
    bang = decay(band(noise(0.4), 90, 1200), 0.07) + ring(165, WOOD, 0.4)
    return room(mix(2.9, (0, roll + squeal, 0.8), (0.62, bang, 0.5), (1.24, bang, 0.6), (1.86, bang, 0.7), (2.42, bang, 1)), 1.2, 0.25, 2500)


def loop_gym_court_vacuum():
    x = band(noise(4.5), 180, 2600) * 0.8 + band(noise(4.5), 500, 900) * 0.5
    t = times(4.5)
    return seamless(x + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((112, 0.2), (224, 0.14), (672, 0.06), (1344, 0.03))), 0.5)


def gym_court_swallow():
    """A ball pulled up a hose."""
    n = 0.45
    return mix(0.6, (0, decay(sine(slide(110, 380, n, 1.6), n), 0.35, 0.05), 0.7), (0, shape(band(noise(n), 300, 2200), 0.05, 0.1), 0.6), (0.4, decay(band(noise(0.15), 100, 900), 0.04), 1))


def gym_court_pitch():
    """The spring arm."""
    return room(mix(0.6, (0, decay(band(noise(0.4), 120, 1400), 0.05), 1), (0, ring(260, METAL, 0.5), 0.45), (0.03, decay(sine(slide(140, 70, 0.3), 0.3), 0.12), 1)), 0.6, 0.12, 2500)


def gym_court_pump():
    t = np.linspace(0, 1, int(0.55 * RATE))
    return mix(0.6, (0, band(noise(0.56), 900, 5200)[: len(t)] * np.sin(np.pi * t ** 0.7) * (0.4 + 0.6 * t), 1), (0.5, decay(ring(420, METAL, 0.1), 0.04), 0.25))


def gym_court_cone():
    return mix(0.2, (0, decay(band(noise(0.2), 1500, 8000), 0.03), 1), (0.05, decay(band(noise(0.1), 900, 5000), 0.02), 0.6))


def gym_court_glug():
    """The big bottle lets a bubble up."""
    out = silence(1.0)
    for i, at in enumerate((0.0, 0.14, 0.31, 0.46)):
        out += mix(1.0, (at, decay(sine(slide(150 + 25 * i, 330 + 40 * i, 0.16, 0.6), 0.16), 0.12, 0.01), 0.9 - 0.15 * i))
    return out


def gym_court_magnet():
    return mix(0.1, (0, decay(band(noise(0.05), 1800, 8000), 0.006), 0.8), (0, ring(1300, METAL, 0.09), 0.4))


def gym_court_letter():
    """A row of bulbs coming on one by one."""
    return mix(0.6, *[(i * 0.05, decay(band(noise(0.05), 1200, 7000), 0.007), 0.8) for i in range(5)], (0.0, shape(sine(120, 0.5), 0.05, 0.3), 0.15))


def loop_gym_court_mop():
    t = times(3.0)
    return seamless(band(noise(3.0), 500, 3600) * (0.75 + 0.25 * np.sin(2 * np.pi * 2 * t)), 0.5)


def main():
    wanted = sys.argv[1:]
    made = {name: made for name, made in globals().items() if callable(made) and name.startswith(("gym_court_", "loop_gym_court_"))}
    for name, make in made.items():
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), 0.8, 3)
            print("made", name)


if __name__ == "__main__":
    main()
