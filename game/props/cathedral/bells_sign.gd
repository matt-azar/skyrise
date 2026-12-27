class_name CathedralBellsSign
extends Prop
## The board on the bell frame's rail that says how the bells stand. The origin is its middle,
## and it faces +Z.

var _state: Label3D
var _advice: Label3D


func _ready() -> void:
	_state = words("", 0.07, Vector3(0, 0.05, 0.016), Color("e8dcbd"), "serif_bold")
	_advice = words("", 0.046, Vector3(0, -0.075, 0.016), Color("e8dcbd"), "serif")
	for label: Label3D in [_state, _advice]:
		label.visibility_range_end = 20.0
	var timer := Timer.new()
	timer.wait_time = 0.6
	timer.autostart = true
	timer.timeout.connect(_show)
	add_child(timer)
	_show()


func _show() -> void:
	var ring := CathedralBellsRing.of(self)
	var up := ring != null and (ring.up or ring.is_ringing())
	_state.text = "THE BELLS ARE UP" if up else "THE BELLS ARE DOWN"
	_advice.text = "Stay outside the rail." if up else "They may be rung at any time."
