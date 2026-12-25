class_name LullKitchenDoors
extends Prop
## A pair of swinging doors with round windows. They give way to whoever walks into them and
## swing until they settle. Nothing about them is solid, so nobody can be shut in or out.

const LEAF := 0.68
const REACH := 0.95
const STIFF := 34.0
const LOSS := 2.6

var angles: Array[float] = [0.0, 0.0]

var _speeds: Array[float] = [0.0, 0.0]
var _leaves: Array[Node3D] = []
var _pushed := false
var _from := 1.0


func _ready() -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var leaf := pivot(Vector3(side * (LEAF + 0.005), 0, 0))
		part(PenthouseLarder.cached("lull_swing_door", _leaf_mesh), Vector3(-side * LEAF / 2.0, 0, 0), leaf)
		_leaves.append(leaf)
		handle("Push the door", Vector3(LEAF - 0.1, 0.5, 0.1), Vector3(-side * LEAF / 2.0, 1.12, 0), func(player: Player) -> void:
			var way := -signf(to_local(player.global_position).z)
			_speeds[0] -= way * 5.5
			_speeds[1] += way * 5.5
			sound("jazz_kitchen_swing", Vector3(0, 1.1, 0), -10.0)
			set_process(true), leaf)
	Blocks.light_from_probes(self)
	var clock := Timer.new()
	clock.wait_time = 0.1
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		if HotelFood.is_near(self, 2.2):
			set_process(true))
	add_child(clock)
	set_process(false)


## A leaf around its middle, standing on the floor: panel, round window, push plate and kick plate.
static func _leaf_mesh() -> Mesh:
	var high := 2.1
	var middle := 1.52
	var radius := 0.17
	var parts: Array = []
	# The panel round the window, in four pieces that meet at its corners.
	for piece: Array in [[Vector2(0, 0.015), Vector2(LEAF, middle - radius - 0.015)], [Vector2(0, middle + radius), Vector2(LEAF, high - middle - radius)]]:
		parts.append([Blocks.box_mesh(Vector3(piece[1].x, piece[1].y, 0.036), "#cfd6b8 r0.5"), Vector3(0, piece[0].y + piece[1].y / 2.0, 0)])
	for side: float in [-1.0, 1.0]:
		var outline := PackedVector2Array([Vector2(side * LEAF / 2.0, middle - radius), Vector2(side * LEAF / 2.0, middle + radius), Vector2(0, middle + radius)])
		for i: int in range(1, 16):
			var way := PI / 2.0 - PI * i / 16.0
			outline.append(Vector2(side * cos(way) * radius, middle + sin(way) * radius))
		outline.append(Vector2(0, middle - radius))
		parts.append([Shapes.prism(outline, 0.036, Blocks.material("#cfd6b8 r0.5")), Vector3.ZERO])
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(cos(TAU * i / 32.0) * radius, middle + sin(TAU * i / 32.0) * radius, 0))
	for z: float in [-0.02, 0.02]:
		parts.append([PenthouseLarder.bent(rim, 0.012, "#c77a55 r0.3 m0.9", 7), Vector3(0, 0, z)])
	parts.append([PenthouseLarder.disc(radius, 0.004, "#dfeaea r0.04 a0.14"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, middle, 0))])
	parts.append([Blocks.box_mesh(Vector3(LEAF - 0.04, 0.26, 0.041), "#c77a55 r0.35 m0.85"), Vector3(0, 0.17, 0)])
	parts.append([PenthouseLarder.slab(Vector3(0.11, 0.34, 0.042), 0.004, "#c77a55 r0.35 m0.85"), Vector3(0, 1.08, 0)])
	parts.append([Blocks.box_mesh(Vector3(LEAF, 0.022, 0.0365), "#d9694f r0.5"), Vector3(0, 0.62, 0)])
	return PenthouseLarder.gather(parts)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var at := to_local(player.global_position) if player != null else Vector3(0, 0, 9)
	var inside := absf(at.x) < LEAF + 0.3 and absf(at.z) < REACH and absf(at.y) < 2.0
	if inside and not _pushed:
		sound("jazz_kitchen_swing", Vector3(0, 1.1, 0), -9.0, randf_range(0.95, 1.05))
	if inside and not _pushed: # They open away from where somebody came in.
		_from = 1.0 if at.z > 0.0 else -1.0
	_pushed = inside
	var still := not inside
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_speeds[i] += (-STIFF * angles[i] - LOSS * _speeds[i]) * delta
		angles[i] = clampf(angles[i] + _speeds[i] * delta, -1.6, 1.6)
		if inside: # The nearer the body, the wider it has to be.
			var need := (1.0 - absf(at.z) / REACH) * 1.9
			var want := -side * _from * minf(need, 1.5)
			if absf(angles[i]) < absf(want) or signf(angles[i]) != signf(want):
				_speeds[i] = 0.0
				angles[i] = move_toward(angles[i], want, delta * 7.0)
		_leaves[i].rotation.y = angles[i]
		still = still and absf(angles[i]) < 0.004 and absf(_speeds[i]) < 0.02
	if still and not HotelFood.is_near(self, 2.2):
		for i: int in 2:
			angles[i] = 0.0
			_leaves[i].rotation.y = 0.0
		set_process(false)
