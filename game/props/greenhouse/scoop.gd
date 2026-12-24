class_name GreenhouseScoop
## The soil scoop: carries soil to pots and trays, and digs plants up when empty.

const HOLDS := 4


static func make(soil: int, rich: bool) -> Held:
	var scoop := Held.new(&"greenhouse_scoop", "Soil scoop", Vector3(0.1, 0.06, 0.28))
	scoop.data = {"soil": 0, "rich": false}
	scoop.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.3, 0)), Vector3(0.19, -0.27, -0.46))
	var steel := Blocks.material("#aab0b0 r0.35 m0.85")
	var trough := PackedVector2Array()
	for i: int in 13:
		var angle := PI + PI * i / 12.0
		trough.append(Vector2(cos(angle) * 0.042, 0.042 + sin(angle) * 0.04))
	for i: int in 13:
		var angle := TAU - PI * i / 12.0
		trough.append(Vector2(cos(angle) * 0.0395, 0.042 + sin(angle) * 0.0375))
	_piece(scoop, Shapes.prism(trough, 0.14, steel), Vector3(0, 0, -0.07))
	var back := PackedVector2Array()
	for i: int in 13:
		var angle := PI + PI * i / 12.0
		back.append(Vector2(cos(angle) * 0.042, 0.042 + sin(angle) * 0.04))
	_piece(scoop, Shapes.prism(back, 0.003, steel), Vector3(0, 0, 0.001))
	_piece(scoop, Shapes.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, 0.034, 0.03)]), 0.007, steel), Vector3.ZERO)
	_piece(scoop, Shapes.tube(PackedVector3Array([Vector3(0, 0.034, 0.028), Vector3(0, 0.036, 0.06), Vector3(0, 0.038, 0.125)]), 0.0125, Blocks.material("#6d452a r0.5")), Vector3.ZERO)
	var load := _piece(scoop, Shapes.sphere(Vector3(0.076, 0.05, 0.132), Blocks.material("#2a1f18 r0.95"), 16), Vector3(0, 0.036, -0.07))
	load.name = "Load"
	scoop.on_use = func(player: Player) -> void:
		if int(scoop.data.soil) > 0:
			fill(scoop, 0, false)
			Sounds.play(player.camera, "greenhouse_soil", Vector3(0, -0.5, -0.5), -8.0)
			GreenhouseCan.stain(player, Color(0.09, 0.06, 0.04, 0.9), 0.12)
			Hands.of(player).describe()
	fill(scoop, soil, rich)
	return scoop


static func fill(scoop: Held, soil: int, rich: bool) -> void:
	scoop.data["soil"] = soil
	scoop.data["rich"] = rich
	scoop.verb = "Tip out" if soil > 0 else ""
	var load := scoop.get_node(^"Load") as MeshInstance3D
	load.visible = soil > 0
	load.scale.y = 0.4 + 0.6 * soil / HOLDS
	load.material_override = Blocks.material("#17100d r0.85" if rich else "#2a1f18 r0.95")


## Uses up enough for one pot.
static func spend(scoop: Held) -> void:
	fill(scoop, int(scoop.data.soil) - 1, bool(scoop.data.rich))
	var hands := scoop.get_parent() as Hands
	if hands != null:
		hands.describe()


static func _piece(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node
