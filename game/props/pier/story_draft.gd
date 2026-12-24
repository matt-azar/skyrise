extends Prop
## A broken pane that somebody closed as well as they could. Wind still gets in.
## The origin is on the floor below it, on the wall's face.

var _wind: AudioStreamPlayer3D


func _ready() -> void:
	_wind = loop("loop_pier_story_draft", Vector3(0, 1.4, 0.1), -13.0, 7.0)
	_wind.play(float(hash(global_position) % 70) / 10.0)
	handle("Feel the draft", Vector3(1.6, 1.2, 0.08), Vector3(0, 1.5, 0.05), func(player: Player) -> void:
		var blow := create_tween()
		blow.tween_property(_wind, "volume_db", -4.0, 0.5)
		blow.tween_property(_wind, "volume_db", -13.0, 2.5)
		Captions.say(player, "Salt. This far from any sea." if hash(global_position) % 2 == 0 else "It smells of the sea."))
	PierStoryModels.fade(self, 19.0)
