class_name BarMatches
extends Prop
## A brandy glass of house matchbooks. The bar's number is inside the cover.

const NUMBER := "EL 5-1162"


func _ready() -> void:
	var bowl := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.041, 0.003), Vector2(0.008, 0.012), Vector2(0.008, 0.03), Vector2(0.05, 0.055), Vector2(0.068, 0.095), Vector2(0.06, 0.145), Vector2(0.0585, 0.145), Vector2(0.066, 0.095), Vector2(0.048, 0.0575), Vector2(0, 0.036)]), null, 30), Vector3.ZERO)
	bowl.material_override = BarGlass.clear_glass()
	for i: int in 9:
		var book := make(false)
		book.position = Vector3(cos(i * 2.1) * 0.026, 0.062 + i * 0.007, sin(i * 2.1) * 0.022)
		book.rotation = Vector3(0.9 * sin(i * 1.9), i * 1.3, 0.5 * cos(i * 2.6))
		add_child(book)
	handle("Take a matchbook", Vector3(0.15, 0.16, 0.15), Vector3(0, 0.08, 0), func(player: Player) -> void:
		sound("page", Vector3(0, 0.1, 0), -16.0, 1.5)
		Hands.of(player).take(book_to_carry()))


## A closed matchbook lying on its back, about 5 cm long.
static func make(with_words := true) -> Node3D:
	var root := Node3D.new()
	BarMesh.once("matchbook", root, func() -> void: _fold(root))
	if with_words:
		for line: Array in [["The", 0.0055, -0.0165], ["Eleventh", 0.0085, -0.009], ["Frame", 0.0085, 0.0005], ["BOWL & LOUNGE", 0.0033, 0.0095]]:
			var label := Label3D.new()
			label.text = line[0]
			label.font = Lettering.font("bold" if line[2] > 0.005 else "script")
			label.font_size = 64
			label.pixel_size = float(line[1]) / 64.0
			label.outline_size = 0
			label.modulate = Color("f3e6c8") if line[2] > 0.005 else Color("ffb469")
			label.position = Vector3(0, 0.0056, line[2])
			label.rotation.x = -PI / 2.0
			label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			root.add_child(label)
	return root


static func _fold(root: Node3D) -> void:
	var parts: Array[Array] = [[Vector3(0.038, 0.005, 0.048), Vector3(0, 0.0028, 0), "#1d6b6e r0.5"], [Vector3(0.0385, 0.0056, 0.007), Vector3(0, 0.0028, 0.021), "#3a2a24 r0.95"], [Vector3(0.0385, 0.0054, 0.002), Vector3(0, 0.0028, 0.0155), "#efe2c6 r0.6"]]
	for piece: Array in parts:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.box_mesh(piece[0], piece[2])
		node.position = piece[1]
		root.add_child(node)


static func book_to_carry() -> Held:
	var item := Held.new(&"matchbook", "Matchbook", Vector3(0.04, 0.008, 0.05))
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.12, -0.13, -0.3))
	item.add_child(make())
	item.verb = "Open"
	item.data = {"left": 10, "read": false, "burning": false}
	item.on_use = func(player: Player) -> void:
		if not item.data.read:
			item.data.read = true
			item.verb = "Strike a match"
			Sounds.play(player.camera, "page", Vector3(0, -0.1, -0.3), -16.0, 1.6)
			Captions.say(item, "Inside the cover: %s. Ten matches." % NUMBER)
		elif not item.data.burning and int(item.data.left) > 0:
			_strike(item, player)
		Hands.of(player).describe()
	return item


static func _strike(item: Held, player: Player) -> void:
	item.data.burning = true
	item.data.left = int(item.data.left) - 1
	if int(item.data.left) == 0:
		item.title = "Empty matchbook"
		item.verb = ""
	Sounds.play(player.camera, "bowling_bar_match", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.95, 1.1))
	var stick := Node3D.new()
	stick.position = Vector3(-0.05, 0.01, -0.02)
	stick.rotation.z = 0.25
	item.add_child(stick)
	var wood := MeshInstance3D.new()
	wood.mesh = Blocks.box_mesh(Vector3(0.002, 0.045, 0.002), "#e0cda4 r0.8")
	stick.add_child(wood)
	var flame := MeshInstance3D.new()
	flame.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0035, 0.004), Vector2(0.004, 0.009), Vector2(0.002, 0.018), Vector2(0, 0.024)]), Blocks.material("#ffc060 g3.5"), 12)
	flame.position.y = 0.021
	stick.add_child(flame)
	var light := OmniLight3D.new()
	light.position.y = 0.05
	light.light_color = Color("ffb060")
	light.light_energy = 0.5
	light.omni_range = 2.0
	light.light_specular = 0.2
	stick.add_child(light)
	var tween := item.create_tween()
	tween.tween_method(func(time: float) -> void:
		var flutter := 1.0 + 0.12 * sin(time * 31.0) + 0.08 * sin(time * 47.0)
		flame.scale = Vector3(1, flutter, 1) * minf(1.0, (6.0 - time) * 1.5)
		light.light_energy = 0.5 * flutter * minf(1.0, (6.0 - time) * 1.5), 0.0, 6.0, 6.0)
	tween.tween_callback(func() -> void:
		stick.queue_free()
		item.data.burning = false)
