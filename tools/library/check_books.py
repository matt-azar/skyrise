#!/usr/bin/env python3
"""Reports what looks wrong in the library's texts, and shows samples to read.

  tools/library/check_books.py [ID ...]         The report.
  tools/library/check_books.py --sample ID ...  The start, a middle and the end.
"""

import gzip
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BOOKS = ROOT / "data/grand_library/books"
PLATES = ROOT / "art/grand_library/plates"
PICTURE = re.compile(r"!\[([^\]]+)\]\((.*)\)", re.S)
ODD = {
    "markup": re.compile(r"</?[a-zA-Z][^<>]*>|&[a-z]+;|&#\d+;"),
    "illustration": re.compile(r"\[(Illustration|Transcriber|Footnote|Sidenote|Blank|Page)", re.I),
    "gutenberg": re.compile(r"project gutenberg|^produced by|transcriber[’']s|proofreading|\be-?text", re.I),
    "page number": re.compile(r"\[(Pg|p)\.? ?\d+\]|\{\d+\}|^\d{1,3}$"),
    "double space": re.compile(r"(?<!^)(?<!\n)(?<! )  +(?! *\n)"),
    "odd character": re.compile("[\u0000-\u0008\u000b-\u001f\u0080-\u009f\u00ad\u200b-\u200f\ufeff\ufffd]"),
    "bracketed number": re.compile(r"\[\d+\]"),
}


def read(name: str) -> dict:
    return json.loads(gzip.decompress((BOOKS / f"{name}.json.gz").read_bytes()))


def check(name: str) -> list:
    book = read(name)
    found = {}
    def note(what: str, where: str, text: str) -> None:
        found.setdefault(what, []).append(f"{where}: {text}")
    titles = [chapter["title"] for chapter in book["chapters"]]
    for at, chapter in enumerate(book["chapters"]):
        title, paragraphs = chapter["title"], chapter["paragraphs"]
        words = sum(len(p.split()) for p in paragraphs if not p.startswith("!["))
        where = f"{at} {title[:30]}"
        if not title.strip() or len(title) > 100 or "\n" in title or "_" in title:
            note("title", where, title[:120])
        if titles.count(title) > 1:
            note("same title", where, "")
        if not paragraphs or (words < 15 and not any(p.startswith("![") for p in paragraphs)):
            note("nearly empty", where, " ".join(paragraphs)[:80])
        for number, text in enumerate(paragraphs):
            if text.startswith("!["):
                match = PICTURE.fullmatch(text)
                if match is None or not (PLATES / name / match[1]).exists():
                    note("missing picture", where, text[:80])
                continue
            if not text.strip() or text != text.rstrip():
                note("blank", where, repr(text[:60]))
            if text.count("_") % 2:
                note("odd _", where, text[max(0, text.find("_") - 30):][:90])
            for what, pattern in ODD.items():
                match = pattern.search(text)
                if match:
                    note(what, where, text[max(0, match.start() - 40):match.end() + 40].replace("\n", " / "))
            if number and "\n" not in text and "\t" not in text and re.match(r"[a-z]{2}", text) and re.search(r"[a-z]$", paragraphs[number - 1]):
                note("broken paragraph", where, paragraphs[number - 1][-40:] + " | " + text[:50])
    return [(what, places) for what, places in found.items()]


def sample(name: str) -> None:
    book = read(name)
    chapters = book["chapters"]
    print(f"=== {name}: {book['title']} / {book['front']}")
    middle = chapters[len(chapters) // 2]
    half = len(middle["paragraphs"]) // 2
    for title, part in ((chapters[0]["title"], chapters[0]["paragraphs"][:3]), (middle["title"], middle["paragraphs"][half:half + 2]),
            (chapters[-1]["title"], chapters[-1]["paragraphs"][-2:])):
        print(f"-- {title}")
        for text in part:
            print("   " + (text if len(text) < 260 else text[:170] + " ... " + text[-80:]).replace("\n", "\n   "))


if __name__ == "__main__":
    names = [word for word in sys.argv[1:] if not word.startswith("--")] or sorted(path.name[:-8] for path in BOOKS.glob("*.json.gz"))
    for each in names:
        if "--sample" in sys.argv:
            sample(each)
            continue
        for what, places in check(each):
            print(f"{each} | {what} ({len(places)}): " + " ;; ".join(places[:3]))
