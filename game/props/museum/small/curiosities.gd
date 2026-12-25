extends Prop
## The founder's cabinet of curiosities. Look at anything in it to hear what it is.

const FOLDER := "res://art/models/museum_small_%s/museum_small_%s.gltf"
const SHELVES: Array[float] = [0.66, 1.09, 1.52, 1.95]

var _tool: SurfaceTool


func _ready() -> void:
	_tool = MuseumInsects.pen(MuseumInsects.body_material())
	# Shelf, place, model, size, turn, name, words.
	_scan(1, -1.35, "bursa", 1.35, Vector3(0, 0.4, 0), "Frog shell", "Bursa bufonia. The knobs grow in two straight rows, one for each pause.")
	await FloorManager.breathe(self)
	_scan(1, -0.45, "ecphora", 1.25, Vector3(0, -0.5, 0), "Ecphora", "From a Maryland cliff, about ten million years old. It has kept its rusty brown color.")
	await FloorManager.breathe(self)
	_scan(1, 0.45, "scallop", 1.2, Vector3(0, 0.3, 0), "Fossil scallop", "Living scallops have up to two hundred eyes, each with a mirror in it.")
	await FloorManager.breathe(self)
	_scan(1, 1.35, "barnacle", 1.35, Vector3(0, 0.2, 0), "Whale barnacle", "It settles on a humpback whale as a larva and stays for life.")
	await FloorManager.breathe(self)
	_scan(2, -1.35, "crab", 1.4, Vector3(-0.35, 0.2, 0), "London Clay crab", "Zanthopsis. It lived when Kent was warm and had palm trees.")
	await FloorManager.breathe(self)
	_scan(2, -0.45, "dobson", 0.95, Vector3(0, 0.5, 0), "Dobsonfly", "Corydalus. The larva lives up to five years underwater. The adult lives about a week.")
	await FloorManager.breathe(self)
	_scan(2, 0.45, "julodis", 0.7, Vector3(-1.25, 0.3, 0), "Jewel beetle", "Julodis. The spots are tufts of waxy hair.")
	await FloorManager.breathe(self)
	_scan(2, 1.35, "urchin", 1.6, Vector3(0.6, 0.2, 0), "Sea urchin with spines", "Hemicidaris. Jurassic. Spines usually fall off first, so this one was buried quickly.")
	await FloorManager.breathe(self)
	# Eggs, smallest to largest, on the top shelf.
	var eggs: Array[Array] = [[-1.62, 0.013, "f4f0e8"], [-1.5, 0.028, "5aa0b0"], [-1.35, 0.056, "e8d8c0"], [-1.1, 0.13, "2f5a52"], [-0.44, 0.155, "efe6d0"]]
	for egg: Array in eggs:
		var long: float = egg[1]
		var at := Vector3(egg[0], SHELVES[3] + 0.012 + long * 0.5, 0.0)
		MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, at), Vector3(long * 0.78, long, long * 0.78), Color(String(egg[2])), 20, 14)
		MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, at - Vector3.UP * long * 0.5), Vector3(long * 0.62, 0.024, long * 0.62), Color("8a6a30"), 14, 4)
		await FloorManager.breathe(self)
	_look(Vector3(-1.32, SHELVES[3] + 0.09, 0), Vector3(0.72, 0.2, 0.2), "Eggs in order", "Hummingbird, robin, hen, emu. The ostrich egg is in the next case.")
	_look(Vector3(-0.44, SHELVES[3] + 0.09, 0), Vector3(0.3, 0.2, 0.2), "Ostrich egg", "It weighs about three pounds. A hummingbird's egg is about 2,000 times smaller.")
	_add_nautilus(Vector3(0.45, SHELVES[3] + 0.13, 0))
	await FloorManager.breathe(self)
	_look(Vector3(0.45, SHELVES[3] + 0.13, 0), Vector3(0.3, 0.26, 0.2), "Nautilus, cut in half", "It lives only in the last room and seals the ones behind it.")
	_add_nest(Vector3(1.3, SHELVES[3] + 0.16, 0))
	await FloorManager.breathe(self)
	_look(Vector3(1.3, SHELVES[3] + 0.16, 0), Vector3(0.36, 0.3, 0.24), "Paper wasps' nest", "Made of chewed wood from a fence. The green bands are paint.")
	# The low shelf holds seeds and pods.
	for side: float in [-1.0, 1.0]:
		MuseumInsects.add_blob(_tool, Transform3D(Basis(Vector3.BACK, side * 0.22), Vector3(-1.32 + side * 0.075, SHELVES[0] + 0.15, 0)), Vector3(0.17, 0.27, 0.15), Color("6a4a34"), 18, 14)
	_look(Vector3(-1.32, SHELVES[0] + 0.15, 0), Vector3(0.36, 0.3, 0.2), "Coco de mer", "The largest seed there is. Sailors found them floating and thought they grew undersea.")
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in 9:
		var at := Vector3(-0.45 + (i % 3 - 1) * 0.12, SHELVES[0], (i / 3 - 1) * 0.08)
		_add_poppy(at, random.randf_range(0.1, 0.19), random)
		await FloorManager.breathe(self)
	_look(Vector3(-0.45, SHELVES[0] + 0.12, 0), Vector3(0.4, 0.26, 0.24), "Poppy heads", "The seeds shake out of the holes in the wind.")
	for i: int in 26: # A honesty stem's silver coins.
		var t := i / 25.0
		var at := Vector3(0.45 + sin(i * 2.4) * 0.11 * (1.0 - t * 0.5), SHELVES[0] + 0.07 + t * 0.24, cos(i * 2.4) * 0.05)
		MuseumInsects.add_blob(_tool, Transform3D(Basis(Vector3.UP, i * 1.1), at), Vector3(0.036, 0.044, 0.002), Color("e6e2d2"), 10, 6)
		MuseumInsects.add_line(_tool, Vector3(0.45, at.y - 0.04, 0), at, 0.0012, Color("8a7a58"))
		await FloorManager.breathe(self)
	MuseumInsects.add_line(_tool, Vector3(0.45, SHELVES[0], 0), Vector3(0.45, SHELVES[0] + 0.3, 0), 0.0022, Color("8a7a58"))
	_look(Vector3(0.45, SHELVES[0] + 0.17, 0), Vector3(0.3, 0.32, 0.2), "Honesty", "Named for its clear pods, which show the seeds.")
	_add_sponge(Vector3(1.3, SHELVES[0], 0))
	await FloorManager.breathe(self)
	_look(Vector3(1.3, SHELVES[0] + 0.16, 0), Vector3(0.26, 0.34, 0.2), "Venus's flower basket", "A glass sponge. A pair of shrimp move in when small and grow too large to leave.")
	part(_tool.commit(), Vector3.ZERO)
	for x: float in [-0.9, 0.9]:
		lamp(Vector3(x, 2.22, 0.2), Color("ffe2b0"), 0.75, 2.1)


