"""Reads a Project Gutenberg web page as a list of plain blocks. tools/library/books.py uses it.

A block is ("h", level, text), ("p", text), ("note", text), or ("img", src, large src, alt)
or ("cap", text), the words under a picture.
Emphasis is _like this_, a newline is a line of verse, and a tab parts the cells of a table.
"""
import os
import re
import time
import urllib.request
from pathlib import Path

from lxml import html as markup

CACHE = Path.home() / ".cache/skyrise-tools/gutenberg"
SITE = "https://www.gutenberg.org/cache/epub/"
PAUSE = 1.0 # Seconds between two requests.
BLOCKS = {"p", "div", "h1", "h2", "h3", "h4", "h5", "h6", "table", "pre", "blockquote", "ul", "ol", "li", "dl", "dt", "dd",
          "figure", "figcaption", "section", "hr", "center", "address", "body", "article", "header", "footer", "tr", "td", "th", "tbody", "thead", "caption"}
GONE = re.compile(r"\b(pagenum\w*|pageno|pgnum|pgno|page-?num(ber)?|page|pb|ns|linenum\w*|lineno|linenumber|transnote\w*|trans-?notes?|tnotes?|tnbox|tn|transcriber\w*|pg-boilerplate|covernote|noshow|hidden|figtag)\b", re.I)
MARK = re.compile(r"^\s*[\[({]?\s*(\d{1,3}|[A-Za-z]|[ivx]+|[IVXL]+|[*†‡§]+)\.?\s*[\])}]?\.?\s*$")
FRACTIONS = {"1/2": "½", "1/4": "¼", "3/4": "¾", "1/3": "⅓", "2/3": "⅔", "1/8": "⅛", "3/8": "⅜", "5/8": "⅝", "7/8": "⅞", "1/5": "⅕", "2/5": "⅖", "3/5": "⅗", "4/5": "⅘", "1/6": "⅙", "5/6": "⅚"}


RAISED = str.maketrans("0123456789", "⁰¹²³⁴⁵⁶⁷⁸⁹")


def fetch(url, name):
    """A file from Gutenberg, kept in the cache."""
    path = CACHE / name
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        time.sleep(PAUSE)
        request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=120).read())
    return path


def page(number):
    return fetch(f"{SITE}{number}/pg{number}-images.html", f"{number}.html").read_text("utf-8-sig")


def plain(number):
    text = fetch(f"{SITE}{number}/pg{number}.txt", f"{number}.txt").read_text("utf-8-sig").replace("\r\n", "\n")
    return re.split(r"\*\*\* ?END OF", re.split(r"\*\*\* ?START OF.*?\*\*\*", text, maxsplit=1, flags=re.S)[-1])[0]


def picture(number, src):
    if src.startswith("https://"):
        return fetch(src, f"pictures/{number}/{Path(src).name}")
    return fetch(f"{SITE}{number}/{src}", f"pictures/{number}/{src.replace('/', '_')}")


def fraction(m):
    whole, value = m.group(1), f"{m.group(2)}/{m.group(3)}"
    return whole + FRACTIONS[value] if value in FRACTIONS else f"{whole} {value}" if whole else value


def plain_blocks(number):
    """The plain text edition as blocks, for a page that lost its lines. Short lines are verse."""
    blocks = []
    for part in re.split(r"\n[ \t]*\n", plain(number).strip("\n")):
        lines = [line.rstrip() for line in part.split("\n") if line.strip()]
        if not lines:
            continue
        lines = [re.sub(r"\b_|_\b|_", "_", line) for line in lines]
        if max(map(len, lines)) > 62:
            blocks.append(("p", " ".join(line.strip() for line in lines)))
        else:
            edge = min(len(line) - len(line.lstrip()) for line in lines)
            blocks.append(("p", "\n".join(line[edge:] for line in lines)))
    return blocks


