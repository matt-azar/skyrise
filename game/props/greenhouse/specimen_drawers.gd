extends "res://game/props/greenhouse/cabinet.gd"
## The herbarium's cabinet of pressed plants. Each drawer has one sheet.

const OUT := 0.34
## Name, what the label adds, leaf shape, and the color it dried to.
const SHEETS: Array[Array] = [
	["Common Regret", "Picked too early.", "feather", "6b6a3c"],
	["Lesser Regret", "Picked too late.", "feather", "7a6a48"],
	["Tuesday Fern", "Opens on Tuesdays. Shut when found.", "fern", "5d6b3e"],
	["Elevator Moss", "Grows between floors.", "moss", "566b3a"],
	["False Basil", "Smells of basil. Is not basil.", "oval", "5f6e44"],
	["True Basil", "Disputed.", "oval", "66703f"],
	["Lobby Orchid", "Found waiting.", "flower", "9a6a78"],
	["Quiet Thistle", "Apologized twice.", "thistle", "6f6485"],
	["Borrowed Rose", "Please return.", "flower", "8e4a42"],
	["Late Primrose", "Any minute now.", "flower", "b09a52"],
	["Ninth Avenue Clover", "Five leaves. One is a loan.", "clover", "5a7044"],
	["Glass Nettle", "Handle once.", "feather", "7f9488"],
	["Interior Palm", "Has never seen weather.", "fern", "70723f"],
	["Widow's Umbrella", "Still damp.", "clover", "4f5a48"],
	["Paper Birch", "This sheet is the specimen.", "none", "a08a60"],
	["Night Bindweed", "Do not press after dark. It presses back.", "vine", "4d5568"],
	["Visitor", "Collected at the door. Let go the same day.", "clover", "6a7a50"],
	["Ivy", "Not in. She said she would be back.", "ghost", "b9ae90"],
]

var _labels: Array[Label3D] = []


func _ready() -> void:
	columns = 3
	rows = 6
	first = Vector3(-0.3565, 0.231, 0.222)
	step = Vector2(0.3565, 0.1555)
	front_size = Vector2(0.322, 0.132)
	_set_up(_front())
	_label_fronts()


static func _front() -> ArrayMesh:
	const KEY := "drawer front"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	return Ironwork.join([
		[Ironwork.box(Vector3(0.324, 0.134, 0.018), 0.005, "#5c3e29 r0.5"), Vector3.ZERO],
		[Ironwork.box(Vector3(0.292, 0.102, 0.006), 0.002, "#4a3120 r0.6"), Vector3(0, 0, 0.008)],
		[Ironwork.box(Vector3(0.15, 0.036, 0.004), 0.0015, Ironwork.BRASS), Vector3(0, 0.022, 0.0125)],
		[Ironwork.box(Vector3(0.14, 0.027, 0.004), 0.0, "#ece6d2 r0.8"), Vector3(0, 0.022, 0.0132)],
		[Shapes.sphere(Vector3(0.022, 0.022, 0.022), Blocks.material(Ironwork.BRASS), 10), Vector3(0, -0.026, 0.022)],
	], KEY)


func _label_fronts() -> void:
	for i: int in SHEETS.size():
		var label := words(SHEETS[i][0], 0.0145, middle_of(i) + Vector3(0, 0.022, 0.0156), Color("2a2622"), "typed")
		label.shaded = true
		label.visibility_range_end = 7.0
		_labels.append(label)


func _title(i: int) -> String:
	return "the drawer: " + String(SHEETS[i][0])


func _pose(i: int, amount: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, middle_of(i) + Vector3(0, 0, OUT * amount))


func _slide(inside: Node3D, i: int, amount: float) -> void:
	inside.position = middle_of(i) + Vector3(0, 0, OUT * amount)
	_labels[i].position.z = middle_of(i).z + 0.0156 + OUT * amount


func _opened(i: int, now_open: bool) -> void:
	sound("greenhouse_words_drawer", middle_of(i), -8.0, 1.0 if now_open else 0.9)
	if now_open:
		Captions.say(self, "%s. %s" % [SHEETS[i][0], SHEETS[i][1]])
		fact("greenhouse_specimen:%d" % i)


func _fill(i: int, inside: Node3D) -> void:
	var tray: Array[Array] = [[Ironwork.box(Vector3(0.306, 0.008, 0.37), 0.0, "#6d4d34 r0.7"), Vector3(0, -0.058, -0.19)],
			[Ironwork.box(Vector3(0.306, 0.09, 0.008), 0.0, "#6d4d34 r0.7"), Vector3(0, -0.015, -0.37)],
			[Ironwork.box(Vector3(0.26, 0.004, 0.32), 0.0, "#e4dabd r0.95"), Vector3(0, -0.05, -0.19)]]
	for side: float in [-1.0, 1.0]:
		tray.append([Ironwork.box(Vector3(0.008, 0.09, 0.37), 0.0, "#6d4d34 r0.7"), Vector3(side * 0.151, -0.015, -0.19)])
	part(Ironwork.join(tray, "drawer tray"), Vector3.ZERO, inside)
	var pressed := press_plant(SHEETS[i][2], Color(String(SHEETS[i][3])), i + 3)
	if pressed != null:
		part(pressed, Vector3(0, -0.046, -0.1), inside)
	for line: Array in [[SHEETS[i][0], "hand", 0.021, -0.063], ["Verdigris Herbarium  No. %d" % (580 + i), "typed", 0.0085, -0.045]]:
		var label := words(line[0], line[2], Vector3(0.0, -0.0465, line[3]), Color("3a3026"), line[1], inside)
		label.rotation.x = -PI / 2.0
		label.shaded = true


