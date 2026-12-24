extends PenthouseRoom
## A walk-in shower. The water falls, it steams, and it is always warm.

const HOT := &"penthouse_hot_water"

var running := false

var _rain: Node3D
var _hiss: AudioStreamPlayer3D
var _steam: CPUParticles3D
var _wheel: Node3D
var _tap: Interactable
var _wet := false


func _ready() -> void:
	_rain = pivot(Vector3(0, 0, -0.18))
	var falling := ShaderMaterial.new()
	falling.shader = load("res://game/props/penthouse/bedroom_falling.gdshader") as Shader
	for ring: int in 3:
		var reach := 0.045 + ring * 0.055
		part(Shapes.lathe(PackedVector2Array([Vector2(reach * 1.25, 0.02), Vector2(reach, 2.16)]), falling, 20), Vector3.ZERO, _rain)
	_rain.hide()
	_steam = mist(Vector3(0, 0.6, -0.1), Color(0.88, 0.9, 0.88, 0.14), 18, Vector3(0.5, 0.5, 0.5), 0.2, 3.4, 0.6)
	_hiss = loop("loop_" + S + "shower", Vector3(0, 1.0, 0), -8.0, 13.0)
	_wheel = pivot(Vector3(0.0, 1.12, -0.66))
	for i: int in 3:
		rounded(Vector3(0.13, 0.016, 0.016), 0.007, Vector3.ZERO, "pent_brass", _wheel).rotation.z = i * PI / 3.0
	var hub := cylinder(0.022, 0.03, Vector3(0, 0, 0.01), "pent_brass", _wheel)
	hub.rotation.x = PI / 2.0
	merge_parts(_wheel)
	_tap = handle("Turn on the shower", Vector3(0.22, 0.24, 0.12), _wheel.position, func(_player: Player) -> void:
		sound(S + "tap", _wheel.position, -8.0)
		create_tween().tween_property(_wheel, "rotation:z", 0.0 if running else -2.0, 0.4)
		_run(not running))
	var clock := Timer.new()
	clock.wait_time = 0.3
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)


func _run(now: bool) -> void:
	running = now
	_rain.visible = now
	_steam.emitting = now
	_tap.prompt = "Turn off the shower" if now else "Turn on the shower"
	if now:
		add_to_group(HOT)
		_hiss.play()
	else:
		remove_from_group(HOT)
		_hiss.stop()
		_wet = false


func _look_about() -> void:
	if running and not _wet and to_local((get_tree().get_first_node_in_group(&"player") as Node3D).global_position).length() < 0.5:
		_wet = true
		Captions.say(self, "Warm, right away. Your clothes will forgive you.")
