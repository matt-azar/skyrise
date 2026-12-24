extends Prop
## A club clock: white face, orange second hand. It keeps the real time.

const SEEN := 22.0

var _hands: Array[Node3D] = []


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in 12:
		var way := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0)
		made.box(Vector3(0.014 if i % 3 == 0 else 0.007, 0.036 if i % 3 == 0 else 0.022, 0.001), way * 0.158 + Vector3(0, 0, 0.0365), GymClub.INK, Vector3(0, 0, -30.0 * i))
	made.text("LAPWING", 0.026, Vector3(0, 0.07, 0.0365), GymClub.COBALT, "round")
	part(made.build(), Vector3.ZERO)
	for i: int in 3:
		var hand := pivot(Vector3(0, 0, 0.039 + i * 0.002))
		var long: float = [0.095, 0.145, 0.15][i]
		rounded(Vector3([0.014, 0.01, 0.0035][i], long + 0.03, 0.0015), 0.0007, Vector3(0, long / 2.0 - 0.015, 0), GymClub.ORANGE if i == 2 else GymClub.INK, hand)
		_hands.append(hand)
	var hub := cylinder(0.012, 0.004, Vector3(0, 0, 0.0445), GymClub.ORANGE)
	hub.rotation.x = PI / 2.0
	var second := Timer.new()
	second.wait_time = 1.0
	second.autostart = true
	second.timeout.connect(_tick)
	add_child(second)
	_turn()


func _tick() -> void:
	var away := GymReception.distance(self)
	if away < SEEN:
		_turn()
	if away < 3.5:
		sound("clock_tick", Vector3.ZERO, -24.0)


func _turn() -> void:
	var now := Time.get_time_dict_from_system()
	var minutes := float(now.minute) + float(now.second) / 60.0
	_hands[0].rotation.z = -TAU * (fmod(float(now.hour), 12.0) + minutes / 60.0) / 12.0
	_hands[1].rotation.z = -TAU * minutes / 60.0
	_hands[2].rotation.z = -TAU * float(now.second) / 60.0
