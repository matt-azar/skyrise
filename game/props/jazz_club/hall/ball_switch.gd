class_name LullHallBallSwitch
extends Prop
## A three-way switch for the mirror ball: off, turning, and turning with the color wheel.

const GROUP := &"jazz_hall_ball_switch"

var _knob: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	part(LullHallPrint.sheet("knob", Vector2(0.1, 0.1)), Vector3(0, 0.1, 0.0185))
	_knob = pivot(Vector3(0, 0.092, 0.018))
	cylinder(0.02, 0.016, Vector3(0, 0, 0.008), "#e6dabd r0.3", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.024, 0.006), Vector3(0, 0.012, 0.018), "#d9694f r0.4", _knob)
	handle("Turn the mirror ball switch", Vector3(0.16, 0.2, 0.08), Vector3(0, 0.09, 0.03), func(_by: Player) -> void: turn())
	FloorManager.when_complete(point)


func turn() -> void:
	var ball_ := _find()
	if ball_ == null:
		return
	ball_.set_mode(((ball_.mode + 1) % 3) as LullHallBall.Mode)
	sound("jazz_hall_tick", Vector3(0, 0.09, 0), -4.0)
	point()


## Sets the knob to what the ball is doing.
func point() -> void:
	var ball_ := _find()
	if ball_ != null:
		_knob.rotation.z = deg_to_rad([60.0, 0.0, -60.0][ball_.mode])


func _find() -> LullHallBall:
	return get_tree().get_first_node_in_group(LullHallBall.GROUP) as LullHallBall
