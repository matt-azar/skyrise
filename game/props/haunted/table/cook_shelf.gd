extends HauntedProp
## The pantry's far shelves: candles, salt boxes, and a loose board behind them
## that only the spirit lantern shows.

const BOARD := Vector3(0.62, 1.12, 0.05)

var is_open := false

var _board: Node3D
var _handle: Interactable
var _take: Interactable


func _ready() -> void:
	remember()
	# White candles, in bundles and one lying ready.
	var bundle := Vector3(-0.75, 0.962, 0.18)
	for i: int in 12:
		var candle := pivot(bundle + Vector3((i % 6) * 0.025, 0.022 * (i / 6), 0))
		candle.rotation.x = PI / 2.0
		candle.position.z += 0.085
		candle.rotation.x = -PI / 2.0
		HauntedSupper.candle(candle, 0.17)
	box(Vector3(0.16, 0.05, 0.012), bundle + Vector3(0.062, 0.012, 0.0), "#5a1f34 r1")
	handle("Take a white candle", Vector3(0.24, 0.14, 0.26), bundle + Vector3(0.06, 0.05, 0), func(player: Player) -> void:
		if Hands.has(self, "white_candle"):
			Hands.of(player).discard()
			return
		sound("hotel_wipe", bundle, -16.0, 1.4)
		Hands.of(player).take(HauntedSupper.held("white_candle")))
	box(Vector3(0.14, 0.04, 0.001), bundle + Vector3(0.06, -0.035, 0.158), "#d8ceb0 r1")
	words("CANDLES", 0.022, bundle + Vector3(0.06, -0.035, 0.16), Color("2a1a14"), "serif_bold")
	# Salt boxes.
	for i: int in 3:
		var at := Vector3(0.3 + 0.16 * i, 0.952, 0.2)
		HotelFood.turned(self, [0.0, 0.0, 0.055, 0.0, 0.055, 0.15, 0.058, 0.15, 0.058, 0.165, 0.0, 0.165], at, "#28405a r0.7", 16)
		words("SALT", 0.028, at + Vector3(0, 0.08, 0.057), Color("e0d8c0"), "serif_bold")
	handle("Shake the salt", Vector3(0.46, 0.13, 0.14), Vector3(0.46, 1.0, 0.22), func(_by: Player) -> void:
		sound("greenhouse_sow", Vector3(0.46, 1.03, 0.2), -12.0)
		Captions.say(self, "All three boxes are full. The back of the shelf is boarded behind them, and one board is loose."))
	# Crocks and a basket.
	for i: int in 3:
		HotelFood.turned(self, [0.0, 0.0, 0.08, 0.0, 0.09, 0.03, 0.09, 0.16, 0.075, 0.19, 0.082, 0.2, 0.0, 0.205], Vector3(-0.85 + 0.26 * i, 0.5, 0.17), ["#a8987a r0.35", "#6a4a34 r0.3", "#a8987a r0.35"][i], 18)
	HotelFood.model(self, "wicker_basket_01", Vector3(0.6, 0.5, 0.17))
	for i: int in 5:
		HotelFood.model(self, "food_apple_01", Vector3(0.52 + 0.07 * (i % 3), 0.535 + 0.03 * (i / 3), 0.12 + 0.08 * (i % 2)))
	handle("Take an apple", Vector3(0.4, 0.2, 0.3), Vector3(0.6, 0.6, 0.17), func(player: Player) -> void:
		var apple := HauntedSupper.morsel("apple", "Apple", ["The apple is crisp.", "It is a little sour.", "Only the stalk is left."], Vector3(0.1, 0.1, 0.1))
		HotelFood.model(apple, "food_apple_01")
		Hands.of(player).take(apple))
	for i: int in 4: # Tall tins at the top.
		rounded(Vector3(0.16, 0.2, 0.14), 0.01, Vector3(-0.85 + 0.21 * i, 1.5, 0.17), ["#22362e r0.35", "#5a1f24 r0.35", "#a08038 r0.35", "#28303e r0.35"][i])
	handle("Rattle a tin", Vector3(0.8, 0.22, 0.2), Vector3(-0.54, 1.5, 0.18), func(_by: Player) -> void:
		sound("aquarium_token", Vector3(-0.5, 1.5, 0.2), -10.0, 0.8)
		Captions.say(self, ["Ginger nuts, gone hard.", "Buttons.", "Dried peas."].pick_random()))
	for i: int in 6: # Jugs and jelly molds that nobody can reach.
		HotelFood.turned(self, [0.0, 0.0, 0.06, 0.0, 0.085, 0.07, 0.07, 0.14, 0.05, 0.17, 0.06, 0.2, 0.0, 0.18], Vector3(-0.95 + 0.38 * i, 1.8, 0.17), ["#8c4a2a r0.35 m0.75", "#a8987a r0.35", "#4a3a34 r0.3"][i % 3], 14)
	for i: int in 3:
		HotelFood.turned(self, [0.0, 0.0, 0.075, 0.0, 0.08, 0.02, 0.08, 0.17, 0.05, 0.2, 0.05, 0.22, 0.0, 0.22], Vector3(-0.42 + 0.19 * i, 0.95, 0.17), "#3a4a34 r0.12 a0.85", 16)
	for i: int in 5:
		HotelFood.turned(self, [0.0, 0.0, 0.055, 0.0, 0.06, 0.09, 0.05, 0.11, 0.0, 0.115], Vector3(0.22 + 0.19 * i, 1.4, 0.18), ["#7a5c3c r0.9", "#5a1f24 r0.5", "#a8987a r0.4"][i % 3], 14)
	_add_board()


