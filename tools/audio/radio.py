#!/usr/bin/env python3
"""Makes the sounds of the radio station floor, as tools/audio/sounds.py does.

  tools/audio/radio.py                 Make whatever is missing
  tools/audio/radio.py radio_needle    Make these again

Each function's name is its file's name in art/sounds, starting with radio_ or
loop_radio_.
"""
import sys

from synth import *


# Control room


# Library


# Newsroom


# Transmitter and break room


# Drama studio


# Live room and lobby


QUIET = {}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("radio_", "loop_radio_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
