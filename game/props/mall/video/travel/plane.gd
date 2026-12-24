extends "res://game/props/mall/video/shop.gd"
## A model airplane on a wire from the ceiling. A push sets it flying in a circle.

@export var wire := 0.9
@export var circle := 0.5

var _arm: Node3D
var _speed := 0.25


func _ready() -> void:
	_arm = pivot(Vector3.ZERO)
	var plane := pivot(Vector3(circle, 0, 0), _arm)
	plane.rotation = Vector3(0.05, 0, -0.22)
	tube([Vector3(0, wire, 0), Vector3(circle, 0.09, 0)], 0.002, "chrome", _arm)
	var hull := lathe([Vector2(0, 0), Vector2(0.035, 0.05), Vector2(0.07, 0.2), Vector2(0.078, 0.34), Vector2(0.078, 0.72), Vector2(0.05, 0.95), Vector2(0.012, 1.12), Vector2(0, 1.13)], Vector3(0, 0, -0.55), "#f4ecd8 r0.25", plane)
	hull.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		part(Shapes.prism(PackedVector2Array([Vector2(0, -0.12), Vector2(side * 0.62, 0.12), Vector2(side * 0.62, 0.19), Vector2(0, 0.12)]), 0.014, Blocks.material("#e8dcc4 r0.3")), Vector3(0, -0.02, 0), plane).rotation.x = PI / 2.0
		part(Shapes.prism(PackedVector2Array([Vector2(0, -0.03), Vector2(side * 0.22, 0.07), Vector2(side * 0.22, 0.11), Vector2(0, 0.07)]), 0.01, Blocks.material("#e8dcc4 r0.3")), Vector3(0, 0.03, 0.44), plane).rotation.x = PI / 2.0
		var pod := cylinder(0.034, 0.16, Vector3(side * 0.24, -0.065, -0.02), "#1f8a86 r0.3", plane)
		pod.rotation.x = PI / 2.0
	var fin := part(Shapes.prism(PackedVector2Array([Vector2(-0.52, 0.03), Vector2(-0.36, 0.03), Vector2(-0.5, 0.26), Vector2(-0.58, 0.26)]), 0.012, Blocks.material("#c84a78 r0.3")), Vector3.ZERO, plane)
	fin.rotation.y = PI / 2.0
	boxes([[Vector3(0.159, 0.012, 0.7), Vector3(0, 0.012, 0), "#1f8a86 r0.3"]], plane)
	weld(plane)
	handle("Push the airplane", Vector3(circle * 2 + 1.0, 0.5, circle * 2 + 1.0), Vector3.ZERO, func(_player: Player) -> void:
		_speed = 1.6
		sound("mall_v_whoosh", Vector3.ZERO, -8.0))


func _process(delta: float) -> void:
	if not is_near(14.0):
		return
	_speed = lerpf(_speed, 0.25, 1.0 - exp(-0.25 * delta))
	_arm.rotation.y += _speed * delta
	_arm.rotation.x = 0.03 * sin(_arm.rotation.y * 2.0)
