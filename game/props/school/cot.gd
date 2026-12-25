extends Prop
## The nurse's cot, to lie down on.

var _station: PropStation


func _ready() -> void:
	_station = station("Lie down", "[Esc]  Get up", Vector3(0.7, 0.5, 1.8), Vector3(0, 0.3, 0), Vector3(0, 0.72, -0.55), Vector3(0, 3.0, 0.5))
	_station.began.connect(func() -> void: sound("school_cot", Vector3(0, 0.4, 0), -8.0))
	_station.finished.connect(func() -> void: sound("school_cot", Vector3(0, 0.4, 0), -11.0, 1.15))
