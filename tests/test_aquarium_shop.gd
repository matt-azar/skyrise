extends TestSuite
## The aquarium's public rooms: the spotter's card, the desk, the shop, the cafe
## and the Bone Room.


## Stands in for the animals, which other files make.
class FakeAnimal extends Node3D:
	var species := "sardine"
	var tank: Tank
	var at := Vector3.ZERO

	func positions() -> PackedVector3Array:
		return PackedVector3Array([at])


func test_shop_props_load() -> void:
	await start_game()
	var kinds: Dictionary = Building.read_json("res://data/props/aquarium_shop.json").props
	for kind: String in kinds:
		var prop := _put(kind)
		await get_tree().process_frame
		if prop.has_method(&"capture"):
			# As the save would hand it back.
			var saved: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
			prop.call(&"restore", saved)
			check(prop.is_in_group(FloorManager.PERSIST), kind + " is not remembered")
		prop.queue_free()
		await get_tree().process_frame


func test_shop_handles_all_work() -> void:
	await start_game()
	var kinds: Dictionary = Building.read_json("res://data/props/aquarium_shop.json").props
	for kind: String in kinds:
		var prop := _put(kind)
		for thing: Node in prop.find_children("*", "Interactable", true, false):
			if thing is ActivityStation or thing is Seat or not (thing as Interactable).enabled:
				continue
			for i: int in 2:
				(thing as Interactable).use(game.player)
				var held := Hands.of(game.player).item
				if held != null and held.on_use.is_valid():
					held.on_use.call(game.player)
		await physics_frames(2)
		Hands.of(game.player).discard()
		prop.queue_free()


func test_shop_card_marks_animals() -> void:
	await start_game()
	var tank := _tank()
	var fish := FakeAnimal.new()
	fish.tank = tank
	fish.at = tank.water.get_center()
	fish.add_to_group(SpotterCard.GROUP)
	tank.add_child(fish)
	var card := SpotterCard.new()
	Hands.of(game.player).take(card)
	await physics_frames(2)
	var world := tank.to_global(fish.at)
	await look_at_point(world + Vector3(0, 3, 0))
	check(SpotterCard.look(game.player.camera).is_empty(), "saw a fish that is not in view")
	await look_at_point(world)
	tank.set_lights(&"off", true)
	card.use(game.player)
	check(not SpotterCard.found("sardine"), "marked a fish in the dark")
	tank.set_lights(&"day", true)
	card.use(game.player)
	check(SpotterCard.found("sardine"), "did not mark the fish")
	equal(SpotterCard.count(), 1, "animals found")
	check(card.raised, "the card was not shown")
	card.use(game.player)
	check(not card.raised, "the card stayed up")
	fish.species = "unnamed"
	card.use(game.player)
	check(SpotterCard.found("unnamed"), "did not mark the last one")
	equal(SpotterCard.count(), 1, "the one with no name was counted")


func test_shop_card_needs_a_clear_view() -> void:
	await start_game()
	var tank := _tank()
	var fish := FakeAnimal.new()
	fish.tank = tank
	fish.at = tank.water.get_center()
	fish.add_to_group(SpotterCard.GROUP)
	tank.add_child(fish)
	var wall := StaticBody3D.new()
	Blocks.add_shape(wall, "Shape", Vector3(3, 3, 0.1), Vector3.ZERO)
	game.floors.floor_root.add_child(wall)
	wall.global_position = game.player.camera.global_position + Vector3(0, 0, -0.7)
	await look_at_point(tank.to_global(fish.at))
	equal(SpotterCard.look(game.player.camera).get("problem", ""), "hidden", "seen through a wall")


func test_shop_pin_is_for_full_cards() -> void:
	await start_game()
	var tray := _put("aq_spotter")
	tray.call(&"_on_pin", game.player)
	equal(Hands.of(game.player).item, null, "a pin for nothing")
	for species: String in SeaLife.species():
		if species != SpotterCard.NAMELESS:
			Facts.put(SpotterCard.FACT + species, true, ["spotted"])
	check(SpotterCard.is_full(), "24 is not enough")
	tray.call(&"_on_pin", game.player)
	check(Hands.has(self, "spotter_pin"), "no pin")


func test_shop_ticket_is_stamped() -> void:
	await start_game()
	var desk := _put("aq_ticket_desk")
	desk.call(&"_take", game.player)
	desk.call(&"_stamp", game.player)
	check(String(Hands.of(game.player).item.data.stamp).begins_with("VISIT "), "the ticket was not stamped")
	var gate := _put("aq_turnstile")
	gate.call(&"_pass")
	equal((gate.get(&"_shown") as Label3D).text, "0002", "the turnstile's count after one visitor")


func test_shop_penny_is_pressed() -> void:
	await start_game()
	var press_it := _put("aq_penny_press")
	var station := press_it.get(&"_station") as PropStation
	station.use(game.player)
	press_it.call(&"_insert")
	for i: int in 80:
		if station.player != null:
			press_it.call(&"_turn_by", 0.3)
	check(Hands.has(self, "pressed_penny"), "no penny")
	equal((press_it.call(&"capture") as Array).size(), 1, "pennies remembered")


func test_shop_cup_can_be_filled() -> void:
	await start_game()
	var cup := ShopCup.new()
	Hands.of(game.player).take(cup)
	check(cup.data.has("water"), "a tap would not fill it")
	cup.data["water"] = 1.0 # As a tap does.
	await get_tree().process_frame
	await get_tree().process_frame
	equal(cup.title, "Cup of water", "cup under a tap")
	for i: int in 4:
		cup.on_use.call(game.player)
	equal(cup.title, "Empty cup", "cup after drinking")


func test_shop_tannoy_never_repeats() -> void:
	await start_game()
	var horn := _put("aq_tannoy")
	var lines: Array = horn.get(&"_left")
	var total := lines.size()
	for id: String in lines:
		check(not Voice.text_of(ShopKit.SHOP + id).is_empty(), "no words for " + id)
	for i: int in total:
		horn.call(&"announce")
		equal((horn.get(&"_left") as Array).size(), total - 1 - i, "lines left")
	horn.call(&"announce")


func _put(kind: String) -> Node3D:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.player.global_position + Vector3(0, 0, -6)
	return prop


## A small tank of water in front of the player.
func _tank() -> Tank:
	var tank := Tank.new()
	tank.tank_id = "reef"
	game.floors.floor_root.add_child(tank)
	tank.global_position = game.player.camera.global_position + Vector3(0, 0, -4.6) - tank.water.get_center()
	return tank
