class_name CathedralSchoolPage
extends Control
## The page on Brother Anselm's desk: the opening of Psalm 1, with three words not yet inked and a
## great B waiting for its gold. The player traces the words and rubs the gold on.
##
## It is a real leaf of about 1465. tools/cathedral/school_page.py prepares the pictures and the
## places where the ink and the gold belong.

signal inked ## More of the words are written.
signal gilded
signal finished

const FOLDER := "res://art/pictures/cathedral_school_page/"
const FACTS := "res://data/cathedral/school_page.json"
const SHEET := Vector2(720, 974)
const INITIAL := Rect2(67.33, 110.67, 330.0, 383.33) ## The B on its gold ground.
const REACH := 12.0 ## How near the pen has to pass.
const RUB := 24.0
const ENOUGH := 0.92
const PEN := 8.5 ## How much of the finished page one place of ink uncovers.
const LEAF := 11.0
const SIDES := 10
const FIELDS: Array[Color] = [Color("5b7cc8"), Color("5f9a78"), Color("c4584a")]

## The color ground last at the slab, from FIELDS, or -1 for the letter's own rose.
var field := -1
var is_inked := false
var is_gilded := false
var signed := false
## Which places are written, and which are gold.
var written := PackedByteArray()
var gold := PackedByteArray()

var _ink := PackedVector2Array()
var _gold := PackedVector2Array()
var _begun: Texture2D
var _done: Texture2D
var _letter: Texture2D


func _init() -> void:
	size = SHEET
	mouse_filter = MOUSE_FILTER_IGNORE
	_begun = load(FOLDER + "begun.jpg") as Texture2D
	_done = load(FOLDER + "finished.jpg") as Texture2D
	_letter = load(FOLDER + "letter.webp") as Texture2D
	var facts: Dictionary = Building.read_json(FACTS)
	_ink = _places(facts.ink)
	_gold = _places(facts.gold)
	written.resize(_ink.size())
	gold.resize(_gold.size())


static func _places(from: Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for place: Array in from:
		made.append(Vector2(place[0], place[1]))
	return made


static func share(bits: PackedByteArray) -> float:
	return float(bits.count(1)) / maxi(bits.size(), 1)


## The pen goes from one point to another, touching the page.
func draw_pen(from: Vector2, to: Vector2) -> void:
	if not is_inked and _touch(_ink, written, from, to, REACH):
		if share(written) >= ENOUGH:
			written.fill(1)
			is_inked = true
		inked.emit()
		queue_redraw()
	if not is_gilded and _touch(_gold, gold, from, to, RUB):
		if share(gold) >= ENOUGH:
			gold.fill(1)
			is_gilded = true
		gilded.emit()
		queue_redraw()
	if is_inked and is_gilded and not signed:
		signed = true
		finished.emit()


static func _touch(places: PackedVector2Array, bits: PackedByteArray, from: Vector2, to: Vector2, reach: float) -> bool:
	var more := false
	for i: int in places.size():
		if bits[i] == 0 and Geometry2D.get_closest_point_to_segment(places[i], from, to).distance_to(places[i]) < reach:
			bits[i] = 1
			more = true
	return more


func finish() -> void:
	written.fill(1)
	gold.fill(1)
	is_inked = true
	is_gilded = true
	signed = true
	queue_redraw()


## The place still to be written nearest to another, for a pen that is steered.
func nearest(to: Vector2) -> Vector2:
	var best := to
	var away := INF
	for i: int in _ink.size():
		if written[i] == 0 and _ink[i].distance_to(to) < away:
			away = _ink[i].distance_to(to)
			best = _ink[i]
	return best


func _draw() -> void:
	draw_texture_rect(_done if signed else _begun, Rect2(Vector2.ZERO, SHEET), false)
	if not signed:
		_uncover(_ink, written, PEN)
		_uncover(_gold, gold, LEAF)
	if field >= 0:
		draw_texture_rect(_letter, INITIAL, false, FIELDS[field])


## Shows the finished page through a round hole at each place that is done.
func _uncover(places: PackedVector2Array, bits: PackedByteArray, radius: float) -> void:
	for i: int in places.size():
		if bits[i] == 0:
			continue
		var points := PackedVector2Array()
		var spots := PackedVector2Array()
		for k: int in SIDES:
			var point := places[i] + Vector2.from_angle(TAU * k / SIDES) * radius
			points.append(point)
			spots.append(point / SHEET)
		draw_colored_polygon(points, Color.WHITE, spots, _done)
