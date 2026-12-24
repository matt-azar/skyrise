extends Prop
## A small engine under glass. It only turns while the halls are dark.

var _wheel: Node3D
var _rod: Node3D
var _basement: Basement
var _speed := 0.0


func _ready() -> void:
	_basement = Basement.of(self)
	_wheel = pivot(Vector3(-0.25, 1.04, 0.05))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.14, -0.025), Vector2(0.17, -0.025), Vector2(0.17, 0.025), Vector2(0.14, 0.025), Vector2(0.14, -0.025)], Vector3.ZERO, "#8a2d1c r0.4", Vector3(90, 0, 0))
	for i: int in 3:
		made.box(Vector3(0.3, 0.018, 0.018), Vector3.ZERO, PlantKit.BRASS, Vector3(0, 0, i * 60))
	made.cylinder(0.02, 0.09, Vector3.ZERO, PlantKit.STEEL, Vector3(90, 0, 0))
	made.cylinder(0.01, 0.05, Vector3(0.07, 0, 0.045), PlantKit.STEEL, Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO, _wheel).visibility_range_end = 18.0
	_rod = pivot(Vector3.ZERO)
	part(Blocks.box_mesh(Vector3(0.34, 0.014, 0.01), PlantKit.STEEL), Vector3(0.17, 0, 0), _rod).visibility_range_end = 18.0
	_place()


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 0.0 if _basement.power() else 1.0, delta * 0.3)
	if _speed > 0.0 and PlantKit.is_near(self, 14.0):
		_wheel.rotate_z(-delta * 7.0 * _speed)
		_place()


func _place() -> void:
	var angle := _wheel.rotation.z
	var pin := _wheel.position + Vector3(cos(angle) * 0.07, sin(angle) * 0.07, 0.065)
	_rod.position = pin
	_rod.rotation.z = asin(clampf((1.04 - pin.y) / 0.34, -1.0, 1.0))
