extends HauntedProp
## The coffin maker's tools on their hooks. The origin is the middle of the board.

const STEEL := "haunted_silver"
const GRIP := "#5b3a22 r0.6"
const SAYS: Array[String] = ["The teeth are sharp. Somebody has been at them this week.", "The grip is warm.", "It lands exactly on seventy-two inches.", "It fits your hand better than it should.", "Its hook is empty. The outline has your initials."]


func _ready() -> void:
	var saw := _hang(Vector3(-0.62, 0.17, 0.045))
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.03, -0.12), Vector2(0.05, -0.12), Vector2(0.02, -0.62), Vector2(-0.03, -0.62)]), 0.003, Blocks.material(STEEL)), Vector3.ZERO, saw)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.05, 0.02), Vector2(0.05, 0.02), Vector2(0.075, -0.06), Vector2(0.055, -0.14), Vector2(-0.045, -0.14), Vector2(-0.065, -0.05)]), 0.022, Blocks.material(GRIP)), Vector3.ZERO, saw)
	_use(saw, Vector3(0.18, 0.66, 0.06), Vector3(0, -0.3, 0), "Take down the saw", 0, "haunted_trade_plane", 1.5)
	var brace := _hang(Vector3(-0.28, 0.17, 0.06))
	tube([Vector3(0, 0, 0), Vector3(0, -0.1, 0), Vector3(0.07, -0.13, 0), Vector3(0.07, -0.25, 0), Vector3(0, -0.28, 0), Vector3(0, -0.4, 0)], 0.008, STEEL, brace)
	lathe([Vector2(0, 0), Vector2(0.035, 0.01), Vector2(0.03, 0.03), Vector2(0, 0.04)], Vector3.ZERO, GRIP, brace)
	cylinder(0.016, 0.09, Vector3(0.07, -0.19, 0), GRIP, brace)
	tube([Vector3(0, -0.4, 0), Vector3(0.004, -0.46, 0), Vector3(-0.004, -0.5, 0), Vector3(0, -0.54, 0)], 0.005, STEEL, brace)
	_use(brace, Vector3(0.2, 0.58, 0.08), Vector3(0.03, -0.25, 0), "Turn the brace", 1, "museum_lab_scrape", 0.9)
	var rule := _hang(Vector3(0.02, 0.17, 0.045))
	rounded(Vector3(0.035, 0.56, 0.006), 0.002, Vector3(0, -0.28, 0), "#c9a45c r0.6", rule)
	for i: int in 14:
		box(Vector3(0.018 if i % 2 else 0.028, 0.002, 0.001), Vector3(-0.003, -0.02 - i * 0.04, 0.0035), "#1c1410 r0.9", rule)
	_use(rule, Vector3(0.12, 0.58, 0.05), Vector3(0, -0.28, 0), "Unfold the rule", 2, "haunted_trade_slot", 1.3)
	var mallet := _hang(Vector3(0.32, 0.17, 0.06))
	lathe([Vector2(0, -0.16), Vector2(0.05, -0.15), Vector2(0.06, -0.04), Vector2(0.05, 0.0), Vector2(0, 0.01)], Vector3(0, 0, 0), "#8d6a44 r0.7", mallet)
	cylinder(0.013, 0.24, Vector3(0, -0.27, 0), GRIP, mallet)
	_use(mallet, Vector3(0.14, 0.42, 0.12), Vector3(0, -0.18, 0), "Heft the mallet", 3, "haunted_trade_nail_2", 0.7)
	# A place where a drawknife was, painted round so that it would be missed.
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.18, -0.12), Vector2(0.15, -0.12), Vector2(0.15, -0.045), Vector2(-0.15, -0.045), Vector2(-0.15, -0.12), Vector2(-0.18, -0.12)]), 0.002, Blocks.material("#1d1712 r0.95")), Vector3(0.68, 0.1, 0.028))
	handle("Look for the drawknife", Vector3(0.4, 0.2, 0.05), Vector3(0.68, 0.04, 0.04), func(_by: Player) -> void: Captions.say(self, SAYS[4]))


func _hang(at: Vector3) -> Node3D:
	lathe([Vector2(0, 0), Vector2(0.007, 0), Vector2(0.007, 0.03), Vector2(0, 0.032)], at + Vector3(0, 0.012, -0.03), "haunted_iron").rotation.x = PI / 2.0
	return pivot(at)


func _use(tool: Node3D, size: Vector3, middle: Vector3, prompt: String, says: int, noise: String, pitch: float) -> void:
	HauntedJoin.merge(tool, 14.0)
	var at := tool.position
	handle(prompt, size, at + middle, func(_by: Player) -> void:
		sound(noise, at, -12.0, pitch)
		Captions.say(self, SAYS[says])
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(tool, ^"position", at + Vector3(0, 0.03, 0.16), 0.3)
		tween.parallel().tween_property(tool, ^"rotation:x", -0.5, 0.3)
		tween.tween_interval(0.9)
		tween.tween_property(tool, ^"position", at, 0.35)
		tween.parallel().tween_property(tool, ^"rotation:x", 0.0, 0.35)
		tween.tween_property(tool, ^"rotation:z", 0.12, 0.2)
		tween.tween_property(tool, ^"rotation:z", -0.06, 0.25)
		tween.tween_property(tool, ^"rotation:z", 0.0, 0.25))
