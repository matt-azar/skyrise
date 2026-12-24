class_name CoatCheck
extends Prop
## Coats nobody came back for, each with a brass tag naming its owner's seat.
## They slide along the rail. The bell on the counter is answered by the rail.

const TAKEN := "F 9"
const RAIL := Vector3(0, 1.66, -0.3)
const COATS: Array[Dictionary] = [
	{"tag": "B 3", "paint": "#241a17", "long": 1.0, "find": "A pair of gloves, folded into each other."},
	{"tag": "A 11", "paint": "#5b4128", "long": 0.98, "find": "A matchbook from the Halcyon. One match is left."},
	{"tag": "K 2", "paint": "#1b2a24", "long": 1.05, "find": "Two peppermints and a train timetable."},
	{"tag": "D 7", "paint": "#3f0d12", "long": 0.94, "fur": true, "find": "A single earring. The other is in the other pocket."},
	{"tag": "H 5", "paint": "#2b2c33", "long": 1.02, "find": "Nothing. The lining has been sewn shut from inside."},
	{"tag": "C 4", "paint": "#6b5636", "long": 0.96, "find": "A grocery list. Bread, milk, bread, bread."},
	{"tag": "F 9", "paint": "#57141a", "long": 1.06, "find": "The pocket is still warm."},
	{"tag": "J 12", "paint": "#1d2233", "long": 1.0, "find": "A dance card, filled in with the same name."},
	{"tag": "E 1", "paint": "#3a2a1f", "long": 0.95, "fur": true, "find": "A child's mitten, left."},
	{"tag": "L 8", "paint": "#2a3a30", "long": 1.03, "find": "House keys. The tag says: spare."},
	{"tag": "G 6", "paint": "#4a3a2c", "long": 0.99, "find": "A program with every title crossed out but the last."},
	{"tag": "B 10", "paint": "#19171a", "long": 1.07, "find": "A theater ticket for tomorrow night. It is very old."},
	{"tag": "AA 5", "paint": "#5c2a1e", "long": 0.97, "find": "Opera glasses, one lens painted black."},
]
const SPARE := 0.085 # Between coats pushed together.
const GAP := 0.42 # On either side of the one being looked at.

var at := 5 # Which coat faces the player.
var stub_taken := false

var _station: PropStation
var _coats: Array[Node3D] = []
var _swing := PackedFloat32Array()
var _bell: Node3D
var _hats: Array[Interactable] = []
var _moving: Tween


func _ready() -> void:
	remember()
	words("COAT CHECK", 0.2, Vector3(0, 2.468, 0.397), Color(1.0, 0.86, 0.58), "deco")
	for i: int in COATS.size():
		var coat := pivot(RAIL)
		var body := pivot(Vector3.ZERO, coat)
		body.add_child(_model(COATS[i]))
		_swing.append(0.0)
		var tag := pivot(Vector3(0.06, -0.2, 0.125), body)
		cylinder(0.029, 0.002, Vector3.ZERO, "brass", tag).rotation.x = PI / 2.0
		tag.rotation.x = -0.12
		var label := words(COATS[i].tag, 0.025, Vector3(0, -0.001, 0.0016), Color(0.13, 0.06, 0.03), "bold", tag)
		label.visibility_range_end = 3.0
		_coats.append(coat)
		await FloorManager.breathe(self)
	_station = station("Look through the coats", "[A] [D]  Slide the coats      [E]  Check the pocket", Vector3(2.4, 0.95, 0.4), Vector3(0, 1.25, -0.25),
			Vector3(0, 1.52, 0.72), Vector3(0, 1.32, -0.3))
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_bell = pivot(Vector3(0.72, 1.055, 0.52))
	lathe([Vector2(0.048, 0), Vector2(0.05, 0.006), Vector2(0.044, 0.01), Vector2(0.042, 0.016), Vector2(0.034, 0.034), Vector2(0.016, 0.044), Vector2(0, 0.046)], Vector3.ZERO, "brass", _bell)
	cylinder(0.006, 0.016, Vector3(0, 0.053, 0), "brass", _bell)
	ManagerParts.merge(_bell)
	handle("Ring the bell", Vector3(0.16, 0.13, 0.16), _bell.position + Vector3(0, 0.04, 0), func(_by: Player) -> void: ring())
	var card := pivot(Vector3(0.3, 1.058, 0.56))
	box(Vector3(0.24, 0.004, 0.09), Vector3(0, 0.002, 0), "#e6d6ad r0.8", card)
	card.rotation = Vector3(0.0, -0.08, 0)
	var said := words("COATS ARE HELD\nUNTIL CALLED FOR", 0.019, Vector3(0, 0.0046, 0), Color(0.33, 0.05, 0.05), "deco", card)
	said.rotation.x = -PI / 2.0
	for i: int in CoatHat.KINDS.size():
		_hats.append(_hat_place(i))
		await FloorManager.breathe(self)
	lamp(Vector3(0, 2.18, 0.12), Color(1.0, 0.8, 0.52), 0.95, 2.6)
	_arrange()
	Blocks.light_from_probes(self)


