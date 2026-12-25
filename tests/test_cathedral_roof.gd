extends CathedralSuite
## The cathedral's roof walk, the attic over the vault and the masons' lodge.


func _at(prop: Node3D, at: Vector3) -> PropStation:
	await stand(prop, at)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, station.prompt)
	equal(game.player.station, station, "station in use")
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.5, "the station to be ready")
	return station


func _step_away() -> void:
	await press(&"leave")
	check(game.player.station == null, "still at the work")
	await get_tree().create_timer(0.8).timeout # The view comes back to the player's eyes.


func _again(prop: Node) -> void:
	prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


## Works over the whole face in rows, as somebody patient would.
func _carve_all(stone: CathedralRoofRelief) -> void:
	for pass_: int in 6:
		for y: int in range(4, 126, 5):
			for x: int in range(4, 126, 6):
				stone.cut(Vector2(x, y) / 128.0, Vector2.RIGHT, 1 if pass_ < 4 else 0)


# At real speed: the tool and the wheel follow the player's own time.
func test_cathedral_roof_stone_is_carved_and_set() -> void:
	var banker := await enter("RoofBanker", 79) as CathedralRoofBanker
	await _at(banker, Vector3(0, 0, 0.95))
	await press(&"right")
	equal(banker.stone.design, "wave", "the drawing after one step")
	equal(banker.stone.progress(), 0.0, "progress on a fresh block")
	Input.action_press(&"fire")
	await wait_until(banker.stone.is_touched, 3.0, "the first chip")
	Input.action_press(&"right")
	await physics_frames(40)
	Input.action_release(&"right")
	Input.action_release(&"fire")
	equal(banker.stone.design, "wave", "the drawing changed after the first blow")
	_carve_all(banker.stone)
	check(banker.stone.progress() > 0.9, "carving everywhere only got to %.2f" % banker.stone.progress())
	await _step_away()
	var face := banker.stone.face.duplicate()
	_again(banker)
	var off := 0.0
	for i: int in face.size():
		off = maxf(off, absf(face[i] - banker.stone.face[i]))
	check(off < 0.0001, "the saved stone differs by %f" % off)
	await use(banker.get(&"_take") as Interactable, "the stone")
	check(Hands.has(self, "cathedral_stone"), "the stone is not in hand")
	check(banker.gone, "it is still on the banker")
	var heard: Array[Dictionary] = []
	cathedral().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"carved":
			heard.append(about))
	var niche := await enter("RoofNiche") as CathedralRoofNiche
	await stand(niche, Vector3(0, 0, 1.5))
	await wait_until(func() -> bool: return (niche.get(&"_place") as Interactable).prompt.begins_with("Set"), 2.0, "the niche to notice")
	await use(niche.get(&"_place") as Interactable, "the niche")
	check(not niche.stone.is_empty() and not Hands.has(self, "cathedral_stone"), "the stone was not set")
	equal(heard, [{"design": "wave"}] as Array[Dictionary], "news of it")
	await wait_until(func() -> bool: return cathedral().has_kept("carving"), 5.0, "the round book")
	_again(niche)
	_again(banker)
	await physics_frames(2)
	check(banker.gone, "the stone came back although it is up")
	check(not niche.stone.is_empty(), "the niche forgot")


func test_cathedral_roof_stone_never_goes_past_the_drawing() -> void:
	var stone := CathedralRoofRelief.new()
	for id: String in CathedralRoofRelief.designs():
		stone.choose(id)
		stone.face.fill(1.0)
		check(not stone.is_touched(), "a fresh block was touched")
		_carve_all(stone)
		var target: PackedFloat32Array = stone.get(&"_target")
		for i: int in target.size():
			if stone.face[i] < target[i] - 0.001:
				check(false, "%s was cut too deep" % id)
				break
		check(stone.progress() > 0.85, "%s only got to %.2f" % [id, stone.progress()])
	await get_tree().process_frame


