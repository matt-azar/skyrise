extends TestSuite
## The diner's yard, office and store room, and the sky over the lot.

const LEVEL := 57


func test_diner_yard_swings_jump_far() -> void:
	await _enter()
	var swings := _prop("YardSwings") as DinerYardSwings
	_stand(swings, Vector3(-0.6, 0, -1.3))
	await use(swings.seats[0], "the swing")
	check(swings.seats[0].in_use(), "not on the swing")
	# Leaning with the swing drives it higher; the other way would stop it.
	for i: int in 2400:
		_hold(&"forward" if swings.speeds[0] >= 0.0 else &"back")
		if swings.angles[0] > 0.5 and swings.speeds[0] > 1.0:
			break
		await get_tree().physics_frame
	_hold(&"")
	check(swings.angles[0] > 0.4, "pumping got no higher than %.2f" % swings.angles[0])
	swings.jump(0)
	await settle()
	check(not swings.seats[0].in_use() and swings.best > 6.0, "jumped %.1f feet" % swings.best)
	check(game.player.global_position.y > Building.elevation(LEVEL) - 0.1, "landed below the ground")
	await _comes_back(swings, func() -> bool: return swings.best > 6.0)


func test_diner_yard_rides() -> void:
	await _enter()
	var saw := _prop("YardSeesaw") as DinerYardSeesaw
	_stand(saw, Vector3(1.0, 0, 1.4))
	await use(saw.seats[1], "the seesaw")
	await wait_until(func() -> bool: return saw.is_shared, 30.0, "somebody at the other end")
	var ends: Array[float] = [saw.lean, saw.lean]
	for i: int in 60 * 14:
		ends = [minf(ends[0], saw.lean), maxf(ends[1], saw.lean)]
		await get_tree().physics_frame
	check(ends[1] - ends[0] > 0.3, "the seesaw does not go up and down: %s" % str(ends))
	saw.seats[1].leave()
	await settle()
	var turner := _prop("YardRound") as DinerYardRound
	turner.push(1.0)
	check(absf(turner.turning) > 0.2, "pushing does not turn it")
	_stand(turner, Vector3(0, 0, 1.7))
	await wait_until(func() -> bool: return absf(turner.turning) < 0.1, 90.0, "the merry-go-round to slow down")
	await use(turner.seat, "the merry-go-round")
	check(turner.seat.in_use(), "not on the merry-go-round")
	turner.seat.leave()
	await settle()
	var slide := _prop("YardSlide") as DinerYardSlide
	_stand(slide, Vector3(-1.5, 0, 0))
	await use(slide.seat, "the rocket's ladder")
	await wait_until(func() -> bool: return slide.state == DinerYardSlide.SITTING, 15.0, "the top")
	slide.go()
	await wait_until(func() -> bool: return not slide.seat.in_use(), 15.0, "the bottom")
	await physics_frames(60)
	var at := slide.to_local(game.player.global_position)
	check(at.z > 2.8 and absf(at.y) < 0.2, "the slide ends at %s" % at)
	var rocket := _prop("YardRocket") as DinerYardRocket
	_stand(rocket, Vector3(1.0, 0, 0.2))
	await use(rocket.station_, "Moon Shot")
	check(rocket.left > 1.0, "the rocket does not start")
	await _leave()


func test_diner_yard_sand() -> void:
	await _enter()
	var sand := _prop("YardSand") as DinerYardSand
	_stand(sand, Vector3(0, 0, 1.25))
	await use(sand.find_child("Pail", true, false) as Interactable, "the pail")
	sand.build()
	sand.dig()
	equal(sand.towers, 2, "towers in the sand")
	await _comes_back(sand, func() -> bool: return sand.towers == 2 and sand.dug == 1)
	sand.smooth()
	equal(sand.towers, 0, "towers after raking")


func test_diner_yard_satellite_is_timed() -> void:
	await _enter()
	var watch := DinerMoonwatch.of(self)
	var news: Array = []
	Diner.of(self).news.connect(func(what: StringName, about: Dictionary) -> void: news.append([what, about]))
	var scopes := _prop("YardScopes") as DinerYardScopes
	_stand(scopes, Vector3(0, 0, 0.75))
	await use(scopes.get_node(^"Scope2") as Interactable, "telescope B")
	check(watch.mark().is_empty(), "timed a satellite that isn't there")
	scopes.call_time()
	check(scopes._said.contains("It rises in about"), "no word on when it comes")
	for i: int in 3:
		watch.call_it()
		check(watch.is_up, "it does not rise")
		await wait_until(func() -> bool: return watch.clock >= watch.crossing - 0.1, 40.0, "the crossing")
		scopes.aim_at(watch.way())
		scopes.call_time()
		scopes.call_time()
		equal(watch.results.size(), i + 1, "marks in the log")
		await wait_until(func() -> bool: return not watch.is_up, 40.0, "it to set")
		await settle()
	equal(watch.count_good(), 3, "good marks")
	check(news.any(func(one: Array) -> bool: return one[0] == &"satellite" and one[1].up == true), "nobody was told")
	check(watch.may_come_out() and not watch.is_dark, "the stars come out at the telescope, or never")
	scopes.aim_at(DinerMoonwatch.middle_of(DinerMoonwatch.stars().constellations[0]))
	await wait_until(func() -> bool: return watch.constellations.size() == 1, 5.0, "a constellation")
	await _comes_back(watch, func() -> bool: return watch.count_good() == 3 and watch.constellations.size() == 1)
	await _leave()


