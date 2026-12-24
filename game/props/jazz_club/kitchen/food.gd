class_name LullKitchenFood
## What Mrs. Tibbs's kitchen makes: how it looks as it cooks, what it tastes of, and how
## it is carried. A piece of food is a plain dictionary, so that it can be saved:
## {"id": "waffle", "done": 1.0}, where `done` runs from 0 (raw) past 1 (right) to 2 (burnt).

const CHINA := "#efe8d6 r0.16"
const IRON := "#232224 r0.5 m0.55"
const NICKEL := "#c9c8c4 r0.25 m0.95"
const COPPER := "#c77a55 r0.3 m0.9"
const WOOD := "#a87848 r0.7"
const CREST := "res://art/textures/jazz_kitchen/crest.png"

const NAMES: Dictionary[String, String] = {
	"waffle": "Waffle", "chicken": "Fried chicken", "grits": "Grits", "eggs": "Fried egg", "hash": "Hash",
	"biscuit": "Biscuit", "pie": "Sweet potato pie", "tomato": "Fried tomato",
}
## How many of each fit on a plate.
const MOST: Dictionary[String, int] = {"waffle": 2, "chicken": 3, "grits": 1, "eggs": 3, "hash": 1, "biscuit": 2, "pie": 1, "tomato": 2}

const FRIED: Array[Array] = [[0.0, "eadfc6"], [0.35, "dfc184"], [0.7, "cf9444"], [1.0, "b06a26"], [1.35, "7c4218"], [1.7, "3c2010"], [2.0, "1c120c"]]
const BAKED: Array[Array] = [[0.0, "f0e2b6"], [0.4, "e9cc88"], [0.75, "d9a552"], [1.0, "c48436"], [1.35, "8c521f"], [1.7, "44260f"], [2.0, "1c120c"]]

static var _crusts: Dictionary[String, StandardMaterial3D] = {}


# --- Colors and shapes


static func shade(ramp: Array[Array], done: float) -> Color:
	for i: int in range(1, ramp.size()):
		if done <= float(ramp[i][0]):
			var low: float = ramp[i - 1][0]
			return Color(ramp[i - 1][1] as String).lerp(Color(ramp[i][1] as String), clampf((done - low) / (float(ramp[i][0]) - low), 0.0, 1.0))
	return Color(ramp[-1][1] as String)


static func paint(color: Color, rough: float, extra := "") -> String:
	return "#%s r%.2f%s" % [color.to_html(false), rough, extra]


## Paint for a lumpy thing, which is darker in its hollows.
static func crust(color: Color, rough := 0.6) -> StandardMaterial3D:
	var key := "%s %.2f" % [color.to_html(false), rough]
	if not _crusts.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.albedo_color = color
		made.roughness = rough
		_crusts[key] = made
	return _crusts[key]


## Uneven balls run together, as one mesh. Each blob is [middle, size].
static func lumps(key: String, blobs: Array, rough := 0.16, rings := 11, sides := 18) -> Mesh:
	return PenthouseLarder.cached("lull_" + key, func() -> Mesh:
		var dice := FastNoiseLite.new()
		dice.seed = key.hash()
		dice.frequency = 1.0
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for blob: Array in blobs:
			var middle: Vector3 = blob[0]
			var size: Vector3 = blob[1]
			var base := tool.get_meta(&"count", 0) as int
			for ring: int in rings + 1:
				for side: int in sides + 1:
					var up := PI * ring / rings
					var way := Vector3(sin(up) * cos(TAU * side / sides), cos(up), sin(up) * sin(TAU * side / sides))
					var bump := dice.get_noise_3dv(way * 2.6 + middle * 40.0) + 0.55 * dice.get_noise_3dv(way * 7.0 + middle * 90.0)
					var tint := clampf(0.86 + bump * 0.75, 0.5, 1.0)
					tool.set_color(Color(tint, tint * 0.97, tint * 0.93))
					tool.set_smooth_group(0)
					tool.add_vertex(middle + way * size / 2.0 * (1.0 + bump * rough))
			for ring: int in rings:
				for side: int in sides:
					var a := base + ring * (sides + 1) + side
					for corner: int in [a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2]:
						tool.add_index(corner)
			tool.set_meta(&"count", base + (rings + 1) * (sides + 1))
		tool.generate_normals()
		return tool.commit())