# At real speed: the tool and the wheel follow the player's own time.
func test_cathedral_roof_crane_lifts_and_swings_in() -> void:
	var crane := await enter("RoofCrane", 79) as CathedralRoofCrane
	await _at(crane, Vector3(0, 0, 2.1))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return crane.hung > CathedralRoofCrane.LOW + 0.3, 8.0, "the load to rise")
	Input.action_release(&"forward")
	await physics_frames(90)
	var held := crane.hung
	await physics_frames(30)
	equal(crane.hung, held, "the pawl did not hold")
	crane.hung = CathedralRoofCrane.HIGH - 0.05
	Input.action_press(&"forward")
	await wait_until(crane.is_up, 6.0, "the top")
	Input.action_release(&"forward")
	await physics_frames(60)
	await _step_away()
	await stand(crane, Vector3(-6.1, 0, -1.2))
	await use(crane.get(&"_swing") as Interactable, "the load")
	await physics_frames(300)
	game.player.yaw += PI # Nobody looks.
	await wait_until(func() -> bool: return crane.landed == 1, 8.0, "the load to be put to one side")
	_again(crane)
	equal(crane.landed, 1, "loads up")
	crane.restore({"landed": 4.0})
	check((crane.get(&"_seat") as Seat).enabled, "nobody can sit in Tolliver's chair")


func test_cathedral_roof_arches_are_drawn() -> void:
	var floor_ := await enter("RoofTracing", 79) as CathedralRoofTracing
	await _at(floor_, Vector3(0, 0, 1.5))
	for which: int in 5:
		floor_.call(&"_choose", which)
		for arc: CathedralRoofTracing.Arc in floor_.plan(which):
			floor_.cursor = arc.pin
			floor_.set_point()
			floor_.cursor = arc.at(0.0)
			floor_.set_point()
			for i: int in 24:
				floor_.move(arc.at((i + 1) / 24.0) - floor_.cursor)
			floor_.set_point()
		check(which in floor_.solved, "%s was not recognized" % CathedralRoofTracing.TITLES[which])
	await physics_frames(3)
	_again(floor_)
	equal(floor_.solved.size(), 5, "drawings kept")
	equal(floor_.arcs.size(), 4, "sweeps kept")
	await press(&"extra")
	equal(floor_.arcs.size(), 0, "sweeps after rubbing out")
	await _step_away()


func test_cathedral_roof_gargoyle_runs_when_cleared() -> void:
	var spout := await enter("RoofSpout", 78) as CathedralRoofSpout
	await stand(spout, Vector3(0, 0, 1.6))
	check(not spout.is_running(), "it runs already")
	for i: int in 3:
		await use(_handle(spout, "Clear the leaves from the hopper"), "the hopper")
	check(spout.is_running(), "no water")
	spout.water = 0.0
	await physics_frames(5)
	await stand(spout, Vector3(0.9, 0, 1.4))
	await use(_handle(spout, "Work the pump"), "the pump")
	check(spout.is_running(), "the pump sent nothing up")
	_again(spout)
	equal(spout.leaves, 0, "leaves after coming back")


func test_cathedral_roof_kite_follows_the_weathercock() -> void:
	var kite := await enter("RoofKite", 78) as CathedralRoofKite
	await stand(kite, Vector3(-0.3, 0, -1.6))
	var string := _handle(kite, "Tug the string")
	for i: int in 3:
		await wait_until(func() -> bool: return kite.gust() > 0.7, 8.0, "a gust")
		await use(string, "the string")
	check(kite.is_free(), "still caught after %d tugs" % kite.tugs)
	await stand(kite, Vector3(0.62, 0, -1.3))
	await _at(kite, Vector3(0.62, 0, -1.3))
	await physics_frames(200)
	check((kite.get(&"_kite") as Node3D).position.length() > 9.0, "it does not fly")
	await _step_away()
	_again(kite)
	check(kite.is_free(), "it is caught again")
	var vane := await enter("RoofVane") as CathedralRoofVane
	var before := CathedralRoofVane.wind(self)
	await _at(vane, Vector3(0, 0, 1.4))
	Input.action_press(&"right")
	await physics_frames(80)
	Input.action_release(&"right")
	check(CathedralRoofVane.wind(self).angle_to(before) > 0.4, "the wind did not come round")
	await _step_away()


func test_cathedral_roof_chess_has_one_mate_each() -> void:
	var chess := await enter("RoofChess", 79) as CathedralRoofChess
	for i: int in CathedralRoofChess.BOARDS.size():
		var mates := 0
		var answer := -1
		for move: int in PenthouseChess.new(CathedralRoofChess.BOARDS[i]).legal():
			var after := PenthouseChess.new(CathedralRoofChess.BOARDS[i])
			after.play(move)
			if after.in_check() and after.legal().is_empty():
				mates += 1
				answer = move
		equal(mates, 1, "mates on board %d" % i)
		if i == 0:
			chess.touch(PenthouseChess.from_of(answer))
			chess.touch(PenthouseChess.to_of(answer))
			check(chess.done, "the mate was not seen")
			_again(chess)
			equal(chess.board, 1, "the next board")


