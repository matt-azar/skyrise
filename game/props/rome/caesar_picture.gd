class_name RomeCaesarPicture
extends Prop
## A fresco on a wall, its foot at the origin and facing +Z, or a mosaic in the floor.

@export var picture := "panel_red"
@export var width := 1.5
@export var height := 3.0
@export var lying := false
## Part of the garden that wakes in the dream. `from` is where this wall starts on it, and `across` how much it shows.
@export var dreams := false
@export var from := 0.0
@export var across := 1.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	if dreams:
		var alive := RomeCaesarHouse.painted("fresco")
		alive.set_shader_parameter(&"picture", RomeCaesarHouse.picture(picture))
		alive.set_shader_parameter(&"birds", RomeCaesarHouse.picture("birds"))
		alive.set_shader_parameter(&"across", Vector2(from, across))
		quad.material = alive
	else:
		var plaster := StandardMaterial3D.new()
		plaster.albedo_texture = RomeCaesarHouse.picture(picture)
		plaster.roughness = 0.38 if lying else 0.8
		plaster.metallic_specular = 0.4 if lying else 0.2
		plaster.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		quad.material = plaster
	var shown := part(quad, Vector3(0, 0.006, 0) if lying else Vector3(0, height / 2.0, 0.012))
	if lying:
		shown.rotation.x = -PI / 2.0
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if dreams:
		shown.add_to_group(&"caesar_garden")
