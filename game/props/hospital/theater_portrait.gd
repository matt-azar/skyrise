extends Prop
## Mrs. Hale, in oils and a gilt frame. The origin is the middle of the picture, on the wall.

const SIZE := Vector2(0.86, 1.05)
const SAYS := ["Cornelia Hale, founder. She worked the lantern for every one of his lectures, and never told him the ending could not be heard for snoring.", "She has the look of somebody who has just turned down a lamp."]

var _looked := 0


func _ready() -> void:
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = load("res://art/textures/hospital_theater/portrait.webp") as Texture2D
	canvas.roughness = 0.45
	canvas.emission_enabled = true
	canvas.emission_texture = canvas.albedo_texture
	canvas.emission_energy_multiplier = 0.14
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	sheet.material = canvas
	part(sheet, Vector3(0, 0, 0.032))
	var name_plate := words("CORNELIA HALE   1889", 0.03, Vector3(0, -SIZE.y / 2.0 - 0.064, 0.071), Color("2a1c08"), "serif_bold")
	name_plate.visibility_range_end = 8.0
	handle("Look at Mrs. Hale", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(0, 0, 0.05), func(_by: Player) -> void:
		Captions.say(self, SAYS[_looked % SAYS.size()])
		_looked += 1)