func test_diner_yard_stars_come_out() -> void:
	await _enter()
	var watch := DinerMoonwatch.of(self)
	var world := get_tree().root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	var before := world.environment
	var swings := _prop("YardSwings") as DinerYardSwings
	_stand(swings, Vector3(-0.6, 0, -1.3))
	for one: Dictionary in DinerMoonwatch.SIGHTINGS:
		watch.sight(one.id)
	await use(swings.seats[0], "the swing")
	game.player.pitch = 0.9
	swings.seats[0]._turn(Vector2(0, 0.8))
	await wait_until(func() -> bool: return watch.is_dark, 12.0, "the signs to go dark")
	await wait_until(func() -> bool: return watch.starlight() > 6.0, 12.0, "the stars")
	check(world.environment != before, "the picture stays bright")
	await wait_until(func() -> bool: return not watch.is_dark, 80.0, "the signs to come back")
	await wait_until(func() -> bool: return world.environment == before, 8.0, "the light to come back")
	equal(watch.nights, 1, "nights")
	swings.seats[0].leave()


func test_diner_yard_radio() -> void:
	await _enter()
	var radio := _prop("YardRadio") as DinerYardRadio
	_stand(radio, Vector3(0, 0, 0.9))
	await use(radio.get_node(^"Station") as Interactable, "the radio")
	check(radio.is_on, "the radio is off")
	radio.tune_to(18.6)
	radio.write_down()
	equal(radio.logged.size(), 0, "stations written down between stations")
	radio.tune_to(15.0)
	radio.write_down()
	radio.tune_to(20.005)
	radio.write_down()
	equal(radio.logged, ["time_15"], "stations written down before the pass")
	var watch := DinerMoonwatch.of(self)
	watch.call_it()
	await wait_until(func() -> bool: return radio.strength("beep") > 0.5, 40.0, "the beep")
	radio.write_down()
	equal(radio.logged.size(), 2, "stations written down")
	await _leave()
	await _comes_back(radio, func() -> bool: return radio.logged.size() == 2 and radio.is_on)
	_stand(radio, Vector3(0.45, 0, 0.9))
	await use(radio.get_node(^"Card") as Interactable, "the log card")


func test_diner_yard_office() -> void:
	await _enter()
	var safe := _prop("YardSafe") as DinerYardSafe
	_stand(safe, Vector3(0, 0, 1.0))
	await use(safe._station, "the safe")
	for number: int in [1, 2, 3, 5, 17, 51]:
		safe.tick(number - safe.number)
		safe.choose()
	check(safe.is_unlocked and safe.is_open, "5-17-51 does not open the safe")
	await _comes_back(safe, func() -> bool: return safe.is_unlocked and safe.is_open)
	await settle()
	var desk := _prop("YardDesk")
	var drawer := desk.find_child("Drawer1", true, false) as Interactable
	_stand(desk, Vector3(desk.to_local(drawer.global_position).x, 0, 1.1))
	check(drawer != null, "no first drawer")
	await use(drawer, "a drawer")
	check(desk.call(&"capture") != null, "drawers are forgotten")
	var page := _prop("YardCalendar") as DinerYardCalendar
	page.turn(1)
	await _comes_back(page, func() -> bool: return page.month == 2)
	var puzzle := _prop("YardCrossword") as DinerYardCrossword
	_stand(puzzle, Vector3(0, 0, 0.75))
	await use(puzzle._station, "the crossword")
	for letter: String in "SPUTNIK":
		if puzzle.at <= 6 and "SPUTNIK"[puzzle.at] == letter:
			puzzle.write(letter)
	check(puzzle.is_solved, "SPUTNIK does not fit: %s" % str(puzzle.letters))
	await _leave()
	await _comes_back(puzzle, func() -> bool: return puzzle.is_solved)
	var model := _prop("YardModel") as DinerYardModel
	_stand(model, Vector3(0, 0, 1.0))
	await use(model._switch, "the model's switch")
	check(model.is_lit, "the model stays dark")


