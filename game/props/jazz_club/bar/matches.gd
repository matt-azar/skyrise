class_name LullBarMatches
extends Prop
## A cut-glass bowl of the club's matchbooks. The cover gives the address the club admits to.


func _ready() -> void:
	var bowl := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.045, 0.004), Vector2(0.066, 0.035), Vector2(0.074, 0.062), Vector2(0.072, 0.063), Vector2(0.062, 0.037), Vector2(0.04, 0.009), Vector2(0, 0.008)]), null, 12), Vector3.ZERO)
	bowl.material_override = BarGlass.clear_glass()
	for i: int in 9:
		var one := book()
		one.position = Vector3(cos(i * 2.1) * 0.022, 0.014 + i * 0.0068, sin(i * 2.1) * 0.02)
		one.rotation = Vector3(0.45 * sin(i * 1.9), i * 1.3, 0.35 * cos(i * 2.6))
		add_child(one)
	handle("Take a matchbook", Vector3(0.16, 0.12, 0.16), Vector3(0, 0.05, 0), func(player: Player) -> void:
		sound("page", Vector3(0, 0.1, 0), -16.0, 1.5)
		var item := Held.new(&"matchbook", "Matchbook", Vector3(0.04, 0.008, 0.05))
		item.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.12, -0.13, -0.3))
		var cover := book()
		item.add_child(cover)
		for line: Array in [["The Lull", 0.0085, -0.006, "deco"], ["Dry Goods", 0.0042, 0.006, "deco"]]:
			var label := words(line[0], line[1], Vector3(0, 0.0057, line[2]), Color("e6b48a"), line[3], cover)
			label.rotation.x = -PI / 2.0
		item.verb = "Open"
		item.data = {"left": 9, "read": false, "burning": false}
		item.on_use = func(by: Player) -> void:
			if not item.data.read:
				item.data.read = true
				item.verb = "Strike a match"
				Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -16.0, 1.6)
				Captions.say(item, "Inside the cover: \"If found, you were never here.\" Nine matches.")
			elif not item.data.burning and int(item.data.left) > 0:
				BarMatches._strike(item, by)
			Hands.of(by).describe()
		Hands.of(player).take(item))


static func book() -> Node3D:
	var root := Node3D.new()
	BarMesh.once("lull matchbook", root, func() -> void:
		for piece: Array in [[Vector3(0.038, 0.005, 0.048), Vector3(0, 0.0028, 0), "#18203f r0.5"], [Vector3(0.0385, 0.0056, 0.007), Vector3(0, 0.0028, 0.021), "#3a2a24 r0.95"], [Vector3(0.0385, 0.0054, 0.002), Vector3(0, 0.0028, 0.0155), "#c77a55 r0.3 m0.9"],
				[Vector3(0.0385, 0.0054, 0.001), Vector3(0, 0.0028, -0.018), "#c77a55 r0.3 m0.9"]]:
			var node := MeshInstance3D.new()
			node.mesh = Blocks.box_mesh(piece[0], piece[2])
			node.position = piece[1]
			root.add_child(node))
	return root
