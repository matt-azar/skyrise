class_name MobyChaseFlock
extends MultiMeshInstance3D
## The white sea-birds that keep the whale company. They wheel over a place, fly in
## a file toward one, or hang in the air. One of them may sit on a perch.

enum Mind { WHEEL, FILE, HOVER, LEAVE }

const COUNT := 34

var mind := Mind.WHEEL
## The place they care about, and how wide and high they keep around it.
var middle := Vector3.ZERO
var reach := 11.0
var height := 5.0
## Where one of them rides, or infinity for nowhere.
var perch := Vector3.INF
## The player's eyes, which they keep a wing's breadth away from.
var eyes := Vector3.INF

var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _phase := PackedFloat32Array()
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _seated := 0.0


func _init() -> void:
	_dice.seed = 7
	_at.resize(COUNT)
	_way.resize(COUNT)
	_phase.resize(COUNT)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = MobyChaseWorld.shape("Gull")
	multimesh.instance_count = COUNT
	material_override = MobyChaseWorld.wood(0.0, 0.0)
	(material_override as ShaderMaterial).set_shader_parameter(&"beats", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000)


## Puts them all where they are going, at once.
func gather() -> void:
	for i: int in COUNT:
		var a := _dice.randf() * TAU
		var r := reach * _dice.randf_range(0.3, 1.3)
		_at[i] = middle + Vector3(cos(a) * r, height * _dice.randf_range(0.4, 1.6), sin(a) * r)
		_way[i] = Vector3(-sin(a), 0, cos(a)) * 6.0
		_phase[i] = _dice.randf() * TAU


func tick(delta: float) -> void:
	_clock += delta
	_seated = move_toward(_seated, 1.0 if perch.is_finite() else 0.0, delta * 0.4)
	for i: int in COUNT:
		var own := float(i) / COUNT
		var a := own * TAU * 3.0 + _clock * (0.42 + 0.16 * sin(i * 1.7)) * (1.0 if i % 5 else -1.0)
		var r := reach * (0.35 + 0.95 * fposmod(own * 7.31, 1.0))
		var goal := middle + Vector3(cos(a) * r, height * (0.45 + 1.1 * fposmod(own * 5.17, 1.0)) + sin(_clock * 0.9 + i) * 0.7, sin(a) * r)
		var speed := 8.0
		match mind:
			Mind.FILE: # "In long Indian file", so each follows the one before
				if i > 0:
					goal = _at[i - 1] - _way[i - 1].normalized() * 1.5
				speed = 11.0
			Mind.HOVER:
				goal = middle + Vector3(cos(own * 40.0) * r * 0.7, height * (0.5 + 0.6 * own) + sin(_clock * 1.3 + i) * 0.4, sin(own * 40.0) * r * 0.7)
				speed = 5.0
			Mind.LEAVE:
				goal = _at[i] + Vector3(sin(own * 9.0) * 30.0, 6.0, -60.0)
				speed = 10.0
		var way := _way[i]
		var to := goal - _at[i]
		way = way.lerp(to.limit_length(speed), 1.0 - exp(-delta * (2.4 if mind != Mind.FILE else 3.4)))
		if eyes.is_finite():
			var clear := _at[i] - eyes
			if clear.length() < 4.0:
				way += clear.normalized() * (4.0 - clear.length()) * 14.0 * delta
				_at[i] = eyes + clear.normalized() * maxf(clear.length(), 2.2)
		_way[i] = way
		_at[i] += way * delta
		var at := _at[i]
		var sitting := i == 0 and _seated > 0.0
		if sitting:
			at = at.lerp(perch, smoothstep(0.0, 1.0, _seated)) if perch.is_finite() else at
			_at[i] = at
		var effort := clampf(0.5 + way.y * 0.35 + (0.5 if mind == Mind.HOVER else 0.0) - 0.05 * way.length(), 0.08, 1.0)
		_phase[i] += delta * (9.0 + 7.0 * effort)
		var flat := Vector3(way.x, way.y * 0.4, way.z)
		var facing := Basis.looking_at(flat.normalized() if flat.length() > 0.3 else Vector3.FORWARD, Vector3.UP)
		if not sitting:
			var turn := way.cross(to).y
			facing = facing * Basis(Vector3.BACK, clampf(turn * 0.02, -0.7, 0.7))
		multimesh.set_instance_transform(i, Transform3D(facing.scaled_local(Vector3.ONE * (1.15 + 0.25 * own)), at))
		var wing := 0.16 + sin(_phase[i]) * 0.75 * effort
		multimesh.set_instance_custom_data(i, Color(lerpf(wing, 0.1, _seated if sitting else 0.0), _seated if sitting and perch.is_finite() else 0.0, 0, 0))
