class_name LullBandDrape
extends Prop
## Velvet hung in folds behind the band. The origin is the middle of its foot, and it faces +Z.

@export var wide := 3.0
@export var high := 4.0
## Shorter in the middle, as a pelmet is.
@export var swag := 0.0

const FOLD := 0.24
const DEEP := 0.055


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("jazz_velvet_loose"))
	var across := ceili(wide / FOLD * 10.0)
	const DOWN := 5
	for i: int in across + 1:
		var x := (float(i) / across - 0.5) * wide
		var slope := cos(x * TAU / FOLD) * DEEP * TAU / FOLD * 0.8
		for k: int in DOWN + 1:
			var t := float(k) / DOWN
			var loose := lerpf(0.45, 1.15, t) # Gathered at the top.
			var fold := sin(x * TAU / FOLD + sin(x * 3.1) * 0.7 * t) * DEEP * loose + sin(x * 5.7) * 0.012 * t
			var foot := swag * (1.0 - pow(absf(x) / (wide / 2.0), 2.0))
			tool.set_normal(Vector3(-slope * loose, 0, 1).normalized())
			tool.set_uv(Vector2(x, t * high))
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.add_vertex(Vector3(x, lerpf(high, foot + 0.012 * sin(x * 9.0), t), fold))
	for i: int in across:
		for k: int in DOWN:
			var a := i * (DOWN + 1) + k
			var b := a + DOWN + 1
			for corner: int in [a, b, b + 1, a, b + 1, a + 1]:
				tool.add_index(corner)
	part(tool.commit(), Vector3.ZERO)
	for edge: float in [0.03, 0.05]: # A hem in copper thread.
		var path: Array[Vector3] = []
		for i: int in across / 2 + 1:
			var x := (float(i * 2) / across - 0.5) * wide
			var fold := sin(x * TAU / FOLD + sin(x * 3.1) * 0.7) * DEEP * 1.15 + sin(x * 5.7) * 0.012
			path.append(Vector3(x, swag * (1.0 - pow(absf(x) / (wide / 2.0), 2.0)) + 0.012 * sin(x * 9.0) + edge, fold + 0.004))
		tube(path, 0.004, "#c77a55 r0.5 m0.6")
	Blocks.light_from_probes(self)
