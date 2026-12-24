extends TestSuite
## The machine halls, B5 and B4: every machine is walked up to, used and left.


func _enter(level: int) -> void:
	await start_game()
	await game.floors.load_floor(level)
	game.elevator.place_at(level)
	await settle()


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


## Stands the player at a place measured from a prop, on the floor there.
func _stand(prop: Node3D, at: Vector3) -> void:
	var to := prop.to_global(at)
	for level: int in [-5, -4]:
		if absf(prop.global_position.y - Building.elevation(level)) < 2.8 and prop.global_position.y > Building.elevation(level) - 0.1:
			to.y = Building.elevation(level) + 0.02
	game.player.place(to, 0.0, 0.0)
	await physics_frames(3)


func _use_from(prop: Node3D, at: Vector3, thing: Interactable, what: String) -> void:
	await _stand(prop, at)
	await use(thing, what)


func _reload(level: int) -> void:
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	await settle()


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frames(2)
	await get_tree().process_frame


func _leave(station: PropStation, what: String) -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return not station.in_use(), 3.0, "leaving " + what)
	await get_tree().create_timer(0.8).timeout # The view travels back.


func test_basement_plant_power_by_hand() -> void:
	await _enter(-4)
	var board := _prop("Switchboard") as PlantSwitchboard
	var works := PlantWorks.of(board)
	var basement := Basement.of(board)
	var lamp := game.floors.floor_root.get_node(^"Generated/Lights").get_child(0) as Light3D
	await _use_from(board, Vector3(0, 0, 2.3), board._station, "the switchboard")
	await get_tree().create_timer(0.5).timeout
	await press(&"fire")
	check(not basement.power(), "the main switch did nothing")
	await wait_until(func() -> bool: return board.step == PlantSwitchboard.Step.PRIME and not board._look_out, 12.0, "the halls going dark")
	equal(lamp.light_energy, 0.0, "a lamp with the main open")
	check(works.speed < 0.9, "the wheels never slowed")
	await get_tree().create_timer(1.6).timeout
	await _hold(&"fire", PlantSwitchboard.PRIMING + 0.4)
	equal(board.step, PlantSwitchboard.Step.SPIN, "after priming")
	var deadline := Time.get_ticks_msec() + 25000
	while board.step == PlantSwitchboard.Step.SPIN and Time.get_ticks_msec() < deadline:
		if works.speed < 0.99:
			Input.action_press(&"fire")
		else:
			Input.action_release(&"fire")
		await get_tree().process_frame
	Input.action_release(&"fire")
	equal(board.step, PlantSwitchboard.Step.MATCH, "after spinning up")
	board.phase = 2.0 # Upside down: the breaker must refuse.
	check(not board.try_breaker(), "the breaker held with the needle at the bottom")
	while board.step == PlantSwitchboard.Step.MATCH and Time.get_ticks_msec() < deadline + 25000:
		Input.action_release(&"left")
		Input.action_release(&"right")
		if absf(works.drive - 1.03) > 0.008:
			Input.action_press(&"right" if works.drive < 1.03 else &"left")
		if absf(board.phase) < 0.2:
			await press(&"fire")
		await get_tree().process_frame
	Input.action_release(&"left")
	Input.action_release(&"right")
	await wait_until(func() -> bool: return board.step == PlantSwitchboard.Step.RUNNING and basement.power(), 10.0, "the lights coming back")
	check(lamp.light_energy > 0.0, "the lamps stayed dark")
	await _leave(board._station, "the switchboard")


func test_basement_plant_power_by_lever() -> void:
	await _enter(-4)
	var works := _prop("Works") as PlantWorks
	works.cut()
	await wait_until(func() -> bool: return not works.busy, 12.0, "the lights going out")
	check(not works.basement.power(), "the power is still on")
	var lever := _prop("Autostart") as PlantAutostart
	await _use_from(lever, Vector3(0, 0, 0.9), lever._handle, "the automatic start")
	await wait_until(func() -> bool: return works.basement.power(), 25.0, "the generators starting by themselves")
	equal((_prop("Switchboard") as PlantSwitchboard).step, PlantSwitchboard.Step.RUNNING, "the switchboard")
	# Walking off in the middle of a cut must not leave the halls half dark.
	await wait_until(func() -> bool: return not works.busy, 5.0, "the switchboard settling")
	works.cut()
	await get_tree().create_timer(0.5).timeout
	await game.floors.load_floor(1)
	check(Basement.of(game.floors.floor_root) == null or Basement.of(game.floors.floor_root).power(), "dark upstairs")
	await game.floors.load_floor(-5)
	check((_prop("Works") as PlantWorks).basement.power(), "still dark on coming back")


