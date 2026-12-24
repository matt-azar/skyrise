extends Prop
## The nurse's cot. Lie down until you feel better.

const LINES: Array[String] = ["The ceiling has 2,704 holes. Someone wrote the number up there.", "You can hear the clock. It has slowed down for you.", "You feel better. You felt fine before."]

var _station: PropStation
var _lain := 0.0
var _said := 0


func _ready() -> void:
	set_process(false)
	_station = station("Lie down", "[Esc]  Get up", Vector3(0.7, 0.5, 1.8), Vector3(0, 0.3, 0), Vector3(0, 0.72, -0.55), Vector3(0, 3.0, 0.5))
	_station.began.connect(func() -> void:
		sound("school_cot", Vector3(0, 0.4, 0), -8.0)
		_lain = 0.0
		_said = 0
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		sound("school_cot", Vector3(0, 0.4, 0), -11.0, 1.15))


func _process(delta: float) -> void:
	_lain += delta
	if _said < LINES.size() and _lain > 3.0 + _said * 7.0:
		Captions.say(self, LINES[_said])
		_said += 1
