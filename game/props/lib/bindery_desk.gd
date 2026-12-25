class_name LibBinderyDesk
extends Prop
## Wren's desk and typewriter, where the player's book is written. Using it opens the
## sheet of paper before the eyes, LibBinderyEditor. The sheet in the machine shows
## how the draft begins.

const AT := Vector3(-0.12, 0.768, 0.06)
const ROWS: Array[String] = ["1234567890-", "QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,.?"]

var editor: LibBinderyEditor

var _station: PropStation
var _carriage: Node3D
var _lines: Label3D
var _keys: MultiMesh
var _homes: Array[Transform3D] = []


func _ready() -> void:
	_build()
	_station = station("Write a book", "", Vector3(0.62, 0.36, 0.5), AT + Vector3(0, 0.14, 0), AT + Vector3(0, 0.44, 0.42), AT + Vector3(0, 0.16, -0.04))
	_station.wants_mouse = true
	_station.event_name = &"item_read"
	_station.began.connect(_open)
	_station.finished.connect(_close)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bindery":
				_show())
	_show()


func _build() -> void:
	var enamel := "#1d2430 r0.3"
	var gilt := "#b08c46 r0.6"
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.34, 0.05, 0.34), 0.014, enamel), Vector3(0, 0.03, 0)], [Ironwork.box(Vector3(0.34, 0.07, 0.15), 0.014, enamel), Vector3(0, 0.085, -0.09)],
		[Ironwork.box(Vector3(0.3, 0.01, 0.14), 0.004, enamel), Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.066, 0.085))], [Ironwork.box(Vector3(0.2, 0.003, 0.02), 0.0, gilt), Vector3(0, 0.121, -0.03)],
		[Ironwork.box(Vector3(0.12, 0.004, 0.05), 0.001, "#8f9498 r0.32 m0.85"), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.125, -0.06))],
		[Ironwork.box(Vector3(0.14, 0.006, 0.014), 0.002, "#e9e0c8 r0.4"), Vector3(0, 0.072, 0.162)],
	] as Array[Array]), AT)
	_carriage = pivot(AT + Vector3(0, 0.145, -0.1))
	var roller := Ironwork.rod(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), 0.02, "#141416 r0.7", 16)
	part(Ironwork.join([
		[roller, Vector3.ZERO], [Ironwork.rod(Vector3(-0.185, 0, 0), Vector3(-0.162, 0, 0), 0.017, "lib_brass_loose", 14), Vector3.ZERO], [Ironwork.rod(Vector3(0.162, 0, 0), Vector3(0.185, 0, 0), 0.017, "lib_brass_loose", 14), Vector3.ZERO],
		[Ironwork.box(Vector3(0.33, 0.012, 0.05), 0.003, "#8f9498 r0.32 m0.85"), Vector3(0, -0.024, -0.01)], [Ironwork.rod(Vector3(-0.17, 0.005, 0.01), Vector3(-0.2, 0.03, 0.07), 0.004, "#8f9498 r0.32 m0.85"), Vector3.ZERO],
	] as Array[Array]), Vector3.ZERO, _carriage)
	var sheet := part(Ironwork.box(Vector3(0.21, 0.2, 0.0008), 0.0, "#e4d9bd r0.95"), Vector3(0, 0.106, -0.018), _carriage)
	sheet.rotation.x = -0.16
	_lines = words("", 0.0085, Vector3(-0.09, 0.09, 0.0008), Color("2a2620"), "typed", sheet)
	_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lines.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.width = 0.18 / _lines.pixel_size
	_lines.visibility_range_end = 5.0
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.002, -0.02), Vector2(0.002, 0), Vector2(0.0085, 0), Vector2(0.0085, 0.004), Vector2(0.0072, 0.005), Vector2(0, 0.004)]), Blocks.material("#e9e0c8 r0.3"), 12)
	for row: int in ROWS.size():
		for i: int in ROWS[row].length():
			_homes.append(Transform3D(Basis.IDENTITY, AT + Vector3((i - 4.6 + row * 0.28) * 0.0232, 0.104 - row * 0.0125, 0.034 + row * 0.027)))
	_keys.instance_count = _homes.size()
	for i: int in _homes.size():
		_keys.set_instance_transform(i, _homes[i])
	var keys := MultiMeshInstance3D.new()
	keys.multimesh = _keys
	add_child(keys)


func _show() -> void:
	var job := LibBinderyJob.book(self)
	var begun := String(job.title) + "\n\n" + String(job.text)
	_lines.text = "\n".join(begun.strip_edges().left(420).split("\n").slice(0, 14))


func _open() -> void:
	editor = LibBinderyEditor.new(self)
	add_child(editor)
	editor.typed.connect(_on_typed)
	editor.closed.connect(func() -> void: _station.leave())


func _close() -> void:
	if editor != null:
		editor.put_away()
		editor = null
	_show()


func _on_typed() -> void:
	sound("hotel_lib_key_%d" % (randi() % 3), AT, -13.0, randf_range(0.95, 1.05))
	var i := randi() % _homes.size()
	_keys.set_instance_transform(i, _homes[i].translated(Vector3(0, -0.006, 0)))
	create_tween().tween_callback(_keys.set_instance_transform.bind(i, _homes[i])).set_delay(0.09)
	_carriage.position.x = AT.x + (0.5 - fposmod(float(String(LibBinderyJob.book(self).text).length()) / 60.0, 1.0)) * 0.1