func _hat_place(i: int) -> Interactable:
	var spot := Vector3((i - (CoatHat.KINDS.size() - 1) / 2.0) * 0.44, 1.828, -0.27)
	var stand := pivot(spot)
	cylinder(0.045, 0.006, Vector3(0, 0.003, 0), "brass", stand)
	cylinder(0.006, 0.05, Vector3(0, 0.03, 0), "brass", stand)
	ManagerParts.merge(stand)
	var hat := CoatHat.model(i)
	hat.position = Vector3(0, 0.05, 0)
	hat.rotation = Vector3(0.24, [0.3, -0.2, 0.1, -0.35, 0.2][i], 0)
	var place := handle("", Vector3(0.4, 0.27, 0.32), spot + Vector3(0, 0.13, 0), func(player: Player) -> void:
		var carried := Hands.carried(self)
		if carried != null and carried.id == CoatHat.id(i):
			Hands.of(player).discard()
			hat.show()
		elif hat.visible:
			Hands.of(player).take(CoatHat.held(i))
			Captions.say(self, CoatHat.KINDS[i].worn)
			hat.hide()
		sound("step_soft_2", spot, -18.0, 1.5))
	place.set_meta(&"hat", hat)
	place.add_child(hat)
	hat.position -= Vector3(0, 0.13, 0)
	return place


func _process(delta: float) -> void:
	var carried := Hands.carried(self)
	for i: int in _hats.size():
		var hat := _hats[i].get_meta(&"hat") as Node3D
		var mine := carried != null and carried.id == CoatHat.id(i)
		if mine and hat.visible: # Brought back from another floor.
			hat.hide()
		_hats[i].enabled = hat.visible or mine
		_hats[i].prompt = "Hang up your hat" if mine else "Try on the " + String(CoatHat.KINDS[i].name).to_lower()
	for i: int in _coats.size(): # They go on swaying for a while.
		if absf(_swing[i]) > 0.002:
			_swing[i] *= exp(-1.1 * delta)
			(_coats[i].get_child(0) as Node3D).rotation.z = sin(Time.get_ticks_msec() * 0.0046 + i * 0.5) * _swing[i]


## Where each coat hangs: edge on, except the one being looked at.
func _spot(i: int) -> Transform3D:
	var from := i - at
	if from == 0:
		return Transform3D(Basis.IDENTITY, RAIL + Vector3(0, 0, 0.0))
	var side := signi(from)
	var turn := side * (1.32 + 0.05 * sin(i * 2.7))
	return Transform3D(Basis(Vector3.UP, turn), RAIL + Vector3(side * (GAP + (absi(from) - 1) * SPARE), 0, 0))


func _arrange(seconds := 0.0) -> void:
	if _moving != null:
		_moving.kill()
	if seconds > 0.0:
		_moving = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i: int in _coats.size():
		var to := _spot(i)
		if seconds == 0.0:
			_coats[i].transform = to
			continue
		_moving.tween_property(_coats[i], "position", to.origin, seconds)
		_moving.tween_property(_coats[i], "rotation:y", to.basis.get_euler().y, seconds)
		if absi(i - at) < 3:
			_swing[i] = 0.07


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true):
		slide(1)
	elif event.is_action_pressed(&"left", true):
		slide(-1)
	elif event.is_action_pressed(&"interact") and not event.is_echo():
		search(_station.player)


func slide(by: int) -> bool:
	var next := clampi(at + by, 0, COATS.size() - 1)
	if next == at:
		return false
	at = next
	sound("foley_ratchet", RAIL, -24.0, randf_range(2.3, 2.7))
	sound("step_soft_%d" % (at % 8), RAIL, -14.0, 1.2)
	_arrange(0.28)
	return true


## Looks in the pocket of the coat in front.
func search(player: Player) -> void:
	sound("step_soft_3", RAIL + Vector3(0, -0.4, 0.1), -14.0, 1.6)
	_swing[at] = 0.05
	if String(COATS[at].tag) != TAKEN:
		Captions.say(self, COATS[at].find)
	elif stub_taken:
		Captions.say(self, COATS[at].find)
	else:
		stub_taken = true
		fact("coat_f9")
		_station.leave()
		Hands.of(player).take(TicketBooth.ticket(true))
		Captions.say(self, "A ticket stub. Row F, seat 9. The pocket is still warm.")


## After a moment, the rail brings out one coat by itself.
func ring() -> void:
	sound("order_bell", _bell.position, -5.0, 1.05)
	var tap := create_tween()
	tap.tween_property(_bell, "scale:y", 0.93, 0.04)
	tap.tween_property(_bell, "scale:y", 1.0, 0.15)
	if _station.in_use():
		return
	var goal := COATS.find_custom(func(coat: Dictionary) -> bool: return coat.tag == TAKEN)
	var fetch := create_tween()
	fetch.tween_interval(1.1)
	for i: int in absi(goal - at):
		fetch.tween_callback(func() -> void:
			if not _station.in_use():
				slide(signi(goal - at)))
		fetch.tween_interval(0.3)


