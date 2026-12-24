extends Prop
## Brutus' writing table, under the window where the letters came in. The comparing of
## hands happens on its slope.

var letters: RomeBrutusLetters

var _voice: Voice


func _ready() -> void:
	letters = RomeBrutusLetters.new()
	letters.name = "Station"
	letters.position = Vector3(0, 0.935, 0.04)
	letters.rotation.x = deg_to_rad(-68.0)
	add_child(letters)
	_voice = Voice.add_to(self, Vector3(0, 1.2, -0.4), -3.0)
	letters.sheet.sounded.connect(func(id: String, volume_db: float, pitch: float) -> void: sound(id, letters.position, volume_db, pitch))
	letters.sheet.solved.connect(func() -> void:
		_voice.speak("rome_brutus/hands")
		var rome := Rome.of(self)
		if rome != null:
			rome.memory["brutus_letters"] = true
			rome.tell(&"brutus_letters")
		await _voice.said
		Rome.play(self, "2.1"))
	remember()


func capture() -> Dictionary:
	return letters.sheet.capture()


func restore(state: Dictionary) -> void:
	letters.sheet.restore(state)
	if letters.player == null:
		letters.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
