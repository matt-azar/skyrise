class_name CathedralSchoolBoard
extends Prop
## Dr. Hale's blackboard with a stave ruled across it. Notes are put on with the
## mouse or the arrow keys, and the choir sings what is there, or the bells play it.

const WIDE := 3.0
const LOW := 0.98
const HIGH := 1.32
const FACE := 0.0965
const COLUMNS := 16
const STEPS := 13 ## From middle C up to the A above the stave.
const FIRST := -1.02
const ACROSS := 0.156
const BASE := 1.23
const UP := 0.055
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11]
const BEAT := 0.46
const CHALK := "#e9e7dc r0.95 g0.12"
const HINT := "[Click] or [E]  Write or rub out a note      [Space]  Sing it      [V]  Voices or bells      [X]  Wipe the board"
## An exercise of Dr. Hale's, a step for each column, or -1.
const EXERCISE: Array[int] = [4, 5, 6, 7, 8, 6, 4, -1, 7, 6, 5, 4, 3, 5, 4, -1]
const BELLS: Dictionary = {62: "cathedral_school_bell_62", 67: "cathedral_school_bell_67", 71: "cathedral_school_bell_71", 74: "cathedral_school_bell_74"}

var notes: Dictionary[Vector2i, bool] = {}
var with_bells := false
var singing := false

var _station: PropStation
var _voices: CathedralSchoolNotes
var _face: Node3D
var _heads: MultiMesh
var _ghost: MeshInstance3D
var _pointer: MeshInstance3D
var _cursor := Vector2i(0, 4)
var _at := 0
var _wait := 0.0


func _ready() -> void:
	remember()
	_face = pivot(Vector3(0, 0, FACE))
	_face.rotation.x = PI / 2.0 # Its Y points out of the board, for the mouse.
	var lines: Array[Array] = []
	for step: int in [2, 4, 6, 8, 10]:
		lines.append([Blocks.box_mesh(Vector3(WIDE - 0.24, 0.006, 0.001), CHALK), Vector3(0, BASE + step * UP, FACE - 0.0025)])
	for x: float in [-WIDE / 2.0 + 0.12, WIDE / 2.0 - 0.12]:
		lines.append([Blocks.box_mesh(Vector3(0.006, UP * 8.0, 0.001), CHALK), Vector3(x, BASE + UP * 6.0, FACE - 0.0025)])
	var clef := PackedVector3Array()
	for point: Vector2 in CathedralSchoolKit.smooth(PackedVector2Array([Vector2(0.02, 0.2), Vector2(-0.05, 0.13), Vector2(0.03, 0.09), Vector2(0.07, 0.16), Vector2(-0.01, 0.245), Vector2(-0.1, 0.17),
			Vector2(-0.07, 0.29), Vector2(0.05, 0.43), Vector2(0.035, 0.55), Vector2(-0.02, 0.48), Vector2(0.03, 0.2), Vector2(0.045, 0.0), Vector2(-0.01, -0.04), Vector2(-0.05, 0.0)]), 0.02):
		clef.append(Vector3(-1.23 + point.x, BASE + UP * 1.2 + point.y, FACE - 0.001))
	lines.append([Shapes.tube(clef, 0.0045, Blocks.material(CHALK), 4), Vector3.ZERO])
	part(Ironwork.join(lines), Vector3.ZERO)
	var said: Dictionary = CathedralSchoolKit.words().board
	words(said.title, 0.1, Vector3(-0.1, LOW + HIGH - 0.12, FACE), Color("e9e7dc"), "hand")
	words(said.below, 0.075, Vector3(0.1, LOW + 0.1, FACE), Color("cfd6cf"), "hand")
	_heads = MultiMesh.new()
	_heads.transform_format = MultiMesh.TRANSFORM_3D
	_heads.mesh = Ironwork.join([
		[Shapes.sphere(Vector3(0.082, 0.056, 0.004), Blocks.material(CHALK), 12), Transform3D(Basis(Vector3.BACK, 0.35), Vector3.ZERO)],
		[Blocks.box_mesh(Vector3(0.007, 0.25, 0.002), CHALK), Vector3(0.036, 0.13, 0)],
	])
	_heads.instance_count = COLUMNS * STEPS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _heads
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_ghost = part(Shapes.sphere(Vector3(0.09, 0.062, 0.004), Blocks.material("#8fb0ff g0.8"), 12), Vector3.ZERO)
	_ghost.visible = false
	_pointer = box(Vector3(0.05, 0.02, 0.004), Vector3.ZERO, "#8fb0ff g1.2")
	_pointer.visible = false
	_voices = CathedralSchoolNotes.new()
	_voices.position = Vector3(0, 1.6, 0.6)
	add_child(_voices)
	_station = station("Write on the board", HINT, Vector3(WIDE, HIGH, 0.06), Vector3(0, LOW + HIGH / 2.0, 0.08), Vector3(0, 1.64, 2.35), Vector3(0, 1.62, 0))
	_station.wants_mouse = true
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void: _ghost.visible = true)
	_station.finished.connect(func() -> void: _ghost.visible = false)
	_station.pressed.connect(_on_pressed)
	for i: int in EXERCISE.size():
		if EXERCISE[i] >= 0:
			notes[Vector2i(i, EXERCISE[i])] = true
	_show()
	set_process(false)


