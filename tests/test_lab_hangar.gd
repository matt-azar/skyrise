extends LabSuite
## The secret lab's hangar: the lifting field, the bay doors, the crane, the scrap that
## mends itself and everything the crew left out.


func tap(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func hold_until(action: StringName, condition: Callable, what: String) -> void:
	Input.action_press(action)
	await wait_until(condition, 30.0, what)
	Input.action_release(action)
	await physics_frames(2)


## Steps back from a station and waits until the eyes are home again.
func leave() -> void:
	await press(&"leave")
	await physics_frames(40)


func test_lab_hangar_field_from_cold_to_stamp() -> void:
	var console := await enter("HangarConsole") as LabHangarConsole
	var loose := await enter("HangarLoose") as LabHangarLoose
	var told: Array[bool] = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"field":
			told.append(bool(about.on)))
	# The field cannot come up first.
	await stand_on(2.0, -11.45, 3.0)
	await use(console.stations[3], "the field desk")
	Input.action_press(&"forward")
	await physics_frames(30)
	Input.action_release(&"forward")
	equal(console.lever, 0.0, "a lever that should be locked")
	await leave()
	# Power
	await stand_on(1.9, -7.35, 3.0)
	await use(console.stations[0], "the power desk")
	await physics_frames(3)
	await press(&"fire")
	check(console.breaker, "the breaker did not close")
	await hold_until(&"right", console.is_powered, "the exciter")
	check(console.is_powered(), "the bus is not in the green")
	await leave()
	# Coils, wrong and then right
	await stand_on(1.9, -8.75, 3.0)
	await use(console.stations[1], "the coil desk")
	await tap(KEY_1)
	await tap(KEY_2)
	equal(console.coils.count(true), 0, "coils in after a wrong pair")
	for pair: Array in [[KEY_1, KEY_5], [KEY_2, KEY_6], [KEY_7, KEY_3], [KEY_4, KEY_8]]:
		await tap(pair[0])
		await tap(pair[1])
	check(console.has_coils(), "eight coils are not in")
	await leave()
	# Tuning
	await stand_on(1.9, -10.05, 3.0)
	await use(console.stations[2], "the tuning desk")
	await hold_until(&"right", func() -> bool: return console.off_pitch() == 0.0, "the pitch")
	var goes_up := console.apart() < 0.0
	await hold_until(&"forward" if goes_up else &"back", func() -> bool: return absf(console.apart()) < LabHangarConsole.LOCK * 0.5, "the phase")
	await wait_until(func() -> bool: return console.is_tuned, 3.0, "the notes to hold")
	await leave()
	# Field
	await stand_on(2.0, -11.45, 3.0)
	await use(console.stations[3], "the field desk again")
	await hold_until(&"forward", func() -> bool: return console.lever >= 1.0, "the lever")
	await wait_until(func() -> bool: return lab().has_stamp("field"), 15.0, "the stamp")
	equal(told, [true] as Array[bool], "news of the field")
	await wait_until(func() -> bool: return loose.highest() > 1.5, 15.0, "something to rise")
	var drum := loose.named("empty drum")
	await wait_until(func() -> bool: return drum.body.position.y > 0.5, 15.0, "the drum to rise")
	# Quench
	await press(&"fire")
	await wait_until(func() -> bool: return console.power <= 0.0, 10.0, "the field to go")
	await leave()
	await wait_until(loose.is_settled, 30.0, "everything to settle")
	equal(told, [true, false] as Array[bool], "news of the field at the end")
	for one: LabHangarLoose.Thing in loose.things:
		check(one.body.transform.is_equal_approx(one.home), "%s is not where it was" % one.title)


func test_lab_hangar_field_is_remembered() -> void:
	var console := await enter("HangarConsole") as LabHangarConsole
	console.start_up(0.6)
	var state: Variant = JSON.parse_string(JSON.stringify(console.capture()))
	console.throw_breaker()
	console.coils.fill(false)
	console.restore(state)
	check(console.breaker and console.has_coils() and console.is_tuned, "the desks forgot how they stood")
	check(absf(console.lever - 0.6) < 0.01 and console.power > 0.5, "the field did not come back")


