class_name OfficeItems
## The small things in Halvorsen Tate's drawers, and helpers its props share.
## What lies where is in data/office_machines.json.

const DATA := "res://data/office_machines.json"
const NOTEPADS := "res://art/models/office_notepads/office_notepads.gltf"
const STATIONERY := "res://art/models/stationery_supplies/stationery_supplies.gltf"
const ANSWERS: Array[String] = [
	"Ask the elevator.", "Yes, but not on this floor.", "It has already happened.", "No.",
	"Try the stairs.", "Someone else asked that.", "Not while you are holding me.", "Yes.",
]

static var _data: Dictionary = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _local: Dictionary[String, Material] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


## A number that belongs to a prop's name, so copies differ but never change.
## Copies of a repeated prop count upward, so neighbors never match.
static func number_of(node: Node) -> int:
	var words := String(node.name).split("_")
	if words.size() >= 3 and words[-1].is_valid_int() and words[-2].is_valid_int():
		return (words[-2].to_int() - 1) * 8 + words[-1].to_int() - 1
	return String(node.name).md5_text().left(6).hex_to_int()


## The floor a prop is on, such as "office".
static func floor_of(node: Node) -> String:
	var floors := FloorManager.containing(node)
	return String(Building.stop_at(floors.level).get("floor", "")) if floors != null else ""


## Calls back when the player picks something up or lets go, and once now. This
## spares props from checking every frame.
static func watch_hands(node: Node, changed: Callable) -> void:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.camera == null:
		changed.call(null)
		return
	var hands := Hands.of(player)
	var look := func() -> void: changed.call(hands.item)
	hands.child_order_changed.connect(look)
	# The hands outlive the floor, so stop calling back once the prop is gone.
	node.tree_exiting.connect(func() -> void: hands.child_order_changed.disconnect(look), CONNECT_ONE_SHOT)
	changed.call(hands.item)


## One mesh from several, with a surface for each material. Each part is
## [mesh, transform]. Parts lose their texture coordinates.
static func merge(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for entry: Array in parts:
		var mesh := entry[0] as Mesh
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(plain, 0, entry[1])
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	return merged


static func at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))


## Keeps a mesh made once for everything that asks by the same name.
static func shared(id: String, build: Callable) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = build.call()
	return _meshes[id]


## A material whose pattern moves with the thing it is on. The building's own
## wood is laid out in world space and would slide over a swinging door.
static func moving(id: String) -> Material:
	if not _local.has(id):
		var copy := Blocks.material(id).duplicate() as StandardMaterial3D
		copy.uv1_world_triplanar = false
		_local[id] = copy
	return _local[id]


## One part of a downloaded set, with its material.
static func model(scene: String, part: String) -> Mesh:
	return shared(part, func() -> Mesh:
		var root := (load(scene) as PackedScene).instantiate()
		var mesh := (root.get_node(part) as MeshInstance3D).mesh
		root.free()
		return mesh)


static func add(parent: Node3D, mesh: Mesh, place := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = place
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func has_item(id: String) -> bool:
	return (data().items as Dictionary).has(id)


## Makes one of the finds as something to carry.
static func make(id: String) -> Held:
	var words: Dictionary = data().items[id]
	var held := Held.new(StringName(id), words.title, Vector3(0.09, 0.05, 0.09))
	held.verb = words.get("verb", "")
	if words.has("says"):
		var says: Array = words.says
		held.on_use = func(player: Player) -> void:
			var turn: int = held.data.get("turn", 0)
			held.data["turn"] = turn + 1
			if words.has("sound"):
				Sounds.play(held, words.sound, Vector3.ZERO, words.get("volume", -8.0), words.get("pitch", 1.0))
			_nudge(held)
			if not String(says[turn % says.size()]).is_empty():
				Captions.say(player, says[turn % says.size()])
	_shape(id, held)
	return held


## A small movement of the hand, so using a thing is felt.
static func _nudge(held: Held) -> void:
	var tween := held.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(held, "rotation:x", held.pose.basis.get_euler().x + 0.35, 0.07)
	tween.tween_property(held, "rotation:x", held.pose.basis.get_euler().x, 0.16)


static func _shape(id: String, held: Held) -> void:
	match id:
		"stapler":
			held.size = Vector3(0.045, 0.06, 0.15)
			_put(held, Blocks.rounded_mesh(Vector3(0.04, 0.012, 0.15), 0.005, "plastic_black"), 0, 0.006, 0)
			_put(held, Blocks.rounded_mesh(Vector3(0.032, 0.022, 0.145), 0.01, "#d98a2b r0.35"), 0, 0.042, 0).rotation.x = -0.1
			_put(held, Blocks.box_mesh(Vector3(0.02, 0.01, 0.13), "chrome"), 0, 0.028, 0).rotation.x = -0.08
		"snow_globe":
			held.size = Vector3(0.09, 0.11, 0.09)
			_put(held, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.038, 0.025), Vector2(0, 0.025)]), Blocks.material("#4a2f1e r0.4")), 0, 0, 0)
			_put(held, Blocks.box_mesh(Vector3(0.014, 0.045, 0.014), "#3a4650 r0.4"), 0, 0.047, 0)
			_put(held, Blocks.box_mesh(Vector3(0.004, 0.012, 0.004), "neon_amber"), 0, 0.075, 0)
			_put(held, Shapes.sphere(Vector3.ONE * 0.08, Blocks.material("#dcecf4 r0.02 a0.18")), 0, 0.062, 0)
			var snow := Node3D.new()
			held.add_child(snow)
			var flake := Blocks.box_mesh(Vector3.ONE * 0.0018, "#ffffff g0.5")
			for i: int in 26:
				var angle := i * 2.4
				_put(snow, flake, cos(angle) * 0.006 * (i % 5), 0.03, sin(angle) * 0.006 * (i % 5))
			held.on_use = func(player: Player) -> void:
				Sounds.play(held, "slurp", Vector3.ZERO, -26.0, 1.6)
				_nudge(held)
				for i: int in snow.get_child_count():
					var bit := snow.get_child(i) as Node3D
					bit.position.y = 0.062 + 0.026 * sin(i * 1.7)
					bit.create_tween().tween_property(bit, "position:y", 0.027, 2.0 + (i % 7) * 0.4)
				Captions.say(player, "Skyrise, very small, in the snow. One window is lit.")
		"rubber_band_ball":
			held.size = Vector3(0.08, 0.08, 0.08)
			_put(held, Shapes.sphere(Vector3.ONE * 0.072, Blocks.material("#b98a55 r0.8")), 0, 0.038, 0)
			for i: int in 9:
				var band := TorusMesh.new()
				band.inner_radius = 0.0335
				band.outer_radius = 0.0385
				band.rings = 20
				band.ring_segments = 6
				band.material = Blocks.material(["#c25b3a r0.7", "#3d5c86 r0.7", "#d9a441 r0.7"][i % 3])
				_put(held, band, 0, 0.038, 0).rotation = Vector3(i * 0.7, i * 1.1, i * 0.4)
		"mitten":
			held.size = Vector3(0.09, 0.03, 0.13)
			_put(held, Blocks.rounded_mesh(Vector3(0.065, 0.022, 0.085), 0.011, "#a8432f r0.95"), 0, 0.012, -0.02)
			_put(held, Blocks.rounded_mesh(Vector3(0.022, 0.018, 0.045), 0.009, "#a8432f r0.95"), 0.04, 0.011, 0.0).rotation.y = -0.5
			_put(held, Blocks.rounded_mesh(Vector3(0.056, 0.026, 0.032), 0.01, "#e8dfcf r0.95"), 0, 0.013, 0.036)
		"mints":
			held.size = Vector3(0.08, 0.025, 0.055)
			_put(held, Blocks.rounded_mesh(Vector3(0.078, 0.02, 0.052), 0.008, "#d8dcd6 r0.3 m0.6"), 0, 0.01, 0)
			_put(held, Blocks.box_mesh(Vector3(0.05, 0.001, 0.026), "#28415e r0.4"), 0, 0.0206, 0)
		"harmonica":
			held.size = Vector3(0.11, 0.03, 0.03)
			_put(held, Blocks.rounded_mesh(Vector3(0.1, 0.008, 0.026), 0.003, "chrome"), 0, 0.021, 0)
			_put(held, Blocks.box_mesh(Vector3(0.1, 0.009, 0.024), "#6a3a24 r0.6"), 0, 0.0125, 0)
			_put(held, Blocks.rounded_mesh(Vector3(0.1, 0.008, 0.026), 0.003, "chrome"), 0, 0.004, 0)
			for i: int in 10:
				_put(held, Blocks.box_mesh(Vector3(0.005, 0.005, 0.001), "#101010 r0.9"), -0.04 + i * 0.0089, 0.0125, 0.0122)
		"flashlight":
			held.size = Vector3(0.04, 0.04, 0.16)
			held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.22, -0.45))
			var tube := _put(held, Blocks.cylinder_mesh(Vector3(0.026, 0.12, 0.026), "#c98a2c r0.35"), 0, 0.018, 0.02)
			tube.rotation.x = PI / 2.0
			var head := _put(held, Blocks.cylinder_mesh(Vector3(0.038, 0.035, 0.038), "plastic_black"), 0, 0.018, -0.055)
			head.rotation.x = PI / 2.0
			var lens := _put(held, Blocks.cylinder_mesh(Vector3(0.032, 0.002, 0.032), "#d8d8d0 r0.1"), 0, 0.018, -0.0735)
			lens.rotation.x = PI / 2.0
			var beam := SpotLight3D.new()
			beam.position = Vector3(0, 0.018, -0.09)
			beam.light_color = Color(1, 0.93, 0.78)
			beam.light_energy = 5.0
			beam.spot_range = 14.0
			beam.spot_angle = 24.0
			beam.light_bake_mode = Light3D.BAKE_DISABLED
			beam.hide()
			held.add_child(beam)
			held.on_use = func(player: Player) -> void:
				beam.visible = not beam.visible
				(lens.mesh as CylinderMesh).material = Blocks.material("lamp_glow" if beam.visible else "#d8d8d0 r0.1")
				held.verb = "Switch off" if beam.visible else "Switch on"
				Sounds.play(held, "click", Vector3.ZERO, -10.0, 1.2)
				Hands.of(player).describe()
		"room_key":
			held.size = Vector3(0.05, 0.015, 0.11)
			_put(held, Blocks.rounded_mesh(Vector3(0.032, 0.006, 0.055), 0.003, "#c8862a r0.45"), 0, 0.004, 0.028)
			_put(held, Blocks.rounded_mesh(Vector3(0.022, 0.003, 0.022), 0.0014, "chrome"), 0, 0.004, -0.018)
			_put(held, Blocks.box_mesh(Vector3(0.007, 0.003, 0.034), "chrome"), 0, 0.004, -0.044)
			_put(held, Blocks.box_mesh(Vector3(0.006, 0.003, 0.004), "chrome"), 0.005, 0.004, -0.054)
			_label(held, "30½", 0.014, Vector3(0, 0.0076, 0.03), Color("2a2018"))
		"paper_crown":
			held.size = Vector3(0.17, 0.08, 0.17)
			var gold := Blocks.material("#d79a2e r0.7")
			for i: int in 8:
				var angle := TAU * i / 8.0
				var leaf := _put(held, Shapes.prism(PackedVector2Array([Vector2(-0.031, 0), Vector2(0.031, 0), Vector2(0.031, 0.035), Vector2(0, 0.075), Vector2(-0.031, 0.035)]), 0.001, gold), sin(angle) * 0.075, 0, cos(angle) * 0.075)
				leaf.rotation.y = angle
		"golf_ball":
			held.size = Vector3(0.045, 0.045, 0.045)
			_put(held, Shapes.sphere(Vector3.ONE * 0.043, Blocks.material("#f2f0ea r0.35")), 0, 0.0215, 0)
			_label(held, "4", 0.012, Vector3(0, 0.0435, 0), Color("28415e"))
		"answer_ball":
			held.size = Vector3(0.09, 0.09, 0.09)
			_put(held, Shapes.sphere(Vector3.ONE * 0.09, Blocks.material("#14161a r0.12")), 0, 0.045, 0)
			_put(held, Blocks.cylinder_mesh(Vector3(0.04, 0.004, 0.04), "#1c3f66 r0.1 g0.4"), 0, 0.0885, 0)
			held.on_use = func(player: Player) -> void:
				Sounds.play(held, "slurp", Vector3.ZERO, -24.0, 1.2)
				_nudge(held)
				Captions.say(player, "The ball says: " + ANSWERS[randi() % ANSWERS.size()])
		"stress_ball":
			held.size = Vector3(0.07, 0.07, 0.07)
			var ball := _put(held, Shapes.sphere(Vector3.ONE * 0.068, Blocks.material("#28415e r0.9")), 0, 0.034, 0)
			_label(held, "HT", 0.02, Vector3(0, 0.0685, 0), Color("efe8d6"))
			held.on_use = func(_player: Player) -> void:
				Sounds.play(held, "splat", Vector3.ZERO, -24.0, 1.7)
				var squeeze := ball.create_tween().set_trans(Tween.TRANS_SINE)
				squeeze.tween_property(ball, "scale", Vector3(0.7, 1.05, 1.2), 0.1)
				squeeze.tween_property(ball, "scale", Vector3.ONE, 0.5)
		"calculator":
			held.size = Vector3(0.08, 0.015, 0.13)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.14, -0.13, -0.33))
			_put(held, Blocks.rounded_mesh(Vector3(0.075, 0.012, 0.125), 0.005, "#d5cfbf r0.5"), 0, 0.006, 0)
			_put(held, Blocks.box_mesh(Vector3(0.06, 0.001, 0.022), "#8fa08a r0.2"), 0, 0.0126, -0.042)
			var keys: Array = []
			for i: int in 16:
				keys.append([Blocks.rounded_mesh(Vector3(0.011, 0.005, 0.01), 0.002, "#c8862a r0.5" if i == 15 else "plastic_black"),
						at(-0.0235 + (i % 4) * 0.0157, 0.0135, -0.012 + floori(i / 4.0) * 0.0165)])
			_put(held, merge(keys), 0, 0, 0)
			var digits := _label(held, "30", 0.016, Vector3(0.027, 0.0134, -0.042), Color("1c241c"), "terminal")
			digits.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			held.on_use = func(_player: Player) -> void:
				var turn: int = held.data.get("turn", 0) + 1
				held.data["turn"] = turn
				digits.text = str(30 + turn) if turn < 6 else ["ALONE", "NOT ALONE", "30"][mini(turn - 6, 2)]
				if turn >= 8:
					held.data["turn"] = 0
				Sounds.play(held, "click", Vector3.ZERO, -14.0, 1.5)
		"music_box":
			held.size = Vector3(0.08, 0.06, 0.07)
			_put(held, Blocks.rounded_mesh(Vector3(0.08, 0.045, 0.06), 0.004, "#4a2f1e r0.35"), 0, 0.0225, 0)
			_put(held, Blocks.box_mesh(Vector3(0.064, 0.002, 0.044), "#c8a050 r0.3 m0.8"), 0, 0.046, 0)
			var crank := _put(held, Blocks.box_mesh(Vector3(0.004, 0.03, 0.004), "chrome"), 0.045, 0.026, 0)
			held.on_use = func(_player: Player) -> void:
				if held.has_node(^"Tune"):
					held.get_node(^"Tune").free()
					return
				var tune := AudioStreamPlayer3D.new()
				tune.name = "Tune"
				tune.stream = Sounds.stream("music_box")
				tune.bus = Sounds.ROOM_BUS
				tune.volume_db = -8.0
				tune.finished.connect(tune.queue_free)
				held.add_child(tune)
				tune.play()
				tune.create_tween().tween_property(crank, "rotation:x", TAU * 8.0, tune.stream.get_length()).from(0.0)
		"desk_bell":
			held.size = Vector3(0.08, 0.055, 0.08)
			_put(held, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.036, 0.008), Vector2(0, 0.008)]), Blocks.material("plastic_black")), 0, 0, 0)
			_put(held, Shapes.lathe(PackedVector2Array([Vector2(0.036, 0.01), Vector2(0.033, 0.024), Vector2(0.024, 0.036), Vector2(0.01, 0.042), Vector2(0, 0.043)]), Blocks.material("chrome")), 0, 0, 0)
			_put(held, Blocks.cylinder_mesh(Vector3(0.008, 0.01, 0.008), "chrome"), 0, 0.048, 0)
		"dice":
			held.size = Vector3(0.06, 0.02, 0.04)
			for i: int in 2:
				_put(held, Blocks.rounded_mesh(Vector3.ONE * 0.018, 0.003, "#e9e0cc r0.4"), -0.014 + i * 0.03, 0.009, 0.004 * i).rotation.y = i * 0.6
				_put(held, Blocks.cylinder_mesh(Vector3(0.005, 0.001, 0.005), "#8a2a20 r0.5"), -0.014 + i * 0.03, 0.0185, 0.004 * i)
		"name_badge":
			held.size = Vector3(0.09, 0.012, 0.06)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.12, -0.12, -0.3))
			_put(held, Blocks.rounded_mesh(Vector3(0.088, 0.003, 0.058), 0.0014, "#f2f0ea r0.4"), 0, 0.0015, 0)
			_put(held, Blocks.box_mesh(Vector3(0.088, 0.0006, 0.019), "#28415e r0.4"), 0, 0.0034, -0.0195)
			_label(held, "HALVORSEN TATE", 0.0075, Vector3(0, 0.0042, -0.0195), Color("efe8d6"), "sign")
			_label(held, "IVY", 0.024, Vector3(0, 0.0042, 0.009), Color("26304a"), "hand")
		"left_shoe":
			held.size = Vector3(0.1, 0.09, 0.27)
			_put(held, Blocks.rounded_mesh(Vector3(0.088, 0.016, 0.26), 0.007, "#1a1512 r0.7"), 0, 0.008, 0)
			_put(held, Shapes.sphere(Vector3(0.09, 0.075, 0.15), Blocks.material("#3a2015 r0.25")), 0, 0.034, -0.05)
			_put(held, Blocks.rounded_mesh(Vector3(0.074, 0.07, 0.13), 0.03, "#3a2015 r0.25"), 0, 0.05, 0.058)
			_put(held, Blocks.rounded_mesh(Vector3(0.05, 0.004, 0.1), 0.002, "#0c0a09 r0.9"), 0, 0.0845, 0.062)
		"whiskey_glass":
			held.size = Vector3(0.08, 0.09, 0.08)
			held.data["water"] = 0.0
			_put(held, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.088), Vector2(0.035, 0.088), Vector2(0.031, 0.014), Vector2(0, 0.014)]), Blocks.material("#e4eef2 r0.03 a0.35")), 0, 0, 0)
		"clicker":
			held.size = Vector3(0.04, 0.02, 0.12)
			_put(held, Blocks.rounded_mesh(Vector3(0.034, 0.016, 0.115), 0.007, "plastic_black"), 0, 0.008, 0)
			_put(held, Blocks.rounded_mesh(Vector3(0.018, 0.005, 0.026), 0.002, "#d98a2b r0.4"), 0, 0.017, -0.022)
			_put(held, Blocks.rounded_mesh(Vector3(0.018, 0.005, 0.016), 0.002, "#5a5c60 r0.4"), 0, 0.017, 0.008)
		_:
			push_error("No office item called " + id)


static func _put(parent: Node3D, mesh: Mesh, x: float, y: float, z: float) -> MeshInstance3D:
	return add(parent, mesh, at(x, y, z))


## Words lying flat on top of something.
static func _label(parent: Node3D, text: String, height: float, place: Vector3, color: Color, font := "sign") -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = place
	label.rotation.x = -PI / 2.0
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(label)
	return label
