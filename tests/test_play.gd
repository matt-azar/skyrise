extends TestSuite
## Plays the real game with real input.


# At real speed: the floor loads in the background, as it does for a player.
func test_walk_call_and_ride() -> void:
	await start_game()
	var player := game.player
	var start := player.global_position
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.z < 3.0, 10.0, "the walk to the elevator")
	Input.action_release(&"forward")
	check(absf(player.global_position.x - start.x) < 0.2, "drifted while walking forward")
	check(game.elevator.is_shut(), "the elevator should wait for a call")
	await use(game.elevator.get_node(^"CallButton/Button") as Interactable, "the call button")
	await wait_until(game.elevator.is_open, 5.0, "the doors")
	await look_at_point(game.elevator.global_position + Vector3.UP * 1.67)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.elevator.to_local(player.global_position).z < 0.2, 5.0,
			"stepping in")
	Input.action_release(&"forward")
	await physics_frames(20)
	_visited_before(30)
	await use(game.elevator.get_node(^"Panel/Stop30") as Interactable, "the button for 30")
	equal(game.elevator.destination, 30, "destination")
	await wait_until(func() -> bool: return game.elevator.destination == 0 and game.elevator.is_open(),
			30.0, "the ride")
	equal(game.floors.level, 30, "level")
	player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.z > 2.5, 5.0, "stepping out")
	Input.action_release(&"forward")
	check(absf(player.global_position.y - Building.elevation(30)) < 0.1, "not standing on level 30")


func test_a_floor_can_be_typed() -> void:
	await start_game()
	_visited_before(30)
	var player := game.player
	var display := game.elevator.get_node(^"Panel") as ElevatorPanel
	await _type("30")
	equal(display.get(&"_typed"), "", "typed outside the elevator")
	player.place(game.elevator.global_position + Vector3.UP * 0.02)
	await physics_frames(2)
	await _type("99")
	await wait_until(func() -> bool: return display.get(&"_typed") == "", 4.0, "the wait after typing")
	equal(game.elevator.destination, 0, "destination after a floor that has no stop")
	await _type("30")
	equal(display.get(&"_typed"), "30", "typed")
	await wait_until(func() -> bool: return game.elevator.destination == 30, 4.0, "the elevator to take the number")
	await wait_until(func() -> bool: return game.elevator.destination == 0, 30.0, "the ride")
	equal(game.floors.level, 30, "level")


func test_every_stop_has_a_button_in_reach() -> void:
	await start_game()
	game.player.place(game.elevator.global_position + Vector3(-0.2, 0.02, -0.1))
	await physics_frames(2)
	for stop: Dictionary in Building.levels():
		var button := game.elevator.get_node_or_null("Panel/Stop%d" % stop.level) as Interactable
		check(button != null, "no button for %s" % stop.label)
		if button != null:
			await look_at_point(button.global_position)
			equal(game.player.target, button, "what is looked at for " + String(stop.label))
			equal(ElevatorPanel.find(stop.label).get("level"), stop.level, "typing " + String(stop.label))


func test_question_mark_goes_somewhere_new() -> void:
	await start_game()
	game.player.place(game.elevator.global_position + Vector3(0.2, 0.02, -0.1))
	await physics_frames(2)
	await _type("3")
	await use(game.elevator.get_node(^"Panel/QuestionButton") as Interactable, "the question mark")
	var picked := game.elevator.destination
	check(picked != 0 and Building.stop_at(picked).floor != "lobby", "went to %d from the lobby" % picked)
	await physics_frames(150)
	equal(game.elevator.destination, picked, "destination after a number typed before")
	await wait_until(func() -> bool: return game.elevator.destination == 0, 60.0, "the ride")
	equal(game.floors.level, picked, "level")
	check(Visited.has(picked), "the floor should count as visited")


