extends Prop
## A pair of shoes to pick up and tap together.

@export_enum("heels", "slippers", "oxfords") var style := "heels"


func _ready() -> void:
	var pair := pivot(Vector3.ZERO)
	_build(pair)
	var title: String = {"heels": "Orange heels", "slippers": "Worn slippers", "oxfords": "Polished oxfords"}[style]
	handle("Pick up the " + title.to_lower(), Vector3(0.24, 0.16, 0.3), Vector3(0, 0.07, 0), func(player: Player) -> void:
		if Hands.has(self, "shoes:" + style):
			Hands.of(player).discard()
			return
		var held := Held.new(StringName("shoes:" + style), title, Vector3(0.2, 0.12, 0.26))
		_build(held)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.2, PI - 0.5, 0)), Vector3(0.18, -0.3, -0.5))
		held.verb = "Tap them together"
		held.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "tv_makeup_puff" if style == "slippers" else "tv_foley_shoe", Vector3(0.1, -0.2, -0.4), -8.0, randf_range(0.9, 1.1))
			var tap := held.create_tween()
			tap.tween_property(held, "rotation:z", 0.12, 0.05)
			tap.tween_property(held, "rotation:z", 0.0, 0.12)
		Hands.of(player).take(held)
		pair.hide()
		held.tree_exited.connect(func() -> void:
			if is_inside_tree():
				pair.show()))


func _build(on: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var shoe := pivot(Vector3(side * 0.055, 0, 0), on)
		shoe.rotation.y = side * 0.1
		var tint: String = {"heels": "#d06a28 r0.2", "slippers": "#2f6f73 r0.95", "oxfords": "#2a1a12 r0.15"}[style]
		if style == "heels":
			part(Shapes.sphere(Vector3(0.07, 0.045, 0.11), Blocks.material(tint), 16), Vector3(0, 0.022, 0.065), shoe)
			var arch := rounded(Vector3(0.042, 0.012, 0.15), 0.005, Vector3(0, 0.05, -0.03), tint, shoe)
			arch.rotation.x = 0.42
			rounded(Vector3(0.046, 0.05, 0.05), 0.012, Vector3(0, 0.1, -0.09), tint, shoe)
			lathe([Vector2(0.006, 0), Vector2(0.006, 0.05), Vector2(0.017, 0.08)], Vector3(0, 0, -0.095), tint, shoe)
		else:
			rounded(Vector3(0.078, 0.014, 0.25), 0.006, Vector3(0, 0.007, 0), "#1a1410 r0.6", shoe)
			part(Shapes.sphere(Vector3(0.078, 0.075, 0.15), Blocks.material(tint), 16), Vector3(0, 0.028, 0.055), shoe)
			if style == "oxfords":
				rounded(Vector3(0.07, 0.06, 0.13), 0.02, Vector3(0, 0.045, -0.055), tint, shoe)
				rounded(Vector3(0.045, 0.004, 0.09), 0.0015, Vector3(0, 0.0765, -0.055), "#121316 r0.9", shoe)
				rounded(Vector3(0.074, 0.022, 0.06), 0.004, Vector3(0, 0.011, -0.09), "#1a1410 r0.6", shoe)
			else:
				rounded(Vector3(0.062, 0.008, 0.12), 0.003, Vector3(0, 0.018, -0.06), "#d9cfb8 r0.95", shoe)
