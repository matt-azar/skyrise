extends CathedralSuite
## The nave and narthex of the cathedral.


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing says " + prompt)
	return null


func test_cathedral_nave_candles_stay_lit() -> void:
	var stand_ := await enter("NaveVotives") as CathedralNaveVotives
	await stand(stand_, Vector3(0, 0, 1.15))
	await use(stand_._handles[5], "a burning candle")
	equal(stand_.total, 0, "somebody else's candle was counted")
	await use(stand_._handles[6], "an unlit candle")
	await wait_until(func() -> bool: return stand_.is_lit(6), 4.0, "the candle to catch")
	check(cathedral().has_kept("candle"), "not in the round book")
	equal(stand_._count.text, "1,305", "the count")
	var saved: Variant = JSON.parse_string(JSON.stringify(stand_.capture()))
	stand_.mine.clear()
	stand_.restore(saved)
	check(stand_.is_lit(6), "it went out")
	for i: int in 44:
		if not stand_.is_lit(i):
			stand_.mine.append(i)
	stand_.restore(stand_.capture())
	check(stand_.mine.is_empty() and stand_.total == 1, "a full stand was not cleared")


func test_cathedral_nave_labyrinth_knows_when_it_is_walked() -> void:
	var maze := await enter("NaveLabyrinth") as CathedralNaveLabyrinth
	await stand(maze, Vector3(0.0, 0, 0.0))
	await get_tree().create_timer(0.3).timeout
	equal(maze.walked, 0, "standing in the middle counted as walking there")
	for i: int in range(0, maze._path.size(), 4):
		game.player.place(maze.to_global(Vector3(maze._path[i].x, 0.02, maze._path[i].y)))
		await physics_frames(5)
		if i == 200:
			check(maze.walked > 180, "it lost the walker at %d" % maze.walked)
			check(not cathedral().has_kept("labyrinth"), "done too soon")
	await stand(maze, Vector3.ZERO)
	await wait_until(func() -> bool: return maze.times == 1, 2.0, "the middle")
	check(cathedral().has_kept("labyrinth"), "not in the round book")
	await stand(maze, Vector3(4.5, 0, 0))
	await wait_until(func() -> bool: return maze.walked == 0, 2.0, "the floor to clear")


func test_cathedral_nave_labyrinth_path_is_clear() -> void:
	var maze := await enter("NaveLabyrinth") as CathedralNaveLabyrinth
	for i: int in range(0, maze._path.size(), 5):
		var at := maze.to_global(Vector3(maze._path[i].x, 0.03, maze._path[i].y))
		game.player.place(at)
		check(not game.player.test_move(game.player.global_transform, Vector3.UP * 0.05), "something stands on the path at %d" % i)


func test_cathedral_nave_font_and_names() -> void:
	var font := await enter("NaveFont") as CathedralNaveFont
	await stand(font, Vector3(-1.42, 0, 0.7)) # By the wall, off the step.
	await use(font._pull, "the lead gull")
	await wait_until(func() -> bool: return font._part >= 1.0, 5.0, "the cover to rise")
	await stand(font, Vector3(0.95, 0.17, 0))
	await use(font._dip, "the water")
	equal(font.touches, 1, "the water was not touched")
	var book := await enter("NaveFontBook") as CathedralNaveFontBook
	await stand(book, Vector3(0, 0, 0.8))
	await use(book._station, "the font book")
	check(book._station.in_use(), "the book did not open")
	for i: int in book.entries.size(): # Sort each name by carrying letters, as a player would.
		var row := book.row
		var wanted := String(book.entries[row].name)
		for at: int in wanted.length():
			var from := at
			while book.letters[row][from] != wanted[at]:
				from += 1
			if from == at:
				continue
			while book.place != from:
				book.step(1 if book.place < from else -1)
			await press(&"fire")
			while book.place != at:
				await press(&"left")
			await press(&"fire")
		check(book.is_right(row), "%s is not %s" % [book.letters[row], wanted])
	check(book.is_mended() and cathedral().has_kept("font"), "the names are not mended")
	await press(&"leave")


func test_cathedral_nave_round_book_ticks() -> void:
	var desk := await enter("NaveRoundDesk") as CathedralNaveRoundBook
	await stand(desk, Vector3(0, 0, 0.85))
	await use(desk._station, "the round book")
	check(desk._station.in_use(), "the book did not open")
	await press(&"leave")
	for id: String in Cathedral.ROUND:
		check(desk._where.has(id), "the book doesn't say where to " + id)
	var guide := await enter("NaveGuide") as CathedralNaveGuide
	await stand(guide, Vector3(0, 0, 0.85))
	await use(guide._station, "the guide")
	await press(&"right")
	equal(guide.storey, 2, "the next storey")
	await press(&"leave")


func test_cathedral_nave_pews() -> void:
	var things := await enter("NavePewThings") as CathedralNavePewThings
	var board := await enter("NaveHymnBoardSouth") as CathedralNaveHymnBoard
	await stand(board, Vector3(0.0, 0, 1.5))
	await use(_handle(board, "Change"), "the hymn board")
	equal(int(board.rows[0]), 277, "the next hymn")
	var seat := (await enter("NavePewsNorth_2_1")).find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	await settle()
	var hymnal := _handle(things, "Open a hymnal")
	hymnal.use(game.player)
	check(things._station.in_use(), "the hymnal stayed shut")
	equal(int(things._hymns[things.hymn].number), 277, "it opened at another hymn than the board's")
	await press(&"right")
	equal(int(things._hymns[things.hymn].number), 302, "the next page")
	await press(&"leave")
	things._handles[0].use(game.player)
	check(things.down.has(0) and things._knees[0].enabled, "no hassock to kneel on")
	things.restore(things.capture())
	check(things.down.has(0), "not remembered")


