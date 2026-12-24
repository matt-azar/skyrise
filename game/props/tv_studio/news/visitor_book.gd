extends Prop
## The visitors' book. Sign it, and when you next come by somebody has signed
## under you.

const BEFORE: Array[String] = ["R. Okafor, film", "The tuba player", "M. Lindqvist", "Ivy", "Captain's understudy", "Ivy", "A. Bell (repairs)"]
const LONGEST := 26

var names: Array = []

var _station: PropStation
var _writing := ""
var _left: Label3D
var _right: Label3D


func _ready() -> void:
	remember()
	_left = _page(-0.255)
	_right = _page(0.035)
	_station = station("Sign the visitors' book", "Type your name      [Enter]  Sign      [Esc]  Leave it", Vector3(0.6, 0.12, 0.38), Vector3(0, 0.05, 0), Vector3(0, 0.46, 0.3), Vector3(0, 0.02, -0.01))
	_station.pressed.connect(_on_key)
	_station.finished.connect(func() -> void:
		_writing = ""
		_show())
	_show()


func sign_as(who: String) -> void:
	names.append(who)
	sound("page", Vector3.ZERO, -16.0, 1.5)
	fact("tv_visitor_book")
	_show()


func capture() -> Variant:
	return names


## Whoever signed last time was not the last to sign.
func restore(state: Variant) -> void:
	names = (state as Array).duplicate()
	if not names.is_empty() and names[-1] != "Ivy":
		names.append("Ivy")
	_show()


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		var who := _writing.strip_edges()
		_writing = ""
		if not who.is_empty():
			sign_as(who)
			_station.leave()
	elif key.keycode == KEY_BACKSPACE:
		_writing = _writing.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and _writing.length() < LONGEST:
		_writing += char(key.unicode)
	_show()


func _show() -> void:
	var all: Array = BEFORE.duplicate()
	all.append_array(names.slice(-7))
	var first: Array[String] = []
	var second: Array[String] = []
	for i: int in all.size():
		(first if i < 7 else second).append("5:59   " + String(all[i]))
	var next := "5:59   " + _writing + ("_" if _station.in_use() else "")
	if _station.in_use():
		second.append(next)
	_left.text = "\n".join(PackedStringArray(first))
	_right.text = "\n".join(PackedStringArray(second))


func _page(x: float) -> Label3D:
	var label := words("", 0.021, Vector3(x, 0.0335, -0.118), Color("25356b"), "hand")
	label.rotation.x = -PI / 2.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.line_spacing = 5
	label.visibility_range_end = 5.0
	return label
