extends TestSuite
## The bookshop, the clock shop and the pet shop on level 16.

const LEVEL := 16
const Book := preload("res://game/props/mall/east16/book.gd")
const Ladder := preload("res://game/props/mall/east16/ladder.gd")
const Clocks := preload("res://game/props/mall/east16/clocks.gd")
const Bench := preload("res://game/props/mall/east16/bench.gd")
const BallBox := preload("res://game/props/mall/east16/ball_box.gd")
const Habitat := preload("res://game/props/mall/east16/habitat.gd")
const FishTank := preload("res://game/props/mall/east16/tank.gd")
const Metronomes := preload("res://game/props/mall/east16/metronomes.gd")
const Hourglasses := preload("res://game/props/mall/east16/hourglasses.gd")
const Spread := preload("res://game/props/mall/east16/spread.gd")
const Bowls := preload("res://game/props/mall/east16/bowls.gd")


func test_books_open_and_go_along() -> void:
	await _arrive()
	_stand(Vector3(12.2, 0, 6.0), 0.0)
	await settle()
	var moby := _prop("MarginaliaBooks").get_node("Book_moby") as Book
	await use(moby, "Moby-Dick")
	equal(game.player.station, moby, "station in use")
	await press(&"right")
	await press(&"right")
	equal(moby.spread.place, moby.spread.last(), "place in the book")
	await press(&"leave")
	equal(game.player.station, null, "station after closing it")
	moby.use(game.player)
	await press(Hands.USE)
	_carries(&"book:moby")
	check(moby.away, "the book is still on the shelf")
	Hands.of(game.player).item.on_use.call(game.player)
	check(moby.spread != null, "the book does not open in hand")
	moby.leave()
	moby.use(game.player)
	check(not moby.away and Hands.of(game.player).item == null, "the book was not put back")
	var errand := _prop("MarginaliaPicksBooks").get_node("Book_errand") as Book
	errand.use(game.player)
	await _key(KEY_1)
	equal(errand.spread.place, 1, "place after beginning")
	var ways := errand.spread.choices()
	equal(ways.size(), 2, "ways to go from the first page")
	await _key(KEY_2)
	equal(errand.spread.place, ways[1], "place after choosing")
	errand.leave()


func test_every_page_fits() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/documents/mall_east16.json"))
	for id: String in all:
		if (all[id].pages as Array).size() > 1:
			for number: int in (all[id].pages as Array).size():
				await _fits(id, all[id], number)


## Every page a choice leads to is there, and the endings can all be reached.
func test_the_errand_can_be_finished() -> void:
	var pages: Array = Document.find("mall_east16/errand").pages
	var seen: Dictionary[int, bool] = {}
	var edge: Array[int] = [1]
	var endings := 0
	while not edge.is_empty():
		var number: int = edge.pop_back()
		if seen.has(number):
			continue
		seen[number] = true
		check(number * 2 < pages.size(), "page %d is missing" % number)
		if JSON.stringify(pages[number * 2]).contains("YOU WIN") or JSON.stringify(pages[number * 2]).contains("THE END"):
			endings += 1
		for block: Dictionary in pages[number * 2 + 1]:
			if block.has("go"):
				edge.append(int(block.go))
	equal(seen.size(), 12, "pages reached")
	equal(endings, 5, "endings")


