extends Prop
## Where children were measured. One name is on it more than all the others.

const INCH := 0.0254
const OTHERS: Array[Array] = [["Walt '26", 39.0], ["Hazel '29", 47.5], ["Stan '31", 52.0], ["June '34", 37.0], ["Norm '40", 49.5], ["Betty '47", 41.0], ["Ray '53", 55.0], ["Carol '58", 36.0]]


func _ready() -> void:
	var art := BowlingAssembly.new()
	art.text("HOW TALL ARE WE?", 0.045, Vector3(0, 1.83, 0.0215), "#a8503f r0.8", "sign")
	for inch: int in range(24, 72):
		var long := 0.09 if inch % 6 == 0 else 0.045
		art.box(Vector3(long, 0.0022, 0.0006), Vector3(-0.165 + long / 2.0, inch * INCH, 0.0205), "#2a3752 r0.8")
		if inch % 6 == 0:
			art.text(str(inch), 0.036, Vector3(-0.05, inch * INCH, 0.0212), "#2a3752 r0.8", "bold")
	for i: int in OTHERS.size():
		_mark(art, String(OTHERS[i][0]), float(OTHERS[i][1]) * INCH, 0.085, (i % 3 - 1) * 2.0)
	var row := 0 # Every summer, one on top of the other
	for year: int in range(24, 62, 2):
		_mark(art, "Ivy '%d" % year, 44.0 * INCH + (row % 5 - 2) * 0.0085, 0.045 + (row / 5) * 0.033, (row % 4 - 1.5) * 3.0, 0.022)
		row += 1
	art.box(Vector3(0.2, 0.002, 0.0008), Vector3(0.05, 44.0 * INCH - 0.027, 0.0206), "#4a4a4c r0.9")
	var marks := part(art.build(), Vector3.ZERO)
	marks.visibility_range_end = 9.0
	var slider := rounded(Vector3(0.36, 0.03, 0.09), 0.006, Vector3(0, 1.62, 0.066), "#7d5a34 r0.7")
	handle("Be measured", Vector3(0.36, 1.5, 0.06), Vector3(0, 1.05, 0.05), func(player: Player) -> void:
		var tall := player.camera.global_position.y - global_position.y + Player.EYE_BELOW_TOP
		sound("pier_story_shutter", slider.position, -10.0)
		create_tween().tween_property(slider, "position:y", clampf(tall, 0.6, 1.86), 0.5).set_trans(Tween.TRANS_SINE)
		var inches := roundi(tall / INCH)
		Captions.say(self, "44 inches. Exactly." if absi(inches - 44) <= 1 else "%d inches. Too tall to be lost." % inches if inches > 50 else "%d inches." % inches))
	PierStoryModels.fade(self, 13.0)


func _mark(art: BowlingAssembly, name_: String, high: float, across: float, lean: float, tall := 0.03) -> void:
	art.text(name_, tall, Vector3(across, high, 0.0214), "#4a4a4c r0.9", "script", Vector3(0, 0, lean))
