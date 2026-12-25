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


## A model's part from tools/cathedral/school_models.py.
static func carved(file: String, id: String) -> Mesh:
	var scene := (load("res://art/models/cathedral_school/%s.glb" % file) as PackedScene).instantiate()
	var mesh := (scene.get_node(NodePath(id)) as MeshInstance3D).mesh
	scene.free()
	return mesh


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
