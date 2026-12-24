extends CasinoSuite
## The sign yard, Hob Pickett's workshop and the old roadside sign.


func _key(code: Key, letter := 0) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter if down else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Holds Space until something is true.
func _hold_until(condition: Callable, what: String) -> void:
	await physics_frames(3)
	Input.action_press(&"fire")
	await wait_until(condition, 12.0, what)
	Input.action_release(&"fire")
	await physics_frames(3)


## Lets the camera come back to the player's own eyes.
func _look_up() -> void:
	await physics_frames(45)


func _sit(thing: PropStation, at: Vector3) -> void:
	await stand(thing.get_parent() as Node3D, at)
	await use(thing, String(thing.get_parent().name))
	await physics_frames(4)
	check(thing.in_use(), "nobody is at " + String(thing.get_parent().name))


func _enter_yard(prop: String) -> Node3D:
	if game == null:
		await start_game()
		await game.floors.load_floor(64)
		game.elevator.place_at(64)
		await physics_frames(3)
	return await enter(prop)


## Bends the pattern on the bench to its lines, as a player would.
func _bend_all(bench: CasinoNeonBench) -> void:
	var turns: Array = CasinoNeonPiece.pattern(bench.piece.id).turns
	for i: int in turns.size():
		var tries := 0
		while (bench.piece.angles as Array).size() == i and tries < 4:
			tries += 1
			await _hold_until(func() -> bool: return bench.heat > 0.9, "hot glass")
			await wait_until(func() -> bool: return bench.stage == CasinoNeonBench.Stage.BEND and bench._lift < 0.5, 3.0, "the glass on the paper")
			var way := &"left" if float(turns[i]) > bench.angle else &"right"
			Input.action_press(way)
			await wait_until(func() -> bool: return absf(bench.angle - float(turns[i])) < 5.0 or bench.stage != CasinoNeonBench.Stage.BEND, 6.0, "the bend")
			Input.action_release(way)
			await press(&"fire")
			await wait_until(func() -> bool: return bench.stage != CasinoNeonBench.Stage.BEND, 6.0, "the bend to set")
		check((bench.piece.angles as Array).size() == i + 1, "bend %d never took" % i)


func _finish_tube(bench: CasinoNeonBench, gas: Key) -> void:
	for i: int in 2:
		await _hold_until(func() -> bool: return bench.heat > 0.85, "a hot joint")
	equal(bench.stage, CasinoNeonBench.Stage.PUMP, "after two joints")
	await _hold_until(func() -> bool: return bench.stage == CasinoNeonBench.Stage.GAS, "empty glass")
	await _key(gas)
	equal(bench.stage, CasinoNeonBench.Stage.READY, "after the gas")
	await press(&"fire")
	equal(bench.stage, CasinoNeonBench.Stage.LIT, "after the switch")


func test_casino_neon_bends_hangs_and_keeps_a_sign() -> void:
	var bench := await _enter_yard("NeonBench") as CasinoNeonBench
	var station := bench.get_node(^"Station") as PropStation
	await _sit(station, Vector3(-0.4, 0, 0.95))
	await press(&"right") # The falling star.
	await press(&"fire")
	equal(bench.stage, CasinoNeonBench.Stage.GLASS, "after choosing a pattern")
	await _key(KEY_2)
	equal(bench.piece.glass, "green", "the glass")
	await _bend_all(bench)
	await _finish_tube(bench, KEY_2)
	equal(CasinoNeonPiece.color_name(bench.piece), "green", "argon in green glass")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(bench.capture()))
	await _key(KEY_1)
	check(Hands.has(bench, "casino_neon_tube:star"), "the sign is not in hand")
	equal(bench.stage, CasinoNeonBench.Stage.CHOOSE, "the empty bench")
	await _look_up()
	var wall := await _enter_yard("NeonHooks") as CasinoNeonHooks
	await stand(wall, Vector3(-0.8 + 1.62, 0, 1.3))
	await use(wall._faces[6], "an empty pair of hooks")
	check(Hands.carried(wall) == null, "the sign is still in hand")
	equal(wall.signs[6].piece.id, "star", "what hangs there")
	var hung: Dictionary = JSON.parse_string(JSON.stringify(wall.capture()))
	await use(wall._hooks[6], "the hooks")
	check((wall.signs[6] as Dictionary).is_empty(), "it is still on the wall")
	Hands.of(game.player).discard()
	wall.restore(hung)
	equal(wall.signs[6].piece.glass, "green", "the sign after loading")
	bench.restore(kept)
	equal(bench.stage, CasinoNeonBench.Stage.LIT, "the bench after loading")
	bench.restore({})


func test_casino_neon_writes_a_word() -> void:
	var bench := await _enter_yard("NeonBench") as CasinoNeonBench
	var station := bench.get_node(^"Station") as PropStation
	await _sit(station, Vector3(-0.4, 0, 0.95))
	await press(&"left") # The last sheet is blank.
	await press(&"fire")
	equal(bench.stage, CasinoNeonBench.Stage.WORD, "a blank sheet")
	for letter: String in "EH Q":
		await _key(OS.find_keycode_from_string(letter) if letter != " " else KEY_SPACE, letter.unicode_at(0))
	equal(bench.piece.word, "EH Q", "the word on the paper")
	await _key(KEY_BACKSPACE)
	await _key(KEY_BACKSPACE)
	await _key(KEY_ENTER)
	await _key(KEY_1)
	for i: int in 2:
		await _hold_until(func() -> bool: return bench.heat > 0.8, "a hot letter")
	equal(bench.stage, CasinoNeonBench.Stage.WELD, "after two letters")
	await _finish_tube(bench, KEY_1)
	equal(CasinoNeonPiece.title_of(bench.piece), "\"EH\" in red-orange", "the finished word")
	await _key(KEY_3)
	equal(bench.stage, CasinoNeonBench.Stage.CHOOSE, "after breaking it up")
	station.leave()


