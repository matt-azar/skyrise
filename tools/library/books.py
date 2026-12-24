#!/usr/bin/env python3
"""Fetches the library's books from Project Gutenberg and writes data/grand_library/books/.

  tools/library/books.py            Writes every book of words in the catalog.
  tools/library/books.py ID...      Writes some of them.
  tools/library/books.py --show ID  Lists its chapters without writing it.

Each file is {"title", "author", "year", "source", "front": [lines], "chapters": [{"title",
"paragraphs"}]}, packed with gzip. In a paragraph
- _this_ is emphasis.
- A newline is a line of verse, or of a table, whose cells are parted by a tab.
- "*" at the start is a footnote to the paragraph before it, which has a "*" at the word.
- "![name.webp](caption)" is a picture in art/grand_library/plates/ID/.
- A short line all in capitals is a heading inside the chapter.

It reads the web page of an edition, which keeps verse and italics, and compares its words with
the plain text edition. tools/library/recipes.py says how each book is cut into chapters. Downloads
stay in ~/.cache/skyrise-tools/gutenberg. Needs lxml and Pillow.
"""
import argparse
import gzip
import json
import re
import subprocess
import tempfile
from pathlib import Path

import gutenberg
from recipes import RECIPES

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "data/grand_library/catalog.json"
BOOKS = ROOT / "data/grand_library/books"
PLATES = ROOT / "art/grand_library/plates"
LONGEST_SIDE = 1000
QUALITY = 80
SKIP = r"(table of )?contents\b.*|list of chapters|(list of )?(the )?(\w+ )?(illustrations|plates|engravings)\b.*|(general )?index(es)?\b.*|footnotes?|transcriber.*|the project gutenberg.*|the end|finis|errata|advertisements?"
DIVISION = r"(chapter|book|part|letter|canto|act|scene|stave|volume|section|adventure|lecture|no)"
ORDINAL = r"([ivxlc]+|\d+|the [a-z-]+|first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)"
NUMBER = re.compile(rf"^({DIVISION}\.?\s+{ORDINAL}|{ORDINAL}\s+{DIVISION}|[ivxlc]+|\d+)[.:—]*$", re.I)
SMALL = set("a an and as at but by for from in into nor of on or over the to upon with de la du des le van von".split())
ROMAN = re.compile(r"^[ivxlc]+$", re.I)


def titled(text):
    """Capitals as in a title, for words that were all in capitals."""
    words = text.lower().split(" ")
    out = []
    for i, word in enumerate(words):
        bare = re.sub(r"—.*|[^\w’'-]", "", word)
        if ROMAN.match(bare) and bare not in ("i", "mix", "mild", "dill", "civil", "livid", "vivid", "ill", "mill", "dim", "mid", "lid", "did", "mimic", "clic") and re.fullmatch(r"m{0,3}(cm|cd|d?c{0,3})(xc|xl|l?x{0,3})(ix|iv|v?i{0,3})", bare):
            out.append(re.sub(r"(—)(\w)", lambda m: m.group(1) + m.group(2).upper(), re.sub(r"^\W*\w+", lambda m: m.group().upper(), word)))
        elif bare in SMALL and i > 0 and word[0] not in "“‘\"('"  and not re.search(r"[.:!?—]$", out[-1]):
            out.append(word)
        else:
            out.append(re.sub(r"(^|[\s“‘\"(—-]|\b(?:o|d|l)[’'])([^\W\d_])", lambda m: m.group(1) + m.group(2).upper(), word))
    return re.sub(r"(?<=-)(And|Of|The|In|A|To|On|By|For|Or)(?=-)", lambda m: m.group().lower(), " ".join(out))


def nice(text, keep_dot=False):
    """A heading as a title: one line, no marks, not shouting."""
    text = re.sub(r"[*†‡]+$", "", text.replace("_", ""))
    parts = [re.sub(r"\s+", " ", part).strip() for part in text.split("\n") if part.strip()]
    text = ""
    for part in parts:
        text += (("" if not text else " " if re.search(r"[.:;,—!?-]$", text) or not NUMBER.match(text) else ". ") + part)
    letters = [c for c in text if c.isalpha()]
    if letters and sum(c.isupper() for c in letters) > len(letters) * 0.7 and len(letters) > 1:
        text = titled(text)
    text = re.sub(rf"^({DIVISION})\b", lambda m: m.group(0).capitalize(), text, flags=re.I)
    text = re.sub(r"\s*\[\d+\]", "", text).strip()
    if not keep_dot and not re.search(r"\b(Mr|Mrs|Dr|St|Esq|etc|Co)\.$", text) and not text.endswith(".."):
        text = re.sub(r"[.:,;]+$", "", text)
    return text


