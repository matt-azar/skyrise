class_name TrickMonster
extends TrickPuppet
## The house monster, called Mr. Buttons on his box: part ape, part lizard,
## sewn down the front, with a coat button where he lost an eye.

const COAT := "#4b6345"
const BELLY := "#d3c18c"
const RUST := "#b0563a"
const BONE := "#efe6cc"
const DARK := "#191410"
const GUMS := "#6d2024"
const HIP := 0.165
const HEADS: Array[String] = ["the button-eyed head", "the long-nosed head", "the unfinished head"]

var body: Node3D
var neck: Node3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var legs: Array[Node3D] = []

var _coat: String
var _heads: Array[Node3D] = []


func _init(coat := COAT) -> void:
	_coat = coat
	title = "Monster"
	wide = 0.42
	start = PackedFloat32Array([-0.12, 0.1, 0.35, 0.2, 0.2, 0.0, 0.0, 0.0])
	moves = [
		{"name": "Arms", "from": 0.0, "to": 1.0, "by": 0.2}, {"name": "Jaw", "from": 0.0, "to": 1.0, "by": 0.25},
		{"name": "Step", "by": 0.125, "ahead": 0.022}, {"name": "Head", "from": -1.0, "to": 1.0, "by": 0.25},
	]
	_shadow(Vector2(0.42, 0.36))
	_build_body()
	for side: float in [-1.0, 1.0]:
		_build_leg(side)
		_build_arm(side)
	neck = _joint(Vector3(0, 0.315, 0.035), body)
	for kind: int in HEADS.size():
		var head := make_head(kind, _coat)
		neck.add_child(head)
		_heads.append(head)
	pose(start)


func pose(values: PackedFloat32Array) -> void:
	position = Vector3(values[X], 0, values[Z])
	rotation.y = values[TURN]
	var raised := values[POSE]
	var stride := sin(values[POSE + 2] * TAU)
	var lift := cos(values[POSE + 2] * TAU)
	body.position = Vector3(0, HIP + absf(lift) * 0.008, 0)
	body.rotation = Vector3(lerpf(0.13, -0.08, raised), stride * 0.1, lift * 0.07)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		legs[i].rotation.x = stride * side * 0.52
		legs[i].position.y = HIP + maxf(lift * side, 0.0) * 0.03
		arms[i].rotation = Vector3(lerpf(-0.12, -0.3, raised) - stride * side * 0.42 * (1.0 - raised), 0, side * lerpf(0.24, 2.45, raised))
		elbows[i].rotation = Vector3(lerpf(-0.45, -0.35, raised), 0, side * lerpf(-0.12, 0.45, raised))
	neck.rotation = Vector3(lerpf(0.02, -0.16, raised), values[POSE + 3] * 1.0, -lift * 0.05)
	wear(int(values[HEAD]))
	_heads[int(values[HEAD]) % HEADS.size()].get_node(^"Jaw").rotation.x = values[POSE + 1] * 0.62


func wear(kind: int) -> void:
	for i: int in _heads.size():
		_heads[i].visible = i == kind


func _build_body() -> void:
	body = _joint(Vector3(0, HIP, 0), self)
	var model := TrickModel.new()
	model.ball(Vector3(0.27, 0.3, 0.24), Vector3(0, 0.1, 0), _coat)
	model.ball(Vector3(0.25, 0.22, 0.2), Vector3(0, 0.245, 0.005), _coat)
	model.ball(Vector3(0.2, 0.28, 0.13), Vector3(0, 0.12, 0.068), BELLY)
	for i: int in 7: # Stitches, not quite straight.
		var up := 0.02 + i * 0.033
		var out := 0.068 + 0.065 * sqrt(maxf(1.0 - pow((up - 0.12) / 0.14, 2.0), 0.0))
		model.box(Vector3(0.026, 0.004, 0.005), Vector3(0.002 * sin(i * 2.0), up, out), DARK, Vector3(0, 0, 0.35 if i % 2 == 0 else -0.35))
	for i: int in 6: # Buttons down the back.
		var up := 0.055 + i * 0.049
		var size := 0.05 - absf(i - 2.4) * 0.006
		model.rod(size, 0.016, Vector3(0, up, -_spine(up) - 0.003), RUST, Vector3(-atan2(_spine(up - 0.01) - _spine(up + 0.01), 0.02) - PI / 2.0, 0, 0))
	var from := Vector3(0, 0.0, -0.09)
	for i: int in 9: # A tail that drags and curls up at its end.
		var along := i / 8.0
		var at := Vector3(sin(along * 2.6) * 0.09, -HIP + 0.05 + 0.075 * pow(1.0 - along, 2.0) + maxf(along - 0.6, 0.0) * 0.18, -0.1 - along * 0.2)
		var size := lerpf(0.115, 0.035, along)
		model.ball(Vector3(size, size, size * 1.25), at, _coat)
		if i > 0 and i % 2 == 0:
			model.rod(size * 0.55, 0.01, at + Vector3(0, size * 0.48, 0), RUST)
		from = at
	model.put(body)


