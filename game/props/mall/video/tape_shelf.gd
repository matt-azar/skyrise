extends "res://game/props/mall/video/shop.gd"
## One side of a shelf of tapes. Point at a tape to see its name, and take it.
## The shelves lean back a little, and the boards are part of the prop's data.

@export var section := "horror"
@export var wide := 1.9
@export var rows := 4
@export var low := 0.34
@export var rise := 0.31
## How far in front of the prop's middle the covers stand.
@export var out := 0.1

const Tapes := preload("res://game/props/mall/video/tapes.gd")
const NAMES: Dictionary[String, String] = {"all": "NEW RELEASES", "new": "NEW LAST YEAR", "forms": "MORE FORMS"}
const SHELVED: Dictionary[String, String] = {"all": "", "new": "", "forms": "training"}
const PITCH := 0.146
const COVER := Vector2(0.125, 0.188)

var _shown: PackedInt32Array = []
var _across := 0
var _handle: Interactable
var _marker: MeshInstance3D


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = section.hash()
	var from: Array[int] = []
	for id: String in section.split(" "):
		from.append_array(Tapes.of_section(String(SHELVED.get(id, id))))
	_across = int(wide / PITCH)
	var fronts := []
	var cases := []
	var last := -1
	for row: int in rows:
		for column: int in _across:
			var pick: int
			if column % 2 == 1 and random.randf() < 0.45:
				pick = last # Two copies, side by side.
			else:
				pick = from[(row * _across + column * 3 + random.randi() % 3 + row * 5) % from.size()]
			last = pick
			_shown.append(pick)
			var gone := random.randf() < 0.05
			var place := _place(column, row)
			if gone:
				_shown[-1] = -1
				continue
			fronts.append([Tapes.cell(pick), COVER, place.translated_local(Vector3(0, 0, 0.0135))])
			cases.append([Vector3(COVER.x, COVER.y, 0.026), place.origin, "#17161c r0.4", place.basis])
			if random.randf() < 0.5: # Another behind it.
				cases.append([Vector3(COVER.x, COVER.y, 0.026), place.origin - place.basis.z * 0.03, "#17161c r0.4", place.basis])
	boxes(cases)
	part(cards(fronts, paper("video_covers", 0.16, 0.35)), Vector3.ZERO)
	var last_word := section.get_slice(" ", section.get_slice_count(" ") - 1)
	var about := Tapes.section(last_word)
	var tint := Color(String(about.get("color", "#ff8fc0")))
	words(NAMES.get(last_word, about.get("name", "")), 0.15, Vector3(0, low + rows * rise + 0.14, 0.067), Color(tint.r * 1.3, tint.g * 1.3, tint.b * 1.3), "bold")
	_marker = part(Blocks.box_mesh(Vector3(COVER.x + 0.012, 0.004, 0.012), "#f0b040 r0.4 g1.6"), Vector3.ZERO)
	_marker.hide()
	_handle = handle("Take a tape", Vector3(wide, rise * rows, 0.06), Vector3(0, low + rise * rows / 2.0 - 0.03, out + 0.04), _take)



func _place(column: int, row: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3((column - (_across - 1) / 2.0) * PITCH, low + row * rise + COVER.y / 2.0, out))


## The number of the space the player points at, or -1.
func _aimed() -> int:
	var at := pointed(out + 0.015)
	if at == Vector2.INF:
		return -1
	var column := roundi(at.x / PITCH + (_across - 1) / 2.0)
	var row := floori((at.y - low + 0.05) / rise)
	if column < 0 or column >= _across or row < 0 or row >= rows:
		return -1
	return row * _across + column


func title_at(place: int) -> String:
	return String(Tapes.all()[_shown[place]].name)


func _process(_delta: float) -> void:
	var player := visitor()
	if player == null or player.target != _handle:
		if _marker.visible:
			_marker.hide()
		return
	var place := _aimed()
	_marker.visible = place >= 0 and _shown[place] >= 0
	if place < 0:
		_handle.prompt = "Take a tape"
	elif _shown[place] < 0:
		_handle.prompt = "Out until Tuesday"
	else:
		_handle.prompt = "Take " + title_at(place)
		_marker.position = _place(place % _across, place / _across).origin - Vector3(0, COVER.y / 2.0 + 0.004, -0.02)


func _take(player: Player) -> void:
	var place := _aimed()
	if place < 0:
		place = randi() % _shown.size()
	if _shown[place] < 0:
		Captions.say(self, "There is only a gap, the shape of a tape.")
		return
	var id: String = Tapes.all()[_shown[place]].id
	sound("mall_v_tape_take", Vector3(0, 1, 0.1), -10.0, randf_range(0.92, 1.08))
	# One in three was brought back the way it ended.
	Hands.of(player).take(Tapes.hold(id, 36.0 if randf() < 0.34 else 0.0))
	fact("tape:" + id)
