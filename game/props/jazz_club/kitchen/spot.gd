class_name LullKitchenSpot
extends Node3D
## A place for one plate, and a cup if `cups`: on the counter, on the pass, or at the table,
## where it can also be eaten.

signal changed

var plate: LullKitchenPlate
var cup: Held
## Eat here, instead of picking the plate up.
var for_eating := false
var cups := false
## Said when nothing is here and nothing is carried.
var empty_words := "Room for a plate"
## Set while somebody else's business is going on here.
var busy := false

var _handle: Interactable
var _cup_handle: Interactable
var _prop: Prop


static func add_to(prop: Prop, at: Vector3, eat := false, with_cup := false) -> LullKitchenSpot:
	var spot := new()
	spot.position = at
	spot.for_eating = eat
	spot.cups = with_cup
	spot._prop = prop
	prop.add_child(spot)
	return spot


func _ready() -> void:
	_handle = _prop.handle("", Vector3(0.28, 0.09, 0.28), Vector3(0, 0.045, 0), _use, self)
	if cups:
		_cup_handle = _prop.handle("", Vector3(0.11, 0.1, 0.11), Vector3(0.2, 0.05, -0.1), _use_cup, self)
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < 3.5:
			refresh())
	add_child(clock)
	refresh()


func state() -> Dictionary:
	return {"plate": plate.data.duplicate(true) if plate != null else {}, "cup": cup.data.duplicate() if cup != null else {}}


func set_state(was: Dictionary) -> void:
	clear()
	if cup != null:
		cup.free()
		cup = null
	if not (was.get("plate", {}) as Dictionary).is_empty():
		lay(LullKitchenPlate.new((was.plate as Dictionary).duplicate(true)))
	if cups and not (was.get("cup", {}) as Dictionary).is_empty():
		var again := PenthouseLarder.cup()
		again.data.merge(was.cup as Dictionary, true)
		PenthouseLarder.show_level(again)
		_stand_cup(again)


func lay(new_plate: LullKitchenPlate) -> void:
	plate = new_plate
	add_child(plate)
	plate.transform = Transform3D.IDENTITY
	Blocks.light_from_probes(plate)
	refresh()


func clear() -> void:
	if plate != null:
		plate.free()
		plate = null


func refresh() -> void:
	var held := Hands.carried(self)
	_handle.enabled = not busy
	if plate == null:
		_handle.prompt = "Put the plate down" if held is LullKitchenPlate else empty_words
	elif held != null and held.data.has("food"):
		_handle.prompt = "Put it on the plate"
	elif held != null and held.id == &"lull_syrup":
		_handle.prompt = "Pour the syrup"
	elif for_eating and not plate.foods().is_empty():
		_handle.prompt = "Eat"
	else:
		_handle.prompt = "Take the plate"
	if _cup_handle != null:
		var carries := held != null and held.data.has("holds")
		_cup_handle.enabled = cup != null or carries
		_cup_handle.prompt = "Put it down" if cup == null else "Drink" if float(cup.data.level) > 0.05 else "Take the cup"


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if held is LullKitchenPlate:
		if plate != null:
			Captions.say(self, "There’s a plate here already.")
			return
		lay(hands.give() as LullKitchenPlate)
		_prop.sound("jazz_kitchen_plate", position, -10.0)
	elif held != null and held.data.has("food"):
		if plate == null:
			Captions.say(self, "It wants a plate under it.")
			return
		var refusal := plate.add(held.data.food as Dictionary)
		if not refusal.is_empty():
			Captions.say(self, refusal)
			return
		hands.discard()
		_prop.sound("jazz_kitchen_fork", position, -10.0)
	elif held != null and held.id == &"lull_syrup" and plate != null:
		_prop.sound("penthouse_kitchen_pour", position, -14.0, 0.7)
		Captions.say(self, plate.dress("syrup", float(held.data.get("warm", 0.0))))
	elif held != null and held.data.has("holds") and cups and cup == null:
		_use_cup(player)
	elif plate == null:
		Captions.say(self, "It wants a plate. They’re by the range, keeping warm." if not for_eating else "Somebody’s place. It could be yours.")
		return
	elif for_eating and not plate.foods().is_empty():
		plate.bite(player)
	else:
		var taken := plate
		plate = null
		remove_child(taken)
		hands.take(taken)
		_prop.sound("jazz_kitchen_plate", position, -14.0, 1.1)
	refresh()
	changed.emit()


func _use_cup(player: Player) -> void:
	var held := Hands.of(player).item
	if cup == null:
		if held != null and held.data.has("holds"):
			_stand_cup(Hands.of(player).give())
			_prop.sound("jazz_kitchen_plate", position, -14.0, 1.3)
	elif float(cup.data.level) > 0.05:
		PenthouseLarder.sip(cup, player)
	else:
		var taken := cup
		cup = null
		remove_child(taken)
		Hands.of(player).take(taken)
	refresh()
	changed.emit()


func _stand_cup(held: Held) -> void:
	cup = held
	add_child(cup)
	cup.transform = Transform3D(Basis(Vector3.UP, -0.6), Vector3(0.2, 0, -0.1))
	Blocks.light_from_probes(cup)
