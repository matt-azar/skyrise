extends FinaleSuite
## The building in the dust, and the favorite given up, done the way a player does it.

const LOVED: Dictionary[String, float] = {"hotel": 9000.0, "arcade": 5000.0, "cathedral": 7000.0, "aquarium": 6000.0, "lobby": 2000.0, "casino": 4000.0}
const DOWN: Array[Vector3] = [Vector3(-19.4, 0, -4.6), Vector3(-19.2, 0, -8.3), Vector3(-4.6, 0, -8.3), Vector3(-4.6, 0, -4.4)]
const UP: Array[Vector3] = [Vector3(16.6, 0, 0), Vector3(16.9, 0, -4.0), Vector3(19.4, 0, -6.6), Vector3(29.4, 0, -6.6)]


func test_purgatorio_sacrifice() -> void:
	await _start_in_love()
	var act_ := act() as P84Sacrifice
	check(act_ != null, "no act")
	check(game.player.is_on_floor(), "the player isn't on the ground")
	check(not gate_to(85).is_open(), "the way on is open too early")
	equal(act_.tower.favorites.size(), 6, "flames")
	for one: P84Tower.Lit in act_.tower.favorites:
		check(LOVED.has(one.id), "%s isn't a favorite" % one.id)
		check(not one.title.is_empty() and one.reach.prompt.ends_with(one.title), "no name on %s" % one.id)
	for place: Vector3 in DOWN:
		await _walk_to(place, 16.0)
	# Along the drawing to the arcade's flame. Nothing goes out by a short press.
	var arcade := _flame("arcade")
	await _go_near(arcade)
	await _look_at(arcade.at + Vector3.UP * 0.15)
	check(game.player.target == arcade.reach, "the flame can't be reached")
	check(game.player.target != null and game.player.target.prompt.contains("Arcade"), "no name in the prompt")
	await _hold(1.4)
	check(arcade.out > 0.15 and arcade.out < 0.6, "it doesn't dim under the hand: %.2f" % arcade.out)
	check(game.player.station == arcade.reach, "the player doesn't kneel")
	Input.action_release(&"interact")
	await wait_until(func() -> bool: return arcade.out <= 0.0, 5.0, "the flame to come back")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the player to get up")
	equal(Finale.given_up(), "", "given up by a short press")
	check(not Finale.act_is_done(84), "done too early")
	# Held for as long as it takes.
	await _look_at(arcade.at + Vector3.UP * 0.15)
	await _hold(0.3)
	await wait_until(func() -> bool: return not Finale.given_up().is_empty(), 8.0, "the flame to go out")
	Input.action_release(&"interact")
	equal(Finale.given_up(), "arcade", "the floor given up")
	for one: P84Tower.Lit in act_.tower.favorites:
		check(not one.reach.enabled, "%s can still be put out" % one.id)
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the player to get up")
	await wait_until(func() -> bool: return Finale.act_is_done(84), 20.0, "the light to reach the gate")
	check(gate_to(85).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return (prop("people") as P84People).statius.visible, 8.0, "Statius")
	await wait_until(func() -> bool: return game.player.rumble == 0.0, 10.0, "the mountain to be still")
	# On foot to the next gate.
	for place: Vector3 in UP:
		await _walk_to(place, 24.0)
	check(_at().y > 4.4, "the player isn't at the top of the stair: %s" % _at())
	await walk_through(gate_to(85))
	# Coming back, the floor is dark and the rest burns.
	await walk_through(gate_to(84))
	act_ = act() as P84Sacrifice
	equal(Finale.given_up(), "arcade", "the floor given up, later")
	equal(act_.tower.favorites.size(), 6, "flames for a player who returns")
	for one: P84Tower.Lit in act_.tower.favorites:
		check(one.id != "arcade", "the arcade burns again")
		check(not one.reach.enabled, "a second one can be given up")
	check((prop("people") as P84People).statius.visible, "Statius lies down again")
	check(_at().y > 4.4, "the player didn't come out of the way on")
	await _walk_to(Vector3(19.6, 0, -6.6), 14.0)
	await end_finale()


func test_purgatorio_sacrifice_when_the_game_was_closed_midway() -> void:
	await _start_in_love()
	Finale.give_up("casino")
	await go_to(83)
	await go_to(84)
	await wait_until(func() -> bool: return Finale.act_is_done(84), 4.0, "the act to end by itself")
	equal(Finale.given_up(), "casino", "the floor given up")
	await end_finale()


func test_purgatorio_sacrifice_with_nothing_visited() -> void:
	Building.with_finale = true
	await start_game()
	Save.data["facts"] = {}
	Facts.restore({})
	Facts.put(Finale.OPEN, true, ["finale"])
	await go_to(84)
	var favorites := (act() as P84Sacrifice).tower.favorites
	check(not favorites.is_empty(), "there is nothing to give up")
	for one: P84Tower.Lit in favorites:
		check(not Building.storeys(one.id).is_empty() and not one.title.is_empty(), "%s is no floor" % one.id)
	await end_finale()


