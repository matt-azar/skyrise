class_name RestCartsTrolley
extends Prop
## A trolley of the dining room. It draws the wheels, can be pushed a little along the wall,
## and holds the part its stations share: a camera that moves in when something wants
## watching, and things on top to point at, with the mouse or the walking keys.
##
## A trolley sets out its things with `thing`, says what each does in `_action_of`, and does
## it in `_press`, or in `_hold` for as long as the button is down. It changes its own state
## at once and lets the pictures follow, so nothing can be lost halfway.

const TOP := 0.84
const ROOM_TO_ROLL := 0.24
const BIG := 0.2 # The wheels at the west end.
const SMALL_WHEEL := 0.1

## One thing on the trolley to point at.
class Thing:
	var id := ""
	var title := ""
	var node: Node3D
	var home := Transform3D.IDENTITY
	var middle := Vector3.ZERO
	var size := Vector2(0.1, 0.1)
	var holds := false ## Works for as long as the button is held.
	var lift := 0.0 ## How much higher its label floats, to leave what is in it in view.

## How far it stands from where it was built, along the wall.
var rolled := 0.0

var _station: PropStation
var _things: Array[Thing] = []
var _at: Thing
var _busy: Thing
var _mouse_down := false
var _pause := 0.0 # Seconds until something in the air has landed.
var _tag: Label3D
var _plate: MeshInstance3D
var _wheels: Array[Node3D] = []
var _home := Vector3.ZERO
var _rolling: Tween
var _eye := Transform3D.IDENTITY
var _eye_at := Transform3D.IDENTITY


# --- Wheels


## Puts a trolley this long and deep on its wheels.
func _set_up(long: float, deep: float) -> void:
	_home = position
	set_process(false)
	for x: float in [-1.0, 1.0]:
		var radius := BIG if x < 0.0 else SMALL_WHEEL
		var mesh := RestCartsKit.cached("wheel %s" % radius, _wheel_mesh.bind(radius))
		for z: float in [-1.0, 1.0]:
			var wheel := pivot(Vector3(x * (long / 2.0 - (0.25 if x < 0.0 else 0.13)), radius, z * (deep / 2.0 - 0.012)))
			wheel.set_meta(&"radius", radius)
			part(mesh, Vector3.ZERO, wheel).visibility_range_end = 0.0
			_wheels.append(wheel)
	for side: float in [-1.0, 1.0]:
		handle("Push the trolley", Vector3(0.16, 0.24, deep - 0.06), Vector3(side * (long / 2.0 + 0.07), TOP + 0.02, 0), push)


static func _wheel_mesh(radius: float) -> Mesh:
	var parts: Array = []
	var rim := PackedVector3Array()
	var tire := PackedVector3Array()
	for i: int in 29:
		var way := Vector3(cos(TAU * i / 28.0), sin(TAU * i / 28.0), 0)
		rim.append(way * (radius - 0.013))
		tire.append(way * (radius - 0.0055))
	parts.append([Shapes.tube(rim, 0.0075, Blocks.material(RestCartsKit.GILT), 7), Vector3.ZERO])
	parts.append([Shapes.tube(tire, 0.0055, Blocks.material("#1b1a19 r0.8"), 6), Vector3.ZERO])
	parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.022, 0.012), Vector2(0.016, 0.03), Vector2(0, 0.034)]), Blocks.material(RestCartsKit.GILT), 14), RestCartsKit.set_at(Vector3(0, 0, -0.017), Vector3(90, 0, 0))])
	# Spokes that bend like stems, all one way, so the turning shows.
	for i: int in 8 if radius > 0.15 else 5:
		var turn := Basis(Vector3.BACK, TAU * i / (8.0 if radius > 0.15 else 5.0))
		var path: Array[Vector3] = [turn * Vector3(0.014, 0, 0), turn * Vector3(radius * 0.4, radius * 0.14, 0), turn * Vector3(radius * 0.7, radius * 0.1, 0), turn * Vector3(radius - 0.013, -radius * 0.05, 0)]
		parts.append([Shapes.tube(RestCartsKit.bend(path, 3), 0.0048, Blocks.material(RestCartsKit.WOOD), 5), Vector3.ZERO])
	return RestCartsKit.gather(parts)


