class_name RestPastryWork
extends Prop
## A place at Bettine's marble where something is made by hand. The mouse is the hand: it
## is given in meters on a level plane over the bench, so a circle around a bowl is a
## circle. Holding the button and holding Space are the same thing, and each kind of work
## moves the hand by itself while Space is held, so a mouse is never needed.

var work: PropStation
var is_down := false
var by_key := false
## Where the hand is, from the prop's origin, at the height `plane`.
var hand := Vector3.ZERO
var plane := 0.95


func open_work(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field := 50.0) -> void:
	work = station(prompt, "", size, at, eye, focus)
	work.wants_mouse = true
	work.field_of_view = field
	work.began.connect(func() -> void:
		set_process(true)
		_begun())
	work.finished.connect(func() -> void:
		if is_down:
			is_down = false
			_released()
		by_key = false
		Captions.offer(self, [])
		set_process(false)
		_ended())
	work.pressed.connect(_on_event)
	set_process(false)


func _on_event(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var before := hand
		hand = _under((event as InputEventMouseMotion).position)
		if before != Vector3.ZERO:
			_moved(before, hand)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed != is_down:
			hand = _under(button.position)
			_set_down(button.pressed, false)
	elif event.is_action_pressed(&"extra"):
		work.leave()
	elif event.is_action_pressed(&"fire") and not event.is_echo() and work.is_held() and not is_down:
		_set_down(true, true)
	elif event.is_action_released(&"fire") and is_down and by_key:
		_set_down(false, true)
	elif Captions.is_asking(self) and Captions.picked(event) >= 0:
		_answered(Captions.picked(event))


func _set_down(now: bool, key: bool) -> void:
	is_down = now
	by_key = key and now
	if now:
		_pressed()
	else:
		_released()


func _under(at: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(at))
	var way := (global_basis.inverse() * camera.project_ray_normal(at)).normalized()
	if way.y > -0.05:
		return hand
	return from + way * ((plane - from.y) / way.y)


## How far a move went around a point, in radians, if it was near it.
static func turned(from: Vector3, to: Vector3, middle: Vector3, reach: float) -> float:
	var a := Vector2(from.x - middle.x, from.z - middle.z)
	var b := Vector2(to.x - middle.x, to.z - middle.z)
	if minf(a.length(), b.length()) < 0.012 or maxf(a.length(), b.length()) > reach:
		return 0.0
	return absf(a.angle_to(b))


static func play_while(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted and not speaker.playing:
		speaker.play()
	elif not wanted and speaker.playing:
		speaker.stop()


## Paint of its own, whose color can change.
static func fresh(paint: String) -> StandardMaterial3D:
	return Blocks.paint(paint).duplicate() as StandardMaterial3D


## A smooth path through some points, the way everything here is bent.
static func bent(points: Array[Vector3], steps := 5) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in points.size() - 1:
		for k: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(k) / steps))
	path.append(points[-1])
	return path


# --- For each kind of work


func _begun() -> void:
	pass


func _ended() -> void:
	pass


func _pressed() -> void:
	pass


func _released() -> void:
	pass


func _moved(_from: Vector3, _to: Vector3) -> void:
	pass


func _answered(_which: int) -> void:
	pass