func test_question_mark_runs_out_of_new_floors() -> void:
	var before := Facts.capture()
	var was_here := Visited.here
	Facts.restore({})
	_visit(1)
	var floors: Dictionary[String, bool] = {}
	for stop: Dictionary in Building.stops():
		floors[stop.floor] = true
	# Each press finds a floor nobody has been to, until there are none.
	for i: int in floors.size() - 1:
		var stop := ElevatorPanel.somewhere_new(Visited.here)
		check(not Visited.has_floor(stop.floor), "%s was visited before" % stop.floor)
		_visit(int(stop.level))
	for id: String in floors:
		check(Visited.has_floor(id), "%s never came up" % id)
	# Then the start of the finale, though most storeys were never seen.
	equal(int(ElevatorPanel.somewhere_new(Visited.here).level), Finale.FIRST, "the level after every floor")
	_visit(Finale.FIRST)
	# Then any other floor.
	check(not ElevatorPanel.has_new_floors(), "new floors after the last one")
	for i: int in 200:
		var stop := ElevatorPanel.somewhere_new(23)
		check(stop.floor != "hotel" and not Finale.includes(int(stop.level)), "picked %s" % stop.floor)
	Facts.restore(before)
	Visited.here = was_here


func test_numbers_only_go_to_visited_floors() -> void:
	await start_game()
	game.player.place(game.elevator.global_position + Vector3(-0.2, 0.02, -0.1))
	await physics_frames(2)
	var panel := game.elevator.get_node(^"Panel") as ElevatorPanel
	await use(panel.get_node(^"Stop30") as Interactable, "the button for 30")
	equal(game.elevator.destination, 0, "destination of a button not visited")
	await _type("30")
	panel.go()
	equal(game.elevator.destination, 0, "destination of a number not visited")
	await use(panel.get_node(^"Stop-18") as Interactable, "the button for B18")
	equal(game.elevator.destination, 0, "destination of a level of the finale")
	# One storey of a floor is enough for all of them.
	_visited_before(23)
	await use(panel.get_node(^"Stop25") as Interactable, "the button for 25")
	equal(game.elevator.destination, 25, "destination of another storey")
	await wait_until(func() -> bool: return game.elevator.destination == 0, 60.0, "the ride")


func _visited_before(level: int) -> void:
	Facts.announce(&"floor_entered", str(level))


func _visit(level: int) -> void:
	Visited.here = level
	Facts.announce(&"floor_entered", str(level))


func _type(text: String) -> void:
	for digit: String in text:
		var event := InputEventKey.new()
		event.physical_keycode = (KEY_0 + int(digit)) as Key
		event.pressed = true
		Input.parse_input_event(event)
		await get_tree().process_frame


func test_doors_never_trap_the_player() -> void:
	await start_game()
	game.elevator.open_doors()
	await wait_until(game.elevator.is_open, 5.0, "the doors")
	game.player.place(Vector3(0, 0.02, 1.1))
	await physics_frames(2)
	game.elevator.ride_to(30)
	await physics_frames(240)
	equal(game.elevator.destination, 0, "destination with the doorway blocked")
	equal(game.floors.level, 1, "level with the doorway blocked")
	check(game.elevator.is_open(), "doors should have opened again")
	# Leaving the cab after pressing a button cancels the ride.
	game.player.place(Vector3(0, 0.02, 0))
	await physics_frames(2)
	game.elevator.ride_to(30)
	game.player.place(Vector3(0, 0.02, 4))
	await physics_frames(180)
	equal(game.floors.level, 1, "level after stepping out")
	equal(game.elevator.destination, 0, "destination after stepping out")


func test_door_opens_away_and_is_remembered() -> void:
	await start_game()
	await ride_to(30)
	var door := game.floors.floor_root.get_node(^"Generated/Walls/OfficesFront/DoorC") as Door
	game.player.place(door.global_position + Vector3(-1.2, 0.02, 0))
	await physics_frames(2)
	var handle := door.find_children("*", "Interactable", true, false)[0] as Interactable
	await look_at_point(door.global_position + Vector3.UP * 1.1)
	equal(game.player.target, handle, "looking at the door")
	await press(&"interact")
	check(door.is_open, "the door did not open")
	await physics_frames(60)
	game.player.yaw = -PI / 2.0
	game.player.pitch = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x > 12.0, 5.0,
			"walking through the door")
	Input.action_release(&"forward")
	await game.floors.load_floor(1)
	await game.floors.load_floor(30)
	door = game.floors.floor_root.get_node(^"Generated/Walls/OfficesFront/DoorC") as Door
	check(door.is_open, "the open door was forgotten")


