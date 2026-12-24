class_name PoolRippleLight
extends Prop
## Moving water light on a floor, wall or ceiling near a tank. One plane that
## only adds light. It follows the brightness and color of `tank_id`, if there is one.
##
## The origin is the middle of the plane: on the floor facing up, or on a wall
## facing +Z (its middle, not its foot).

const LIGHT := preload("res://game/props/aquarium/pool_ripple_light.gdshader")

@export var tank_id := ""
@export var size := Vector2(4.0, 3.0)
## Sets `size` from floor data as [x, y, 0].
@export var area := Vector3.ZERO
@export_enum("floor", "wall", "ceiling") var on := "floor"
@export var strength := 0.2
@export var color := "#bfeee6"
## How large the net of light is. 1 suits a tank about 3 m deep.
@export var spread := 0.7

var _light: ShaderMaterial
var _tank: Tank
var _shown := -1.0


func _ready() -> void:
	if area.x > 0.0:
		size = Vector2(area.x, area.y)
	_light = ShaderMaterial.new()
	_light.shader = LIGHT
	_light.set_shader_parameter(&"spread", spread)
	_light.set_shader_parameter(&"size", size)
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = _light
	var node := part(sheet, Vector3.ZERO)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 26.0
	node.rotation.x = {"floor": -PI / 2.0, "wall": 0.0, "ceiling": PI / 2.0}[on]
	node.position = {"floor": Vector3(0, 0.012, 0), "wall": Vector3(0, 0, 0.012), "ceiling": Vector3(0, -0.012, 0)}[on]
	collision_layer = 0
	FloorManager.when_complete(_find)


func _find() -> void:
	if is_inside_tree() and not tank_id.is_empty():
		_tank = Tank.find(self, tank_id)
	_match()


func _process(_delta: float) -> void:
	if _tank != null:
		_match()


func _match() -> void:
	var now := _tank.brightness if is_instance_valid(_tank) else 1.0
	if is_equal_approx(now, _shown):
		return
	_shown = now
	var tint := Color(color)
	if is_instance_valid(_tank):
		tint *= Tank.LOOKS[_tank.lights][0] as Color
	_light.set_shader_parameter(&"color", tint)
	_light.set_shader_parameter(&"strength", strength * now)
