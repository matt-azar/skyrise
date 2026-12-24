extends Prop
## A door that is locked, with a sleeper behind it.

var _knocks := 0


func _ready() -> void:
	handle("Try the door", Vector3(0.95, 2.0, 0.08), Vector3(0, 1.0, 0.08), func(_player: Player) -> void:
		_knocks += 1
		if _knocks % 3 == 1:
			sound("moby_inn_latch", Vector3(0.36, 1.0, 0.05), -5.0)
			Captions.say(self, "Bolted, from the inside.")
		elif _knocks % 3 == 2:
			sound("moby_inn_rattle", Vector3(0.36, 1.0, 0.05), -5.0)
			await get_tree().create_timer(0.8, false).timeout
			sound("moby_inn_snore", Vector3(0, 0.8, -0.8), -12.0, 0.85)
		else:
			Captions.say(self, "You knock. The snoring stops, waits for you to go, and goes on."))
