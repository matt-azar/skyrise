extends TestSuite
## The rest stop on levels 72 and 73.

const PROPS := "Generated/Props/"
const LEVEL := 72


func test_reststop_road_comes_back() -> void:
	await _start()
	var stop := RestStop.of(game.floors.floor_root)
	var player := game.player
	for way: float in [1.0, -1.0]:
		var laps := stop.laps
		player.place(_spot(way * 8.0, 0.02, 12.0), -way * PI / 2.0, 0.0)
		await physics_frames(3)
		check(stop.lost < 0.2, "lost at the pumps")
		Input.action_press(&"forward")
		Input.action_press(&"sprint")
		var farthest := 0.0
		var deepest := 0.0
		var deadline := Time.get_ticks_msec() + 45000
		while stop.laps == laps and Time.get_ticks_msec() < deadline:
			await get_tree().physics_frame
			farthest = maxf(farthest, absf(player.global_position.x))
			deepest = maxf(deepest, stop.lost)
		equal(stop.laps, laps + 1, "laps walking %s" % ("east" if way > 0.0 else "west"))
		check(farthest < 18.6, "walked to %.1f" % farthest)
		check(deepest > 0.99, "the fog never closed in")
		check(signf(player.global_position.x) == -way, "came back on the same side")
		await wait_until(func() -> bool: return absf(player.global_position.x) < 6.0, 15.0, "the pumps to come back")
		Input.action_release(&"forward")
		Input.action_release(&"sprint")
		check(absf(player.global_position.z - 12.0) < 0.3 and absf(player.global_position.y - _spot(0, 0, 0).y) < 0.1, "wandered off the road")
	# Turning round out there comes straight back, without a lap.
	player.place(_spot(17.0, 0.02, 12.0), PI / 2.0, 0.0)
	await _walk(func() -> bool: return player.global_position.x < 8.0, "walking back")
	equal(stop.laps, 2, "laps after turning round")
	check(stop.lost < 0.05, "the fog stayed")


func test_reststop_night_ends_with_the_floor() -> void:
	await _start()
	var sky := game.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	game.player.place(_spot(0, 0.02, 5))
	await physics_frames(4)
	var ambient := sky.environment.ambient_light_energy
	check(ambient < 0.2, "the night is %.2f bright" % ambient)
	await game.floors.load_floor(30)
	await settle()
	check(sky.environment.ambient_light_energy > 0.5, "the office is dark")
	check(sky.environment.fog_density < 0.05 and not sky.environment.glow_intensity == 0.0, "the office is foggy")


func test_reststop_fuel_and_car() -> void:
	await _start()
	var car := _prop("Car") as RestStopCar
	var pump := _prop("Pump2") as RestStopPump
	var player := game.player
	car.turn_key()
	check(not car.running, "it starts with nothing in it")
	await _stand_at(pump, Vector3(0.5, -0.15, 1.05))
	await use(pump.get(&"_handle") as Interactable, "the nozzle")
	check(pump.lifted and Hands.has(car, "reststop_nozzle"), "no nozzle in hand")
	player.place(_spot(1.0, 0.17, 6.95))
	await physics_frames(3)
	await use(car.get_node("Filler") as Interactable, "the fuel door")
	check(pump.flowing and Hands.carried(car) == null, "nothing flows")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not pump.flowing, 20.0, "the tank to fill")
	Engine.time_scale = 1.0
	check(is_equal_approx(pump.sale, RestStopPump.STOPS_AT), "stopped at %.2f" % pump.sale)
	check(car.tank > 0.95, "tank at %.2f" % car.tank)
	await use(car.get_node("Filler") as Interactable, "the nozzle in the car")
	check(Hands.has(car, "reststop_nozzle"), "the nozzle stayed in the car")
	await _stand_at(pump, Vector3(0.5, -0.15, 1.05))
	await use(pump.get(&"_handle") as Interactable, "the hook")
	check(not pump.lifted and Hands.carried(car) == null, "the nozzle was not hung up")
	# Pay.
	var till := _prop("Till")
	await _stand_at(till, Vector3(0, -0.97, 1.1))
	await use(_first(till, "Pay for gas"), "the register")
	check(Captions.showing(till).contains("7.20"), "the register said: " + Captions.showing(till))
	# Drive nowhere.
	(car.get_node(^"Seat1") as Seat).use(player)
	await get_tree().create_timer(1.0).timeout
	check(player.seat != null, "not sitting in the car")
	await _use_seated(_first(car, "Turn the key"), "the key")
	check(car.running, "it does not start with a full tank")
	await _use_seated(_first(car, "Headlights"), "the headlight knob")
	check(car.headlights, "no headlights")
	await _use_seated(_first(car, "Wipers"), "the wiper knob")
	check(car.wiping, "no wipers")
	await _use_seated(_first(car, "Sound the horn"), "the horn")
	await _use_seated(_first(car, "Open the glove box"), "the glove box")
	await get_tree().create_timer(0.4).timeout
	await _use_seated(car.get(&"_papers") as Interactable, "the papers")
	check(player.station != null, "the papers do not open")
	await press(&"leave")
	await physics_frames(30)
	await _use_seated(car.get(&"_tuner") as Interactable, "the radio")
	check(car.radio.on, "the radio stayed off")
	Input.action_press(&"right")
	var before := car.radio.dial
	await get_tree().create_timer(0.5).timeout
	Input.action_release(&"right")
	check(car.radio.dial > before + 1.0, "the dial does not move")
	await press(&"leave")
	player.stand()
	await physics_frames(3)
	# Everything is kept.
	var dial := car.radio.dial
	await _leave_and_return()
	car = _prop("Car") as RestStopCar
	check(car.tank > 0.95 and car.headlights and car.radio.on, "the car forgot")
	check(is_equal_approx(car.radio.dial, dial), "the dial moved")


