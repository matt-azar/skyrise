class_name HauntedSupper
## What Mrs. Tansy's rooms share: what the table still lacks, what went in the
## soup, and the things a player can carry between the rooms.
##
## All of it is kept in the house's memory, under "supper".

const PATH := "res://data/haunted_table.json"
const TUREEN := "tureen"
const CHINA := "#d8d0bc r0.24"
const BAND := "#241c22 r0.4"
const SILVER := "haunted_silver"

static var _data: Dictionary = {}
## For props outside the house, such as in a test of one prop.
static var _alone: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func memory(from: Node) -> Dictionary:
	var house := HauntedHouse.of(from)
	return (house.memory if house != null else _alone).get_or_add("supper", {})


static func laid(from: Node) -> Array:
	return memory(from).get_or_add("laid", [])


static func is_laid(from: Node, id: String) -> bool:
	return id in laid(from)


static func left(from: Node) -> int:
	return (data().wants as Array).size() - laid(from).size()


static func is_served(from: Node) -> bool:
	return memory(from).get("served", false)


## Marks something as laid. The slates and the portraits hear of it.
static func lay(from: Node, id: String) -> void:
	if is_laid(from, id):
		return
	laid(from).append(id)
	tell(from, &"table_laid", {"what": id, "left": left(from)})


static func tell(from: Node, what: StringName, about: Dictionary = {}) -> void:
	var house := HauntedHouse.of(from)
	if house != null:
		house.tell(what, about)


## Calls `action` once saved state is in place, and at once if it is already.
static func when_restored(from: Node, action: Callable) -> void:
	var house := HauntedHouse.of(from)
	if house != null and not house.is_restored:
		house.restored.connect(action)
	else:
		FloorManager.when_complete(action)


static func hear(from: Node, action: Callable) -> void:
	var house := HauntedHouse.of(from)
	if house != null:
		house.news.connect(action)


# --- The soup


## What went in, by id, and how often.
static func seasoned(from: Node) -> Dictionary:
	return memory(from).get_or_add("soup", {})


static func soup_color(from: Node) -> Color:
	var color := Color("#96642e")
	var added := seasoned(from)
	for seasoning: Dictionary in data().seasonings:
		var times: int = added.get(seasoning.id, 0)
		if times > 0:
			color = color.lerp(Color(String(seasoning.tint)), minf(0.25 + 0.15 * times, 0.6))
	return color


## A remark on the soup as it is now. It changes from one sip to the next.
static func taste(from: Node) -> String:
	var added := seasoned(from)
	var total := 0
	var says: Array = []
	for seasoning: Dictionary in data().seasonings:
		var times: int = added.get(seasoning.id, 0)
		total += times
		if times > 0:
			says.append(seasoning.taste)
	if total > 14:
		return data().too_much
	if not "salt" in added:
		says.append("It wants salt.")
	if says.size() < 2 or randf() < 0.25:
		says.append_array(data().tastes)
	return says.pick_random()


# --- Things to carry


static func want(id: String) -> Dictionary:
	for candidate: Dictionary in data().wants:
		if candidate.id == id:
			return candidate
	return {}


## One of the things the table lacks, ready for Hands.
static func held(id: String) -> Held:
	var size := Vector3(0.24, 0.05, 0.24)
	if id == TUREEN:
		size = Vector3(0.36, 0.3, 0.28)
	elif id != "soup_plate":
		size = Vector3(0.08, 0.2, 0.08)
	var made := HotelFood.held(id, want(id).title, size, Vector3(0.0, -0.36, -0.55) if id == TUREEN else Vector3(0.14, -0.27, -0.48))
	draw(made, id)
	return made


