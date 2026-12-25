extends FinaleSuite
## Mars, done the way a player does it.


func test_paradiso_mars() -> void:
	await start_finale(91)
	var mars := act() as D91Mars
	check(mars != null, "no beams")
	gate_to(90).receive(game.player)
	await physics_frames(10)
	check(game.player.is_on_floor(), "the player isn't on the ground")
	check(not gate_to(92).is_open(), "the way on is open too early")
	# On foot from the gate to the foot of the stair, and up to where the beams meet.
	await _walk_to(mars, Vector3(0, 0, 31.5), 14.0)
	check(absf(mars.player_at().y) < 0.3, "the long steps don't lead down")
	await wait_until(func() -> bool: return (mars.get("_greeted") as float) > 3.6, 8.0, "the star to come")
	await _walk_to(mars, Vector3(0, 0, -1.5), 20.0)
	check(absf(mars.player_at().y - D91Mars.TOP) < 0.2, "the stair doesn't lead up")
	check(mars.stillness < 0.05, "the light doesn't wait for the player")
	await _walk_to(mars, Vector3(0, 0, -4), 4.0)
	# A step puts it off. Standing still lets it go.
	await physics_frames(100)
	check(mars.stillness > 0.05 and mars.joining < 0.0, "standing still does nothing, or too much")
	await wait_until(func() -> bool: return mars.joining >= 0.0, 8.0, "the light to leave")
	await wait_until(func() -> bool: return Finale.act_is_done(91), 12.0, "the light to join the rest")
	check(gate_to(92).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return mars.lifting == 0 and mars.player_at().y > 43.0, 16.0, "the beam to lift the player")
	await wait_until(func() -> bool: return game.player.is_on_floor(), 3.0, "the player to stand at the top")
	check(not game.player.frozen, "the player can't move at the top")
	await wait_until(func() -> bool: return mars.joining < 0.0, 16.0, "the dusk to settle")
	# Down again, and up.
	await _walk_to(mars, Vector3(0, 0, -5.2), 4.0, func() -> bool: return mars.lifting != 0)
	await wait_until(func() -> bool: return mars.lifting == 0 and mars.player_at().y < 19.0, 14.0, "the beam to set the player down")
	await physics_frames(30)
	check(game.player.is_on_floor() and mars.lifting == 0, "the player is lifted again at once")
	await _walk_to(mars, Vector3(0, 0, -4), 4.0, func() -> bool: return mars.lifting != 0)
	await wait_until(func() -> bool: return mars.lifting == 0 and mars.player_at().y > 43.0, 16.0, "the beam to lift the player again")
	await walk_through(gate_to(92))
	await end_finale()


func test_paradiso_mars_stays_joined() -> void:
	await start_finale(91)
	Facts.put("finale:act:91", true, ["finale"])
	await go_to(92)
	await go_to(91)
	var mars := act() as D91Mars
	check(gate_to(92).is_open(), "the way on is shut again")
	check(mars.player_at().y > 43.0, "the player doesn't come out at the top")
	var own := mars.get("_own") as FinaleSouls
	check(own.places[0].distance_to(D91Mars.MEET) < 12.0, "the player's light is gone")
	# Over the edge at the side, and down gently, without harm.
	game.player.place(mars.to_global(Vector3(6, 43, -8)))
	await wait_until(func() -> bool: return game.player.is_on_floor(), 25.0, "a gentle fall")
	check(not game.player.frozen and game.player.gravity == Player.GRAVITY, "the player stays light")
	await end_finale()


