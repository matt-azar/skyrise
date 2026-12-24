extends MobySuite
## The wharf, the lane, the Try Pots and the owners' counting house on level 55.


func _find(prop: Node, prompt: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Area3D", true, false):
		if thing is Interactable and (thing as Interactable).prompt.begins_with(prompt):
			return thing as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, prompt])
	return null


## Looks straight at something from a place on the storey, and uses it.
func _use(prop: Node, prompt: String, x: float, z: float) -> void:
	await stand_on(2, x, z)
	var thing := _find(prop, prompt)
	if thing != null:
		await use(thing, prompt)


func _forget(area: String) -> void:
	for id: Variant in ship().memory.keys():
		if String(id).begins_with(area):
			ship().memory.erase(id)


func _type(text: String) -> void:
	for i: int in text.length():
		var key := InputEventKey.new()
		key.unicode = text.unicode_at(i)
		key.keycode = OS.find_keycode_from_string(text[i].to_upper())
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.unicode = int(code) if code >= KEY_0 and code <= KEY_9 else 0
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Talks until the station ends or `until` is true, always giving the same answer.
func _talk(talk: MobyTownTalk, pick: Key, until: Callable) -> void:
	for i: int in 60:
		if until.call():
			return
		if not talk.line().is_empty():
			await press(&"interact")
		elif not talk.answers.is_empty():
			await _key(pick if talk.answers.size() > 1 else KEY_1)
		await physics_frames(2)
	check(false, "the talk never came to an end, at step \"%s\"" % talk.step)


func test_moby_town_snowball_at_the_signs() -> void:
	var sign := await enter("TownSpouterSign", 2) as MobyTownSign
	await _use(await enter("TownSnowballs"), "Make snowballs", 6.4, 3.2)
	check(Hands.has(game.player, "snowball"), "no snowballs in hand")
	await stand_on(2, -8.4, 2.2)
	await look_at_point(sign.to_global(Vector3(0, -0.2, 0.55)))
	await press(&"use_held")
	await wait_until(func() -> bool: return sign.swing() > 1.0, 3.0, "the inn's sign to swing")
	equal(int(Hands.carried(game.player).data["left"]), 2, "snowballs left")
	var pots := await enter("TownPotsSign") as MobyTownSign
	await stand_on(2, 9.2, -6.0)
	await look_at_point(pots.to_global(Vector3(0, -0.3, 0.42)))
	await press(&"use_held")
	await wait_until(func() -> bool: return pots.swing() > 1.0, 3.0, "a pot to swing")
	await press(&"use_held")
	check(not Hands.has(game.player, "snowball"), "a fourth snowball")


func test_moby_town_snow_whale() -> void:
	var whale := await enter("TownSnowWhale", 2) as MobyTownSnowWhale
	await stand_on(2, 17.0, 2.3)
	await look_at_point(whale.global_position)
	check(not whale.stir(), "it moved while it was watched")
	await _use(whale, "Look it in the eye", 16.5, 2.4)
	await stand_on(2, 10.0, -8.0)
	for i: int in 3:
		check(whale.stir(), "it did not move alone, at step %d" % i)
	equal(whale.made, 0, "what is left of it")
	check(not whale.stir(), "it moved after it had gone")
	var kept: Variant = whale.capture()
	for i: int in MobyTownSnowWhale.PARTS:
		await _use(whale, "Make a whale" if i == 0 else "Pat on", 17.1, 2.5)
	equal(whale.made, MobyTownSnowWhale.PARTS, "the new whale")
	equal(whale.step, 0, "where the new whale lies")
	whale.restore(kept)
	equal(whale.step, 3, "the whale remembered as gone")


