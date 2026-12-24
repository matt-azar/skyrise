class_name ManagerAddingMachine
extends Prop
## Ten keys, a handle and a paper tape.

const KEYS := "7894561230"
const SHOWN := 8 # Lines of tape in sight.
const TAPE := Vector2(0.062, 0.115)
const HOUSE := 144

var entry := 0
var total := 0
var tape: Array[String] = []

var _station: PropStation
var _sheet: ManagerSheet
var _crank: Node3D
var _paper: MeshInstance3D
var _caps: MultiMesh
var _homes: Array[Transform3D] = []
var _press := PackedFloat32Array()


func _ready() -> void:
	remember()
	var cap := pivot(Vector3.ZERO)
	cylinder(0.0125, 0.007, Vector3.ZERO, "#e9dcba r0.3", cap)
	cylinder(0.014, 0.003, Vector3(0, -0.004, 0), "brass", cap)
	var mesh := ManagerParts.merged(cap)
	cap.free()
	for i: int in KEYS.length():
		var at := Vector3((i % 3 - 1) * 0.036 - 0.02, 0.0915 - (i / 3) * 0.0078, 0.03 + (i / 3) * 0.0315)
		if i == 9:
			at.x += 0.036
		_homes.append(Transform3D(Basis(Vector3.RIGHT, 0.244), at))
		var label := words(KEYS[i], 0.015, at + Vector3(0, 0.0038, 0.001), Color(0.1, 0.06, 0.05), "sign")
		label.rotation.x = -PI / 2.0 + 0.244
		label.visibility_range_end = 2.5
	_press.resize(_homes.size())
	_caps = ManagerParts.many(mesh, _homes, self)
	_sheet = ManagerSheet.new(Vector2i(310, 575), _paint)
	add_child(_sheet)
	var paint := _sheet.material(0.9, 0.12)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = TAPE
	quad.center_offset = Vector3(0, TAPE.y / 2.0, 0)
	quad.material = paint
	_paper = part(quad, Vector3(0, 0.142, -0.066))
	_paper.rotation.x = deg_to_rad(-14)
	_crank = pivot(Vector3(0.124, 0.081, -0.05))
	rounded(Vector3(0.008, 0.13, 0.014), 0.003, Vector3(0.004, 0.055, 0), "brass", _crank)
	cylinder(0.011, 0.05, Vector3(0.03, 0.115, 0), "walnut", _crank).rotation.z = PI / 2.0
	ManagerParts.merge(_crank)
	var maker := words("ABEL & SUM", 0.011, Vector3(0, 0.1437, -0.0505), Color(0.13, 0.07, 0.03), "deco")
	maker.rotation.x = -PI / 2.0
	maker.visibility_range_end = 3.0
	_station = station("Add something up", "[0] to [9]  Keys      [Enter]  Add      [-]  Take away      [T]  Total", Vector3(0.27, 0.22, 0.32), Vector3(0, 0.1, 0),
			Vector3(0, 0.47, 0.24), Vector3(0, 0.115, 0.0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	Blocks.light_from_probes(self)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_KP_ADD, KEY_EQUAL, KEY_E:
			pull(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			pull(-1)
		KEY_T:
			print_total()
		KEY_BACKSPACE:
			entry = 0
			sound("switch", Vector3(0, 0.1, 0), -14.0, 1.3)
			_sheet.redraw()
		_:
			if key.unicode >= 48 and key.unicode <= 57:
				digit(key.unicode - 48)


func digit(value: int) -> void:
	if entry >= 1000000:
		return
	entry = entry * 10 + value
	_press[KEYS.find(str(value))] = 1.0
	sound("click", Vector3(0, 0.1, 0.05), -6.0, 0.8 + value * 0.02)
	_sheet.redraw()


func pull(sign_: int) -> void:
	total += entry * sign_
	_write("%d %s" % [entry, "+" if sign_ > 0 else "-"])
	entry = 0


func print_total() -> void:
	_write("%d *" % total)
	if total == HOUSE:
		_write("FULL HOUSE")
		sound("order_bell", Vector3(0, 0.1, 0), -12.0, 1.3)
	total = 0
	entry = 0


func _write(line: String) -> void:
	tape.append(line)
	if tape.size() > SHOWN:
		tape.remove_at(0)
	sound("foley_ratchet", _crank.position, -16.0, 1.7)
	sound("tile", _paper.position, -10.0, 0.9)
	var turn := create_tween()
	turn.tween_property(_crank, "rotation:x", 1.1, 0.12).set_trans(Tween.TRANS_QUAD)
	turn.tween_property(_crank, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_paper.position.y = 0.128
	create_tween().tween_property(_paper, "position:y", 0.142, 0.14)
	_sheet.redraw()


func _process(delta: float) -> void:
	for i: int in _press.size():
		if _press[i] > 0.0:
			_press[i] = maxf(_press[i] - delta * 7.0, 0.0)
			_caps.set_instance_transform(i, _homes[i].translated(Vector3(0, -0.006 * _press[i], 0)))


func _paint(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.93, 0.89, 0.79))
	for x: float in [6.0, 304.0]:
		on.draw_line(Vector2(x, 0), Vector2(x, 575), Color(0.6, 0.2, 0.2, 0.3), 3.0)
	for i: int in tape.size():
		var y := 500.0 - (tape.size() - 1 - i) * 58.0
		var special := tape[i].ends_with("*") or tape[i].ends_with("HOUSE")
		ManagerSheet.text(on, tape[i], Vector2(14, y), "typed", 44, Color(0.6, 0.1, 0.1) if special else Color(0.14, 0.12, 0.2), HORIZONTAL_ALIGNMENT_RIGHT, 280)
	if entry > 0:
		ManagerSheet.text(on, str(entry), Vector2(14, 558), "typed", 44, Color(0.14, 0.12, 0.2, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, 246)


func capture() -> Dictionary:
	return {"total": total, "tape": tape.duplicate()}


func restore(state: Dictionary) -> void:
	total = int(state.get("total", 0))
	tape.assign(state.get("tape", []))
	_sheet.redraw()
