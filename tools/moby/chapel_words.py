#!/usr/bin/env python3
"""Writes the chapel's papers: tools/moby/chapel_words.py JONAH.txt

JONAH.txt is Project Gutenberg's book 32 of the King James Bible (ebook 8032). It fills the
pulpit's Bible. The hymn is the book's own, from data/moby_dick/chapel_service.json.
Writes data/documents/moby_chapel.json.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PAGE = 1430 # Letters on one page of the Bible


def jonah():
    text = Path(sys.argv[1]).read_text(encoding="utf-8")
    verses = [(int(c), int(v), re.sub(r"\s+", " ", words).strip()) for c, v, words in re.findall(r"32:(\d+):(\d+) (.*?)(?=\n\s*\n|\Z)", text, re.S)]
    assert len(verses) == 48 and verses[16][2].startswith("Now the LORD had prepared a great fish"), len(verses)
    pages, page, left = [], [], 0
    for c, v, words in verses:
        size = len(words) + 24 + (190 if v == 1 else 0)
        if size > left:
            page, left = [], PAGE
            pages.append(page)
            if len(pages) == 1:
                page.append({"title": "JONAH", "points": 50, "center": True})
                left -= 130
        if v == 1:
            page.append({"text": f"CHAPTER {c}.", "center": True, "points": 28})
        if page and "text" in page[-1] and "center" not in page[-1]:
            page[-1]["text"] += f"  {v} {words}"
        else:
            page.append({"text": f"{v} {words}", "points": 27})
        left -= size
    if len(pages) % 2:
        pages.append([{"gap": 300}, {"small": "Here a page has been left for births, deaths and sailings. It is full, and goes on along the margins.", "center": True}])
    return pages


def main():
    service = json.loads((ROOT / "data/moby_dick/chapel_service.json").read_text(encoding="utf-8"))
    hymn = [{"text": "\n".join(verse), "points": 30, "center": True} for verse in service["hymn"]]
    order = [[str(i + 1), s["title"]] for i, s in enumerate(service["sections"])]
    papers = {
        "bible": {"name": "the Bible", "style": "letter", "size": [0.24, 0.32], "paper": "e6dcc0", "ink": "241f1a", "pages": jonah()},
        "hymn": {"name": "the hymn", "style": "letter", "size": [0.2, 0.3], "paper": "e2d8bc", "pages": [
            [{"title": "HYMN 18", "center": True, "points": 48}, {"small": "Long Metre.   WINDHAM.   D. Read.", "center": True}, {"line": 1}] + hymn[:3],
            [{"small": "HYMN 18, continued", "center": True}, {"line": 1}, *hymn[3:], {"line": 1},
             {"small": "Slow for three verses. At the fourth he will lift his arm, and then keep up with him.", "center": True}, {"hand": "He means it. Watch the arm.  T.", "points": 40, "center": True}]]},
        "order": {"name": "the order of service", "style": "letter", "size": [0.26, 0.36], "paper": "e6dec8", "pages": [
            [{"title": "WHALEMAN’S CHAPEL", "center": True, "points": 50}, {"text": "Evening before Christmas", "center": True}, {"line": 1}, {"text": "FATHER MAPPLE will preach.\nJonah, first chapter, last verse.", "center": True}, {"gap": 6},
             {"columns": order}, {"line": 1}, {"small": "A card like this one is on the back of every pew. Take a seat, or do not. Those who must catch a tide may go out at any verse. Those who must whisper may go out now.", "center": True}]]},
        "widow": {"name": "the note in the basket", "style": "note", "size": [0.16, 0.2], "paper": "ddd2b6", "ink": "2c2a33", "pages": [
            [{"hand": "For any man going out.\n\nThey are all left hands. I knit the right ones when he writes.\n\nThe gray wool is good. It was his.", "color": "2c2a33", "points": 56}]]},
        "box": {"name": "the collection box", "style": "letter", "size": [0.3, 0.2], "paper": "d8caa6", "pages": [
            [{"title": "WIDOWS & ORPHANS", "center": True, "points": 56}, {"text": "Whatever you can spare, and one cent more.", "center": True}, {"small": "Buttons are not cents. The Deacon has a jar of them.", "center": True}]]},
        "sexton": {"name": "the sexton’s rules", "style": "letter", "size": [0.22, 0.3], "paper": "d9cda9", "pages": [
            [{"title": "THE SEXTON", "center": True, "points": 46}, {"line": 1}, {"text": "Fill the lamps Saturday. Whale oil only. The irony has been pointed out.", "points": 32}, {"text": "Dry the coat. It will not dry. Dry it anyway.", "points": 32}, {"text": "Ring for service, for fog, and for a sail with her colors right. Do not ring for a sail with her colors wrong. They will know.", "points": 32},
             {"text": "Numbers on the board: 18 or 100. The organ knows no others, and has been asked.", "points": 32}, {"text": "Mop from the pulpit to the door. The wet comes in as fast as he preaches.", "points": 32}, {"hand": "Who left the small door open again?", "points": 44}]]},
        "mason": {"name": "the mason’s bill", "style": "letter", "size": [0.2, 0.26], "paper": "dfd3b2", "pages": [
            [{"title": "BILL", "center": True, "points": 44}, {"line": 1}, {"text": "To one tablet, best marble, black border, cut and hung before it is wanted.", "points": 32}, {"columns": [["Stone", "$9.00"], ["Letters, at 4 cents", "4.36"], ["A name", "no charge"]]}, {"line": 1}, {"text": "Chisel and mallet left below, in case the party should call in person.", "points": 32}, {"hand": "They do call.", "points": 44}]]},
    }
    path = ROOT / "data/documents/moby_chapel.json"
    path.write_text(json.dumps(papers, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print({k: len(v["pages"]) for k, v in papers.items()})


main()
