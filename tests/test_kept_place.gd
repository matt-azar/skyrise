extends TestSuite
## A thing there is only one of is seen in one place at a time.

const LEVELS: Dictionary[String, int] = {"lobby": 2, "restaurant": 3, "mall": 17, "hotel": 23, "julius_caesar": 31, "hospital": 39, "tv_studio": 45, "radio": 52, "haunted_house": 65}
## How many of them each floor has at least.
const LEAST: Dictionary[String, int] = {"restaurant": 4, "mall": 6, "julius_caesar": 3, "radio": 4, "haunted_house": 2}


func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_kept_places":
		made.assign(LEVELS.keys())
	return made


func test_kept_places(part: String) -> void:
	await start_on(LEVELS[part])
	var watch := game.get_tree().get_first_node_in_group(&"rome_camp_watch")
	if watch != null:
		watch.set(&"word", "Cato") # The lantern is given only with a word.
	var places := game.floors.floor_root.find_children("KeptPlace", "", true, false)
	check(places.size() >= int(LEAST.get(part, 1)), "%d kept places" % places.size())
	for node: Node in places:
		await _check_place(node as KeptPlace)


func _check_place(place: KeptPlace) -> void:
	var hands := Hands.of(game.player)
	var name_of := place._taking
	var take := place._handle
	take.enabled = true
	_is_there(place, true, name_of + " at first")
	take.use(game.player)
	check(hands.item != null and hands.item.id == place._id, name_of + ": not in hand")
	_is_there(place, false, name_of + " in hand")
	check(take.prompt.begins_with("Put ") and take.prompt.ends_with(" back"), take.prompt)
	take.use(game.player)
	check(hands.item == null, name_of + ": still in hand once put back")
	_is_there(place, true, name_of + " put back")
	equal(take.prompt, name_of, "the prompt")
	# Put down somewhere it is still the only one.
	take.use(game.player)
	var lying := hands.put_down()
	await get_tree().create_timer(KeptPlace.TICK * 2.0).timeout
	_is_there(place, false, name_of + " put down")
	check(take.get_children().filter(func(child: Node) -> bool: return child is CollisionShape3D and not (child as CollisionShape3D).disabled).is_empty(), name_of + ": an empty place is in the way")
	take.use(game.player)
	check(hands.item == null, name_of + ": a second one was given")
	lying.free()
	await get_tree().create_timer(KeptPlace.TICK * 2.0).timeout
	_is_there(place, true, name_of + " gone for good")
	check(not place.is_processing(), name_of + ": works while nothing is away")


func _is_there(place: KeptPlace, there: bool, when: String) -> void:
	check(not place._looks.is_empty(), when + ": nothing to see")
	for look: Node3D in place._looks:
		equal(look.visible, there, when)


func test_kept_place_cartridge_in_the_console() -> void:
	await start_on(17)
	var hands := Hands.of(game.player)
	var console := get_tree().get_first_node_in_group(&"mall_console")
	var place: KeptPlace
	for node: Node in game.floors.floor_root.find_children("KeptPlace", "", true, false):
		if String((node as KeptPlace)._id).begins_with("cart:"):
			place = node as KeptPlace
			break
	place._handle.use(game.player)
	console.call(&"_use", game.player)
	check(hands.item == null, "the cartridge is still in hand")
	await get_tree().create_timer(KeptPlace.TICK * 2.0).timeout
	_is_there(place, false, "in the console")
	console.call(&"_use", game.player)
	await get_tree().create_timer(KeptPlace.TICK * 2.0).timeout
	_is_there(place, false, "taken out of the console")
	place._handle.use(game.player)
	check(hands.item == null, "it can't be put back")
	_is_there(place, true, "back on the rack")
	# A saved game with one in the console.
	console.call(&"restore", {"cart": place._id.trim_prefix("cart:"), "clean": true})
	place.refresh()
	_is_there(place, false, "in the console of a saved game")