func test_diner_yard_store_room() -> void:
	await _enter()
	var watch := DinerMoonwatch.of(self)
	var fuses := _prop("YardFuses") as DinerYardFuses
	_stand(fuses, Vector3(0, 0, 0.85))
	await use(fuses.find_child("Switch1", true, false) as Interactable, "the stars' switch")
	check(not watch.stars_on, "the stars stay on")
	await wait_until(func() -> bool: return watch.starlight() < 0.01, 6.0, "the stars to fade")
	await _comes_back(watch, func() -> bool: return not watch.stars_on and watch.starlight() < 0.01)
	fuses.throw(0)
	await wait_until(func() -> bool: return watch.starlight() > 0.99, 6.0, "the stars to come back")
	fuses.throw(1)
	await _comes_back(fuses, func() -> bool: return fuses.on[0] and not fuses.on[1])
	for one: Array in [["YardShelfA", "Carton2", 1.0], ["YardPaints", "Can4", 0.95], ["YardLetters", "Letter3", 1.0]]:
		var there := _prop(one[0])
		_stand(there, Vector3(0, 0, one[2]))
		await use(there.find_child(one[1], true, false) as Interactable, one[1])
	var ladder := _prop("YardLadder")
	_stand(ladder, Vector3(0, 0, 1.1))
	await use(ladder.find_children("*", "PierSeat", true, false)[0] as Interactable, "the ladder")


func test_diner_yard_telephones() -> void:
	await _enter()
	var booth := _prop("YardBoothPhone") as DinerYardTelephone
	var wall := _prop("YardWallPhone") as DinerYardTelephone
	_stand(booth, Vector3(0, 0, 0.7))
	await use(booth.station_, "the booth's telephone")
	booth.dial(8)
	equal(booth.digits, "", "dialed without a dime")
	await press(&"fire")
	await _dial(booth, "8463")
	await wait_until(func() -> bool: return booth._voice.is_speaking(), 15.0, "the time")
	await _leave()
	await settle()
	await use(booth.station_, "the booth's telephone")
	await press(&"fire")
	await _dial(booth, "2663")
	await wait_until(func() -> bool: return wall.is_ringing, 10.0, "the diner's telephone to ring")
	await _leave()
	await settle()
	check(not wall.is_ringing, "it rings on after hanging up")
	booth.ring("back_1")
	_stand(booth, Vector3(0, 0, 0.7))
	await use(booth.station_, "the ringing telephone")
	check(not booth.is_ringing, "it rings on after answering")
	await _leave()
	_stand(wall, Vector3(0, 0, 0.8))
	await use(wall.station_, "the diner's telephone")
	await _dial(wall, "7464")
	await wait_until(func() -> bool: return wall._call_back, 5.0, "the tone")
	await _leave()
	await wait_until(func() -> bool: return wall.is_ringing, 8.0, "it to ring back")
	await _comes_back(wall, func() -> bool: return int(wall._calls["7464"]) == 1)


func test_diner_yard_blanket_and_night() -> void:
	await _enter()
	var blanket := _prop("YardBlanket") as DinerYardBlanket
	_stand(blanket, Vector3(1.05, 0, 0.7))
	await use(blanket.get_node(^"Notebook") as Interactable, "Ruthie's notebook")
	await _leave()
	var log_ := _prop("YardLog")
	_stand(log_, Vector3(0, 0, 1.1))
	await use(log_.find_children("*", "PropStation", true, false)[0] as Interactable, "the station log")


func _dial(phone: DinerYardTelephone, number: String) -> void:
	for digit: String in number:
		await wait_until(func() -> bool: return phone._turning == null or not phone._turning.is_running(), 6.0, "the dial")
		phone.dial(int(digit))
	equal(phone.digits, number, "the number dialed")


## What it remembers, as a save would hold it, brings back the same.
func _comes_back(prop: Node, is_right: Callable) -> void:
	var saved: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
	prop.call(&"restore", saved)
	await settle()
	check(is_right.call(), "%s comes back different from %s" % [prop.name, str(saved)])


func _leave() -> void:
	if game.player.station != null:
		await game.player.station.leave()
	await wait_until(func() -> bool: return game.player.station == null and not game.player.frozen, 5.0, "stepping away")
	await physics_frames(60) # The view glides back to the eyes.


func _hold(which: StringName) -> void:
	for action: StringName in [&"forward", &"back"]:
		if action == which:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _enter() -> void:
	await start_on(LEVEL)
	await settle()


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D


## Stands the player at a place seen from a prop's origin.
func _stand(prop: Node3D, at: Vector3) -> void:
	var there := prop.to_global(at)
	there.y = Building.elevation(LEVEL) + 0.02
	game.player.place(there)
