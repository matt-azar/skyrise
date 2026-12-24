extends Prop
## The dark room's floor: dust, small lights, and a chair somebody sat in for a
## long time. All the footprints lead one way.

const DUST := "res://art/textures/white_room_attempts/dust.png"
const SIZE := Vector2(11.7, 4.74)
const CHAIR := Vector3(0.1, 0, 1.2)


func _ready() -> void:
	var film := PlaneMesh.new()
	film.size = SIZE
	var dust := StandardMaterial3D.new()
	dust.albedo_texture = load(DUST) as Texture2D
	dust.albedo_color = Color(0.55, 0.56, 0.58, 0.85)
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.roughness = 1.0
	dust.metallic_specular = 0.1
	dust.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	film.material = dust
	part(film, Vector3(0, 0.004, 0))
	WhiteRoomCopy.looks(self, "wr_attempts_floor_lights", Vector3.ZERO)
	var chair := WhiteRoomCopy.whole(self, "Chair", "wr_dining_chair", CHAIR, 183.0)
	if chair != null:
		_wear(chair)
	lamp(CHAIR + Vector3(0.5, 1.7, 0.5), Color("cfe0ff"), 0.16, 2.2)


## Somebody has been getting up from it for years.
func _wear(chair: Node3D) -> void:
	for node: Node in chair.find_children("*", "MeshInstance3D", true, false):
		var model := node as MeshInstance3D
		for i: int in model.mesh.get_surface_count():
			var fresh := model.mesh.surface_get_material(i) as StandardMaterial3D
			if fresh == null:
				continue
			var tired := fresh.duplicate() as StandardMaterial3D
			tired.albedo_color = fresh.albedo_color.lerp(Color("5c574e"), 0.5)
			tired.roughness = lerpf(fresh.roughness, 1.0, 0.7)
			tired.metallic *= 0.6
			model.set_surface_override_material(i, tired)
