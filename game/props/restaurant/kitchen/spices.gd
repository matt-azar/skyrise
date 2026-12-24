extends Prop
## The spice shelf. Every jar can be opened and smelled. The words are in
## data/restaurant/kitchen_spices.json.


func _ready() -> void:
	var spices: Array = Building.read_json("res://data/restaurant/kitchen_spices.json").spices
	for i: int in spices.size():
		_add(spices[i], Vector3(-0.63 + (i % 7) * 0.21, 1.65 if i < 7 else 1.33, 0.08), i)
	Blocks.light_from_probes(self)


func _add(spice: Dictionary, at: Vector3, i: int) -> void:
	part(RestKitchen.kept("spice_jar", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.05, 0, 0.054, 0.008, 0.054, 0.13, 0.044, 0.145, 0.044, 0.15], "#dcebe4 r0.05 a0.28", 18), Vector3.ZERO], [RestKitchen.turned([0.0555, 0.03, 0.0555, 0.075], RestKitchen.CREAM, 18), Vector3.ZERO]])), at)
	part(RestKitchen.turned([0, 0.004, 0.047, 0.004, 0.05, 0.01, 0.05, 0.105, 0.03, 0.113, 0, 0.11], spice.color, 16), at)
	var lid := part(RestKitchen.kept("spice_lid", func() -> Mesh:
		return RestKitchen.turned([0, 0, 0.047, 0, 0.05, 0.004, 0.047, 0.018, 0.02, 0.026, 0.01, 0.03, 0.014, 0.042, 0, 0.046], RestKitchen.BRASS, 18)), at + Vector3(0, 0.148, 0))
	var label := words(String(spice.name).replace("The unmarked jar", "").replace(" ", "\n"), 0.0165, at + Vector3(0, 0.052, 0.0565), Color("2a1c14"), "serif")
	label.line_spacing = -14.0
	label.visibility_range_end = 4.5
	var use := handle("Smell " + ("the unmarked jar" if i == 13 else "the " + String(spice.name).to_lower()), Vector3(0.18, 0.2, 0.14), at + Vector3(0, 0.1, 0.01), func(_player: Player) -> void: pass)
	use.used.connect(func(_player: Player) -> void:
		if lid.position.y > at.y + 0.15:
			return
		sound("hotel_clink", at, -16.0, 1.2)
		Captions.say(self, spice.smell, 4.5)
		var lift := create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(lid, "position", at + Vector3(0.03, 0.21, 0.05), 0.25)
		lift.parallel().tween_property(lid, "rotation:z", -0.6, 0.25)
		lift.tween_interval(1.6)
		lift.tween_property(lid, "rotation:z", 0.0, 0.25)
		lift.parallel().tween_property(lid, "position", at + Vector3(0, 0.148, 0), 0.25)
		lift.tween_callback(func() -> void: sound("hotel_clink", at, -20.0, 0.9)))
