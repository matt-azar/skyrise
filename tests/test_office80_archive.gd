extends TestSuite
## The archive of the 1986 office: its files, cards, lights and moving shelves.

const PROPS := "res://game/props/generated/office80_%s.tscn"


func test_cards_lead_to_real_boxes() -> void:
	var data := Office80Records.data()
	var code := RegEx.create_from_string("\\b\\d-[A-X]-\\d+\\b")
	for card: Dictionary in data.cards:
		if card.has("file"):
			check(data.boxes.has(card.file), "%s: no box %s" % [card.name, card.file])
		if card.has("see"):
			check(Office80Records.find_exactly(card.see).x >= 0, "%s: no card for %s" % [card.name, card.see])
		check(card.has("file") or card.has("see") or card.has("kind"), "%s says nothing" % card.name)
	for box: String in data.boxes:
		var place := Office80Records.parse(box)
		check(place.x in range(1, 10) and place.y in range(12) and place.z in range(1, 16), "%s is not on any shelf" % box)
		for folder: Dictionary in data.boxes[box].folders:
			check(not Document.find(Office80Records.DOCUMENTS + String(folder.doc)).is_empty(), "%s: no document %s" % [box, folder.doc])
	var documents := Building.read_json(Document.FOLDER + "office80_archive.json")
	check(documents.size() >= 20, "too few files")
	for id: String in documents:
		for found: RegExMatch in code.search_all(JSON.stringify(documents[id])):
			check(data.boxes.has(found.get_string()), "%s names box %s, which holds nothing" % [id, found.get_string()])


func test_made_up_cards_hold_together() -> void:
	var cards := Office80Records.cards()
	equal(cards.size(), (Office80Records.DRAWERS - 1) * Office80Records.PER_DRAWER, "cards in the cabinet")
	equal(Office80Records.drawer(Office80Records.DRAWERS - 1).size(), 14, "cards in the last drawer")
	for card: Dictionary in cards.slice(0, 80):
		if not card.has("born") or not card.has("file"):
			continue
		var place := Office80Records.parse(card.file)
		var first := place.y / 6 * 6
		var written: bool = Office80Records.data().boxes.has(card.file)
		check(written or Office80Goods.kind_at(Office80Goods.variant_at(place.x, first), place.y - first, place.z) == Office80Goods.Kind.BOX,
				card.file + " is not a box")
		check(written or Office80Records.folders(card.file).any(func(folder: Dictionary) -> bool: return folder.tab == card.name),
				"%s has no folder in %s" % [card.name, card.file])
	var found := Office80Records.find("RENF")
	equal(Office80Records.drawer(found.x)[found.y].name, "Renfrew, Otis", "typing RENF")


func test_cards_and_sheets_fit() -> void:
	for card: Dictionary in Office80Records.data().cards + Office80Records.data().later:
		var face := Office80Card.new(card)
		for label: Node in face.get_children():
			var words := label as Label
			if words.autowrap_mode == TextServer.AUTOWRAP_OFF:
				check(words.position.x + words.get_minimum_size().x < Office80Card.SIZE.x + 4, "%s: '%s' is too wide" % [card.name, words.text])
		face.free()
		var slip := DocumentPage.new(Office80Records.call_slip(card), 0)
		check(slip.column.get_combined_minimum_size().x <= DocumentPage.WIDTH - DocumentPage.MARGIN, "the slip for %s is too wide" % card.name)
		slip.free()
	for code: String in ["1-A-1", "2-B-5", "5-H-9"]:
		var sheets: Array[Dictionary] = [Office80Records.ledger_sheet(code), Office80Records.out_slip("Schuyler, Constance W.", code)]
		for folder: Dictionary in Office80Records.folders(code):
			sheets.append(folder.sheet)
		for sheet: Dictionary in sheets:
			var page := DocumentPage.new(sheet, 0)
			add_child(page)
			await get_tree().process_frame
			await get_tree().process_frame
			var used := page.column.get_combined_minimum_size()
			check(used.x <= DocumentPage.WIDTH - DocumentPage.MARGIN and used.y <= page.size.y - DocumentPage.MARGIN,
					"%s in %s needs %s" % [sheet.name, code, used])
			page.free()


