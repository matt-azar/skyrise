extends Prop
## The makers' telescope at the window. It points at five lit rooms across the
## street, where they got their ideas. The rooms are only there while it is used.

const EYE := Vector3(0, 1.5, 0.12)
const FACADE := -66.55 # On the floor's own plan. The building across the street.
const SWING := Vector2(26.0, 9.0) # Degrees.
const FAR := 11.0
const CLOSE := 4.4
const FOUND := 1.1
const ROOMS: Array[Vector2] = [Vector2(-17.0, 3.2), Vector2(-8.6, -4.4), Vector2(-1.2, 6.4), Vector2(7.4, 0.2), Vector2(17.6, 4.8)] # x, and up from this floor.
const WIDE := Vector3(3.0, 2.3, 0.7)
const SHADOW := "#0d0f14 r1"

var _station: PropStation
var _head: Node3D
var _across: Node3D
var _mask: CanvasLayer
var _aim := Vector2(-3.0, 1.0)
var _close := false
var _moving: Array[Node3D] = []
var _time := 0.0
var _at_room := -1
var _seen: Dictionary = {}


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, 1.5, 0))
	var barrel := lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.035, 0.06), Vector2(0.05, 0.08), Vector2(0.055, 0.5), Vector2(0.075, 0.54), Vector2(0.08, 0.7), Vector2(0.07, 0.7), Vector2(0.065, 0.66), Vector2(0, 0.66)],
			Vector3(0, 0, 0.12), WhiteRoomKit.MIDDLE, _head)
	barrel.rotation.x = -PI / 2.0
	cylinder(0.064, 0.004, Vector3(0, 0, -0.545), "#20303c r0.05 m0.6", _head).rotation.x = PI / 2.0
	# Three eyepieces in a row. Only the middle one is at a useful height.
	for side: float in [-1.0, 1.0]:
		cylinder(0.02, 0.05, Vector3(side * 0.07, 0.05, 0.1), "#20282d r0.5", _head).rotation.x = PI / 2.0
		tube([Vector3(side * 0.07, 0.05, 0.08), Vector3(side * 0.04, 0.02, 0.0)], 0.014, "#20282d r0.5", _head)
	_station = station("Look across the street", "[WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away", Vector3(0.36, 0.34, 0.6), Vector3(0, 1.5, 0), EYE, EYE + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_close = not _close
			sound("click", EYE, -16.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			_turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	set_process(false)


func capture() -> Variant:
	return _seen


func restore(state: Variant) -> void:
	_seen = (state as Dictionary).duplicate()


## The way to a lit room, in degrees across and up.
func way_to(i: int) -> Vector2:
	var way := to_local(_place(i)) + Vector3(0, WIDE.y / 2.0, 0) - EYE
	return Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))


func _place(i: int) -> Vector3:
	return Vector3(ROOMS[i].x, ROOMS[i].y + global_position.y, FACADE)


func _begin() -> void:
	if _across == null:
		_build()
	_across.show()
	_mask = CanvasLayer.new()
	_mask.layer = -1
	add_child(_mask)
	var ring := ColorRect.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/white_room/behind_eyepiece.gdshader") as Shader
	ring.material = look
	_mask.add_child(ring)
	_close = false
	_at_room = -1
	set_process(true)
	_show_aim()


func _finish() -> void:
	set_process(false)
	_across.hide()
	if _mask != null:
		_mask.queue_free()
		_mask = null


func _process(delta: float) -> void:
	_station.field_of_view = lerpf(_station.field_of_view if _station.field_of_view > 0.0 else FAR, CLOSE if _close else FAR, 1.0 - exp(-8.0 * delta))
	var stick := _station.stick()
	_turn(Vector2(-stick.x, -stick.y) * delta * _station.field_of_view * 0.9)
	_time += delta
	_act()
	var now := -1
	for i: int in ROOMS.size():
		if _aim.distance_to(way_to(i)) < FOUND:
			now = i
	if now != _at_room:
		_at_room = now
		if now >= 0:
			_seen[str(now)] = true
			fact("white_room_window:%d" % now)
			Captions.say(self, String(WhiteRoomKit.data().windows[now][1]), 7.0)