func test_reststop_walk_between_pumps() -> void:
	await _start()
	var player := game.player
	var ground := _spot(0, 0, 0).y
	player.place(_spot(2.2, 0.02, 4.2), PI, 0.0)
	await physics_frames(3)
	var high := [0.0]
	await _walk(func() -> bool:
		high[0] = maxf(high[0], player.global_position.y - ground)
		return player.global_position.z > 7.1, "crossing the island")
	check(high[0] > 0.12 and high[0] < 0.25, "stood %.2f high on the island" % high[0])
	player.yaw = PI / 2.0
	await _walk(func() -> bool: return player.global_position.x < 0.0, "getting past the car")
	player.yaw = PI
	await _walk(func() -> bool: return player.global_position.z > 10.0, "coming out behind the car")
	check(absf(player.global_position.y - ground) < 0.05, "not back on the ground")
	# And over the other low edges out here.
	for from: Vector3 in [Vector3(-9.7, 0.02, 5.4), Vector3(-8.0, 0.02, 10.1)]:
		player.place(_spot(from.x, from.y, from.z), 0.0, 0.0)
		await physics_frames(3)
		await _walk(func() -> bool: return player.global_position.z < _spot(0, 0, from.z - 2.0).z, "stepping over the edge at %s" % from)


func test_reststop_hose_is_only_so_long() -> void:
	await _start()
	var pump := _prop("Pump1") as RestStopPump
	await _stand_at(pump, Vector3(0.5, -0.15, 1.05))
	await use(pump.get(&"_handle") as Interactable, "the nozzle")
	game.player.place(_spot(-13.0, 0.02, 6.0))
	await physics_frames(6)
	await get_tree().process_frame
	check(Hands.carried(pump) == null and not pump.lifted, "the hose reached the motel")


func test_reststop_rooms_and_keys() -> void:
	await _start()
	var board := _prop("Keys")
	var player := game.player
	await _stand_at(board, Vector3(0, -1.45, 0.8))
	await use(_first(board, "Take the key to 201"), "the key to 201")
	check(Hands.has(board, "reststop_key:201"), "no key")
	var locked := _prop("Door202") as Door
	player.place(locked.to_global(Vector3(0, 0.02, 1.0)))
	await physics_frames(3)
	await use(locked.get(&"_handle") as Interactable, "202")
	check(not locked.is_open, "202 opened with the wrong key")
	var door := _prop("Door201") as Door
	player.place(door.to_global(Vector3(0, 0.02, 1.0)))
	await physics_frames(3)
	await use(door.get(&"_handle") as Interactable, "201")
	check(door.is_open, "201 stayed locked")
	Hands.of(player).discard()
	await _leave_and_return()
	door = _prop("Door201") as Door
	check(not bool(door.call(&"is_locked")), "201 locked itself")
	# The room.
	var tv := _prop("Tv201")
	await _stand_at(tv, Vector3(0.1, -0.62, 1.0))
	await use(tv.get(&"_power") as Interactable, "the television")
	check(tv.get(&"on") as bool, "the television stayed off")
	for i: int in 4:
		await use(_first(tv, "Change the channel"), "the channel knob")
		await physics_frames(3)
	equal(tv.get(&"channel"), 0, "channel after going round")
	var drapes := _prop("Drapes201")
	await _stand_at(drapes, Vector3(0, -1.5, 1.2))
	await use(drapes.get(&"_handle") as Interactable, "the curtains")
	check(drapes.get(&"drawn") as bool, "the curtains stayed open")
	var stand := _prop("Stand201")
	await _stand_at(stand, Vector3(0.1, 0, 1.0))
	await use(_first(stand, "Open the drawer"), "the drawer")
	await get_tree().create_timer(0.5).timeout
	await use(stand.get(&"_book") as Interactable, "the book")
	check(player.station != null, "the book does not open")
	await press(&"leave")
	await physics_frames(10)
	var bed := _prop("Bed201")
	await _stand_at(bed, Vector3(1.1, 0, 0.3))
	await use(bed.get(&"_station") as Interactable, "the bed")
	Engine.time_scale = 6.0
	await press(&"fire")
	await wait_until(func() -> bool: return player.station == null, 8.0, "waking up")
	Engine.time_scale = 1.0
	equal(RestStop.of(bed).value(&"nights"), 1, "nights slept")


