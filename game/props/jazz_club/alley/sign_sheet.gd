class_name LullAlleySheet
extends Prop
## The doorman's sheet. Everybody signs in. Nobody has signed out.

const ROWS: Array[Array] = [["Marsh, T.", "9:40", "late"], ["Odom, P.", "7:55", "early"], ["Ellery", "8:20", ""], ["Hatch", "8:21", "with drums"], ["C. Vane", "8:00", "on the dot"], ["Birdie K.", "8:45", "camera"]]
const LONGEST := 18

var signed := ""

var _station: PropStation
var _line: Label3D
var _caret := 0.0


func _ready() -> void:
	remember()
	var sheet := pivot(Vector3(0, 0.02, 0.018))
	box(Vector3(0.28, 0.385, 0.001), Vector3(0, 0.2, 0), "#e9dfc6 r0.9", sheet)
	words("STAGE DOOR   sign in", 0.019, Vector3(0, 0.372, 0.0015), Color("17203f"), "typed", sheet)
	words("Out", 0.012, Vector3(0.108, 0.348, 0.0015), Color("7a2a22"), "typed", sheet)
	var ink := Color("25356b")
	for i: int in ROWS.size():
		var y := 0.325 - i * 0.034
		box(Vector3(0.26, 0.0006, 0.0004), Vector3(0, y - 0.015, 0.0008), "#a9b3c4 r0.9", sheet)
		_left(ROWS[i][0], 0.024, Vector3(-0.128, y, 0.0015), ink, sheet)
		_left(ROWS[i][1], 0.022, Vector3(-0.002, y, 0.0015), ink, sheet)
		_left(ROWS[i][2], 0.018, Vector3(0.048, y, 0.0015), Color("7a2a22"), sheet)
	for i: int in 4:
		box(Vector3(0.26, 0.0006, 0.0004), Vector3(0, 0.325 - (6 + i) * 0.034 - 0.015, 0.0008), "#a9b3c4 r0.9", sheet)
	_line = _left("", 0.026, Vector3(-0.128, 0.325 - 6 * 0.034, 0.0015), Color("1c1a18"), sheet)
	tube([Vector3(0.12, 0.42, 0.02), Vector3(0.15, 0.3, 0.03), Vector3(0.14, 0.2, 0.024)], 0.0015, "#a08a63 r0.95") # A pencil on a string
	tube([Vector3(0.14, 0.2, 0.024), Vector3(0.146, 0.06, 0.026)], 0.0035, "#c9902f r0.5")
	_station = station("Sign in", "Write your name      [Enter]  Done", Vector3(0.34, 0.44, 0.08), Vector3(0, 0.23, 0.03), Vector3(0, 0.24, 0.46), Vector3(0, 0.2, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _show(true))
	_station.finished.connect(func() -> void:
		_show(false)
		if not signed.strip_edges().is_empty():
			LullAlley.memory(self)["name"] = signed.strip_edges())


func _left(text: String, height: float, at: Vector3, color: Color, on: Node3D) -> Label3D:
	var label := words(text, height, at, color, "hand", on)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_station.leave()
		return
	if key.keycode == KEY_BACKSPACE:
		signed = signed.left(-1)
	elif key.unicode >= 32 and signed.length() < LONGEST:
		signed += char(key.unicode)
		sound("bowling_pencil_%d" % (randi() % 4), Vector3(0, 0.15, 0.03), -14.0)
	_show(true)


func _show(writing: bool) -> void:
	_line.text = (signed + ("_" if writing else "")) + ("      1:47" if not signed.is_empty() and not writing else "")


func capture() -> Variant:
	return signed


func restore(state: Variant) -> void:
	signed = str(state)
	_show(false)