## Rolls the trolley away from whoever pushes it, a hand's breadth at a time, so it never
## comes toward them.
func push(player: Player) -> void:
	if _rolling != null and _rolling.is_running():
		return
	var way := -signf(to_local(player.global_position).x)
	var to := clampf(rolled + way * 0.16, -ROOM_TO_ROLL, ROOM_TO_ROLL)
	if is_equal_approx(to, rolled):
		Captions.say(self, "It has gone as far as the carpet lets it.")
		sound("restaurant_carts_tick", Vector3(0, 0.2, 0), -14.0, 0.7)
		return
	sound("restaurant_carts_push", Vector3(0, 0.4, 0), -6.0, randf_range(0.94, 1.05))
	_rolling = create_tween()
	_rolling.tween_method(_roll_to, rolled, to, 1.1).set_trans(Tween.TRANS_SINE)


func _roll_to(where: float) -> void:
	for wheel: Node3D in _wheels:
		wheel.rotation.z -= (where - rolled) / float(wheel.get_meta(&"radius"))
	rolled = where
	position = _home + basis.x * rolled


func capture() -> Variant:
	return {"rolled": rolled, "state": _state()}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	if _rolling != null:
		_rolling.kill()
	_roll_to(clampf(float(saved.get("rolled", 0.0)), -ROOM_TO_ROLL, ROOM_TO_ROLL))
	_take_state(saved.get("state", {}) as Dictionary)


## What a trolley remembers besides where it stands.
func _state() -> Dictionary:
	return {}


func _take_state(_saved: Dictionary) -> void:
	pass


## A card or sign that goes where the trolley goes.
func paper(text: String, at: Vector3, standing := true, degrees := Vector3.ZERO) -> void:
	var made := (load("res://game/props/document.tscn") as PackedScene).instantiate() as Node3D
	made.set(&"text", text)
	made.set(&"standing", standing)
	made.transform = RestCartsKit.set_at(at, degrees)
	add_child(made)


# --- The station


func _add_station(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field := 54.0) -> void:
	_station = station(prompt, "", size, at, eye, focus)
	_station.wants_mouse = true
	_station.field_of_view = field
	_eye = _station.view.transform
	_eye_at = _eye
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	_tag = words("", 0.02, Vector3.ZERO, Color("fff0cc"), "serif_bold")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.render_priority = 10
	var backing := StandardMaterial3D.new() # Behind the words, so they read against anything.
	backing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	backing.albedo_color = Color(0.03, 0.09, 0.1, 0.9)
	backing.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	backing.no_depth_test = true
	backing.render_priority = 8
	var sheet := QuadMesh.new()
	sheet.material = backing
	_plate = part(sheet, Vector3.ZERO, _tag)
	_tag.hide()
	set_process(false)


## Moves the eye, over about half a second.
func _look(eye: Vector3, focus: Vector3) -> void:
	_eye_at = Transform3D(Basis.looking_at(focus - eye), eye - _station.position)


func thing(id: String, title: String, node: Node3D, middle: Vector3, size: Vector2, holds := false) -> Thing:
	var made := Thing.new()
	made.id = id
	made.title = title
	made.node = node
	made.home = node.transform
	made.middle = middle
	made.size = size
	made.holds = holds
	_things.append(made)
	return made


func find(id: String) -> Thing:
	for each: Thing in _things:
		if each.id == id:
			return each
	return null


## What pressing something would do now, in a few words, or "" if it does nothing.
func _action_of(_which: Thing) -> String:
	return ""


## True for things that can be pointed at now.
func _is_there(which: Thing) -> bool:
	return which.node.is_visible_in_tree()


func _press(_which: Thing) -> void:
	pass


func _hold(_which: Thing, _delta: float) -> void:
	pass


func _let_go(_which: Thing) -> void:
	pass


## Called every frame while somebody stands here.
func _work(_delta: float) -> void:
	pass


func _started() -> void:
	pass


func _stopped() -> void:
	pass


func _begin() -> void:
	set_process(true)
	_pause = 0.0
	_station.view.transform = _eye
	_started()
	_label()


func _end() -> void:
	_mouse_down = false
	_put_down()
	_stopped()
	_tag.hide()
	set_process(false)


func _put_down() -> void:
	if _busy != null:
		var was := _busy
		_busy = null
		_let_go(was)
		_label()


