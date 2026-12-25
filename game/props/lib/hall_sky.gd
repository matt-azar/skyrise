extends Prop
## The painted sky in the middle of the ceiling, from Tiepolo's sketch for a ceiling
## in Würzburg. Its foot is to the south, toward whoever steps out of the elevator.

const PICTURE := "res://art/grand_library/hall/sky.jpg"

@export var width := 11.6
@export var depth := 9.3


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PICTURE) as Texture2D
	paint.albedo_color = Color(0.8, 0.8, 0.86)
	paint.roughness = 0.95
	paint.emission_enabled = true # Lamplight from below, which the light probes give too little of.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.16
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, depth)
	sheet.material = paint
	part(sheet, Vector3.ZERO).basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN)
