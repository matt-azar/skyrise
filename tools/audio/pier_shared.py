#!/usr/bin/env python3
"""Makes the sounds that every part of Cloud Pier uses. Name some to make only those again."""
import sys

from synth import *


def _creak(pitch, seconds):
    """Dry iron or wood turning under load: sticks and slips that slow down."""
    slips = 1 + np.cumsum(dice.uniform(-1, 1, int(seconds * RATE))) / 900
    rate = slide(34, 17, seconds) * np.clip(slips, 0.6, 1.5)
    teeth = np.maximum(np.sin(2 * np.pi * np.cumsum(rate) / RATE), 0) ** 12
    body = band(teeth * noise(seconds), pitch * 0.8, pitch * 1.25) + 0.7 * band(teeth * noise(seconds), pitch * 1.9, pitch * 2.3)
    return shape(body, 0.05, 0.25)


def pier_creak_0():
    return room(_creak(620, 1.1), 0.7, 0.25)


def pier_creak_1():
    return room(_creak(410, 1.6), 0.7, 0.25)


def pier_creak_2():
    return room(_creak(860, 0.8), 0.7, 0.25)


def pier_rusty_start():
    """A big motor that has not turned for a while: a relay, a groan, then it takes hold."""
    hum = sine(slide(21, 58, 3.2, 0.6), 3.2)
    hum = np.tanh(hum * 3) * 0.5 + band(noise(3.2), 60, 420) * 0.5
    return room(mix(3.4, (0, ring(240, METAL, 0.3), 0.8), (0.12, shape(hum, 0.5, 0.6), 0.6), (0.35, _creak(330, 1.7), 0.9), (1.5, _creak(520, 1.0), 0.5)), 0.8, 0.2)


def loop_pier_motor():
    """The hum and rattle of a ride that is running."""
    t = times(7)
    wobble = 1 + 0.004 * np.sin(2 * np.pi * t / 1.5)
    hum = np.tanh(np.sin(2 * np.pi * 58 * np.cumsum(wobble) / RATE) * 2.4) * 0.35
    chain = np.maximum(np.sin(2 * np.pi * 9 * t), 0) ** 18 * band(noise(7), 900, 3600)
    return seamless(band(hum, high=700) + chain * 0.5 + band(noise(7), 80, 300) * 0.35)


def pier_tickets():
    """A strip of tickets fed out of a slot."""
    ticks = [(i * 0.07 + dice.uniform(0, 0.008), decay(band(noise(0.05), 1400, 7000), 0.02), 0.8) for i in range(6)]
    return room(mix(0.75, *ticks, (0.5, decay(band(noise(0.16), 900, 5000), 0.09, 0.02), 0.7)), 0.3, 0.12)


def pier_punch():
    """A hole punched in a card."""
    return mix(0.22, (0, ring(900, METAL, 0.1), 0.35), (0.015, decay(band(noise(0.06), 500, 4500), 0.03), 1), (0.09, ring(1300, METAL, 0.08), 0.2))


def pier_bell():
    """The brass bell a ride starts with."""
    return room(mix(1.8, (0, ring(1050, BELL, 1.1), 1), (0.22, ring(1050, BELL, 1.4), 0.8)), 0.8, 0.25)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
