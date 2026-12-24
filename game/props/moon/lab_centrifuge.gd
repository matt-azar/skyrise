extends Prop
## The centrifuge. It does not care how much anything weighs here.

var is_open := false
var speed := 0.0

var _lid: Node3D
var _rotor: Node3D
var _needle: Node3D
var _lid_handle: Interactable
var _button: Interactable
var _hum: AudioStreamPlayer3D
var _wants := 0.0
var _left := 0.0


func _ready() -> void:
	_rotor = pivot(Vector3(0, 0.66, 0))
	cylinder(0.03, 0.12, Vector3(0, 0.02, 0), "#8b9194 r0.3 m0.8", _rotor)
	for i: int in 4:
		var arm := pivot(Vector3.ZERO, _rotor)
		arm.rotation.y = TAU * i / 4.0
		box(Vector3(0.03, 0.02, 0.2), Vector3(0, 0.05, 0.1), "#8b9194 r0.3 m0.8", arm)
		var tube_of := lathe([Vector2(0, 0), Vector2(0.022, 0.01), Vector2(0.026, 0.12), Vector2(0.03, 0.125), Vector2(0, 0.13)], Vector3(0, -0.05, 0.2), "#cfe0dc r0.05 a0.5", arm)
		tube_of.rotation.x = -0.35
		cylinder(0.018, 0.05, Vector3(0, -0.02, 0.19), ["#8d8a84 r1", "#5a5856 r1", "#c8651e r0.9", "#cfcac0 r0.9"][i], arm).rotation.x = -0.35
	_lid = pivot(Vector3(0, 0.875, -0.3))
	lathe([Vector2(0, 0.045), Vector2(0.0, 0.0), Vector2(0.325, 0.0), Vector2(0.33, 0.015), Vector2(0.27, 0.05), Vector2(0, 0.055)], Vector3(0, 0, 0.3), "#dfe2dc r0.45", _lid)
	rounded(Vector3(0.16, 0.025, 0.04), 0.01, Vector3(0, 0.045, 0.56), "#d2571e r0.5", _lid)
	var dial := pivot(Vector3(-0.05, 0.55, 0.325))
	cylinder(0.055, 0.01, Vector3.ZERO, "#f2f0e4 r0.5", dial).rotation.x = PI / 2.0
	words("RPM", 0.016, Vector3(0, -0.026, 0.007), Color("222222"), "sign", dial)
	_needle = pivot(Vector3(0, 0, 0.008), dial)
	box(Vector3(0.003, 0.046, 0.002), Vector3(0, 0.018, 0), "#c22a1a r0.5", _needle)
	cylinder(0.024, 0.025, Vector3(0.07, 0.53, 0.33), "#d2571e r0.5").rotation.x = PI / 2.0
	_lid_handle = handle("Open the lid", Vector3(0.6, 0.14, 0.6), Vector3(0, 0.92, 0), func(_player: Player) -> void: _swing_lid())
	_button = handle("Start the centrifuge", Vector3(0.28, 0.22, 0.08), Vector3(0, 0.53, 0.33), func(_player: Player) -> void: _start())
	_hum = loop("loop_moon_lab_centrifuge", Vector3(0, 0.6, 0), -14.0, 12.0)
	set_process(false)


func _swing_lid() -> void:
	if speed > 0.5:
		sound("vault_click", Vector3(0, 0.9, 0.2), -6.0)
		Captions.say(self, "The lid is locked while the rotor turns.")
		return
	is_open = not is_open
	_lid_handle.prompt = "Close the lid" if is_open else "Open the lid"
	sound("lid", Vector3(0, 0.9, 0), -10.0)
	create_tween().tween_property(_lid, ^"rotation:x", -1.25 if is_open else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func _start() -> void:
	if _wants > 0.0:
		_left = 0.0
		return
	if is_open:
		Captions.say(self, "The lid must be closed.")
		return
	sound("switch", Vector3(0, 0.5, 0.3), -6.0)
	_wants = 60.0
	_left = 14.0
	_button.prompt = "Stop the centrifuge"
	_hum.pitch_scale = 0.3
	_hum.play()
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and _wants > 0.0:
		_wants = 0.0
		_button.prompt = "Start the centrifuge"
	speed = move_toward(speed, _wants, delta * (12.0 if _wants > 0.0 else 9.0))
	_rotor.rotation.y += speed * delta
	_needle.rotation.z = lerpf(2.1, -2.1, speed / 70.0)
	_hum.pitch_scale = 0.3 + speed / 60.0
	if speed <= 0.0 and _wants == 0.0:
		_hum.stop()
		sound("elevator_ding", Vector3(0, 0.8, 0), -14.0, 1.4)
		set_process(false)
