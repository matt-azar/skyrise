extends Prop
## Gaspard's shelf of jars. Lift a lid and smell.

const JARS: Array[Array] = [
	["Bay", "#5c6b3a", "Bay leaves. Sunday, somewhere with a garden."], ["Juniper", "#262a44", "Juniper. A forest that somebody has just left."],
	["Capers", "#6b7440", "Capers in salt. They look back."], ["Dill", "#7d8f4a", "Dill and vinegar. Your eyes open a little wider."],
	["Anchovy", "#7a5a44", "Anchovies. A harbor at low tide, in August."], ["Mustard", "#c2982f", "Mustard. You can feel it in your ears."],
	["Rope", "#b39a6a", "Old rope and tar. He keeps it for the smell."], ["Nothing", "#3a3f42", "Nothing at all. It is a very clean smell."],
]


func _ready() -> void:
	for i: int in JARS.size():
		_build_jar(i)
		if i == 3:
			await FloorManager.breathe(self)
	Blocks.light_from_probes(self)


func _build_jar(i: int) -> void:
	var jar := pivot(Vector3(-0.54 + (i % 4) * 0.36, 1.235 if i < 4 else 1.625, 0.0))
	var wide := 0.07 + 0.012 * ((i * 3) % 4) / 3.0
	var tall := 0.17 + 0.03 * ((i * 5) % 3) / 2.0
	lathe([Vector2(0, 0), Vector2(wide * 0.92, 0), Vector2(wide, 0.012), Vector2(wide, tall * 0.85), Vector2(wide * 0.82, tall), Vector2(wide * 0.78, tall), Vector2(wide * 0.94, tall * 0.84), Vector2(wide * 0.94, 0.014), Vector2(0, 0.01)], Vector3.ZERO, "#cfe4da r0.05 a0.13", jar)
	if i < 7:
		cylinder(wide * 0.92, tall * (0.55 + 0.05 * (i % 3)), Vector3(0, 0.014 + tall * (0.55 + 0.05 * (i % 3)) / 2.0, 0), String(JARS[i][1]) + " r0.85", jar)
	var lid := pivot(Vector3(0, tall, 0), jar)
	lathe([Vector2(0, -0.02), Vector2(wide * 0.74, -0.02), Vector2(wide * 0.76, 0.0), Vector2(wide * 0.9, 0.003), Vector2(wide * 0.86, 0.018), Vector2(0.016, 0.026), Vector2(0.022, 0.044), Vector2(0, 0.052)], Vector3.ZERO, "#14565c r0.25", lid)
	var label := box(Vector3(0.095, 0.048, 0.002), Vector3(0, tall * 0.42, wide + 0.001), "#efe6cf r0.8", jar)
	label.name = "Label"
	words(JARS[i][0], 0.028, Vector3(0, tall * 0.42, wide + 0.0035), Color("23404a"), "hand", jar).visibility_range_end = 6.0
	var busy := [false]
	handle("Smell the jar marked " + String(JARS[i][0]), Vector3(wide * 2.1, tall + 0.06, wide * 2.2), Vector3(0, tall / 2.0 + 0.02, 0), func(_player: Player) -> void:
		if busy[0]:
			return
		busy[0] = true
		sound("hotel_china", jar.position, -16.0, 1.1)
		var tween := create_tween()
		tween.tween_property(lid, "position", Vector3(0.035, tall + 0.075, 0.03), 0.25).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(lid, "rotation:z", -0.5, 0.25)
		tween.tween_callback(func() -> void: Captions.say(self, JARS[i][2]))
		tween.tween_interval(1.8)
		tween.tween_property(lid, "position", Vector3(0, tall, 0), 0.25).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(lid, "rotation:z", 0.0, 0.25)
		tween.tween_callback(func() -> void:
			busy[0] = false
			sound("hotel_china", jar.position, -20.0, 0.9)), jar)
