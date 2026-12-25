class_name FinaleSuite
extends TestSuite
## Base for the finale's tests. The finale is only part of the building while they run.


## Starts a game in which every level has been visited, on this level of the finale.
func start_finale(level: int) -> void:
	Building.with_finale = true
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
	_keep(level)
	await finale().cross(level)
	await settle()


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


## Every test ends with this, or the next one gets a building with a finale.
func end_finale() -> void:
	await clean_up()
	Building.with_finale = false
