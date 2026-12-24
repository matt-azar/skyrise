extends Prop
## The coffee urn at the end of the line. It is hot.


func _ready() -> void:
	handle("Pour a cup of coffee", Vector3(0.4, 0.6, 0.4), Vector3(0, 1.15, 0.05), func(player: Player) -> void:
		sound("subway_pour", Vector3(0, 1.0, 0.2), -6.0)
		var item := Held.new(&"subway_coffee", "Cup of coffee", Vector3(0.09, 0.08, 0.09))
		item.verb = "Drink"
		item.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.27, -0.45))
		item.data["sips"] = 3
		var cup := MeshInstance3D.new()
		cup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.043, 0.07), Vector2(0.039, 0.07), Vector2(0.037, 0.058), Vector2(0, 0.058)]), Blocks.material("#ece6d6 r0.2"), 18)
		item.add_child(cup)
		var drink := MeshInstance3D.new()
		drink.mesh = Blocks.cylinder_mesh(Vector3(0.074, 0.002, 0.074), "#1c0f08 r0.08")
		drink.position.y = 0.06
		item.add_child(drink)
		item.on_use = func(by: Player) -> void:
			item.data["sips"] = int(item.data["sips"]) - 1
			Sounds.play(by, "subway_sip", Vector3.UP * 1.6, -10.0)
			if int(item.data["sips"]) <= 0:
				Captions.say(by, "Gone. You did not hear anyone make it.")
				drink.visible = false
				item.verb = ""
				item.on_use = Callable()
				Hands.of(by).describe()
			else:
				Captions.say(by, "Strong, sweet, and made a minute ago.")
		Hands.of(player).take(item)
		fact("subway_coffee"))