static func draw(root: Node3D, id: String) -> void:
	match id:
		"soup_plate":
			HotelFood.turned(root, [0.0, 0.0, 0.06, 0.0, 0.075, 0.012, 0.085, 0.022, 0.118, 0.03, 0.119, 0.033, 0.084, 0.026, 0.07, 0.012, 0.0, 0.008], Vector3.ZERO, CHINA)
			HotelFood.turned(root, [0.108, 0.0275, 0.119, 0.0305, 0.119, 0.034, 0.108, 0.0315], Vector3.ZERO, BAND)
		"wine_glass":
			HotelFood.turned(root, [0.0, 0.0, 0.032, 0.0, 0.03, 0.004, 0.006, 0.01, 0.005, 0.07, 0.014, 0.085, 0.034, 0.11, 0.038, 0.14, 0.033, 0.18, 0.031, 0.18, 0.035, 0.14, 0.031, 0.112, 0.0, 0.09], Vector3.ZERO, "#c8d4d0 r0.06 a0.3", 16)
		"silver_spoon":
			HotelFood.bar(root, [Vector3(0, 0.004, 0.075), Vector3(0, 0.011, 0.02), Vector3(0, 0.006, -0.05)], 0.004, SILVER)
			HotelFood.ball(root, Vector3(0.03, 0.01, 0.046), Vector3(0, 0.006, -0.07), SILVER)
		"white_candle":
			candle(root, 0.17)
		"black_rose":
			rose(root, 1.0)
		TUREEN:
			tureen(root)


static func candle(root: Node3D, height: float) -> void:
	HotelFood.turned(root, [0.0, 0.0, 0.011, 0.0, 0.0105, height - 0.004, 0.007, height, 0.0, height - 0.002], Vector3.ZERO, "#e4dcc4 r0.5", 12)
	HotelFood.disc(root, 0.0011, 0.012, Vector3(0, height + 0.004, 0), "#1c1612 r0.9")


## A brass lamp with a glass chimney. The flame goes at a height of 0.165.
static func oil_lamp(stand: Node3D) -> void:
	HotelFood.turned(stand, [0.0, 0.0, 0.065, 0.0, 0.06, 0.012, 0.02, 0.03, 0.018, 0.05, 0.055, 0.08, 0.058, 0.115, 0.03, 0.14, 0.026, 0.155, 0.0, 0.155], Vector3.ZERO, "haunted_brass", 20)
	HotelFood.turned(stand, [0.026, 0.155, 0.044, 0.19, 0.042, 0.23, 0.026, 0.28, 0.024, 0.36, 0.022, 0.36, 0.024, 0.28, 0.04, 0.23, 0.042, 0.19, 0.024, 0.155], Vector3.ZERO, "#e8dcc0 r0.1 a0.2", 20)


## A cut rose with its head at the top. `open` runs from 0, a bud, to 1.
static func rose(root: Node3D, open: float) -> Node3D:
	HotelFood.bar(root, [Vector3.ZERO, Vector3(0.006, 0.12, 0), Vector3(0, 0.24, 0)], 0.0025, "#2a3a1e r0.7")
	for side: float in [-1.0, 1.0]:
		var leaf := HotelFood.ball(root, Vector3(0.05, 0.004, 0.028), Vector3(side * 0.026, 0.12 + side * 0.02, 0), "#26341c r0.7", 8)
		leaf.rotation.z = side * 0.5
	var head := rose_head()
	head.position = Vector3(0, 0.24, 0)
	root.add_child(head)
	bloom(head, open)
	return head


## Rings of petals to open and shut with `bloom`.
static func rose_head(size := 1.0) -> Node3D:
	var head := Node3D.new()
	var petal := HauntedShapes.sphere(Vector3(0.034, 0.042, 0.007) * size, Blocks.material("#2c1019 r0.55"), 8)
	for ring: int in 3:
		for i: int in 5:
			var hinge := Node3D.new()
			hinge.rotation.y = TAU * (i + ring * 0.5) / 5.0
			head.add_child(hinge)
			var tilt := Node3D.new()
			hinge.add_child(tilt)
			var mesh := MeshInstance3D.new()
			mesh.mesh = petal
			mesh.position = Vector3(0, 0.019, 0.005 + 0.004 * ring) * size
			mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			mesh.visibility_range_end = 12.0
			tilt.add_child(mesh)
	return head


static func bloom(head: Node3D, open: float) -> void:
	for i: int in 15:
		var ring := i / 5
		var tilt := head.get_child(i).get_child(0) as Node3D
		tilt.rotation.x = lerpf(0.05, 0.3 + 0.42 * ring, open)
		tilt.scale = Vector3.ONE * lerpf(0.62, 1.0 + 0.12 * ring, open)


