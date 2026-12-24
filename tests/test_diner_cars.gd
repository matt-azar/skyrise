extends TestSuite
## The cars at the Comet Drive-In: sitting in them, what works inside, and the convertible
## that drives round the lot.

const LEVEL := 57
const HOME := Vector3(-11.3, 0, -2.7)
const TAKEN: Array[int] = [1, 3, 4, 6, 9, 10]

var _heard: Array = []


func test_diner_cars_stand_where_the_plan_says() -> void:
	await _enter()
	var spaces: Array[int] = []
	for node: Node in get_tree().get_nodes_in_group(DinerCar.CARS):
		var car := node as DinerCar
		spaces.append(car.space)
		var window := car.window()
		check(window.is_inside_tree() and window.global_position.x < car.global_position.x - 0.6, "space %d: the window is not on the driver's side" % car.space)
		check(window.global_position.y > 0.85 + _ground() and window.global_position.y < 1.4 + _ground(), "space %d: the window is at %s" % [car.space, window.global_position])
		check(car.global_basis.z.y > 0.02, "space %d: the car does not look up at the screen" % car.space)
		check(not car.model in ["fins", "wagon", "pickup", "boxy", "taxi", "coupe", "van", "pico"], "a car from after 1957")
	spaces.sort()
	equal(spaces, TAKEN, "taken spaces")


func test_diner_cars_sit_and_use_everything() -> void:
	await _enter()
	_listen()
	var car := _car(6)
	await _stand_by(car, 1.0)
	await use(_part(car, "Get in"), "the car door")
	await settle()
	check(car.occupied(), "nobody sits in the car")
	_part(car, "Horn").use(game.player)
	check(_told(&"horn", 6), "nobody heard the horn")
	_part(car, "Headlights").use(game.player)
	check(car.lights_on and _told(&"lights", 6), "the lights are off")
	check((car.get(&"_beam") as SpotLight3D).visible and not (car.get(&"_beam") as SpotLight3D).shadow_enabled, "no beam, or a costly one")
	_part(car, "Glove box").use(game.player)
	await wait_until(func() -> bool: return (car.get(&"_glove_lid") as Node3D).rotation.x > 1.5, 2.0, "the glove box to open")
	_part(car, "Ignition" if not car.key_in else "Turn the key").use(game.player)
	_part(car, "Baby shoe").use(game.player)
	check(not Captions.showing(car).is_empty(), "nothing to say about the shoe")
	_part(car, "Radio").use(game.player)
	check(car.radio_player().on, "the radio stays off")
	car.radio_player().station = DinerCar.NEWS - 1
	_part(car, "Tune the radio").use(game.player)
	check(Captions.showing(car).contains("Ten twenty-six"), "no news on the news: " + Captions.showing(car))
	for i: int in DinerCar.EVENING.size():
		_part(car, "Tune the radio").use(game.player)
	(car.find_child("SlideOver2", true, false) as Interactable).use(game.player)
	await settle()
	check(game.player.seat != null and game.player.seat.global_position.x > car.global_position.x, "still behind the wheel")
	game.player.stand()
	await settle()
	check(not car.occupied(), "still in the car")
	check(car.lights_on and not (car.get(&"_beam") as SpotLight3D).visible, "an empty car throws a beam")
	(car.find_child("RearDoor1", true, false) as Interactable).use(game.player)
	await settle()
	check(game.player.seat != null and game.player.seat.global_position.z > car.global_position.z + 0.6, "not in the back seat")
	game.player.stand()
	await settle()
	var kept: Variant = JSON.parse_string(JSON.stringify(car.capture()))
	car.toggle_lights()
	car.radio_player().switch(false)
	car.restore(kept)
	check(car.lights_on and car.radio_player().on, "the car forgot its lights or radio")


