extends FinaleSuite
## Malebolge, done the way a player does it: over the bridges, down among the hypocrites, and along
## their road in one of their cloaks.

const CLOAK := Vector2(16.5, 35.0)


func test_inferno_malebolge_way_down() -> void:
	await _begin()
	var cloak := act() as B17Cloak
	check(cloak != null, "no act")
	check(game.player.is_on_floor(), "the player isn't on the ledge")
	check(not gate_to(-18).is_open(), "the way on is open too early")
	# Down the ramp and over the five bridges, on foot.
	Input.action_press(&"sprint")
	for place: Vector2 in [Vector2(-18.8, 100.8), Vector2(-14.0, 101.0), Vector2(-9.0, 101.0), Vector2(-4.0, 101.0), Vector2(-0.6, 100.2), Vector2(0, 97), Vector2(0, 86), Vector2(0, 76), Vector2(0, 64), Vector2(0, 54), Vector2(0, 39.6)]:
		await _walk_to(place, 20.0)
	check(absf(_at().y + 13.6) < 0.8, "the player isn't at the broken bridge: %s" % _at())
	# Down the rubble. Without the cloak nobody lets the player through.
	for place: Vector2 in [Vector2(0.8, 38.5), Vector2(4.0, 36.9), Vector2(9.0, 35.2), Vector2(13.0, 33.8), Vector2(16.0, 32.5)]:
		await _walk_to(place, 12.0)
	Input.action_release(&"sprint")
	check(absf(_at().y + 18.5) < 0.6, "the player isn't on the road: %s" % _at())
	await _walk_to(Vector2(30.0, 32.0), 5.0, false)
	check(_degrees() < 21.0, "the monks let the player through without a cloak: %s" % _degrees())
	await end_finale()


func test_inferno_malebolge() -> void:
	await _begin()
	var cloak := act() as B17Cloak
	var monks := B17Monks.of(game)
	# From the foot of the rubble.
	game.player.place(act().to_global(B17Pit.on(16.0, 32.5, -18.2)))
	await physics_frames(30)
	await _put_on(cloak)
	check(monks.parted, "the monks don't make room")
	# Slowly along the road, past the one on the ground, and up the ruin to the well.
	var began := Engine.get_physics_frames()
	for place: Vector2 in [Vector2(17.5, 32.2), Vector2(22.0, 32.0), Vector2(30.0, 32.0), Vector2(39.0, 31.6), Vector2(48.0, 31.6), Vector2(57.0, 32.0), Vector2(63.5, 32.2)]:
		await _walk_to(place, 24.0)
		check(game.player.pace < 0.5, "the cloak weighs nothing")
	check(not Finale.act_is_done(-17), "done too early")
	for place: Vector2 in [Vector2(67.0, 31.0), Vector2(71.2, 28.8), Vector2(72.0, 27.0), Vector2(72.0, 20.5)]:
		await _walk_to(place, 24.0)
	await _walk_to(Vector2(72.0, 12.0), 16.0, false)
	var seconds := (Engine.get_physics_frames() - began) / float(Engine.physics_ticks_per_second)
	check(seconds > 35.0 and seconds < 75.0, "the way in the cloak takes %d seconds" % roundi(seconds))
	check(Finale.act_is_done(-17), "the cloak didn't fall off at the well: %s" % _at())
	check(not cloak.worn and game.player.pace > 1.1, "the steps aren't light again")
	check(gate_to(-18).is_open(), "the way on is still shut")
	await walk_through(gate_to(-18))
	equal(game.player.pace, 1.0, "the pace on the next level")
	# Back again there is nothing to do, and the way is open to its other end.
	await walk_through(gate_to(-17))
	check(B17Monks.of(game).parted, "the monks shut the way again")
	check(not (act() as B17Cloak).worn, "the cloak is back on")
	await end_finale()


func test_inferno_malebolge_way_back() -> void:
	await _begin()
	(act() as B17Cloak).put_on(true)
	game.player.place(act().to_global(B17Pit.on(72.0, 12.5, -22.9)))
	await wait_until(func() -> bool: return Finale.act_is_done(-17), 5.0, "the cloak to fall off")
	await physics_frames(60)
	Input.action_press(&"sprint")
	for place: Vector2 in [Vector2(72.0, 12.5), Vector2(72.0, 20.5), Vector2(72.0, 27.0), Vector2(71.2, 28.8), Vector2(67.0, 31.0), Vector2(63.5, 32.2), Vector2(48.0, 31.6), Vector2(30.0, 32.0), Vector2(22.0, 32.0), Vector2(14.0, 33.4), Vector2(9.0, 35.2), Vector2(4.0, 36.9), Vector2(0.8, 38.5), Vector2(0, 40),
			Vector2(0, 54), Vector2(0, 64), Vector2(0, 76), Vector2(0, 86), Vector2(0, 98), Vector2(-1.2, 100.6), Vector2(-9.0, 101.0), Vector2(-18.8, 100.8)]:
		await _walk_to(place, 16.0)
	Input.action_release(&"sprint")
	check(_at().y > 13.5, "the player didn't get back up to the ledge: %s" % _at())
	await end_finale()


