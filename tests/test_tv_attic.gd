extends TestSuite
## Vesper Television: the puppet studio, the green room and the scene dock.

const Checkers := preload("res://game/props/tv_studio/green/checkers.gd")


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D


func _arrive() -> void:
	await start_on(45)


func test_puppets_speak_answer_and_remember() -> void:
	await _arrive()
	var stage := _prop("TvAtStage")
	var puppet_station := stage.get_node(^"Station") as PropStation
	game.player.place(stage.to_global(Vector3(0, 0, -1.4)), stage.rotation.y + PI)
	puppet_station.use(game.player)
	await get_tree().create_timer(0.3).timeout
	stage.call(&"choose", &"moth")
	stage.call(&"change_scene")
	var puppet := stage.get_node(^"Moth") as AtticPuppet
	var before := puppet.position
	Input.action_press(&"right")
	await get_tree().create_timer(0.5).timeout
	Input.action_release(&"right")
	check(puppet.position.x > before.x + 0.1, "the puppet did not follow the stick")
	await press(Hands.USE)
	await get_tree().create_timer(0.2).timeout
	check(Captions.showing(stage).begins_with("Mr. Dimly: "), "the moth did not say its line")
	puppet_station.leave()
	var saved: Variant = stage.call(&"capture")
	stage.call(&"change_scene")
	stage.call(&"restore", saved)
	equal(stage.get(&"scene"), 1, "scene after coming back")
	# Every line and backdrop the scenes name exists.
	for scene: Dictionary in stage.get_script().scenes():
		for kind: StringName in AtticPuppet.KINDS:
			check((scene.lines[String(kind)] as Array).size() > 1, "%s has too little to say in %s" % [kind, scene.id])
	check(TvNet.of(stage).has(&"cam6"), "camera 6 is not wired in")


func test_the_tune_wakes_the_moon() -> void:
	await _arrive()
	for note: int in [0, 4, 7, 9, 7, 4, 2, 0]:
		_prop("TvAtPiano").call(&"play_note", note)
	check(_prop("TvAtWindow").get(&"awake"), "the moon slept through its tune")
	await wait_until(func() -> bool: return _prop("TvAtMusicBox").get(&"is_open"), 3.0, "the music box to answer")


func test_checkers_moves_only_unwatched() -> void:
	await _arrive()
	var board := _prop("TvGrCheckers")
	var start: Array = (board.get(&"board") as Array).duplicate()
	equal(Checkers.moves(start, 1).size(), 7, "first moves")
	board.set(&"_picked", 5 * 8 + 2)
	check(board.call(&"move_to", 4 * 8 + 3), "a plain move was refused")
	check(not board.get(&"my_turn"), "it should be nobody's turn")
	game.player.place(board.global_position + Vector3(0, -0.7, 1.3), 0.0, -0.6)
	await get_tree().create_timer(1.6).timeout
	check(not board.get(&"my_turn"), "a piece moved while watched")
	game.player.place(game.player.global_position, PI, 0.0)
	await wait_until(func() -> bool: return board.get(&"my_turn"), 6.0, "nobody to move")
	var last: Array = board.get(&"last_move")
	equal(last.size(), 2, "squares of the last move")
	equal((board.get(&"board") as Array)[last[1]], -1, "the piece that moved")
	# Two kings that chase each other for ever end in a draw.
	var kings: Array = []
	kings.resize(64)
	kings.fill(0)
	kings[7 * 8 + 0] = 2
	kings[0 * 8 + 7] = -2
	board.call(&"restore", {"board": kings, "mine": true, "over": false})
	equal(board.get(&"quiet"), 0, "an old save has no count")
	board.set(&"quiet", 78)
	board.set(&"_picked", 7 * 8 + 0)
	check(board.call(&"move_to", 6 * 8 + 1), "the king was refused")
	board.call(&"their_move")
	check(board.get(&"over"), "the game goes on for ever")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(board.call(&"capture")))
	board.call(&"restore", saved)
	equal(board.get(&"quiet"), 80, "the count after loading")
	board.call(&"set_up")
	# A jump takes the piece, and must be taken.
	var small: Array = []
	small.resize(64)
	small.fill(0)
	small[5 * 8 + 2] = 1
	small[4 * 8 + 3] = -1
	small[7 * 8 + 0] = 1
	var jumps := Checkers.moves(small, 1)
	equal(jumps.size(), 1, "moves with a jump waiting")
	equal(Checkers.after(small, jumps[0])[4 * 8 + 3], 0, "the piece that was jumped")


func test_guest_book_paint_and_flats_are_remembered() -> void:
	await _arrive()
	var book := _prop("TvGrGuestBook")
	book.call(&"sign_name", "  Somebody  ")
	equal((book.get(&"names") as Array)[0], "Somebody", "the signature")
	_prop("TvSdRack").call(&"slide", 2)
	_prop("TvSdEasel").call(&"stroke", Vector2(0.2, 0.8), Vector2(0.8, 0.8), Color("d8703c"))
	var painted: String = _prop("TvSdEasel").call(&"capture")
	await game.floors.load_floor(1)
	await game.floors.load_floor(45)
	equal((_prop("TvGrGuestBook").get(&"names") as Array)[0], "Somebody", "the signature later")
	check((_prop("TvSdRack").get(&"out") as Array)[2], "the storm slid back in")
	equal(_prop("TvSdEasel").call(&"capture"), painted, "the painting later")
	await get_tree().create_timer(0.6).timeout # Sounds of the new floor begin, so they can end.


func test_cups_and_the_boulder() -> void:
	await _arrive()
	var urn := _prop("TvGrUrn")
	(urn.get_node(^"Pour") as Interactable).use(game.player)
	await wait_until(func() -> bool: return (urn.get_node(^"Pick") as Interactable).enabled, 4.0, "the tea")
	(urn.get_node(^"Pick") as Interactable).use(game.player)
	check(Hands.has(self, "cup"), "no cup in hand")
	for i: int in 4:
		Hands.of(game.player).item.on_use.call(game.player)
	check(Hands.has(self, "empty_cup"), "the cup is not empty")
	Hands.of(game.player).discard()
	(_prop("TvSdBoulder").get_node(^"Lift") as Interactable).use(game.player)
	game.player.place(Vector3(15.5, Building.elevation(45) + 0.02, 3.0), PI, 0.2)
	await physics_frames(2)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the throw")
	var rock := game.floors.floor_root.find_children("Dropped", "", false, false)
	check(not rock.is_empty() and (rock[0] as RigidBody3D).linear_velocity.length() > 4.0, "the boulder was not thrown")


## Parts made in different ways used to vanish when they were joined.
func test_joined_parts_all_survive() -> void:
	var node := Node3D.new()
	add_child(node)
	AtticKit.lathe(node, [Vector2(0.02, 0.0), Vector2(0.02, 0.5)], Vector3(-0.5, 0, 0), "#9a5a34 r0.6")
	AtticKit.rounded(node, Vector3.ONE * 0.1, 0.01, Vector3.ZERO, "#9a5a34 r0.6")
	AtticKit.tube(node, [Vector3(0.5, 0, 0), Vector3(0.5, 0.5, 0)], 0.01, "#9a5a34 r0.6")
	var before := 0
	for part: Node in node.get_children():
		before += (part as MeshInstance3D).mesh.get_faces().size()
	AtticKit.fuse(node)
	var joined := node.get_child(node.get_child_count() - 1) as MeshInstance3D
	equal(joined.mesh.get_faces().size(), before, "corners after joining")
	node.queue_free()
