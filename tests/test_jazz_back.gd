extends TestSuite
## Behind the stage at the Lull: tap, the board, the repair bench and the dressing room.


func back(prop: String) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/Back" + prop) as Node3D
	check(found != null, "no prop called Back" + prop)
	return found


func stand(prop: Node3D, at: Vector3, look := Vector3(0, 1, 0)) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)
	await look_at_point(prop.to_global(look))
	await physics_frames(2)


func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


## What a prop keeps, as a save file would give it back.
func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


func seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


func test_jazz_back_tap_shoes_follow_every_step() -> void:
	var shoes := await back("Shoes") as LullBackShoes
	await stand(shoes, Vector3(-0.36, 0, 0.8), Vector3(-0.36, 0.5, 0))
	await use(find(shoes, "Put on the tap shoes"), "the tap shoes")
	check(shoes.worn, "the shoes did not go on")
	game.player.place(shoes.to_global(Vector3(0, 0.02, 0.9)), PI, 0.0)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return shoes.steps >= 2, 4.0, "taps while walking")
	Input.action_release(&"forward")
	equal(shoes.underfoot((await back("TapFloor")).global_position), "board", "under the player on the tap floor")
	equal(shoes.underfoot((await back("DressRug")).global_position), "carpet", "under the player in the dressing room")
	equal(shoes.underfoot(shoes.global_position), "wood", "under the player in the band room")
	var state: Variant = saved(shoes)
	shoes.wear(false)
	var before := shoes.steps
	game.player.stepped.emit(3.0)
	equal(shoes.steps, before, "taps after taking them off")
	shoes.restore(state)
	check(shoes.worn, "the shoes were not remembered")
	shoes.wear(false)


## Four from Hatch, four from the player, and his next four say it back.
func test_jazz_back_trading_fours() -> void:
	var tap := await back("TapFloor") as LullBackTap
	tap.trades = 0
	tap.level = 0
	tap.answer = []
	await stand(tap, Vector3(0, 0.05, 1.2), Vector3(0, 0, 0))
	await use(find(tap, "Dance"), "the tap floor")
	await wait_until(tap.dancing, 2.0, "the dance to start")
	check(LullBackShoes.near(tap).worn, "the tap shoes were not lent")
	await wait_until(func() -> bool: return tap.turn == LullBackTap.Turn.HIS, 12.0, "Hatch's four")
	check(tap.his.size() >= 6, "Hatch played almost nothing")
	await wait_until(func() -> bool: return tap.turn == LullBackTap.Turn.MINE, 16.0, "the player's four")
	for which: StringName in [&"left", &"right", &"forward", &"back", &"left", &"right"]:
		await press(which)
		await seconds(0.35)
	check(tap.heard.size() >= 6, "the taps were not heard")
	await wait_until(func() -> bool: return tap.turn == LullBackTap.Turn.HIS, 16.0, "Hatch's reply")
	equal(tap.trades, 1, "trades")
	check(tap.answer.size() >= 5, "the answer was lost")
	var home := Lull.of(tap)
	check(home.has_marked("tap"), "the board was not told")
	var from := LullBackHatch.busiest(tap.answer)
	var first: Array = tap.answer.filter(func(hit: Array) -> bool: return float(hit[0]) >= from)[0]
	check(tap.his.any(func(hit: Array) -> bool: return absf(float(hit[0]) - (float(first[0]) - from)) < 0.13), "his reply does not take up the answer")
	await press(&"leave")
	await wait_until(func() -> bool: return not tap.dancing(), 2.0, "stepping off")
	var state: Variant = saved(tap)
	tap.trades = 0
	tap.answer = []
	tap.restore(state)
	equal(tap.trades, 1, "trades remembered")
	check(tap.answer.size() >= 5, "the answer was not remembered")
	LullBackShoes.near(tap).wear(false)


## With the band playing, the fours fall on its bars, and the speaker keeps up with the stage.
# At real speed: it compares two recordings that are playing.
func test_jazz_back_keeps_time_with_the_band() -> void:
	var tap := await back("TapFloor") as LullBackTap
	var speaker := await back("Speaker") as LullBackSpeaker
	var band := LullBand.of(tap)
	speaker.restore(2)
	band.play("after_youve_gone")
	await wait_until(func() -> bool: return band.beat_now() > 6.0, 12.0, "the band to start")
	await stand(tap, Vector3(0, 0.05, 1.2), Vector3(0, 0, 0))
	await use(find(tap, "Dance"), "the tap floor")
	await wait_until(func() -> bool: return tap.turn == LullBackTap.Turn.HIS, 16.0, "Hatch's four")
	var apart := fposmod(tap.beat() - band.beat_now(), 4.0)
	check(minf(apart, 4.0 - apart) < 0.15, "Hatch is %.2f beats off the band" % apart)
	check(absf(tap.speed() - float(band.about(band.tune).tempo)) < 0.1, "Hatch has another tempo than the band")
	await seconds(1.5)
	var heard: Array[Node] = speaker.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is LullRecord)
	check(heard.size() == 1 and (heard[0] as LullRecord).playing, "the speaker is silent")
	if heard.size() == 1:
		check(absf((heard[0] as LullRecord).clock - band.clock) < 0.3, "the speaker is behind the stage")
	speaker.restore(0)
	check(heard.is_empty() or not (heard[0] as LullRecord).playing, "the speaker plays while off")
	speaker.restore(2)
	await press(&"leave")
	band.stop()
	LullBackShoes.near(tap).wear(false)