def join_titles(first, second):
    if not first:
        return second
    return f"{first}. {second}" if NUMBER.match(first) else f"{first}{' ' if first.endswith((':', '!', '?')) else ': '}{second}"


def subhead(text):
    """A heading inside a chapter: a short line in capitals, which the reader sets in the middle."""
    text = re.sub(r"\s*\n\s*", " ", text.replace("_", "")).strip()
    text = re.sub(r"[.:,;]$", "", text)
    return text.upper().replace("ß", "SS") if len(text) <= 70 else text


class Book:
    def __init__(self, entry):
        self.entry = entry
        self.id = entry["id"]
        self.recipe = RECIPES.get(self.id, {})
        self.number = int(entry["source"].split("/")[-1])
        self.pictures = {} # Our name: (Gutenberg's number, its name there).
        self.reports = []

    def rule(self, name, default=None):
        return self.recipe.get(name, default)

    def build(self):
        chapters = []
        volumes = self.rule("volumes") or [(self.number, "")]
        self.sources = [n for n, _ in volumes]
        for number, prefix in volumes:
            blocks = gutenberg.plain_blocks(number) if self.rule("plain") else gutenberg.Reader(number, self.rule("gone"), self.rule("keep"), self.rule("lines"), self.rule("italic"), self.rule("notes", True), self.rule("layout")).blocks
            if self.rule("before"):
                blocks = self.rule("before")(blocks)
            if self.rule("lead"):
                blocks = lead(blocks, self.rule("at", "h2"))
            found = self.split(blocks, number)
            for chapter in found:
                if prefix:
                    chapter["title"] = join_titles(prefix, chapter["title"]) if chapter["title"] != prefix else prefix
            chapters += found
        if self.rule("after"):
            chapters = self.rule("after")(chapters) or chapters
        for before, chapter in zip(chapters, chapters[1:]):
            if chapter["title"].split(".")[0] == before["title"] and all(p.startswith("![") for p in before["paragraphs"]): # The same heading twice.
                chapter["paragraphs"] = before["paragraphs"] + chapter["paragraphs"]
                before["paragraphs"] = []
        for chapter in chapters[-1:]: # The publisher's notices after the end.
            for at, text in enumerate(chapter["paragraphs"]):
                if re.search(self.rule("ends", r"^_?(THE END|The End)[._]*$"), text):
                    chapter["paragraphs"] = chapter["paragraphs"][:at]
                    break
        for chapter in chapters:
            chapter["paragraphs"] = self.tidy(chapter["paragraphs"])
            if self.rule("cards"):
                chapter["paragraphs"] = cards(chapter["paragraphs"])
        self.trim_start(chapters)
        titles = self.rule("titles", {})
        for chapter in chapters:
            for old, new in titles.items():
                if chapter["paragraphs"] and re.search(old, chapter["title"]): # The whole of a very long title goes under the short one.
                    chapter["paragraphs"].insert(0, "_" + re.sub(r"^((Part|Lecture|Chapter|Section) \w+\. )+", "", chapter["title"]) + "_")
                    chapter["title"] = re.sub(old + ".*", new, chapter["title"])
                    break
        for src, anchor in self.rule("inserts", []):
            self.insert(chapters, src, anchor)
        chapters = [c for c in chapters if any(not p.startswith("* * *") for p in c["paragraphs"])]
        entry = self.entry
        front = [self.rule("name", entry["title"]), "by", self.author(), *self.rule("front", [])]
        return {"title": entry["title"], "author": self.author(), "year": entry["year"], "source": entry["source"], "front": front, "chapters": chapters}

    def insert(self, chapters, src, anchor):
        """A picture from another edition, after the paragraph with these words."""
        number, src = src
        for chapter in chapters:
            for at, text in enumerate(chapter["paragraphs"]):
                if not text.startswith("![") and anchor in re.sub(r"\s+", " ", text.replace("_", "")):
                    name = Path(src).stem + ".webp"
                    self.pictures[name] = (number, src, src)
                    chapter["paragraphs"].insert(at + 1, f"![{name}]()")
                    return
        self.reports.append(f"no place for {src}: {anchor}")

    def trim_start(self, chapters):
        """Leaves out the title and the author where they stand again over the first words."""
        for chapter in chapters[:2]:
            known = {w.lower() for w in words(f"{chapter['title']} {self.entry['title']} {self.entry['author']} by the a")}
            texts = chapter["paragraphs"]
            while texts and not texts[0].startswith("![") and len(texts[0]) < 90 and all(w.lower() in known for w in words(texts[0])) and (texts[0].upper() == texts[0] or re.match(r"_?by\b", texts[0], re.I)):
                texts.pop(0)

    def author(self):
        name = self.entry["author"]
        last, _, first = name.partition(", ")
        return f"{first} {last}".strip() if first else name

    def split(self, blocks, number):
        at = self.rule("at", "h2" if not self.rule("open") or self.rule("only") else "h7")
        levels = {int(t[1]) for t in at.split()}
        only = re.compile(self.rule("only", r".*"), re.I | re.S)
        skip = re.compile(rf"^\s*({self.rule('skip', '(?!)')}|{SKIP if self.rule('default_skip', True) else '(?!)'})\s*$", re.I | re.S)
        part_of = re.compile(self.rule("part", r"(?!)"), re.I | re.S)
        whole = re.compile(self.rule("whole", r"(?!)"), re.I | re.S)
        begin, stop = self.rule("begin"), self.rule("stop")
        drop = re.compile(self.rule("drop", r"(?!)") + r"|cover art included with this eBook|cover (image )?(was )?(created|prepared) by the transcriber|^Produced by |^E-text prepared by", re.S)
        names = self.rule("names", {})
        with_pictures = self.rule("pictures", False)
        chapters, here, part, fresh, skipping = [], None, "", True, False
        open_title = self.rule("open")
        if open_title:
            here = {"title": open_title, "paragraphs": [], "named": True}
            chapters.append(here)
        started = begin is None
        last_image, last_alt = None, ""
        for block in blocks:
            kind, text = block[0], block[-1]
            if kind == "h":
                text = block[2]
                for old, new in self.rule("heads", []):
                    text = re.sub(old, new, text, flags=re.S)
            if kind in ("p", "cap"):
                for pattern, level in self.rule("as_head", []):
                    if re.search(pattern, text, re.S):
                        kind, block = "h", ("h", level, text)
                        break
            if not started:
                if kind != "img" and re.search(begin, text, re.S):
                    started = True
                    if self.rule("begin_after"):
                        continue
                else:
                    continue
            if kind != "img" and re.match(r"\W*Transcriber[’']?s?[’']? (Note|Comment)", text, re.I):
                here, skipping = None, True
                continue
            if stop and kind != "img" and any(c["paragraphs"] for c in chapters) and re.search(stop, text, re.S):
                break
            if kind == "h":
                last_image = None
                flat = re.sub(r"\s+", " ", text.replace("_", "")).strip(" .:")
                if not flat or drop.search(text):
                    continue
                if part_of.search(flat):
                    part, fresh, skipping = nice(text), True, False
                    part = names.get(part, part)
                    here = None
                    if self.rule("part_text"):
                        here = {"title": part, "paragraphs": [], "named": True}
                        chapters.append(here)
                    continue
                if whole.search(flat):
                    part = ""
                bare = self.rule("join", True) and here is not None and not any(not p.startswith("![") for p in here["paragraphs"]) and not here.get("named") and NUMBER.match(here["raw"])
                if bare and not (block[1] in levels and NUMBER.match(nice(text))):
                    here["title"] = here["title"][:len(here["title"]) - len(here["raw"])] + names.get(nice(text), join_titles(here["raw"], nice(text)))
                    here["raw"] = here["title"]
                    here["named"] = True
                    continue
                if block[1] in levels and only.search(flat):
                    if skip.match(flat) or not chapters and re.match(r"by\b", flat, re.I):
                        skipping, here = True, None
                        continue
                    skipping = False
                    title = nice(text)
                    raw = names.get(title, title)
                    if self.rule("number") and re.fullmatch(r"[IVXLC]+|\d+", raw):
                        raw = f"{self.rule('number')} {raw}"
                    title = raw
                    if part:
                        short = re.match(rf"^{DIVISION}\s+{ORDINAL}\b", part, re.I)
                        title = f"{part}. {title}" if short and fresh else f"{short.group(0)}. {title}" if short else join_titles(part, title)
                    fresh = False
                    here = {"title": title, "raw": raw, "paragraphs": []}
                    chapters.append(here)
                    continue
                if here is not None:
                    here["paragraphs"].append(subhead(text))
                continue
            if here is None:
                if not skipping and self.rule("report", True) and kind != "img":
                    self.reports.append(f"left out: {text[:90]!r}")
                continue
            out = here["paragraphs"]
            if kind == "p" and not here.get("named") and NUMBER.match(here["raw"]) and text.upper() == text and 2 < len(text) < 110 and re.search("[A-Z]{3}", text) and not any(not p.startswith("![") for p in out) and text[0] not in "“‘\"'([" and "\t" not in text and self.rule("join", True):
                here["title"] = here["title"][:len(here["title"]) - len(here["raw"])] + names.get(nice(text), join_titles(here["raw"], nice(text)))
                here["named"] = True
                continue
            if kind == "p" and last_image is not None and last_image == len(out) - 1 and len(text) > 3 and words(text) == words(last_alt): # Words under a picture, not marked as such.
                kind = "cap"
            if kind == "img":
                last_image, last_alt = None, block[3]
                if with_pictures:
                    name = self.picture(number, block)
                    if name:
                        last_image = len(out)
                        alt = re.sub(r"\s+", " ", re.sub(r"^\[?(Illustration|Image|Ill\w*|Picture)\b[:.]?\s*|\]$", "", block[3], flags=re.I)).strip(" .:")
                        if not self.rule("alts", False) or re.search(r"\.(jpg|png|gif)", alt) or re.fullmatch(r"nonsense pictures|illustration|(fig(ure)?|plate|i|p)?[ ._-]*\d*\w?", alt, re.I):
                            alt = ""
                        out.append(f"![{name}]({alt})")
            elif kind == "cap":
                if with_pictures and last_image is not None and last_image < len(out):
                    head, said = out[last_image][:-1].split("](", 1)
                    text = re.sub(r"\s*\[Page \d+\.?\]", "", re.sub(r"\s*\n\s*", " ", text))
                    if self.rule("alts", False) and said and (said.lower() in text.lower() or text.lower() in said.lower()):
                        said = ""
                    if not drop.search(text):
                        out[last_image] = f"{head}]({(said + chr(10) if said else '') + text.strip()})"
            elif not drop.search(text):
                out.append(text)
        for chapter in chapters:
            chapter.pop("raw", None)
            chapter.pop("named", None)
        return chapters

    def picture(self, number, block):
        _, src, large, _ = block
        if re.search(self.rule("not_pictures", r"(?!)"), src):
            return None
        chosen = large if large and self.rule("large", True) else src
        name = re.sub(r"[^\w-]", "_", Path(src).stem).strip("_").lower() + ".webp"
        if len(self.sources) > 1:
            name = f"{number}_{name}"
        self.pictures[name] = (number, chosen, src)
        return name

    def tidy(self, paragraphs):
        out = []
        fix = self.rule("fix", [])
        for text in paragraphs:
            if not text.startswith("!["):
                for old, new in fix:
                    text = re.sub(old, new, text, flags=re.S)
                text = re.sub(r"\[Illustration[^\]]*\]", "", text)
                text = re.sub(r" +$", "", text, flags=re.M).strip("\n")
                text = re.sub(r"\s*\[Page \d+\.?\]", "", text)
                if "|" not in text and "---" not in text:
                    text = text.replace("--", "—")
                if "|" not in text and "\t" not in text:
                    text = re.sub(r"(?<=\S)  +(?=\S)", " ", text)
                if "\n" not in text:
                    text = text.strip()
                if re.fullmatch(r"[\s*·•._—–-]*[*·•][\s*·•]*", text) or re.fullmatch(r"(\* ?){3,}", text):
                    text = "* * *"
            if not text.strip(" >|<_"):
                continue
            if out and re.fullmatch(r"[“‘]?[A-Z]", out[-1]) and all(p.startswith("![") for p in out[:-1]) and re.match(r"[a-z’' ]|[A-Z]([A-Z ’'.,]|$)", text) and not self.rule("letters"): # A tall capital, parted from its word.
                out[-1] += text
                continue
            if out and re.fullmatch(r"[A-Z]{2,5}", out[-1]) and all(p.startswith("![") for p in out[:-1]) and re.match(r" ?[a-z]", text):
                out[-1] += " " + text.strip()
                continue
            joined = out and "\n" not in out[-1] + text and len(out[-1]) > 90 and re.search(r"[a-z]$", out[-1]) and re.match(r"[a-z]", text)
            if joined and not out[-1].startswith("!["): # A sentence that a page or a picture broke.
                out[-1] += " " + text
                continue
            if self.rule("play"):
                text = re.sub(r"^([A-Z][A-Z .,’&]+)\.\n(?=[^\n]{%d,}$)" % self.rule("play"), r"\1. ", text)
            if text == "* * *" and (not out or out[-1] == "* * *"):
                continue
            notes = []
            text = re.sub(r"\s*\[Footnote(?: \w+)?: ((?:[^\[\]]|\[[^\]]*\])*)\]", lambda m: notes.append("*" + m.group(1)) or "*", text) if not text.startswith("![") else text
            out.append(text)
            out += notes
        while out and re.fullmatch(r"\* \* \*|_?(THE END|FINIS|The End|Finis)[._]*", out[-1]):
            out.pop()
        return out


