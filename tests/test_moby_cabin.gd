extends MobySuite
## Ahab's cabin, the mess and the mates' rooms, used the way a player would.


func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.prompt.begins_with(words) and thing.enabled:
			return thing
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _station(prop: Node) -> PropStation:
	return prop.find_children("*", "PropStation", true, false)[0] as PropStation


func test_moby_cabin_chart() -> void:
	var chart := await enter("CabinChartTable", 1) as MobyCabinChart
	await stand(chart, Vector3(0, 0, 0.95))
	await use(_station(chart), "the chart")
	check(_station(chart).in_use(), "the chart should be in use")
	chart.point_at(MobyCabinChartSheet.at(100, 60))
	await press(&"fire")
	equal(chart.sheet.pricked, 0, "pricks after a wrong place")
	check(Captions.showing(chart).contains("Not there"), "a wrong place should be answered")
	for i: int in chart.sheet.sightings.size():
		chart.point_at(chart.sheet.pin(i))
		await press(&"fire")
	equal(chart.stage, MobyCabinChart.MONTHS, "stage after the pricks")
	await press(&"fire")
	equal(chart.stage, MobyCabinChart.MONTHS, "stage after keeping June")
	for i: int in 12:
		if chart.sheet.month == 1:
			break
		await press(&"right")
	await press(&"fire")
	equal(chart.stage, MobyCabinChart.RULE, "stage after January")
	chart.point_at(MobyCabinChartSheet.at(-170, 40), 0.0)
	await press(&"fire")
	equal(chart.sheet.lines.size(), 0, "lines after a wrong one")
	chart.point_at(MobyCabinChartSheet.at(-170, 0), 0.0)
	await press(&"fire")
	var from := MobyCabinChartSheet.at(146, 39)
	var way := MobyCabinChart.crossing() - from
	chart.point_at((from + MobyCabinChart.crossing()) / 2.0, way.angle())
	await press(&"fire")
	equal(chart.stage, MobyCabinChart.CROSS, "stage after two lines")
	check(not ship().has_logged("chart"), "logged too early")
	chart.point_at(MobyCabinChart.crossing())
	await press(&"fire")
	await wait_until(func() -> bool: return chart.stage == MobyCabinChart.DONE, 14.0, "the dividers to walk")
	check(ship().has_logged("chart"), "the chart is not in the log")
	await press(&"leave")
	var kept: Dictionary = chart.capture()
	chart.restore({})
	equal(chart.stage, MobyCabinChart.PRICK, "stage of a new chart")
	chart.restore(kept)
	equal(chart.stage, MobyCabinChart.DONE, "stage of a remembered chart")
	equal(chart.sheet.lines.size(), 2, "remembered lines")


## Every month but the winter's shows fewer pricks on the Line.
func test_moby_cabin_chart_can_be_left() -> void:
	var chart := await enter("CabinChartTable", 1) as MobyCabinChart
	await stand(chart, Vector3(0, 0, 0.95))
	await use(_station(chart), "the chart")
	chart.point_at(chart.sheet.pin(0))
	await press(&"fire")
	await press(&"leave")
	check(not _station(chart).in_use(), "the chart should let go")
	equal(chart.sheet.pricked, 1, "pricks after leaving")


func test_moby_cabin_log() -> void:
	var book := await enter("CabinLog", 1) as MobyCabinLog
	equal(book.page.entries, [], "entries of a new log")
	check(book.page.last_words().contains("Twenty-one"), "blank leaves: " + book.page.last_words())
	await stand(book, Vector3(0, 0, 0.8))
	for id: String in ["chowder", "sermon", "gam", "helm", "capstan", "leak", Pequod.WHALE]:
		Pequod.enter(book, id)
	equal(book.page.entries.size(), 7, "entries, live")
	equal(book.page.spread, 1, "open at the last leaf")
	check(book.page.last_words().begins_with("Fourteen"), "blank leaves: " + book.page.last_words())
	await use(_station(book), "the log")
	await press(&"left")
	equal(book.page.spread, 0, "after turning back")
	await press(&"leave")
	for id: String in Pequod.LOG:
		check(MobyCabinLogPage.STAMPS.has(id), "no stamp for " + id)
		Pequod.enter(book, id)
	check(book.page.last_words().begins_with("The log is full"), "last words: " + book.page.last_words())


