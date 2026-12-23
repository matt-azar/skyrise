extends Prop
## The "Today" board: split flaps that riffle to the next page when asked, or
## by themselves now and then.

const DOTS := Vector2(1440, 976)
const ROWS := 9
const COLUMNS := 26
const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:.-"
## Each row is what stands on the left and on the right.
const PAGES: Array[Array] = [
	[["10:30  REEF", "BREAKFAST"], ["11:30  HARBOR", "SHRIMP"], [" 1:00  OCEAN", "SQUID"], [" 2:30  THE DEN", "BY REQUEST"], [" 3:45  HOLDFAST", "SHRIMP"], [" 4:15  YOU", "SOMETHING"], ["", ""], ["THE WELL", "OPEN"], ["EXHIBIT 9", "RESTING"]],
	[["SURFACE", "0 M"], ["SHALLOWS", "1 M"], ["HARBOR", "5 M"], ["REEF", "10 M"], ["HOLDFAST", "30 M"], ["TWILIGHT", "200 M"], ["MIDNIGHT", "1000 M"], ["THE WELL", "OPEN"], ["BELOW THE WELL", "OPEN"]],
	[["WATER", "GOOD"], ["VISIBILITY", "GOOD"], ["TIDE", "RISING"], ["KEEPERS ON DUTY", "0"], ["ANIMALS ON SHOW", "24"], ["ANIMALS COUNTED", "25"], ["", ""], ["THE WELL", "OPEN"], ["LAST WAY UP", "ASK AT DESK"]],
]

var _page := 0
var _paper: StandardMaterial3D
var _sheet: SubViewport
var _view: Control
var _left := 0.0
var _fresh := 4 # Frames to draw again: letters used for the first time come out as blocks.
var _tick := 0.0
var _wait := 60.0


func _ready() -> void:
	words("TODAY", 0.11, Vector3(0, 0.64, 0.068), Color("2a1a08"), "deco")
	_paper = ShopPrint.paper(0.55, 0.5)
	_paper.emission_energy_multiplier = 0.55
	var face := ShopKit.sheet(Vector2(1.48, 1.003), _paper)
	face.position = Vector3(0, 0, 0.078)
	add_child(face)
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(DOTS)
	_sheet.disable_3d = true
	_view = ShopPrint.page(DOTS, Color("0c1514"), _draw_board)
	_sheet.add_child(_view)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_paper.albedo_texture = _sheet.get_texture()
	_paper.emission_texture = _sheet.get_texture()
	handle("Turn the board", Vector3(1.5, 1.05, 0.06), Vector3(0, 0, 0.09), func(_player: Player) -> void: _flip())


func _flip() -> void:
	if _left > 0.0:
		return
	_page = (_page + 1) % PAGES.size()
	_left = 1.35
	_wait = randf_range(70.0, 130.0)
	sound("aquarium_flap", Vector3(0, 0, 0.1), -5.0)


func _process(delta: float) -> void:
	if _fresh > 0:
		_fresh -= 1
		_view.queue_redraw()
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _left <= 0.0:
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_squared_to(global_position) < 60.0:
			_wait -= delta
			if _wait <= 0.0:
				_flip()
		return
	_left -= delta
	_tick -= delta
	if _tick <= 0.0 or _left <= 0.0:
		_tick = 0.05
		_view.queue_redraw()
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## The letter in a cell, which may still be turning.
func _letter(row: int, column: int) -> String:
	var words_here: Array = PAGES[_page][row]
	var line := String(words_here[0]) + String(words_here[1]).lpad(COLUMNS - String(words_here[0]).length())
	var wanted := line[column] if column < line.length() else " "
	var settled := 1.35 * (1.0 - (column / float(COLUMNS)) * 0.55 - row * 0.045)
	return wanted if _left < settled - 0.55 or _left <= 0.0 else LETTERS[randi() % LETTERS.length()]


func _draw_board(on: Control) -> void:
	var cell := Vector2(DOTS.x / (COLUMNS + 1.0), DOTS.y / (ROWS + 0.4))
	var face := Lettering.font("typed")
	for row: int in ROWS:
		for column: int in COLUMNS:
			var at := Vector2((column + 0.5) * cell.x, (row + 0.2) * cell.y)
			var box_here := Rect2(at + Vector2(2, 5), cell - Vector2(4, 10))
			on.draw_rect(box_here, Color("1b2a28"))
			on.draw_rect(Rect2(box_here.position, Vector2(box_here.size.x, box_here.size.y / 2.0)), Color("22332f"))
			var letter := _letter(row, column)
			if letter != " ":
				var points := 74
				var wide := face.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
				var tint := Color("f2ead0") if column > 6 or _page > 0 else Color("e8bd62")
				on.draw_string(face, at + Vector2((cell.x - wide) / 2.0, cell.y / 2.0 + 25.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)
			on.draw_line(at + Vector2(2, cell.y / 2.0), at + Vector2(cell.x - 2, cell.y / 2.0), Color("0a1110"), 3.0)
