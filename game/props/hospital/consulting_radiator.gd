extends HospitalConsultingProp
## A radiator with a valve. Turning it off makes no difference to anybody.

var _wheel: Node3D
var _turned := false


func _ready() -> void:
	_wheel = pivot(Vector3(0.67, 0.33, 0))
	var made := BowlingAssembly.new()
	var ring: Array[Vector3] = []
	for i: int in 17:
		ring.append(Vector3(cos(TAU * i / 16.0) * 0.032, 0.012, sin(TAU * i / 16.0) * 0.032))
	made.tube(ring, 0.006, COBALT, 7)
	for turn: float in [0.0, 60.0, 120.0]:
		made.box(Vector3(0.062, 0.006, 0.006), Vector3(0, 0.012, 0), COBALT, Vector3(0, turn, 0))
	part(made.build(), Vector3.ZERO, _wheel)
	handle("Turn the valve", Vector3(0.14, 0.16, 0.16), Vector3(0.67, 0.33, 0.02), func(_player: Player) -> void:
		_turned = not _turned
		sound("hospital_consulting_beam", Vector3(0, 0.4, 0), -12.0, 0.7)
		create_tween().tween_property(_wheel, ^"rotation:y", 2.6 if _turned else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		Captions.say(self, "It knocks twice, and stays exactly as warm." if _turned else "It knocks once. Thank you, it says."))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_pipes", "Hot water, telling the floor below about the floor above.")
