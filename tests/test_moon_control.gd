extends MoonSuite
## The control room and the observatory of the moon base.

const STEP := 0.14 # How high the radio desk stands.


## Puts the player on the step the radio desk stands on.
func stand_on_step(x: float, z: float) -> void:
	game.player.place(MoonBase.middle + Vector3(x, STEP + 0.02, z))
	await physics_frames(3)


func test_moon_control_radio_plays_the_landing_and_gets_an_answer() -> void:
	var radio := await enter("ControlRadio") as MoonControlRadio
	var paper := game.floors.floor_root.get_node(^"Generated/Props/ControlTeletype") as MoonControlTeletype
	await stand_on_step(12.45, 5.45)
	radio.tuned = 61.0
	var knob := radio.get_node(^"Station") as PropStation
	await use(knob, "the radio")
	check(knob.in_use(), "the radio is being tuned")
	await wait_until(func() -> bool: return radio.clarity > 0.7 and radio.signal_id == "landing", 6.0, "the landing to come in")
	await wait_until(func() -> bool: return "radio" in base().entries, 8.0, "a line in the log")
	knob.leave()
	await physics_frames(60)
	await use(radio.find_child("Key", true, false) as Interactable, "the guard")
	check(radio.is_open and radio.sent == 0, "the guard lifts first")
	var told: Array[StringName] = []
	base().news.connect(func(what: StringName, _about: Dictionary) -> void: told.append(what))
	radio.use_key()
	equal(radio.sent, 1, "times sent")
	await wait_until(func() -> bool: return &"transmission" in told, 8.0, "Houston to answer")
	await wait_until(func() -> bool: return paper.is_printing, 8.0, "the teletype to start")
	await wait_until(func() -> bool: return not paper.is_printing, 60.0, "the teletype to finish")
	check("\n".join(PackedStringArray(paper.capture())).contains("STAY OFF THE AIR UNTIL FURTHER ORDERS"), "the message is on the paper")
	var kept: Variant = radio.capture()
	radio.restore({"tuned": 5.0, "sent": 0})
	radio.restore(JSON.parse_string(JSON.stringify(kept)))
	equal([radio.tuned, radio.sent], [61.0, 1], "what the radio remembers")


func test_moon_control_teletype_answers_what_is_typed() -> void:
	var paper := await enter("ControlTeletype") as MoonControlTeletype
	await stand_on_step(10.45, 5.45)
	await use(paper.get_node(^"Station") as PropStation, "the teletype")
	for letter: String in "visitors".split(""):
		var event := InputEventKey.new()
		event.pressed = true
		event.unicode = letter.unicode_at(0)
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	var enter_key := InputEventKey.new()
	enter_key.pressed = true
	enter_key.keycode = KEY_ENTER
	Input.parse_input_event(enter_key)
	Input.flush_buffered_events()
	await wait_until(func() -> bool: return paper.is_printing, 5.0, "an answer")
	await wait_until(func() -> bool: return not paper.is_printing, 20.0, "the end of it")
	var words := "\n".join(PackedStringArray(paper.capture()))
	check(words.contains("> VISITORS") and words.contains("THEY LANDED AT 1517"), "it is answered: " + words)
	paper.restore(["A", "B"])
	equal(paper.capture(), ["A", "B"], "the paper after a save")


func test_moon_control_dish_makes_the_picture_better() -> void:
	var desk := await enter("ControlConsoleAntenna") as MoonControlDeck
	var net := MoonControl.of(desk)
	var dish := game.floors.floor_root.get_node(^"Generated/Props/ControlDish") as Prop
	await stand_on(14.0, 3.25)
	var before := net.hearing()
	var station := desk.get_node(^"Station") as PropStation
	await use(station, "the dish's stick")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return net.dish_goal.x > 173.5, 8.0, "the dish to turn right")
	Input.action_release(&"right")
	net.steer(Vector2(net.dish_goal.x, 10.0))
	await wait_until(func() -> bool: return net.dish == net.dish_goal, 12.0, "the dish to arrive")
	station.leave()
	await physics_frames(60)
	check(net.hearing() > 0.97 and net.hearing() > before, "it hears the Earth: %f" % net.hearing())
	check("dish" in base().entries, "it is in the log")
	var bowl_way := (dish.get(&"_bowl") as Node3D).global_basis.z.normalized()
	check(bowl_way.dot(net.earth()) > 0.99, "the bowl outside points at the Earth: %s" % bowl_way)
	await use(desk.find_child("Lever", true, false) as Interactable, "the array's lever")
	await wait_until(func() -> bool: return net.power() > 12.0, 8.0, "full power")
	var kept: Variant = JSON.parse_string(JSON.stringify(net.capture()))
	net.restore({})
	net.restore(kept)
	check(net.hearing() > 0.97 and net.array > 78.0, "the dish and the array stay where they were put")


