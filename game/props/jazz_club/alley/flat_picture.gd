extends Prop
## A picture on a wall with no frame: a painted flat, or paint on the bricks themselves.

@export var picture := "skyline"
@export var width := 5.0
@export var height := 1.6
## Painted on the wall, so the wall shows through where it has worn.
@export var painted := false


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/jazz_alley/%s.webp" % picture)
	paint.roughness = 0.9
	if painted:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		paint.emission_enabled = true
		paint.emission_texture = paint.albedo_texture
		paint.emission_energy_multiplier = 0.35
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.material = paint
	if not painted:
		var edge := "#4a3a2a r0.9"
		box(Vector3(width + 0.06, 0.05, 0.05), Vector3(0, 0, 0.02), edge)
		box(Vector3(width + 0.06, 0.05, 0.05), Vector3(0, height, 0.02), edge)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.05, height, 0.05), Vector3(side * width / 2.0, height / 2.0, 0.02), edge)
	part(quad, Vector3(0, height / 2.0, 0.012 if painted else 0.047)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
