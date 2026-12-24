extends Prop
## An amber glass dish nobody smokes over: olive pits, toothpicks and a matchbook.


func _ready() -> void:
	var dish := BarMesh.shared("ashtray", func() -> Mesh: return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.068, 0.01), Vector2(0.072, 0.03), Vector2(0.064, 0.034), Vector2(0.054, 0.012), Vector2(0, 0.01)]), Blocks.material("#c8741c r0.08 a0.72"), 8))
	part(dish, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 4:
		var pit := part(Shapes.sphere(Vector3(0.009, 0.007, 0.0065), Blocks.material("#7a6238 r0.7"), 8), Vector3(cos(i * 2.2) * 0.026, 0.0135, sin(i * 2.2) * 0.022))
		pit.rotation.y = i * 1.3
	var pick := box(Vector3(0.05, 0.0014, 0.0014), Vector3(0.008, 0.017, 0.012), "#d8bc84 r0.8")
	pick.rotation = Vector3(0, 0.7, 0.05)
	var book := BarMatches.make()
	book.position = Vector3(-0.012, 0.024, -0.012)
	book.rotation = Vector3(0.12, 0.5, 0.18)
	add_child(book)
	handle("Take the matchbook", Vector3(0.14, 0.06, 0.14), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if not book.visible:
			Captions.say(self, "Olive pits. Four of them.")
			return
		book.hide()
		sound("page", Vector3.ZERO, -16.0, 1.5)
		Hands.of(player).take(BarMatches.book_to_carry()))
