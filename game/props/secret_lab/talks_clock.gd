extends Prop
## The interview room's clock. It keeps the player's own time.

var _hour: Node3D
var _minute: Node3D
var _left := 0.0


func _ready() -> void:
	part(LabTalksKit.printed_round("clock", 0.302), Vector3(0, 0, 0.042)).visibility_range_end = 14.0
	_hour = pivot(Vector3(0, 0, 0.045))
	part(LabTalksKit.box(Vector3(0.008, 0.09, 0.001), "#17130f r0.5"), Vector3(0, 0.034, 0), _hour)
	_minute = pivot(Vector3(0, 0, 0.0475))
	part(LabTalksKit.box(Vector3(0.0055, 0.135, 0.001), "#17130f r0.5"), Vector3(0, 0.054, 0), _minute)
	handle("Check the time", Vector3(0.34, 0.34, 0.08), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		sound("lab_talks_stopwatch", Vector3.ZERO, -10.0, 0.7)
		var now := Time.get_time_dict_from_system()
		Captions.say(self, "The clock says %d:%02d." % [(int(now.hour) + 11) % 12 + 1, now.minute], 2.0))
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
