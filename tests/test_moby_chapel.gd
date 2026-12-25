extends MobySuite
## The Whaleman's Chapel, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _type(station: PropStation, key: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = unicode
	event.pressed = true
	station.pressed.emit(event)


func _look_away(from: Vector3) -> void:
	var player := game.player
	var way := player.global_position - from
	player.place(player.global_position, atan2(-way.x, -way.z), 0.0)


func test_chapel_pulpit() -> void:
	var pulpit := await enter("ChapelPulpit", 2) as MobyChapelPulpit
	var player := game.player
	await stand(pulpit, Vector3(-1.9, 0, 0.6))
	await use(_find(pulpit, "Climb the ladder"), "the ladder")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.station == null, 9.0, "the climb")
	Input.action_release(&"forward")
	await physics_frames(20)
	check(pulpit.is_inside(player), "the climb ended outside the pulpit, at %s" % pulpit.to_local(player.global_position))
	check(player.is_on_floor(), "there is no floor in the pulpit")
	for i: int in MobyChapelPulpit.HAULS:
		await use(_find(pulpit, "Drag"), "pull %d from %s" % [i, pulpit.to_local(player.camera.global_position)])
	equal(pulpit.hauled, MobyChapelPulpit.HAULS, "pulls")
	check(not pulpit._climb.enabled, "the ladder can still be climbed from below")
	# From here the book and the sermon are in reach.
	var bible := await enter("ChapelBible", 2) as MobyChapelBible
	var reading := bible.get_node(^"Station") as PropStation
	await look_at_point(bible.global_position) # The station's own place is below. See the script.
	equal(player.target, reading, "looking at the Bible")
	await press(&"interact")
	await press(&"right")
	await get_tree().create_timer(1.0).timeout
	equal(bible.opening, 2, "the leaf turned")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout # The eyes go back to where they were.
	await physics_frames(3)
	await use(_find(pulpit, "Preach"), "the notes")
	check(Captions.is_asking(player), "the parts were not offered")
	pulpit.service.start(2)
	await wait_until(func() -> bool: return pulpit.service._voice.is_speaking(), 3.0, "the sermon to begin")
	await use(_find(pulpit, "Let the ladder down"), "the ladder")
	await get_tree().create_timer(0.7).timeout
	await use(_find(pulpit, "Climb down"), "the way down")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return player.station == null, 9.0, "the climb down")
	Input.action_release(&"back")
	await physics_frames(10)
	check(absf(player.global_position.y - pulpit.global_position.y) < 0.2, "not back on the floor")
	check(pulpit.service.is_on(), "climbing down stopped the sermon")


func test_chapel_pulpit_is_never_shut() -> void:
	var pulpit := await enter("ChapelPulpit", 2) as MobyChapelPulpit
	await stand(pulpit, MobyChapelPulpit.INSIDE)
	for i: int in MobyChapelPulpit.HAULS:
		pulpit._pull()
	await stand_on(2, 6.0, -10.0)
	await wait_until(func() -> bool: return pulpit.hauled == 0, 4.0, "the ladder to be let down again")
	pulpit.restore({"heard": ["text"]})
	check(pulpit.service.heard.has("text"), "what was heard was not kept")


func test_chapel_sermon() -> void:
	var pulpit := await enter("ChapelPulpit", 2) as MobyChapelPulpit
	var service := pulpit.service
	var pews := await enter("ChapelPews", 2) as MobyChapelPews
	await stand(pews, Vector3(0, 0, 0.2))
	# From a pew's card, by its number.
	var cards := pews.find_children("*", "Interactable", true, false).filter(func(each: Interactable) -> bool: return each.prompt.contains("order of service"))
	equal(cards.size(), 16, "cards")
	(cards[0] as Interactable).use(game.player)
	await physics_frames(2)
	var key := InputEventKey.new()
	key.keycode = KEY_3
	key.physical_keycode = KEY_3
	key.pressed = true
	Input.parse_input_event(key)
	await wait_until(func() -> bool: return service.is_given("text"), 2.0, "the text to be chosen")
	await wait_until(func() -> bool: return service._voice.is_speaking() and not Captions.showing(game.player).is_empty(), 3.0, "a voice and a subtitle")
	# The storm rises, and the windows shake.
	service.start(6)
	service.line = 6
	await wait_until(func() -> bool: return service.storm > 0.3, 12.0, "the storm to rise")
	check(service._wind.playing, "no wind")
	# Whoever goes out ends it, and it can be taken up again.
	await stand_on(2, 10.5, -8.8)
	await wait_until(func() -> bool: return not service.is_on(), 7.0, "the sermon to end in an empty chapel")
	var stopped := int(service._resume.line)
	check(stopped >= 6, "it forgot its place")
	await stand(pews, Vector3(0, 0, 0.2))
	service.start(6)
	equal(service.line, stopped, "taken up where it was")
	# Its end is written in the log.
	service.start(8)
	service.line = (service.parts()[8].lines as Array).size()
	var ended := [false]
	service.over.connect(func() -> void: ended[0] = true)
	await wait_until(func() -> bool: return ended[0], 4.0, "the end")
	check(ship().has_logged("sermon"), "the sermon is not in the log")


