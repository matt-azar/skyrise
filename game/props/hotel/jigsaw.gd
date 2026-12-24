class_name HotelJigsaw
extends HotelStory
## The Harrows' jigsaw. Twenty pieces, some already in place and one missing
## from the table altogether. The one across the hall comes apart instead.

const COLUMNS := 5
const ROWS := 4
const PIECE := 0.12
const LOST := 8 # The one with the red window, in her robe.
const START: Array[int] = [0, 1, 2, 5, 15, 19, 14, 11]
const HINT := "[W A S D]  Choose a place      [Q]  Other piece      [Space]  Try it"

@export var backward := false

var placed: Array[bool] = []
var cursor := Vector2i(2, 1)

var _pieces: Array[MeshInstance3D] = []
var _loose: Array[int] = []
var _homes: Array[Vector3] = []
var _station: PropStation
var _frame: Node3D
var _board: Node3D


func _ready() -> void:
	_board = pivot(Vector3(0, 0.765, 0))
	if backward:
		_board.scale.x = -1.0
	var random := RandomNumberGenerator.new()
	random.seed = 24
	for i: int in COLUMNS * ROWS:
		var piece := _make(i)
		_board.add_child(piece)
		piece.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_pieces.append(piece)
		placed.append(backward or START.has(i))
		var ring := random.randf_range(0.0, 1.0)
		var home := Vector3(-0.41 if i % 2 == 0 else 0.41, 0.003, lerpf(-0.24, 0.24, ring))
		if i % 5 == 3:
			home = Vector3(lerpf(-0.3, 0.3, ring), 0.003, 0.33)
		_homes.append(home + Vector3(random.randf_range(-0.03, 0.03), 0.0006 * i, 0))
		piece.set_meta(&"turn", random.randf_range(-0.7, 0.7))
	_frame = pivot(Vector3.ZERO, _board)
	for i: int in 4:
		var long := i < 2
		var way := -1.0 if i % 2 == 0 else 1.0
		box(Vector3(PIECE, 0.002, 0.005) if long else Vector3(0.005, 0.002, PIECE), Vector3(0, 0.008, way * PIECE / 2.0) if long else Vector3(way * PIECE / 2.0, 0.008, 0), "#ffd070 g1.2", _frame)
	_frame.hide()
	_station = station("Take the jigsaw apart" if backward else "Work on the jigsaw", HINT if not backward else HINT.replace("Try it", "Lift it out").replace("[Q]  Other piece      ", ""), Vector3(1.0, 0.14, 0.72), Vector3(0, 0.83, 0), Vector3(0, 1.55, 0.42), Vector3(0, 0.76, 0.03))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if Hands.has(self, "jigsaw_piece") and not backward:
			Hands.of(_station.player).discard()
			shared()["harrow_piece"] = true
			kept["found"] = true
			_gather()
		_frame.show()
		_show_cursor())
	_station.finished.connect(func() -> void: _frame.hide())
	begin_story()
	_gather()
	_lay_out()


static func _make(i: int) -> MeshInstance3D:
	var size := Vector2(PIECE, PIECE)
	var outline := PackedVector2Array()
	var column := i % COLUMNS
	var row := i / COLUMNS
	# Each side has a knob or a hollow that matches its neighbour's.
	var sides: Array[int] = [
		0 if row == ROWS - 1 else _way(column, row, 1), 0 if column == COLUMNS - 1 else _way(column, row, 0),
		0 if row == 0 else -_way(column, row - 1, 1), 0 if column == 0 else -_way(column - 1, row, 0),
	]
	var corners: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	for side: int in 4:
		var from := corners[side]
		var along := corners[(side + 1) % 4] - from
		var out := Vector2(along.y, -along.x)
		outline.append(from * size)
		if sides[side] != 0:
			for step: int in 9:
				var angle := lerpf(-0.85, PI + 0.85, step / 8.0)
				outline.append((from + along * (0.5 - cos(angle) * 0.1) + out * sides[side] * (0.075 + sin(angle) * 0.1)) * size)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t: int in range(0, triangles.size(), 3):
		var three: Array[int] = [triangles[t], triangles[t + 1], triangles[t + 2]]
		var a := outline[three[0]]
		if (outline[three[1]] - a).cross(outline[three[2]] - a) < 0.0: # Wound to face up.
			three.reverse()
		for index: int in three:
			var point := outline[index] # y runs up the picture.
			tool.set_uv(Vector2((column + 0.5 + point.x / PIECE) / COLUMNS, (row + 0.5 - point.y / PIECE) / ROWS))
			tool.add_vertex(Vector3(point.x, 0.004, -point.y))
	var piece := MeshInstance3D.new()
	var paper := HotelStory.picture("jigsaw.jpg", Vector2i.ONE, Vector2i.ZERO, 0.18)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.mesh = tool.commit()
	piece.material_override = paper
	return piece


