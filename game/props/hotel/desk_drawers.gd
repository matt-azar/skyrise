class_name HotelDeskDrawers
extends Prop
## Three drawers on the clerk's side of the front desk. The origin is on the
## floor under the desk's middle, facing the clerk (+Z).

const SIZE := Vector3(0.62, 0.17, 0.4)
const SPACING := 0.8
const HEIGHT := 0.74
const FACE := 0.212
const NAMES: Array[String] = ["STATIONERY", "LOST AND FOUND", "NIGHT DESK"]
const OUT := 0.4

var open: Array[bool] = [false, false, false]

var _slides: Array[Node3D] = []
var _fronts: Array[Interactable] = []
var _inside: Array[Array] = [[], [], []]
var _key: Node3D
var _key_handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 3:
		_make_drawer(i)
	_fill_stationery(_slides[0])
	_fill_lost(_slides[1])
	_fill_night(_slides[2])
	for i: int in 3:
		HotelPaper.merge(_slides[i])
		_set_drawer(i, false, true)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(_show_key)
	_show_key()


func capture() -> Variant:
	return open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 3:
		_set_drawer(i, bool((state as Array)[i]), true)


func front(drawer: int) -> Interactable:
	return _fronts[drawer]


func key_handle() -> Interactable:
	return _key_handle


func _make_drawer(i: int) -> void:
	var root := pivot(Vector3((i - 1) * SPACING, HEIGHT, FACE))
	_slides.append(root)
	rounded(Vector3(SIZE.x, SIZE.y, 0.022), 0.006, Vector3.ZERO, "hotel_walnut", root)
	box(Vector3(SIZE.x - 0.05, SIZE.y - 0.05, 0.004), Vector3(0, 0, 0.0115), "hotel_walnut", root)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, SIZE.y - 0.04, SIZE.z), Vector3(side * (SIZE.x / 2.0 - 0.03), -0.01, -SIZE.z / 2.0), "wood", root)
		box(Vector3(SIZE.x, 0.006, 0.003), Vector3(0, side * (SIZE.y / 2.0 - 0.018), 0.013), "hotel_gold", root)
	box(Vector3(SIZE.x - 0.06, SIZE.y - 0.04, 0.012), Vector3(0, -0.01, -SIZE.z), "wood", root)
	box(Vector3(SIZE.x - 0.06, 0.01, SIZE.z), Vector3(0, -SIZE.y / 2.0 + 0.02, -SIZE.z / 2.0), "hotel_velvet_green", root)
	tube([Vector3(-0.06, -0.03, 0.012), Vector3(-0.055, -0.034, 0.035), Vector3(0.055, -0.034, 0.035), Vector3(0.06, -0.03, 0.012)], 0.006, "hotel_gold", root)
	box(Vector3(0.24, 0.04, 0.003), Vector3(0, 0.03, 0.014), "hotel_gold", root)
	words(NAMES[i], 0.021, Vector3(0, 0.03, 0.0165), Color("201812"), "deco", root)
	_fronts.append(handle("", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: _set_drawer(i, not open[i]), root))


func _set_drawer(i: int, now: bool, instant := false) -> void:
	open[i] = now
	_fronts[i].prompt = ("Close the " if now else "Open the ") + ["stationery", "lost and found", "night desk"][i] + " drawer"
	for thing: Interactable in _inside[i]:
		HotelPaper.allow(thing, now)
	_show_key()
	var goal := FACE + (OUT if now else 0.0)
	if instant:
		_slides[i].position.z = goal
		return
	sound("hotel_drawer", _slides[i].position, -8.0, 1.0 if now else 0.9)
	create_tween().tween_property(_slides[i], "position:z", goal, 0.4).set_trans(Tween.TRANS_SINE)


func _paper(i: int, prompt: String, text: String, size: Vector2, at: Vector3, material: String, title := "") -> void:
	var sheet := box(Vector3(size.x, 0.003, size.y), at, material, _slides[i])
	sheet.rotation.y = 0.12 * signf(at.x)
	if not title.is_empty():
		words(title, 0.012, Vector3(0, 0.002, 0), Color("2a2622"), "deco", sheet).rotation.x = -PI / 2.0
	var root := _slides[i]
	_inside[i].append(handle(prompt, Vector3(size.x, 0.04, size.y), at + Vector3(0, 0.01, 0), func(player: Player) -> void:
		HotelPaper.show(player, root, text, Transform3D(Basis.IDENTITY, at)), root))


func _fill_stationery(root: Node3D) -> void:
	var low := -0.055
	_paper(0, "Read a postcard", "hotel_hall/postcard_1", Vector2(0.15, 0.1), Vector3(-0.19, low, -0.12), "#e8d9b0 r0.6", "THE EVENHOLM")
	_paper(0, "Read a postcard", "hotel_hall/postcard_3", Vector2(0.15, 0.1), Vector3(-0.18, low, -0.27), "#a8c4c0 r0.6", "THE BALLROOM")
	_paper(0, "Read the hotel guide", "hotel_hall/welcome", Vector2(0.12, 0.21), Vector3(0.02, low, -0.18), "#1d2a2c r0.6", "")
	for i: int in 4:
		var pencil := cylinder(0.0035, 0.16, Vector3(0.14 + i * 0.022, low, -0.18), ["#a83028 r0.4", "#28603c r0.4", "#c89830 r0.4", "#1c1c1c r0.4"][i], root)
		pencil.rotation = Vector3(PI / 2.0, 0.05 * i, 0)
	rounded(Vector3(0.07, 0.03, 0.04), 0.005, Vector3(0.24, low + 0.012, -0.12), "hotel_gold", root)


