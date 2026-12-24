extends Prop
## The singer's microphone. It is on.

const SAID: PackedStringArray = ["It is on.", "", "The room waits.", "", "Somewhere, a chair is pulled closer."]

var _times := 0


func _ready() -> void:
	words("EVENHOLM", 0.014, Vector3(0, 1.375, 0.056), Color("e8d29a"), "deco")
	handle("Tap the microphone", Vector3(0.18, 0.26, 0.18), Vector3(0, 1.43, 0), func(_player: Player) -> void:
		sound("hotel_microphone", Vector3(0, 1.4, 0), 0.0, randf_range(0.94, 1.04))
		var line := SAID[_times % SAID.size()]
		_times += 1
		if not line.is_empty():
			Captions.say(self, line))
