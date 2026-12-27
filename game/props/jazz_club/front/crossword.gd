class_name LullFrontCrossword
extends Prop
## Dolly's crossword on the counter, half done. It can be finished with the keyboard.
## The origin is the middle of the page, lying down, with its top toward -Z.

const PAGE := Vector2(0.24, 0.3)
const PIXELS := Vector2i(720, 900)
const CELL := 60.0
## Word, column, row, and whether it runs down. They cross where the letters agree.
const WORDS: Array[Array] = [
	["STITCH", 0, 3, false, "A single loop of thread (6)"], ["TENOR", 1, 3, true, "A saxophone, or a high male voice (5)"], ["HAT", 5, 3, true, "It has a brim and a crown (3)"],
	["TULLE", 5, 5, false, "Net used for veils (5)"], ["LULL", 7, 2, true, "A quiet spell (4)"], ["RIFF", 1, 7, false, "A short repeated phrase in jazz (4)"],
]
const INK := Color("2a3a7a")

var letters: Dictionary[Vector2i, String] = {}
var done := false

var _cells: Dictionary[Vector2i, String] = {}
var _station: PropStation
var _page: SubViewport
var _board: Control
var _at := Vector2i(0, 3)
var _down := false


func _ready() -> void:
	remember()
	for word: Array in WORDS:
		for i: int in String(word[0]).length():
			_cells[_cell(word, i)] = String(word[0])[i]
	for i: int in 5: # What Dolly has already.
		letters[_cell(WORDS[1], i)] = "TENOR"[i]
	_page = SubViewport.new()
	_page.size = PIXELS
	_page.disable_3d = true
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_page)
	_board = Control.new()
	_board.size = PIXELS
	_board.draw.connect(_draw_page)
	_page.add_child(_board)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _page.get_texture()
	material.roughness = 0.9
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh := QuadMesh.new()
	mesh.size = PAGE
	mesh.material = material
	part(mesh, Vector3(0, 0.005, 0)).rotation.x = -PI / 2.0
	tube([Vector3(0.135, 0.006, 0.09), Vector3(0.15, 0.006, -0.07)], 0.0035, "#c7a052 r0.5")
	_station = station("Finish the crossword", "Type      Arrows  Move      [Space]  Across or down", Vector3(PAGE.x, 0.05, PAGE.y), Vector3(0, 0.02, 0), Vector3(0, 0.4, 0.04), Vector3(0, 0, 0.0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_pressed)
	_station.began.connect(_redraw)
	_station.finished.connect(_redraw)


func _cell(word: Array, i: int) -> Vector2i:
	return Vector2i(int(word[1]) + (0 if word[3] else i), int(word[2]) + (i if word[3] else 0))


func _pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.physical_keycode:
		KEY_LEFT: _move(Vector2i.LEFT)
		KEY_RIGHT: _move(Vector2i.RIGHT)
		KEY_UP: _move(Vector2i.UP)
		KEY_DOWN: _move(Vector2i.DOWN)
		KEY_SPACE: _down = not _down
		KEY_BACKSPACE:
			if done:
				return
			letters.erase(_at)
			_move(-_way())
		_:
			var code := key.physical_keycode if key.unicode == 0 else String.chr(key.unicode).to_upper().unicode_at(0)
			if code >= KEY_A and code <= KEY_Z:
				write(char(code))
	_turn_to_word()
	_redraw()


## Which of WORDS runs through a square that way, or -1.
func _word_at(cell: Vector2i, down: bool) -> int:
	for i: int in WORDS.size():
		if bool(WORDS[i][3]) == down:
			for j: int in String(WORDS[i][0]).length():
				if _cell(WORDS[i], j) == cell:
					return i
	return -1


## Writes the other way where no word runs this way.
func _turn_to_word() -> void:
	if _word_at(_at, _down) < 0:
		_down = not _down


func _way() -> Vector2i:
	return Vector2i.DOWN if _down else Vector2i.RIGHT


## Goes to the next square that way, across the gaps.
func _move(way: Vector2i) -> void:
	for i: int in range(1, 10):
		if _cells.has(_at + way * i):
			_at += way * i
			return


func write(letter: String) -> void:
	if done:
		return
	letters[_at] = letter
	sound("page", Vector3.ZERO, -20.0, 2.0)
	if _cells.has(_at + _way()):
		_at += _way()
	var wrong := 0
	for cell: Vector2i in _cells:
		if not letters.has(cell):
			return
		if letters[cell] != _cells[cell]:
			wrong += 1
	if wrong > 0:
		Captions.say(self, "One letter is wrong." if wrong == 1 else "%d letters are wrong." % wrong)
		return
	done = true
	Captions.say(self, "The crossword is finished.")
	fact("jazz_front_crossword")


func _redraw() -> void:
	_board.queue_redraw()
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_page() -> void:
	var print_ink := Color("26231f")
	_board.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("d9cfb6"))
	_board.draw_string(Lettering.font("serif_bold"), Vector2(40, 74), "THE LATE CROSSWORD", HORIZONTAL_ALIGNMENT_CENTER, 640, 40, print_ink)
	_board.draw_line(Vector2(40, 92), Vector2(680, 92), print_ink, 3)
	var corner := Vector2(60, 20)
	var hand := Lettering.font("hand")
	var word_here := _word_at(_at, _down) if _station != null and _station.in_use() else -1
	for cell: Vector2i in _cells:
		var square := Rect2(corner + Vector2(cell) * CELL, Vector2.ONE * CELL)
		var here := _station != null and _station.in_use() and cell == _at
		_board.draw_rect(square, Color("e0895a") if here else Color("e6bf82") if word_here >= 0 and _word_at(cell, _down) == word_here else Color("f0e9d6"))
		_board.draw_rect(square, print_ink, false, 3)
		if letters.has(cell):
			_board.draw_string(hand, square.position + Vector2(0, CELL * 0.8), letters[cell], HORIZONTAL_ALIGNMENT_CENTER, CELL, 52, INK if letters[cell] == _cells[cell] or not done else print_ink)
	var small := Lettering.font("sign")
	var text := Lettering.font("serif")
	var across := 0
	for i: int in WORDS.size():
		var word: Array = WORDS[i]
		var first := _cell(word, 0)
		var shift := Vector2(4, 16) if not word[3] else Vector2(CELL - 18, 16)
		_board.draw_string(small, corner + Vector2(first) * CELL + shift, str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, print_ink)
		if i == word_here:
			_board.draw_rect(Rect2(40, 562 + across * 44, 656, 40), Color("e6bf82"))
		_board.draw_string(text, Vector2(48, 590 + across * 44), "%d %s. %s" % [i + 1, "Down" if word[3] else "Across", word[4]], HORIZONTAL_ALIGNMENT_LEFT, 640, 28, print_ink)
		across += 1
	_board.draw_string(hand, Vector2(330, 160), "ask Hatch", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, INK)


func capture() -> Dictionary:
	var kept := {}
	for cell: Vector2i in letters:
		kept["%d,%d" % [cell.x, cell.y]] = letters[cell]
	return {"letters": kept, "done": done}


func restore(state: Dictionary) -> void:
	letters.clear()
	var kept: Dictionary = state.get("letters", {})
	for id: String in kept:
		letters[Vector2i(id.get_slice(",", 0).to_int(), id.get_slice(",", 1).to_int())] = String(kept[id])
	done = bool(state.get("done", false))
	_redraw()
