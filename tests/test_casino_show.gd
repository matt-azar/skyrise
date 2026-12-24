extends CasinoSuite
## The Perihelion Room: the midnight show, the desks, the lamps, the wardrobe and Table 1.


func test_casino_show_run_by_hand_lights_the_star() -> void:
	var stage := await enter("ShowStage") as CasinoShowStage
	var desk := game.floors.floor_root.get_node(^"Generated/Props/ShowDesk") as CasinoShowDesk
	await stand(desk, Vector3(0, 0, 0.85))
	await use(desk._station, "the stage manager's desk")
	equal(game.player.station, desk._station, "station in use")
	var tables := get_tree().get_nodes_in_group(&"casino_show_tables")
	equal(stage.curtain_open, false, "the curtain before the show")
	await press(&"fire")
	check(stage.is_on() and stage.called, "Space does not start the show")
	equal(stage.go(), &"", "a cue could be thrown at once")
	for cue: int in CasinoShowCues.SHEET.size():
		var at := CasinoShowCues.time_of(cue)
		var covered := cue % 7 == 6 # Missing some is forgiven.
		stage.clock = at + (CasinoShowCues.GOOD - 0.05 if covered else -0.2)
		if not covered:
			if cue % 2 == 0:
				await press(&"fire")
			else:
				await _key(KEY_1 + int(CasinoShowCues.SHEET[cue][2]))
		await wait_until(func() -> bool: return stage.next > cue, 2.0, "cue %d" % cue)
		equal(stage.marks[cue], &"covered" if covered else &"spot_on", "cue %d" % cue)
		if cue == 9:
			check(stage.gowns == "gowns" and stage.hats_down and stage.curtain_open, "the kick line isn't on")
		elif cue == 14:
			check(stage.gowns == "dinah" and stage.microphone_up and stage.look == "single", "the ballad isn't set")
	check(stage.tables_lit > 14 and stage.tables_lit < tables.size(), "%d tables lit" % stage.tables_lit)
	equal(stage.comet_state, "burn", "the comet at the end")
	stage.clock = CasinoShowCues.LENGTH - 0.3
	await wait_until(func() -> bool: return not stage.is_on(), 3.0, "the end")
	check(Casino.has_star(stage, "show"), "no star for the show")
	equal(Casino.chips(stage), Casino.START + 50, "chips in the envelope")
	equal(stage.runs(), 1, "shows run")
	check(int(Casino.book(stage, "show").best) > 70, "the best night")
	await _leave()
	# Afterwards the tape can run it, for somebody in a seat.
	var tape := game.floors.floor_root.get_node(^"Generated/Props/ShowTape") as CasinoShowTape
	for i: int in 3:
		tape.wind()
	equal(tape.chosen, 3, "the last reel")
	tape.play()
	check(stage.is_on() and not stage.called, "the tape doesn't run the show")
	stage.clock = CasinoShowCues.time_of(4) - 0.05
	await wait_until(func() -> bool: return stage.next == 5, 2.0, "the tape's cues")
	stage.clock = CasinoShowCues.LENGTH
	await wait_until(func() -> bool: return not stage.is_on(), 2.0, "the tape's end")
	equal(stage.runs(), 2, "shows after the tape")


