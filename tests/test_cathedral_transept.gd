extends CathedralSuite
## The cathedral's north transept, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _type(station: PropStation, key: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = unicode
	event.pressed = true
	station.pressed.emit(event)


func test_transept_pendulum() -> void:
	var pendulum := await enter("TranseptPendulum") as CathedralTranseptPendulum
	await stand(pendulum, Vector3(0, 0, 2.3))
	await use(_find(pendulum, "Take hold"), "the bob")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return pendulum.drawn > 0.99, 6.0, "drawing the bob back")
	Input.action_release(&"back")
	await press(&"fire")
	equal(pendulum.state, CathedralTranseptPendulum.TIED, "the bob after tying")
	await get_tree().create_timer(0.6).timeout
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return pendulum.state == CathedralTranseptPendulum.SWINGING, 8.0, "the thread to burn")
	Input.action_release(&"fire")
	await press(&"leave")
	check(cathedral().has_kept("pendulum"), "the duty was not ticked")
	check(absf(pendulum._period() - 7.15) < 0.1, "13 m of wire should take about 7 seconds, not %f" % pendulum._period())
	pendulum.since -= 60.0 * 5.0 # Five hours of its own time
	check(absf(pendulum.turned() - 49.0) < 1.0, "it turned %f degrees" % pendulum.turned())
	equal(pendulum.fallen(), Vector2i(0, 9), "pins down")
	await press(&"leave")
	await get_tree().create_timer(0.8).timeout
	await stand(pendulum, Vector3(-2.2, 0, 0))
	await use(_find(pendulum, "Stand the pins"), "the pins")
	equal(pendulum.fallen().y, 0, "pins down after standing them up")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(pendulum.capture()))
	pendulum.restore({})
	equal(pendulum.state, CathedralTranseptPendulum.STILL, "without a save")
	pendulum.restore(saved)
	check(pendulum.reach_now() > 1.2 and pendulum.turned() > 48.0, "it forgot its swing")
	pendulum.set_fast(false)
	var before := pendulum.turned()
	pendulum.since -= 3600.0
	check(absf(pendulum.turned() - before - 9.8) < 0.1, "an hour of true time turned it %f" % (pendulum.turned() - before))


func test_transept_pendulum_let_go_by_hand() -> void:
	var pendulum := await enter("TranseptPendulum") as CathedralTranseptPendulum
	await stand(pendulum, Vector3(0, 0, 2.3))
	await use(_find(pendulum, "Take hold"), "the bob")
	pendulum._draw(0.7)
	await press(&"leave")
	equal(pendulum.state, CathedralTranseptPendulum.SWINGING, "let go")
	check(pendulum.drift > 0.0, "a hand should push it aside")
	check(not cathedral().has_kept("pendulum"), "that should not count")


func test_transept_clock() -> void:
	var clock := await enter("TranseptClock") as CathedralTranseptClock
	# New moon of August 12, 2026, 17:37, and full moon of August 28, 4:19.
	var new_moon := Time.get_unix_time_from_datetime_string("2026-08-12T17:37:00")
	var full := Time.get_unix_time_from_datetime_string("2026-08-28T04:19:00")
	var age := CathedralTranseptSky.age(new_moon)
	check(minf(age, CathedralTranseptSky.MONTH - age) < 0.8, "the moon's age at a new moon is %f" % age)
	check(absf(CathedralTranseptSky.age(full) - 14.77) < 0.8, "the moon's age at a full moon is %f" % CathedralTranseptSky.age(full))
	var solstice := Time.get_unix_time_from_datetime_string("2026-06-21T08:24:00")
	check(absf(CathedralTranseptSky.sun(solstice) - 90.0) < 0.1, "the sun at midsummer is at %f" % CathedralTranseptSky.sun(solstice))
	await stand(clock, Vector3(1.2, 0, 1.6))
	await use(clock.get_node(^"Crank") as Interactable, "the crank")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return clock.passed > 0.4, 30.0, "the apostles to come out")
	check(clock._apostles.any(func(one: MeshInstance3D) -> bool: return one.visible), "no apostle is to be seen")
	equal(clock._apostles.size(), 12, "apostles")
	await wait_until(func() -> bool: return cathedral().has_kept("clock"), 45.0, "the procession")
	Input.action_release(&"fire")
	await press(&"leave")
	check(clock.passed < 0.01, "the doors should have shut") # The crank may turn a moment longer.
	cathedral().tell(&"hour", {"hour": 3})
	check(clock.by_itself, "it did not follow the great clock")
	await wait_until(func() -> bool: return clock.passed > 0.05, 5.0, "the apostles to come out by themselves")


func test_transept_church_year() -> void:
	for q: Array in [["2025-04-20", "2024-12-01"], ["2026-04-05", "2025-11-30"], ["2027-03-28", "2026-11-29"], ["2038-04-25", "2037-11-29"]]: # Easter Day, and the Advent before it
		var year := int(String(q[0]).left(4))
		equal(CathedralTranseptSky.easter(year), int(Time.get_unix_time_from_datetime_string(q[0]) / 86400.0), "Easter in %d" % year)
		equal(CathedralTranseptSky.advent(year - 1), int(Time.get_unix_time_from_datetime_string(q[1]) / 86400.0), "Advent in %d" % (year - 1))
	for q: Array in [["2026-12-26", 1], ["2027-01-03", 1], ["2027-01-06", 2], ["2027-02-10", 3], ["2027-04-01", 4], ["2027-07-01", 5], ["2027-12-01", 0]]:
		equal(CathedralTranseptSky.season(Time.get_unix_time_from_datetime_string("%sT12:00:00" % q[0]))[0], q[1], "the season on %s" % q[0])
	check(CathedralTranseptSky.star_words(Time.get_unix_time_from_datetime_string("2026-12-25T12:00:00")).contains("Sagittarius"), "where the sun is at Christmas")


