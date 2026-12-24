class_name LullOfficeAdder
extends Prop
## Gus's adding machine. It adds and it prints, and its totals come out one too high.

const KEYS := "7894561230"
const LINES := 7

var entry := 0
var total := 0
var tape: Array[String] = []

var _station: PropStation
var _crank: Node3D
var _paper: Node3D
var _printed: Label3D
var _dial: Label3D
var _caps: Array[Node3D] = []
var _taken := false


func _ready() -> void:
	remember()
	var top := pivot(Vector3(0, 0.1, 0.06))
	top.rotation.x = deg_to_rad(14)
	for i: int in KEYS.length():
		var at := Vector3((i % 3 - 1) * 0.04 - 0.02, 0.008, -0.045 + (i / 3) * 0.031)
		if i == 9:
			at.x += 0.04
		var cap := pivot(at, top)
		cylinder(0.0125, 0.007, Vector3.ZERO, "#ece2c6 r0.3", cap)
		cylinder(0.005, 0.014, Vector3(0, -0.009, 0), "#c9c8c4 r0.25 m1", cap)
		var digit_ := words(KEYS[i], 0.015, Vector3(0, 0.0042, 0), Color("17191c"), "sign", cap)
		digit_.rotation.x = -PI / 2.0
		digit_.visibility_range_end = 3.0
		_caps.append(cap)
	for bar: Array in [["+", 0.0, "#28443c r0.4"], ["TOTAL", 0.045, "#8a2a24 r0.4"]]:
		rounded(Vector3(0.036, 0.009, 0.034), 0.004, Vector3(0.075, 0.007, -0.03 + float(bar[1])), bar[2], top)
		var mark := words(bar[0], 0.0085 if bar[0] == "TOTAL" else 0.018, Vector3(0.075, 0.0125, -0.03 + float(bar[1])), Color("ece2c6"), "sign", top)
		mark.rotation.x = -PI / 2.0
		mark.visibility_range_end = 3.0
	var maker := words("PELL & SUM", 0.011, Vector3(0, 0.137, -0.013), Color("2a1c10"), "deco")
	maker.visibility_range_end = 4.0
	box(Vector3(0.12, 0.022, 0.002), Vector3(0, 0.112, -0.0125), "#0c1410 r0.15")
	_dial = words("0", 0.018, Vector3(0.054, 0.112, -0.011), Color("e8e0c0"), "typed")
	_dial.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_paper = pivot(Vector3(0, 0.205, -0.098))
	_paper.rotation.x = deg_to_rad(-16)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.08, 0.15)
	sheet.center_offset = Vector3(0, 0.055, 0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ece4cc")
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	sheet.material = paint
	part(sheet, Vector3.ZERO, _paper)
	_printed = words("", 0.013, Vector3(0.034, 0.004, 0.0012), Color("23283a"), "typed", _paper)
	_printed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_printed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_printed.line_spacing = 4.0
	_crank = pivot(Vector3(0.122, 0.1, -0.06))
	rounded(Vector3(0.008, 0.11, 0.013), 0.003, Vector3(0.004, 0.05, 0), "#c9c8c4 r0.25 m1", _crank)
	ball(0.014, Vector3(0.012, 0.108, 0), "#17191c r0.2", _crank)
	_station = station("Add something up", "[0] to [9]  Keys      [Enter]  Add      [-]  Take away      [T]  Total      [Tab]  Tear off the tape", Vector3(0.26, 0.24, 0.32), Vector3(0, 0.11, 0),
			Vector3(0, 0.5, 0.26), Vector3(0, 0.14, -0.03))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_KP_ADD, KEY_EQUAL:
			pull(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			pull(-1)
		KEY_T:
			print_total()
		KEY_BACKSPACE:
			entry = 0
			_show()
		KEY_TAB:
			tear()
		_:
			if key.unicode >= 48 and key.unicode <= 57:
				digit(key.unicode - 48)


func digit(value: int) -> void:
	if entry >= 1000000:
		return
	entry = entry * 10 + value
	var cap := _caps[KEYS.find(str(value))]
	var press := create_tween()
	press.tween_property(cap, ^"position:y", 0.002, 0.04)
	press.tween_property(cap, ^"position:y", 0.008, 0.08)
	sound("jazz_office_key", Vector3(0, 0.1, 0.05), -8.0, 0.95 + value * 0.012)
	_show()


func pull(sign_: int) -> void:
	total += entry * sign_
	_print("%s %s" % [_with_commas(entry), "+" if sign_ > 0 else "-"])
	entry = 0
	_show()


## Adds up. Whoever built it, or whoever stands beside it, counts as well.
func print_total() -> void:
	_print("%s *" % _with_commas(total + 1))
	if not _taken:
		_taken = true
		Captions.say(self, "(One more than it should be. A pencil note on the side: \"It's not the machine. -G.\")", 5.0)
	total = 0
	entry = 0
	_show()


func tear() -> void:
	if tape.is_empty():
		return
	tape.clear()
	sound("page", _paper.position, -8.0, 1.3)
	_show()


func _print(line: String) -> void:
	tape.append(line)
	while tape.size() > LINES:
		tape.remove_at(0)
	sound("jazz_office_total", _crank.position, -6.0, 1.0)
	var turn := create_tween()
	turn.tween_property(_crank, ^"rotation:x", 1.1, 0.12).set_trans(Tween.TRANS_QUAD)
	turn.tween_property(_crank, ^"rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show() -> void:
	_printed.text = "\n".join(tape)
	_dial.text = _with_commas(entry)
	_dial.position.x = 0.054
	_paper.scale.y = 0.55 + 0.45 * tape.size() / LINES


static func _with_commas(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return ("-" if value < 0 else "") + out


func capture() -> Variant:
	return {"total": total, "tape": tape.duplicate(), "told": _taken}


func restore(state: Variant) -> void:
	total = int(state.get("total", 0))
	tape.assign(state.get("tape", []) as Array)
	_taken = bool(state.get("told", false))
	_show()