func test_ladder_and_story() -> void:
	await _arrive()
	_stand(Vector3(17.0, 0, 6.3), 0.0)
	var ladder := _prop("MarginaliaLadder") as Ladder
	var station := ladder.find_child("Station", true, false) as PropStation
	station.use(game.player)
	await physics_frames(3)
	var before := ladder.place
	Input.action_press(&"left")
	await get_tree().create_timer(1.0).timeout
	Input.action_release(&"left")
	check(ladder.place < before - 0.3, "the ladder did not roll")
	ladder.place = -3.0
	await physics_frames(2)
	equal(ladder.nearest().text, "mall_east16/machine", "book at the far end")
	await press(&"interact")
	await press(&"interact")
	var book := _prop("MarginaliaHigh").get_node("Book_machine") as Book
	if game.player.station == station:
		await press(&"interact")
	equal(game.player.station, book, "station after taking a high book")
	book.leave()
	Facts.put("mall_east16.adopted", "Pip")
	var story := _prop("MarginaliaStory").get_node(^"Story") as Book
	story.use(game.player)
	check(JSON.stringify(story.spread.data).contains("adopted Pip"), "the story does not know about Pip")
	before = ladder.place
	while story.spread.turn_to(story.spread.place + 1):
		story._turned()
	await get_tree().create_timer(1.0).timeout
	check(absf(ladder.place - before) > 0.2, "the ladder stayed where it was")
	for number: int in (story.spread.data.pages as Array).size():
		await _fits("the story", story.spread.data, number)
	story.leave()


# At real speed: the clocks count real milliseconds.
func test_clocks_follow_the_master() -> void:
	await _arrive()
	_stand(Vector3(14.9, 0, 0.6), -PI / 2)
	await settle()
	var clocks := _prop("SecondHandClocks") as Clocks
	var station := clocks.get_node(^"Station") as PropStation
	await use(station, "the master clock")
	equal(game.player.station, station, "station in use")
	var struck: Array[int] = []
	clocks.struck.connect(func(hours: int) -> void: struck.append(hours))
	Input.action_press(&"right")
	await get_tree().create_timer(1.5).timeout
	Input.action_release(&"right")
	check(clocks.ahead > 600.0, "the hands did not turn")
	await wait_until(func() -> bool: return clocks._settled, 10.0, "the other clocks to catch up")
	for i: int in clocks.clocks.size():
		var gap := absf(wrapf(clocks._shown[i] - clocks._target(i), -21600.0, 21600.0))
		check(gap < 5.0, "clock %d is %d seconds out" % [i, gap])
	clocks.ahead = 3600.0 * 3 - clocks._real()
	await press(&"interact")
	equal(struck, [3], "strikes")
	await press(&"forward")
	equal(clocks.ahead, 0.0, "after putting it right")
	station.leave()
	var back: int = -1
	for i: int in clocks.clocks.size():
		if clocks.clocks[i].get("back", false):
			back = i
	var was := clocks._target(back)
	await get_tree().create_timer(2.2).timeout
	check(wrapf(clocks._target(back) - was, -21600.0, 21600.0) < 0.0, "the odd clock runs forward")


func test_movements_can_be_mended() -> void:
	await _arrive()
	_stand(Vector3(17.6, 0, -3.5), 0.0)
	var bench := _prop("SecondHandBench") as Bench
	bench.choose((Bench.JOBS[0].tray as Array).find(24), 0)
	check(not bench.fit(), "a wheel that is too big went in")
	bench.choose((Bench.JOBS[0].tray as Array).find(16), 0)
	check(bench.fit() and bench.job == 0 and bench._runs == 0.0, "a wheel that is too small runs")
	check(bench.fit(), "the wheel does not come off")
	for job: int in Bench.JOBS.size():
		var train: Array = Bench.JOBS[job].train
		for hole: int in train.size() - 2:
			bench.choose((Bench.JOBS[job].tray as Array).find(train[hole + 1]), hole)
			check(bench.fit(), "job %d: wheel %d does not fit" % [job, hole])
		await wait_until(func() -> bool: return bench.job == job + 1, 6.0, "movement %d to run" % job)
	bench._take_watch.use(game.player)
	_carries(&"pocket_watch")
	Hands.of(game.player).item.on_use.call(game.player)
	check(Captions.showing(game).contains("Exactly right"), "the watch is wrong at home")
	var works := Hands.of(game.player).item.get_node(^"Works")
	await ride_to(1)
	await get_tree().create_timer(2.0).timeout
	check(not works.call(&"right_here"), "the watch thinks it is at home")
	check(absf(works.get(&"_lost")) > 1.0, "the watch is right on level 1")


