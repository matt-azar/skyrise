class_name DinerSignsSpecials
extends Prop
## A black felt board with white letters that can be set by typing. When nobody is
## looking, somebody who has eaten well leaves a line of their own.

const SIZE := Vector2(0.86, 0.62)
const LONGEST := 24
const FIRST: Array[String] = ["TODAY'S SPECIALS", "COMET BURGER & FRIES  75¢", "BLACK COW  30¢", "PIE IS ALWAYS SPECIAL", "SEE THE STARS  FREE"]
const THANKS := "THANK YOU. THAT WAS GOOD."
const ALLOWED := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?&'-:$¢"

var lines: Array[String] = []
var thanked := false

var _line := 0
var _station: PropStation
var _rows: Array[Label3D] = []


func _ready() -> void:
	remember()
	lines = FIRST.duplicate()
	var made := BowlingAssembly.new()
	made.box(Vector3(SIZE.x, SIZE.y, 0.02), Vector3(0, 0, 0.01), "#15161a r0.95")
	for i: int in 24:
		made.box(Vector3(SIZE.x - 0.02, 0.004, 0.003), Vector3(0, SIZE.y * ((i + 0.5) / 24.0 - 0.5), 0.0205), "#26282e r0.95")
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(SIZE.x + 0.06, 0.034, 0.04), 0.012, Vector3(0, side * (SIZE.y / 2.0 + 0.012), 0.02), "#c3c8cb r0.28 m0.9")
		made.rounded(Vector3(0.034, SIZE.y + 0.05, 0.04), 0.012, Vector3(side * (SIZE.x / 2.0 + 0.012), 0, 0.02), "#c3c8cb r0.28 m0.9")
	part(made.build(), Vector3.ZERO)
	for i: int in lines.size():
		var row := words("", 0.074 if i > 0 else 0.092, Vector3(0, 0.22 - 0.112 * i, 0.026), Color("f4f1e8") if i > 0 else Color("f3cf6b"), "bold")
		row.shaded = false
		_rows.append(row)
	_station = station("Change the letters", "Type to set letters      [Enter] [Up] [Down]  Next line      [Backspace]  Take one off      [Esc]  Step away",
			Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 0.86), Vector3.ZERO)
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		_line = 1
		_show())
	_station.finished.connect(_show)
	_station.pressed.connect(_type)
	_show()
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.served.connect(func(_order: Dictionary, _result: Dictionary) -> void: _thank()))


func _type(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_DOWN, KEY_TAB:
			_line = posmod(_line + 1, lines.size())
		KEY_UP:
			_line = posmod(_line - 1, lines.size())
		KEY_BACKSPACE:
			if not lines[_line].is_empty():
				lines[_line] = lines[_line].left(-1)
				sound("tile", Vector3(0, 0, 0.05), -12.0, 0.8)
		_:
			var letter := String.chr(key.unicode).to_upper() if key.unicode != 0 else ""
			if letter.is_empty() or not ALLOWED.contains(letter) or lines[_line].length() >= LONGEST:
				return
			lines[_line] += letter
			if letter != " ":
				sound("tile", Vector3(0, 0, 0.05), -10.0, randf_range(0.94, 1.08))
	_show()


func _show() -> void:
	for i: int in _rows.size():
		var set_now := _station != null and _station.in_use() and i == _line
		_rows[i].text = lines[i] + ("_" if set_now else "")
		var wide := Lettering.font("bold").get_string_size(_rows[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * _rows[i].pixel_size
		_rows[i].scale.x = minf(1.0, (SIZE.x - 0.06) / maxf(wide, 0.01))


func _thank() -> void:
	if thanked:
		return
	thanked = true
	Diner.when_unseen(self, Vector3(0, 0, 0.05), func() -> void:
		if not _station.in_use():
			lines[lines.size() - 1] = THANKS
			_show())


func capture() -> Dictionary:
	return {"lines": Array(lines), "thanked": thanked}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("lines", [])
	for i: int in mini(kept.size(), lines.size()):
		lines[i] = String(kept[i])
	thanked = bool(state.get("thanked", false))
	_show()