func test_basement_plant_boiler_and_coal() -> void:
	await _enter(-5)
	var works := _prop("Works") as PlantWorks
	var rack := _prop("Shovels")
	await _use_from(rack, Vector3(0, 0, 1.0), rack._handle, "the shovels")
	check(Hands.has(rack, "plant_shovel"), "no shovel in hand")
	var heap := _prop("BoilerPile")
	var boiler := _prop("Boiler5") as PlantBoiler
	await _stand(heap, Vector3(0.2, 0, -2.6))
	await look_at_point(heap.global_position + Vector3(0, 0.4, 0))
	await press(&"interact")
	check((Hands.carried(rack) as PlantShovel).full, "the shovel is empty")
	await _use_from(boiler, Vector3(-0.6, 0, 1.4), boiler._doors[0], "the fire door")
	await get_tree().create_timer(0.9).timeout
	var before := works.pressure
	var fire := boiler.fires[0]
	await _use_from(boiler, Vector3(-0.8, 0, 1.4), boiler._feeds[0], "the open fire")
	check(works.pressure > before and boiler.fires[0] > fire, "the coal made no steam")
	check(not (Hands.carried(rack) as PlantShovel).full, "the shovel is still full")
	await _use_from(rack, Vector3(0, 0, 1.0), rack._handle, "the shovels again")
	check(not Hands.has(rack, "plant_shovel"), "the shovel was not hung up")
	var pressure := works.pressure
	await _reload(-5)
	boiler = _prop("Boiler5") as PlantBoiler
	check(boiler.open[0] and not boiler.open[1], "the fire doors were forgotten")
	check(absf((_prop("Works") as PlantWorks).pressure - pressure) < 0.01, "the pressure was forgotten")


func test_basement_plant_pipes_and_whistle() -> void:
	await _enter(-5)
	var organ := _prop("Organ") as PlantOrgan
	await _use_from(organ, Vector3(0.26, 0, 1.4), organ._handles[4], "valve 5")
	check(organ.open[4] and organ._voices[4].playing, "valve 5 is silent")
	await _use_from(organ, Vector3(0.26, 0, 1.5), organ._station, "the pipes")
	await press(&"fire")
	await get_tree().create_timer(0.4).timeout
	for note: int in PlantOrgan.TUNE:
		organ.turn(note - 1, true)
		organ.turn(note - 1, false)
	check(organ._answering, "nobody knows the tune")
	await _leave(organ._station, "the pipes")
	var whistle := _prop("Whistle") as PlantWhistle
	var works := PlantWorks.of(whistle)
	var before := works.pressure
	await _use_from(whistle, Vector3(0.36, 0, 1.2), whistle.get_children().filter(func(node: Node) -> bool: return node is Interactable)[0], "the whistle")
	check(whistle.blowing, "the whistle is silent")
	await wait_until(func() -> bool: return not whistle.blowing, 4.0, "the whistle stopping")
	check(works.pressure < before, "the whistle cost no steam")
	var valve := _prop("ValveStands")
	await _use_from(valve, Vector3(0, 0, 1.7), valve._handle, "a stop valve")
	check(valve.shut, "the stop valve did not turn")