func test_moon_control_television_turns_the_right_way_up() -> void:
	var set := await enter("ControlTelevision") as Prop
	await stand_on(16.1, 5.2)
	await use(set.find_child("Flip", true, false).find_children("*", "Interactable", true, false)[0] as Interactable, "the flip switch")
	check(set.get(&"upright") == true, "the picture is the right way up")
	await look_at_point(set.to_global(Vector3(-0.09, 1.09, 0.26)))
	await wait_until(func() -> bool: return "television" in base().entries, 12.0, "somebody to have watched it")
	set.call(&"restore", {"on": false, "upright": false})
	set.call(&"restore", {"on": true, "upright": true})
	check(set.get(&"upright") == true, "it stays that way")


func test_moon_control_window_in_new_york_goes_out() -> void:
	var scope := await enter("ControlTelescope") as MoonControlTelescope
	await stand_on(15.0, -7.6)
	var station := scope.get_node(^"Station") as PropStation
	await use(station, "the telescope")
	check("telescope" in base().entries, "it is in the log")
	scope.turn_to(0)
	await wait_until(func() -> bool: return absf(scope.half - 1.35) < 0.01, 4.0, "the Earth")
	var place := scope.city()
	scope.look_to(place[0], place[1], 0.3)
	var closer := InputEventAction.new()
	closer.action = &"fire"
	closer.pressed = true
	Input.parse_input_event(closer)
	await wait_until(func() -> bool: return "new_york" in base().entries, 20.0, "the window")
	Input.action_release(&"fire")
	equal(scope.values().lamp, 1.0, "the light is on")
	scope.net.set_lights(false)
	await physics_frames(20)
	equal(scope.values().lamp, 1.0, "the news has not got there yet")
	await wait_until(func() -> bool: return scope.values().lamp == 0.0, 5.0, "the light to go out")
	station.leave()


func test_moon_control_plates_are_taken_and_developed() -> void:
	var scope := await enter("ControlTelescope") as MoonControlTelescope
	var bench := game.floors.floor_root.get_node(^"Generated/Props/ControlBench") as Prop
	scope.look_to(200.0, 28.0, 0.4)
	scope.take_plate()
	equal(scope.exposed.size(), 1, "plates waiting")
	await stand_on(16.3, -9.2)
	await use(bench.find_child("Trays", true, false) as Interactable, "the trays")
	await wait_until(func() -> bool: return (bench.get(&"hung") as Array).size() == 1, 16.0, "the plate to be hung up")
	equal(scope.exposed.size(), 0, "plates waiting after")
	var kept: Variant = JSON.parse_string(JSON.stringify(bench.call(&"capture")))
	bench.call(&"restore", [])
	bench.call(&"restore", kept)
	equal((bench.get(&"hung") as Array).size(), 1, "plates on the line after a save")


func test_moon_control_step_and_curtain_let_the_player_by() -> void:
	var curtain := await enter("ControlCurtain") as Prop
	await stand_on(11.3, 3.9)
	await look_at_point(MoonBase.middle + Vector3(11.3, 1.6, 5.4))
	Input.action_press(&"forward")
	await physics_frames(50)
	Input.action_release(&"forward")
	check(game.player.global_position.y > MoonBase.middle.y + STEP - 0.03 and game.player.global_position.z > MoonBase.middle.z + 4.7, "the step can be walked up: %s" % (game.player.global_position - MoonBase.middle))
	await stand_on(14.6, -8.5)
	await use(curtain.find_child("Curtain", true, false) as Interactable, "the curtain")
	check(curtain.capture() == true, "it is drawn")


func test_moon_control_log_and_lights() -> void:
	var board := await enter("ControlBoard") as Prop
	var own: int = (board.call(&"written") as Array).size()
	MoonBase.enter(board, "dish")
	equal((board.call(&"written") as Array).size(), own + 1, "lines on the board")
	await stand_on(7.2, 0.6)
	var net := MoonControl.of(board)
	await use(net.get_node(^"LightSwitch") as Interactable, "the light switch")
	check(not net.lights, "the lights are out")
	var computer := game.floors.floor_root.get_node(^"Generated/Props/ControlComputer") as Prop
	await stand_on(16.2, 1.1)
	await use(computer.find_child("Ask", true, false) as Interactable, "the computer's button")
	await wait_until(func() -> bool: return int(computer.get(&"asked")) == 1, 5.0, "the card")
	await use(computer.find_child("Card", true, false) as Interactable, "the card")
	check(Hands.has(computer, "moon_punch_card"), "the card is in hand")
