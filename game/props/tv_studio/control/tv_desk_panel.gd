class_name TvDeskPanel
extends Prop
## A sloping control panel with keys that press and light, and faders that slide.
## The mouse works everything. A gamepad's stick moves from key to key.
##
## `face` is the panel's surface: x runs right, y up the slope and z out of it.
## Scripts for a panel override `_key_pressed` and `_fader_moved`.

const FAR := 9.0
const PAINTS: Dictionary[StringName, String] = {
	&"off": "#9a927f r0.45 g0.12", &"dark": "#2a2c31 r0.4", &"white": "#fff0d0 g0.9", &"red": "#dc1c0a r0.4 g0.7",
	&"green": "#22b848 r0.4 g0.6", &"amber": "#f08c18 r0.4 g0.7", &"orange": "#a8501e r0.4 g0.15", &"teal": "#2f6f73 r0.4",
}
const INK := Color("#1a1712")
const CREAM := Color("#d9cfb8")

var face: Node3D
var desk: PropStation
var keys: Dictionary[StringName, PanelKey] = {}
var hint_words := "[Esc]  Step back"

var _over: StringName
var _held: StringName
var _ring: MeshInstance3D
var _stick_home := true


func lay_face(at: Vector3, slope: float) -> void:
	face = pivot(at)
	face.rotation.x = deg_to_rad(slope - 90.0)
	_ring = box(Vector3.ONE, Vector3.ZERO, "#ffe2a8 g1.4", face)
	_ring.hide()


## Where the player stops to work the panel. `size` and `at` are the space that
## counts as pointing at it.
func open_desk(prompt: String, hint: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3) -> void:
	hint_words = hint
	desk = station(prompt, hint, size, at, eye, focus)
	desk.wants_mouse = true
	desk.pressed.connect(_on_input)
	desk.finished.connect(func() -> void:
		_let_go()
		_point_at(&""))


func add_key(id: StringName, at: Vector2, size: Vector2, print_on: String, title: String, letters := 0.015) -> PanelKey:
	var key := PanelKey.new()
	key.title = title
	key.area = Rect2(at - size / 2.0, size)
	key.cap = box(Vector3(size.x, size.y, 0.016), Vector3(at.x, at.y, 0.008), PAINTS[&"off"], face)
	key.cap.visibility_range_end = FAR
	if not print_on.is_empty():
		key.words = words(print_on, letters, Vector3(0, 0, 0.0088), INK, "bold", key.cap)
		key.words.visibility_range_end = 5.0
	keys[id] = key
	return key


## A fader sliding up the panel. Its value runs from 0 to 1.
func add_fader(id: StringName, at: Vector2, length: float, title: String, tint := "#d9cfb8 r0.4") -> PanelKey:
	var key := PanelKey.new()
	key.title = title
	key.travel = length
	key.area = Rect2(at.x - 0.022, at.y - length / 2.0 - 0.02, 0.044, length + 0.04)
	box(Vector3(0.006, length + 0.02, 0.002), Vector3(at.x, at.y, 0.001), "#050506 r0.9", face)
	key.cap = box(Vector3(0.026, 0.044, 0.02), Vector3(at.x, at.y, 0.012), tint, face)
	box(Vector3(0.027, 0.003, 0.0205), Vector3.ZERO, "#1a1712 r0.6", key.cap)
	keys[id] = key
	return key


func engrave(text: String, at: Vector2, height: float, color := CREAM, font := "sign") -> Label3D:
	var label := words(text, height, Vector3(at.x, at.y, 0.0015), color, font, face)
	label.visibility_range_end = 5.0
	return label


func light(id: StringName, paint: StringName) -> void:
	var key: PanelKey = keys[id]
	if key.paint != paint:
		key.paint = paint
		key.cap.material_override = Blocks.material(PAINTS[paint])
		if key.words != null:
			key.words.modulate = CREAM if paint in [&"dark", &"orange", &"teal"] else INK


func slide(id: StringName, value: float) -> void:
	var key: PanelKey = keys[id]
	key.value = clampf(value, 0.0, 1.0)
	if key.cap.get_parent() == face:
		key.cap.position.y = key.area.get_center().y + (key.value - 0.5) * key.travel


