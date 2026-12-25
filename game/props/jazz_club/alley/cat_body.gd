class_name LullAlleyCatBody
extends Node3D
## The cat itself: a skeleton that stands, walks, sits and eats. Paws stay where they are put and
## the legs work out how to reach them. Its nose points along +Z.
##
## tools/jazz_club/alley_cat.py makes the model, and draws the same poses.

const MODEL := "res://art/models/jazz_alley_cat/jazz_alley_cat.glb"

# Root height and depth; pitch of pelvis, spine, chest, neck and head; five of the tail; where the
# front paws are, forward and up; the back paws; and the hocks. Degrees, a positive one nose down.
const STAND: Array[float] = [0, 0, 0, 0, 0, 0, 0, -12, -8, -6, 0, 12, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const SIT: Array[float] = [-0.125, -0.03, -44, 2, 20, 2, 20, 38, 12, -4, 0, 0, -0.045, 0, -0.045, 0, 0.035, 0, 0.035, 0, 66]
const EAT: Array[float] = [-0.05, 0, 2, 2, 4, 78, -26, 20, 10, -10, -20, -20, 0.02, 0, 0.012, 0, 0.04, 0, 0.03, 0, 25]
const STRIDE := 0.13 # What a paw covers on the ground in a step.
const TAIL := 7

var pose: Array[float] = STAND
## Meters a second. The legs keep up with it.
var pace := 0.0
## Where the head turns, in radians, from the way the body points.
var look := Vector2.ZERO
var eyes_shut := false
var purring := false

var _now := PackedFloat32Array()
var _bones: Skeleton3D
var _ids: Dictionary[String, int] = {}
var _rest: Dictionary[String, Vector3] = {}
var _step := 0.0
var _clock := 0.0
var _head := Vector2.ZERO
var _lids := 0.0
var _blink := 2.0
var _eyes: Array[ShaderMaterial] = []
var _walking := 0.0


func _ready() -> void:
	_now = PackedFloat32Array(pose)
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(model)
	_bones = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i: int in _bones.get_bone_count():
		_ids[_bones.get_bone_name(i)] = i
		_rest[_bones.get_bone_name(i)] = _bones.get_bone_global_rest(i).origin
	var coat := StandardMaterial3D.new() # Its colors are in its points.
	coat.vertex_color_use_as_albedo = true
	coat.roughness = 0.62
	coat.rim_enabled = true
	coat.rim = 0.55
	coat.rim_tint = 0.3
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.material_override = coat
		mesh.extra_cull_margin = 0.4
	var skull := BoneAttachment3D.new()
	skull.bone_name = "head"
	_bones.add_child(skull)
	var whisker := Blocks.material("#d8d4cc r0.5")
	for side: float in [-1.0, 1.0]:
		var eye := ShaderMaterial.new()
		eye.shader = load("res://game/props/jazz_club/alley/cat_eye.gdshader")
		_eyes.append(eye)
		var ball_ := Blocks.add_mesh(skull, "Eye", Shapes.sphere(Vector3.ONE * 0.0222, eye, 18), Vector3(side * 0.0172, 0.0045, 0.0505))
		ball_.rotation = Vector3(-0.05, side * 0.3, 0)
		ball_.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for k: int in 4:
			var from := Vector3(side * 0.013, -0.014 - 0.002 * k, 0.053)
			var out := Vector3(side * (0.05 - 0.003 * k), 0.006 - 0.009 * k, 0.012)
			Blocks.add_mesh(skull, "Whisker", Shapes.tube(PackedVector3Array([from, from + out * 0.6 + Vector3(0, 0.003, 0), from + out]), 0.00035, whisker, 3), Vector3.ZERO)
	_pose_now()


## Takes a pose at once.
func become(wanted: Array[float]) -> void:
	pose = wanted
	pace = 0.0
	_walking = 0.0
	_now = PackedFloat32Array(pose)
	if _bones != null:
		_pose_now()


func _process(delta: float) -> void:
	_clock += delta
	var ease := 1.0 - exp(-5.5 * delta)
	for i: int in _now.size():
		_now[i] = lerpf(_now[i], pose[i], ease)
	_step = fposmod(_step + pace * delta * 0.64 / STRIDE, 1.0)
	_walking = move_toward(_walking, 1.0 if pace > 0.03 else 0.0, delta * 5.0)
	_head = _head.lerp(look.clamp(Vector2(-1.1, -0.6), Vector2(1.1, 0.6)), 1.0 - exp(-4.0 * delta))
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(2.0, 6.0)
	_lids = move_toward(_lids, 1.0 if eyes_shut or _blink < 0.0 else 0.0, delta * (4.0 if eyes_shut else 11.0))
	for eye: ShaderMaterial in _eyes:
		eye.set_shader_parameter(&"shut", _lids)
	_pose_now()


static func _turn(degrees: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(degrees))


## The turn that takes the way from one joint to the next from how it was made to how it is.
func _aim(from: Vector3, to: Vector3, a: String, c: String) -> Basis:
	var is_ := to - from
	var was := _rest[c] - _rest[a]
	return Basis(Vector3.RIGHT, -(atan2(is_.z, -is_.y) - atan2(was.z, -was.y)))


## Where the joint between two bones goes. `way` is 1 to bend it forward.
static func _bend(hip: Vector3, ankle: Vector3, one: float, two: float, way: float) -> Vector3:
	var gap := ankle - hip
	var far := clampf(Vector2(gap.y, gap.z).length(), absf(one - two) + 0.0001, one + two - 0.0001)
	var angle := atan2(gap.z, -gap.y) + way * acos(clampf((one * one + far * far - two * two) / (2.0 * one * far), -1.0, 1.0))
	return hip + Vector3(0, -cos(angle) * one, sin(angle) * one)


func _long(a: String, c: String) -> float:
	var way := _rest[c] - _rest[a]
	return Vector2(way.y, way.z).length()


## Where a paw is in its step: forward and up.
func _paw(phase: float) -> Vector2:
	var t := fposmod(_step + phase, 1.0)
	if t < 0.64:
		return Vector2(lerpf(0.5, -0.5, t / 0.64) * STRIDE, 0.0) * _walking
	var swing := (t - 0.64) / 0.36
	return Vector2(-0.5 * cos(PI * swing) * STRIDE, sin(PI * swing) * 0.03) * _walking


func _pose_now() -> void:
	var q := _now
	var at: Dictionary[String, Transform3D] = {}
	var breath := sin(_clock * (2.3 if not purring else 3.4))
	var bob := sin(_step * TAU * 2.0) * 0.004 * _walking
	at["pelvis"] = Transform3D(_turn(q[2]) * Basis(Vector3.UP, sin(_step * TAU) * 0.05 * _walking), _rest["pelvis"] + Vector3(0, q[0] + bob, q[1]))
	_chain(at, "spine", "pelvis", _turn(q[3] + breath * 0.7))
	_chain(at, "chest", "spine", _turn(q[4] - breath * 0.9) * Basis(Vector3.UP, -sin(_step * TAU) * 0.07 * _walking))
	_chain(at, "neck", "chest", Basis(Vector3.UP, _head.x * 0.4) * _turn(q[5] - rad_to_deg(_head.y) * 0.35))
	_chain(at, "head", "neck", Basis(Vector3.UP, _head.x * 0.6) * _turn(q[6] - rad_to_deg(_head.y) * 0.65 - bob * 500.0 + (4.0 * absf(sin(_clock * 11.5)) if pose == EAT else 0.0)))
	var up := "pelvis"
	for i: int in 5:
		var swish := sin(_clock * 1.1 - i * 0.7) * (0.05 + 0.05 * i) + sin(_clock * 0.37 + i) * 0.05
		_chain(at, "tail%d" % (i + 1), up, Basis(Vector3.UP, swish * 1.4 + (0.32 if pose == SIT else 0.0)) * _turn(q[TAIL + i]))
		up = "tail%d" % (i + 1)
	for side: int in 2:
		var s: String = ["_l", "_r"][side]
		var x := Vector3(1, 0, 0) * _rest["paw" + s].x
		var step := _paw([0.25, 0.75][side])
		var shoulder := at["chest"] * (_rest["arm" + s] - _rest["chest"])
		var ankle := _rest["paw" + s] + Vector3(0, q[12 + side * 2 + 1] + step.y, q[12 + side * 2] + step.x)
		var elbow := _bend(shoulder, ankle, _long("arm" + s, "wrist" + s), _long("wrist" + s, "paw" + s), -1.0)
		elbow.x = lerpf(shoulder.x, x.x, 0.5)
		at["arm" + s] = Transform3D(_aim(shoulder, elbow, "arm" + s, "wrist" + s), shoulder)
		at["wrist" + s] = Transform3D(_aim(elbow, ankle, "wrist" + s, "paw" + s), elbow)
		at["paw" + s] = Transform3D(_turn(step.y * 900.0), ankle)
		step = _paw([0.0, 0.5][side])
		var hip := at["pelvis"] * (_rest["thigh" + s] - _rest["pelvis"])
		ankle = _rest["foot" + s] + Vector3(0, q[16 + side * 2 + 1] + step.y, q[16 + side * 2] + step.x)
		var hock_turn := _turn(q[20] + step.x * -160.0 + step.y * 500.0)
		var hock := ankle + hock_turn * (_rest["hock" + s] - _rest["foot" + s])
		var knee := _bend(hip, hock, _long("thigh" + s, "shin" + s), _long("shin" + s, "hock" + s), 1.0)
		at["thigh" + s] = Transform3D(_aim(hip, knee, "thigh" + s, "shin" + s), hip)
		at["shin" + s] = Transform3D(_aim(knee, hock, "shin" + s, "hock" + s), knee)
		at["hock" + s] = Transform3D(hock_turn, hock)
		at["foot" + s] = Transform3D(_turn(step.y * 700.0), ankle)
	for bone: String in at:
		_bones.set_bone_global_pose(_ids[bone], at[bone])


func _chain(at: Dictionary[String, Transform3D], bone: String, parent: String, turn: Basis) -> void:
	at[bone] = Transform3D(at[parent].basis * turn, at[parent] * (_rest[bone] - _rest[parent]))