func test_moby_town_clam_or_cod() -> void:
	var bowls := await enter("TownBowls", 2)
	var hearth := await enter("TownHearth")
	_forget("town_")
	await _use(hearth, "Ladle out clam", 15.4, -13.2)
	check(Hands.carried(game.player) == null, "chowder without a bowl")
	for kind: String in ["clam", "cod"]:
		await _use(bowls, "Take a bowl", 14.35, -10.5)
		check(Hands.has(game.player, MobyTownBowls.BOWL), "no bowl")
		await _use(hearth, "Ladle out " + kind, 15.4 if kind == "clam" else 16.6, -13.2)
		var bowl := Hands.carried(game.player)
		equal(int(bowl.data["left"]), MobyTownBowls.BITES, "a full bowl of " + kind)
		await _use(hearth, "Ladle out clam", 15.4, -13.2)
		equal(String(bowl.data["kind"]), kind, "a full bowl was filled again")
		check(not ship().has_logged("chowder"), "logged before both were eaten")
		for i: int in MobyTownBowls.BITES:
			await press(&"use_held")
			await physics_frames(2)
		equal(int(bowl.data["left"]), 0, "spoonfuls left")
		await _use(bowls, "Give back", 14.35, -10.5)
		check(Hands.carried(game.player) == null, "the bowl was not given back")
	check(ship().has_logged("chowder"), "both chowders are not in the log")


func test_moby_town_recipe() -> void:
	var table := await enter("TownPrepTable", 2) as MobyTownRecipe
	await _use(table, "Put in the clams", 18.6, -13.3)
	for i: int in MobyTownRecipe.BLOWS:
		await _use(table, "Pound", 18.6, -13.2)
		await physics_frames(15)
	await _use(table, "Pepper", 18.6, -13.3)
	await _use(table, "Put in the butter", 18.6, -13.3)
	equal(table.added.size(), 4, "things in the crock")
	await _use(table, "Cut up", 18.6, -13.3)
	await wait_until(func() -> bool: return table.made_times == 1, 8.0, "the chowder to go to the fire")
	equal(table.added.size(), 0, "things left in the crock")


func test_moby_town_articles() -> void:
	var desk := await enter("TownDesk", 2) as MobyTownArticles
	_forget("articles")
	await _use(desk, "Sign on", 16.0, 0.1)
	await wait_until(func() -> bool: return desk.station_here.in_use(), 2.0, "the desk")
	await _talk(desk.talk, KEY_1, func() -> bool: return desk.writing == "name")
	await _type("Ada")
	await _key(KEY_BACKSPACE)
	await _type("ams")
	equal(desk.typed, "Adams", "the name typed")
	await _key(KEY_ENTER)
	equal(ship().memory.get("articles_name"), "Adams", "the name on the articles")
	equal(int(ship().memory.get("articles_lay")), 300, "the lay Peleg gave")
	await wait_until(func() -> bool: return ship().has_logged("articles"), 6.0, "the log")
	await _talk(desk.talk, KEY_1, func() -> bool: return not desk.station_here.in_use())
	# A mark, for the long lay
	_forget("articles")
	await physics_frames(30)
	await _use(desk, "Sign on", 16.0, 0.1)
	desk.talk.go("take")
	await _talk(desk.talk, KEY_1, func() -> bool: return desk.talk.step == "pens" and not desk.talk.answers.is_empty())
	await _key(KEY_2)
	equal(desk.writing, "mark", "making a mark")
	await _key(KEY_2)
	equal(ship().memory.get("articles_name"), "mark:1", "the mark on the articles")
	equal(int(ship().memory.get("articles_lay")), 777, "the lay for a man who asks for it")
	desk.station_here.leave()


func test_moby_town_elijah() -> void:
	var board := await enter("TownElijah", 2) as MobyTownElijah
	_forget("town_elijah")
	Pequod.enter(ship(), "articles")
	await _use(board, "Answer the voice", 6.5, 2.75)
	await wait_until(func() -> bool: return board.station_here.in_use(), 2.0, "the board")
	await _talk(board.talk, KEY_1, func() -> bool: return not board.station_here.in_use())
	check(ship().memory.has("town_elijah"), "he does not remember")


