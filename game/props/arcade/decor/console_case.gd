extends LitCase
## Three home systems and what came with them.


func _fill() -> void:
	var kit := ModelKit.new()
	var tops: Array[float] = [0.9, 0.96, 0.9]
	for i: int in 3:
		var x := (i - 1) * 0.74
		var spot := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(12)), Vector3(x, tops[i] + 0.035, -0.03))
		kit.place = Transform3D(Basis.IDENTITY, Vector3(x, 0, 0))
		var low := FLOOR_HEIGHT + 0.002
		kit.cut([Vector2(0.17, low), Vector2(0.17, tops[i]), Vector2(-0.19, tops[i] + 0.076), Vector2(-0.19, low)], 0.45, Vector3.ZERO, "#2a2540", Vector3(0, -90, 0))
		kit.place = spot
		[HomeSystems.halfmoon, HomeSystems.tin_robot, HomeSystems.kestrel][i].call(kit)
		# Its best game on the wall behind, and the pad at its feet.
		var box: String = ["moth_hour", "rooftop_kings", "vending_zero"][i]
		var cart: String = ["pigeon_post", "bodega_cat", "snow_day"][i]
		kit.place = Transform3D(Basis.IDENTITY, Vector3(x - 0.11, tops[i] + 0.33, -0.195))
		HomeSystems.game_box(kit, box)
		kit.place = Transform3D(Basis.IDENTITY, Vector3(x + 0.13, tops[i] + 0.36, -0.195))
		HomeSystems.cartridge(kit, cart)
		for edge: Array in [[x - 0.11, 0.33, 0.21], [x + 0.13, 0.36, 0.13]]: # Their little ledges.
			kit.place = Transform3D(Basis.IDENTITY, Vector3(edge[0], tops[i] + edge[1], -0.2))
			kit.box(Vector3(edge[2], 0.006, 0.05), Vector3(0, -0.003, 0), "#b9bcc4", 0.002, Vector3.ZERO, ModelKit.Look.METAL)
		var pad := Vector3(x + 0.31, low, 0.09)
		kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(-20)), pad)
		[HomeSystems.halfmoon_stick, HomeSystems.tin_robot_pad, HomeSystems.kestrel_pad][i].call(kit)
		kit.place = Transform3D.IDENTITY
		var from := pad + Vector3(0, 0.012, -0.05)
		kit.cable([from, from + Vector3(0.03, -0.007, -0.07), from + Vector3(-0.01, -0.007, -0.16), Vector3(x + 0.25, low + 0.004, -0.17)], 0.0028, "#111114")
		card(["halfmoon", "tr8", "kestrel"][i], x)
	kit.finish(self)
	words("HOME  SYSTEMS", 0.075, Vector3(0, 1.846, 0.2), Color("ffd9f0"), "neon")
	light_up([-0.6, 0.6], Color("ffe6c4"))
