class_name MobyMess
## Cutlery and food for the tables, made by tools/assets/moby_mess.py. Cutlery lies
## along Z with its handle toward +Z, and everything stands on y = 0.

const MODELS := "res://art/models/moby_mess/moby_mess.gltf"

static var _meshes: Dictionary[String, Mesh] = {}


static func thing(id: String) -> Mesh:
	if _meshes.is_empty():
		var models := (load(MODELS) as PackedScene).instantiate()
		for one: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(one.name)] = one.mesh
		models.free()
	return _meshes[id]


## The same thing in several places, drawn at once.
static func several(id: String, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = thing(id)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 14.0
	return node


## A knife to the right of each plate and a fork to the left. A place is a point on
## the table and the way its chair looks, in degrees.
static func lay(on: Node3D, places: Array[Vector4], apart := 0.165, bone := false) -> void:
	for side: int in [-1, 1]:
		var at: Array[Transform3D] = []
		for place: Vector4 in places:
			var turned := Basis(Vector3.UP, deg_to_rad(place.w))
			var crooked := 0.05 * sin(place.x * 31.0 + place.z * 17.0 + side) # Nobody lays them quite straight.
			at.append(Transform3D(turned * Basis(Vector3.UP, crooked), Vector3(place.x, place.y, place.z) + turned * Vector3(side * apart, 0, 0.02)))
		on.add_child(several(("knife" if side > 0 else "fork") + ("_bone" if bone else ""), at))
