extends CathedralSuite
## The organ's works: raising the wind, tuning, voicing, casting and the parts that move with the notes.


func test_cathedral_pipes_blower_raises_the_wind() -> void:
	var wind := await enter("PipesBlower", 75) as CathedralPipesWind
	var here := cathedral()
	var heard: Array[bool] = []
	here.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"wind":
			heard.append(about.on))
	check(wind.is_on() and wind.blower, "the organ should start with wind")
	await stand(wind, Vector3(1.75, 0, -0.1))
	await use(wind.get_node(^"Switch") as Interactable, "the switch")
	check(not wind.blower, "the switch did not stop the blower")
	wind.air = 0.21
	await wait_until(func() -> bool: return not wind.is_on(), 10.0, "the wind to run out")
	equal(here.memory.wind, false, "memory of the wind")
	check(not here.has_kept("wind"), "the duty was ticked by letting the wind out")
	wind.throw_switch()
	await wait_until(func() -> bool: return wind.is_on(), 12.0, "the blower to raise the wind")
	equal(heard, [false, true] as Array[bool], "news of the wind")
	check(here.has_kept("wind"), "raising the wind was not ticked")


func test_cathedral_pipes_bellows_raise_the_wind_by_hand() -> void:
	var bellows := await enter("PipesBellows", 75) as CathedralPipesBellows
	var wind := CathedralPipesKit.wind(bellows)
	wind.blower = false
	wind._set_air(0.0)
	check(not cathedral().memory.wind, "there is wind with nothing to make it")
	await stand(bellows, Vector3(-1.3, 0, 2.75))
	await use(bellows.get_node(^"Lever1") as Interactable, "the first lever")
	equal(bellows.strokes, 1, "strokes")
	bellows.pump(0)
	equal(bellows.strokes, 1, "a full bellows was pumped again")
	bellows.pump(1)
	bellows.pump(2)
	await wait_until(func() -> bool: return wind.is_on(), 8.0, "three strokes to raise the wind")
	check(cathedral().has_kept("wind"), "pumping was not ticked")


func test_cathedral_pipes_tuning_by_beats() -> void:
	var tuning := await enter("PipesTuning", 77) as CathedralPipesTuning
	await stand(tuning, Vector3(0, 0, 0.9))
	var station := tuning.get_node(^"Station") as PropStation
	await use(station, "the tuning chest")
	equal(tuning.beats(), 0.0, "the first pipe should be true")
	tuning.nudge(-5.0)
	equal(tuning.stray, 4, "a true pipe could be spoiled")
	for i: int in 4:
		await press(&"right")
	equal(tuning.chosen, 4, "the chosen pipe")
	check(tuning.beats() > 3.0, "the stray pipe does not beat")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return tuning.cents > -6.0, 8.0, "holding the slide to bring it nearer")
	Input.action_release(&"back")
	while tuning.cents < -0.8:
		await press(&"back")
	await wait_until(func() -> bool: return cathedral().has_kept("tune"), 5.0, "a true pipe to be heard")
	equal(tuning.beats(), 0.0, "beats when it is done")
	station.leave()


func test_cathedral_pipes_tuning_needs_wind() -> void:
	var tuning := await enter("PipesTuning", 77) as CathedralPipesTuning
	var wind := CathedralPipesKit.wind(tuning)
	wind.blower = false
	wind._set_air(0.0)
	var station := tuning.get_node(^"Station") as PropStation
	station.use(game.player)
	var before := tuning.cents
	tuning.nudge(3.0)
	equal(tuning.cents, before, "a silent pipe was tuned")
	station.leave()


func test_cathedral_pipes_voicing() -> void:
	var bench := await enter("PipesVoicing", 77) as CathedralPipesVoicing
	await stand(bench, Vector3(0.2, 0, 0.95))
	await use(bench.get_node(^"Station") as Interactable, "the voicing jack")
	equal(CathedralPipesTone.character(bench.cut, bench.nicks, 75.0), "string", "an uncut pipe")
	equal(CathedralPipesTone.character(bench.cut, bench.nicks, 115.0), "screamer", "too much wind")
	await press(&"fire")
	check(bench.is_sounding, "it does not sound")
	for i: int in 5:
		await press(&"left")
	for i: int in 4:
		await press(&"right")
	equal(CathedralPipesTone.character(bench.cut, bench.nicks, bench.wind), "principal", "a mouth cut to a quarter, with nicks")
	await press(&"extra")
	equal(bench.kept.size(), 1, "pipes in the rack")
	equal(bench.nicks, 0, "the new pipe has nicks already")
	for i: int in 20:
		bench.raise_mouth()
	bench.set_wind(40.0)
	equal(CathedralPipesTone.character(bench.cut, bench.nicks, bench.wind), "sigh", "a spoiled pipe")
	bench.finish()
	equal(bench.kept.size(), 1, "a spoiled pipe went in the rack")
	(bench.get_node(^"Station") as PropStation).leave()
	bench.restore(JSON.parse_string(JSON.stringify(bench.capture())))
	equal(bench._rack.get_child_count(), 2, "a pipe and its handle after a save")
	((bench._rack.find_child("Kept0", true, false)) as Interactable).use(game.player)
	await physics_frames(5)


