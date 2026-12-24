extends Prop
## A stand of umbrellas nobody came back for.


func _ready() -> void:
	handle("Take an umbrella", Vector3(0.28, 0.6, 0.28), Vector3(0, 0.75, 0), _take)


func _take(player: Player) -> void:
	if Hands.has(self, "umbrella"):
		Hands.of(player).discard()
		sound("click", Vector3(0, 0.6, 0), -10.0, 0.7)
		return
	var held := Held.new(&"umbrella", "Umbrella", Vector3(0.07, 0.07, 0.85))
	var stick := Node3D.new()
	stick.rotation.x = -PI / 2.0
	held.add_child(stick)
	Blocks.add_mesh(stick, "Cloth", Shapes.lathe(PackedVector2Array([Vector2(0.004, -0.4), Vector2(0.03, -0.28), Vector2(0.024, 0.12), Vector2(0.008, 0.2)]), Blocks.material("#1f4438 r0.8"), 10), Vector3.ZERO)
	Blocks.add_mesh(stick, "Handle", Shapes.tube(PackedVector3Array([Vector3(0, 0.18, 0), Vector3(0, 0.36, 0), Vector3(0.02, 0.4, 0), Vector3(0.06, 0.39, 0)]), 0.01, Blocks.material("hotel_walnut")), Vector3.ZERO)
	held.verb = "Open"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.24, -0.3, -0.5))
	held.on_use = func(by: Player) -> void: Captions.say(by, ["Not indoors.", "It is wet. It hasn't rained.", "Really, not indoors."].pick_random())
	Hands.of(player).take(held)
