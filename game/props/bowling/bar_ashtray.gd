extends Prop
## An amber glass dish: olive pits, toothpicks and a matchbook.


func _ready() -> void:
	var dish := BarMesh.shared("ashtray", _dish)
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
			Captions.say(self, "There are some olive pits in it.")
			return
		book.hide()
		sound("page", Vector3.ZERO, -16.0, 1.5)
		Hands.of(player).take(BarMatches.book_to_carry()))


## A thick round dish with three rests pressed into its rim.
static func _dish() -> Mesh:
	const AROUND := 48
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.0015), Vector2(0.067, 0.011), Vector2(0.0715, 0.026), Vector2(0.0715, 0.031), Vector2(0.069, 0.034), Vector2(0.065, 0.034), Vector2(0.0625, 0.032), Vector2(0.057, 0.0145), Vector2(0.05, 0.0105), Vector2(0, 0.01)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot: Vector2 in outline:
		for i: int in AROUND:
			var angle := TAU * i / AROUND
			var rest := smoothstep(0.86, 0.97, cos(angle * 3.0)) if spot.y > 0.02 else 0.0
			tool.add_vertex(Vector3(sin(angle) * spot.x, lerpf(spot.y, minf(spot.y, 0.0235), rest), cos(angle) * spot.x))
	for row: int in outline.size() - 1:
		for i: int in AROUND:
			var a := row * AROUND + i
			var b := row * AROUND + (i + 1) % AROUND
			for corner: int in [a, b + AROUND, b, a, a + AROUND, b + AROUND]:
				tool.add_index(corner)
	tool.generate_normals()
	tool.set_material(Blocks.material("#c8741c r0.08 a0.72"))
	return tool.commit()
