class_name PierStoryPuddle
extends Prop
## A puddle that mirrors the lamps. `ripple` drops something in it.

const GROUP := &"pier_story_puddle"

@export var across := 1.2

var _water := ShaderMaterial.new()
var _since := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_water.shader = load("res://game/props/pier/story_puddle.gdshader")
	_water.set_shader_parameter(&"seed", float(hash(global_position) % 100))
	_water.set_shader_parameter(&"sky", load("res://art/textures/pier_sky/color.jpg"))
	_water.set_shader_parameter(&"ceiling", 5.2 if position.y > 11.0 else 3.75)
	var plane := PlaneMesh.new()
	plane.size = Vector2(across, across * 0.72)
	plane.material = _water
	var node := part(plane, Vector3(0, 0.003, 0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 26.0
	set_process(false)


func ripple() -> void:
	_since = 0.0
	_water.set_shader_parameter(&"drop_time", 0.0)
	set_process(true)


func _process(delta: float) -> void:
	_since += delta
	_water.set_shader_parameter(&"now", _since)
	if _since > 3.5:
		_water.set_shader_parameter(&"drop_time", -100.0)
		set_process(false)