func test_inferno_malebolge_puts_back_who_falls() -> void:
	await _begin()
	for bank: Vector2 in [Vector2(97, 0.0), Vector2(54, -10.8)]:
		var out := bank.x
		game.player.place(act().to_global(Vector3(0, bank.y + 0.4, out + (1.6 if out > 90.0 else 0.0))))
		await physics_frames(30)
		check(game.player.is_on_floor(), "no ground at %s" % out)
		game.player.place(act().to_global(B17Pit.on(6.0, out - 5.0, bank.y - 1.0)))
		await wait_until(func() -> bool: return _at().y > bank.y - 0.6 and game.player.is_on_floor() and not game.player.frozen, 12.0, "the player to be put back from beside %s" % out)
	# Also in the cloak, which stays on.
	var cloak := act() as B17Cloak
	game.player.place(act().to_global(B17Pit.on(40.0, 32.0, -18.2)))
	await physics_frames(20)
	cloak.put_on(true)
	game.player.place(act().to_global(B17Pit.on(48.0, 25.0, -21.0)))
	await wait_until(func() -> bool: return _at().y > -19.0 and game.player.is_on_floor() and not game.player.frozen, 12.0, "the player to be put back on the road")
	check(cloak.worn, "the cloak is gone")
	await end_finale()


func test_inferno_malebolge_things_to_find() -> void:
	await _begin()
	var pit := B17Pit.of(game)
	_use(prop("horn"), "Blow the horn")
	await wait_until(func() -> bool: return pit.roused() > 0.9, 8.0, "the demons to rise")
	var stone := prop("loose_stone") as B17Find
	_use(stone, "Push the stone off")
	check(stone.used, "the stone stays")
	_use(prop("flake"), "Pull off the gilding")
	# The double flame comes to whoever stands on the bridge, and says its lines.
	var flame := prop("ulysses") as B17Ulysses
	game.player.place(act().to_global(B17Pit.on(72.0, 16.6, -20.6)))
	await wait_until(func() -> bool: return flame.said > 0, 10.0, "the flame to speak")
	check(Captions.showing(game).begins_with("But I put forth on the high open sea"), "the flame says: " + Captions.showing(game))
	# The cloak can be laid down again.
	var cloak := act() as B17Cloak
	cloak.put_on(true)
	cloak.take_off()
	equal(game.player.pace, 1.0, "the pace without the cloak")
	check(not B17Monks.of(game).parted, "the way is still open")
	await end_finale()


func test_inferno_malebolge_remembers_the_cloak() -> void:
	await _begin()
	var cloak := act() as B17Cloak
	cloak.put_on(true)
	var state := cloak.capture()
	cloak.take_off()
	cloak.restore(state)
	check(cloak.worn and B17Monks.of(game).parted, "the cloak is lost with the save")
	await end_finale()


## Through the gate from the level before.
func _begin() -> void:
	await start_finale(-17)
	gate_to(-16).receive(game.player)
	await physics_frames(20)


func _put_on(cloak: B17Cloak) -> void:
	await _walk_to(Vector2(15.0, 33.6), 8.0)
	var to := act().to_global(B17Pit.on(CLOAK.x, CLOAK.y, -17.75)) - game.player.camera.global_position
	game.player.yaw = atan2(-to.x, -to.z)
	game.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await physics_frames(4)
	check(game.player.target != null and game.player.target.prompt == "Put on the cloak", "the cloak can't be reached")
	await press(&"interact")
	await physics_frames(3)
	check(cloak.worn, "the cloak isn't on")
	game.player.pitch = 0.0


func _use(thing: Node3D, prompt: String) -> void:
	for node: Node in thing.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			(node as Interactable).use(game.player)
			return
	check(false, "nothing says " + prompt)


func _at() -> Vector3:
	return act().player_at()


func _degrees() -> float:
	return rad_to_deg(atan2(_at().x, _at().z))


## Walks to a place given by degrees and how far out.
func _walk_to(place: Vector2, seconds: float, must := true) -> void:
	var goal := B17Pit.on(place.x, place.y)
	Input.action_press(&"forward")
	var there := func() -> bool:
		var way := goal - Vector3(_at().x, 0, _at().z)
		var world := act().global_basis * way
		game.player.yaw = atan2(-world.x, -world.z)
		return way.length() < 0.5
	if must:
		await wait_until(there, seconds, "walking to %s, from %s" % [place, _at()])
	else:
		for _i: int in int(seconds * Engine.physics_ticks_per_second):
			if there.call():
				break
			await physics_frames(1)
	Input.action_release(&"forward")
