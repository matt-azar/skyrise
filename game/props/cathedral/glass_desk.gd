class_name CathedralGlassDesk
extends Control
## What is on the light table: the window on the left, and the glass and tools beside it.

signal wanted(what: StringName) ## "set_in"
signal sounded(id: String)

enum { GLASS, CUT, PAINT }

const SIZE := Vector2(1280, 880)
const INK := Color("33302a")
const TOOLS: Array[String] = ["Lay glass", "Cut", "Paint"]
const TIPS: Array[String] = ["Choose a glass, then click a piece. Right click lifts it out.", "Drag a line across a piece to cut it in two.", "Hold the button and draw with brown paint."]
const COLUMNS := 6
const SWATCH := Vector2(92, 72)
const PALETTE := Vector2(640, 196)
const MOST_UNDO := 60
const MOST_STROKES := 400

var design := CathedralGlassDesign.new()
var tool := GLASS
var glass := 0

var _buttons: Dictionary[StringName, Rect2] = {}
var _pressed := false
var _from := Vector2.ZERO
var _past: Array[Dictionary] = []
var _over := &""
var _sheet: Texture2D
var _said := ""


func _init() -> void:
	size = SIZE
	design.size = CathedralGlassDesign.window_size() * (820.0 / CathedralGlassDesign.window_size().y)
	design.position = Vector2(40, 30)
	add_child(design)
	_sheet = load(CathedralGlassDesign.SHEET)
	_buttons = {
		&"before": Rect2(640, 56, 56, 56), &"after": Rect2(1184, 56, 56, 56),
		&"tool0": Rect2(640, 500, 190, 62), &"tool1": Rect2(845, 500, 190, 62), &"tool2": Rect2(1050, 500, 190, 62),
		&"undo": Rect2(640, 634, 190, 58), &"rest": Rect2(845, 634, 190, 58), &"ines": Rect2(1050, 634, 190, 58),
		&"set_in": Rect2(640, 752, 600, 84),
	}


func start(which: int) -> void:
	design.start(which)
	_past.clear()
	_said = ""
	queue_redraw()


func say(text: String) -> void:
	_said = text
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_move(motion.position)
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			press(button.position)
		else:
			release(button.position)
	elif button != null and button.button_index == MOUSE_BUTTON_RIGHT and button.pressed and _on_window(button.position):
		_remember()
		if design.fill(_at(button.position), CathedralGlassDesign.NO_GLASS):
			sounded.emit("cathedral_glass_tap")


func _on_window(at: Vector2) -> bool:
	return Rect2(design.position, design.size).has_point(at)


func _at(point: Vector2) -> Vector2:
	return design.to_window(point - design.position)


func _move(at: Vector2) -> void:
	var over := &""
	for id: StringName in _buttons:
		if _buttons[id].has_point(at):
			over = id
	if over != _over:
		_over = over
		queue_redraw()
	var piece := design.piece_at(_at(at)) if _on_window(at) and tool == GLASS else -1
	if piece != design.hovered:
		design.hovered = piece
		design.queue_redraw()
	if not _pressed:
		return
	if tool == GLASS and piece >= 0 and design.fills[piece] != glass:
		design.fill(_at(at), glass)
		sounded.emit("cathedral_glass_tap")
		queue_redraw()
	elif tool == CUT:
		design.ruler = PackedVector2Array([_from, _at(at)])
		design.queue_redraw()
	elif tool == PAINT and _on_window(at) and not design.strokes.is_empty():
		var line := design.strokes[-1]
		if line.size() < 200 and line[-1].distance_to(_at(at)) > 0.006:
			line.append(_at(at))
			design.strokes[-1] = line
			design.queue_redraw()


func press(at: Vector2) -> void:
	if _on_window(at):
		_pressed = true
		_from = _at(at)
		if tool == GLASS:
			_remember()
			if design.fill(_from, glass):
				sounded.emit("cathedral_glass_tap")
		elif tool == PAINT and design.strokes.size() < MOST_STROKES:
			_remember()
			design.strokes.append(PackedVector2Array([_from]))
			sounded.emit("cathedral_glass_brush")
		queue_redraw()
		return
	for i: int in CathedralGlassDesign.GLASS.size():
		if _swatch(i).has_point(at):
			glass = i
			tool = GLASS
			sounded.emit("cathedral_glass_slide")
			queue_redraw()
			return
	for id: StringName in _buttons:
		if _buttons[id].has_point(at):
			_press_button(id)
			return


