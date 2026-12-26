extends TestSuite
## The row of pendulums on the lobby's bridge.


func test_lobby_pendulums_come_back_in_line() -> void:
	await start_on(2)
	var row := game.floors.floor_root.get_node(^"Generated/Props/BridgePendulums") as PendulumRow
	game.player.place(row.to_global(Vector3(-1.5, 0.02, 1.15)), 0.0, 0.0)
	await settle()
	await use(row._handle, "the grip")
	await wait_until(func() -> bool: return row._drawing > 1.6, 3.0, "the row to be drawn back")
	for swing: Vector2 in row.swings:
		check(absf(swing.x - PendulumRow.DRAWN) < 0.001, "a ball is not drawn back: %s" % swing)
	await wait_until(func() -> bool: return row._handle.enabled, 3.0, "the bar to come home")
	var state: Dictionary = JSON.parse_string(JSON.stringify(row.capture()))
	# They let go 1.05 s ago. A quarter of a minute later they are far apart, and after a whole one in line.
	row.set_process(false)
	var most := 0.0
	for tick: int in 3537:
		row._process(1.0 / 60.0)
		if tick > 600 and tick < 1200:
			most = maxf(most, absf(row.swings[0].angle_to(row.swings[7])))
	var apart := 0.0
	for swing: Vector2 in row.swings:
		apart = maxf(apart, absf(swing.angle_to(row.swings[0])))
	check(most > 2.0, "they never drifted apart")
	check(apart < 0.2, "they are %.2f apart after a minute" % apart)
	row.restore(state)
	check(row.is_swinging(), "they forgot that they swing")
	# One alone.
	row.swings.fill(Vector2.ZERO)
	var ball := row._hangers[4].find_children("*", "Interactable", false, false)[0] as Interactable
	game.player.place(row.to_global(Vector3(PendulumRow.FIRST + 4 * PendulumRow.STEP, 0.02, 1.0)), 0.0, 0.0)
	await settle()
	await use(ball, "a ball")
	await wait_until(func() -> bool: return absf(row.swings[4].x) > 0.1, 2.0, "the ball to swing")
	equal(row.swings[5], Vector2.ZERO, "the ball beside it")
