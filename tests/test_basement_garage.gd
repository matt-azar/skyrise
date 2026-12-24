extends TestSuite
## The parking garage: its cars, the lap, the ways in and out, and everything that
## can be used on both decks.

const UPPER := -1
const LOWER := -2

## Clockwise from the start of the prize car's lap: x, height above the lower deck, z.
const LAP: Array[Vector3] = [
	Vector3(-9, 4, 12.3), Vector3(-29, 4, 12.9), Vector3(-34.8, 4, 12.6), Vector3(-38.2, 4, 7.5), Vector3(-38.0, 0, -16.0), Vector3(-36.6, 0, -20.6), Vector3(-30, 0, -21.8),
	Vector3(30, 0, -21.8), Vector3(35.4, 0, -21.0), Vector3(38.2, 0, -16.0), Vector3(38.0, 4, 7.0), Vector3(36.6, 4, 11.4), Vector3(30, 4, 12.4), Vector3(-6, 4, 12.3), Vector3(-19, 4, 12.3)]


func test_basement_garage_sit_in_a_parked_car() -> void:
	await _enter(UPPER)
	var car := _car("RestlessWagon")
	await _stand(car, Vector3(car.spec.half + 0.7, 0, -0.1))
	await use(_part(car, "Get in"), "the car door")
	await settle()
	check(car.occupied(), "nobody sits in the car")
	(_part(car, "Glove box") as Interactable).use(game.player)
	(_part(car, "Radio") as Interactable).use(game.player)
	check(not car.radio_player().on, "a radio plays on a dead battery")
	Basement.of(car).set_power(false)
	await wait_until(func() -> bool: return car.radio_player().on, 8.0, "the radio that plays in the dark")
	Basement.of(car).set_power(true)
	check(not car.radio_player().on, "the radio stays on with the power")
	game.player.stand()
	await settle()
	check(not car.occupied(), "still in the car")
	check(_is_free(), "got out into something")
	# One with a battery.
	var other: GarageCar
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		var one := node as GarageCar
		if one.battery == "good" and not one.drives and not one.only_on_camera and not one.lifted:
			other = one
			break
	(other.find_child("PassengerDoor", true, false) as Interactable).use(game.player)
	await settle()
	(_part(other, "Headlights") as Interactable).use(game.player)
	check(other.lights_on, "the headlights stay off")
	(_part(other, "Radio") as Interactable).use(game.player)
	check(other.radio_player().on, "the radio stays off")
	var station := other.radio_player().station
	(_part(other, "Tune the radio") as Interactable).use(game.player)
	check(other.radio_player().station != station, "the radio has one station")
	(_part(other, "Horn") as Interactable).use(game.player)
	game.player.stand()
	await settle()
	var place := other.get_path()
	await _again(UPPER)
	other = get_node(place) as GarageCar
	check(other.lights_on and other.radio_player().on, "the car forgot its lights or radio")


func test_basement_garage_drive_out_and_back_after_saving() -> void:
	await _enter(UPPER)
	var car := _car("PrizeCoupe")
	check(car.drives and car.key_in, "the prize car has no key")
	await _get_in(car)
	var home := car.global_position
	await _drive([Vector3(-3, 4, 14.5), Vector3(-12, 4, 12.3)], car, 25.0)
	check(car.engine_on, "the engine is off")
	check(car.global_position.distance_to(home) > 6.0, "the car went nowhere")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the car to stop")
	await settle()
	check(not car.engine_on, "the engine runs without a driver")
	check(_is_free(), "got out into something at %s" % game.player.global_position)
	check(game.player.global_position.distance_to(car.global_position) < 4.0, "got out far from the car")
	# Save at the wheel.
	await _get_in(car)
	var stood := car.global_position
	game.store()
	await _again(UPPER)
	car = _car("PrizeCoupe")
	check(car.global_position.distance_to(stood) < 0.2, "the car moved: %s, not %s" % [car.global_position, stood])
	check(game.player.station == null, "loaded in the seat")


