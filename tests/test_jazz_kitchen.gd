extends TestSuite
## Mrs. Tibbs's kitchen at the Lull: breakfast after hours, the pass, and what stands around.


func kitchen(prop: String) -> Prop:
	if game == null:
		await start_game()
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/Kitchen" + prop) as Prop
	check(found != null, "no kitchen prop called " + prop)
	return found


## Puts the player on their feet at a place in the floor's own plan.
func stand(x: float, z: float) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	game.player.place(Vector3(x, Building.elevation(44) + 0.02, z))
	await physics_frames(3)


func held() -> Held:
	return Hands.of(game.player).item


## Waits for a prompt to begin with this, then looks at it and uses it.
func do(prop: Node, prompt: String, nearest := Vector3.INF) -> void:
	var found: Array[Interactable] = []
	var look := func() -> bool:
		found.clear()
		for node: Node in prop.find_children("*", "Interactable", true, false):
			var one := node as Interactable
			if one.enabled and one.collision_layer != 0 and one.is_visible_in_tree() and one.prompt.begins_with(prompt):
				found.append(one)
		return not found.is_empty()
	if not await wait_until(look, 1.0, "%s to offer: %s" % [prop.name, prompt]):
		return
	if nearest != Vector3.INF:
		found.sort_custom(func(a: Interactable, b: Interactable) -> bool: return prop.to_local(a.global_position).distance_to(nearest) < prop.to_local(b.global_position).distance_to(nearest))
	await use(found[0], prompt)


func again(state: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(state))


