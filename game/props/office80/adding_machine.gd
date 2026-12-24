extends Office80PaperProp
## The Corvane printing calculator. Every number goes onto a paper tape.
##
## The origin is where it rests on the desk.

const HINT := "[0-9] [+] [-] [*] [/]   [Enter] Equals   [T] Grand total   [C] Clear   [F3] Tear off the tape"
const WIDE := 0.057
const LONG := 0.27 # Paper the drawing covers.
const DOTS := Vector2i(256, 1212)
const PITCH := 0.0056
const SLOT := Vector3(0, 0.096, -0.0825)
const MOST_LINES := 44
const UNIT := 0.0208
const GREEN := Color("48ffb0")
const ROWS: Array = [
	["", "", "percent", "over", "feed"],
	["n7", "n8", "n9", "times", "total"],
	["n4", "n5", "n6", "minus", "clear"],
	["n1", "n2", "n3", "plus:2", "equals:2"],
	["n0", "n00", "point", "", ""],
]
const CODES: Dictionary[int, String] = {
	KEY_ENTER: "equals", KEY_KP_ENTER: "equals", KEY_EQUAL: "equals", KEY_KP_ADD: "plus", KEY_KP_SUBTRACT: "minus",
	KEY_MINUS: "minus", KEY_KP_MULTIPLY: "times", KEY_X: "times", KEY_KP_DIVIDE: "over", KEY_SLASH: "over",
	KEY_PERIOD: "point", KEY_COMMA: "point", KEY_KP_PERIOD: "point", KEY_C: "clear", KEY_DELETE: "clear", KEY_T: "total",
	KEY_BACKSPACE: "back", KEY_SPACE: "feed", KEY_F: "feed",
}
const TYPED: Dictionary[String, String] = {"+": "plus", "*": "times", "%": "percent", "-": "minus", "/": "over", "=": "equals", ".": "point", ",": "point"}

## Lines already on the tape when it is first found.
@export var tape: PackedStringArray = ["1,140 ", "1,140 +", "1,140 +", "-----------", "3,420 *", " ", "17 ", "1 -", "-----------", "16 *"]

var sums := Office80Tally.new()
var _station: PropStation
var _keys: Office80Keys
var _window: Office80Segments
var _strip: MeshInstance3D
var _drawing: SubViewport
var _writing: Control
var _ink: StandardMaterial3D
var _roll: Node3D
var _font := Lettering.font("terminal") # Kept, or its letters are gone before they are drawn.
var _lag := 0.0 # Paper still to come out, in meters.


func _ready() -> void:
	_build()
	_station = station("Use the calculator", HINT, Vector3(0.2, 0.07, 0.16), Vector3(0, 0.07, 0.06), Vector3(0, 0.4, 0.2), Vector3(0, 0.085, -0.016))
	_station.field_of_view = 45.0
	_station.pressed.connect(_key)
	_station.began.connect(func() -> void:
		sound("click", Vector3(0, 0.05, 0.1), -10.0)
		_show_total())
	_station.finished.connect(func() -> void: _keys.let_go())
	live_handle(func() -> String: return "Tear off the tape" if tape.size() > 1 else "",
			Vector3(0.09, 0.12, 0.08), Vector3(0, 0.165, -0.115), func(player: Player) -> void: tear(player))
	remember()
	_show_total()
	_redraw()
	set_process(false)


func capture() -> Dictionary:
	return {"tape": Array(tape), "sums": sums.capture()}


func restore(state: Dictionary) -> void:
	tape = PackedStringArray(state.tape)
	sums.restore(state.sums)
	_show_total()
	_redraw()


func press(id: String) -> void:
	_keys.press(id)
	if id == "feed":
		_print([" "])
		return
	sound("button", Vector3(0, 0.06, 0.05), -16.0, randf_range(1.15, 1.3))
	var printed := sums.press(id)
	_show_total()
	if printed.is_empty():
		return
	_print(printed)
	var remark := sums.remark()
	if id in ["equals", "total", "percent"] and not remark.is_empty():
		await pause(1.6)
		_print([" ", remark, " "])


func _key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo and key.keycode != KEY_BACKSPACE:
		return
	if key.keycode == KEY_F3:
		if tape.size() > 1:
			tear(_station.player)
		return
	var letter := String.chr(key.unicode) if key.unicode > 32 else ""
	if letter.length() == 1 and letter in "0123456789":
		press("n" + letter)
	elif TYPED.has(letter):
		press(TYPED[letter])
	else:
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			press("n%d" % (code - KEY_KP_0))
		elif CODES.has(code):
			press(CODES[code])


func _show_total() -> void:
	_window.show_text(sums.shown())


func _print(lines: PackedStringArray) -> void:
	for i: int in lines.size():
		tape.append(lines[i])
		get_tree().create_timer(i * 0.19, false).timeout.connect(
				sound.bind("office80_tally", SLOT, -11.0, randf_range(0.97, 1.04)))
	if tape.size() > MOST_LINES:
		tape = tape.slice(tape.size() - MOST_LINES)
	_lag = minf(_lag + PITCH * lines.size(), LONG * 0.5)
	_redraw()
	set_process(true)


