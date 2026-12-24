extends Prop
## The lobby's news and coffee stand: a paper to read, coffee to pour, postcards
## on a rack that spins, and a register that opens. It faces +Z, with room to
## stand behind the counter.

const TOP := 1.03
const URN := Vector3(-0.78, TOP, -0.02)
const RACK := Vector3(-0.2, TOP, 0.02)
const REGISTER := Vector3(0.86, TOP, -0.06)
const CARDS := 12
const BACK := -1.38 # The shelves behind the counter.

var _rack: Node3D
var _stream: MeshInstance3D
var _pour: AudioStreamPlayer3D
var _drawer: Node3D
var _iou: Document
var _drawer_open := false
var _drawer_home := 0.0
var _pouring := false
var _facing := 0


func _ready() -> void:
	_build_shell()
	await FloorManager.breathe(self)
	_build_urn()
	await FloorManager.breathe(self)
	Lobby.merge(self)
	await FloorManager.breathe(self)
	_build_words()
	await FloorManager.breathe(self)
	_build_rack()
	await FloorManager.breathe(self)
	_build_register()
	await FloorManager.breathe(self)
	var paper := Document.new()
	paper.name = "Newspaper"
	paper.text = "lobby/newspaper"
	paper.position = Vector3(0.32, TOP + 0.048, 0.06)
	paper.scale = Vector3.ONE * 0.8
	add_child(paper)
	_pour = loop("loop_soda", URN + Vector3(0, 0.1, 0.16), -18.0, 9.0)
	_stream = cylinder(0.004, 0.1, URN + Vector3(0, 0.1, 0.165), "#2a160a r0.1")
	_stream.hide()
	handle("Pour a coffee", Vector3(0.36, 0.55, 0.36), URN + Vector3(0, 0.27, 0.05), _pour_coffee)


func _build_shell() -> void:
	box(Vector3(2.5, 0.09, 0.66), Vector3(0, 0.045, 0), "trim")
	box(Vector3(2.6, 0.9, 0.74), Vector3(0, 0.54, 0), "wood")
	box(Vector3(2.68, 0.04, 0.82), Vector3(0, TOP - 0.02, 0), "marble_black")
	for y: float in [0.16, 0.92]:
		box(Vector3(2.62, 0.02, 0.76), Vector3(0, y, 0), Lobby.BRASS)
	for i: int in 9: # Reeded front.
		box(Vector3(0.018, 0.72, 0.012), Vector3(-1.2 + i * 0.3, 0.54, 0.375), Lobby.BRASS_DARK)
	box(Vector3(2.6, 2.3, 0.05), Vector3(0, 1.15, BACK - 0.14), "wood") # The back, with shelves.
	for y: float in [1.18, 1.5, 1.82]:
		box(Vector3(2.5, 0.025, 0.16), Vector3(0, y, BACK - 0.04), "wood")
		box(Vector3(2.5, 0.012, 0.012), Vector3(0, y + 0.06, BACK + 0.035), Lobby.BRASS)
	for x: float in [-1.28, 1.28]:
		cylinder(0.022, 1.3, Vector3(x, TOP + 0.65, 0.34), Lobby.BRASS)
		box(Vector3(0.04, 2.3, 0.3), Vector3(x, 1.15, BACK), "wood")
	# A green canopy, scalloped by its stripes.
	box(Vector3(2.76, 0.05, 2.06), Vector3(0, 2.34, -0.55), "wood")
	box(Vector3(2.76, 0.3, 0.04), Vector3(0, 2.2, 0.46), Lobby.GREEN)
	for x: float in [-1.36, 1.36]:
		box(Vector3(0.04, 0.3, 2.0), Vector3(x, 2.2, -0.55), Lobby.GREEN)
	box(Vector3(2.78, 0.018, 0.05), Vector3(0, 2.055, 0.46), Lobby.BRASS)
	box(Vector3(2.3, 0.02, 0.1), Vector3(0, 2.305, 0.1), "#ffe2b0 g1.6") # Strip light.
	# Magazines, cigar tins and cups on the shelves. Colors repeat, so few surfaces.
	var paints: Array[String] = [Lobby.GREEN, Lobby.COGNAC, "#c9b98a r0.6", "#262a2c r0.4", "#7c2a20 r0.5"]
	for row: int in 2:
		for i: int in 11:
			var cover := box(Vector3(0.17, 0.225, 0.006), Vector3(-1.1 + i * 0.22, [1.31, 1.63][row], BACK - 0.025), paints[(i * 2 + row * 3) % 5])
			cover.rotation.x = -0.16
			var strip := box(Vector3(0.12, 0.03, 0.007), Vector3(-1.1 + i * 0.22, [1.38, 1.70][row], BACK - 0.036), "#e8dfc8 r0.7")
			strip.rotation.x = -0.16
	for i: int in 9:
		cylinder(0.05, 0.07 + 0.03 * (i % 3), Vector3(-1.05 + i * 0.26, 1.8325 + (0.07 + 0.03 * (i % 3)) / 2.0, BACK - 0.04), paints[(i * 3) % 5])
	for layer: int in 7: # A pile of papers.
		var sheet := box(Vector3(0.32, 0.0062, 0.42), Vector3(0.32 + 0.003 * sin(layer * 3.0), TOP + 0.0035 + layer * 0.0064, 0.06), "#d8cfb8 r0.95" if layer % 2 == 0 else "#c9bfa6 r0.95")
		sheet.rotation.y = 0.02 * sin(layer * 5.0)