func test_jazz_kitchen_cooks_breakfast() -> void:
	var stove := await kitchen("Range") as LullKitchenRange
	var table := await kitchen("Table") as LullKitchenTable
	var fridge := await kitchen("Fridge") as LullKitchenCupboard
	var icebox := await kitchen("Icebox") as LullKitchenCupboard
	var counter := await kitchen("Counter") as LullKitchenCounter
	var dining := await kitchen("Dining") as LullKitchenDining
	var iron := stove.pans[LullKitchenRange.IRON] as LullKitchenIron
	var skillet := stove.pans[LullKitchenRange.SKILLET] as LullKitchenSkillet

	# Heat first.
	await stand(-15.3, -0.4)
	for ring: String in ["under the waffle", "under the skillet", "under the syrup"]:
		await do(stove, "Light the ring " + ring)
	equal(stove.lit.count(true), 3, "rings lit")

	# Batter.
	await stand(-15.4, -1.5)
	await do(fridge, "Open the refrigerator")
	await physics_frames(40)
	await do(fridge, "Take the eggs")
	check(Hands.has(game.player, "lull_basket"), "no basket in hand")
	await do(fridge, "Close the refrigerator")
	await stand(-16.1, 0.2)
	await do(table, "Put the basket down")
	for step: String in ["Sift in", "Crack in", "Pour in the milk", "Add the butter"]:
		await do(table, step)
		await wait_until(func() -> bool: return not bool(table.get(&"_busy")), 3.0, step)
	equal(table.ladles, LullKitchenTable.LADLES, "ladles in the bowl")
	await do(table, "Beat the batter")
	await wait_until(func() -> bool: return table.station_.in_use() and bool(table.station_.get(&"_armed")), 2.0, "the beater")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return table.mixed > 1.0, 8.0, "the batter to come together")
	Input.action_release(&"fire")
	var saved: Variant = again(table.capture())
	await press(&"leave")
	table.restore(saved)
	check(table.mixed > 1.0 and table.ladles == LullKitchenTable.LADLES, "the batter was forgotten")
	await stand(-16.1, 0.2)
	await do(table, "Take a ladle")

	# Waffle.
	await stand(-15.3, -0.7)
	await wait_until(func() -> bool: return iron.heat > 0.7, 14.0, "the iron to be hot")
	await do(stove, "Open the waffle iron")
	await physics_frames(30)
	await do(stove, "Pour the batter")
	equal(held(), null, "in hand after pouring")
	await do(stove, "Close the iron")
	await physics_frames(30)
	check(not iron.waffle.is_empty(), "no batter in the iron")
	if iron.waffle.is_empty():
		return
	await wait_until(func() -> bool: return float(iron.waffle.sides[0]) > 0.75, 20.0, "the first side")
	await do(stove, "Turn")
	await wait_until(func() -> bool: return iron.done() > 0.95, 20.0, "the waffle")
	var kept: Variant = again(stove.capture())
	stove.restore(kept)
	check(iron.done() > 0.95 and iron.is_over, "the waffle was forgotten")
	await stand(-15.3, -0.7)
	await do(stove, "Open the waffle iron")
	await physics_frames(30)
	await do(stove, "Lift out")
	check(held() != null and held().data.has("food"), "no waffle on the fork")
	await stand(-15.2, 1.2)
	await do(counter, "Take a warm plate")
	var plate := held() as LullKitchenPlate
	check(plate != null and plate.count("waffle") == 1, "the waffle isn't on the plate")
	await do(counter, "Put the plate down")

	# Chicken.
	await stand(-16.5, -1.6)
	await do(icebox, "Open the icebox", Vector3(0.24, 0.98, 0.27))
	await physics_frames(40)
	await do(icebox, "Take dark meat")
	await stand(-16.1, -0.5)
	await do(table, "Flour the chicken")
	await do(table, "Flour the chicken")
	equal(float(held().data.coat), 1.0, "flour")
	await stand(-15.3, -0.4)
	await do(stove, "Lay it in the fat")
	equal(held(), null, "in hand after frying")
	var piece := func() -> Dictionary:
		for one: Dictionary in skillet.pieces:
			if not one.is_empty():
				return one
		return {}
	await wait_until(func() -> bool: return float(piece.call().sides[0]) > 0.9, 20.0, "the first side of the chicken")
	await do(stove, "Turn it over")
	await wait_until(func() -> bool: return float(piece.call().sides[1]) > 0.9, 20.0, "the other side")
	await do(stove, "Lift it out")
	await stand(-15.2, 1.2)
	await do(counter, "Put it on the plate")
	await do(counter, "Add butter")
	await stand(-15.3, 0.1)
	await do(stove, "Take the syrup")
	check(held().title.contains("warm"), "the syrup is cold: " + held().title)
	await stand(-15.2, 1.2)
	await do(counter, "Pour the syrup")
	await stand(-15.3, 0.1)
	await do(stove, "Put the syrup back")
	await stand(-15.2, 1.2)
	var set_down: Variant = again(counter.capture())
	counter.restore(set_down)
	await do(counter, "Take the plate")
	plate = held() as LullKitchenPlate
	equal(plate.title, "Chicken and waffles", "what is on the plate")
	check(float(plate.foods()[0].done) > 0.9 and float(plate.foods()[0].done) < 1.4, "a careful waffle was %s done" % plate.foods()[0].done)

	# To the table by the window.
	await stand(-18.5, 2.6)
	await do(dining, "Put the plate down", Vector3(0, 0.77, -0.36))
	var laid := dining.spots.filter(func(spot: LullKitchenSpot) -> bool: return spot.plate != null)
	equal(laid.size(), 1, "plates on the table")
	await do(dining, "Eat")
	await do(dining, "Eat")
	check(Lull.of(stove).has_marked("breakfast"), "breakfast isn't on the board")
	check((laid[0] as LullKitchenSpot).plate.is_dirty(), "the plate is still clean")


