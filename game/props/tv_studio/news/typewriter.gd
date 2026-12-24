extends Prop
## A typewriter that types. The carriage walks left under your hands, the bell
## rings near the margin, and Tab tears the sheet off to carry.

const COLUMNS := 42
const ROWS := 23
const BELL_AT := 36
const PITCH := 0.0042 # Metres from letter to letter.
const PLATEN := Vector3(0, 0.166, -0.085)
const LEAN := -0.3
const KEYS: Array[String] = ["1234567890-", "QWERTYUIOP!", "ASDFGHJKL;'", "ZXCVBNM,./?"]
const KEY_GAP := 0.0235
const HINT := "Type      [Enter]  Return      [Tab]  Take the sheet      [Esc]  Stand back"

## The first draft of tonight's lead. It gets longer by itself while you are away.
@export var draft := false
@export var enamel := "#c9652a r0.35"

var lines: Array = [""]

var _touched := false
var _carriage: Node3D
var _sheet: NewsSheet
var _station: PropStation
var _keys: MultiMesh
var _slide: Tween
var _lever: Node3D
var _hammer: MeshInstance3D


func _ready() -> void:
	remember()
	add_to_group(NewsDesk.LISTENERS)
	_carriage = pivot(PLATEN)
	var roller := cylinder(0.019, 0.285, Vector3.ZERO, "#17181a r0.55", _carriage)
	roller.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var knob := cylinder(0.017, 0.022, Vector3(side * 0.163, 0, 0), "#17181a r0.3", _carriage)
		knob.rotation.z = PI / 2.0
		rounded(Vector3(0.012, 0.05, 0.055), 0.004, Vector3(side * 0.146, -0.004, -0.005), enamel, _carriage)
	_lever = pivot(Vector3(-0.15, 0.02, 0.01), _carriage)
	tube([Vector3.ZERO, Vector3(-0.035, 0.018, 0.03), Vector3(-0.05, 0.022, 0.06)], 0.004, "chrome", _lever)
	_hammer = box(Vector3(0.004, 0.05, 0.003), PLATEN + Vector3(0, -0.022, 0.05), "chrome")
	_hammer.rotation.x = -1.1
	_make_keys()
	_station = station("Type", HINT, Vector3(0.4, 0.26, 0.38), Vector3(0, 0.13, 0), Vector3(0, 0.46, 0.26), Vector3(0, 0.165, -0.03))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_key)
	_station.finished.connect(func() -> void: NewsDesk.overheard(_last_line()))
	_grow_draft()
	_load_sheet()


## A letter, or a space, at the carriage.
func strike(letter: String) -> void:
	_touched = true
	if _line().length() >= COLUMNS:
		if not carriage_return():
			return
	lines[-1] = _line() + letter
	_show_keypress(letter)
	sound("tv_key", PLATEN, -7.0, randf_range(0.93, 1.08) * (0.8 if letter == " " else 1.0))
	if _line().length() == BELL_AT:
		sound("tv_bell", PLATEN, -9.0)
	_sheet.redraw()
	_move(0.05)


## Returns false at the foot of the page.
func carriage_return() -> bool:
	_touched = true
	NewsDesk.overheard(_line())
	if lines.size() >= ROWS:
		sound("tv_bell", PLATEN, -6.0, 0.8)
		_station.say_hint("The sheet is full.      [Tab]  Take the sheet")
		return false
	lines.append("")
	sound("tv_carriage", PLATEN, -5.0, randf_range(0.97, 1.03))
	var pull := create_tween()
	pull.tween_property(_lever, "rotation:y", 0.7, 0.08)
	pull.tween_property(_lever, "rotation:y", 0.0, 0.25)
	_sheet.redraw()
	_move(0.28)
	return true


func rub_out() -> void:
	if _line().is_empty():
		if lines.size() > 1:
			lines.pop_back()
			_move(0.2)
		return
	_touched = true
	lines[-1] = _line().left(-1)
	sound("tv_key", PLATEN, -14.0, 1.3)
	_sheet.redraw()
	_move(0.05)


## Takes the sheet out and rolls in a clean one.
func tear(player: Player) -> void:
	NewsDesk.overheard(_last_line())
	var typed: Array = lines.map(func(line: String) -> String: return line)
	var is_blank := "".join(typed).strip_edges().is_empty()
	sound("tv_tear", PLATEN, -8.0)
	var headline := ""
	for line: String in typed:
		if headline.is_empty():
			headline = line.strip_edges()
	_touched = true
	lines = [""]
	_load_sheet()
	if player != null:
		_station.leave()
		Hands.of(player).take(NewsSheet.held(_page(typed, headline.left(22)), "Blank page" if is_blank else "Typed page"))