func test_diner_cars_the_whole_screen_is_in_view() -> void:
	await _enter()
	var car := _car(3)
	car.call(&"_get_in", game.player, 0)
	await get_tree().create_timer(1.0).timeout
	var eye := game.player.camera.global_position
	var front: Array = car.spec.dash
	for corner: Vector2 in [Vector2(-15.3, 1.35), Vector2(-7.3, 1.35), Vector2(-15.3, 7.35), Vector2(-7.3, 7.35)]:
		var to := Vector3(corner.x, corner.y + _ground(), -15.0)
		# Where the look at that corner crosses the top of the windshield, in the car's own space.
		var from := car.to_local(eye)
		var way := car.to_local(to) - from
		var at := from + way * ((0.72 - from.z) / way.z)
		check(at.y > 1.29, "the windshield's frame hides the corner %s: %s" % [corner, at])
	check(not front.is_empty(), "no dashboard")
	game.player.stand()
	await settle()


func test_diner_cars_top_goes_up_and_stays_up() -> void:
	await _enter()
	var car := _car(3)
	car.call(&"_get_in", game.player, 0)
	await settle()
	_part(car, "Raise the top").use(game.player)
	check(car.top.is_moving(), "the top does not move")
	await wait_until(func() -> bool: return not car.top.is_moving(), 8.0, "the top")
	check(car.top.raised and car.top.get_aabb().end.y > 1.45, "the top is not up")
	var kept: Variant = JSON.parse_string(JSON.stringify(car.capture()))
	_part(car, "Lower the top").use(game.player)
	await wait_until(func() -> bool: return not car.top.is_moving(), 8.0, "the top")
	check(car.top.get_aabb().end.y < 1.12, "the top is not folded: %s" % car.top.get_aabb())
	car.restore(kept)
	check(car.top.raised, "the top was forgotten")
	game.player.stand()
	await settle()


func test_diner_cars_round_the_lot_and_home() -> void:
	await _enter()
	var car := _car(3)
	car.call(&"_get_in", game.player, 0)
	await settle()
	_part(car, "Turn the key").use(game.player)
	await settle()
	equal(game.player.station, car.driver, "behind the wheel")
	var fastest := [0.0]
	var note := func() -> void: fastest[0] = maxf(fastest[0], absf(car.motion.speed))
	# Out of space 3, down through space 5, along the middle lane and into space 3 again.
	await _drive([Vector3(-11.3, 0, -6.2), Vector3(-10.8, 0, -8.2), Vector3(-9.2, 0, -9.4), Vector3(-7.0, 0, -9.0), Vector3(-5.4, 0, -7.4), Vector3(-4.9, 0, -5.0), Vector3(-4.9, 0, -2.6)], car, 60.0, note)
	check(car.global_position.distance_to(HOME + Vector3.UP * _ground()) > 4.5, "the car went nowhere: %s" % car.global_position)
	await _drive([Vector3(-5.0, 0, -0.6), Vector3(-6.2, 0, 1.2), Vector3(-8.0, 0, 1.9), Vector3(-10.2, 0, 1.2), Vector3(-11.2, 0, -1.0), Vector3(-11.3, 0, -3.4)], car, 60.0, note)
	check(car.is_well_parked(), "the way back into the space is too tight: %s" % car.global_position)
	check(fastest[0] > 1.5 and fastest[0] <= 4.5, "speed: %s" % fastest[0])
	await wait_until(func() -> bool:
		_push(&"back", 1.0 if car.motion.speed > 0.4 else 0.0)
		return absf(car.motion.speed) < 0.4, 5.0, "the brakes")
	Input.action_release(&"back")
	car.park(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-8.5, _ground(), 1.9)))
	# Straight at the posts of the forecourt, which hold.
	Input.action_press(&"forward")
	await get_tree().create_timer(6.0).timeout
	Input.action_release(&"forward")
	check(car.global_position.x + 0.5 < -2.0, "the car is in the forecourt: %s" % car.global_position)
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the car to stop")
	await settle()
	check(not car.is_well_parked(), "parked across a lane counts as parked")
	# It finds its way home once nobody looks.
	var pat := _part(car, "Pat the fender. It knows the way home.")
	check(pat.enabled, "nothing sends it home")
	pat.use(game.player)
	game.player.place(Vector3(1.0, _ground() + 0.05, 8.0), -PI / 2.0, 0.0)
	await wait_until(func() -> bool: return car.global_position.distance_to(car.home.origin) < 0.1, 10.0, "the car to go home")
	check(car.is_well_parked() and not pat.enabled, "home is not home")
	# The key turns the engine off and leaves the driver in the seat.
	car.call(&"_get_in", game.player, 0)
	await settle()
	_part(car, "Turn the key").use(game.player)
	await wait_until(func() -> bool: return car.engine_on, 3.0, "the engine")
	_part(car, "Turn the key").use(game.player)
	await settle()
	check(not car.engine_on and game.player.station == null and game.player.seat != null, "thrown out of the car")
	check(car.capture().get("at") == null, "it would not be home after a visit")
	game.player.stand()
	await settle()