static func lump(root: Node3D, key: String, blobs: Array, at: Vector3, color: Color, rough := 0.6) -> MeshInstance3D:
	var node := PenthouseLarder.show_mesh(lumps(key, blobs), at, root)
	node.material_override = crust(color, rough)
	return node


## A round waffle from a cast-iron mold. Its two paints are the hollows and the ridges.
static func _waffle_mesh() -> Mesh:
	var parts: Array = [[PenthouseLarder.disc(0.079, 0.007, "#fffffe"), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0.073, -0.008), Vector2(0.081, -0.006), Vector2(0.083, 0.0), Vector2(0.081, 0.006), Vector2(0.073, 0.008)], "#ffffff", 28), Vector3.ZERO]]
	for i: int in 7:
		var off := (i - 3) * 0.0215
		var long := 2.0 * sqrt(0.0775 * 0.0775 - off * off)
		parts.append([Blocks.box_mesh(Vector3(long, 0.0165, 0.0055), "#ffffff"), Vector3(0, 0, off)])
		parts.append([Blocks.box_mesh(Vector3(0.0055, 0.0165, long), "#ffffff"), Vector3(off, 0, 0)])
	return PenthouseLarder.gather(parts)


## `up` is how done the side that shows is.
static func waffle(root: Node3D, up: float, at := Vector3.ZERO) -> MeshInstance3D:
	var node := PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_waffle", _waffle_mesh), at, root)
	color_waffle(node, up)
	return node


static func color_waffle(node: MeshInstance3D, up: float) -> void:
	var tone := shade(BAKED, snappedf(up, 0.1))
	node.set_surface_override_material(0, Blocks.material(paint(tone.lightened(0.16), 0.75)))
	node.set_surface_override_material(1, Blocks.material(paint(tone, 0.55)))


## One helping of chicken. "dark" is a leg and "white" is a breast. `coat` is how floured a raw one is.
static func chicken(root: Node3D, kind: String, done: float, coat := 1.0, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	root.add_child(node)
	var color := shade(FRIED, snappedf(done, 0.1))
	if done < 0.05:
		color = Color("dba08c").lerp(Color("efe6d2"), snappedf(coat, 0.25))
	var rough := 0.85 if done < 0.05 and coat > 0.4 else 0.42
	if kind == "white":
		lump(node, "breast", [[Vector3(-0.008, 0, 0), Vector3(0.095, 0.046, 0.07)], [Vector3(0.028, -0.002, 0.012), Vector3(0.06, 0.038, 0.052)]], Vector3.UP * 0.02, color, rough)
	else:
		lump(node, "leg", [[Vector3(-0.022, 0, 0), Vector3(0.075, 0.05, 0.058)], [Vector3(0.012, 0, 0.004), Vector3(0.05, 0.034, 0.036)], [Vector3(0.036, 0, 0.007), Vector3(0.032, 0.022, 0.024)]], Vector3.UP * 0.021, color, rough)
		PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_bone", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.bent([Vector3(0.03, 0.019, 0.006), Vector3(0.066, 0.019, 0.012)], 0.0045, "#e8dcc4 r0.5", 7), Vector3.ZERO],
			[PenthouseLarder.orb(Vector3(0.013, 0.012, 0.011), "#e8dcc4 r0.5", 8), Vector3(0.068, 0.019, 0.009)], [PenthouseLarder.orb(Vector3(0.013, 0.012, 0.011), "#e8dcc4 r0.5", 8), Vector3(0.067, 0.019, 0.016)]])), Vector3.ZERO, node)
	return node


