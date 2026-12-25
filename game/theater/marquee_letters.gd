class_name MarqueeLetters
extends ActivityStation
## Setting the letters. Typing puts plastic letters on the three rails.

const KEY := "theater_marquee"
const FIRST: Array[String] = ["NOW SHOWING", "THE HAUNTED HOUSE", "LAST SHOW 11:40"]
const ALLOWED := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?&'-:$"
const LONGEST := 20
const PIXELS := Vector2(1320, 420)

var lines: Array[String] = []
var line := 0

var _viewport: SubViewport
var _board: Control
var _font := Lettering.font("sign") # Held, or its letters are freed between drawings.
var _blink := 0.0
var _caret := false


static func saved() -> Array[String]:
	var kept: Variant = Save.section("stations").get(KEY)
	var result: Array[String] = FIRST.duplicate()
	if kept is Array and (kept as Array).size() == FIRST.size():
		for i: int in FIRST.size():
			result[i] = String(kept[i])
	return result


func _init() -> void:
	super()
	prompt = "Change the letters"
	hint = "Type to set letters      [Enter] [Up] [Down]  Next line      [Backspace]  Take one off      [Esc]  Step away"


func _ready() -> void:
	lines = saved()
	Blocks.add_shape(self, "Shape", Vector3(1.0, 0.3, 0.3), Vector3.ZERO)
	view = Marker3D.new()
	add_child(view)
	view.position = Vector3(0, Marquee.MIDDLE - position.y - 0.35, 2.35)
	view.rotation.x = deg_to_rad(8)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(PIXELS)
	_viewport.disable_3d = true
	_viewport.msaa_2d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	_board = Control.new()
	_board.size = PIXELS
	_board.draw.connect(_draw_board)
	_viewport.add_child(_board)
	var face := StandardMaterial3D.new()
	face.albedo_color = Color(0.05, 0.05, 0.05)
	face.roughness = 0.35
	face.emission_enabled = true
	face.emission = Color.BLACK
	face.emission_texture = _viewport.get_texture()
	face.emission_energy_multiplier = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(Marquee.ACROSS, Marquee.TALL)
	quad.material = face
	Blocks.add_mesh(self, "Face", quad, Vector3(0, Marquee.MIDDLE - position.y, 0.0))


func _begin() -> void:
	line = 0
	_redraw()


func _finish() -> void:
	Save.section("stations")[KEY] = Array(lines)
	_caret = false
	_redraw()


func _station_input(event: InputEvent) -> void:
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
				Sounds.play(self, "tile", Vector3(0, 1, 0), -10.0, 0.8)
		_:
			if key.unicode == 0:
				return
			var letter := String.chr(key.unicode).to_upper()
			if ALLOWED.contains(letter) and lines[line].length() < LONGEST:
				lines[line] += letter
				if letter != " ":
					Sounds.play(self, "tile", Vector3(0, 1, 0), -8.0, randf_range(0.94, 1.08))
	_blink = 0.0
	_caret = true
	_redraw()


func _process(delta: float) -> void:
	if player == null:
		return
	_blink += delta
	if _caret != (fmod(_blink, 0.9) < 0.5):
		_caret = not _caret
		_redraw()


func _redraw() -> void:
	_board.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_board() -> void:
	const ROW := 140.0
	# Milky plastic with tubes behind it.
	for i: int in 42:
		var y := i * 10.0
		var tube := 0.5 + 0.5 * cos((y - ROW / 2.0) / ROW * TAU)
		_board.draw_rect(Rect2(0, y, PIXELS.x, 10), Color(0.93, 0.85, 0.66).lerp(Color(1.0, 0.95, 0.82), tube))
	for row: int in 3:
		for y: float in [row * ROW + 8, row * ROW + ROW - 14]:
			_board.draw_rect(Rect2(0, y, PIXELS.x, 6), Color(0.62, 0.52, 0.36))
			_board.draw_rect(Rect2(0, y + 6, PIXELS.x, 2), Color(0.35, 0.28, 0.18, 0.5))
	for row: int in lines.size():
		var text := lines[row]
		var widths := PackedFloat32Array()
		var total := 0.0
		for letter: String in text:
			var wide := 34.0 if letter == " " else _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 122).x + 9.0
			widths.append(wide)
			total += wide
		var squeeze := minf(1.0, (PIXELS.x - 50.0) / maxf(total, 1.0))
		var x := (PIXELS.x - total * squeeze) / 2.0
		for i: int in text.length():
			var chance := (text[i] + str(i) + str(row)).hash()
			if text[i] != " ":
				var middle := Vector2(x + widths[i] * squeeze / 2.0, row * ROW + ROW / 2.0 + (chance % 5) - 2)
				var tilt := deg_to_rad((chance % 100) / 100.0 * 2.6 - 1.3)
				# The clear card each letter is printed on.
				_board.draw_set_transform(middle, tilt, Vector2(squeeze, 1))
				_board.draw_rect(Rect2(-widths[i] / 2.0 + 1, -56, widths[i] - 2, 112), Color(0.45, 0.36, 0.2, 0.13))
				# The top rail gets the red set.
				var ink := Color(0.62, 0.07, 0.05) if row == 0 else Color(0.045, 0.035, 0.035)
				_board.draw_string(_font, Vector2(-widths[i] / 2.0 + 4.5, 43), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 122, ink)
				_board.draw_set_transform(Vector2.ZERO)
			x += widths[i] * squeeze
		if _caret and row == line:
			_board.draw_rect(Rect2(minf(x + 4, PIXELS.x - 14), row * ROW + 20, 8, ROW - 42), Color(0.62, 0.07, 0.05))
