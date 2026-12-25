extends FinaleSuite
## The whole way in one game: from the last floor visited through every act and gate to the
## window and back into the building, closing the game and starting it again on the way.
## Each level is played by its own test, which goes on where the one before it stopped.
##
##     SKYRISE_WHOLE_ROUTE=1 SKYRISE_TEST_LIMIT=3000 scripts/test finale_route
##
## plays it in one go. Otherwise it comes in three parts, side by side.

const ACTS: Dictionary[int, String] = {
	-10: "inferno_b10.test_inferno_limbo_wood_and_ferry", -11: "inferno_b11.test_inferno_whirlwind",
	-12: "inferno_b12.test_inferno_hound", -13: "inferno_b13.test_inferno_weight",
	-14: "inferno_b14.test_inferno_styx", -15: "inferno_b15.test_inferno_burial",
	-16: "inferno_b16.test_inferno_violence_surrender", -17: "inferno_b17.test_inferno_malebolge",
	-18: "inferno_b18.test_inferno_reversal",
	80: "purgatorio_80.test_purgatorio_gate_and_stone", 81: "purgatorio_81.test_purgatorio_envy_crossing",
	82: "purgatorio_82.test_purgatorio_release", 83: "purgatorio_83.test_purgatorio_track",
	84: "purgatorio_84.test_purgatorio_sacrifice", 85: "purgatorio_85.test_purgatorio_85_planted",
	86: "purgatorio_86.test_purgatorio_86_fire_and_garden",
	87: "paradiso_87.test_paradiso_moon_letting_go", 88: "paradiso_88.test_paradiso_pond",
	89: "paradiso_89.test_paradiso_venus_whatever_is_played_opens_the_rose", 90: "paradiso_90.test_paradiso_90_sharing",
	91: "paradiso_91.test_paradiso_mars", 92: "paradiso_92.test_a_word_becomes_the_way",
	93: "paradiso_93.test_saturn_climb", 94: "paradiso_94.test_stars_from_the_gate_to_the_end",
	95: "paradiso_95.test_paradiso_return",
}
const CLOSED_AFTER: Array[int] = [-10, -13, -16, -18, 82, 84, 88, 91, 93]


func parts(test: String) -> Array[String]:
	var result: Array[String] = []
	if test == "test_finale_route":
		result.assign(["whole"] if OS.has_environment("SKYRISE_WHOLE_ROUTE") else ["inferno", "purgatorio", "paradiso"])
	return result


func test_finale_route(part: String) -> void:
	var levels := Finale.levels()
	match part:
		"purgatorio":
			await start_finale(Finale.BOTTOM)
			finale().finish(Finale.BOTTOM)
			levels = levels.slice(levels.find(Finale.SHORE), levels.find(Finale.MOON))
		"paradiso":
			await start_finale(86)
			finale().finish(86)
			levels = levels.slice(levels.find(Finale.MOON))
		_:
			await _visit_everything()
			if part == "inferno":
				levels = levels.slice(0, levels.find(Finale.SHORE))
	route = game
	for level: int in levels:
		await _play(level)
		check(Finale.act_is_done(level), "the act of %d isn't done after its test" % level)
		if game == null or not is_instance_valid(game):
			break
		if level in CLOSED_AFTER:
			await _close_and_start_again()
	if levels[-1] == Finale.LAST:
		equal(game.floors.level, 1, "the level at the end")
		check(Finale.is_done(), "the finale isn't over")
		for level: int in [Finale.FIRST, Finale.SHORE, Finale.MOON, 12]:
			check(game.elevator.get_node_or_null("Panel/Stop%d" % level) != null, "no button for %d afterward" % level)
		await _close_and_start_again()
		await ride_to(12)
		equal(game.floors.level, 12, "a ride after the end")
		await ride_to(Finale.MOON)
		check(game.elevator.is_open() and act().is_done(), "Paradiso can't be visited again")
		await ride_to(1)
	route = null


## Every floor but one was seen before. The ride there opens the way.
func _visit_everything() -> void:
	await start_game()
	for stop: Dictionary in Building.stops():
		if int(stop.level) != 12:
			Facts.put("floor_entered:%d" % int(stop.level), 1, ["floor_entered"])
	check(not Finale.is_open(), "open before the last floor was seen")
	await ride_to(12)
	await settle()
	check(Finale.is_open(), "the last floor didn't open the way")


func _play(level: int) -> void:
	print("      route: %d" % level)
	var suite := (load("res://tests/test_%s.gd" % ACTS[level].get_slice(".", 0)) as GDScript).new() as FinaleSuite
	suite.runner = runner
	add_child(suite)
	await suite.call(ACTS[level].get_slice(".", 1))
	suite.game = null
	suite.queue_free()
	for action: StringName in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)
	Engine.time_scale = 1.0
	await wait_until(func() -> bool: return not finale().crossing, 30.0, "the crossing after %d" % level)


func _close_and_start_again() -> void:
	var level := game.floors.level
	var done := Finale.levels().filter(Finale.act_is_done)
	var in_cab := game.elevator.visible and (game.elevator.passenger_in_cab() or game.elevator.passenger_in_doorway())
	var at := game.player.global_position
	game.store()
	route = null
	await start_game(false)
	route = game
	await settle()
	equal(game.floors.level, level, "the level after closing the game")
	equal(Finale.levels().filter(Finale.act_is_done), done, "the acts done after closing the game on %d" % level)
	check(in_cab or game.player.global_position.distance_to(at) < 1.5, "the player was moved from %s to %s on %d" % [at, game.player.global_position, level])
	check(not game.player.frozen, "the player can't move after starting again on %d" % level)
