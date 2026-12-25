class_name LullDeskMusic
## Music on paper: which note a line stands for in the key of the blues that wants a riff, how
## it bends to fit a chord, which notes the horns take, and how staves and notes are drawn.
##
## A riff is {"title", "notes", "harmony"}. Each of its notes is [eighth, place, length]: the
## eighth it starts on from 0 to 31, its place on the staff from 0 (D below the lines) to 11
## (A above them), and its length in eighths.

const EIGHTHS := 32
const PLACES := 12
const NATURAL: Array[int] = [62, 64, 65, 67, 69, 71, 72, 74, 76, 77, 79, 81] # D4 to A5, without sharps or flats.
const FLATS: Dictionary[int, int] = {0: 0, 5: 1, 10: 2, 3: 3, 8: 4, 1: 5} # How many in each major key, by its root.
const SHARPS: Dictionary[int, int] = {7: 1, 2: 2, 9: 3, 4: 4, 11: 5, 6: 6}
const FLAT_PLACES: Array[int] = [5, 8, 4, 7, 3]
const SHARP_PLACES: Array[int] = [9, 6, 10, 7, 4, 8]
const FLAT_ORDER: Array[int] = [11, 4, 9, 2, 7] # B, E, A, D, G.
const SHARP_ORDER: Array[int] = [5, 0, 7, 2, 9, 4]
const NAMES: Array[String] = ["C", "D♭", "D", "E♭", "E", "F", "G♭", "G", "A♭", "A", "B♭", "B"]
const CLEF: Array[Vector2] = [Vector2(0.1, -0.45), Vector2(-0.45, -0.25), Vector2(-0.5, 0.35), Vector2(0.05, 0.75), Vector2(0.75, 0.45), Vector2(0.9, -0.25), Vector2(0.4, -0.95), Vector2(-0.5, -1.0),
		Vector2(-1.15, -0.3), Vector2(-1.05, 0.9), Vector2(-0.3, 1.9), Vector2(0.4, 2.9), Vector2(0.5, 4.0), Vector2(0.2, 4.7), Vector2(-0.1, 4.2), Vector2(-0.1, 3.2), Vector2(0.15, 1.0), Vector2(0.5, -1.6),
		Vector2(0.45, -2.5), Vector2(-0.1, -2.9), Vector2(-0.55, -2.6)]


## The key signature of a blues in `key`, which lowers its seventh.
static func signature(key: int) -> Dictionary:
	var major := (key + 5) % 12
	return {"flats": FLATS.get(major, 0), "sharps": SHARPS.get(major, 0)}


## The MIDI note of a place on the staff.
static func note_at(place: int, key: int) -> int:
	var note := NATURAL[clampi(place, 0, PLACES - 1)]
	var marks := signature(key)
	for i: int in int(marks.flats):
		if note % 12 == FLAT_ORDER[i]:
			return note - 1
	for i: int in int(marks.sharps):
		if note % 12 == SHARP_ORDER[i]:
			return note + 1
	return note


## The place of the key's own note, near the middle of the staff.
static func home(key: int) -> int:
	var best := 5
	for place: int in PLACES:
		if note_at(place, key) % 12 == key and absi(place - 5) <= absi(best - 5) or (best == 5 and note_at(best, key) % 12 != key and note_at(place, key) % 12 == key):
			best = place
	return best


## Bends a note to a chord as a blues does: over the fourth, the third goes flat.
static func fit(note: int, key: int, root: int) -> int:
	if root == (key + 5) % 12 and (note - key + 120) % 12 == 4:
		return note - 1
	return note


## The notes of the four horns for one note of the riff.
static func horns(note: int, root: int, harmony: bool) -> Dictionary[StringName, int]:
	if not harmony:
		return {&"trumpet": note, &"clarinet": note, &"tenor": note - 12, &"trombone": note - 12}
	var tones: Array[int] = [root, (root + 4) % 12, (root + 7) % 12, (root + 10) % 12]
	var tenor := _tone(note - 3, -1, tones)
	return {&"trumpet": note, &"clarinet": _tone(note + 3, 1, tones), &"tenor": tenor, &"trombone": _tone(tenor - 3, -1, tones)}


## The nearest of these tones from a note on, going up or down.
static func _tone(from: int, way: int, tones: Array[int]) -> int:
	var note := from
	while not tones.has(note % 12):
		note += way
	return note


## The beat an eighth falls on, with the swing in.
static func beat_of(eighth: float) -> float:
	var whole := floorf(eighth / 2.0)
	return whole + (0.0 if fposmod(eighth, 2.0) < 1.0 else 0.585)


# --- Drawing. `top` is the staff's highest line and `gap` the space between two.

static func height_of(place: int, top: float, gap: float) -> float:
	return top + 4.0 * gap + (1 - place) * gap / 2.0


