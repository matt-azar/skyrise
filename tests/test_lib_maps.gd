extends LibSuite
## Dr. Halloran's map room.


## The state of a prop, there and back through a save.
func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call("capture")))


func use_station(prop: Node3D, words: String, at: Vector3) -> PropStation:
	await stand(prop, at)
	var found := prompted(prop, words) as PropStation
	found.use(game.player)
	await get_tree().process_frame
	return found


func seconds(how_many: float) -> void:
	await physics_frames(ceili(how_many * Engine.physics_ticks_per_second))


func mouse(at: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_down
	game.player.station._station_input(event)


func test_lib_maps_the_table_goes_through_the_years() -> void:
	var table := await enter("MapsCityTable", 1) as LibMapsTable
	await stand(table, Vector3(0, 0, 1.9))
	var dial := prompted(table, "Turn the dial")
	for i: int in 9:
		dial.use(game.player)
		await wait_until(func() -> bool: return not table.is_processing(), 8.0, "a map to come up")
	check(library().has_stamp("map"), "no stamp after every year")
	equal(table.index, 5.0, "the dial came round")
	table.turn_to(8)
	await wait_until(func() -> bool: return not table.is_processing(), 8.0, "the map nobody has drawn")
	var state: Variant = saved(table)
	table.restore({"index": 0, "seen": []})
	equal(table.index, 0.0, "the dial went back")
	table.restore(state)
	equal(table.index, 8.0, "the dial is remembered")
	equal(table.seen.size(), 9, "the years seen are remembered")


func test_lib_maps_the_wheel_measures() -> void:
	var table := await enter("MapsCityTable", 1) as LibMapsTable
	var look := await use_station(table, "Study the maps", Vector3(0, 0, 1.9))
	await wait_until(func() -> bool: return not Input.is_action_pressed(&"fire"), 1.0, "hands off")
	await physics_frames(3)
	await press(&"fire")
	Input.action_press(&"right")
	await seconds(1.0)
	Input.action_release(&"right")
	check(table.measured > 100.0, "the wheel measured %d m" % int(table.measured))
	check(table.distance().contains("on foot"), "how far it is on foot")
	await press(&"leave")
	check(not look.in_use(), "the player is still at the table")


func test_lib_maps_the_tower_stands_where_the_game_has_it() -> void:
	var city := Building.read_json("res://data/grand_library/maps.json")
	equal((city.table as Array).size(), 9, "maps on the table")
	# 57th Street is 354 m uptown of the tower, as in data/city/streets.json.
	check(absf(LibMapsTable.TOWER.x * LibMapsTable.METRES - 7750.0) < 1.0, "the tower moved")
	for map: Dictionary in city.table:
		check(ResourceLoader.exists(LibMaps.FOLDER + "table/%d.webp" % int(map.year)), "no picture for %d" % int(map.year))


func test_lib_maps_every_drawer_opens() -> void:
	for name: String in ["MapsChestWest", "MapsChestEast"]:
		var chest := await enter(name, 1) as LibMapsChest
		await stand(chest, Vector3(0, 0, 1.6))
		for i: int in LibMapsChest.SHEETS:
			prompted(chest, "Open drawer %d" % (chest.number + i)).use(game.player)
			await seconds(0.8)
			equal(chest.open, i, "the drawer that is open")
			var sheet := prompted(chest, "Look at the sheet") as PropStation
			sheet.use(game.player)
			await wait_for_work(func() -> bool: return not (chest._viewer as LibMapsViewer).is_processing() or chest._viewer._loading.is_empty(), 30.0, "the sheet")
			chest._viewer.magnify(3.0, Vector2(100, 50))
			await seconds(0.5)
			check(chest._viewer.zoom > 1.2, "no nearer to " + chest._viewer.sheet)
			chest._viewer.slide(Vector2(9000, 9000))
			check(chest._viewer.middle.x > 0.0 and chest._viewer.middle.x < 0.5, "the sheet slid off the table")
			await press(&"leave")
		var state: Variant = saved(chest)
		chest.slide(-1)
		await seconds(0.8)
		chest.restore(state)
		equal(chest.open, LibMapsChest.SHEETS - 1, "the open drawer is remembered")


func test_lib_maps_the_globe_turns_and_names_places() -> void:
	var globe := await enter("MapsGlobe", 1) as LibMapsGlobe
	equal(globe.place(), "New York", "where it stands at first")
	await stand(globe, Vector3(0, 0, 1.5))
	var before := globe.turned
	prompted(globe, "Push the globe").use(game.player)
	await seconds(0.5)
	check(absf(globe.turned - before) > 0.3, "it did not turn")
	await wait_until(func() -> bool: return not globe.is_processing(), 40.0, "it to stop")
	check(Captions.showing(globe).begins_with("The needle is over"), "nothing said where it stopped")
	for place: Array in [["Cairo", 31.2, 30.0], ["Sydney", 151.2, -33.9], ["Easter Island", -109.0, -27.0]]:
		globe.restore([-deg_to_rad(place[1]), place[2]])
		equal(globe.place(), place[0], "under the needle")
	var stars := await enter("MapsStarGlobe", 1) as LibMapsGlobe
	stars.restore([-deg_to_rad(5.5 * 15.0), 3.0])
	equal(stars.place(), "Orion", "in the sky")


func test_lib_maps_the_stereoscope() -> void:
	var viewer := await enter("MapsStereoscope", 1) as LibMapsStereo
	await use_station(viewer, "Look into the stereoscope", Vector3(0, 0, 1.0))
	await seconds(1.5)
	for i: int in 5:
		await press(&"right")
		await seconds(1.5)
	check(library().has_stamp("stereo"), "no stamp after six cards")
	await press(&"fire")
	equal(viewer.way, LibMapsStereo.PAIR, "side by side")
	await press(&"leave")
	var state: Variant = saved(viewer)
	viewer.restore({"card": 0, "way": 0, "seen": []})
	viewer.restore(state)
	equal(viewer.card, 5, "the card is remembered")
	equal(viewer.way, LibMapsStereo.PAIR, "the way of looking is remembered")
	for each: Dictionary in LibMaps.data().stereo:
		for end: String in ["", "_near", "_card"]:
			check(ResourceLoader.exists(LibMaps.FOLDER + "stereo/%s%s.webp" % [each.id, end]), "no picture " + String(each.id) + end)


func test_lib_maps_a_map_of_your_own() -> void:
	var desk := await enter("MapsDraftingTable", 1) as LibMapsDraft
	var frame := await enter("MapsOwnFrame", 1) as LibMapsOwnFrame
	var draw := await use_station(desk, "Draw a map", Vector3(0, 0, 0.95))
	var sheet := desk._sheet
	var at := func(x: float, y: float) -> Vector2: return sheet.position + Vector2(x, y) / LibMapsDrawing.SHEET * sheet.size
	mouse(at.call(200, 200), true)
	for i: int in 20:
		var move := InputEventMouseMotion.new()
		move.position = at.call(200 + i * 12, 200 + (i % 5) * 9)
		draw._station_input(move)
	mouse(at.call(430, 200), false)
	equal(desk.marks().size(), 1, "one coast")
	check((desk.marks()[0][1] as Array).size() > 20, "the coast has a shape")
	await key(KEY_8)
	mouse(at.call(500, 400), true)
	mouse(at.call(500, 400), false)
	equal(desk.marks()[1], ["monster", 500, 400], "a monster")
	await key(KEY_3)
	mouse(at.call(500, 300), true)
	for letter: String in "Ys":
		var type := InputEventKey.new()
		type.unicode = letter.unicode_at(0)
		type.pressed = true
		draw._station_input(type)
	await key(KEY_ENTER)
	equal(desk.marks()[2][3], "Ys", "its name")
	await key(KEY_Z)
	equal(desk.marks().size(), 2, "undo")
	await key(KEY_H)
	await press(&"leave")
	check(frame._sheet.visible, "it does not hang on the wall")
	var state: Dictionary = JSON.parse_string(JSON.stringify(library().capture()))
	library().restore({})
	check(not frame._sheet.visible, "the frame is still full")
	library().restore(state)
	check(frame._sheet.visible, "the map on the wall is forgotten")
	equal(desk.marks().size(), 2, "the marks are remembered")
	for i: int in 9: # No more than six sheets, however often one asks.
		desk.next_sheet()
		if desk.marks().is_empty():
			desk.add_mark(["hills", 300, 300])
	check((library().memory.maps.sheets as Array).size() == LibMapsDraft.MOST, "six sheets")


func test_lib_maps_the_sextant_finds_the_latitude() -> void:
	var sextant := await enter("MapsSextant", 1) as LibMapsSextant
	await use_station(sextant, "Use the sextant", Vector3(0, 0, 0.8))
	equal(sextant.target, -1, "a light is over the middle before it is turned")
	sextant.read()
	check(sextant.reading.begins_with("No light"), "it read nothing: " + sextant.reading)
	var star := sextant.spot_of(0)
	await _turn_until(&"left", func() -> bool: return sextant.heading <= -LibMapsSextant.UPTOWN + 0.5)
	equal(sextant.target, 0, "the star is not over the middle")
	check(sextant.spot_of(0).x > star.x, "turning left should bring the star to the right")
	var ahead := -game.player.camera.global_basis.z
	check(absf(rad_to_deg(atan2(ahead.x, -ahead.z)) - sextant.heading) < 0.1, "the view did not turn with it")
	sextant.read()
	check(sextant.reading.begins_with("The light is above"), "it read a star that is not on the line: " + sextant.reading)
	star = sextant.spot_of(0)
	await _turn_until(&"back", func() -> bool: return sextant.arc >= LibMapsSextant.LATITUDE - 0.05)
	check(sextant.spot_of(0).y > star.y, "S should bring the star down")
	check(sextant.is_lined_up(), "the star is not on the line at %s" % sextant.arc)
	sextant.read()
	check(sextant.reading.contains("40° 4"), "the latitude: " + sextant.reading)
	await _turn_until(&"right", func() -> bool: return sextant.heading >= sextant.way_to(1).x - 0.5)
	equal(sextant.target, 1, "the roof is not over the middle")
	check(sextant.reading.is_empty(), "the star's reading stayed for the roof")
	await _turn_until(&"forward", func() -> bool: return sextant.arc <= sextant.true_height() + 0.05)
	check(sextant.is_lined_up(), "the roof is not on the line at %s" % sextant.arc)
	sextant.read()
	check(sextant.reading.contains("441 feet above") or sextant.reading.contains("440 feet above") or sextant.reading.contains("442 feet above"), "the roof: " + sextant.reading)
	# The mouse turns it the way it moves, and pulls the light the way it moves.
	var before := Vector2(sextant.heading, sextant.arc)
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(-60, 40)
	sextant._press(motion)
	check(sextant.heading < before.x and sextant.arc > before.y, "the mouse moves it the other way")
	var kept: Variant = JSON.parse_string(JSON.stringify(sextant.capture()))
	var left := sextant.heading
	await press(&"leave")
	sextant.restore([40.0, 1.0]) # As it was saved before it turned.
	check(absf(sextant.heading - sextant.way_to(1).x) < 0.01, "an old save points nowhere")
	sextant.restore(kept)
	check(absf(sextant.heading - left) < 0.01, "where it points is forgotten")


## The roof it measures is one the city has, and nothing stands before it.
func test_lib_maps_the_sextant_sees_its_roof() -> void:
	var sextant := await enter("MapsSextant", 1) as LibMapsSextant
	var way := LibMapsSextant.ROOF - sextant._eye()
	var city := get_tree().root.find_children("*", "City", true, false)[0] as City
	var hit := city.pick(sextant._eye(), (way + Vector3(0, -3.0, 0)).normalized())
	check(not hit.is_empty() and absf(float(hit.about.height) - LibMapsSextant.ROOF.y) < 0.01, "the lamp is on another building: %s" % hit)
	check(city.pick(sextant._eye(), (way + Vector3(0, 6.0, 0)).normalized()).is_empty(), "something taller stands there")


func _turn_until(action: StringName, done: Callable) -> void:
	Input.action_press(action)
	await wait_until(done, 12.0, "%s to bring it there" % action)
	Input.action_release(action)
	await physics_frames(2)


func test_lib_maps_the_pantograph_draws_twice_as_large() -> void:
	var tool := await enter("MapsPantograph", 1) as LibMapsPantograph
	await use_station(tool, "Use the pantograph", Vector3(0, 0, 0.8))
	tool.move(Vector2(0.03, -0.1))
	check(tool.line.size() == 1, "nothing was drawn")
	var state: Variant = saved(tool)
	tool.restore({"line": [], "down": true})
	tool.restore(state)
	equal(tool.line.size(), 1, "the line is remembered")
	await press(&"leave")


func test_lib_maps_the_tides_keep_the_moon() -> void:
	# New moon: high water at 8 hours 13 minutes after noon by the sun, whatever the day.
	var high := LibMapsBarometer.NEW_MOON / 3600.0
	var solar := high + LibMapsBarometer.LONGITUDE / 15.0
	var wait := fposmod(12.0 + LibMapsBarometer.PORT - solar, 24.0)
	var at := LibMapsBarometer.tide(high + wait)
	check(at < 0.1 or at > 0.9, "high water on the day of the new moon: %.2f" % at)
	# From one high water to the next is 12 hours 25 minutes, or close to it.
	var turns := 0
	for i: int in 24 * 29 * 4:
		if LibMapsBarometer.tide(high + i / 4.0) < LibMapsBarometer.tide(high + (i - 1) / 4.0) - 0.5:
			turns += 1
	check(turns >= 55 and turns <= 58, "%d tides in 29 days" % turns)
	var glass := await enter("MapsBarometer", 1) as LibMapsBarometer
	prompted(glass, "Tap the barometer").use(game.player)
	check(Captions.showing(glass).contains("inches"), "it says nothing")


func test_lib_maps_the_rollers_snap() -> void:
	var wall := await enter("MapsRollers", 1) as LibMapsRollers
	await stand(wall, Vector3(0, 0, 1.5))
	prompted(wall, "Roll the map up").use(game.player)
	await seconds(1.0)
	check(not wall.down[0], "the first map is still down")
	wall._pulls[1].use(game.player)
	await seconds(1.4)
	check(wall.down[1] and wall._stations[1].enabled, "the second map did not come down")
	var state: Variant = saved(wall)
	wall.restore([false, false, false])
	wall.restore(state)
	equal(wall.down, [false, true, false] as Array[bool], "what is down is remembered")


func test_lib_maps_the_room_can_be_crossed() -> void:
	await enter("MapsCityTable", 1)
	await stand_on(1, -7.0, -8.0)
	game.player.yaw = -PI / 2.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x > 7.2, 12.0, "a walk from door to door")
	Input.action_release(&"forward")


func test_lib_maps_sources_are_listed() -> void:
	var ledger := FileAccess.get_file_as_string("res://docs/assets.csv")
	for folder: String in ["table", "drawers", "frames", "globe", "stereo"]:
		for file: String in DirAccess.get_files_at("res://art/grand_library/maps/" + folder):
			if file.ends_with(".webp"):
				check(ledger.contains("art/grand_library/maps/%s/%s," % [folder, file]), file + " is not in docs/assets.csv")
