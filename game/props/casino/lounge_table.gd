extends Prop
## A place at the Chuck Wagon to set a plate down and eat it from the top.

@export var spot := Vector3(0, 0.76, 0.12) ## Where the plate goes.

var pile: Array = []
var laid := false

var _plate: CasinoLoungePlate
var _place: Interactable


func _ready() -> void:
	remember()
	_place = handle("Set your plate here", Vector3(0.44, 0.14, 0.36), spot + Vector3(0, 0.07, 0), _use)
	_show()


func capture() -> Variant:
	return {"pile": pile, "laid": laid}


func restore(state: Variant) -> void:
	pile = (state.get("pile", []) as Array).duplicate()
	laid = bool(state.get("laid", false))
	_show()


func _use(player: Player) -> void:
	var held := CasinoLoungePlate.in_hand(player)
	if held != null and not laid:
		pile = CasinoLoungePlate.plate_of(held).pile.duplicate()
		laid = true
		if not pile.is_empty():
			Casino.book(self, "lounge")["plate"] = {"pile": pile.duplicate()}
		Hands.of(player).discard()
		sound("hotel_china", spot, -8.0)
		if player.seat == null:
			Captions.say(self, "Pull up a chair.")
	elif not laid:
		Captions.say(self, "The table is ready. The line starts at the wagon.")
	elif pile.is_empty() or player.seat == null:
		CasinoLoungePlate.hold(player, pile)
		pile = []
		laid = false
		sound("hotel_china", spot, -10.0, 1.1)
	else:
		CasinoLoungePlate.eat(player, _plate)
		pile = _plate.pile.duplicate()
	_show()


func _show() -> void:
	if _plate != null and not laid:
		_plate.queue_free()
		_plate = null
	elif laid and _plate == null:
		_plate = CasinoLoungePlate.new()
		_plate.position = spot
		add_child(_plate)
	if _plate != null and _plate.pile != pile:
		_plate.set_pile(pile)
	_place.prompt = "Set your plate here" if not laid else "Take the empty plate" if pile.is_empty() else "Eat the " + String(CasinoLoungePlate.DISHES[String(pile[-1])][0])
