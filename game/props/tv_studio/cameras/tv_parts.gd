class_name TvParts
## Moving pieces of the studio's equipment. Their shapes are kinds of their own in
## the floor's prop data, and scripts put them together here.

const FOLDER := "res://game/props/generated/"

static var _meshes: Dictionary[String, Mesh] = {}


## The merged shape of a kind of prop.
static func mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		var path := FOLDER + kind + ".tscn"
		if not ResourceLoader.exists(path):
			return null
		var scene := (load(path) as PackedScene).instantiate()
		_meshes[kind] = (scene.get_node(^"Model") as MeshInstance3D).mesh
		scene.free()
	return _meshes[kind]


static func add(prop: Prop, kind: String, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	return prop.part(mesh(kind), at, parent)


## Moves a value toward a goal like something heavy on a well-oiled bearing.
## Returns the new value and speed.
static func glide(value: float, speed: float, goal: float, stiffness: float, delta: float) -> Vector2:
	var damping := 2.0 * sqrt(stiffness) * 0.92
	var steps := ceili(delta / 0.012)
	for i: int in steps:
		speed += ((goal - value) * stiffness - speed * damping) * delta / steps
		value += speed * delta / steps
	return Vector2(value, speed)
