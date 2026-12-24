extends TestSuite
## Warden Pruitt's office and apartment on the security floor.


func test_security_warden_safe_opens_with_the_portraits() -> void:
	await _go(Vector3(-11.1, 0.02, -11.1))
	var safe := _prop("WardenSafe")
	# The numbers are the last years of the three who look at the safe, oldest first.
	var years: Array[int] = []
	var middle := safe.global_position
	for id: String in ["Hale", "Quarry", "Ashlorne", "Temperley", "Winterset"]:
		var portrait := _prop("WardenPortrait" + id)
		var who: Array = portrait.get(&"SITTERS")[int(portrait.get(&"sitter"))]
		var to_safe := (middle - portrait.global_position).dot(safe.global_basis.x)
		var looks := 1.0 if String(who[2]).contains("right") else -1.0
		if to_safe * looks > 0.0:
			years.append(int(String(who[1]).right(2)))
	years.sort()
	equal(years, safe.get(&"NUMBERS"), "the numbers on the wall")
	var station := safe.get_node(^"Station") as PropStation
	await use(station, "the dial")
	await press(&"right")
	equal(safe.get(&"number"), 1, "the dial")
	for number: int in [1, 2, 3]:
		_dial(safe, number)
	check(not safe.get(&"unlocked"), "any numbers open it")
	for number: int in years:
		_dial(safe, number)
	check(safe.get(&"unlocked"), "the right numbers do not open it")
	await wait_until(func() -> bool: return bool(safe.get(&"door_open")) and not station.in_use(), 4.0, "the door")
	await get_tree().create_timer(1.3).timeout
	var key := safe.get(&"_key").get_node(^"TakeKey") as Interactable
	await use(key, "the key in the safe")
	check(Hands.has(safe, "warden_bird_key"), "no key in hand")
	safe.call(&"restore", JSON.parse_string(JSON.stringify(safe.call(&"capture"))))
	check(safe.get(&"door_open"), "the safe forgot that it was open")
	# The key is the bird's.
	await _walk_to(Vector3(-18.2, 0.02, -6.1))
	var bird := _prop("WardenBird")
	await use(bird.get(&"_handle") as Interactable, "the bird")
	check(bird.get(&"is_singing") and bird.get(&"has_key"), "the bird is silent")
	check(Hands.carried(bird) == null, "the key is still in hand")


func test_security_warden_desk() -> void:
	await _go(Vector3(-15.55, 0.02, -8.0))
	var drawer := _prop("WardenDrawerLeft")
	(drawer.get(&"_handle") as Interactable).use(game.player)
	check(drawer.get(&"is_open") and (drawer.get(&"_paper") as Document).enabled, "the drawer")
	var typewriter := _prop("WardenTypewriter") as MuseumTypewriter
	await use(typewriter.get_node(^"Station") as PropStation, "the typewriter")
	for letter: String in "All is well.":
		typewriter.type(letter)
	typewriter.take_out()
	equal(typewriter.pages.size(), 1, "filed reports")
	await press(&"leave")
	(typewriter.get(&"_read") as Interactable).use(game.player)
	var page := game.player.station as Document
	check(page != null and str(page.data.pages).contains("All is well.") and str(page.data.pages).contains("NOTED"), "the report cannot be read")
	await press(&"leave")
	var machine := _prop("WardenDictation")
	(machine.get_node(^"Belt2") as Interactable).use(game.player)
	var voice := machine.get(&"_voice") as Voice
	equal(voice.line, "security_warden/memo_2a", "the memo")
	voice.said.emit(voice.line)
	equal(voice.line, "security_warden/memo_2b", "the rest of the memo")
	machine.call(&"stop")
	check(not voice.is_speaking() and not machine.is_processing(), "it still runs")


# At real speed: the stills are unpacked in the background.
func test_security_warden_model_and_screens() -> void:
	await _go(Vector3(-15.95, 0.02, 3.0))
	var net := SecurityNet.of(game)
	var model := _prop("WardenModel")
	var station := model.get_node(^"Station") as PropStation
	await use(station, "the model")
	var lit: Array = (model.get(&"lit") as Array).duplicate()
	var at: int = model.get(&"at")
	await press(&"right")
	check(int(model.get(&"at")) != at, "the same cell")
	for step: int in 30: # Past both passages, all the way round.
		await press(&"right")
	model.call(&"switch_light", 3)
	check((model.get(&"lit") as Array)[3] != lit[3], "the light did not change")
	var state: Dictionary = JSON.parse_string(JSON.stringify(model.call(&"capture")))
	model.call(&"switch_light", 3)
	model.call(&"restore", state)
	check((model.get(&"lit") as Array)[3] != lit[3], "the light was forgotten")
	var tier: int = net.cells[int(model.get(&"at"))].tier
	await press(&"extra")
	check(not net.tiers_on[tier], "the real tier is still on")
	net.switch_tier(tier, true)
	await press(&"leave")

	await wait_until(func() -> bool: return net.is_loaded, 60.0, "the stills")
	await _walk_to(Vector3(-17.9, 0.02, -13.3))
	var screens := _prop("WardenScreens")
	station = screens.get_node(^"Station") as PropStation
	await use(station, "the private screens")
	var chosen: int = screens.get(&"chosen")
	equal(net.now_watching, chosen, "the camera on the middle screen")
	await press(&"right")
	equal(net.now_watching, chosen + 1, "the next camera")
	await press(&"forward")
	check(net.cameras[net.now_watching].floor != net.cameras[chosen].floor, "the same floor")
	var view := screens.get(&"_view") as SecurityView
	check(view.visible and view.picture.has_signal_now(), "no picture")
	chosen = screens.get(&"chosen")
	await press(&"leave")
	equal(net.now_watching, -1, "still watching")
	check(not view.visible and not screens.is_processing(), "the screens still work with nobody there")
	state = {"key": screens.call(&"capture")}
	screens.call(&"choose", 0)
	screens.call(&"restore", (JSON.parse_string(JSON.stringify(state)) as Dictionary).key)
	equal(screens.get(&"chosen"), chosen, "the camera after loading")


