extends Prop
## A cup of swizzle sticks, in every color but the one you want.


func _ready() -> void:
	handle("Take a swizzle stick", Vector3(0.1, 0.18, 0.1), Vector3(0, 0.09, 0), func(player: Player) -> void:
		var held := Held.new(&"swizzle", "Swizzle stick", Vector3(0.16, 0.012, 0.012))
		var stick := Blocks.add_mesh(held, "Stick", Shapes.tube(PackedVector3Array([Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0)]), 0.0025, Blocks.material("#d9694f r0.5"), 6), Vector3(0, 0.005, 0))
		stick.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		Blocks.add_mesh(held, "Knob", Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#d9694f r0.5"), 10), Vector3(0.08, 0.005, 0))
		held.pose = Transform3D(Basis.from_euler(Vector3(0, 0.6, 1.0)), Vector3(0.14, -0.15, -0.36))
		held.verb = "Conduct"
		held.on_use = func(by: Player) -> void:
			var tween := held.create_tween().set_trans(Tween.TRANS_SINE)
			for turn: float in [0.5, -0.6, 0.4, 0.0]:
				tween.tween_property(held, "rotation:z", 1.0 + turn, 0.16)
			var band := LullBand.of(by)
			Captions.say(by, "The band comes in exactly where you tell it to." if band != null and band.playing else "Nobody comes in.", 3.0)
		Hands.of(player).take(held)
		sound("clink", Vector3(0, 0.1, 0), -14.0, 1.5))
