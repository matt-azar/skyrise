extends Node3D
## What is in box 9-A-8: this storey, very small, with its lights on. One light
## stays on over the ninth aisle. Now and then the others come on in turn, as if
## somebody were walking there, and stop at the eighth.

const ROWS := 9
const STEP := 0.037
const SCALE := Vector3(0.0305, 0.0275, 0.0175)
const SHELVES := "res://game/props/generated/office80_stack.tscn"

var _tubes: Array[StandardMaterial3D] = []
var _pools: Array[StandardMaterial3D] = []
var _bright: Array[float] = []
var _time := 0.0
var _home: OmniLight3D


func _ready() -> void:
	var frame: Mesh
	if ResourceLoader.exists(SHELVES):
		var unit := (load(SHELVES) as PackedScene).instantiate()
		frame = (unit.get_node(^"Model") as MeshInstance3D).mesh
		unit.free()
	var ground := MeshInstance3D.new()
	ground.mesh = Blocks.box_mesh(Vector3(0.284, 0.004, 0.35), "#241d17 r0.8")
	add_child(ground)
	for mesh: Mesh in [Office80Goods.unit_mesh(1), frame]:
		if mesh == null:
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = ROWS * 3
		for i: int in ROWS * 3:
			many.set_instance_transform(i, Transform3D(Basis.from_scale(SCALE), Vector3((i % 3 - 1) * 0.0925, 0.002, _row(i / 3) - 0.0095)))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(shown)
	for row: int in ROWS:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("d8d4c4")
		paint.emission_enabled = true
		paint.emission = Color("fff0cc")
		paint.emission_energy_multiplier = 0.0
		_tubes.append(paint)
		_bright.append(0.0)
		for i: int in 3:
			var tube := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.05, 0.0012, 0.0024)
			mesh.material = paint
			tube.mesh = mesh
			tube.position = Vector3((i - 1) * 0.0925, 0.079, _row(row) + 0.0095)
			add_child(tube)
		var strip := MeshInstance3D.new() # What the tubes throw on the floor.
		var pool := QuadMesh.new()
		pool.size = Vector2(0.278, 0.021)
		var shine := StandardMaterial3D.new()
		shine.albedo_color = Color("241d17")
		shine.emission_enabled = true
		shine.emission = Color("c98f4e")
		shine.emission_energy_multiplier = 0.0
		_pools.append(shine)
		pool.material = shine
		strip.mesh = pool
		strip.rotation.x = -PI / 2.0
		strip.position = Vector3(0, 0.0045, _row(row) + 0.0088)
		add_child(strip)
		var cap := MeshInstance3D.new()
		cap.mesh = Blocks.box_mesh(Vector3(0.278, 0.0012, 0.0145), "#3d4538 r0.8")
		cap.position = Vector3(0, 0.0685, _row(row) - 0.0095)
		add_child(cap)
	# Somebody stands in the last aisle, beside a box that has been pulled out.
	var someone := MeshInstance3D.new()
	someone.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0048, 0), Vector2(0.0056, 0.012), Vector2(0.0064, 0.032), Vector2(0.0028, 0.037),
			Vector2(0.0036, 0.041), Vector2(0.0044, 0.045), Vector2(0.0036, 0.049), Vector2(0.0002, 0.051)]), Blocks.material("#c9a26a r0.5"), 14)
	someone.position = Vector3(-0.045, 0.002, _row(8) + 0.0105)
	add_child(someone)
	var tiny := MeshInstance3D.new()
	tiny.mesh = Blocks.box_mesh(Vector3(0.0092, 0.007, 0.007), "#d2b27c r0.9 g0.5")
	tiny.position = Vector3(-0.058, 0.032, _row(8) + 0.0035)
	add_child(tiny)
	_home = OmniLight3D.new()
	_home.light_color = Color("ffe6b8")
	_home.omni_range = 0.16
	_home.light_energy = 0.12
	_home.light_bake_mode = Light3D.BAKE_DISABLED
	_home.position = Vector3(-0.045, 0.088, _row(8) + 0.018)
	add_child(_home)


## Row 0 is the first aisle, farthest from whoever looks in.
func _row(number: int) -> float:
	return -0.152 + number * STEP


func _process(delta: float) -> void:
	_time += delta
	var walk := fmod(_time, 19.0) - 4.0
	for row: int in ROWS:
		var on := 1.0 if row == ROWS - 1 else (1.0 if walk > row * 0.8 and walk < 8.6 + row * 0.12 else 0.0)
		if on > _bright[row] and _bright[row] < 0.8 and randf() < 0.5: # A tube stutters as it starts.
			on = 0.3
		_bright[row] = lerpf(_bright[row], on, 1.0 - exp(-14.0 * delta))
		_tubes[row].emission_energy_multiplier = _bright[row] * 2.2
		_pools[row].emission_energy_multiplier = _bright[row] * 0.55
