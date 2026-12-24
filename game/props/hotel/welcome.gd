class_name HotelWelcome
extends HotelStory
## Room 2401, made up for whoever checked in: a card, fruit, and one more small
## present on every visit, chosen from what they did elsewhere in the building.

const SLOTS: Array[Vector3] = [
	Vector3(-0.5, 0.8, 0.05), Vector3(0.52, 0.8, 0.06), Vector3(-0.33, 0.8, 0.1),
	Vector3(0.36, 0.8, 0.12), Vector3(-0.52, 0.8, -0.13), Vector3(0.55, 0.8, -0.13),
]
## Present, the facts that earn it (empty for anybody), and what it says.
const PRESENTS: Array[Array] = [
	["tokens", "device_used:12/", "Five arcade tokens. The note says: You were close."],
	["cookie", "food_court", "A fortune cookie. It says: You will be back."],
	["roll", "Piano", "A roll for the piano. The label is in pencil: What you played."],
	["button", "hotel.bells", "A doorbell button from Mr. Pell. It is not connected to anything."],
	["watch", "hotel.clocks", "A pocket watch from Mr. Oriel. It is set to the time you came in."],
	["card", "hotel.card_trick", "A playing card from The Great Lomax. It is the one you were thinking of."],
	["photo", "hotel.developed", "A photograph of this table. It was taken before the photograph was on it."],
	["globe", "", "A snow globe. The tower is inside, with every light on."],
	["rose", "", "A rose. It has been cut within the hour."],
	["slippers", "", "Slippers. They are your size."],
	["mint", "", "One chocolate mint on a saucer. With the compliments of the house."],
]

var _card: HotelStoryPaper
var _fruit: Array[Node3D] = []
var _presents: Node3D


func _ready() -> void:
	_card = HotelStoryPaper.of(_words())
	_card.title = "the card"
	_card.lying = false
	_card.position = Vector3(0, 0.9, 0.12)
	_card.rotation.x = -0.18
	add_child(_card)
	for i: int in 5:
		var angle := TAU * i / 5.0
		var home := Vector3(cos(angle) * 0.075, 0.87 + 0.015 * (i % 2), -0.07 + sin(angle) * 0.075)
		var apple := i % 2 == 0
		var piece := thing("res://art/models/food_apple_01/food_apple_01.gltf", home, i * 70.0) if apple else pivot(home)
		if not apple:
			var pear: Array[Vector2] = [Vector2(0, 0), Vector2(0.026, 0.006), Vector2(0.036, 0.03), Vector2(0.024, 0.062), Vector2(0.013, 0.085), Vector2(0, 0.09)]
			lathe(pear, Vector3.ZERO, "#a8a03c r0.5", piece)
			cylinder(0.002, 0.02, Vector3(0, 0.097, 0), "#4a3420", piece)
		piece.set_meta(&"kind", "apple" if apple else "pear")
		_fruit.append(piece)
	handle("Take some fruit", Vector3(0.32, 0.2, 0.3), Vector3(0, 0.93, -0.08), _take_fruit)
	_presents = pivot(Vector3.ZERO)
	begin_story()
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"checked_in":
				kept["name"] = String(about.get("name", ""))
				_card.rewrite(_words()))
		hotel.restored.connect(func() -> void: _card.rewrite(_words()))


func guest_name() -> String:
	return String(kept.get("name", ""))


func _show_kept() -> void:
	_card.rewrite(_words())
	for i: int in _fruit.size():
		_fruit[i].visible = i >= count("eaten")
	for old: Node in _presents.get_children():
		old.queue_free()
	var given: Array = kept.get("presents", [])
	for i: int in mini(given.size(), SLOTS.size()):
		_set_out(String(given[i]), SLOTS[i])


func _entered(visit: bool) -> void:
	if not visit:
		return
	kept["eaten"] = 0
	tally("visits")
	var given: Array = kept.get_or_add("presents", [])
	var next := _next_present(given)
	if count("visits") > 1 and not next.is_empty() and given.size() < SLOTS.size():
		given.append(next)
	_show_kept()


func _next_present(given: Array) -> String:
	for present: Array in PRESENTS:
		if not given.has(present[0]) and (String(present[1]).is_empty() or _did(present[1])):
			return present[0]
	return ""


func _did(what: String) -> bool:
	for id: String in Facts.capture():
		if id.contains(what):
			return true
	return false


func _words() -> Dictionary:
	var lines: Array = [{"title": "The Evenholm", "center": true, "points": 62}, {"line": true}]
	if guest_name().is_empty():
		lines.append_array([{"text": "This room is ready.", "center": true, "points": 44},
				{"small": "The guest is expected. Please check in at the front desk, Level 22.", "center": true}])
	else:
		lines.append_array([{"hand": "Welcome back, %s." % guest_name(), "center": true, "points": 62, "color": "e9d9a8"},
				{"small": "Everything is as you left it.", "center": true}])
	return {"name": "card", "style": "deco", "size": [0.2, 0.13], "pages": [lines]}


func _take_fruit(by: Player) -> void:
	var left := count("eaten")
	if left >= _fruit.size():
		Captions.say(self, "All gone. There will be more tomorrow.")
		return
	var kind := String(_fruit[left].get_meta(&"kind"))
	tally("eaten")
	_fruit[left].hide()
	sound("click", Vector3(0, 0.9, 0), -20.0, 0.6)
	var held := Held.new(&"fruit", kind.capitalize(), Vector3(0.08, 0.09, 0.08))
	held.add_child(_fruit[left].duplicate())
	var piece := held.get_child(0) as Node3D
	piece.show()
	piece.position = Vector3.ZERO
	held.verb = "Eat"
	held.on_use = func(eater: Player) -> void:
		Sounds.play(eater, "hotel_crunch", Vector3(0, 1.5, 0), -8.0)
		Hands.of(eater).discard()
	Hands.of(by).take(held)


