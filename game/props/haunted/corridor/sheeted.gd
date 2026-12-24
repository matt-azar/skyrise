class_name HauntedSheeted
extends Prop
## Something tall under a dust sheet. It is a hat stand. It turns to face the
## stairs when nobody looks, as hat stands will.


func _ready() -> void:
	handle("Lift the sheet", Vector3(0.6, 1.5, 0.6), Vector3(0, 0.9, 0), _on_used)
	HauntedHouse.behind_back(self, 14.0, Vector3(0, 1, 0), func() -> void:
		var house := HauntedHouse.of(self)
		var away := house.player().global_position - global_position
		if away.length() > 2.0 and away.length() < 14.0:
			global_rotation.y = atan2(away.x, away.z))


func _on_used(_player: Player) -> void:
	sound("rustle", Vector3(0, 1.2, 0), -8.0, 0.7)
	Captions.say(self, ["It is a hat stand.", "Still a hat stand.", "It would like to be left as a hat stand."].pick_random())
