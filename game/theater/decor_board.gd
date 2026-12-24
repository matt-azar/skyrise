class_name DecorBoard
extends Prop
## The show-time board: white letters pushed into black felt. The player can
## set the lines to say anything.

const PIXELS := Vector2i(1000, 1240)
const FACE := Vector2(0.75, 0.93)
const MIDDLE := 1.6
const LONGEST := 22
const ALLOWED := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?&'-:$"
const FIRST: Array[String] = [
	"MATINEE           2:15", "EARLY SHOW        5:30", "EVENING SHOW      8:10", "LAST SHOW        11:40", "", "TONIGHT", "THE HAUNTED HOUSE", "A TRIP TO THE MOON",
]

var lines: Array[String] = []
var line := 0

var _station: PropStation
var _sheet: ManagerSheet
var _blink := 0.0
var _caret := false


func _ready() -> void:
	lines = FIRST.duplicate()
	remember()
	var parts := pivot(Vector3.ZERO)
	DecorParts.frame(self, parts, Vector3(0, MIDDLE, 0), FACE, 0.055, "walnut")
	DecorParts.lamp(self, parts, Vector3(0, MIDDLE + FACE.y / 2.0 + 0.055, 0), 0.5)
	# A tray of spare letters along the bottom.
	box(Vector3(0.62, 0.012, 0.09), Vector3(0, 1.055, 0.045), "walnut", parts)
	box(Vector3(0.62, 0.03, 0.01), Vector3(0, 1.067, 0.09), "brass", parts)
	for i: int in 16:
		var letter := box(Vector3(0.018, 0.004, 0.028), Vector3(-0.28 + i * 0.037, 1.064, 0.04 + sin(i * 7.1) * 0.018), "#efe6cf r0.5", parts)
		letter.rotation.y = sin(i * 12.9) * 1.4
	DecorParts.merge(parts)
	_sheet = ManagerSheet.new(PIXELS, _draw_felt, 0.8)
	add_child(_sheet)
	var quad := QuadMesh.new()
	quad.size = FACE
	quad.material = _sheet.material(0.95, 0.4)
	part(quad, Vector3(0, MIDDLE, 0.022))
	_station = station("Change the letters", "Type to set letters      [Enter] [Up] [Down]  Next line      [Backspace]  Take one off",
			Vector3(FACE.x + 0.1, FACE.y + 0.2, 0.12), Vector3(0, MIDDLE - 0.04, 0.06), Vector3(0, MIDDLE - 0.02, 1.3), Vector3(0, MIDDLE - 0.02, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _show_caret(true))
	_station.finished.connect(func() -> void: _show_caret(false))
	Blocks.light_from_probes(self)


func capture() -> Array:
	return Array(lines)


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == lines.size():
		for i: int in lines.size():
			lines[i] = String(state[i]).left(LONGEST)
		_sheet.redraw()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_DOWN, KEY_TAB:
			line = posmod(line + 1, lines.size())
		KEY_UP:
			line = posmod(line - 1, lines.size())
		KEY_BACKSPACE:
			if not lines[line].is_empty():
				lines[line] = lines[line].left(-1)
				sound("tile", Vector3(0, MIDDLE, 0), -12.0, 0.8)
		_:
			if key.unicode == 0:
				return
			var letter := String.chr(key.unicode).to_upper()
			if ALLOWED.contains(letter) and lines[line].length() < LONGEST:
				lines[line] += letter
				if letter != " ":
					sound("tile", Vector3(0, MIDDLE, 0), -10.0, randf_range(1.0, 1.15))
	_blink = 0.0
	_show_caret(true)


func _process(delta: float) -> void:
	if _station.in_use():
		_blink += delta
		if _caret != (fmod(_blink, 0.9) < 0.5):
			_show_caret(not _caret)


func _show_caret(on: bool) -> void:
	_caret = on
	_sheet.redraw()


func _draw_felt(on: Control) -> void:
	const STEP := 40.0 # One place for a letter.
	on.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color(0.035, 0.03, 0.034))
	for i: int in 62: # Grooves in the felt.
		on.draw_rect(Rect2(0, i * 20.0, PIXELS.x, 5), Color(0.012, 0.01, 0.012))
		on.draw_rect(Rect2(0, i * 20.0 + 5, PIXELS.x, 2), Color(0.075, 0.066, 0.07))
	var gold := Color(0.86, 0.66, 0.32)
	ManagerSheet.text(on, "THE HALCYON", Vector2(500, 142), "deco", 118, gold, HORIZONTAL_ALIGNMENT_CENTER, 960)
	for side: float in [-1.0, 1.0]:
		on.draw_rect(Rect2(500 + side * 270 - 170, 204, 340, 5), gold)
	ManagerSheet.text(on, "SHOW TIMES", Vector2(500, 222), "sign", 42, gold, HORIZONTAL_ALIGNMENT_CENTER, 300)
	var font := Lettering.font("sign")
	for row: int in lines.size():
		var y := 338.0 + row * 112
		var text := lines[row]
		for i: int in text.length():
			if text[i] == " ":
				continue
			var chance := (text[i] + str(i * 7 + row)).hash()
			var wide := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
			on.draw_set_transform(Vector2(80 + i * STEP, y + (chance % 5) - 2), deg_to_rad((chance / 7 % 100) / 100.0 * 5.0 - 2.5))
			on.draw_string(font, Vector2(-wide / 2.0 + 3, 4), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 74, Color(0, 0, 0, 0.8))
			on.draw_string(font, Vector2(-wide / 2.0, 0), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 74, Color(0.94, 0.9, 0.8))
			on.draw_set_transform(Vector2.ZERO)
		if _caret and row == line:
			on.draw_rect(Rect2(60 + minf(text.length(), LONGEST) * STEP, y + 10, 34, 6), gold)
