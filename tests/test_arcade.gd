extends TestSuite
## The arcade's machines, their games and their scores.

const BUTTONS: Array[StringName] = [&"left", &"right", &"forward", &"back", &"fire", &"extra"]


func test_machines_are_valid() -> void:
	var data := Building.read_json(ArcadeMachines.PATH)
	var problems := SchemaCheck.check(data, Building.read_json("res://data/schema/arcade.schema.json"))
	check(problems.is_empty(), "\n".join(problems))
	for id: String in ArcadeMachines.all():
		var facts := ArcadeMachines.machine(id)
		check(ResourceLoader.exists(ArcadeMachines.GAMES + String(facts.game) + ".gd"), id + " has no game")
		check(ResourceLoader.exists("res://game/props/arcade/%s.tscn" % id), id + " has no scene")
		if facts.has("program"):
			check(FileAccess.file_exists("res://game/arcade/roms/%s.ch8" % facts.program), id + " has no program")


## Somebody mashes every button for a minute. Script errors fail the test.
func test_original_games_survive_mashing() -> void:
	for id: String in ArcadeMachines.all():
		if not ArcadeMachines.machine(id).has("program"):
			var played := _mash(id, 3600)
			check(played.x > 0, id + " never gave a point")
			check(played.y > 0, id + " never ended")


func test_public_domain_games_survive_mashing() -> void:
	for id: String in ArcadeMachines.all():
		if ArcadeMachines.machine(id).has("program"):
			var game := _new_game(id)
			_mash_game(game, 900)
			var computer: Chip8 = game.get(&"_machine")
			equal(computer.unknown, 0, id + ": unknown instruction")
			check(computer.dots.count(1) > 0, id + " drew nothing")
			game.free()


func test_chip8_follows_the_rules() -> void:
	# 200 + 100 carries, 5 - 7 borrows, 0x81 shifts right, then 254 as digits.
	var program := PackedByteArray([
		0x60, 200, 0x61, 100, 0x80, 0x14, 0x82, 0xF0, 0x63, 5, 0x64, 7, 0x83, 0x45, 0x85, 0xF0,
		0x67, 0x81, 0x86, 0x76, 0x88, 0xF0, 0xA3, 0x00, 0x69, 254, 0xF9, 0x33, 0x22, 0x20, 0x12, 0x1E,
		0xAA, 0x00, 0x00, 0xEE,
	])
	var computer := Chip8.new(program)
	computer.frame(100)
	check(computer.halted and computer.unknown == 0, "did not finish")
	equal(computer.registers[0], 44, "sum")
	equal(computer.registers[2], 1, "carry")
	equal(computer.registers[3], 254, "difference")
	equal(computer.registers[5], 0, "borrow")
	equal(computer.registers[6], 0x40, "shift")
	equal(computer.registers[8], 1, "bit shifted out")
	equal(Array(computer.memory.slice(0x300, 0x303)), [2, 5, 4], "decimal digits")
	equal(computer.index, 0xA00, "the subroutine")
	# Drawing the same digit twice leaves nothing, and says so.
	computer = Chip8.new(PackedByteArray([0x60, 62, 0xF1, 0x29, 0xD0, 0x05, 0xD0, 0x05, 0x12, 0x08]))
	for i: int in 3:
		computer.step()
	equal(computer.dots.count(1), 14, "dots in a zero across the edge")
	computer.step()
	equal(computer.dots.count(1), 0, "dots after drawing it again")
	equal(computer.registers[15], 1, "collision")


func test_flippers_reach_the_top() -> void:
	var game := _new_game("blackout")
	game.begin()
	for i: int in 30:
		game.step()
	var ball: RefCounted = (game.get(&"_balls") as Array)[0]
	var highest := 800.0
	ball.set(&"at", Vector2(160, 690))
	ball.set(&"motion", Vector2.ZERO)
	for i: int in 90:
		game.left_held = i > 5
		game.step()
		highest = minf(highest, (ball.get(&"at") as Vector2).y)
	check(highest < 260, "a flip only reached %d" % int(highest))
	game.free()


## Plays pinball with random flips and makes sure no ball leaves the table.
func test_pinballs_stay_on_the_table() -> void:
	var game := _new_game("blackout")
	var random := RandomNumberGenerator.new()
	random.seed = 3
	game.begin()
	for tick: int in 9000:
		if tick % 9 == 0:
			game.left_held = random.randf() < 0.4
			game.right_held = random.randf() < 0.4
			game.fire = random.randf() < 0.7
		if game.state != ArcadeGame.State.PLAYING:
			game.begin()
		game.step()
		for ball: RefCounted in game.get(&"_balls"):
			var at: Vector2 = ball.get(&"at")
			if at.x < 2 or at.x > 398 or at.y < 2 or at.y > 810:
				check(false, "ball left the table at %s" % at)
				game.free()
				return
	game.free()


