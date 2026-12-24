extends Prop
## A teller's adding machine. Type a sum, pull the crank, and the tape adds it up.

const LINES := 7

var total := 0
var entry := 0
var tape: Array[String] = []

var _station: PropStation
var _crank: Node3D
var _paper: Label3D
var _window: Label3D
var _keys: Array[Node3D] = []


func _ready() -> void:
	remember()
	prism_body()
	_window = words("0", 0.026, Vector3(0.12, 0.135, 0.145), Color("f0e6c8"), "typed")
	_window.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_window.offset = Vector2(-90, 0)
	_window.rotation.x = -0.6
	for i: int in 10:
		var column := (i - 1) % 3 if i > 0 else 1
		@warning_ignore("integer_division")
		var row := (i - 1) / 3 if i > 0 else 3
		var key := pivot(Vector3(-0.06 + column * 0.045, 0.118 - row * 0.022, 0.125 - 0.06 + row * 0.036 + 0.05))
		cylinder(0.015, 0.014, Vector3.ZERO, "#efe7d2 r0.4", key)
		var label := words(str(i), 0.017, Vector3(0, 0.008, 0), Color("2a2622"), "sign", key)
		label.rotation.x = -PI / 2.0
		_keys.append(key)
	_paper = words("", 0.014, Vector3(-0.05, 0.24, -0.045), Color("2a2622"), "typed")
	_paper.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_paper.rotation.x = -0.25
	_paper.offset = Vector2(0, 56)
	_crank = pivot(Vector3(0.155, 0.1, 0.0))
	tube([Vector3.ZERO, Vector3(0.03, 0, 0), Vector3(0.03, 0.14, 0.02)], 0.007, "steel", _crank)
	ball(0.017, Vector3(0.03, 0.15, 0.02), "#16171a r0.3", _crank)
	_station = station("Use the adding machine", "[0]-[9]  Type      [Space]  Pull the crank      [Esc]  Step back", Vector3(0.36, 0.34, 0.36), Vector3(0, 0.16, 0.02), Vector3(0, 0.52, 0.42), Vector3(-0.01, 0.15, 0.0))
	_station.pressed.connect(_on_pressed)
	_print()
	Blocks.light_from_probes(self)


func prism_body() -> void:
	rounded(Vector3(0.3, 0.08, 0.34), 0.015, Vector3(0, 0.05, 0), "#1f2422 r0.35 m0.3")
	var lid := rounded(Vector3(0.28, 0.1, 0.2), 0.02, Vector3(0, 0.11, -0.05), "#1f2422 r0.35 m0.3")
	lid.rotation.x = 0.25
	var slope := rounded(Vector3(0.27, 0.05, 0.2), 0.01, Vector3(0, 0.082, 0.085), "#2c3431 r0.4 m0.2")
	slope.rotation.x = 0.52
	cylinder(0.025, 0.24, Vector3(0, 0.19, -0.1), "#efe7d2 r0.7").rotation.z = PI / 2.0
	var sheet := box(Vector3(0.11, 0.15, 0.001), Vector3(-0.05, 0.245, -0.05), "#efe7d2 r0.7")
	sheet.rotation.x = -0.25
	box(Vector3(0.29, 0.006, 0.02), Vector3(0, 0.175, -0.045), "hotel_brass")
	BarMesh.merge(self)


func capture() -> Variant:
	return {"total": total, "tape": tape}


func restore(state: Variant) -> void:
	total = int((state as Dictionary).get("total", 0))
	tape.assign((state as Dictionary).get("tape", []))
	_print()


func type(digit: int) -> void:
	if entry < 10000000:
		entry = entry * 10 + digit
	sound("vault_adding_key", Vector3(0, 0.1, 0.1), -8.0, randf_range(0.96, 1.06))
	var key := _keys[digit]
	var up := key.position
	var tween := create_tween()
	tween.tween_property(key, "position:y", up.y - 0.007, 0.04)
	tween.tween_property(key, "position:y", 0.118 - (((digit - 1) / 3) if digit > 0 else 3) * 0.022, 0.06)
	_print()


func pull() -> void:
	total += entry
	if entry == 0 and total != 0:
		tape.append("%s *" % money(total))
		total = 0
	else:
		tape.append("%s  " % money(entry))
	entry = 0
	while tape.size() > LINES:
		tape.pop_front()
	sound("vault_adding_pull", Vector3(0.1, 0.1, 0), -5.0)
	var tween := create_tween()
	tween.tween_property(_crank, "rotation:x", 1.1, 0.28).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_crank, "rotation:x", 0.0, 0.3)
	_print()


static func money(cents: int) -> String:
	@warning_ignore("integer_division")
	return "%d.%02d" % [cents / 100, cents % 100]


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			type(code - KEY_0)
			return
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			type(code - KEY_KP_0)
			return
	if event.is_action_pressed(&"fire"):
		pull()


func _print() -> void:
	_window.text = money(entry) if entry > 0 else money(total)
	_paper.text = "\n".join(tape)
