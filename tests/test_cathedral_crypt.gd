extends CathedralSuite
## The crypt, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func _look_away(from: Vector3) -> void:
	var player := game.player
	var way := player.global_position - from
	player.place(player.global_position, atan2(-way.x, -way.z), 0.0)


func test_crypt_lamp_is_trimmed_filled_and_lit() -> void:
	var shrine := await enter("CryptShrine", 75) as CathedralCryptShrine
	await stand(shrine, Vector3(1.75, 0, 0.85))
	var lamp := _find(shrine, "See to the lamp")
	await use(lamp, "the lamp")
	check(not shrine.trimmed, "trimmed with bare hands")
	for tool: String in ["Trimmers", "Oil", "Taper"]:
		var kept := await enter("CryptTool" + tool, 75)
		await use(_find(kept, "Take the"), tool)
		check(Hands.of(game.player).item != null, "%s not in hand" % tool)
		await use(lamp, "the lamp with " + tool)
	check(shrine.trimmed and shrine.filled and shrine.kept, "the lamp is not seen to")
	check(cathedral().has_kept("lamp"), "not in the round book")
	var state := shrine.capture()
	shrine.restore({})
	check(not shrine.kept, "restoring nothing kept it")
	shrine.restore(state)
	check(shrine.kept, "the lamp was forgotten")
	# The last tool goes back on the table.
	var taper := await enter("CryptToolTaper", 75) as CathedralCryptTool
	await use(_find(taper, "Put back"), "the taper's place")
	check(Hands.of(game.player).item == null and taper.item.get_parent() == taper, "the taper is not back")


func test_crypt_founders_are_called_on_in_order() -> void:
	var jar := await enter("CryptSprigs", 75)
	await stand(jar, Vector3(-0.3, 0.0 - 0.94, -0.95))
	await use(_find(jar, "rosemary"), "the jar")
	check(Hands.has(jar, CathedralCryptSprigs.ID), "no rosemary in hand")
	var names: Array[String] = ["Boatman", "Mason", "Abbess", "Carpenter", "Founder", "Keeper"]
	var last := await enter("CryptTombKeeper", 75) as CathedralCryptTomb
	await stand(last, Vector3(0.1, 0, 1.55))
	await use(_find(last, "Lay a sprig"), "the last founder")
	check(not last.laid, "the last was called on first")
	for each: String in names:
		var tomb := await enter("CryptTomb" + each, 75) as CathedralCryptTomb
		await stand(tomb, Vector3(0.1, 0, 1.55))
		await use(_find(tomb, "Lay a sprig"), each)
		check(tomb.laid, "nothing laid for " + each)
	check(cathedral().has_kept("crypt"), "not in the round book")
	check(Hands.of(game.player).item == null, "the bunch is not used up")
	_look_away(last.to_global(Vector3.UP))
	await wait_until(func() -> bool: return last.bloomed, 4.0, "the sprigs to flower")


func test_crypt_spring_fills_the_dipper_and_takes_a_coin() -> void:
	var post := await enter("CryptDipper", 75) as CathedralCryptTool
	var pool := await enter("CryptPool", 75) as CathedralCryptPool
	await stand(pool, Vector3(-3.4, 0, -0.5))
	await use(_find(post, "Take the dipper"), "the dipper")
	await look_at_point(pool.to_global(Vector3(-2.2, 0.4, 0.0)))
	equal(game.player.target, _find(pool, "Reach into"), "looking at the water")
	await press(&"interact")
	equal(float(post.item.data["water"]), 1.0, "water in the dipper")
	check(cathedral().has_kept("spring"), "not in the round book")
	await press(Hands.USE)
	equal(float(post.item.data["water"]), 0.0, "water after drinking")
	var ledge := await enter("CryptLedge", 75) as CathedralCryptCoins
	await stand(ledge, Vector3(0.3, 0, 0.9))
	await use(_find(ledge, "Take a coin"), "the dish")
	check(Hands.has(ledge, "cathedral_crypt_coin"), "no coin in hand")
	await stand(pool, Vector3(0.5, 0, 1.9))
	await look_at_point(pool.to_global(Vector3(0.4, 0.36, 0.0)))
	await press(Hands.USE)
	await wait_until(func() -> bool: return ledge.wishes == 1, 3.0, "the coin to land")