func test_purgatorio_sacrifice_brings_back_who_falls() -> void:
	await start_finale(84)
	game.player.place(act().to_global(Vector3(4, -6, 19)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(_at().y > -0.5 and absf(_at().z) < 3.0, "put back in the wrong place: %s" % _at())
	await end_finale()


func test_purgatorio_dust_things_to_find() -> void:
	await start_finale(84)
	var finds := prop("finds") as P84Finds
	_use(finds, "Empty the purse")
	await wait_until(func() -> bool: return not finds.purse_is_full, 8.0, "the purse to be empty")
	_use(finds, "Pick up the coin")
	check(Hands.has(game.player, "dust_coin"), "no coin in the hand")
	await wait_until(func() -> bool: return Hands.of(game.player).item == null, 8.0, "the coin to fall to dust")
	_use(finds, "Pick up the keys")
	check(Hands.has(game.player, "popes_keys"), "no keys in the hand")
	await press(&"use_held")
	await physics_frames(5)
	check(Hands.of(game.player).item == null, "the keys are still in the hand")
	_use(finds, "Pick up the keys")
	Hands.of(game.player).put_down()
	await physics_frames(5)
	_use(finds, "Pick up the keys")
	Hands.of(game.player).discard()
	_use(prop("scenery"), "Touch")
	# Whoever kneels to the pope is told to get up.
	var people := prop("people") as P84People
	game.player.place(people.adrian.global_position + Vector3(-1.3, 0.5, 1.7))
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return Captions.showing(game).contains("Straighten thy legs"), 5.0, "Adrian's answer")
	Input.action_release(&"crouch")
	await end_finale()


func _start_in_love() -> void:
	Building.with_finale = true
	await start_finale(83)
	for id: String in LOVED:
		Facts.put(Finale.SECONDS + id, LOVED[id], ["floor_seconds"])
	await go_to(84)
	Facts.put("finale:act:83", true, ["finale"])


func _flame(id: String) -> P84Tower.Lit:
	for one: P84Tower.Lit in (act() as P84Sacrifice).tower.favorites:
		if one.id == id:
			return one
	check(false, "no flame for " + id)
	return null


func _go_near(one: P84Tower.Lit) -> void:
	await _walk_to(Vector3(one.at.x - 1.1, 0, one.at.z), 20.0)
	await physics_frames(20)


func _look_at(local: Vector3) -> void:
	var way := act().to_global(local) - game.player.camera.global_position
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await physics_frames(4)


func _hold(seconds: float) -> void:
	await press_and_hold(&"interact")
	await physics_frames(ceili(seconds * Engine.physics_ticks_per_second))


## Presses a key as an event and keeps it down.
func press_and_hold(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await physics_frames(2)


func _at() -> Vector3:
	return act().player_at()


func _use(thing: Node, prompt: String) -> void:
	for node: Node in thing.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt and (node as Interactable).enabled:
			(node as Interactable).use(game.player)
			return
	check(false, "nothing says " + prompt)


func _walk_to(place: Vector3, limit: float) -> void:
	var there := func() -> bool:
		var way := place - _at()
		game.player.yaw = atan2(-way.x, -way.z)
		return Vector2(way.x, way.z).length() < 0.4
	Input.action_press(&"forward")
	await wait_until(there, limit, "walking to %s" % place)
	if not there.call():
		check(false, "stopped at %s" % _at())
	Input.action_release(&"forward")


## Back to 83 and up again: one sky on both sides, and firm ground before both gates.
func test_purgatorio_84_joins_83() -> void:
	await _start_in_love()
	var here := PurgatorioHeavens.of(game).values.duplicate()
	await walk_through(gate_to(83))
	check(game.player.is_on_floor(), "no ground before the gate of 83")
	var there := PurgatorioHeavens.of(game).values
	for id: String in here:
		if id == "sea": # It lies lower on every terrace.
			equal(float(there.sea) - float(here.sea), 60.0, "how much higher 84 is")
		elif here[id] is Color:
			check((here[id] as Color).is_equal_approx(there.get(id, Color.BLACK) as Color), "%s: %s on 84, %s on 83" % [id, here[id], there.get(id)])
		elif here[id] is Vector3:
			check((here[id] as Vector3).distance_to(there.get(id, Vector3.ZERO) as Vector3) < 0.01, "%s: %s on 84, %s on 83" % [id, here[id], there.get(id)])
		else:
			check(absf(float(here[id]) - float(there.get(id, 1.0))) < 0.01, "%s: %s on 84, %s on 83" % [id, here[id], there.get(id)])
	await walk_through(gate_to(84))
	check(game.player.is_on_floor(), "no ground before the gate of 84")
	check(_at().x < -18.0 and _at().y > 6.0, "not on the balcony: %s" % _at())
	await walk(0.8)
	check(game.player.is_on_floor(), "nothing to stand on beyond the gate")
	await end_finale()