def cards(paragraphs):
    """Joins the lines of printed cards, inscriptions and lists, which came as paragraphs."""
    out, run = [], []
    for text in [*paragraphs, None]:
        if text is not None and len(text) < 75 and not text.startswith(("![", "*")) and "\n" not in text and "\t" not in text and not re.search(r"^[“\"].*[.!?][”\"]$", text):
            run.append(text)
            continue
        if len(run) > 2 and any(re.match(r"[a-z]", line) for line in run[1:]):
            out.append("\n".join(run))
        else:
            out += run
        run = []
        if text is not None:
            out.append(text)
    return out


def lead(blocks, at):
    """A picture straight before a chapter's heading goes into that chapter."""
    out = []
    for block in blocks:
        if block[0] == "h" and f"h{block[1]}" in at:
            held = []
            while out and out[-1][0] in ("img", "cap"):
                held.insert(0, out.pop())
            out += [block, *held]
        else:
            out.append(block)
    return out


def words(text):
    return re.findall(r"[^\W_]+", text)


def compare(book):
    """What the plain text edition has that the book has not, in runs of words, and the other way round."""
    ours = [w.lower() for c in book.made["chapters"] for t in [c["title"], *[re.sub(r"^!\[.*?\]", "", p) for p in c["paragraphs"]]] for w in words(t)]
    try:
        theirs = [w.lower() for n in book.sources for w in words(gutenberg.plain(n))]
    except OSError:
        return len(ours), [["there", "is", "no", "plain", "text", "edition"]], []
    with tempfile.TemporaryDirectory() as folder:
        a, b = Path(folder, "a"), Path(folder, "b")
        a.write_text("\n".join(theirs) + "\n")
        b.write_text("\n".join(ours) + "\n")
        lines = subprocess.run(["diff", "-d" if len(ours) < 60000 else "--speed-large-files", str(a), str(b)], capture_output=True, text=True).stdout.split("\n")
    runs = {"<": [], ">": []}
    last = ""
    for line in lines:
        mark = line[:1]
        if mark in runs:
            if mark != last:
                runs[mark].append([])
            runs[mark][-1].append(line[2:])
        last = mark
    return len(ours), runs["<"], runs[">"]


