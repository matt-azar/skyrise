extends Prop
## The last line of the Inferno, cut over the elevator.

const WORDS := preload("res://art/pictures/finale/b18_stars.png")
const LETTERS := preload("res://game/finale/finale_letters.gdshader")
const SIZE := Vector2(3.5, 0.52)


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	var cut := ShaderMaterial.new()
	cut.shader = LETTERS
	cut.set_shader_parameter(&"words", WORDS)
	cut.set_shader_parameter(&"size", SIZE)
	cut.set_shader_parameter(&"color", Color("#e8ddcc"))
	cut.set_shader_parameter(&"faint", 0.10)
	var letters := part(quad, Vector3.ZERO)
	letters.material_override = cut
	letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
