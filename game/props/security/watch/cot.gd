extends Prop
## The watchman's cot. Sit on its edge, or lie down for eleven minutes.

const DREAMS: Array[String] = ["You sleep for eleven minutes. It feels like the right number.", "You dream of a round with seven keys.", "You dream that somebody tucks the blanket in. It is tucked in.", "You dream of this ceiling, from above.", "You don't sleep. Something on the tier below stops walking when you listen."]

var naps := 0

var _station: PropStation
var _asleep := 0


func _ready() -> void:
	remember()
	_station = station("Lie down", "[Esc]  Get up", Vector3(0.5, 0.3, 0.8), Vector3(-0.72, 0.6, 0.02), Vector3(-0.68, 0.72, 0), Vector3(0.9, 1.75, 0.35))
	_station.field_of_view = 70.0
	_station.began.connect(_lie)
	_station.finished.connect(func() -> void: _asleep += 1)


func _lie() -> void:
	sound("creak", Vector3(0, 0.4, 0), -14.0)
	_asleep += 1
	var nap := _asleep
	await get_tree().create_timer(5.0, false).timeout
	if nap == _asleep and _station.in_use():
		Captions.say(self, DREAMS[naps % DREAMS.size()])
		naps += 1


func capture() -> Dictionary:
	return {"naps": naps}


func restore(state: Dictionary) -> void:
	naps = int(state.get("naps", 0))