func test_transept_brass() -> void:
	var brass := await enter("TranseptBrassCorp") as CathedralTranseptBrass
	var rail := await enter("TranseptRail") as CathedralTranseptRail
	await stand(brass, Vector3(0, 0, 1.2))
	await use(_find(brass, "Lay paper"), "the brass")
	brass._at = -CathedralTranseptBrass.SIZE / 2.0
	for row: int in 22:
		for i: int in 8:
			brass.rub(Vector2(0.083 * (1 if row % 2 == 0 else -1), 0))
		brass.rub(Vector2(0, 0.07))
	check(brass.coverage() > CathedralTranseptBrass.WHOLE, "only %f is rubbed" % brass.coverage())
	_type(brass._station, KEY_3)
	_type(brass._station, KEY_ENTER)
	await physics_frames(3)
	check(cathedral().has_kept("brass") and rail.hung.has("corp"), "it was not hung up")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(rail.capture()))
	rail.restore(saved)
	await stand(rail, Vector3(1.2, 0, 1.0))
	await use(_find(rail, "Take down"), "the rubbing")
	check(Hands.has(rail, CathedralTranseptRail.ID), "it is not in the hand")
	Hands.of(game.player).item.on_use.call(game.player)
	check(rail._sheets.has("corp"), "it was not hung up again")


func test_transept_chapels() -> void:
	var votives := await enter("TranseptVotives") as CathedralTranseptVotives
	await stand(votives, Vector3(0, 0, 1.1))
	var before := votives.lit.size()
	await use(_find(votives, "Light a candle"), "a candle")
	equal(votives.lit.size(), before + 1, "candles burning")
	var card := await enter("TranseptSoulsStand") as CathedralTranseptReading
	await stand(card, Vector3(0, 0, 0.8))
	await use(_find(card, "Hear Psalm 23"), "the reading")
	check(card.is_playing(), "nothing is read")
	card.play()
	check(not card.is_playing(), "the reading did not stop")
	for node: Node in card.get_parent().get_children():
		if node is CathedralTranseptReading:
			for line: String in (node as CathedralTranseptReading).lines:
				check(not Voice.text_of("cathedral_transept/" + line).is_empty(), "%s has no words" % line)
	var ship := await enter("TranseptShipGreat") as CathedralTranseptShip
	await stand(ship, Vector3(0, 0, -0.9))
	await use(_find(ship, "sailing"), "the ship's cord")
	check(ship.is_processing(), "the ship hangs still")
	var picture := await enter("TranseptPictureGalilee") as CathedralTranseptPicture
	await stand(picture, Vector3(0, -1.5, 1.5))
	await use(picture.get_node(^"Station") as Interactable, "the picture")
	await press(&"leave")
	var book := await enter("TranseptBook") as CathedralTranseptBook
	await stand(book, Vector3(0, -1.0, 0.8))
	await use(book.get_node(^"Station") as Interactable, "the book")
	for letter: String in "Nan":
		_type(book.get_node(^"Station") as PropStation, KEY_N, letter.unicode_at(0))
	_type(book.get_node(^"Station") as PropStation, KEY_ENTER)
	await press(&"leave")
	equal(book.lines()[-1][1], "Nan", "the last name")


func test_transept_confessional() -> void:
	var confessional := await enter("TranseptConfessional") as CathedralTranseptConfessional
	await stand(confessional, Vector3(0.62, 0, 1.6))
	await use(_find(confessional, "Draw the curtain"), "the curtain")
	check(true in confessional._drawn, "the curtain did not move")
	var seats := confessional.get_children().filter(func(one: Node) -> bool: return one is Seat)
	equal(seats.size(), 2, "places")
	for seat: Seat in seats:
		seat.use(game.player)
		await physics_frames(5)
		check(game.player.seat != null, "nobody sits there")
		game.player.stand()
		await physics_frames(5)


func test_transept_dole() -> void:
	var dole := await enter("TranseptDole") as CathedralTranseptDole
	await stand(dole, Vector3(0, 0, 1.25))
	await use(_find(dole, "Open"), "the cupboard")
	await get_tree().create_timer(0.9).timeout
	await use(_find(dole, "Take a loaf"), "a loaf")
	check(Hands.has(dole, "loaf"), "no loaf in the hand")
	Hands.of(game.player).discard()


func test_transept_telescope() -> void:
	var scope := await enter("TranseptScope", 77) as CathedralTranseptScope
	await stand(scope, Vector3(0, 0, 0.75))
	await use(scope.get_node(^"Station") as Interactable, "the telescope")
	scope._zoom = 1
	for i: int in 7:
		scope._aim = scope.toward(i)
		await get_tree().process_frame
		await get_tree().process_frame
	equal(scope.seen.size(), 7, "bosses found")
	var boss := await enter("TranseptBoss5", 77)
	check(boss.global_position.distance_to(scope.to_global(scope.place(4))) < 0.2, "the telescope points beside the boss")
	await press(&"leave")
