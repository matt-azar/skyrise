class_name DinerCounterGuests
extends Prop
## Whoever sits at the counter and in the booths. Nobody has seen them. Now and then,
## and only behind the player's back, one of them wants something.

const WANTS: Array[Array] = [
	["coffee"], ["coffee", "cherry_pie"], ["coffee", "doughnut"], ["cola", "hamburger"], ["cheeseburger", "chocolate_shake"], ["root_beer_float"],
	["banana_split"], ["coffee", "eggs_on_toast"], ["strawberry_shake", "fries"], ["sundae"], ["lemon_pie", "coffee"], ["cherry_cola", "hot_dog"], ["apple_pie"],
	["vanilla_shake", "grilled_cheese"], ["coffee", "pancakes"],
]
const FIRST := 40.0
const WAIT := Vector2(85.0, 170.0)
const MOST := 2
const NEAR := 11.0

var _left := FIRST


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 2.0
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)


func _tick() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > NEAR:
		return
	_left -= 2.0
	if _left <= 0.0 and ask():
		_left = randf_range(WAIT.x, WAIT.y)


## Takes an order for a place nobody is looking at. False if there is none.
func ask() -> bool:
	var diner := Diner.of(self)
	if diner == null or not diner.is_restored:
		return false
	var open: Array[DinerCounterPlace] = []
	var waiting := 0
	for place: DinerCounterPlace in get_tree().get_nodes_in_group(DinerCounterPlace.GROUP):
		if not place.order().is_empty():
			waiting += 1
		elif place.is_free() and not diner.is_watched(place.to_global(DinerCounterPlace.MIDDLE)):
			open.append(place)
	if waiting >= MOST or open.is_empty():
		return false
	var chosen: DinerCounterPlace = open.pick_random()
	var items: Array[String] = []
	items.assign(WANTS.pick_random())
	if diner.order(chosen.place, items).is_empty():
		return false
	chosen.sound("diner_counter_set", DinerCounterPlace.CUP, -14.0, 1.25)
	return true
