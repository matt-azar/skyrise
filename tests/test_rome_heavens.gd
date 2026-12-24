extends RomeSuite
## Level 34: the storm machines, the star machine and the small things round them.


func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


## Stands in front of a prop and uses one of its parts.
func reach(prop: Node3D, from: Vector3, prompt: String) -> void:
	await seconds(0.6) # The eyes take a moment to come back from a station.
	await stand(prop, from)
	await use(find(prop, prompt), prompt)


func saved(prop: Node) -> Dictionary:
	return JSON.parse_string(JSON.stringify(prop.call("capture")))


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func seconds(count: float) -> void:
	await get_tree().create_timer(count, false).timeout


func test_storm_is_performed_and_the_weather_put_back() -> void:
	var desk := await enter("HeavensDesk", 34) as RomeHeavensDesk
	equal(rome().storm, 0.7, "the weather at first")
	await reach(desk, Vector3(0, 0, 1.0), "Work the storm")
	check(desk.in_use(), "not at the desk")
	# The ropes work without the scene, and one starts and stops the wind.
	var wind := RomeHeavens.machine(desk, &"wind") as RomeHeavensWind
	await key(KEY_1)
	check(wind.running, "rope 1 does not start the wind")
	await press(&"extra")
	check(desk.going, "Q does not begin the scene")
	check(not wind.running, "the scene should start in still air")
	equal(rome().storm, 1.0, "the storm in the scene")
	var program := Building.read_json(RomeHeavensDesk.PROGRAM)
	Engine.time_scale = 4.0
	for cue: Array in program.cues:
		var due := float(cue[0])
		while desk.going and desk.time < due - 0.05:
			await get_tree().process_frame
		await key((KEY_1 + RomeHeavensDesk.ROPES.find(StringName(cue[1]))) as Key)
	await wait_until(func() -> bool: return not desk.going, 60.0, "the end of the scene")
	Engine.time_scale = 1.0
	check(desk.points() > desk.marks.size(), "only %d points" % desk.points())
	equal(desk.played, 1, "performances")
	equal(rome().storm, 0.7, "the weather afterward")
	check(wind.running, "the wind was blowing before, and should be again")
	var state := saved(desk)
	desk.restore({"best": -1})
	desk.restore(state)
	equal(desk.best, desk.points(), "the best storm")
	await press(&"leave")
	check(not desk.in_use(), "Esc does not leave")


func test_storm_can_be_left_in_the_middle() -> void:
	var desk := await enter("HeavensDesk", 34) as RomeHeavensDesk
	rome().set_storm(0.2)
	await reach(desk, Vector3(0, 0, 1.0), "Work the storm")
	await press(&"extra")
	await key(KEY_2)
	await press(&"leave")
	check(not desk.going, "the scene went on alone")
	equal(rome().storm, 0.2, "the weather afterward")
	check(not bool(RomeHeavens.machine(desk, &"rain").get("running")), "it is still raining")


func test_machines_work_by_hand() -> void:
	var wind := await enter("HeavensWind", 34) as RomeHeavensWind
	await reach(wind, Vector3(0, 0, 1.4), "Let the wind run")
	await wait_until(func() -> bool: return wind.speed > 0.9, 4.0, "the drum to turn")
	check(bool(rome().memory.get("heavens_wind", false)), "nobody below knows about the wind")
	var state := saved(wind)
	wind.restore({"running": false})
	wind.restore(state)
	check(wind.running, "the wind forgot itself")
	var rain := await enter("HeavensRain") as RomeHeavensRain
	await reach(rain, Vector3(0, 0, 1.2), "Rock the rain box")
	check(rain.running, "no rain")
	var sheet := await enter("HeavensSheet") as RomeHeavensSheet
	await reach(sheet, Vector3(0, 0, 1.2), "Shake the thunder sheet")
	equal(sheet.times, 1, "shakes")
	var flash := await enter("HeavensLightning") as RomeHeavensLightning
	var struck: Array[float] = []
	rome().lightning.connect(func(strength: float) -> void: struck.append(strength))
	await reach(flash, Vector3(0, 0, 1.3), "Throw resin at the flame")
	equal(struck.size(), 1, "flashes over Rome")
	var fog := await enter("HeavensFog") as RomeHeavensFog
	await reach(fog, Vector3(0, 0, 1.2), "Take the lid off the fog")
	check(fog.running, "no fog")
	await reach(fog, Vector3(0, 0, 1.2), "Put the lid on the fog")


