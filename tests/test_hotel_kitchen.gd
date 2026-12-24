extends TestSuite
## The hotel's kitchen, laundry and pantries, used the way a player would.


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _hands() -> Hands:
	return Hands.of(game.player)


func _held() -> String:
	return String(_hands().item.id) if _hands().item != null else ""


## The part of a prop whose prompt begins with some words.
func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing on %s says '%s'" % [prop.name, words])
	return Interactable.new()


func _use(id: String, words: String) -> void:
	for i: int in 2: # Prompts follow what is in hand a frame later.
		await get_tree().process_frame
	_handle(_prop(id), words).use(game.player)
	await get_tree().process_frame


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(22)
	game.elevator.place_at(22)
	game.player.place(Vector3(-9.6, Building.elevation(22) + 0.02, -9.4), 0.0)
	await physics_frames(3)


func test_hotel_kitchen_breakfast_goes_up() -> void:
	await _enter()
	var stove := _prop("KitchenRange")
	# Cook two eggs.
	await _use("KitchenRange", "Light the front")
	for i: int in 2:
		await _use("KitchenEggs", "Take an egg")
		equal(_held(), "egg", "in hand")
		await _use("KitchenRange", "Crack")
	stove.call(&"_process", 9.5)
	await _use("KitchenPlates", "Take a plate")
	await get_tree().process_frame
	await _use("KitchenRange", "Eggs, ready")
	equal(_held(), "dish:eggs", "plated")
	equal(_hands().item.data.food.count, 2, "eggs on the plate")
	await _use("KitchenPass", "Put it on")
	await _use("KitchenPass", "Add parsley")
	await _use("KitchenPass", "Put a cover")
	await _use("KitchenCups", "Take a cup")
	await _use("KitchenBrew", "Coffee")
	await wait_until(func() -> bool: return _held() == "drink:coffee", 4.0, "the coffee")
	await _use("KitchenPass", "Put it on")
	await _use("KitchenRail", "Take the ticket for room 2404")
	await _use("KitchenPass", "Put it on")
	await _use("KitchenPass", "Stamp")
	await get_tree().create_timer(0.4).timeout
	await _use("KitchenPass", "Pick up the tray")
	equal(_held(), "tray", "carried")
	var tray := _hands().item.data
	check(tray.garnish and tray.cover and tray.ticket.stamped, "the tray is missing something")
	# Send it up and meet it there.
	var low := _prop("KitchenDumbwaiter") as HotelDumbwaiter
	var high := _prop("KitchenPantry24Dumbwaiter") as HotelDumbwaiter
	low.odd_chance = 0.0
	await _use("KitchenDumbwaiter", "Open the hatch")
	await _use("KitchenDumbwaiter", "Put it in")
	equal(_held(), "", "in hand after loading")
	await _use("KitchenDumbwaiter", "Send it to 24")
	check(not high.is_here(), "the car cannot be up already")
	await wait_until(high.is_here, 9.0, "the dumbwaiter")
	game.player.place(high.to_global(Vector3(0, 0.02, 1.2)) * Vector3(1, 0, 1) + Vector3.UP * (Building.elevation(24) + 0.02))
	await _use("KitchenPantry24Dumbwaiter", "Open the hatch")
	await _use("KitchenPantry24Dumbwaiter", "Take the tray")
	equal(_held(), "tray", "taken out upstairs")
	# Leave it outside 2404, where somebody eats it.
	var heard: Array[StringName] = []
	Hotel.of(high).news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	game.player.place(Vector3(2.2, Building.elevation(24) + 0.02, -5.8), 0.0, -0.9)
	await physics_frames(3)
	await press(&"extra")
	var service := _prop("KitchenRail") as HotelService
	await wait_until(func() -> bool: return service.trays().size() == 1, 5.0, "the delivery")
	if service.trays().is_empty():
		return
	check(&"delivered" in heard, "no news of the delivery")
	equal(service.trays()[0].room, "2404", "delivered to")
	service.finish(0)
	check(String(service.trays()[0].data.thanks).contains("Lovely"), "thanks: " + str(service.trays()[0].data))
	_handle(service.stand_of(0), "Pick up the finished").use(game.player)
	check((_hands().item as HotelTray).is_eaten(), "the tray was not eaten")


