class_name MoonControlTeletype
extends Prop
## The machine the orders came in on. It prints what it is sent, a letter at a
## time, and answers a few things typed at it. The words are in
## data/moon/moon_control.json.

const GROUP := &"moon_control_teletype"
const WORDS := "res://data/moon/moon_control.json"
const ROW := 0.0128
const WIDTH := 0.215
const FEED := Vector3(0, 0.985, 0.02)
const LEAN := -0.35
const TALL := 0.34
const ROWS := 25
const LETTERS := 42 # On a line.
const SPEED := 16.0 # Letters a second.
const HINT := "Type and press [Enter]. Try HELP."
const DELAY := 2.6

var is_printing := false

var _rows: Array[String] = []
var _queue := ""
var _typing := ""
var _sheet: Node3D
var _paper: Label3D
var _head: Node3D
var _station: PropStation
var _clatter: AudioStreamPlayer3D
var _due := 0.0
var _words: Dictionary = {}
var _keys: Array[MeshInstance3D] = []
var _lamp: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_words = Building.read_json(WORDS)
	_sheet = pivot(FEED)
	_sheet.rotation.x = LEAN
	box(Vector3(WIDTH, TALL + 0.03, 0.0015), Vector3(0, TALL / 2.0, 0), "#ece6cc r0.9", _sheet)
	_paper = words("", ROW * 0.72, Vector3(-WIDTH / 2.0 + 0.008, 0.012, 0.002), Color("26241f"), "typed", _sheet)
	_paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_paper.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_head = pivot(FEED + Vector3(0, 0.0, 0.014))
	rounded(Vector3(0.026, 0.024, 0.018), 0.004, Vector3.ZERO, "#2a2d2e r0.6", _head)
	words("STILLWATER - HOUSTON", 0.0155, Vector3(0, 0.905, 0.206), Color("eef0ea"), "sign")
	_lamp = ball(0.009, Vector3(0.19, 0.905, 0.2), MoonControlToggle.DARK)
	for row: int in 4: # Round keys on a slope.
		for i: int in 11 - row % 2:
			var at := Vector3((i - (10 - row % 2) / 2.0) * 0.031, 0.79 + (3 - row) * 0.011, 0.255 + row * 0.031)
			var key := cylinder(0.0115, 0.012, at, "#dfe2dc r0.4" if row > 0 else "#8fa392 r0.5")
			_keys.append(key)
	rounded(Vector3(0.18, 0.012, 0.022), 0.005, Vector3(0, 0.788, 0.38), "#dfe2dc r0.4")
	_station = station("Use the teletype", HINT, Vector3(0.5, 0.5, 0.36), Vector3(0, 0.98, 0.17), Vector3(0, 1.5, 0.66), Vector3(0, 0.985, 0.08))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void:
		_typing = ""
		_show())
	_clatter = loop("loop_radio_teletype", FEED, -13.0, 12.0)
	for line: String in _words.received:
		_rows.append(line)
	_show()
	set_process(false)


func capture() -> Variant:
	return _rows + Array(_queue.split("\n")) if is_printing else _rows


func restore(state: Variant) -> void:
	_rows.assign(state)
	_queue = ""
	_show()


## Prints one of the messages in the data, by its name.
func receive(id: String) -> void:
	send(_words.messages[id])


func send(lines: Array) -> void:
	_queue += "\n" + "\n".join(PackedStringArray(lines)) + "\n"
	if not is_printing:
		is_printing = true
		_rows.append("")
		_due = 0.0
		_lamp.mesh.surface_set_material(0, Blocks.material(MoonControlToggle.LIT))
		_clatter.play(randf() * 2.0)
		set_process(true)


## What it says to a line typed at it.
func answer(text: String) -> Array:
	var asked := text.to_upper()
	for one: Dictionary in _words.answers:
		for word: String in one.to:
			if word in asked:
				return one.say
	return _words.lost


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or is_printing:
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_enter()
	elif key.keycode == KEY_BACKSPACE:
		_typing = _typing.left(-1)
	else:
		var letter := char(key.unicode).to_upper() if key.unicode >= 32 and key.unicode < 127 else ""
		if letter.is_empty() or _typing.length() >= LETTERS - 4:
			return
		_typing += letter
		var struck := _keys[(letter.unicode_at(0) * 7) % _keys.size()]
		var tween := create_tween()
		tween.tween_property(struck, "position:y", struck.position.y - 0.006, 0.03)
		tween.tween_property(struck, "position:y", struck.position.y, 0.06)
	sound("moon_control_detent", _keys[20].position, -12.0, randf_range(1.2, 1.5))
	_show()


func _enter() -> void:
	var asked := _typing.strip_edges()
	_typing = ""
	if asked.is_empty():
		return
	_rows.append("> " + asked)
	sound("radio_line_feed", FEED, -10.0)
	get_tree().create_timer(DELAY).timeout.connect(func() -> void:
		if is_inside_tree():
			send(answer(asked)))


func _process(delta: float) -> void:
	_due += delta * SPEED
	while _due >= 1.0 and not _queue.is_empty():
		_due -= 1.0
		var letter := _queue[0]
		_queue = _queue.substr(1)
		if letter == "\n":
			_rows.append("")
			sound("radio_line_feed", FEED, -16.0, randf_range(0.97, 1.03))
			_due -= 3.0
		else:
			_rows[-1] += letter
	_head.position.x = -WIDTH / 2.0 + 0.01 + fposmod(_rows[-1].length() * 0.0052, WIDTH - 0.02)
	_show()
	if _queue.is_empty():
		is_printing = false
		_clatter.stop()
		_lamp.mesh.surface_set_material(0, Blocks.material(MoonControlToggle.DARK))
		set_process(false)


func _show() -> void:
	while _rows.size() > ROWS:
		_rows.pop_front()
	var lines := _rows.duplicate()
	if _station != null and _station.in_use() and not is_printing:
		lines.append("> " + _typing + "_")
	_paper.text = "\n".join(lines)
