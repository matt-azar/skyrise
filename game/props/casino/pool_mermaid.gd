class_name CasinoPoolMermaid
extends Prop
## Marina, the clockwork mermaid. She rests on a clam at the bottom of the pool until somebody
## works the panel in the Porthole bar. The origin is under her clam, and +Z faces the big window.

const SKIN := Color("e8b48c")
const HAIR := Color("d2512a")
const SCALE_COLOR := Color("1fa79a")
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
var _bubbles: GPUParticles3D
var _time := 0.0
var _clock := 0.0
var _resting := true
var _still_for := 0.0
var _spin := 0.0


func _ready() -> void:
	_make_clam()
	_body = pivot(SEAT)
	_make_tail()
	_waist = pivot(Vector3.ZERO, _body)
	_make_waist()
	_make_arms()
	_make_head()
	FloorManager.when_complete(func() -> void:
		var pool := CasinoPoolBasin.of(self)
		if pool != null:
			_bubbles = pool.bubbles(_head, 90, 1.6, 0.05)
			_bubbles.position = Vector3(0, 0.0, 0.14))
	_pose(100.0)
	set_process(false)


func _make_clam() -> void:
	var clam := CasinoPoolWet.new()
	clam.turned([Vector2(0.18, 0), Vector2(0.44, 0.06), Vector2(0.56, 0.2), Vector2(0.52, 0.22), Vector2(0.4, 0.14), Vector2(0, 0.1)] as Array[Vector2], Vector3.ZERO, Color("ff7a66"), 22)
	clam.ball(Vector3(0.72, 0.26, 0.6), Vector3(0, 0.2, 0.0), Color("f0d9c4"))
	for i: int in 9: # The open half, in ribs
		var a := deg_to_rad(-64.0 + 16.0 * i)
		var tip := Vector3(sin(a) * 0.62, 0.2 + cos(a) * 0.66, -0.52 + cos(a) * 0.08)
		clam.pipe([Vector3(sin(a) * 0.14, 0.16, -0.34), Vector3(sin(a) * 0.42, 0.2 + cos(a) * 0.36, -0.5), tip] as Array[Vector3], 0.062, Color("ff6f5e") if i % 2 == 0 else Color("ffc2a0"), 8)
		clam.ball(Vector3.ONE * 0.13, tip, Color("f3cdb8"), 0.0, 10)
	clam.ball(Vector3.ONE * 0.13, Vector3(0.38, 0.27, 0.22), Color("fff6e6"), 0.25)
	clam.done(self)


func _make_tail() -> void:
	var parent := _body
	var wide := 0.112
	for i: int in SEGMENTS:
		var joint := pivot(Vector3(0, -0.125 if i > 0 else 0.0, 0), parent)
		var next := lerpf(0.112, 0.03, (i + 1.0) / SEGMENTS)
		var scale_part := CasinoPoolWet.new()
		scale_part.turned([Vector2(next, -0.135), Vector2(lerpf(next, wide, 0.5) + 0.004, -0.065), Vector2(wide, 0.0), Vector2(wide * 0.7, 0.035), Vector2(0, 0.045)] as Array[Vector2], Vector3.ZERO, SCALE_COLOR.lerp(Color("14607e"), i / 6.0))
		scale_part.done(joint, true)
		if i % 2 == 1: # The brass joints show that she is a machine.
			var band := CasinoPoolWet.new()
			band.turned([Vector2(wide * 0.98, -0.012), Vector2(wide + 0.008, 0.0), Vector2(wide * 0.98, 0.012)] as Array[Vector2], Vector3.ZERO, GOLD)
			band.done(joint)
		_tail.append(joint)
		parent = joint
		wide = next
	var fluke := CasinoPoolWet.new()
	var shape := PackedVector2Array([Vector2(0, 0.02), Vector2(0.05, -0.05), Vector2(0.17, -0.12), Vector2(0.27, -0.27), Vector2(0.15, -0.25), Vector2(0.05, -0.19), Vector2(0, -0.14), Vector2(-0.05, -0.19), Vector2(-0.15, -0.25), Vector2(-0.27, -0.27), Vector2(-0.17, -0.12), Vector2(-0.05, -0.05)])
	fluke.cut(shape, 0.02, Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)), Color("2cc0a8"))
	for side: float in [-1.0, 1.0]:
		for k: int in 3:
			fluke.pipe([Vector3(0, -0.13, 0.012), Vector3(side * (0.07 + k * 0.05), -0.25 - k * 0.02, 0.012)] as Array[Vector3], 0.005, GOLD, 5)
	fluke.done(_tail[-1])


