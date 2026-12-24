extends Prop
## Tumbler. Walks round his table, bumps into nothing, and apologizes.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const LINES: Array[String] = ["robot_1", "robot_2", "robot_3"]
const ROUND := 0.27

var walking := false

var _body: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _motor: AudioStreamPlayer3D
var _voice: Voice
var _handle: Interactable
var _clock := 0.0
var _left := 0.0
var _next := 0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	rounded(Vector3(0.15, 0.13, 0.1), 0.014, Vector3(0, 0.145, 0), "#e8e4da r0.4", _body)
	box(Vector3(0.1, 0.045, 0.004), Vector3(0, 0.155, 0.051), "#d04030 r0.4", _body)
	words("OK", 0.034, Vector3(0, 0.155, 0.0535), Color("f2e2cc"), "bold", _body)
	rounded(Vector3(0.12, 0.08, 0.09), 0.014, Vector3(0, 0.255, 0), "#e8e4da r0.4", _body)
	box(Vector3(0.092, 0.036, 0.004), Vector3(0, 0.258, 0.0455), "#1d1f24 r0.3", _body)
	for x: float in [-0.022, 0.022]:
		ball(0.009, Vector3(x, 0.258, 0.047), "#ff5040 g2.5", _body)
	cylinder(0.003, 0.03, Vector3(0, 0.31, 0), "chrome", _body)
	ball(0.009, Vector3(0, 0.33, 0), "#f0b040 r0.4", _body)
	for side: float in [-1.0, 1.0]:
		var leg := pivot(Vector3(side * 0.038, 0.09, 0), _body)
		rounded(Vector3(0.045, 0.05, 0.05), 0.008, Vector3(0, -0.03, 0), "#8a8c94 r0.4 m0.4", leg)
		rounded(Vector3(0.052, 0.03, 0.085), 0.008, Vector3(0, -0.075, 0.012), "#3a3c44 r0.5", leg)
		_legs.append(leg)
		var arm := pivot(Vector3(side * 0.09, 0.19, 0), _body)
		rounded(Vector3(0.024, 0.1, 0.03), 0.008, Vector3(0, -0.04, 0), "#8a8c94 r0.4 m0.4", arm)
		_arms.append(arm)
	Squash.parts(_body)
	for limb: Node3D in _legs + _arms:
		Squash.parts(limb)
	_motor = loop("loop_mall_robot", Vector3(0, 0.1, 0), -12.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), -4.0)
	_handle = handle("Press his button", Vector3(0.62, 0.36, 0.62), Vector3(0, 0.18, 0), func(_player: Player) -> void:
		if walking:
			_stop()
		else:
			_start())
	_body.position = Vector3(ROUND, 0, 0)
	set_process(false)


func _start() -> void:
	walking = true
	_left = 40.0
	_handle.prompt = "Stop him"
	_motor.play()
	_voice.speak("mall_west16/" + LINES[_next])
	_next = (_next + 1) % LINES.size()
	set_process(true)


func _stop() -> void:
	walking = false
	_handle.prompt = "Press his button"
	_motor.stop()
	sound("click", Vector3(0, 0.1, 0), -10.0)
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	_left -= delta
	var angle := _clock * 0.42
	_body.position = Vector3(cos(angle) * ROUND, absf(sin(_clock * 6.28)) * 0.004, sin(angle) * ROUND)
	_body.rotation = Vector3(0, -angle + PI, sin(_clock * 6.28) * 0.05)
	for i: int in 2:
		var swing := sin(_clock * 6.28 + i * PI) * 0.35
		_legs[i].rotation.x = swing
		_arms[i].rotation.x = -swing * 1.3
	if _left <= 0.0:
		_stop()