## How far out his back is at a height over the hips.
func _spine(up: float) -> float:
	var low := 0.12 * sqrt(maxf(1.0 - pow((up - 0.1) / 0.15, 2.0), 0.0))
	var high := 0.1 * sqrt(maxf(1.0 - pow((up - 0.245) / 0.11, 2.0), 0.0)) - 0.005
	return maxf(low, high)


func _build_leg(side: float) -> void:
	var hip := _joint(Vector3(side * 0.078, HIP, 0), self)
	var model := TrickModel.new()
	model.ball(Vector3(0.12, 0.16, 0.135), Vector3(0, -0.03, 0), _coat)
	model.ball(Vector3(0.095, 0.1, 0.1), Vector3(0, -0.105, 0.005), _coat)
	model.ball(Vector3(0.115, 0.062, 0.165), Vector3(side * 0.006, -HIP + 0.031, 0.03), _coat)
	for toe: int in 3:
		model.ball(Vector3(0.03, 0.026, 0.04), Vector3(side * 0.006 + (toe - 1) * 0.034, -HIP + 0.02, 0.105 - absf(toe - 1.0) * 0.012), BONE)
	model.put(hip)
	legs.append(hip)


func _build_arm(side: float) -> void:
	var shoulder := _joint(Vector3(side * 0.118, 0.265, 0.01), body)
	var upper := TrickModel.new()
	upper.ball(Vector3(0.095, 0.095, 0.095), Vector3.ZERO, _coat)
	upper.ball(Vector3(0.078, 0.17, 0.08), Vector3(0, -0.07, 0), _coat)
	upper.put(shoulder)
	var elbow := _joint(Vector3(0, -0.14, 0), shoulder)
	var lower := TrickModel.new()
	lower.ball(Vector3(0.088, 0.17, 0.09), Vector3(0, -0.06, 0), _coat)
	lower.ball(Vector3(0.098, 0.085, 0.085), Vector3(0, -0.145, 0.006), BELLY)
	for finger: int in 3:
		var spread := (finger - 1) * 0.032
		lower.ball(Vector3(0.028, 0.06, 0.03), Vector3(spread, -0.185, 0.014), _coat, Vector3(0, 0, spread * 6.0))
		lower.ball(Vector3(0.018, 0.026, 0.02), Vector3(spread * 1.25, -0.213, 0.018), BONE)
	lower.ball(Vector3(0.028, 0.05, 0.03), Vector3(-side * 0.052, -0.15, 0.02), _coat, Vector3(0, 0, -side * 0.8))
	lower.put(elbow)
	arms.append(shoulder)
	elbows.append(elbow)