func _set_out(id: String, at: Vector3) -> void:
	var words_of_it := ""
	for present: Array in PRESENTS:
		if present[0] == id:
			words_of_it = present[2]
	var home := pivot(at, _presents)
	var tall := 0.1
	match id:
		"tokens":
			for i: int in 5:
				cylinder(0.014, 0.004, Vector3(0.002 * (i % 2), 0.002 + i * 0.0042, 0), "hotel_gold", home)
		"cookie":
			cylinder(0.05, 0.006, Vector3(0, 0.003, 0), "hotel_china", home)
			for side: float in [-1.0, 1.0]:
				part(Shapes.sphere(Vector3(0.042, 0.032, 0.036), Blocks.material("#d09a50 r0.6")), Vector3(side * 0.014, 0.022, 0), home).rotation.z = side * 0.5
		"roll":
			var paper := cylinder(0.022, 0.2, Vector3(0, 0.022, 0), "#efe4c8 r0.8", home)
			paper.rotation.z = PI / 2.0
			cylinder(0.0225, 0.02, Vector3(0, 0.022, 0), "hotel_velvet_red", home).rotation.z = PI / 2.0
		"button":
			cylinder(0.035, 0.014, Vector3(0, 0.007, 0), "hotel_brass", home)
			cylinder(0.012, 0.012, Vector3(0, 0.018, 0), "hotel_china", home)
		"watch":
			var watch := pivot(Vector3(0, 0.024, 0), home)
			watch.rotation.x = 0.5
			cylinder(0.026, 0.008, Vector3.ZERO, "hotel_gold", watch)
			cylinder(0.022, 0.009, Vector3.ZERO, "hotel_china", watch)
			box(Vector3(0.0015, 0.001, 0.014), Vector3(0, 0.0055, -0.006), "#201a18", watch)
			box(Vector3(0.01, 0.001, 0.0015), Vector3(0.004, 0.0055, 0), "#201a18", watch)
		"card":
			var face := sheet(Vector2(0.063, 0.088), picture("cards.png", Vector2i(13, 4), Vector2i(11, 1)), Vector3(0, 0.048, 0), home)
			face.rotation.x = -0.2
			box(Vector3(0.07, 0.008, 0.03), Vector3(0, 0.004, 0.01), "hotel_walnut", home)
		"photo":
			box(Vector3(0.12, 0.09, 0.006), Vector3(0, 0.05, 0), "hotel_gold", home).rotation.x = -0.2
			box(Vector3(0.1, 0.072, 0.007), Vector3(0, 0.05, 0.001), "#8a7a62 r0.4", home).rotation.x = -0.2
			for i: int in 3: # The basket, the card and the table, very small.
				box(Vector3([0.03, 0.02, 0.08][i], [0.02, 0.014, 0.008][i], 0.007), Vector3([-0.01, 0.02, 0.0][i], [0.05, 0.046, 0.034][i], [0.0, 0.0015, 0.004][i]), ["#4a3826", "#d8ccb0", "#33261c"][i], home).rotation.x = -0.2
		"globe":
			lathe([Vector2(0.045, 0), Vector2(0.045, 0.01), Vector2(0.036, 0.024), Vector2(0, 0.024)] as Array[Vector2], Vector3.ZERO, "hotel_walnut", home)
			for i: int in 3:
				box(Vector3(0.026 - i * 0.008, 0.022, 0.026 - i * 0.008), Vector3(0, 0.035 + i * 0.02, 0), "#8a6a48 g0.3", home)
			ball(0.044, Vector3(0, 0.062, 0), "#cfe4f0 r0.02 a0.22", home)
		"rose":
			lathe([Vector2(0.018, 0), Vector2(0.022, 0.03), Vector2(0.01, 0.07), Vector2(0.014, 0.09)] as Array[Vector2], Vector3.ZERO, "glass", home)
			tube([Vector3(0, 0.01, 0), Vector3(0.004, 0.1, 0), Vector3(0.012, 0.17, 0)] as Array[Vector3], 0.0022, "#2f5a30 r0.7", home)
			part(Shapes.sphere(Vector3(0.04, 0.044, 0.04), Blocks.material("#a01c2c r0.8")), Vector3(0.014, 0.185, 0), home)
			for i: int in 3:
				part(Shapes.sphere(Vector3(0.036, 0.03, 0.014), Blocks.material("#8a1424 r0.8")), Vector3(0.014 + cos(i * 2.1) * 0.012, 0.18, sin(i * 2.1) * 0.012), home).rotation.y = -i * 2.1 + PI / 2.0
			tall = 0.2
		"slippers":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.075, 0.018, 0.2), 0.008, Vector3(side * 0.045, 0.01, 0), "hotel_velvet_red", home)
				part(Shapes.sphere(Vector3(0.078, 0.07, 0.11), Blocks.material("hotel_velvet_red")), Vector3(side * 0.045, 0.02, 0.045), home)
		"mint":
			cylinder(0.05, 0.006, Vector3(0, 0.003, 0), "hotel_china", home)
			rounded(Vector3(0.03, 0.01, 0.03), 0.003, Vector3(0, 0.011, 0), "hotel_gold", home)
	handle("Look at the " + {"roll": "piano roll", "card": "playing card", "photo": "photograph", "globe": "snow globe"}.get(id, id), Vector3(0.15, tall + 0.03, 0.13),
			Vector3(0, tall / 2.0 + 0.01, 0), func(_player: Player) -> void:
		sound("click", at, -22.0, 1.3)
		Captions.say(self, words_of_it), home)