## A car that rolls over the line after its time is up still gets the full time.
func test_a_late_checkpoint_costs_nothing() -> void:
	var game := _new_game("empty_avenue")
	game.begin()
	game.step()
	game.set(&"_at", 200.0 * 1500 - 50.0)
	game.set(&"_speed", 9000.0)
	game.set(&"_time", -2.5)
	(game.get(&"_cars") as Array).clear()
	var before := game.score
	game.step()
	equal(game.get(&"_stage"), 2, "stage")
	check(game.score >= before, "the checkpoint took points away")
	check(game.get(&"_time") > 30.0, "the late time was taken off the new time")
	game.free()


func test_pinball_says_what_to_do() -> void:
	var game := _new_game("blackout")
	game.begin()
	var said: Array[String] = []
	for tick: int in 260:
		game.step()
		if game.get(&"_notice") not in said:
			said.append(game.get(&"_notice"))
	check("HIT 6 YELLOW BREAKERS" in said, "the breakers were never named")
	for target: RefCounted in game.get(&"_targets"):
		game.call(&"_trip", target)
	equal(game.get(&"_notice"), "DISTRICT 1 RESTORED", "the display")
	for tick: int in 150:
		game.step()
	equal(game.get(&"_notice"), "HIT THE SUBSTATION", "the display later")
	game.free()


func test_a_swarm_tells_its_bonus() -> void:
	var game := _new_game("moth_hour")
	game.begin()
	game.set(&"_wave", 4)
	game.set(&"_swarm", true)
	game.set(&"_caught", 28)
	(game.get(&"_moths") as Array).clear()
	var before := game.score
	game.step()
	equal(game.score, before + 2800, "points for the swarm")
	check((game.get(&"_haul") as String).contains("2800"), "the bonus is not shown")
	game.free()


func test_playing_saves_scores_and_idle_screens_stop() -> void:
	await start_on(12)
	var station := _station("MothHour")
	var key := station.station_key()
	game.player.place(station.global_position + Vector3(0, 0, -1.0) + Vector3.DOWN * (station.global_position.y - Building.elevation(12) - 0.02))
	await physics_frames(3)
	await use(station, "the machine")
	equal(game.player.station, station, "station in use")
	equal(station.viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "screen while playing")
	equal(station.game.state, ArcadeGame.State.TITLE, "the press that walked up must not start the game")
	await settle()
	Input.action_press(&"fire")
	await settle()
	Input.action_release(&"fire")
	equal(station.game.state, ArcadeGame.State.PLAYING, "after pressing fire")
	station.game.score = 777770
	station.game.finish_game()
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	check(station.viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "the idle screen still draws")
	var clock := station.game.clock
	await physics_frames(10)
	equal(station.game.clock, clock, "an idle game went on")
	equal(Save.section("stations").get(key), [777770], "saved score")
	game.store()
	Save.reset()
	await start_game(false)
	station = _station("MothHour")
	equal(station.game.scores, [777770], "restored score")
	equal(station.game.table()[0], ["YOU", 777770], "top of the table")


func test_an_unfinished_game_counts() -> void:
	await start_on(12)
	var station := _station("NightWatch")
	var key := station.station_key()
	station.game.begin()
	station.game.score = 4200
	await game.floors.load_floor(1)
	equal(Save.section("stations").get(key), [4200], "score of the game left behind")


func _station(id: String) -> ArcadeStation:
	return game.floors.floor_root.get_node("Generated/Props/%s/Screen" % id) as ArcadeStation


func _new_game(id: String) -> ArcadeGame:
	var new_game := ArcadeMachines.make_game(id)
	add_child(new_game)
	return new_game


## Returns the best score and how many games ended.
func _mash(id: String, ticks: int) -> Vector2i:
	var new_game := _new_game(id)
	var ended := [0]
	new_game.scores_changed.connect(func(_scores: Array) -> void: ended[0] += 1)
	_mash_game(new_game, ticks)
	if ended[0] == 0:
		_mash_game(new_game, ticks * 4)
	var best: int = new_game.scores.max() if not new_game.scores.is_empty() else new_game.score
	new_game.free()
	return Vector2i(best, ended[0])


func _mash_game(new_game: ArcadeGame, ticks: int) -> void:
	seed(4)
	for tick: int in ticks:
		if tick % 10 == 0:
			for button: StringName in BUTTONS:
				if randf() < (0.03 if button == &"extra" else 0.4):
					Input.action_press(button)
				else:
					Input.action_release(button)
		new_game._read_controls()
		new_game.step()
	for button: StringName in BUTTONS:
		Input.action_release(button)