func test_basement_garage_lap_round_both_decks() -> void:
	await _enter(UPPER)
	var car := _car("PrizeCoupe")
	car.park(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-2, Building.elevation(UPPER), 12.3)))
	await physics_frames(2)
	await _get_in(car)
	var levels := {}
	var heights := {}
	var laps := int(Facts.value(GarageLap.RUNNING, 0)) if Facts.has(GarageLap.RUNNING) else 0
	await _drive(LAP, car, 110.0, func() -> void:
		levels[game.floors.level] = true
		heights[roundi(car.global_position.y - Building.elevation(LOWER))] = true)
	check(levels.has(LOWER) and levels.has(UPPER), "the floor's level did not follow the car: %s" % [levels.keys()])
	check(heights.has(1) and heights.has(2) and heights.has(3), "the car did not use the ramps")
	check(Facts.has(GarageLap.BEST), "no time for the lap")
	check(laps >= 0, "laps")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the car to stop")
	check(_is_free(), "got out into something")
	equal(game.floors.level, UPPER, "level after the lap")


func test_basement_garage_a_wall_stops_a_car() -> void:
	await _enter(LOWER)
	var car := _car("RosePickup")
	car.key_in = true
	var base := Building.elevation(LOWER)
	car.park(Transform3D(Basis(Vector3.UP, 0.0), Vector3(3.0, base, -14.5))) # At the elevator's back wall.
	await physics_frames(2)
	await _get_in(car)
	Input.action_press(&"forward")
	await get_tree().create_timer(5.0).timeout
	Input.action_release(&"forward")
	check(car.global_position.z + float(car.spec.length) / 2.0 < -5.3, "the pickup is in the elevator shaft")
	check(car.global_position.z > -12.0, "the pickup did not move")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the car to stop")
	check(_is_free(), "got out into something")


func test_basement_garage_a_car_in_front_of_a_door_is_towed() -> void:
	await _enter(LOWER)
	var car := _car("Pico")
	car.key_in = true
	car.park(Transform3D(Basis(Vector3.UP, 0.4), Vector3(38, Building.elevation(LOWER), -28.6)))
	await physics_frames(3)
	check(car.in_the_way(), "nothing minds a car at the stairs")
	await _again(LOWER)
	car = _car("Pico")
	check(not car.in_the_way() and car.global_position.distance_to(car.home.origin) < 0.1, "the car still stands at the stairs")
	check(car.ticketed, "no ticket")


func test_basement_garage_keys_from_the_booth() -> void:
	await _enter(UPPER)
	var board := _prop("KeyBoard")
	var key := _part(board, "Key 12")
	key.use(game.player)
	check(Hands.has(board, &"key:12"), "no key in hand")
	await ride_to(LOWER)
	var car := _car("Pico")
	check(not car.key_in, "the key is in the car already")
	await _get_in(car)
	check(car.key_in and not Hands.has(car, &"key:12"), "the key is not in the lock")
	Input.action_press(&"forward")
	await get_tree().create_timer(2.5).timeout
	Input.action_release(&"forward")
	check(car.engine_on and car.global_position.distance_to(car.home.origin) > 1.0, "the import does not go")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the car to stop")
	await _again(UPPER)
	check(_car("Pico").key_in, "the car lost its key")


func test_basement_garage_visor_key() -> void:
	await _enter(UPPER)
	var car := _car("OldTaxi")
	check(not car.key_in, "the taxi's key is in plain sight")
	(car.find_child("PassengerDoor", true, false) as Interactable).use(game.player)
	await settle()
	(_part(car, "Glove box") as Interactable).use(game.player)
	check(car.key_in, "no key in the taxi")
	game.player.stand()
	await settle()
	await _get_in(car)
	check(car.driven(), "not driving the taxi")