func test_things_that_keep_time() -> void:
	await _arrive()
	_stand(Vector3(13.2, 0, 2.4), PI)
	var metronomes := _prop("SecondHandMetronomes") as Metronomes
	for i: int in Metronomes.MANY:
		metronomes.set_going(i, true)
		metronomes._phase[i] = i * 0.9 - 1.8
	metronomes._physics_process(0.016)
	var before := metronomes.agreement
	for i: int in 3000:
		metronomes._physics_process(0.016)
	check(before < 0.8 and metronomes.agreement > 0.985, "the metronomes went from %f to %f" % [before, metronomes.agreement])
	var glasses := _prop("SecondHandHourglasses") as Hourglasses
	await glasses.flip(0)
	check(glasses.upper[0] > 0.9, "the sand did not go over")
	glasses._process(16.0)
	equal(glasses.upper[0], 0.0, "sand left")
	await glasses.flip(3)
	glasses._process(31.0)
	equal(glasses.upper[3], 1.0, "sand at the top of the one that runs up")
	var tall := _prop("SecondHandLongcase")
	var hook := _prop("SecondHandKey")
	_first(tall).use(game.player)
	check(not bool(tall.call(&"running")), "the tall clock needs no key")
	_first(hook).use(game.player)
	_carries(&"clock_key")
	for turn: int in 8:
		_first(tall).use(game.player)
	check(tall.call(&"running"), "the tall clock does not go")
	_first(hook).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after hanging up the key")


