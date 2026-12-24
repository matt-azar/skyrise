class_name StarCeiling
extends Prop
## A plaster sky over the auditorium, painted with an evening. Its little lamps
## come out as the house lights go down.
##
## The origin is the middle of the ceiling.

const GROUP := &"star_ceiling"
const FALLING := 14.0 # Seconds that stars fall for.

@export var wide := 11.8
@export var long := 23.2

var _sky: ShaderMaterial
var _theater: Theater
var _shown := -1.0
var _fall: Tween


func _ready() -> void:
	add_to_group(GROUP)
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://game/theater/star_ceiling.gdshader")
	_sky.set_shader_parameter(&"size", Vector2(wide, long))
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, long)
	quad.material = _sky
	var sky := part(quad, Vector3(0, -0.01, 0))
	sky.rotation.x = PI / 2.0
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_theater = Theater.of(self)


func _process(_delta: float) -> void:
	if _theater == null:
		_theater = Theater.of(self)
		return
	var level := _theater.house_level()
	if absf(level - _shown) > 0.002:
		_shown = level
		_sky.set_shader_parameter(&"day", level)


## Stars fall across the ceiling for a while.
func fall() -> void:
	if _fall != null:
		_fall.kill()
	_sky.set_shader_parameter(&"falling", 0.0)
	_fall = create_tween()
	_fall.tween_method(func(at: float) -> void: _sky.set_shader_parameter(&"falling", at), 0.001, FALLING, FALLING)
	_fall.tween_callback(func() -> void: _sky.set_shader_parameter(&"falling", 0.0))
