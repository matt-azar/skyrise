class_name PierBulbs
extends MultiMeshInstance3D
## A row of bulbs that is drawn all at once. They glow but light nothing: put a
## `lamp` or a light in the floor's data beside them.

const DEAD := 0.22 # Share of bulbs that have burned out.
const LOOSE := 0.05 # Share that flicker.

var _paint: ShaderMaterial


## Bulbs every `gap` metres along a path. `speed` makes them chase, in steps a second.
static func along(parent: Node3D, path: PackedVector3Array, gap := 0.14, color := Color("ffb860"), speed := 0.0, radius := 0.022, closed := false) -> PierBulbs:
	var places := PackedVector3Array()
	var corners := path.duplicate()
	if closed:
		corners.append(path[0])
	var left := 0.0
	for i: int in corners.size() - 1:
		var length := corners[i].distance_to(corners[i + 1])
		while left < length:
			places.append(corners[i].lerp(corners[i + 1], left / length))
			left += gap
		left -= length
	return at(parent, places, color, speed, radius)


## Bulbs at these places, in the order they chase.
static func at(parent: Node3D, places: PackedVector3Array, color := Color("ffb860"), speed := 0.0, radius := 0.022) -> PierBulbs:
	var made := PierBulbs.new()
	made._fill(places, color, speed, radius)
	parent.add_child(made)
	return made


## 0 puts them out and 1 is full light.
func dim(power: float) -> void:
	_paint.set_shader_parameter(&"power", power)


func chase(speed: float) -> void:
	_paint.set_shader_parameter(&"speed", speed)


func _fill(places: PackedVector3Array, color: Color, speed: float, radius: float) -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/pier/pier_bulbs.gdshader")
	_paint.set_shader_parameter(&"color", color)
	_paint.set_shader_parameter(&"speed", speed)
	var bulb := SphereMesh.new()
	bulb.radius = radius
	bulb.height = radius * 2.0
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = _paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = bulb
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
		var luck := float(hash(places[i].snappedf(0.01)) % 1000) / 1000.0
		multimesh.set_instance_custom_data(i, Color((i % 3) / 3.0, 0.0 if luck < DEAD else 1.0, 1.0 if luck > 1.0 - LOOSE else 0.0, luck))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
