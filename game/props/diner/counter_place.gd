class_name DinerCounterPlace
extends Prop
## A place at the counter or in a booth. Somebody orders from it now and then: the cup is
## turned up, the menu lies shut and there is a check with writing on it. Set the dishes
## down here, from the hands or from a tray. They are eaten while nobody looks, and a tip
## is left under the saucer.

const GROUP := &"diner_counter_places"
const MOST := 5
const MIDDLE := Vector3(0, 0.1, 0)
const CUP := Vector3(0.17, 0, 0.045)
const PLATES: Array[Vector3] = [Vector3(-0.02, 0.002, 0), Vector3(-0.05, 0, -0.18), Vector3(-0.23, 0, -0.1), Vector3(0.12, 0, -0.17)]
const GLASSES: Array[Vector3] = [Vector3(0.1, 0, -0.1), Vector3(0.26, 0, -0.06), Vector3(0.02, 0, -0.13), Vector3(0.25, 0, 0.06)]
const BITE_SECONDS := 5.0

## Whose place it is, in the words of `Diner.order`: "stool:3" or "booth:1".
@export var place := ""

## The `data` of each dish that stands here.
var dishes: Array = []
var tip := 0
var is_cup_up := false
## Somebody is eating, whenever nobody looks.
var is_eating := false

var _main: Interactable
var _cup: Interactable
var _look: Node3D
var _diner: Diner


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_look = pivot(Vector3.ZERO)
	_main = handle("", Vector3(0.3, 0.12, 0.27), Vector3(-0.05, 0.05, 0), _use)
	_cup = handle("", Vector3(0.12, 0.09, 0.12), CUP + Vector3(0, 0.055, 0), _use_cup)
	DinerHopNear.watch(self, 3.0, _describe)
	FloorManager.when_complete(_join)
	show_it()
	_describe(null)


func _join() -> void:
	_diner = Diner.of(self)
	if _diner != null:
		_diner.changed.connect(show_it)
		_diner.restored.connect(show_it)
	show_it()


func is_free() -> bool:
	return dishes.is_empty() and tip == 0 and not is_eating and order().is_empty()


func order() -> Dictionary:
	return _diner.order_at(place) if _diner != null else {}


func capture() -> Dictionary:
	return {"dishes": dishes.duplicate(true), "tip": tip, "up": is_cup_up, "eating": is_eating}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	dishes = (kept.get("dishes", []) as Array).duplicate(true)
	tip = int(kept.get("tip", 0))
	is_cup_up = bool(kept.get("up", false))
	is_eating = bool(kept.get("eating", false))
	show_it()
	if is_eating:
		_eat_later()


static func title_of(dish: Dictionary) -> String:
	return String(dish.get("title", Diner.item(dish.get("item", "")).get("title", "plate"))).to_lower()


func _describe(player: Player) -> void:
	var held := Hands.of(player).item if player != null else null
	DinerHopStand.enable(_main, _offer(held))
	var says := ""
	if _coffee_here() < 0 and held != null and held.id == DinerCounterCoffee.POT:
		says = "Pour coffee"
	elif _coffee_here() < 0 and held == null and order().is_empty():
		says = "Turn the cup down" if is_cup_up else "Turn the cup up"
	DinerHopStand.enable(_cup, says)


## What using it would do now, or "" for nothing.
func _offer(held: Held) -> String:
	if held is DinerTray:
		return "Serve it" if not (held as DinerTray).dishes().is_empty() and dishes.size() < MOST and not is_eating else ""
	if held is DinerDish:
		return "Set it down here" if dishes.size() < MOST and not is_eating else ""
	if held != null or is_eating:
		return ""
	if tip > 0:
		return "Take the tip"
	if dishes.is_empty():
		return ""
	return ("Clear the " if dishes[-1].get("eaten", false) else "Pick up the ") + title_of(dishes[-1])


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item is DinerTray:
		var tray := hands.item as DinerTray
		while not tray.dishes().is_empty() and dishes.size() < MOST:
			dishes.append(tray.take_last())
		hands.describe()
	elif hands.item is DinerDish:
		dishes.append(hands.item.data)
		hands.discard()
	elif tip > 0:
		DinerHop.earn(self, tip)
		sound("diner_counter_coins", CUP, -8.0)
		Captions.say(self, Diner.money(tip) + ", under the saucer.", 3.0)
		tip = 0
	elif not dishes.is_empty() and not is_eating:
		hands.take(DinerDish.new(dishes.pop_back()))
	sound("diner_counter_set", MIDDLE, -10.0, randf_range(0.94, 1.06))
	_try_to_serve()
	show_it()
	_describe(player)


func _use_cup(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == DinerCounterCoffee.POT:
		if not DinerCounterCoffee.pour_from(held, self, CUP):
			return
		dishes.append({"item": "coffee", "quality": float(held.data.get("fresh", 1.0))})
		is_cup_up = true
		_try_to_serve()
	else:
		is_cup_up = not is_cup_up
		sound("diner_counter_set", CUP, -12.0, 1.25)
	show_it()
	_describe(player)


func _coffee_here() -> int:
	for i: int in dishes.size():
		if dishes[i].get("item", "") == "coffee":
			return i
	return -1


func _try_to_serve() -> void:
	var waiting := order()
	if waiting.is_empty():
		return
	var fresh := dishes.filter(func(dish: Dictionary) -> bool: return not dish.get("eaten", false))
	var result := _diner.serve(place, fresh, false)
	if result.get("right", false):
		tip = int(result.tip)
		is_eating = true
		sound("diner_counter_ding", MIDDLE, -12.0)
		_eat_later()
	elif not fresh.is_empty() and not result.is_empty():
		var missing: Array = result.missing
		Captions.say(self, "Still to come: %s." % ", ".join(missing.map(func(id: String) -> String: return String(Diner.item(id).title).to_lower())), 3.0)


func _eat_later() -> void:
	await get_tree().create_timer(BITE_SECONDS, false).timeout
	if is_inside_tree() and is_eating:
		Diner.when_unseen(self, MIDDLE, _eat)


func _eat() -> void:
	if not is_eating:
		return
	var is_done := true
	for dish: Dictionary in dishes:
		dish["bites"] = mini(int(dish.get("bites", 0)) + 1 + randi() % 2, DinerDish.BITES)
		dish["eaten"] = int(dish.bites) >= DinerDish.BITES
		is_done = is_done and bool(dish.eaten)
	sound("diner_counter_fork", MIDDLE, -16.0, randf_range(0.9, 1.1))
	is_eating = not is_done
	if is_done and _diner != null:
		for dish: Dictionary in dishes:
			_diner.tell(&"eaten", {"item": dish.get("item", "")})
	show_it()
	if is_eating:
		_eat_later()


func show_it() -> void:
	for child: Node in _look.get_children():
		_look.remove_child(child)
		child.queue_free()
	var waiting := order()
	var plates := 0
	var glasses := 0
	for dish: Dictionary in dishes:
		var spot := pivot(Vector3.ZERO, _look)
		if dish.get("item", "") == "coffee" and _coffee_here() == dishes.find(dish):
			spot.position = CUP
			spot.rotation.y = -0.7
		elif DinerFood.is_drink(String(dish.get("item", ""))):
			spot.position = GLASSES[mini(glasses, GLASSES.size() - 1)]
			glasses += 1
		else:
			spot.position = PLATES[mini(plates, PLATES.size() - 1)]
			plates += 1
		DinerFood.draw(spot, dish)
	if _coffee_here() < 0:
		part(DinerCounterMesh.once("saucer", DinerCounterGlass.add_saucer), CUP, _look)
		var cup := part(DinerCounterMesh.once("lone cup", DinerCounterGlass.add_cup), CUP, _look)
		cup.rotation = Vector3(0, -0.7, 0) if is_cup_up or not waiting.is_empty() else Vector3(PI, 0.6, 0)
		if not (is_cup_up or not waiting.is_empty()):
			cup.position.y = 0.0965
	if tip > 0 and not is_eating:
		part(DinerCounterMesh.once("tip coins", _build_coins), CUP + Vector3(-0.085, 0, 0.07), _look)
	if not waiting.is_empty():
		_show_order(waiting)
	Blocks.light_from_probes(_look)


func _show_order(waiting: Dictionary) -> void:
	part(DinerCounterMesh.once("check", _build_check), Vector3(-0.255, 0.001, 0.02), _look)
	var lines: Array[String] = []
	for id: String in waiting.items:
		lines.append(String(Diner.item(id).get("title", id)).to_lower())
	var writing := words("\n".join(lines), 0.0125, Vector3(-0.283, 0.0035, -0.022), Color("25356b"), "hand", _look)
	writing.rotation.x = -PI / 2.0
	writing.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	writing.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	writing.line_spacing = -13.0
	writing.visibility_range_end = 5.0
	if dishes.is_empty(): # The menu lies shut: they have made up their mind.
		var menu := part(DinerCounterCaddy._leaf_mesh(), Vector3(0, 0.004, 0), _look)
		menu.material_override = DinerCounterCaddy._sheet(2)
		menu.rotation = Vector3(-PI / 2.0, 0.09, 0)
		menu.scale = Vector3(0.7, 0.7, 1)


static func _build_coins(mesh: DinerCounterMesh) -> void:
	for coin: Array in [[0.0, 0.0, 0.0105, "#c9ccd0 r0.3 m0.9"], [0.019, 0.006, 0.009, "#c9ccd0 r0.3 m0.9"], [0.009, 0.019, 0.0095, "#a8693f r0.35 m0.8"]]:
		mesh.cylinder(coin[2], 0.0018, Vector3(coin[0], 0.001, coin[1]), coin[3], Vector3.ZERO, 16)
	mesh.cylinder(0.009, 0.0018, Vector3(0.004, 0.0028, 0.004), "#c9ccd0 r0.3 m0.9", Vector3.ZERO, 16)


static func _build_check(mesh: DinerCounterMesh) -> void:
	mesh.box(Vector3(0.078, 0.0012, 0.13), Vector3(0, 0.0006, 0), "#dfe9d3 r0.9")
	mesh.label("check", Vector2(0.078, 0.13), Vector3(0, 0.0016, 0), Vector3(-90, 0, 0))