static func biscuit(root: Node3D, done: float, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	root.add_child(node)
	var top := shade(BAKED, snappedf(done, 0.1))
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_biscuit", func() -> Mesh: return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.033, 0.006), Vector2(0.0315, 0.011), Vector2(0.034, 0.017), Vector2(0.032, 0.022), Vector2(0.0335, 0.028)], "#ffffff", 20)), Vector3.ZERO, node).material_override = Blocks.material(paint(top.lerp(Color("f2e6c8"), 0.6), 0.85))
	lump(node, "biscuit_top", [[Vector3.ZERO, Vector3(0.067, 0.016, 0.067)]], Vector3.UP * 0.029, top, 0.65)
	return node


static func pie(root: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	root.add_child(node)
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_pie", func() -> Mesh:
		var parts: Array = []
		for layer: Array in [[0.0, 0.005, 0.116, "#c8924c r0.8"], [0.005, 0.03, 0.108, "#b8591c r0.45"]]:
			var points := PackedVector2Array([Vector2.ZERO])
			for i: int in 7:
				points.append(Vector2.from_angle(PI / 3.4 * (i / 6.0) - PI / 6.8) * float(layer[2]))
			parts.append([Shapes.prism(points, float(layer[1]) - float(layer[0]), Blocks.material(layer[3])), PenthouseLarder.tilted(Vector3(-PI / 2.0, 0, 0), Vector3(-0.055, (float(layer[0]) + float(layer[1])) / 2.0, 0))])
		for i: int in 9: # The crimped edge.
			var way := Vector2.from_angle(PI / 3.5 * (i / 8.0) - PI / 7.0) * 0.113
			parts.append([PenthouseLarder.orb(Vector3(0.017, 0.022, 0.016), "#c8924c r0.8", 8), Vector3(way.x - 0.055, 0.026, way.y)])
		parts.append([PenthouseLarder.orb(Vector3(0.034, 0.018, 0.032), "#fbf5e6 r0.5", 14), Vector3(0.012, 0.036, 0)])
		parts.append([PenthouseLarder.orb(Vector3(0.018, 0.013, 0.017), "#fbf5e6 r0.5", 12), Vector3(0.014, 0.046, 0.002)])
		return PenthouseLarder.gather(parts)), Vector3.ZERO, node)
	return node


static func grits(root: Node3D, at := Vector3.ZERO) -> void:
	lump(root, "grits", [[Vector3.ZERO, Vector3(0.085, 0.03, 0.078)], [Vector3(0.008, 0.007, 0.004), Vector3(0.05, 0.026, 0.046)]], at + Vector3.UP * 0.01, Color("f4ead0"), 0.4)
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_grits_butter", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.orb(Vector3(0.032, 0.005, 0.028), "#eab83c r0.12", 12), Vector3.ZERO], [PenthouseLarder.slab(Vector3(0.015, 0.008, 0.013), 0.002, "#f2d468 r0.25"), Vector3(0.002, 0.004, 0)]])), at + Vector3(0.008, 0.031, 0.004), root)


## Potatoes, and whatever else went under the knife.
static func hash_heap(root: Node3D, done: float, things: Array, at := Vector3.ZERO, wide := 0.04) -> Node3D:
	var node := Node3D.new()
	node.position = at
	root.add_child(node)
	var tones: Dictionary[String, Array] = {"potato": ["ecdca4", 0.0], "onion": ["f0ead8", 0.35], "pepper": ["4e8a34", 0.6], "tomato": ["c8381c", 0.6]}
	for k: int in maxi(things.size(), 1):
		var thing: String = things[k] if k < things.size() else "potato"
		var tone := Color(tones[thing][0] as String).lerp(shade(FRIED, snappedf(done, 0.1)), clampf(done, 0.0, 1.0) * (0.85 - float(tones[thing][1])) if done < 1.3 else 0.9)
		var share := things.size()
		var piece := PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_dice_%d_%d_%.3f" % [k, share, wide], func() -> Mesh:
			var parts: Array = []
			for i: int in 26 / share:
				var n := i * share + k
				var out := sqrt(n / 26.0) * wide
				parts.append([Blocks.box_mesh(Vector3(0.011, 0.009, 0.01) * (0.8 + 0.3 * absf(sin(n * 1.7))), "#ffffff"), Transform3D(Basis.from_euler(Vector3(n * 1.3, n * 2.1, n * 0.7)), Vector3(cos(n * 2.4) * out, 0.005 + (wide - out) * 0.42 * absf(sin(n * 3.1)), sin(n * 2.4) * out))])
			return PenthouseLarder.gather(parts)), Vector3.ZERO, node)
		piece.material_override = Blocks.material(paint(tone, 0.5))
	return node


