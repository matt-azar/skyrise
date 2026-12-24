class_name PierFunHousePicture
extends Prop
## A flat picture from art/fun_house, facing +Z with its origin at the middle of its foot.

@export var picture := "sea"
@export var width := 1.0
@export var height := 1.0
## How much of the picture's width to show, for one that is too long for its wall.
@export var share := 1.0


func _ready() -> void:
	show_on(self, picture, Vector2(width, height), Vector3(0, height / 2.0, 0), share)


static func show_on(parent: Node3D, id: String, size: Vector2, at: Vector3, across := 1.0) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/fun_house/%s.jpg" % id) as Texture2D
	paint.roughness = 0.85
	paint.uv1_scale = Vector3(across, 1, 1)
	quad.material = paint
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
