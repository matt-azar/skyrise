extends HospitalConsultingProp
## The examination couch. There is something to read on the ceiling.

var _station: PropStation


func _ready() -> void:
	_station = station("Lie down", "[Esc]  Get up", Vector3(1.9, 0.3, 0.66), Vector3(0, 0.76, 0.02), Vector3(0.62, 0.98, 0), Vector3(-0.05, 3.5, 0))
	_station.field_of_view = 40.0
	_station.began.connect(func() -> void:
		_round += 1
		sound("rustle", Vector3(0, 0.7, 0), -10.0)
		if await still_here(3.0):
			say("couch"))
	_station.finished.connect(func() -> void:
		_round += 1
		sound("creak", Vector3(0, 0.6, 0), -18.0))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_wood", "Horsehair and springs. Many people have sighed here.")