func _turn(by: Vector2) -> void:
	if by == Vector2.ZERO:
		return
	_aim = (_aim + by).clamp(-SWING, SWING)
	_show_aim()


func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)
	if _station.in_use(): # From just outside the glass, so the window's bars never show.
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)), EYE + Vector3(0, 0, -1.35)))


# --- The rooms across the street


func _build() -> void:
	_across = Node3D.new()
	_across.top_level = true
	add_child(_across)
	_across.global_transform = Transform3D.IDENTITY
	for i: int in ROOMS.size():
		var room := pivot(_place(i), _across)
		var light: String = ["#e8b872 g0.8", "#56657e g0.5", "#e0987a g0.7", "#f0d49a g0.9", "#c9d8d2 g0.75"][i]
		box(Vector3(WIDE.x, WIDE.y, 0.02), Vector3(0, WIDE.y / 2.0, 0), light, room)
		box(Vector3(WIDE.x, 0.3, WIDE.z), Vector3(0, 0.0, WIDE.z / 2.0), "#4a3526 g0.12", room)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.1, WIDE.y, WIDE.z), Vector3(side * WIDE.x / 2.0, WIDE.y / 2.0, WIDE.z / 2.0), "#20242c r1", room)
			box(Vector3(0.34, WIDE.y, 0.06), Vector3(side * (WIDE.x / 2.0 - 0.2), WIDE.y / 2.0, WIDE.z - 0.05), "#8a5a4a g0.1" if i != 3 else "#7a8a80 g0.16", room)
		box(Vector3(WIDE.x + 0.1, 0.12, WIDE.z), Vector3(0, WIDE.y, WIDE.z / 2.0), "#20242c r1", room)
		_furnish(i, room)


