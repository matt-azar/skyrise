#!/usr/bin/env python3
"""Looks through the finale's shaders for sums that have no answer on some graphics cards.

A single invalid dot spreads over a whole room through reflections and glow. The software
renderer and Intel hide most of them.

- pow() of a number below zero, even one that is only rounded below it.
- sqrt() and log() of a number that may be below zero. What the points hand on, such as COLOR.r, counts as one: at a
  triangle's edge the GTX reads it from just outside the triangle, a little below 0.
- normalize() of a cross product or of a flattened direction, which can come to nothing.

    python3 tools/finale/guard_shaders.py          Lists them.
    python3 tools/finale/guard_shaders.py --fix    Guards them.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = ["game/finale", "game/props/finale"]
SAFE = re.compile(r"(max|clamp|abs|smoothstep|length|distance|exp|fract|exp2)\(|0\.5 \+ 0\.5 \* (sin|cos)\(|[0-9.]+$")
ROOTS = re.compile(r"(max|clamp|abs|smoothstep|length|distance|exp|fract|dot)\(|[0-9.]+ \+ (dot|abs|max|pow)\(|1\.0 - (clamp|smoothstep|fract)\(|[0-9.]+$")
FLAT = re.compile(r"-?[\w]+\.(xz|xy|yz|zx)$")


def arguments(text: str, start: int) -> tuple[list[tuple[int, int]], int]:
	"""The places of a call's arguments. `start` is just after its opening bracket."""
	depth, first, found = 0, start, []
	for i in range(start, len(text)):
		c = text[i]
		if c in "([":
			depth += 1
		elif c in ")]":
			if depth == 0:
				return found + [(first, i)], i
			depth -= 1
		elif c == "," and depth == 0:
			found.append((first, i))
			first = i + 1
	raise ValueError("a bracket is never closed")


def whole_call(text: str) -> bool:
	"""Whether the text is one call and nothing after it."""
	opened = text.find("(")
	return opened > 0 and arguments(text, opened + 1)[1] == len(text) - 1


def guarded(call: str, value: str) -> str | None:
	"""The value made safe, or nothing if it is safe already."""
	if call == "pow":
		value = value.strip()
		if value.startswith("1.0 - clamp(") and whole_call(value[6:]):
			return None
		match = SAFE.match(value)
		if match and (match.group(0)[-1] != "(" or match.group(1) is None or whole_call(value)):
			return None
		return "abs(%s)" % value
	if call in ["sqrt", "log", "log2", "inversesqrt"]:
		if ROOTS.match(value):
			return None
		return "max(%s, %s)" % (value, "0.0" if call == "sqrt" else "1e-6")
	if FLAT.match(value):
		return value + " + vec2(1e-12)"
	if re.match(r"-?cross\(", value) and whole_call(value):
		return value + " + vec3(1e-12)"
	return None


def look(path: Path, fix: bool) -> int:
	text = path.read_text()
	found = 0
	at = 0
	while match := re.compile(r"(?<![\w.])(pow|normalize|sqrt|log|log2|inversesqrt)\(").search(text, at):
		at = match.end()
		if "//" in text[text.rfind("\n", 0, match.start()) + 1:match.start()]:
			continue
		first, last = arguments(text, match.end())[0][0]
		safe = guarded(match.group(1), text[first:last])
		if safe is None:
			continue
		found += 1
		if fix:
			text = text[:first] + safe + text[last:]
		else:
			print("%s:%d: %s" % (path.relative_to(ROOT), text.count("\n", 0, first) + 1, text[match.start():last + 1]))
	if fix and found:
		path.write_text(text)
	return found


def main() -> None:
	fix = "--fix" in sys.argv
	paths = [p for folder in FOLDERS for p in sorted((ROOT / folder).rglob("*.gdshader*")) if p.suffix in (".gdshader", ".gdshaderinc")]
	found = sum(look(p, fix) for p in paths)
	print("%d %s in %d shaders" % (found, "guarded" if fix else "to guard", len(paths)))
	sys.exit(1 if found and not fix else 0)


main()
