extends TestSuite
## The Merrow House's cellar: crypt, catacombs, furnace room and coal cellar.

const LEVEL := 65


func test_haunted_under_crypt() -> void:
	var tomb := await _go_to("UnderTombPip", Vector3(0, 0, 1.6)) as HauntedTomb
	if tomb == null:
		return
	var house := HauntedHouse.of(tomb)
	check(not tomb._flower.visible, "a flower before anybody rests")
	tomb._on_touched(game.player)
	check("found" in Captions.showing(tomb), "the tomb did not say what Pip wants")
	house.rest("pip")
	check(tomb._flower.visible and tomb._rest.visible, "no flower on a rested tomb")
	var other := _prop("UnderTombOdile") as HauntedTomb
	Hands.of(game.player).take(HauntedUnder.lily_to_hold())
	other._on_touched(game.player)
	check(other.has_lily and Hands.carried(other) == null, "the lily was not laid")
	var blank := _prop("UnderTombBlank") as HauntedBlankTomb
	for key: String in "Matt":
		blank.type(key)
	equal(blank._name.text, "MATT", "the name carved")
	blank._finish_it()
	check(blank.is_answered and not blank._answer.text.is_empty(), "nobody finished the stone")
	var saved: Variant = blank.capture()
	blank.type("\b")
	blank.restore(saved)
	equal(blank._name.text, "MATT", "the name after a visit")


func test_haunted_under_urns_and_bell() -> void:
	var urns := await _go_to("UnderUrns", Vector3(0, 0, 1.6)) as HauntedUrns
	if urns == null:
		return
	for note: int in [0, 4] + HauntedUrns.TUNE:
		urns.ring(note)
	await wait_until(func() -> bool: return urns.is_open, 3.0, "the loose stone")
	await get_tree().create_timer(2.8).timeout
	var deed := urns.get_node(^"Deed") as Document
	game.player.place(deed.global_position * Vector3(1, 0, 1) + urns.global_basis.z * 1.2 + Vector3.UP * (urns.global_position.y + 0.02), 0.0, 0.0)
	await physics_frames(3)
	await use(deed, "the deed")
	equal(game.player.station, deed, "reading")
	await press(&"leave")
	var coffin := _prop("UnderBellCoffin") as HauntedSafetyCoffin
	coffin.pull()
	coffin.pull()
	await wait_until(func() -> bool: return coffin.answers == 1, 6.0, "the answer")
	var offer := _prop("UnderOffer") as HauntedOfferTomb
	offer._slide(true, true)
	check(offer._well.visible and offer._throw.enabled, "nothing under the lid")


func test_haunted_under_mourner_moves_unseen() -> void:
	var stone := await _go_to("UnderMourner", Vector3(0, 0, 2.2)) as HauntedMourner
	if stone == null:
		return
	await look_at_point(stone.standing_at() + Vector3.UP * 1.4)
	for i: int in 4:
		stone._consider()
	equal([stone.stands, stone.pose], [-1, "weep"], "while watched")
	game.player.place(Vector3(5.0, Building.elevation(LEVEL) + 0.02, 9.6), -PI / 2.0, 0.0)
	await settle()
	for i: int in 12:
		stone._consider()
		await physics_frames(2)
	equal(stone.pose, "give", "pose after a long time unseen")
	var away := stone.standing_at().distance_to(game.player.global_position)
	check(away > 1.9 and away < 4.0, "she stands %.1f m away" % away)
	stone._on_taken(game.player)
	check(Hands.has(stone, HauntedUnder.LILY), "no lily in hand")
	stone._consider()
	equal(stone.stands, -1, "she did not go home")


func test_haunted_under_font() -> void:
	var font := await _go_to("UnderFont", Vector3(0, 0, 1.3)) as HauntedFont
	if font == null:
		return
	await settle()
	game.player.stepped.emit(2.6)
	equal(font.steps_heard, 1, "rings for a step")
	font._quiet = HauntedFont.STILL + 1.0
	await settle()
	check(font.stranger_steps > 0, "nobody else walks")
	game.player.stepped.emit(2.6)
	equal(font.stranger_steps, 0, "the other steps after ours")


