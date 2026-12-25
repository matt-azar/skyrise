class_name SuburbSprinkler
extends Prop
## A sprinkler on the lawn and its timer on the wall. It throws a slow line of
## water that goes round. It sounds different to someone standing in it.

const REACH := 3.4

@export var tap_at := Vector3(3, 0.6, 0)
@export var tap_yaw := 0.0
@export var minutes := 1.5

var left := 0.0

var _head: Node3D
var _dial: Node3D
var _water: Array[GPUParticles3D] = []
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _wet := 0.0


func _ready() -> void:
	cylinder(0.09, 0.02, Vector3(0, 0.02, 0), "#3a7a55 r0.4")
	cylinder(0.016, 0.16, Vector3(0, 0.1, 0), "brass")
	_head = pivot(Vector3(0, 0.19, 0))
	rounded(Vector3(0.035, 0.03, 0.16), 0.01, Vector3.ZERO, "brass", _head)
	var hose: Array[Vector3] = []
	var flat := Vector3(tap_at.x, 0, tap_at.z)
	for i: int in 25:
		var t := i / 24.0
		hose.append(flat * t + flat.cross(Vector3.UP).normalized() * sin(t * TAU) * 0.35 + Vector3(0, 0.025, 0))
	tube(hose, 0.012, "#3f8a5c r0.5")
	tube([flat + Vector3(0, 0.02, 0), flat + Vector3(0, tap_at.y - 0.1, 0)], 0.012, "#3f8a5c r0.5")
	for i: int in 2:
		_water.append(_jet(PI * i))
	_hiss = loop("loop_suburb_sprinkler", Vector3(0, 0.2, 0), -9.0, 18.0)
	var timer := pivot(tap_at)
	timer.rotation.y = deg_to_rad(tap_yaw)
	rounded(Vector3(0.13, 0.17, 0.07), 0.015, Vector3(0, 0, 0.035), "#e8e4d6 r0.4", timer)
	_dial = pivot(Vector3(0, 0.01, 0.075), timer)
	var face := cylinder(0.045, 0.016, Vector3.ZERO, "#3a7a55 r0.4", _dial)
	face.rotation.x = PI / 2.0
	box(Vector3(0.008, 0.045, 0.01), Vector3(0, 0.018, 0.01), "#f4f0e4 r0.4", _dial)
	words("LAWN", 0.016, Vector3(0, -0.062, 0.071), Color("#2b2d33"), "sign", timer)
	_handle = handle("Wind the sprinkler timer", Vector3(0.2, 0.24, 0.12), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		if left > 0.0:
			stop()
		else:
			start(), timer)
	set_process(false)


func start() -> void:
	left = minutes * 60.0
	sound("suburb_line", tap_at, -8.0)
	_hiss.play()
	for jet: GPUParticles3D in _water:
		jet.emitting = true
	_handle.prompt = "Turn off the sprinkler"
	set_process(true)


func stop() -> void:
	left = 0.0
	sound("suburb_key", tap_at, -10.0)
	_hiss.stop()
	for jet: GPUParticles3D in _water:
		jet.emitting = false
	_handle.prompt = "Wind the sprinkler timer"
	_dial.rotation.z = 0.0
	set_process(false)


func _process(delta: float) -> void:
	left -= delta
	_head.rotation.y = wrapf(_head.rotation.y + delta * 0.7, 0.0, TAU)
	for i: int in 2:
		_water[i].rotation.y = _head.rotation.y + PI * i
	_dial.rotation.z = -TAU * 0.8 * clampf(left / (minutes * 60.0), 0.0, 1.0)
	_wet -= delta
	var who := SuburbTown.of(self).player()
	if who != null and _wet <= 0.0:
		var away := to_local(who.global_position)
		var turn := absf(wrapf(atan2(away.x, away.z) - _head.rotation.y, -PI / 2.0, PI / 2.0))
		if Vector2(away.x, away.z).length() < REACH and turn < 0.22:
			_wet = 1.6
			sound("suburb_drip", away + Vector3(0, 1.4, 0), -4.0, 0.7)
			sound("rustle", away + Vector3(0, 1.2, 0), -10.0, 1.7)
	if left <= 0.0:
		stop()


func _jet(turn: float) -> GPUParticles3D:
	var drops := GPUParticles3D.new()
	drops.position = Vector3(0, 0.2, 0)
	drops.rotation.y = turn
	drops.amount = 170
	drops.lifetime = 0.95
	drops.emitting = false
	drops.visibility_aabb = AABB(Vector3(-4, -0.5, -4), Vector3(8, 3, 8))
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3(0, 0.95, 1)
	motion.spread = 6.0
	motion.initial_velocity_min = 3.4
	motion.initial_velocity_max = 5.6
	motion.gravity = Vector3(0, -8.0, 0)
	drops.process_material = motion
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.05)
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(0.85, 0.92, 1.0, 0.5)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	clear.roughness = 0.2
	drop.material = clear
	drops.draw_pass_1 = drop
	add_child(drops)
	return drops
