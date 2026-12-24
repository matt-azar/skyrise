extends "res://game/props/mall/video/shop.gd"
## A hydraulic chair. Sit in it, pump it up with Space, let it down with Q and
## spin it with R. It can also be spun from outside.

const LOW := 0.0
const HIGH := 0.34
const HINT := "[Space]  Pump up      [Q]  Let down      [R]  Spin      Walk to stand up"

@export var paint := "#c84a78 r0.35"

var lift := 0.0

var _top: Node3D
var _seat: Seat
var _speed := 0.0
var _goal := 0.0
var _told := false
var _pedal: Node3D
var _dots := 0


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.32, 0), Vector2(0.32, 0.03), Vector2(0.28, 0.05), Vector2(0.09, 0.09), Vector2(0.075, 0.2), Vector2(0, 0.2)], Vector3.ZERO, "chrome")
	_pedal = pivot(Vector3(0.1, 0.09, 0.1))
	box(Vector3(0.05, 0.015, 0.3), Vector3(0.1, 0, 0.12), "chrome", _pedal)
	box(Vector3(0.09, 0.02, 0.07), Vector3(0.1, 0.01, 0.27), "#1d1f24 r0.8", _pedal)
	_top = pivot(Vector3(0, 0.2, 0))
	cylinder(0.045, 0.5, Vector3(0, -0.12, 0), "chrome", _top)
	rounded(Vector3(0.52, 0.12, 0.5), 0.045, Vector3(0, 0.26, 0.02), paint, _top)
	var back := rounded(Vector3(0.5, 0.52, 0.09), 0.04, Vector3(0, 0.56, -0.25), paint, _top)
	back.rotation.x = -0.12
	rounded(Vector3(0.26, 0.13, 0.07), 0.03, Vector3(0, 0.9, -0.3), paint, _top)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.29, 0.22, -0.2), Vector3(side * 0.31, 0.42, -0.2), Vector3(side * 0.31, 0.46, -0.1), Vector3(side * 0.31, 0.46, 0.18), Vector3(side * 0.3, 0.36, 0.24), Vector3(side * 0.28, 0.22, 0.2)], 0.014, "chrome", _top)
		rounded(Vector3(0.06, 0.035, 0.3), 0.015, Vector3(side * 0.31, 0.475, 0.03), "#1d1f24 r0.5", _top)
	tube([Vector3(-0.16, 0.2, 0.24), Vector3(-0.16, -0.02, 0.44), Vector3(0.16, -0.02, 0.44), Vector3(0.16, 0.2, 0.24)], 0.013, "chrome", _top)
	box(Vector3(0.34, 0.015, 0.14), Vector3(0, -0.02, 0.44), "chrome", _top)
	weld()
	weld(_pedal)
	weld(_top)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.32, 0.02)
	_seat.size = Vector3(0.56, 1.05, 0.56)
	_top.add_child(_seat)
	handle("Spin the chair", Vector3(0.56, 0.6, 0.16), Vector3(0, 0.66, -0.3), func(_player: Player) -> void: spin(9.0), _top)


func sitter() -> Player:
	return _seat.sitter


func spin(speed: float) -> void:
	_speed = clampf(_speed + speed, -14.0, 14.0)
	sound("mall_v_chair_spin", Vector3(0, 0.4, 0), -12.0, randf_range(0.9, 1.1))


func pump() -> void:
	_goal = minf(_goal + 0.057, HIGH)
	sound("mall_v_pump", Vector3(0, 0.2, 0), -8.0, 0.9 + _goal)
	var tween := create_tween()
	tween.tween_property(_pedal, "rotation:x", 0.2, 0.1)
	tween.tween_property(_pedal, "rotation:x", 0.0, 0.2)
	if _goal >= HIGH and not _told:
		_told = true
		Captions.say(self, "That is as high as it goes. It is not nothing.")


func let_down() -> void:
	if _goal > 0.0:
		sound("mall_v_hiss", Vector3(0, 0.2, 0), -8.0)
	_goal = LOW


func _unhandled_input(event: InputEvent) -> void:
	if _seat.sitter == null or event.is_echo():
		return
	if event is InputEventKey and event.is_pressed():
		match (event as InputEventKey).physical_keycode:
			KEY_SPACE:
				pump()
			KEY_Q:
				let_down()
			KEY_R:
				spin(5.5)


func _process(delta: float) -> void:
	var by := _seat.sitter
	if by != null and _dots == 0:
		_dots = 1
		by.hint_changed.emit(HINT)
	elif by == null and _dots == 1:
		_dots = 0
		let_down()
	if absf(lift - _goal) > 0.0005:
		lift = move_toward(lift, _goal, delta * (0.22 if _goal > lift else 0.3))
		_top.position.y = 0.2 + lift
	if absf(_speed) > 0.01:
		_top.rotation.y += _speed * delta
		if by != null:
			by.yaw = wrapf(by.yaw + _speed * delta, -PI, PI)
		_speed = move_toward(_speed * exp(-0.5 * delta), 0.0, delta * 0.5)
	elif by == null and not is_zero_approx(_top.rotation.y): # They always end up facing the glass.
		_top.rotation.y = lerp_angle(_top.rotation.y, 0.0, 1.0 - exp(-1.5 * delta))
		if absf(wrapf(_top.rotation.y, -PI, PI)) < 0.002:
			_top.rotation.y = 0.0