func _fill_lost(root: Node3D) -> void:
	var low := -0.058
	for side: float in [-1.0, 1.0]: # A pair of gloves, one on the other.
		var glove := pivot(Vector3(-0.2 + side * 0.03, low + 0.006 + side * 0.005, -0.2), root)
		glove.rotation.y = side * 0.35
		rounded(Vector3(0.075, 0.012, 0.1), 0.005, Vector3.ZERO, "#6c6c70 r0.9", glove)
		for finger: int in 4:
			rounded(Vector3(0.015, 0.011, 0.07), 0.005, Vector3(-0.028 + finger * 0.0185, 0, -0.08), "#6c6c70 r0.9", glove)
		var thumb := rounded(Vector3(0.017, 0.011, 0.055), 0.005, Vector3(-side * 0.046, 0, -0.02), "#6c6c70 r0.9", glove)
		thumb.rotation.y = side * 0.6
	_inside[1].append(handle("Feel the gloves", Vector3(0.17, 0.05, 0.22), Vector3(-0.2, low + 0.02, -0.2), func(_player: Player) -> void:
		Captions.say(self, "Warm, as if somebody just took them off."), root))
	for side: float in [-1.0, 1.0]: # Spectacles
		var rim: Array[Vector3] = []
		for step: int in 13:
			rim.append(Vector3(0.0 + side * 0.028 + cos(TAU * step / 12.0) * 0.022, low + 0.003, -0.29 + sin(TAU * step / 12.0) * 0.019))
		tube(rim, 0.0016, "hotel_gold", root)
		tube([Vector3(side * 0.05, low + 0.003, -0.29), Vector3(side * 0.055, low + 0.003, -0.24)], 0.0014, "hotel_gold", root)
	_paper(1, "Read the list", "hotel_hall/lost_list", Vector2(0.13, 0.18), Vector3(0.2, low, -0.19), "#ece6d4 r0.8", "LOST AND FOUND")
	_key = HotelKeyRack.make("2508")
	_key.position = Vector3(0.02, low, -0.13)
	_key.rotation.y = 1.2
	root.add_child(_key)
	Blocks.light_from_probes(_key)
	_key_handle = handle("Take the key to 2508", Vector3(0.18, 0.06, 0.12), Vector3(0.02, low + 0.03, -0.13), _take_key, root)


func _take_key(player: Player) -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.memory["found_2508"] = true
	var key := HotelKeyRack.make("2508")
	for rack: Node in get_tree().get_nodes_in_group(HotelKeyRack.GROUP):
		(rack as HotelKeyRack).note_taken(key)
	sound("hotel_key", _slides[1].position, -8.0)
	Hands.of(player).take(key)
	_show_key()
	if hotel != null:
		hotel.tell(&"key_found", {"room": "2508"})


func _show_key() -> void:
	if _key == null:
		return
	var hotel := Hotel.of(self)
	var here := hotel == null or not bool(hotel.memory.get("found_2508", false))
	_key.visible = here
	HotelPaper.allow(_key_handle, here and open[1])


func _fill_night(root: Node3D) -> void:
	var low := -0.058
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.03), Vector2(0.046, 0.03), Vector2(0.046, 0.01), Vector2(0, 0.01)], Vector3(-0.18, low, -0.18), "#28503c r0.3 m0.4", root)
	for i: int in 11:
		ball(0.009, Vector3(-0.18 + cos(i * 2.4) * 0.0095 * sqrt(i), low + 0.018, -0.18 + sin(i * 2.4) * 0.0095 * sqrt(i)), "#e8f0e4 r0.4", root)
	_inside[2].append(handle("Take a mint", Vector3(0.12, 0.06, 0.12), Vector3(-0.18, low + 0.03, -0.18), _give_mint, root))
	_paper(2, "Read the night desk notes", "hotel_hall/mail_house", Vector2(0.15, 0.2), Vector3(0.03, low, -0.19), "#ece6d4 r0.8", "NIGHT DESK")
	for i: int in 3:
		cylinder(0.011, 0.13, Vector3(0.2 + i * 0.03, low + 0.008, -0.2), "#efe6cc r0.5", root).rotation.x = PI / 2.0


func _give_mint(player: Player) -> void:
	var mint := Held.new(&"mint", "Mint", Vector3.ONE * 0.02)
	ball(0.009, Vector3(0, 0.009, 0), "#e8f0e4 r0.4", mint)
	mint.pose = Transform3D(Basis.IDENTITY, Vector3(0.12, -0.15, -0.35))
	mint.verb = "Eat"
	mint.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.2), -14.0, 1.4)
		Captions.say(by, "Peppermint, and something older.")
		Hands.of(by).discard()
	Hands.of(player).take(mint)