func test_lab_hangar_things_float_and_can_be_pushed() -> void:
	var console := await enter("HangarConsole") as LabHangarConsole
	var loose := await enter("HangarLoose") as LabHangarLoose
	# With the field off a nudge is a small hop.
	var pail := loose.named("lunch pail")
	await stand_on(pail.home.origin.x + 0.9, pail.home.origin.z + 0.5)
	await use(pail.push, "the lunch pail")
	await wait_until(func() -> bool: return pail.body.position.y > 0.03, 1.0, "the pail to hop")
	await wait_until(loose.is_settled, 8.0, "the pail to land")
	console.start_up(1.0)
	await wait_until(func() -> bool: return loose.coffee.position.distance_to(loose.named("coffee cup").body.position) > 0.2, 10.0, "the coffee to leave its cup")
	# The chair takes its sitter up and round.
	await stand_on(-2.9, -9.6)
	game.player.sit(loose.seat)
	await wait_until(func() -> bool: return loose.chair.body.position.y > 2.0, 20.0, "the chair to rise")
	var was := loose.chair.body.position
	await wait_until(func() -> bool: return loose.chair.body.position.distance_to(was) > 3.0, 40.0, "the chair to travel")
	check(game.player.camera.global_position.distance_to(loose.seat.eye()) < 0.5, "the sitter was left behind")
	game.player.stand()
	console.quench()
	await wait_until(loose.is_settled, 30.0, "the chair to come home")
	await stand_on(-2.9, -9.6)
	await use(loose.seat, "the loose chair")
	check(game.player.seat == loose.seat, "nobody can sit in the chair")
	game.player.stand()


func test_lab_hangar_doors_open_hold_and_shut() -> void:
	var doors := await enter("HangarDoors") as LabHangarDoors
	var post := await enter("HangarDoorPost") as LabHangarDoorBox
	var told: Array[bool] = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"door":
			told.append(bool(about.open)))
	await stand_on(1.75, -6.2, 3.0)
	await use(post.buttons[0], "the open button")
	check(doors.wants_open, "the doors did not hear")
	await wait_until(func() -> bool: return doors.open > 0.1, 12.0, "the doors to move")
	await use(post.buttons[1], "the stop button")
	var half := doors.open
	await physics_frames(20)
	equal(doors.open, half, "doors after stopping")
	await use(post.buttons[0], "the open button again")
	await wait_until(doors.is_open, 40.0, "the doors to open")
	equal(told, [true] as Array[bool], "news of the doors")
	# Nobody walks out.
	await stand_on(-9, -14.0)
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await physics_frames(90)
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	check(game.player.global_position.z > -14.9 and game.player.is_on_floor(), "the player walked out over the street")
	var state: Variant = JSON.parse_string(JSON.stringify(doors.capture()))
	lab().tell(&"door_wanted", {"open": false})
	await wait_until(func() -> bool: return doors.open <= 0.0 and not doors.is_moving, 40.0, "the doors to shut")
	equal(told, [true, false] as Array[bool], "news of the doors shut")
	lab().tell(&"door_wanted", {"open": false})
	await wait_until(func() -> bool: return told.size() == 3, 2.0, "an answer when they are already shut")
	doors.restore(state)
	check(doors.is_open(), "the doors forgot they were open")
	lab().tell(&"flight", {"away": true})
	await stand_on(1.75, -6.2, 3.0)
	await use(post.buttons[2], "the shut button")
	check(doors.wants_open, "the doors shut the craft out")


func test_lab_hangar_crane_carries_the_weight_to_the_scale() -> void:
	var crane := await enter("HangarCrane") as LabHangarCrane
	var scale := await enter("HangarScale") as LabHangarScale
	var console := await enter("HangarConsole") as LabHangarConsole
	await stand_on(-5.2, -3.5)
	await use(crane.find_child("Station", true, false) as Interactable, "the crane's pendant")
	await wait_until(func() -> bool: return game.player.station != null, 1.0, "the pendant")
	var load_now := crane.find_child("Load1", true, false) as Node3D
	_carry(crane, Vector3(load_now.position.x, 4.4, load_now.position.z))
	_carry(crane, Vector3(load_now.position.x, 0.9, load_now.position.z))
	equal(crane.under_hook(), 0, "load under the hook")
	equal(crane.spot_says(), &"yes", "the spot over a load")
	crane.grab()
	equal(crane.carried, 0, "load on the hook")
	_carry(crane, Vector3(crane.hook.x, 5.0, crane.hook.z))
	crane.grab()
	equal(crane.carried, 0, "load let go in the air")
	check(not crane.is_clear(0, Vector2(-9, -8.6)), "the weight may stand on the Article")
	# Low loads stay off the Article.
	crane.hook.y = 3.0
	for i: int in 80:
		crane.move(Vector3(0.1, 0, -0.06))
	check(Vector2(crane.hook.x, crane.hook.z).distance_to(LabHangarCrane.MIDDLE) > LabHangarCrane.ROUND, "a low load went over the Article")
	for i: int in 160:
		crane.move(Vector3(-0.05, 0.05, 0))
	_carry(crane, Vector3(-16.6, 5.0, -10.6))
	_carry(crane, Vector3(-16.6, 0.0, -10.6))
	crane.grab()
	equal(crane.carried, -1, "load after setting it down")
	await leave()
	await stand_on(-14.9, -10.6)
	await wait_until(func() -> bool: return absf(scale.shown - 1.0) < 0.05, 8.0, "the scale to show a ton")
	console.start_up(1.0)
	await wait_until(func() -> bool: return scale.shown < 0.1, 8.0, "the field to take the weight")
	var state: Variant = JSON.parse_string(JSON.stringify(crane.capture()))
	load_now.position = Vector3(-16.3, 0, -3.35)
	crane.restore(state)
	check(absf(load_now.position.z + 10.6) < 0.2, "the crane forgot where the weight stands")