func test_cathedral_roof_ladder_goes_up_and_down() -> void:
	var ladder := await enter("RoofLadder", 79)
	await stand(ladder, Vector3(0, 0, 1.0))
	await use(_handle(ladder, "Climb the ladder"), "the ladder")
	await wait_until(func() -> bool: return not game.player.frozen, 6.0, "the top")
	await physics_frames(20)
	check(absf(game.player.global_position.y - ladder.global_position.y - 2.0) < 0.1, "not on the planks but at %.2f" % (game.player.global_position.y - ladder.global_position.y))
	var owl := await enter("RoofOwl")
	await stand(owl, Vector3(0, -1.1, 1.0))
	await use(_handle(owl, "Knock, and look in"), "the owl's box")
	await get_tree().create_timer(1.5).timeout
	await stand(ladder, Vector3(0, 2.0, -1.3))
	await use(_handle(ladder, "Climb down"), "the way down")
	await wait_until(func() -> bool: return not game.player.frozen, 6.0, "the floor")
	await physics_frames(20)
	check(absf(game.player.global_position.y - ladder.global_position.y) < 0.1, "not on the floor")


func test_cathedral_roof_small_things_answer() -> void:
	var tea := await enter("RoofLodgeTea", 79) as CathedralRoofTea
	await stand(tea, Vector3(0, 0, 1.0))
	await use(_handle(tea, "Light the stove"), "the stove")
	tea.heat = CathedralRoofTea.BOILS
	await physics_frames(5)
	await use(_handle(tea, "Pour a mug of tea"), "the kettle")
	check(Hands.has(self, "cathedral_tea"), "no tea")
	Hands.of(game.player).discard()
	var hoist := await enter("RoofHoist") as CathedralRoofHoist
	await stand(hoist, Vector3(-0.3, 0, 1.2))
	await use(_handle(hoist, "Haul on the chain"), "the chain")
	await wait_until(func() -> bool: return hoist.up > 0.24, 3.0, "the stone to rise")
	var peg := await enter("RoofPeg") as CathedralRoofPeg
	await stand(peg, Vector3(0, 0, 1.2))
	for i: int in 4:
		await use(_handle(peg, "Drive the peg home"), "the peg")
		await get_tree().create_timer(1.1).timeout
	equal(peg.blows, 4, "blows")
	var eye := await enter("RoofEye") as CathedralRoofEye
	await _at(eye, Vector3(1.1, 0, 0))
	check(eye.is_open, "the lid is shut")
	await press(&"fire")
	check((eye.get(&"_petals") as CPUParticles3D).emitting, "no petals")
	await _step_away()
	var radio := await enter("RoofTrunk") as CathedralRoofRadio
	await _at(radio, Vector3(0, 0, 1.0))
	radio.dial = CathedralRoofRadio.PLACES[0]
	await physics_frames(10)
	check(Captions.showing(self).contains("Sund"), "no forecast")
	await _step_away()
	var gull := await enter("RoofGull", 78)
	await stand(gull, Vector3(0, -1.2, 1.3))
	await use(_handle(gull, "Pat the gull"), "the gull")
	game.player.yaw += PI
	await wait_until(func() -> bool: return bool(gull.get(&"turned")), 5.0, "the gull to turn its back")


func test_cathedral_roof_grindstone_and_telescope() -> void:
	var stone := await enter("RoofGrindstone", 79) as CathedralRoofGrindstone
	await _at(stone, Vector3(0, 0, 1.2))
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return stone.keen > 0.3, 6.0, "sparks")
	Input.action_release(&"fire")
	await _step_away()
	var glass := await enter("RoofTelescope", 78) as CathedralRoofTelescope
	await _at(glass, Vector3(0, 0, 0.95))
	await press(&"fire")
	glass.point_at(CathedralRoofTelescope.LAMP)
	await wait_until(func() -> bool: return glass.seen, 14.0, "the far lamp to be counted")
	await _step_away()
