class_name HotelPanel
extends Prop
## A flat picture on something: a printed face, a clock, a painting. It faces +Z.

@export var picture := ""
## Width and height.
@export var size: Array = [0.3, 0.3]
## From the origin.
@export var at: Array = [0, 0, 0.002]
@export var glow := 0.0


func _ready() -> void:
	add(self, picture, Vector2(size[0], size[1]), Vector3(at[0], at[1], at[2]), glow)


## The same for other scripts. `id` is a file in art/textures/hotel_phones.
static func add(parent: Node3D, id: String, across: Vector2, where: Vector3, light := 0.0) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://art/textures/hotel_phones/" + id) as Texture2D
	material.roughness = 0.55
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if id.ends_with(".png"):
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.4
	if light > 0.0:
		material.emission_enabled = true
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = light
	var mesh := QuadMesh.new()
	mesh.size = across
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = where
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
