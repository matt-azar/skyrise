extends Prop
## Reads what a rock is made of. It needs the rock in hand.

const TAKES := 3.0

var _is_busy := false


func _ready() -> void:
	handle("Measure a rock", Vector3(1.7, 0.6, 0.7), Vector3(0, 1.1, 0.05), _use)


func _use(_player: Player) -> void:
	if _is_busy:
		return
	var rocks := MoonLabRocks.of(self)
	var has := rocks.carried() if rocks != null else ([] as Array[String])
	if has.is_empty():
		Captions.say(self, "The spectrometer needs a rock.")
		return
	_is_busy = true
	sound("switch", Vector3(0, 1.1, 0.3), -8.0)
	sound("moon_lab_print", Vector3(0, 1.1, 0.2), -12.0, 0.8)
	await get_tree().create_timer(TAKES).timeout
	_is_busy = false
	Captions.say(self, "%s: %s." % [rocks.title(has.back()), String(rocks.kinds[has.back()].made_of)])
