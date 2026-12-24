class_name Office80Screen
extends ScreenStation
## The tube and keyboard of a Tessera terminal. It shows what Office80Tessera
## answers, a few letters at a time, in 56 columns and 20 rows.
##
## The picture is only drawn again when its words change. The shader blinks the
## cursor, so a terminal nobody uses costs next to nothing.

signal key_pressed(label: String)

const COLUMNS := 56
const ROWS := 20
const CELL := Vector2i(24, 51)
const EDGE := Vector2i(48, 30)
const POINTS := 60 # Three screen dots to each dot of the typeface.
const LETTERS_PER_SECOND := 1500.0
const LONGEST := 120
const BULGE := 0.011

var tint := Color("ff9e10")
var system := Office80Tessera.new()

var _face: Face
var _glass: ShaderMaterial
var _lines: Array[String] = []
var _waiting := "" # Words still to come from the computer.
var _budget := 0.0
var _since := 0 # Lines shown since the person last pressed a key.
var _more := false
var _typed := ""
var _caret := 0
var _past: Array[String] = []
var _back := 0
var _held_key := KEY_NONE
var _seconds := 0.0


func _init() -> void:
	super()
	prompt = "Use the terminal"
	hint = "Type, and press Enter      [Esc]  Lean back"
	screen_size = Vector2(0.25, 0.1875)
	pixels = Vector2i(COLUMNS * CELL.x + EDGE.x * 2, ROWS * CELL.y + EDGE.y * 2)
	view_distance = 0.272
	field_of_view = 42.0


func _ready() -> void:
	super()
	wants_mouse = false
	view.position.y = -0.006
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/office80/crt.gdshader")
	_glass.set_shader_parameter(&"picture", viewport.get_texture())
	_glass.set_shader_parameter(&"tint", tint)
	(get_node(^"Glass") as MeshInstance3D).mesh = _tube()
	(get_node(^"Glass") as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var kept: Variant = Save.section("stations").get(station_key(), {})
	if kept is Dictionary:
		system.restore(kept)
	system.mounted = _drives
	system.printer = _print
	_lines.assign([""])
	_type_out(system.screen())
	_finish_typing()


func _make_interface() -> Control:
	_face = Face.new()
	_face.size = pixels
	return _face


## A tube's face bulges toward you.
func _tube() -> ArrayMesh:
	const ACROSS := 18
	const UP := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_glass)
	for j: int in UP + 1:
		for i: int in ACROSS + 1:
			var at := Vector2(float(i) / ACROSS, float(j) / UP)
			var from_middle := at * 2.0 - Vector2.ONE
			tool.set_uv(at)
			tool.set_normal(Vector3(from_middle.x * BULGE * 2.0 / screen_size.x * 2.0, -from_middle.y * BULGE * 2.0 / screen_size.y * 2.0, 1.0).normalized())
			tool.add_vertex(Vector3((at.x - 0.5) * screen_size.x, (0.5 - at.y) * screen_size.y, -BULGE * from_middle.length_squared() / 2.0))
	for j: int in UP:
		for i: int in ACROSS:
			var a := j * (ACROSS + 1) + i
			for corner: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	return tool.commit()


func _begin() -> void:
	_seconds = 0.0
	_held_key = KEY_NONE
	var carried := Hands.carried(self)
	system.story.context = {
		"glow": "green" if tint.g > tint.r else "amber", "name": system.user, "minutes": 0,
		"floor": 27 if station_key().begins_with("27/") else 26,
		"carrying": "a " + carried.title.to_lower() if carried != null else "",
	}
	_refresh() # What is on the drives may have changed.


func _finish() -> void:
	_store()


func _refresh() -> void:
	if system.page in ["tapes", "tape"] and _waiting.is_empty() and _typed.is_empty():
		_lines.assign([""])
		_type_out(system.screen())


func _store() -> void:
	Save.section("stations")[station_key()] = system.capture()


func _station_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.echo and key.keycode != _held_key: # Still down from walking up here.
		return
	_held_key = key.keycode
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	if not key.echo:
		_click(key)
	_since = 0
	if _more:
		_more = false
		_draw_words()
		return
	if not _waiting.is_empty(): # Impatience is allowed.
		_finish_typing()
		if _more:
			return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_enter()
		KEY_BACKSPACE:
			if _caret > 0:
				_typed = _typed.erase(_caret - 1)
				_caret -= 1
		KEY_DELETE:
			_typed = _typed.erase(_caret) if _caret < _typed.length() else _typed
		KEY_LEFT:
			_caret = maxi(_caret - 1, 0)
		KEY_RIGHT:
			_caret = mini(_caret + 1, _typed.length())
		KEY_HOME:
			_caret = 0
		KEY_END:
			_caret = _typed.length()
		KEY_UP, KEY_DOWN:
			_recall(-1 if key.keycode == KEY_UP else 1)
		_:
			var letter := char(key.unicode) if key.unicode >= 32 and key.unicode != 127 else ""
			if not letter.is_empty() and _typed.length() < LONGEST:
				_typed = _typed.insert(_caret, letter)
				_caret += 1
	_draw_words()


func _click(key: InputEventKey) -> void:
	var is_enter := key.keycode in [KEY_ENTER, KEY_KP_ENTER]
	Sounds.play(self, "office80_term_return" if is_enter else "office80_term_key", Vector3(0, -0.18, 0.16), -13.0, randf_range(0.92, 1.08))
	key_pressed.emit(OS.get_keycode_string(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode))


