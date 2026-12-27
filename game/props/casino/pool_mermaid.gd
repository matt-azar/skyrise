class_name CasinoPoolMermaid
extends Prop
## Marina, the clockwork mermaid. She rests on a clam at the bottom of the pool until somebody
## works the panel in the Porthole bar. The origin is under her clam, and +Z faces the big window.

const MODEL := "res://art/models/casino_mermaid/casino_mermaid.glb"
const GOLD := Color("e0ab3c")
const SEAT := Vector3(0, 0.42, 0.05) ## Of her hips on the clam
const STAGE := Vector3(0.75, 1.2, -0.9)
const SEGMENTS := 6
const ACTS: Dictionary[String, float] = {"swim": 4.0, "loop": 3.4, "wave": 3.2, "bubbles": 3.2, "kiss": 3.2} ## Seconds

var act := "" ## What she is doing, or "" at rest.

var _body: Node3D
var _waist: Node3D
var _head: Node3D
var _tail: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _key: Node3D
var _skeleton: Skeleton3D
var _bones: Dictionary[int, Node3D] = {} ## The pivot that each bone follows
var _bubbles: GPUParticles3D
var _time := 0.0
var _clock := 0.0
var _resting := true
var _still_for := 0.0
var _spin := 0.0


func _ready() -> void:
	_make_her()
	_make_key()
	FloorManager.when_complete(func() -> void:
		var pool := CasinoPoolBasin.of(self)
		if pool != null:
			_bubbles = pool.bubbles(_head, 90, 1.6, 0.05)
			_bubbles.position = Vector3(0, 0.03, 0.1))
	_pose(100.0)
	set_process(false)


## Her pivots are where `tools/casino/mermaid.py` put her joints. The skeleton follows them.
func _make_her() -> void:
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.name = "Marina"
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.material_override = Blocks.material("casino_pool_scales")
		part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body = pivot(SEAT)
	_waist = pivot(Vector3.ZERO, _body)
	_head = pivot(Vector3(0, 0.5065, 0.0143), _waist)
	for side: float in [-1.0, 1.0]:
		var shoulder := pivot(Vector3(side * 0.1317, 0.372, 0.0081), _waist)
		_arms.append(shoulder)
		_elbows.append(pivot(Vector3(0, -0.1985, 0), shoulder))
	for i: int in SEGMENTS:
		_tail.append(pivot(Vector3(0, -0.125 if i > 0 else 0.0, 0), _tail[-1] if i > 0 else _body))
	var joints: Dictionary[String, Node3D] = {"Hips": _body, "Waist": _waist, "Head": _head, "ArmA": _arms[0], "ElbowA": _elbows[0], "ArmB": _arms[1], "ElbowB": _elbows[1]}
	for i: int in SEGMENTS:
		joints["Tail%d" % i] = _tail[i]
	for bone: String in joints:
		_bones[_skeleton.find_bone(bone)] = joints[bone]


## Brass, in the small of her back. It turns as she works.
func _make_key() -> void:
	_key = pivot(Vector3(0, 0.2, -0.02), _waist)
	var key := CasinoPoolWet.new()
	key.put(Shapes.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.022, 0.018), Vector2(0.012, 0.024), Vector2(0.012, 0.09), Vector2(0.017, 0.096), Vector2(0.012, 0.106), Vector2(0, 0.108)]), null, 12), GOLD, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	for side: float in [-1.0, 1.0]:
		var loop_of: Array[Vector3] = []
		for k: int in 17:
			var a := TAU * k / 16.0
			loop_of.append(Vector3(side * (0.048 + cos(a) * 0.04), sin(a) * (0.034 - cos(a) * -0.008), -0.1))
		key.pipe(loop_of, 0.007, GOLD, 8)
	key.done(_key)


## Starts one of ACTS, from wherever she is.
func perform(what: String) -> void:
	if not ACTS.has(what):
		return
	act = what
	_time = 0.0
	_resting = false
	_still_for = 0.0
	sound("casino_pool_ratchet", _body.position, -14.0, randf_range(0.95, 1.05))
	set_process(true)


func is_done() -> bool:
	return act.is_empty()


## Back to her clam.
func rest() -> void:
	act = ""
	_resting = true
	_still_for = 0.0
	set_process(true)


## On to the end of what she does, for tests and for coming back to the floor.
func hips() -> Vector3:
	return _body.global_position


func _process(delta: float) -> void:
	_clock += delta
	_time += delta
	if not act.is_empty() and _time >= ACTS[act]:
		act = ""
		_still_for = 0.0
	if _bubbles != null:
		_bubbles.emitting = act == "bubbles" and _time > 0.8
	_pose(delta)
	if act.is_empty():
		_still_for += delta
		if not _resting and _still_for > 12.0: # Nobody works the panel any more.
			rest()
		elif _resting and _still_for > 4.0:
			set_process(false)


