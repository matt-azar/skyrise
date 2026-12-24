class_name LabSignalsTeleprinter
extends Prop
## The line to the roof station. It types whatever happens to the signals, and it can be
## typed on. The roof has answered by itself since everybody went home.

const COLUMNS := 44
const ROWS := 22
const SPEED := 22.0 # Letters a second
const ANSWERS: Array[Array] = [
	[["WHO"], "ROOF STATION. NOBODY IS HERE. THIS ANSWERS BY ITSELF."],
	[["WHERE"], "81 FLOORS UP, THEN OUT THE LITTLE DOOR."],
	[["HELP", "HOW", "WHAT DO"], "POINT, TUNE, TAPE, LOOK, ANSWER. IN THAT ORDER."],
	[["WEATHER", "COLD", "RAIN", "SNOW"], "38 DEGREES. CLEAR. WIND WEST. ONE PIGEON."],
	[["PIGEON", "BIRD"], "IT SITS IN THE DISH. WE STEER GENTLY."],
	[["TIME", "CLOCK"], "TEN AT NIGHT. IT HAS BEEN FOR A WHILE."],
	[["DISH", "ANTENNA"], "60 FEET ACROSS. GREASED TUESDAY."],
	[["SIGNAL", "MESSAGE", "HEAR"], "A, B, C AND F ARE ON THE CHART. D IS LOW, WEST OF SOUTH. ASK DR. HALASZ ABOUT E."],
	[["TOWER", "BUILDING", " D"], "D SITS AT 204, HEIGHT 14. SOMETHING THERE CAN SEE US."],
	[["STEP", "FEET", " E"], "WE DO NOT DISCUSS E ON THIS LINE."],
	[["HALASZ", "IWO"], "GONE HOME. HE LEFT THE CHAIR OUT."],
	[["HELLO", "HI ", "GOOD"], "HELLO. WE WERE TOLD TO LEAVE YOU BE."],
	[["THANK"], "YOU ARE WELCOME HERE. THAT IS THE WHOLE IDEA."],
	[["SORRY"], "NOTHING IS BROKEN THAT ROURKE CANNOT FIX."],
	[["YES"], "NOTED."], [["NO"], "ALSO NOTED."],
	[["HOME"], "WHICH ONE."], [["ALIEN", "SPACE", "SAUCER", "ARTICLE"], "THIS IS THE OFFICE OF WEIGHTS AND MEASURES."],
]

var _net: LabSignals
var _lines: Array = ["ROOF STATION. LINE OPEN.", "ANTENNA STOWED. SKY CLEAR.", "NOV 14 1801  LAST OF US GOING DOWN.", "NOV 14 1802  LIGHT LEFT ON.", ""]
var _queue := "" # Letters still to come
var _typing := ""
var _sheet: NewsSheet
var _station: PropStation
var _head: MeshInstance3D
var _due := 0.0
var _keys: MultiMesh


func _ready() -> void:
	remember()
	part(LabSignalsKit.panel("teleprinter"), Vector3(0, 0.925, 0.2445))
	_sheet = NewsSheet.make({"lines": _lines, "columns": COLUMNS, "rows": ROWS, "size": [0.24, 0.2], "paper": "#ece6d2", "style": ""})
	_sheet.position = Vector3(0, 1.06, -0.03)
	_sheet.rotation.x = -0.35
	add_child(_sheet)
	_head = rounded(Vector3(0.024, 0.02, 0.026), 0.004, Vector3(0, 1.062, -0.005), "#b9bcbd r0.3 m0.85")
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.003, -0.02), Vector2(0.003, 0), Vector2(0.0085, 0), Vector2(0.009, 0.004), Vector2(0, 0.005)]), Blocks.material("#1c1a18 r0.3"), 10)
	_keys.instance_count = 32
	for i: int in 32:
		_keys.set_instance_transform(i, Transform3D(Basis.IDENTITY, _key(i)))
	var many := MultiMeshInstance3D.new()
	many.multimesh = _keys
	many.visibility_range_end = 9.0
	add_child(many)
	rounded(Vector3(0.16, 0.01, 0.016), 0.004, Vector3(0, 0.957, 0.225), "#1c1a18 r0.3")
	_station = station("Type to the roof", "Type. [Enter]  Send the line", Vector3(0.46, 0.42, 0.4), Vector3(0, 1.1, 0.05), Vector3(0, 1.4, 0.34), Vector3(0, 1.1, -0.02))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_net = LabSignals.of(self)
		if _net != null:
			_net.typed.connect(send_line)
		_sheet.redraw())