func _scan(shelf: int, x: float, model: String, size: float, turn: Vector3, title: String, line: String) -> void:
	var one := (load(FOLDER % [model, model]) as PackedScene).instantiate() as Node3D
	add_child(one)
	one.transform = Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size * 1.2), Vector3(x, SHELVES[shelf] + 0.035, 0))
	if model == "julodis":
		one.position.y += 0.05
	Blocks.light_from_probes(one)
	MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, Vector3(x, SHELVES[shelf] + 0.012, 0)), Vector3(0.2, 0.03, 0.16), Color("26382f"), 16, 4)
	_look(Vector3(x, SHELVES[shelf] + 0.14, 0), Vector3(0.4, 0.3, 0.26), title, line)


func _look(at: Vector3, size: Vector3, title: String, line: String) -> void:
	box(Vector3(0.24, 0.032, 0.004), Vector3(at.x, _shelf_under(at.y) - 0.016, 0.2), "#efe6d0 r0.9")
	words(title, 0.018, Vector3(at.x, _shelf_under(at.y) - 0.016, 0.203), Color("2b251d"), "typed")
	handle("Look at " + title.to_lower(), size, at, func(_player: Player) -> void:
		Captions.say(self, "%s. %s" % [title, line], 7.0)
		Facts.announce(&"item_read", "museum/" + title.to_lower()))


