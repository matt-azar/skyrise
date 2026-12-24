extends Prop
## The cup at the end of the counter. Drink from it as long as you like. It is
## always full when you look again.

const REMARKS: Array[String] = ["It is still hot.", "Black, the way he takes it.", "You were sure you had finished this.", "The spoon is on the other side now."]

var sips := 0

var _cup: DinerCounterGlass
var _handle: Interactable
var _drunk := 0


func _ready() -> void:
	remember()
	_cup = DinerCounterGlass.make(DinerFountainFood.made_of({"item": "coffee"}))
	add_child(_cup)
	_handle = handle("Drink the coffee", Vector3(0.18, 0.12, 0.18), Vector3(0, 0.06, 0), _sip)
	Blocks.light_from_probes(self)


func capture() -> Dictionary:
	return {"drunk": _drunk}


func restore(state: Variant) -> void:
	_drunk = int((state as Dictionary).get("drunk", 0))


func is_full() -> bool:
	return sips == 0


func _sip(_player: Player) -> void:
	if sips >= 4:
		return
	sips += 1
	sound("diner_sip", Vector3(0, 0.1, 0), -8.0)
	_cup.left = 1.0 - sips / 4.0
	_cup.refresh()
	if sips == 1:
		Diner.when_unseen(self, Vector3(0, 0.08, 0), _fill)
	if sips == 4:
		_drunk += 1
		_handle.prompt = "An empty cup"


func _fill() -> void:
	var was_empty := sips == 4
	sips = 0
	_cup.left = 1.0
	_cup.refresh()
	_cup.rotation.y += 0.7
	_handle.prompt = "Drink the coffee"
	if was_empty:
		await get_tree().create_timer(0.1, false).timeout
		_handle.used.connect(func(_player: Player) -> void: Captions.say(self, REMARKS[mini(_drunk, REMARKS.size()) - 1]), CONNECT_ONE_SHOT)
