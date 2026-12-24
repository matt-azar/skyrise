extends TestSuite
## The touch pool, the listening set, the recorder and the tide table.


func _place(kind: String, values := {}, away := 1.7) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	for key: String in values:
		made.set(key, values[key])
	made.position = game.floors.floor_root.to_local(game.player.global_position + Vector3(0, 0, -away))
	game.floors.floor_root.add_child(made)
	return made


func _pass(prop: Node3D, seconds: float) -> void:
	for i: int in int(seconds / 0.04):
		prop.call(&"_process", 0.04)


func test_everything_builds() -> void:
	await start_game()
	for kind: String in ["aq_touch_pool", "aq_hydrophone", "aq_swivel_chair", "aq_acoustic_cones", "aq_tape_deck", "aq_tape_shelf", "aq_tide_table", "aq_hand_sink", "aq_hum"]:
		var made := _place(kind)
		await get_tree().process_frame
		made.queue_free()
	for side: String in ["floor", "wall", "ceiling"]:
		_place("aq_ripple_light", {"on": side}).queue_free()


func test_touch_pool() -> void:
	await start_game()
	var pool := _place("aq_touch_pool") as PoolTouch
	pool._station.use(game.player)
	equal(game.player.station, pool._station, "station in use")
	pool._goal = Vector2(0.4, 0.1)
	_pass(pool, 2.0)
	check(pool.in_water, "the hand is not in the water")
	check(pool.still_for > 0.5, "the hand never kept still")
	var stroked := 0.0
	for i: int in 30:
		_pass(pool, 1.0)
		for skate: PoolSkate in pool.skates:
			if skate.position.y > PoolTouch.WATER - 0.1 and Vector2(skate.position.x, skate.position.z).distance_to(Vector2(0.4, 0.1)) < 0.3:
				stroked += 1.0
	check(stroked > 0.0 and pool._touched.has("skate"), "no skate came up")
	pool.fright = 1.0
	pool.skates[0].position = Vector3(0.5, 0.4, 0.1)
	pool.skates[0].swim(0.04)
	equal(pool.skates[0].mood, PoolSkate.Mood.FLEE, "a frightened skate")
	_pass(pool, 60.0)
	check(Facts.has("device_used:touch_pool_company"), "nobody else came")
	for skate: PoolSkate in pool.skates:
		check(PoolTouch.depth_in(Vector2(skate.position.x, skate.position.z)) > 0.0, "a skate left the pool")
	pool._reach = 1.0
	pool.hand_at = Vector3(pool.stars[1].at.x, 0.3, pool.stars[1].at.y + 0.03)
	for i: int in 30:
		pool._reach = 1.0
		pool._feel_around(0.04)
	equal(pool.held_star, pool.stars[1], "star in hand")
	var saved: Variant = JSON.parse_string(JSON.stringify(pool.capture()))
	pool._station.leave()
	equal(pool.held_star, null, "star after leaving")
	pool.restore(saved)
	check(pool._touched.has("star"), "the pool forgot the star")


func test_hydrophone() -> void:
	await start_game()
	var hydrophone := _place("aq_hydrophone") as PoolHydrophone
	hydrophone._station.use(game.player)
	for i: int in PoolHydrophone.SIGNALS.size():
		var facts := PoolHydrophone.SIGNALS[i]
		hydrophone.bearing = deg_to_rad(float(facts.bearing))
		hydrophone.tuned = PoolHydrophone.place_of(float(facts.hertz))
		equal(hydrophone.clearest(), i, "the clearest signal at %s" % facts.id)
		hydrophone._ask()
		hydrophone._answer(hydrophone._right_answer)
	equal(hydrophone.logged.size(), 10, "signals in the log")
	_pass(hydrophone, 1.0)
	hydrophone._wear(true)
	var room := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	check(AudioServer.get_bus_volume_db(room) < -20.0, "the room is still loud")
	hydrophone._station.leave()
	equal(AudioServer.get_bus_volume_db(room), 0.0, "room volume afterward")
	var saved: Variant = JSON.parse_string(JSON.stringify(hydrophone.capture()))
	hydrophone.logged.clear()
	hydrophone.restore(saved)
	equal(hydrophone.logged.size(), 10, "signals after loading")


func test_tapes() -> void:
	await start_game()
	var deck := _place("aq_tape_deck") as PoolTapeDeck
	var shelf := _place("aq_tape_shelf") as PoolTapeShelf
	await get_tree().process_frame
	check(not shelf._boxes["nights"].visible, "the tape on the recorder is also on the shelf")
	shelf._use(game.player, "blank")
	equal(PoolTapeDeck.carried_tape(shelf), "blank", "tape in hand")
	deck._swap(game.player)
	equal(deck.tape, "blank", "tape on the recorder")
	equal(PoolTapeDeck.carried_tape(shelf), "nights", "tape taken off")
	shelf._use(game.player, "nights")
	check(shelf._boxes["nights"].visible, "the tape was not put back")
	deck._run(true)
	_pass(deck, 3.0)
	check(deck._voice.is_speaking(), "the tape says nothing")
	var saved: Variant = JSON.parse_string(JSON.stringify(deck.capture()))
	deck.put_on("whale")
	deck.restore(saved)
	equal(deck.tape, "blank", "tape after loading")
	for id: String in PoolTapeDeck.TAPES:
		for line: String in PoolTapeDeck.TAPES[id].lines:
			check(not Voice.text_of("aquarium_pool/" + line).is_empty(), "no line " + line)


func test_tide_table() -> void:
	await start_game()
	var table := _place("aq_tide_table") as PoolTide
	table._station.use(game.player)
	table._lever_at = -1.0
	_pass(table, 1.5)
	check(table._loudest > 0.002, "the paddle made no waves")
	table.drop_boat(Vector2(-1.0, 0.5))
	table.wanted = PoolTide.HIGH
	_pass(table, 12.0)
	check(table.level > PoolTide.HIGH - 0.01, "the water did not rise")
	check(table.lit_floor > 30, "nobody took the stairs")
	var toy: Dictionary = table.boats[-1]
	check((toy.node as Node3D).position.y > PoolTide.HIGH - 0.06, "the boat sank")
	var saved: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.wanted = PoolTide.LOW
	_pass(table, 9.0)
	check((toy.node as Node3D).position.y < PoolTide.HIGH - 0.02, "the boat hangs in the air")
	table.restore(saved)
	equal(table.boats.size(), 3, "boats after loading")
	check(table.level > PoolTide.HIGH - 0.01, "the water forgot how high it was")


func test_a_visitor_can_reach_them() -> void:
	await start_game()
	for case: Array in [["aq_touch_pool", 2.3, ^"Station"], ["aq_hydrophone", 1.4, ^"Station"], ["aq_hydrophone", 1.3, ^"Logbook"], ["aq_tide_table", 1.7, ^"Station"]]:
		var made := _place(case[0], {}, case[1])
		await physics_frames(3)
		var there := made.get_node(case[2] as NodePath) as PropStation
		await look_at_point(there.global_position)
		await get_tree().process_frame
		await use(there, "%s of %s" % [case[2], case[0]])
		equal(game.player.station, there, "station in use")
		await press(&"leave")
		equal(game.player.station, null, "station after leaving")
		made.queue_free()
		await physics_frames(40) # The eyes come back.
