extends HospitalConsultingProp
## Lionel, who hangs from a hook in his skull and is better company than he looks. Shake
## his hand, or move his arms, his knee and his head. He stays as he is left.

const BONE := "#e4d8b8 r0.5"
const DARK := "#2a2018 r0.95"
const NECK := 1.5
const HIP := 0.92
## Degrees: shoulder out to the side, shoulder forward, elbow.
const ARMS: Array[Vector3] = [Vector3(7, 0, 10), Vector3(122, 8, 42), Vector3(12, 58, 118), Vector3(46, -14, 96), Vector3(84, 4, 4), Vector3(16, 92, 6)]
const ARM_WORDS: Array[String] = ["At ease.", "Good evening.", "He'll think about it.", "Well?", "That way to the laboratory.", "After you."]
const HEADS: Array[Vector2] = [Vector2(0, 0), Vector2(38, 0), Vector2(14, 16), Vector2(-34, -6)] ## Turned, and nodding.
const KNEES: Array[Vector2] = [Vector2(0, 0), Vector2(38, 64), Vector2(12, 40)]

var _arms := [0, 0] ## Left and right.
var _head_at := 0
var _knee_at := 0
var _joints: Array[Node3D] = [] ## Left shoulder and elbow, then right.
var _head: Node3D
var _jaw: Node3D
var _hip: Node3D
var _knee: Node3D
var _shaking := false


func _ready() -> void:
	remember()
	_build()
	handle("Shake his hand", Vector3(0.2, 0.34, 0.24), Vector3(-0.23, 0.84, 0.1), func(_player: Player) -> void: shake())
	handle("Move his right arm", Vector3(0.2, 0.36, 0.2), Vector3(-0.23, 1.26, 0.08), func(_player: Player) -> void: move_arm(1))
	handle("Move his left arm", Vector3(0.2, 0.8, 0.2), Vector3(0.23, 1.06, 0.08), func(_player: Player) -> void: move_arm(0))
	handle("Turn his head", Vector3(0.24, 0.3, 0.26), Vector3(0, 1.62, 0.03), func(_player: Player) -> void:
		_head_at = (_head_at + 1) % HEADS.size()
		_rattle()
		_pose(0.45))
	handle("Bend his knee", Vector3(0.2, 0.7, 0.2), Vector3(0.09, 0.46, 0.1), func(_player: Player) -> void:
		_knee_at = (_knee_at + 1) % KNEES.size()
		_rattle()
		_pose(0.45))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_hollow", "Nothing at all. Then, very quietly, nothing again.")
	_pose(0.0)


func move_arm(side: int) -> void:
	_arms[side] = (int(_arms[side]) + 1) % ARMS.size()
	_rattle()
	_pose(0.5)
	Captions.say(self, ARM_WORDS[_arms[side]])


func shake() -> void:
	if _shaking:
		return
	_shaking = true
	_rattle()
	var out := Vector3(9, 44, 38)
	var tween := create_tween()
	_bend(tween, 1, out, 0.3)
	for i: int in 3:
		_bend(tween, 1, out + Vector3(0, 0, 14), 0.13)
		_bend(tween, 1, out - Vector3(0, 0, 8), 0.13)
	_bend(tween, 1, ARMS[_arms[1]], 0.45)
	var chatter := create_tween()
	chatter.tween_property(_jaw, ^"rotation:x", 0.24, 0.2)
	chatter.tween_property(_jaw, ^"rotation:x", 0.04, 0.6).set_trans(Tween.TRANS_BOUNCE)
	Captions.say(self, ["A cool, dry, confident handshake.", "His tag says LIONEL. PLEASE DO NOT TIP.", "He has excellent bones."].pick_random())
	await tween.finished
	_shaking = false


func _rattle() -> void:
	sound("hospital_consulting_bones", Vector3(0, 1.2, 0), -9.0, randf_range(0.92, 1.1))


## Turns one shoulder and its elbow.
func _bend(tween: Tween, side: int, to: Vector3, seconds: float) -> void:
	var out := 1.0 if side == 0 else -1.0
	tween.tween_property(_joints[side * 2], ^"rotation", Vector3(-deg_to_rad(to.y), 0, out * deg_to_rad(to.x)), seconds).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_joints[side * 2 + 1], ^"rotation:x", -deg_to_rad(to.z), seconds).set_trans(Tween.TRANS_SINE)


