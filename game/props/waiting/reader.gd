class_name WaitingReader
extends ActivityStation
## Pages held up to the eyes, made when they are opened. `make` draws page number
## n, `count` says how many there are, and `keys` may take a key press first.

const PAGE := Vector2(0.21, 0.297)
const PIXELS := Vector2i(900, 1273)

var page := 0
var make := Callable()
var count := Callable()
var keys := Callable()
var closed := Callable()

var _panel: WaitingPanel


static func open(by: Player, start: int, new_count: Callable, new_make: Callable, new_keys := Callable(), new_closed := Callable()) -> WaitingReader:
	var floors := by.get_tree().root.find_children("*", "FloorManager", true, false)
	var home := (floors[0] as FloorManager).floor_root
	if by.station != null or home == null:
		return null
	var reader := WaitingReader.new()
	reader.name = "WaitingReader"
	reader.event_name = &"item_read"
	reader.make = new_make
	reader.count = new_count
	reader.keys = new_keys
	reader.closed = new_closed
	reader.page = start
	reader.collision_layer = 0
	home.add_child(reader)
	reader.use(by)
	return reader


func _begin() -> void:
	var camera := player.camera
	var away := PAGE.y * 0.54 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	_panel = WaitingPanel.make(make.call(page) as Control, PIXELS, PAGE, 0.5)
	var look := _panel.material()
	look.no_depth_test = true
	look.render_priority = 20
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(1.0, 0.98, 0.94)
	look.emission_enabled = false
	_panel.sorting_offset = 10.0
	add_child(_panel)
	var goal := camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -away))
	_panel.global_transform = goal * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, -0.24, 0.0))
	create_tween().tween_property(_panel, "global_transform", goal, 0.28).set_trans(Tween.TRANS_SINE)
	Sounds.play(camera, "page", Vector3(0, -0.2, -0.4), -14.0, 1.05)


func _finish() -> void:
	if player.camera.is_inside_tree():
		Sounds.play(player.camera, "page", Vector3(0, -0.2, -0.4), -16.0, 0.9)
	if closed.is_valid():
		closed.call()
	queue_free()


func pages() -> int:
	return count.call()


func turn(step: int) -> void:
	var next := page + step
	if next < 0 or next >= pages():
		return
	page = next
	refresh()
	Sounds.play(player.camera, "page", Vector3(0, -0.2, -0.4), -10.0, randf_range(0.95, 1.05))


func refresh() -> void:
	_panel.put(make.call(page) as Control)


func say_hint(words: String) -> void:
	if words != hint and player != null:
		hint = words
		player.hint_changed.emit(words)


func _station_input(event: InputEvent) -> void:
	if keys.is_valid() and keys.call(event):
		return
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"interact"):
		if page + 1 < pages():
			turn(1)
		else:
			leave()
