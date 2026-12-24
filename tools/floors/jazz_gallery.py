"""The gallery of the jazz club, its two telephone booths and its washrooms. Run jazz_club.py."""
from jazz_kit import *

PROPS = {"jazz_picture": prop([], script="jazz_club/gallery/picture")}


def pic(id, x, z, yaw, picture, y=1.62, **k):
    return P("gallery_" + id, "jazz_picture", x, z, yaw, y, picture=picture, **k)


def place():
    W, E, N, S = -13.9, -8.1, -8.9, 1.2
    props = [pic(f"west_{i}", W, -3.2 + i * .9, 90, n) for i, n in enumerate(["holiday", "monk", "mister", "street_lamp"])]
    props += [pic(f"north_{i}", -13.2 + i, N, 0, n) for i, n in enumerate(["wpa_banjo", "music_moon_seat"])]
    return {"props": props}


VIEWS = [{"name": "try", "at": [-12.0, 1.67, -1.8], "yaw": 90, "pitch": -2}, {"name": "try2", "at": [-12.7, 1.67, -7.3], "yaw": 0, "pitch": -2}]
