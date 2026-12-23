"""Two pieces that several of the 1986 office's sounds share. See sounds.py."""
from synth import *


def over_wire(x):
    """A room heard through a small wall speaker, faded at both ends."""
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = np.tanh(band(x, 280, 3600) * 2.2) + band(noise(len(x) / RATE + 0.01)[: len(x)], 400, 3000) * 0.05
    return shape(x, 0.15, 0.6)


def typed_key():
    return mix(0.12, (0, decay(band(noise(0.06), 900, 5500), 0.014), 1), (0.02, ring(dice.uniform(280, 420), WOOD, 0.09), 0.6))
