"""The Reading Room and its gallery."""
from lib_kit import *

PROPS = {"lib_hall_case": case(3, 9, rail_at=2.6), "lib_hall_case_high": case(4, 9, rail_at=2.6)}


def place():
    west = [P(f"hall_west_{i + 1}", "lib_hall_case", -19.62, 12.6 - i * 4.0, 90, bays=3, shelves=9, case_id=f"hall_west_{i + 1}", number=1 + i, high_every=4) for i in range(3)]
    ladders = [P("hall_ladder_west", "lib_core_ladder", -19.62, 8.6, 90, reach=5.4, start=1.0)]
    return {"props": west + ladders}


VIEWS = [{"name": "case", "level": 28, "at": [-17.2, 1.6, 8.6], "yaw": 90, "pitch": 0}, {"name": "case_near", "level": 28, "at": [-18.7, 1.5, 8.6], "yaw": 90, "pitch": 0}]
