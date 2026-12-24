class_name PenthouseLarder
## The food, drink and tableware of the penthouse's kitchen and dining room, and
## the few shapes they share.

const CHINA := "#ece6d6 r0.18"
const BRASS := "#b88a48 r0.28 m0.92"
const SILVER := "#c4c0b6 r0.2 m0.95"
const MODELS := "res://art/models/"
const KETTLE_FULL := 1.0

## Drink: its name in a cup, its color, and what is said at the first sip.
const DRINKS: Dictionary[String, Array] = {
	"water": ["water", "#c8dfe2 r0.05", ""],
	"tea": ["tea", "#7c3f16 r0.05", "Hot and strong. Somebody else likes it this way too."],
	"smoky": ["smoky tea", "#4e2710 r0.05", "It tastes of a fire in another room."],
	"flower": ["flower tea", "#b98a34 r0.05", "Pale and sweet. It makes the city look slower."],
	"coffee": ["coffee", "#241006 r0.08", "It could hold a spoon upright."],
	"milky": ["milky coffee", "#a87850 r0.12", "Soft as a blanket."],
	"milk": ["milk", "#f2ecdc r0.2", "Cold. Fresh today."],
	"wine": ["wine", "#38060e r0.04", "Dark cherries, and a little dust."],
}

static var _meshes: Dictionary[String, Mesh] = {}


## Makes a mesh once and shares it after that.
static func cached(key: String, maker: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = maker.call()
	return _meshes[key]


## Joins [mesh, place] pairs into one mesh with a surface for each material.
## A place is a Vector3 or a Transform3D.
static func gather(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in parts:
		var mesh := piece[0] as Mesh
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		for surface: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(surface)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[paint].set_material(paint)
			# Shapes differ in what they store, so keep only what all of them have.
			var arrays := mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			# A part without indices would be lost beside one that has them.
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[paint].append_from(plain, 0, place)
	var joined := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(joined)
	return joined


static func turned(outline: Array[Vector2], material: String, sides := 24) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), sides)


static func bent(path: Array[Vector3], radius: float, material: String, sides := 8) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), sides)


static func orb(size: Vector3, material: String, sides := 16) -> ArrayMesh:
	return Shapes.sphere(size, Blocks.material(material), sides)


static func slab(size: Vector3, radius: float, material: String) -> ArrayMesh:
	return Blocks.rounded_mesh(size, radius, material)


static func disc(radius: float, height: float, material: String) -> Mesh:
	return Blocks.cylinder_mesh(Vector3(radius * 2.0, height, radius * 2.0), material)


static func tilted(angles: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(angles), at)


static func show_mesh(mesh: Mesh, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## A downloaded model, or one part of a set, standing at `at`.
static func model(id: String, at: Vector3, parent: Node3D, only := "") -> Node3D:
	var node := (load(MODELS + "%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	node.position = at
	parent.add_child(node)
	if not only.is_empty():
		for piece: Node in node.get_children():
			if piece.name == only:
				var kept := piece as Node3D
				kept.position = Vector3(0, kept.position.y, 0)
			else:
				piece.free()
	Blocks.light_from_probes(node)
	return node


## Puts something on show that the player can take. `taken` is called after.
static func offer(prop: Prop, held: Held, at: Vector3, parent: Node3D, turn := 0.0, taken := Callable()) -> Interactable:
	var stand := prop.pivot(at, parent)
	stand.rotation.y = turn
	stand.add_child(held)
	Blocks.light_from_probes(held)
	var reach := held.size.max(Vector3.ONE * 0.06) + Vector3.ONE * 0.012
	return prop.handle("Take the " + held.title.to_lower(), reach, Vector3(0, held.size.y / 2.0, 0), func(player: Player) -> void:
		prop.sound("penthouse_kitchen_china" if held.data.has("china") else "click", at, -16.0, randf_range(0.95, 1.1))
		Hands.of(player).take(held)
		stand.queue_free()
		if taken.is_valid():
			taken.call(), stand)


# Things to eat, drink from and use

static func make(id: String) -> Held:
	match id:
		"cup":
			return cup()
		"half_tea": # Somebody was here a minute ago.
			var tea := cup()
			pour(tea, "tea", 0.5)
			return tea
		"glass":
			return glass()
		"apple":
			return _food("apple", "Apple", Vector3(0.09, 0.085, 0.09), "food_apple_01", "Cold from the bowl, and very good.", 4)
		"pear":
			var held := _food("pear", "Pear", Vector3(0.09, 0.09, 0.09), "", "Ripe today. Not yesterday, not tomorrow.", 4)
			var core := show_mesh(cached("pear", func() -> Mesh: return gather([
				[turned([Vector2(0, 0), Vector2(0.022, 0.002), Vector2(0.036, 0.014), Vector2(0.04, 0.032), Vector2(0.033, 0.052), Vector2(0.021, 0.07), Vector2(0.013, 0.082), Vector2(0, 0.087)], "#a8a840 r0.45"), Vector3.ZERO],
				[bent([Vector3(0, 0.084, 0), Vector3(0.002, 0.096, 0), Vector3(0.008, 0.106, 0)], 0.0018, "#4a3018 r0.8", 5), Vector3.ZERO]])), Vector3.ZERO, held)
			core.name = "Food"
			return held
		"lemon":
			var held := _food("lemon", "Lemon", Vector3(0.075, 0.075, 0.075), "", "Sour enough to hear.", 2)
			var fruit := model("lemon", Vector3(0, 0.036, 0), held)
			fruit.rotation.z = PI / 2.0
			fruit.name = "Food"
			return held
		"onion":
			return _food("onion", "Onion", Vector3(0.08, 0.085, 0.08), "yellow_onion", "That was an onion.", 2)
		"biscuit":
			var held := _food("biscuit", "Biscuit", Vector3(0.07, 0.03, 0.07), "", "Butter and ginger.", 2)
			show_mesh(cached("biscuit", func() -> Mesh: return gather([
				[disc(0.031, 0.009, "#c48a48 r0.8"), Vector3(0, 0.0045, 0)], [disc(0.022, 0.003, "#a86c30 r0.8"), Vector3(0, 0.0095, 0)]])), Vector3.ZERO, held).name = "Food"
			return held
		"chocolate":
			var held := _food("chocolate", "Bar of chocolate", Vector3(0.14, 0.03, 0.07), "", "The Empire bar. Bitter, then not.", 4)
			show_mesh(cached("chocolate", _chocolate), Vector3.ZERO, held).name = "Food"
			return held
		"cheese":
			var held := _food("cheese", "Piece of cheese", Vector3(0.09, 0.05, 0.06), "", "Sharp. Older than the milk, younger than the building.", 3)
			show_mesh(cached("cheese", func() -> Mesh:
				return Shapes.prism(PackedVector2Array([Vector2(-0.04, 0), Vector2(0.04, 0), Vector2(0.04, 0.042)]), 0.045, Blocks.material("#e0b048 r0.5"))), Vector3.ZERO, held).name = "Food"
			return held
		"bun":
			return bun(1.0)
		"cake":
			var held := on_plate(Held.new(&"cake", "Slice of cake", Vector3(0.18, 0.09, 0.18)))
			show_mesh(cached("cake", _cake_slice), Vector3(0, 0.012, 0), held).name = "Food"
			return _edible(held, 4, "Chocolate and strawberries. One slice was already gone.")
		"bread":
			return bread(0.0, false)
		"egg":
			var held := Held.new(&"egg", "Egg", Vector3(0.05, 0.05, 0.05))
			show_mesh(cached("egg", func() -> Mesh:
				return turned([Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.021, 0.012), Vector2(0.0225, 0.024), Vector2(0.019, 0.04), Vector2(0.01, 0.052), Vector2(0, 0.056)], "#e4cfae r0.55", 18)), Vector3.ZERO, held)
			return held
		"matches":
			return matches()
		"milk":
			return _milk_bottle()
		"olives":
			var held := _food("olives", "Jar of olives", Vector3(0.08, 0.11, 0.08), "", "Salt, and the stone left behind.", 5)
			show_mesh(cached("olives", func() -> Mesh:
				var parts: Array = [[turned([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.08), Vector2(0.028, 0.09), Vector2(0.028, 0.096)], "#cfe0dc r0.05 a0.25"), Vector3.ZERO], [disc(0.031, 0.014, BRASS), Vector3(0, 0.1, 0)]]
				for i: int in 26:
					parts.append([orb(Vector3(0.017, 0.02, 0.017), "#5a6a28 r0.3", 8), Vector3(cos(i * 2.4) * (0.024 if i % 3 else 0.008), 0.012 + i * 0.0027, sin(i * 2.4) * (0.024 if i % 3 else 0.008))])
				return gather(parts)), Vector3.ZERO, held)
			return held
	push_error("Nothing in the larder called " + id)
	return Held.new(StringName(id), id.capitalize())


static func _food(id: String, title: String, size: Vector3, from_model: String, line: String, bites: int) -> Held:
	var held := Held.new(StringName(id), title, size)
	if not from_model.is_empty():
		model(from_model, Vector3.ZERO, held).name = "Food"
	return _edible(held, bites, line)


## Makes a thing something to eat. A child called "Food" gets smaller with each bite.
static func _edible(held: Held, bites: int, line: String) -> Held:
	held.data["bites"] = bites
	held.verb = "Eat"
	held.on_use = func(player: Player) -> void:
		var left := int(held.data.bites)
		if left <= 0:
			return
		if held.data.has("not_yet"):
			Captions.say(player, String(held.data.not_yet))
			return
		held.data.bites = left - 1
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.9, 1.1))
		if left == bites and not line.is_empty():
			Captions.say(player, line)
		var food := held.get_node_or_null(^"Food") as Node3D
		if food != null:
			food.scale *= 0.8
		if left > 1:
			return
		Facts.announce(&"device_used", "ate:" + String(held.id))
		if not held.data.has("china"):
			Hands.of(player).discard()
			return
		if food != null:
			food.hide()
		held.id = &"plate"
		held.title = "Used plate"
		held.verb = ""
		held.data["dirty"] = true
		Hands.of(player).describe()
	return held


static func on_plate(held: Held) -> Held:
	show_mesh(cached("plate", plate_mesh), Vector3.ZERO, held)
	held.data["china"] = true
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.12, -0.3, -0.48))
	return held


## A warm plate with nothing else on it.
static func plate(title := "Plate") -> Held:
	return on_plate(Held.new(&"plate", title, Vector3(0.18, 0.025, 0.18)))


static func plate_mesh(radius := 0.095) -> ArrayMesh:
	var r := radius
	return gather([
		[turned([Vector2(0, 0), Vector2(r * 0.6, 0), Vector2(r, 0.013), Vector2(r, 0.016), Vector2(r * 0.64, 0.006), Vector2(0, 0.006)], CHINA, 32), Vector3.ZERO],
		[turned([Vector2(r * 0.93, 0.0142), Vector2(r * 0.985, 0.0166)], BRASS, 32), Vector3.ZERO]])


static func bun(browned: float) -> Held:
	var held := _food("bun", "Warm bun", Vector3(0.08, 0.05, 0.08), "", "Still hot in the middle." if browned < 1.6 else "Mostly crust.", 3)
	show_mesh(cached("bun", bun_mesh), Vector3.ZERO, held).name = "Food"
	return held


static func bun_mesh() -> ArrayMesh:
	return gather([
		[turned([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.038, 0.01), Vector2(0.036, 0.024), Vector2(0.024, 0.037), Vector2(0, 0.043)], "#c07c34 r0.45"), Vector3.ZERO],
		[slab(Vector3(0.044, 0.004, 0.005), 0.002, "#e6c890 r0.8"), Vector3(0, 0.041, 0)], [slab(Vector3(0.005, 0.004, 0.044), 0.002, "#e6c890 r0.8"), Vector3(0, 0.041, 0)]])


## A slice of bread lying flat. `toasted` runs from 0 to 1 and past it to burnt.
static func bread(toasted: float, buttered: bool) -> Held:
	var line := "Soft. Baked this morning, by the smell."
	var title := "Slice of bread"
	if toasted > 1.5:
		title = "Burnt toast"
		line = "Charcoal. The kitchen will not hear a word about it."
	elif toasted > 0.3:
		title = "Buttered toast" if buttered else "Toast"
		line = "Crisp at the edge, gold in the middle." if buttered else "Good. It wants butter."
	elif buttered:
		title = "Bread and butter"
	var held := _food("toast" if toasted > 0.3 else "bread", title, Vector3(0.11, 0.02, 0.11), "", line, 4)
	held.data["toasted"] = toasted
	held.data["buttered"] = buttered
	var slice := MeshInstance3D.new()
	slice.name = "Food"
	slice.mesh = slice_mesh(toasted)
	slice.rotation.x = -PI / 2.0
	slice.position = Vector3(0, 0.007, 0.045)
	held.add_child(slice)
	if buttered:
		show_mesh(cached("butter", func() -> Mesh: return slab(Vector3(0.07, 0.066, 0.002), 0.001, "#f2d468 r0.15")), Vector3(0, 0.05, 0.0072), slice)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.18, -0.26, -0.46))
	return held


## An upright slice standing on its lower edge.
static func slice_mesh(toasted: float) -> ArrayMesh:
	var shade := roundi(clampf(toasted, 0.0, 2.0) * 10.0)
	return cached("slice%d" % shade, func() -> Mesh:
		var crumb := Color("f0e0b8").lerp(Color("c0813a"), minf(shade / 10.0, 1.0)).lerp(Color("1c140e"), maxf(shade / 10.0 - 1.0, 0.0))
		var crust := Color("a8692c").lerp(Color("1a100a"), maxf(shade / 10.0 - 0.8, 0.0) * 0.8)
		var parts: Array = []
		for layer: Array in [[1.0, 0.012, crust], [0.9, 0.0135, crumb]]:
			var w: float = 0.052 * layer[0]
			var low: float = 0.049 - 0.049 * float(layer[0])
			var outline: Array[Vector2] = [Vector2(-w * 0.88, low), Vector2(w * 0.88, low), Vector2(w * 0.94, 0.062), Vector2(w, 0.073), Vector2(w * 0.94, 0.049 + 0.041 * float(layer[0])), Vector2(w * 0.7, 0.049 + 0.049 * float(layer[0])), Vector2(-w * 0.7, 0.049 + 0.049 * float(layer[0])), Vector2(-w * 0.94, 0.049 + 0.041 * float(layer[0])), Vector2(-w, 0.073), Vector2(-w * 0.94, 0.062)]
			parts.append([Shapes.prism(PackedVector2Array(outline), layer[1], Blocks.material("#%s r0.9" % (layer[2] as Color).to_html(false))), Vector3.ZERO])
		return gather(parts)) as ArrayMesh


## A fried egg on a plate. `cooked` runs from 0 to 1 and past it to burnt.
static func fried_egg(cooked: float) -> Held:
	var held := on_plate(Held.new(&"fried_egg", "Fried egg", Vector3(0.18, 0.05, 0.18)))
	var food := Node3D.new()
	food.name = "Food"
	food.position.y = 0.007
	held.add_child(food)
	for piece: MeshInstance3D in egg_in_pan(food):
		color_egg(piece, cooked)
	var line := "Just right. The yolk runs, and you let it."
	if cooked < 0.6:
		line = "Soft. Very soft."
	elif cooked > 1.9:
		held.title = "Burnt egg"
		line = "You have had worse. Not many."
	elif cooked > 1.3:
		line = "Lace at the edges."
	return _edible(held, 4, line)


## Adds the white and the yolk of an egg to a node, in that order.
static func egg_in_pan(parent: Node3D) -> Array[MeshInstance3D]:
	var pieces: Array[MeshInstance3D] = []
	var white := cached("egg_white", func() -> Mesh:
		var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.053, 0.002), Vector2(0.046, 0.005), Vector2(0.02, 0.006), Vector2(0, 0.007)]
		var one := turned(outline, "#ffffff", 18)
		return gather([[one, Vector3.ZERO], [one, Transform3D(Basis.IDENTITY.scaled(Vector3(0.62, 0.8, 0.7)), Vector3(0.027, 0, 0.018))], [one, Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 0.75, 0.55)), Vector3(-0.03, 0, 0.012))]]))
	var yolk := cached("egg_yolk", func() -> Mesh: return orb(Vector3(0.034, 0.022, 0.034), "#ffffff", 18))
	pieces.append(show_mesh(white, Vector3.ZERO, parent))
	pieces.append(show_mesh(yolk, Vector3(0.004, 0.008, -0.004), parent))
	for piece: MeshInstance3D in pieces:
		var paint := StandardMaterial3D.new()
		paint.set_meta(&"yolk", piece == pieces[1])
		piece.material_override = paint
	return pieces


static func color_egg(piece: MeshInstance3D, cooked: float) -> void:
	var paint := piece.material_override as StandardMaterial3D
	if bool(paint.get_meta(&"yolk")):
		paint.albedo_color = Color("f0a010").lerp(Color("e8b848"), clampf(cooked - 0.5, 0.0, 1.0)).lerp(Color("241408"), clampf(cooked - 1.7, 0.0, 1.0))
		paint.roughness = 0.12 + 0.3 * clampf(cooked, 0.0, 1.0)
		return
	var tint := Color("dcd8b8").lerp(Color("f6f2e6"), clampf(cooked * 1.6, 0.0, 1.0)).lerp(Color("b07a3c"), clampf(cooked - 1.0, 0.0, 0.9) * 0.55).lerp(Color("181008"), clampf(cooked - 1.8, 0.0, 1.0))
	tint.a = clampf(0.35 + cooked * 1.4, 0.0, 1.0)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if tint.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	paint.albedo_color = tint
	paint.roughness = 0.2


static func cup() -> Held:
	var held := Held.new(&"cup", "Empty cup", Vector3(0.09, 0.065, 0.085))
	show_mesh(cached("cup", cup_mesh), Vector3.ZERO, held)
	held.data = {"china": true, "holds": "cup", "drink": "", "level": 0.0}
	return _drinkable(held, 0.028, 0.038, 0.012, 0.056)


static func cup_mesh() -> ArrayMesh:
	return gather([
		[turned([Vector2(0, 0.003), Vector2(0.018, 0.003), Vector2(0.021, 0), Vector2(0.023, 0.001), Vector2(0.022, 0.006), Vector2(0.034, 0.018), Vector2(0.04, 0.04), Vector2(0.042, 0.064), Vector2(0.04, 0.065), Vector2(0.037, 0.04), Vector2(0.03, 0.018), Vector2(0, 0.01)], CHINA, 28), Vector3.ZERO],
		[turned([Vector2(0.0414, 0.056), Vector2(0.0423, 0.0605)], BRASS, 28), Vector3.ZERO],
		[bent([Vector3(0.039, 0.05, 0), Vector3(0.054, 0.052, 0), Vector3(0.061, 0.043, 0), Vector3(0.056, 0.028, 0), Vector3(0.036, 0.022, 0)], 0.0035, CHINA), Vector3.ZERO]])


static func glass() -> Held:
	var held := Held.new(&"glass", "Empty glass", Vector3(0.08, 0.2, 0.08))
	show_mesh(cached("glass", glass_mesh), Vector3.ZERO, held)
	held.data = {"china": true, "holds": "glass", "drink": "", "level": 0.0}
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.36, -0.5))
	return _drinkable(held, 0.018, 0.034, 0.098, 0.16)


static func glass_mesh() -> ArrayMesh:
	return gather([
		[turned([Vector2(0.036, 0), Vector2(0.036, 0.002), Vector2(0.008, 0.006), Vector2(0.004, 0.012), Vector2(0.004, 0.078), Vector2(0.01, 0.09), Vector2(0.03, 0.106), Vector2(0.038, 0.135), Vector2(0.035, 0.188)], "#dfeae6 r0.03 a0.15", 24), Vector3.ZERO],
		[turned([Vector2(0.0352, 0.186), Vector2(0.0354, 0.189)], BRASS, 24), Vector3.ZERO]])


## Adds a surface of liquid between two heights, with its width at each.
static func _drinkable(held: Held, low_radius: float, high_radius: float, low: float, high: float) -> Held:
	var liquid := MeshInstance3D.new()
	liquid.name = "Liquid"
	liquid.mesh = cached("liquid", func() -> Mesh: return disc(1.0, 1.0, "#ffffff"))
	held.add_child(liquid)
	liquid.hide()
	held.set_meta(&"liquid", [low_radius, high_radius, low, high])
	held.on_use = func(player: Player) -> void: sip(held, player)
	return held


## Fills a cup or glass, or tops it up.
static func pour(held: Held, drink: String, level := 1.0) -> void:
	held.data["drink"] = drink
	held.data["level"] = level
	held.data.erase("dirty")
	held.data["fresh"] = true
	show_level(held)


static func show_level(held: Held) -> void:
	var level := float(held.data.level)
	var drink := String(held.data.drink)
	var liquid := held.get_node(^"Liquid") as MeshInstance3D
	var spans: Array = held.get_meta(&"liquid")
	liquid.visible = level > 0.01
	var vessel := String(held.data.holds)
	if level > 0.01:
		var height := maxf((float(spans[3]) - float(spans[2])) * level, 0.002)
		var radius := lerpf(spans[0], spans[1], sqrt(level))
		# Only the surface shows in a cup. A glass shows the depth as well.
		liquid.scale = Vector3(radius, height if vessel == "glass" else 0.002, radius)
		liquid.position.y = float(spans[2]) + (height / 2.0 if vessel == "glass" else height)
		liquid.material_override = Blocks.material(DRINKS[drink][1])
		held.title = "%s of %s" % [vessel.capitalize(), DRINKS[drink][0]]
		held.verb = "Drink"
	else:
		held.title = "Empty " + vessel
		held.verb = ""


static func sip(held: Held, player: Player) -> void:
	var level := float(held.data.level)
	if level <= 0.01:
		return
	var drink := String(held.data.drink)
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 0.9 + 0.3 * (1.0 - level))
	if held.data.get("fresh", false) and not String(DRINKS[drink][2]).is_empty():
		Captions.say(player, DRINKS[drink][2])
	held.data["fresh"] = false
	held.data["level"] = maxf(level - 0.2, 0.0)
	if held.data.level < 0.05:
		held.data["level"] = 0.0
		held.data["dirty"] = true
		Facts.announce(&"device_used", "drank:" + drink)
	show_level(held)
	Hands.of(player).describe()


static func can_fill(held: Held) -> bool:
	return held != null and held.data.has("holds") and float(held.data.level) < 0.05


static func _milk_bottle() -> Held:
	var held := Held.new(&"milk", "Bottle of milk", Vector3(0.08, 0.24, 0.08))
	show_mesh(cached("milk_bottle", func() -> Mesh: return gather([
		[turned([Vector2(0, 0.003), Vector2(0.036, 0.003), Vector2(0.036, 0.13), Vector2(0.018, 0.185), Vector2(0.018, 0.2), Vector2(0, 0.2)], "#f0eadb r0.2"), Vector3.ZERO],
		[turned([Vector2(0.038, 0), Vector2(0.04, 0.004), Vector2(0.04, 0.132), Vector2(0.021, 0.19), Vector2(0.021, 0.216), Vector2(0.025, 0.22), Vector2(0.025, 0.232), Vector2(0.02, 0.232)], "#dfeae6 r0.03 a0.2"), Vector3.ZERO],
		[disc(0.021, 0.004, "#1f4a3c r0.6"), Vector3(0, 0.231, 0)]])), Vector3.ZERO, held)
	held.data = {"sips": 5}
	held.verb = "Drink"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.4, -0.5))
	held.on_use = func(player: Player) -> void:
		held.data.sips = int(held.data.sips) - 1
		Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, 0.85)
		if int(held.data.sips) == 4:
			Captions.say(player, "Straight from the bottle. Nobody saw.")
		elif int(held.data.sips) <= 0:
			held.title = "Empty milk bottle"
			held.verb = ""
			held.on_use = Callable()
			(held.get_child(0) as MeshInstance3D).mesh = turned([Vector2(0.038, 0), Vector2(0.04, 0.004), Vector2(0.04, 0.132), Vector2(0.021, 0.19), Vector2(0.021, 0.216), Vector2(0.025, 0.22), Vector2(0.025, 0.232)], "#e8ece4 r0.05 a0.35")
		Hands.of(player).describe()
	return held


## A matchbox. Using it strikes one that burns for a few seconds.
static func matches() -> Held:
	var held := Held.new(&"matches", "Box of matches", Vector3(0.06, 0.02, 0.04))
	show_mesh(cached("matchbox", func() -> Mesh: return gather([
		[slab(Vector3(0.058, 0.017, 0.038), 0.001, "#1f4a3c r0.7"), Vector3(0, 0.0085, 0)],
		[Blocks.box_mesh(Vector3(0.05, 0.0006, 0.03), "#d8c390 r0.8"), Vector3(0, 0.0174, 0)],
		[Blocks.box_mesh(Vector3(0.026, 0.0006, 0.016), "#8c4028 r0.8"), Vector3(0, 0.0179, 0)]])), Vector3.ZERO, held)
	held.verb = "Strike a match"
	held.on_use = func(player: Player) -> void:
		var old := held.get_node_or_null(^"Match")
		if old != null:
			return
		Sounds.play(player.camera, "penthouse_kitchen_match", Vector3(0, -0.1, -0.3), -8.0, randf_range(0.95, 1.05))
		var stick := Node3D.new()
		stick.name = "Match"
		stick.position = Vector3(-0.02, 0.05, 0)
		held.add_child(stick)
		show_mesh(cached("match", func() -> Mesh: return Blocks.box_mesh(Vector3(0.002, 0.05, 0.002), "#d8b878 r0.9")), Vector3.ZERO, stick)
		var flame := show_mesh(cached("flame", flame_mesh), Vector3(0, 0.024, 0), stick)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffb060")
		glow.light_energy = 0.5
		glow.omni_range = 2.5
		glow.position.y = 0.04
		stick.add_child(glow)
		var burn := stick.create_tween()
		burn.tween_property(flame, "scale", Vector3(1.1, 1.2, 1.1), 0.3).from(Vector3.ONE * 0.2)
		burn.tween_interval(4.5)
		burn.tween_property(flame, "scale", Vector3.ONE * 0.1, 0.4)
		burn.tween_callback(func() -> void:
			stick.name = "Out"
			stick.queue_free())
	return held


## A candle's or match's flame, standing on its wick.
static func flame_mesh() -> ArrayMesh:
	return gather([
		[turned([Vector2(0, 0), Vector2(0.0042, 0.006), Vector2(0.0052, 0.012), Vector2(0.0036, 0.022), Vector2(0, 0.036)], "#ff9a30 r1 g2.6", 10), Vector3.ZERO],
		[turned([Vector2(0, -0.001), Vector2(0.0046, 0.004), Vector2(0.0048, 0.007)], "#4070ff r1 g1.5", 10), Vector3.ZERO]])


static func _cake_slice() -> Mesh:
	var wedge := PackedVector2Array([Vector2(0, -0.06), Vector2(0.034, 0.045), Vector2(0.018, 0.053), Vector2(-0.018, 0.053), Vector2(-0.034, 0.045)])
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	var parts: Array = []
	for layer: Array in [[0.009, 0.018, "#3a1c10 r0.9"], [0.021, 0.006, "#f0e4d0 r0.6"], [0.033, 0.018, "#3a1c10 r0.9"], [0.045, 0.006, "#2a1008 r0.25"]]:
		parts.append([Shapes.prism(wedge, layer[1], Blocks.material(layer[2])), Transform3D(flat, Vector3(0, layer[0], 0))])
	for i: int in 3:
		parts.append([orb(Vector3(0.02, 0.018, 0.024), "#b01c20 r0.25", 10), Vector3((i - 1) * 0.017, 0.054, -0.026 + absf(i - 1) * 0.012)])
	return gather(parts)


static func _chocolate() -> Mesh:
	var parts: Array = [[slab(Vector3(0.085, 0.012, 0.062), 0.001, "#1f4a3c r0.6"), Vector3(0.02, 0.006, 0)], [Blocks.box_mesh(Vector3(0.012, 0.0124, 0.0624), BRASS), Vector3(-0.012, 0.006, 0)]]
	for i: int in 6:
		parts.append([slab(Vector3(0.018, 0.01, 0.018), 0.002, "#2e160c r0.35"), Vector3(-0.034 - (i % 2) * 0.02, 0.005, (i / 2 - 1) * 0.02)])
	return gather(parts)


## A soft puff of steam or smoke that rises from a place. Starts off.
static func steam(parent: Node3D, at: Vector3, tint := Color(0.9, 0.93, 0.95, 0.16)) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.09
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = fade
	paint.albedo_texture = soft
	quad.material = paint
	puff.mesh = quad
	puff.amount = 10
	puff.lifetime = 1.6
	puff.position = at
	puff.direction = Vector3.UP
	puff.spread = 14.0
	puff.gravity = Vector3(0, 0.12, 0)
	puff.initial_velocity_min = 0.12
	puff.initial_velocity_max = 0.22
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.3
	var colors := Gradient.new()
	colors.set_color(0, Color(tint, 0.0))
	colors.set_color(1, Color(tint, 0.0))
	colors.add_point(0.25, tint)
	puff.color_ramp = colors
	puff.emitting = false
	puff.visibility_range_end = 14.0
	parent.add_child(puff)
	return puff