class Reader:
    def __init__(self, number, gone=None, keep=None, lines=None, italic=None, notes=True, layout=None):
        """`gone` and `keep` are patterns for classes to leave out or in, `lines` for single lines of
        verse, and `italic` lists classes for emphasis. `notes` is False where asterisks lead elsewhere."""
        self.number = number
        self.gone = re.compile(gone) if gone else None
        self.keep = re.compile(keep) if keep else None
        self.lines = re.compile(lines) if lines else None
        self.layout = re.compile(layout) if layout else None # Classes of tables that only hold things in place.
        text = page(number)
        self.slanted = set(re.findall(r"\.([\w-]+)\s*\{[^}]*font-style:\s*italic", text)) if italic is None else set(italic)
        self.slanted -= {"caption", "stage", "poem"}
        self.root = markup.fromstring(re.sub(r"<\?xml[^>]*\?>", "", text).encode(), parser=markup.HTMLParser(encoding="utf-8"))
        self.blocks = []
        self.pictures = 0
        self.in_caption = False
        self.notes = {} # Id of a reference: its words.
        self.clean()
        if notes:
            self.find_notes()
        body = self.root.find("body")
        self.walk(body, False)
        self.join_lines()

    def join_lines(self):
        """Single lines of verse that follow each other are a stanza. An empty one parts two of them."""
        out, stanza = [], []
        for block in self.blocks + [("end", "")]:
            if block[0] == "line" and block[1].strip():
                stanza.append(block[1])
                continue
            if stanza:
                out.append(("p", "\n".join(stanza)))
                stanza = []
            if block[0] not in ("line", "end"):
                out.append(block)
        self.blocks = out

    # Tidying the page.

    def clean(self):
        for e in list(self.root.iter()):
            if not isinstance(e.tag, str):
                self.drop(e)
                continue
            names = e.get("class") or ""
            if e.tag in ("script", "style", "title", "head", "meta", "link") or e.get("id") in ("pg-header", "pg-footer", "pg-machine-header"):
                self.drop(e)
            elif self.keep and self.keep.search(names):
                pass
            elif e.tag not in ("body", "html") and names and (GONE.search(names) or self.gone and self.gone.search(names)):
                self.drop(e)

    @staticmethod
    def drop(e):
        parent = e.getparent()
        if parent is None:
            return
        tail = e.tail or ""
        before = e.getprevious()
        if before is not None:
            before.tail = (before.tail or "") + tail
        else:
            parent.text = (parent.text or "") + tail
        parent.remove(e)

    # Footnotes.

    def find_notes(self):
        ids = {}
        for e in self.root.iter():
            for name in {e.get("id"), e.get("name") if e.tag == "a" else None} - {None}:
                ids.setdefault(name, e)
        order = {e: i for i, e in enumerate(self.root.iter())}
        used, homes = {}, []
        for a in list(self.root.iter("a")):
            href = a.get("href") or ""
            text = "".join(a.itertext())
            if not href.startswith("#") or not MARK.match(text) or a in used:
                continue
            target = ids.get(href[1:])
            if re.fullmatch(r"(?!linknote)(page|pg|p|chap\w*?|sect\w*?|book|link\w*?)[_-]?[\divxlcIVXLC]+[a-z]?", href[1:], re.I) and a.get("class") != "fnanchor":
                continue
            if target is None or order.get(target, 0) <= order[a]:
                continue
            home = target
            while home is not None and home.tag not in ("p", "li", "dd", "div", "td", "tr", "blockquote") or home is not None and not "".join(home.itertext()).strip():
                home = home.getparent() if "".join(home.itertext()).strip() or home.getparent() is None or home.getnext() is None else home.getnext()
            up = home
            while up is not None and up.tag != "body":
                if re.search(r"footnote(?!s)|\bfn\b|fnote|note\b", up.get("class") or "", re.I):
                    home = up
                    break
                up = up.getparent()
            if home is None or home.tag == "body" or any(c.tag in ("h1", "h2", "h3", "h4") for c in home.iter()) or any(c.tag in ("h1", "h2", "h3", "h4") for c in target.iterancestors()) or len("".join(home.itertext())) > 12000:
                continue
            homes.append((a, home, text))
        targets = {h for _, h, _ in homes}
        for a, home, text in homes:
            if any(up in targets for up in a.iterancestors()):
                continue # The way back from a note to its place.
            used[a] = home
        made = {}
        for a, home in used.items():
            if home not in made:
                for back in list(home.iter("a")):
                    if (back.get("href") or "").startswith("#") and (MARK.match("".join(back.itertext())) or re.search(r"↩|return|back", "".join(back.itertext()), re.I)):
                        self.drop(back)
                saved, self.blocks = self.blocks, []
                self.walk(home, False)
                words = [b[-1] if b[0] != "h" else b[2] for b in self.blocks if b[0] in ("p", "h")]
                self.blocks = saved
                joined = ("\n" if any("\n" in w for w in words) else " ").join(words)
                joined = re.sub(r"^\s*_?(Footnote|Note)?\s*[\[({]?(\d{1,3}|[A-Z](?=[\])}.:])|[IVXL]+(?=[\])}.:])|[*†‡§]+)[\])}]?[.:]*[\])}]?_?\s+(?=\S)", "", joined) if MARK.match(joined.split(" ")[0]) or joined.startswith(("Footnote", "_Footnote", "[")) else joined
                joined = re.sub(r"^_\s*(\d+\s+\(\s*\).*?)_?\s*$", r"\1", joined, flags=re.S)
                joined = re.sub(r"^\s*(\d+\s*)?\(\s*\)\s*\[?\s*(.*?)\]?\s*$", r"\2", joined, flags=re.S)
                made[home] = re.sub(r"^[:.\])]\s*", "", joined).strip()
            key = f"\ue002{len(self.notes)}\ue003"
            self.notes[key] = made[home]
            for child in list(a):
                a.remove(child)
            a.text = key
        for home in made:
            self.drop(home)

    # Words.

    def inline(self, e, slanted=False):
        """The words inside something, with marks for emphasis."""
        out = [self.space(e.text)]
        for child in e:
            if isinstance(child.tag, str):
                out.append(self.span(child, slanted))
            out.append(self.space(child.tail))
        return "".join(out)

    @staticmethod
    def space(text):
        return re.sub(r"[ \t\r\n\f]+", " ", (text or "").replace("_", "\ue005"))

    def span(self, e, slanted):
        if e.tag == "br":
            return "\n"
        if e.tag == "img":
            alt = re.sub(r"^block-([A-Za-z])$", lambda m: m.group(1).upper(), (e.get("alt") or "").strip())
            return alt if len(alt.strip("“‘\"'")) == 1 or re.fullmatch(r"[A-Z]{2,5}", alt) and alt.lower() in (e.get("src") or "") else self.shown(e)
        if e.tag == "sup" or e.tag == "sub":
            return f"\ue006{e.tag}:{''.join(e.itertext())}\ue007"
        leans = e.tag in ("i", "em", "cite", "var", "dfn") or bool(self.slanted & set((e.get("class") or "").split()))
        inner = self.inline(e, slanted or leans)
        if e.tag == "span" and re.search(r"\bi\d+\b", e.get("class") or ""): # A line of verse, set in.
            inner = "\n" + "\u00a0" * self.indent(e) + inner.strip() + "\n"
        if leans and not slanted and inner.strip():
            return f"\ue00e{inner}\ue00f"
        return inner

    def shown(self, e):
        self.pending.append(e)
        return ""

    @staticmethod
    def finish(text):
        """Settles spaces, emphasis and fractions."""
        text = re.sub(r"(\d*)\s?\ue006sup:\s*(\d+)\s*\ue007\s*[/⁄]\s*\ue006sub:\s*(\d+)\s*\ue007", fraction, text)
        text = re.sub(r"(?<=\S)\ue006sup:(\d{1,2})\ue007", lambda m: m.group(1).translate(RAISED), text)
        text = re.sub(r"\ue006sup:(.*?)\ue007", r"\1", text)
        text = re.sub(r"\ue006sub:(.*?)\ue007", r"\1", text)
        text = re.sub(r"(\d*)\b[ ]?(\d+)⁄(\d+)", fraction, text)
        text = re.sub(r"[\u200b\u200e\u200f\ufeff\u00ad\u2060]", "", text)
        text = re.sub(r"[\u2000-\u200a\u202f]", " ", text)
        lines = []
        for line in text.split("\n"):
            body = re.sub(r"[ ]+", " ", line)
            start = re.match(r"[\s\u00a0\ue00e]*", body).group()
            indent = start.count("\u00a0")
            body = body[len(start):]
            if "\ue00e" in start:
                body = "\ue00e" + body
            lines.append((" " * min(indent, 24)) + re.sub(r"[ \u00a0]+", " ", body).rstrip())
        text = "\n".join(lines).strip("\n")
        # Emphasis: spaces go outside, and empty or touching marks go away.
        text = re.sub(r"\ue00e(\s*)(.*?)(\s*)\ue00f", lambda m: (m.group(1) + "\ue00e" + m.group(2) + "\ue00f" + m.group(3)) if m.group(2) else m.group(1) + m.group(3), text, flags=re.S)
        text = re.sub(r"\ue00f(\s*)\ue00e", r"\1", text)
        text = re.sub(r"\ue00e([^\w\ue00e\ue00f]*)\ue00f", r"\1", text)
        text = text.replace("\ue00e", "_").replace("\ue00f", "_").replace("\ue005", "")
        # A break where the page only wanted air.
        text = re.sub(r"\n{2,}", "\n", text)
        return text

    def add(self, kind, text, level=0):
        notes = [self.notes[key] for key in re.findall(r"\ue002\d+\ue003", text)]
        text = re.sub(r"\s*\ue002\d+\ue003", "*", text)
        text = self.finish(text)
        if text.strip() and self.in_caption:
            self.blocks.append(("cap", text))
        elif text.strip():
            self.blocks.append((kind, level, text) if kind == "h" else (kind, text))
        for note in notes:
            if note:
                self.blocks.append(("note", "*" + note))

    # Blocks.

    def walk(self, e, slanted):
        """Goes down until something holds only words."""
        self.pending = []
        names = e.get("class") or ""
        if not self.in_caption and e.tag != "body" and (e.tag == "figcaption" or re.search(r"\bcapt\w*|\bcaption\w*|\bfigcaption\b", names)):
            self.in_caption = True
            self.walk(e, slanted)
            self.in_caption = False
            return
        leans = slanted or bool(self.slanted & set(names.split())) or e.tag in ("i", "em")
        if e.tag == "hr":
            if re.search(r"\b(tb|thought|break|short|small|r?tb)\b", names):
                self.blocks.append(("p", "* * *"))
            return
        if e.tag == "table":
            self.table(e, leans)
            return
        if e.tag == "pre":
            for verse in re.split(r"\n[ \t]*\n", "".join(e.itertext()).replace("\r", "").strip("\n")):
                lines = [line.rstrip() for line in verse.split("\n") if line.strip()]
                if lines:
                    edge = min(len(line) - len(line.lstrip()) for line in lines)
                    self.add("p", "\n".join("\u00a0" * (len(line) - len(line.lstrip()) - edge) + line.strip() for line in lines))
            return
        if self.is_stanza(e):
            lines = []
            for line in e.iter():
                if line is not e and isinstance(line.tag, str) and line.tag in ("div", "span", "p", "li") and not any(c.tag in ("div", "p", "li") or c.tag == "span" and self.indent(c) is not None for c in line.iterdescendants() if isinstance(c.tag, str)):
                    if line.tag == "span" and self.indent(line) is None and line.getparent() is not e:
                        continue
                    if any(up.tag == "span" and self.indent(up) is not None or up is not e and up.tag in ("div", "p") and up in lines for up in line.iterancestors() if up is not e and e in up.iterancestors()):
                        continue
                    lines.append(line)
            if lines:
                words = ["\u00a0" * (self.indent(line) or 0) + self.inline(line, leans).strip(" ").replace("\n", " " if len(lines) > 1 else "\n") for line in lines]
                pending = self.pending
                self.add("p", "\n".join(w for w in words if w.strip("\u00a0 ")))
                self.pictures_of(pending)
                return
        inner = [c for c in e.iterdescendants() if isinstance(c.tag, str) and c.tag in BLOCKS]
        if inner or e.tag == "body":
            loose = [self.space(e.text)]
            for child in list(e):
                if isinstance(child.tag, str) and (child.tag in BLOCKS or any(isinstance(c.tag, str) and c.tag in BLOCKS for c in child.iterdescendants())):
                    self.flush(loose, leans)
                    loose = []
                    self.walk(child, leans)
                elif isinstance(child.tag, str):
                    loose.append(self.span(child, leans))
                loose.append(self.space(child.tail))
            self.flush(loose, leans)
            return
        text = self.inline(e, leans)
        pending = self.pending
        if leans and text.strip():
            text = f"\ue00e{text}\ue00f"
        if re.fullmatch(r"h[1-6]", e.tag):
            self.pictures_of(pending)
            self.add("h", text, int(e.tag[1]))
            return
        if e.tag == "li" and e.getparent() is not None and e.getparent().tag == "ol" and text.strip():
            number = [c for c in e.getparent() if c.tag == "li"].index(e) + int(e.getparent().get("start") or 1)
            text = f"{number}. {text}"
        if e.tag == "dd" and self.blocks and self.blocks[-1][0] == "dt":
            term = self.blocks.pop()[1]
            text = f"{term}{'' if re.search(r'[.:,—]_?$', term) else '.'} {text}"
        if self.lines and self.lines.search(names):
            inset = next((n for n in (self.indent(c) for c in e.iter() if isinstance(c.tag, str)) if n), 0)
            self.pictures_of(pending)
            self.blocks.append(("line", " " * inset + self.finish(text).strip()))
            return
        if e.tag == "dt":
            self.blocks.append(("dt", self.finish(text)))
            return
        self.pictures_of(pending)
        # Emphasis over several lines of verse stays one mark, and a line's set-in goes before it.
        self.add("p", "\u00a0" * (self.indent(e) or 0) + text if "\n" in text else text)

    def flush(self, loose, leans):
        text = "".join(loose)
        pending, self.pending = self.pending, []
        if text.strip(" \n\u00a0"):
            self.add("p", f"\ue00e{text}\ue00f" if leans else text)
        self.pictures_of(pending)

    def is_stanza(self, e):
        names = e.get("class") or ""
        if re.search(r"\bpoem\b", names) and len(e) > 1 and all(c.tag == "p" and not c.find(".//br") is not None and len("".join(c.itertext())) < 140 for c in e): # One line in each paragraph.
            return True
        if not re.search(r"\bstanza\w*|\blg\b|\bverse-?group", names, re.I):
            return False
        return not any(re.search(r"\bstanza\w*", c.get("class") or "", re.I) for c in e.iterdescendants() if isinstance(c.tag, str))

    @staticmethod
    def indent(e):
        names = e.get("class") or ""
        m = re.search(r"\b(?:i|in|ind|indent|verse-?indent|line-?indent)-?(\d+)\b", names)
        if m:
            return min(int(m.group(1)), 24)
        m = re.search(r"margin-left:\s*(\d+(?:\.\d+)?)em", e.get("style") or "")
        if m:
            return min(round(float(m.group(1)) * 1.5), 24)
        return 0 if re.search(r"\b(line|verse|l|v)\b", names) else None

    def table(self, e, leans):
        cells = [td for td in e.iter("td", "th")]
        if cells and all(len([c for c in tr if c.tag in ("td", "th") and "".join(c.itertext()).strip()]) < 2 for tr in e.iter("tr")) and any(len([c for c in td if isinstance(c.tag, str) and c.tag in BLOCKS]) > 1 for td in cells):
            for td in cells: # A table that only holds things in place.
                for child in td:
                    if isinstance(child.tag, str):
                        self.walk(child, leans)
            return
        whole = [tr for tr in e.iter("tr") if not any(up.tag == "table" and up is not e and e in up.iterancestors() for up in tr.iterancestors())]
        full = [[td for td in tr if td.tag in ("td", "th") and "".join(td.itertext()).strip()] for tr in whole]
        if self.layout and self.layout.search(e.get("class") or "") or full and max(map(len, full)) < 2 and any(td.find(".//br") is not None or td.find(".//table") is not None or any(self.is_stanza(c) for c in td.iter("div")) for row in full for td in row):
            for tr in whole: # One that holds verses in place.
                for td in tr:
                    self.walk(td, leans)
            return
        rows = []
        pictures = []
        for tr in e.iter("tr"):
            if any(up.tag == "table" and up is not e and e in up.iterancestors() for up in tr.iterancestors()):
                continue
            cells = []
            for td in tr:
                if td.tag not in ("td", "th"):
                    continue
                self.pending = []
                parts = [self.inline(c, leans) if c.tag in BLOCKS else self.span(c, leans) for c in td if isinstance(c.tag, str)] if any(c.tag in ("p", "div") for c in td if isinstance(c.tag, str)) else [self.inline(td, leans)]
                pictures += self.pending
                cells.append(re.sub(r"\s*\n\s*", " ", " ".join(p for p in parts)).strip())
            if any(cells):
                rows.append(cells)
        if rows:
            many = max(len(r) for r in rows)
            if many == 1 and len(rows) > 1 and all(len(r[0]) < 90 for r in rows): # Verse.
                insets = [next((n for n in (self.indent(c) for c in tr.iter() if isinstance(c.tag, str)) if n), 0) for tr in e.iter("tr") if "".join(tr.itertext()).strip()]
                insets = insets if len(insets) == len(rows) else [0] * len(rows)
                self.add("p", "\n".join("\u00a0" * n + r[0] for n, r in zip(insets, rows)))
            elif many == 1:
                for r in rows:
                    self.add("p", r[0])
            else:
                keep = [i for i in range(many) if any(i < len(r) and r[i].strip(" \u00a0") for r in rows)]
                text = []
                for r in rows:
                    line = [r[i].strip(" \u00a0") if i < len(r) else "" for i in keep]
                    while line and not line[-1]:
                        line.pop()
                    text.append("\t".join(self.finish(c) for c in line))
                self.add("p", "\n".join(t for t in text if t.strip()))
        self.pictures_of(pictures)

    # Pictures.

    def pictures_of(self, pending):
        for img in pending:
            large = None
            up = img.getparent()
            for _ in range(3):
                if up is not None and up.tag == "a" and re.search(r"\.(jpe?g|png|gif|webp)$", up.get("href") or "", re.I):
                    large = up.get("href")
                up = up.getparent() if up is not None else None
            self.pictures += 1
            self.blocks.append(("img", img.get("src"), large, (img.get("alt") or "").strip()))
        self.pending = []
