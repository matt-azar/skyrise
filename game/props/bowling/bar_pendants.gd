extends BarLight
## Glass shades in a row over the bar. The origin is on the ceiling, in the middle of the row.

const BRASS := "#b08a3c r0.28 m1"

@export var drop := 1.3
@export var length := 4.0
@export var count := 5


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(length + 0.3, 0.03, 0.09), 0.01, Vector3(0, -0.015, 0), "bowling_walnut", still)
	var shade := Shapes.lathe(PackedVector2Array([Vector2(0.125, 0), Vector2(0.128, 0.004), Vector2(0.1, 0.1), Vector2(0.055, 0.19), Vector2(0.024, 0.235), Vector2(0.022, 0.235), Vector2(0.052, 0.186), Vector2(0.096, 0.1), Vector2(0.122, 0.002)]), null, 28)
	var globe := Shapes.sphere(Vector3.ONE * 0.075, null, 16)
	var shades := _row(shade, -drop - 0.235)
	var red := bulb(Color(0.62, 0.12, 0.05, 0.86), 0.5)
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.roughness = 0.12
	shades.material_override = red
	_row(globe, -drop - 0.15).material_override = bulb(Color("ffc67c"), 1.3)
	for i: int in count:
		var x := _x(i)
		tube([Vector3(x, -0.02, 0), Vector3(x, -drop + 0.01, 0)], 0.0035, "#23211f r0.6", still)
		lathe([Vector2(0.026, -0.012), Vector2(0.03, 0.0), Vector2(0.026, 0.02), Vector2(0.008, 0.045), Vector2(0, 0.045)], Vector3(x, -drop, 0), BRASS, still)
	BarMesh.merge(still)
	for side: float in [-1.0, 1.0]: # Two lights stand in for the whole row.
		lights.append(lamp(Vector3(side * length * 0.27, -drop - 0.3, 0), WARM, 1.1, 3.4))
	set_up()


func _x(i: int) -> float:
	return (i - (count - 1) / 2.0) * length / maxi(count - 1, 1)


func _row(mesh: Mesh, y: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_x(i), y, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return node
