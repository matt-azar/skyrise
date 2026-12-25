#!/usr/bin/env python3
"""Writes the poem as a book for the library's reader: data/finale/poem_book.json.gz, from poem.json.

A canto is a chapter and a tercet a paragraph, with its second and third lines set in, as in the
edition of 1867. The single line that ends a canto stands with its last tercet. Run it after poem.py,
and then tools/finale/poem_pages.gd, which counts the pages. game/finale/finale_poem.gd opens the book.
"""
import gzip
import json
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "data/finale"
FRONT = ["THE DIVINE COMEDY", "Dante Alighieri", "Translated by Henry Wadsworth Longfellow", "1867"]


def roman(number):
    out = ""
    for value, letters in ((10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")):
        out += letters * (number // value)
        number %= value
    return out


def stanzas(lines, note=None):
    out = ["\n".join([lines[i], "  " + lines[i + 1], "  " + lines[i + 2]]) for i in range(0, len(lines) - 1, 3)]
    out[-1] += "\n" + lines[-1]
    return out + (["* " + "\n  ".join(note)] if note else [])


if __name__ == "__main__":
    poem = json.loads((DATA / "poem.json").read_text())
    notes = {tuple(where.rsplit(" ", 1)): words for where, words in poem.pop("notes").items()}
    chapters = []
    for part, cantos in poem.items():
        for number, lines in enumerate(cantos, 1):
            note = None
            for (canto, line), words in notes.items():
                if canto == f"{part} {number}":
                    lines[int(line) - 1] += "*"
                    note = words
            title = f"{part.capitalize()}, Canto {roman(number)}"
            chapters.append({"title": title, "paragraphs": stanzas(lines, note)})
    words = json.dumps({"front": FRONT, "chapters": chapters}, ensure_ascii=False, separators=(",", ":")).encode()
    path = DATA / "poem_book.json.gz"
    path.write_bytes(gzip.compress(words, 9, mtime=0))
    print(f"{len(chapters)} cantos, {path.stat().st_size >> 10} KB")
