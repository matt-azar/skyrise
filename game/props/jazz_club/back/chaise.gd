extends LullBackProp
## The star's chaise. Lie down and the room goes quiet; somewhere the band tunes to nobody.

var _station: PropStation
var _visit := 0


func _ready() -> void:
	_station = station("Lie down for five minutes", "[Esc]  Get up", Vector3(1.0, 0.3, 0.7), Vector3(-0.3, 0.55, 0), Vector3(-0.55, 0.86, 0.05), Vector3(1.6, 1.75, 0.5))
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void:
		_visit += 1
		var visit := _visit
		sound("hotel_coat", Vector3(0, 0.5, 0), -8.0)
		for line: String in ["Eighteen years of singers have looked at this ceiling.", "There’s a stain shaped like Florida. It has moved a little since 1938.", "Five minutes, they say, and knock. Nobody knocks."]:
			await after(3.5)
			if visit != _visit or not _station.in_use():
				return
			say(line)
			await after(4.0))
	_station.finished.connect(func() -> void: _visit += 1)
