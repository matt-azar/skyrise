"""The jazz club's band and its stage."""
from jazz_kit import *

PROPS = {"jazz_band_music": prop([], script="jazz_club/band/lull_band")}


def place():
    return {"props": [P("band_music", "jazz_band_music", 3.2, 11.0, 0, 0.6)]}


VIEWS = []