func test_haunted_under_catacombs() -> void:
	var wall := await _go_to("UnderMazePush", Vector3(-1.2, 0, 0)) as HauntedPushWall
	if wall == null:
		return
	await look_at_point(wall.global_position + Vector3.UP * 1.3)
	await press(&"interact")
	check(wall.is_open, "the wall did not give")
	await get_tree().create_timer(3.4).timeout
	check(wall._slab.position.y < -2.2, "the wall is still up")
	var chalk := _prop("UnderMazeChalk") as HauntedChalk
	game.player.place(Vector3(-6.5, Building.elevation(LEVEL) + 0.02, -6.1), PI, 0.0)
	await settle()
	for i: int in 3:
		check(chalk.write(game.player), "no wall to write on")
	equal(chalk.marks.size(), 3, "marks")
	chalk._join_in()
	equal(chalk.marks.size(), 4, "marks after somebody joined in")
	check(chalk.marks[3].theirs and chalk.marks[3].text == "4", "their mark is not the next number")
	chalk.restore((chalk.capture() as Dictionary).duplicate(true))
	equal(chalk.marks.size(), 4, "marks remembered")
	var altar := _prop("UnderMazeAltar") as HauntedOffering
	Hands.of(game.player).take(chalk._stub())
	altar._on_used(game.player)
	equal(altar.holds, "ours", "the offering")
	altar._trade()
	altar._on_used(game.player)
	check(Hands.has(altar, HauntedUnder.LILY), "nothing given in return")
	var whispers := _prop("UnderMazeWhispers") as HauntedWhispers
	game.player.velocity = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	check(whispers.loudness < 0.05, "whispering while standing still")


func test_haunted_under_furnace() -> void:
	var boiler := await _go_to("UnderFireBoiler", Vector3(0, 0, 2.6)) as HauntedBoiler
	if boiler == null:
		return
	var heap := _prop("UnderFireScrap") as HauntedCoalHeap
	Hands.of(game.player).take(HauntedShovel.new(true))
	boiler._on_mouth_used(game.player)
	check(boiler.is_open, "the fire door is shut")
	boiler._set_draft(true)
	for i: int in 4:
		heap._on_used(game.player)
		equal(HauntedShovel.held_by(boiler).data.load, "coal", "on the shovel")
		boiler._on_mouth_used(game.player)
	check(boiler.coal > 4.5, "only %.1f coal" % boiler.coal)
	var news: Array = []
	HauntedHouse.of(boiler).news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	await wait_until(func() -> bool: return boiler.heat > 0.9, 12.0, "the heat")
	check(boiler._has_woken and &"heat" in news, "it slept through that")
	boiler.talk()
	boiler._open_valve(0)
	await wait_until(func() -> bool: return &"knock" in news, 6.0, "knocking upstairs")
	var washing := _prop("UnderFireWashing") as HauntedWashing
	check(washing.heat > 0.5, "the washing is cold")
	for i: int in 7:
		boiler._rake(game.player)
	equal(boiler._finds.filter(func(find: Node3D) -> bool: return find.visible).size(), 6, "things on the shelf")
	var lunch := _prop("UnderFireLunch") as HauntedLunch
	for i: int in 4:
		lunch._on_pail(game.player)
	equal(lunch.bites, 3, "bites")


func test_haunted_under_coal() -> void:
	var dig := await _go_to("UnderCoalDig", Vector3(0.2, 0, -1.2)) as HauntedDig
	if dig == null:
		return
	dig._on_dug(game.player)
	equal(dig.dug, 0, "dug by hand")
	Hands.of(game.player).take(HauntedShovel.new())
	for i: int in HauntedDig.SPADEFULS:
		dig._on_dug(game.player)
	dig.open()
	check(dig.has_node(^"Offer"), "nothing in the box")
	var mine := _prop("UnderCoalMine") as HauntedMine
	mine._on_touched(game.player)
	mine._change()
	check(mine.is_deep, "still paint")
	mine.push()
	await wait_until(func() -> bool: return mine.is_gone, 5.0, "the cart to go")
	mine._change()
	check(mine.is_loaded and not mine.is_gone, "the cart did not come back")
	var hatch := _prop("UnderCoalHatch") as HauntedCoalHatch
	hatch.set_open(true)
	await get_tree().create_timer(1.5).timeout
	check(hatch._sky.visible and hatch._sun.light_energy > 4.0, "no summer")
	hatch.set_open(false)
	var bird := _prop("UnderCoalCage") as HauntedCanary
	bird.wind()
	check(not bird.feels().is_finite(), "it is afraid of nothing")
	var lantern := HauntedLantern.new()
	Hands.of(game.player).take(lantern)
	lantern.turn(true)
	check(bird.feels().is_finite(), "it does not feel the spirit light")


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.find_child(id, true, false) as Node3D
	check(found != null, "no " + id)
	return found


## Loads the house and stands the player in front of something, facing it.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var prop := _prop(id)
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(LEVEL) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop
