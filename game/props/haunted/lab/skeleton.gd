class_name HauntedLabBones
extends HauntedProp
## Bartholomew, a skeleton on a stand. Shake hands, or pose him. He doesn't
## always keep the pose once nobody is looking.

## Degrees: head turn, head tilt, then for the left and right arm: shoulder out,
## shoulder forward, elbow. Then left and right leg: hip forward, knee.
const POSES: Dictionary[String, Array] = {
	"At ease": [0, 0, 8, 0, 12, 8, 0, 12, 0, 0, 0, 0],
	"The thinker": [12, 14, 8, 0, 15, 14, 52, 118, 0, 0, 0, 0],
	"A wave": [-10, -4, 8, 0, 12, 118, 10, 52, 0, 0, 0, 0],
	"How should I know?": [0, -10, 34, 22, 96, 34, 22, 96, 0, 0, 0, 0],
	"The waltz": [-24, 0, 82, 26, 22, 38, 48, 82, 0, 0, 16, 26],
	"Hat off": [0, 12, 8, 0, 12, 96, 34, 128, 0, 0, 0, 0],
	"Off for a stroll": [0, 0, 8, -26, 22, 8, 30, 34, 26, 8, -18, 26],
}
const BONE := "haunted_bone"
const NECK := 1.5
const HIP := 0.92

var pose := 0

var _head: Node3D
var _jaw: Node3D
var _arms: Array[Node3D] = [] # Shoulder and elbow, left then right.
var _legs: Array[Node3D] = []
var _hat: Node3D
var _now: Array[float] = []
var _tween: Tween
var _sway := 0.0


func _ready() -> void:
	remember()
	_build()
	handle("Shake hands", Vector3(0.24, 0.3, 0.3), Vector3(-0.3, 0.86, 0.12), _shake)
	handle("Pose Bartholomew", Vector3(0.5, 0.75, 0.3), Vector3(0, 1.5, 0), func(_by: Player) -> void:
		take_pose(pose + 1)
		Captions.say(self, POSES.keys()[pose] + "."))
	HauntedHouse.behind_back(self, 45.0, Vector3(0, 1.3, 0), func() -> void:
		var house := HauntedHouse.of(self)
		if house.is_restless() and house.distance(global_position) < 14.0 and randf() < 0.5:
			take_pose(randi() % POSES.size(), true))
	_now.assign((POSES.values()[0] as Array).map(func(value: int) -> float: return float(value)))
	_apply(_now)


func take_pose(which: int, silent := false) -> void:
	pose = posmod(which, POSES.size())
	var goal: Array = POSES.values()[pose]
	if not silent:
		sound("haunted_lab_bones", Vector3(0, 1.2, 0), -10.0)
		_sway = 1.0
	if _tween != null:
		_tween.kill()
	if silent:
		_apply(goal)
		return
	var start := _now.duplicate()
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		var middle: Array = []
		for i: int in goal.size():
			middle.append(lerpf(start[i], float(goal[i]), t))
		_apply(middle), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply(angles: Array) -> void:
	for i: int in 12:
		_now[i] = float(angles[i])
	_head.rotation = Vector3(deg_to_rad(_now[1]), deg_to_rad(_now[0]), 0)
	for side: int in 2: # The first arm is on his left, which is +X.
		var out := 1.0 if side == 0 else -1.0
		_arms[side * 2].rotation = Vector3(-deg_to_rad(_now[3 + side * 3]), 0, out * deg_to_rad(_now[2 + side * 3]))
		_arms[side * 2 + 1].rotation = Vector3(-deg_to_rad(_now[4 + side * 3]), 0, 0)
		_legs[side * 2].rotation.x = -deg_to_rad(_now[8 + side * 2])
		_legs[side * 2 + 1].rotation.x = deg_to_rad(_now[9 + side * 2])
	_hat.visible = pose == 5


