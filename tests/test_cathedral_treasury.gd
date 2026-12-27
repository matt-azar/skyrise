extends CathedralSuite
## The treasury and the Chapel of the Resurrection, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func test_treasury_echo_organ_plays_and_answers() -> void:
	var organ := await enter("TreasuryOrgan", 75) as CathedralTreasuryOrgan
	await stand(organ, Vector3(-0.75, 0, 1.6))
	check(not organ._slip.text.is_empty(), "no line on the card")
	await use(organ.get_node(^"Station") as Interactable, "the keys")
	organ.pump()
	for note: int in CathedralTreasuryOrgan.PHRASES[organ.phrase][0]:
		var up := note + 12 if note < 65 else note # Any octave will do.
		organ.hold(up)
		check(organ.is_sounding(up), "no pipe for %d" % note)
		organ.release(up)
	await wait_until(func() -> bool: return cathedral().has_kept("echo"), 4.0, "the answer")
	check(organ.is_playing_by_itself(), "it did not go on")
	(organ.get_node(^"Station") as PropStation).leave()


func test_treasury_echo_organ_follows_the_great_one() -> void:
	var organ := await enter("TreasuryOrgan", 75) as CathedralTreasuryOrgan
	await stand(organ, Vector3(0, 0, 3.4))
	cathedral().tell(&"organ_quiet", {"notes": [60, 64, 67, 100]})
	await wait_until(func() -> bool: return organ.is_sounding(60), 4.0, "the first note back")
	await wait_until(func() -> bool: return not organ.is_playing_by_itself(), 8.0, "it to stop")


func test_treasury_chapel_candles_kneelers_and_lesson() -> void:
	var altar := await enter("TreasuryAltar", 75) as CathedralTreasuryLight
	await stand(altar, Vector3(0.7, 0, 1.0))
	await use(_find(altar, "Put out the candles"), "the altar candles")
	check(not altar.lit, "the altar candles still burn")
	await use(_find(altar, "Light the candles"), "the altar candles")
	check(altar.lit, "the altar candles are out")
	for each: String in ["Christ", "Paul"]:
		var kneeler := await enter("TreasuryKneeler" + each, 75)
		await stand(kneeler, Vector3(-0.8, 0, -0.9))
		var pad := kneeler.find_children("*", "Seat", true, false)[0] as Seat
		equal(pad.prompt, "Kneel", "the pad's prompt")
	var picture := await enter("TreasuryPictureResurrection", 75) as CathedralTreasuryPicture
	await stand(picture, Vector3(0, -2.1, 1.9))
	check(ResourceLoader.exists(CathedralTreasuryPicture.FOLDER + picture.picture + ".jpg"), "no altarpiece")


func test_treasury_pieces_can_be_looked_at_and_turned() -> void:
	for each: String in ["CasePlate", "CaseCrosses", "CaseAbbot", "CaseSaints", "Tower", "Robes"]:
		var case := await enter("Treasury" + each, 75) as CathedralTreasuryCase
		equal(case._stations.size(), case.pieces.size(), "stations of " + each)
		for i: int in case.pieces.size():
			var spot := case._stations[i]
			await stand(case, Vector3(spot.position.x, 0, case.front + 0.7))
			await use(spot, spot.prompt)
			check(spot.in_use(), "cannot step up to " + spot.prompt)
			if i == 0:
				Input.action_press(&"right")
				await wait_until(func() -> bool: return absf(case._turning[0].rotation.y) > 0.3, 3.0, "it to turn")
				Input.action_release(&"right")
			spot.leave()
		await wait_until(func() -> bool: return absf(case._turning[0].rotation.y) < 0.01, 3.0, "it to turn back")


func test_treasury_copies_go_into_the_hand_and_back() -> void:
	for each: String in ["ChalicePewter", "GuildTailors", "Pyx"]:
		var copy := await enter("TreasuryCopy" + each, 75) as CathedralTreasuryCopy
		await stand(copy, Vector3(0, -0.87, 0.85))
		await use(_find(copy, "Pick up"), each)
		equal(Hands.of(game.player).item, copy.item, "in hand")
		await use(_find(copy, "Put back"), each + "'s mat")
		check(Hands.of(game.player).item == null and copy.item.get_parent() == copy, each + " is not back")
	var copy := await enter("TreasuryCopyPyx", 75) as CathedralTreasuryCopy
	await use(_find(copy, "Pick up"), "the ciborium")
	Hands.of(game.player).put_down()
	copy._use(game.player)
	check(copy.item.get_parent() == copy, "it did not come back from the floor")


func test_treasury_gate_lets_people_through() -> void:
	var gate := await enter("TreasuryGate", 75) as CathedralTreasuryLeaf
	check(gate.open, "the gate is shut when the player comes")
	await stand(gate, Vector3(0.1, 0, 1.4))
	gate.turn(false)
	await physics_frames(2)
	check(not gate._solid[0].disabled, "a shut gate lets people through")
	gate.turn(true)