func _pose(delta: float) -> void:
	var at := STAGE + Vector3(0, sin(_clock * 0.9) * 0.05, 0)
	var turn := Basis.IDENTITY
	var bend := 0.1 # Of each joint of the tail, forward
	var sway := 0.16
	var pace := 3.0
	var arms: Array[Vector3] = [Vector3(0.1, 0, -0.55), Vector3(0.1, 0, 0.55)] # Euler angles, left and right
	var elbows: Array[float] = [-0.4, -0.4]
	var nod := Vector3(0, sin(_clock * 0.5) * 0.15, 0)
	var share := clampf(_time / float(ACTS.get(act, 1.0)), 0.0, 1.0)
	match act:
		"swim":
			var a := share * TAU + PI / 2.0
			at = STAGE + Vector3(cos(a) * 0.72, 0.05 + sin(share * TAU * 2.0) * 0.12, sin(a) * 0.5 - 0.3)
			var way := Vector3(-sin(a) * 0.72, cos(share * TAU * 2.0) * 0.2, cos(a) * 0.5).normalized()
			turn = _along(way, Vector3.UP)
			sway = 0.34
			pace = 8.0
			bend = -0.02
			arms = [Vector3(-0.1, 0, -0.12), Vector3(-0.1, 0, 0.12)]
			elbows = [0.0, 0.0]
			nod = Vector3(-0.7, 0, 0)
		"loop":
			var a := share * TAU
			at = STAGE + Vector3(sin(a) * 0.5, 0.1 - cos(a) * 0.42, 0)
			var way := Vector3(cos(a), sin(a), 0)
			turn = _along(way, Vector3.BACK)
			sway = 0.2
			pace = 9.0
			bend = 0.18
			arms = [Vector3(PI * 0.96, 0, 0.1), Vector3(PI * 0.96, 0, -0.1)]
			elbows = [0.0, 0.0]
			nod = Vector3(-0.3, 0, 0)
		"wave":
			at += Vector3(0, 0.05, 0.35)
			arms[1] = Vector3(0, 0, 2.5 + sin(_time * 8.0) * 0.12)
			elbows[1] = 0.0
			_elbows[1].rotation.z = sin(_time * 8.0) * 0.55
			nod = Vector3(0, 0.15, sin(_time * 4.0) * 0.12)
		"bubbles":
			at += Vector3(0, -0.05, 0.4)
			arms = [Vector3(-0.9, 0.5, -0.25), Vector3(-0.9, -0.5, 0.25)]
			elbows = [-1.9, -1.9]
			nod = Vector3(-0.35 * smoothstep(0.1, 0.4, share), 0, 0)
			bend = 0.22
		"kiss":
			at += Vector3(0, 0.0, 0.42)
			var give := smoothstep(0.38, 0.62, share)
			arms[1] = Vector3(lerpf(-1.1, -1.5, give), lerpf(-0.7, 0.2, give), 0.2)
			elbows[1] = lerpf(-2.1, -0.15, give)
			arms[0] = Vector3(0.2, 0, -0.9)
			turn = Basis(Vector3.RIGHT, sin(share * PI) * 0.28)
			nod = Vector3(0.15, 0, 0.12)
	if _resting:
		at = SEAT
		sway = 0.025
		pace = 0.8
		bend = 0.0
		arms = [Vector3(0.25, 0, -0.35), Vector3(-0.35, -0.3, 0.3)]
		elbows = [-0.1, -1.0]
		nod = Vector3(0.12, 0.25, 0.08)
	var soft := 1.0 - exp(-5.5 * delta)
	_body.position = _body.position.lerp(at, soft)
	_body.quaternion = _body.quaternion.slerp(turn.get_rotation_quaternion(), soft).normalized()
	for i: int in SEGMENTS:
		var want := bend + sin(_clock * pace - i * 0.7) * sway * (0.4 + i * 0.16)
		if _resting: # Sits with the tail over the edge of the clam
			want = [-1.35, 0.15, 0.55, 0.45, 0.2, -0.5][i] + sin(_clock * pace - i * 0.7) * sway
		_tail[i].rotation.x = lerpf(_tail[i].rotation.x, want, soft)
	for i: int in 2:
		_arms[i].quaternion = _arms[i].quaternion.slerp(Quaternion.from_euler(arms[i]), soft).normalized()
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, elbows[i], soft)
	if act != "wave":
		_elbows[1].rotation.z = lerpf(_elbows[1].rotation.z, 0.0, soft)
	_head.quaternion = _head.quaternion.slerp(Quaternion.from_euler(nod), soft).normalized()
	_spin += delta * (0.0 if _resting else 3.0 if not act.is_empty() else 0.8)
	_key.rotation.z = _spin
	for bone: int in _bones:
		_skeleton.set_bone_pose_position(bone, _bones[bone].position)
		_skeleton.set_bone_pose_rotation(bone, _bones[bone].quaternion)


## Head first along `way`, with her face toward `front`.
static func _along(way: Vector3, front: Vector3) -> Basis:
	var side := way.cross(front).normalized()
	return Basis(side, way, side.cross(way).normalized())
