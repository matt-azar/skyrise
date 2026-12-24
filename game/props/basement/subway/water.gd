extends Prop
## The black water under the crossing.

@export var size := Vector2(26, 19)


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var wet := ShaderMaterial.new()
	wet.shader = load("res://game/props/basement/subway/water.gdshader")
	var pattern := NoiseTexture2D.new()
	pattern.seamless = true
	pattern.as_normal_map = true
	pattern.width = 256
	pattern.height = 256
	pattern.noise = FastNoiseLite.new()
	(pattern.noise as FastNoiseLite).frequency = 0.02
	wet.set_shader_parameter(&"ripples", pattern)
	plane.material = wet
	part(plane, Vector3.ZERO)
