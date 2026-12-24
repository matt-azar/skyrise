extends HauntedSleep
## Faces in the wallpaper, for the spirit lantern. All of them are asleep but one.

func _ready() -> void:
	var sheet := drawn(DRAWN + "faces.png", Vector2(1.95, 1.95), Vector3(0, 0, 0.004), self, true)
	HauntedVeil.over(sheet, 4.6).seen.connect(func() -> void:
		Captions.say(self, "It was never a pattern of lilies."))
