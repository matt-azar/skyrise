extends Prop
## A jar of olives with picks beside it.


func _ready() -> void:
	var jar := MeshInstance3D.new()
	jar.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.01), Vector2(0.055, 0.12), Vector2(0.045, 0.135), Vector2(0.047, 0.15)]), HotelGlass.clear_glass())
	add_child(jar)
	cylinder(0.05, 0.095, Vector3(0, 0.053, 0), "#8f9a4a r0.1 a0.45")
	for i: int in 22:
		var olive := ball(0.0115, Vector3(cos(i * 2.4) * 0.036 * sqrt((i % 7) / 6.0), 0.015 + (i / 22.0) * 0.088, sin(i * 2.4) * 0.036 * sqrt((i % 7) / 6.0)), "#74822e r0.3")
		olive.scale.y = 1.15
	var lid := cylinder(0.048, 0.014, Vector3(0.1, 0.007, 0.03), "hotel_brass")
	lid.rotation.y = 0.4
	lathe([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.02, 0.05), Vector2(0.018, 0.05), Vector2(0.015, 0.004), Vector2(0, 0.004)], Vector3(-0.09, 0, 0.02), "hotel_brass")
	for i: int in 6:
		var pick := cylinder(0.0012, 0.08, Vector3(-0.09 + cos(i) * 0.008, 0.045, 0.02 + sin(i) * 0.008), "hotel_gold")
		pick.rotation = Vector3(sin(i) * 0.18, 0, -cos(i) * 0.18)
	handle("Take an olive", Vector3(0.14, 0.17, 0.14), Vector3(0, 0.08, 0), _take)
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	var held := Held.new(&"olive", "Olive", Vector3(0.03, 0.03, 0.1))
	held.add_child(HotelGlass.garnish("olive"))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.3, 0.3)), Vector3(0.13, -0.13, -0.32))
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -14.0, 1.3)
		HotelBarTab.add(by, "Olives")
		var count := HotelBarTab.had(by).count("Olives")
		if count == 1:
			Captions.say(by, "Salt, and a little of the sea.")
		elif count == 5:
			Captions.say(by, "The jar is no emptier.")
		Hands.of(by).discard()
	Hands.of(player).take(held)
	sound("splat", Vector3(0, 0.1, 0), -26.0, 1.8)