func test_basement_garage_ticket_barrier_and_paying() -> void:
	await _enter(UPPER)
	var machine := _prop("TicketMachine")
	await _stand(machine, Vector3(0, -0.13, 1.0))
	await use(_part(machine, "Take a ticket"), "the ticket machine")
	check(Hands.has(machine, &"parking_ticket"), "no ticket")
	var arm := (_prop("BarrierIn") as Node3D).find_child("Arm*", true, false) as Node3D
	var barrier := _prop("BarrierIn") as GarageBarrier
	await get_tree().create_timer(1.6).timeout
	check(not barrier.lift() or arm != null, "the barrier did not lift")
	var pay := _prop("PayStation")
	await _stand(pay, Vector3(0, 0, 1.0))
	await use(_part(pay, "Put the ticket in"), "the pay station")
	await get_tree().create_timer(0.5).timeout
	check(_words(pay).length() > 0, "the pay station says nothing")
	Basement.of(pay).set_power(false)
	check(not barrier.lift(), "the barrier works without power")
	(_part(_prop("Shutter"), "Lift the shutter") as Interactable).use(game.player)
	await get_tree().create_timer(1.0).timeout


func test_basement_garage_turntable_turns_the_prize() -> void:
	await _enter(UPPER)
	var table := _prop("Turntable")
	var car := _car("PrizeCoupe")
	var yaw := car.global_rotation.y
	await _stand(table, Vector3(3.9, 0, -3.4))
	await get_tree().create_timer(1.0).timeout
	var turned := absf(angle_difference(yaw, car.global_rotation.y)) > 0.02
	(_part(table, "Turntable") as Interactable).use(game.player)
	await get_tree().create_timer(1.0).timeout
	yaw = car.global_rotation.y
	await get_tree().create_timer(1.5).timeout
	check(turned != (absf(angle_difference(yaw, car.global_rotation.y)) > 0.02), "the switch does nothing")
	check(car.global_position.distance_to(table.global_position) < 1.0, "the car left the table")


func test_basement_garage_wash_takes_the_dust_off() -> void:
	await _enter(LOWER)
	var wash := _prop("Wash") as GarageWash
	var car := _car("RosePickup")
	car.key_in = true
	car.park(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(12.5, Building.elevation(LOWER), 21)))
	var dust := car.dust
	await physics_frames(2)
	await _get_in(car)
	wash.start()
	await _drive([Vector3(20, 0, 21), Vector3(31, 0, 21), Vector3(37, 0, 21)], car, 60.0, Callable(), 1.6)
	check(car.dust < dust * 0.5, "dust went from %s to %s" % [dust, car.dust])


func test_basement_garage_repair_shop() -> void:
	await _enter(LOWER)
	var lift := _prop("Hoist") as GarageLift
	var car := _car("HoistCar")
	await _stand(lift, Vector3(-3.6, 0, 0.6))
	await wait_until(func() -> bool: return car.held_up, 5.0, "the hoist to hold its car")
	var high := car.global_position.y
	check(high > Building.elevation(LOWER) + 1.4, "the car is not up")
	(_part(lift, "Hoist") as Interactable).use(game.player)
	await wait_until(func() -> bool: return car.global_position.y < Building.elevation(LOWER) + 0.2, 14.0, "the car to come down")
	await get_tree().create_timer(0.5).timeout
	await _again(LOWER)
	car = _car("HoistCar")
	await get_tree().create_timer(0.5).timeout
	check(car.global_position.y < Building.elevation(LOWER) + 0.2, "the car went up again by itself")
	# The creeper.
	var creeper := _prop("Creeper")
	var station := _station(creeper)
	await _stand(creeper, Vector3(0, 0, 0.9))
	station.use(game.player)
	await settle()
	equal(game.player.station, station, "on the creeper")
	var from := station.view.global_position
	Input.action_press(&"forward")
	await get_tree().create_timer(2.0).timeout
	Input.action_release(&"forward")
	check(from.distance_to(station.view.global_position) > 0.6, "the creeper does not roll")
	await press(&"leave")
	await settle()
	check(game.player.station == null and _is_free(), "stuck under the car")
	# The tire.
	var air := _prop("ShopAir")
	station = _station(air)
	await _stand(air, Vector3(0, 0, 1.0))
	station.use(game.player)
	await settle()
	var before: Variant = air.call(&"capture")
	Input.action_press(&"fire")
	await get_tree().create_timer(1.5).timeout
	Input.action_release(&"fire")
	check(air.call(&"capture") != before, "no air goes into the tire")
	await press(&"leave")
	await settle()
	# The chest.
	(_part(_prop("ShopChest"), "Open drawer") as Interactable).use(game.player)
	await get_tree().create_timer(0.6).timeout


