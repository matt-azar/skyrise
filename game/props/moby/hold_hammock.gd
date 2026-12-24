class_name MobyHoldHammock
extends Prop
## A hammock slung between two beams. It runs along X and swings with the ship while seen,
## and the sleeper swings with it. The origin is on the floor under its middle.

@export var long := 2.3 ## From hook to hook.
@export var high := 2.42 ## The hooks above the floor.
@export var low := 1.0 ## The bed above the floor.
@export var color := "#8d856f"
@export var luck := 0.0
@export var line := "" ## Words for whoever lies down.

var _swing: Node3D
var _berth: MobyHoldBerth


func _ready() -> void:
	_swing = pivot(Vector3(0, high, 0))
	_swing.add_child(MobyHoldKit.show(MobyHoldKit.shared("hammock %s %s %s %s" % [long, high, low, color], _build)))
	_berth = MobyHoldBerth.new()
	_berth.name = "Berth1"
	_berth.position = Vector3(-0.52, low - high + 0.13, 0)
	_berth.rotation.y = PI / 2.0
	_berth.bed = Vector3(0.72, 0.36, 1.7)
	_berth.tilt = 0.3
	_swing.add_child(_berth)
	_berth.used.connect(func(_player: Player) -> void:
		sound("moby_hold_canvas", Vector3(0, low, 0), -8.0, 0.9)
		if not line.is_empty():
			Captions.say(self, line, 4.0))
	set_process(false)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-long / 2.0, low - 0.2, -0.6), Vector3(long, high - low + 0.3, 1.2))
	add_child(seen)
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(func() -> void: set_process(_berth.sitter != null))


func _process(_delta: float) -> void:
	_swing.rotation.x = MobyHoldLamp.roll(luck) * 1.6


## Canvas gathered at both ends, sagging in the middle.
func _build(kit: MobyHoldKit) -> void:
	const ALONG := 18
	const ACROSS := 10
	var points: Array[Array] = []
	for i: int in ALONG + 1:
		var share := float(i) / ALONG * 2.0 - 1.0
		var row: Array[Vector3] = []
		var wide := lerpf(0.42, 0.06, pow(absf(share), 3.0))
		var y := low - high + 0.42 * pow(absf(share), 3.4)
		for j: int in ACROSS + 1:
			var side := float(j) / ACROSS * 2.0 - 1.0
			row.append(Vector3(share * (long / 2.0 - 0.28), y + absf(side) * absf(side) * wide * 0.55, side * wide * (0.9 - 0.12 * absf(side))))
		points.append(row)
	kit.add(_sheet(points, 0, ALONG, 0, ACROSS, 0.004, -0.004), color)
	kit.add(_sheet(points, 9, 15, 1, ACROSS - 1, 0.032, 0.012), "blanket") # Lying in it, so it bends the same way.
	kit.box(Vector3(0.26, 0.08, 0.34), Vector3(-0.5, low - high + 0.13, 0), "linen", 0.036, Vector3(0, 0, -14))
	for end: float in [-1.0, 1.0]:
		var hook := Vector3(end * long / 2.0, 0, 0)
		var last := points[0 if end < 0.0 else ALONG]
		for j: int in range(0, ACROSS + 1, 2):
			kit.rod([last[j] as Vector3, hook + Vector3(-end * 0.06, -0.05, 0)], 0.0035, "rope", 4)
		kit.rod([hook + Vector3(-end * 0.06, -0.05, 0), hook + Vector3(0, 0.02, 0)], 0.01, "rope", 6)
		kit.rod([hook + Vector3(0, 0.1, 0), hook + Vector3(0, 0, 0), hook + Vector3(-end * 0.03, -0.02, 0), hook + Vector3(-end * 0.045, 0.02, 0)], 0.008, "iron", 6)


## Part of the canvas's shape with two faces, `top` and `under` it.
static func _sheet(points: Array[Array], from: int, to: int, near: int, far: int, top: float, under: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		tool.set_smooth_group(0 if side > 0.0 else 1)
		for i: int in range(from, to):
			for j: int in range(near, far):
				var a := points[i][j] as Vector3
				var b := points[i + 1][j] as Vector3
				var c := points[i + 1][j + 1] as Vector3
				var d := points[i][j + 1] as Vector3
				for corner: Vector3 in ([a, b, c, a, c, d] if side > 0.0 else [a, c, b, a, d, c]) as Array[Vector3]:
					tool.add_vertex(corner + Vector3(0, top if side > 0.0 else under, 0))
	tool.generate_normals()
	return tool.commit()
