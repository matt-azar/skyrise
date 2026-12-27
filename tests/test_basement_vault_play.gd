extends TestSuite
## The table tennis and the marble run in the fallout shelter.

const FLOOR := -6
const HERE := "Generated/Props/"


func _sit_at(prop: Node3D, from: Vector3) -> PropStation:
	var station := prop.get_node(^"Station") as PropStation
	game.player.place(prop.to_global(from) + Vector3.UP * 0.03)
	await physics_frames(3)
	await use(station, station.prompt)
	await get_tree().create_timer(0.6).timeout
	check(station.in_use(), "not in use")
	return station


func test_basement_vault_table_tennis_rally() -> void:
	await start_on(FLOOR)
	var table := game.floors.floor_root.get_node(HERE + "CanteenTennis") as VaultTableTennis
	await _sit_at(table, Vector3(0, 0, 2.6))
	await press(&"fire")
	check(table.is_live, "Space should serve")
	await physics_frames(2)
	check(not table._shade.visible or absf(table._shade.position.x - table.ball_at.x) < 0.001, "the mark is not under the ball")
	# A hand that follows the ball keeps it going.
	for i: int in 60 * 30:
		if not table.is_live or table.rally >= 25:
			break
		table.bat = Vector2(table.ball_at.x, table.ball_at.y).clamp(VaultTableTennis.LOW, VaultTableTennis.FAR)
		await physics_frames(1)
	check(table.rally >= 25, "a perfect player only managed %d" % table.rally)
	# A hand held still loses it.
	table.bat = Vector2(-1.0, 1.6)
	await wait_until(func() -> bool:
		table.bat = Vector2(-1.0, 1.6)
		return not table.is_live, 5.0, "the ball to be missed")
	equal(table.best, table.rally, "the longest rally")
	await press(&"leave")
	table.restore(JSON.parse_string(JSON.stringify(table.capture())))
	check(table.best >= 25, "the record should last")


func test_basement_vault_marble_run_fills_jars() -> void:
	await start_on(FLOOR)
	var board := game.floors.floor_root.get_node(HERE + "NorthMarbles") as VaultMarbleRun
	await _sit_at(board, Vector3(0, 0, 1.7))
	var before := board.tilts[1]
	await press(&"right")
	equal(board.chosen, 1, "the chosen chute")
	Input.action_press(&"forward")
	await get_tree().create_timer(0.4).timeout
	Input.action_release(&"forward")
	check(board.tilts[1] > before + 0.1, "the chute should tilt")
	await press(&"fire")
	check(board.is_rolling(), "Space should drop a marble")
	await wait_until(func() -> bool: return not board.is_rolling(), 15.0, "the marble to come down")
	# Every jar can be reached with some set of tilts.
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i: int in 400:
		if not board.filled.has(false):
			break
		for j: int in 6:
			board.tilts[j] = dice.randf_range(-0.6, 0.6)
		board.drop()
		for step: int in 240 * 6:
			if not board.is_rolling():
				break
			board._step()
		if board.is_rolling():
			board._finish(-1)
	check(not board.filled.has(false), "jars never reached: %s" % [board.filled])
	equal(board.best, board.used, "the fewest marbles")
	var kept: Variant = JSON.parse_string(JSON.stringify(board.capture()))
	board.drop()
	check(board.filled.has(false), "the jars should be emptied for a new game")
	board.restore(kept)
	check(not board.filled.has(false), "the marbles should still be in their jars")
	await press(&"leave")
