class_name HotelTypewriter
extends HotelWriting
## A typewriter that types. The carriage steps along, the bell warns near the
## end of a line and Enter throws the carriage back. The typist sits at +Z.

const ROWS: Array[String] = ["1234567890-", "qwertyuiop", "asdfghjkl;", "zxcvbnm,.?"]
const STRIKE := Vector3(0, 0.175, -0.028)
const BELL_AT := 34

var _carriage: Node3D
var _paper: MeshInstance3D
var _sheet_handle: Interactable
var _keys: MultiMeshInstance3D
var _homes: Array[Transform3D] = []
var _letters := ""
var _space: MeshInstance3D
var _bar: Node3D
var _slide: Tween


func _ready() -> void:
	remember()
	_carriage = pivot(Vector3.ZERO)
	var platen := cylinder(0.019, 0.31, STRIKE + Vector3(0, 0.002, -0.021), "#15161a r0.7", _carriage)
	platen.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var knob := cylinder(0.021, 0.022, STRIKE + Vector3(side * 0.172, 0.002, -0.021), "hotel_gold", _carriage)
		knob.rotation.z = PI / 2.0
	rounded(Vector3(0.34, 0.012, 0.05), 0.004, STRIKE + Vector3(0, -0.026, -0.035), "chrome", _carriage)
	tube([STRIKE + Vector3(-0.165, 0.0, 0.0), STRIKE + Vector3(-0.19, 0.012, 0.03), STRIKE + Vector3(-0.215, 0.02, 0.075)], 0.004, "chrome", _carriage)
	tube([STRIKE + Vector3(-0.15, 0.03, -0.012), STRIKE + Vector3(0.15, 0.03, -0.012)], 0.0025, "chrome", _carriage)
	_paper = part(QuadMesh.new(), Vector3.ZERO, _carriage)
	_bar = pivot(Vector3(0, 0.12, 0.035))
	box(Vector3(0.004, 0.075, 0.003), Vector3(0, 0.037, 0), "chrome", _bar)
	_bar.rotation.x = 1.35
	_make_keys()
	_station = station("Type", "[Enter]  New line      [Tab]  Take the paper out", Vector3(0.36, 0.2, 0.36), Vector3(0, 0.1, 0.02), Vector3(0, 0.46, 0.33), Vector3(0, 0.2, -0.05))
	_station.field_of_view = 64.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if not has_paper:
			load_paper())
	_station.finished.connect(func() -> void:
		_slide_to(0.0, 0.3))
	_sheet_handle = handle("Take the paper out", Vector3(0.21, 0.14, 0.05), STRIKE + Vector3(0, 0.12, -0.06), take_sheet)
	_change_sheet()


func load_paper() -> void:
	has_paper = true
	lines = PackedStringArray([""])
	sound("hotel_lib_ratchet", STRIKE, -8.0)
	_change_sheet()


func _change_sheet() -> void:
	_make_view()
	(_paper.mesh as QuadMesh).material = HotelSheet.ink_on(_view)
	_paper.visible = has_paper
	_sheet_handle.enabled = has_paper
	_sheet_handle.collision_layer = Interactable.LAYER if has_paper else 0
	_feed()


## The paper comes up line by line. What is still round the roller is not drawn.
func _feed() -> void:
	var how := HotelSheet.KINDS[kind]
	var shape: Vector2 = how.size
	var top: float = how.top
	var shown := top + (1.0 - top - 0.04) * maxi(lines.size(), 1) / float(how.rows)
	var quad := _paper.mesh as QuadMesh
	quad.size = Vector2(shape.x, shape.y * shown)
	(quad.material as StandardMaterial3D).uv1_scale = Vector3(1, shown, 1)
	_paper.transform = Transform3D(Basis(Vector3.RIGHT, -0.24), STRIKE + Vector3(0, 0, -0.001)) * Transform3D(Basis.IDENTITY, Vector3(0, quad.size.y / 2.0 - 0.004, 0))


func _struck(letter: String, fitted: bool) -> void:
	if not fitted:
		sound("hotel_lib_piece", STRIKE, -14.0, 1.6)
		return
	var column := lines[-1].length()
	if letter == "\n":
		sound("hotel_lib_return", STRIKE, -6.0)
		_feed()
		_slide_to(_offset(0), 0.35)
		return
	if column <= 1 and letter != "\b": # The line was full and a new one began.
		_feed()
	sound("hotel_lib_key_%d" % (randi() % 3), STRIKE, -7.0, randf_range(0.95, 1.05))
	_slide_to(_offset(column), 0.05)
	if column == BELL_AT:
		sound("hotel_lib_bell", STRIKE, -9.0)
	_press(_letters.find(letter.to_lower()) if letter != " " else _letters.length())
	if letter not in [" ", "\b"]:
		var tween := _bar.create_tween()
		tween.tween_property(_bar, "rotation:x", -0.55, 0.035)
		tween.tween_property(_bar, "rotation:x", 1.35, 0.06)


func _offset(column: int) -> float:
	return (HotelSheet.columns_of(kind) / 2.0 - column) * 0.21 * 0.825 / HotelSheet.columns_of(kind)


func _slide_to(x: float, seconds: float) -> void:
	if not is_inside_tree():
		return
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_carriage, "position:x", x, seconds).set_trans(Tween.TRANS_SINE)


func _press(index: int) -> void:
	if index < 0:
		return
	if index == _letters.length():
		var tween := _space.create_tween()
		tween.tween_property(_space, "position:y", 0.034, 0.03)
		tween.tween_property(_space, "position:y", 0.041, 0.06)
		return
	var keys := _keys.multimesh
	keys.set_instance_transform(index, _homes[index].translated(Vector3(0, -0.009, 0)))
	await get_tree().create_timer(0.09).timeout
	keys.set_instance_transform(index, _homes[index])


func _make_keys() -> void:
	_keys = MultiMeshInstance3D.new()
	_keys.multimesh = MultiMesh.new()
	_keys.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var outline := PackedVector2Array([Vector2(0.0025, -0.03), Vector2(0.0025, 0), Vector2(0.0085, 0), Vector2(0.0085, 0.004), Vector2(0.007, 0.005), Vector2(0.0, 0.0042)])
	_keys.multimesh.mesh = Shapes.lathe(outline, Blocks.material("#1a1b20 r0.25"), 12)
	for row: int in ROWS.size():
		for i: int in ROWS[row].length():
			var at := Vector3((i - 4.7 + row * 0.28) * 0.0232, 0.108 - row * 0.0165, 0.075 + row * 0.026)
			_homes.append(Transform3D(Basis.IDENTITY, at))
			_letters += ROWS[row][i]
			var label := words(ROWS[row][i].to_upper(), 0.0095, at + Vector3(0, 0.0056, 0), Color("f0e4c0"), "sign")
			label.rotation.x = -PI / 2.0
			label.visibility_range_end = 1.6
	_keys.multimesh.instance_count = _homes.size()
	for i: int in _homes.size():
		_keys.multimesh.set_instance_transform(i, _homes[i])
	add_child(_keys)
	_space = rounded(Vector3(0.17, 0.008, 0.014), 0.003, Vector3(0, 0.041, 0.182), "#1a1b20 r0.25")