static func tomato(root: Node3D, done: float, at := Vector3.ZERO) -> void:
	lump(root, "tomato", [[Vector3.ZERO, Vector3(0.062, 0.016, 0.06)]], at + Vector3.UP * 0.007, Color("7c9c3c").lerp(shade(FRIED, snappedf(done, 0.1)), clampf(done, 0.0, 1.0) * 0.8), 0.5)


static func crest(root: Node3D, across: float, at: Vector3, tilt := 0.0) -> void:
	var quad := PenthouseLarder.cached("lull_crest%.3f" % across, func() -> Mesh:
		var made := QuadMesh.new()
		made.size = Vector2.ONE * across
		var print_ := StandardMaterial3D.new()
		print_.albedo_texture = load(CREST) as Texture2D
		print_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		print_.alpha_scissor_threshold = 0.4
		print_.roughness = 0.2
		print_.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.material = print_
		return made)
	PenthouseLarder.show_mesh(quad, at, root).rotation.x = -PI / 2.0 + tilt


static func plate_mesh() -> Mesh:
	return PenthouseLarder.cached("lull_plate", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.082, 0.004), Vector2(0.132, 0.018), Vector2(0.134, 0.0205), Vector2(0.13, 0.021), Vector2(0.086, 0.0105), Vector2(0.08, 0.008), Vector2(0, 0.008)], CHINA, 28), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1235, 0.0185), Vector2(0.13, 0.0203), Vector2(0.13, 0.0215), Vector2(0.1235, 0.0199)], "#1c2a5a r0.2", 28), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1195, 0.0181), Vector2(0.121, 0.0185), Vector2(0.121, 0.0193), Vector2(0.1195, 0.0189)], "#d9694f r0.2", 28), Vector3.ZERO]]))


static func fork_mesh() -> Mesh:
	return PenthouseLarder.cached("lull_fork", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(0, 0.006, 0.2), Vector3(0, 0.012, 0.1), Vector3(0, 0.004, 0.05)], 0.0036, "#3a2418 r0.6", 7), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0, 0.005, 0.06), Vector3(0, 0.002, 0.02)], 0.0028, NICKEL, 6), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(-0.009, 0, -0.045), Vector3(-0.009, 0.001, 0.012), Vector3(0.009, 0.001, 0.012), Vector3(0.009, 0, -0.045)], 0.0018, NICKEL, 5), Vector3.ZERO]]))


# --- Carrying


static func title_of(food: Dictionary) -> String:
	var id: String = food.get("id", "")
	if id == "chicken":
		return "Fried chicken, %s meat" % food.get("kind", "dark")
	return NAMES.get(id, id.capitalize())


## Something cooked, lifted on a fork, to put on a plate or eat over the sink.
static func on_fork(food: Dictionary) -> Held:
	var held := Held.new(StringName("lull_food:" + String(food.id)), title_of(food), Vector3(0.16, 0.05, 0.16))
	held.data = {"food": food}
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.14, -0.23, -0.44))
	PenthouseLarder.show_mesh(fork_mesh(), Vector3(0, 0.003, 0), held)
	draw(held, food, Vector3(0, 0.006, -0.04))
	held.verb = "Eat"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, noise_of(food), Vector3(0, -0.1, -0.3), -8.0)
		Captions.say(player, tasted(food, {}))
		Hands.of(player).discard()
	return held


