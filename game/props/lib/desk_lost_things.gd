class_name LibDeskLostThings
## The things in the lost property cupboard, to look at and to carry.

const BRASS := "#b8924a r0.35 m0.55"


static func name_of(id: String) -> String:
	return String((LibDeskWords.all().lost as Dictionary)[id].name)


static func grab(id: String) -> Vector3:
	match id:
		"umbrella_black", "umbrella_red":
			return Vector3(0.08, 0.8, 0.1)
		"hat":
			return Vector3(0.3, 0.16, 0.3)
		"skate":
			return Vector3(0.14, 0.14, 0.28)
	return Vector3(0.16, 0.07, 0.14)


## Its origin is the middle of its underside, except the umbrellas', which lie along Z.
static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _mesh(id)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(body)
	return root


static func _mesh(id: String) -> Mesh:
	match id:
		"umbrella_black", "umbrella_red":
			return _umbrella(Color("1b1c20") if id == "umbrella_black" else Color("8a2a22"))
		"hat":
			return Ironwork.join([[Ironwork.spun([Vector2(0.075, 0.0), Vector2(0.14, 0.004), Vector2(0.145, 0.012), Vector2(0.14, 0.012), Vector2(0.088, 0.01), Vector2(0.084, 0.04), Vector2(0.078, 0.1), Vector2(0.062, 0.125), Vector2(0, 0.13)] as Array[Vector2], "#4a443c r0.95", 28), Vector3.ZERO],
					[Ironwork.spun([Vector2(0.0865, 0.012), Vector2(0.0885, 0.012), Vector2(0.0855, 0.038), Vector2(0.0835, 0.038)] as Array[Vector2], "#22355c r0.7", 28), Vector3.ZERO]])
		"skate":
			var pieces: Array[Array] = [[Ironwork.box(Vector3(0.075, 0.008, 0.24), 0.002, "#7f8284 r0.4 m0.8"), Vector3(0, 0.062, 0)], [Ironwork.box(Vector3(0.082, 0.03, 0.012), 0.002, "#7f8284 r0.4 m0.8"), Vector3(0, 0.078, -0.115)],
					[Ironwork.box(Vector3(0.088, 0.02, 0.02), 0.004, "#6a3a22 r0.8"), Vector3(0, 0.08, 0.05)], [Ironwork.box(Vector3(0.088, 0.02, 0.02), 0.004, "#6a3a22 r0.8"), Vector3(0, 0.08, -0.06)]]
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					pieces.append([Ironwork.spun([Vector2(0, -0.01), Vector2(0.025, -0.01), Vector2(0.025, 0.01), Vector2(0, 0.01)] as Array[Vector2], "#8a6238 r0.6", 16), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x * 0.038, 0.025, z * 0.08))])
			for z: float in [-1.0, 1.0]:
				pieces.append([Ironwork.box(Vector3(0.05, 0.036, 0.016), 0.0, "#5a5c5e r0.5 m0.7"), Vector3(0, 0.043, z * 0.08)])
			return Ironwork.join(pieces)
		"spectacles":
			return Ironwork.join(_spectacles())
		"teeth":
			var pieces: Array[Array] = []
			for jaw: float in [0.0, 1.0]:
				var gum: PackedVector3Array = []
				for i: int in 13:
					var angle := PI * i / 12.0
					var at := Vector3(cos(angle) * 0.028, 0.008 + jaw * 0.023, 0.012 + sin(angle) * 0.032)
					gum.append(at)
					if i > 0 and i < 12:
						pieces.append([Ironwork.box(Vector3(0.0065, 0.011, 0.005), 0.0018, "#ece2c4 r0.25"), Transform3D(Basis(Vector3.UP, PI / 2.0 - angle), at + Vector3(0, 0.0065 if jaw == 0.0 else -0.0065, 0))])
				pieces.append([Shapes.tube(gum, 0.0065, Blocks.material("#b0504e r0.35"), 8), Vector3.ZERO])
			return Ironwork.join(pieces)
	# One glove, for the left hand.
	var fingers: Array[Array] = [[Ironwork.box(Vector3(0.075, 0.018, 0.085), 0.008, "#6a3a22 r0.75"), Vector3(0, 0.01, 0)], [Ironwork.box(Vector3(0.082, 0.02, 0.045), 0.008, "#5a2f1a r0.75"), Vector3(0, 0.01, 0.06)], [Shapes.sphere(Vector3.ONE * 0.009, Blocks.material(BRASS), 8), Vector3(0, 0.021, 0.06)]]
	for i: int in 4:
		fingers.append([Ironwork.rod(Vector3(-0.028 + i * 0.0185, 0.01, -0.035), Vector3(-0.032 + i * 0.021, 0.008, -0.095 - [0.0, 0.014, 0.018, 0.004][i]), 0.0088, "#6a3a22 r0.75"), Vector3.ZERO])
	fingers.append([Ironwork.rod(Vector3(0.03, 0.01, 0.01), Vector3(0.066, 0.008, -0.035), 0.0098, "#6a3a22 r0.75"), Vector3.ZERO])
	return Ironwork.join(fingers)


