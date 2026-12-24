extends TestSuite
## The drama studio of the radio station: its effects, and plays performed live.

const LEVEL := 52


func test_every_effect_moves_and_sounds() -> void:
	await start_game()
	await ride_to(LEVEL)
	var kinds := 0
	for node: Node in get_tree().get_nodes_in_group(RadioFoley.GROUP):
		var prop := node as RadioFoley
		kinds += 1
		check(prop.effects().size() > 0, "%s does nothing" % prop.name)
		for effect: String in prop.effects():
			equal(RadioFoley.maker(prop, effect), prop, "maker of " + effect)
			prop.perform(effect)
			await physics_frames(3)
		check(prop.find_children("*", "AudioStreamPlayer3D", true, false).size() > 0 or prop.name.contains("Coconuts") or prop.name.contains("Shoes") \
				or prop.name.contains("Crash") or prop.name.contains("Glass"), "%s is silent" % prop.name)
	equal(kinds, RadioFoley.PROPS_IN_ALL, "effects props")
	for play: Dictionary in RadioAir.data("drama").episodes:
		for key: Dictionary in play.keys:
			check(RadioFoley.maker(game, key.effect) != null, "nothing makes " + key.effect)


func test_foley_by_hand() -> void:
	await start_game()
	await ride_to(LEVEL)
	var door := _prop("FoleyDoor") as RadioFoley
	var leaf := _handle(door, "Open the door slowly")
	leaf.use(game.player)
	check(door.get(&"is_open"), "the door stayed shut")
	equal(leaf.prompt, "Slam the door", "prompt")
	leaf.use(game.player)
	check(not door.get(&"is_open"), "the door stayed open")
	_handle(door, "Bolt the door").use(game.player)
	leaf.use(game.player)
	check(not door.get(&"is_open"), "a bolted door opened")
	# Cranking: the longer it is held, the faster it goes.
	var wind := _prop("FoleyWind") as RadioFoley
	var up := Vector3.UP * Building.elevation(LEVEL)
	game.player.place(wind.global_position * Vector3(1, 0, 1) + up + (wind.global_basis.z * 1.3) + Vector3.UP * 0.02)
	await look_at_point(wind.to_global(Vector3(0, 0.75, 0)))
	check(game.player.target != null and game.player.target.prompt.contains("crank"), "the wind machine is out of reach")
	Input.action_press(&"interact")
	game.player.target.use(game.player)
	await physics_frames(70)
	var fast: float = wind.get(&"speed")
	Input.action_release(&"interact")
	check(fast > 0.5, "the wind never got up: %s" % fast)
	await physics_frames(60)
	check(float(wind.get(&"speed")) < fast, "the wind never died down")
	var rack := _prop("DramaRack")
	_handle(rack, "Try on the hat").use(game.player)
	check(DramaRack.is_wearing_hat(game), "no hat")
	_handle(rack, "Hang up the hat").use(game.player)
	check(not DramaRack.is_wearing_hat(game), "still wearing the hat")


func test_perfect_play_on_the_air() -> void:
	await start_game()
	await ride_to(LEVEL)
	var stage := DramaStage.on(game)
	var air := RadioAir.on(game)
	air.set_switch(RadioAir.Channel.MIC, false)
	air.set_switch(RadioAir.Channel.DECK_A, true)
	(stage.get_node(^"Station") as PropStation).use(game.player)
	stage.set_on_air(true)
	stage.pace = 14.0
	stage.perform()
	var opened := false
	var deadline := Time.get_ticks_msec() + 14000
	while stage.mode != DramaStage.Mode.REVIEW and Time.get_ticks_msec() < deadline:
		opened = opened or (air.switches[RadioAir.Channel.MIC] and not air.switches[RadioAir.Channel.DECK_A])
		var due := stage.show.due_index()
		if stage.mode == DramaStage.Mode.PLAYING and due >= 0 and stage.show.seconds_to_cue() < 0.6:
			equal(stage.hit(_key(stage, stage.show.items[due].cue)), DramaShow.Verdict.ON_CUE, "cue %d" % due)
		await get_tree().process_frame
	equal(stage.mode, DramaStage.Mode.REVIEW, "mode at the end")
	check(opened, "the microphones never went on the air")
	check(not air.switches[RadioAir.Channel.MIC], "the MIC switch was not put back")
	check(air.switches[RadioAir.Channel.DECK_A], "the deck's switch was not put back")
	check(stage.result.perfect, "not perfect: %s" % stage.result)
	equal(int(Facts.value("radio_drama.best.elevator", 0)), 100, "best score")
	check(Facts.has("radio_drama.third_passenger"), "nobody counted the passengers")
	stage.restore(JSON.parse_string(JSON.stringify(stage.capture())))
	equal(int(stage.best.elevator.score), 100, "best after a save")
	game.player.station.leave()
	equal(stage.mode, DramaStage.Mode.MENU, "mode after leaving")