func test_basement_plant_crane() -> void:
	await _enter(-4)
	var crane := _prop("CraneStand") as PlantCrane
	await _use_from(crane, Vector3(0, 0, 0.9), crane._station, "the crane")
	await get_tree().create_timer(0.5).timeout
	var from := crane.hook
	await _hold(&"right", 0.8)
	check(crane.hook.x < from.x - 0.5, "the crane went nowhere")
	crane.hook = Vector3(10.4, 1.25, 28.4)
	await press(&"fire")
	equal(crane.carried, 0, "what hangs on the hook")
	await _hold(&"sprint", 1.5)
	check(crane.hook.y > 2.4, "the crate was not lifted")
	check(crane._loads[0].position.y > 1.0, "the crate stayed on the floor")
	# Away in the middle of it, and back.
	await _leave(crane._station, "the crane")
	await _reload(-4)
	crane = _prop("CraneStand") as PlantCrane
	equal(crane.carried, 0, "what hangs on the hook after coming back")
	await _use_from(crane, Vector3(0, 0, 0.9), crane._station, "the crane")
	await get_tree().create_timer(0.5).timeout
	crane.hook = Vector3(-1.0, 1.3, 23.0) # On top of an engine: not allowed.
	check(not crane.is_clear(0, Vector2(-1.0, 23.0)), "a crate fits inside an engine")
	crane.hook = Vector3(13.2, 1.25, 28.4)
	await press(&"fire")
	equal(crane.carried, -1, "the crate still hangs")
	check(absf(crane._loads[0].position.y) < 0.02 and crane._loads[0].collision_layer == 1, "the crate is not standing")
	await _leave(crane._station, "the crane")
	await game.player.place(crane.global_position + Vector3(0, 0.02, -1), 0.0, 0.0)
	await _hold(&"forward", 0.3)
	check(not game.player.frozen, "the player is stuck")


func test_basement_plant_hoists_follow_the_elevator() -> void:
	await _enter(-4)
	var third := _prop("Hoist3") as PlantHoist
	var first := _prop("Hoist1") as PlantHoist
	await _stand(third, Vector3(0, 0, 2.4))
	var before := third._wheel.rotation.x
	game.elevator.call_to(5)
	await get_tree().create_timer(2.5).timeout
	check(third._wheel.rotation.x != before, "the working hoist stood still while its car moved")
	check(first.number == 1 and (_prop("Hoist6") as PlantHoist).number == PlantHoist.EXTRA, "the hoists are numbered wrongly")


func test_basement_plant_oil() -> void:
	await _enter(-5)
	var squeaks := game.floors.floor_root.find_children("Squeak", "", true, false)
	equal(squeaks.size(), PlantSqueak.ALL, "dry bearings")
	var can := _prop("FeedCan")
	await _use_from(can, Vector3(0, 0, 0.9), can._handle, "the oil can")
	check(Hands.has(can, "plant_oil_can"), "no oil can in hand")
	var squeak := _prop("FeedPumps_1_2").get_node(^"Squeak") as PlantSqueak
	await _use_from(_prop("FeedPumps_1_2"), Vector3(-0.65, 0, 1.2), squeak._handle, "the dry oil cup")
	check(squeak.oiled, "the bearing is still dry")
	await _use_from(can, Vector3(0, 0, 0.9), can._handle, "the bracket")
	check(not Hands.has(can, "plant_oil_can"), "the can was not put back")
	await _reload(-5)
	check((_prop("FeedPumps_1_2").get_node(^"Squeak") as PlantSqueak).oiled, "the oil was forgotten")