func test_cathedral_nave_pulpit_can_be_climbed() -> void:
	var pulpit := await enter("NavePulpit") as CathedralNavePulpit
	await stand(pulpit, Vector3(-1.03, 0, 2.9))
	game.player.place(game.player.global_position, 0.0, 0.0) # North, up the steps.
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return pulpit.to_local(game.player.global_position).z < 0.05, 5.0, "the top of the steps")
	Input.action_release(&"forward")
	check(absf(pulpit.to_local(game.player.global_position).y - 1.3) < 0.08, "not on the landing")
	game.player.place(game.player.global_position, -PI / 2.0, 0.0) # East, into the pulpit.
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return pulpit.to_local(game.player.global_position).x > -0.15, 4.0, "the pulpit")
	Input.action_release(&"forward")
	check(pulpit._preacher == game.player, "nobody is preaching")
	await settle()
	await use(_handle(pulpit, "Say"), "the desk")
	pulpit.say(1)
	await wait_until(func() -> bool: return pulpit._voice.line.ends_with("echo_there"), 4.0, "the answer")
	await use(_handle(pulpit, "Turn the glass"), "the hourglass")


func test_cathedral_nave_west_doors() -> void:
	var doors := await enter("NaveWestDoors") as CathedralNaveWestDoors
	await stand(doors, Vector3(0.45, 0, 1.25))
	await use(doors._wicket, "the wicket")
	check(doors.is_open, "the wicket is shut")
	await get_tree().create_timer(1.3).timeout
	await use(doors._brick_handle, "the loose brick")
	await get_tree().create_timer(0.7).timeout
	await use(doors._look, "the gap")
	check(doors._look.in_use(), "nobody looked out")
	await press(&"leave")
	check(not doors.brick_out, "the draft still comes in")


func test_cathedral_nave_corona_comes_down() -> void:
	var winch := await enter("NaveWinch") as CathedralNaveWinch
	await stand(winch, Vector3(0.2, 0, 1.0))
	await settle()
	check(winch._iron != null, "no crown on the rope")
	check((winch._iron.global_position - winch.global_position).length() > 4.0 and absf(winch._iron.global_position.x) < 0.05 and absf(winch._iron.global_position.z - 8.15) < 0.05, "it doesn't hang over the middle way: %s" % winch._iron.global_position)
	await use(winch._use, "the winch")
	await wait_until(func() -> bool: return winch.lowered and not winch._moving, 9.0, "the corona")
	check(winch._iron.global_position.y - winch.global_position.y < 1.2, "it still hangs")
	winch.touch()
	await get_tree().create_timer(1.8).timeout
	check(not winch._flames.is_lit(3), "still burning")
	winch.touch()
	await get_tree().create_timer(2.2).timeout
	check(winch._flames.is_lit(17), "still dark")
	winch.turn()
	await wait_until(func() -> bool: return not winch._moving, 9.0, "the corona going up")
	await stand(winch, Vector3(winch.corona[0], 0, winch.corona[2]))
	winch.turn()
	check(not winch.lowered, "it came down on somebody")


func test_cathedral_nave_small_things() -> void:
	var staff := await enter("NaveStaff") as Prop
	await stand(staff, Vector3(0, 0, 1.0))
	await use(_handle(staff, "Take"), "the staff")
	check(Hands.has(staff, "cathedral_staff"), "empty hands")
	Hands.of(game.player).item.on_use.call(game.player)
	await get_tree().create_timer(1.0).timeout
	await use(_handle(staff, "Put"), "the pegs")
	check(not Hands.has(staff, "cathedral_staff"), "the staff is still in hand")
	var alms := await enter("NaveAlms") as Prop
	await stand(alms, Vector3(0, 0, 0.9))
	await use(_handle(alms, "Put in"), "the alms box")
	equal(alms.call(&"capture"), 1, "coins given")
	var lectern := await enter("NaveLectern") as CathedralNaveLectern
	await stand(lectern, Vector3(0, 0, 0.85))
	await use(lectern._station, "the Bible")
	await press(&"right")
	equal(lectern.lesson, 1, "the next marker")
	await press(&"leave")


## Everything here is in one view of the nave, so it is kept light.
func test_cathedral_nave_is_light_to_draw() -> void:
	await enter("NaveVotives")
	var all := 0
	var most: Dictionary[String, int] = {}
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not prop.name.begins_with("Nave"):
			continue
		var count := 0
		for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh if node is MeshInstance3D else (node as MultiMeshInstance3D).multimesh.mesh if node is MultiMeshInstance3D else null
			var times := (node as MultiMeshInstance3D).multimesh.instance_count if node is MultiMeshInstance3D else 1
			if mesh != null and not mesh is TextMesh:
				count += mesh.get_faces().size() / 3 * times
		all += count
		most[String(prop.name)] = count
	var names := most.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return most[a] > most[b])
	print("triangles: %d  " % all, names.slice(0, 16).map(func(id: String) -> String: return "%s %d" % [id, most[id]]))
	check(all < 90000, "%d triangles close up, before the plainer versions for far away" % all)