## A coat on its hanger, hung from the origin and facing +z. Coats of the same
## make share a mesh.
static func _model(coat: Dictionary) -> Node3D:
	var root := Node3D.new()
	var cloth: String = coat.paint
	var shade := "#" + Color(cloth).darkened(0.4).to_html(false)
	var long: float = coat.long
	var fur: bool = coat.get("fur", false)
	var hem := -0.12 - long
	var chest := PackedVector2Array([Vector2(0.0, hem + 0.04), Vector2(0.235, hem), Vector2(0.245, hem + 0.012), Vector2(0.215, -0.62), Vector2(0.2, -0.5), Vector2(0.212, -0.3),
			Vector2(0.205, -0.2), Vector2(0.17, -0.145), Vector2(0.09, -0.112), Vector2(0.06, -0.09), Vector2(0.0, -0.09)])
	Blocks.add_mesh(root, "Body", Shapes.lathe(chest, Blocks.material(cloth), 22, Vector2(1.0, 0.5)), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var sleeve := Shapes.lathe(PackedVector2Array([Vector2(0, -0.64), Vector2(0.056, -0.64), Vector2(0.06, -0.63), Vector2(0.06, -0.55), Vector2(0.054, -0.545), Vector2(0.066, -0.2), Vector2(0.07, -0.06), Vector2(0.045, 0.0), Vector2(0, 0.012)]), Blocks.material(cloth), 12, Vector2(0.85, 1.0))
		var arm := Blocks.add_mesh(root, "Sleeve", sleeve, Vector3(side * 0.185, -0.155, 0))
		arm.rotation = Vector3(-0.06, 0, side * 0.13)
		var cuff := Blocks.add_mesh(root, "Cuff", Shapes.lathe(PackedVector2Array([Vector2(0.061, 0), Vector2(0.066, 0.002), Vector2(0.066, 0.075), Vector2(0.06, 0.078)]), Blocks.material(shade), 12, Vector2(0.85, 1.0)), arm.transform * Vector3(0, -0.64, 0))
		cuff.rotation = arm.rotation
		# Lapels, folded back.
		var lapel := Shapes.prism(PackedVector2Array([Vector2(0.006, -0.36), Vector2(0.03, -0.335), Vector2(0.1, -0.2), Vector2(0.08, -0.178), Vector2(0.09, -0.15), Vector2(0.05, -0.128), Vector2(0.036, -0.145)]), 0.008, Blocks.material(shade))
		var fold := Blocks.add_mesh(root, "Lapel", lapel, Vector3(0, 0, 0.071))
		fold.rotation = Vector3(-0.113, 0.0 if side > 0.0 else PI, 0)
		if side < 0.0:
			fold.rotation.x = 0.113
		var flap := Blocks.add_mesh(root, "Pocket", Blocks.rounded_mesh(Vector3(0.095, 0.032, 0.01), 0.004, shade), Vector3(side * 0.112, -0.66, 0.0965))
		flap.rotation = Vector3(-0.03, side * 0.33, side * 0.12)
	Blocks.add_mesh(root, "Front", Blocks.box_mesh(Vector3(0.006, long - 0.27, 0.006), shade), Vector3(0.018, -0.42 - (long - 0.36) / 2.0 + 0.02, 0.108)).rotation.x = -0.02
	for i: int in 4:
		for side: float in [-1.0, 1.0]:
			var button := Blocks.add_mesh(root, "Button", Shapes.sphere(Vector3(0.019, 0.019, 0.009), Blocks.material("#b08a4c"), 8), Vector3(side * 0.05, -0.4 - i * 0.105, 0.104 + 0.003 * absi(i - 1)))
			button.rotation.y = side * 0.1
	var ring := PackedVector3Array() # The collar. Fur ones are fat and round.
	for i: int in 15:
		var angle := lerpf(-2.5, 2.5, i / 14.0)
		ring.append(Vector3(sin(angle) * (0.088 if fur else 0.068), -0.105 - (0.1 if fur and i in [0, 14] else 0.0), -cos(angle) * (0.075 if fur else 0.045) + 0.01))
	Blocks.add_mesh(root, "Collar", Shapes.tube(ring, 0.042 if fur else 0.017, Blocks.material("#8a7256" if fur else shade), 10), Vector3.ZERO)
	var hook := PackedVector3Array()
	for i: int in 9:
		hook.append(Vector3(sin(lerpf(-1.8, PI, i / 8.0)) * 0.022, 0.0 + cos(lerpf(-1.8, PI, i / 8.0)) * 0.022, 0))
	hook.append(Vector3(0, -0.1, 0))
	Blocks.add_mesh(root, "Hook", Shapes.tube(hook, 0.0028, Blocks.material("#8d8579"), 6), Vector3.ZERO)
	ManagerParts.merge(root, true)
	return root


func capture() -> Dictionary:
	return {"at": at, "stub": stub_taken}


func restore(state: Dictionary) -> void:
	at = clampi(int(state.get("at", at)), 0, COATS.size() - 1)
	stub_taken = state.get("stub", false)
	_arrange()
