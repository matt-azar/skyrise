extends RefCounted
## The small things that come out of the great tree's hollow, in order.

const COUNT := 8


static func make(tree: Prop, number: int) -> Held:
	match number:
		0:
			var button := _held("button", "Brass button", "Press", Vector3(0.07, 0.07, 0.025), func(player: Player) -> void:
				Sounds.play(player, "button", Vector3.ZERO, -8.0)
				_say(player, "It gives a little. It was never a coat's."))
			_disc(tree, button, 0.034, 0.006, 0.034, 0.0, "#b8924a r0.3 m0.9")
			_disc(tree, button, 0.027, 0.012, 0.034, 0.004, "#d8b46a r0.35 m0.8")
			tree.words("61", 0.024, Vector3(0, 0.034, 0.0106), Color("2a1f14"), "serif_bold", button)
			return button
		1:
			var pod := _held("seed", "Dry seed", "Shake", Vector3(0.05, 0.08, 0.05), func(player: Player) -> void:
				Sounds.play(player, "greenhouse_tree_seed", Vector3.ZERO, -6.0)
				_say(player, "Something inside is still loose."))
			var flora := Flora.new(3)
			flora.blob(Vector3.UP * 0.036, Vector3(0.024, 0.036, 0.02), Color("6b4526"), 8, 12)
			for i: int in 6:
				var ridge: Array[Vector3] = []
				for step: int in 7:
					var up := lerpf(-1.35, 1.35, step / 6.0)
					var around := i * TAU / 6.0
					ridge.append(Vector3(cos(up) * cos(around) * 0.0245, 0.036 + sin(up) * 0.0365, cos(up) * sin(around) * 0.0205))
				flora.stem(ridge, 0.0018, 0.0018, Color("3d2614"), 4)
			flora.stem([Vector3(0, 0.07, 0), Vector3(0.004, 0.084, 0), Vector3(0.012, 0.092, 0)], 0.003, 0.002, Color("4a3120"), 5)
			tree.part(flora.mesh(Flora.material(0.5, 0.0, 0.0)), Vector3.ZERO, pod)
			return pod
		2:
			var mitten := _held("mitten", "Child's mitten", "Hold", Vector3(0.1, 0.03, 0.14), func(player: Player) -> void:
				_say(player, "Red wool, darned at the thumb. Still warm."))
			var wool := "#8c2f2a r0.95"
			tree.rounded(Vector3(0.068, 0.024, 0.075), 0.011, Vector3(0, 0.014, -0.012), wool, mitten)
			tree.rounded(Vector3(0.06, 0.023, 0.05), 0.0114, Vector3(0, 0.014, -0.045), wool, mitten)
			tree.rounded(Vector3(0.024, 0.02, 0.05), 0.0095, Vector3(0.04, 0.012, -0.004), wool, mitten).rotation.y = -0.55
			for i: int in 4:
				tree.rounded(Vector3(0.06, 0.026, 0.0095), 0.004, Vector3(0, 0.014, 0.031 + i * 0.0085), ["#8c2f2a r0.95", "#e4dac2 r0.95"][i % 2], mitten)
			tree.rounded(Vector3(0.012, 0.004, 0.016), 0.0018, Vector3(0.048, 0.022, -0.014), "#5d6f8a r0.95", mitten).rotation.y = -0.55
			mitten.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.35, 0)), mitten.pose.origin)
			return mitten
		3:
			return _paper(tree, "slip", "Folded slip", Vector2(0.09, 0.11), "Lift the leaf\nwith two fingers.\nShe minds\nthe cold.", "hand", Color("23304a"), "\"Lift the leaf with two fingers. She minds the cold.\"")
		4:
			var marble := _held("marble", "Green marble", "Look through", Vector3(0.036, 0.036, 0.036), func(player: Player) -> void:
				_say(player, "The whole tree, upside down. Someone is under it."))
			tree.ball(0.018, Vector3.UP * 0.018, "#4f9a78 r0.03 a0.55", marble)
			tree.part(_swirl(), Vector3.UP * 0.018, marble)
			return marble
		5:
			return _paper(tree, "ticket", "Ticket stub", Vector2(0.1, 0.055), "VERDIGRIS\nCONSERVATORY\nADMIT ONE", "serif_bold", Color("1f3d30"), "\"Keep this half to be let out.\"")
		6:
			var bird := _held("bird", "Tin bird", "Wind", Vector3(0.06, 0.06, 0.09), func(player: Player) -> void:
				Sounds.play(player, "greenhouse_tree_bird", Vector3.ZERO, -8.0)
				_say(player, "Four notes, and then it listens."))
			var flora := Flora.new(5)
			flora.blob(Vector3(0, 0.03, 0), Vector3(0.018, 0.019, 0.03), Color("3f6b5c"), 7, 12)
			flora.blob(Vector3(0, 0.051, 0.022), Vector3(0.013, 0.013, 0.014), Color("b0693c"), 6, 10)
			flora.stem([Vector3(0, 0.05, 0.033), Vector3(0, 0.048, 0.046)], 0.004, 0.0005, Color("b8924a"), 5)
			for side: float in [-1.0, 1.0]:
				flora.leaf(Transform3D(Basis(Vector3.BACK, side * -1.1), Vector3(side * 0.016, 0.036, 0.018)), 0.056, 0.026, 6.0, Color("2f5548"), Color("b8924a"), [0.5, 1.0, 0.7, 0.0], 4.0, 0.0)
				flora.blob(Vector3(side * 0.0115, 0.054, 0.028), Vector3.ONE * 0.0022, Color("14110e"))
				flora.stem([Vector3(side * 0.008, 0.014, 0.004), Vector3(side * 0.009, 0.0, 0.006)], 0.0015, 0.0015, Color("b8924a"), 4)
			flora.leaf(Flora.aim(Vector3(0, 0.034, -0.024), 0.0, 14.0), 0.04, 0.02, 0.0, Color("2f5548"), Color("b8924a"), [0.4, 0.8, 1.0], 6.0, 0.0)
			tree.part(flora.mesh(Flora.material(0.7, 0.0, 0.0)), Vector3.ZERO, bird)
			bird.pose = Transform3D(Basis(Vector3.UP, -2.3), bird.pose.origin)
			return bird
	return _paper(tree, "label", "Plant label", Vector2(0.11, 0.06), "Hedera helix\n\"Ivy\"\nMoved upstairs", "serif", Color("ece6d2"), "\"Moved upstairs.\" It does not say when.", "#1f3d30 r0.5")


