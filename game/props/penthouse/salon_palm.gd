extends Prop
## The leaves of a potted palm. The pot is the prop's boxes.

@export var fronds := 13
@export var tall := 2.1
## Where the leaves come out of the ground.
@export var base := 0.48


func _ready() -> void:
	part(_grow(), Vector3(0, base - 0.02, 0))


func _grow() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 80
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color("2c4a2c")
	leaf.roughness = 0.5
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.vertex_color_use_as_albedo = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(leaf)
	for i: int in fronds:
		var share := float(i) / fronds
		var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var reach := lerpf(0.25, 1.0, share) * minf(tall / 2.1, 1.0) * dice.randf_range(0.8, 1.0)
		var high := tall * lerpf(1.0, 0.55, share) * dice.randf_range(0.92, 1.05)
		var path: Array[Vector3] = []
		for j: int in 15:
			var t := j / 14.0
			var droop := maxf(t - 0.55, 0.0)
			path.append(out * (0.05 + reach * t * t) + Vector3.UP * (high * sin(t * 1.5) - droop * droop * reach * 2.2))
		_frond(tool, path, dice)
	return tool.commit()


## A stem with a pair of long folded leaflets at every step past the first third.
func _frond(tool: SurfaceTool, path: Array[Vector3], dice: RandomNumberGenerator) -> void:
	for j: int in path.size() - 1:
		var along := (path[j + 1] - path[j]).normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var thick := lerpf(0.011, 0.003, float(j) / path.size())
		_strip(tool, path[j] - side * thick, path[j] + side * thick, path[j + 1] + side * thick, path[j + 1] - side * thick, Color(0.8, 0.95, 0.6))
		if j < 4:
			continue
		for step: float in [0.0, 0.5]:
			var root := path[j].lerp(path[j + 1], step)
			var t := (j + step - 4.0) / (path.size() - 4.0)
			var long := (0.42 * sin(clampf(0.25 + t * 0.85, 0.0, 1.0) * PI) + 0.1) * minf(tall / 2.1 + 0.15, 1.0)
			for hand: float in [-1.0, 1.0]:
				var way := (side * hand + along * dice.randf_range(0.7, 0.95) + Vector3.UP * 0.12).normalized()
				var middle := root + way * long * 0.5 + Vector3.UP * 0.01
				var tip := root + way * long + Vector3.DOWN * long * dice.randf_range(0.25, 0.4)
				var wide := along * 0.017
				var tint := Color.WHITE.lerp(Color(0.72, 0.86, 0.7), dice.randf())
				_strip(tool, root - wide * 0.3, root + wide * 0.3, middle + wide, middle - wide, tint)
				_strip(tool, middle - wide, middle + wide, tip, tip, tint)


func _strip(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	normal = (normal + Vector3.UP * 0.35).normalized()
	for point: Vector3 in ([a, b, c] if c.is_equal_approx(d) else [a, b, c, a, c, d]):
		tool.set_color(tint)
		tool.set_normal(normal)
		tool.add_vertex(point)
