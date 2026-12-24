extends BarLight
## A starburst chandelier. The origin is on the ceiling, and it hangs down by `drop`.

const RODS := 22
const BRASS := "#b08a3c r0.28 m1"

@export var drop := 0.95
@export var size := 0.62


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0, -0.028), Vector2(0.03, -0.026), Vector2(0.065, -0.008), Vector2(0.068, 0)], Vector3.ZERO, BRASS, still)
	tube([Vector3(0, -0.02, 0), Vector3(0, -drop, 0)], 0.007, BRASS, still)
	var middle := Vector3(0, -drop, 0)
	ball(0.062, middle, BRASS, still)
	var globe := Shapes.sphere(Vector3.ONE * 0.058, null, 14)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = globe
	many.instance_count = RODS
	for i: int in RODS:
		var y := 1.0 - 2.0 * (i + 0.5) / RODS
		var angle := i * 2.39996
		var way := Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y))
		var long := size * (0.5 if i % 2 == 0 else 0.36)
		tube([middle + way * 0.05, middle + way * long], 0.0042, BRASS, still)
		if i % 3 == 0: # Some rods run past their bulb to a point.
			part(Shapes.tube(PackedVector3Array([middle + way * long, middle + way * (long + 0.11)]), 0.002, Blocks.material(BRASS), 6), Vector3.ZERO, still)
		lathe([Vector2(0.006, 0), Vector2(0.016, 0.006), Vector2(0.018, 0.026), Vector2(0.012, 0.026)], Vector3.ZERO, BRASS, still).transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), middle + way * (long - 0.02))
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, middle + way * (long + 0.022)))
	BarMesh.merge(still)
	var bulbs_node := MultiMeshInstance3D.new()
	bulbs_node.multimesh = many
	bulbs_node.material_override = bulb(Color("ffc67c"), 1.1)
	bulbs_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulbs_node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(bulbs_node)
	lights.append(lamp(middle + Vector3(0, -0.35, 0), WARM, 1.5, 6.5))
	set_up()