func test_basement_plant_workshop() -> void:
	await _enter(-5)
	var tags := _prop("TagBench") as PlantTags
	await _use_from(tags, Vector3(0, 0, 1.0), tags._station, "the letter punches")
	await get_tree().create_timer(0.4).timeout
	for key: Key in [KEY_S, KEY_A, KEY_M]:
		await _type(key)
	equal(tags._word, "SAM", "the tag")
	await _type(KEY_ENTER)
	check(Hands.has(tags, "plant_tag"), "no tag in hand")
	await wait_until(func() -> bool: return not tags._station.in_use(), 3.0, "leaving the bench")
	await get_tree().create_timer(0.8).timeout
	await _use_from(tags, Vector3(-0.1, 0, 0.9), tags.get_children().filter(func(node: Node) -> bool: return node is Interactable)[2], "the third hook")
	equal(tags.hung[2], "SAM", "what hangs on the third hook")
	var drill := _prop("Drill") as PlantDrill
	await _use_from(drill, Vector3(0, 0, 1.2), drill._station, "the drill press")
	await get_tree().create_timer(0.4).timeout
	await _hold(&"fire", 3.5)
	check(drill.holes >= 1, "no hole after holding the drill down")
	await _leave(drill._station, "the drill press")
	var grinder := _prop("Grinder") as PlantGrinder
	await _use_from(grinder, Vector3(0, 0, 1.2), grinder._station, "the grinder")
	await get_tree().create_timer(0.4).timeout
	Input.action_press(&"fire")
	await get_tree().create_timer(0.8).timeout
	check(grinder._sparks.emitting, "no sparks")
	Input.action_release(&"fire")
	await _leave(grinder._station, "the grinder")
	var lathe := _prop("Lathe")
	await _use_from(lathe, Vector3(-1.0, 0, 1.2), lathe._handle, "the lathe's lever")
	check(lathe.running, "the lathe did not start")
	Basement.of(lathe).set_power(false)
	await wait_until(func() -> bool: return PlantLineShaft.turning(lathe) == 0.0, 8.0, "the belts stopping")
	Basement.of(lathe).set_power(true)
	var forge := _prop("Forge")
	var handles := forge.get_children().filter(func(node: Node) -> bool: return node is Interactable)
	for i: int in 4:
		await _use_from(forge, Vector3(-0.85, 0, 1.9), handles[0], "the bellows")
	await wait_until(func() -> bool: return forge._bright > 0.5, 6.0, "the bar getting hot")
	await _use_from(forge, Vector3(0.2, 0, 1.4), handles[1], "the iron bar")
	for i: int in 5:
		await _use_from(forge, Vector3(1.4, 0, 2.2), handles[2], "the anvil")
	check(forge._blows >= 5, "the hammer missed")
	await _reload(-5)
	equal((_prop("TagBench") as PlantTags).hung[2], "SAM", "the hook after coming back")
	check((_prop("Drill") as PlantDrill).holes >= 1 and _prop("Lathe").running, "the workshop was forgotten")


