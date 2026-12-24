extends HauntedAtticProp
## Put an ear to the chimney and hear the house, all the way down. Under green
## light the bricks show a tally.

var _voice: Voice
var _next := 0


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0), 2.0)
	handle("Listen at the chimney", Vector3(1.3, 0.8, 0.86), Vector3(0, 1.45, 0), func(_by: Player) -> void:
		if _voice.is_speaking():
			return
		sound("hotel_wind", Vector3(0, 1.4, 0), -20.0, 0.7)
		_next = _next % 4 + 1
		_voice.speak("haunted_attic/chimney_%d" % _next))
	var tally := pivot(Vector3(0, 1.3, 0.405))
	for row: int in 4:
		for i: int in 5:
			var mark := words("IIII", 0.12, Vector3(-0.42 + i * 0.2, 0.34 - row * 0.17, 0), Color("b8ffd8"), "hand", tally)
			var stroke := words("/", 0.15, Vector3(-0.42 + i * 0.2, 0.34 - row * 0.17, 0.001), Color("b8ffd8"), "hand", tally)
			mark.rotation.z = sin(row * 5.0 + i) * 0.06
			stroke.rotation.z = -0.9
	words("floors, so far", 0.11, Vector3(0.1, -0.42, 0), Color("b8ffd8"), "hand", tally)
	HauntedVeil.over(tally)
