extends Prop
## The dish on the ledge outside. The satellite console steers it.

const GROUP := &"tv_dish"

var bearing := 0.0
var height := 40.0

var _turn: Node3D
var _tilt: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	_turn = pivot(Vector3(0, 0.95, 0))
	cylinder(0.12, 0.3, Vector3(0, 0.05, 0), "#5b5e63 r0.5 m0.3", _turn)
	for side: float in [-0.24, 0.24]:
		box(Vector3(0.06, 0.5, 0.16), Vector3(side, 0.36, 0), "#5b5e63 r0.5 m0.3", _turn)
	box(Vector3(0.54, 0.08, 0.16), Vector3(0, 0.16, 0), "#5b5e63 r0.5 m0.3", _turn)
	_tilt = pivot(Vector3(0, 0.55, 0), _turn)
	cylinder(0.05, 0.56, Vector3.ZERO, "#5b5e63 r0.5 m0.3", _tilt).rotation.z = PI / 2.0
	var bowl: Array[Vector2] = []
	for i: int in 11:
		bowl.append(Vector2(0.95 * i / 10.0, 0.3 * pow(i / 10.0, 2.0)))
	bowl.append(Vector2(0.97, 0.3))
	for i: int in 10:
		var back := 1.0 - i / 9.0
		bowl.append(Vector2(0.95 * back, 0.3 * back * back - 0.025))
	bowl.reverse()
	var dish_part := lathe(bowl, Vector3(0, 0, -0.1), "#d9cfb8 r0.5 g0.12", _tilt)
	dish_part.rotation.x = -PI / 2.0
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0 + 0.5), sin(TAU * i / 3.0 + 0.5), 0)
		tube([way * 0.7 + Vector3(0, 0, -0.27), Vector3(0, 0, -0.85)], 0.012, "#5b5e63 r0.4 m0.6", _tilt)
	cylinder(0.05, 0.12, Vector3(0, 0, -0.85), "#c9652a r0.4", _tilt).rotation.x = PI / 2.0
	ball(0.02, Vector3(0, 0, -0.93), "#ff3a24 g3", _tilt)
	_place()


## Degrees east of north, and above the horizon.
func aim(new_bearing: float, new_height: float) -> void:
	bearing = new_bearing
	height = new_height
	_place()


func _place() -> void:
	_turn.rotation.y = -deg_to_rad(bearing)
	_tilt.rotation.x = deg_to_rad(height)