static func _held(id: String, title: String, verb: String, size: Vector3, use: Callable) -> Held:
	var held := Held.new(StringName("greenhouse_keepsake:" + id), title, size)
	held.verb = verb
	held.on_use = use
	held.mass = 0.05
	held.pose.origin = Vector3(0.13, -0.17, -0.34)
	return held


static func _say(player: Player, words: String) -> void:
	Captions.say(player, words)


## A flat round thing that faces the player.
static func _disc(tree: Prop, held: Held, radius: float, depth: float, up: float, forward: float, material: String) -> void:
	tree.cylinder(radius, depth, Vector3(0, up, forward), material, held).rotation.x = PI / 2.0


## A card or slip standing up, with its words on the front.
static func _paper(tree: Prop, id: String, title: String, size: Vector2, words: String, font: String, ink: Color, said: String, material := "#e2d6b8 r0.9") -> Held:
	var paper := _held(id, title, "Read", Vector3(size.x, 0.02, size.y), func(player: Player) -> void:
		Sounds.play(player, "page", Vector3.ZERO, -10.0)
		_say(player, said))
	tree.box(Vector3(size.x, size.y, 0.0012), Vector3(0, size.y / 2.0, 0), material, paper)
	var lines := words.count("\n") + 1
	tree.words(words, size.y / (lines * 1.75), Vector3(0, size.y / 2.0, 0.0012), ink, font, paper)
	if id == "slip": # Its fold.
		tree.box(Vector3(size.x, 0.0008, 0.0016), Vector3(0, size.y / 2.0, 0), "#b9ab88 r0.9", paper)
	paper.pose = Transform3D(Basis.from_euler(Vector3(-0.25, -0.25, 0.05)), paper.pose.origin)
	return paper


static func _swirl() -> ArrayMesh:
	var flora := Flora.new(2)
	flora.leaf(Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0, 0, 0.012)), 0.024, 0.012, 70.0, Color("d8c060"), Color("e8e0b0"), [0.2, 1.0, 1.0, 0.2], 30.0, 0.0)
	return flora.mesh(Flora.material(0.6, 0.0, 0.0))
