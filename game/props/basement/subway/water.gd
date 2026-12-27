extends Prop
## The black water under the crossing. It mirrors the brick around it, the
## columns and the lamps without a second camera.

## The brick around the water, from the prop: the least and the greatest corner.
const LEAST := Vector3(-12.85, -0.5, -9.3)
const MOST := Vector3(12.85, 9.7, 8.85)
const FIRST_COLUMN := Vector2(-7.8, -1.5)
const COLUMN_STEP := 5.2

@export var size := Vector2(26, 19)
## The lamps it mirrors: x, z, height and strength, on the floor's plan.
@export var lamps: Array[Array] = []

var _wet: ShaderMaterial


func _ready() -> void:
	add_to_group(&"subway_water")
	var plane := PlaneMesh.new()
	plane.size = size
	_wet = ShaderMaterial.new()
	_wet.shader = load("res://game/props/basement/subway/water.gdshader")
	_wet.set_shader_parameter(&"bricks", load("res://art/textures/basement_brick/color.jpg"))
	_wet.set_shader_parameter(&"box_min", to_global(LEAST))
	_wet.set_shader_parameter(&"box_max", to_global(MOST))
	var column := to_global(Vector3(FIRST_COLUMN.x, 0, FIRST_COLUMN.y))
	_wet.set_shader_parameter(&"columns", Vector3(column.x, column.z, COLUMN_STEP))
	var list: Array[Vector4] = []
	for lamp_there: Array in lamps:
		var at := to_global(Vector3(float(lamp_there[0]), float(lamp_there[2]), float(lamp_there[1])) - position)
		list.append(Vector4(at.x, at.y, at.z, lamp_there[3]))
	_wet.set_shader_parameter(&"lamp_count", list.size())
	list.resize(8)
	_wet.set_shader_parameter(&"lamps", list)
	plane.material = _wet
	part(plane, Vector3.ZERO)


## The inspection lamp's beam, for its light on the water.
func shine(from: Vector3, way: Vector3, on: bool) -> void:
	_wet.set_shader_parameter(&"beam_at", Vector4(from.x, from.y, from.z, 1.0 if on else 0.0))
	_wet.set_shader_parameter(&"beam_way", way)