func test_moby_town_mail() -> void:
	var rack := await enter("TownMail", 2) as MobyTownMail
	rack.restore(0)
	await _use(rack, "Sort the letters", 13.75, -1.4)
	await wait_until(func() -> bool: return rack.station_here.in_use(), 2.0, "the rack")
	var first := rack.wanted()
	while rack.chosen == first:
		await press(&"right")
	await press(&"fire")
	await wait_until(func() -> bool: return rack.misses == 1, 4.0, "a letter to come back")
	equal(rack.sorted_out, 0, "letters sorted after a wrong bag")
	for i: int in 10:
		if rack.chosen / 5 != rack.wanted() / 5:
			await press(&"back")
		while rack.chosen != rack.wanted():
			await press(&"right")
			if rack.chosen / 5 != rack.wanted() / 5:
				await press(&"back")
		await press(&"fire")
		await wait_until(func() -> bool: return rack.sorted_out == i + 1, 4.0, "letter %d" % i)
	await wait_until(func() -> bool: return ship().has_logged("gam"), 3.0, "the log")
	await wait_until(func() -> bool: return not rack.station_here.in_use(), 5.0, "the end of the mail")
	equal(rack.capture(), 10, "letters remembered")


func test_moby_town_barrow() -> void:
	var barrow := await enter("TownBarrow", 2) as MobyTownBarrow
	var from := barrow.global_position
	await stand(barrow, Vector3(0, 0, -1.35))
	await use(_find(barrow, "Push"), "the handles")
	equal(barrow.mode, "push", "how it goes")
	Input.action_press(&"forward")
	await physics_frames(50)
	Input.action_release(&"forward")
	check(barrow.global_position.distance_to(from) > 0.8, "it went %.2f m" % barrow.global_position.distance_to(from))
	await stand_on(2, 0.0, 3.0)
	game.player.yaw = PI / 2.0
	await physics_frames(40)
	await use(_find(barrow, "Set it down"), "the handles again")
	equal(barrow.mode, "", "set down")
	await stand(barrow, Vector3(0, 0, 1.4))
	await use(_find(barrow, "Shoulder"), "the wheel")
	equal(barrow.mode, "shoulder", "how it goes now")
	await stand_on(2, 2.0, 3.1)
	game.player.yaw = PI / 2.0
	await physics_frames(10)
	check(barrow.global_position.y > game.player.global_position.y + 1.2, "it is not on the shoulders")
	await use(_find(barrow, "Set it down"), "the barrow overhead")
	equal(barrow.mode, "", "set down from the shoulders")
	check(absf(barrow.global_position.y - game.player.global_position.y) < 0.1, "it hangs in the air")


func test_moby_town_barrow_stays_ashore() -> void:
	var barrow := await enter("TownBarrow", 2) as MobyTownBarrow
	var home := barrow.position
	await stand(barrow, Vector3(0, 0, -1.35))
	await use(_find(barrow, "Push"), "the handles")
	await stand_on(1, 0.0, -5.0)
	await physics_frames(10)
	equal(barrow.mode, "", "pushed off the wharf")
	check(barrow.position.distance_to(home) < 0.05, "it did not go back")


func test_moby_town_crane() -> void:
	var crane := await enter("TownCrane", 2) as MobyTownCrane
	await _use(crane, "Work the crane", -15.2, 2.4)
	await wait_until(func() -> bool: return crane.station_here.in_use(), 2.0, "the crane")
	await physics_frames(20)
	Input.action_press(&"right")
	await physics_frames(240)
	Input.action_release(&"right")
	check(crane.lowest(crane.angle) == 0.0, "a cask on the planks went through the rail")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return crane.height > MobyTownCrane.CLEAR, 6.0, "the cask to rise")
	Input.action_release(&"forward")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return crane.lowest(crane.angle) == MobyTownCrane.LOWEST, 8.0, "the arm to reach over the water")
	await physics_frames(40)
	Input.action_release(&"right")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return crane.height <= MobyTownCrane.LOWEST + 0.01, 9.0, "the cask to reach the water")
	Input.action_release(&"back")
	var kept: Variant = crane.capture()
	crane.restore([deg_to_rad(-100.0), 0.0])
	crane.restore(kept)
	check(crane.height < -1.0, "the crane forgot")
	crane.station_here.leave()


