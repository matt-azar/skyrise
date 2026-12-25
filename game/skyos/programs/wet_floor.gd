extends SkyProgram
## A mine-finding game. Somebody mopped, and a few tiles are still wet. Dry
## tiles say how many wet ones touch them. Put a sign on every wet tile.

const SIZES := {"Small": [9, 8, 10], "Large": [15, 10, 26]} # Across, down, wet tiles.
const COUNTS: Array[String] = ["", "#8fc1e8", "#8fce9a", "#f3ac3f", "#e88b6f", "#e0634f", "#d183c9", "#ece6d8", "#ece6d8"]

enum State { WAITING, PLAYING, SLIPPED, DONE }

var state := State.WAITING
var across := 9
var down := 8
var wet_count := 10
var wet: Dictionary[int, bool] = {}
var opened: Dictionary[int, bool] = {}
var signs: Dictionary[int, bool] = {}

var _level := "Small"
var _cursor := -1
var _seconds := 0.0
var _face := Control.new()
var _words: Label
var _clock: Label


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	fill(column, 12)
	var top := strip()
	column.add_child(top)
	for level: String in SIZES:
		top.add_child(SkyLook.button(level, start.bind(level)))
	_words = SkyLook.label("", 23)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_words)
	_clock = SkyLook.label("0:00", 30, SkyLook.AMBER, "terminal")
	top.add_child(_clock)
	_face.name = "Tiles"
	_face.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_face.draw.connect(_paint)
	_face.gui_input.connect(_on_tiles)
	column.add_child(_face)
	column.add_child(SkyLook.label("Click to step, right-click for a sign.   Arrows, Enter and F work too.", 18, SkyLook.DIM, SkyLook.PLAIN))
	start(memory().get("level", "Small"))


func _take_keys() -> void:
	grab_focus()


func start(level: String) -> void:
	_level = level if SIZES.has(level) else "Small"
	memory()["level"] = _level
	across = SIZES[_level][0]
	down = SIZES[_level][1]
	wet_count = SIZES[_level][2]
	wet.clear()
	opened.clear()
	signs.clear()
	state = State.WAITING
	_seconds = 0.0
	_cursor = -1
	_clock.text = "0:00"
	_say()


## Steps on a tile. The first is always dry.
func step(tile: int) -> void:
	if state == State.SLIPPED or state == State.DONE or signs.has(tile):
		return
	if state == State.WAITING:
		_mop(tile)
		state = State.PLAYING
	if opened.has(tile):
		# On a number with all its signs out, this steps on the rest.
		var around := _around(tile)
		if around.filter(func(next: int) -> bool: return signs.has(next)).size() == touching(tile):
			for next: int in around:
				if not opened.has(next) and not signs.has(next):
					_open(next)
	else:
		_open(tile)
	if state == State.PLAYING and opened.size() == across * down - wet_count:
		state = State.DONE
		for wet_tile: int in wet:
			signs[wet_tile] = true
		var best := int(memory().get("best_" + _level, 0))
		if best == 0 or int(_seconds) < best:
			memory()["best_" + _level] = maxi(1, int(_seconds))
		os.sound("right", -14.0)
	_say()


func sign(tile: int) -> void:
	if opened.has(tile) or state == State.SLIPPED or state == State.DONE:
		return
	if not signs.erase(tile):
		signs[tile] = true
	_say()


func touching(tile: int) -> int:
	return _around(tile).filter(func(next: int) -> bool: return wet.has(next)).size()


func _process(delta: float) -> void:
	if state == State.PLAYING and window == os.active:
		_seconds += delta
		_clock.text = _time(int(_seconds))


func _mop(dry: int) -> void:
	var tiles: Array = range(across * down)
	tiles.shuffle()
	var kept_dry := _around(dry)
	kept_dry.append(dry)
	for tile: int in tiles:
		if wet.size() < wet_count and not tile in kept_dry:
			wet[tile] = true


func _open(tile: int) -> void:
	var edge: Array[int] = [tile]
	while not edge.is_empty():
		var next: int = edge.pop_back()
		if opened.has(next) or signs.has(next):
			continue
		opened[next] = true
		if wet.has(next):
			state = State.SLIPPED
			os.sound("splat", -10.0)
			return
		if touching(next) == 0:
			edge.append_array(_around(next))