func _shake(_by: Player) -> void:
	sound("haunted_lab_bones", Vector3(-0.3, 1.0, 0.2), -8.0, 1.1)
	if _tween != null:
		_tween.kill()
	var start := _now.duplicate()
	var out := start.duplicate()
	out[5] = 10.0
	out[6] = 42.0
	out[7] = 44.0
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void: _apply(_between(start, out, t)), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(t: float) -> void:
		var shaken := out.duplicate()
		shaken[7] += 14.0 * sin(t * TAU)
		_apply(shaken), 0.0, 3.0, 1.1)
	_tween.tween_method(func(t: float) -> void: _apply(_between(out, start, t)), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	_jaw.rotation.x = 0.25
	create_tween().tween_property(_jaw, ^"rotation:x", 0.04, 0.8).set_trans(Tween.TRANS_BOUNCE)
	Captions.say(self, ["A firm grip. Cold, but firm.", "He holds on a moment longer than is usual.", "A tag on his wrist: BARTHOLOMEW. DO NOT LEND."][randi() % 3])


static func _between(a: Array, b: Array, t: float) -> Array:
	var result: Array = []
	for i: int in a.size():
		result.append(lerpf(a[i], b[i], t))
	return result


func _process(delta: float) -> void:
	if _sway <= 0.0:
		return
	_sway = maxf(_sway - delta * 0.5, 0.0)
	rotation.z = 0.012 * _sway * sin(Time.get_ticks_msec() / 90.0)


# --- Bones


func _bone(long: float, thick: float, parent: Node3D) -> void:
	var half := thick * 0.5
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(half * 1.7, -0.006), Vector2(half * 2.0, -0.02), Vector2(half * 1.1, -0.045), Vector2(half, -long * 0.5), Vector2(half * 1.1, -long + 0.045), Vector2(half * 2.0, -long + 0.018), Vector2(half * 1.6, -long), Vector2(0, -long)]), Blocks.material(BONE), 8), Vector3.ZERO, parent)