func _pose(seconds: float) -> void:
	for side: int in 2:
		var tween := create_tween()
		_bend(tween, side, ARMS[_arms[side]], seconds)
	var rest := create_tween().set_parallel()
	rest.tween_property(_head, ^"rotation", Vector3(deg_to_rad(HEADS[_head_at].y), deg_to_rad(HEADS[_head_at].x), 0), seconds)
	rest.tween_property(_hip, ^"rotation:x", -deg_to_rad(KNEES[_knee_at].x), seconds)
	rest.tween_property(_knee, ^"rotation:x", deg_to_rad(KNEES[_knee_at].y), seconds)


# Bones. Each part that moves is one mesh.

func _bone(made: BowlingAssembly, long: float, thick: float, at := Vector3.ZERO) -> void:
	var half := thick / 2.0
	made.lathe([Vector2(0, -long), Vector2(half * 1.6, -long), Vector2(half * 2.0, -long + 0.018), Vector2(half * 1.1, -long + 0.05), Vector2(half, -long * 0.5), Vector2(half * 1.1, -0.05), Vector2(half * 2.0, -0.02), Vector2(half * 1.7, -0.006), Vector2(0, 0)], at, BONE, Vector3.ZERO, 10)


func _add(made: BowlingAssembly, parent: Node3D) -> void:
	part(made.build(), Vector3.ZERO, parent).visibility_range_end = 0.0


