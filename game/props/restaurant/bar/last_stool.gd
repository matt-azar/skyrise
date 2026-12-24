extends Prop
## The end of the bar, kept for M. Personne. An absinthe set down here is drunk by nobody
## as soon as nobody looks, and paid for. One glass a night.

const WAIT := 5.0

var drink: Dictionary = {} ## What is in his glass, or empty.
var coin := false

var _glass: RestBarGlass
var _coin: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.051, 0.002), Vector2(0.05, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#c9b083 r1")
	lathe([Vector2(0.041, 0.0041), Vector2(0.044, 0.0044)], Vector3.ZERO, RestDish.RIM)
	var card := pivot(Vector3(-0.13, 0, -0.06))
	card.rotation.y = 0.35
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.1, 0.056, 0.001), Vector3(0, 0.027, side * 0.0135), "#efe6cc r0.9", card).rotation.x = side * -0.5
	var name_on := words("M. Personne", 0.018, Vector3(0, 0.027, 0.0146), Color("1d3a44"), "script", card)
	name_on.rotation.x = -0.5
	_glass = RestBarGlass.new()
	_glass.position.y = 0.004
	add_child(_glass)
	_coin = pivot(Vector3(0.085, 0, 0.03))
	cylinder(0.0115, 0.0022, Vector3(0, 0.0011, 0), "#d0cdc4 r0.3 m0.9", _coin)
	_handle = handle("", Vector3(0.3, 0.2, 0.18), Vector3(-0.02, 0.1, 0), use)
	_show()


func use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"absinthe":
		if not drink.is_empty() and float(drink.get("left", 0.0)) > 0.01:
			Captions.say(self, "He has one. He is strict about it.")
			return
		drink = hands.item.data.duplicate(true)
		hands.discard()
		coin = false
		sound("hotel_clink", Vector3.ZERO, -14.0)
		Captions.say(self, "For M. Personne. He will not mind the wait.")
		_show()
		_wait_for_nobody()
	elif coin:
		coin = false
		sound("bowling_bar_coin", Vector3.ZERO, -14.0)
		Captions.say(self, "One franc, 1899, still warm. It goes in the till.")
		_show()
	elif drink.is_empty():
		Captions.say(self, "Kept for M. Personne. One absinthe a night, always paid.")
	elif float(drink.get("left", 0.0)) > 0.01:
		Captions.say(self, "It is his. Look away for a while.")
	else:
		drink = {}
		sound("hotel_clink", Vector3.ZERO, -16.0, 1.1)
		_show()


func _wait_for_nobody() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null or drink.is_empty() or float(drink.get("left", 0.0)) <= 0.01:
		return
	await get_tree().create_timer(WAIT, false).timeout
	restaurant.when_unseen(self, Vector3.UP * 0.1, func() -> void:
		if drink.is_empty() or float(drink.left) <= 0.01:
			return
		drink["left"] = 0.0
		coin = true
		sound("hotel_clink", Vector3.ZERO, -18.0, 0.9)
		var kept: Dictionary = restaurant.memory.get_or_add("bar", {})
		kept["nights"] = int(kept.get("nights", 0)) + 1
		restaurant.tell(&"bar_tab", {"what": "M. Personne"})
		_show())


func capture() -> Variant:
	return {"drink": drink, "coin": coin}


func restore(state: Variant) -> void:
	drink = ((state as Dictionary).get("drink", {}) as Dictionary).duplicate(true)
	coin = bool((state as Dictionary).get("coin", false))
	_show()
	_wait_for_nobody()


func _show() -> void:
	_glass.visible = not drink.is_empty()
	if _glass.visible:
		_glass.set_state(drink)
	_coin.visible = coin
	_handle.prompt = "Pick up the coin" if coin else "M. Personne's place" if drink.is_empty() else "Clear his glass" if float(drink.get("left", 0.0)) <= 0.01 else "M. Personne's glass"
