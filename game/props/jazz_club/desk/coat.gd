class_name LullDeskCoat
extends Prop
## Vane's coat, and what is in its pockets.

var _next := 0


func _ready() -> void:
	handle("Go through the pockets", Vector3(0.4, 0.75, 0.4), Vector3(0.147, 1.12, 0.06), func(_by: Player) -> void:
		var found: Array = Building.read_json(LullDeskTable.WORDS).pockets
		sound("jazz_desk_crumple", Vector3(0.15, 1.0, 0.1), -20.0, 0.7)
		Captions.say(self, String(found[_next % found.size()]))
		_next += 1)
