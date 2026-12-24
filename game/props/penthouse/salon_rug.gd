extends Prop
## A rug of any size with a picture on it. In floor data, `set` its `width`
## (along x), `depth` and `texture`. The default picture is twice as wide as deep.

@export var width := 4.0
@export var depth := 2.0
@export_file("*.jpg") var texture := "res://art/textures/pent_rug/color.jpg"
## Brass-colored threads at the two short ends.
@export var fringe := true

const HIGH := 0.012


func _ready() -> void:
	box(Vector3(width, HIGH, depth), Vector3(0, HIGH / 2.0, 0), "#1a2422 r1")
	var top := PlaneMesh.new()
	top.size = Vector2(width, depth)
	top.material = cloth(texture)
	part(top, Vector3(0, HIGH + 0.001, 0))
	if not fringe:
		return
	var count := roundi(depth / 0.03)
	var threads := MultiMesh.new()
	threads.transform_format = MultiMesh.TRANSFORM_3D
	threads.mesh = Blocks.box_mesh(Vector3(0.07, 0.004, 0.008), "#b89c68 r0.9")
	threads.instance_count = count * 2
	for i: int in count * 2:
		var side := -1.0 if i < count else 1.0
		var turn := Basis(Vector3.UP, sin(i * 7.3) * 0.25)
		threads.set_instance_transform(i, Transform3D(turn, Vector3(
				side * (width / 2.0 + 0.032), 0.004, (i % count + 0.5) * depth / count - depth / 2.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = threads
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


static func cloth(path: String) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(path) as Texture2D
	made.roughness = 1.0
	made.metallic_specular = 0.1
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made
