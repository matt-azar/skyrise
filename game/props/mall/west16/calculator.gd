extends Prop
## A desk calculator as big as a tray. It really adds up.

const Squash := preload("res://game/props/mall/west16/squash.gd")

var _station: PropStation
var _screen: Label3D
var _entry := "0"
var _total := 0.0
var _sign := ""
var _fresh := true


func _ready() -> void:
	rounded(Vector3(0.34, 0.05, 0.42), 0.012, Vector3(0, 0.03, 0), "#d8cfbc r0.5")
	box(Vector3(0.29, 0.085, 0.006), Vector3(0, 0.072, -0.15), "#8a9a80 r0.25").rotation.x = -0.9
	_screen = words("0", 0.062, Vector3(0.13, 0.076, -0.146), Color("1a2018"), "terminal")
	_screen.rotation.x = -0.9
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var faces := ["7", "8", "9", "/", "4", "5", "6", "*", "1", "2", "3", "-", "0", ".", "=", "+"]
	var text := ""
	for i: int in 16:
		var tint := "#f8f4ea r0.5" if i % 4 < 3 and faces[i] != "=" else "#d86c9c r0.5"
		rounded(Vector3(0.056, 0.02, 0.046), 0.006, Vector3((i % 4 - 1.5) * 0.072, 0.062, -0.055 + i / 4 * 0.062), tint)
	for i: int in 4:
		text = "    ".join(faces.slice(i * 4, i * 4 + 4))
		words(text, 0.036, Vector3(0, 0.0735, -0.055 + i * 0.062), Color("26282e"), "terminal").rotation.x = -PI / 2.0
	Squash.parts(self)
	_station = station("Add something up", "[0] to [9]  [+] [-] [*] [/]  [Enter]  Equals      [C]  Clear      [Esc]  Leave", Vector3(0.36, 0.14, 0.44), Vector3(0, 0.07, 0), Vector3(0, 0.56, 0.3), Vector3(0, 0.05, -0.02))
	_station.pressed.connect(_on_key)


func press_key(what: String) -> void:
	sound("mall_key", Vector3(0, 0.1, 0), -14.0, 0.8)
	match what:
		"C":
			_entry = "0"
			_total = 0.0
			_sign = ""
			_fresh = true
		"+", "-", "*", "/":
			if not _fresh:
				_work_out()
			_total = _entry.to_float()
			_sign = what
			_fresh = true
		"=":
			_work_out()
			_sign = ""
			_fresh = true
		_:
			if _fresh:
				_entry = "0." if what == "." else what
				_fresh = false
			elif _entry.length() < 9 and not (what == "." and "." in _entry):
				_entry = what if _entry == "0" and what != "." else _entry + what
	_screen.text = _entry


func reading() -> String:
	return _entry


func _work_out() -> void:
	var now := _entry.to_float()
	var answer := now
	match _sign:
		"+":
			answer = _total + now
		"-":
			answer = _total - now
		"*":
			answer = _total * now
		"/":
			if now == 0.0:
				_entry = "NO"
				return
			answer = _total / now
	_entry = String.num(answer, 4).trim_suffix(".0")
	if _entry.length() > 9:
		_entry = "A LOT" if absf(answer) > 99999.0 else _entry.left(9)
	_total = answer


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode
	var letter := char(key.unicode) if key.unicode > 0 else ""
	if letter in ["+", "-", "*", "/", "."] and not letter.is_empty():
		press_key(letter)
	elif code >= KEY_0 and code <= KEY_9:
		press_key(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		press_key(str(code - KEY_KP_0))
	elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_EQUAL, KEY_SPACE]:
		press_key("=")
	elif code == KEY_C:
		press_key("C")
