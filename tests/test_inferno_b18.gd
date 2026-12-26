extends FinaleSuite
## Cocytus: over the ice to Lucifer, down his side, over at the hip, and out under the stars, as a player does it.

const WAY: Array[Vector2] = [Vector2(3.5, -138), Vector2(5.0, -152), Vector2(5.0, -166), Vector2(1.5, -185), Vector2(0, -205), Vector2(0, -225), Vector2(3.0, -236), Vector2(8.6, -242.6)]


func test_inferno_reversal() -> void:
	await start_finale(-17)
	await go_to(-18)
	var climb := act() as B18Climb
	check(climb != null, "no climb")
	check(game.player.is_on_floor(), "the player isn't on the ground")
	check(climb.player_at().z < -115.0, "the player isn't at the gate")
	check(not game.elevator.is_open(), "the elevator is open too early")
	for place: Vector2 in WAY:
		await _walk_to(climb, place, 16.0)
	check(not climb.in_cave and climb.get("_hold") == null, "the climb began by itself")
	check(B18Lake.of(climb).strength > 0.99, "the wings are still already")
	# Down, and nothing but forward.
	(climb.get("_holds") as Array)[0].use(game.player)
	await physics_frames(5)
	check(game.player.station != null, "the player isn't holding on")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return climb.along > 5.0, 20.0, "the first meters")
	Input.action_release(&"forward")
	await physics_frames(120)
	var left := climb.along
	await physics_frames(60)
	check(absf(climb.along - left) < 0.01, "it climbs on by itself")
	# The view never jumps, neither in place nor in what it is turned to, also not where one shaft gives way to the other.
	var shaft := climb.get("_shafts") as Array
	Input.action_press(&"forward")
	var most := 0.0
	var before := climb.eyes_at(climb.along)
	while climb.along < climb.length() * 0.7:
		await get_tree().process_frame
		var now := climb.eyes_at(climb.along)
		var moved := climb.along - left
		if moved > 0.0001:
			most = maxf(most, before.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion()) / moved)
		left = climb.along
		before = now
	check(most < 1.6, "the view rolls too fast: %.2f radians for each meter" % most)
	check(climb.in_cave, "the other half isn't shown")
	check(((shaft[1] as Node3D).global_basis * climb.eyes_at(climb.along).basis).y.y > 0.5, "the view isn't upright past the hip")
	await wait_until(func() -> bool: return Finale.act_is_done(-18), 60.0, "the way out")
	Input.action_release(&"forward")
	await physics_frames(30)
	check(game.player.station == null and game.player.is_on_floor(), "the player doesn't stand in the cave")
	check(climb.player_at().z > 20.0, "the player isn't in the cave")
	await wait_until(func() -> bool: return B18Cave.of(climb).light > 0.99, 12.0, "the light")
	check(B18Lake.of(climb).strength < 0.01, "the wings beat on")
	await wait_until(func() -> bool: return game.elevator.is_open(), 6.0, "the elevator")
	await _walk_to(climb, Vector2(0.3, 14.0), 12.0)
	await _walk_to(climb, Vector2(0.0, 3.4), 12.0)
	if not game.elevator.is_open(): # It has shut again. The button beside it calls it.
		game.elevator.call_to(-18)
		await wait_until(func() -> bool: return game.elevator.is_open(), 10.0, "the elevator to come again")
	await _walk_to(climb, Vector2(0.0, 0.2), 6.0)
	check(game.elevator.passenger_in_cab(), "the elevator can't be walked into")
	await end_finale()


func test_inferno_reversal_leads_back() -> void:
	await start_finale(-18)
	Facts.put("finale:act:-18", true, ["finale"])
	await go_to(-17)
	await go_to(-18)
	var climb := act() as B18Climb
	check(B18Lake.of(climb).strength < 0.01, "the wings beat again")
	check(B18Cave.of(climb).light > 0.99, "the cave is dark again")
	game.player.place(climb.to_global(Vector3(-0.5, 0.05, 28.0)), PI, 0.0)
	await physics_frames(10)
	check(climb.in_cave, "the cave isn't shown")
	(climb.get("_holds") as Array)[1].use(game.player)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.station == null and climb.player_at().z < -200.0, 90.0, "the climb back")
	Input.action_release(&"forward")
	await physics_frames(20)
	check(game.player.is_on_floor() and not climb.in_cave, "the player isn't back on the ice")
	await walk_through(gate_to(-17))
	await end_finale()


