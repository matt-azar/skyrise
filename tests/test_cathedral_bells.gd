extends CathedralSuite
## The ropes, the great clock and the belfry, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words):
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _type(station: PropStation, key: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	station.pressed.emit(event)


## Takes a rope and pulls it whenever the lantern says so, until the touch is over.
func _ring_along(ring: CathedralBellsRing, seconds: float) -> void:
	var done := [false]
	ring.over.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
	var deadline := Engine.get_physics_frames() + int(seconds * Engine.physics_ticks_per_second)
	while not done[0]:
		if ring.is_due() and ring._beat >= ring._due(ring._my_row) - 0.05:
			ring.pull_mine()
		if Engine.get_physics_frames() > deadline:
			check(false, "the touch did not end: row %d of %d, beat %.1f" % [ring.row, ring.rows.size(), ring._beat])
			return
		await get_tree().physics_frame


func test_cathedral_bells_methods_are_true() -> void:
	for id: String in CathedralBellsRing.TOUCHES:
		var rows: Array = CathedralBellsMethods.touch(id).rows
		equal(rows.size() % 2, 0, id + " ends at backstroke")
		equal(rows[-1], CathedralBellsMethods.ROUNDS, id + " comes round")
		for i: int in range(1, rows.size()):
			for bell: int in range(1, 9):
				check(absi(rows[i].find(bell) - rows[i - 1].find(bell)) <= 1, "%s: bell %d jumps at row %d" % [id, bell, i])
	for id: String in ["hunt", "bob", "course"]:
		var seen: Dictionary[Array, bool] = {}
		var rows: Array = CathedralBellsMethods.touch(id).rows
		for row: Array in rows.slice(2, rows.size() - 2):
			check(not seen.has(row), "%s rings %s twice" % [id, row])
			seen[row] = true
		equal(seen.size(), {"hunt": 16, "bob": 56, "course": 84}[id], "changes in " + id)
	check([1, 3, 5, 7, 2, 4, 6, 8] in (CathedralBellsMethods.touch("calls").rows as Array), "the call changes never reach Queens")


func test_cathedral_bells_rope() -> void:
	var ring := await enter("BellsRing", 78) as CathedralBellsRing
	var rope := ring.get_node(^"Rope4") as PropStation
	var heard: Array[int] = []
	cathedral().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rang":
			heard.append(about.bell))
	await stand(ring, rope.position * Vector3(1.4, 0, 1.4))
	await use(rope, "the fourth rope")
	equal(ring.mine, 4, "the bell in hand")
	ring.pull_mine()
	await wait_until(func() -> bool: return heard == [4], 2.0, "the bell to be chimed")
	ring.gap = 0.25
	_type(rope, KEY_3)
	check(ring.is_ringing(), "nobody began to ring")
	await _ring_along(ring, 120.0)
	check(ring.rung.has("hunt"), "Plain Hunt was not remembered")
	check(ring.up, "the bells were not left up")
	equal(ring.clean, ring.pulled, "clean blows")
	equal(heard.slice(-8), CathedralBellsMethods.ROUNDS, "the last row")
	await press(&"leave")
	equal(ring.mine, 0, "the rope was not let go")
	await wait_until(func() -> bool: return not ring.up and not ring.is_moving(), 60.0, "the bells to be rung down")
	check(absf(ring.angle(8)) < 1.0, "the tenor did not come to rest")


func test_cathedral_bells_band_waits() -> void:
	var ring := await enter("BellsRing", 78) as CathedralBellsRing
	ring.gap = 0.25
	(ring.get_node(^"Rope2") as PropStation).use(game.player)
	ring.begin("rounds")
	await wait_until(func() -> bool: return ring._waited > 1.0, 40.0, "the band to wait")
	var at := ring._beat
	await physics_frames(30)
	equal(ring._beat, at, "the beat went on without the player")
	ring.pull_mine()
	await physics_frames(20)
	check(ring._beat > at, "the band did not go on")
	(ring.get_node(^"Rope2") as PropStation).leave()
	await wait_until(func() -> bool: return ring.up, 60.0, "the band to finish by itself")
	check(ring.rung.is_empty(), "it counted though the player left")


func test_cathedral_bells_touch_is_the_duty() -> void:
	var ring := await enter("BellsRing", 78) as CathedralBellsRing
	ring.gap = 0.25
	(ring.get_node(^"Rope7") as PropStation).use(game.player)
	check(ring.begin("rounds"), "rounds did not begin")
	await _ring_along(ring, 60.0)
	check(not cathedral().has_kept("bells"), "rounds alone were counted")
	check(ring.begin("hunt"), "Plain Hunt did not begin")
	await _ring_along(ring, 60.0)
	await wait_until(func() -> bool: return cathedral().has_kept("bells"), 10.0, "the duty")
	check(cathedral().memory.get("bells_home", false), "the touch was not remembered")


func test_cathedral_bells_names() -> void:
	var tower := await enter("BellsBelfry", 79) as CathedralBellsBelfry
	equal(tower._about.size(), 8, "bells with names")
	for bell: Dictionary in tower._about:
		check(not String(bell.name).is_empty() and not String(bell.line).is_empty(), "a bell has no name or verse")
	var board := await enter("BellsNames", 78) as CathedralBellsBoard
	var words := "\n".join(board.find_children("*", "Label3D", true, false).map(func(label: Node) -> String: return (label as Label3D).text))
	for bell: Dictionary in tower._about:
		check(words.contains(String(bell.name)), "%s is not on the board" % bell.name)


