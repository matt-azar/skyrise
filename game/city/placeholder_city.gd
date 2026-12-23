@tool
extends Node3D
## Grey boxes on a Manhattan-like grid, for scale only. M1 replaces this with
## real building shapes from NYC open data.

const AVENUE := 274.0
const STREET := 80.0
const REACH := 1500.0
## The skylight only lights this render layer, so it cannot leak indoors.
const OUTDOORS := 2

## Every building, for dev mode to point at.
var boxes: Array[AABB] = []


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 57
	boxes.clear()
	for column: int in range(-6, 7):
		for row: int in range(-19, 20):
			var middle := Vector3(column * AVENUE + 60.0, 0, row * STREET)
			if middle.length() > REACH:
				continue
			for lot: int in 6:
				for side: float in [-1.0, 1.0]:
					var at := middle + Vector3((lot - 2.5) * 40.0, 0, side * 15.5)
					var size := Vector3(random.randf_range(28, 38), 0, random.randf_range(24, 30))
					size.y = random.randf_range(16, 60)
					if random.randf() < 0.22:
						size.y = random.randf_range(80, 230)
					if absf(at.x) < 46.0 and absf(at.z) < 40.0:
						continue # Skyrise stands here.
					at.y = size.y / 2.0
					boxes.append(AABB(at - size / 2.0, size))
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/city/city.gdshader")
	var mesh := BoxMesh.new()
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = boxes.size()
	for i: int in boxes.size():
		multimesh.set_instance_transform(i,
				Transform3D(Basis.from_scale(boxes[i].size), boxes[i].get_center()))
		multimesh.set_instance_custom_data(i, Color(random.randf(), 0, 0))
	var city := MultiMeshInstance3D.new()
	city.multimesh = multimesh
	city.layers = OUTDOORS
	add_child(city)
	var street := Blocks.box_mesh(Vector3(8000, 1, 8000), "stone_dark")
	Blocks.add_mesh(self, "Street", street, Vector3(0, -0.8, 0)).layers = OUTDOORS
