class_name Office80Buttons
extends Node3D
## Small keys on a machine's face. At its station the player clicks them, or
## moves a highlight with the stick or walking keys and presses it.
##
## This node lies in the face: x runs right, y up the face, z out of it.

signal chosen(id: String)

const GLOW := "#ffc040 g0.9 a0.34"

var station: PropStation
## Whether the walking keys move the highlight.
var steers := true
var current := ""

var _spots: Dictionary[String, Rect2] = {}
var _heights: Dictionary[String, float] = {}
var _mark: MeshInstance3D


static func add_to(prop: Prop, at: Vector3, tilt: float, at_station: PropStation) -> Office80Buttons:
	var made := Office80Buttons.new()
	made.name = "Buttons"
	made.station = at_station
	made.position = at
	made.rotation.x = tilt
	prop.add_child(made)
	at_station.pressed.connect(made.on_event)
	at_station.finished.connect(made.point_at.bind(""))
	return made


func add(id: String, at: Vector3, size: Vector2) -> void:
	_spots[id] = Rect2(Vector2(at.x, at.y) - size / 2.0, size)
	_heights[id] = at.z


func middle(id: String) -> Vector3:
	var spot := _spots[id].get_center()
	return Vector3(spot.x, spot.y, _heights[id])


func ids() -> Array[String]:
	return _spots.keys()


func point_at(id: String) -> void:
	current = id
	if _mark == null:
		if id.is_empty():
			return
		_mark = MeshInstance3D.new()
		_mark.mesh = Blocks.box_mesh(Vector3.ONE, GLOW)
		_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mark)
	_mark.visible = not id.is_empty()
	if _mark.visible:
		var size := _spots[id].size
		_mark.scale = Vector3(size.x + 0.002, size.y + 0.002, 0.0008)
		_mark.position = middle(id) + Vector3(0, 0, 0.0012)


func press(id: String) -> void:
	point_at(id)
	chosen.emit(id)


func on_event(event: InputEvent) -> void:
	if event is InputEventMouse and station.player != null:
		var found := _under((event as InputEventMouse).position)
		if event is InputEventMouseMotion and found != current:
			point_at(found)
		elif event is InputEventMouseButton and event.is_pressed() \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not found.is_empty():
			press(found)
		return
	if event.is_action_pressed(&"fire"):
		if not current.is_empty():
			press(current)
	elif steers:
		for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.DOWN], [&"back", Vector2.UP]]:
			if event.is_action_pressed(way[0]):
				move(way[1])


## Moves the highlight to the nearest key that way. Up the face is +y.
func move(way: Vector2) -> void:
	if current.is_empty():
		point_at(_spots.keys()[0])
		return
	var from := _spots[current].get_center()
	var best := ""
	var least := INF
	for id: String in _spots:
		var offset := _spots[id].get_center() - from
		var ahead := offset.dot(way)
		if ahead < 0.004:
			continue
		var cost := ahead + absf(offset.cross(way)) * 2.5
		if cost < least:
			least = cost
			best = id
	if not best.is_empty():
		point_at(best)


func _under(mouse: Vector2) -> String:
	var camera := station.player.camera
	var inside := global_transform.affine_inverse()
	var from := inside * camera.project_ray_origin(mouse)
	var way := inside.basis * camera.project_ray_normal(mouse)
	if way.z >= -0.001:
		return ""
	for id: String in _spots:
		var hit := from + way * ((_heights[id] - from.z) / way.z)
		if _spots[id].has_point(Vector2(hit.x, hit.y)):
			return id
	return ""


## Which digit key was pressed: "0" to "9", "*", "#" or nothing.
static func digit_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return ""
	var typed := char(key.unicode) if key.unicode > 0 else ""
	if typed in ["*", "#"]:
		return typed
	if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		return str(key.physical_keycode - KEY_0)
	if key.physical_keycode >= KEY_KP_0 and key.physical_keycode <= KEY_KP_9:
		return str(key.physical_keycode - KEY_KP_0)
	return ""
