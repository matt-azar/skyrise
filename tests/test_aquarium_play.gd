extends TestSuite
## The school lamp in the Blue Hour and the hand on the glass of the kelp tank.


func _prop(id: String) -> Prop:
	if game == null:
		await start_on(4)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Prop
	check(found != null, "no prop called " + id)
	return found


func _start(prop: Prop) -> PropStation:
	game.player.place(prop.to_global(Vector3(0, 0.02, 0.8)))
	await physics_frames(3)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, station.prompt)
	check(station.in_use(), "%s did not start" % prop.name)
	return station


func _saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


func test_aquarium_school_follows_the_lamp() -> void:
	var lamp := await _prop("PlayLamp") as AqPlayLamp
	var station := await _start(lamp)
	var tank := Tank.find(lamp, "ocean")
	var school := tank.get_node(^"Sardine") as Shoal
	check(school.lure != Vector3.INF, "the school has no light to follow")
	# Led slowly in a small round, they all come.
	var time := 0.0
	while time < 90.0 and lamp.most < 110:
		var delta := get_process_delta_time()
		time += delta
		lamp._aim = Vector2(0.1 + 0.13 * sin(time * 1.0), 0.5 + 0.06 * cos(time * 1.0))
		await get_tree().process_frame
	print("school: %d of 150 after %.0f s, keen %.2f" % [lamp.most, time, lamp._keen])
	check(lamp.most >= 110, "only %d fish came" % lamp.most)
	# And they lose interest when it stands still.
	await wait_until(func() -> bool: return lamp._keen < 0.05, 20.0, "the school tired of a still light")
	var state: Variant = _saved(lamp)
	var most := lamp.most
	var before := tank.lamp_now
	station.leave()
	await physics_frames(3)
	check(school.lure == Vector3.INF, "the lamp is off, but the school still follows it")
	check(tank.lamp_now != before, "the light stayed in the water")
	lamp.restore({})
	equal(lamp.most, 0, "most of nothing")
	lamp.restore(state)
	equal(lamp.most, most, "most after a load")
	await wait_until(func() -> bool: return not lamp.is_processing(), 5.0, "the lamp out")


func test_aquarium_garibaldi_come_to_the_hand() -> void:
	var glass := await _prop("PlayHand") as AqPlayHand
	var station := await _start(glass)
	await _until_known(glass, AqPlayHand.Likes.STILL, func(_time: float) -> void: pass)
	await _until_known(glass, AqPlayHand.Likes.SLOW, func(time: float) -> void: glass._goal = Vector2(0.45 * sin(time * 0.6), 1.4))
	await _until_known(glass, AqPlayHand.Likes.COMPANY, func(_time: float) -> void: pass)
	await _until_known(glass, AqPlayHand.Likes.LOW, func(_time: float) -> void: glass._goal = Vector2(0.2, 0.7))
	await _until_known(glass, AqPlayHand.Likes.HIGH, func(_time: float) -> void: glass._goal = Vector2(0.2, 2.2))
	glass._goal = Vector2(0, 1.4)
	await press(&"fire")
	check(glass._drum > 0.0, "the fingers do not drum")
	await _until_known(glass, AqPlayHand.Likes.DRUM, func(time: float) -> void:
		if fmod(time, 1.0) < 0.05:
			glass.drum())
	# From now on they all follow.
	glass._goal = Vector2(1.0, 1.2)
	await wait_until(func() -> bool: return glass._friends_here() >= 5, 20.0, "the fish following the hand")
	var state: Variant = _saved(glass)
	station.leave()
	await physics_frames(3)
	check(not (Tank.find(glass, "kelp").get_node(^"Garibaldi") as Shoal).minder.is_valid(), "the fish still wait for a hand")
	glass.restore({})
	equal(glass.known.count(true), 0, "friends after an empty save")
	glass.restore(state)
	equal(glass.known.count(true), 6, "friends after a load")


func _until_known(glass: AqPlayHand, who: int, how: Callable) -> void:
	var time := 0.0
	while not glass.known[who] and time < 40.0:
		how.call(time)
		time += get_process_delta_time()
		await get_tree().process_frame
	print("%s came after %.1f s" % [AqPlayHand.NAMES[who], time])
	check(glass.known[who], "%s never came" % AqPlayHand.NAMES[who])
