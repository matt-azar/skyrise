extends TestSuite
## The drive-in's screen, booth and speakers.

const LEVEL := 57


func test_diner_show_is_playing_on_arrival() -> void:
	var show := await _enter()
	check(show.is_playing(), "the screen is dark on arrival")
	equal(show.film, "destination", "the film on arrival")
	var start := show.gone[show.active]
	await wait_until(func() -> bool: return show.gone[show.active] > start + 1.0, 8.0, "the film to move")
	await wait_until(func() -> bool: return show.light() > 0.1, 4.0, "light from the picture")
	check(show.tone() != Color.WHITE, "a color film throws white light")
	for id: String in DinerShow.EVENING:
		check(DinerShow.length_of(id) > 5.0 and not DinerShow.title_of(id).is_empty(), id + " is not described")
		if not DinerShow.DRAWN.has(id):
			var film := load("res://art/films/diner_%s.ogv" % id) as VideoStream
			check(film != null, id + " has no film")
			equal(String(DinerShow.about(id).tones).length() % 3, 0, id + "'s colors")
			check(String(DinerShow.about(id).tones).length() / 3 >= int(DinerShow.length_of(id)) - 1, id + " has too few colors")


func test_diner_show_runs_by_itself() -> void:
	var show := await _enter()
	var heard: Array[String] = []
	Diner.of(show).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"show" and about.playing:
			heard.append(String(about.film)))
	show.choose("sputnik")
	equal(show.film, "sputnik", "the film that was chosen")
	show.gone[show.active] = DinerShow.length_of("sputnik") - 3.0
	show._open(true)
	var side := show.active
	await wait_until(func() -> bool: return show.reels[1 - side] == "duck" and show.arcs[1 - side], 5.0, "the next reel to be ready")
	await wait_until(func() -> bool: return show.film == "duck", 12.0, "the change-over")
	check(show.active == 1 - side, "the same projector went on")
	check(heard.has("sputnik") and heard.has("duck"), "the news did not tell of the films: %s" % [heard])
	show.choose("intermission")
	await wait_until(func() -> bool: return show.light() > 0.1, 4.0, "the intermission clock")
	check(show.is_playing(), "the intermission is not on")


func test_diner_show_board_and_switch() -> void:
	var show := await _enter()
	var board := _prop("ShowBoard") as DinerShowBoard
	_stand(Vector3(-12.6, 0, 12.95))
	await use(board.row("sputnik"), "the newsreel's line")
	equal(show.film, "sputnik", "the film from the board")
	var switch := board.get_node(^"Switch") as Interactable
	await use(switch, "the switch")
	check(not show.is_playing() and show.film.is_empty(), "the show did not stop")
	await wait_until(func() -> bool: return show.light() < 0.01, 5.0, "the lamp to go out")
	await wait_until(func() -> bool: return not show._glow.visible, 5.0, "the light on the lot to go out")
	await use(switch, "the switch")
	equal(show.film, "sputnik", "the film after starting again")


func test_diner_show_by_hand() -> void:
	var show := await _enter()
	var machine := _prop("ShowProjector2") as DinerShowProjector
	var rack := _prop("ShowRack") as DinerShowRack
	_stand(Vector3(-13.0, 0, 13.75))
	await use(rack.slot_of("design"), "the reel in the rack")
	check(Hands.has(game.player, "diner_reel:design"), "no reel in the hands")
	_stand(Vector3(-13.2, 0, 12.45))
	await use(machine.get_node(^"Magazine") as Interactable, "the magazine")
	equal(show.reels[1], "design", "the reel on the projector")
	check(not show.threaded[1], "the reel is already threaded")
	Hands.of(game.player).discard()
	var gate := machine.get_node(^"Gate") as ThreadStation
	await use(gate, "the gate")
	for i: int in gate.points.size():
		gate.pick(i)
	await wait_until(func() -> bool: return show.threaded[1], 5.0, "the film to be threaded")
	await wait_until(func() -> bool: return gate.player == null, 5.0, "the player to step back")
	await physics_frames(60)
	await use(machine.get_node(^"Arc") as Interactable, "the arc")
	await use(machine.get_node(^"Motor") as Interactable, "the motor")
	check(show.arcs[1] and show.motors[1], "the second projector is not running")
	equal(show.film, "destination", "the film before the change")
	await use(machine.get_node(^"Change") as Interactable, "the change-over")
	equal(show.film, "design", "the film after the change")
	check(not show.motors[0] and not show.arcs[0], "the first projector still runs")
	var lens := machine.get_node(^"Lens") as PropStation
	await use(lens, "the lens")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return show.focus > 0.6, 4.0, "the focus to change")
	Input.action_release(&"right")
	lens.leave()
	await settle()
	# Left alone at the end, somebody steps in.
	show.gone[1] = DinerShow.length_of("design") + 1.0
	await wait_until(func() -> bool: return show.film == "killers", 40.0, "the show to go on")