func test_cathedral_bells_clock() -> void:
	var clock := await enter("BellsClock", 78) as CathedralBellsClock
	await stand(clock, Vector3(1.75, 0, 0.0))
	await wait_until(clock.is_processing, 3.0, "the works to turn")
	var before := (clock._wheels["escape"] as Node3D).rotation.x
	await get_tree().create_timer(3.1).timeout
	var turned := (clock._wheels["escape"] as Node3D).rotation.x - before
	check(absf(turned - TAU / 30.0) < TAU / 58.0, "the escape wheel turned %.3f in one swing" % turned)
	# An hour of the center wheel is 40 turns of the escape wheel.
	var center := (clock._wheels["center"] as Node3D).rotation.x
	clock._now += 3600.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(absf(absf((clock._wheels["center"] as Node3D).rotation.x - center) - TAU) < 0.02, "the center wheel does not turn once in an hour")
	for id: String in ["WindGoing", "WindStriking"]:
		var crank := clock.get_node(NodePath(id)) as PropStation
		await stand(clock, Vector3(1.55, 0, crank.position.z * 0.9))
		await use(crank, id)
		await physics_frames(5)
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return clock.wound[0 if id == "WindGoing" else 1] >= 0.999, 25.0, "the weight to come up")
		Input.action_release(&"fire")
		await press(&"leave")
		await get_tree().create_timer(0.7).timeout
	check(cathedral().has_kept("clockwork"), "winding was not ticked")
	check(clock.set_by(9.0) and clock.is_right(), "the hands did not catch at the right time")
	var kept: Dictionary = clock.capture()
	kept.at = float(kept.at) - 4.0 * 86400.0
	clock.restore(JSON.parse_string(JSON.stringify(kept)))
	check(absf(clock.wound[0] - 0.5) < 0.02, "four days did not use half the line, but left %.2f" % clock.wound[0])
	kept.at = float(kept.at) - 6.0 * 86400.0
	clock.restore(kept)
	check(not clock.is_going(), "ten days did not stop it")


func test_cathedral_bells_strike() -> void:
	var clock := await enter("BellsClock", 78) as CathedralBellsClock
	await stand(clock, Vector3(1.6, 0, 0.2))
	var heard: Array = []
	cathedral().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what in [&"rang", &"hour"]:
			heard.append(about.values()[0]))
	clock.strike(3)
	await wait_until(func() -> bool: return heard.size() >= 4, 15.0, "three blows, not %s" % [heard])
	equal(heard, [3, 8, 8, 8], "the hour, then the tenor")


func test_cathedral_bells_carillon() -> void:
	var player := await enter("BellsCarillon", 79) as CathedralBellsCarillon
	var keys := player.get_node(^"Station") as PropStation
	await stand(player, Vector3(0, 0, 1.0))
	await use(keys, "the keyboard")
	await get_tree().create_timer(0.7).timeout
	for note: int in [72, 73, 84, 96]:
		var at := game.get_viewport().get_camera_3d().unproject_position(player.to_global(CathedralBellsCarillon._place(note) + Vector3(0, 0, 0.36)))
		equal(player.under(at), note, "the baton under the mouse")
	_type(keys, KEY_ENTER)
	equal(player.tune, "quarters", "the tune")
	_type(keys, KEY_Z) # Not the next one.
	_type(keys, KEY_Z, false)
	equal(player.next, 0, "a wrong note went on")
	while not player.tune.is_empty():
		player.strike(int((player._tunes["quarters"].notes as Array)[player.next][0]))
		await physics_frames(2)
	await wait_until(func() -> bool: return cathedral().has_kept("carillon"), 6.0, "the duty")
	equal(player.played, ["quarters"], "tunes played")


func test_cathedral_bells_belfry() -> void:
	var tower := await enter("BellsBelfry", 79) as CathedralBellsBelfry
	var ring := await enter("BellsRing", 79) as CathedralBellsRing
	var speaking := await enter("BellsTube", 79)
	await stand(speaking, Vector3(0, 0, 0.8))
	await use(_find(speaking, "Call"), "the speaking tube")
	check(ring.is_ringing(), "nobody rang")
	await wait_until(func() -> bool: return absf((tower._bells[7] as Node3D).rotation_degrees.z) > 170.0, 40.0, "the tenor to stand on its head")
	var sign := await enter("BellsSign", 79) as CathedralBellsSign
	await wait_until(func() -> bool: return sign._state.text == "THE BELLS ARE UP", 3.0, "the sign to change")
	ring.stand()
	await wait_until(func() -> bool: return ring.up, 30.0, "the band to stand")


func test_cathedral_bells_chimes() -> void:
	var frame := await enter("BellsChimes", 78) as CathedralBellsChimes
	var ring := await enter("BellsRing", 78) as CathedralBellsRing
	await stand(frame, Vector3(0, 0, 1.1))
	var hold := frame.get_node(^"Station") as PropStation
	await use(hold, "the chiming frame")
	var heard: Array[int] = []
	ring.rang.connect(func(bell: int) -> void: heard.append(bell))
	for key: Key in [KEY_1, KEY_5, KEY_8]:
		_type(hold, key)
	equal(heard, [1, 5, 8] as Array[int], "bells chimed")
