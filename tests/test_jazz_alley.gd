extends TestSuite
## The alley behind the club on level 44, used the way a player would.


func enter(prop: String) -> Node3D:
	if game == null:
		await start_on(44)
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(45) # The view takes a moment to come back from a station.


func find(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.contains(words):
			return thing as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, words])
	return null


func lull() -> Lull:
	return Lull.of(game.floors.floor_root.get_node("Generated/Props/AlleySign"))


func test_jazz_alley_sign() -> void:
	var sign_ := await enter("AlleySign") as LullAlleySign
	var box := await enter("AlleyTransformer") as LullAlleyTransformer
	var spare := await enter("AlleySpare") as LullAlleySpare
	var bad := LullAlleySign.BAD
	check(not sign_.is_lit(bad) and sign_.is_lit(bad - 1), "one letter is dead")
	await stand(box, Vector3(0, 0, 1.0))
	await use(find(box, "Open the transformer"), "the transformer box")
	check(game.player.station != null, "the box should open")
	while box.at < bad:
		await press(&"right")
	equal(box.at, bad, "the probe's place")
	box.change_fuse()
	check(not sign_.fuse_good, "a fuse won't come out with the current on")
	box.throw_main()
	check(not sign_.is_lit(0), "the main switch darkens the sign")
	box.change_fuse()
	await wait_until(func() -> bool: return sign_.fuse_good and not box._busy, 3.0, "the fuse")
	box.throw_main()
	check(not sign_.is_whole(), "the glass is cracked as well")
	box.throw_main()
	game.player.station.leave()
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "stepping back")
	await stand(spare, Vector3(0, 0, 1.15))
	await use(find(spare, "Take the spare"), "the spare letter")
	check(Hands.has(spare, "jazz_neon_letter"), "the letter is in hand")
	await use(find(spare, "Hang a letter"), "the pole")
	check(sign_.tube_good, "the letter is up")
	await wait_until(func() -> bool: return find(spare, "Hang a letter").collision_layer != 0, 6.0, "the pole coming down")
	box.throw_main()
	await wait_until(func() -> bool: return sign_.is_whole(), 3.0, "the whole sign")
	var kept: Variant = sign_.capture()
	sign_.restore([true, false, false])
	sign_.restore(JSON.parse_string(JSON.stringify(kept)))
	check(sign_.is_whole(), "a mended sign stays mended")


func test_jazz_alley_cat() -> void:
	var cat := await enter("AlleyStoop") as LullAlleyCat
	var crate := await enter("AlleyMilk") as Prop
	await stand(crate, Vector3(0, 0, 0.9))
	await use(find(crate, "milk"), "the milk")
	check(Hands.has(cat, "jazz_milk"), "a bottle in hand")
	await stand(cat, Vector3(-0.52, 0, 1.9))
	await use(find(cat, "saucer"), "the saucer")
	equal(cat.fed, "milk", "what is in the saucer")
	await stand(cat, Vector3(-6.0, 0, 3.0))
	game.player.yaw = PI / 2.0
	await wait_until(func() -> bool: return cat.meals == 1, 30.0, "the cat eating while nobody looks")
	equal(cat.fed, "", "the saucer is licked clean")
	await stand(cat, Vector3(0.12, 0, 2.0))
	await use(cat.get_node("Step") as Interactable, "the step")
	await wait_until(func() -> bool: return cat.met, 60.0, "the cat coming to a still player")
	check(lull().has_marked("cat"), "the cat is marked for the night")
	cat.stroke()
	var kept: Variant = JSON.parse_string(JSON.stringify(cat.capture()))
	game.player.stand()
	await physics_frames(5)
	cat.restore(kept)
	equal(cat.state, LullAlleyCat.SETTLED, "a cat that was met is about")


func test_jazz_alley_cornet() -> void:
	var horn := await enter("AlleyCornet") as LullAlleyCornet
	await stand(horn, Vector3(0, 0, 1.0))
	await use(find(horn, "cornet"), "the cornet")
	horn.blow(4)
	equal(horn.at, 0, "a wrong note does not move the music on")
	for which: int in horn._tune.duplicate():
		equal(which, horn._tune[horn.at], "the note that is marked")
		horn.blow(which)
		await physics_frames(4)
		horn._let_go()
	equal(horn.times, 1, "the whole tune")
	check(Captions.showing(horn).contains("whole tune"), "the end of the tune is not marked")
	var kept: Variant = horn.capture()
	horn.restore(0)
	horn.restore(JSON.parse_string(JSON.stringify(kept)))
	equal(horn.times, 1, "it is kept")
	game.player.station.leave()
	await physics_frames(60)