func _furnish(i: int, room: Node3D) -> void:
	match i:
		0: # Soup.
			box(Vector3(1.3, 0.06, 0.3), Vector3(0.1, 0.78, 0.4), SHADOW, room)
			box(Vector3(0.06, 0.7, 0.06), Vector3(0.1, 0.45, 0.4), SHADOW, room)
			_person(Vector3(-0.35, 0.55, 0.3), room, true)
			lathe([Vector2(0.03, 0), Vector2(0.1, 0.06), Vector2(0.11, 0.07), Vector2(0, 0.07)], Vector3(0.05, 0.81, 0.42), "#e8e4d8 g0.3", room)
			var arm := pivot(Vector3(-0.28, 1.12, 0.42), room)
			tube([Vector3.ZERO, Vector3(0.13, -0.18, 0), Vector3(0.36, -0.12, 0)], 0.035, SHADOW, arm)
			tube([Vector3(0.34, -0.12, 0), Vector3(0.46, -0.16, 0)], 0.01, "#e8e4d8 g0.4", arm)
			_moving.append(arm)
			_lamp(Vector3(0.4, 1.9, 0.4), room, true)
		1: # Asleep before the television.
			rounded(Vector3(0.7, 0.45, 0.35), 0.08, Vector3(-0.45, 0.4, 0.3), SHADOW, room)
			rounded(Vector3(0.22, 0.95, 0.35), 0.08, Vector3(-0.8, 0.7, 0.3), SHADOW, room)
			var sleeper := _person(Vector3(-0.5, 0.55, 0.32), room, true)
			sleeper.rotation.z = 0.22
			box(Vector3(0.12, 0.42, 0.36), Vector3(0.75, 0.85, 0.35), SHADOW, room)
			box(Vector3(0.1, 0.5, 0.3), Vector3(0.78, 0.4, 0.35), SHADOW, room)
			_moving.append(box(Vector3(0.02, 0.36, 0.3), Vector3(0.68, 0.85, 0.36), "#bcd8ff g2", room))
		2: # Dancing with nobody.
			var dancer := _person(Vector3(0, 0.15, 0.38), room, false)
			tube([Vector3(0, 1.28, 0), Vector3(0.28, 1.2, 0.06), Vector3(0.42, 1.36, 0.02)], 0.035, SHADOW, dancer)
			tube([Vector3(0, 1.24, 0), Vector3(0.2, 1.08, -0.04), Vector3(0.32, 1.12, -0.05)], 0.035, SHADOW, dancer)
			_moving.append(dancer)
			box(Vector3(0.5, 0.6, 0.25), Vector3(1.0, 0.45, 0.25), SHADOW, room)
			cylinder(0.16, 0.02, Vector3(1.0, 0.78, 0.25), "#141414 r0.3", room)
			_lamp(Vector3(-1.0, 1.35, 0.3), room, false)
		3: # Nobody.
			rounded(Vector3(1.4, 0.3, 0.45), 0.05, Vector3(-0.25, 0.42, 0.32), "#dfe2da g0.35", room)
			box(Vector3(0.07, 0.95, 0.5), Vector3(-0.98, 0.62, 0.32), "#5a3f2c g0.15", room)
			rounded(Vector3(0.34, 0.13, 0.36), 0.05, Vector3(-0.72, 0.62, 0.32), "#ffffff g0.45", room)
			box(Vector3(0.4, 0.5, 0.35), Vector3(0.85, 0.4, 0.3), "#5a3f2c g0.15", room)
			_lamp(Vector3(0.85, 1.0, 0.3), room, false)
			box(Vector3(0.5, 0.4, 0.02), Vector3(0.0, 1.6, 0.03), "#6f8f78 g0.4", room)
		_: # Somebody at the window, who saw them.
			var waver := _person(Vector3(0.05, 0.15, 0.5), room, false)
			var hand := pivot(Vector3(0.17, 1.32, 0.02), waver)
			tube([Vector3.ZERO, Vector3(0.18, -0.02, 0.02), Vector3(0.2, 0.3, 0.05)], 0.036, SHADOW, hand)
			ball(0.05, Vector3(0.2, 0.35, 0.05), SHADOW, hand)
			_moving.append(hand)
			_lamp(Vector3(-0.8, 1.7, 0.3), room, true)


func _person(at: Vector3, room: Node3D, seated: bool) -> Node3D:
	var body := pivot(at, room)
	var low := 0.0 if seated else 0.78
	rounded(Vector3(0.34, 0.62, 0.2), 0.09, Vector3(0, low + 0.36, 0), SHADOW, body)
	ball(0.105, Vector3(0, low + 0.83, 0), SHADOW, body)
	cylinder(0.045, 0.12, Vector3(0, low + 0.7, 0), SHADOW, body)
	for side: float in [-1.0, 1.0]:
		if seated:
			tube([Vector3(0.05, 0.08, side * 0.06), Vector3(0.42, 0.08, side * 0.06), Vector3(0.42, -0.35, side * 0.06)], 0.06, SHADOW, body)
		else:
			tube([Vector3(side * 0.08, 0.85, 0), Vector3(side * 0.09, 0.02, 0)], 0.065, SHADOW, body)
	return body


func _lamp(at: Vector3, room: Node3D, hanging: bool) -> void:
	lathe([Vector2(0.2, 0), Vector2(0.11, 0.2), Vector2(0, 0.2)], at, "#fff0cc g2.2", room)
	tube([at, Vector3(at.x, WIDE.y if hanging else 0.15, at.z)], 0.012, SHADOW, room)


func _act() -> void:
	_moving[0].rotation.z = 0.42 * smoothstep(-0.2, 0.8, sin(_time * 1.1))
	(_moving[1] as MeshInstance3D).visible = sin(_time * 17.0) + sin(_time * 7.3) > -1.2
	_moving[2].rotation.y = sin(_time * 0.7) * 1.2
	_moving[2].position.x = sin(_time * 0.45) * 0.4
	_moving[3].rotation.z = 0.32 * sin(_time * 4.4) if fmod(_time, 7.0) < 3.4 else -0.5
