class_name RestFoyerAttendant
extends Prop
## The table by the washroom door: linen towels, a hamper, and a dish for tips. However
## many coins are taken from the dish, it is never empty.

const DISH := Vector3(0.24, 0.808, 0.08)
const PILE := Vector3(-0.2, 0.802, -0.02)
const COINS := 5

var taken := 0

var _coins: Array[Node3D] = []
var _dish: Interactable


func _ready() -> void:
	remember()
	for i: int in 8: # Folded linen.
		rounded(Vector3(0.25, 0.022, 0.17), 0.009, PILE + Vector3(0.003 * sin(i * 2.0), 0.011 + i * 0.0215, 0.002 * cos(i * 3.0)), "rest_linen")
	box(Vector3(0.004, 0.17, 0.172), PILE + Vector3(0.05, 0.086, 0), "#14565c r0.8")
	for i: int in 3: # Used ones, over the edge of the hamper.
		var used := part(HotelParts.cloth(0.14, 0.12, 3, 0.01, "#e9e0cd r0.95")[0] as Mesh, Vector3(0.05 + i * 0.03, 0.36 - i * 0.012, 0.06 - i * 0.07))
		used.rotation = Vector3(-0.5 + i * 0.4, 0.4 * i, 0.1)
	for i: int in COINS:
		var coin := pivot(DISH + Vector3(cos(i * 2.4) * 0.034 * (i % 3) / 1.6, 0.004 + i * 0.0032, sin(i * 2.4) * 0.034 * (i % 3) / 1.6))
		coin.rotation = Vector3(0.08 * sin(i * 3.0), i, 0.07)
		_draw_coin(coin)
		_coins.append(coin)
	handle("Take a towel", Vector3(0.3, 0.24, 0.24), PILE + Vector3(0, 0.1, 0), func(player: Player) -> void:
		sound("penthouse_bedroom_cloth", PILE, -10.0)
		Hands.of(player).take(_towel()))
	handle("Drop your towel in the hamper", Vector3(0.36, 0.36, 0.2), Vector3(0.12, 0.25, 0.25), func(player: Player) -> void:
		if Hands.has(self, "linen_towel"):
			Hands.of(player).discard()
			sound("penthouse_bedroom_cloth", Vector3(0.12, 0.3, 0), -12.0, 0.85)
			Captions.say(self, "It will be back in the pile by eight.")
		else:
			Captions.say(self, "Three towels, used by nobody. They are damp."))
	_dish = handle("Take a tip from the dish", Vector3(0.2, 0.1, 0.2), DISH + Vector3(0, 0.03, 0), _use_dish)
	HotelPaper.every(self, 0.4, func() -> void:
		if HotelPaper.is_near(self, 3.0):
			_dish.prompt = "Leave the coin" if Hands.has(self, "tip_coin") else "Take a tip from the dish")
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = int(state)


func left() -> int:
	return _coins.filter(func(coin: Node3D) -> bool: return coin.visible).size()


func _use_dish(player: Player) -> void:
	sound("hotel_coin", DISH, -10.0, randf_range(0.95, 1.1))
	if Hands.has(self, "tip_coin"):
		Hands.of(player).discard()
		_fill()
		taken = maxi(taken - 1, 0)
		Captions.say(self, "It lands without a sound, and then it makes one.")
		return
	taken += 1
	for i: int in range(COINS - 1, -1, -1):
		if _coins[i].visible and i > 0: # The last one is always there.
			_coins[i].hide()
			break
	Hands.of(player).take(_coin())
	Captions.say(self, ["Nobody will miss it.", "The dish is no emptier.", "You have taken %d. There are as many as before." % taken][mini(taken - 1, 2)])
	var restaurant := Personne.of(self)
	if restaurant == null:
		_fill()
	else:
		restaurant.when_unseen(self, DISH, _fill)


func _fill() -> void:
	for coin: Node3D in _coins:
		coin.show()


func _draw_coin(parent: Node3D) -> void:
	cylinder(0.0125, 0.002, Vector3(0, 0.001, 0), "#c79a4a r0.3 m0.9", parent)
	cylinder(0.0095, 0.0024, Vector3(0, 0.0012, 0), "#a87e38 r0.4 m0.9", parent)


func _coin() -> Held:
	var made := Held.new(&"tip_coin", "Coin", Vector3(0.03, 0.006, 0.03))
	_draw_coin(made)
	made.verb = "Flip it"
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.13, -0.13, -0.3))
	made.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "hotel_coin", Vector3(0, 0, -0.3), -12.0, 1.3)
		var toss := made.create_tween().set_parallel()
		for face: Node in made.get_children():
			toss.tween_property(face, "rotation:x", (face as Node3D).rotation.x + TAU * 3.0, 0.7)
		Captions.say(player, ["Heads. Nobody you know.", "Tails. A swan, looking the other way.", "It lands on its edge, politely."][randi() % 3])
	return made


func _towel() -> Held:
	var made := Held.new(&"linen_towel", "Linen towel", Vector3(0.2, 0.03, 0.14))
	rounded(Vector3(0.2, 0.02, 0.14), 0.008, Vector3(0, 0.01, 0), "rest_linen", made)
	box(Vector3(0.004, 0.021, 0.141), Vector3(0.05, 0.01, 0), "#14565c r0.8", made)
	made.verb = "Dry your hands"
	made.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0)), Vector3(0.18, -0.24, -0.45))
	made.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "penthouse_bedroom_cloth", Vector3(0, 0, -0.4), -10.0, 1.1)
		var rub := made.create_tween().set_trans(Tween.TRANS_SINE)
		for i: int in 4:
			rub.tween_property(made.get_child(0), "rotation:y", 0.35 if i % 2 == 0 else -0.35, 0.12)
		rub.tween_property(made.get_child(0), "rotation:y", 0.0, 0.12)
		Captions.say(player, "Dry, and faintly of lavender.")
	return made
