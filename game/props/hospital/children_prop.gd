class_name HospitalChildrenProp
extends Prop
## Base for the things on the children's ward.

const P := "hospital_children_" # What this ward's sounds start with.
const ART := "res://art/textures/hospital_children/"
const MODELS := "res://art/models/hospital_children/"
const INK := Color("2a2622")

static var _toy: ShaderMaterial


func hospital() -> Hospital:
	return Hospital.of(self)


func say(text: String, seconds := 0.0) -> void:
	Captions.say(self, text, seconds)


## Meters to the player, or a great many.
func away() -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(global_position) if player != null else 999.0


## What every toy is painted with. The points of its mesh say plush, wood or tin.
static func toy_paint() -> ShaderMaterial:
	if _toy == null:
		_toy = ShaderMaterial.new()
		_toy.shader = load("res://game/props/hospital/children_toy.gdshader") as Shader
		_toy.set_shader_parameter(&"plush", load(ART + "plush.png"))
		_toy.set_shader_parameter(&"wool", load(ART + "wool.png"))
	return _toy


## The parts of a model from tools/hospital/children_toys.py, by name, put under a node.
static func model(file: String, parent: Node3D, only: Array[String] = []) -> Dictionary[String, MeshInstance3D]:
	var made: Dictionary[String, MeshInstance3D] = {}
	var scene := (load(MODELS + file + ".glb") as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		var id := String(one.name)
		if not only.is_empty() and id not in only:
			continue
		one.owner = null
		one.get_parent().remove_child(one)
		one.material_override = toy_paint()
		one.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		one.visibility_range_end = 24.0
		parent.add_child(one)
		made[id] = one
	scene.free()
	return made


## Paint with a picture on it. `glow` keeps small print readable in the dark.
static func picture(file: String, rough := 0.7, glow := 0.06) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(ART + file) as Texture2D
	made.roughness = rough
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0:
		made.emission_enabled = true
		made.emission_texture = made.albedo_texture
		made.emission_energy_multiplier = glow
	return made


## A flat piece showing part of a picture. `region` is from 0 to 1 across and down.
static func quad(size: Vector2, region: Rect2, material: Material) -> ArrayMesh:
	var half := size / 2.0
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	surface[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	surface[Mesh.ARRAY_TEX_UV] = PackedVector2Array([region.position, Vector2(region.end.x, region.position.y), region.end, Vector2(region.position.x, region.end.y)])
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	made.surface_set_material(0, material)
	return made


## Where the mouse points on a plane, both from this prop. With the camera of whoever plays.
func pointed(pixel: Vector2, plane: Plane) -> Vector3:
	var ray := pointer(pixel)
	var hit: Variant = plane.intersects_ray(ray[0], ray[1])
	return hit if hit != null else Vector3(ray[0]) + Vector3(ray[1])


## The mouse as [from, way], from this prop.
func pointer(pixel: Vector2) -> Array[Vector3]:
	var camera := get_viewport().get_camera_3d()
	return [to_local(camera.project_ray_origin(pixel)), (global_basis.inverse() * camera.project_ray_normal(pixel)).normalized()]