func test_paradiso_mars_brings_back_who_falls() -> void:
	await start_finale(91)
	game.player.place(act().to_global(Vector3(3, -20, 3)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(absf((act() as D91Mars).player_at().y - 5.04) < 0.5, "the player came down in the wrong place")
	await end_finale()


func test_paradiso_mars_things_to_find() -> void:
	await start_finale(91)
	var mars := act() as D91Mars
	var florence := prop("florence") as D91Thing
	_handle(florence).use(game.player)
	await wait_until(func() -> bool: return florence.lit > 0.99, 9.0, "the lamps of Florence")
	_handle(prop("horn")).use(game.player)
	check((mars.get("_pulse") as float) >= 0.0, "nothing answers the horn")
	var sword := prop("sword") as D91Thing
	_handle(sword).use(game.player)
	check(sword.ringing > 0.9, "the sword doesn't ring")
	var company := prop("company") as D91Company
	_handle(company).use(game.player)
	check((mars.get("_splendor_time") as float) >= 0.0, "no light goes to the cross")
	# Another's stair, on foot: once round the pillar.
	var bread := prop("bread") as D91Thing
	game.player.place(bread.to_global(Vector3(-0.25, 0.1, 1.3)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var at := bread.to_local(game.player.global_position)
		var turn := atan2(at.x, at.z) + 0.45
		var way := bread.global_basis * (Vector3(sin(turn), 0, cos(turn)) * 1.25 - Vector3(at.x, 0, at.z))
		game.player.yaw = atan2(-way.x, -way.z)
		return at.y > 2.9, 14.0, "the climb up another's stair")
	Input.action_release(&"forward")
	await physics_frames(20)
	for i: int in 4:
		check(_handle(bread).enabled, "the bread is gone too soon")
		_handle(bread).use(game.player)
	check(bread.quarters.is_empty() and not _handle(bread).enabled, "the bread doesn't end")
	await end_finale()


## What can be used on each thing can also be seen from where somebody would stand.
func test_paradiso_mars_in_reach() -> void:
	await start_finale(91)
	for spot: Array in [["florence", Vector3(0.4, 0.1, -1.75), Vector3(0.4, 1.5, -0.12)], ["horn", Vector3(0, 0.1, 1.2), Vector3(0, 1.1, 0)], ["sword", Vector3(0, 0.1, 1.3), Vector3(0, 1.6, 0)],
			["bread", Vector3(-1.0, 3.1, 0.8), Vector3(0, 4.08, 0)]] as Array[Array]:
		var thing := prop(spot[0])
		game.player.place(thing.to_global(spot[1]))
		await physics_frames(12)
		var eye := thing.to_local(game.player.global_position) + Vector3.UP * 1.67
		var way := thing.global_basis * ((spot[2] as Vector3) - eye).normalized()
		game.player.place(game.player.global_position, atan2(-way.x, -way.z), asin(way.y))
		await physics_frames(4)
		check(game.player.target != null and game.player.target.get_parent() == thing, "%s can't be used" % spot[0])
	var company := prop("company") as D91Company
	for i: int in D91Company.NAMES.size():
		var at := D91Company.on(D91Company.DEGREES[i], D91Company.OUT - 6.0, 0.3)
		game.player.place(company.to_global(at))
		await physics_frames(12)
		var way := D91Company.on(D91Company.DEGREES[i], D91Company.OUT - 4.3, 1.5) - company.to_local(game.player.global_position) - Vector3.UP * 1.67
		game.player.place(game.player.global_position, atan2(-way.x, -way.z), asin(way.normalized().y))
		await physics_frames(4)
		check(game.player.target != null and game.player.target.prompt == "Touch the name", "the name %s can't be touched" % D91Company.NAMES[i])
	await end_finale()


func _handle(of_: Node) -> Interactable:
	return of_.find_children("*", "Interactable", true, false)[0] as Interactable


## Walks straight to a place, or until something else happens.
func _walk_to(mars: D91Mars, place: Vector3, seconds: float, until := Callable()) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var way := place - mars.player_at()
		way.y = 0.0
		game.player.yaw = atan2(-way.x, -way.z)
		return way.length() < 0.35 or (until.is_valid() and until.call()), seconds, "walking to %s" % place)
	Input.action_release(&"forward")
	await physics_frames(20)
