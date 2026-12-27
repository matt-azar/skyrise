extends Prop
## A photograph in a plain aluminum frame, with a typed label. The origin is the
## middle of the picture, on the wall.

@export var picture := "earth_1966"
@export var label := ""
@export var width := 0.6
@export var height := 0.6


func _ready() -> void:
	for side: Array in [[Vector3(width + 0.05, 0.022, 0.028), Vector3(0, height / 2.0 + 0.012, 0.014)], [Vector3(width + 0.05, 0.022, 0.028), Vector3(0, -height / 2.0 - 0.012, 0.014)],
			[Vector3(0.022, height + 0.004, 0.028), Vector3(width / 2.0 + 0.012, 0, 0.014)], [Vector3(0.022, height + 0.004, 0.028), Vector3(-width / 2.0 - 0.012, 0, 0.014)]]:
		rounded(side[0], 0.004, side[1], "moon_aluminum")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/moon_control/%s.jpg" % picture)
	look.roughness = 0.45
	look.emission_enabled = true
	look.emission_texture = look.albedo_texture
	look.emission_energy_multiplier = 0.1
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = look
	part(sheet, Vector3(0, 0, 0.012))
	if not label.is_empty():
		var wide := maxf(0.2, label.length() * 0.0092)
		box(Vector3(wide, 0.032, 0.003), Vector3(0, -height / 2.0 - 0.055, 0.004), "#e8e2d0 r0.9")
		words(label, 0.0165, Vector3(0, -height / 2.0 - 0.055, 0.0065), Color("26241f"), "typed")
