class_name HospitalWardJigsaw
extends Prop
## A jigsaw of this ward, on the table by the south window. Whoever is awake puts in a
## piece. When it is whole, nine of the beds in it are empty.

const COLUMNS := 6
const ROWS := 4
const PIECE := 0.105
const TOP := 0.735
const HINT := "[W A S D]  Choose a place      [Q]  Other piece      [Space]  Try it"
const START: Array[int] = [0, 1, 5, 6, 12, 18, 19, 23, 11, 4]
const LAST := 16 ## The piece with somebody on it. The rest of the pieces come first.

var placed: Array[bool] = []
var cursor := Vector2i(2, 1)

var _pieces: Array[MeshInstance3D] = []
var _loose: Array[int] = []
var _homes: Array[Vector3] = []
var _station: PropStation
var _frame: Node3D
var _board: Node3D

static var _paper: StandardMaterial3D


func _ready() -> void:
	remember()
	_board = pivot(Vector3(0, TOP, 0))
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for i: int in COLUMNS * ROWS:
		var piece := MeshInstance3D.new()
		piece.mesh = _shape(i)
		piece.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		piece.visibility_range_end = 12.0
		_board.add_child(piece)
		_pieces.append(piece)
		placed.append(START.has(i))
		var side := -1.0 if i % 2 == 0 else 1.0
		var home := Vector3(side * dice.randf_range(0.39, 0.47), 0.002 + 0.0006 * (i % 5), lerpf(-0.24, 0.28, float(i) / (COLUMNS * ROWS)) + dice.randf_range(-0.03, 0.03))
		_homes.append(home)
		piece.set_meta(&"turn", dice.randf_range(-0.8, 0.8))
	_frame = pivot(Vector3.ZERO, _board)
	for i: int in 4:
		var long := i < 2
		var way := -1.0 if i % 2 == 0 else 1.0
		box(Vector3(PIECE, 0.002, 0.004) if long else Vector3(0.004, 0.002, PIECE), Vector3(0, 0.008, way * PIECE / 2.0) if long else Vector3(way * PIECE / 2.0, 0.008, 0), "#4f86ff g1.4", _frame)
	_frame.hide()
	_station = station("Work on the jigsaw", HINT, Vector3(1.0, 0.1, 0.62), Vector3(0, TOP + 0.03, 0), Vector3(0, TOP + 0.74, 0.34), Vector3(0, TOP, 0.02))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if is_done():
			_station.say_hint("[Q]  Break it up      [Esc]  Leave it whole")
			Captions.say(self, "This ward, at night. Nine of the beds are empty. In the other, somebody small is waving.")
			return
		_frame.show()
		_show_cursor())
	_station.finished.connect(func() -> void:
		_frame.hide()
		_lay_out())
	_gather()
	_lay_out()


func capture() -> Variant:
	return placed


func restore(state: Variant) -> void:
	var saved: Array = state if state is Array else []
	for i: int in mini(saved.size(), placed.size()):
		placed[i] = bool(saved[i])
	_gather()
	_lay_out()


func is_done() -> bool:
	return not placed.has(false)


func _gather() -> void:
	_loose.clear()
	for i: int in placed.size():
		if not placed[i] and i != LAST:
			_loose.append(i)
	_loose.sort_custom(func(a: int, b: int) -> bool: return (a * 7) % 23 < (b * 7) % 23)
	if not placed[LAST]:
		_loose.append(LAST)