func _process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)
	_station.view.transform = _station.view.transform.interpolate_with(_eye_at, 1.0 - exp(-5.0 * delta))
	if _busy != null:
		if _mouse_down or _station.is_held():
			_hold(_busy, delta)
		else:
			_put_down()
	_work(delta)
	if _at != null:
		_label()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _busy == null:
			_point_with((event as InputEventMouseMotion).position)
		else:
			_drag(event as InputEventMouseMotion)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		_mouse_down = button.pressed
		if button.pressed and _busy == null:
			_point_with(button.position)
			_use_pointed()
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"fire") and _station.is_held():
		_use_pointed()
		return
	for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
		if event.is_action_pressed(way[0]) and _busy == null:
			_step(way[1])


## The mouse moved with something in hand.
func _drag(_event: InputEventMouseMotion) -> void:
	pass


func _use_pointed() -> void:
	if _at != null and _pause <= 0.0 and _is_there(_at):
		press(_at.id)


## Does what a click on something does.
func press(id: String) -> void:
	var which := find(id)
	if which.holds and not _action_of(which).is_empty():
		_busy = which
	_press(which)
	_label()


## Works something for a while, as holding the button on it does. For tests and pictures.
func work(id: String, seconds: float) -> void:
	press(id)
	var which := find(id)
	for i: int in ceili(seconds * 30.0):
		if _busy == which:
			_hold(which, 1.0 / 30.0)
		_work(1.0 / 30.0)
	_put_down()


func _step(way: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Thing
	var nearest := INF
	var from := camera.unproject_position(to_global(_at.middle)) if _at != null else get_viewport().get_visible_rect().size / 2.0
	for each: Thing in _things:
		if each == _at or not _is_there(each):
			continue
		var there := camera.unproject_position(to_global(each.middle)) - from
		var ahead := there.dot(way)
		var off := absf(there.dot(way.orthogonal()))
		if ahead < 12.0 or off > ahead * 1.6 + 30.0:
			continue
		if ahead + off * 2.0 < nearest:
			nearest = ahead + off * 2.0
			best = each
	if best != null:
		_point_at(best)


func _point_with(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Thing
	var nearest := 1.0
	for each: Thing in _things:
		if not _is_there(each):
			continue
		var middle := to_global(each.middle)
		if camera.is_position_behind(middle):
			continue
		var center := camera.unproject_position(middle)
		var across := camera.unproject_position(middle + camera.global_basis.x * each.size.x / 2.0).x - center.x
		var up := center.y - camera.unproject_position(middle + camera.global_basis.y * each.size.y / 2.0).y
		var off := ((at - center) / Vector2(maxf(across, 1.0), maxf(up, 1.0))).abs()
		var miss := maxf(off.x, off.y) * 0.8
		if miss < nearest:
			nearest = miss
			best = each
	_point_at(best)


func _point_at(which: Thing) -> void:
	if which != _at and which != null and _station.in_use():
		sound("click", which.middle, -36.0, 1.6)
	_at = which
	_label()


func _label() -> void:
	if _tag == null:
		return
	_tag.visible = _at != null and _station.in_use() and _is_there(_at) and _busy == null
	if not _tag.visible:
		return
	var action := _action_of(_at)
	var text := _at.title + ("\n" + action if not action.is_empty() else "")
	_tag.position = _at.middle + Vector3(0, _at.size.y / 2.0 + 0.045 + _at.lift, 0.05)
	if text != _tag.text or (_plate.mesh as QuadMesh).size.x < 0.01:
		_tag.text = text
		var shape := _tag.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, _tag.font_size) * _tag.pixel_size
		(_plate.mesh as QuadMesh).size = shape + Vector2(0.026, 0.01)


# --- Small helps


## Carries something through the air in an arch, and calls `then` when it lands.
func fly(node: Node3D, to: Transform3D, seconds := 0.5, arch := 0.12, then := Callable()) -> void:
	var from := node.transform
	_pause = maxf(_pause, seconds)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var eased := smoothstep(0.0, 1.0, t)
		var now := from.interpolate_with(to, eased)
		now.origin.y += sin(eased * PI) * arch
		node.transform = now, 0.0, 1.0, seconds)
	if then.is_valid():
		tween.tween_callback(then)


static func _play(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted and not speaker.playing:
		speaker.play()
	elif not wanted and speaker.playing:
		speaker.stop()


## A thin stream of something, from one point down to another.
func _pour_between(stream: MeshInstance3D, from: Vector3, to: float) -> void:
	stream.position = Vector3(from.x, (from.y + to) / 2.0, from.z)
	stream.scale = Vector3(1, maxf(from.y - to, 0.001), 1)