func _make_waist() -> void:
	var trunk := CasinoPoolWet.new()
	trunk.turned([Vector2(0.1, 0.0), Vector2(0.082, 0.07), Vector2(0.078, 0.12), Vector2(0.098, 0.2), Vector2(0.108, 0.27), Vector2(0.088, 0.33), Vector2(0.04, 0.36), Vector2(0.032, 0.42), Vector2(0, 0.42)] as Array[Vector2], Vector3.ZERO, SKIN)
	trunk.turned([Vector2(0.112, -0.02), Vector2(0.122, 0.005), Vector2(0.108, 0.035)] as Array[Vector2], Vector3.ZERO, GOLD)
	for side: float in [-1.0, 1.0]: # Shells
		trunk.ball(Vector3(0.118, 0.118, 0.075), Vector3(side * 0.052, 0.235, 0.078), Color("6a3fd0"), 0.0, 14)
		for k: int in 5: # The ribs run out from the bottom of each shell
			var lean := (k - 2) * 0.021
			trunk.pipe([Vector3(side * 0.052, 0.186, 0.104), Vector3(side * 0.052 + lean * 0.7, 0.235, 0.118 - absf(lean) * 0.25), Vector3(side * 0.052 + lean, 0.279, 0.104 - absf(lean) * 0.3)] as Array[Vector3], 0.0035, Color("c9b4ff"), 5)
	trunk.turned([Vector2(0.104, 0.205), Vector2(0.112, 0.21), Vector2(0.116, 0.25), Vector2(0.11, 0.255)] as Array[Vector2], Vector3.ZERO, Color("6a3fd0"))
	trunk.turned([Vector2(0.044, 0.352), Vector2(0.05, 0.36), Vector2(0.044, 0.368)] as Array[Vector2], Vector3.ZERO, Color("fff6e6"))
	trunk.done(_waist)
	_key = pivot(Vector3(0, 0.2, -0.1), _waist)
	var key := CasinoPoolWet.new()
	key.put(Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.012, 0.09), Vector2(0, 0.09)]), null, 8), GOLD, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	for side: float in [-1.0, 1.0]:
		var loop_of: Array[Vector3] = []
		for k: int in 13:
			loop_of.append(Vector3(side * (0.05 + cos(TAU * k / 12.0) * 0.04), sin(TAU * k / 12.0) * 0.032, -0.1))
		key.pipe(loop_of, 0.009, GOLD, 6)
	key.done(_key)


func _make_arms() -> void:
	for side: float in [-1.0, 1.0]:
		var shoulder := pivot(Vector3(side * 0.112, 0.305, 0), _waist)
		var upper := CasinoPoolWet.new()
		upper.ball(Vector3.ONE * 0.07, Vector3.ZERO, SKIN, 0.0, 10)
		upper.put(Shapes.lathe(PackedVector2Array([Vector2(0.022, -0.16), Vector2(0.03, -0.06), Vector2(0.032, 0)]), null, 10), SKIN)
		upper.ball(Vector3.ONE * 0.05, Vector3(0, -0.165, 0), GOLD, 0.0, 10)
		upper.done(shoulder)
		var elbow := pivot(Vector3(0, -0.165, 0), shoulder)
		var lower := CasinoPoolWet.new()
		lower.put(Shapes.lathe(PackedVector2Array([Vector2(0.015, -0.15), Vector2(0.024, -0.05), Vector2(0.022, 0)]), null, 10), SKIN)
		lower.ball(Vector3(0.042, 0.075, 0.022), Vector3(0, -0.185, 0), SKIN, 0.0, 10)
		lower.pipe([Vector3(side * -0.018, -0.17, 0.004), Vector3(side * -0.04, -0.2, 0.012)] as Array[Vector3], 0.008, SKIN, 5)
		lower.done(elbow)
		_arms.append(shoulder)
		_elbows.append(elbow)


