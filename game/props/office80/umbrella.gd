class_name Office80Umbrella
## Mr. Finch's umbrella. F puts it up and down.


static func make() -> Held:
	var held := Held.new(&"office80_umbrella", "Umbrella, green", Vector3(0.08, 0.08, 0.6))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.0, 0.12)), Vector3(0.26, -0.3, -0.5))
	held.verb = "Open"
	var stick := MeshInstance3D.new()
	stick.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0, -0.62), Vector3(0, 0, 0.08), Vector3(0, -0.012, 0.115),
			Vector3(0, -0.035, 0.12), Vector3(0, -0.05, 0.1), Vector3(0, -0.05, 0.08)]), 0.007, Blocks.material("#8a5a30 r0.4"))
	held.add_child(stick)
	var furled := MeshInstance3D.new()
	furled.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.03, 0.03), Vector2(0.012, 0.5), Vector2(0.004, 0.52)]),
			Blocks.material("#2f7a4c r0.8"), 8)
	furled.rotation.x = -PI / 2.0
	furled.position.z = -0.08
	held.add_child(furled)
	var canopy := MeshInstance3D.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("2f7a4c")
	cloth.roughness = 0.8
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.46, -0.2), Vector2(0.4, -0.1), Vector2(0.27, -0.03), Vector2(0.12, 0), Vector2(0.001, 0.01)]), cloth, 8)
	canopy.rotation.x = -PI / 2.0
	canopy.position.z = -0.6
	canopy.visible = false
	held.add_child(canopy)
	held.on_use = func(player: Player) -> void:
		canopy.visible = not canopy.visible
		furled.visible = not canopy.visible
		held.verb = "Close" if canopy.visible else "Open"
		held.pose.origin = Vector3(0.12, -0.12, -0.36) if canopy.visible else Vector3(0.26, -0.3, -0.5)
		held.pose.basis = Basis.from_euler(Vector3(1.35, 0, 0.1) if canopy.visible else Vector3(1.0, 0, 0.12))
		held.transform = held.pose
		Sounds.play(player, "page", Vector3.ZERO, -6.0, 0.6)
		Hands.of(player).describe()
	return held