func tear(player: Player) -> void:
	var blocks: Array = []
	for one: String in tape.slice(maxi(0, tape.size() - 21)):
		blocks.append({"text": one.lpad(13) if one != " " else " ", "points": 104})
	sound("crack", SLOT, -10.0, 1.5)
	tape = [" "]
	_lag = 0.0
	_redraw()
	Hands.of(player).take(Office80Sheets.hold({"name": "adding machine tape", "style": "terminal", "paper": "f0ecdd", "ink": "35305a",
			"size": [0.06, 0.24], "pages": [blocks]}))


func _process(delta: float) -> void:
	_lag = maxf(0.0, _lag - delta * PITCH / 0.19)
	_roll.rotation.x += delta * 0.9
	_bend()
	if _lag == 0.0:
		set_process(false)


func _redraw() -> void:
	_writing.queue_redraw()
	_drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	_bend()


func _draw_tape() -> void:
	_writing.draw_rect(Rect2(Vector2.ZERO, DOTS), Color("f0ecdd"))
	var pitch := PITCH / LONG * DOTS.y
	for i: int in tape.size():
		var y := DOTS.y - (tape.size() - 1 - i) * pitch - pitch * 0.28
		var ink := Color("35305a") if tape[i].is_empty() or tape[i][-1] != "-" or "--" in tape[i] else Color("a02a22")
		ink.a = 0.75 + (hash(i * 31 + tape[i].length()) % 25) / 100.0
		_writing.draw_string(_font, Vector2(10, y), tape[i], HORIZONTAL_ALIGNMENT_RIGHT, DOTS.x - 22, 32, ink)
	# Old rolls have a pink stripe near their end.
	_writing.draw_rect(Rect2(3, 0, 5, DOTS.y), Color(0.85, 0.35, 0.4, 0.35))


## The tape climbs out of the slot, then falls back and curls.
func _bend() -> void:
	var long := clampf(tape.size() * PITCH + 0.012 - _lag, 0.008, LONG - _lag - 0.001)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var angle := 0.24
	var at := SLOT
	var gone := 0.0
	var steps := ceili(long / 0.004)
	for i: int in steps + 1:
		for side: float in [-1.0, 1.0]:
			points.append(at + Vector3(side * WIDE / 2.0, 0, 0))
			normals.append(Vector3(0, sin(angle), cos(angle)))
			uvs.append(Vector2(0.5 + side * 0.5, 1.0 - (gone + _lag) / LONG))
		if i > 0:
			var a := i * 2
			indices.append_array(PackedInt32Array([a - 2, a, a - 1, a - 1, a, a + 1]))
		var step := long / steps
		gone += step
		# Stiff near the slot, then curling tighter toward the free end.
		angle += step * (2.0 if gone < 0.075 else lerpf(16.0, 42.0, clampf((gone - 0.075) / 0.19, 0.0, 1.0)))
		at += Vector3(0, cos(angle), -sin(angle)) * step
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := _strip.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _ink)


func _build() -> void:
	_drawing = SubViewport.new()
	_drawing.size = DOTS
	_drawing.disable_3d = true
	add_child(_drawing)
	_writing = Control.new()
	_writing.size = DOTS
	_writing.draw.connect(_draw_tape)
	_drawing.add_child(_writing)
	_ink = Office80Sheets.material_of(_drawing.get_texture())
	_strip = part(ArrayMesh.new(), Vector3.ZERO)
	_roll = pivot(Vector3(0, 0.103, -0.138))
	var outline: Array[Vector2] = [Vector2(0.006, -0.0285), Vector2(0.026, -0.0285), Vector2(0.026, 0.0285), Vector2(0.006, 0.0285), Vector2(0.006, -0.0285)]
	lathe(outline, Vector3.ZERO, "#ece6d4 r0.9", _roll).rotation.z = PI / 2.0
	cylinder(0.0055, 0.08, Vector3.ZERO, "chrome", _roll).rotation.z = PI / 2.0
	_window = Office80Segments.new(12, 0.0125, GREEN)
	add_child(_window)
	_window.position = Vector3(0, 0.0874, -0.0304)
	_window.rotation.x = -0.803
	var front := box(Vector3(0.158, 0.021, 0.0008), Vector3(0, 0.0884, -0.0294), "#50b090 r0.08 a0.12")
	front.rotation.x = -0.803
	var badge := words("Corvane", 0.0095, Vector3(-0.07, 0.0722, 0.0), Color("3a2c22"), "round")
	badge.rotation.x = -PI / 2.0 + 0.23
	words("1210 PD", 0.006, Vector3(0.076, 0.0722, 0.0), Color("6b5d49"), "sign").rotation.x = -PI / 2.0 + 0.23
	_keys = Office80Keys.new()
	add_child(_keys)
	for row: int in ROWS.size():
		for column: int in 5:
			var key: String = ROWS[row][column]
			if key.is_empty():
				continue
			var id := key.get_slice(":", 0)
			var tall := 2.0 if ":2" in key else 1.0
			var color := Color("d9cfb4") if id.begins_with("n") or id == "point" else Color("6b5d49")
			if id == "equals":
				color = Color("b5562a")
			elif id == "clear":
				color = Color("c79a34")
			var z := 0.0225 + (row + (tall - 1.0) / 2.0) * UNIT * 1.02
			var x := (column - 2) * UNIT * 1.14 + (0.007 if column > 2 else -0.004)
			_keys.add_key(id, Vector3(x, 0.0612 - (z - 0.0225) * 0.2338, z), Vector3(UNIT * 1.0, 0.0095, UNIT * (tall - 0.08) * 1.0), color, UNIT, 0.23)
	_keys.build()
