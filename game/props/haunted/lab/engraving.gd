class_name HauntedEngraving
extends HauntedProp
## Something to put a name on: a blank headstone with a chisel, or a toe tag
## with a pen. `tag` is the second. Type, and Enter starts a new line.

const LINES := 3
const LETTERS := 14

@export var tag := false

var lines: Array[String] = [""]
var hung: Array = [] # Names on the tags already on their hooks.

var _label: Label3D
var _station: PropStation
var _hooks: Array[Node3D] = []


func _ready() -> void:
	remember()
	if tag:
		_label = words("", 0.026, Vector3(0.012, 0.0095, 0), Color("25356b"), "hand")
		_label.rotation.x = -PI / 2.0
		_station = station("Write a toe tag", "Type a name.      [Enter]  Tie it on      [Esc]  Leave it", Vector3(0.5, 0.2, 0.34), Vector3(0, 0.06, 0), Vector3(0, 0.36, 0.13), Vector3(0, 0, 0.0))
		for i: int in 5:
			var hook := pivot(Vector3(-0.3 + i * 0.15, 0.62, -0.235))
			var string := tube([Vector3(0, 0.0, 0.03), Vector3(0.002, -0.05, 0.02), Vector3(0, -0.075, 0.014)] as Array[Vector3], 0.0012, "#c8b890 r0.9", hook)
			string.name = "String"
			box(Vector3(0.115, 0.055, 0.0015), Vector3(0, -0.103, 0.012), "#d8bc88 r0.9", hook)
			var name_on := words("", 0.018, Vector3(0, -0.103, 0.0145), Color("25356b"), "hand", hook)
			name_on.name = "Name"
			_hooks.append(hook)
	else:
		_label = words("", 0.105, Vector3(0, 0.62, 0.082), Color("1a1916"), "serif_bold")
		_label.shaded = true
		_label.line_spacing = -6.0
		_station = station("Carve a name", "Type what it should say.      [Enter]  Next line      [Backspace]  Fill in a letter", Vector3(0.62, 0.9, 0.3), Vector3(0, 0.5, 0), Vector3(0, 0.85, 1.05), Vector3(0, 0.58, 0.05))
	_station.name = "Writing"
	_station.pressed.connect(_on_input)
	_show()


func _on_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed():
		return
	var key := event as InputEventKey
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		finish_line()
	elif key.keycode == KEY_BACKSPACE:
		erase()
	elif key.unicode >= 32 and key.unicode < 0x250:
		type(String.chr(key.unicode))


func type(letter: String) -> void:
	if lines[-1].length() >= LETTERS:
		return
	lines[-1] += letter if tag else letter.to_upper()
	if letter != " ":
		sound("pen_scratch" if tag else "haunted_lab_chisel", _label.position, -10.0, randf_range(0.9, 1.1))
		if not tag:
			HauntedLab.puff(self, _label.position + Vector3(0.03 * lines[-1].length() * 0.5, 0, 0.02), Color(0.7, 0.68, 0.62, 0.7), 8, 0.03, 0.25, 1.4, 0.6)
	_show()


func erase() -> void:
	if not lines[-1].is_empty():
		lines[-1] = lines[-1].left(-1)
	elif lines.size() > 1:
		lines.pop_back()
	_show()


func finish_line() -> void:
	if tag:
		if lines[0].strip_edges().is_empty():
			return
		hung.append(lines[0].strip_edges())
		hung = hung.slice(-5)
		lines = [""]
		sound("rustle", _label.position, -10.0)
		Captions.say(self, "Tied on. It is only a formality.")
		fact("haunted_lab_tag")
	elif lines.size() < LINES:
		lines.append("")
	else:
		_station.leave()
	_show()


func _show() -> void:
	_label.text = "\n".join(PackedStringArray(lines))
	for i: int in _hooks.size():
		var known := i < hung.size()
		_hooks[i].visible = known
		if known:
			(_hooks[i].get_node(^"Name") as Label3D).text = String(hung[i])


func capture() -> Variant:
	return {"lines": Array(lines), "hung": hung.duplicate()}


func restore(state: Variant) -> void:
	lines.assign((state as Dictionary).get("lines", [""]))
	if lines.is_empty():
		lines = [""]
	hung = ((state as Dictionary).get("hung", []) as Array).duplicate()
	_show()