func test_cathedral_pipes_cast_plane_and_roll() -> void:
	var bench := await enter("PipesCasting", 77) as CathedralPipesCasting
	await stand(bench, Vector3(0, 0, 1.0))
	var station := bench.get_node(^"Station") as PropStation
	await use(station, "the casting bench")
	await press(&"right")
	await press(&"fire")
	equal(bench.stage, CathedralPipesCasting.FULL, "stage after ladling")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return bench.stage == CathedralPipesCasting.SETTING, 15.0, "the box to reach the end")
	Input.action_release(&"forward")
	check(bench.waves > 0.3, "rushing left no waves")
	await wait_until(func() -> bool: return bench.stage == CathedralPipesCasting.COLD, 12.0, "the sheet to set")
	bench.restore(JSON.parse_string(JSON.stringify(bench.capture())))
	equal(bench.stage, CathedralPipesCasting.COLD, "a sheet left on the bench")
	station.leave()
	bench.roll()
	var plane := await enter("PipesPlaning", 77) as CathedralPipesPlane
	check(absf(plane.tin - 0.6) < 0.01, "the sheet did not reach the planing bench")
	plane.waves = 0.0
	for i: int in 9:
		if plane.is_right():
			break
		plane.stroke()
		await wait_until(func() -> bool: return not plane._busy, 3.0, "a stroke")
	check(plane.is_right(), "planing never got it right")
	plane.roll()
	check(absf(float(cathedral().memory.pipes_blank) - 0.6) < 0.01, "the pipe did not reach the voicing jack")


func test_cathedral_pipes_move_with_the_notes() -> void:
	var action := await enter("PipesNorthAction", 77) as CathedralPipesAction
	await stand(action, Vector3(0, 0, 0.7))
	cathedral().tell(&"organ_note", {"note": 60, "down": true})
	await wait_until(func() -> bool: return action._pressed[60 - CathedralPipesAction.LOW] == 1.0, 2.0, "the pallet to open")
	cathedral().tell(&"organ_note", {"note": 60, "down": false})
	await wait_until(func() -> bool: return not action.is_processing(), 2.0, "the pallet to shut and rest")
	action.press(20, true)
	action.press(20, false)
	action.press(107, true)
	action.press(107, false)
	await physics_frames(10)
	for id: String in ["PipesNorthBack", "PipesSouthFront"]:
		var chest := await enter(id, 77)
		var found := chest.find_children("*", "Interactable", true, false)
		equal(found.size(), 1, "trackers to pull on " + id)
		(found[0] as Interactable).use(game.player)


func test_cathedral_pipes_shutters_open() -> void:
	for id: String in ["PipesNorthShutters", "PipesSouthShutters"]:
		var shutters := await enter(id, 77) as CathedralPipesShutters
		await stand(shutters, Vector3(shutters.lever_at.x * 1.02, 0, 1.0))
		await use(shutters.find_children("*", "Interactable", true, false)[0] as Interactable, "the lever")
		await wait_until(func() -> bool: return shutters.open > 0.99, 3.0, "the shutters to open")
		shutters.restore(0.0)
		equal(shutters.open, 0.0, "restored shutters")


func test_cathedral_pipes_blow_and_carry() -> void:
	var rack := await enter("PipesRack", 77) as CathedralPipesRack
	await stand(rack, Vector3(0.2, 0, 1.1))
	for thing: Node in rack.find_children("*", "Interactable", true, false):
		(thing as Interactable).use(game.player)
	var tray := await enter("PipesGlue", 77)
	await stand(tray, Vector3(-0.4, 0, 0.9))
	await use(tray.find_children("*", "Interactable", true, false)[0] as Interactable, "the little pipe")
	check(Hands.has(tray, "organ_pipe"), "the little pipe is not in hand")
	Hands.of(game.player).item.on_use.call(game.player)
	Hands.of(game.player).discard()
