extends LullBackProp
## The star's chaise, to lie down on.

var _station: PropStation


func _ready() -> void:
	_station = station("Lie down", "[Esc]  Get up", Vector3(1.0, 0.3, 0.7), Vector3(-0.3, 0.55, 0), Vector3(-0.55, 0.86, 0.05), Vector3(1.6, 1.75, 0.5))
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void: sound("hotel_coat", Vector3(0, 0.5, 0), -8.0))