func test_reststop_ice() -> void:
	await _start()
	var bucket := _prop("Bucket101")
	await _stand_at(bucket, Vector3(0.0, -0.63, 1.0))
	await use(bucket.get(&"_spot") as Interactable, "the bucket")
	var machine := _prop("IceMachine")
	await _stand_at(machine, Vector3(0, 0, 1.1))
	var lid := machine.get(&"_handle") as Interactable
	await use(lid, "the ice bin")
	await get_tree().create_timer(0.5).timeout
	await use(lid, "the ice")
	var held := Hands.carried(machine)
	check(held != null and bool(held.data.get("ice", false)), "no ice in the bucket")
	await _stand_at(bucket, Vector3(0.0, -0.63, 1.0))
	await use(bucket.get(&"_spot") as Interactable, "the dresser")
	check(Hands.carried(bucket) == null, "the bucket would not go back")


func test_reststop_quarters() -> void:
	await _start()
	var stop := RestStop.of(game.floors.floor_root)
	var dish := _prop("Quarters")
	await _stand_at(dish, Vector3(0, -0.97, 1.0))
	await use(_first(dish, "Take four quarters"), "the dish")
	await use(_first(dish, "Take four quarters"), "the dish again")
	equal(stop.quarters(), 8, "quarters")
	# A can.
	var machine := _prop("Vending")
	await _stand_at(machine, Vector3(0, 0, 1.3))
	await use(_first(machine, "Can of Plain"), "a button")
	check(String(machine.get(&"tray")).is_empty(), "a can for nothing")
	await use(machine.get(&"_slot") as Interactable, "the slot")
	await use(_first(machine, "Can of Plain"), "the fourth button")
	await wait_until(func() -> bool: return machine.get(&"tray") == "plain", 4.0, "a can")
	await use(machine.get(&"_reach") as Interactable, "the tray")
	check(Hands.has(machine, "reststop_thing:plain"), "no can")
	for i: int in 3:
		await press(&"interact") if Hands.carried(machine) == null else (Hands.carried(machine).on_use as Callable).call(game.player)
	check(Hands.carried(machine) == null, "the can never ends")
	# The telephone.
	var phone := _prop("Payphone")
	await _stand_at(phone, Vector3(0, 0, 0.75))
	await use(phone.get(&"_station") as Interactable, "the telephone")
	await press(&"fire")
	equal(stop.quarters(), 6, "quarters after paying the telephone")
	for digit: String in "7211":
		phone.call(&"dial", digit)
	await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).line == "reststop/phone_time", 9.0, "the time")
	await press(&"leave")
	await physics_frames(3)
	equal(stop.quarters(), 7, "the quarter should come back")
	# The mountains.
	await get_tree().create_timer(0.7).timeout
	var scope := _prop("Telescope")
	await _stand_at(scope, Vector3(0, 0, 0.75))
	await use(scope.get(&"_station") as Interactable, "the telescope")
	await press(&"fire")
	check(float(scope.get(&"left")) > 60.0, "the shutter stayed shut")
	await press(&"leave")
	await _leave_and_return()
	equal(RestStop.of(game.floors.floor_root).quarters(), 6, "quarters after coming back")


