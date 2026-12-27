extends LibSuite
## The circulation desk, the loans and the card catalog of the Lanthorn Library.

const BOOK := "desk_test_book"
const OTHER := "desk_test_other"


## Books of its own, so that these tests don't change with the catalog.
func begin(prop: String) -> Node3D:
	if game == null:
		await start_game()
	var case := "hall_west_2"
	for one: Array in [[BOOK, "The Desk’s Own Book", "Tester, Ann", "A 9001"], [OTHER, "Another of the Kind", "Clemens, Zed", "A 9002"]]:
		LibBooks.all()[one[0]] = {"id": one[0], "title": one[1], "author": one[2], "year": 1911, "mark": one[3], "case": case, "kind": "words",
				"cloth": "#22355c", "size": [0.13, 0.2, 0.03], "subjects": ["Testing", "Ghosts"], "note": "Kept for trying things.", "source": ""}
	return await enter(prop)


func clean_up() -> void:
	for id: String in [BOOK, OTHER]:
		LibBooks.all().erase(id)
	await super()


func hands() -> Hands:
	return Hands.of(game.player)


func take_from_shelf(id: String) -> void:
	hands().take(LibVolume.make(id, game.player))
	get_tree().call_group(&"lib_cases", &"refresh")
	await get_tree().process_frame


func station_of(prop: Node) -> PropStation:
	return prop.find_children("*", "PropStation", true, false)[0] as PropStation


func outside(x: float) -> void:
	await stand_on(0, x, 4.85)


## Saves and loads the way the game does, through JSON.
func save_and_return(level_between := 0) -> void:
	if level_between != 0:
		await game.floors.load_floor(level_between)
		await physics_frames(3)
	else:
		game.floors.capture()
	Save.data = JSON.parse_string(JSON.stringify(Save.data))
	if level_between == 0:
		hands().discard()
		var kept: Dictionary = Save.section("floors")["28"]
		await game.floors.load_floor(1)
		Save.section("floors")["28"] = kept
	await game.floors.load_floor(28)
	await physics_frames(4)


func borrow(id: String) -> void:
	var stamper := await begin("DeskStamper") as LibDeskStamper
	await take_from_shelf(id)
	await outside(-0.68)
	stamper.look_again()
	await use(prompted(stamper, "Borrow"), "the blotter")
	equal(game.player.station, station_of(stamper), "the date stamp's station")
	await key(KEY_W)
	await wait_until(func() -> bool: return not Input.is_action_pressed(&"fire"), 1.0, "the key")
	await physics_frames(3)
	await key(KEY_SPACE)
	await wait_until(func() -> bool: return hands().item is LibVolume, 8.0, "the book back in the hand")
	await wait_until(func() -> bool: return game.player.station == null and game.player._station_blend == 0.0, 4.0, "the player to step back")
	await settle()


func is_home(id: String) -> bool:
	return not LibVolume.is_out(id, game.player)


func test_lib_desk_ticket_is_signed_and_carried() -> void:
	var desk := await begin("DeskTicket") as LibDeskTicket
	await outside(1.18)
	await use(prompted(desk, "Ask for"), "the ticket form")
	for code: Key in [KEY_A, KEY_D, KEY_A]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = code + 32
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	await key(KEY_ENTER)
	equal(desk.reader(), "ada", "the name on the ticket")
	check(library().has_stamp("ticket"), "no stamp")
	await wait_until(func() -> bool: return Hands.has(game.player, "reader_ticket"), 6.0, "the ticket")
	check(game.player.station == null, "still signing")
	await press(&"use_held")
	equal(hands().item.verb, "Lower it", "the ticket before the eyes")
	library().memory.get("stamps").append("ladder")
	library().changed.emit()
	check("ladder" in (hands().item.get_meta(&"face") as LibDeskTicketFace).stamps, "a new stamp is not on the ticket in the hand")
	# Lost on another floor, it is on the desk again.
	hands().discard()
	await save_and_return(30)
	desk = await enter("DeskTicket") as LibDeskTicket
	equal(desk.reader(), "ada", "the name after a ride")
	equal(desk._prompt(), "Take your ticket", "a lost ticket")