func test_chapel_words_are_the_book_s() -> void:
	var book := FileAccess.get_file_as_string("res://data/moby_dick/book.json")
	book = _plain(book.replace("\\n", " "))
	var lines: Dictionary = Building.read_json("res://data/voices/moby_chapel.json")
	var checked := 0
	for id: String in lines.lines if lines.has("lines") else lines:
		var line: Variant = (lines.lines if lines.has("lines") else lines)[id]
		if line is Dictionary and (line as Dictionary).has("text"):
			checked += 1
			check(book.contains(_plain(line.text)), "not in the book: " + str(line.text))
	check(checked >= 60, "only %d lines were found" % checked)
	for verse: Array in MobyChapelService.service().hymn:
		for line: String in verse:
			check(book.contains(_plain(line)), "not in the hymn: " + line)


## Only the letters.
func _plain(text: String) -> String:
	var letters := RegEx.create_from_string("[^a-z]+")
	return letters.sub(text.to_lower(), "", true)


func test_chapel_pews() -> void:
	var pews := await enter("ChapelPews", 2) as MobyChapelPews
	var player := game.player
	await stand(pews, Vector3(0, 0, -pews.pitch + 0.27))
	var door := pews._doors[2]
	await use(door, "a pew's door")
	check(pews.open.has(2), "the door did not open")
	await get_tree().create_timer(0.8).timeout
	# In at the door, and along to the bench.
	player.place(player.global_position, pews.global_rotation.y + PI / 2.0, 0.0)
	Input.action_press(&"forward")
	await get_tree().create_timer(1.0).timeout
	Input.action_release(&"forward")
	check(pews.to_local(player.global_position).x < -pews.half - 0.4, "could not walk in, only to %s" % pews.to_local(player.global_position))
	var pew := await enter("ChapelBenchesN", 2)
	var seat := pew.find_children("*", "Seat", true, false)[9] as Seat # The second pew, by the aisle
	seat.use(player)
	await get_tree().create_timer(0.6).timeout
	check(player.seat == seat, "could not sit")
	await press(&"back")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return player.seat == null, 1.5, "standing up")
	Input.action_release(&"back")
	check(not pews._knees[2].enabled, "kneeling on a board that is up")
	pews._board_handles[2].use(player)
	check(pews.down.has(2) and pews._knees[2].enabled, "the board did not come down")
	pews._knees[2].use(player)
	await physics_frames(3)
	check(player.seat == pews._knees[2], "could not kneel")
	player.stand()
	var kept: Variant = pews.capture()
	pews.set_door(2, false, true)
	pews.set_board(2, false, true)
	pews.restore(kept)
	check(pews.open.has(2) and pews.down.has(2), "the pews were not remembered")


func test_chapel_tablets() -> void:
	var blank := await enter("ChapelTabletBlank", 2) as MobyChapelBlankTablet
	await stand(blank, Vector3(0, -2.06, 1.1))
	await use(blank.reading, "the new tablet")
	for letter: String in ["Q", "u", "e", "e"]:
		_type(blank.reading, OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	equal(blank.drawn, "QUEE", "in pencil")
	_type(blank.reading, KEY_BACKSPACE)
	_type(blank.reading, KEY_ENTER)
	await wait_until(func() -> bool: return blank.carved == "QUE" and not blank._cutting, 4.0, "the name to be cut")
	equal(blank.capture(), "QUE", "kept")
	_type(blank.reading, KEY_BACKSPACE)
	equal(blank.carved, "", "filled in again")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout # The eyes go back to where they were.
	var talbot := await enter("ChapelTabletTalbot", 2) as MobyChapelTablet
	await stand(talbot, Vector3(0, -2.06, 1.1))
	await use(talbot.reading, "John Talbot's tablet")


func test_chapel_organ() -> void:
	var organ := await enter("ChapelOrgan", 3) as MobyChapelOrgan
	var player := game.player
	await stand(organ, Vector3(0.75, 0, 0.8))
	await use(organ._station, "the organ")
	await get_tree().create_timer(0.5).timeout
	_type(organ._station, KEY_Q)
	check(organ._down.size() == 1, "Q plays nothing")
	var note: int = organ._down.keys()[0]
	Input.action_press(&"fire") # Space, the way the station hears it, is read from the keyboard, so pump by hand
	Input.action_release(&"fire")
	organ.pump()
	await get_tree().create_timer(0.3).timeout
	check(organ.wind > 0.2, "no wind in the bellows")
	check(organ.is_sounding(note), "the key does not sound")
	organ.draw_stop(0, true)
	check(organ.drawn[0], "the stop did not come out")
	await wait_until(func() -> bool: return organ.wind < 0.1, 20.0, "the wind to run out")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout # The eyes go back to where they were.
	await physics_frames(3)
	check(player.station == null and organ._down.is_empty(), "a key is still down")
	# The hymn follows the board downstairs.
	var board := await enter("ChapelBoard", 2) as MobyChapelBoard
	board.put(0, "1")
	board.put(1, "0")
	board.put(2, "0")
	equal(board.number(0), 100, "the board's first number")
	organ._on_hymn_book()
	equal(organ._playing, "hundredth", "the tune")
	# The keys follow the recording, which plays in real time however fast the game's clock runs.
	await wait_until(func() -> bool: return organ._record.get_playback_position() >= 1.5, 90.0, "the recording to play")
	await settle()
	check(not organ._down.is_empty(), "the keys do not move by themselves")
	organ._on_hymn_book()
	check(not organ.is_playing(), "it cannot be stopped")
	board.put(2, "9")
	organ._on_hymn_book()
	check(not organ.is_playing(), "it knows 109")


func test_chapel_board() -> void:
	var board := await enter("ChapelBoard", 2) as MobyChapelBoard
	await stand(board, Vector3(0.5, -2.05, 0.9))
	await use(board._station, "the number board")
	_type(board._station, KEY_4)
	_type(board._station, KEY_2)
	check(board.numbers.begins_with("42"), "the cards read " + board.numbers)
	var kept: Variant = board.capture()
	board.restore("111111111")
	board.restore(kept)
	check(board.numbers.begins_with("42"), "the numbers were not remembered")


func test_chapel_bell_and_ship() -> void:
	var rope := await enter("ChapelRope", 3) as MobyChapelBellRope
	var model := await enter("ChapelShip", 2) as MobyChapelModelShip
	await stand(rope, Vector3(0.7, 0, -0.2))
	var heard: Array[String] = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rang":
			heard.append(str(about.get("bell"))))
	await use(_find(rope, "Ring"), "the rope")
	await wait_until(func() -> bool: return not heard.is_empty(), 2.0, "the news")
	equal(heard, ["chapel"] as Array[String], "the bell")
	await stand_on(3, 1.05, -7.15)
	await use(_find(model, "sailing"), "the ship from the gallery")
	await get_tree().create_timer(0.5).timeout
	check(model._swing.length() > 0.01, "the ship hangs still")


