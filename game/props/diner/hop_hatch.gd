class_name DinerHopHatch
extends Prop
## The end of the snack bar's counter where things are handed out to the lot. Set
## popcorn, candy, a bottle or a hot dog on it, look away, and somebody has taken it
## and left the money.

const PAID: Dictionary[String, int] = {"popcorn": 15, "candy": 10, "soda": 10, "diner_dish": 25}

var money := 0

var _place: Interactable
var _set_down: Held
var _coins: Node3D


func _ready() -> void:
	remember()
	_coins = pivot(Vector3(-0.1, 0.001, -0.05))
	_place = handle("", Vector3(0.44, 0.24, 0.34), Vector3(0, 0.12, 0), _use)
	DinerHopNear.watch(self, 3.0, _describe)


## What someone out there would pay for it, or 0.
static func _worth(held: Held) -> int:
	if held == null or held is DinerDish and held.data.get("eaten", false):
		return 0
	return int(PAID.get(String(held.id).get_slice(":", 0), 0))


func _describe(player: Player) -> void:
	var held := Hands.of(player).item
	var word := ""
	if money > 0:
		word = "Take the " + Diner.money(money)
	elif _set_down != null:
		word = "Take it back" if held == null else ""
	elif _worth(held) > 0:
		word = "Serve the " + held.title.to_lower()
	DinerHopStand.enable(_place, word)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if money > 0:
		sound("diner_hop_coins", Vector3.ZERO, -6.0)
		DinerHop.earn(self, money)
		money = 0
	elif _set_down != null:
		var back := _set_down
		_set_down = null
		remove_child(back)
		hands.take(back)
	elif _worth(hands.item) > 0:
		_set_down = hands.give()
		add_child(_set_down)
		_set_down.transform = Transform3D.IDENTITY
		sound("diner_hop_plate", Vector3.ZERO, -12.0, 0.8)
		var here := _set_down
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if is_inside_tree() and _set_down == here:
				Diner.when_unseen(self, Vector3.UP * 0.1, _taken.bind(here)))
	_describe(player)
	_show()


func _taken(what: Held) -> void:
	if not is_instance_valid(what) or _set_down != what:
		return
	money = _worth(what)
	_set_down = null
	what.queue_free()
	DinerHop.add(self, "snacks")
	_show()


func _show() -> void:
	for old: Node in _coins.get_children():
		old.queue_free()
	if money > 0:
		_coins.add_child(DinerHopWindow.coins(money))


func capture() -> Variant:
	return money if _set_down == null else _worth(_set_down)


func restore(state: Variant) -> void:
	money = int(state)
	_show()