func test_inferno_reversal_brings_back_who_falls() -> void:
	await start_finale(-18)
	var climb := act() as B18Climb
	for place: Vector3 in [Vector3(30, -8, -200), Vector3(8, -8, 10)]:
		game.player.place(climb.to_global(place))
		await physics_frames(5)
		await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the player to be put back")
		check(climb.player_at().y > -1.0, "the player came down in the wrong place")
	# Who steps into the gap takes hold.
	var mouth: Array = B18Lake.data().mouth
	game.player.place(climb.to_global(Vector3(mouth[0], 0.1, mouth[2])))
	await wait_until(func() -> bool: return climb.get("_hold") != null, 6.0, "taking hold in the gap")
	# And can climb out again.
	await physics_frames(10)
	Input.action_press(&"back")
	await wait_until(func() -> bool: return game.player.station == null, 10.0, "climbing out")
	Input.action_release(&"back")
	await physics_frames(20)
	check(game.player.is_on_floor(), "the player isn't on the ice")
	await end_finale()


func test_inferno_reversal_things_to_find() -> void:
	await start_finale(-18)
	var lake := B18Lake.of(game)
	_first_handle(prop("horn")).use(game.player)
	await wait_until(func() -> bool: return (lake.get("_loose") as float) > 0.5, 8.0, "the horn to be heard")
	var friar := prop("alberigo") as B18Tears
	_first_handle(friar).use(game.player)
	check(friar.is_clear, "the ice is still on his eyes")
	await wait_until(func() -> bool: return not friar.is_clear, 60.0, "his tears to freeze again")
	var glass := prop("glass_1") as B18Glass
	for i: int in 12:
		var hand := _first_handle(glass)
		if hand.enabled:
			hand.use(game.player)
		await physics_frames(40)
	check(not _first_handle(glass).enabled, "the ice isn't clean")
	await end_finale()


func _first_handle(of: Node) -> Interactable:
	return of.find_children("*", "Interactable", true, false)[0] as Interactable


## Walks straight to a place.
func _walk_to(climb: B18Climb, place: Vector2, seconds: float) -> void:
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var at := climb.player_at()
		var way := place - Vector2(at.x, at.z)
		game.player.yaw = atan2(-way.x, -way.y) + climb.global_rotation.y
		return way.length() < 0.45, seconds, "walking to %s" % place)
	Input.action_release(&"forward")
	await physics_frames(20)


func test_inferno_ice_sings() -> void:
	await start_finale(-18)
	var climb := act() as B18Climb
	var heap := climb.get_parent().get_node_or_null(^"Shards1") as B18Shards
	check(heap != null, "no broken ice")
	game.player.place(climb.to_global(Vector3(5.4, 0.05, -158.5)), 0.0, -0.12)
	await physics_frames(10)
	heap.call("_take", game.player)
	check(Hands.has(climb, "ice_shard"), "no ice in the hand")
	Hands.of(game.player).item.on_use.call(game.player)
	check(Hands.of(game.player).item == null, "it is still in the hand")
	await wait_until(func() -> bool: return (heap.get("_flights") as Array).is_empty(), 26.0, "the ice to lie still")
	check(heap.struck >= 2, "it doesn't skip")
	var lying := heap.get("_lying") as Array
	check(lying.size() == 1, "it is gone")
	if lying.size() == 1:
		var at := climb.to_local((lying[0] as Node3D).global_position)
		check(absf(at.y) < 0.2, "it lies %.2f m above the ice" % at.y)
		check(at.distance_to(Vector3(5.4, 0, -158.5)) > 12.0, "it only got to %s" % at)
	await end_finale()