func test_lib_desk_every_stamp_has_a_place() -> void:
	for id: String in Lanthorn.TICKET:
		check(LibDeskTicketFace.WHERE.has(id), "the ticket doesn't say where to get " + id)
	check(Lanthorn.TICKET.size() <= 21, "the ticket is full")


func test_lib_desk_borrow_and_return() -> void:
	await borrow(BOOK)
	check(LibDeskLoans.has(game.player, BOOK), "not on loan")
	equal(LibDeskLoans.all(game.player)[BOOK].due, LibDeskLoans.due(), "the due date")
	var drop := await enter("DeskDrop") as LibDeskDrop
	await outside(-1.44)
	drop.look_again()
	await use(prompted(drop, "Return"), "the book drop")
	await settle()
	check(not LibDeskLoans.has(game.player, BOOK), "still on loan")
	check(is_home(BOOK), "not on its shelf")
	check(library().has_stamp("borrowed"), "no stamp")


func test_lib_desk_changing_ones_mind_lends_nothing() -> void:
	var stamper := await begin("DeskStamper") as LibDeskStamper
	await take_from_shelf(BOOK)
	await outside(-0.68)
	stamper.look_again()
	await use(prompted(stamper, "Borrow"), "the blotter")
	await press(&"leave")
	await settle()
	check(hands().item is LibVolume, "the book was kept")
	check(not LibDeskLoans.has(game.player, BOOK), "lent without a stamp")
	hands().discard()
	await settle()
	check(is_home(BOOK), "not on its shelf")


func test_lib_desk_a_loan_carried_away_comes_back_in_the_hand() -> void:
	await borrow(BOOK)
	await save_and_return(30)
	check(hands().item is LibVolume, "the book left the hand")
	check(LibDeskLoans.has(game.player, BOOK), "the loan was forgotten")
	var cart := await enter("DeskCart") as LibDeskCart
	await get_tree().create_timer(5.0).timeout
	equal(cart._slots.filter(func(one: Variant) -> bool: return one != null).size(), 0, "copies on the cart")


func test_lib_desk_a_loan_dropped_elsewhere_is_found() -> void:
	await borrow(BOOK)
	await game.floors.load_floor(30)
	await physics_frames(3)
	hands().put_down()
	await physics_frames(3)
	await game.floors.load_floor(28)
	await _found_on_the_cart()


func test_lib_desk_a_loan_lost_in_a_reload_is_found() -> void:
	await borrow(BOOK)
	await save_and_return()
	await _found_on_the_cart()


func _found_on_the_cart() -> void:
	var cart := await enter("DeskCart") as LibDeskCart
	await wait_until(func() -> bool: return cart._slots[0] != null, 8.0, "the book on the cart")
	check(LibDeskLoans.has(game.player, BOOK), "the loan was forgotten")
	await stand(cart, Vector3(0, -DECK_LOW, 0.85))
	await use(prompted(cart, "Take The Desk"), "the book on the cart")
	check(hands().item is LibVolume, "not in the hand")
	await get_tree().create_timer(5.0).timeout
	check(cart._slots[0] == null, "a second copy")
	# On its own shelf, it is returned.
	var case: LibCase
	for one: Node in get_tree().get_nodes_in_group(&"lib_cases"):
		if (one as LibCase).handle_of(BOOK) != null:
			case = one as LibCase
	if case != null:
		case.handle_of(BOOK).use(game.player)
		await settle()
		check(not LibDeskLoans.has(game.player, BOOK), "on loan and on its shelf")
		check(is_home(BOOK) and case.is_home(BOOK), "the place on the shelf is empty")
		check(library().has_stamp("borrowed"), "no stamp")


const DECK_LOW := 0.0