static func _spectacles() -> Array[Array]:
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var rim: PackedVector3Array = []
		for i: int in 21:
			rim.append(Vector3(side * 0.034 + cos(i * TAU / 20.0) * 0.024, 0.026 + sin(i * TAU / 20.0) * 0.022, 0.0))
		pieces.append([Shapes.tube(rim, 0.0014, Blocks.material(BRASS), 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(side * 0.058, 0.03, 0), Vector3(side * 0.064, 0.03, -0.1), 0.0012, BRASS, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(side * 0.064, 0.03, -0.1), Vector3(side * 0.063, 0.012, -0.125), 0.0016, BRASS, 6), Vector3.ZERO])
	pieces.append([Shapes.tube(PackedVector3Array([Vector3(-0.011, 0.03, 0), Vector3(0, 0.036, 0.003), Vector3(0.011, 0.03, 0)]), 0.0014, Blocks.material(BRASS), 6), Vector3.ZERO])
	return pieces


static func _umbrella(cloth: Color) -> Mesh:
	return Ironwork.join([[Shapes.tube(PackedVector3Array([Vector3(0, 0, -0.42), Vector3(0, 0, 0.3), Vector3(0, -0.012, 0.335), Vector3(0, -0.035, 0.34), Vector3(0, -0.05, 0.32), Vector3(0, -0.05, 0.3)]), 0.007, Blocks.material("#5a3a22 r0.4")), Vector3.ZERO],
			[Shapes.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.03, 0.03), Vector2(0.012, 0.52), Vector2(0.004, 0.54)]), Blocks.material("#%s r0.8" % cloth.to_html(false)), 8), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, 0.16))]])


static func make(id: String) -> Held:
	var words: Dictionary = (LibDeskWords.all().lost as Dictionary)[id]
	var held := Held.new(StringName("lib_lost:" + id), String(words.name).capitalize() if id != "teeth" else "Set of teeth", grab(id) if not id.begins_with("umbrella") else Vector3(0.08, 0.08, 0.7))
	held.verb = String(words.verb)
	var body := build(id)
	held.add_child(body)
	match id:
		"umbrella_black", "umbrella_red":
			_open_umbrella(held, body, Color("1b1c20") if id == "umbrella_black" else Color("8a2a22"))
		"spectacles":
			_wear(held, body)
		_:
			var count := [0]
			held.on_use = func(player: Player) -> void:
				var lines: Array = words.lines
				Sounds.play(player, String(words.sound), Vector3(0, 1.4, 0), -8.0, randf_range(0.95, 1.05))
				Captions.say(player, lines[count[0] % lines.size()], 3.5)
				count[0] += 1
				if id == "teeth":
					var chatter := body.create_tween()
					for i: int in 8:
						chatter.tween_property(body, "scale:y", 1.35 if i % 2 == 0 else 1.0, 0.055)
	return held


static func _open_umbrella(held: Held, furled: Node3D, color: Color) -> void:
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.0, 0.12)), Vector3(0.26, -0.3, -0.5))
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color
	cloth.roughness = 0.8
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var canopy := MeshInstance3D.new()
	canopy.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.46, -0.2), Vector2(0.4, -0.1), Vector2(0.27, -0.03), Vector2(0.12, 0), Vector2(0.001, 0.01)]), cloth, 8)
	canopy.rotation.x = -PI / 2.0
	canopy.position.z = -0.4
	canopy.hide()
	held.add_child(canopy)
	held.on_use = func(player: Player) -> void:
		canopy.visible = not canopy.visible
		held.verb = "Close" if canopy.visible else "Open"
		held.pose.origin = Vector3(0.12, -0.18, -0.42) if canopy.visible else Vector3(0.26, -0.3, -0.5)
		held.pose.basis = Basis.from_euler(Vector3(1.35, 0, 0.1) if canopy.visible else Vector3(1.0, 0, 0.12))
		held.transform = held.pose
		furled.scale = Vector3(0.55, 0.55, 1.0) if canopy.visible else Vector3.ONE
		Sounds.play(player, "lib_desk_umbrella", Vector3(0, 1.4, 0), -6.0, 1.0 if canopy.visible else 0.85)
		if canopy.visible:
			Captions.say(player, "Indoors. Nothing happens, as far as you know.", 3.0)
		Hands.of(player).describe()


## Worn, the brass rims stand around the view. Somebody else's eyes needed them, so the world
## draws a little closer.
static func _wear(held: Held, body: Node3D) -> void:
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.2, 0)), Vector3(0.14, -0.17, -0.36))
	var low := held.pose
	held.on_use = func(player: Player) -> void:
		var worn := held.pose == low
		held.pose = Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.026, -0.058)) if worn else low
		held.transform = held.pose
		held.verb = "Take off" if worn else "Try them on"
		Sounds.play(player, "lib_desk_cloth", Vector3(0, 1.4, 0), -14.0, 1.5)
		if worn:
			Captions.say(player, "Everything is a little clearer than you wanted.", 3.5)
		Hands.of(player).describe()
	body.name = "Spectacles"