func test_jazz_back_hatch_always_has_something_to_say() -> void:
	var dice := RandomNumberGenerator.new()
	for level: int in 6:
		for answer: Array in [[], [[0.0, 1.0], [1.0, 1.0], [2.5, 0.6], [5.0, 1.0]]]:
			for i: int in 12:
				dice.seed = i
				var phrase := LullBackHatch.phrase(level, answer, dice)
				check(phrase.size() >= 4, "an empty phrase at level %d" % level)
				check(phrase.all(func(hit: Array) -> bool: return float(hit[0]) >= 0.0 and float(hit[0]) < 15.6), "a hit outside his four")
	var lines: Dictionary = Building.read_json("res://data/voices/jazz_back.json").lines
	for id: String in ["hello", "again", "bye", "rest_1", "rest_2", "good_1", "good_2", "break", "few", "same", "busy", "steady", "around", "daring", "band"]:
		check(lines.has("hatch_" + id), "no line hatch_" + id)


## Things done appear in chalk behind the player's back, and a full board opens a locker.
func test_jazz_back_board_fills_unwatched() -> void:
	var board := await back("Board") as LullBackBoard
	var lockers := await back("Lockers") as LullBackLockers
	var home := Lull.of(board)
	await stand(board, Vector3(0, 0, 3.0), Vector3(0, 1.8, 0))
	Lull.mark(board, "cat")
	await seconds(1.5)
	check("cat" not in board.written, "the chalk moved while watched")
	await look_at_point(board.to_global(Vector3(0, 1, 9)))
	await wait_until(func() -> bool: return "cat" in board.written, 6.0, "the line about the cat")
	for id: String in Lull.NIGHT:
		Lull.mark(board, id)
	await wait_until(func() -> bool: return board.thanked, 60.0, "the last line")
	check(bool(home.memory.get("back_full", false)), "the full board was not remembered")
	await wait_until(func() -> bool: return lockers.yours, 5.0, "a locker for the player")
	var state: Variant = saved(board)
	home.memory.erase("night")
	board.restore({})
	equal(board.written.size(), 0, "lines after wiping")
	board.restore(state)
	equal(board.written.size(), Lull.NIGHT.size(), "lines remembered")


func test_jazz_back_trumpet_is_mended() -> void:
	var bench := await back("Bench") as LullBackBench
	await stand(bench, Vector3(0, 0, 0.9), Vector3(0, 0.95, 0))
	var mend := find(bench, "Mend the trumpet")
	await use(mend, "the trumpet")
	await seconds(0.6)
	for i: int in 6:
		await press(&"left" if i % 2 == 0 else &"right")
	equal(bench.step, LullBackBench.Step.LIFT, "after unscrewing the cap")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return bench.step == LullBackBench.Step.WIPE, 4.0, "the valve to come out")
	Input.action_release(&"forward")
	for i: int in 4:
		await press(&"left" if i % 2 == 0 else &"right")
	equal(bench.step, LullBackBench.Step.OIL, "after wiping")
	for i: int in 3:
		var had := bench.drops
		await press(&"fire")
		await wait_until(func() -> bool: return bench.drops > had, 3.0, "a drop of oil")
	await wait_until(func() -> bool: return bench.step == LullBackBench.Step.SEAT, 3.0, "the valve to be ready")
	await press(&"back")
	equal(bench.step, LullBackBench.Step.SEAT, "pushing it in turned the wrong way")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return absf(wrapf(bench.angle - LullBackBench.SLOT, -PI, PI)) < 0.12, 8.0, "the guide to find its slot")
	Input.action_release(&"right")
	await press(&"back")
	equal(bench.step, LullBackBench.Step.CLOSE, "after seating the valve")
	for i: int in 4:
		await press(&"right")
	equal(bench.step, LullBackBench.Step.DONE, "after closing it")
	await press(&"fire")
	await press(&"leave")
	var state: Variant = saved(bench)
	bench.restore({"step": 0})
	bench.restore(state)
	equal(bench.step, LullBackBench.Step.DONE, "the mended trumpet remembered")

	await seconds(0.5)
	await use(find(bench, "Trim a reed"), "the reed")
	await seconds(0.6)
	for i: int in 5:
		await press(&"fire")
		await seconds(0.7)
	await press(&"forward")
	await seconds(0.3)
	equal(bench.reeds, 1, "good reeds")
	await press(&"leave")
	await seconds(2.5)
	await use(find(bench, "Seat a new pad"), "the pad")
	await seconds(0.6)
	await press(&"fire")
	await wait_until(func() -> bool: return bench.pad_step == 1, 3.0, "the old pad to come out")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.pad_step == 2, 5.0, "the shellac to warm")
	Input.action_release(&"fire")
	await press(&"fire")
	await wait_until(func() -> bool: return bench.pad_step == 3, 3.0, "the pad to be seated")
	await press(&"fire")
	equal(bench.pads, 1, "pads replaced")
	await press(&"leave")


