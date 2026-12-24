class_name LabLifeShower
extends LabLife
## The emergency shower and eyewash. The pipes are in the prop's data, against the
## wall behind it. Both do exactly what they say.

const ROSE := Vector3(0, 2.18, 0.5)
const BASIN := Vector3(0, 0.98, 0.22)

var is_raining := false
var is_washing := false

var _rain: GPUParticles3D
var _hiss: AudioStreamPlayer3D
var _chain: Node3D
var _pull: Interactable
var _paddle: Node3D
var _wash: Interactable
var _jets: Array[MeshInstance3D] = []
var _trickle: AudioStreamPlayer3D
var _wet_for := 0.0


func _ready() -> void:
	_chain = pivot(Vector3(0.27, 2.2, 0.42))
	tube([Vector3.ZERO, Vector3(0, -0.72, 0)], 0.004, "#b9bcbd r0.35 m0.85", _chain)
	var ring: Array[Vector3] = [Vector3(-0.05, -0.8, 0), Vector3(0.05, -0.8, 0), Vector3(0, -0.715, 0), Vector3(-0.05, -0.8, 0)]
	tube(ring, 0.006, "#e0b01c r0.5", _chain)
	_pull = handle("Pull the chain", Vector3(0.2, 0.5, 0.2), Vector3(0.27, 1.55, 0.42), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(_chain, ^"position:y", 2.12, 0.12)
		tween.tween_property(_chain, ^"position:y", 2.2, 0.4).set_trans(Tween.TRANS_BACK)
		noise("lab_life_chain", ROSE, -6.0)
		_shower(not is_raining))
	_rain = Ironwork.puffs(self, ROSE, 150, 0.62, 0.016, Color(0.8, 0.9, 0.96, 0.55))
	var how := _rain.process_material as ParticleProcessMaterial
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	how.emission_sphere_radius = 0.1
	how.direction = Vector3.DOWN
	how.spread = 9.0
	how.initial_velocity_min = 0.6
	how.initial_velocity_max = 1.2
	_hiss = loop("loop_lab_life_shower", ROSE, -8.0, 12.0)
	_paddle = pivot(BASIN + Vector3(0.17, 0.02, 0.06))
	rounded(Vector3(0.09, 0.012, 0.09), 0.004, Vector3(0.045, 0, 0), "#e0b01c r0.5", _paddle)
	_wash = handle("Push the eyewash paddle", Vector3(0.44, 0.22, 0.36), BASIN + Vector3(0.05, 0.08, 0), func(_player: Player) -> void: _eyes(not is_washing))
	for side: float in [-1.0, 1.0]:
		var arc: Array[Vector3] = []
		for i: int in 9:
			var t := i / 8.0
			arc.append(BASIN + Vector3(side * lerpf(0.075, 0.01, t), 0.07 + 0.36 * t * (1.0 - t), 0.02))
		_jets.append(tube(arc, 0.006, "#d8ecf4 r0.05 a0.5"))
		_jets[-1].hide()
	_trickle = loop("loop_water_tap", BASIN, -12.0, 9.0)
	set_process(false)


func _shower(now: bool) -> void:
	is_raining = now
	_rain.emitting = now
	_pull.prompt = "Pull it again" if now else "Pull the chain"
	if now:
		_hiss.play()
		set_process(true)
		_wet_for = 0.0
	else:
		_hiss.stop()


func _eyes(now: bool) -> void:
	is_washing = now
	for jet: MeshInstance3D in _jets:
		jet.visible = now
	_paddle.rotation.z = -0.4 if now else 0.0
	_wash.prompt = "Let the paddle up" if now else "Push the eyewash paddle"
	noise("click", BASIN, -10.0, 0.6)
	if now:
		_trickle.play()
		say("Two small fountains. A sign says: three eyes, take turns.", 4.0)
		set_process(true)
	else:
		_trickle.stop()


func _process(delta: float) -> void:
	if away() > 9.0:
		if is_raining:
			_shower(false)
		if is_washing:
			_eyes(false)
	var local := to_local(visitor().global_position)
	if is_raining and Vector2(local.x - ROSE.x, local.z - ROSE.z).length() < 0.4:
		_wet_for += delta
		if _wet_for > 1.5 and _wet_for - delta <= 1.5:
			say("Rinsed. You were not dirty. It is the thought.")
	if not is_raining and not is_washing:
		set_process(false)
