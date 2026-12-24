class_name MobyMastheadStove
extends Prop
## The loft's stove. It is never quite out, and it likes canvas ends.

const FED := 60.0

var _fire: MeshInstance3D
var _light: OmniLight3D
var _sound: AudioStreamPlayer3D
var _door: Node3D
var _left := 0.0
var _swing := 0.0
var _time := 0.0


func _ready() -> void:
	var art := BowlingAssembly.new()
	var iron := "#232425 r0.55 m0.6"
	art.lathe([Vector2(0, 0.2), Vector2(0.17, 0.2), Vector2(0.2, 0.24), Vector2(0.235, 0.36), Vector2(0.23, 0.6), Vector2(0.19, 0.74), Vector2(0.215, 0.77), Vector2(0.215, 0.79), Vector2(0.0, 0.8)], Vector3.ZERO, iron, Vector3.ZERO, 24)
	for i: int in 4:
		var a := TAU * (i + 0.5) / 4.0
		art.tube([Vector3(sin(a) * 0.15, 0.23, cos(a) * 0.15), Vector3(sin(a) * 0.2, 0.15, cos(a) * 0.2), Vector3(sin(a) * 0.18, 0.05, cos(a) * 0.18), Vector3(sin(a) * 0.22, 0.012, cos(a) * 0.22)], 0.016, iron, 7)
	for y: float in [0.3, 0.68]:
		art.lathe([Vector2(0.2, 0), Vector2(0.24, 0.004), Vector2(0.24, 0.016), Vector2(0.2, 0.02)], Vector3(0, y, 0), "#3a3c3d r0.45 m0.7", Vector3.ZERO, 24)
	art.cylinder(0.065, 3.9, Vector3(0, 2.73, -0.1), iron, Vector3.ZERO, 14)
	art.cylinder(0.065, 0.3, Vector3(0, 0.88, -0.1), iron, Vector3.ZERO, 14)
	art.cylinder(0.12, 0.02, Vector3(0, 4.96, -0.1), iron, Vector3.ZERO, 16)
	for y: float in [1.5, 2.7, 3.9]:
		art.cylinder(0.07, 0.03, Vector3(0, y, -0.1), "#3a3c3d r0.45 m0.7", Vector3.ZERO, 14)
	art.box(Vector3(0.9, 0.03, 0.85), Vector3(0, 0.015, 0.05), "#5b5f62 r0.8 m0.2")
	# A kettle that has just stopped, and a basket of ends.
	art.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.085, 0.03), Vector2(0.07, 0.1), Vector2(0.03, 0.12), Vector2(0.028, 0.128), Vector2(0.01, 0.132), Vector2(0.012, 0.15), Vector2(0, 0.152)], Vector3(0.03, 0.8, 0.09), "#6d4a30 r0.35 m0.75", Vector3.ZERO, 18)
	art.tube([Vector3(0.1, 0.84, 0.1), Vector3(0.14, 0.87, 0.11), Vector3(0.155, 0.92, 0.115)], 0.01, "#6d4a30 r0.35 m0.75", 7)
	art.tube([Vector3(-0.03, 0.9, 0.08), Vector3(-0.02, 0.98, 0.085), Vector3(0.08, 0.98, 0.1), Vector3(0.09, 0.9, 0.1)], 0.005, "#26282a r0.6 m0.6", 6)
	art.lathe([Vector2(0, 0.02), Vector2(0.13, 0.02), Vector2(0.17, 0.24), Vector2(0.18, 0.25), Vector2(0.165, 0.25), Vector2(0.13, 0.1), Vector2(0, 0.1)], Vector3(0.5, 0.0, 0.2), "#7d6a48 r0.95", Vector3.ZERO, 16)
	for i: int in 7:
		art.rounded(Vector3(0.12, 0.05, 0.09), 0.02, Vector3(0.5 + sin(i * 2.4) * 0.07, 0.2 + i * 0.013, 0.2 + cos(i * 2.4) * 0.07), ["#b5a88a r0.95", "#9c8f72 r0.95"][i % 2], Vector3(i * 13 % 30, i * 50, i * 17 % 25))
	part(art.build(), Vector3.ZERO)
	_door = pivot(Vector3(-0.085, 0.47, 0.232))
	var leaf := BowlingAssembly.new()
	leaf.rounded(Vector3(0.18, 0.16, 0.014), 0.006, Vector3(0.085, 0, 0), "#2c2e2f r0.5 m0.6")
	for i: int in 4:
		leaf.box(Vector3(0.022, 0.05, 0.002), Vector3(0.035 + i * 0.034, -0.03, 0.0075), "#ff8a3a g2.2")
	leaf.tube([Vector3(0.155, 0.0, 0.007), Vector3(0.155, 0.0, 0.035), Vector3(0.155, 0.03, 0.04)], 0.005, "#9a7a3e r0.4 m0.85", 6)
	part(leaf.build(), Vector3.ZERO, _door)
	_fire = ball(0.065, Vector3(0, 0.46, 0.185), "#ff7a2c g3")
	_fire.scale = Vector3(1, 0.85, 0.5)
	_light = lamp(Vector3(0, 0.6, 0.55), Color("ff9a50"), 0.55, 4.5)
	_sound = loop("loop_mall_crackle", Vector3(0, 0.5, 0), -20.0, 6.0)
	_sound.autoplay = true
	_sound.play.call_deferred()
	Blocks.add_shape(self, "Body", Vector3(0.48, 1.0, 0.48), Vector3(0, 0.5, 0))
	handle("Feed the stove", Vector3(0.4, 0.4, 0.2), Vector3(0, 0.52, 0.24), func(_player: Player) -> void:
		_swing = 2.2
		_left = FED
		sound("moby_masthead_lid", Vector3(0, 0.5, 0.2), -10.0, 0.7)
		_sound.volume_db = -11.0
		set_process(true))


func _process(delta: float) -> void:
	_time += delta
	_left = maxf(0.0, _left - delta)
	_swing = maxf(0.0, _swing - delta)
	_door.rotation.y = -1.7 * smoothstep(0.0, 0.5, _swing) * smoothstep(0.0, 0.4, 2.2 - _swing)
	var warm := minf(1.0, _left / 20.0)
	_light.light_energy = (0.5 + 0.9 * warm) * (0.9 + 0.1 * sin(_time * 7.3) * sin(_time * 3.1))
	if _left <= 0.0:
		_sound.volume_db = -20.0


func is_fed() -> bool:
	return _left > 0.0