func test_jazz_back_iron_takes_the_creases_out() -> void:
	var iron := await back("Ironing") as LullBackIron
	await stand(iron, Vector3(0, 0, 0.75), Vector3(0, 0.9, 0))
	await use(find(iron, "Iron the jacket"), "the iron")
	await seconds(0.6)
	Input.action_press(&"fire")
	var up := true
	for row: int in 5:
		for way: StringName in ([&"left", &"right"] if up else [&"right", &"left"]).slice(0, 1):
			Input.action_press(way)
			await seconds(1.8)
			Input.action_release(way)
		Input.action_press(&"forward")
		await seconds(0.16)
		Input.action_release(&"forward")
		up = not up
	Input.action_release(&"fire")
	check(iron.creases.min() <= 0.0, "nothing was pressed: %s" % [iron.creases])
	await press(&"leave")
	var state: Variant = saved(iron)
	iron.restore(state)


func test_jazz_back_telephone_and_jackets() -> void:
	var phone := await back("Phone") as LullBackPhone
	await stand(phone, Vector3(0, 0, 0.8), Vector3(0, 1.4, 0))
	await use(find(phone, "Use the telephone"), "the telephone")
	phone.call_number(0)
	await wait_until(func() -> bool: return phone.calls.size() == 1, 14.0, "somebody to pick up")
	await press(&"leave")
	phone.restore(saved(phone))
	equal(phone.calls.size(), 1, "calls remembered")
	var rail := await back("Rail") as LullBackRail
	rail.wear(2)
	equal(rail.worn, 2, "the jacket worn")
	var state: Variant = saved(rail)
	rail.wear(-1)
	rail.restore(state)
	equal(rail.worn, 2, "the jacket remembered")
	rail.wear(-1)


## Every door, lid and drawer opens for a player standing in front, and is remembered.
func test_jazz_back_everything_opens() -> void:
	for prop: String in ["Lockers", "Icebox", "Counter", "Vanity", "Trunk", "Cases", "Blind1", "Curtain1"]:
		var thing := await back(prop)
		var opened := 0
		for node: Node in thing.find_children("*", "Area3D", true, false):
			var one := node as LullBackOpener
			if one == null:
				continue
			var was := one.is_open
			one.use(game.player)
			check(one.is_open != was, "%s: %s did not move" % [prop, one.prompt])
			opened += 1
		check(opened > 0, prop + " has nothing to open")
		var state: Variant = saved(thing)
		await seconds(0.8)
		thing.call("restore", state)


func test_jazz_back_star_dressing_room() -> void:
	var gramophone := await back("Gramophone") as LullBackGramophone
	for record: Dictionary in LullBackGramophone.RECORDS:
		check(ResourceLoader.exists("res://art/music/jazz_back/%s.ogg" % record.id), "no recording of " + String(record.title))
	gramophone.play_record(2)
	await wait_until(func() -> bool: return gramophone.playing, 6.0, "the record to start")
	equal(gramophone.record, 2, "the record on the platter")
	var state: Variant = saved(gramophone)
	gramophone.stop()
	gramophone.restore(state)
	equal(gramophone.record, 2, "the record remembered")
	gramophone.stop()
	var star := await back("Star")
	await seconds(0.3)
	for i: int in 3:
		find(game.floors.floor_root, "Lift the name card").use(game.player)
		await seconds(0.8)
	check(int(star.get("top")) > 0, "the name card did not lift")
	var chaise := await back("Chaise")
	await stand(chaise, Vector3(0, 0, 1.0))


## Papers and voices named by the scripts are there.
func test_jazz_back_words_exist() -> void:
	await back("Cork")
	var documents: Dictionary = Building.read_json("res://data/documents/jazz_back.json")
	for node: Node in game.floors.floor_root.get_node("Generated/Props").get_children():
		if String(node.name).begins_with("Back") and node.get("text") is String and String(node.get("text")).begins_with("jazz_back/"):
			check(documents.has(String(node.get("text")).trim_prefix("jazz_back/")), "no paper called " + String(node.get("text")))
	var lines: Dictionary = Building.read_json("res://data/voices/jazz_back.json").lines
	for about: Dictionary in LullBackPhone.NUMBERS:
		for line: String in about.lines:
			check(lines.has("phone_" + line), "no line phone_" + line)
