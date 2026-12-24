extends Prop
## Old reels on open shelves. Any one of them can be pulled out and read.

@export var sign_text := ""


func _ready() -> void:
	if not sign_text.is_empty():
		var deep := 0.364 if name.contains("Row") else 0.184
		for side: float in [1.0, -1.0] if deep > 0.3 else [1.0]:
			var label := words(sign_text, 0.055, Vector3(0, 2.355, side * (deep + 0.013)), Color("e0a040"), "sign")
			label.rotation.y = 0.0 if side > 0.0 else PI
			label.visibility_range_end = 14.0
	var is_trolley := sign_text.is_empty() # Or the sorting table.
	var size := Vector3(0.52, 0.75, 0.82) if name.contains("Trolley") else Vector3(1.5, 0.4, 0.7) if is_trolley else Vector3(1.9, 2.1, 0.76 if name.contains("Row") else 0.4)
	handle("Read a label", size, Vector3(0, 0.6 if name.contains("Trolley") else 0.98 if is_trolley else 1.2, 0), func(_player: Player) -> void:
		var labels: Array = SecurityTapes.data()["returns" if is_trolley else "labels"]
		sound("security_tapes_slide", Vector3(0, 1.3, 0), -10.0, randf_range(0.9, 1.1))
		Captions.say(self, String(labels.pick_random()))).name = "Labels"
