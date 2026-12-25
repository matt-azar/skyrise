#!/usr/bin/env python3
"""The slot hall's reels and pay tables: works out what each machine pays back and writes data/casino_slots.json.

  tools/casino/slots_odds.py          then slots_art.py, which paints the same numbers on the glass

A machine has three reels of 20 stops, all equally likely, as the mechanical ones had. `counts` says how
often each symbol is on each reel. `pays` lists [symbol, how many from the left, coins] and the best line
wins. The jackpot also comes at the latest after `within` pulls: the counter on the glass shows how many
are left, and that is the only help the odds get.
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STOPS = 20
THEMES = {
    "mule": {"name": "Stubborn Mule", "symbols": ["mule", "bell", "bar", "plum", "orange", "cherry"], "within": 75,
             "counts": [(1, 2, 2), (2, 3, 2), (3, 3, 3), (5, 5, 5), (6, 5, 6), (3, 2, 2)],
             "pays": [(0, 3, 35), (1, 3, 25), (2, 3, 16), (3, 3, 6), (4, 3, 4), (5, 2, 5), (5, 1, 1)]},
    "rabbit": {"name": "Lucky Jackrabbit", "symbols": ["rabbit", "horseshoe", "clover", "carrot", "ladybug", "turnip"], "within": 60,
               "counts": [(2, 2, 1), (2, 2, 3), (4, 4, 3), (4, 5, 5), (5, 5, 6), (3, 2, 2)],
               "pays": [(0, 3, 25), (1, 3, 20), (2, 3, 14), (3, 3, 7), (4, 3, 5), (5, 2, 5), (5, 1, 1)]},
    "pete": {"name": "Prickly Pete", "symbols": ["pete", "boot", "sun", "canteen", "pear", "chili"], "within": 80,
             "counts": [(1, 1, 2), (2, 3, 2), (3, 3, 4), (5, 5, 4), (6, 6, 6), (3, 2, 2)],
             "pays": [(0, 3, 40), (1, 3, 25), (2, 3, 12), (3, 3, 6), (4, 3, 3), (5, 2, 4), (5, 1, 1)]},
    "atom": {"name": "Atomic Cocktail", "symbols": ["atom", "rocket", "martini", "olive", "lime", "burst"], "within": 70,
             "counts": [(1, 1, 1), (2, 2, 3), (3, 4, 3), (5, 5, 5), (5, 5, 6), (4, 3, 2)],
             "pays": [(0, 3, 35), (1, 3, 30), (2, 3, 10), (3, 3, 5), (4, 3, 2), (5, 2, 3), (5, 1, 1)]},
    "moon": {"name": "Moon Maid", "symbols": ["maid", "saucer", "planet", "crescent", "raygun", "star"], "within": 60,
             "counts": [(1, 2, 1), (2, 2, 2), (3, 3, 4), (5, 5, 5), (5, 5, 6), (4, 3, 2)],
             "pays": [(0, 3, 25), (1, 3, 20), (2, 3, 12), (3, 3, 6), (4, 3, 4), (5, 2, 3), (5, 1, 1)]},
    "mermaid": {"name": "Mermaid's Purse", "symbols": ["mermaid", "shell", "anchor", "lighthouse", "fish", "starfish"], "within": 60,
                "counts": [(2, 1, 1), (2, 3, 2), (3, 3, 4), (4, 5, 5), (6, 6, 6), (3, 2, 2)],
                "pays": [(0, 3, 30), (1, 3, 25), (2, 3, 10), (3, 3, 6), (4, 3, 4), (5, 2, 4), (5, 1, 1)]},
    "owl": {"name": "Night Owl", "symbols": ["owl", "key", "candle", "coffee", "glasses", "moth"], "within": 80,
            "counts": [(1, 1, 2), (2, 2, 2), (3, 4, 3), (5, 5, 5), (6, 6, 6), (3, 2, 2)],
            "pays": [(0, 3, 40), (1, 3, 30), (2, 3, 12), (3, 3, 6), (4, 3, 3), (5, 2, 5), (5, 1, 1)]},
}
# The Comet is five chips a pull, and the player stops each reel. The first pay is the meter.
COMET = {"name": "The Comet", "symbols": ["comet", "star8", "ringed", "sunface", "newmoon", "meteor"],
         "counts": [(1, 1, 1), (2, 2, 2), (3, 3, 3), (4, 4, 4), (4, 4, 4), (6, 6, 6)],
         "pays": [(0, 3, 0), (1, 3, 100), (2, 3, 60), (3, 3, 30), (4, 3, 20), (0, 2, 25), (0, 1, 5)]}


def strip(counts, seed):
    """One reel, with alike symbols spread out and the best one between two poor ones."""
    dice = random.Random(seed)
    slots = sorted(((i + dice.uniform(0.15, 0.85)) * STOPS / n, s) for s, n in enumerate(counts) for i in range(n))
    reel = [s for _, s in slots]
    for i in range(STOPS):
        if reel[i] == reel[i - 1]:
            for j in range(STOPS):
                a, b = reel[i], reel[j]
                if a != b and b not in (reel[i - 1], reel[(i + 1) % STOPS]) and a not in (reel[j - 1], reel[(j + 1) % STOPS]):
                    reel[i], reel[j] = b, a
                    break
    assert len(reel) == STOPS
    return reel


def pay(line, pays):
    return max([coins for s, n, coins in pays if all(x == s for x in line[:n])], default=0)


def odds(theme):
    chance = [[theme["counts"][s][r] / STOPS for s in range(6)] for r in range(3)]
    back = hits = 0.0
    for a in range(6):
        for b in range(6):
            for c in range(6):
                p = chance[0][a] * chance[1][b] * chance[2][c]
                won = pay((a, b, c), theme["pays"])
                hits += p * (won > 0)
                back += p * won * ((a, b, c) != (0, 0, 0))
    p = chance[0][0] * chance[1][0] * chance[2][0]
    cycle = (1 - (1 - p) ** theme["within"]) / p # Pulls between jackpots, on average.
    return back + theme["pays"][0][2] / cycle, hits, p


def build():
    out = {}
    for n, (id, theme) in enumerate([*THEMES.items(), ("comet", COMET)]):
        for r in range(3):
            assert sum(c[r] for c in theme["counts"]) == STOPS, (id, r)
        made = {"name": theme["name"], "row": n, "symbols": theme["symbols"], "strips": [strip([c[r] for c in theme["counts"]], n * 10 + r) for r in range(3)], "pays": theme["pays"]}
        if id != "comet":
            back, hits, _ = odds(theme)
            made |= {"within": theme["within"], "back": round(back * 100)}
        out[id] = made
    return out


if __name__ == "__main__":
    made = build()
    for id, theme in THEMES.items():
        back, hits, p = odds(theme)
        print(f"{theme['name']:18} pays back {back:.3f}, something on {hits:.2f} of pulls, a jackpot by luck 1 in {1 / p:.0f}, by the counter in {theme['within']}")
    lines = [f' "{id}": {json.dumps(theme)}' for id, theme in made.items()]
    (ROOT / "data/casino_slots.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
