class_name CasinoLoungeMatches
extends Prop
## A brandy glass full of the house's matchbooks, each with a comet on its cover. Free.


func _ready() -> void:
	var glass := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.036, 0.003), Vector2(0.006, 0.01), Vector2(0.006, 0.03), Vector2(0.055, 0.055), Vector2(0.066, 0.085), Vector2(0.056, 0.125)]), HotelGlass.clear_glass(), 20), Vector3.ZERO)
	glass.visibility_range_end = 10.0
	for i: int in 7:
		var one := pivot(Vector3(cos(i * 2.4) * 0.026, 0.055 + 0.011 * i, sin(i * 2.4) * 0.026))
		one.rotation = Vector3(0.9 * sin(i * 1.3), i * 1.1, 0.8 * cos(i * 2.1))
		build(one, i)
		CasinoLoungeJoin.join(one, 8.0)
	handle("Take a matchbook", Vector3(0.16, 0.18, 0.16), Vector3(0, 0.09, 0), func(player: Player) -> void: give(player))


## A closed book, its cover up.
static func build(to: Node3D, i := 0) -> void:
	HotelFood.box(to, Vector3(0.038, 0.005, 0.046), Vector3(0, 0.0025, 0), ["#1b2340 r0.6", "#b8352b r0.6", "#12595c r0.6"][i % 3])
	HotelFood.box(to, Vector3(0.0385, 0.0056, 0.006), Vector3(0, 0.0025, 0.0195), "#2a201c r1")
	var tail := HotelFood.mesh(to, Shapes.prism(PackedVector2Array([Vector2(-0.014, -0.002), Vector2(0.008, 0.0045), Vector2(0.012, 0.0), Vector2(0.008, -0.0045), Vector2(-0.012, -0.007), Vector2(0.004, -0.001)]), 0.0004, Blocks.material("#ffd68a r0.4 g0.4")), Vector3(0, 0.0053, -0.006))
	tail.rotation = Vector3(-PI / 2.0, 0.5, 0)
	var label := HotelFood.paper(to, "DESERT COMET", 0.0046, Vector3(0, 0.0053, 0.009), Color("ffe2a4"), "sign")
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 1.5


static func give(player: Player) -> Held:
	var held := Held.new(&"matches", "Matchbook", Vector3(0.04, 0.01, 0.05))
	build(held, randi_range(0, 2))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.8, 0.2, 0)), Vector3(0.14, -0.15, -0.34))
	held.verb = "Strike a match"
	held.data = {"left": 6}
	held.on_use = func(by: Player) -> void: _strike(by, held)
	Hands.of(player).take(held)
	Sounds.play(player.camera, "hotel_card", Vector3(0, -0.2, -0.3), -12.0, 1.3)
	return held


static func _strike(player: Player, held: Held) -> void:
	if held.has_node(^"Match") or int(held.data.left) <= 0:
		return
	held.data.left = int(held.data.left) - 1
	var stick := Node3D.new()
	stick.name = "Match"
	stick.position = Vector3(-0.045, 0.045, -0.02)
	stick.rotation.z = 0.3
	held.add_child(stick)
	HotelFood.box(stick, Vector3(0.003, 0.045, 0.0012), Vector3.ZERO, "#e8d8b0 r0.9")
	var flame := HotelFood.mesh(stick, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.005, 0.007), Vector2(0.0055, 0.013), Vector2(0.003, 0.026), Vector2(0, 0.036)]), Blocks.material("#ffb84a g3 r1"), 10), Vector3(0, 0.02, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.34)
	light.light_energy = 0.5
	light.omni_range = 2.4
	light.position = Vector3(0, 0.05, 0.03)
	stick.add_child(light)
	Sounds.play(player.camera, "hotel_match", Vector3(0, -0.15, -0.3), -12.0)
	var tween := stick.create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(light, "light_energy", 0.0, 1.0)
	tween.parallel().tween_property(flame, "scale", Vector3.ONE * 0.1, 1.0)
	tween.tween_callback(func() -> void:
		stick.free()
		if int(held.data.left) == 0:
			held.title = "Empty matchbook"
			held.verb = ""
			Captions.say(player, "Inside the cover: \"Close cover. Come back.\"")
			Hands.of(player).describe())