func _recall(step: int) -> void:
	_back = clampi(_back + step, 0, _past.size())
	_typed = _past[_back] if _back < _past.size() else ""
	_caret = _typed.length()


func _enter() -> void:
	var line := _typed
	_typed = ""
	_caret = 0
	_seconds = maxf(_seconds, 0.0)
	system.story.context["minutes"] = int(_seconds / 60.0)
	var asked := _wrapped(system.prompt() + ("*".repeat(line.length()) if system.hides else line))
	if not line.strip_edges().is_empty() and not system.hides:
		_past.append(line)
		if _past.size() > 30:
			_past.pop_front()
	_back = _past.size()
	if system.page == "story" and not _lines[-1].is_empty():
		_lines.append("")
	_lines.append_array(asked)
	var answer := system.enter(line)
	if system.wipes:
		_lines.assign([""])
	else:
		_lines.append("")
	if answer.begins_with("THAT IS") or answer.begins_with("THERE IS NO") or answer.contains("NOT ON THE MENU"):
		Sounds.play(self, "office80_term_beep", Vector3.ZERO, -16.0)
	_type_out(answer)
	_store()


func _type_out(words: String) -> void:
	_waiting = "\n".join(_wrapped(words))
	_since = 0
	_budget = 0.0
	_draw_words()


static func _wrapped(words: String) -> PackedStringArray:
	var found := PackedStringArray()
	for line: String in words.split("\n"):
		var indent := line.length() - line.lstrip(" ").length()
		while line.length() > COLUMNS:
			var cut := line.rfind(" ", COLUMNS)
			if cut <= indent:
				cut = COLUMNS
			found.append(line.left(cut))
			line = " ".repeat(mini(indent, 20)) + line.substr(cut).lstrip(" ")
		found.append(line)
	return found


func _process(delta: float) -> void:
	if player != null:
		_seconds += delta
	if _waiting.is_empty() or _more:
		return
	_budget += delta * LETTERS_PER_SECOND
	var changed := false
	while _budget >= 1.0 and not _waiting.is_empty() and not _more:
		_reveal()
		changed = true
	if changed:
		_draw_words()


func _finish_typing() -> void:
	while not _waiting.is_empty() and not _more:
		_reveal()
	_draw_words()


## Shows the next few letters, and stops when the screen is full of new lines.
func _reveal() -> void:
	var end := _waiting.find("\n")
	if end == 0:
		_waiting = _waiting.substr(1)
		_lines.append("")
		_since += 1
		_budget -= 8.0
		_more = _since >= ROWS - 2 and player != null
		return
	var count := clampi(int(_budget) if _budget >= 1.0 else 8, 1, end if end > 0 else _waiting.length())
	_lines[-1] += _waiting.left(count)
	_waiting = _waiting.substr(count)
	_budget -= count


func _draw_words() -> void:
	var shown: Array[String] = _lines.slice(-200)
	_lines = shown.duplicate()
	var caret := Vector2i(-1, -1)
	if _more:
		shown.append("-- MORE --")
	elif _waiting.is_empty():
		var start := system.prompt()
		var asked := start + ("*".repeat(_typed.length()) if system.hides else _typed)
		if not shown[-1].is_empty() and system.page == "story":
			shown.append("")
		# The line is cut at the edge, not between words, as such screens did.
		var at := start.length() + _caret
		var first := shown.size()
		while asked.length() >= COLUMNS:
			shown.append(asked.left(COLUMNS))
			asked = asked.substr(COLUMNS)
		shown.append(asked)
		caret = Vector2i(at % COLUMNS, first + floori(float(at) / COLUMNS))
	var cut := maxi(shown.size() - ROWS, 0)
	_face.lines = shown.slice(cut)
	_face.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var place := Vector4.ZERO
	if caret.x >= 0:
		var corner := Vector2(EDGE + Vector2i(caret.x, caret.y - cut) * CELL) + Vector2(1, 4)
		var whole := Vector2(pixels)
		place = Vector4(corner.x / whole.x, corner.y / whole.y, (CELL.x - 2) / whole.x, (CELL.y - 6) / whole.y)
	_glass.set_shader_parameter(&"cursor", place)


# The rest of the computer room

func _drives() -> Array:
	var found: Array = []
	for drive: Node in get_tree().get_nodes_in_group(&"office80_tape_drives"):
		found.append(["DRIVE %d" % int(drive.get(&"number")), drive.call(&"ready_reel")])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found


func _print(sheet: Dictionary) -> bool:
	for printer: Node in get_tree().get_nodes_in_group(&"office80_line_printers"):
		if printer.call(&"print_sheet", sheet):
			return true
	return false


## The words now on the screen, for tests.
func text() -> String:
	return "\n".join(_face.lines)


class Face extends Control:
	var lines: Array[String] = []
	var _font := FontVariation.new()

	func _init() -> void:
		_font.base_font = Lettering.font("terminal")
		# Joined letters, such as "fl", would break the columns.
		_font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("liga"): 0}

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		for i: int in lines.size():
			var at := Vector2(EDGE.x, EDGE.y + i * CELL.y + _font.get_ascent(POINTS))
			draw_string(_font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS, Color.WHITE)
