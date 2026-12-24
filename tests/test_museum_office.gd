extends TestSuite
## The museum's collections and the curator's study.

const PROPS := "res://game/props/generated/museum_off_%s.tscn"


func test_museum_office_catalogue_finds_cards() -> void:
	var cards := await _add("catalogue") as MuseumCatalogue
	for word: String in ["gorilla", "safe"]:
		check(cards.look_up(word), "no card for " + word)
	check(not cards.look_up("zzz"), "a card for nonsense")
	check(cards.look_up("coin, one cent"), "the newest card is missing")
	equal(cards.current().get("place", ""), "Collections, tray", "where the coin is")
	var kept := cards.capture()
	cards.pull_drawer(1)
	cards.restore(kept)
	check(String(cards.current().title).begins_with("COIN"), "the open card was not kept")


func test_museum_office_shelves_never_close_on_anyone() -> void:
	await start_game()
	var shelves := await _add("mobile") as MuseumMobileShelves
	shelves.global_position = Vector3(200, 0, 200)
	var before := shelves.aisle
	# In the open aisle, the wheel won't turn.
	var inside := shelves._place(before, before) + (shelves._place(before + 1, before) - shelves._place(before, before)) / 2.0
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	game.player.global_position = shelves.to_global(Vector3(inside, 0, 0))
	shelves.roll_to(0)
	check(not shelves.is_rolling(), "the shelves moved with someone between them")
	# Stepping in while they roll sends them back.
	game.player.global_position = shelves.to_global(Vector3(0, 0, 6))
	shelves.roll_to(0)
	await physics_frames(30)
	game.player.global_position = shelves.to_global(Vector3(inside, 0, 0))
	await wait_until(func() -> bool: return not shelves.is_rolling(), 6.0, "the shelves to roll back")
	equal(shelves.aisle, before, "open aisle")
	game.player.global_position = shelves.to_global(Vector3(0, 0, 6))
	shelves.roll_to(0)
	await wait_until(func() -> bool: return not shelves.is_rolling(), 6.0, "the shelves to roll")
	equal(shelves.aisle, 0, "open aisle")


func test_museum_office_safe_opens_with_its_number() -> void:
	var safe := await _add("safe") as MuseumSafe
	safe.swing_picture(true, true)
	for numbers: Array in [[1, 2, 3], MuseumSafe.NUMBERS]:
		for number: int in numbers:
			safe.turn_dial(number - safe.mark)
			safe.set_number()
		equal(safe.is_open, numbers == Array(MuseumSafe.NUMBERS), "open after %s" % [numbers])


func test_museum_office_typing_is_kept() -> void:
	var machine := await _add("typewriter") as MuseumTypewriter
	for letter: String in "Dear Edith,":
		machine.type(letter)
	machine.new_line()
	machine.type("x")
	var kept := machine.capture()
	machine.take_out()
	equal(machine.pages.size(), 1, "finished pages")
	machine.restore(kept)
	equal(machine.lines, PackedStringArray(["Dear Edith,", "x"]), "the page")


func _add(kind: String) -> Prop:
	var prop := (load(PROPS % kind) as PackedScene).instantiate() as Prop
	add_child(prop)
	await get_tree().process_frame
	return prop
