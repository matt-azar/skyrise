extends Prop
## The interview room's clock. It keeps the player's own time, and has one line about it.

var _hour: Node3D
var _minute: Node3D
var _left := 0.0


func _ready() -> void:
	part(LabTalksKit.printed("clock", 0.215), Vector3(0, 0, 0.0445)).visibility_range_end = 14.0
	_hour = pivot(Vector3(0, 0, 0.047))
	part(LabTalksKit.box(Vector3(0.007, 0.066, 0.001), "#17130f r0.5"), Vector3(0, 0.026, 0), _hour)
	_minute = pivot(Vector3(0, 0, 0.049))
	part(LabTalksKit.box(Vector3(0.005, 0.098, 0.001), "#17130f r0.5"), Vector3(0, 0.04, 0), _minute)
	handle("Check the time", Vector3(0.34, 0.34, 0.08), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		sound("lab_talks_stopwatch", Vector3.ZERO, -10.0, 0.7)
		var interview := LabTalksInterview.of(self)
		if interview == null or not interview.aside("clock"):
			Captions.say(self, "It's right.", 1.5))
	_set_hands()


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = 5.0
		if LabTalksKit.distance(self) < 9.0:
			_set_hands()


func _set_hands() -> void:
	var now := Time.get_time_dict_from_system()
	var minutes := float(now.minute) + float(now.second) / 60.0
	_minute.rotation.z = -TAU * minutes / 60.0
	_hour.rotation.z = -TAU * (float(int(now.hour) % 12) + minutes / 60.0) / 12.0