func test_reststop_laundry() -> void:
	await _start()
	var stop := RestStop.of(game.floors.floor_root)
	stop.give_quarters(1)
	var dryer := _prop("Dryer5")
	var table := _prop("Folding")
	await _stand_at(dryer, Vector3(0, 0, 1.1))
	await use(dryer.get(&"_handle") as Interactable, "the dryer's door")
	await get_tree().create_timer(0.5).timeout
	await use(dryer.get(&"_handle") as Interactable, "the load")
	check(Hands.has(dryer, "reststop_laundry"), "no laundry")
	await _stand_at(table, Vector3(0, 0, 0.9))
	var top := table.get(&"_handle") as Interactable
	for i: int in 6:
		await use(top, "the table")
	equal(table.get(&"folded"), 5, "pieces folded")
	var washer := _prop("Washer1")
	await _stand_at(washer, Vector3(0, 0, 1.1))
	await use(washer.get(&"_slot") as Interactable, "the washer's slot")
	check(float(washer.get(&"left")) > 40.0, "the washer does not run")
	await _leave_and_return()
	equal(_prop("Folding").get(&"folded"), 5, "pieces folded after coming back")


func test_reststop_store() -> void:
	await _start()
	var player := game.player
	var cooler := _prop("Cooler")
	await _stand_at(cooler, Vector3(0, 0, 1.3))
	await use((cooler.get(&"_handles") as Array)[1] as Interactable, "a glass door")
	await get_tree().create_timer(0.6).timeout
	await use((cooler.get(&"_cans") as Array)[1] as Interactable, "a can")
	check(Hands.has(cooler, "reststop_thing:aqua"), "no can of turquoise")
	Hands.of(player).discard()
	var coffee := _prop("Coffee")
	await _stand_at(coffee, Vector3(0.1, -0.92, 0.85))
	await use(_first(coffee, "Take a cup"), "the cups")
	await use(_first(coffee, "Pour coffee"), "the pot")
	await wait_until(func() -> bool: return int(Hands.carried(coffee).data["left"]) == 4, 6.0, "coffee")
	Hands.of(player).discard()
	var roller := _prop("Roller")
	await _stand_at(roller, Vector3(0, -0.92, 0.85))
	await use(_first(roller, "Take a hot dog"), "the roller")
	check(Hands.has(roller, "reststop_thing:dog"), "no hot dog")
	Hands.of(player).discard()
	var shelf := _prop("ShelfA")
	await _stand_at(shelf, Vector3(-0.5, 0, 1.2))
	await use(_first(shelf, "Take Long Haul Chips"), "the chips")
	check(Hands.has(shelf, "reststop_thing:chips"), "no chips")
	Hands.of(player).discard()
	var bell := _prop("CounterBell")
	await _stand_at(bell, Vector3(0, -0.97, 0.9))
	await use(_first(bell, "Ring the bell"), "the bell")
	await wait_until(func() -> bool: return (bell.get(&"_voice") as Voice).line == "reststop/store_1", 4.0, "an answer")
	var screen := _prop("Cctv")
	await use(_first(screen, "Next camera"), "the monitor")
	equal(screen.get(&"_which"), 1, "camera")


func test_reststop_postcard() -> void:
	await _start()
	var stop := RestStop.of(game.floors.floor_root)
	var rack := _prop("Postcards")
	await _stand_at(rack, Vector3(0, 0, 0.9))
	await use(_first(rack, "Take a postcard of the pumps"), "the rack")
	var ledge := _prop("Ledge")
	await _stand_at(ledge, Vector3(0, 0, 0.85))
	await use(_first(ledge, "Write a postcard"), "the ledge")
	check(game.player.station != null, "nothing to write on")
	for letter: String in "Still here":
		await _type(letter)
	await _key(KEY_ENTER)
	await physics_frames(3)
	equal(Hands.carried(ledge).data["words"], "Still here", "the card")
	var box := _prop("Mailbox")
	await _stand_at(box, Vector3(0, 0, 1.0))
	await use(box.get(&"_handle") as Interactable, "the mailbox")
	check(stop.value(&"posted") != null and Hands.carried(box) == null, "not posted")
	await wait_until(func() -> bool: return stop.value(&"mail") != null, 4.0, "the mail")
	var slot := _prop("Mail201")
	game.player.place(slot.to_global(Vector3(0.1, -1.31, 0.8)))
	await physics_frames(3)
	await use(slot.get(&"_paper") as Interactable, "the card in the pigeonhole")
	check(game.player.station != null, "the card does not open")
	await press(&"leave")
	await _leave_and_return()
	check(RestStop.of(game.floors.floor_root).value(&"mail") != null, "the mail is gone")


