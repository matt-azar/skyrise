extends Prop
## A brass push on the wall that brings the train to this platform.

@export var stop := "larkspur"

var _knob: Node3D
var _lamp: MeshInstance3D


func _ready() -> void:
	_knob = pivot(Vector3(0, -0.06, 0.05))
	var button := cylinder(0.034, 0.03, Vector3.ZERO, "#8f2018 r0.3", _knob)
	button.rotation.x = PI / 2.0
	_lamp = ball(0.024, Vector3(0, 0.09, 0.045), "#4a3a22 r0.2")
	words("CALL THE CAR", 0.03, Vector3(0, 0.02, 0.041), Color("241a10"), "bold")
	handle("Call the train", Vector3(0.3, 0.42, 0.14), Vector3(0, 0, 0.05), _on_used)


func _on_used(_player: Player) -> void:
	sound("click", Vector3.ZERO, -8.0)
	var push := create_tween()
	push.tween_property(_knob, ^"position:z", 0.03, 0.08)
	push.tween_property(_knob, ^"position:z", 0.05, 0.16)
	var train := SubwayTrain.current
	if train == null:
		return
	if not Basement.of(self).power():
		Captions.say(self, "Nothing. There is no current in the rail.")
		return
	sound("subway_cord", Vector3(0, 0.3, 0), -10.0)
	if train.call_to(StringName(stop)):
		Captions.say(self, "The bell rings twice, far down the track. It is coming.")
		_lamp.material_override = Blocks.material("#ffd070 r0.2 g4")
		await train.stopped
		if is_inside_tree():
			_lamp.material_override = null
	else:
		Captions.say(self, "It is already here.")
	fact("subway_call_button")