static func tureen(root: Node3D) -> void:
	HotelFood.turned(root, [0.0, 0.0, 0.07, 0.0, 0.06, 0.018, 0.045, 0.035, 0.1, 0.06, 0.145, 0.11, 0.15, 0.15, 0.142, 0.16, 0.0, 0.16], Vector3.ZERO, CHINA, 30)
	HotelFood.turned(root, [0.15, 0.142, 0.153, 0.15, 0.147, 0.162, 0.14, 0.162], Vector3.ZERO, BAND, 30)
	HotelFood.turned(root, [0.146, 0.16, 0.148, 0.168, 0.11, 0.2, 0.05, 0.222, 0.018, 0.226, 0.012, 0.24, 0.026, 0.255, 0.018, 0.27, 0.0, 0.274], Vector3.ZERO, CHINA, 30)
	HotelFood.turned(root, [0.108, 0.2, 0.114, 0.2, 0.09, 0.212, 0.086, 0.21], Vector3.ZERO, BAND, 30)
	for side: float in [-1.0, 1.0]:
		HotelFood.bar(root, [Vector3(side * 0.143, 0.1, -0.03), Vector3(side * 0.18, 0.125, -0.02), Vector3(side * 0.18, 0.125, 0.02), Vector3(side * 0.143, 0.1, 0.03)], 0.008, CHINA)


## A cup of something, which is drunk in three sips. `last` is said at the end.
static func drink(id: String, title: String, color: String, sips: Array, last: String, glass := false) -> Held:
	var made := HotelFood.held(id, title, Vector3(0.1, 0.09, 0.1), Vector3(0.14, -0.25, -0.44))
	var liquid: MeshInstance3D
	if glass:
		HotelFood.turned(made, [0.0, 0.0, 0.026, 0.0, 0.004, 0.008, 0.004, 0.04, 0.02, 0.055, 0.026, 0.09, 0.024, 0.09, 0.018, 0.058, 0.0, 0.05], Vector3.ZERO, "#c8d4d0 r0.06 a0.3", 16)
		liquid = HotelFood.disc(made, 0.021, 0.022, Vector3(0, 0.066, 0), color)
	else:
		HotelFood.turned(made, [0.0, 0.0, 0.05, 0.0, 0.07, 0.01, 0.068, 0.013, 0.0, 0.005], Vector3.ZERO, CHINA)
		HotelFood.turned(made, [0.0, 0.006, 0.022, 0.006, 0.036, 0.055, 0.034, 0.055, 0.02, 0.012, 0.0, 0.012], Vector3.ZERO, CHINA)
		HotelFood.bar(made, [Vector3(0.034, 0.045, 0), Vector3(0.055, 0.04, 0), Vector3(0.03, 0.02, 0)], 0.003, CHINA)
		liquid = HotelFood.disc(made, 0.031, 0.004, Vector3(0, 0.047, 0), color)
	made.verb = "Sip"
	made.data = {"left": sips.size()}
	made.on_use = func(player: Player) -> void:
		var step := sips.size() - int(made.data.left)
		if step >= sips.size():
			Captions.say(player, last)
			return
		made.data.left = int(made.data.left) - 1
		Sounds.play(player.camera, "penthouse_sip", Vector3.ZERO, -10.0)
		Captions.say(player, sips[step])
		liquid.position.y -= 0.008
		liquid.scale *= 0.88
		if int(made.data.left) == 0:
			liquid.hide()
			made.verb = "Look inside"
			made.title = "Empty " + made.title.to_lower()
			Hands.of(player).describe()
	return made


## Something to eat in a few bites.
static func morsel(id: String, title: String, says: Array, size := Vector3(0.12, 0.08, 0.12)) -> Held:
	var made := HotelFood.held(id, title, size)
	made.verb = "Eat"
	made.data = {"bites": 0}
	made.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "bite", Vector3.ZERO, -8.0)
		var bite: int = made.data.bites
		Captions.say(player, says[bite])
		made.data.bites = bite + 1
		if bite + 1 >= says.size():
			Hands.of(player).discard()
	return made
