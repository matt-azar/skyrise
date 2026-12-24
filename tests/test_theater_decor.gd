extends TestSuite
## Pictures and souvenirs on the theater's walls, each by itself in the lobby.

const PROPS := "res://data/props/theater_decor.json"

var _builder := FloorGenerator.new()


## Built from its data, so that it needs no place on a floor.
func _hung(kind: String, sets: Dictionary = {}) -> Prop:
	var kinds: Dictionary = Building.read_json(PROPS).props
	var made := _builder._build_prop(kind, kinds[kind]) as Prop
	for key: String in sets:
		made.set(key, sets[key])
	made.position = Vector3(0, 40, 0) # Out of everyone's way.
	game.add_child(made)
	return made


func _use(at: Node, prompt: String) -> void:
	for node: Node in at.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt == prompt:
			thing.use(game.player)
			return
	check(false, "%s has nothing to '%s'" % [at.name, prompt])


func test_every_picture_has_its_sheet() -> void:
	await start_game()
	for id: String in DecorPicture.PICTURES:
		check(ResourceLoader.exists(DecorParts.ART + String(DecorPicture.PICTURES[id][0]) + ".jpg"), id + " has no picture")
	for film: String in DecorCards.TITLES:
		check(ResourceLoader.exists(DecorParts.ART + "cards_%s.jpg" % film), film + " has no lobby cards")
		check(FilmPrint.films().has(film), film + " is never shown here")
	_use(_hung("decor_picture", {"picture": "rules"}), "Read the rules")
	check(game.player.station != null, "nobody is reading")
	game.player.station.leave()


func test_stepping_along_the_cards_and_portraits() -> void:
	await start_game()
	var cards := _hung("decor_cards", {"film": "usher"}) as DecorCards
	_use(cards, "Look at the lobby cards")
	cards.look_at_item(3)
	cards.look_at_item(cards.looking + 1)
	equal(cards.looking, 0, "the card after the last")
	game.player.station.leave()
	var faces := _hung("decor_portraits", {"rise": 0.3}) as DecorPortraits
	equal(faces.items.size(), 3, "portraits")
	check(faces.items[2].at.y > faces.items[0].at.y + 0.5, "the portraits do not climb")


func test_the_loupe_and_the_crank() -> void:
	await start_game()
	for id: String in DecorCase.CARDS:
		_hung("decor_case", {"contents": id})
	var case := _hung("decor_case", {"contents": "loupe"}) as DecorCase
	equal(case.loupe.frame(), 1, "the frame under the loupe")
	_use(case, "Use the loupe")
	case.loupe.slide(Vector2(9, -9))
	equal(case.loupe.frame(), 12, "the frame in the far corner")
	game.player.station.leave()
	var camera := _hung("decor_case") as DecorCase
	var before := camera._crank.rotation.x
	camera.turn_crank()
	check(camera._crank.rotation.x > before, "the crank stayed put")


func test_the_board_and_the_clock() -> void:
	await start_game()
	var board := _hung("decor_board") as DecorBoard
	_use(board, "Change the letters")
	board.line = 4
	for letter: String in "Hi":
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = letter.unicode_at(0)
		board._on_pressed(key)
	equal(board.lines[4], "HI", "the letters")
	game.player.station.leave()
	var kept: Variant = JSON.parse_string(JSON.stringify(board.capture()))
	board.lines[4] = ""
	board.restore(kept)
	equal(board.lines[4], "HI", "the letters kept")
	var clock := _hung("decor_clock") as DecorClock
	clock.show_time(15, 30, 0)
	check(is_equal_approx(clock._hour.rotation.z, -TAU * 3.5 / 12.0), "the hour hand at half past three")
	check(is_equal_approx(absf(clock._minute.rotation.z), PI), "the minute hand at half past three")