func test_crypt_organ_plays_and_is_answered() -> void:
	var organ := await enter("CryptOrgan", 75) as CathedralCryptOrgan
	await stand(organ, Vector3(-0.75, 0, 1.3))
	var played: Array[bool] = [false]
	# Nobody looks, and it plays.
	game.player.place(organ.to_global(Vector3(-2.5, 0.02, 3.5)), PI, 0.0)
	organ._alone = CathedralCryptOrgan.WAIT - 1.0
	await wait_until(func() -> bool: return organ.waiting and organ.is_playing_by_itself(), 4.0, "the organ to play by itself")
	check(not organ._slip.text.is_empty(), "nothing written down")
	played[0] = true
	await wait_until(func() -> bool: return not organ.is_playing_by_itself(), 8.0, "it to stop")
	await stand(organ, Vector3(-0.6, 0, 1.2))
	await use(organ.get_node(^"Station") as Interactable, "the keys")
	organ.pump()
	for note: int in CathedralCryptOrgan.PHRASES[organ.phrase][0]:
		organ.hold(note + 12 if note < 65 else note) # Any octave will do.
		check(organ.is_sounding(note + 12 if note < 65 else note), "no pipe for %d" % note)
		organ.release(note + 12 if note < 65 else note)
	await wait_until(func() -> bool: return cathedral().has_kept("echo"), 4.0, "the answer")
	check(organ.is_playing_by_itself(), "it did not go on")
	(organ.get_node(^"Station") as PropStation).leave()


func test_crypt_organ_answers_the_great_one() -> void:
	var organ := await enter("CryptOrgan", 75) as CathedralCryptOrgan
	await stand(organ, Vector3(-9, 0, 9))
	cathedral().tell(&"organ_quiet", {"notes": [60, 64, 67, 100]})
	await wait_until(func() -> bool: return organ.is_sounding(60), 4.0, "the first note back")
	# Being looked at stops it.
	await stand(organ, Vector3(0, 0, 2.6))
	await look_at_point(organ.to_global(CathedralCryptOrgan.KEYS_AT))
	await wait_until(func() -> bool: return not organ.is_playing_by_itself(), 3.0, "it to fall silent")


func test_crypt_arch_stands() -> void:
	var arch := await enter("CryptArch", 75) as CathedralCryptArch
	await stand(arch, Vector3(-1.6, 0, -0.6))
	var player := game.player
	await use(arch._handles[98], "the stone 98")
	check(Hands.has(arch, "cathedral_crypt_stone"), "no stone in hand")
	await stand(arch, Vector3(0.6, 0, 1.4))
	await use(arch._place, "the arch")
	check(arch.set_stones.is_empty(), "98 went in before 99")
	for number: int in [66, 99, 98, 68, 86, 89, 88]:
		if Hands.of(player).item != arch._stones[number]:
			arch._lift(player, number)
		arch._set_stone(player)
		check(number in arch.set_stones, "%d was not set" % number)
	check(arch.wanted().is_empty(), "more stones wanted")
	await use(arch._wedge, "the wedges")
	check(arch.stands, "it does not stand")
	await wait_until(func() -> bool: return Captions.showing(player).contains("stands"), 5.0, "the arch to settle")
	_look_away(arch.global_position)
	await wait_until(func() -> bool: return arch.cleared, 4.0, "the timber to be cleared")
	await stand(arch, Vector3(0, 0, 0))
	check(player.is_on_floor(), "cannot stand under the arch")
	arch.restore({"set": [66.0, 99.0], "stands": false})
	equal(arch.wanted(), [68, 98] as Array[int], "next after a restore")


func test_crypt_treasury_opens() -> void:
	var gate := await enter("CryptGate", 75) as CathedralCryptLeaf
	check(gate.open, "the gate is shut when the player comes")
	await stand(gate, Vector3(0.1, 0, 1.4))
	gate.turn(false)
	await physics_frames(2)
	check(not gate._solid[0].disabled, "a shut gate lets people through")
	gate.turn(true)
	var casket := await enter("CryptRelicOil", 75) as CathedralCryptLeaf
	await stand(casket, Vector3(0, -0.95, 0.95))
	await use(_find(casket, "Open the little door"), "the reliquary")
	check(casket.open and Captions.showing(game.player).contains("oil"), "nothing found inside")
	var crown := await enter("CryptCrown", 75)
	await stand(crown, Vector3(0, -0.85, 0.95))
	await use(_find(crown, "Lift the crown"), "the crown")
	await press(Hands.USE)
	check(Hands.of(game.player).item.verb == "Take it off", "the crown is not worn")
	await use(_find(crown, "Put the crown back"), "the cushion")
	check(Hands.of(game.player).item == null, "the crown is still in hand")
	var bell := await enter("CryptBell", 75)
	await stand(bell, Vector3(0, 0, 1.3))
	await use(_find(bell, "Ring"), "the harbor bell")


func test_crypt_candles_and_lantern() -> void:
	var stand_of := await enter("CryptCandles", 75) as CathedralCryptCandles
	await stand(stand_of, Vector3(0, 0, 1.0))
	await use(_find(stand_of, "Light a candle"), "the stand")
	equal(stand_of.burning, CathedralCryptCandles.FIRST + 1, "candles")
	var shelf := await enter("CryptLantern", 75) as CathedralCryptTool
	await stand(shelf, Vector3(0, -1.09, 1.0))
	await use(_find(shelf, "Take the lantern"), "the lantern")
	await press(Hands.USE)
	check(shelf.lit, "the lantern is dark")
	await press(Hands.USE)
	check(not shelf.lit, "the lantern still burns")
