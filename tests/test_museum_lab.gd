extends TestSuite
## The museum's fossil laboratory.


func test_museum_lab_block_can_be_cleared_and_is_remembered() -> void:
	await start_game()
	var bench := await _add("museum_lab_prep")
	equal(bench.get("bench"), 0, "first block on the bench")
	check(bench.call("progress") < 0.02, "the first block should start covered")
	# Going over it with only the pick leaves dust and chips behind.
	_sweep(bench, MuseumRelief.Tool.PICK)
	check(bench.call("progress") < MuseumRelief.GOAL, "the pick alone finished the block")
	_sweep(bench, MuseumRelief.Tool.AIR)
	_sweep(bench, MuseumRelief.Tool.BRUSH)
	var clean: float = bench.call("progress")
	check(clean >= MuseumRelief.GOAL, "all three tools should finish it, not %f" % clean)
	bench.call("finish")
	await get_tree().create_timer(1.9).timeout
	check((bench.get("done") as Dictionary).has("trilobite"), "the finished block was not noted")
	bench.call("choose", 4)
	await get_tree().create_timer(0.7).timeout
	bench.call("work", MuseumRelief.Tool.PICK, Vector2(0.5, 0.5), 0.4)
	var before: float = bench.call("progress")
	var state: Variant = JSON.parse_string(JSON.stringify(bench.call("capture")))
	check(JSON.stringify(state).length() < 200000, "the saved blocks are too big")
	var again := await _add("museum_lab_prep")
	again.call("restore", state)
	equal(again.get("bench"), 4, "restored block")
	check(absf(float(again.call("progress")) - before) < 0.02, "restored work differs")
	check((again.get("done") as Dictionary).has("trilobite"), "restored block is not finished")


func test_museum_lab_bench_takes_mouse_and_keys() -> void:
	await start_game()
	var bench := await _add("museum_lab_prep")
	var station := bench.get_node(^"Station") as PropStation
	station.use(game.player)
	await get_tree().create_timer(0.7).timeout
	var press_two := InputEventKey.new()
	press_two.physical_keycode = KEY_1
	press_two.pressed = true
	station.pressed.emit(press_two)
	var spot := game.player.camera.unproject_position((bench.get("_work") as Node3D).global_position)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = spot
	click.pressed = true
	station.pressed.emit(click)
	await get_tree().create_timer(0.6).timeout
	check((bench.get("_touched") as Dictionary).has("trilobite"), "holding the mouse did not work the block")
	station.leave()
	check(not bench.is_processing(), "the bench should rest when nobody uses it")


func test_museum_lab_casting() -> void:
	await start_game()
	var table := await _add("museum_lab_casting")
	table.call("_next", game.player)
	await get_tree().create_timer(2.7).timeout
	table.call("_next", game.player)
	await get_tree().create_timer(1.5).timeout
	equal(table.get("stage"), 2, "setting")
	table.set("_timer", 0.01)
	await physics_frames(5)
	table.call("_next", game.player)
	table.call("_next", game.player)
	check(Hands.has(table, "cast_tooth"), "no cast in hand")
	table.call("_paint", ["Slate", "#4d565e"])
	table.call("_use_rack", game.player)
	equal(table.get("racked"), ["#4d565e"] as Array[String], "casts on the rack")
	check(Hands.carried(table) == null, "the cast should be on the rack")
	table.call("_use_rack", game.player)
	check(Hands.has(table, "cast_tooth"), "the cast would not come off the rack")


func test_museum_lab_machines() -> void:
	await start_game()
	for kind: String in ["museum_lab_magnifier", "museum_lab_lightbox", "museum_lab_jacket", "museum_lab_compressor", "museum_lab_hood",
			"museum_lab_coats", "museum_lab_drawers", "museum_lab_shelf", "museum_lab_tools"]:
		var thing := await _add(kind)
		for node: Node in thing.find_children("*", "Interactable", true, false):
			var used := node as Interactable
			check(not used.prompt.is_empty(), kind + " has a part with no words")
			used.use(game.player)
			await physics_frames(2)
		if thing.has_method("capture"):
			thing.call("restore", JSON.parse_string(JSON.stringify(thing.call("capture"))))


func _sweep(bench: Node3D, tool_used: int) -> void:
	for y: int in 24:
		for x: int in 32:
			bench.call("work", tool_used, Vector2((x + 0.5) / 32.0, (y + 0.5) / 24.0), 0.45 if tool_used == 0 else 0.1)


func _add(kind: String) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	game.floors.floor_root.add_child(made)
	made.global_position = game.player.global_position + Vector3(0, 0, -30)
	await physics_frames(2)
	return made
