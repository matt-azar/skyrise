#!/usr/bin/env python3
"""Makes the sounds of the Desert Comet's slot hall. Name some to make only those again."""
import math
import sys

from synth import *

dice = np.random.default_rng(1962)


def knock(low, high, seconds, fall=0.02):
    """A short burst of noise between two pitches."""
    return decay(band(noise(seconds), low, high), fall)


def coin(pitch=1.0, seconds=0.35):
    return ring(3100 * pitch, [(1, 1, 1), (1.47, 0.7, 0.8), (2.09, 0.6, 0.6), (2.76, 0.4, 0.4)], seconds) * 0.5


def casino_slots_coin():
    """A coin down the slot, past two pins and into the hopper."""
    return mix(0.6, (0, coin(1.0, 0.12), 0.7), (0.05, knock(900, 5000, 0.05, 0.008), 0.6), (0.13, coin(0.86, 0.1), 0.45), (0.21, knock(300, 2500, 0.08, 0.02), 0.8))


def casino_slots_lever():
    """The arm: a ratchet on the way down, a heavy latch, and a spring that takes it back."""
    parts = [(0.02 + i * 0.026, knock(700, 4200, 0.03, 0.006), 0.35 + i * 0.03) for i in range(9)]
    parts += [(0.27, knock(80, 900, 0.16, 0.035), 1.6), (0.27, ring(210, [(1, 1, 1), (2.7, 0.5, 0.6)], 0.2), 0.4)]
    parts += [(0.34, band(noise(0.24), 500, 2400) * np.sin(np.pi * times(0.24) / 0.24) ** 2, 0.25), (0.58, knock(150, 1500, 0.1, 0.02), 0.7)]
    return room(mix(0.9, *parts), 0.4, 0.12)


def casino_slots_stop():
    """A reel's stop arm falling into its notch."""
    return room(mix(0.4, (0, knock(90, 700, 0.14, 0.03), 1.5), (0.004, knock(1200, 5000, 0.03, 0.006), 0.7), (0.05, ring(340, [(1, 1, 1), (1.9, 0.4, 0.7)], 0.12), 0.25)), 0.3, 0.12)


def loop_casino_slots_reels():
    """Three drums on one shaft: a low whir with the pawls ticking by."""
    seconds = 2.0
    whir = band(noise(seconds + 1), 120, 900) * 0.35 + sine(94, seconds + 1) * 0.05
    ticks = mix(seconds + 1, *[(i / 26, knock(1500, 6000, 0.02, 0.004), 0.16 + 0.08 * (i % 3 == 0)) for i in range(int(26 * (seconds + 1)) - 1)])
    return seamless(whir[:len(ticks)] + ticks[:len(whir)], 1.0)


def casino_slots_clink():
    """One coin into a metal tray."""
    return room(mix(0.6, (0, coin(1.0, 0.4), 1), (0.002, knock(400, 3000, 0.05, 0.012), 0.6), (0.09, coin(1.12, 0.2), 0.35), (0.15, coin(1.05, 0.12), 0.2)), 0.3, 0.12)


def casino_slots_payout():
    """A run of coins that fill the tray."""
    parts = []
    for i in range(38):
        at = i * 0.047 + dice.uniform(-0.01, 0.01) + 0.02
        parts += [(at, coin(dice.uniform(0.82, 1.2), 0.28), dice.uniform(0.35, 0.8)), (at, knock(400, 3200, 0.04, 0.01), 0.4)]
    return room(mix(2.4, *parts), 0.4, 0.14)


def loop_casino_slots_bell():
    """The jackpot bell: a small gong struck fourteen times a second."""
    strikes = 28
    strike = ring(1480, [(1, 1, 1), (2.01, 0.6, 0.7), (2.83, 0.5, 0.5), (4.1, 0.35, 0.3)], 0.5)
    return seamless(mix(3.0, *[(i / 14, strike, 0.5 if i % 2 else 0.62) for i in range(int(strikes * 1.5) - 7)])[:int(3.0 * RATE)], 1.0)


def loop_casino_slots_count():
    """The counting machine: a motor, and coins that flick past a wheel."""
    seconds = 1.5
    hum = sine(120, seconds + 1) * 0.08 + band(noise(seconds + 1), 200, 1200) * 0.1
    flick = mix(seconds + 1, *[(i / 22, mix(0.06, (0, coin(dice.uniform(0.9, 1.1), 0.05), 0.4), (0, knock(800, 5000, 0.03, 0.006), 0.5)), 0.8) for i in range(int(22 * (seconds + 1)) - 2)])
    n = min(len(hum), len(flick))
    return seamless(hum[:n] + flick[:n], 1.0)


def casino_slots_flap():
    """Leather over a brass peg."""
    return mix(0.12, (0, knock(500, 3500, 0.05, 0.009), 1), (0.001, knock(140, 600, 0.06, 0.014), 0.9))


def casino_slots_whoosh():
    """The wheel set going by hand."""
    x = band(noise(0.9), 200, 1800)
    return shape(x * np.sin(np.pi * times(0.9) / 0.9) ** 2, 0.02, 0.2)


def casino_slots_crank():
    """A penny machine's handle, once around, and something round rolling down."""
    parts = [(0.03 + i * 0.075, knock(500, 3600, 0.05, 0.01), 0.7) for i in range(9)]
    return mix(1.2, *parts, (0.74, band(noise(0.35), 150, 900) * np.linspace(0.2, 1, int(0.35 * RATE))[:len(noise(0.35))], 0.3), (1.08, knock(200, 2000, 0.08, 0.015), 0.9))


def casino_slots_ash():
    """An ash stand's plunger and its spinning plate."""
    x = band(noise(1.1), 900, 5200) * np.exp(-times(1.1) * 3.2) * (0.6 + 0.4 * np.sin(math.tau * 17 * times(1.1) * np.exp(-times(1.1) * 0.6)))
    return mix(1.3, (0, knock(200, 2600, 0.07, 0.014), 1.0), (0.04, x, 0.35), (0.9, coin(0.5, 0.1), 0.15))


def casino_slots_rattle():
    """A paper cup of coins, shaken twice."""
    parts = []
    for shake_at in (0.0, 0.2, 0.42):
        for _ in range(11):
            parts.append((shake_at + abs(dice.normal(0.05, 0.03)), coin(dice.uniform(0.8, 1.2), 0.07), dice.uniform(0.2, 0.6)))
        parts.append((shake_at + 0.05, knock(250, 1500, 0.09, 0.02), 0.6))
    return mix(0.75, *parts)


def casino_slots_whistle():
    """A tin whistle's three notes."""
    def note(pitch, seconds):
        wave = sine(pitch, seconds) + 0.25 * sine(pitch * 2, seconds) + 0.12 * band(noise(seconds), pitch * 0.8, pitch * 1.3)
        return shape(wave, 0.02, 0.06)
    return room(mix(0.95, (0, note(1175, 0.18), 0.5), (0.19, note(1480, 0.18), 0.5), (0.38, note(1760, 0.42), 0.55)), 0.6, 0.2)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