func test_actors_cover_for_missing_effects() -> void:
	await start_game()
	await ride_to(LEVEL)
	var stage := DramaStage.on(game)
	(stage.get_node(^"Station") as PropStation).use(game.player)
	stage.call(&"_choose", 1)
	stage.pace = 24.0
	stage.perform()
	await wait_until(func() -> bool: return stage.show.due_index() >= 0, 5.0, "the first cue")
	equal(stage.hit(6), DramaShow.Verdict.WRONG, "a bell tree instead of a horse")
	await wait_until(func() -> bool: return stage.mode == DramaStage.Mode.HOLDING, 14.0, "the end of the play")
	equal(stage.result.missed, stage.show.cues(), "missed")
	equal(stage.show.grade(), "poor", "grade")
	var told := 0
	for place: int in stage.show.asides:
		told += stage.show.asides[place].size()
	equal(told, stage.show.cues() + 1, "improvised lines")
	game.player.station.leave()


# At real speed: voices keep the time of the sound.
func test_voices_keep_time_with_the_script() -> void:
	await start_game()
	await ride_to(LEVEL)
	var stage := DramaStage.on(game)
	(stage.get_node(^"Station") as PropStation).use(game.player)
	stage.call(&"_choose", 0)
	stage.perform()
	stage.set(&"_clock", 50.0) # Skip the organ.
	await wait_until(func() -> bool: return stage.show.state == DramaShow.State.SPEAKING, 2.0, "the first line")
	var mic := DramaMic.at_number(game, 0)
	check(mic.voice.is_speaking(), "the narrator says nothing")
	var began := Time.get_ticks_msec()
	await wait_until(func() -> bool: return stage.show.index == 1, 10.0, "the first cue")
	var took := (Time.get_ticks_msec() - began) / 1000.0
	var length := mic.voice.stream.get_length()
	check(absf(took - length) < 0.9, "the line took %.2f s and its recording is %.2f s" % [took, length])
	game.player.station.leave()
	check(not mic.voice.playing, "the narrator went on alone")


func test_house_and_sign() -> void:
	await start_game()
	await ride_to(LEVEL)
	var seats := _prop("DramaSeats")
	check(seats.call(&"is_down", 5) and not seats.call(&"is_down", 0), "the wrong seats are down")
	var seat := seats.get_node(^"Seat1") as Seat
	seat.use(game.player)
	await physics_frames(5)
	check(seats.call(&"is_down", 0), "the seat did not fold down")
	game.player.stand()
	await physics_frames(5)
	check(not seats.call(&"is_down", 0), "the seat did not fold up")
	var sign_board := _prop("DramaApplause")
	_handle(_prop("DramaDesk"), "Light the APPLAUSE sign").use(game.player)
	check(sign_board.get(&"is_lit"), "the sign is dark")
	var curtain := _prop("DramaCurtainWest")
	_handle(curtain, "Open the curtain").use(game.player)
	check(curtain.get(&"is_open"), "the curtain stayed shut")


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has no handle called %s" % [prop.name, prompt])
	return null


func _key(stage: DramaStage, effect: String) -> int:
	var keys: Array = stage.episode().keys
	for i: int in keys.size():
		if keys[i].effect == effect:
			return i
	return -1