## The wire has moved the story on, so the draft may have too.
func story_moved() -> void:
	if draft and not _touched and not _station.in_use():
		_grow_draft()
		_load_sheet()


func capture() -> Variant:
	return {"lines": lines, "touched": _touched}


func restore(state: Variant) -> void:
	_touched = bool(state.touched)
	if _touched:
		lines = (state.lines as Array).duplicate()
	_load_sheet()


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			carriage_return()
		KEY_BACKSPACE:
			rub_out()
		KEY_TAB:
			tear(_station.player)
		_:
			if key.unicode >= 32 and key.unicode != 127 and not key.ctrl_pressed and not key.alt_pressed:
				strike(char(key.unicode))


func _line() -> String:
	return String(lines[-1])


func _last_line() -> String:
	for i: int in range(lines.size() - 1, -1, -1):
		if String(lines[i]).strip_edges().length() >= 6:
			return lines[i] if _touched else ""
	return ""


func _grow_draft() -> void:
	if not draft:
		return
	lines = []
	var parts: Array = NewsDesk.data().draft
	for i: int in mini(NewsDesk.stage() + 1, parts.size()):
		lines.append_array(parts[i])


func _page(words: Array, headline := "") -> Dictionary:
	return {"lines": words, "columns": COLUMNS, "rows": ROWS + 1, "size": [0.21, 0.28], "headline": headline}


func _load_sheet() -> void:
	if _sheet != null:
		_sheet.queue_free()
	_sheet = NewsSheet.make(_page(lines))
	_sheet.rotation.x = LEAN
	_carriage.add_child(_sheet)
	_move(0.0)


## Slides the carriage so the next letter lands in the middle, and feeds the
## paper up to the line being typed.
func _move(seconds: float) -> void:
	var across := (COLUMNS / 2.0 - minf(_line().length(), COLUMNS - 1)) * PITCH
	_sheet.reveal((lines.size() + 2.0) / (ROWS + 2.6))
	_sheet.position = Vector3(0, 0.004, 0.02)
	if _slide != null:
		_slide.kill()
	if seconds <= 0.0:
		_carriage.position.x = across
		return
	_slide = create_tween()
	_slide.tween_property(_carriage, "position:x", across, seconds).set_trans(Tween.TRANS_SINE)


func _make_keys() -> void:
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = Blocks.cylinder_mesh(Vector3(0.0185, 0.012, 0.0185), "#e2d8c2 r0.35")
	(_keys.mesh as CylinderMesh).radial_segments = 14
	_keys.instance_count = KEYS.size() * KEYS[0].length()
	for i: int in _keys.instance_count:
		_keys.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 0.2), _key_place(i)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _keys
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 9.0
	add_child(node)
	for row: int in KEYS.size():
		var letters := PackedStringArray()
		for letter: String in KEYS[row]:
			letters.append(letter)
		# The terminal face is 0.4 as wide as it is tall, and three places make a key.
		var label := words("  ".join(letters), KEY_GAP / 1.2, _key_place(row * KEYS[0].length() + 5) + Vector3(0, 0.0075, 0.0015), Color("14213d"), "terminal")
		label.rotation.x = -PI / 2.0 + 0.2
		label.visibility_range_end = 2.5


func _key_place(i: int) -> Vector3:
	var row := i / KEYS[0].length()
	var column := i % KEYS[0].length()
	return Vector3((column - 5) * KEY_GAP + (row - 1.5) * 0.0045, 0.088 - row * 0.0095, 0.058 + row * 0.0262)


func _show_keypress(letter: String) -> void:
	var tap := create_tween()
	tap.tween_property(_hammer, "rotation:x", -0.1, 0.03)
	tap.tween_property(_hammer, "rotation:x", -1.1, 0.05)
	var row := 0
	for keys: String in KEYS:
		var column := keys.find(letter.to_upper())
		if column >= 0:
			var i := row * keys.length() + column
			var rest := Transform3D(Basis(Vector3.RIGHT, 0.2), _key_place(i))
			_keys.set_instance_transform(i, rest.translated(Vector3.DOWN * 0.007))
			tap.tween_callback(func() -> void: _keys.set_instance_transform(i, rest))
		row += 1