func test_boxes_come_out_and_papers_go_back() -> void:
	var player := _player(Vector3(0, 0, 1.0))
	var stack := _prop("stack")
	stack.set(&"aisle", 4)
	add_child(stack)
	equal(Office80Goods.slot_near(Office80Goods.slot_place(2, 12).origin + Vector3(0, 0.1, 0)), Vector2i(2, 12), "slot at 4-C-12")
	equal(Office80Goods.slot_near(Office80Goods.slot_place(4, 3).origin + Vector3(0, 0.1, 0)), Vector2i(4, 3), "slot on the back")
	await physics_frames(2) # Look at 4-C-12 the way a person would.
	player.global_position = Vector3(1.0, 0, 1.3)
	var way := (Office80Goods.slot_place(2, 12).origin + Vector3(0, 0.12, 0) - Vector3(1.0, 1.67, 1.3)).normalized()
	player.place(player.global_position, atan2(-way.x, -way.z), asin(way.y))
	player.target = player._find_target()
	check(player.target != null, "nothing to use on the shelf")
	stack._process(0.0)
	equal(player.target.prompt, "Pull out 4-C-12", "prompt at the box")
	player.target.use(player)
	var box := stack.find_children("*", "Office80FileBox", true, false)[0] as Office80FileBox
	equal(box.code, "4-C-12", "box pulled out")
	check(player.station != null, "the box did not open")
	await _press(player, &"interact")
	check(box.reading, "the folder was not read")
	await _press(player, &"right")
	await _press(player, &"extra")
	equal(player.station, null, "station after taking the file")
	var held := Hands.of(player).item
	equal(String(OfficePaper.sheet_of(held).name), "life claim, paid", "file in hand")
	await get_tree().process_frame
	stack.call(&"pull", Vector2i(2, 12), player)
	equal(Hands.of(player).item, null, "in hand after filing")
	player.station.leave()
	stack.free()
	player.free()


func test_catalog_finds_and_follows() -> void:
	var player := _player(Vector3(0, 0, 1.0))
	var catalog := _prop("card_catalog")
	add_child(catalog)
	var drawers := catalog.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return not node is ActivityStation)
	equal(drawers.size(), Office80Records.DRAWERS, "drawers")
	(drawers[3] as Interactable).use(player)
	equal(catalog.get(&"drawer"), 3, "open drawer")
	await _press(player, &"right")
	equal(catalog.get(&"card"), 1, "card after flipping")
	for letter: String in "UMBR": # The first letter starts the search.
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = letter.unicode_at(0)
		player.station._station_input(key)
	equal((catalog.call(&"card_now") as Dictionary).name, "Umbrella, green", "card found by typing")
	await _press(player, &"interact")
	equal((catalog.call(&"card_now") as Dictionary).name, "Finch, Leopold", "card after the reference")
	await _press(player, &"extra")
	check("1-D-9" in JSON.stringify(OfficePaper.sheet_of(Hands.of(player).item)), "the slip has no code")
	catalog.free()
	player.free()


func test_aisle_lights_follow_and_keep_away() -> void:
	var watch := Office80AisleWatch.new()
	for row: int in 6:
		for i: int in 5:
			var fixture := Office80AisleWatch.Fixture.new()
			fixture.place = Vector3(i * 3.0, 3.0, row * 2.1)
			watch.fixtures.append(fixture)
	watch.quiet = 1e6
	var here := Vector3(3.0, 0, 0)
	watch.watch(0.1, here)
	var lit := watch.fixtures.filter(func(fixture: Office80AisleWatch.Fixture) -> bool: return fixture.on)
	check(not lit.is_empty() and lit.size() <= 3, "%d fixtures lit at once" % lit.size())
	check(lit.all(func(fixture: Office80AisleWatch.Fixture) -> bool: return fixture.place.z == 0.0), "the next aisle lit too")
	for i: int in 40: # Walk along every aisle quickly.
		watch.watch(0.1, Vector3(fmod(i * 1.5, 12.0), 0, (i / 8) * 2.1))
	check(watch.nearest_lit(here).size() <= Office80AisleWatch.MOST_LIGHTS, "too many real lights")
	for i: int in 20:
		watch.watch(1.0, Vector3(500, 0, 0))
	check(watch.nearest_lit(here).is_empty(), "lights stayed on with nobody there")
	watch.quiet = 0.0
	var order: Array[float] = []
	for i: int in 400:
		for fixture: Office80AisleWatch.Fixture in watch.watch(0.05, here):
			if fixture.on and fixture.place.distance_to(here) > 5.0:
				check(fixture.place.distance_to(here) >= Office80AisleWatch.SHY, "a light came on by itself near the player")
				order.append(fixture.place.x)
	check(order.size() >= 3, "nobody walked: %s" % [order])
	var sorted := order.duplicate()
	sorted.sort()
	if order[0] > order[-1]:
		sorted.reverse()
	equal(order, sorted, "order of the far lights")
	watch.free()


func test_mobile_shelf_stops_at_the_player() -> void:
	var player := _player(Vector3(0, 0, 9.0))
	var shelf := _prop("mobile_shelf")
	add_child(shelf)
	var open_at: float = shelf.call(&"home", 3) + 0.41 + 0.5 # The gap is at the right end.
	shelf.call(&"turn", 3)
	await _roll(shelf)
	equal(shelf.get(&"opening"), 3, "opening after turning")
	check(shelf.call(&"settled"), "the shelf stopped short with nobody there")
	player.global_position = Vector3(open_at - 0.82, 0, 0.5) # Into the gap, then send it back.
	shelf.call(&"turn", 3)
	await _roll(shelf)
	check(not shelf.call(&"settled"), "the shelf went through the player")
	var unit := shelf.get_node(^"Unit4") as Node3D
	check(unit.position.x - 0.41 - player.global_position.x >= Player.RADIUS + 0.05, "the shelf touched the player")
	check(player.global_position.x - (shelf.get_node(^"Unit3") as Node3D).position.x >= 0.41 + Player.RADIUS - 0.001, "the player is squeezed")
	player.global_position = Vector3(0, 0, 9)
	shelf.call(&"turn", 3)
	await _roll(shelf)
	check(shelf.call(&"settled"), "the shelf did not finish once clear")
	shelf.free()
	player.free()


func test_ladder_rolls_and_climbs() -> void:
	var player := _player(Vector3(1.2, 0, 0.6))
	var ladder := _prop("rolling_ladder")
	add_child(ladder)
	equal(ladder.call(&"allowed", 0.9, Vector3(1.2, 0, 0.6)), 0.0, "rolling into the player")
	equal(ladder.call(&"allowed", 0.9, Vector3(1.2, 0, 2.0)), 0.9, "rolling past the player")
	check(ladder.call(&"allowed", 9.0, Vector3(0, 0, 9)) < 3.0, "the ladder left its rail")
	var climb := ladder.find_children("*", "PropStation", true, false)[0] as PropStation
	climb.use(player)
	for i: int in 9:
		await _press(player, &"forward")
	equal(ladder.get(&"rung"), ladder.call(&"top_rung"), "top rung")
	climb.leave()
	ladder.free()
	player.free()


func _player(at: Vector3) -> Player:
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	player.place(at, 0.0, 0.0)
	return player


func _prop(kind: String) -> Node3D:
	return (load(PROPS % kind) as PackedScene).instantiate() as Node3D


func _press(player: Player, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	player.station._station_input(event)
	await get_tree().process_frame


## Lets the shelves roll without waiting for real time.
func _roll(shelf: Node3D) -> void:
	for i: int in 300:
		if shelf.call(&"moving"):
			shelf._physics_process(1.0 / 60.0)
	check(not shelf.call(&"moving"), "the shelves never stopped")
	await get_tree().process_frame
