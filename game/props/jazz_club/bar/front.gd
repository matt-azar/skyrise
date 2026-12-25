class_name LullBarFront
extends Prop
## The bar's front: tufted velvet panels in copper frames. In a raid each one turns over, and the back of it is a
## soda fountain's, cream with coral stripes.

## The line the panels stand on, as in tools/floors/jazz_bar.py: straight, round the bend, then back to the wall.
const HALF := 3.25
const FRONT := 0.3
const BEND := 1.2
const INSET := 0.095
const WALL := -2.25
const LOW := 0.55 # The middle of a panel.
const WIDE := 0.5
const TALL := 0.82

var _many: MultiMesh
var _homes: Array[Transform3D] = []
var _turn := 0.0
var _tween: Tween


func _ready() -> void:
	_find_homes()
	await FloorManager.breathe(self)
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.mesh = _make_panel()
	_many.instance_count = _homes.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	Blocks.light_from_probes(node)
	_pose(0.0)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_raid)
		_pose(1.0 if club.hiding else 0.0)


func _raid(hiding: bool) -> void:
	if _tween != null:
		_tween.kill()
	var club := Lull.of(self)
	_pose(1.0 if hiding else 0.0)
	if club == null or not club._throwing: # Loaded that way.
		return
	sound("jazz_bar_panels", Vector3(0, LOW, 0.3), -4.0)
	# The last few degrees are left for when the lights come up.
	var from := 0.84 if hiding else 0.16
	_pose(from)
	_tween = create_tween()
	_tween.tween_interval(Lull.DARK)
	_tween.tween_method(_pose, from, 1.0 if hiding else 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _find_homes() -> void:
	var long := HALF - 0.3 - (-HALF + BEND)
	var count := roundi(long / WIDE)
	for i: int in count:
		_add_home(Vector3(HALF - 0.3 - (i + 0.5) * long / count, LOW, FRONT - INSET), 0.0, long / count)
	var center := Vector3(-HALF + BEND, LOW, FRONT - BEND)
	for i: int in 4:
		var angle := deg_to_rad(-(i + 0.5) * 22.5)
		_add_home(center + Vector3(sin(angle), 0, cos(angle)) * (BEND - INSET - 0.004), angle, 2.0 * (BEND - INSET) * sin(deg_to_rad(11.25)))
	var leg := FRONT - BEND - WALL
	for i: int in 3:
		_add_home(Vector3(-HALF + INSET, LOW, FRONT - BEND - (i + 0.5) * leg / 3.0), -PI / 2.0, leg / 3.0)


func _add_home(at: Vector3, yaw: float, wide: float) -> void:
	_homes.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3((wide - 0.007) / WIDE, 1, 1)), at))


func _pose(turn: float) -> void:
	_turn = turn
	for i: int in _homes.size():
		_many.set_instance_transform(i, _homes[i] * Transform3D(Basis(Vector3.RIGHT, PI * turn), Vector3.ZERO))


func _make_panel() -> Mesh:
	var made := Node3D.new()
	add_child(made)
	part(_tufted(), Vector3.ZERO, made)
	for i: int in 7: # Buttons where the creases meet.
		for j: int in 7:
			var u := i - 3
			var v := j - 3
			var at := Vector3((u + v) * 0.5 * 0.1667, (u - v) * 0.5 * 0.27, 0.008)
			if absf(at.x) < WIDE / 2.0 - 0.03 and absf(at.y) < TALL / 2.0 - 0.03:
				var button := part(Shapes.sphere(Vector3(0.018, 0.018, 0.01), Blocks.material("#c77a55 r0.3 m0.9"), 8), at, made)
				button.position.z = 0.012
	for side: float in [1.0, -1.0]:
		var trim := "#c77a55 r0.3 m0.9" if side > 0.0 else "#d8d4ca r0.4 m0.6"
		for y: float in [-1.0, 1.0]:
			box(Vector3(WIDE, 0.02, 0.022), Vector3(0, y * (TALL / 2.0 - 0.01), side * 0.013), trim, made)
		for x: float in [-1.0, 1.0]:
			box(Vector3(0.016, TALL, 0.022), Vector3(x * (WIDE / 2.0 - 0.008), 0, side * 0.013), trim, made)
	box(Vector3(WIDE - 0.02, TALL - 0.02, 0.008), Vector3(0, 0, -0.005), "#efe4cc r0.35", made)
	for i: int in 5:
		box(Vector3(0.042, TALL - 0.24, 0.006), Vector3((i - 2) * 0.088, -0.05, -0.009), "#dd7a62 r0.4", made)
	box(Vector3(WIDE - 0.04, 0.012, 0.012), Vector3(0, TALL / 2.0 - 0.13, -0.009), "#c9c8c4 r0.25 m1", made)
	cylinder(0.03, 0.01, Vector3(0, TALL / 2.0 - 0.07, -0.009), "#dd7a62 r0.4", made).rotation.x = PI / 2.0
	var merged := BarMesh.merge(made)
	var mesh := merged.mesh
	made.queue_free()
	return mesh


## Velvet drawn in by its buttons into soft diamonds.
func _tufted() -> ArrayMesh:
	const ACROSS := 20
	const UP := 28
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("jazz_velvet_loose"))
	var puff := func(x: float, y: float) -> float:
		var u := absf(sin(PI * (x / 0.1667 + y / 0.27)))
		var v := absf(sin(PI * (x / 0.1667 - y / 0.27)))
		var edge := minf(WIDE / 2.0 - absf(x), TALL / 2.0 - absf(y)) # Tucked in behind the frame.
		return 0.006 + 0.03 * pow(u * v, 0.45) * smoothstep(0.008, 0.055, edge)
	for j: int in UP + 1:
		for i: int in ACROSS + 1:
			var x := lerpf(-WIDE / 2.0, WIDE / 2.0, float(i) / ACROSS)
			var y := lerpf(-TALL / 2.0, TALL / 2.0, float(j) / UP)
			var slope := Vector2(puff.call(x + 0.006, y) - puff.call(x - 0.006, y), puff.call(x, y + 0.006) - puff.call(x, y - 0.006)) / 0.012
			tool.set_normal(Vector3(-slope.x, -slope.y, 1.0).normalized())
			tool.add_vertex(Vector3(x, y, puff.call(x, y)))
	for j: int in UP:
		for i: int in ACROSS:
			var a := j * (ACROSS + 1) + i
			for corner: int in [a, a + ACROSS + 1, a + 1, a + 1, a + ACROSS + 1, a + ACROSS + 2]:
				tool.add_index(corner)
	return tool.commit()
