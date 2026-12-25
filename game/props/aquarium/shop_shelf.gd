extends Prop
## Jars of shells, books and small boxes. Shells can be held to the ear, and two
## of the books are worth opening.

const SHELLS: Array[String] = ["Whelk", "Moon snail", "Scallop", "Cowrie"]


func _ready() -> void:
	_fill_jars()
	_fill_books()
	ShopKit.hide_far(self)
	words("SHELLS AND BOOKS", 0.05, Vector3(0, 1.825, 0.215), Color("d9b46a"), "deco")
	for i: int in 4:
		handle("Take a shell", Vector3(0.24, 0.3, 0.26), Vector3(-0.72 + i * 0.48, 1.15, 0), _take.bind(i))
	PictureDocument.place(self, ShopKit.SHOP + "guide", ShopKit.place(Vector3(-0.45, 1.6, 0.05), Vector3(-0.3, 0, 0)), true)
	PictureDocument.place(self, ShopKit.SHOP + "song", ShopKit.place(Vector3(0.5, 1.59, 0.05), Vector3(-0.3, 0, 0)), true)


## `fine` ones are for holding; the rest lie in heaps. tools/assets/sea_things.py shapes them.
static func shell(kind: int, fine := false) -> Mesh:
	return Sculpted.mesh("aquarium_sea_things", ["whelk", "moon_snail", "scallop", "cowrie"][kind] + ("" if fine else "_small"))


func _fill_jars() -> void:
	var glass := ShopMesh.new()
	var lids := ShopMesh.new()
	for i: int in 4:
		var x := -0.72 + i * 0.48
		glass.turned([Vector2(0.09, 0), Vector2(0.105, 0.012), Vector2(0.105, 0.19), Vector2(0.085, 0.215), Vector2(0.085, 0.235)], Vector3(x, 1.002, 0), Color.WHITE, 22)
		lids.turned([Vector2(0.088, 0), Vector2(0.092, 0.004), Vector2(0.092, 0.018), Vector2(0.03, 0.028), Vector2(0.012, 0.034), Vector2(0.016, 0.046), Vector2(0, 0.055)], Vector3(x, 1.236, 0), Color("c8924a"), 20)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shell(i)
		many.instance_count = 13
		for j: int in 13:
			var way := j * 2.4
			var off := 0.064 * sqrt(fmod(j * 0.37, 1.0))
			many.set_instance_transform(j, ShopKit.place(Vector3(x + cos(way) * off, 1.012 + (j / 13.0) * 0.14, sin(way) * off), Vector3(j * 1.3, j * 2.1, j * 0.7), 0.62 if i < 3 else 0.85))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
	part(glass.commit(Blocks.material("#e6f4ee r0.04 a0.09")), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part(lids.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO)


## Rows of spines on the lower shelves, and stands for the two on show.
func _fill_books() -> void:
	var mesh := ShopMesh.new()
	var cloth: Array[Color] = [Color("1c5a54"), Color("5b2418"), Color("17324a"), Color("b98a3a"), Color("3a4a34"), Color("7a4a5a")]
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for shelf: float in [0.12, 0.56]:
		var x := -0.9
		while x < 0.86:
			var thick := random.randf_range(0.02, 0.05)
			var tall := random.randf_range(0.2, 0.32)
			if random.randf() < 0.07:
				x += 0.09
				continue
			var tint: Color = cloth[random.randi() % cloth.size()]
			mesh.block(Vector3(thick - 0.002, tall, 0.2), Vector3(x + thick / 2.0, shelf + tall / 2.0, 0.03), tint)
			for band: float in [0.14, 0.8]:
				mesh.block(Vector3(thick - 0.001, 0.006, 0.0), Vector3(x + thick / 2.0, shelf + tall * band, 0.1306), Color("d9b46a"))
			x += thick
	for x: float in [-0.45, 0.5]:
		mesh.block(Vector3(0.18, 0.012, 0.08), Vector3(x, 1.476, 0.07), Color("4a2e1c"))
		mesh.block(Vector3(0.17, 0.225, 0.02), Vector3(x, 1.593, 0.037), cloth[0] if x < 0 else cloth[1], Vector3(-0.3, 0, 0))
	for i: int in 3: # Boxed sets of nothing in particular, stacked.
		mesh.block(Vector3(0.2 - i * 0.02, 0.06, 0.16), Vector3(0.02, 1.472 + i * 0.061, 0), [Color("d8cfae"), Color("1c5a54"), Color("b0502c")][i], Vector3(0, i * 0.2 - 0.15, 0))
	part(mesh.commit(ShopMesh.finish(0.75)), Vector3.ZERO)


func _take(player: Player, kind: int) -> void:
	sound("aquarium_token", Vector3(-0.72 + kind * 0.48, 1.2, 0), -16.0, 0.6)
	var held := Held.new(&"shell", SHELLS[kind], Vector3(0.06, 0.06, 0.06))
	held.data = {"price": 1}
	var toy := MeshInstance3D.new()
	toy.mesh = shell(kind, true)
	toy.position.y = 0.025 if kind == 0 else 0.0
	toy.scale = Vector3.ONE * (0.85 if kind < 2 else 1.0)
	held.add_child(toy)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)), Vector3(0.11, -0.13, -0.28))
	held.verb = "Listen"
	held.on_use = func(by: Player) -> void:
		if held.has_meta(&"listening"):
			return
		held.set_meta(&"listening", true)
		var rest := held.pose
		var lift := held.create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(held, "pose:origin", Vector3(0.2, -0.02, -0.14), 0.5)
		Sounds.play(by.camera, "aquarium_shell", Vector3(0.15, 0, 0), -6.0)
		lift.tween_interval(3.6)
		lift.tween_callback(func() -> void:
			Captions.say(held, "It sounds like the sea."))
		lift.tween_interval(1.0)
		lift.tween_property(held, "pose:origin", rest.origin, 0.5)
		lift.tween_callback(func() -> void: held.remove_meta(&"listening"))
	Hands.of(player).take(held)
