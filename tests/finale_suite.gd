class_name FinaleSuite
extends TestSuite
## Base for the finale's tests. While test_finale_route plays the whole way, each test goes on
## in the same game, where the one before it stopped.

static var route: Game


## Starts a game in which every level has been visited, on this level of the finale.
func start_finale(level: int) -> void:
	if route != null:
		await _go_on(level)
		return
	await start_game()
	for stop: Dictionary in Building.stops():
		Facts.put("floor_entered:%d" % int(stop.level), 1, ["floor_entered"])
	Facts.put(Finale.OPEN, true, ["finale"])
	Facts.put(Finale.LAMP, true, ["finale"])
	for before: int in Finale.levels():
		if before == level:
			break
		Facts.put("finale:act:%d" % before, true, ["finale"])
	await go_to(level)


## Puts the player on a level as if they had come from the one before.
func go_to(level: int) -> void:
	if route != null:
		await _go_on(level)
		return
	_keep(level)
	await finale().cross(level)
	await settle()


## Walks to a level through the gates between, or rides where an elevator leads there.
func _go_on(level: int) -> void:
	game = route
	await wait_until(func() -> bool: return not finale().crossing, 30.0, "the crossing")
	var order := Finale.levels()
	if not Finale.includes(game.floors.level):
		await ride_to(level)
		game.player.place(game.elevator.global_position + Vector3(0, 0.03, 3.4), PI, 0.0)
		await wait_until(func() -> bool: return game.elevator.is_shut(), 10.0, "the doors to shut")
	while game.floors.level != level:
		var here := order.find(game.floors.level)
		var next := order[here + signi(order.find(level) - here)]
		if Finale.is_ascent(game.floors.level, next):
			await _ascend()
		else:
			await walk_through(gate_to(next))
	await physics_frames(20) # To come to rest.


## The only ride that the elevator at the bottom offers.
func _ascend() -> void:
	if not game.elevator.is_open():
		game.elevator.call_to(Finale.BOTTOM)
		await wait_until(func() -> bool: return game.elevator.is_open(), 10.0, "the elevator at the bottom")
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02, PI, 0.0)
	await physics_frames(2)
	_keep(Finale.SHORE)
	await use(game.elevator.get_node(^"Panel/Single/Stop80") as Interactable, "the only button")
	await wait_until(func() -> bool: return game.floors.level == Finale.SHORE and game.elevator.is_open(), 60.0, "the ride to 80")
	game.player.place(game.elevator.global_position + Vector3(0, 0.03, 3.4), PI, 0.0)
	await wait_until(func() -> bool: return game.elevator.is_shut(), 10.0, "the doors on 80 to shut")


func finale() -> Finale:
	return Finale.of(game)


## A prop of the level by its id, such as "act".
func prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id.to_pascal_case()) as Node3D
	check(found != null, "no prop called " + id)
	return found


func act() -> FinaleAct:
	return FinaleAct.here(game)


## The gate that leads to a level.
func gate_to(level: int) -> FinaleGate:
	for node: Node in get_tree().get_nodes_in_group(&"finale_gates"):
		if (node as FinaleGate).leads_to == level and not node.is_queued_for_deletion():
			return node as FinaleGate
	check(false, "no gate to %d" % level)
	return null


func walk(seconds: float, action := &"forward") -> void:
	Input.action_press(action)
	await physics_frames(ceili(seconds * Engine.physics_ticks_per_second))
	Input.action_release(action)


## Walks through a gate from in front of it, and waits for the level behind.
func walk_through(gate: FinaleGate) -> void:
	var to := gate.leads_to
	_keep(to)
	game.player.place(gate.to_global(Vector3(0, 0.03, 1.2)), gate.global_rotation.y, 0.0)
	await physics_frames(3)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return finale().crossing, 6.0, "walking through the gate to %d" % to)
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return not finale().crossing, 30.0, "the crossing to %d" % to)
	equal(game.floors.level, to, "the level behind the gate")
	await settle()


func end_finale() -> void:
	if route == null:
		await clean_up()


## The route's game is not a single test's to start or to close.
func start_game(fresh := true) -> void:
	if route != null:
		game = route
		return
	await super(fresh)
