extends TestSuite
## The bedrooms, sewing room and linen closet of the Merrow House, used the way
## a player would.

const LEVEL := 67


func test_haunted_sleep_adelaide_is_sat_up_with() -> void:
	var chair := await _go_to("SleepVisitorsChair", Vector3(0, 0, 0.9)) as HauntedVigil
	if chair == null:
		return
	var home := HauntedHouse.of(chair)
	var clock := _props().get_node(^"SleepMantelClock") as HauntedSleepClock
	var seat := chair.find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	await physics_frames(5)
	equal(chair.stage, HauntedVigil.EMPTY, "the vigil with a stopped clock")
	game.player.stand()
	await physics_frames(10)
	clock.wind()
	check(clock.going, "winding did not start the clock")
	clock.set_hour(11.4)
	seat.use(game.player)
	await physics_frames(5)
	equal(chair.stage, HauntedVigil.EMPTY, "the vigil long before the hour")
	game.player.stand()
	await physics_frames(10)

	clock.set_hour(11.9)
	seat.use(game.player)
	await physics_frames(5)
	equal(chair.stage, HauntedVigil.TALKING, "the vigil near midnight")
	Engine.time_scale = 6.0
	await get_tree().create_timer(12.0).timeout
	check(chair.her_chair().ghost.presence > 0.05, "she did not start to appear")
	game.player.stand()
	await physics_frames(10)
	equal(chair.stage, HauntedVigil.EMPTY, "the vigil after getting up")
	check(not home.is_rested("adelaide"), "she is at rest though the visitor left")
	check(absf(clock.hour - 11.9) < 0.05, "the clock did not wait: %.2f" % clock.hour)

	seat.use(game.player)
	var began := Time.get_ticks_msec()
	await wait_until(func() -> bool: return home.is_rested("adelaide"), 60.0, "Adelaide to rest")
	print("    the vigil took about %d s" % int((Time.get_ticks_msec() - began) * 6.0 / 1000.0))
	Engine.time_scale = 1.0
	check(clock.hour >= 12.0 or clock.hour < 1.0, "it struck at %.2f" % clock.hour)
	game.player.stand()


func test_haunted_sleep_a_night_in_the_guest_room() -> void:
	var bed := await _go_to("SleepIronBed", Vector3(1.4, 0, 0)) as HauntedGuestBed
	if bed == null:
		return
	var home := HauntedHouse.of(bed)
	check(bed.way_in() != null, "the guest room's door was not found")
	var seat := bed.get_node(^"Pillow1") as Seat
	Engine.time_scale = 6.0
	for restless: bool in [false, true]:
		home.memory["quiet"] = not restless
		seat.use(game.player)
		await physics_frames(3)
		bed.sleep(game.player)
		check(bed.asleep, "not asleep")
		await wait_until(func() -> bool: return not bed.asleep, 25.0, "morning")
		check(not game.player.frozen, "the player cannot move in the morning")
		game.player.stand()
		await physics_frames(10)
	equal(bed.nights, 2, "nights")
	# Getting up ends it at once.
	seat.use(game.player)
	bed.sleep(game.player)
	await wait_until(func() -> bool: return not game.player.frozen, 5.0, "three o'clock")
	game.player.stand()
	await wait_until(func() -> bool: return not bed.asleep, 2.0, "the end of the night after getting up")
	Engine.time_scale = 1.0
	var saved: Variant = bed.capture()
	bed.nights = 0
	bed.restore(saved)
	equal(bed.nights, 3, "nights remembered")


func test_haunted_sleep_linen_goes_down_the_chute() -> void:
	var stack := await _go_to("SleepLinenStack", Vector3(0, 0, 1.0))
	if stack == null:
		return
	_first(stack).use(game.player)
	check(Hands.has(stack, "sheet"), "no sheet in hand")
	_first(stack).use(game.player)
	check(not Hands.has(stack, "sheet"), "the sheet was not put back")
	_first(stack).use(game.player)
	var before := _dropped()
	_first(_props().get_node(^"SleepChute")).use(game.player)
	check(not Hands.has(stack, "sheet"), "the sheet is still in hand")
	await wait_until(func() -> bool: return _dropped() > before, 5.0, "the sheet in the cellar")
	var ghost := _props().get_node(^"SleepPoliteGhost") as HauntedPoliteGhost
	Engine.time_scale = 6.0
	ghost.rise()
	check(ghost.is_up, "the ghost stayed in the hamper")
	await wait_until(func() -> bool: return not ghost.is_up, 20.0, "the ghost to fold itself")
	Engine.time_scale = 1.0
	equal(ghost.met, 1, "times met")


func test_haunted_sleep_the_thread_sews() -> void:
	var thread := await _go_to("SleepRedThread", Vector3(2.2, 0, 1.9))
	if thread == null:
		return
	var cloth := _props().get_node(^"SleepSampler") as HauntedSampler
	var before := cloth.made
	_first(thread).use(game.player)
	check(cloth.made > before, "no stitch was made")
	var saved: Variant = cloth.capture()
	cloth.stitch(0.3)
	cloth.restore(saved)
	check(is_equal_approx(cloth.made, float(saved)), "the stitches were not remembered")


## Everything that can be used in these rooms is used once, to find what fails.
func test_haunted_sleep_everything_can_be_used() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var used := 0
	for prop: Node in _props().get_children():
		if not String(prop.name).begins_with("Sleep"):
			continue
		for thing: Node in prop.find_children("*", "Interactable", true, false):
			var one := thing as Interactable
			if not one.enabled or one.prompt.is_empty():
				continue
			game.player.place((prop as Node3D).to_global(Vector3(0, 0.05, 1.2)), 0.0)
			one.use(game.player)
			used += 1
			await physics_frames(4)
			if one is ActivityStation and (one as ActivityStation).player != null:
				await press(&"leave")
			if game.player.seat != null:
				game.player.stand()
			for page: Node in game.player.get_tree().root.find_children("*", "Document", true, false):
				if (page as Document).player != null:
					await press(&"leave")
			await physics_frames(4)
	check(used > 80, "only %d things to use" % used)
	Engine.time_scale = 6.0
	await get_tree().create_timer(20.0).timeout
	Engine.time_scale = 1.0


func _dropped() -> int:
	return game.floors.floor_root.get_children().filter(func(one: Node) -> bool: return one is Hands.Dropped).size()


func _first(prop: Node) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var prop := _props().get_node_or_null(NodePath(id)) as Node3D
	check(prop != null, "no " + id + " on level %d" % LEVEL)
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(LEVEL) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")
