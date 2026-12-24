extends HauntedAtticProp
## The sitter's chair, and behind it the iron clamp that kept heads still.

var _arms: Array[Node3D] = []


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var arm := pivot(Vector3(0, 1.2, -0.4))
		tube([Vector3.ZERO, Vector3(side * 0.12, 0.02, 0.04), Vector3(side * 0.13, 0.03, 0.14), Vector3(side * 0.08, 0.03, 0.2)], 0.008, "haunted_iron", arm)
		ball(0.02, Vector3(side * 0.075, 0.03, 0.2), "#3a2416 r0.7", arm)
		_arms.append(arm)
	handle("Close the head clamp", Vector3(0.34, 0.3, 0.3), Vector3(0, 1.24, -0.36), func(_by: Player) -> void:
		sound("haunted_attic_crank", Vector3(0, 1.2, -0.4), -10.0)
		Captions.say(self, "The clamp is set for somebody short.")
		var squeeze := create_tween().set_trans(Tween.TRANS_SINE)
		for i: int in 2:
			squeeze.parallel().tween_property(_arms[i], ^"rotation:y", 0.3 * (1.0 - 2.0 * i), 0.7)
		squeeze.tween_interval(1.6)
		for i: int in 2:
			squeeze.parallel().tween_property(_arms[i], ^"rotation:y", 0.0, 0.9))
