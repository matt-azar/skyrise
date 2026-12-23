extends Prop
## A specimen cabinet of sixteen drawers. Each is filled the first time it is
## pulled out, and only one in each column stays open.

const COLUMNS := 4
const ROWS := 4
const FRONT := Vector2(0.56, 0.26)
const PITCH := Vector2(0.59, 0.285)
const LOW := 0.2
const DEEP := 0.42
const PULL := 0.4
const FACE := 0.27 # Where the fronts are.

## Title, what is said on opening, and what to put inside.
const CONTENTS: Array[Array] = [
	["Eggs I", "American robin, gray catbird, song sparrow. Collected before 1918, when the law changed.", "eggs", ["4a9aa8", "2a7a88", "c8c0a0"]],
	["Eggs II", "Killdeer, tern, murre. The pointed ones roll in a circle and stay on the ledge.", "eggs", ["b8a888", "a8b0a0", "7a9a98"]],
	["Weevils", "One hundred of one species, so that nobody can say they were alike.", "beetles", ["2a7a50", "c8a030"]],
	["Scarabs", "Every one is a dung beetle. They steer by the Milky Way.", "beetles", ["8a2a60", "2a60c0"]],
	["Land snails", "The spiral nearly always turns to the right.", "snails", ["d8b070", "8a5a3a", "e8dcc0"]],
	["Sea snails", "Cowries were money for longer than coins have been.", "snails", ["e8c8b0", "c88a78", "f0e8dc"]],
	["Seeds I", "Peas, beans and vetches. The oldest seed known to have sprouted was two thousand years old.", "seeds", ["5a7a3a", "a84030", "2a2018", "d8c090"]],
	["Seeds II", "Grasses. Most of what anyone has ever eaten is in this drawer.", "seeds", ["d8b860", "c09040", "a87838", "e8d8a0"]],
	["Sand", "Twelve beaches. The black is Hawaii, the pink is Bermuda, the green is olivine.", "sand", ["d8c8a0", "1c1a1c", "d89a90", "6a8a4a", "e8e4d8", "b87850"]],
	["Feathers", "No blue pigment in any of them. The blue is only a way of bending light.", "feathers", ["2a5ab0", "c02a28", "3a3a3c", "d8b830", "e8e4dc"]],
	["Moths", "Underwings and hawkmoths, taken at a lamp on one night in July.", "moths", [11]],
	["Blues", "Forty years of the same meadow. They get smaller to the right.", "moths", [6]],
	["Galls", "Homes an oak builds around a wasp's egg. Good black ink was made from these.", "galls", ["8a5a38", "a87850", "6a7a3a"]],
	["Cones", "Hemlock, larch, spruce, pine. They open when dry and close when it rains.", "cones", ["6a4428", "8a5c38"]],
	["Crabs", "Fossils, fifty million years old. Crabs have been invented at least five times.", "crabs", []],
	["Ladybugs", "Count the spots all you like. It is not their age.", "beetles", ["d02818", "f08020"]],
]

var _boxes: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = []


func _ready() -> void:
	for number: int in CONTENTS.size():
		var at := Vector3((number % COLUMNS - (COLUMNS - 1) / 2.0) * PITCH.x, LOW + (ROWS - 1 - number / COLUMNS) * PITCH.y, 0)
		var drawer := pivot(at)
		drawer.name = "Drawer%d" % (number + 1)
		rounded(Vector3(FRONT.x, FRONT.y, 0.025), 0.006, Vector3(0, FRONT.y / 2.0, FACE), "museum_walnut", drawer)
		box(Vector3(0.17, 0.045, 0.004), Vector3(0, FRONT.y * 0.7, FACE + 0.014), "museum_brass", drawer)
		box(Vector3(0.156, 0.033, 0.004), Vector3(0, FRONT.y * 0.7, FACE + 0.0155), "#efe6d0 r0.9", drawer)
		words(CONTENTS[number][0], 0.02, Vector3(0, FRONT.y * 0.7, FACE + 0.019), Color("2b251d"), "typed", drawer)
		tube([Vector3(-0.05, FRONT.y * 0.38, FACE + 0.012), Vector3(-0.045, FRONT.y * 0.34, FACE + 0.034),
				Vector3(0.045, FRONT.y * 0.34, FACE + 0.034), Vector3(0.05, FRONT.y * 0.38, FACE + 0.012)], 0.006, "museum_brass", drawer)
		_boxes.append(drawer)
		_open.append(false)
		_handles.append(handle("Open drawer: " + String(CONTENTS[number][0]), Vector3(FRONT.x, FRONT.y, 0.07), Vector3(0, FRONT.y / 2.0, FACE + 0.01),
				func(_player: Player) -> void: pull(number), drawer))


