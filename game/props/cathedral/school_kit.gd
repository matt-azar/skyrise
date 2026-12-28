class_name CathedralSchoolKit
## What the song school, the library and the high galleries share: their words, and
## finding what the mouse points at.

const WORDS := "res://data/cathedral/school_words.json"

static var _words: Dictionary = {}


static func words() -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json(WORDS)
	return _words


## Where the mouse is on a flat thing: a point in `on`, whose own Y points out of it.
static func pointed(on: Node3D, screen: Vector2) -> Vector3:
	var camera := on.get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.INF
	var hit: Variant = Plane(on.global_basis.y.normalized(), on.global_position).intersects_ray(
			camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	return on.to_local(hit) if hit != null else Vector3.INF


## A model's part from tools/cathedral/school_sculpt.py.
static func carved(file: String, id: String) -> Mesh:
	var scene := (load("res://art/models/cathedral_school/%s.glb" % file) as PackedScene).instantiate()
	var mesh := (scene.get_node(NodePath(id)) as MeshInstance3D).mesh
	scene.free()
	return mesh


## An iron chain along a line: flat oval links, each turned a quarter from the last.
static func chain(path: PackedVector3Array, long := 0.03) -> ArrayMesh:
	var spots := PackedVector3Array()
	var ways := PackedVector3Array()
	var left := 0.0
	for i: int in path.size() - 1:
		var piece := path[i + 1] - path[i]
		while left < piece.length():
			spots.append(path[i] + piece.normalized() * left)
			ways.append(piece.normalized())
			left += long * 0.72
		left -= piece.length()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#4a4d54 r0.45 m0.8"))
	for n: int in spots.size():
		var way := ways[n]
		var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.BACK).normalized()
		if n % 2 == 1:
			side = way.cross(side)
		var face := way.cross(side)
		var rings: Array[PackedVector3Array] = []
		for k: float in [1.0, 0.45]:
			var ring := PackedVector3Array()
			for j: int in 6:
				var angle := j * TAU / 6.0
				ring.append(spots[n] + way * cos(angle) * long * 0.5 * (1.0 if k == 1.0 else 0.66) + side * sin(angle) * long * 0.3 * k)
			rings.append(ring)
		for j: int in 6:
			var next := (j + 1) % 6
			var quad: Array[Vector3] = [rings[0][j], rings[0][next], rings[1][next], rings[0][j], rings[1][next], rings[1][j]]
			for front: int in 2:
				tool.set_normal(face if front == 0 else -face)
				for corner: int in 6:
					tool.add_vertex(quad[corner if front == 0 else 5 - corner])
	return tool.commit()


## A smooth line through points.
static func smooth(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in points.size() - 1:
		var a := points[maxi(i - 1, 0)]
		var b := points[i]
		var c := points[i + 1]
		var d := points[mini(i + 2, points.size() - 1)]
		var many := maxi(1, roundi(b.distance_to(c) / step))
		for k: int in many:
			made.append(b.cubic_interpolate(c, a, d, float(k) / many))
	made.append(points[-1])
	return made