func _build() -> void:
	var trunk := BowlingAssembly.new()
	for i: int in 17:
		var y := HIP + 0.05 + i * 0.034
		var z := -0.03 + 0.018 * sin(i * 0.32)
		trunk.cylinder(0.018, 0.022, Vector3(0, y + 0.012, z), BONE, Vector3.ZERO, 10)
		trunk.box(Vector3(0.046, 0.007, 0.01), Vector3(0, y + 0.013, z - 0.012), BONE)
		trunk.box(Vector3(0.007, 0.012, 0.03), Vector3(0, y + 0.008, z - 0.026), BONE, Vector3(24, 0, 0))
		trunk.cylinder(0.0155, 0.012, Vector3(0, y - 0.004, z), "#b9ab88 r0.8", Vector3.ZERO, 10)
	for i: int in 10:
		var y := 1.41 - i * 0.033
		var wide := 0.07 + 0.066 * sin(minf((i + 1.4) / 10.0 * PI * 0.72, PI / 2.0))
		var reach := 1.0 if i < 7 else (0.8 if i < 8 else 0.55)
		for side: float in [-1.0, 1.0]:
			var path: Array[Vector3] = []
			for step: int in 11:
				var angle := PI * step / 10.0 * reach
				path.append(Vector3(side * (wide * sin(angle) + 0.012), y - 0.06 * sin(angle * 0.5), 0.012 - cos(angle) * 0.082))
			trunk.tube(path, 0.0058, BONE, 6)
	trunk.rounded(Vector3(0.036, 0.05, 0.012), 0.005, Vector3(0, 1.345, 0.09), BONE)
	trunk.rounded(Vector3(0.026, 0.13, 0.01), 0.004, Vector3(0, 1.26, 0.094), BONE)
	for side: float in [-1.0, 1.0]:
		trunk.tube([Vector3(side * 0.014, 1.365, 0.088), Vector3(side * 0.07, 1.4, 0.072), Vector3(side * 0.12, 1.405, 0.03), Vector3(side * 0.17, 1.415, -0.012)], 0.0068, BONE, 8)
		trunk.prism(PackedVector2Array([Vector2(side * 0.01, 0.0), Vector2(side * 0.082, 0.13), Vector2(side * 0.075, 0.15), Vector2(side * -0.02, 0.145)]), 0.007, Vector3(side * 0.075, 1.25, -0.092), BONE, Vector3(0, side * 16, 0))
		trunk.ball(Vector3(0.04, 0.03, 0.04), Vector3(side * 0.172, 1.408, -0.02), BONE, Vector3.ZERO, 10)
		# Half of the hips: a flared wing, a ring below it and a socket
		trunk.add(Shapes.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.06, 0.03), Vector2(0.094, 0.1), Vector2(0.088, 0.106), Vector2(0.052, 0.045), Vector2(0.026, 0.006)]), null, 16, Vector2(1.0, 0.72)), Vector3(side * 0.046, HIP - 0.02, -0.012), BONE, Vector3(0, 0, -side * 20))
		var ring: Array[Vector3] = []
		for i: int in 11:
			ring.append(Vector3(side * 0.042 + cos(TAU * i / 10.0) * 0.024, HIP - 0.045 + sin(TAU * i / 10.0) * 0.03, 0.012))
		trunk.tube(ring, 0.0085, BONE, 7)
		trunk.ball(Vector3(0.05, 0.05, 0.05), Vector3(side * 0.088, HIP - 0.005, 0), BONE, Vector3.ZERO, 12)
	trunk.prism(PackedVector2Array([Vector2(-0.034, 0.08), Vector2(0.034, 0.08), Vector2(0.008, 0), Vector2(-0.008, 0)]), 0.014, Vector3(0, HIP - 0.02, -0.052), BONE, Vector3(12, 0, 0))
	# A tag on a string
	trunk.tube([Vector3(-0.03, 1.12, 0.09), Vector3(-0.03, 1.06, 0.1)], 0.0012, "#8a1a10 r0.8", 4)
	trunk.box(Vector3(0.075, 0.036, 0.002), Vector3(-0.03, 1.042, 0.1), PAPER)
	trunk.text("LIONEL", 0.016, Vector3(-0.03, 1.042, 0.1015), INK, "typed")
	_add(trunk, self)

	_head = pivot(Vector3(0, NECK, 0))
	var skull := BowlingAssembly.new()
	skull.ball(Vector3(0.142, 0.15, 0.182), Vector3(0, 0.132, -0.014), BONE, Vector3(-8, 0, 0), 22)
	skull.ball(Vector3(0.124, 0.08, 0.05), Vector3(0, 0.125, 0.052), BONE, Vector3.ZERO, 16) # Brow
	skull.rounded(Vector3(0.072, 0.07, 0.06), 0.02, Vector3(0, 0.062, 0.05), BONE)
	for side: float in [-1.0, 1.0]:
		skull.ball(Vector3(0.04, 0.036, 0.03), Vector3(side * 0.03, 0.105, 0.073), DARK, Vector3(0, side * 14, side * -10), 14)
		skull.tube([Vector3(side * 0.018, 0.127, 0.081), Vector3(side * 0.045, 0.13, 0.071), Vector3(side * 0.057, 0.11, 0.055), Vector3(side * 0.05, 0.085, 0.068), Vector3(side * 0.024, 0.08, 0.083)], 0.0055, BONE, 7)
		skull.tube([Vector3(side * 0.052, 0.083, 0.062), Vector3(side * 0.069, 0.082, 0.036), Vector3(side * 0.07, 0.09, -0.005)], 0.006, BONE, 7)
	skull.prism(PackedVector2Array([Vector2(-0.0115, 0), Vector2(0, 0.004), Vector2(0.0115, 0), Vector2(0.004, 0.03), Vector2(-0.004, 0.03)]), 0.012, Vector3(0, 0.063, 0.078), DARK)
	for i: int in 10:
		var x := (i - 4.5) * 0.0068
		skull.rounded(Vector3(0.0062, 0.013, 0.007), 0.0018, Vector3(x, 0.024, 0.08 - 9.0 * x * x), "#efe8d2 r0.3")
	skull.tube([Vector3(0, 0.205, -0.014), Vector3(0, 0.225, -0.012), Vector3(0.012, 0.24, -0.005), Vector3(0, 0.252, -0.003), Vector3(-0.01, 0.24, -0.006)], 0.0028, STEEL, 6)
	_add(skull, _head)
	_jaw = pivot(Vector3(0, 0.055, 0.0), _head)
	_jaw.rotation.x = 0.04
	var jaw := BowlingAssembly.new()
	jaw.tube([Vector3(-0.054, 0.012, 0.002), Vector3(-0.05, -0.035, 0.014), Vector3(-0.034, -0.058, 0.05), Vector3(-0.012, -0.064, 0.074), Vector3(0.012, -0.064, 0.074), Vector3(0.034, -0.058, 0.05), Vector3(0.05, -0.035, 0.014), Vector3(0.054, 0.012, 0.002)], 0.0095, BONE, 8)
	for i: int in 8:
		var x := (i - 3.5) * 0.0068
		jaw.rounded(Vector3(0.0062, 0.013, 0.007), 0.0018, Vector3(x, -0.047, 0.077 - 9.0 * x * x), "#efe8d2 r0.3")
	_add(jaw, _jaw)

	for side: float in [1.0, -1.0]:
		var shoulder := pivot(Vector3(side * 0.182, 1.4, -0.012))
		var upper := BowlingAssembly.new()
		upper.ball(Vector3(0.042, 0.042, 0.042), Vector3(-side * 0.004, -0.006, 0), BONE, Vector3.ZERO, 12)
		_bone(upper, 0.29, 0.02)
		_add(upper, shoulder)
		var elbow := pivot(Vector3(0, -0.295, 0), shoulder)
		var fore := BowlingAssembly.new()
		_bone(fore, 0.235, 0.012, Vector3(0.011, 0, 0))
		_bone(fore, 0.235, 0.011, Vector3(-0.011, 0, 0))
		_hand(fore, side)
		_add(fore, elbow)
		_joints.append(shoulder)
		_joints.append(elbow)
	for side: float in [1.0, -1.0]:
		var hip := pivot(Vector3(side * 0.092, HIP - 0.012, 0))
		var thigh := BowlingAssembly.new()
		_bone(thigh, 0.42, 0.026)
		_add(thigh, hip)
		var knee := pivot(Vector3(0, -0.425, 0), hip)
		var shin := BowlingAssembly.new()
		shin.ball(Vector3(0.04, 0.045, 0.02), Vector3(0, 0.002, 0.026), BONE, Vector3.ZERO, 12)
		_bone(shin, 0.38, 0.022, Vector3(0, -0.005, 0))
		_bone(shin, 0.35, 0.009, Vector3(side * 0.024, -0.02, -0.01))
		shin.rounded(Vector3(0.05, 0.032, 0.1), 0.014, Vector3(0, -0.4, 0.0), BONE)
		for toe: int in 5:
			var x := (toe - 2) * 0.0125
			shin.tube([Vector3(x, -0.4, 0.035), Vector3(x * 1.25, -0.403, 0.09), Vector3(x * 1.35, -0.417, 0.15 - 0.012 * absf(toe - 1.5))], 0.0056, BONE, 6)
		_add(shin, knee)
		if side > 0.0:
			_hip = hip
			_knee = knee


