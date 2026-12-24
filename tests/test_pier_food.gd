extends PierSuite
## Cloud Pier's food: every machine from the first step to the last bite, and leaving halfway.


func _use_station(prop: Node3D, at := Vector3(0, 0, 0.75)) -> PropStation:
	await stand(prop, at)
	var station := prop.get_node(^"Station") as PropStation
	station.use(game.player)
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.0, "the station to be ready")
	return station


func _held() -> Held:
	return Hands.of(game.player).item


func _eat(what: StringName) -> void:
	var held := _held()
	check(held != null and held.id == what, "found %s in hand, not %s" % [held.id if held != null else &"nothing", what])
	if held == null:
		return
	for i: int in 20:
		if not is_instance_valid(held) or not held.on_use.is_valid():
			break
		await press(Hands.USE)
		await physics_frames(2)
	check(not is_instance_valid(held) or not held.on_use.is_valid(), "%s is never finished" % what)
	Hands.of(game.player).discard()
	await physics_frames(2)


func test_cotton_candy() -> void:
	var stand_ := await enter("FoodCottonCandy") as PierFoodCottonCandy
	var station := await _use_station(stand_, Vector3(0, 0, 0.6))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return stand_.sugar >= 1.0, 5.0, "the sugar")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return stand_.left_in_bowl() > 3.0, 8.0, "floss in the bowl")
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return stand_.floss.amount > 0.25, 14.0, "floss on the cone")
	Input.action_release(&"fire")
	Input.action_release(&"right")
	check(stand_.floss.roundness() > 0.8, "a turned cone is lopsided")
	await press(&"leave")
	check(station.player == null, "still at the machine")
	check(stand_.best > 4.0, "no record was kept")
	await _eat(&"cotton_candy")
	# What is left in the machine can still be used, without more sugar.
	station = await _use_station(stand_, Vector3(0, 0, 0.6))
	check(not stand_.get(&"_pouring"), "the floss in the bowl was forgotten")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return stand_.floss.amount > 0.03, 5.0, "the rest of the floss")
	Input.action_release(&"fire")
	station.leave()
	check(_held() != null, "leaving halfway gave nothing")
	Hands.of(game.player).discard()
	var best := stand_.best
	stand_.restore(JSON.parse_string(JSON.stringify(stand_.capture())))
	check(is_equal_approx(stand_.best, best), "the record was lost")


func test_cotton_candy_without_turning() -> void:
	var floss := PierFoodFloss.new()
	add_child(floss)
	for i: int in 20:
		floss.gather(0.02, 0.0, 0.0)
	check(floss.roundness() < 0.4, "one that was never turned is round")
	floss.queue_free()


func test_popcorn() -> void:
	var wagon := await enter("FoodPopcorn") as PierFoodPopcorn
	await stand(wagon, Vector3(0, 0, 1.0))
	var kettle := wagon.get(&"_handle") as Interactable
	kettle.use(game.player)
	check(wagon.is_popping(), "the kettle is cold")
	wagon.set(&"_heat", 5.0)
	await wait_until(func() -> bool: return wagon.popped > 0.4, 12.0, "corn to pop")
	kettle.use(game.player)
	check(not wagon.is_popping(), "the burner is still lit")
	var before := wagon.heap
	kettle.use(game.player)
	await wait_until(func() -> bool: return wagon.heap > before, 5.0, "the kettle to be tipped")
	await _use_station(wagon, Vector3(0.36, 0, 1.0))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return wagon.in_bag >= 40, 8.0, "a full bag")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return float(wagon.get(&"_scooping")) < 0.0, 3.0, "the scoop to rest")
	await press(&"forward")
	equal(wagon.butter, 1, "squirts of butter")
	await get_tree().create_timer(0.3).timeout
	await press(&"leave") # In the middle of the butter
	await get_tree().create_timer(0.8).timeout
	equal(_held().title, "Buttered popcorn", "in hand")
	await _eat(&"popcorn")
	wagon.restore(JSON.parse_string("[4, 60]"))
	check(not (wagon.get_node(^"Station") as PropStation).enabled, "bags can be filled from nothing")
	equal(wagon.spilled, 60, "popcorn on the ground")


