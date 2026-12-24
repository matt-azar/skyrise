extends TestSuite
## The hotel's galleries and corridors: post, shoes, false doors and lamps.


func test_hotel_common_letter_falls_to_the_box() -> void:
	await start_game()
	await ride_to(24)
	var chute := _prop("Common2Chute")
	game.player.place(chute.to_global(Vector3(0, 0.02, 1.3)), 0.0, 0.0)
	await physics_frames(3)
	await use(_named(chute, "Take an envelope"), "the envelopes")
	check(Hands.has(game.player, "letter"), "no envelope in hand")
	await use(_named(chute, "Post a letter"), "the slot")
	equal(Hands.of(game.player).item, null, "in hand after posting")
	var box := _prop("Common0Box")
	equal(box.call(&"letters"), 1, "letters in the box")
	(box.get(&"_door_handle") as Interactable).use(game.player)
	_named(box, "Take a letter back").use(game.player)
	equal(box.call(&"letters"), 0, "letters left")
	check(Hands.has(game.player, "letter"), "the letter did not come back")


func test_hotel_common_shoes_and_false_door() -> void:
	await start_game()
	await ride_to(24)
	var shoes := _prop("CommonShoes")
	game.player.place(shoes.to_global(Vector3(0.1, 0.02, 1.1)), 0.0, 0.0)
	await physics_frames(3)
	await use(_named(shoes, "Pick up the shoes"), "the shoes")
	check(Hands.has(game.player, "shoes"), "no shoes in hand")
	Hands.carried(game.player).data["shined"] = true
	_named(shoes, "Put the shoes back").use(game.player)
	check(shoes.get(&"thanked"), "nobody noticed the polish")
	var door := _prop("Common2False2409")
	game.player.place(door.to_global(Vector3(0.1, 0.02, 1.2)), -PI / 2.0, 0.0)
	await physics_frames(3)
	await use(_named(door, "Knock"), "the false door")
	equal(door.get(&"knocks"), 1, "knocks")
	await wait_until(func() -> bool: return door.get(&"knocks") == 0, 4.0, "the pause after knocking")


func test_hotel_common_things_run_and_remember() -> void:
	await start_game()
	await ride_to(24)
	var vacuum := _prop("CommonVacuum")
	_named(vacuum, "Switch on the vacuum cleaner").use(game.player)
	check(vacuum.call(&"capture"), "the vacuum cleaner is not running")
	var lamp := _prop("Common2Lamp")
	_named(lamp, "Turn off the lamp").use(game.player)
	equal(lamp.call(&"capture"), false, "the lamp's state")
	var table := _prop("Common2Console")
	_named(table, "Open the drawer").use(game.player)
	_named(table, "Take the postcard").use(game.player)
	check(Hands.has(game.player, "letter"), "a postcard should fit the chute")
	var ice := _prop("CommonIce")
	_named(ice, "Take an ice bucket").use(game.player)
	_named(ice, "Get some ice").use(game.player)
	await wait_until(func() -> bool: return Hands.carried(game.player).data.get("ice", false), 3.0, "ice in the bucket")
	var curtains := (load("res://game/props/hotel/curtains.gd") as GDScript).new() as Prop
	game.floors.floor_root.add_child(curtains)
	_named(curtains, "Close the curtains").use(game.player)
	check(curtains.call(&"capture"), "the curtains stayed open")


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _named(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [prop.name, prompt])
	return null