func test_moby_cabin_quadrant() -> void:
	var quadrant := await enter("CabinQuadrant", 1) as MobyCabinQuadrant
	await stand(quadrant, Vector3(0, 0, 0.75))
	await use(_station(quadrant), "the quadrant")
	quadrant.arm = 12.0
	await press(&"fire")
	check(Captions.showing(quadrant).begins_with("The sun is over"), "too low: " + Captions.showing(quadrant))
	quadrant.arm = MobyCabinQuadrant.ALTITUDE
	await press(&"fire")
	check(Captions.showing(quadrant).contains("40°"), "the sun: " + Captions.showing(quadrant))
	await press(&"leave")
	quadrant._since = MobyCabinQuadrant.WAIT
	quadrant._turn_about()
	check(not quadrant.trampled, "it should wait until nobody looks")
	await stand_on(1, -9.0, 13.0)
	quadrant._turn_about()
	check(quadrant.trampled, "it should be trampled")
	await stand(quadrant, Vector3(0.6, 0, 1.5))
	await use(_handle(quadrant, "Look at what"), "the pieces")
	await stand_on(1, -9.0, 13.0)
	quadrant._since = MobyCabinQuadrant.WAIT
	quadrant._turn_about()
	check(not quadrant.trampled, "it should be whole again")


func test_moby_cabin_things_to_carry() -> void:
	for each: Array in [["CabinMuskets", "Take down", "moby_musket", "Put it back", 0.9], ["CabinTrumpet", "Take the", "moby_trumpet", "Hang up", 0.9],
			["CabinLegs", "Take a spare", "moby_leg", "Put the leg", 0.9], ["CabinBucket", "Fish out", "moby_ahab_pipe", "Throw it", 0.8]]:
		var prop := await enter(each[0], 1)
		await stand(prop, Vector3(0, 0, each[4]))
		await use(_handle(prop, each[1]), each[0])
		check(Hands.has(prop, each[2]), "%s: not in hand" % each[0])
		await press(&"use_held")
		print("DBG ", game.player.global_position, " ", _handle(prop, each[3]).global_position, " ", game.player.target)
		await use(_handle(prop, each[3]), each[0] + " to put back")
		print("DBG ", game.player.pitch, " ", game.player.yaw, " ", game.player.global_position)
		check(Hands.of(game.player).item == null, "%s: still in hand" % each[0])
		# Put down elsewhere, it comes home, and there is still only one.
		_handle(prop, each[1]).use(game.player)
		await stand_on(1, -9.0, 13.0)
		Hands.of(game.player).put_down()
		await _away_and_back(prop)
		await physics_frames(3)
		_handle(prop, each[1])
		equal(game.floors.floor_root.find_children("Dropped*", "RigidBody3D", true, false).size(), 0, each[0] + " left lying")


func _away_and_back(prop: Node3D) -> void:
	await stand_on(1, -10.2, 3.4)
	(prop.find_children("BehindBack", "Timer", true, false)[0] as Timer).timeout.emit()


func test_moby_cabin_window_and_white() -> void:
	var window := await enter("CabinWindow3", 1) as MobyCabinWindow
	await stand(window, Vector3(0, 0, 1.2))
	await use(_handle(window, "Open"), "the window")
	check(window.is_open, "the window should be open")
	await wait_until(func() -> bool: return window._sash.position.y > 1.3, 3.0, "the sash")
	await use(_handle(window, "Close"), "the open sash")
	check(not window.is_open, "the window should be shut")
	var white := await enter("CabinWhite") as MobyCabinWhite
	white.waited = 1000.0
	await look_at_point(window.global_position + Vector3(-9, 1.4, 0))
	check(white.is_watched(), "looking out")
	await look_at_point(window.global_position + Vector3(9, 1.4, 0))
	check(not white.is_watched(), "looking in")
	white.appear()
	check(white.showing, "nothing white")
	white._along = 0.6
	await wait_until(func() -> bool: return not white.showing, 2.0, "it to be gone")