func test_lemonade() -> void:
	var stand_ := await enter("FoodLemonade") as PierFoodLemonade
	await _use_station(stand_)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return stand_.lemons >= 2, 6.0, "two halves to be pressed")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return float(stand_.get(&"_press")) <= 0.0, 3.0, "the press to come up")
	for tool: int in 3:
		await press(&"right")
		equal(stand_.tool, tool + 1, "tool")
		if tool == 1:
			Input.action_press(&"fire")
			await wait_until(func() -> bool: return stand_.water > 0.4, 6.0, "water")
			Input.action_release(&"fire")
			await get_tree().process_frame
			continue
		for i: int in 2:
			await press(&"fire")
			await wait_until(func() -> bool: return not bool(stand_.get(&"_busy")), 3.0, "a spoon or cube")
	equal([stand_.sugars, stand_.cup.ice], [2, 2], "sugar and ice")
	await press(&"leave")
	equal(stand_.taste(), "Exactly how it should be.", "taste")
	await _eat(&"cup")
	# Leaving with the lever down
	await _use_station(stand_)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return float(stand_.get(&"_press")) > 0.2, 3.0, "the lever")
	await press(&"leave")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return not stand_.is_processing(), 3.0, "the press to finish by itself")


func test_soda() -> void:
	var fountain := await enter("FoodSoda")
	await stand(fountain, Vector3(0, 0, 0.8))
	var uses: Array = fountain.get(&"_uses")
	for i: int in 2:
		(uses[i] as Interactable).use(game.player)
		await wait_until(func() -> bool: return int(fountain.get(&"_pouring")) < 0, 4.0, "the tap to stop")
	var level := (fountain.get(&"cup") as PierFoodCup).level
	check(level > 0.85 and level <= 1.0, "two pulls fill %.2f of a cup" % level)
	(fountain.get(&"_take") as Interactable).use(game.player)
	equal(_held().title, "Mixed soda", "in hand")
	await _eat(&"cup")


func test_hot_dog() -> void:
	var stand_ := await enter("FoodHotDogs") as PierFoodHotDogs
	var station := await _use_station(stand_)
	await wait_until(func() -> bool: return not bool(stand_.get(&"_busy")), 4.0, "the bun")
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return not stand_.lines.is_empty() and (stand_.lines[0].path as Array).size() > 20, 5.0, "a line of mustard")
	Input.action_release(&"fire")
	Input.action_release(&"right")
	await press(&"back")
	await press(&"back")
	await press(&"fire")
	equal(stand_.onions.size(), 1, "forks of onions")
	await press(&"leave")
	await _eat(&"hot_dog")
	station.use(game.player)
	await physics_frames(5)
	station.leave() # Before there is a hot dog in the bun
	await get_tree().create_timer(1.2).timeout
	check(_held() == null and station.player == null, "a hot dog out of nowhere")


func test_candy_apple() -> void:
	var stand_ := await enter("FoodApples") as PierFoodApples
	await _use_station(stand_)
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return stand_.covered() > 0.97, 12.0, "a red apple")
	Input.action_release(&"right")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return float(stand_.get(&"_deep")) < 0.05, 3.0, "the apple to come up")
	await press(&"forward")
	await wait_until(func() -> bool: return stand_.nutty, 3.0, "nuts")
	await press(&"leave")
	equal(_held().title, "Candy apple", "in hand")
	await _eat(&"candy_apple")
	var station := await _use_station(stand_)
	station.leave()
	equal(_held().title, "Apple on a stick", "without a dip")
	Hands.of(game.player).discard()


