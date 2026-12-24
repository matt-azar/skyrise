class_name HauntedHeadstone
extends Prop
## A sample headstone. The one marked `yours` can be carved.

const LINES := 4
const WIDE := 14
const FRONT := 0.0575

@export_multiline var text := ""
@export_multiline var small := ""
@export var yours := false

var lines := PackedStringArray(["YOUR NAME", "HERE"])

var _station: PropStation
var _cut: Label3D
var _edge: Label3D
var _under: Label3D
var _is_new := true


func _ready() -> void:
	var dark := Color(0.12, 0.12, 0.12, 0.85)
	_edge = words(text, 0.056, Vector3(0.0014, 0.758, FRONT), Color(1, 1, 1, 0.35), "serif_bold")
	_cut = words(text, 0.056, Vector3(0, 0.76, FRONT + 0.0006), dark, "serif_bold")
	_under = words(small, 0.034, Vector3(0, 0.48, FRONT + 0.0006), dark, "serif")
	if not yours:
		return
	remember()
	_station = station("Carve the stone", "Type      [Enter]  New line      [Backspace]  Fill in      [Esc]  Put down the chisel", Vector3(0.56, 0.9, 0.14), Vector3(0, 0.62, 0), Vector3(0, 0.98, 0.95), Vector3(0, 0.7, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if _is_new:
			_is_new = false
			lines = PackedStringArray([""])
		_under.text = ""
		_show())
	_station.finished.connect(func() -> void:
		if "".join(lines).strip_edges().is_empty():
			lines = PackedStringArray(["YOUR NAME", "HERE"])
			_is_new = true
		_show())
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 0.7, 0), _answer)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		carve("\n")
	elif key.keycode == KEY_BACKSPACE:
		carve("\b")
	elif key.unicode >= 32:
		carve(char(key.unicode))


func carve(letter: String) -> void:
	var last := lines.size() - 1
	if letter == "\b":
		if not lines[last].is_empty():
			lines[last] = lines[last].left(-1)
		elif last > 0:
			lines.remove_at(last)
		sound("haunted_trade_slot", Vector3(0, 0.7, 0.1), -14.0, 0.7)
	elif letter == "\n" or lines[last].length() >= WIDE:
		if lines.size() >= LINES:
			return
		lines.append("" if letter == "\n" else letter.to_upper())
	else:
		lines[last] += letter.to_upper()
	if letter not in ["\n", "\b", " "]:
		sound("haunted_trade_chisel", Vector3(0, 0.7, 0.1), -8.0, randf_range(0.92, 1.1))
	_show()


func _show() -> void:
	var said := "\n".join(lines) + ("_" if _station != null and _station.in_use() else "")
	_cut.text = said
	_edge.text = said


## Somebody else has a chisel.
func _answer() -> void:
	if not _is_new and not _station.in_use() and _under.text.is_empty():
		_under.text = "Not yet"


func capture() -> Variant:
	return {"lines": lines.duplicate(), "is_new": _is_new, "under": _under.text}


func restore(state: Variant) -> void:
	lines = PackedStringArray(state.lines)
	_is_new = state.is_new
	_under.text = state.under
	_show()
