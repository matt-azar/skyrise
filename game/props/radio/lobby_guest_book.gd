extends Prop
## The sign-in book: name, business, time in and time out.

const LONGEST := 20
const OLD: Array[Array] = [
	["T. Okafor", "sales", "9:15", "9:50"],
	["R. Bell", "session", "8:00", "2:10"],
	["piano tuner", "studio", "10:00", "11:30"],
	["M. Toll", "traffic", "4:45", "6:00"],
	["D. Marrow", "host", "11:50", "6:05"],
	["Tri-Borough", "phones", "1:15", "2:00"],
	["W. Pell", "theater", "7:30", "9:10"],
	["Keller Supply", "tape", "3:20", "3:25"],
	["O. Crane", "weather", "10:40", "12:05"],
]
const RECENT: Array[Array] = [
	["quartet (4)", "live room", "7:30", "11:00"],
	["window cleaner", "windows", "6:00", "7:15"],
	["T. Okafor", "sales", "9:05", "9:40"],
	["D. Marrow", "host", "11:45", ""],
]
const ROWS := 9
const RULED := 0.0285
const COLUMNS: Array[float] = [-0.138, -0.026, 0.05, 0.096]

## Names signed here, newest last.
var signed: Array = []

var _station: PropStation
var _typed := ""
var _done := false
var _labels: Array[Label3D] = []
var _pen: Node3D
var _caret := 0.0


func _ready() -> void:
	remember()
	for page: int in 2:
		for column: int in 4:
			var label := words("", 0.019, Vector3((-0.16 if page == 0 else 0.16) + COLUMNS[column], 0.0395, -0.0835), Color("25356b"), "hand")
			label.rotation.x = -PI / 2.0
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			# One line of writing for each ruled line.
			label.line_spacing = RULED / label.pixel_size - label.font.get_height(label.font_size)
			_labels.append(label)
	_pen = pivot(Vector3(0.2, 0.046, 0.128))
	_pen.rotation = Vector3(0, 1.3, PI / 2.0)
	cylinder(0.0045, 0.13, Vector3.ZERO, "#1c1a18 r0.3", _pen)
	cylinder(0.0048, 0.02, Vector3(0, 0.03, 0), "#c9a45a r0.3 m0.8", _pen)
	_station = station("Sign in", "", Vector3(0.66, 0.08, 0.36), Vector3(0, 0.04, 0), Vector3(0, 0.5, 0.17), Vector3(0, 0.03, 0.0))
	_station.began.connect(_open)
	_station.finished.connect(_close)
	_station.pressed.connect(_on_pressed)
	_fill(0, OLD)
	_show()
	set_process(false)


func capture() -> Variant:
	return signed.duplicate(true)


func restore(state: Variant) -> void:
	signed = (state as Array).duplicate(true)
	_show()


func sign_as(who: String) -> void:
	_typed = ""
	_done = true
	var now := Time.get_time_dict_from_system()
	signed.append([who, "", "%d:%02d" % [(int(now.hour) + 11) % 12 + 1, now.minute], ""])
	sound("radio_pen", Vector3.ZERO, -8.0)
	fact("radio_guest_book")
	_station.say_hint("Signed")
	_show()


func _open() -> void:
	_typed = ""
	_done = false
	_station.say_hint("Type your name   [Enter]  Sign")
	set_process(true)
	_show()


func _close() -> void:
	_typed = ""
	set_process(false)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var stroke := event as InputEventKey
	if stroke == null or not stroke.pressed or _done:
		return
	if stroke.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not _typed.strip_edges().is_empty():
			sign_as(_typed.strip_edges())
	elif stroke.physical_keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
		_show()
	elif stroke.unicode >= 32 and _typed.length() < LONGEST:
		_typed += char(stroke.unicode)
		if _typed.length() % 3 == 1:
			sound("radio_pen", Vector3.ZERO, -22.0, randf_range(1.3, 1.6))
		_show()


func _process(delta: float) -> void:
	_caret += delta
	if _caret > 0.45:
		_caret = -0.45
		_show()
	elif _caret >= 0.0 and _caret - delta < 0.0:
		_show()


func _show() -> void:
	var rows: Array = RECENT + signed
	if _station.in_use() and not _done:
		rows = rows + [[_typed + ("|" if _caret >= 0.0 else ""), "", "", ""]]
	if rows.size() > ROWS:
		rows = rows.slice(-ROWS)
	_fill(1, rows)


func _fill(page: int, rows: Array) -> void:
	for column: int in 4:
		var lines := PackedStringArray()
		for row: Array in rows:
			# Lines with nothing on them would be left out, so they get a dot.
			lines.append(String(row[column]) if not String(row[column]).is_empty() else ".")
		_labels[page * 4 + column].text = "\n".join(lines)
