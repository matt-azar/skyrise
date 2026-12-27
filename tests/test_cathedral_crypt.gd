extends CathedralSuite
## The crypt, used the way a visitor would.


func _find(prop: Node, words: String) -> Interactable:
	for each: Node in prop.find_children("*", "Interactable", true, false):
		if (each as Interactable).prompt.contains(words) and (each as Interactable).enabled:
			return each as Interactable
	check(false, "%s has nothing called %s" % [prop.name, words])
	return null


func test_crypt_lamp_is_filled_and_lit() -> void:
	var lamp := await enter("CryptLamp", 75) as CathedralCryptSanctuaryLamp
	await stand(lamp, Vector3(-0.2, -1.86, 1.1))
	await use(_find(lamp, "Fill the lamp"), "the lamp")
	check(not lamp.filled, "filled with bare hands")
	for tool: String in ["Oil", "Taper"]:
		var kept := await enter("CryptTool" + tool, 75)
		await stand(kept, Vector3(0, -0.8, 1.0))
		await use(_find(kept, "Take the"), tool)
		check(Hands.of(game.player).item != null, "%s not in hand" % tool)
		await stand(lamp, Vector3(-0.2, -1.86, 1.1))
		await use(_find(lamp, " the lamp"), "the lamp with " + tool)
	check(lamp.filled and lamp.lit, "the lamp is not seen to")
	check(cathedral().has_kept("lamp"), "not in the round book")
	var state: Variant = lamp.capture()
	lamp.restore([false, false])
	check(not lamp.lit, "restoring an empty lamp left it lit")
	lamp.restore(state)
	check(lamp.lit, "the lamp was forgotten")
	# The last tool goes back on the table.
	var taper := await enter("CryptToolTaper", 75) as CathedralCryptTool
	await stand(taper, Vector3(0, -0.8, 1.0))
	await use(_find(taper, "Put back"), "the taper's place")
	check(Hands.of(game.player).item == null and taper.item.get_parent() == taper, "the taper is not back")


func test_crypt_tombs_have_their_candles_lit() -> void:
	for each: String in ["Arden", "Lisle", "Wray", "Margaret"]:
		check(not cathedral() or not cathedral().has_kept("crypt"), "kept before " + each)
		var candle := await enter("CryptTombCandle" + each, 75) as CathedralCryptTombCandle
		await stand(candle, Vector3(0.9, 0, 0.0))
		await use(_find(candle, "Light the candle"), each)
		check(candle.lit, "no light for " + each)
		check(Captions.showing(game.player).contains(each) or each == "Margaret", "nothing said of " + each)
	check(cathedral().has_kept("crypt"), "not in the round book")


func test_crypt_font_is_filled_from_the_ewer() -> void:
	var ewer := await enter("CryptEwer", 75) as CathedralCryptTool
	var font := await enter("CryptFont", 75) as CathedralCryptFont
	await stand(font, Vector3(0, 0, 1.2))
	await use(_find(font, "Look into the font"), "the empty font")
	check(not font.filled, "filled from nothing")
	await stand(ewer, Vector3(0, -0.86, 0.9))
	await use(_find(ewer, "Take the ewer"), "the ewer")
	var tap := await enter("CryptBasin", 75) as CathedralCryptTap
	await stand(tap, Vector3(0, 0, 1.1))
	await physics_frames(2)
	await use(_find(tap, "Fill the ewer"), "the tap")
	equal(float(ewer.item.data["water"]), 1.0, "water in the ewer")
	await stand(font, Vector3(0, 0, 1.2))
	await use(_find(font, "Pour the water"), "the font")
	check(font.filled, "the font is empty")
	equal(float(ewer.item.data["water"]), 0.0, "water left in the ewer")
	await wait_until(func() -> bool: return cathedral().has_kept("spring"), 5.0, "the round book")
	await use(_find(font, "Lower the cover"), "the cover")
	await wait_until(func() -> bool: return absf(font._cover.position.y - CathedralCryptFont.RIM) < 0.01, 5.0, "the cover to come down")
	var state: Variant = font.capture()
	font.restore([false, false])
	font.restore(state)
	check(font.filled and font.covered, "the font was forgotten")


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