func _type(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func test_basement_plant_control_room() -> void:
	await _enter(-4)
	var phone := _prop("Phone") as PlantPhone
	await _use_from(phone, Vector3(0, 0, 1.0), phone._station, "the telephone")
	await _type(KEY_1)
	check(phone._talking, "nobody was rung")
	await wait_until(func() -> bool: return phone._times[0] == 1, 5.0, "an answer")
	await _leave(phone._station, "the telephone")
	var tubes := _prop("Tubes") as PlantTubes
	var six := tubes.get_children().filter(func(node: Node) -> bool: return node is Interactable)
	equal(six.size(), 6, "speaking tubes")
	await _use_from(tubes, Vector3(0.75, 0, 1.0), six[5], "the unmarked tube")
	equal(tubes._open, 5, "the open tube")
	var recorder := _prop("Recorder")
	await _use_from(recorder, Vector3(0, 0, 1.0), recorder.get_children().filter(func(node: Node) -> bool: return node is Interactable)[0], "the chart")
	check(recorder.marks[100] < 0.0 or recorder._now() == 100, "the chart was not changed")
	check(recorder.marks[38] > 0.9, "the mark at ten past three is gone")
	var desk := _prop("ConsolesEast_1_1")
	var before: int = desk.order
	await _use_from(desk, Vector3(1.0, 0, 1.0), desk.get_children().filter(func(node: Node) -> bool: return node is Interactable and (node as Interactable).prompt == "Ring the halls")[0], "the telegraph")
	equal(desk.order, before + 1, "the order")


func test_basement_plant_listening_pipe() -> void:
	await _enter(-4)
	var pipe := _prop("Listening") as PlantListening
	await _use_from(pipe, Vector3(0, 0, 1.1), pipe._station, "the listening pipe")
	check(pipe._voice.playing, "the pipe is silent")
	for i: int in PlantListening.FLOORS.size():
		check(ResourceLoader.exists("res://art/sounds/%s.ogg" % PlantListening.FLOORS[i][1]), "no sound " + PlantListening.FLOORS[i][1])
		await press(&"right")
	equal(pipe.chosen, 0, "the selector after going all the way round")
	await _leave(pipe._station, "the listening pipe")
	check(not pipe._voice.playing, "the pipe goes on")


func test_basement_plant_shift_room() -> void:
	await _enter(-4)
	var clock := _prop("PunchClock") as PlantPunchClock
	await _use_from(clock, Vector3(0.52, 0, 1.0), clock._take, "the blank card")
	check(Hands.has(clock, "plant_card"), "no card in hand")
	await _use_from(clock, Vector3(-0.45, 0, 1.2), clock.get_children().filter(func(node: Node) -> bool: return node is Interactable)[2], "the time clock")
	equal(clock.punches.size(), 1, "punches")
	check(clock.punches[0].begins_with("IN "), "the first punch is " + clock.punches[0])
	var lockers := _prop("Lockers1")
	await _use_from(lockers, Vector3(-0.2, 0, 1.2), lockers._handles[2], "a locker")
	check(lockers._open[2], "the locker stayed shut")
	await _reload(-4)
	equal((_prop("PunchClock") as PlantPunchClock).punches.size(), 1, "punches after coming back")
	check(_prop("Lockers1")._open[2], "the locker closed itself")


func test_basement_plant_mess_and_bunks() -> void:
	await _enter(-4)
	var pot := _prop("Coffee")
	await _use_from(pot, Vector3(0, 0, 1.1), pot.get_children().filter(func(node: Node) -> bool: return node is Interactable)[0], "the coffee")
	check(Hands.has(pot, "plant_mug"), "no mug in hand")
	await press(&"use_held")
	equal(int(Hands.carried(pot).data.sips), 3, "sips left")
	Hands.of(game.player).discard()
	var icebox := _prop("Icebox")
	await _use_from(icebox, Vector3(0, 0, 1.2), icebox._handles[0], "the icebox")
	check(icebox._open[0], "the icebox stayed shut")
	var cards := _prop("Cards")
	await _use_from(cards, Vector3(0, 0, -1.3), cards.get_children().filter(func(node: Node) -> bool: return node is Interactable)[0], "the cards")
	await wait_until(func() -> bool: return cards.mine + cards.theirs == 4, 5.0, "the cards being turned")
	var bunk := _prop("Bunk1") as PlantBunk
	await _use_from(bunk, Vector3(-0.66, 0, 1.3), bunk._station, "the bunk")
	await get_tree().create_timer(0.6).timeout
	check(bunk._station.view.global_basis.z.y < -0.5, "lying down does not look up")
	await _leave(bunk._station, "the bunk")


func test_basement_plant_chess() -> void:
	await _enter(-4)
	var chess := _prop("Chess") as PlantChess
	await _use_from(chess, Vector3(0.9, 0, 0), chess._station, "the chess problem")
	await get_tree().create_timer(0.4).timeout
	await press(&"fire") # Picks up the rook on a1.
	equal(chess._held, "a1", "the piece in hand")
	for i: int in 4:
		await press(&"forward")
	await press(&"fire") # a5 is a mistake.
	check(chess._pieces.has("a1"), "the wrong move stood")
	for i: int in 4:
		await press(&"back")
	await press(&"fire")
	for i: int in 5:
		await press(&"forward")
	await press(&"fire")
	await wait_until(func() -> bool: return not chess._reply.is_empty() and not chess._busy, 5.0, "black's answer")
	chess.play(PlantChess.REPLIES[chess._reply])
	check(chess.solved, "that should be mate")
	await _leave(chess._station, "the chess problem")
	await _reload(-4)
	check((_prop("Chess") as PlantChess).solved, "the mate was forgotten")


func test_basement_plant_unknown_machine() -> void:
	await _enter(-5)
	var machine := _prop("Unknown") as PlantUnknown
	Basement.of(machine).set_power(false)
	await _stand(machine, Vector3(0, 0, 4.0))
	var before := machine._time
	await get_tree().create_timer(1.0).timeout
	check(machine._time > before + 0.5, "it stopped with the power")
	await _use_from(machine, Vector3(0, 0, 3.7), machine.get_children().filter(func(node: Node) -> bool: return node is Interactable)[0], "the machine")
	await get_tree().create_timer(1.2).timeout
	equal(machine._pace, 0.0, "its speed under a hand")
	equal(machine.touched, 1, "times touched")
	Basement.of(machine).set_power(true)


func test_basement_plant_papers() -> void:
	await _enter(-5)
	var found := game.floors.floor_root.find_children("Document", "Document", true, false)
	check(found.size() >= 20, "only %d papers" % found.size())
	for paper: Document in found:
		check(not paper.data.is_empty(), "no words for " + paper.text)
