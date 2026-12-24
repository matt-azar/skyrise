class_name CatBones
## The five missing bones of the Hall of Ages' running cat.

const BONES: Dictionary[String, String] = {
	"pelvis": "Hip bone", "femur_right": "Right thigh bone", "femur_left": "Left thigh bone",
	"humerus": "Upper arm bone", "ulna": "Forearm bone",
}


## The bone's model, standing on end, with its middle at the origin.
static func model(bone: String) -> Node3D:
	var id := "museum_cat_" + bone
	var root := Node3D.new()
	var scan := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	var mesh := scan.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	scan.position = -mesh.get_aabb().get_center()
	root.add_child(scan)
	return root
