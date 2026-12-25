extends CasinoSuite
## What the casino's areas share: chips, the stars on the comet, and what is saved.


func test_casino_stars_light_and_are_kept() -> void:
	var comet := await enter("Comet") as CasinoComet
	if comet == null:
		return
	var house := casino()
	equal(Casino.chips(comet), Casino.START, "chips on the first visit")
	Casino.pay(comet, -Casino.START)
	check(Casino.stake(comet), "no fresh chips for an empty pocket")
	equal(Casino.chips(comet), Casino.START, "chips after a marker")
	for id: String in Casino.STARS:
		check(not Casino.has_star(comet, id), id + " was lit already")
		Casino.win(comet, id, 5)
		check(comet._glows[id].visible, "no light on the star for " + id)
	await wait_until(func() -> bool: return comet.burning > 0.0, 8.0, "the comet to come back")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(house.capture()))
	house.restore({})
	check(not comet._glows["craps"].visible, "a star stayed lit in an empty game")
	house.restore(kept)
	equal(house.stars(), Casino.STARS.size(), "stars after loading")


func test_casino_stations_take_their_answers_with_them() -> void:
	await enter("PitCraps")
	var stations := game.floors.floor_root.find_children("*", "PropStation", true, false)
	check(stations.size() > 30, "only %d stations" % stations.size())
	for node: Node in stations:
		var place := node as PropStation
		if not place.enabled:
			continue
		place.use(game.player)
		await get_tree().create_timer(0.8).timeout
		if place.in_use():
			place.leave()
		await get_tree().create_timer(0.3).timeout
		if game.player.station != null:
			game.player.station.leave()
		check(not Captions.is_asking(game.player), "%s leaves its answers on the screen" % game.floors.floor_root.get_path_to(place))
		Captions.hush(game.player)