## One of the three heads, with its "Jaw". Its origin is the neck.
static func make_head(kind: int, coat := COAT) -> Node3D:
	var root := Node3D.new()
	root.name = "Head%d" % kind
	var top := TrickModel.new()
	var jaw := TrickModel.new()
	match kind:
		0:
			top.ball(Vector3(0.22, 0.17, 0.19), Vector3(0, 0.075, 0.0), coat)
			top.ball(Vector3(0.185, 0.085, 0.15), Vector3(0, 0.052, 0.075), coat)
			top.ball(Vector3(0.2, 0.055, 0.08), Vector3(0, 0.122, 0.052), coat) # A worried brow.
			for side: float in [-1.0, 1.0]:
				top.ball(Vector3(0.018, 0.012, 0.012), Vector3(side * 0.022, 0.078, 0.143), DARK)
				top.cone(0.042, 0.062, Vector3(side * 0.072, 0.14, -0.015), BONE, Vector3(-0.25, 0, -side * 0.45))
				top.ball(Vector3(0.03, 0.075, 0.06), Vector3(side * 0.112, 0.07, -0.015), RUST, Vector3(0, side * 0.5, side * -0.4))
				for i: int in 3:
					top.cone(0.016, -0.02, Vector3(side * (0.02 + i * 0.022), 0.026, 0.138 - i * i * 0.007), BONE)
			_eye(top, Vector3(-0.047, 0.107, 0.088), 0.06, coat)
			# The other is off somebody's coat.
			top.rod(0.064, 0.012, Vector3(0.047, 0.107, 0.107), "#2b1c14", Vector3(PI / 2.0, 0, 0), TrickModel.METAL)
			top.rod(0.046, 0.014, Vector3(0.047, 0.107, 0.108), "#50392a", Vector3(PI / 2.0, 0, 0))
			for hole: int in 4:
				top.rod(0.008, 0.015, Vector3(0.047 + (0.008 if hole % 2 == 0 else -0.008), 0.107 + (0.008 if hole < 2 else -0.008), 0.1085), DARK, Vector3(PI / 2.0, 0, 0))
			top.bar(Vector3(0.039, 0.099, 0.117), Vector3(0.055, 0.115, 0.117), 0.0035, BONE)
			jaw.ball(Vector3(0.18, 0.062, 0.165), Vector3(0, -0.022, 0.07), coat)
			jaw.ball(Vector3(0.15, 0.03, 0.135), Vector3(0, 0.002, 0.07), GUMS)
			jaw.ball(Vector3(0.07, 0.02, 0.09), Vector3(0, 0.012, 0.075), "#a64a4c")
			for side: float in [-1.0, 1.0]: # An underbite.
				jaw.cone(0.022, 0.044, Vector3(side * 0.055, -0.004, 0.13), BONE, Vector3(0, 0, -side * 0.12))
		1:
			top.ball(Vector3(0.17, 0.15, 0.19), Vector3(0, 0.07, 0.0), coat)
			top.ball(Vector3(0.115, 0.07, 0.25), Vector3(0, 0.058, 0.12), coat)
			top.ball(Vector3(0.075, 0.045, 0.05), Vector3(0, 0.083, 0.222), coat)
			for i: int in 5:
				top.cone(0.034, 0.07 - i * 0.008, Vector3(0, 0.135 - i * i * 0.006, 0.03 - i * 0.03), RUST, Vector3(-0.35 - i * 0.24, 0, 0))
			for side: float in [-1.0, 1.0]:
				_eye(top, Vector3(side * 0.05, 0.118, 0.055), 0.05, coat)
				top.ball(Vector3(0.012, 0.01, 0.012), Vector3(side * 0.018, 0.1, 0.24), DARK)
				for i: int in 5:
					top.cone(0.013, -0.018, Vector3(side * (0.05 - i * 0.004), 0.034, 0.1 + i * 0.028), BONE)
			jaw.ball(Vector3(0.11, 0.045, 0.24), Vector3(0, -0.008, 0.115), coat)
			jaw.ball(Vector3(0.09, 0.025, 0.21), Vector3(0, 0.01, 0.115), GUMS)
			for side: float in [-1.0, 1.0]:
				for i: int in 4:
					jaw.cone(0.012, 0.018, Vector3(side * (0.046 - i * 0.004), 0.006, 0.12 + i * 0.027), BONE)
		_:
			const PAPER := "#dcd0b2"
			top.ball(Vector3(0.21, 0.19, 0.19), Vector3(0, 0.08, 0.01), PAPER)
			top.ball(Vector3(0.05, 0.04, 0.04), Vector3(0, 0.066, 0.1), PAPER)
			for side: float in [-1.0, 1.0]: # Pencil marks where the eyes will go.
				for lean: float in [-1.0, 1.0]:
					top.box(Vector3(0.034, 0.0035, 0.004), Vector3(side * 0.047, 0.1, 0.095), "#4a453e", Vector3(-0.2, side * 0.45, lean * 0.78))
				top.ball(Vector3(0.03, 0.06, 0.05), Vector3(side * 0.103, 0.08, 0.0), PAPER)
			top.box(Vector3(0.003, 0.09, 0.003), Vector3(0, 0.137, 0.09), "#8d8371", Vector3(-0.62, 0, 0))
			jaw.ball(Vector3(0.15, 0.05, 0.135), Vector3(0, 0.0, 0.04), PAPER)
			jaw.ball(Vector3(0.12, 0.02, 0.11), Vector3(0, 0.018, 0.045), DARK)
	top.put(root)
	var hinge := Node3D.new()
	hinge.name = "Jaw"
	hinge.position = Vector3(0, 0.022, 0.0)
	root.add_child(hinge)
	jaw.put(hinge)
	return root


static func _eye(model: TrickModel, at: Vector3, size: float, coat: String) -> void:
	var out := signf(at.x)
	model.ball(Vector3.ONE * size, at, "#f3ecd8", Vector3.ZERO, TrickModel.METAL)
	model.ball(Vector3(0.5, 0.55, 0.3) * size, at + Vector3(-out * 0.004, -0.004, size * 0.42), DARK, Vector3.ZERO, TrickModel.METAL)
	model.ball(Vector3(0.12, 0.12, 0.1) * size, at + Vector3(0.004, 0.006, size * 0.57), "#ffffff")
	model.ball(Vector3(1.12, 0.62, 1.1) * size, at + Vector3(0, size * 0.3, 0), coat, Vector3(0.25, 0, -out * 0.18))


func _joint(at: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node
