extends HauntedSleep
## Faces in the wallpaper, for the spirit lantern.

func _ready() -> void:
	var sheet := drawn(DRAWN + "faces.png", Vector2(1.95, 1.95), Vector3(0, 0, 0.004), self, true)
	HauntedVeil.over(sheet, 4.6)