func test_save_restores_place_notes_and_facts() -> void:
	await start_game()
	await ride_to(30)
	var player := game.player
	player.place(Vector3(16, Building.elevation(30) + 0.02, -3.0), 0.0, 0.0)
	var computer := game.floors.floor_root.get_node(
			^"Generated/Props/OfficeComputers_1_1").find_children("*", "Area3D", true, false)[0] as ActivityStation
	await physics_frames(3)
	await use(computer, "the computer")
	equal(player.station, computer, "station in use")
	var stood := player.global_position
	Input.action_press(&"back")
	for letter: String in "hello":
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.unicode = letter.unicode_at(0)
		Input.parse_input_event(event)
		await get_tree().process_frame
	await physics_frames(10)
	Input.action_release(&"back")
	check(player.global_position.distance_to(stood) < 0.05, "walked while using the computer")
	await press(&"leave")
	equal(player.station, null, "station after leaving")
	check(not get_tree().paused, "leaving the computer must not pause the game")
	var key := computer.station_key()
	equal(Save.section("stations").get(key), "hello", "the note")
	Facts.put("story.example", "kept", ["story"])
	game.store()
	var place := player.global_position

	Save.reset()
	Facts.restore({})
	await start_game(false)
	equal(game.floors.level, 30, "restored level")
	check(game.player.global_position.distance_to(place) < 0.1, "restored to the wrong place")
	equal(Save.section("stations").get(key), "hello", "restored note")
	equal(Facts.with_tag("story"), ["story.example"] as Array[String], "restored facts")
	equal(Facts.value("device_used:" + key), 1.0, "times the computer was used")


func test_damaged_save_starts_fresh() -> void:
	await start_game()
	var file := FileAccess.open(Save.path(), FileAccess.WRITE)
	file.store_string("{ \"version\": 1, \"player\": ")
	file.close()
	await start_game(false)
	equal(game.floors.level, 1, "level")
	check(FileAccess.file_exists(Save.path() + ".bad"), "the damaged save was not kept")


func test_graphics_can_be_turned_down() -> void:
	await start_game()
	var sky: Environment = (game.get_node(^"Sky") as WorldEnvironment).environment
	var choice := game.hud.get_node(^"%Graphics") as OptionButton
	equal(choice.selected, 0, "the game should start with its full look")
	check(sky.ssao_enabled, "the full look has shade in corners")
	await press(&"pause")
	var menu := choice.get_parent() as Control
	check(menu.get_global_rect().size.y < menu.get_viewport_rect().size.y, "the menu should fit on the screen")
	choice.select(2)
	choice.item_selected.emit(2)
	equal(get_tree().root.scaling_3d_scale, 0.5, "Low draws fewer dots")
	check(not sky.ssao_enabled, "Low leaves the shade out")
	await press(&"pause")
	var kept := ConfigFile.new()
	kept.load(Args.value("save-dir", "user://").path_join("settings.cfg"))
	equal(kept.get_value("video", "graphics"), 2, "the choice should be remembered")
	Settings.set_graphics(0)
	Settings.store()


func test_pause_stops_the_player() -> void:
	await start_game()
	await press(&"pause")
	check(get_tree().paused, "Esc should pause")
	await press(&"pause")
	check(not get_tree().paused, "Esc should resume")


## The panel says where the elevator goes from the press of the button. Only the sign over
## the door counts the floors on the way.
func test_panel_shows_where_it_goes() -> void:
	await start_game()
	game.player.place(Vector3(0, 0.02, -0.2), PI, 0.0)
	await physics_frames(3)
	var panel := game.elevator.get_node(^"Panel") as ElevatorPanel
	panel.go_somewhere_new()
	var goal := game.elevator.destination
	var wanted := Building.label_of(goal)
	var big := panel.get(&"_big") as Label3D
	var over_door := game.elevator.get_node(^"CabSign/Label") as Label3D
	equal(big.text, wanted, "the panel at once")
	equal(over_door.text, "L", "the sign over the door at once")
	var seen := {}
	while game.elevator.destination != 0:
		seen[big.text] = true
		await get_tree().process_frame
	equal(seen.keys(), [wanted], "what the panel showed on the way")
	equal(game.elevator.level, goal, "level after the ride")
	equal(over_door.text, wanted, "the sign over the door at the end")