func test_diner_cars_empty_ones_stir() -> void:
	await _enter()
	var car := _car(10)
	var arm := (car.get(&"_wipers") as Array)[0] as Node3D
	var before := arm.rotation.z
	car.move_wipers()
	check(not is_equal_approx(before, arm.rotation.z), "the wiper is stuck")
	car.steam_up(true)
	check((car.get(&"_steam") as Node3D).visible, "the window is clear")
	for i: int in 12:
		car.call(&"_stir")


# Helpers --------------------------------------------------------------------------------------


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	game.player.place(Vector3(0, _ground() + 0.05, 4.0), 0.0, 0.0)
	await settle()


func _ground() -> float:
	return Building.elevation(LEVEL)


func _car(space: int) -> DinerCar:
	for node: Node in get_tree().get_nodes_in_group(DinerCar.CARS):
		if (node as DinerCar).space == space:
			return node as DinerCar
	check(false, "no car in space %d" % space)
	return null


func _part(of: Node, prompt: String) -> Interactable:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [of.name, prompt])
	return null


func _listen() -> void:
	_heard.clear()
	Diner.of(game.player).news.connect(func(what: StringName, about: Dictionary) -> void: _heard.append([what, about]))


func _told(what: StringName, space: int) -> bool:
	return _heard.any(func(one: Array) -> bool: return one[0] == what and int((one[1] as Dictionary).get("space", 0)) == space)


func _stand_by(car: DinerCar, away: float) -> void:
	game.player.place(car.global_transform * Vector3(float(car.spec.half) + away * 0.6, 0.1, 0.3), 0.0, 0.0)
	await settle()


## Steers from point to point the way a careful person would.
func _drive(route: Array, car: DinerCar, seconds: float, each: Callable) -> void:
	var deadline := get_tree().create_timer(seconds)
	for i: int in route.size():
		var goal: Vector3 = route[i]
		while true:
			var to := car.global_basis.inverse() * (goal + Vector3.UP * _ground() - car.global_position)
			to.y = 0.0
			if to.length() < 1.1 or (to.length() < 2.2 and to.z < 0.0):
				break
			if deadline.time_left <= 0.0:
				check(false, "never got to %s, stuck at %s, facing %d" % [goal, car.global_position, rad_to_deg(car.global_rotation.y)])
				_let_go()
				return
			var turn := clampf(atan2(to.x, to.z) * 2.2, -1.0, 1.0)
			_push(&"left", maxf(turn, 0.0))
			_push(&"right", maxf(-turn, 0.0))
			_push(&"forward", 1.0 if absf(car.motion.speed) < 2.4 else 0.0)
			each.call()
			await get_tree().physics_frame
	_let_go()


func _push(action: StringName, amount: float) -> void:
	if amount > 0.02:
		Input.action_press(action, amount)
	else:
		Input.action_release(action)


func _let_go() -> void:
	for action: StringName in [&"left", &"right", &"forward"]:
		Input.action_release(action)