func test_moby_cabin_mess() -> void:
	var table := await enter("CabinMessTable", 1) as MobyCabinTable
	equal(table._seats.size(), 7, "seats")
	for i: int in table._seats.size():
		var seat := table._seats[i]
		seat.use(game.player)
		await wait_until(func() -> bool: return table._voice.is_speaking(), 3.0, "whose seat %d is" % i)
		check(table.seated() == i, "seat %d" % i)
		if i == MobyCabinTable.FLASK:
			for turn: int in 9:
				table.spin()
				check(posmod(table._turned, MobyCabinTable.SUSAN_STOPS) != 0, "the butter stopped at Flask")
			for bite: int in 5:
				_eat(table, i)
			equal(table.eaten[i], 3, "Flask's mouthfuls")
		game.player.stand()
		table._voice.quiet()
		await physics_frames(50)
	var bell := await enter("CabinBell")
	await stand(bell, Vector3(0.3, 0, 1.0))
	print("DBG ", game.player.global_position, " ", _handle(bell, "Ring").global_position, " ", game.player.seat)
	await use(_handle(bell, "Ring"), "the bell")
	equal(table.sitting, MobyCabinTable.OFFICERS, "nobody lays a table while watched")
	await _away_and_back(table)
	equal(table.sitting, MobyCabinTable.HARPOONEERS, "the second sitting")


func _eat(table: MobyCabinTable, place: int) -> void:
	if table._bites[place].enabled:
		table._bites[place].use(game.player)


func test_moby_cabin_bunks_and_dream() -> void:
	for id: String in ["CabinStubbBunk", "CabinStarbuckBunk", "CabinFlaskBunk", "CabinCot"]:
		var bunk := await enter(id, 1) as MobyCabinBunk
		await stand(bunk, Vector3(0.1, 0, 0.85))
		await use(_station(bunk), id)
		check(_station(bunk).in_use(), id + " should be lain in")
		await press(&"fire")
		check(bunk.asleep, id + ": eyes closed")
		if bunk.pyramid:
			await wait_until(func() -> bool: return bunk._dream != null, 5.0, "the pyramid")
		await press(&"leave")
		check(not bunk.asleep and not _station(bunk).in_use(), id + ": should be up again")


func test_moby_cabin_pipes_and_medicine() -> void:
	var rack := await enter("CabinStubbRack", 1) as MobyCabinPipes
	for i: int in MobyCabinPipes.COUNT + 1:
		rack.light_next()
	equal(rack.lit, MobyCabinPipes.COUNT, "pipes smoked")
	rack.restore(3)
	equal(rack.capture(), 3, "the pipe alight, remembered")
	var chest := await enter("CabinMedicine") as MobyCabinMedicine
	await stand(chest, Vector3(0, 0, 0.85))
	await use(_station(chest), "the medicine chest")
	for number: int in [1, 6]:
		chest.chosen = number
		await press(&"fire")
	equal(chest.case, 1, "one ailment cured")
	chest.case = 3
	for number: int in [4, 7]:
		chest.chosen = number
		await press(&"fire")
	equal(chest.case, 4, "eleven, out of four and seven")
	await press(&"leave")


func test_moby_cabin_small_things() -> void:
	for each: Array in [["CabinBarometer", "Tap", 0.8], ["CabinOldLogs", "Take down an old", 1.2], ["CabinChest", "Open", 1.1], ["CabinTransomLocker", "Open", 1.2], ["CabinWashstand", "Look", 0.9],
			["CabinSideboard", "Straighten", 1.1], ["CabinBeef", "Stir", 1.0], ["CabinSink", "", 0.8], ["CabinCrockery", "Touch", 1.2], ["CabinCounter", "Take", 0.9], ["CabinNightcap", "Look", 0.7],
			["CabinFlaskDrawer", "Open", 1.0], ["CabinStubbLockerDoor", "Open", 1.1], ["CabinStarbuckDesk", "Look along", 1.0], ["CabinStarbuckChest", "Open", 0.9], ["CabinOilskins", "Go through", 0.9], ["CabinDrawing", "Look", 0.8]]:
		var prop := await enter(each[0], 1)
		await stand(prop, Vector3(0, 0, each[2]))
		await use(_handle(prop, each[1]), each[0])
		await physics_frames(2)
	var chair := await enter("CabinChair") as MobyCabinChair
	chair.walk()
	check(chair.walking, "the leg overhead")
	for id: String in ["CabinStateDoor", "CabinStarbuckDoor", "CabinStubbDoor", "CabinPantryDoor"]:
		var hung := await enter(id)
		var door := hung.get_node("Door") as Door
		check(door in game.floors.floor_root.find_children("*", "Door", true, false), id + " is not found as a door")
		await stand(hung, Vector3(0, 0, 0.75))
		await use(_handle(hung, ""), id)
		check(door.is_open, id + " should be open")