func test_lib_desk_a_book_not_lent_goes_home() -> void:
	await begin("DeskCart")
	await take_from_shelf(BOOK)
	await game.floors.load_floor(30)
	await physics_frames(3)
	check(hands().item is LibVolume, "the book stayed behind")
	hands().put_down()
	await game.floors.load_floor(28)
	await settle()
	check(is_home(BOOK), "not on its shelf")


func test_lib_desk_what_is_left_on_the_cart_goes_home() -> void:
	await borrow(BOOK)
	var cart := await enter("DeskCart") as LibDeskCart
	cart.look_again()
	await stand(cart, Vector3(0, 0, 0.85))
	await use(prompted(cart, "Leave"), "the deck of the cart")
	check(cart._slots[0] != null, "not on the cart")
	await stand_on(0, -4.0, 3.0)
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return not LibDeskLoans.has(game.player, BOOK), 40.0, "somebody to shelve it")
	await settle()
	check(is_home(BOOK), "not on its shelf")


func test_lib_desk_register_calls_books_back() -> void:
	await borrow(BOOK)
	hands().put_down()
	await physics_frames(2)
	await borrow(OTHER)
	var register := await enter("DeskRegister") as LibDeskRegister
	await stand_on(0, -2.95, 4.95)
	await use(prompted(register, "Read"), "the register")
	equal(register.loans(), [BOOK, OTHER], "loans")
	await key(KEY_S)
	equal(register.chosen, 1, "the chosen loan")
	await key(KEY_W)
	await key(KEY_E)
	await settle()
	check(is_home(BOOK), "the first is not on its shelf")
	check(hands().item is LibVolume, "the second left the hand")
	await key(KEY_E)
	await settle()
	check(is_home(OTHER) and hands().item == null, "the second did not come back")
	var last := ceili(register.pages().size() / 2.0)
	for i: int in last + 2:
		await key(KEY_D)
	equal(register.spread, last, "the last leaf")
	await press(&"leave")


func test_lib_desk_the_fine_is_worked_out_right() -> void:
	var from := Time.get_unix_time_from_datetime_string("1931-03-04")
	var to := Time.get_unix_time_from_datetime_string("2026-03-04")
	equal((to - from) / 86400, LibDeskLoans.FINE_DAYS, "days in ninety-five years")
	equal("$%.2f" % (LibDeskLoans.FINE_DAYS * 0.02), LibDeskLoans.FINE, "the fine")


func test_lib_desk_the_overdue_book_comes_back() -> void:
	var stamper := await begin("DeskStamper") as LibDeskStamper
	hands().take(Held.new(&"lanthorn_book", "The Lanthorn Book"))
	await outside(-0.68)
	stamper.look_again()
	await use(prompted(stamper, "Give back"), "the blotter")
	await wait_until(func() -> bool: return library().has_stamp("overdue"), 30.0, "the fine to be canceled")
	await wait_until(func() -> bool: return not stamper.is_busy, 8.0, "the desk")
	check(hands().item == null, "still in the hand")
	var easel := await enter("DeskEasel") as LibDeskEasel
	check(easel._book != null, "not on the easel")
	await save_and_return(30)
	easel = await enter("DeskEasel") as LibDeskEasel
	await settle()
	check(easel._book != null, "not on the easel after a ride")
	var register := await enter("DeskRegister") as LibDeskRegister
	check("Canceled" in String(register._with_overdue(register.pages()[0]).rows[-1][4]), "the line is still open")


