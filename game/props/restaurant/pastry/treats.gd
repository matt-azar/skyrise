class_name RestPastryTreats
## Small things from this kitchen that can be picked up and eaten, in some bites.

## Title, bites and what it is like.
const ALL: Dictionary[String, Array] = {
	"croissant": ["Croissant", 3, ["It shatters. It is mostly butter.", "There are crumbs on your collar.", "Gone. The crumbs will stay."]],
	"meringue": ["Meringue", 1, ["Sweet, and then nothing at all."]],
	"madeleine": ["Madeleine", 2, ["You nearly remember something.", "No. It has gone again."]],
	"puff": ["Cream puff", 1, ["Caramel, crack, cream."]],
	"cookie": ["Butter cookie", 2, ["Raw, really. Still good.", "Sand and butter."]],
	"carrot_cake": ["Slice of carrot cake", 3, ["Nutmeg, and a real carrot.", "The icing is the point.", "That was a vegetable."]],
	"chocolate_cake": ["Slice of strawberry cake", 3, ["Dark, and very serious.", "The strawberry forgives it.", "Only the plate would know."]],
}


static func held(kind: String, more: Dictionary = {}) -> Held:
	var facts: Array = ALL[kind]
	var made := Held.new("treat:" + kind, facts[0], Vector3(0.12, 0.06, 0.1))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)), Vector3(0.15, -0.22, -0.42))
	made.data = {"kind": kind, "eaten": 0}
	made.data.merge(more, true)
	made.verb = "Eat"
	draw(made, kind, made.data)
	made.on_use = func(player: Player) -> void:
		var eaten := int(made.data.eaten)
		Captions.say(made, (facts[2] as Array)[eaten])
		Sounds.play(made, "crunch" if kind in ["croissant", "meringue", "cookie", "puff"] else "bite", Vector3.ZERO, -10.0)
		made.data["eaten"] = eaten + 1
		if eaten + 1 >= int(facts[1]):
			Hands.of(player).discard()
		else:
			var rest := 1.0 - 0.28 * (eaten + 1)
			(made.get_child(0) as Node3D).scale = Vector3(rest, 1, 1)
	return made


static func draw(root: Node3D, kind: String, data: Dictionary = {}) -> Node3D:
	var made := Node3D.new()
	root.add_child(made)
	match kind:
		"croissant":
			_model(made, "croissant", 0.75)
		"meringue":
			_turned(made, [Vector2(0.03, 0), Vector2(0.032, 0.008), Vector2(0.024, 0.018), Vector2(0.025, 0.024), Vector2(0.015, 0.034), Vector2(0.014, 0.038), Vector2(0, 0.056)], "#f7ecdc r0.7")
		"madeleine":
			_add(made, Shapes.sphere(Vector3(0.05, 0.03, 0.08), Blocks.material("#d9a050 r0.7"), 14), Vector3(0, 0.015, 0))
		"puff":
			_add(made, Shapes.sphere(Vector3(0.058, 0.05, 0.058), Blocks.material("#d39a4e r0.6"), 14), Vector3(0, 0.025, 0))
			_add(made, Shapes.sphere(Vector3(0.05, 0.026, 0.05), Blocks.material("#a8541a r0.06"), 14), Vector3(0, 0.04, 0))
		"cookie":
			_add(made, Shapes.prism(RestPastryDough.outline(int(data.get("shape", 0)), 0.038), 0.01, Blocks.material("#ecd29a r0.85")), Vector3(0, 0.006, 0)).rotation.x = -PI / 2.0
		_:
			var carrot := kind == "carrot_cake"
			var side := "#a8683a r0.9" if carrot else "#3a2016 r0.8"
			var icing := "#f6eee0 r0.6" if carrot else "#8f2434 r0.35"
			for layer: Array in [[0.0, 0.026, side], [0.026, 0.008, icing], [0.034, 0.026, side], [0.06, 0.012, icing]]:
				var slice := _add(made, Shapes.prism(PackedVector2Array([Vector2(0, -0.055), Vector2(0.032, 0.05), Vector2(0, 0.058), Vector2(-0.032, 0.05)]), layer[1], Blocks.material(layer[2])), Vector3(0, layer[0] + layer[1] / 2.0, 0))
				slice.rotation.x = -PI / 2.0
	Blocks.light_from_probes(made)
	return made


static func _model(root: Node3D, id: String, size: float) -> void:
	var node := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	root.add_child(node)


static func _turned(root: Node3D, outline: Array[Vector2], paint: String) -> void:
	_add(root, Shapes.lathe(PackedVector2Array(outline), Blocks.material(paint), 14), Vector3.ZERO)


static func _add(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node