func _carry(crane: LabHangarCrane, to: Vector3) -> void:
	for i: int in 400:
		crane.move((to - crane.hook).limit_length(0.06))


func test_lab_hangar_scrap_mends_when_nobody_looks() -> void:
	var bench := await enter("HangarScrap") as LabHangarScrap
	await stand(bench, Vector3(0, 0, 1.0))
	await use(bench.find_child("Station", true, false) as Interactable, "the scrap")
	await physics_frames(5)
	await tap(KEY_2)
	bench.move(Vector2(0.1, 0.05))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.missing() > 0.001, 5.0, "the torch to burn through")
	Input.action_release(&"fire")
	await tap(KEY_3)
	bench.move(Vector2(-0.2, -0.05))
	Input.action_press(&"fire")
	await physics_frames(30)
	Input.action_release(&"fire")
	# Cut it right across, and the end falls off.
	await tap(KEY_1)
	bench.move(Vector2(0.2, -1.0))
	Input.action_press(&"fire")
	Input.action_press(&"back")
	await physics_frames(240)
	Input.action_release(&"back")
	Input.action_release(&"fire")
	await physics_frames(10)
	check(bench.missing() > 0.1, "the end did not fall off: %.3f" % bench.missing())
	check(bench.cuts >= 3, "nobody counted the damage")
	await leave()
	await physics_frames(60)
	check(bench.is_hurt, "it mended while it was watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return not bench.is_hurt, 5.0, "the scrap to mend")
	equal(bench.missing(), 0.0, "holes in the mended sheet")
	var state: Variant = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore(state)
	check(bench.cuts >= 3, "the count was forgotten")
	# The foil
	await use(_prompted(bench, "Take the foil"), "the foil")
	check(Hands.has(bench, "lab_foil"), "no foil in hand")
	await press(Hands.USE)
	await use(_prompted(bench, "Put back the foil"), "the foil's place")
	check(not Hands.has(bench, "lab_foil"), "the foil was not put back")


func test_lab_hangar_small_things_work() -> void:
	var player := (await enter("HangarDays")).get_tree().get_first_node_in_group(&"player") as Player
	var days := await enter("HangarDays") as LabHangarDays
	await stand(days, Vector3(0, 0, 0.9))
	await use(_prompted(days, "Advance the counter"), "the button under the board")
	equal(days.days, LabHangarDays.DAYS + 1, "days on the board")
	equal(JSON.parse_string(JSON.stringify(days.capture())) as float, LabHangarDays.DAYS + 1.0, "days saved")
	var tractor := await enter("HangarTractor") as LabHangarTractor
	await stand(tractor, Vector3(1.25, 0, -0.55))
	await use(tractor.get_node(^"Seat1") as Interactable, "the tractor's seat")
	await get_tree().create_timer(0.8).timeout
	for what: String in ["Start the engine", "Turn on the headlamps", "Sound the horn"]:
		var thing := _prompted(tractor, what)
		player.yaw = atan2(player.camera.global_position.x - thing.global_position.x, player.camera.global_position.z - thing.global_position.z)
		var way := thing.global_position - player.camera.global_position
		player.pitch = atan2(way.y, Vector2(way.x, way.z).length())
		await settle()
		equal(player.target, thing, "in reach from the tractor's seat")
		await press(&"interact")
	check(tractor.is_running and tractor.lamps_on, "the tractor did nothing")
	player.stand()
	await physics_frames(50) # Until the eyes are up again.
	var plot := await enter("HangarPlot") as LabHangarPlot
	await stand(plot, Vector3(0.6, 0, 1.4))
	await use(_prompted(plot, "Play back a track"), "the plotter's lever")
	check(plot.is_running(), "the pen stood still")
	await wait_until(func() -> bool: return not plot.is_running(), 15.0, "the track to end")
	var porch := await enter("HangarPorch") as LabHangarPorch
	await stand(porch, Vector3(0.55, 0.02, 1.35))
	await use(_prompted(porch, "Ring the bell"), "the bell")
	await use(_prompted(porch, "Open the screen door"), "the screen door")
	await get_tree().create_timer(0.8).timeout
	await use(_prompted(porch, "Open the front door"), "the front door")
	check(porch.is_door_open, "the front door is stuck")
	await stand(porch, Vector3(1.4, 0.02, 1.0))
	await use(_prompted(porch, "Turn off the porch light"), "the porch light")
	check(not porch.is_lit, "the porch light stayed on")
	player.yaw += PI
	await stand_on(-1.5, -4.8)
	await wait_until(func() -> bool: return porch.is_lit, 5.0, "the porch light to come back")
	var chest := await enter("HangarChest") as LabHangarChest
	await stand(chest, Vector3(0, 0, 1.0))
	await use(_prompted(chest, "Open the drawer: wrenches"), "the top drawer")
	await get_tree().create_timer(0.5).timeout
	await use(_prompted(chest, "Borrow a wrench"), "a wrench")
	check(Hands.has(chest, "lab_wrench"), "no wrench in hand")
	await use(_prompted(chest, "Return the wrench"), "the wrench's place")
	var tarp := await enter("HangarTarp") as LabHangarTarp
	await stand(tarp, Vector3(1.5, 0, 1.2))
	await use(_prompted(tarp, "Pull off the tarp"), "the tarp")
	await stand(tarp, Vector3(0.75, 0, 1.55))
	await use(_prompted(tarp, "Pull the cord"), "the cord")
	check(tarp.is_bare, "the tarp is still on")
	var bench := await enter("HangarWorkbench") as LabHangarWorkbench
	await stand(bench, Vector3(-0.4, 0, 1.0))
	await use(_prompted(bench, "Pour a cup"), "the coffee")
	check(Hands.has(bench, "lab_mug"), "no coffee")
	for i: int in 4:
		await press(Hands.USE)
	equal(Hands.of(player).item.title, "Empty mug", "after four sips")
	Hands.of(player).discard()
	await use(_prompted(bench, "Turn the vise"), "the vise")
	await stand(bench, Vector3(0.6, 0, 1.0))
	await use(_prompted(bench, "Pull the drill"), "the drill")
	var flood := await enter("HangarFlood") as LabHangarFlood
	await stand(flood, Vector3(0, 0, 1.0))
	await use(_prompted(flood, "Turn off the floodlights"), "the floodlights")
	await use(_prompted(flood, "Swing the lamps"), "the lamps")
	check(not flood.on and flood.aim == 1, "the floodlights did nothing")
	var bottle := await enter("HangarExtinguisher") as LabHangarExtinguisher
	await stand(bottle, Vector3(0, 0, 1.0))
	await use(_prompted(bottle, "Take the fire"), "the fire extinguisher")
	await press(Hands.USE)
	await use(_prompted(bottle, "Hang up"), "the bracket")
	check(not Hands.has(bottle, "lab_extinguisher"), "it was not hung up")


func test_lab_hangar_gallery_things_work() -> void:
	var racks := await enter("HangarRacks") as LabHangarRacks
	await stand(racks, Vector3(0, 0, 1.1))
	await use(_prompted(racks, "Open the rectifier"), "the rectifier")
	check(racks.is_open, "the rectifier is shut")
	var tape := await enter("HangarTape") as LabHangarTape
	await stand_on(2.6, -9.0, 3.0)
	await use(_prompted(tape, "Play the tape"), "the tape")
	equal(tape.next, 1, "the next tape")
	var transit := await enter("HangarTransit") as LabHangarTransit
	await stand(transit, Vector3(0, 0, 1.0))
	await use(transit.find_child("Station", true, false) as Interactable, "the transit")
	Input.action_press(&"left")
	await physics_frames(20)
	Input.action_release(&"left")
	await leave()
	equal(game.player.station, null, "still at the transit")


## The first thing in a prop whose prompt begins with some words.
func _prompted(prop: Node3D, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, words])
	return null