func test_lib_desk_catalog_finds_every_book() -> void:
	await begin("DeskCatalogAuthor")
	for by: String in ["Author", "Title", "Subject"]:
		var bank := await enter("DeskCatalog" + by) as LibDeskCatalog
		var found: Dictionary[String, bool] = {}
		var before := ""
		for drawer: int in LibDeskCatalog.COLUMNS * LibDeskCatalog.ROWS:
			for card: Dictionary in bank.cards.in_drawer(drawer):
				check(String(card.sort) >= before, "out of order: %s" % card.head)
				before = card.sort
				if card.has("entry"):
					found[String(card.entry.id)] = true
				else:
					var to := bank.cards.find(String(card.see))
					equal(bank.cards.in_drawer(to.x)[to.y].head, card.see, "the heading referred to")
		for id: String in LibBooks.all():
			check(found.has(id) or (by == "Subject" and (LibBooks.all()[id].get("subjects", []) as Array).is_empty()), "no %s card for %s" % [by.to_lower(), id])
			check((LibDeskWords.all().cases as Dictionary).has(String(LibBooks.all()[id].case)), "no words for the case " + String(LibBooks.all()[id].case))


func test_lib_desk_catalog_by_hand() -> void:
	var bank := await begin("DeskCatalogTitle") as LibDeskCatalog
	bank.file()
	var home := bank.home(0)
	await stand(bank, Vector3(home.x, 0, 1.1))
	await use(bank._handles[0], "a drawer")
	await wait_until(func() -> bool: return bank.drawer == 0, 2.0, "the drawer")
	for code: Key in [KEY_TAB, KEY_D, KEY_E, KEY_S, KEY_K]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = code if code != KEY_TAB else 0
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	equal(bank.book_now().get("id", ""), BOOK, "the card under DESK")
	await get_tree().create_timer(4.0).timeout
	check(BOOK in (library().memory.get("cards", []) as Array), "the card was not noted")
	await key(KEY_E)
	check("A 9001" in Captions.showing(bank), "it doesn't say where")
	await key(KEY_Q)
	await settle()
	check(Hands.has(bank, "call_slip"), "no call slip")
	var guide := await enter("DeskGuide") as LibDeskGuide
	if guide.place(BOOK) != null:
		equal(guide.book_id, BOOK, "the book pointed at")
		check(guide._flag.visible, "no flag")
		check(guide._flag.global_position.distance_to(guide.place(BOOK) as Vector3) < 0.4, "the flag is elsewhere")
	hands().discard()
	await take_from_shelf(BOOK)
	await wait_until(func() -> bool: return library().has_stamp("catalog"), 4.0, "the stamp")
	check(guide.book_id.is_empty(), "still pointing")


func test_lib_desk_own_books_get_cards() -> void:
	var bank := await begin("DeskCatalogAuthor") as LibDeskCatalog
	library().memory["own_books"] = {"own_1": {"id": "own_1", "title": "Mine", "author": "Zzyx, Q.", "year": 2026, "mark": "A 9999", "case": "hall_west_1", "kind": "words", "cloth": "#22355c", "size": [0.13, 0.2, 0.03], "subjects": [], "note": "", "text": {}}}
	library().tell(&"bound", {"id": "own_1"})
	var to := bank.cards.find("zzyx")
	equal(bank.cards.in_drawer(to.x)[to.y].entry.id, "own_1", "the card for a book of one's own")


func test_lib_desk_the_lift_brings_a_book() -> void:
	var lift := await begin("DeskLift") as LibDeskLift
	hands().take(LibDeskSlip.make(LibBooks.entry(BOOK)))
	await stand_on(0, 1.35, 7.5)
	lift.look_again()
	await use(prompted(lift, "Open the lift"), "the doors")
	await get_tree().create_timer(0.6).timeout
	await use(prompted(lift, "Put the slip"), "the inside")
	check(hands().item == null, "the slip is still in the hand")
	await use(prompted(lift, "Pull the rope"), "the rope")
	await wait_until(func() -> bool: return BOOK in lift.asked(), 6.0, "the slip to go down")
	await save_and_return(30)
	lift = await enter("DeskLift") as LibDeskLift
	await wait_until(func() -> bool: return lift.is_at == LibDeskLift.UP, 90.0, "somebody to send it")
	check(not is_home(BOOK), "in the lift and on its shelf")
	await save_and_return(30)
	lift = await enter("DeskLift") as LibDeskLift
	await stand_on(0, 1.35, 7.5)
	lift.look_again()
	await use(prompted(lift, "Open the lift"), "the doors")
	await get_tree().create_timer(0.6).timeout
	await use(prompted(lift, "Take The Desk"), "the book in the lift")
	check(hands().item is LibVolume, "no book in the hand")
	check(library().has_stamp("slip"), "no stamp")
	# Sent down again, it goes home.
	lift.look_again()
	await use(prompted(lift, "Put The Desk"), "the inside")
	lift.pull()
	await wait_until(func() -> bool: return is_home(BOOK), 8.0, "the book to be put away")
	await wait_until(func() -> bool: return lift.is_at == LibDeskLift.UP, 8.0, "the lift")


