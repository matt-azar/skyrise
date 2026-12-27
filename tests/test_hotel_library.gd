extends TestSuite
## The hotel's library and barber shop, used the way a player would.


func test_hotel_library_chess_rules() -> void:
	var rules := HotelChessRules.new()
	equal([rules.perft(1), rules.perft(2), rules.perft(3)], [20, 400, 8902], "moves from the start")
	# Castling, taking in passing, promotion and pins, against known counts.
	for known: Array in [
		["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 2, 2039],
		["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 3, 2812],
		["r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 3, 9467],
	]:
		rules = HotelChessRules.new(known[0])
		var before := rules.score
		equal(rules.perft(known[1]), known[2], known[0])
		equal(rules.score, before, "score after taking everything back")
	equal(HotelChessRules.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").standing(), "stalemate", "a king with nowhere to go")
	equal(HotelChessRules.new("R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1").standing(), "checkmate", "a back rank mate")
	equal(HotelChessRules.new("8/8/4k3/8/8/3KB3/8/8 w - - 0 1").standing(), "draw", "a bishop against nothing")
	rules = HotelChessRules.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	equal(rules.describe(rules.choose(3, 0, 10.0)), "Ra8#", "mate in one")


func test_hotel_library_chess_is_played_unseen() -> void:
	var table := await _go_to("LibraryChess", Vector3(0, 0, 1.4)) as HotelChess
	if table == null:
		return
	var station := table.get_node(^"Station") as PropStation
	station.use(game.player)
	table.strength = 0
	await get_tree().create_timer(0.6).timeout
	check(not table.move_player("e2", "e5"), "a pawn went three squares")
	table._choose(HotelChessRules.square("a1"))
	check(Captions.showing(table).contains("cannot move"), "a rook that is shut in says nothing")
	table._choose(HotelChessRules.square("e2"))
	table._choose(HotelChessRules.square("e5"))
	check(Captions.showing(table).contains("not allowed"), "a wrong move says nothing")
	equal(table.played.size(), 0, "moves after a wrong one")
	table._choose(HotelChessRules.square("e2"))
	check(table.move_player("e2", "e4"), "e4 was refused")
	check(table.is_waiting(), "it is not their move")
	await get_tree().create_timer(2.5).timeout
	equal(table.played.size(), 1, "moves made while being watched")
	await press(&"extra") # Look up.
	await wait_until(func() -> bool: return table.played.size() == 2, 6.0, "their move")
	check(not table._looks_up, "the view stays up after their move")
	await press(&"extra") # Pressed too late: the board stays in view.
	check(not table._looks_up, "looking back turned into looking up")
	await press(&"leave")
	var saved: Variant = table.capture()
	table.new_game(1)
	equal(table.played.size(), 0, "moves in a new game")
	table.restore(saved)
	equal(table.played.size(), 2, "moves remembered")


func test_hotel_library_letters() -> void:
	var machine := await _go_to("LibraryTypewriter", Vector3(0, 0, 1.1)) as HotelTypewriter
	if machine == null:
		return
	var station := machine.get_node(^"Station") as PropStation
	station.use(game.player)
	for letter: String in "Dear Ivy,\nhello":
		machine.type(letter)
	equal(machine.lines, PackedStringArray(["Dear Ivy,", "hello"]), "words on the paper")
	await press(&"leave")
	machine.take_sheet(game.player)
	check(Hands.has(game.player, "letter"), "the letter is not in hand")
	check(not machine.has_paper, "the paper is still in the machine")
	var news: Array = []
	var hotel := Hotel.of(machine)
	hotel.news.connect(func(what: StringName, about: Dictionary) -> void: news.append([what, about]))
	var box := _props().get_node(^"LibraryPost") as HotelLibraryPost
	(box.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	equal(news, [[&"mail", {"to": "Ivy"}]], "news of the letter")
	equal(Hands.carried(box), null, "in hand after posting")


func test_hotel_library_barber() -> void:
	var chair := await _go_to("LibraryBarberChair1", Vector3(0, 0, 1.3)) as HotelBarberChair
	if chair == null:
		return
	var seat := chair.find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	await get_tree().create_timer(0.7).timeout
	equal(game.player.seat, seat, "seat in use")
	var before := game.player.yaw
	chair._spin(1.0)
	await get_tree().create_timer(0.5).timeout
	check(absf(angle_difference(before, game.player.yaw)) > 0.3, "the chair did not turn its sitter")
	chair._lean(true)
	await get_tree().create_timer(1.1).timeout
	check(game.player.camera.global_position.y < chair.global_position.y + 1.5, "leaning back did not lower the eyes")
	game.player.stand()
	var hair := _props().get_node(^"LibraryBarberHair1") as HotelBarberHair
	var pile := hair.find_children("*", "Interactable", true, false)[0] as Interactable
	pile.use(game.player)
	equal(hair.left, HotelBarberHair.SWEEPS, "hair left without a broom")
	(_props().get_node(^"LibraryBarberBroom").find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	for i: int in HotelBarberHair.SWEEPS:
		pile.use(game.player)
	equal(hair.left, 0, "hair left after sweeping")
	var mirror := _props().get_node(^"LibraryBarberMirror") as HotelBarberMirror
	mirror.steam(1.0)
	await wait_until(func() -> bool: return mirror.fog > 0.5, 6.0, "the mirror to fog")
	mirror.wipe(Vector2(0.5, 0.5))
	check(mirror._wiped.get_pixel(HotelBarberMirror.MASK.x / 2, 45).r > 0.4, "wiping cleared nothing")


## Loads the hotel and stands the player in front of a prop of this area.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_on(23)
	var prop := _props().get_node_or_null(NodePath(id)) as Node3D
	check(prop != null, "no " + id + " on level 23")
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(23) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")