# At real speed: the opponent thinks in the background.
func test_security_warden_postal_chess() -> void:
	await _go(Vector3(-17.8, 0.02, -2.6))
	var table := _prop("WardenChess")
	table.set(&"post_time", 0.2)
	var rules := table.get(&"rules") as ChessRules
	check(rules.white and rules.ending().is_empty(), "it should be white's move")
	equal(rules.squares[LETTERS_C5], -ChessRules.PAWN, "the last card's move")
	game.player.yaw = PI / 2.0 # Looking at the board
	await table.call(&"play_white", Vector2i(11, 35 - 8)) # An illegal try changes nothing.
	table.call(&"play_white", rules.moves()[0])
	await wait_until(func() -> bool: return bool(table.call(&"is_waiting")) and not rules.white, 5.0, "the card to go")
	await look_at_point(table.global_position + Vector3.UP * 0.7)
	await get_tree().create_timer(0.6).timeout
	check(not rules.white, "the answer came while somebody looked")
	var state: Variant = JSON.parse_string(JSON.stringify(table.call(&"capture")))
	table.call(&"restore", state)
	rules = table.get(&"rules") as ChessRules
	check(table.call(&"is_waiting"), "the post was forgotten")
	game.player.yaw += PI
	await wait_until(func() -> bool: return rules.white and not table.get(&"_busy"), 25.0, "the answer")
	check(str((table.get_node(^"Newest") as Document).data.pages).contains("15."), "no card about the move")


func test_security_warden_rooms() -> void:
	await _go(Vector3(-15.0, 0.02, -13.4))
	var cabinet := _prop("WardenCabinet")
	await use(cabinet.get_node(^"Thing4") as Interactable, "the pocket oracle")
	check(Captions.showing(cabinet).begins_with("The oracle says"), "the oracle is silent")
	for i: int in 8:
		cabinet.call(&"play", i)
	await _walk_to(Vector3(-13.75, 0.02, -7.15))
	var tubes := _prop("WardenTubes")
	await use(tubes.get_node(^"Tube4") as Interactable, "the tube to the kitchen")
	var voice := tubes.get(&"_voice") as Voice
	await wait_until(func() -> bool: return voice.line == "security_warden/tube_other_1", 5.0, "an answer")
	await _walk_to(Vector3(-15.9, 0.02, 13.3))
	var wardrobe := _prop("WardenWardrobe")
	await use((wardrobe.get(&"_knobs") as Array)[0] as Interactable, "the wardrobe")
	check(wardrobe.get(&"is_open"), "the wardrobe is shut")
	var supper := _prop("WardenSupper")
	(supper.get(&"_cover").get_node(^"Lift") as Interactable).use(game.player)
	for i: int in 4:
		supper.call(&"_bite")
	equal(supper.get(&"bites"), 3, "bites")
	supper.call(&"restore", JSON.parse_string(JSON.stringify(supper.call(&"capture"))))
	equal(supper.get(&"bites"), 3, "bites after loading")
	supper.call(&"_lift", false)
	supper.call(&"_lift", true)
	equal(supper.get(&"bites"), 3, "bites after covering the plate")
	var decanter := _prop("WardenSideboard")
	for i: int in 13:
		decanter.call(&"_use")
	equal(decanter.get(&"left"), 6, "the decanter is full again")
	var box := _prop("WardenMusicBox")
	(box.get(&"_handle") as Interactable).use(game.player)
	check((box.get(&"_tune") as AudioStreamPlayer3D).playing, "no music")
	(box.get(&"_handle") as Interactable).use(game.player)
	check(not box.is_processing(), "the music box still runs")
	var bed := _prop("WardenBed").get_node(^"Station") as PropStation
	bed.use(game.player)
	await wait_until(func() -> bool: return bool(bed.get(&"_armed")), 2.0, "the button")
	await press(&"fire")
	await wait_until(func() -> bool: return int(_prop("WardenBed").get(&"naps")) == 1, 6.0, "a dream")
	await press(&"leave")


const LETTERS_C5 := 34


func _dial(safe: Prop, number: int) -> void:
	safe.call(&"turn", number - int(safe.get(&"number")))
	safe.call(&"set_number")


## Once the eyes are back from whatever was used last.
func _walk_to(at: Vector3) -> void:
	await get_tree().create_timer(0.9).timeout
	game.player.place(_floor(at))
	await settle()


func _go(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(50)
	game.elevator.place_at(50)
	game.player.place(_floor(at))
	await settle()


func _floor(at: Vector3) -> Vector3:
	return game.floors.floor_root.global_transform * (at + Vector3.UP * Building.lift("security", 3))


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop
