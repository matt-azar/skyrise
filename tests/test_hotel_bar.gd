extends TestSuite
## The Long Hour and the Palm Court on level 22.


func test_hotel_bar_mixes_drinks() -> void:
	for recipe: Dictionary in HotelDrink.data().recipes:
		var made := HotelDrink.new()
		var wanted: Dictionary = recipe.parts
		for id: String in wanted:
			made.add(id, wanted[id])
		var size: float = HotelDrink.data().glasses[recipe.glass].ounces
		check(made.volume() <= size, "%s does not fit its glass" % recipe.name)
		equal(made.recipe().get("name"), recipe.name, "recipe found")
		made.method = recipe.method
		made.chilled = true
		made.glass = recipe.glass
		made.ice = 2 if recipe.ice else 0
		if not String(recipe.garnish).is_empty():
			made.garnish = [recipe.garnish]
		equal(made.verdict().line, recipe.line, "remark on " + String(recipe.name))
	var odd := HotelDrink.new()
	odd.add("lemon", 3.0)
	check(not odd.verdict().house and not String(odd.verdict().line).is_empty(), "nothing said about plain lemon juice")


func test_hotel_bar_serves_the_player() -> void:
	await start_game()
	await ride_to(22)
	var player := game.player
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	var bar := props.get_node(^"BarBack") as HotelBarMixer
	player.place(bar.to_global(Vector3(0, 0, 1.0)) + Vector3.UP * 0.02)
	await physics_frames(3)
	var station := bar.get_node(^"Station") as PropStation
	await use(station, "the back bar")
	equal(player.station, station, "station in use")
	await get_tree().process_frame
	bar.press("coupe")
	bar.press("ice")
	bar._mouse_down = true
	bar.press("gin")
	await wait_until(func() -> bool: return bar.mixing.volume() > 0.6, 5.0, "the gin")
	bar._mouse_down = false
	await wait_until(func() -> bool: return bar._busy == null, 2.0, "the bottle to go back")
	bar._mouse_down = true
	bar.press("spoon")
	await wait_until(func() -> bool: return bar.mixing.method == "stirred", 5.0, "the stirring")
	bar._mouse_down = false
	await wait_until(func() -> bool: return bar._busy == null, 2.0, "the spoon to go back")
	bar.press("strainer")
	check(bar.drink.volume() > 0.5 and bar.mixing.volume() == 0.0, "nothing was strained")
	bar.press("olive")
	bar.press("serving")
	equal(player.station, null, "station after taking the drink")
	var held := Hands.of(player).item
	check(held != null and held.id == &"drink", "no drink in hand")
	var had := HotelBarTab.had(bar).size()
	for i: int in 4:
		held.on_use.call(player)
	equal(held.verb, "", "verb of an empty glass")
	equal(HotelBarTab.had(bar).size(), had + 1, "drinks on the tab")
	Hands.of(player).discard()
	await get_tree().create_timer(0.6).timeout # The camera steps back.
	# The fire wants a match.
	var fire := props.get_node(^"BarFireplace") as Prop
	player.place(fire.to_global(Vector3(0.1, 0.02, 1.5)))
	await physics_frames(3)
	var hearth: Interactable = fire.get(&"_handle")
	await use(hearth, "the cold fireplace")
	check(not fire.get(&"lit"), "the fire lit itself")
	HotelMatches.give(player)
	await use(hearth, "the fireplace with matches")
	check(fire.get(&"lit"), "the fire did not light")


func test_hotel_bar_dinner_comes_unseen() -> void:
	await start_game()
	await ride_to(22)
	var player := game.player
	var table := game.floors.floor_root.get_node(^"Generated/Props/DiningReserved") as HotelReservedTable
	player.place(table.to_global(Vector3(0.75, 0.02, -1.3)))
	await physics_frames(3)
	(table.get_node(^"Seat1") as Seat).use(player)
	await get_tree().create_timer(0.8).timeout
	player.pitch = deg_to_rad(-35.0)
	await physics_frames(4)
	table.look_in(10.0)
	equal(table.course, 0, "courses served while watched")
	for wanted: int in [1, 2, 3]:
		player.yaw += PI * 0.75
		player.pitch = 0.3
		await physics_frames(4)
		table.look_in(10.0)
		equal(table.course, wanted, "courses served behind the player's back")
		player.yaw -= PI * 0.75
		var plate := table.plates[0]
		await get_tree().physics_frame
		plate.set_open(true)
		await get_tree().create_timer(0.8).timeout
		await use_from_seat(plate._eat, "the food")
		for i: int in 3:
			plate._on_eat(player)
		check(not plate.has_food(), "food was left")
	player.yaw += PI * 0.75
	await physics_frames(4)
	table.look_in(10.0)
	check(table._bill != null, "no bill")
	player.stand()


func use_from_seat(thing: Interactable, what: String) -> void:
	var player := game.player
	var way := (thing.global_position - player.camera.global_position).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await physics_frames(3)
	equal(player.target, thing, "looking at " + what)
	await press(&"interact")