func test_shot_rolls_the_whole_run_and_comes_back_up() -> void:
	var run := await enter("HeavensRun", 34) as RomeHeavensRun
	rome().set_storm(0.0) # Lightning lets shot go by itself.
	equal(run.waiting(), 5, "shot in the rack")
	await stand(run, Vector3(0.25, 0, 4.5))
	await use(find(run, "Let go a cannonball"), "the rope")
	equal(run.rolling(), 1, "shot rolling")
	await wait_until(func() -> bool: return run.rolling() == 0, 40.0, "the shot to land")
	await wait_until(func() -> bool: return run.waiting() == 5, 20.0, "the lift")


func test_star_machine_finds_the_one_that_stays() -> void:
	var lantern := await enter("HeavensLantern", 34) as RomeHeavensLantern
	var heavens := RomeHeavens.of(lantern)
	rome().set_storm(0.0)
	var pole := heavens.spot(heavens.places[0])
	await reach(lantern, Vector3(0, 0, 1.35), "Turn the heavens")
	var hour := heavens.hour
	Input.action_press(&"right")
	await seconds(2.0)
	Input.action_release(&"right")
	check(absf(heavens.hour - hour) > 1.0, "the sky did not turn")
	check(heavens.spot(heavens.places[0]).distance_to(pole) < 0.001, "the northern star moved")
	check(heavens.is_up(heavens.places[0]), "the northern star is down")
	heavens.spin = 0.0
	var station := lantern.get_node(^"Station") as PropStation
	# Point the sight as the mouse does, at another star first.
	var aim := func(at: Vector3) -> void:
		var way := (station.global_basis.inverse() * (at - station.view.global_position)).normalized()
		var motion := InputEventMouseMotion.new()
		var by := Vector2(atan2(-way.x, -way.z), asin(way.y)) - (lantern.get("_look") as Vector2)
		motion.screen_relative = -by / Player.MOUSE_RADIANS / Settings.mouse_sensitivity
		station._station_input(motion)
	aim.call(heavens.spot(heavens.places[1]))
	await press(&"fire")
	check(lantern.named.has("Kochab"), "named %s" % [lantern.named.keys()])
	check(not heavens.found, "found too early")
	aim.call(heavens.spot(heavens.places[0]))
	await press(&"fire")
	check(heavens.found, "the northern star was not found")
	await press(&"extra")
	check(heavens.figures, "Q does not draw the figures")
	await press(&"leave")
	var state := saved(heavens)
	heavens.restore({"found": false, "figures": false, "hour": 2.0})
	heavens.restore(state)
	check(heavens.found and heavens.figures and absf(heavens.hour - 2.0) > 0.01, "the sky was not kept")
	equal(saved(lantern).named.size(), 2, "stars named")


func test_windlass_clears_the_weather_and_comet_hangs() -> void:
	var winch := await enter("HeavensWinch", 34)
	await reach(winch, Vector3(0, 0, 1.4), "Turn the cloud windlass")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return rome().storm < 0.05, 8.0, "clear weather")
	Input.action_release(&"right")
	await press(&"leave")
	var comet := await enter("HeavensComet") as RomeHeavensComet
	await reach(comet, Vector3(0, 0, 1.1), "Hang Caesar’s comet")
	check(RomeHeavens.of(comet).comet, "no comet on the firmament")
	check(bool(rome().memory.get("heavens_comet", false)), "Rome does not know about the comet")
	var state := saved(comet)
	comet.restore({"hung": false})
	comet.restore(state)
	check(comet.hung, "the comet was forgotten")
	await reach(comet, Vector3(0, 0, 1.1), "Take Caesar’s comet down")
	check(not RomeHeavens.of(comet).comet, "the comet stayed up")