func _hand(made: BowlingAssembly, side: float) -> void:
	for i: int in 4:
		made.ball(Vector3(0.017, 0.016, 0.016), Vector3((i - 1.5) * 0.0125, -0.246, 0), BONE, Vector3.ZERO, 8)
	for finger: int in 5:
		var out := (finger - 2) * 0.0125
		var long := [0.045, 0.082, 0.09, 0.085, 0.066][finger if side > 0.0 else 4 - finger] as float
		var from := Vector3(out * 0.8, -0.255, 0)
		var knuckle := Vector3(out * 1.25, -0.312, 0.005)
		var middle := knuckle + Vector3(out * 0.05, -long * 0.52, 0.008)
		var tip := knuckle + Vector3(out * -0.05, -long, 0.003)
		made.tube([from, knuckle], 0.0046, BONE, 6)
		made.tube([knuckle + Vector3(0, -0.004, 0), middle], 0.0042, BONE, 6)
		made.tube([middle + Vector3(0, -0.004, 0), tip], 0.0037, BONE, 6)


func capture() -> Variant:
	return {"left": _arms[0], "right": _arms[1], "head": _head_at, "knee": _knee_at}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	_arms = [int(saved.get("left", 0)) % ARMS.size(), int(saved.get("right", 0)) % ARMS.size()]
	_head_at = int(saved.get("head", 0)) % HEADS.size()
	_knee_at = int(saved.get("knee", 0)) % KNEES.size()
	_pose(0.0)
