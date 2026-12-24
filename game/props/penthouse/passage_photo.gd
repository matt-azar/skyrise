extends Prop
## A framed photograph from the penthouse window. `lit` is how much of the city
## still has its lamps on.

const City := preload("res://game/props/penthouse/library_city.gd")

@export_range(0.0, 1.0) var lit := 1.0
@export var caption := ""
@export var date := ""


func _ready() -> void:
	var image := City.picture(Vector2i(480, 320), 1931, lit)
	if lit <= 0.0: # All but one.
		image.fill_rect(Rect2i(257, 171, 4, 5), Color("fff0c4"))
	image.generate_mipmaps()
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = ImageTexture.create_from_image(image)
	paper.roughness = 0.4
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.35
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.3)
	quad.material = paper
	part(quad, Vector3(0, 0.03, 0.0285))
	words(date, 0.021, Vector3(-0.215, -0.145, 0.029), Color("4a4238"), "hand").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words(caption, 0.026, Vector3(0.18, -0.145, 0.029), Color("7a2a22"), "hand")
	station("Look closer", "[Esc]  Step back", Vector3(0.56, 0.46, 0.05), Vector3(0, 0, 0.02), Vector3(0, 0, 0.42), Vector3.ZERO)