## The board swings on a nail. Behind it is what the cook put away.
func _add_board() -> void:
	box(Vector3(0.24, 0.2, 0.012), BOARD + Vector3(0, 0, -0.03), "#0a0808 r1")
	var gift := pivot(BOARD + Vector3(0, -0.09, -0.012))
	var hidden := HotelFood.turned(gift, [0.0, 0.0, 0.005, 0.0, 0.005, 0.07, 0.0, 0.07], Vector3(0.04, 0.0, 0), "#c8a0a8 r0.5", 8)
	box(Vector3(0.09, 0.055, 0.002), Vector3(-0.045, 0.03, 0), "#d8ceb0 r1", gift)
	words("P.  8", 0.028, Vector3(-0.045, 0.03, 0.0015), Color("5a1f34"), "hand", gift)
	var take := handle("Take the birthday candle", Vector3(0.22, 0.16, 0.05), Vector3(0, 0.08, 0.13), func(player: Player) -> void:
		var candle := HotelFood.held("birthday_candle", "Birthday candle", Vector3(0.04, 0.08, 0.04))
		HotelFood.turned(candle, [0.0, 0.0, 0.005, 0.0, 0.005, 0.07, 0.0, 0.07], Vector3.ZERO, "#c8a0a8 r0.5", 8)
		HotelFood.disc(candle, 0.0008, 0.008, Vector3(0, 0.073, 0), "#1c1612 r1")
		candle.verb = "Look"
		candle.on_use = func(_by: Player) -> void: Captions.say(self, "The wick has never been lit. There is a cake in the dining room.")
		Hands.of(player).take(candle), gift)
	var kept := KeptPlace.make(take, [hidden], "birthday_candle")
	kept.elsewhere = func() -> bool: return get_tree().get_nodes_in_group(&"haunted_cake").any(func(cake: Node) -> bool: return cake.call(&"has_candle"))
	take.add_child(kept)
	# Both are in front of the shelves' solid back, and the candle in front of the board.
	_board = pivot(BOARD + Vector3(-0.11, 0.09, 0))
	box(Vector3(0.26, 0.21, 0.012), Vector3(0.11, -0.09, 0), "haunted_boards", _board)
	var marks := pivot(Vector3(0.11, -0.09, 0.008), _board)
	words("here", 0.08, Vector3(0, 0.02, 0), Color(0.62, 1.0, 0.8), "hand", marks)
	var ring := tube([Vector3(0.05, -0.06, 0), Vector3(0.07, -0.055, 0.012), Vector3(0.09, -0.06, 0)], 0.004, "#a0ffd0 r0.4 g1.5", marks)
	ring.name = "Ring"
	_handle = handle("Push the loose board", Vector3(0.24, 0.2, 0.05), Vector3(0, 0, 0.09), func(_by: Player) -> void: _open(not is_open), marks)
	HauntedVeil.over(marks)
	_take = take
	_open(false, 0.0)


func _open(now: bool, seconds := 0.5) -> void:
	is_open = now
	_take.enabled = now
	_take.collision_layer = Interactable.LAYER if now else 0
	if seconds > 0.0:
		sound("bowling_wood", BOARD, -12.0)
		create_tween().tween_property(_board, ^"rotation:z", 1.9 if now else 0.0, seconds).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		_board.rotation.z = 1.9 if now else 0.0


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_open(bool(state), 0.0)
