extends Prop
## Wendell's oil cans. One can be carried about: anything that asks
## `Hands.has(self, "pier_oil")` can be oiled with it.


func _ready() -> void:
	part(_can(), Vector3(0.13, 0, 0.02)).rotation.y = 0.7
	part(_can(), Vector3(-0.1, 0, -0.03)).rotation.y = -1.9
	handle("Take an oil can", Vector3(0.36, 0.22, 0.2), Vector3(0.01, 0.1, 0), func(player: Player) -> void:
		var held := Held.new(&"pier_oil", "Oil can", Vector3(0.1, 0.16, 0.1))
		held.verb = "Squeeze"
		var body := MeshInstance3D.new()
		body.mesh = _can()
		held.add_child(body)
		held.pose = Transform3D(Basis(Vector3.UP, 1.9), Vector3(0.18, -0.27, -0.42))
		held.on_use = func(_by: Player) -> void:
			Sounds.play(held, "pier_story_oil", Vector3.ZERO, -8.0)
			var tween := held.create_tween()
			tween.tween_property(body, "rotation:z", 0.35, 0.12)
			tween.tween_property(body, "rotation:z", 0.0, 0.25)
		sound("clink", Vector3(0, 0.1, 0), -12.0, 0.8)
		Hands.of(player).take(held))
	PierStoryModels.fade(self, 13.0)


static func _can() -> Mesh:
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.046, 0), Vector2(0.048, 0.004), Vector2(0.046, 0.035), Vector2(0.018, 0.075), Vector2(0.012, 0.085), Vector2(0.0, 0.086)], Vector3.ZERO, "#7d3b2c r0.4 m0.5", Vector3.ZERO, 18)
	art.add(Shapes.tube(Shapes.bent(PackedVector3Array([Vector3(0, 0.08, 0), Vector3(0.012, 0.12, 0), Vector3(0.05, 0.165, 0), Vector3(0.1, 0.19, 0)])), 0.0042, null, 8), Vector3.ZERO, "#a8874a r0.35 m0.8")
	art.add(Shapes.tube(Shapes.bent(PackedVector3Array([Vector3(-0.044, 0.02, 0), Vector3(-0.08, 0.035, 0), Vector3(-0.075, 0.07, 0), Vector3(-0.02, 0.078, 0)])), 0.004, null, 8), Vector3.ZERO, "#7d3b2c r0.4 m0.5")
	return art.build()