func _make_head() -> void:
	_head = pivot(Vector3(0, 0.49, 0.005), _waist)
	var face := CasinoPoolWet.new()
	face.ball(Vector3(0.168, 0.2, 0.18), Vector3.ZERO, SKIN, 0.0, 18)
	face.ball(Vector3(0.022, 0.03, 0.03), Vector3(0, -0.005, 0.09), SKIN, 0.0, 8)
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3(0.046, 0.034, 0.02), Vector3(side * 0.036, 0.018, 0.077), Color("fbf6ec"), 0.05, 10)
		face.ball(Vector3(0.024, 0.028, 0.016), Vector3(side * 0.035, 0.018, 0.083), Color("1b6f86"), 0.0, 8)
		face.ball(Vector3(0.011, 0.014, 0.012), Vector3(side * 0.035, 0.019, 0.0885), Color("10141c"), 0.0, 6)
		face.pipe([Vector3(side * 0.014, 0.034, 0.083), Vector3(side * 0.036, 0.042, 0.081), Vector3(side * 0.064, 0.036, 0.066)] as Array[Vector3], 0.0045, Color("241812"), 5)
		face.pipe([Vector3(side * 0.016, 0.06, 0.078), Vector3(side * 0.04, 0.069, 0.071), Vector3(side * 0.06, 0.06, 0.06)] as Array[Vector3], 0.003, Color("8a3418"), 5)
		face.ball(Vector3(0.036, 0.024, 0.012), Vector3(side * 0.05, -0.024, 0.07), Color("e88a72"), 0.0, 8)
	face.pipe([Vector3(-0.026, -0.043, 0.079), Vector3(0, -0.053, 0.083), Vector3(0.026, -0.043, 0.079)] as Array[Vector3], 0.0065, Color("c22f2a"), 6)
	face.ball(Vector3(0.196, 0.17, 0.19), Vector3(0, 0.05, -0.022), HAIR, 0.0, 16)
	for i: int in 9: # Long waves behind, and one over the brow
		var x := (i - 4) * 0.024
		face.pipe([Vector3(x, 0.08, -0.06), Vector3(x * 1.4, -0.03, -0.1), Vector3(x * 1.2 + sin(i * 2.0) * 0.015, -0.13, -0.085), Vector3(x * 1.7, -0.23, -0.105 + cos(i * 1.7) * 0.015), Vector3(x * 1.5, -0.32 - 0.02 * (i % 3), -0.085)] as Array[Vector3], 0.02, HAIR.lerp(Color("f08a3c"), 0.35 * (i % 2)), 6)
	face.pipe([Vector3(-0.09, 0.04, 0.03), Vector3(-0.06, 0.1, 0.06), Vector3(0.02, 0.115, 0.066), Vector3(0.08, 0.07, 0.045), Vector3(0.098, 0.0, 0.02)] as Array[Vector3], 0.022, HAIR, 7)
	var star := PackedVector2Array()
	for i: int in 16:
		star.append(Vector2.UP.rotated(PI * i / 8.0) * ((0.05 if i % 4 == 0 else 0.03) if i % 2 == 0 else 0.009))
	face.cut(star, 0.008, Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.082, 0.085, 0.052)), Color("ffd36a"), 0.4)
	face.done(_head)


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


## Head first along `way`, with her face toward `front`.
static func _along(way: Vector3, front: Vector3) -> Basis:
	var side := way.cross(front).normalized()
	return Basis(side, way, side.cross(way).normalized())