func test_moby_town_pump_and_organ() -> void:
	var pump := await enter("TownPump", 2) as MobyTownPump
	for i: int in MobyTownPump.PRIME:
		check(not pump.is_running(), "water after %d strokes" % i)
		await _use(pump, "Work the pump", 5.2, 2.7)
		await physics_frames(40)
	check(pump.is_running(), "no water")
	var organ := await enter("TownOrgan") as MobyTownOrgan
	await _use(organ, "Turn the crank", -2.85, 2.9)
	await wait_until(func() -> bool: return organ.station_here.in_use(), 2.0, "the organ")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return organ.speed > 0.9, 3.0, "the organ to play")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return organ.speed == 0.0, 3.0, "the organ to stop")
	organ.station_here.leave()


func test_moby_town_owners_things() -> void:
	var safe := await enter("TownSafe", 2) as MobyTownSafe
	await _use(safe, "Open the safe", 18.9, -1.5)
	check(safe.is_open, "the safe is shut")
	await physics_frames(60)
	await _use(safe, "Count the money", 19.3, -1.45)
	safe.restore(false)
	safe.restore(true)
	check(safe.is_open, "the safe forgot")
	var press_here := await enter("TownPress") as MobyTownPress
	await _use(press_here, "Copy the letter", 14.3, -0.1)
	await wait_until(func() -> bool: return press_here.copies == 1, 5.0, "a copy")
	var globe := await enter("TownGlobe") as MobyTownGlobe
	await _use(globe, "Spin the globe", 13.3, 0.4)
	check(globe.speed > 5.0, "the globe did not turn")
	await wait_until(func() -> bool: return globe.speed == 0.0, 25.0, "the globe to stop")
	var lamp := await enter("TownDeskLamp") as MobyTownLamp
	await _use(lamp, "Snuff", 16.3, 0.0)
	check(not lamp.on, "the lamp still burns")
	await _use(lamp, "Light the lamp", 16.3, 0.0)
	check(lamp.on, "the lamp is out")


func test_moby_town_small_things() -> void:
	var ice := await enter("TownIcicle", 2)
	await _use(ice, "Break off", -13.45, 2.5)
	check(Hands.has(game.player, "icicle"), "no icicle")
	for i: int in 4:
		await press(&"use_held")
	check(Hands.carried(game.player) == null, "the icicle is not finished")
	var fire := await enter("TownBrazier")
	await _use(fire, "Take some chestnuts", 2.15, 2.9)
	check(Hands.has(game.player, "chestnuts"), "no chestnuts")
	await press(&"drop")
	Hands.of(game.player).discard()
	await _use(fire, "Warm your hands", 2.15, 2.9)
	var rack := await enter("TownHarpoonRack") as MobyTownHarpoons
	Hands.of(game.player).take(Held.new(&"harpoon", "Harpoon", Vector3(0.05, 0.05, 1.8)))
	await _use(rack, "Hand over", 13.1, -10.0)
	check(Hands.carried(game.player) == null, "the harpoon was kept")
	await _use(rack, "Ask for it", 13.1, -10.0)
	check(Hands.has(game.player, "harpoon"), "the harpoon did not come back")
	Hands.of(game.player).discard()
	await _use(await enter("TownScold"), "Listen", 18.95, -4.1)
	await _use(await enter("TownSwordFish"), "Knock", 9.0, -13.35)


func test_moby_town_things_to_look_at() -> void:
	await enter("TownCow", 2)
	for one: Array in [["TownCow", "Look", 16.4, -4.2], ["TownNantucket", "Look", 14.6, -4.6], ["TownMilkLook", "Taste", 15.85, -12.2], ["TownNecklaceLook", "Try on", 19.2, -12.1], ["TownChart", "Look", 16.0, -1.75],
			["TownOutfitterLook", "Look", -5.0, 2.8], ["TownCharityLook", "Look", -6.7, 3.2], ["TownTroughLook", "Knock", 6.55, 2.6], ["TownDogLook", "Look", 1.1, 2.2], ["TownShellsLook", "Look", 10.6, -7.2]]:
		await _use(await enter(String(one[0])), String(one[1]), float(one[2]), float(one[3]))