func test_chapel_small_things() -> void:
	var box := await enter("ChapelBox", 2) as MobyChapelBox
	var player := game.player
	await stand(box, Vector3(0, 0, 0.9))
	await use(_find(box, "cent"), "the slot")
	equal(box.given, 1, "given")
	var basket := await enter("ChapelBasket", 2) as MobyChapelBasket
	await stand(basket, Vector3(0, -0.75, 0.9))
	await use(_find(basket, "mitten"), "the basket")
	check(Hands.has(player, "moby_chapel_mitten"), "no mitten")
	var held := Hands.carried(player)
	held.on_use.call(player)
	equal(held.verb, "Take it off", "worn")
	await use(_find(basket, "mitten"), "putting it back")
	equal(basket.taken, 0, "back in the basket")
	var stove := await enter("ChapelStove", 2) as MobyChapelStove
	await stand(stove, Vector3(0.2, 0, 1.3))
	await use(stove._door, "the stove's door")
	check(stove.is_open, "the stove is shut")
	var before := stove.fuel
	await use(stove._add, "the wood")
	check(stove.fuel > before, "no log went in")
	var lamp := await enter("ChapelPulpitLamp", 2) as MobyChapelLamp
	lamp.set_lit(false)
	check(not lamp._light.visible, "still bright")
	lamp.restore(true)
	check(lamp.lit, "not remembered")
	var coat := await enter("ChapelCoat", 2)
	await stand(coat, Vector3(0, 0, 1.0))
	await use(_find(coat, "coat"), "the coat")
	await use(_find(coat, "hat"), "the hat")
	var cupboard := await enter("ChapelCupboard", 3) as MobyChapelCupboard
	await stand(cupboard, Vector3(0.1, 0, 1.2))
	await use(_find(cupboard, "small door"), "the small door")
	await get_tree().create_timer(0.8).timeout
	check(cupboard.is_open, "the small door is shut")
	var rules := (await enter("ChapelSextonRules", 3)).get_node(^"Document") as Document
	await use(rules, "the sexton's rules")
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout # The eyes go back to where they were.


func test_chapel_painting() -> void:
	var painting := await enter("ChapelPainting", 2) as MobyChapelPainting
	var player := game.player
	await stand_on(2, 2.0, -11.0)
	await look_at_point(painting.global_position)
	painting._since = MobyChapelPainting.REST + 10.0
	await get_tree().create_timer(2.5).timeout
	equal(painting.place, 0, "it moved while it was watched")
	player.place(player.global_position, -PI / 2.0, 0.0) # East, away from it
	await wait_until(func() -> bool: return painting.place == 1, 4.0, "something white")
	painting.restore(3)
	equal(painting.capture(), 3, "remembered")
	var prints := await enter("ChapelPrints", 2) as MobyChapelPrints
	prints._wait.start()
	await stand_on(2, 0.0, -11.0)
	player.place(player.global_position, PI / 2.0, 0.0)
	await wait_until(func() -> bool: return prints.gone, 4.0, "the prints going out")
