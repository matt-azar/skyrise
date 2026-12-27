extends TestSuite
## Vesper Television's newsroom and reception, on the real floor.

const LEVEL := 45


func _open_floor() -> void:
	await start_on(LEVEL)
	await physics_frames(3)


## So much makes a noise here that the mixer needs a moment to let go of it all.
func clean_up() -> void:
	await super()
	await get_tree().create_timer(0.5).timeout


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id.to_pascal_case()) as Node3D


func _handle_of(prop: Node3D, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(words):
			return node as Interactable
	check(false, "%s has nothing that says %s" % [prop.name, words])
	return null


func _key(code: Key, letter := "") -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	event.pressed = true
	game.player.station._station_input(event)


func test_typing_is_kept() -> void:
	await _open_floor()
	var machine := _prop("news_typewriter_1")
	(machine.get_node(^"Station") as PropStation).use(game.player)
	check(game.player.station != null, "cannot sit down to type")
	for letter: String in "Evening all.":
		_key(KEY_A, letter)
	_key(KEY_ENTER)
	_key(KEY_X, "x")
	_key(KEY_BACKSPACE)
	equal(machine.get(&"lines"), ["Evening all.", ""], "typed lines")
	# It is still in the machine after going away.
	game.player.station.leave()
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	machine = _prop("news_typewriter_1")
	equal(machine.get(&"lines"), ["Evening all.", ""], "lines after coming back")
	(machine.get_node(^"Station") as PropStation).use(game.player)
	_key(KEY_TAB)
	var held := Hands.of(game.player).item
	check(held != null and held.data.page.lines[0] == "Evening all.", "the sheet did not come out")
	equal(machine.get(&"lines"), [""], "the fresh sheet")
	# Long lines go on by themselves, and the page ends without trouble.
	for i: int in 43:
		machine.call(&"strike", "o")
	equal((machine.get(&"lines") as Array).size(), 2, "lines after the margin")
	for i: int in 60:
		machine.call(&"carriage_return")
	check((machine.get(&"lines") as Array).size() <= 23, "the page never ends")
	# Copies of the sheet can be made and pinned up.
	var copier := _prop("news_copier")
	_handle_of(copier, "Make a copy").use(game.player)
	await wait_until(func() -> bool: return copier.call(&"has_copy") and Hands.of(game.player).item != null, 6.0, "the copy")
	var board := _prop("news_assignment_board")
	var before := (board.get(&"cards") as Array).size()
	await physics_frames(2)
	_handle_of(board, "Pin up").use(game.player)
	equal((board.get(&"cards") as Array).size(), before + 1, "cards after pinning the copy")
	equal(Hands.of(game.player).item, null, "in hand after pinning")


func test_wire_moves_the_story_on() -> void:
	await _open_floor()
	var wire := _prop("news_teletype_1")
	var board := _prop("news_assignment_board")
	equal(board.call(&"column_of", "nine"), -1, "a card from later")
	for i: int in 2:
		wire.call(&"start")
		wire.call(&"finish")
	equal(NewsDesk.stage(), 1, "how far the story is")
	check(int(board.call(&"column_of", "nine")) >= 0, "the board did not hear about it")
	check((_prop("news_typewriter_4").get(&"lines") as Array).size() > 4, "the draft did not grow")
	check(board.call(&"move_card", "window", 3), "the card would not move")
	_handle_of(wire, "Tear off").use(game.player)
	var held := Hands.of(game.player).item
	check(held != null and "LAMPS" in String(held.data.page.headline), "the copy is not the story")
	held.on_use.call(game.player)
	equal(held.verb, "Lower it", "reading the copy")
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	equal(_prop("news_assignment_board").call(&"column_of", "window"), 3, "the moved card")
	equal(int(_prop("news_teletype_1").call(&"capture")), 2, "the last story printed")


func test_phones_scanner_and_small_things() -> void:
	await _open_floor()
	var phone := _prop("news_phone_1")
	game.player.place(phone.global_position + Vector3(0, -0.72, 1.6))
	for turn: int in (phone.get(&"calls") as Array).size():
		check(phone.call(&"is_call_waiting"), "no call waits, turn %d" % turn)
		_handle_of(phone, "Pick up").use(game.player)
		check((phone.get(&"_voice") as Voice).is_speaking(), "nobody on the line, turn %d" % turn)
		_handle_of(phone, "Hang up").use(game.player)
	phone.call(&"restore", phone.call(&"capture"))
	check(not phone.call(&"is_call_waiting"), "a call waits after all were heard")
	_handle_of(phone, "Pick up").use(game.player)
	check(not (phone.get(&"_voice") as Voice).is_speaking() and (phone.get(&"_tone") as AudioStreamPlayer3D).playing, "no dial tone")
	_handle_of(phone, "Hang up").use(game.player)
	var scanner := _prop("news_scanner")
	scanner.call(&"tune", 154.2)
	equal(scanner.call(&"station_here"), 154.2, "station tuned in")
	scanner.call(&"tune", 153.0)
	check(float(scanner.call(&"station_here")) < 0.0, "there is hiss between stations")
	var map := _prop("news_wall_map")
	map.call(&"push_pin")
	equal((map.call(&"capture") as Array).size(), 1, "pins")
	var there: Vector2 = map.call(&"to_land", map.call(&"to_sheet", Vector2(500, -900)))
	check(there.distance_to(Vector2(500, -900)) < 0.5, "map places do not match")
	var cabinet := _prop("news_cabinet_2")
	cabinet.call(&"pull_out", 2, true, true)
	equal(cabinet.call(&"capture"), [false, false, true, false], "drawers")
	var film := _prop("news_light_table")
	film.call(&"step", 20)
	equal(film.get(&"frame"), 7, "last frame")
	var cards := _prop("news_rolodex_1")
	cards.call(&"flip", -1)
	equal(cards.call(&"showing"), "ZOO, Bronx", "the last card")


func test_planes_fly_and_land() -> void:
	await _open_floor()
	var player := game.player
	player.place(game.floors.floor_root.to_global(Vector3(-6.5, 0.02, -8)), -PI / 2.0, 0.1)
	await physics_frames(3)
	_handle_of(_prop("news_scrap_1"), "Fold").use(player)
	var plane := Hands.of(player).item
	equal(plane.id, &"paper_plane", "in hand")
	var from := player.global_position
	plane.on_use.call(player)
	equal(Hands.of(player).item, null, "in hand after throwing")
	var number := plane.get_instance_id()
	await wait_until(func() -> bool:
		return not is_instance_id_valid(number) or (instance_from_id(number) as Node).get_parent() is Hands.Dropped, 14.0, "the plane to land")
	if is_instance_id_valid(number): # Or it went in a basket.
		var flown := Vector2(plane.global_position.x - from.x, plane.global_position.z - from.z).length()
		check(flown > 3.0, "it only flew %.1f m" % flown)


func test_reception_desk() -> void:
	await _open_floor()
	_handle_of(_prop("news_badges"), "Take").use(game.player)
	var badge := Hands.of(game.player).item
	badge.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after pinning the badge")
	check(game.player.camera.has_node(^"VisitorBadge"), "the badge is not on")
	var book := _prop("news_book")
	(book.get_node(^"Station") as PropStation).use(game.player)
	for letter: String in "Matt":
		_key(KEY_A, letter)
	_key(KEY_ENTER)
	equal(game.player.station, null, "station after signing")
	await game.floors.load_floor(1)
	await game.floors.load_floor(LEVEL)
	equal(_prop("news_book").get(&"names"), ["Matt"], "names in the book")
	var trophies := _prop("news_trophies")
	_handle_of(trophies, "Slide").use(game.player)
	_handle_of(trophies, "Take the Golden").use(game.player)
	equal(Hands.of(game.player).item.title, "Golden Dusk", "in hand")
	_handle_of(trophies, "Put it back").use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after putting it back")