func _shelf_under(height: float) -> float:
	var found := SHELVES[0]
	for shelf: float in SHELVES:
		if shelf <= height:
			found = shelf
	return found


func _add_nautilus(at: Vector3) -> void:
	var last := Vector3.ZERO
	for i: int in 90:
		var t := i / 89.0
		var angle := t * TAU * 2.3
		var radius := 0.012 * pow(10.0, t)
		var here := at + Vector3(cos(angle), sin(angle), 0) * radius
		if i > 0:
			MuseumInsects.add_line(_tool, last, here, 0.0045, Color("d89058").lerp(Color("f4ead8"), 0.5 + 0.5 * sin(angle * 6.0)))
		if i % 3 == 0 and i > 30 and i < 78: # The walls between the rooms.
			var inner := 0.012 * pow(10.0, maxf(0.0, t - 1.0 / 2.3))
			var bent := at + Vector3(cos(angle - 0.12), sin(angle - 0.12), 0) * (radius + inner) * 0.5
			MuseumInsects.add_line(_tool, here, bent, 0.002, Color("f4ead8"))
			MuseumInsects.add_line(_tool, bent, at + Vector3(cos(angle), sin(angle), 0) * inner, 0.002, Color("f4ead8"))
		last = here
	MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.02)), Vector3(0.2, 0.2, 0.02), Color("c8a888"), 20, 10)
	MuseumInsects.add_line(_tool, at + Vector3(0, -0.13, 0), at + Vector3(0, -0.06, -0.01), 0.004, Color("8a6a30"))


func _add_nest(at: Vector3) -> void:
	for ring: int in range(0, 6):
		for i: int in maxi(1, ring * 6):
			var angle := TAU * i / maxf(1.0, ring * 6.0)
			var spot := Vector3(cos(angle), sin(angle) * 0.85, 0) * ring * 0.024
			for side: int in 6:
				var a := TAU * side / 6.0
				var b := TAU * (side + 1) / 6.0
				var ink := Color("a89a86").lerp(Color("7a8a90") if ring % 3 == 1 else Color("c8baa0"), 0.5)
				for deep: float in [0.03, 0.0]:
					MuseumInsects.add_line(_tool, at + spot + Vector3(cos(a), sin(a), 0) * 0.0125 + Vector3(0, 0, deep), at + spot + Vector3(cos(b), sin(b), 0) * 0.0125 + Vector3(0, 0, deep), 0.0016, ink)
	MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.012)), Vector3(0.27, 0.235, 0.03), Color("8a7c68"), 18, 9)


func _add_poppy(at: Vector3, tall: float, random: RandomNumberGenerator) -> void:
	var top := at + Vector3(random.randf_range(-0.02, 0.02), tall, 0)
	MuseumInsects.add_line(_tool, at, top, 0.0018, Color("a08a5c"))
	MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, top + Vector3.UP * 0.014), Vector3(0.032, 0.036, 0.032), Color("b89a68"), 12, 8)
	MuseumInsects.add_blob(_tool, Transform3D(Basis.IDENTITY, top + Vector3.UP * 0.034), Vector3(0.036, 0.007, 0.036), Color("8a6c40"), 12, 4)


func _add_sponge(at: Vector3) -> void:
	for i: int in 18:
		for way: float in [-1.0, 1.0]:
			var last := Vector3.ZERO
			for step: int in 13:
				var t := step / 12.0
				var angle := TAU * i / 18.0 + way * t * 1.6
				var wide := 0.028 + 0.034 * pow(t, 0.8)
				var here := at + Vector3(cos(angle) * wide, 0.012 + t * 0.29, sin(angle) * wide)
				if step > 0:
					MuseumInsects.add_line(_tool, last, here, 0.0011, Color("eef0ec"))
				last = here