func test_nobody_in_the_pet_shop() -> void:
	await _arrive()
	_stand(Vector3(12.2, 0, -12.6), PI)
	var cage := _prop("SitStayHabitat") as Habitat
	cage.along = 0.0
	cage._running = 0.0
	cage._rest = 90.0
	await get_tree().create_timer(0.5).timeout
	check(cage.speed > 4.0, "the wheel is still")
	await look_at_point(cage.to_global(cage.wheel))
	await get_tree().create_timer(2.2).timeout
	check(cage.speed < 0.5, "the wheel turns while it is watched")
	cage.scurry()
	await get_tree().create_timer(1.0).timeout
	check(cage.along > 0.05, "nothing went up the pipe")
	var tank := _prop("SitStayTank") as FishTank
	tank.feed(0.3)
	await wait_until(func() -> bool: return tank.eaten >= 9, 12.0, "the food to go")
	var bowls := _prop("SitStayBowls") as Bowls
	bowls._scoop(game.player)
	bowls._fill(game.player, 0)
	check(bowls.full[0], "the bowl is empty")
	await look_at_point(bowls.to_global(Vector3(-0.45, 0.1, 0.5)))
	await get_tree().create_timer(3.0).timeout
	check(bowls.full[0], "it was eaten while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return not bowls.full[0], 6.0, "the bowl to be emptied")


func test_ball_comes_back() -> void:
	await _arrive()
	_stand(Vector3(12.4, 0, -7.2), -PI / 2)
	var box := _prop("SitStayBall") as BallBox
	_first(box).use(game.player)
	_carries(&"ball")
	Hands.of(game.player).item.on_use.call(game.player)
	await wait_until(func() -> bool: return box.fetched == 1, 20.0, "the ball to come back")
	var ball := box.get_node(^"Ball") as Node3D
	check(ball.global_position.distance_to(game.player.global_position) < 1.2, "the ball stopped short")
	(ball.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	_carries(&"ball")
	_first(box).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after putting the ball back")


func test_tag_brush_and_adopt() -> void:
	await _arrive()
	_stand(Vector3(18.7, 0, -6.6), PI)
	var engraver := _prop("SitStayEngraver")
	var station := engraver.get_node(^"Station") as PropStation
	station.use(game.player)
	for letter: Key in [KEY_B, KEY_E, KEY_A] as Array[Key]:
		await _key(letter)
	equal(engraver.get(&"typed"), "BEA", "typed")
	await engraver.call(&"engrave")
	_carries(&"pet_tag")
	var bed := _prop("MarginaliaCatBed")
	bed.call(&"_on_collar", game.player)
	equal(bed.get(&"tag"), "BEA", "name on the collar")
	equal(Hands.of(game.player).item, null, "in hand after hanging the tag")
	var groom := _prop("SitStayGroom")
	var table := groom.get_node(^"Station") as PropStation
	table.use(game.player)
	groom.set(&"brushed", 8.7)
	for stroke: int in 4:
		var way: StringName = &"right" if stroke % 2 == 0 else &"left"
		Input.action_press(way)
		await get_tree().create_timer(0.35).timeout
		Input.action_release(way)
	await get_tree().process_frame
	equal(game.player.station, null, "station when the brushing is done")
	_carries(&"bow")
	var board := _prop("SitStayBoard")
	var cards := board.get_node(^"Station") as PropStation
	cards.use(game.player)
	board.call(&"choose", 2)
	board.call(&"adopt")
	_carries(&"pet_carrier:Biscuit")
	Hands.of(game.player).item.on_use.call(game.player)
	cards.use(game.player)
	board.call(&"adopt")
	equal((board.get(&"gone") as Array).size(), 1, "adopted")
	cards.leave()


## What was changed is still so after going away and coming back.
func test_shops_remember() -> void:
	await _arrive()
	_prop("SecondHandClocks").set(&"ahead", 1234.0)
	_prop("MarginaliaCatBed").call(&"restore", "BEA")
	_prop("SitStayBoard").call(&"restore", {"gone": ["Echo"]})
	_prop("SecondHandBench").call(&"restore", {"job": 1.0, "fitted": [16.0, 0.0], "taken": false})
	await ride_to(1)
	await ride_to(LEVEL)
	equal(_prop("SecondHandClocks").get(&"ahead"), 1234.0, "the master clock")
	equal(_prop("MarginaliaCatBed").get(&"tag"), "BEA", "the tag")
	equal(_prop("SitStayBoard").get(&"gone"), ["Echo"], "adopted")
	equal(_prop("SecondHandBench").get(&"fitted"), [16, 0] as Array[int], "wheels fitted")


func test_every_handle_can_be_used() -> void:
	await _arrive()
	_stand(Vector3(14.0, 0, 8.4), 0.0)
	var uses := 0
	for round_number: int in 2:
		for shop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not (shop.name.begins_with("Marginalia") or shop.name.begins_with("SecondHand") or shop.name.begins_with("SitStay")):
				continue
			for node: Node in shop.find_children("*", "Interactable", true, false):
				if not is_instance_valid(node) or node is Seat:
					continue
				(node as Interactable).use(game.player)
				uses += 1
				if game.player.station != null:
					await get_tree().process_frame
					game.player.station.leave()
		await get_tree().create_timer(1.0).timeout
	check(uses > 180, "only %d handles" % uses)
	await get_tree().create_timer(5.0).timeout


func _arrive() -> void:
	await start_game()
	await ride_to(LEVEL)


func _stand(at: Vector3, yaw: float) -> void:
	game.player.place(Vector3(at.x, Building.elevation(LEVEL) + 0.02, at.z), yaw, 0.0)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _first(prop: Prop) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func _carries(id: StringName) -> void:
	var held := Hands.of(game.player).item
	check(held != null and held.id == id, "not carrying %s" % id)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.unicode = code if code >= KEY_A and code <= KEY_Z else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _fits(id: String, data: Dictionary, number: int) -> void:
	var sheet := Spread.sheet(data, number)
	add_child(sheet)
	await get_tree().process_frame
	await get_tree().process_frame
	var high := sheet.column.get_combined_minimum_size().y * sheet.column.scale.y + DocumentPage.MARGIN * 1.6
	check(high <= sheet.size.y, "page %d of %s is %d%% full" % [number, id, roundi(high / sheet.size.y * 100)])
	sheet.queue_free()