## A cut-out piece with its part of the picture. Each side's knob fits its neighbor's hollow.
func _shape(i: int) -> ArrayMesh:
	var column := i % COLUMNS
	var row := i / COLUMNS
	var sides: Array[int] = [
		0 if row == ROWS - 1 else _way(column, row, 1), 0 if column == COLUMNS - 1 else _way(column, row, 0),
		0 if row == 0 else -_way(column, row - 1, 1), 0 if column == 0 else -_way(column - 1, row, 0),
	]
	var corners: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	var outline := PackedVector2Array()
	for side: int in 4:
		var from := corners[side]
		var along := corners[(side + 1) % 4] - from
		var out := Vector2(along.y, -along.x)
		outline.append(from * PIECE)
		if sides[side] != 0:
			for step: int in 9:
				var angle := lerpf(-0.85, PI + 0.85, step / 8.0)
				outline.append((from + along * (0.5 - cos(angle) * 0.1) + out * sides[side] * (0.075 + sin(angle) * 0.1)) * PIECE)
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load("res://art/textures/hospital_ward/jigsaw.jpg") as Texture2D
		_paper.roughness = 0.9
		_paper.emission_enabled = true # Readable under one lamp.
		_paper.emission_texture = _paper.albedo_texture
		_paper.emission_energy_multiplier = 0.15
		_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paper)
	tool.set_normal(Vector3.UP)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for t: int in range(0, triangles.size(), 3):
		var three: Array[int] = [triangles[t], triangles[t + 1], triangles[t + 2]]
		if (outline[three[1]] - outline[three[0]]).cross(outline[three[2]] - outline[three[0]]) > 0.0: # Wound to face up.
			three.reverse()
		for index: int in three:
			var point := outline[index] # y runs up the picture.
			tool.set_uv(Vector2((column + 0.5 + point.x / PIECE) / COLUMNS, (row + 0.5 - point.y / PIECE) / ROWS))
			tool.add_vertex(Vector3(point.x, 0.003, -point.y))
	return tool.commit()


func _way(column: int, row: int, axis: int) -> int:
	return 1 if (column * 3 + row * 5 + axis * 2) % 4 < 2 else -1


func _slot(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * PIECE, 0.001, (i / COLUMNS - (ROWS - 1) / 2.0) * PIECE)


func _lay_out() -> void:
	for i: int in _pieces.size():
		_pieces[i].position = _slot(i) if placed[i] else _homes[i]
		_pieces[i].rotation.y = 0.0 if placed[i] else float(_pieces[i].get_meta(&"turn"))


func _show_cursor() -> void:
	_frame.position = _slot(cursor.y * COLUMNS + cursor.x) + Vector3(0, 0.006, 0)
	if _loose.is_empty():
		return
	_lay_out()
	_pieces[_loose[0]].position = _frame.position + Vector3(0.02, 0.03, 0.025)
	_pieces[_loose[0]].rotation.y = 0.1


func _on_pressed(event: InputEvent) -> void:
	if is_done():
		if event.is_action_pressed(&"extra"):
			_break_up()
		return
	var step := Vector2i.ZERO
	if event.is_action_pressed(&"left"):
		step.x = -1
	elif event.is_action_pressed(&"right"):
		step.x = 1
	elif event.is_action_pressed(&"forward"):
		step.y = -1
	elif event.is_action_pressed(&"back"):
		step.y = 1
	elif event.is_action_pressed(&"extra"):
		# The last piece waits until the others are in.
		if _loose.size() > 2:
			_loose.insert(_loose.size() - 1, _loose.pop_front())
			sound("penthouse_bedroom_piece_up", Vector3(0, TOP, 0), -14.0)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		attempt()
		return
	else:
		return
	cursor = Vector2i(posmod(cursor.x + step.x, COLUMNS), posmod(cursor.y + step.y, ROWS))
	_show_cursor()


## Tries the piece in hand at the cursor.
func attempt() -> void:
	var slot := cursor.y * COLUMNS + cursor.x
	if _loose.is_empty():
		return
	if _loose[0] != slot:
		sound("penthouse_bedroom_piece_up", Vector3(0, TOP, 0), -16.0, 0.8)
		Captions.say(self, "Not there.", 1.0)
		return
	placed[slot] = true
	_loose.pop_front()
	sound("penthouse_bedroom_piece_fits", Vector3(0, TOP, 0), -8.0)
	_lay_out()
	if not is_done():
		_show_cursor()
		if _loose.size() == 1:
			Captions.say(self, "One left.", 2.0)
		return
	_frame.hide()
	sound("penthouse_bedroom_puzzle_done", Vector3(0, TOP, 0), -10.0)
	_station.say_hint("[Q]  Break it up      [Esc]  Leave it whole")
	Captions.say(self, "Finished. It is this ward, at night. Nine of the beds are empty. In the other, somebody small is waving.", 7.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Finished the ward's jigsaw. All pieces present.")


func _break_up() -> void:
	for i: int in placed.size():
		placed[i] = START.has(i)
	sound("penthouse_bedroom_piece_up", Vector3(0, TOP, 0), -8.0, 0.8)
	_gather()
	_frame.show()
	_station.say_hint(HINT)
	_show_cursor()