func test_jazz_kitchen_pass_serves_the_band() -> void:
	var pass_ := await kitchen("Pass") as LullKitchenPass
	await stand(-17.4, 4.3)
	await do(pass_, "Read Pearl")
	await do(pass_, "Ring the bell")
	check(pass_.out.is_empty(), "an empty pass was served")
	var plate := LullKitchenPlate.new()
	plate.add({"id": "waffle", "done": 1.0, "top": 1.0, "under": 1.0, "mixed": 1.0})
	plate.add({"id": "chicken", "kind": "dark", "done": 1.0, "top": 1.0, "under": 1.0})
	equal(LullKitchenPass.faults(pass_.get(&"_orders")[1] as Dictionary, plate), [] as Array[String], "faults in Pearl's plate")
	Hands.of(game.player).take(plate)
	await do(pass_, "Put the plate down")
	await do(pass_, "Ring the bell")
	equal(int(pass_.out.order), 1, "whose plate it is")
	await look_at_point(pass_.to_global(pass_.spot.position))
	await physics_frames(300)
	check(pass_.spot.plate != null, "the plate went while it was watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return pass_.spot.plate == null, 6.0, "the plate to go")
	check(Lull.of(pass_).has_marked("breakfast"), "breakfast isn't on the board")
	pass_.restore(again(pass_.capture()))
	equal(pass_.served, 1, "plates served")
	await wait_until(func() -> bool: return pass_.spot.plate != null, 16.0, "a clean plate")
	await do(pass_, "Read the note")
	check(String(pass_.get(&"_word")).contains("Pearl"), "no word from Pearl")
	await do(pass_, "Take the plate")
	check(held() is LullKitchenPlate and (held() as LullKitchenPlate).is_bare(), "no clean plate came back")
	# Mistakes are noticed.
	plate = LullKitchenPlate.new()
	plate.add({"id": "eggs", "done": 1.0})
	var vane: Dictionary = (pass_.get(&"_orders") as Array)[3]
	equal(LullKitchenPass.faults(vane, plate), ["few_eggs"] as Array[String], "faults in one egg")
	plate.free()


func test_jazz_kitchen_other_dishes() -> void:
	var stove := await kitchen("Range") as LullKitchenRange
	var table := await kitchen("Table") as LullKitchenTable
	var pan := stove.pans[LullKitchenRange.FRYING] as LullKitchenFryingPan
	await stand(-16.1, 0.9)
	for what: String in ["an onion", "a potato", "a tomato"]:
		await do(table, "Put " + what)
	for i: int in 6:
		await do(table, "Chop")
		await wait_until(func() -> bool: return not bool(table.get(&"_busy")), 1.0, "the knife")
	await physics_frames(20)
	await do(table, "Scrape it up")
	check(Hands.has(game.player, "lull_chopped"), "nothing was scraped up")
	await stand(-15.3, 0.2)
	await do(stove, "Light the ring under the small pan")
	await wait_until(func() -> bool: return pan.heat > 0.7, 14.0, "the small pan")
	await do(pan, "")
	check(not pan.holds.is_empty(), "the pan is empty")
	equal(held(), null, "in hand")
	# Grits, coffee and biscuits.
	await do(stove, "Light the ring under the grits")
	await do(stove, "Light the ring under the coffee")
	await stand(-15.3, 0.2)
	await do(stove, "Light the oven")
	var grits := stove.pans[LullKitchenRange.GRITS] as LullKitchenPots.Grits
	var coffee := stove.pans[LullKitchenRange.COFFEE] as LullKitchenPots.Coffee
	await wait_until(func() -> bool: return grits.done >= 1.0 and coffee.brewed >= 0.9, 40.0, "grits and coffee")
	await wait_until(func() -> bool: return stove.baked > 0.95, 40.0, "the biscuits")
	await stand(-15.2, 1.2)
	await do(await kitchen("Counter"), "Take a cup")
	await stand(-15.3, -0.3)
	await do(stove, "Pour some coffee")
	check(float(held().data.level) > 0.5, "the cup is empty")
	Hands.of(game.player).discard()
	Hands.of(game.player).take(LullKitchenPlate.new())
	await do(stove, "Spoon on some grits")
	equal((held() as LullKitchenPlate).count("grits"), 1, "grits")
	await stand(-15.6, -0.8)
	await do(stove, "Open the oven")
	await physics_frames(40)
	await do(stove, "Take a biscuit")
	equal((held() as LullKitchenPlate).count("biscuit"), 1, "biscuits")
	equal(stove.biscuits, 5, "biscuits left")


func test_jazz_kitchen_washing_and_cupboards() -> void:
	var sink := await kitchen("Sink") as LullKitchenSink
	await stand(-18.8, 0.7)
	await do(sink, "Turn on the tap")
	check(sink.running.has(true), "no water")
	await do(sink, "Turn off the tap")
	await stand(-18.8, 1.2)
	await do(sink, "Take one to wash")
	await stand(-18.8, 0.7)
	while sink.grime >= 0.0:
		await do(sink, "Scrub")
		await wait_until(func() -> bool: return not bool(sink.get(&"_busy")), 3.0, "the brush")
	equal(sink.racked, 3, "plates in the rack")
	sink.restore(again(sink.capture()))
	equal(sink.pile, 5, "plates left to wash")
	await stand(-18.8, -0.3)
	await do(sink, "Take a clean plate")
	check(held() is LullKitchenPlate, "no plate")
	Hands.of(game.player).discard()
	var safe := await kitchen("PieSafe") as LullKitchenCupboard
	await stand(-15.2, 2.7)
	await do(safe, "Open the pie safe", Vector3(0.2, 0.9, 0.2))
	await do(safe, "Open the pie safe", Vector3(-0.2, 0.9, 0.2))
	await physics_frames(40)
	await do(safe, "Take a slice")
	check(held() != null, "no pie")
	equal(safe.left, 5, "slices left")
	safe.restore(again(safe.capture()))
	equal(safe.left, 5, "slices left after a save")
	Hands.of(game.player).discard()
	var china := await kitchen("Dresser") as LullKitchenCupboard
	await stand(-18.9, 4.55)
	await do(china, "Open the china", Vector3(-0.2, 1.4, 0.2))
	await physics_frames(40)
	await do(china, "Take a plate")
	check(held() is LullKitchenPlate, "no china")
	Hands.of(game.player).discard()
	var bread := await kitchen("BreadBox") as LullKitchenCupboard
	await stand(-18.9, -2.2)
	await do(bread, "Open the bread")
	await physics_frames(40)
	await do(bread, "Take a slice of bread")
	check(held() != null, "no bread")


## Walks through the swinging doors in both directions with the keys.
func test_jazz_kitchen_doors_let_everybody_through() -> void:
	var doors := await kitchen("Doors") as LullKitchenDoors
	for way: Array in [[4.6, PI, 6.6], [6.6, 0.0, 4.6]]:
		await stand(-15.2, way[0])
		game.player.yaw = way[1]
		game.player.pitch = 0.0
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return absf(game.player.global_position.z - float(way[2])) < 0.2, 5.0, "a walk through the doors")
		Input.action_release(&"forward")
		check(absf(doors.angles[0]) > 0.1 or absf(doors.angles[1]) > 0.1, "the doors didn't move")
	await stand(-15.2, 2.0)
	await wait_until(func() -> bool: return absf(doors.angles[0]) < 0.01 and absf(doors.angles[1]) < 0.01, 8.0, "the doors to settle")