## 1 if the piece's knob points right (axis 0) or down (axis 1), -1 if it is a hollow.
static func _way(column: int, row: int, axis: int) -> int:
	return 1 if (column * 3 + row * 5 + axis * 2) % 4 < 2 else -1


static func make_piece() -> Held:
	var held := Held.new(&"jigsaw_piece", "Jigsaw piece", Vector3(0.12, 0.006, 0.12))
	held.add_child(_make(LOST))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.0).scaled(Vector3.ONE * 0.7), Vector3(0.13, -0.12, -0.32))
	return held


func _show_kept() -> void:
	var saved: Array = kept.get("placed", [])
	for i: int in mini(saved.size(), placed.size()):
		placed[i] = bool(saved[i])
	_gather()
	_lay_out()


func is_done() -> bool:
	return not placed.has(backward)


func _gather() -> void:
	_loose.clear()
	for i: int in placed.size():
		if not placed[i] and (i != LOST or kept.get("found", false) or backward):
			_loose.append(i)
	_loose.sort_custom(func(a: int, b: int) -> bool: return (a * 7) % 20 < (b * 7) % 20)


func _lay_out() -> void:
	for i: int in _pieces.size():
		var piece := _pieces[i]
		piece.visible = i != LOST or placed[i] or kept.get("found", false) or backward
		piece.position = _slot(i) if placed[i] else _homes[i]
		piece.rotation.y = 0.0 if placed[i] else float(piece.get_meta(&"turn"))


static func _slot(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * PIECE, 0.002, (i / COLUMNS - (ROWS - 1) / 2.0) * PIECE - 0.02)


func _show_cursor() -> void:
	_frame.position = _slot(cursor.y * COLUMNS + cursor.x) + Vector3(0, 0.01, 0)
	if backward or _loose.is_empty():
		return
	_lay_out()
	var piece := _pieces[_loose[0]]
	piece.position = _frame.position + Vector3(0.025, 0.035, 0.03)
	piece.rotation.y = 0.12


func _on_pressed(event: InputEvent) -> void:
	var step := Vector2i.ZERO
	if event.is_action_pressed(&"left"):
		step.x = 1 if backward else -1
	elif event.is_action_pressed(&"right"):
		step.x = -1 if backward else 1
	elif event.is_action_pressed(&"forward"):
		step.y = -1
	elif event.is_action_pressed(&"back"):
		step.y = 1
	elif event.is_action_pressed(&"extra") and _loose.size() > 1:
		_loose.append(_loose.pop_front())
		sound("click", Vector3(0, 0.8, 0), -22.0, 1.6)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_try()
		return
	else:
		return
	cursor = Vector2i(posmod(cursor.x + step.x, COLUMNS), posmod(cursor.y + step.y, ROWS))
	_show_cursor()


func _try() -> void:
	var slot := cursor.y * COLUMNS + cursor.x
	if backward:
		if not placed[slot]:
			return
		placed[slot] = false
		sound("click", Vector3(0, 0.8, 0), -14.0, 0.8)
		create_tween().tween_property(_pieces[slot], "position", _homes[slot], 0.4).set_trans(Tween.TRANS_SINE)
	elif _loose.is_empty():
		Captions.say(self, "One piece short. It is not on the table." if not placed[LOST] else "Finished.")
		return
	elif _loose[0] != slot:
		sound("click", Vector3(0, 0.8, 0), -20.0, 0.6)
		Captions.say(self, "It does not go there.", 1.2)
		return
	else:
		placed[slot] = true
		_loose.pop_front()
		sound("click", Vector3(0, 0.8, 0), -10.0, 1.2)
		_lay_out()
		_show_cursor()
	kept["placed"] = placed.duplicate()
	if is_done():
		kept["done"] = true
		sound("hotel_flourish", Vector3(0, 0.9, 0), -16.0, 0.8)
		Captions.say(self, "All apart. The box is empty and the lid is on." if backward else "Finished. The red window is in this room.", 5.0)
	elif not backward and _loose.is_empty():
		Captions.say(self, "One piece short. It is not on the table.")
