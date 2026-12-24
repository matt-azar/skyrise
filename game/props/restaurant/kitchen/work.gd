class_name RestKitchenWork
extends Prop
## A job done by hand, with the camera over it. The hand follows the mouse or WASD over a
## table top, and works while the button or Space is held. `thing` names what can be
## pointed at. A job overrides `_begin`, `_end`, `_click`, `_work` and `_offers`.

## Something to point at.
class Thing:
	var id := ""
	var at := Vector3.ZERO
	var radius := 0.08
	var title := ""

const STICK := 0.45 # Metres a second.

var work: PropStation
## Where the hand is, from the prop's origin.
var hand := Vector3.ZERO
## True while the mouse button is down.
var down := false
## Metres the hand moved since the last frame, for rubbing, whisking and scrubbing.
var effort := 0.0
var top := 0.9
var reach := Rect2(-1, -1, 2, 2)

var _things: Array[Thing] = []
var _tag: Label3D
var _travel := 0.0
var _before := Vector3.ZERO
var _view := Transform3D.IDENTITY # Where the camera starts, as a job may move it.


func open_station(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field := 52.0) -> void:
	work = station(prompt, "", size, at, eye, focus)
	work.wants_mouse = true
	work.field_of_view = field
	_view = work.view.transform
	work.began.connect(func() -> void:
		down = false
		work.view.transform = _view
		hand = Vector3(focus.x, top, focus.z)
		_before = hand
		set_process(true)
		_begin())
	work.finished.connect(func() -> void:
		down = false
		_tag.hide()
		set_process(false)
		_end())
	work.pressed.connect(_on_event)
	_tag = words("", 0.02, Vector3.ZERO, Color("fff0cc"), "serif_bold")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 14
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	_tag.hide()
	set_process(false)


func thing(id: String, title: String, at: Vector3, radius := 0.08) -> Thing:
	var made := Thing.new()
	made.id = id
	made.title = title
	made.at = at
	made.radius = radius
	_things.append(made)
	return made


## What the hand points at now, or "".
func pointed() -> String:
	var found := _nearest()
	return found.id if found != null else ""


## Puts the hand on something, as pointing at it does. For tests.
func point_at(id: String) -> void:
	for one: Thing in _things:
		if one.id == id:
			hand = one.at
			_before = hand


func is_working() -> bool:
	return down or (work.is_held() and work.in_use())


# --- For a job to fill in


func _begin() -> void:
	pass


func _end() -> void:
	pass


## The button went down, on this thing or on nothing.
func _click(_id: String) -> void:
	pass


## A frame at work.
func _work(_delta: float) -> void:
	pass


## What a thing would do now, such as "Pour". Empty if it is of no use yet.
func _offers(_id: String) -> String:
	return ""


## The mouse moved, in pixels.
func _moved(_by: Vector2) -> void:
	pass


# --- The hand


func _on_event(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_follow((event as InputEventMouseMotion).position)
		_moved((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_follow(button.position)
				down = true
				_click(pointed())
			else:
				down = false
	elif event.is_action_pressed(&"extra"):
		work.leave()
	elif event.is_action_pressed(&"fire") and not event.is_echo() and work.is_held():
		_click(pointed())


func _follow(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := to_local(camera.project_ray_origin(at))
	var way := global_basis.inverse() * camera.project_ray_normal(at)
	if way.y < -0.02:
		_put_hand(from + way * ((top - from.y) / way.y))


func _put_hand(at: Vector3) -> void:
	hand = Vector3(clampf(at.x, reach.position.x, reach.end.x), top, clampf(at.z, reach.position.y, reach.end.y))


func _nearest() -> Thing:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var from := to_local(camera.global_position)
	var way := (hand - from).normalized()
	var best: Thing
	var least := 1.0
	for one: Thing in _things:
		if _offers(one.id).is_empty():
			continue
		var ahead := one.at - from
		var miss := (ahead - way * ahead.dot(way)).length() / one.radius
		if miss < least:
			least = miss
			best = one
	return best


func _process(delta: float) -> void:
	var push := work.stick()
	if push != Vector2.ZERO:
		_put_hand(hand + Vector3(push.x, 0, push.y) * STICK * delta)
	_travel = hand.distance_to(_before)
	_before = hand
	# Space alone rubs too, for those who play without a mouse.
	effort = _travel + (delta * 0.5 if work.is_held() and not down else 0.0)
	_work(delta)
	if not work.in_use():
		return
	var at := _nearest()
	_tag.visible = at != null
	if at != null:
		var offer := _offers(at.id)
		_tag.text = at.title + "\n" + offer if not at.title.is_empty() else offer
		_tag.position = at.at + Vector3(0, minf(at.radius, 0.12) + 0.03, 0.02)
