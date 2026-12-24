extends Prop
## A speaking tube from the belfry to the ringing room, for asking somebody to ring while
## one watches the bells, and the board beside it that says how they stand.

var _sign: Label3D


func _ready() -> void:
	handle("Call down the tube", Vector3(0.2, 0.24, 0.2), Vector3(0, 1.36, 0.06), _call_down)
	_sign = words("", 0.07, Vector3(0, 1.72, 0.032), Color("e8dcbd"), "serif_bold")
	var timer := Timer.new()
	timer.wait_time = 0.6
	timer.autostart = true
	timer.timeout.connect(_show)
	add_child(timer)
	_show()


func _call_down(_player: Player) -> void:
	sound("cathedral_bells_tube", Vector3(0, 1.36, 0.1), -8.0)
	var ring := CathedralBellsRing.of(self)
	if ring == null:
		return
	if ring.is_ringing():
		Captions.say(self, "\"That will do, thank you.\"")
	else:
		Captions.say(self, "\"Whenever you are ready.\"  Somebody taps twice on the tube.")
	ring.ask()


func _show() -> void:
	var ring := CathedralBellsRing.of(self)
	_sign.text = "BELLS UP\nStand clear" if ring != null and (ring.up or ring.is_ringing()) else "BELLS DOWN"