func test_casino_neon_old_sign_lights_its_star() -> void:
	var sign_ := await _enter_yard("NeonOldSign") as CasinoNeonOldSign
	var rack := await _enter_yard("NeonShelf") as CasinoNeonRack
	sign_.throw()
	check(not sign_.on, "a dead sign lit")
	# The service box.
	await stand(sign_, Vector3(0.1, 0, 1.35))
	await use(sign_._door_handle, "the service box")
	await wait_until(func() -> bool: return sign_._door.rotation.y < -1.95, 2.0, "the door")
	await use(sign_._iron_handle, "the dead transformer")
	check(not sign_._iron.visible, "the dead transformer is still in")
	await stand(rack, Vector3(0.1, 0, 1.2))
	var shelf_handles := rack.find_children("*", "Interactable", true, false)
	await use(shelf_handles[1] as Interactable, "the shelf of transformers")
	check(Hands.has(sign_, CasinoNeonOldSign.SPARE), "no transformer in hand")
	await stand(sign_, Vector3(0.1, 0, 1.35))
	await use(sign_._iron_handle, "the empty bolts")
	check(sign_.has_transformer, "the transformer is not in")
	# The flasher.
	await _sit(sign_._flasher, Vector3(0.1, 0, 1.3))
	for i: int in 6:
		while sign_.cams[i] != i:
			await press(&"forward")
		await press(&"right")
	await press(&"fire")
	await wait_until(func() -> bool: return not sign_._turning, 6.0, "one turn of the drum")
	sign_._flasher.leave()
	await _look_up()
	# The O.
	await stand(rack, Vector3(-0.3, 0, 1.2))
	await use(shelf_handles[0] as Interactable, "the spare O")
	await stand(sign_, Vector3(-0.84, 0, 1.4))
	await use(sign_._o_handle, "the gap where the O was")
	check(not sign_.o_piece.is_empty(), "the O is not in")
	# The nest and the wire.
	await _sit(sign_._ladder, Vector3(2.12, 0, 1.6))
	await press(&"fire")
	check(sign_.nest_moved, "the nest is still there")
	await _hold_until(func() -> bool: return sign_.wire >= 1.0, "the wire")
	sign_._ladder.leave()
	await _look_up()
	equal(sign_.faults(), 0, "faults")
	await stand(sign_, Vector3(-1.45, 0, 1.4))
	var main := sign_._switch.get_parent().get_children().filter(func(node: Node) -> bool: return node is Interactable and (node as Interactable).prompt == "Throw the main switch")
	await use(main[0], "the main switch")
	await wait_until(func() -> bool: return Casino.has_star(sign_, "neon"), 12.0, "the star")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(sign_.capture()))
	sign_.restore({})
	check(not sign_.on and sign_.faults() == 4, "the sign is whole in an empty game")
	sign_.restore(kept)
	check(sign_.on and sign_.faults() == 0, "the sign went out while loading")


func test_casino_neon_yard_switches_letters_and_paint() -> void:
	for id: String in ["Horse", "Lamp", "Slipper", "Martini", "Diver", "Motel", "Duck", "Rocket"]:
		var one := await _enter_yard("Neon" + id) as CasinoNeonSign
		var was := one.on
		var out := one.to_local(one.to_global(one.box_at)) + Vector3(0.05, 0, 1.0)
		await stand(one, Vector3(out.x, 0, out.z))
		await use(one._handle, "the switch of the " + id.to_lower())
		check(one.on != was, id + " did not change")
		one.restore(JSON.parse_string(JSON.stringify(one.capture())))
		check(one.on != was, id + " forgot")
	var chair := await _enter_yard("NeonChair") as CasinoNeonChair
	var letter := await _enter_yard("NeonLetterV") as CasinoNeonLetter
	check(not letter.lit, "the letter was lit already")
	await stand(chair, Vector3(0, 0, 0.9))
	await look_at_point(letter.to_global(letter.at))
	(chair.get_node(^"Seat1") as Seat).use(game.player)
	game.player.yaw = (chair.get_node(^"Seat1") as Seat).facing()
	await physics_frames(30)
	check(not letter.lit, "the letter came on while somebody looked")
	game.player.yaw += PI
	await wait_until(func() -> bool: return letter.lit, 3.0, "the letters, behind the player's back")
	game.player.stand()
	await _look_up()
	var panel := await _enter_yard("NeonEasel") as CasinoNeonPaint
	await _sit(panel.get_node(^"Station") as PropStation, Vector3(0, 0, 1.1))
	await press(&"forward")
	await press(&"fire")
	equal(panel.colors[0], 2, "the sky")
	(panel.get_node(^"Station") as PropStation).leave()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(panel.capture()))
	panel.restore({})
	equal(panel.colors[0], -1, "a new panel")
	panel.restore(kept)
	equal(panel.colors[0], 2, "the sky after loading")