def save_pictures(book):
    from PIL import Image
    folder = PLATES / book.id
    folder.mkdir(parents=True, exist_ok=True)
    used = {re.match(r"!\[(.*?)\]", p).group(1) for c in book.made["chapters"] for p in c["paragraphs"] if p.startswith("![")}
    for name in sorted(used):
        path = folder / name
        if path.exists():
            continue
        number, src, small = book.pictures[name]
        try:
            picture = Image.open(gutenberg.picture(number, src))
        except Exception as error:
            print(f"  {book.id}: {src}: {error}, taking the small one")
            picture = Image.open(gutenberg.picture(number, small))
        picture = picture.convert("RGBA") if picture.mode in ("P", "LA", "RGBA") else picture.convert("RGB")
        if picture.mode == "RGBA":
            paper = Image.new("RGB", picture.size, "white")
            paper.paste(picture, mask=picture.getchannel("A"))
            picture = paper
        longest = book.rule("longest", LONGEST_SIDE)
        if max(picture.size) > longest:
            picture.thumbnail((longest, longest), Image.LANCZOS)
        picture.save(path, "WEBP", quality=QUALITY, method=6)
    for path in folder.glob("*.webp"):
        if path.name not in used:
            path.unlink()


def write(book):
    BOOKS.mkdir(parents=True, exist_ok=True)
    text = json.dumps(book.made, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(BOOKS / f"{book.id}.json.gz", "wb") as file:
        with gzip.GzipFile(filename="", fileobj=file, mode="wb", compresslevel=9, mtime=0) as packed:
            packed.write(text.encode())


def count(made):
    return sum(len(words(p)) for c in made["chapters"] for p in c["paragraphs"] if not p.startswith("!["))


def show(book, losses=5):
    made = book.made
    print(f"\n=== {book.id}: {len(made['chapters'])} chapters, {count(made)} words, front {made['front']}")
    list_all = len(made["chapters"]) <= 14
    for i, c in enumerate(made["chapters"]):
        if list_all or i < 5 or i > len(made["chapters"]) - 3 or len(" ".join(c["paragraphs"])) < 300:
            texts = [p for p in c["paragraphs"] if not p.startswith("![")] or [""]
            many = len(c["paragraphs"]) - len(texts)
            print(f"  {c['title'][:70]} [{len(texts)}{f'+{many}pic' if many else ''}] {texts[0][:32]!r}…{texts[-1][-26:]!r}")
    total, lost, extra = compare(book)
    big = sorted((r for r in lost if len(r) > 3), key=len, reverse=True)
    more = sorted((r for r in extra if len(r) > 3), key=len, reverse=True)
    print(f"  words {total}; missing {sum(map(len, lost))} in {len(lost)} runs; extra {sum(map(len, extra))} in {len(extra)}")
    for r in big[:losses]:
        print(f"    - {len(r)}: {' '.join(r[:14])} … {' '.join(r[-6:])}")
    for r in more[:4]:
        print(f"    + {len(r)}: {' '.join(r[:14])}")
    for line in book.reports[:6]:
        print("   ", line)


def main():
    options = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    options.add_argument("ids", nargs="*")
    options.add_argument("--show", action="store_true")
    options = options.parse_args()
    catalog = json.loads(CATALOG.read_text())
    for entry in catalog["books"]:
        if entry["kind"] != "words" or options.ids and entry["id"] not in options.ids:
            continue
        book = Book(entry)
        book.made = book.build()
        if options.show:
            show(book)
            continue
        if any(p.startswith("![") for c in book.made["chapters"] for p in c["paragraphs"]):
            save_pictures(book)
        write(book)
        entry["words"] = count(book.made)
        print(entry["id"], len(book.made["chapters"]), entry["words"], flush=True)
    if not options.show:
        written = {e["id"]: e["words"] for e in catalog["books"] if "words" in e}
        catalog = json.loads(CATALOG.read_text()) # Somebody may have worked on it meanwhile.
        for entry in catalog["books"]:
            if entry["id"] in written:
                entry["words"] = written[entry["id"]]
        CATALOG.write_text('{\n  "books": [\n' + ",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in catalog["books"]) + "\n  ]\n}\n")


if __name__ == "__main__":
    main()
