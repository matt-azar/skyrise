extends TestSuite
## What there is to do with a car on the lower deck, and with a tire: the lap through
## the wash and the cones, the drums that fly off, and the alley of pails.

const UPPER := -1
const LOWER := -2
const LAP: Array[Vector3] = [Vector3(5.0, 0, 29.0), Vector3(2.8, 0, 25.4), Vector3(6.0, 0, 21.3), Vector3(12, 0, 21), Vector3(30, 0, 21), Vector3(35.4, 0, 21.6), Vector3(37.6, 0, 25.4), Vector3(34.0, 0, 29.4), Vector3(27.5, 0, 29.6), Vector3(18, 0, 29.6), Vector3(9, 0, 29.6), Vector3(5.0, 0, 29.4)]


func test_basement_garage_play_a_lap_of_the_course() -> void:
	await _enter(LOWER)
	var car := _car("Pico")
	car.key_in = true
	car.park(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(10.6, Building.elevation(LOWER), 29.6)))
	await physics_frames(2)
	var course := _prop("Course") as GarageCourse
	var times: Array[float] = []
	course.lapped.connect(func(seconds: float) -> void: times.append(seconds))
	await _get_in(car)
	var before: float = Facts.value(GarageCourse.BEST, 0.0)
	await _drive(LAP, car, 60.0)
	equal(times.size(), 1, "laps counted")
	print("lap in %s, %d cones down" % [times, (_prop("Cones") as GarageCones).fallen()])
	check(times.size() == 1 and times[0] > 8.0 and times[0] < 45.0, "a lap of %s" % [times])
	check(before > 0.0 or is_equal_approx(float(Facts.value(GarageCourse.BEST, 0.0)), times[0]), "the best time was not kept")
	check(course._yours.text.contains(":"), "no time on the board")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the car to stop")
	await physics_frames(3)
	check(not course.going, "the clock runs without a driver")
	check(_is_free(), "got out into something")


## Whoever follows the yellow paint drives a whole lap, and hits nothing on the way.
func test_basement_garage_play_the_painted_way_is_a_lap() -> void:
	await _enter(LOWER)
	var car := _car("Pico")
	car.key_in = true
	car.park(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(10.6, Building.elevation(LOWER), 29.6)))
	await physics_frames(2)
	var course := _prop("Course") as GarageCourse
	check(course.get_node_or_null(^"Way") != null, "nothing is painted")
	var times: Array[float] = []
	course.lapped.connect(func(seconds: float) -> void: times.append(seconds))
	await _get_in(car)
	var route: Array[Vector3] = []
	for way: PackedVector2Array in GarageCourse.ways():
		for i: int in range(0, way.size(), 6):
			route.append(Vector3(way[i].x + course.position.x, 0, way[i].y + course.position.z))
		route.append(Vector3(way[-1].x + course.position.x, 0, way[-1].y + course.position.z))
	route.append(Vector3(4.0, 0, 29.6))
	await _drive(route, car, 70.0)
	equal(times.size(), 1, "laps counted along the paint")
	equal((_prop("CourseLoose") as GarageLoose)._bodies.filter(func(body: RigidBody3D) -> bool: return body.transform.basis.y.y < 0.5 and body.get_meta(&"pitch", 1.0) == 0.55).size(), 0, "drums knocked over")
	# Over the hose again without the wash.
	course.going = true
	course.time = 10.0
	course._washed = false
	course._crossed()
	equal(times.size(), 1, "laps counted without the wash")
	check(Captions.showing(course).contains("car wash"), "nothing says why: " + Captions.showing(course))


func test_basement_garage_play_drums_and_cones_fly_off() -> void:
	await _enter(LOWER)
	var car := _car("RosePickup")
	car.key_in = true
	car.park(Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.7, Building.elevation(LOWER), 17.6)))
	await physics_frames(2)
	var loose := _prop("CourseLoose") as GarageLoose
	await _get_in(car)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return car.global_position.z > 27.0, 12.0, "the pickup to get through the drums")
	Input.action_release(&"forward")
	var moved := 0
	for i: int in loose._bodies.size():
		if loose._bodies[i].position.distance_to(loose._homes[i].origin) > 0.5:
			moved += 1
	check(moved >= 5, "only %d things moved" % moved)
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the pickup to stop")
	var sign_of_cones := _part(_prop("ConeSign"), "Set up the cones")
	sign_of_cones.use(game.player)
	await physics_frames(3)
	for i: int in loose._bodies.size():
		check(loose._bodies[i].position.distance_to(loose._homes[i].origin) < 0.1, "number %d was not stood up" % i)
	equal((_prop("Cones") as GarageCones).fallen(), 0, "cones down")


func test_basement_garage_play_tires_at_pails() -> void:
	await _enter(LOWER)
	var alley := _prop("TireAlley") as GarageTireAlley
	await physics_frames(120)
	alley._count()
	equal(alley.down, 0, "pails that fell by themselves")
	await _stand(alley, Vector3(0.1, 0, -1.3))
	await use(alley._station, "the tire")
	check(alley._station.in_use(), "not at the line")
	await physics_frames(4)
	for i: int in GarageTireAlley.TIRES: # Aimed at one stack after another.
		var stack := GarageTireAlley.STACKS[i % 3]
		alley._x = 0.0
		alley._aim = atan2(stack.x, stack.y)
		Input.action_press(&"fire")
		await physics_frames(24 + i * 9)
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return alley._going != null, 1.0, "the tire to go")
		await wait_until(func() -> bool: return alley._going == null, 8.0, "the tire to stop")
		print("tire %d: %d down, it lies at %s" % [i, alley.down, alley._tires[i].position])
	check(alley.down >= 6, "five tires knocked over %d pails" % alley.down)
	equal(alley.best, alley.down, "the best")
	await press(&"fire") # Again.
	await physics_frames(3)
	equal(alley.rolled, 0, "tires gone in a new game")
	equal(alley.down, 0, "pails down in a new game")
	await press(&"leave")
	var best := alley.best
	await _again(LOWER)
	equal((_prop("TireAlley") as GarageTireAlley).best, best, "the best after loading")


func _enter(level: int) -> void:
	await start_on(level)
	equal(game.floors.level, level, "level")


func _again(level: int) -> void:
	game.store()
	await start_game(false)
	if game.floors.level != level:
		await ride_to(level)
	await settle()


func _get_in(car: GarageCar) -> void:
	(car.get_node(^"DriverDoor") if car.has_node(^"DriverDoor") else car.find_child("DriverDoor", true, false) as Node).call(&"use", game.player)
	await settle()
	equal(game.player.station, car.driver, "the driver's seat")
	await settle()


func _car(id: String) -> GarageCar:
	return _prop(id) as GarageCar


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


func _part(of: Node, prompt: String) -> Interactable:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [of.name, prompt])
	return null


func _stand(by: Node3D, at: Vector3) -> void:
	game.player.place(by.global_transform * at + Vector3.UP * 0.05, 0.0, 0.0)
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