## Everything that can be used is in reach of somebody on their feet, with nothing in front of it.
func test_jazz_kitchen_everything_is_in_reach() -> void:
	await kitchen("Range")
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	for node: Node in props.get_children():
		if node is LullKitchenCupboard: # Open them all.
			for i: int in (node as LullKitchenCupboard).open.size():
				(node as LullKitchenCupboard).swing(i, true, true)
	(await kitchen("Table")).call(&"restore", {"basket": true})
	await stand(-15.4, 3.2)
	await physics_frames(20)
	var space := game.get_world_3d().direct_space_state
	var ground := Building.elevation(44)
	var body := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	body.shape = capsule
	body.collision_mask = 1
	body.exclude = [game.player.get_rid()]
	var places: Array[Vector3] = []
	for x: int in range(0, 24):
		for z: int in range(0, 34):
			var at := Vector3(-19.7 + x * 0.24, ground + 0.95, -2.7 + z * 0.24)
			body.transform.origin = at
			if space.intersect_shape(body, 1).is_empty():
				places.append(Vector3(at.x, ground + Player.STAND_HEIGHT - Player.EYE_BELOW_TOP, at.z))
	check(places.size() > 24 * 34 / 4, "only %d of %d places are free" % [places.size(), 24 * 34])
	for node: Node in props.get_children():
		if not String(node.name).begins_with("Kitchen"):
			continue
		for found: Node in node.find_children("*", "Interactable", true, false):
			var one := found as Interactable
			if one is Seat or not one.enabled or one.collision_layer == 0 or not one.is_visible_in_tree():
				continue
			var seen := false
			for eye: Vector3 in places:
				if eye.distance_to(one.global_position) > 2.6:
					continue
				var ray := PhysicsRayQueryParameters3D.create(eye, eye + (one.global_position - eye).normalized() * Player.REACH, 1 | Interactable.LAYER, [game.player.get_rid()])
				ray.collide_with_areas = true
				if space.intersect_ray(ray).get("collider") == one:
					seen = true
					break
			check(seen, "%s: nobody can reach “%s” at %s" % [node.name, one.prompt, (node as Node3D).to_local(one.global_position)])