## Opens a drawer, or shuts it if it is open.
func pull(number: int) -> void:
	if not _open[number]:
		for row: int in ROWS:
			var other := number % COLUMNS + row * COLUMNS
			if _open[other]:
				_slide(other, false)
		if not _boxes[number].has_node(^"Inside"):
			_fill(number)
		Captions.say(self, "%s. %s" % [CONTENTS[number][0], CONTENTS[number][1]], 6.0)
	_slide(number, not _open[number])


func is_open(number: int) -> bool:
	return _open[number]


func _slide(number: int, out: bool) -> void:
	_open[number] = out
	_handles[number].prompt = ("Close drawer: " if out else "Open drawer: ") + String(CONTENTS[number][0])
	sound("museum_small_drawer", _boxes[number].position, -6.0, randf_range(0.93, 1.07))
	var inside := _boxes[number].get_node(^"Inside") as Node3D
	inside.show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_boxes[number], "position:z", PULL if out else 0.0, 0.5)
	if not out:
		tween.tween_callback(inside.hide)


func _fill(number: int) -> void:
	var inside := pivot(Vector3.ZERO, _boxes[number])
	inside.name = "Inside"
	const WIDE := 0.52
	var middle := FACE - 0.012 - DEEP / 2.0
	box(Vector3(WIDE, 0.01, DEEP), Vector3(0, 0.09, middle), "#efe8d8 r0.95", inside)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.13, DEEP), Vector3(side * WIDE / 2.0, 0.105, middle), "museum_walnut", inside)
	box(Vector3(WIDE, 0.13, 0.012), Vector3(0, 0.105, middle - DEEP / 2.0), "museum_walnut", inside)
	var floor_at := Vector3(0, 0.096, middle)
	var random := RandomNumberGenerator.new()
	random.seed = number + 40
	var tool := MuseumInsects.pen(MuseumInsects.body_material())
	var inks: Array = CONTENTS[number][3]
	match String(CONTENTS[number][2]):
		"eggs":
			_lay_eggs(tool, floor_at, inks, random)
		"beetles":
			_lay_beetles(inside, floor_at, inks, random)
		"snails":
			for i: int in 24:
				var at := floor_at + Vector3((i % 6 - 2.5) * 0.08, 0.012, (i / 6 - 1.5) * 0.095)
				_add_snail(tool, at, random.randf_range(0.024, 0.038), Color(String(inks[i / 6 % inks.size()])), random.randf_range(0, TAU))
		"seeds":
			for tray: int in 8:
				var corner := floor_at + Vector3((tray % 4 - 1.5) * 0.125, 0.004, (tray / 4 - 0.5) * 0.19)
				var ink := Color(String(inks[tray % inks.size()])).lerp(Color("8a7a50"), random.randf() * 0.3)
				var size := Vector3(0.006, 0.005, 0.009) * random.randf_range(0.8, 1.8)
				for i: int in 46:
					var at := corner + Vector3(random.randf_range(-0.05, 0.05), random.randf_range(0, 0.006), random.randf_range(-0.08, 0.08))
					MuseumInsects.add_blob(tool, Transform3D(Basis(Vector3.UP, random.randf_range(0, TAU)), at), size, ink * random.randf_range(0.8, 1.15), 5, 4)
				box(Vector3(0.004, 0.03, 0.185), corner + Vector3(0.0625, 0.01, 0), "#efe8d8 r0.9", inside)
			box(Vector3(0.5, 0.03, 0.004), floor_at + Vector3(0, 0.012, 0), "#efe8d8 r0.9", inside)
		"sand":
			for i: int in 12:
				var at := floor_at + Vector3((i % 6 - 2.5) * 0.08, 0.0, (i / 6 - 0.5) * 0.16)
				var ink := String(inks[i % inks.size()])
				cylinder(0.024, 0.05, at + Vector3.UP * 0.027, "#%s r0.95" % ink, inside)
				cylinder(0.026, 0.085, at + Vector3.UP * 0.045, "#cfe0e0 r0.05 a0.14", inside)
				cylinder(0.023, 0.018, at + Vector3.UP * 0.094, "#a87848 r0.9", inside)
		"feathers":
			for i: int in 15:
				_add_feather(tool, floor_at + Vector3((i % 15 - 7.0) * 0.033, 0.006, random.randf_range(-0.02, 0.02)),
						random.randf_range(0.2, 0.3), Color(String(inks[i / 3 % inks.size()])), random.randf_range(-0.08, 0.08))
		"moths":
			_lay_moths(tool, inside, floor_at, int(inks[0]), random)
		"galls":
			for i: int in 30:
				var at := floor_at + Vector3((i % 6 - 2.5) * 0.08, 0.014, (i / 6 - 2.0) * 0.075)
				var size := random.randf_range(0.018, 0.034)
				MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, at), Vector3(size, size * 0.95, size), Color(String(inks[i % inks.size()])), 10, 7)
				MuseumInsects.add_line(tool, at, at + Vector3(size, -size * 0.3, size * 0.4), 0.0018, Color("4a3422"))
		"cones":
			for i: int in 12:
				_add_cone(tool, floor_at + Vector3((i % 4 - 1.5) * 0.12, 0.022, (i / 4 - 1.0) * 0.125), random.randf_range(0.05, 0.095), Color(String(inks[i % inks.size()])))
		"crabs":
			var crab := load("res://art/models/museum_small_crab/museum_small_crab.gltf") as PackedScene
			for i: int in 6:
				var one := crab.instantiate() as Node3D
				inside.add_child(one)
				var size := random.randf_range(0.5, 0.66)
				one.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, random.randf_range(-0.4, 0.4), 0)).scaled(Vector3.ONE * size),
						floor_at + Vector3((i % 3 - 1.0) * 0.16, 0.02, (i / 3 - 0.5) * 0.18 + 0.05))
			Blocks.light_from_probes(inside)
	if String(CONTENTS[number][2]) not in ["beetles", "sand", "crabs"]:
		part(tool.commit(), Vector3.ZERO, inside)


