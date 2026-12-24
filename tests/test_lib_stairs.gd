extends LibSuite
## The library's great stair and what stands around it.

const BOOTHS: Array[String] = ["StairsBooth1", "StairsBooth2", "StairsBooth3"]


func test_lib_stairs_every_recording_plays_and_stops_on_leaving() -> void:
	var heard := 0
	for name_of: String in BOOTHS:
		var booth := await enter(name_of) as LibStairsBooth
		booth.dial(-booth.chosen)
		equal(booth.recordings().size(), 6, "recordings in " + name_of)
		for i: int in 6:
			var about: Dictionary = booth.current()
			await stand(booth, Vector3(0, 0, 1.2))
			booth.station_here.use(game.player)
			await physics_frames(2)
			await key(KEY_E)
			check(booth.is_playing, "%s does not start" % about.id)
			check(booth.speaker().playing, "%s makes no sound" % about.id)
			check(absf(booth.speaker().stream.get_length() - float(about.seconds)) < 0.6, "%s is %.1f s long, not %.1f" % [about.id, booth.speaker().stream.get_length(), about.seconds])
			await press(&"leave")
			await physics_frames(2)
			check(not booth.is_playing and not booth.speaker().playing, "%s goes on after leaving" % about.id)
			heard += 1
			booth.dial(1)
	equal(heard, 18, "recordings")


func test_lib_stairs_words_come_in_order() -> void:
	var booth := await enter("StairsBooth2") as LibStairsBooth
	for list: String in ["old", "night", "page"]:
		booth.booth = list
		for about: Dictionary in booth.recordings():
			var last := -1.0
			for line: Array in about.lines:
				if String(line[1]).is_empty():
					continue
				check(float(line[0]) > last, "%s: '%s' comes too early" % [about.id, line[1]])
				last = line[0]
			check(last < float(about.seconds), "%s ends before its last line" % about.id)
			equal(LibStairsBooth.line_at(about, float(about.seconds)), (about.lines as Array).size() - 1, about.id + "'s last line")
	booth.booth = "night"


func test_lib_stairs_listening_is_stamped() -> void:
	var booth := await enter("StairsBooth3") as LibStairsBooth
	booth.station_here.use(game.player)
	booth.play()
	booth.time = 25.0
	await physics_frames(3)
	check(library().has_stamp("listened"), "no stamp")
	await press(&"leave")


func test_lib_stairs_the_unlisted_one_plays_once() -> void:
	var booth := await enter("StairsBooth1") as LibStairsBooth
	library().memory.erase("stairs_unlisted")
	booth.dial(6 - booth.chosen)
	booth.station_here.use(game.player)
	booth.play()
	check(booth.speaker().playing, "nothing plays")
	booth.time = 10.0
	booth.stop()
	booth.play()
	check(not booth.speaker().playing, "it plays again")
	await press(&"leave")
	booth.dial(1)
	equal(booth.chosen, 0, "after the last place")


func test_lib_stairs_curtain_draws() -> void:
	var booth := await enter("StairsBooth1") as LibStairsBooth
	prompted(booth, "Draw the curtain").use(game.player)
	check(booth.is_drawn, "not drawn")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(booth.capture()))
	prompted(booth, "Open the curtain").use(game.player)
	booth.restore(kept)
	check(booth.is_drawn, "not remembered")
	prompted(booth, "Open the curtain").use(game.player)


func test_lib_stairs_owls() -> void:
	var owl := await enter("StairsOwlSilence")
	await stand_on(0, 14, 6) # Out of the room.
	await stand(owl, Vector3(0, 0, 2.5))
	game.player.yaw = 0.0
	owl.turn_head()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(owl.capture()))
	var was: int = owl.turned
	owl.turn_head()
	check(owl.turned != was, "it looks the same way")
	owl.restore(kept)
	equal(owl.turned, was, "where it looked")
	var other := await enter("StairsOwlExceptions")
	await stand(other, Vector3(0, 0, 1.4))
	game.player.yaw = PI
	prompted(other, "Pat the owl").use(game.player)
	await wait_until(func() -> bool: return other.winks, 8.0, "a wink")


func test_lib_stairs_a_book_goes_to_camp_and_back() -> void:
	var crate := await enter("StairsCrate") as LibStairsCrate
	var id: String = LibBooks.all().keys()[0]
	await stand(crate, Vector3(0, 0, 1.0))
	Hands.of(game.player).take(LibVolume.make(id, crate))
	prompted(crate, "Look in").use(game.player)
	check(Hands.carried(crate) == null, "still in the hand")
	check(LibVolume.is_out(id, crate), "it is on its shelf already")
	check(library().has_stamp("posters"), "no stamp")
	game.player.yaw = PI
	crate.hurry()
	await wait_until(func() -> bool: return not LibVolume.is_out(id, crate), 5.0, "the book's return")
	Hands.of(game.player).take(LibVolume.make(id, crate))
	await physics_frames(3)
	check(Hands.carried(crate).has_node("CampStamp"), "no stamp in it")
	Hands.of(game.player).discard()


func test_lib_stairs_busts_turn() -> void:
	for who: String in ["Keller", "Lincoln", "Nobody", "Anonymous", "Reserved"]:
		var bust := await enter("StairsBust" + who, 1)
		prompted(bust, "Turn").use(game.player)
		var kept: Dictionary = JSON.parse_string(JSON.stringify(bust.capture()))
		equal(int(kept.steps), 1, who)
		bust.restore({"steps": 0.0})
		bust.restore(kept)
		equal(bust.steps, 1, who + " remembered")


func test_lib_stairs_things_found_in_books() -> void:
	var case := await enter("StairsFound", 1) as LibStairsFound
	var ticket := prompted(case, "Take the concert ticket")
	equal(ticket.collision_layer, 0, "reachable through the glass")
	prompted(case, "Lift the lid").use(game.player)
	check(ticket.collision_layer != 0, "out of reach with the lid up")
	ticket.use(game.player)
	check(Hands.has(case, "found:ticket"), "not in the hand")
	ticket.use(game.player)
	check(Hands.carried(case) == null, "not put back")
	prompted(case, "Take the letter").use(game.player)
	Hands.of(game.player).discard()
	await wait_until(func() -> bool: return prompted(case, "Take the letter") != null, 4.0, "the letter to come home")
	prompted(case, "Lower the lid").use(game.player)
	var look := prompted(case, "Look into")
	check(look.collision_layer != 0, "no looking through the lid")
	look.use(game.player)
	await key(KEY_D)
	await press(&"leave")


func test_lib_stairs_fountain_fills() -> void:
	var fountain := await enter("StairsFountain", 1)
	var cup := Held.new(&"cup", "Cup")
	cup.data["water"] = 0.0
	Hands.of(game.player).take(cup)
	prompted(fountain, "Drink").use(game.player)
	equal(cup.data.water, 1.0, "water")
	Hands.of(game.player).discard()
	await wait_until(func() -> bool: return not fountain.running, 5.0, "the water to stop")


func test_lib_stairs_climb() -> void:
	await enter("StairsTrim")
	await stand_on(0, 18.9, -3.6)
	game.player.yaw = PI / 2.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y > Building.elevation(28) + 4.3, 12.0, "the top of the stair")
	Input.action_release(&"forward")
