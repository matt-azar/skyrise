class_name DinerYardLadder
extends Prop
## The step ladder the sky was painted from. From the top step one can see what was
## left on the highest shelf.

## What to look at from the top, from the ladder's origin.
@export var focus := Vector3(0, 2.4, -1.5)

var _rungs := 0.0


func _ready() -> void:
	var up := PierSeat.add(self, "Climb the ladder", "[Esc]  Climb down", Vector3(0.46, 1.3, 0.3), Vector3(0, 0.8, 0.2), self, Vector3(0, 1.67, 0.5))
	up.began.connect(func() -> void:
		_rungs = 0.0
		var climb := create_tween()
		climb.tween_method(func(share: float) -> void:
			if int(share * 4.0) > int(_rungs * 4.0):
				sound("diner_yard_knob", Vector3(0, share, 0.2), -10.0, 0.6)
			_rungs = share
			up.view.position = Vector3(0, 1.67, 0.5).lerp(Vector3(0, 2.62, 0.02), share), 0.0, 1.0, 1.5))
