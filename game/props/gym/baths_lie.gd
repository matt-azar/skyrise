extends Prop
## A padded table to lie on and look at the ceiling.

var _bed: PropStation


func _ready() -> void:
	_bed = station("Lie down", "[Esc]  Get up", Vector3(1.8, 0.24, 0.66), Vector3(0, 0.76, 0), Vector3(0.72, 0.98, 0), Vector3(0.2, 3.7, 0))
	_bed.field_of_view = 80.0
	_bed.began.connect(func() -> void:
		sound("creak", Vector3(0, 0.6, 0), -16.0)
		Captions.say(self, GymBaths.data().says.massage))