func test_reststop_sign_and_register() -> void:
	await _start()
	var stop := RestStop.of(game.floors.floor_root)
	var switches := _prop("SignSwitches")
	await _stand_at(switches, Vector3(0, -1.4, 0.8))
	for handle_: Interactable in switches.get(&"_handles"):
		await use(handle_, "a sign switch")
	equal([stop.value(&"sign_motel"), stop.value(&"sign_vacancy"), stop.value(&"sign_no")], [false, false, true], "the switches")
	var taken := _prop("Front205")
	await wait_until(func() -> bool: return taken.get(&"lit"), 6.0, "every room to be taken")
	var register := _prop("Register")
	await _stand_at(register, Vector3(0, -1.05, 0.95))
	await use(register.get(&"_writing") as Interactable, "the register")
	for letter: String in "Pat":
		await _type(letter)
	await _key(KEY_ENTER)
	equal(register.get(&"signed_name"), "Pat", "the name")
	var front := _prop("Front204")
	game.player.place(front.to_global(Vector3(-0.9, 0.02, 0.9)))
	await physics_frames(3)
	check(front.get(&"lit") as bool, "204 is dark")
	await use(_first(front, "Knock"), "204")
	await wait_until(func() -> bool: return not front.get(&"lit"), 3.0, "the television to go off")
	await _leave_and_return()
	equal(_prop("Register").get(&"signed_name"), "Pat", "the name after coming back")
	equal(RestStop.of(game.floors.floor_root).value(&"sign_no"), true, "NO after coming back")


func test_reststop_truck_stays_behind_the_building() -> void:
	await _start()
	var night := _prop("Distance")
	game.player.place(_spot(0, 0.02, 8))
	await get_tree().create_timer(0.3).timeout
	check((night.call(&"truck_at") as Vector3).z < -10.0, "the truck is out front")
	Engine.time_scale = 5.0
	game.player.place(_spot(-13, 0.02, -8))
	await wait_until(func() -> bool: return (night.call(&"truck_at") as Vector3).z > 10.0, 10.0, "the truck to be out front instead")
	# Crickets hush for steps and start again.
	Engine.time_scale = 1.0
	game.player.place(_spot(-13, 0.02, -8.5), 0.0, 0.0)
	await physics_frames(3)
	await _walk(func() -> bool: return not night.call(&"is_singing", 1), "the cricket to hear")
	Engine.time_scale = 5.0
	await wait_until(func() -> bool: return night.call(&"is_singing", 1), 5.0, "the cricket to start again")
	Engine.time_scale = 1.0


func test_reststop_pool_light() -> void:
	await _start()
	var pool := _prop("Pool")
	await _stand_at(pool, Vector3(4.9, 0, 4.2))
	await use(pool.get(&"_handle") as Interactable, "the pool light")
	check(not pool.get(&"on"), "the pool stayed lit")
	await _leave_and_return()
	check(not _prop("Pool").get(&"on"), "the pool lit itself")


func _start() -> void:
	Engine.time_scale = 1.0
	await start_on(LEVEL)
	await settle()


func _leave_and_return() -> void:
	await game.floors.load_floor(30)
	await settle()
	await game.floors.load_floor(LEVEL)
	await settle()


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null(PROPS + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


## Stands in front of a prop, `at` counted from its origin, on the ground there.
func _stand_at(prop: Node3D, at: Vector3) -> void:
	await wait_until(func() -> bool: return game.player.station == null and game.player._station_blend == 0.0, 2.0, "the camera to come back")
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(4)


func _spot(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, Building.elevation(LEVEL) + y, z)


func _use_seated(thing: Interactable, what: String) -> void:
	var player := game.player
	var way := (thing.global_position - player.seat.eye()).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await get_tree().create_timer(0.7).timeout # The camera may still be on its way back.
	equal(player.target, thing, "looking at " + what)
	await press(&"interact")


## The first thing in a prop with this prompt.
func _first(prop: Node3D, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [prop.name, prompt])
	return null


func _walk(until: Callable, what: String) -> void:
	Input.action_press(&"forward")
	await wait_until(until, 15.0, what)
	Input.action_release(&"forward")


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _type(letter: String) -> void:
	var event := InputEventKey.new()
	event.keycode = letter.to_upper().unicode_at(0) as Key
	event.unicode = letter.unicode_at(0)
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