func _key(i: int) -> Vector3:
	return Vector3(-0.095 + (i % 8) * 0.026 + (i / 8) * 0.004, 0.988 - (i / 8) * 0.008, 0.115 + (i / 8) * 0.026)


## Has the machine type a line.
func send_line(line: String) -> void:
	for piece: String in _wrap(line):
		_queue += piece + "\n"
	set_process(true)


func _wrap(line: String) -> PackedStringArray:
	var made := PackedStringArray([""])
	for word: String in line.split(" "):
		if made[-1].length() + word.length() + 1 > COLUMNS:
			made.append("")
		made[-1] += (" " if not made[-1].is_empty() else "") + word
	return made


func _process(delta: float) -> void:
	_due += delta * SPEED
	if _due < 1.0:
		return
	while _due >= 1.0 and not _queue.is_empty():
		_due -= 1.0
		var letter := _queue[0]
		_queue = _queue.substr(1)
		if letter == "\n":
			_new_line()
		else:
			_lines[-1] = String(_lines[-1]) + letter
	if _net != null and _net.is_near():
		sound("lab_signals_key", Vector3(0, 1.05, 0), -15.0, randf_range(0.93, 1.07))
	_head.position.x = -0.1 + 0.2 * float(String(_lines[-1]).length()) / COLUMNS
	_sheet.redraw()
	if _queue.is_empty():
		_due = 0.0
		set_process(false)


func _new_line() -> void:
	_lines.append("")
	while _lines.size() > ROWS:
		_lines.pop_front()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not _queue.is_empty():
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		enter_line()
	elif key.keycode == KEY_BACKSPACE:
		if not _typing.is_empty():
			_typing = _typing.left(-1)
			_lines[-1] = "> " + _typing
			_sheet.redraw()
	elif key.unicode >= 32 and key.unicode < 127:
		type_letter(char(key.unicode).to_upper())


func type_letter(letter: String) -> void:
	if _typing.length() >= COLUMNS - 4:
		return
	_typing += letter
	_lines[-1] = "> " + _typing
	sound("lab_signals_key", Vector3(0, 1.0, 0.1), -8.0, randf_range(0.95, 1.05))
	_sheet.redraw()
	var which := letter.unicode_at(0) % 32
	_keys.set_instance_transform(which, Transform3D(Basis.IDENTITY, _key(which) + Vector3.DOWN * 0.006))
	await get_tree().create_timer(0.09).timeout
	_keys.set_instance_transform(which, Transform3D(Basis.IDENTITY, _key(which)))


func enter_line() -> void:
	if _typing.strip_edges().is_empty():
		return
	var said := " " + _typing + " "
	_typing = ""
	_new_line()
	sound("lab_signals_bell", Vector3(0, 1.05, 0), -14.0, 1.5)
	await get_tree().create_timer(1.3, false).timeout
	send_line(answer_to(said))


static func answer_to(said: String) -> String:
	for one: Array in ANSWERS:
		for word: String in one[0]:
			if said.contains(word):
				return one[1]
	return "RECEIVED. FILED UNDER MISCELLANEOUS."


func capture() -> Variant:
	return _lines.slice(-ROWS) if _queue.is_empty() else _lines + Array(_queue.split("\n"))


func restore(state: Variant) -> void:
	_lines.clear()
	_lines.append_array((state as Array).slice(-ROWS))
	if _lines.is_empty():
		_lines.append("")
	_queue = ""
	_typing = ""
	_sheet.redraw()