func _around(tile: int) -> Array[int]:
	var found: Array[int] = []
	for y: int in range(maxi(0, tile / across - 1), mini(down, tile / across + 2)):
		for x: int in range(maxi(0, tile % across - 1), mini(across, tile % across + 2)):
			if y * across + x != tile:
				found.append(y * across + x)
	return found


func _say() -> void:
	match state:
		State.SLIPPED:
			_words.text = "You stepped on a wet tile."
		State.DONE:
			_words.text = "All wet tiles marked.  Best: " + _time(int(memory().get("best_" + _level, 0)))
		_:
			_words.text = "Signs left: %d" % (wet_count - signs.size())
	_face.queue_redraw()


func _time(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _tile_size() -> float:
	return floorf(minf(_face.size.x / across, _face.size.y / down))


func _corner() -> Vector2:
	return ((_face.size - Vector2(across, down) * _tile_size()) / 2.0).floor()


func _on_tiles(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	grab_focus()
	var spot := Vector2i((((event as InputEventMouseButton).position - _corner()) / _tile_size()).floor())
	if not Rect2i(0, 0, across, down).has_point(spot):
		return
	_cursor = -1
	if event.button_index == MOUSE_BUTTON_LEFT:
		step(spot.y * across + spot.x)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		sign(spot.y * across + spot.x)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var at := maxi(_cursor, 0)
	match (event as InputEventKey).keycode:
		KEY_LEFT:
			at -= 1 if at % across > 0 else 0
		KEY_RIGHT:
			at += 1 if at % across < across - 1 else 0
		KEY_UP:
			at -= across if at >= across else 0
		KEY_DOWN:
			at += across if at < across * (down - 1) else 0
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			step(at)
		KEY_F:
			sign(at)
		KEY_N:
			start(_level)
			at = -1
		_:
			return
	_cursor = at
	accept_event()
	_face.queue_redraw()


func _paint() -> void:
	var wide := _tile_size()
	for tile: int in across * down:
		var at := _corner() + Vector2(tile % across, tile / across) * wide
		var area := Rect2(at + Vector2.ONE, Vector2.ONE * (wide - 2))
		var is_open := opened.has(tile)
		var color := Color("16213a") if is_open else (Color("3a4d78") if (tile % across + tile / across) % 2 == 0 else Color("344670"))
		_face.draw_style_box(SkyLook.box(color, 4), area)
		if not is_open:
			_face.draw_rect(Rect2(area.position + Vector2(4, 2), Vector2(area.size.x - 8, 2)), Color(1, 1, 1, 0.1))
		var middle := area.get_center()
		if (is_open or state == State.SLIPPED) and wet.has(tile):
			for blot: Vector3 in [Vector3(0, 0.04, 0.27), Vector3(-0.2, 0.12, 0.15), Vector3(0.2, -0.08, 0.17)]:
				_face.draw_circle(middle + Vector2(blot.x, blot.y) * wide, blot.z * wide, Color("6fb4e0") if not is_open else SkyLook.RED, true, -1.0, true)
			_face.draw_circle(middle + Vector2(-0.07, -0.07) * wide, 0.05 * wide, Color(1, 1, 1, 0.7), true, -1.0, true)
		elif is_open:
			var count := touching(tile)
			if count > 0:
				var points := int(wide * 0.62)
				var text := str(count)
				SkyLook.write(_face, text, middle - Vector2(SkyLook.text_width(text, points) / 2.0, points * 0.6), wide, points, Color(COUNTS[count]))
		if signs.has(tile):
			var board := PackedVector2Array([middle + Vector2(-0.11, -0.3) * wide, middle + Vector2(0.11, -0.3) * wide,
					middle + Vector2(0.24, 0.3) * wide, middle + Vector2(-0.24, 0.3) * wide])
			_face.draw_colored_polygon(board, SkyLook.AMBER)
			_face.draw_line(middle + Vector2(0, -0.17) * wide, middle + Vector2(0, 0.08) * wide, SkyLook.NIGHT, wide * 0.07)
			_face.draw_circle(middle + Vector2(0, 0.19) * wide, wide * 0.045, SkyLook.NIGHT, true, -1.0, true)
		if tile == _cursor:
			_face.draw_rect(area, SkyLook.AMBER, false, 3.0)
