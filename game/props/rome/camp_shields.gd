class_name RomeCampShields
extends Prop
## Four shields and six spears, stacked for the night. A shield is a drum too.

var _knocks := 0


func _ready() -> void:
	handle("Knock on a shield", Vector3(1.2, 1.0, 1.2), Vector3(0, 0.55, 0), func(player: Player) -> void:
		_knocks += 1
		var side := to_local(player.global_position).normalized() * 0.5
		sound("rome_camp_knock_shield", Vector3(side.x, 0.6, side.z), 0.0, [1.0, 1.12, 0.94, 1.06][_knocks % 4])
		if _knocks == 5:
			Captions.say(self, "Somewhere in the dark, somebody knocks back.")
			_answer())


func _answer() -> void:
	for i: int in 3:
		await get_tree().create_timer([0.9, 0.35, 0.35][i], false).timeout
		sound("rome_camp_knock_shield", Vector3(0, 1, 11), -8.0, 0.86)