func test_jazz_alley_fire_escape() -> void:
	var stairs := await enter("AlleyFireEscape") as LullAlleyFireEscape
	await stand(stairs, Vector3(-1.0, 0, 2.3))
	await use(find(stairs, "Pull the ladder"), "the ladder's foot")
	check(stairs.is_down, "the ladder comes down")
	await wait_until(func() -> bool: return not stairs._busy, 4.0, "the ladder")
	await use(find(stairs, "Climb the ladder"), "the ladder")
	await wait_until(func() -> bool: return not game.player.frozen and stairs.to_local(game.player.global_position).y > 2.4, 10.0, "climbing up")
	await physics_frames(20)
	check(stairs.to_local(game.player.global_position).y > 2.5, "the landing holds the player")
	stairs.climb(game.player, false)
	await wait_until(func() -> bool: return not game.player.frozen and stairs.to_local(game.player.global_position).y < 0.3, 10.0, "climbing down")
	stairs.restore(false)
	check(not stairs.is_down, "restoring puts it back up")


func test_jazz_alley_pennies() -> void:
	var wall := await enter("AlleyPennies") as LullAlleyPennies
	await stand(wall, Vector3(0.6, 0, 3.3))
	await use(find(wall, "Pitch pennies"), "the tin of pennies")
	for i: int in LullAlleyPennies.COINS:
		wall.throw(0.2 + 0.12 * i, 0.0)
		await physics_frames(10)
	await wait_until(func() -> bool: return wall.best >= 0.0, 12.0, "the pennies lying still")
	for penny: LullAlleyPennies.Penny in wall.pennies:
		check(penny.at.z > 0.0 and penny.at.y > 0.0, "a penny went through the wall")
	check(wall.best < 60.0, "the best throw is near the wall")
	var hint := (find(wall, "Pitch pennies") as PropStation).hint
	check(hint.contains("Penny 5 of 5") and hint.contains(LullAlleyPennies.inches(wall.best)), "the distances aren't shown: " + hint)
	game.player.station.leave()
	var kept := float(JSON.parse_string(JSON.stringify(wall.capture())))
	wall.restore(-1.0)
	wall.restore(kept)
	check(is_equal_approx(wall.best, kept), "the best is kept")


func test_jazz_alley_things() -> void:
	var bills := await enter("AlleyHoarding") as LullAlleyBills
	await stand(bills, Vector3(-0.5, 0, 1.5))
	var stack := bills.stacks[1]
	await use(stack.use, "a stack of bills")
	await wait_until(func() -> bool: return stack.gone == 1 and not stack.busy, 3.0, "a layer coming off")
	check(not stack.sheets[-1].visible and stack.sheets[1].visible, "an older bill is under it")
	bills.restore(JSON.parse_string("[0, 2, 0, 0, 0]"))
	equal(stack.gone, 2, "torn bills stay torn")
	bills.tear(stack)
	equal(stack.gone, 2, "the oldest stays")

	var rain := await enter("AlleyRain") as LullAlleyRain
	var valve := rain.valve
	rain.turn()
	check(rain.valve != valve, "the valve turns")
	rain.restore(JSON.parse_string(JSON.stringify(rain.capture())))

	var sheet := await enter("AlleySheet") as LullAlleySheet
	await stand(sheet, Vector3(0, 0, 0.9) - Vector3(0, sheet.position.y, 0))
	await use(find(sheet, "Sign in"), "the sheet")
	for letter: String in "Sam":
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.keycode = OS.find_keycode_from_string(letter.to_upper())
		key.pressed = true
		sheet._on_pressed(key)
	game.player.station.leave()
	await wait_until(func() -> bool: return LullAlley.memory(sheet).get("name", "") == "Sam", 3.0, "the name on the sheet")

	for which: String in ["AlleyDoorCanary", "AlleyDoorPerdita", "AlleyDoorStair"]:
		var door := await enter(which) as LullAlleyDoor
		door.rap()
		await physics_frames(200)
		check(door.knocks > 0, "a knock at " + which)
	var plate := await enter("AlleyDoorman") as Prop
	plate.restore(plate.capture())
	for which: String in ["AlleyCan1", "AlleyCan2", "AlleyCan3", "AlleyCases", "AlleySteam", "AlleyStars", "AlleyLine"]:
		var prop := await enter(which) as Prop
		for thing: Node in prop.find_children("*", "Interactable", true, false):
			if not thing is ActivityStation:
				(thing as Interactable).use(game.player)
				await physics_frames(100)
		prop.restore(JSON.parse_string(JSON.stringify(prop.capture())))