static func draw_staff(on: CanvasItem, left: float, right: float, top: float, gap: float, key: int, ink: Color, bars := 4, start := 0.0) -> void:
	var thick := maxf(gap * 0.07, 1.0)
	for i: int in 5:
		on.draw_line(Vector2(left, top + i * gap), Vector2(right, top + i * gap), ink, thick, true)
	draw_clef(on, Vector2(left + gap * 1.6, top + 3.0 * gap), gap, ink)
	var marks := signature(key)
	for i: int in int(marks.flats):
		draw_flat(on, Vector2(left + gap * (3.6 + i * 0.95), height_of(FLAT_PLACES[i], top, gap)), gap, ink)
	for i: int in int(marks.sharps):
		draw_sharp(on, Vector2(left + gap * (3.6 + i * 0.95), height_of(SHARP_PLACES[i], top, gap)), gap, ink)
	for i: int in bars + 1:
		if i == 0 and start > 0.0:
			continue
		var x := lerpf(start if start > 0.0 else left, right, float(i) / bars)
		on.draw_line(Vector2(x, top), Vector2(x, top + 4.0 * gap), ink, thick * (2.6 if i == bars else 1.4), true)


static func draw_clef(on: CanvasItem, at: Vector2, gap: float, ink: Color) -> void:
	var line := PackedVector2Array()
	for i: int in CLEF.size() - 1:
		for j: int in 6:
			var point := CLEF[i].cubic_interpolate(CLEF[i + 1], CLEF[maxi(i - 1, 0)], CLEF[mini(i + 2, CLEF.size() - 1)], j / 6.0)
			line.append(at + Vector2(point.x, -point.y) * gap)
	line.append(at + Vector2(CLEF[-1].x, -CLEF[-1].y) * gap)
	on.draw_polyline(line, ink, maxf(gap * 0.16, 1.4), true)
	on.draw_circle(at + Vector2(-0.42, 2.5) * gap, gap * 0.28, ink, true, -1.0, true)


static func draw_flat(on: CanvasItem, at: Vector2, gap: float, ink: Color) -> void:
	var line := PackedVector2Array([Vector2(-0.25, -1.9), Vector2(-0.25, 0.5), Vector2(0.25, 0.05), Vector2(0.34, -0.3), Vector2(0.1, -0.5), Vector2(-0.25, -0.22)])
	for i: int in line.size():
		line[i] = at + line[i] * gap
	on.draw_polyline(line, ink, maxf(gap * 0.12, 1.2), true)


static func draw_sharp(on: CanvasItem, at: Vector2, gap: float, ink: Color) -> void:
	for side: float in [-1.0, 1.0]:
		on.draw_line(at + Vector2(side * 0.18, -1.2) * gap, at + Vector2(side * 0.18, 1.2) * gap, ink, maxf(gap * 0.1, 1.0), true)
		on.draw_line(at + Vector2(-0.45, side * 0.4 + 0.15) * gap, at + Vector2(0.45, side * 0.4 - 0.15) * gap, ink, maxf(gap * 0.2, 1.4), true)


static func draw_natural(on: CanvasItem, at: Vector2, gap: float, ink: Color) -> void:
	on.draw_line(at + Vector2(-0.22, -1.3) * gap, at + Vector2(-0.22, 0.5) * gap, ink, maxf(gap * 0.1, 1.0), true)
	on.draw_line(at + Vector2(0.22, -0.5) * gap, at + Vector2(0.22, 1.3) * gap, ink, maxf(gap * 0.1, 1.0), true)
	for side: float in [-1.0, 1.0]:
		on.draw_line(at + Vector2(-0.22, side * 0.45 + 0.08) * gap, at + Vector2(0.22, side * 0.45 - 0.08) * gap, ink, maxf(gap * 0.18, 1.4), true)


static func draw_note(on: CanvasItem, x: float, place: int, length: int, top: float, gap: float, ink: Color) -> void:
	var y := height_of(place, top, gap)
	var thick := maxf(gap * 0.11, 1.2)
	if place <= 0 or place >= 11: # A short line through a note off the staff's end.
		if place != 0:
			on.draw_line(Vector2(x - gap, y), Vector2(x + gap, y), ink, thick, true)
	var head := PackedVector2Array()
	for i: int in 17:
		var turn := TAU * i / 16.0
		head.append(Vector2(x, y) + (Vector2(cos(turn) * 0.62, sin(turn) * 0.43) * gap).rotated(-0.38))
	if length < 4:
		on.draw_colored_polygon(head.slice(0, 16), ink)
	on.draw_polyline(head, ink, thick * (1.7 if length >= 4 else 1.0), true)
	var up := place < 6
	var from := Vector2(x + (0.55 if up else -0.55) * gap, y)
	var to := from + Vector2(0, (-3.2 if up else 3.2) * gap)
	on.draw_line(from, to, ink, thick, true)
	if length == 1:
		var way := 1.0 if up else -1.0
		on.draw_polyline(PackedVector2Array([to, to + Vector2(0.35, 0.7 * way) * gap, to + Vector2(0.85, 1.2 * way) * gap, to + Vector2(0.7, 2.0 * way) * gap]), ink, thick * 1.5, true)
	elif length == 3 or length == 6:
		on.draw_circle(Vector2(x + gap, y - gap * 0.2), gap * 0.14, ink, true, -1.0, true)


## The nearest place for a MIDI note, for writing out what a horn plays.
static func place_of(note: int, key: int) -> int:
	while note < 61:
		note += 12
	while note > 82:
		note -= 12
	var best := 0
	for place: int in PLACES:
		if absi(note_at(place, key) - note) < absi(note_at(best, key) - note):
			best = place
	return best