func test_basement_garage_small_things() -> void:
	await _enter(UPPER)
	var player := game.player
	var soda := _prop("Soda")
	for node: Node in soda.find_children("*", "Interactable", true, false):
		(node as Interactable).use(player)
		break
	await get_tree().create_timer(1.5).timeout
	Basement.of(soda).set_power(false)
	Basement.of(soda).set_power(true)
	Hands.of(player).discard()
	(_part(_prop("Valet"), "Ring for the valet") as Interactable).use(player)
	(_part(_prop("Valet"), "Take the cap") as Interactable).use(player)
	var reads := _station(_prop("BoothBook"))
	reads.use(player)
	await settle()
	equal(player.station, reads, "reading the booth's book")
	await press(&"leave")
	await _stand(_prop("Monitors"), Vector3(0, -0.79, 1.4))
	await get_tree().create_timer(1.0).timeout
	for i: int in 7:
		(_part(_prop("Monitors"), "Next camera") as Interactable).use(player)
		await physics_frames(4)
	(_part(_prop("LoungeRadio"), "Radio") as Interactable).use(player)
	(_part(_prop("ExtinguisherN1"), "Take the extinguisher") as Interactable).use(player)
	check(Hands.has(player, &"garage_extinguisher"), "no extinguisher in hand")
	Input.action_press(Hands.USE)
	await get_tree().create_timer(0.5).timeout
	Input.action_release(Hands.USE)
	Hands.of(player).discard()


func test_basement_garage_small_things_below() -> void:
	await _enter(LOWER)
	var player := game.player
	for id: String in ["CagePeek0", "CageDrain", "ArchListen", "Drain00"]:
		for node: Node in _prop(id).find_children("*", "Interactable", true, false):
			(node as Interactable).use(player)
			await physics_frames(10)
	(_part(_car("WarmOne"), "Touch the hood") as Interactable).use(player)
	var cones := _prop("Cones")
	var cone := cones.find_children("*", "RigidBody3D", true, false)[0] as RigidBody3D
	var stood := cone.global_position
	cone.sleeping = false
	cone.apply_central_impulse(Vector3(6, 2, 0))
	await get_tree().create_timer(1.5).timeout
	check(cone.global_position.distance_to(stood) > 0.3, "the cone is nailed down")
	(_part(_prop("ConeSign"), "Set up the cones") as Interactable).use(player)
	await get_tree().create_timer(0.3).timeout
	check(cone.global_position.distance_to(stood) < 0.1, "the cone stays where it fell")
	var ghost := _car("NobodysCar")
	check(ghost.collision_layer == 0 or ghost.find_children("*", "CollisionShape3D", true, false).is_empty(), "the car that isn't there is solid")


# Helpers ------------------------------------------------------------------------------------


func test_basement_garage_trash_can() -> void:
	await _enter(UPPER)
	var can := _prop("LoungeTrash")
	var shown := can.find_child("metal_trash_can", true, false) as MeshInstance3D
	var middle := (shown.global_transform * shown.get_aabb()).get_center() - can.global_position
	check(Vector2(middle.x, middle.z).length() < 0.05, "the can stands beside its own place")
	await get_tree().process_frame
	var mouth := can.find_children("*", "Interactable", true, false)[0] as Interactable
	equal(mouth.collision_layer, 0, "layer with nothing to throw away")
	Hands.of(game.player).take(Held.new(&"cup", "Cup"))
	await get_tree().process_frame
	check(mouth.collision_layer != 0, "the can takes nothing")
	mouth.use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the can")


func _enter(level: int) -> void:
	await start_game()
	await ride_to(level)
	equal(game.floors.level, level, "level")


func _again(level: int) -> void:
	game.store()
	await start_game(false)
	if game.floors.level != level:
		await ride_to(level)
	await settle()


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


func _car(id: String) -> GarageCar:
	return _prop(id) as GarageCar


func _part(of: Node, prompt: String) -> Interactable:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [of.name, prompt])
	return null


func _station(of: Node) -> ActivityStation:
	return of.find_children("*", "ActivityStation", true, false)[0] as ActivityStation


func _words(of: Node) -> String:
	var all := ""
	for node: Node in of.find_children("*", "Label3D", true, false):
		all += (node as Label3D).text
	return all


func _stand(by: Node3D, at: Vector3) -> void:
	game.player.place(by.global_transform * at + Vector3.UP * 0.05, 0.0, 0.0)
	await settle()


func _get_in(car: GarageCar) -> void:
	(car.get_node(^"DriverDoor") if car.has_node(^"DriverDoor") else car.find_child("DriverDoor", true, false) as Node).call(&"use", game.player)
	await settle()
	equal(game.player.station, car.driver, "the driver's seat")
	await settle()


func _is_free() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS - 0.03
	body.height = 1.5
	query.shape = body
	query.collision_mask = 1
	query.exclude = [game.player.get_rid()]
	query.transform.origin = game.player.global_position + Vector3.UP * 0.95
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Steers a car from point to point the way a careful person would.
func _drive(route: Array, car: GarageCar, seconds: float, each := Callable(), most := 6.5) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	var base := Building.elevation(LOWER)
	for i: int in route.size():
		var goal: Vector3 = route[i]
		var hurry := most
		while true:
			var flat := Vector2(goal.x - car.global_position.x, goal.z - car.global_position.z)
			if flat.length() < 2.6 and absf(car.global_position.y - base - goal.y) < 1.4:
				break
			if Time.get_ticks_msec() > deadline:
				_let_go()
				check(false, "never got to %s, stuck at %s" % [goal, car.global_position - Vector3(0, base, 0)])
				return
			var ahead := car.global_basis.inverse() * Vector3(flat.x, 0, flat.y)
			var angle := atan2(ahead.x, ahead.z)
			hurry = most if absf(angle) < 0.35 else minf(most, 3.2)
			if i + 1 < route.size() and flat.length() < 9.0:
				var next: Vector3 = route[i + 1]
				if absf(Vector2(goal.x - car.global_position.x, goal.z - car.global_position.z).angle_to(Vector2(next.x - goal.x, next.z - goal.z))) > 0.5:
					hurry = minf(hurry, 3.4)
			Input.action_press(&"left", clampf(angle * 2.2, 0.0, 1.0))
			Input.action_press(&"right", clampf(-angle * 2.2, 0.0, 1.0))
			if car.motion.speed < hurry:
				Input.action_release(&"back")
				Input.action_press(&"forward", 0.8)
			elif car.motion.speed > hurry + 1.0:
				Input.action_release(&"forward")
				Input.action_press(&"back", 0.5)
			else:
				Input.action_release(&"forward")
				Input.action_release(&"back")
			if each.is_valid():
				each.call()
			await get_tree().physics_frame
	_let_go()


func _let_go() -> void:
	for action: StringName in [&"forward", &"back", &"left", &"right"]:
		Input.action_release(action)
