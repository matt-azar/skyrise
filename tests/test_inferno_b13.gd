extends FinaleSuite
## The hoarders and the wasters: the weight is pushed the way a player does it.


func test_inferno_weight() -> void:
	await start_finale(-13)
	var weight := act() as B13Weight
	check(weight != null, "no weight")
	check(game.player.is_on_floor(), "the player isn't on the ledge")
	check(not gate_to(-14).is_open(), "the way on is open too early")
	# Down the steps, and to the weight, on foot.
	await _walk_to(weight, Vector3(0, 0, 22.4), 9.0)
	await _walk_to(weight, B13Weight.on_groove(B13Weight.FROM - 6.0), 9.0)
	check(weight.at_angle < B13Weight.FROM + 0.1, "the weight moved by itself")
	# Forward against it, and nothing else: it turns the player along.
	_face(weight, B13Weight.along(weight.at_angle))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return weight.at_angle > 40.0, 25.0, "the weight to roll")
	check(absf(weight.other_angle() - B13Weight.OTHER_FROM) < 0.01, "the other weight stirred too early")
	# Let go. It stays where it is.
	Input.action_release(&"forward")
	await physics_frames(150)
	var left := weight.at_angle
	await physics_frames(60)
	check(absf(weight.at_angle - left) < 0.01, "the weight rolls on by itself, or back")
	check(weight.speed == 0.0, "the weight doesn't stop")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return weight.at_angle > 90.0, 40.0, "the other half of the way")
	check(absf(weight.other_angle() + weight.at_angle) < 0.01, "the other weight doesn't keep pace")
	Input.action_release(&"forward")
	await physics_frames(120)
	# The rest by holding on to it.
	game.player.target = null
	(weight.get("_handle") as Interactable).use(game.player)
	await wait_until(func() -> bool: return Finale.act_is_done(-13), 70.0, "the weights to strike")
	check(gate_to(-14).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return B13Hall.of(weight).going > 0.99, 10.0, "the wheel to go on")
	# Down the stair on foot, round the gold.
	await _walk_to(weight, Vector3(0, 0, -18.6), 12.0)
	await _walk_to(weight, Vector3(0, 0, -28.0), 9.0)
	check(weight.player_at().y < -3.5, "the stair doesn't lead down")
	await _walk_to(weight, Vector3(0, 0, -31.0), 5.0)
	# And up again.
	await _walk_to(weight, Vector3(0, 0, -18.6), 12.0)
	check(weight.player_at().y > -0.5, "the stair can't be climbed")
	await walk_through(gate_to(-14))
	await end_finale()


func test_inferno_weight_brings_back_who_falls() -> void:
	await start_finale(-13)
	game.player.place(act().to_global(Vector3(3, -20, 3)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
	check(absf((act() as B13Weight).player_at().y) < 1.0, "the player came down in the wrong place")
	await end_finale()


func test_inferno_weight_stays_broken() -> void:
	await start_finale(-13)
	Facts.put("finale:act:-13", true, ["finale"])
	await go_to(-12)
	await go_to(-13)
	var weight := act() as B13Weight
	check(gate_to(-14).is_open(), "the way on is shut again")
	game.player.place(weight.to_global(Vector3(0, 0.1, -18.6)))
	await _walk_to(weight, Vector3(0, 0, -28.0), 9.0)
	check(weight.player_at().y < -3.5, "the stair is shut again")
	await end_finale()


func test_inferno_weight_things_to_find() -> void:
	await start_finale(-13)
	var scale := prop("scale") as B13Scale
	var heap := prop("heap_middle") as B13Heap
	var player := game.player
	check(not scale.is_level(), "the scale is level already")
	_first_handle(scale).use(player)
	await physics_frames(400)
	check(not scale.is_level(), "the scale stays level without a coin")
	_first_handle(heap).use(player)
	check(Hands.has(player, "b13_coin"), "no coin in the hand")
	_first_handle(scale).use(player)
	check(not Hands.has(player, "b13_coin"), "the coin is still in the hand")
	await wait_until(func() -> bool: return scale.is_level() and absf(scale.get("_speed") as float) < 0.002, 20.0, "the scale to come level")
	_first_handle(scale).use(player)
	check(Hands.has(player, "b13_coin"), "the coin can't be taken back")
	var before := B13Hall.of(player).find_children("*", "RigidBody3D", false, false).size()
	Hands.of(player).item.on_use.call(player)
	check(not Hands.has(player, "b13_coin"), "the coin wasn't thrown")
	equal(B13Hall.of(player).find_children("*", "RigidBody3D", false, false).size(), before + 1, "coins in the air")
	var chest := prop("chest_full") as B13Chest
	_first_handle(chest).use(player)
	await physics_frames(120)
	check(chest.open and (chest.get("_lid") as Node3D).rotation.x < -1.5, "the chest doesn't open")
	var coins := chest.get("_coins") as Interactable
	check(coins.enabled, "the coins in the open chest can't be taken")
	coins.use(player)
	check(Hands.has(player, "b13_coin"), "no coin from the chest")
	await end_finale()


func _first_handle(of: Node) -> Interactable:
	return of.find_children("*", "Interactable", true, false)[0] as Interactable


func _face(weight: B13Weight, way: Vector3) -> void:
	game.player.yaw = atan2(-way.x, -way.z) + weight.global_rotation.y


## Walks straight to a place.
func _walk_to(weight: B13Weight, place: Vector3, seconds: float) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var way := place - weight.player_at()
		way.y = 0.0
		_face(weight, way)
		return way.length() < 0.4, seconds, "walking to %s" % place)
	Input.action_release(&"forward")
	await physics_frames(20)