func test_hotel_kitchen_laundry_goes_round() -> void:
	await _enter()
	var washer := _prop("KitchenWasher1")
	await _use("KitchenHamper", "Take a sheet")
	equal(_held(), "sheet", "from the hamper")
	await _use("KitchenWasher1", "Load")
	await _use("KitchenWasher1", "Start")
	washer.call(&"_process", 20.0)
	await _use("KitchenWasher1", "Take the clean")
	equal(_held(), "washed", "from the washer")
	await _use("KitchenMangle", "Feed")
	_prop("KitchenMangle").call(&"_process", 10.0)
	await _use("KitchenMangle", "Take the folded")
	equal(_held(), "linen", "from the mangle")
	await _use("KitchenLinenTake", "Take folded")
	equal(_held(), "", "after putting the linen away")
	# Anything dropped down the chute turns up in the laundry.
	_hands().take(HotelSupply.make("egg"))
	await _use("KitchenPantry25Chute", "Laundry chute")
	equal(_held(), "", "after the chute")
	var hamper := _prop("KitchenHamper")
	await wait_until(func() -> bool:
		return get_tree().root.find_children("Dropped*", "RigidBody3D", true, false).any(func(node: Node) -> bool:
			return (node as Node3D).global_position.distance_to(hamper.global_position) < 1.0), 6.0, "the egg to land")


func test_hotel_kitchen_state_is_kept() -> void:
	await _enter()
	var kept: Dictionary[Prop, String] = {}
	await _use("KitchenEggs", "Take an egg")
	await _use("KitchenRange", "Crack")
	_hands().take(HotelTray.new({"dish": {"id": "cake"}, "ticket": HotelFood.WANTED[5].duplicate(), "cover": true}))
	await _use("KitchenDumbwaiter", "Open the hatch")
	await _use("KitchenDumbwaiter", "Put it in")
	await _use("KitchenBags", "Laundry for 2405")
	for node: Node in _prop("KitchenRange").get_parent().get_children():
		if String(node.name).begins_with("Kitchen") and node is Prop and node.is_in_group(FloorManager.PERSIST):
			kept[node as Prop] = JSON.stringify(node.call(&"capture"))
	check(kept.size() > 20, "only %d things remember anything" % kept.size())
	for prop: Prop in kept:
		prop.call(&"restore", JSON.parse_string(kept[prop]))
		await get_tree().process_frame
		equal(JSON.stringify(prop.call(&"capture")).replace(".0", ""), kept[prop].replace(".0", ""), String(prop.name) + " after a save")
	check((_prop("KitchenDumbwaiter") as HotelDumbwaiter).load_item is HotelTray, "the dumbwaiter lost its tray")


## Every handle can be seen and touched from somewhere a player can stand.
func test_hotel_kitchen_handles_are_in_reach() -> void:
	await _enter()
	for door: Node in _prop("KitchenIcebox").get_children():
		if door is Prop: # The milk is behind them.
			door.call(&"restore", true)
	await physics_frames(3)
	var space := game.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = Player.STAND_HEIGHT - 0.1
	var stand := PhysicsShapeQueryParameters3D.new()
	stand.shape = body
	stand.collision_mask = 1
	for node: Node in _prop("KitchenRange").get_parent().find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		var path := String(_prop("KitchenRange").get_parent().get_path_to(thing))
		if not path.begins_with("Kitchen") or thing is Seat or not thing.enabled:
			continue
		var middle := (thing.get_child(0) as Node3D).global_position
		var ground := Building.elevation(22) + 4.0 * floorf((middle.y - Building.elevation(22)) / 4.0 + 0.001)
		var found := false
		for i: int in 160:
			var at := Vector3(middle.x, ground, middle.z) + Vector3.RIGHT.rotated(Vector3.UP, i * 0.785) * (0.4 + 0.08 * floorf(i / 8.0))
			stand.transform.origin = at + Vector3.UP * 0.96
			if not space.intersect_shape(stand, 1).is_empty():
				continue
			var eye := at + Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)
			for up: float in [0.0, 0.05, -0.05]:
				var query := PhysicsRayQueryParameters3D.create(eye, eye + (middle + Vector3.UP * up - eye).normalized() * Player.REACH, 1 | Interactable.LAYER)
				query.collide_with_areas = true
				if space.intersect_ray(query).get("collider") == thing:
					found = true
			if found:
				break
		check(found, "nobody can reach '%s' at %s" % [thing.prompt, path])
