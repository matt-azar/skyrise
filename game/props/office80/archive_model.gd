extends Node3D
## What is in box 9-A-8: this storey as a small model, with nine aisles. The
## tubes over the ninth are lit.

const ROWS := 9
const STEP := 0.037
const SCALE := Vector3(0.0305, 0.0275, 0.0175)
const SHELVES := "res://game/props/generated/office80_stack.tscn"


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
		paint.emission_energy_multiplier = 2.2 if row == ROWS - 1 else 0.0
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
		shine.emission_energy_multiplier = 0.55 if row == ROWS - 1 else 0.0
		pool.material = shine
		strip.mesh = pool
		strip.rotation.x = -PI / 2.0
		strip.position = Vector3(0, 0.0045, _row(row) + 0.0088)
		add_child(strip)
		var cap := MeshInstance3D.new()
		cap.mesh = Blocks.box_mesh(Vector3(0.278, 0.0012, 0.0145), "#3d4538 r0.8")
		cap.position = Vector3(0, 0.0685, _row(row) - 0.0095)
		add_child(cap)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffe6b8")
	lamp.omni_range = 0.16
	lamp.light_energy = 0.12
	lamp.light_bake_mode = Light3D.BAKE_DISABLED
	lamp.position = Vector3(-0.045, 0.088, _row(8) + 0.018)
	add_child(lamp)


## Row 0 is the first aisle, farthest from whoever looks in.
func _row(number: int) -> float:
	return -0.152 + number * STEP