func test_casino_show_effects_can_be_played_with_and_are_kept() -> void:
	var stage := await enter("ShowStage") as CasinoShowStage
	var desk := game.floors.floor_root.get_node(^"Generated/Props/ShowBoothDesk") as CasinoShowDesk
	await stand(desk, Vector3(0, 0, 0.9))
	await use(desk._station, "the desk in the booth")
	for lever: int in 6:
		await _key(KEY_1 + lever)
	check(stage.curtain_open and stage.look == "gold" and stage.scenery == "heavens" and stage.gowns == "gowns" and stage.turning > 0.0 and stage.comet_state == "come", "a lever did nothing")
	await _leave()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(stage.capture()))
	for lever: int in 6:
		stage.nudge(lever)
	stage.restore(kept)
	check(stage.curtain_open and stage.scenery == "heavens" and stage.gowns == "gowns" and stage.comet_state == "come", "the stage forgot itself")
	# The board, a rope and the follow spot.
	var board := game.floors.floor_root.get_node(^"Generated/Props/ShowDimmer") as CasinoShowDimmer
	await stand(board, Vector3(0, 0, 1.1))
	await use(board._station, "the dimmer board")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return stage.levels[0] < 0.5, 3.0, "the footlights to go down")
	Input.action_release(&"back")
	await _leave()
	board.set_level(3, 1.0)
	check(get_tree().get_nodes_in_group(&"casino_show_tables").all(func(one: Node) -> bool: return bool(one.get(&"on"))), "a table stayed dark")
	var spot := game.floors.floor_root.get_node(^"Generated/Props/ShowSpot1") as CasinoShowSpot
	await stand(spot, Vector3(0, 0, 0.95))
	await use(spot._station, "the follow spot")
	check(spot.is_lit(), "the spot is dark")
	var before := spot.aim
	Input.action_press(&"right")
	await physics_frames(20)
	Input.action_release(&"right")
	check(spot.aim.x < before.x - 0.05, "the spot doesn't swing")
	await press(&"fire")
	equal(spot.gel, 1, "the color")
	await _leave()
	check(not spot.is_lit(), "the spot stayed on")
	var ropes := game.floors.floor_root.get_node(^"Generated/Props/ShowRopes") as CasinoShowRopes
	await stand(ropes, Vector3(-0.75, 0, 1.0))
	await use(ropes.get_children().filter(func(one: Node) -> bool: return one is Interactable)[0] as Interactable, "the curtain rope")
	equal(stage.curtain_open, false, "the curtain after the rope")


func test_casino_show_wardrobe_goes_on_stage() -> void:
	var stage := await enter("ShowStage") as CasinoShowStage
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	var rail := props.get_node(^"ShowRail") as CasinoShowRail
	var form := props.get_node(^"ShowForm1") as CasinoShowForm
	var stand_ := props.get_node(^"ShowHat4") as CasinoShowHat
	await stand(rail, Vector3(0.5, 0, 1.2))
	await use(rail._uses[4], "a gown on the rail")
	check(Hands.has(rail, "casino_gown:4"), "no gown in hand")
	await stand(form, Vector3(0, 0, 1.1))
	await use(form._gown_use, "the form")
	equal(CasinoShowLook.on_form(form, "gowns", 0), 4, "the gown on the form")
	check((stage._dancers[0].get_node(^"Dress") as MeshInstance3D).mesh == CasinoShowLook.gown_mesh(4), "the stage has the old gown")
	await stand(stand_, Vector3(0, -1.06, 1.0))
	await use(stand_._use, "a headdress")
	equal(CasinoShowLook.worn(form), 3, "the headdress on")
	form._hat_use.use(game.player)
	equal(CasinoShowLook.worn(form), -1, "the headdress off")
	equal(CasinoShowLook.on_form(form, "hats", 0), 3, "the headdress on the form")
	var house := casino()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(house.capture()))
	house.restore({})
	equal(CasinoShowLook.on_form(form, "gowns", 0), 0, "the gown in a new game")
	house.restore(kept)
	check(stage._hats[0].mesh == CasinoShowLook.hat_mesh(3), "the stage forgot the headdress")
	var mirror := props.get_node(^"ShowMirror1") as CasinoShowMirror
	mirror.write()
	var said: Dictionary = JSON.parse_string(JSON.stringify(mirror.capture()))
	mirror.write()
	mirror.restore(said)
	equal(mirror.scrawl, 0, "the writing on the mirror")


func test_casino_show_first_table_keeps_its_lamp() -> void:
	var table := await enter("ShowReserved") as CasinoShowReserved
	await stand(table, Vector3(0.9, 0, -1.4))
	await look_at_point(table.global_position + Vector3.UP * 0.85)
	table._handle.use(game.player)
	await physics_frames(130)
	check(not table.on, "the lamp came on in plain sight")
	await look_at_point(game.player.global_position + Vector3(1.0, 1.5, -6.0))
	await wait_until(func() -> bool: return table.on, 3.0, "the lamp behind the player's back")
	var kept: Dictionary = JSON.parse_string(JSON.stringify({"on": false, "seen": 3}))
	table.restore(kept)
	check(table.on and table.seen == 3 and table._things.get_child_count() > 0, "nothing was left on the table")


## The camera takes a moment to come back.
func _leave() -> void:
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code as Key
		event.physical_keycode = code as Key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