func test_diner_show_remembers() -> void:
	var show := await _enter()
	show.choose("duck")
	show.gone[show.active] = 61.0
	show._open(true)
	show.focus = 0.4
	var saved := JSON.parse_string(JSON.stringify(show.capture())) as Dictionary
	show.choose("phantom")
	show.set_running(false)
	show.restore(saved)
	equal(show.film, "duck", "the film after coming back")
	check(show.gone[show.active] > 60.0 and show.gone[show.active] < 64.0, "the place in the film was lost")
	check(is_equal_approx(show.focus, 0.4), "the focus was lost")
	await wait_until(func() -> bool: return show.gone[show.active] > 61.5, 8.0, "the film to go on")


func test_diner_show_slides_and_sound() -> void:
	var show := await _enter()
	var lantern := _prop("ShowSlides") as DinerShowSlides
	_stand(Vector3(-14.55, 0, 12.85))
	await use(lantern.get_node(^"Lamp") as Interactable, "the lantern")
	equal(show.slide, 0, "the slide on the screen")
	await use(lantern.get_node(^"Push") as Interactable, "the next slide")
	equal(show.slide, 1, "the next slide on the screen")
	await use(lantern.get_node(^"Lamp") as Interactable, "the lantern")
	equal(show.slide, -1, "the slide after switching off")
	var rack := _prop("ShowSound") as DinerShowSound
	_stand(Vector3(-14.3, 0, 12.9))
	var knob := rack.get_node(^"MonitorKnob") as Interactable
	var monitor := rack.get_node(^"Monitor") as DinerShowSpeaker
	await use(knob, "the monitor's knob")
	equal(monitor.knob, 2, "the monitor's step")
	await use(rack.get_node(^"LotKnob") as Interactable, "the lot's knob")
	equal(show.lot_gain, 0.0, "the lot's sound")


func test_diner_show_speakers() -> void:
	var show := await _enter()
	var post := _prop("ShowPost3") as DinerShowPost
	var speaker := post.speakers[1]
	_stand(Vector3(-12.75, 0, -2.6))
	await wait_until(func() -> bool: return show.heard() > 0.0, 4.0, "the film to be heard on the lot")
	var before := show.heard()
	await use(speaker.get_node(^"Take") as Interactable, "the speaker")
	check(post.is_hung(1), "the speaker is not on the window")
	var car := post._cars[1]
	check(speaker.global_position.distance_to((car.call(&"window") as Node3D).global_position) < 0.6, "the speaker hangs away from the window")
	check(speaker.knob > 0, "the speaker is silent on the window")
	await wait_until(func() -> bool: return show.heard() > before * 1.5, 4.0, "the speaker to be louder than the lot")
	var saved := JSON.parse_string(JSON.stringify(post.capture())) as Dictionary
	var seat := (car.get(&"_seats") as Array)[0] as Seat # The dial faces the seats.
	seat.use(game.player)
	await physics_frames(90)
	var knob := speaker.get_node(^"Knob") as Interactable
	var way := (knob.global_position - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()
	equal(game.player.target, knob, "looking at the knob from the seat")
	await press(&"interact")
	equal(speaker.knob, 3, "the knob's step")
	game.player.stand()
	await settle()
	_stand(Vector3(-12.75, 0, -2.6))
	await physics_frames(90)
	await use(speaker.get_node(^"Take") as Interactable, "the speaker")
	check(not post.is_hung(1), "the speaker is still on the window")
	post.restore(saved)
	check(post.is_hung(1) and speaker.knob == 2, "the speaker did not come back to the window")
	car.global_position += Vector3(0, 0, 2.0) # Off it goes.
	await wait_until(func() -> bool: return not post.is_hung(1), 4.0, "the cord to pull it loose")
	check((_prop("ShowPost10") as DinerShowPost).is_hung(1), "Ivy has no speaker")


func _enter() -> DinerShow:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await settle()
	return DinerShow.of(game.floors.floor_root)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _stand(at: Vector3) -> void:
	game.player.global_position = game.floors.floor_root.to_global(at)
	game.player.velocity = Vector3.ZERO
