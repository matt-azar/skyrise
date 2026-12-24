extends Prop
## A wall of soft cones that swallow sound. The origin is at the bottom of its
## back, and it faces +Z.

const STEP := 0.15
const HIGH := 0.115

@export var wide := 2.4
@export var tall := 2.4
@export var color := "#2b3138"


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foam := StandardMaterial3D.new()
	foam.vertex_color_use_as_albedo = true
	foam.roughness = 0.97
	foam.metallic_specular = 0.15
	tool.set_material(foam)
	var tint := Color(color).srgb_to_linear()
	for i: int in roundi(wide / STEP):
		for j: int in roundi(tall / STEP):
			var middle := Vector3(-wide / 2.0 + (i + 0.5) * STEP, (j + 0.5) * STEP, 0.02)
			var tip := middle + Vector3(0, 0, HIGH * (0.92 + 0.08 * sin(i * 12.9 + j * 78.2)))
			for k: int in 4:
				var a := middle + Vector3([-1, 1, 1, -1][k], [-1, -1, 1, 1][k], 0) * STEP / 2.0
				var b := middle + Vector3([1, 1, -1, -1][k], [-1, 1, 1, -1][k], 0) * STEP / 2.0
				var normal := (b - a).cross(tip - a).normalized()
				for corner: Array in [[a, 0.28], [tip, 1.25], [b, 0.28]]: # Dark in the valleys.
					tool.set_normal(normal)
					tool.set_color((tint * float(corner[1])).linear_to_srgb())
					tool.add_vertex(corner[0])
	part(tool.commit(), Vector3.ZERO)
	box(Vector3(wide, tall, 0.02), Vector3(0, tall / 2.0, 0.01), color + " r0.97")
	var edge := 0.03
	for side: float in [-1.0, 1.0]:
		box(Vector3(edge, tall + 2.0 * edge, 0.05), Vector3(side * (wide + edge) / 2.0, tall / 2.0, 0.025), "aq_brass")
		box(Vector3(wide, edge, 0.05), Vector3(0, tall / 2.0 + side * (tall + edge) / 2.0, 0.025), "aq_brass")