func _build_urn() -> void:
	lathe([Vector2(0.12, 0), Vector2(0.125, 0.02), Vector2(0.09, 0.05), Vector2(0.085, 0.17), Vector2(0.13, 0.2), Vector2(0.14, 0.24), Vector2(0.14, 0.44), Vector2(0.125, 0.47), Vector2(0.06, 0.5), Vector2(0.02, 0.51), Vector2(0.016, 0.53), Vector2(0.024, 0.55), Vector2(0, 0.565)], URN, "#c9cbcc r0.14 m1")
	for y: float in [0.24, 0.44]:
		lathe([Vector2(0.14, -0.006), Vector2(0.146, 0), Vector2(0.14, 0.006)], URN + Vector3(0, y, 0), Lobby.BRASS)
	tube([URN + Vector3(0, 0.23, 0.12), URN + Vector3(0, 0.23, 0.165), URN + Vector3(0, 0.17, 0.165)], 0.011, Lobby.BRASS)
	rounded(Vector3(0.012, 0.05, 0.02), 0.004, URN + Vector3(0, 0.265, 0.155), Lobby.BLACK)
	box(Vector3(0.14, 0.008, 0.1), URN + Vector3(0, 0.004, 0.17), Lobby.STEEL)
	for i: int in 8: # Cups, upside down.
		lathe([Vector2(0.036, 0), Vector2(0.027, 0.012)], URN + Vector3(0.23, i * 0.012, 0.08), "#f0ebdc r0.7")
	lathe([Vector2(0.036, 0), Vector2(0.026, 0.085), Vector2(0, 0.085)], URN + Vector3(0.23, 0.096, 0.08), "#f0ebdc r0.7")


func _build_words() -> void:
	words("SKYRISE NEWS", 0.17, Vector3(-0.28, 2.2, 0.482), Color("dcb768"), "deco")
	words("COFFEE", 0.1, Vector3(0.98, 2.195, 0.482), Color("e8dfc8"), "deco")
	words("HELP YOURSELF. PAY WHAT YOU REMEMBER.", 0.034, Vector3(0, 2.02, BACK - 0.11), Color("dcb768"), "sign")


## Four sides of postcards on a brass spindle.
func _build_rack() -> void:
	cylinder(0.075, 0.012, RACK + Vector3(0, 0.006, 0), Lobby.BRASS_DARK)
	_rack = pivot(RACK)
	cylinder(0.006, 0.62, Vector3(0, 0.31, 0), Lobby.BRASS, _rack)
	ball(0.014, Vector3(0, 0.625, 0), Lobby.BRASS, _rack)
	for i: int in CARDS:
		var turn := Basis(Vector3.UP, TAU * (i % 4) / 4.0)
		var y := 0.14 + (i / 4) * 0.17
		var look: Array = Lobby.data().postcards[i % Lobby.data().postcards.size()]
		_card_face(look, _rack).transform = Transform3D(turn * Basis(Vector3.RIGHT, -0.12), turn * Vector3(0, y, 0.09))
		var rail := box(Vector3(0.16, 0.012, 0.018), Vector3.ZERO, Lobby.BRASS, _rack)
		rail.transform = Transform3D(turn, turn * Vector3(0, y - 0.056, 0.098))
	Lobby.merge(_rack)
	handle("Spin the postcards", Vector3(0.26, 0.3, 0.26), RACK + Vector3(0, 0.52, 0), func(_player: Player) -> void:
		_facing += 1
		sound("rack_spin", RACK + Vector3(0, 0.3, 0), -8.0, randf_range(0.95, 1.08))
		create_tween().tween_property(_rack, "rotation:y", -TAU * (_facing + _facing / 4.0), 1.3) \
				.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT))
	handle("Take a postcard", Vector3(0.24, 0.34, 0.24), RACK + Vector3(0, 0.19, 0), _take_card)