func test_lib_desk_the_stacks_send_a_book() -> void:
	var lift := await begin("DeskLift") as LibDeskLift
	library().tell(&"sent", {"id": BOOK})
	await wait_until(func() -> bool: return lift.is_at == LibDeskLift.UP, 6.0, "the lift")
	check(lift._thing is LibVolume, "nothing in the lift")
	# One that is out comes back as a refused slip.
	(lift._thing as Node).queue_free()
	await take_from_shelf(BOOK)
	await get_tree().create_timer(1.5).timeout
	library().tell(&"sent", {"id": BOOK})
	await get_tree().create_timer(3.0).timeout
	check(lift._thing != null and not lift._thing is LibVolume, "a second copy came up")


func test_lib_desk_bell_till_and_the_rest() -> void:
	var bell := await begin("DeskBell") as LibDeskBell
	await outside(0.62)
	await use(prompted(bell, "Ring"), "the bell")
	await wait_until(func() -> bool: return bell._slip.visible and not bell._is_coming, 6.0, "an answer")
	check(not bell.answer().is_empty(), "nothing stamped on it")
	var till := await enter("DeskTill") as LibDeskTill
	await stand_on(0, 1.35, 7.05) # The keys face the librarian.
	till.look_again()
	await use(prompted(till, "Ring up"), "the till")
	await wait_until(func() -> bool: return till.is_open and not till.is_busy, 4.0, "the drawer")
	await get_tree().create_timer(0.5).timeout
	await use(prompted(till, "Pay"), "the drawer")
	equal(int(till.kept().paid), 1, "fines paid")
	var holes := await enter("DeskPigeonholes")
	await stand_on(0, -1.25, 7.5)
	for i: int in 8:
		check(not Document.find(holes.call(&"note", i)).is_empty(), "nothing under %d" % i)
	await use(prompted(holes, "Read the note under “READER"), "the player's own")
	check(game.player.station is Document, "no note")
	await press(&"leave")
	for note: String in ["to_you", "to_you_ticket", "to_you_borrowed", "to_you_overdue"]:
		check(not Document.find("lib_desk/" + note).is_empty(), "no " + note)


func test_lib_desk_lost_property() -> void:
	var lost := await begin("DeskLost") as LibDeskLost
	await stand(lost, Vector3(0, 0, 1.25))
	lost.look_again()
	await use(prompted(lost, "Open the cupboard"), "the cupboard")
	await use(prompted(lost, "Open the drawer"), "the drawer")
	await get_tree().create_timer(0.7).timeout
	lost.look_again()
	for id: String in LibDeskLost.PLACES:
		var thing := prompted(lost, "Take the " + LibDeskLostThings.name_of(id))
		thing.use(game.player)
		check(Hands.has(lost, "lib_lost:" + id), "no %s in the hand" % id)
		await press(&"use_held")
		await press(&"use_held")
		lost.look_again()
		lost._give_back(game.player)
		check(hands().item == null, "%s would not go back" % id)
		lost.look_again()
	await use(prompted(lost, "Take the set of teeth"), "the teeth")
	check(Hands.has(lost, "lib_lost:teeth"), "no teeth")