func release(at: Vector2) -> void:
	if not _pressed:
		return
	_pressed = false
	if tool == CUT:
		design.ruler.clear()
		_remember()
		if design.cut(_from, _at(at)):
			sounded.emit("cathedral_glass_snap")
			say("")
		else:
			_past.pop_back()
			say("That line misses the glass.")
		design.queue_redraw()


func _press_button(id: StringName) -> void:
	_said = ""
	match id:
		&"before", &"after":
			start(design.cartoon + (1 if id == &"after" else -1))
			sounded.emit("page")
		&"tool0", &"tool1", &"tool2":
			tool = int(String(id).right(1))
			sounded.emit("cathedral_glass_tap")
		&"undo":
			if not _past.is_empty():
				design.restore(_past.pop_back())
				sounded.emit("cathedral_glass_tap")
		&"rest":
			_remember()
			if design.fill_rest(glass) > 0:
				sounded.emit("cathedral_glass_slide")
		&"ines":
			_remember()
			design.use_suggested()
			sounded.emit("cathedral_glass_slide")
		&"set_in":
			wanted.emit(&"set_in")
	queue_redraw()


func _remember() -> void:
	_past.append(design.capture())
	if _past.size() > MOST_UNDO:
		_past.pop_front()


func _swatch(i: int) -> Rect2:
	return Rect2(PALETTE + Vector2(i % COLUMNS * 102, i / COLUMNS * 84), SWATCH)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("efe9d6"))
	draw_rect(Rect2(610, 0, 670, SIZE.y), Color("d9ceb0"))
	draw_rect(Rect2(610, 0, 3, SIZE.y), Color("8a7a58"))
	draw_rect(Rect2(design.position - Vector2(8, 8), design.size + Vector2(16, 16)), Color("8d949c"))
	_words(design.title(), Rect2(700, 56, 480, 56), 38, "serif_bold")
	_words("Glass:  " + CathedralGlassDesign.NAMES[glass], Rect2(640, 138, 600, 44), 28, "serif", HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in CathedralGlassDesign.GLASS.size():
		var spot := _swatch(i)
		var chosen := i == glass and tool == GLASS
		draw_rect(spot.grow(6 if chosen else 2), Color("f7e7a4") if chosen else Color("4a463e"))
		draw_texture_rect_region(_sheet, spot, Rect2(i * 20, i * 12, 184, 144), CathedralGlassDesign.color_of(i) * 1.2)
	for i: int in 3:
		_button(StringName("tool%d" % i), TOOLS[i], tool == i)
	_words(_said if not _said.is_empty() else TIPS[tool], Rect2(640, 574, 600, 44), 24, "serif_italic")
	_button(&"before", "<")
	_button(&"after", ">")
	_button(&"undo", "Undo")
	_button(&"rest", "Fill the rest")
	_button(&"ines", "Suggested colors")
	_button(&"set_in", "Lead it up and put it in", true)
	_words("%d of %d pieces have glass" % [design.colored(), design.pieces.size()], Rect2(640, 704, 600, 40), 22, "serif")


func _button(id: StringName, text: String, strong := false) -> void:
	var spot := _buttons[id]
	draw_rect(spot, Color("24408f") if strong else Color("b9a97f") if id != _over else Color("cdbf98"))
	draw_rect(spot, Color("f0d98a") if id == _over else Color("5a4d34"), false, 3.0)
	_words(text, spot, 27, "serif_bold", HORIZONTAL_ALIGNMENT_CENTER, Color("f4ecd4") if strong else INK)


func _words(text: String, spot: Rect2, points: int, font: String, align := HORIZONTAL_ALIGNMENT_CENTER, color := INK) -> void:
	var face := Lettering.font(font)
	draw_string(face, Vector2(spot.position.x, spot.get_center().y + points * 0.34), text, align, spot.size.x, points, color)