func _build() -> void:
	for i: int in 17: # The spine.
		var y := HIP + 0.05 + i * 0.034
		var bead := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.019, 0.002), Vector2(0.016, 0.013), Vector2(0.019, 0.024), Vector2(0, 0.026)]), Blocks.material(BONE), 8), Vector3(0, y, -0.03 + 0.018 * sin(i * 0.32)))
		bead.visibility_range_end = 0.0
	for i: int in 8: # Ribs, tied to the breastbone.
		var y := 1.4 - i * 0.04
		var wide := 0.075 + 0.06 * sin((i + 1.6) / 8.0 * PI * 0.72)
		for side: float in [-1.0, 1.0]:
			var path: Array[Vector3] = []
			for step: int in 8:
				var angle := PI * step / 7.0 * (1.0 if i < 6 else 0.72)
				path.append(Vector3(side * wide * sin(angle), y - 0.055 * step / 7.0, -0.04 - cos(angle) * 0.075 + 0.05))
			part(HauntedShapes.tube(PackedVector3Array(path), 0.0065, Blocks.material(BONE), 5), Vector3.ZERO).visibility_range_end = 0.0
	rounded(Vector3(0.03, 0.17, 0.012), 0.005, Vector3(0, 1.26, 0.088), BONE)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.012, 1.395, 0.07), Vector3(side * 0.09, 1.42, 0.05), Vector3(side * 0.165, 1.41, -0.01)] as Array[Vector3], 0.008, BONE)
		var blade := part(HauntedShapes.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.15), Vector2(-0.02, 0.15)]), 0.008, Blocks.material(BONE)), Vector3(side * 0.09, 1.25, -0.085))
		blade.rotation.y = side * 0.25
		blade.scale.x = side
		# Half of the hips.
		var hip := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.06, 0.04), Vector2(0.092, 0.1), Vector2(0.086, 0.104), Vector2(0.052, 0.045), Vector2(0.028, 0.004)]), Blocks.material(BONE), 12), Vector3(side * 0.05, HIP - 0.035, -0.015))
		hip.rotation.z = -side * 0.3
	_head = pivot(Vector3(0, NECK, 0))
	part(HauntedShapes.sphere(Vector3(0.145, 0.165, 0.185), Blocks.material(BONE)), Vector3(0, 0.12, -0.012), _head)
	rounded(Vector3(0.1, 0.075, 0.07), 0.02, Vector3(0, 0.058, 0.045), BONE, _head)
	for side: float in [-1.0, 1.0]:
		var socket := part(HauntedShapes.sphere(Vector3(0.045, 0.042, 0.02), Blocks.material("#0c0a08 r1")), Vector3(side * 0.031, 0.1, 0.076), _head)
		socket.visibility_range_end = 0.0
		tube([Vector3(side * 0.05, 0.075, 0.07), Vector3(side * 0.068, 0.078, 0.035), Vector3(side * 0.07, 0.085, -0.01)] as Array[Vector3], 0.007, BONE, _head)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.011, 0), Vector2(0.011, 0), Vector2(0, 0.026)]), 0.006, Blocks.material("#0c0a08 r1")), Vector3(0, 0.062, 0.079), _head)
	for i: int in 9:
		box(Vector3(0.0085, 0.013, 0.006), Vector3((i - 4) * 0.0095, 0.021, 0.079 - 0.0012 * (i - 4) * (i - 4)), "#e8dcc0 r0.3", _head)
	_jaw = pivot(Vector3(0, 0.055, 0.0), _head)
	_jaw.rotation.x = 0.04
	tube([Vector3(-0.055, 0.0, 0), Vector3(-0.048, -0.05, 0.02), Vector3(-0.026, -0.062, 0.066), Vector3(0.026, -0.062, 0.066), Vector3(0.048, -0.05, 0.02), Vector3(0.055, 0.0, 0)] as Array[Vector3], 0.011, BONE, _jaw)
	for i: int in 8:
		box(Vector3(0.0085, 0.013, 0.006), Vector3((i - 3.5) * 0.0095, -0.046, 0.075 - 0.0012 * (i - 3.5) * (i - 3.5)), "#e8dcc0 r0.3", _jaw)
	for side: float in [1.0, -1.0]:
		var shoulder := pivot(Vector3(side * 0.175, 1.4, -0.01))
		_bone(0.29, 0.02, shoulder)
		var elbow := pivot(Vector3(0, -0.295, 0), shoulder)
		var fore := pivot(Vector3(0.011, 0, 0), elbow)
		_bone(0.235, 0.012, fore)
		var other := pivot(Vector3(-0.011, 0, 0), elbow)
		_bone(0.235, 0.012, other)
		_hand(elbow, side)
		_arms.append(shoulder)
		_arms.append(elbow)
	for side: float in [1.0, -1.0]:
		var hip := pivot(Vector3(side * 0.088, HIP - 0.01, 0))
		_bone(0.42, 0.026, hip)
		var knee := pivot(Vector3(0, -0.425, 0), hip)
		var shin := pivot(Vector3(0, -0.005, 0), knee)
		_bone(0.38, 0.022, shin)
		var calf := pivot(Vector3(side * 0.022, -0.02, -0.01), knee)
		_bone(0.35, 0.009, calf)
		rounded(Vector3(0.055, 0.03, 0.08), 0.012, Vector3(0, -0.4, 0.0), BONE, knee)
		for toe: int in 5:
			tube([Vector3((toe - 2) * 0.012, -0.4, 0.03), Vector3((toe - 2) * 0.016, -0.405, 0.1), Vector3((toe - 2) * 0.017, -0.418, 0.15 - 0.012 * absf(toe - 1.5))] as Array[Vector3], 0.006, BONE, knee)
		_legs.append(hip)
		_legs.append(knee)
	_hat = pivot(Vector3(0, -0.3, 0.0), _arms[3])
	lathe([Vector2(0, 0.17), Vector2(0.092, 0.165), Vector2(0.088, 0.02), Vector2(0.15, 0.0), Vector2(0.152, 0.006), Vector2(0.1, 0.012), Vector2(0.1, 0.172), Vector2(0, 0.178)], Vector3.ZERO, "#14100e r0.7", _hat)
	lathe([Vector2(0.092, 0.024), Vector2(0.103, 0.024), Vector2(0.104, 0.05), Vector2(0.092, 0.05)], Vector3.ZERO, "haunted_velvet_plum", _hat)


func _hand(elbow: Node3D, side: float) -> void:
	rounded(Vector3(0.045, 0.028, 0.02), 0.008, Vector3(0, -0.25, 0), BONE, elbow)
	for finger: int in 5:
		var out := (finger - 2) * 0.013
		var long := [0.05, 0.085, 0.092, 0.088, 0.075][finger if side > 0.0 else 4 - finger] as float
		tube([Vector3(out * 0.7, -0.262, 0), Vector3(out * 1.15, -0.31, 0.006), Vector3(out * 1.2, -0.31 - long * 0.55, 0.012), Vector3(out * 1.1, -0.31 - long, 0.004)] as Array[Vector3], 0.0048, BONE, elbow)


func capture() -> Variant:
	return pose


func restore(state: Variant) -> void:
	take_pose(int(state), true)
