"""The great Bible of the cathedral, on level 76: a brass eagle at the head of the nave with the whole King James
Version on its wings. Run cathedral.py, not this.

The eagle comes from tools/cathedral/bible_eagle.py, the words from bible_text.py and the counts of their pages
from bible_pages.gd beside it. The reader is the library's (game/props/lib/core_reader.gd), and bible_reader.gd
and bible_index.gd add what a Bible needs.
"""
from cathedral_kit import *

C, SCRIPT = "cathedral_bible_", "cathedral/bible_"
X, Z = 0.58, 6.35
HIGH, OUT, BACK, PAGE = 1.235, 0.055, 27.0, 0.27 # BOOK in bible_eagle.py, and how wide a page is
CARD = (0.360, 0.930, 0.310) # From the eagle: to the reader's right, up, toward the reader

PROPS = {
    C + "eagle": prop([hit(.62, .12, .62, 0, 0, 0), hit(.22, 1.08, .22, 0, .12, 0)], models=[cut("bible_eagle")]),
    C + "book": prop([], script=SCRIPT + "lectern"),
    C + "card": prop([], script=SCRIPT + "card"),
}


def place():
    return {
        # The eagle looks west, at the people, and the reader stands on the choir's side.
        "props": on(NAVE,
            P("bible_eagle", C + "eagle", X, Z, 90),
            P("bible_book", C + "book", X, Z, 90, high=HIGH, out=OUT, lean=BACK, page=PAGE),
            P("bible_card", C + "card", rn(X + CARD[2]), rn(Z - CARD[0]), 90, CARD[1])),
        "lights": [glow("bible_light", 1.0, Z, 2.4, .45, 3.2, storey=NAVE)],
    }


VIEWS = [
    {"name": "eagle", "level": 76, "at": [-0.75, 1.5, 7.0], "yaw": 296, "pitch": -12},
    {"name": "lectern", "level": 76, "at": [1.62, 1.72, 6.95], "yaw": 60, "pitch": -34},
    {"name": "choir_side", "level": 76, "at": [3.4, 1.67, 8.2], "yaw": 57, "pitch": -4},
    {"name": "card", "level": 76, "at": [1.25, 1.5, 6.05], "yaw": 80, "pitch": -56},
    *[{"name": name, "level": 76, "at": [1.35, 1.67, 6.35], "yaw": 90, "pitch": -30, "station": "Generated/Props/BibleBook/Station", "use": True, **more} for name, more in (
        ("read", {}), ("verse", {"call": ["look_up", "john 3:16"]}), ("find", {"call": ["look_up", "1 cor 13", True]}), ("chapters", {"call": ["show_chapters", "psalms"]}))],
]