## The picture side: sky, tower and ground in flat colors, like old linen cards.
func _card_face(look: Array, parent: Node3D) -> Node3D:
	var card := pivot(Vector3.ZERO, parent)
	box(Vector3(0.15, 0.1, 0.0016), Vector3.ZERO, "#efe8d4 r0.8", card)
	box(Vector3(0.14, 0.09, 0.0004), Vector3(0, 0, 0.0009), look[1], card)
	box(Vector3(0.14, 0.022, 0.0004), Vector3(0, -0.034, 0.0011), look[2], card)
	for i: int in 5:
		var tall: float = [0.028, 0.045, 0.074, 0.04, 0.033][(i + int(look[4])) % 5]
		box(Vector3(0.017, tall, 0.0004), Vector3((i - 2) * 0.026, -0.023 + tall / 2.0, 0.0013), look[3], card)
	Lobby.merge(card)
	words(look[0], 0.0115, Vector3(0, -0.034, 0.0018), Color("f4ecd4"), "script", card)
	return card


func _take_card(player: Player) -> void:
	var look: Array = Lobby.data().postcards[_facing % 4]
	var held := Held.new(&"postcard", "Postcard", Vector3(0.15, 0.004, 0.1))
	var face := _card_face(look, held)
	face.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0012, 0))
	held.mass = 0.004
	held.data["stampable"] = true
	held.data["card"] = look[0]
	held.verb = "Read the back"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "page", Vector3(0, 1.3, 0), -10.0)
		Captions.say(by, look[5], 5.0)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.08, -0.1, -0.32))
	sound("page", RACK + Vector3(0, 0.2, 0), -10.0)
	Hands.of(player).take(held)


func _build_register() -> void:
	var model := (load("res://art/models/CashRegister_01/CashRegister_01.gltf") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 0.8
	model.position = REGISTER + Vector3(0.06, 0, 0.06)
	model.rotation.y = PI # Toward whoever works here.
	add_child(model)
	_drawer = model.find_child("CashRegister_011_drawer", true, false) as Node3D
	_drawer_home = _drawer.position.z
	handle("Ring the register", Vector3(0.5, 0.5, 0.36), REGISTER + Vector3(0, 0.25, 0.06), func(_player: Player) -> void:
		_drawer_open = not _drawer_open
		sound("order_bell" if _drawer_open else "door_close", REGISTER + Vector3(0, 0.3, 0.1), -10.0, 1.3)
		create_tween().tween_property(_drawer, "position:z", _drawer_home + (0.2 if _drawer_open else 0.0), 0.25).set_trans(Tween.TRANS_BACK if _drawer_open else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _drawer_open:
			_iou = Document.new()
			_iou.text = "lobby/iou"
			_iou.scale = Vector3.ONE * 0.8
			_iou.position = REGISTER + Vector3(0.04, 0.105, -0.27)
			_iou.rotation.y = PI
			add_child(_iou)
		elif _iou != null:
			_iou.queue_free()
			_iou = null)


func _pour_coffee(player: Player) -> void:
	if _pouring:
		return
	_pouring = true
	var cup := Held.new(&"paper_cup", "Coffee", Vector3(0.075, 0.09, 0.075))
	lathe([Vector2(0, 0.002), Vector2(0.026, 0), Vector2(0.036, 0.086), Vector2(0.038, 0.088), Vector2(0.034, 0.086), Vector2(0.025, 0.004)], Vector3.ZERO, "#f0ebdc r0.7", cup)
	lathe([Vector2(0.0295, 0.03), Vector2(0.0345, 0.055), Vector2(0.0295, 0.03)], Vector3(0, 0, 0), Lobby.GREEN, cup)
	var coffee := part(Shapes.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0, 0.0005)]), Blocks.material("#1c0e06 r0.08"), 16), Vector3(0, 0.01, 0), cup)
	add_child(cup)
	cup.position = URN + Vector3(0, 0.008, 0.165)
	_stream.show()
	_pour.play()
	create_tween().tween_property(coffee, "position:y", 0.074, 1.6)
	await get_tree().create_timer(1.7, false).timeout
	_stream.hide()
	_pour.stop()
	_pouring = false
	cup.verb = "Drink"
	cup.data["sips"] = 3
	cup.mass = 0.25
	cup.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.24, -0.42))
	cup.on_use = func(by: Player) -> void:
		if int(cup.data.sips) <= 0:
			Captions.say(by, "Empty.")
			return
		cup.data.sips = int(cup.data.sips) - 1
		cup.mass = 0.02 + 0.076 * int(cup.data.sips)
		Sounds.play(by, "slurp", Vector3(0, 1.5, 0), -12.0, 0.9)
		cup.create_tween().tween_property(coffee, "position:y", [0.006, 0.03, 0.052][cup.data.sips], 0.3)
		if int(cup.data.sips) == 2:
			Captions.say(by, "Fresh. Someone made this a minute ago.")
		elif int(cup.data.sips) == 0:
			coffee.hide()
			cup.title = "Paper cup"
			cup.verb = ""
			cup.data["water"] = 0.0
			Hands.of(by).describe()
	if player.global_position.distance_to(cup.global_position) < 3.0:
		Hands.of(player).take(cup)
	else: # Walked off while it poured.
		cup.queue_free()