func test_taffy() -> void:
	var puller := await enter("FoodTaffy") as PierFoodTaffy
	await stand(puller, Vector3(0, 0, 0.8))
	puller.hang(1)
	(puller.get(&"_switch") as Interactable).use(game.player)
	check(puller.running, "the lever does nothing")
	await wait_until(func() -> bool: return puller.pulled > 1.0, 5.0, "some pulling")
	puller.pulled = PierFoodTaffy.DONE - 0.1
	await wait_until(func() -> bool: return puller.pulled >= PierFoodTaffy.DONE, 3.0, "pale taffy")
	var saved: Variant = JSON.parse_string(JSON.stringify(puller.capture()))
	(puller.get(&"_cut") as Interactable).use(game.player)
	equal(puller.pieces, PierFoodTaffy.PIECES - 1, "pieces left")
	await _eat(&"taffy")
	puller.set(&"_ran", 999.0)
	await wait_until(func() -> bool: return not puller.is_processing(), 5.0, "it to stop by itself")
	puller.restore(saved)
	equal(puller.pieces, PierFoodTaffy.PIECES, "pieces after loading")


func test_band() -> void:
	var band := await enter("FoodBand")
	var garden := await enter("FoodGarden")
	var station := await _use_station(band, Vector3(-0.1, 0, -0.2))
	for number: int in [KEY_8, KEY_6, KEY_4, KEY_1]:
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.physical_keycode = number as Key
			key.pressed = down
			Input.parse_input_event(key)
			await get_tree().process_frame
	equal(band.get(&"_latest"), [7, 5, 3, 0] as Array[int], "bells")
	check(garden.has_method(&"dance"), "nobody listens")
	station.leave()
	for thing: Node in band.find_children("*", "Interactable", true, false):
		(thing as Interactable).use(game.player)
		if game.player.station != null:
			game.player.station.leave()
	await get_tree().create_timer(2.6).timeout


func test_garden_lights_and_the_fresh_glass() -> void:
	var garden := await enter("FoodGarden")
	garden.call(&"_light", true)
	garden.call(&"restore", JSON.parse_string(JSON.stringify(garden.call(&"capture"))))
	check(garden.get(&"lit"), "the lanterns went out")
	var jar := await enter("FoodFireflies")
	jar.call(&"_open", true)
	check(jar.call(&"capture"), "the jar is shut")
	var glass := await enter("FoodFresh") as PierFoodFresh
	await stand(glass, Vector3(0.9, -0.74, 0.0))
	await look_at_point(glass.global_position)
	for i: int in PierFoodFresh.SIPS:
		(glass.get(&"_use") as Interactable).use(game.player)
	await get_tree().create_timer(2.0).timeout
	equal(glass.left, 0, "sips left while watching")
	game.player.yaw += PI
	await wait_until(func() -> bool: return glass.left == PierFoodFresh.SIPS, 4.0, "a full glass")
	equal(glass.times, 1, "times filled")


func test_sit_down_with_food() -> void:
	var garden := await enter("FoodGarden")
	Hands.of(game.player).take(PierFoodPopcorn.serve(30, 1))
	var seats := garden.find_children("*", "Seat", true, false)
	check(seats.size() >= 14, "only %d seats in the garden" % seats.size())
	var seat := seats[0] as Seat
	game.player.place(seat.global_transform * Vector3(0, -0.44, 0.75))
	seat.use(game.player)
	await physics_frames(5)
	check(game.player.seat == seat, "not sitting")
	await _eat(&"popcorn")
	check(game.player.seat == seat, "eating stood the player up")
	game.player.stand()


func test_barrel_takes_rubbish() -> void:
	var barrel := await enter("FoodBarrel")
	Hands.of(game.player).take(Held.new(&"cone", "Paper cone"))
	(barrel.get(&"_use") as Interactable).use(game.player)
	equal(_held(), null, "in hand after the barrel")
	(barrel.get(&"_use") as Interactable).use(game.player)