## Presses a key as a finger would.
func press(id: StringName) -> void:
	var cap := keys[id].cap
	var tween := create_tween()
	tween.tween_property(cap, "position:z", 0.002, 0.04)
	tween.tween_property(cap, "position:z", 0.008, 0.09)
	Sounds.play(self, "click", face.position, -12.0, randf_range(0.95, 1.05))
	_key_pressed(id)


func _key_pressed(_id: StringName) -> void:
	pass


func _fader_moved(_id: StringName, _value: float) -> void:
	pass


## Keys on the computer's keyboard. True if the event was used.
func _shortcut(_event: InputEvent) -> bool:
	return false


## Something under the mouse that is not on the panel.
func _clicked_elsewhere(_at: Vector2) -> void:
	pass


func _on_input(event: InputEvent) -> void:
	if _shortcut(event):
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _held.is_empty():
			_point_at(_key_at(spot_under(motion.position)))
		else:
			_drag(spot_under(motion.position))
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.button_index == MOUSE_BUTTON_LEFT:
			_let_go()
			if click.pressed:
				var spot := spot_under(click.position)
				var id := _key_at(spot)
				if id.is_empty():
					_clicked_elsewhere(click.position)
				elif keys[id].travel > 0.0:
					_held = id
					_drag(spot)
				else:
					press(id)
		elif click.pressed and not _over.is_empty() and keys[_over].travel > 0.0:
			var step := 0.05 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -0.05 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0
			_set_fader(_over, keys[_over].value + step)
		return
	if event is InputEventJoypadMotion:
		_steer(desk.stick())
	elif event is InputEventJoypadButton and event.is_action_pressed(&"interact") and not _over.is_empty() and keys[_over].travel <= 0.0:
		press(_over)


## The point on the panel under a point in the window.
func spot_under(at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.INF
	var plane := Plane(face.global_basis.z.normalized(), face.global_position)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return Vector2.INF
	var local := face.to_local(hit)
	return Vector2(local.x, local.y)


func _key_at(spot: Vector2) -> StringName:
	for id: StringName in keys:
		if keys[id].area.grow(0.003).has_point(spot):
			return id
	return &""


func _point_at(id: StringName) -> void:
	if id == _over:
		return
	_over = id
	_ring.visible = not id.is_empty()
	if not id.is_empty():
		var area := keys[id].area
		_ring.position = Vector3(area.get_center().x, area.get_center().y, 0.001)
		_ring.scale = Vector3(area.size.x + 0.009, area.size.y + 0.009, 0.003)
	if desk != null and desk.in_use():
		desk.say_hint(hint_words if id.is_empty() else keys[id].title)


func _drag(spot: Vector2) -> void:
	if spot != Vector2.INF:
		var key: PanelKey = keys[_held]
		_set_fader(_held, (spot.y - key.area.get_center().y) / key.travel + 0.5)


func _set_fader(id: StringName, value: float) -> void:
	slide(id, value)
	_fader_moved(id, keys[id].value)


func _let_go() -> void:
	_held = &""


## Moves to the nearest key the way the stick points, or slides a fader.
func _steer(stick: Vector2) -> void:
	if stick.length() < 0.5:
		_stick_home = stick.length() < 0.3 or _stick_home
		return
	if not _over.is_empty() and keys[_over].travel > 0.0 and absf(stick.y) > absf(stick.x):
		_set_fader(_over, keys[_over].value - stick.y * 0.04)
		return
	if not _stick_home:
		return
	_stick_home = false
	var way := Vector2(stick.x, -stick.y).normalized()
	var from := keys[_over].area.get_center() if not _over.is_empty() else Vector2.ZERO
	var best := &""
	var least := INF
	for id: StringName in keys:
		var away := keys[id].area.get_center() - from
		var along := away.dot(way)
		if id != _over and along > 0.005 and along + 3.0 * absf(away.cross(way)) < least:
			least = along + 3.0 * absf(away.cross(way))
			best = id
	if not best.is_empty():
		_point_at(best)


class PanelKey:
	var title := ""
	var area: Rect2
	var cap: MeshInstance3D
	var words: Label3D
	var paint: StringName = &"off"
	var travel := 0.0 # How far a fader slides. 0 is a key.
	var value := 0.0