func _lay_eggs(tool: SurfaceTool, floor_at: Vector3, inks: Array, random: RandomNumberGenerator) -> void:
	for i: int in 24:
		var at := floor_at + Vector3((i % 6 - 2.5) * 0.08, 0.012, (i / 6 - 1.5) * 0.095)
		var ink := Color(String(inks[i / 8])).lightened(random.randf_range(0.0, 0.12))
		var size: Vector3 = Vector3(0.026, 0.026, 0.036) * float([0.85, 1.15, 1.0][i / 8])
		MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.012), Vector3(0.06, 0.014, 0.066), Color("f4f0e6"), 8, 4)
		var turned := Basis(Vector3.UP, random.randf_range(0, TAU))
		MuseumInsects.add_blob(tool, Transform3D(turned, at), size, ink, 12, 9)
		if i >= 8: # Speckles.
			for spot: int in 16:
				var way := Vector3(random.randf_range(-1, 1), random.randf_range(0.0, 1), random.randf_range(-1, 1)).normalized()
				MuseumInsects.add_blob(tool, Transform3D(turned, at + turned * (way * size * 0.49)), Vector3.ONE * random.randf_range(0.002, 0.005), Color("4a3a2c"), 4, 3)


func _lay_beetles(inside: Node3D, floor_at: Vector3, inks: Array, random: RandomNumberGenerator) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = MuseumInsects.beetle_mesh()
	many.instance_count = 100
	for i: int in 100:
		var at := floor_at + Vector3((i % 20 - 9.5) * 0.0245, 0.001, (i / 20 - 2.0) * 0.072)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, random.randf_range(-0.08, 0.08)).scaled(Vector3.ONE * random.randf_range(0.032, 0.037)), at))
		many.set_instance_color(i, Color(String(inks[0])).srgb_to_linear())
		many.set_instance_custom_data(i, Color(String(inks[1])).srgb_to_linear())
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	inside.add_child(shown)


