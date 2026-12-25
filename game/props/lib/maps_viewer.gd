class_name LibMapsViewer
extends CanvasLayer
## A sheet held up to the eyes, to look over closely. `serve` gives it a station:
## the sheet shows while that is in use. Set `sheet` first, or `picture` for one
## that isn't a file.

signal shown

const HINT := "[Wheel] or [Q] [E]  Nearer, farther      [Drag] or [W A S D]  Move      [Esc]  Put it back"
const CLOSEST := 2.6 ## Pixels of screen to one of the picture.

var sheet := ""
var picture: Texture2D
## Words for a sheet that isn't in maps.json.
var words: Dictionary = {}

var zoom := 1.0 ## 1 shows the whole sheet.
var middle := Vector2(0.5, 0.5) ## The part of the sheet in the middle of the screen.

var _station: PropStation
var _table: Control
var _card: LibMapsCard
var _full: Texture2D
var _loading := ""
var _goal := 1.0
var _around := Vector2.ZERO # From the middle of the screen, where the zoom is held.


func _init() -> void:
	layer = 0
	visible = false
	_table = Control.new()
	_table.set_anchors_preset(Control.PRESET_FULL_RECT)
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_table.draw.connect(_draw_table)
	add_child(_table)
	_card = LibMapsCard.new()
	add_child(_card)


func _ready() -> void:
	set_process(false) # Here, because Godot turns it on just before.


func serve(station: PropStation) -> void:
	_station = station
	station.wants_mouse = true
	station.hint = HINT
	station.began.connect(_begin)
	station.finished.connect(_finish)
	station.pressed.connect(_press)


func _begin() -> void:
	zoom = 1.0
	_goal = 1.0
	middle = Vector2(0.5, 0.5)
	_around = Vector2.ZERO
	_full = picture
	if _full == null:
		_loading = LibMaps.path_of(sheet)
		var small := LibMaps.FOLDER + "drawers/%s_small.webp" % sheet
		if ResourceLoader.exists(small):
			_full = load(small)
		ResourceLoader.load_threaded_request(_loading)
	var about := words if not words.is_empty() else LibMaps.sheet(sheet)
	_card.write(about.get("title", ""), about.get("about", ""), about.get("note", ""))
	_card.fade_to(1.0)
	_card.visible = true
	visible = true
	set_process(true)
	_table.queue_redraw()
	shown.emit()


func _finish() -> void:
	if not _loading.is_empty(): # It must be taken, or it stays in memory.
		ResourceLoader.load_threaded_get(_loading)
		_loading = ""
	visible = false
	_card.visible = false
	_full = null
	set_process(false)


func _process(delta: float) -> void:
	if not _loading.is_empty() and ResourceLoader.load_threaded_get_status(_loading) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_full = ResourceLoader.load_threaded_get(_loading) as Texture2D
		_loading = ""
		_table.queue_redraw()
	var way := _station.stick()
	if way != Vector2.ZERO:
		slide(-way * delta * 900.0)
	var nearer := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	if nearer != 0.0:
		magnify(exp(nearer * delta * 1.6), Vector2.ZERO)
	if not is_equal_approx(zoom, _goal):
		var old := _scale()
		zoom = lerpf(zoom, _goal, 1.0 - exp(-14.0 * delta))
		if absf(zoom - _goal) < 0.002:
			zoom = _goal
		middle += _around * (1.0 / old - 1.0 / _scale()) / _size() # What is under the pointer stays there.
		_keep_in()
		_table.queue_redraw()
	_card.fade_to(clampf(2.2 - zoom, 0.0, 1.0))


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		slide((event as InputEventMouseMotion).screen_relative * get_viewport().get_visible_rect().size.y / maxf(1.0, get_window().size.y))
	elif event is InputEventMouseButton and event.is_pressed():
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			magnify(1.25, button.position - _table.size / 2.0)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			magnify(0.8, button.position - _table.size / 2.0)


## Moves the sheet by this many pixels on the screen.
func slide(by: Vector2) -> void:
	middle -= by / _scale() / _size()
	_keep_in()
	_table.queue_redraw()


func magnify(by: float, around: Vector2) -> void:
	_around = around
	_goal = clampf(_goal * by, 1.0, maxf(1.0, CLOSEST / _whole()))


func _keep_in() -> void:
	var half := (_table.size / 2.0 / _scale() / _size()).min(Vector2(0.5, 0.5))
	middle = middle.clamp(half, Vector2.ONE - half)


func _size() -> Vector2:
	return _full.get_size() if _full != null else Vector2.ONE


## Pixels of the screen for each of the picture when all of it shows.
func _whole() -> float:
	var room := (_table.size - Vector2(80, 70)) / _size()
	return minf(room.x, room.y)


func _scale() -> float:
	return _whole() * zoom


func _draw_table() -> void:
	_table.draw_rect(Rect2(Vector2.ZERO, _table.size), Color("1c1712"))
	if _full == null:
		return
	var size := _size() * _scale()
	var at := _table.size / 2.0 - middle * size
	_table.draw_rect(Rect2(at + Vector2(6, 9), size), Color(0, 0, 0, 0.45))
	_table.draw_texture_rect(_full, Rect2(at, size), false)