static func pitch(step: int) -> int:
	return 60 + 12 * (step / 7) + SCALE[step % 7]


static func place(cell: Vector2i) -> Vector3:
	return Vector3(FIRST + cell.x * ACROSS, BASE + cell.y * UP, FACE)


func write(cell: Vector2i) -> void:
	if notes.has(cell):
		notes.erase(cell)
		sound("cathedral_school_wipe", place(cell), -14.0, 1.5)
	else:
		notes[cell] = true
		sound("cathedral_school_chalk", place(cell), -8.0, randf_range(0.9, 1.1))
		if not singing:
			_note(pitch(cell.y), 0.7)
	_show()


func wipe() -> void:
	notes.clear()
	sound("cathedral_school_wipe", Vector3(0, 1.6, 0.1), -4.0)
	_show()


func sing() -> void:
	singing = not singing
	_at = 0
	_wait = 0.0
	_pointer.visible = singing
	set_process(singing)
	if singing and notes.is_empty():
		Captions.say(self, "The choir breathes in, looks at the board, and breathes out again.")


func _note(note: int, seconds: float) -> void:
	if with_bells:
		_voices.play(BELLS, note, 2.4, -4.0)
	else:
		_voices.sing(note, seconds, -3.0)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += BEAT
	if _at >= COLUMNS:
		sing()
		return
	_pointer.position = Vector3(FIRST + _at * ACROSS, BASE - 0.1, FACE)
	for step: int in STEPS:
		if notes.has(Vector2i(_at, step)):
			var held := 1 # Sung on over the empty places that follow.
			while _at + held < COLUMNS and not range(STEPS).any(func(other: int) -> bool: return notes.has(Vector2i(_at + held, other))):
				held += 1
			_note(pitch(step), BEAT * minf(held, 3.0) * 0.95)
	_at += 1


func _on_pressed(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse != null:
		var at := CathedralSchoolKit.pointed(_face, mouse.position)
		if at == Vector3.INF:
			return
		var spot := _face.transform * at
		_move(Vector2i(roundi((spot.x - FIRST) / ACROSS), roundi((spot.y - BASE) / UP)))
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and absf(spot.x) < WIDE / 2.0 and absf(spot.y - LOW - HIGH / 2.0) < HIGH / 2.0:
			write(_cursor)
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_SPACE:
				sing()
				return
			KEY_V:
				with_bells = not with_bells
				Captions.say(self, "Bells." if with_bells else "Voices.", 1.5)
				return
			KEY_X:
				wipe()
				return
	for way: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"forward", Vector2i.DOWN], [&"back", Vector2i.UP]]:
		if event.is_action_pressed(way[0]):
			_move(_cursor + (way[1] as Vector2i))
	if event.is_action_pressed(&"interact") and _station.in_use():
		write(_cursor)


func _move(to: Vector2i) -> void:
	_cursor = to.clamp(Vector2i.ZERO, Vector2i(COLUMNS - 1, STEPS - 1))
	_ghost.position = place(_cursor) + Vector3(0, 0, 0.002)


func _show() -> void:
	_heads.visible_instance_count = notes.size()
	var i := 0
	for cell: Vector2i in notes:
		var turned := Basis(Vector3.BACK, PI) if cell.y > 6 else Basis.IDENTITY # High notes hang their stems.
		_heads.set_instance_transform(i, Transform3D(turned, place(cell)))
		i += 1


func capture() -> Dictionary:
	return {"notes": notes.keys().map(func(cell: Vector2i) -> int: return cell.x * STEPS + cell.y), "bells": with_bells}


func restore(state: Dictionary) -> void:
	notes.clear()
	for number: Variant in state.get("notes", []):
		notes[Vector2i(int(number) / STEPS, int(number) % STEPS)] = true
	with_bells = bool(state.get("bells", false))
	_show()
