class_name HotelMatches
extends Prop
## Matchboxes from The Long Hour, free to take.


func _ready() -> void:
	for i: int in 3:
		var one := Node3D.new()
		one.position = Vector3([0.0, 0.052, 0.022][i], [0.0, 0.0, 0.015][i], [0.0, 0.03, 0.012][i])
		one.rotation.y = [0.1, -0.5, 0.7][i]
		add_child(one)
		build(one)
	handle("Take a box of matches", Vector3(0.16, 0.07, 0.13), Vector3(0.02, 0.035, 0.01), func(player: Player) -> void: give(player))


static func build(to: Node3D) -> void:
	Blocks.add_mesh(to, "Box", Blocks.box_mesh(Vector3(0.056, 0.014, 0.036), "#7a1620 r0.6"), Vector3(0, 0.007, 0))
	Blocks.add_mesh(to, "Tray", Blocks.box_mesh(Vector3(0.0575, 0.01, 0.033), "#d8cba8 r0.9"), Vector3(0, 0.007, 0))
	Blocks.add_mesh(to, "Strip", Blocks.box_mesh(Vector3(0.05, 0.009, 0.0365), "#2a201c r1"), Vector3(0, 0.007, 0))
	var label := Label3D.new()
	label.text = "THE LONG\nHOUR"
	label.font = Lettering.font("deco")
	label.font_size = 40
	label.pixel_size = 0.00024
	label.outline_size = 0
	label.modulate = Color("f0cf8a")
	label.position = Vector3(0, 0.0146, 0)
	label.rotation.x = -PI / 2.0
	label.line_spacing = -8.0
	to.add_child(label)
	Blocks.light_from_probes(to)


static func give(player: Player) -> Held:
	var held := Held.new(&"matches", "Matches", Vector3(0.056, 0.014, 0.036))
	build(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.16, -0.17, -0.36))
	held.verb = "Strike a match"
	held.data = {"left": 7}
	held.on_use = func(by: Player) -> void: _strike(by, held)
	Hands.of(player).take(held)
	Sounds.play(player.camera, "gumball", Vector3(0, -0.2, -0.3), -26.0, 2.0)
	return held


static func _strike(player: Player, held: Held) -> void:
	if held.has_node(^"Match"):
		return
	if held.data.left <= 0:
		Captions.say(player, "There are no matches left.")
		return
	held.data.left -= 1
	var stick := Node3D.new()
	stick.name = "Match"
	stick.position = Vector3(-0.05, 0.05, -0.02)
	stick.rotation.z = 0.35
	held.add_child(stick)
	Blocks.add_mesh(stick, "Stick", Blocks.box_mesh(Vector3(0.0025, 0.05, 0.0025), "#d8b98a r0.9"), Vector3.ZERO)
	var flame := MeshInstance3D.new()
	flame.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.005, 0.007), Vector2(0.0055, 0.013), Vector2(0.003, 0.026), Vector2(0, 0.036)]), HotelCandle._burning(), 10)
	flame.position.y = 0.022
	stick.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.34)
	light.light_energy = 0.5
	light.omni_range = 2.6
	light.position = Vector3(0, 0.05, 0.03)
	stick.add_child(light)
	Sounds.play(player.camera, "hotel_match", Vector3(0, -0.15, -0.3), -12.0)
	var tween := stick.create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(light, "light_energy", 0.0, 1.2)
	tween.parallel().tween_property(flame, "scale", Vector3.ONE * 0.1, 1.2)
	tween.tween_callback(func() -> void:
		stick.free()
		if held.data.left == 0:
			held.title = "Empty matchbox"
			held.verb = ""
			Hands.of(player).describe())
