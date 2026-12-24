extends PenthouseSuite
## The game room: the rules of its games, and playing each one as a person would.


func test_chess_rules() -> void:
	var known: Array[Array] = [
		[PenthouseChess.START, 3, 8902],
		["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 3, 97862],
		["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 4, 43238],
		["r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 3, 9467],
	]
	for position: Array in known:
		equal(PenthouseChess.new(position[0]).count(position[1]), position[2], "positions after " + String(position[0]))
	var mate := PenthouseChess.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	equal(mate.notation(mate.think(3000, 2)), "Ra8#", "mate in one")
	equal(PenthouseChess.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").ending(), "stalemate", "a stalemate")
	equal(PenthouseChess.new("8/8/4k3/8/8/2B5/4K3/8 w - - 0 1").ending(), "too few pieces", "king and bishop")
	var again := PenthouseChess.new()
	for text: String in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6", "f3g1", "f6g8"]:
		again.play(again.read(text))
	equal(again.ending(), "repetition", "the same position three times")


func test_billiard_balls() -> void:
	for round_number: int in 12:
		seed(round_number)
		var table := PenthouseBilliards.new()
		table.rack()
		for shot: int in 6:
			if table.on[0] == 0:
				table.put_cue_ball_back()
			table.strike(Vector2.from_angle(randf_range(-0.05, 0.05) if shot == 0 else randf() * TAU),
					PenthouseBilliards.MAX_SPEED if shot == 0 else randf_range(0.5, 6.0), randf_range(-1, 1))
			var last := table.energy()
			var steps := 0
			while table.is_moving() and steps < 12000:
				table.step()
				steps += 1
				var now := table.energy()
				if now > last + 0.000001:
					check(false, "energy grew from %f to %f" % [last, now])
					return
				last = now
				for ball: int in 16:
					if table.on[ball] == 1 and (absf(table.at[ball].x) > PenthouseBilliards.LONG + 0.05 or absf(table.at[ball].y) > PenthouseBilliards.WIDE + 0.05):
						check(false, "ball %d left the table" % ball)
						return
			check(steps < 12000, "the balls never stopped")
	# The same shot at 30 and 144 frames a second.
	var ends: Array[Vector2] = []
	for rate: int in [30, 144]:
		seed(4)
		var table := PenthouseBilliards.new()
		table.rack()
		table.strike(Vector2(1, 0.02), 5.0, 0.5)
		for i: int in rate * 15:
			table.advance(1.0 / rate)
		ends.append(table.at[9])
	check(ends[0].distance_to(ends[1]) < 0.001, "the frame rate changed a shot")
	var backs: Array[float] = []
	for tip: float in [-1.0, 0.0, 1.0]:
		var table := PenthouseBilliards.new()
		table.on[0] = 1
		table.on[1] = 1
		table.at[0] = Vector2(-0.6, 0)
		table.at[1] = Vector2(-0.1, 0)
		table.strike(Vector2.RIGHT, 2.0, tip)
		for i: int in 600:
			table.step()
		backs.append(table.at[0].x)
	check(backs[0] < backs[1] and backs[1] < backs[2], "draw and follow do nothing: %s" % [backs])


func test_play_billiards() -> void:
	var table := await enter("GamesTable")
	await stand(table, Vector3(0, 0, 1.6))
	var station := table.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.6).timeout
	var was: Vector2 = table.rules.at[0]
	Input.action_press(&"fire")
	await get_tree().create_timer(0.5).timeout
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return table.rules.is_moving(), 2.0, "the shot")
	await wait_until(func() -> bool: return not table.rules.is_moving() and table.doing == 0, 20.0, "the balls to stop")
	check(table.rules.at[0] != was, "the cue ball did not move")
	await press(&"leave")
	var state: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	var places: PackedVector2Array = table.rules.at.duplicate()
	table._rack(true)
	equal(table.rules.left(), 15, "balls after racking")
	table.restore(state)
	check(table.rules.at[0].distance_to(places[0]) < 0.001, "the layout was not remembered")
	# The last ball stays and fourteen join it.
	table._lay_out([[0, -0.5, 0.1], [4, 0.2, 0.2]])
	table._settle(false)
	equal(table.rules.left(), 15, "balls after the last one is left")
	check(table.rules.at[4].distance_to(Vector2(0.2, 0.2)) < 0.001, "the last ball moved")


# At real speed: Black thinks on another thread.
func test_chess_against_nobody() -> void:
	var table := await enter("GamesChess")
	await stand(table, Vector3(0.9, 0, 1.0))
	var station := table.get_node(^"Station") as PropStation
	equal(table.moves.size(), 22, "moves already played")
	station.use(game.player)
	await physics_frames(5)
	for square: String in ["d2", "f1"]:
		table._point_at(PenthouseChess.square(square))
		table._choose()
	equal(table.moves.size(), 23, "moves after yours")
	await get_tree().create_timer(3.6).timeout
	equal(table.moves.size(), 23, "Black moved while being watched")
	await press(&"extra") # Look away.
	await wait_until(func() -> bool: return table.moves.size() == 24, 4.0, "Black to move")
	await press(&"extra")
	await press(&"leave")
	var state: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	var board: PackedInt32Array = table.rules.board.duplicate()
	var none: Array[String] = []
	table._play_again(none)
	table.restore(state)
	equal(table.rules.board, board, "the board after coming back")
	# Leaving the floor in the middle of a thought.
	table._point_at(PenthouseChess.square("a4"))
	table._choose()
	for move: int in table.rules.legal():
		table._move(move)
		break
	game.floors.unload_floor()
	await physics_frames(3)


func test_mix_a_drink() -> void:
	var bar := await enter("GamesBar")
	await stand(bar, Vector3(0, 0, -0.75))
	(bar.get_node(^"Station") as PropStation).use(game.player)
	await get_tree().create_timer(0.3).timeout # The button must be seen up first.
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bar.mix.get(0, 0.0) > 0.4, 3.0, "gin to pour")
	Input.action_release(&"fire")
	await physics_frames(5)
	bar.mix.assign({0: 2.0, 7: 1.0, 8: 1.0})
	await press(&"extra")
	bar._shake()
	await wait_until(func() -> bool: return bar.shaken, 4.0, "the shaking")
	bar._strain()
	await wait_until(func() -> bool: return Hands.carried(bar) != null, 4.0, "the drink")
	var drink := Hands.carried(bar)
	equal(drink.title, "The Nine-Forty", "the drink")
	check(game.player.station == null, "still at the bar")
	equal(bar.tab.size(), 1, "drinks on the tab")
	for i: int in 4:
		drink.on_use.call(game.player)
	equal(drink.title, "Empty glass", "after drinking it")
	Hands.of(game.player).discard()
	for i: int in PenthouseDrinks.RECIPES.size():
		equal(PenthouseDrinks.find(PenthouseDrinks.RECIPES[i][1]), i, "a recipe")
	check(PenthouseDrinks.find({0: 1.0, 1: 1.0, 10: 3.0}) == -1, "a wild mix has a name")
	# Service only comes when nobody watches.
	bar._ring(game.player)
	game.player.place(bar.to_global(Vector3(1.3, 0.02, 1.0)), game.player.yaw)
	await look_at_point(bar.to_global(Vector3(1.32, 1.1, 0.08)))
	await get_tree().create_timer(3.0).timeout
	check(bar._served == null, "the drink came while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return bar._served != null, 5.0, "the ordered drink")


func test_darts() -> void:
	var board := await enter("GamesDarts")
	for sample: Array in [[Vector2.ZERO, 50], [Vector2(0, 0.012), 25], [Vector2(0, 0.103), 60], [Vector2(0, 0.165), 40],
			[Vector2(0.06, 0), 6], [Vector2(0, -0.06), 3], [Vector2(-0.06, 0), 11], [Vector2(0, 0.19), 0]]:
		equal(board.points_at(sample[0]), sample[1], "points at %s" % sample[0])
	(board.get_node(^"Station") as PropStation).use(game.player)
	await get_tree().create_timer(0.3).timeout # The button must be seen up first.
	Input.action_press(&"fire")
	await get_tree().create_timer(0.8).timeout
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return board.darts.size() == 1, 3.0, "a dart to land")
	await press(&"leave")
	board.left = 10
	board._before = 10
	board._land(Vector2(0, 0.103))
	equal(board.left, 10, "after going under zero")


func test_solitaire() -> void:
	var table := await enter("GamesCards")
	for deal: int in 30:
		table._deal(deal, true)
		var steps := 0
		while steps < 300 and (table._step_for_them() or (table.piles[1].size() > 0 and table.turn_stock())):
			steps += 1
			var cards := []
			for pile: Array in table.piles:
				cards.append_array(pile)
			cards.sort()
			if cards != range(52):
				check(false, "cards were lost")
				return
	table._deal(3, true)
	(table.get_node(^"Station") as PropStation).use(game.player)
	await physics_frames(3)
	await press(&"extra")
	equal(table.piles[1].size(), 1, "cards turned")
	await press(&"leave")
	var state: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.restore(state)
	equal(table.piles[1].size(), 1, "cards remembered")
	for suit: int in 4:
		table.piles[2 + suit] = range(suit * 13, suit * 13 + 13)
	check(table.is_won(), "four full piles are not a win")


func test_cupboards_and_globe() -> void:
	for id: String in ["GamesBackBar", "GamesGlobe", "GamesTableLamp"]:
		var prop := await enter(id)
		for node: Node in prop.find_children("*", "Interactable", true, false):
			if not node is ActivityStation:
				(node as Interactable).use(game.player)
		await physics_frames(20)
		prop.restore(prop.capture())
	Hands.of(game.player).discard()


## Somewhere to stand, from which the eyes can reach each usable thing.
func test_everything_is_in_reach() -> void:
	await enter("GamesTable")
	var space := game.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = Player.STAND_HEIGHT - 0.1
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Games"):
			continue
		for node: Node in prop.find_children("*", "Interactable", true, false):
			var thing := node as Interactable
			if not thing.enabled or thing is Seat:
				continue
			var found := false
			var middle := thing.global_position
			for i: int in 72:
				var from := middle + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * (0.6 + 0.45 * (i / 24))
				from.y = game.floors.floor_root.global_position.y + 0.06
				var room := PhysicsShapeQueryParameters3D.new()
				room.shape = body
				room.transform.origin = from + Vector3.UP * body.height / 2.0
				if not space.intersect_shape(room, 1).is_empty():
					continue
				var eye := from + Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP - 0.06)
				var ray := PhysicsRayQueryParameters3D.create(eye, eye + (middle - eye).normalized() * Player.REACH, 1 | Interactable.LAYER)
				ray.collide_with_areas = true
				if space.intersect_ray(ray).get("collider") == thing:
					found = true
					break
			check(found, "cannot reach \"%s\" on %s" % [thing.prompt, prop.name])
	await get_tree().create_timer(0.5).timeout # Quitting at once upsets the sounds just started.