func _lay_moths(bodies: SurfaceTool, inside: Node3D, floor_at: Vector3, kind: int, random: RandomNumberGenerator) -> void:
	var wings := MuseumInsects.pen(MuseumInsects.wing_material())
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	var across := 4 if kind == 11 else 8
	var down := 4 if kind == 11 else 5
	for i: int in across * down:
		var half := 0.056 if kind == 11 else 0.028 - 0.0015 * (i % across)
		var at := floor_at + Vector3((i % across - (across - 1) / 2.0) * 0.5 / across, 0.01, (i / across - (down - 1) / 2.0) * 0.39 / down)
		MuseumInsects.add_butterfly(wings, bodies, kind, Transform3D(flat, at), half, random.randf_range(0.12, 0.3), random.randf_range(0.82, 1.0))
	part(wings.commit(), Vector3.ZERO, inside)


## A shell as beads along a spiral that grows as it turns.
func _add_snail(tool: SurfaceTool, at: Vector3, size: float, ink: Color, turn: float) -> void:
	for i: int in 26:
		var t := i / 25.0
		var grow := pow(0.12, 1.0 - t)
		var angle := turn + t * TAU * 2.6
		var spot := Vector3(cos(angle) * 0.42 * grow, 0.55 * (1.0 - grow), sin(angle) * 0.42 * grow) * size
		MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, at + spot), Vector3.ONE * size * 0.62 * grow, ink.lerp(ink.darkened(0.45), 0.5 + 0.5 * sin(angle * 5.0)), 7, 5)


func _add_feather(tool: SurfaceTool, at: Vector3, long: float, ink: Color, turn: float) -> void:
	var place := Basis(Vector3.UP, turn)
	MuseumInsects.add_line(tool, at + place * Vector3(0, 0, long * 0.5), at + place * Vector3(0, 0, -long * 0.48), 0.0009, Color("e8dcc0"))
	for i: int in 34:
		var t := i / 33.0
		var wide := 0.017 * sin(PI * pow(t, 0.75)) + 0.001
		var root := Vector3(0, 0, long * (0.3 - 0.78 * t))
		for side: float in [-1.0, 1.0]:
			MuseumInsects.add_line(tool, at + place * root, at + place * (root + Vector3(side * wide, 0.001, -wide * 0.9)), 0.0024, ink.lerp(Color("3a342c"), 0.55 if t < 0.25 or i % 9 == 0 else 0.0))


func _add_cone(tool: SurfaceTool, at: Vector3, long: float, ink: Color) -> void:
	for i: int in 60:
		var t := i / 59.0
		var angle := i * 2.399963
		var wide := long * 0.3 * sin(PI * pow(t * 0.94 + 0.03, 0.7))
		var way := Vector3(cos(angle), sin(angle), 0)
		var basis_here := Basis(Vector3.BACK, angle - PI / 2.0) * Basis(Vector3.RIGHT, 0.7)
		MuseumInsects.add_blob(tool, Transform3D(basis_here, at + way * wide * 0.6 + Vector3(0, 0, (0.5 - t) * long)),
				Vector3(long * 0.17, wide + 0.004, long * 0.05), ink * (0.8 + 0.3 * (i % 3) / 2.0), 5, 4)
