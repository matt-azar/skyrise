extends LabSuite
## The secret lab's posters, photographs, clocks, notices, signs and calendars.


func test_lab_prints_every_picture_is_known() -> void:
	var prints := Building.read_json(LabPrintsPoster.PRINTS)
	check(prints.size() >= 32, "only %d prints" % prints.size())
	var sources := FileAccess.get_file_as_string("res://docs/assets.csv")
	for id: String in prints:
		var about: Dictionary = prints[id]
		for key: String in ["kind", "title", "year", "maker", "holder"]:
			check(not String(about.get(key, "")).is_empty(), "%s has no %s" % [id, key])
		check(ResourceLoader.exists(LabPrintsPoster.SHEETS % about.sheet), "%s has no sheet" % id)
		check(sources.contains("/%s.webp (%s)," % [about.sheet, id]), "%s has no line in docs/assets.csv" % id)
		check(float(about.at[0]) + float(about.at[2]) <= float(about.of[0]) and float(about.at[1]) + float(about.at[3]) <= float(about.of[1]), id + " runs off its sheet")


func test_lab_prints_poster_can_be_read_closely() -> void:
	var poster := await enter("PrintsFinger") as LabPrintsPoster
	await stand(poster, Vector3(0, -1.55, 1.2))
	await use(poster._look, "the poster")
	check(poster._look.in_use(), "looking closely does not hold the camera")
	equal(poster._look.hint, "Silence Means Security, 1943. War Department, National Archives.", "what it says of itself")
	poster._look.leave()


func test_lab_prints_crooked_picture_is_straightened_and_the_field_tilts_it() -> void:
	var photo := await enter("PrintsV173") as LabPrintsPoster
	check(not photo.is_straight and absf(photo._hung.rotation_degrees.z) > 1.0, "it does not hang crooked")
	await stand(photo, Vector3(0, -1.55, 1.2))
	await use(photo._nudge, "the crooked frame")
	await wait_until(func() -> bool: return absf(photo._hung.rotation_degrees.z) < 0.05, 2.0, "the frame to hang straight")
	check(photo.is_straight and photo._look.enabled and photo._look.collision_layer != 0, "it cannot be looked at once straight")
	var state := photo.capture()
	photo.restore({"straight": false, "tilt": 3.0})
	check(not photo.is_straight, "a crooked one was not restored")
	photo.restore(JSON.parse_string(JSON.stringify(state)))
	check(photo.is_straight and absf(photo._hung.rotation.z) < 0.001, "a straight one was not restored")
	await stand_on(-7.0, 4.5)
	lab().tell(&"field", {"on": true})
	await wait_until(func() -> bool: return not photo.is_straight, 4.0, "the field to tilt a frame nobody sees")
	lab().tell(&"field", {"on": false})


func test_lab_prints_poster_hides_a_note() -> void:
	var poster := await enter("PrintsKey") as LabPrintsPoster
	await stand(poster, Vector3(0.2, -1.55, 1.0))
	await use(poster._lift, "the corner")
	check(poster.is_lifted and poster._note.visible, "nothing is behind it")
	check(Captions.showing(poster).contains("Wall patched"), "the note is not read out")
	await wait_until(func() -> bool: return not poster.is_lifted, LabPrintsPoster.HOLD_SECONDS + 3.0, "the sheet to fall back")
	check(not poster._note.visible and absf(poster._rolls[0].rotation.x) < 0.01, "the sheet did not fall back")


func test_lab_prints_clocks_stop_together() -> void:
	var clock := await enter("PrintsClockPhysics") as LabPrintsClock
	var other := await enter("PrintsClockHangar") as LabPrintsClock
	var broken := await enter("PrintsClockColonel") as LabPrintsClock
	check(absf(clock.time() - other.time()) < 2.0, "the clocks do not agree")
	equal(broken.reading(), "10:47. This clock has stopped.", "the colonel's clock")
	await stand(clock, Vector3(0, -2.3, 1.2))
	await use(clock.get_children().filter(func(child: Node) -> bool: return child is Interactable)[0], "the clock")
	check(Captions.showing(clock).contains(":") and not Captions.showing(clock).contains("stopped"), "the clock does not tell the time")
	lab().tell(&"field", {"on": true})
	check(LabPrintsClock.held >= 0.0 and clock.time() == other.time(), "the field does not stop them together")
	check(clock.reading().ends_with("The clock has stopped."), "a stopped clock does not say so")
	lab().tell(&"field", {"on": false})
	check(LabPrintsClock.held < 0.0, "they do not start again")


func test_lab_prints_notices_can_be_moved() -> void:
	var board := await enter("PrintsBoardWestPassage") as LabPrintsBoard
	await stand(board, Vector3(0, -1.5, 1.2))
	await use(board._station, "the notice board")
	check(board._station.in_use(), "the board cannot be used")
	board._on_key(_key(&"right"))
	equal(board.chosen, 1, "the next notice")
	board._on_key(_key(&"fire"))
	check(board.is_held, "the notice does not come off")
	var from := board._papers[1].position
	Input.action_press(&"right")
	await physics_frames(20)
	Input.action_release(&"right")
	check(board._papers[1].position.x > from.x + 0.05, "the notice does not move")
	board._on_key(_key(&"fire"))
	check(not board.is_held, "the notice is not pinned")
	var spot := board._papers[1].position
	var state: Dictionary = JSON.parse_string(JSON.stringify(board.capture()))
	board._station.leave()
	board._papers[1].position = from
	board.restore(state)
	check(board._papers[1].position.distance_to(spot) < 0.001, "the notice is not where it was left")


func test_lab_prints_calendar_runs_out() -> void:
	var calendar := await enter("PrintsCalendarAirlock") as LabPrintsCalendar
	equal(calendar.day, 16, "the day on top")
	equal(calendar.weekday(), "Friday", "November 16, 1962")
	await stand(calendar, Vector3(0, -1.55, 1.0))
	await use(calendar._tear, "the calendar")
	equal(calendar.day, 17, "the next day")
	check(Captions.showing(calendar).begins_with("Saturday, November 17"), "it does not say the day")
	while calendar.day <= LabPrintsCalendar.DAYS:
		calendar.tear()
	check(not calendar._page.visible, "pages are left after the 30th")
	calendar.restore(JSON.parse_string(JSON.stringify(calendar.capture())))
	check(not calendar._page.visible, "an empty calendar was not restored")
	calendar.tear()
	equal(calendar.day, 1, "a new November")
	equal(calendar.weekday(), "Thursday", "November 1, 1962")


func test_lab_prints_extinguisher_and_sign() -> void:
	var bottle := await enter("PrintsExtinguisherPhysics") as LabPrintsExtinguisher
	await stand(bottle, Vector3(0, -1.15, 1.2))
	await use(bottle._touch, "the extinguisher")
	check(Hands.has(bottle, LabPrintsExtinguisher.ID) and not bottle._here.visible, "it is not in the player's hands")
	Hands.carried(bottle).on_use.call(game.player)
	check((Hands.carried(bottle).get_node("Cloud") as GPUParticles3D).emitting, "it does not spray")
	await use(bottle._touch, "the bracket")
	check(not Hands.has(bottle, LabPrintsExtinguisher.ID) and bottle._here.visible, "it does not go back")
	var plate := await enter("PrintsSignVisitor") as LabPrintsSign
	await stand(plate, Vector3(0, -1.55, 1.0))
	await use(plate.get_children().filter(func(child: Node) -> bool: return child is Interactable)[0], "the sign")
	check(plate._shake != null and plate._shake.is_valid(), "the sign does not ring")


func _key(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
