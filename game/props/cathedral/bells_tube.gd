extends Prop
## A speaking tube on the belfry's wall, down to the ringing room: for asking the band to ring
## while one watches the bells.


func _ready() -> void:
	words("RINGING ROOM", 0.026, Vector3(0, 1.62, 0.031), Color("1d1a18"), "serif_bold").visibility_range_end = 9.0
	handle("Call down to the ringing room", Vector3(0.26, 0.4, 0.2), Vector3(0, 1.45, 0.08), _call_down)


func _call_down(_player: Player) -> void:
	sound("cathedral_bells_tube", Vector3(0, 1.36, 0.1), -8.0)
	var ring := CathedralBellsRing.of(self)
	if ring == null:
		return
	if ring.is_ringing():
		Captions.say(self, "You ask for the bells to be stopped.")
	else:
		Captions.say(self, "You ask for the bells to be rung.")
	ring.ask()