## Puts food on the plate the player carries, or in their hands. False if it would not fit.
static func serve(player: Player, food: Dictionary) -> bool:
	var plate := Hands.of(player).item as LullKitchenPlate
	if plate == null:
		Hands.of(player).take(on_fork(food))
		return true
	var refusal := plate.add(food)
	if not refusal.is_empty():
		Captions.say(player, refusal)
		return false
	Sounds.play(player.camera, "jazz_kitchen_fork", Vector3(0, -0.2, -0.4), -12.0)
	return true


static func draw(root: Node3D, food: Dictionary, at := Vector3.ZERO) -> void:
	var done := float(food.get("done", 1.0))
	match String(food.id):
		"waffle":
			waffle(root, float(food.get("top", done)), at + Vector3.UP * 0.008)
		"chicken":
			chicken(root, food.get("kind", "dark"), done, 1.0, at)
		"grits":
			grits(root, at)
		"eggs":
			var node := Node3D.new()
			node.position = at
			root.add_child(node)
			for piece: MeshInstance3D in PenthouseLarder.egg_in_pan(node):
				PenthouseLarder.color_egg(piece, done)
		"hash":
			hash_heap(root, done, food.get("things", ["potato"]) as Array, at)
		"biscuit":
			biscuit(root, done, at)
		"pie":
			pie(root, at)
		"tomato":
			tomato(root, done, at)


static func noise_of(food: Dictionary) -> String:
	return "jazz_kitchen_crunch" if String(food.id) in ["waffle", "chicken", "hash"] else "bite"


## What is said at the first bite. Kind, on the whole.
static func tasted(food: Dictionary, on: Dictionary) -> String:
	var done := float(food.get("done", 1.0))
	match String(food.id):
		"waffle":
			if done > 1.65:
				return "Charcoal, in squares. Mrs. Tibbs has served worse to better."
			if absf(float(food.get("top", done)) - float(food.get("under", done))) > 0.6:
				return "One side is perfect. The other side is an opinion."
			if done < 0.65:
				return "Soft in the middle. It could have used a minute more."
			if done > 1.3:
				return "Dark at the edges. Teddy would ask for it that way."
			if float(food.get("mixed", 1.0)) > 1.5:
				return "Gold, and a little tough. It was beaten too long."
			return "Crisp, then soft, and the syrup finds every square." if float(on.get("syrup", 0.0)) > 0.0 else "Crisp outside, soft inside. It could stand syrup."
		"chicken":
			if done > 1.65:
				return "It crunches all the way down. Even the bone looks sorry."
			if done < 0.65:
				return "Pink at the bone. Back in the fat, next time."
			if done > 1.3:
				return "Dark and loud. Still good."
			return "It shatters. Pepper, salt, and somebody’s patience." if String(food.get("kind", "")) == "dark" else "Crisp as a snare, and it runs down your wrist."
		"grits":
			return "Lumpy. Stir them next time. Butter forgives it." if float(food.get("lumps", 0.0)) > 0.6 else "Smooth, hot, and mostly butter."
		"eggs":
			return "Lace all the way through." if done > 1.4 else "Still thinking about being an egg." if done < 0.55 else "The yolk runs into everything, as it should."
		"hash":
			if done > 1.6:
				return "Ash, with onions."
			return "Crisp at the bottom, soft on top. Good with an egg." if done > 0.6 else "The potatoes are still arguing."
		"biscuit":
			return "Hollow and black. It would make a fine drum." if done > 1.65 else "Doughy. A little early." if done < 0.6 else "It comes apart in layers, and is gone."
		"pie":
			return "Nutmeg, and something she won’t write down."
		"tomato":
			return "Sharp, then sweet. The cornmeal does the talking."
	return "Good."
