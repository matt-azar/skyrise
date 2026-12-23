extends TestSuite
## Magazines can be read, remember their page, and every page fits.


func test_every_page_is_valid_and_fits() -> void:
	var schema := Building.read_json("res://data/schema/magazine.schema.json")
	for file: String in DirAccess.get_files_at("res://data/magazines/"):
		var data := Building.read_json("res://data/magazines/" + file)
		var problems := SchemaCheck.check(data, schema)
		check(problems.is_empty(), "%s: %s" % [file, "\n".join(problems)])
		equal(data.id, file.get_basename(), "id in " + file)
		equal((data.pages as Array).size() % 2, 0, file + ": pages without a partner")
		for number: int in (data.pages as Array).size():
			var page := MagazinePage.new(data, number)
			add_child(page)
			await get_tree().process_frame
			await get_tree().process_frame
			var tall := page.column.get_combined_minimum_size().y
			check(tall <= MagazinePage.room(), "%s page %d is %d pixels too tall" % [
					file, number + 1, tall - MagazinePage.room()])
			page.queue_free()


func test_reading_turns_pages_and_remembers() -> void:
	await start_game()
	var magazine := game.floors.floor_root.get_node(^"Generated/Props/MagazineVantage") as Magazine
	game.player.place(Vector3(-14, 0.02, 1.0), 0.0, 0.0)
	await physics_frames(3)
	await use(magazine, "the magazine")
	equal(game.player.station, magazine, "station in use")
	await _until_still(magazine)
	check(not magazine.turn(-1), "turned back past the first page")
	for page: int in magazine.spreads() - 1:
		await press(&"right")
		await _until_still(magazine)
	equal(magazine.spread, magazine.spreads() - 1, "last pages")
	check(not magazine.turn(1), "turned past the last page")
	await press(&"left")
	await _until_still(magazine)
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	await _until_still(magazine)
	check(magazine.enabled, "cannot be picked up again")
	check(Facts.has("item_read:" + magazine.station_key()), "reading was not announced")
	game.store()
	await start_game(false)
	magazine = game.floors.floor_root.get_node(^"Generated/Props/MagazineVantage") as Magazine
	equal(magazine.spread, magazine.spreads() - 2, "remembered pages")


func _until_still(magazine: Magazine) -> void:
	await get_tree().process_frame
	await wait_until(func() -> bool: return not magazine._is_moving(), 3.0, "the page")
	await get_tree().process_frame