func test_hoist_goes_up_among_the_stars() -> void:
	var hoist := await enter("HeavensHoist", 34) as RomeHeavensHoist
	await reach(hoist, Vector3(0, 0, 1.3), "Sit where the gods sit")
	await wait_until(func() -> bool: return hoist.height() >= 1.0, 10.0, "the top")
	check(game.player.camera.global_position.y > hoist.global_position.y + RomeHeavens.RIM, "the eyes are under the hoop")
	await press(&"fire")
	await wait_until(func() -> bool: return hoist.height() <= 0.0, 10.0, "the floor")
	await press(&"leave")
	check(game.player.station == null, "still in the chair")


func test_sun_and_moon_go_where_they_are_put() -> void:
	var sun := await enter("HeavensSun", 34) as RomeHeavensSun
	await reach(sun, Vector3(0, 0, 1.5), "Make the sun rise")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return sun.place.y > 0.9, 5.0, "the sun to rise")
	Input.action_release(&"forward")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return sun.place.x > 0.7, 5.0, "the sun to reach the Capitol")
	Input.action_release(&"right")
	await press(&"leave")
	check(not sun.heard.is_empty(), "nobody said where the sun rises")
	var state := saved(sun)
	sun.restore({"x": 0.0, "y": 0.0})
	sun.restore(state)
	check(sun.place.x > 0.7, "the sun forgot its place")
	var moon := await enter("HeavensMoonBox") as RomeHeavensMoonBox
	await reach(moon, Vector3(0, 0, 1.1), "Turn the moon")
	equal(moon.step, 5, "the moon after one turn")
	equal(RomeHeavens.of(moon).moon, 5 / 8.0, "the moon on the firmament")
	await reach(moon, Vector3(0, 0, 1.1), "Put out the moon")
	check(not RomeHeavens.of(moon).moon_lit, "the moon still shines")


func test_small_things() -> void:
	var trap := await enter("HeavensTrap", 34) as RomeHeavensTrap
	await reach(trap, Vector3(0, 0, 1.15), "Look down on Rome")
	await press(&"leave")
	await stand(trap, Vector3(0, 0, 2.5))
	game.player.yaw = PI # Looking away.
	await wait_until(func() -> bool: return trap.crowd == 1, 10.0, "the pegs to move unseen")
	trap.restore(saved(trap))
	equal(trap.crowd, 1, "the pegs")
	var trumpet := await enter("HeavensTrumpet")
	await reach(trumpet, Vector3(0, 0, 0.9), "Shout for the crowd")
	check(Captions.showing(self).contains("satisfied"), "the crowd is silent")
	var bench := await enter("HeavensBench")
	for i: int in 2:
		await reach(bench, Vector3(0, 0, 0.9), "Take a stroke")
		await seconds(1.4)
	equal(saved(bench).strokes, 2.0, "strokes")
	var supper := await enter("HeavensSupper")
	await reach(supper, Vector3(0.4, 0, 0.8), "Drink")
	await reach(supper, Vector3(-0.35, 0, 0.8), "Eat")
	var state := saved(supper)
	supper.call("restore", {"bites": 0, "drunk": 0})
	supper.call("restore", state)
	equal(saved(supper).bites, 1.0, "bites")
	var cloth := await enter("HeavensSkyline") as RomeHeavensDrop
	await reach(cloth, Vector3(3.0, 0, 1.0), "Fly out the city")
	check(not cloth.down, "the city stayed down")
	cloth.restore({"down": true})
	check(cloth.down, "the city was not kept down")
	var nest := await enter("HeavensNest")
	await reach(nest, Vector3(0.9, -2.35, 0), "Listen")