## A plant dried flat, lying on y = 0 with its foot at the origin and its top
## toward -Z. It is about 0.24 m long.
static func press_plant(shape: String, tint: Color, seed_number: int) -> ArrayMesh:
	if shape == "none":
		return null
	var plant := Flora.new(seed_number)
	var ghost := shape == "ghost" # Only the stain a plant leaves behind.
	if ghost or shape == "vine":
		var path: Array[Vector3] = []
		for i: int in 13:
			path.append(Vector3(sin(i * 0.8) * 0.045, 0.0005, 0.0 - i * 0.019))
		plant.stem(path, 0.0016, 0.0008, tint.darkened(0.15), 4)
		for i: int in range(1, 13):
			var side := 1.0 if i % 2 == 0 else -1.0
			plant.leaf(Flora.aim(path[i], side * -65.0 + plant.vary(0, 12)), 0.045, 0.042, 0.0, plant.shade(tint), Color(0, 0, 0, 0), [0.5, 1.0, 0.62, 0.45, 0.0], 0.0, 0.0)
		return plant.mesh(Flora.material(0.05, 0.0, 0.0))
	var stalk: Array[Vector3] = [Vector3.ZERO, Vector3(0.006, 0.0008, -0.08), Vector3(-0.002, 0.0008, -0.16), Vector3(0.008, 0.0008, -0.22)]
	match shape:
		"feather", "oval", "thistle":
			plant.stem(stalk, 0.002, 0.001, tint.darkened(0.25), 4)
			var wide := 0.045 if shape == "oval" else 0.016
			for i: int in 9:
				var at := stalk[0].lerp(stalk[2], (i + 1) / 9.0) + Vector3(0, 0.0008, 0)
				var size := lerpf(0.085, 0.035, i / 9.0)
				plant.leaf(Flora.aim(at, (1.0 if i % 2 == 0 else -1.0) * plant.vary(-58, 9)), size, wide * lerpf(1.0, 0.6, i / 9.0), 0.0, plant.shade(tint), Color(0, 0, 0, 0), [0.15, 0.8, 1.0, 0.7, 0.0], 0.0, 0.0)
			if shape == "thistle":
				for i: int in 15:
					plant.leaf(Flora.aim(stalk[3], (i - 7) * 11.0), 0.035, 0.004, 0.0, plant.shade(tint.lerp(Color("8a5a9a"), 0.7), 0.2), Color(0, 0, 0, 0), [0.6, 1.0, 0.0], 0.0, 0.0)
		"fern":
			for heading: float in [-32.0, 4.0, 35.0]:
				plant.frond(Flora.aim(Vector3(0, 0.001, 0), heading), 0.21 - absf(heading) * 0.0012, 0.0, 13, 0.045, 0.011, tint, 62.0, 0.0, 0.0012)
		"clover":
			for stalk_number: int in 3:
				var heading := (stalk_number - 1) * 24.0
				var tip := Vector3(sin(deg_to_rad(-heading)), 0, -cos(deg_to_rad(heading))) * (0.15 if stalk_number != 1 else 0.19)
				plant.stem([Vector3.ZERO, tip * 0.5 + Vector3(0.006, 0.0008, 0), tip + Vector3(0, 0.0008, 0)], 0.0013, 0.001, tint.darkened(0.2), 4)
				for i: int in 5:
					plant.leaf(Flora.aim(tip + Vector3(0, 0.001, 0), heading + i * 72.0), 0.034, 0.032, 0.0, plant.shade(tint), Color(0, 0, 0, 0), [0.1, 0.7, 1.0, 0.85, 0.3], 0.0, 0.0)
		"moss":
			for i: int in 26:
				var at := Vector3(plant.vary(0, 0.08), 0.001, plant.vary(-0.11, 0.09))
				plant.frond(Flora.aim(at, plant.vary(0, 170)), 0.05, 0.0, 5, 0.012, 0.005, plant.shade(tint, 0.2), 50.0, 0.0, 0.0008)
		"flower":
			plant.stem(stalk, 0.002, 0.0014, Color("6a6a44"), 4)
			for i: int in 3:
				plant.leaf(Flora.aim(stalk[1] + Vector3(0, 0.0008, -0.02 * i), -60.0 if i % 2 == 0 else 55.0), 0.08, 0.028, 0.0, plant.shade(Color("6a7044")), Color(0, 0, 0, 0), [0.15, 0.8, 1.0, 0.7, 0.0], 0.0, 0.0)
			for i: int in 7:
				plant.leaf(Flora.aim(stalk[3] + Vector3(0, 0.0012, 0), i * 51.4), 0.05, 0.034, 0.0, plant.shade(tint, 0.18), tint.lightened(0.25), [0.3, 0.8, 1.0, 0.6], 0.0, 0.0)
	return plant.mesh(Flora.material(0.05, 0.0, 0.0))
