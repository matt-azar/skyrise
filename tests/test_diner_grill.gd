extends TestSuite
## The Comet Diner's grill and kitchen, worked the way a cook would.

const LEVEL := 57


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _hands() -> Hands:
	return Hands.of(game.player)


func _held() -> String:
	return String(_hands().item.id) if _hands().item != null else ""


## The part of a prop whose prompt begins with some words.
func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing on %s says '%s'" % [prop.name, words])
	return Interactable.new()


## Stands somewhere on the floor and uses a part of a prop by looking at it.
func _use_from(at: Vector2, id: String, words: String) -> void:
	game.player.place(Vector3(at.x, Building.elevation(LEVEL) + 0.02, at.y), 0.0)
	await physics_frames(3)
	await use(_handle(_prop(id), words), words)
	await get_tree().process_frame


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	game.player.place(Vector3(10.7, Building.elevation(LEVEL) + 0.02, 6.1), 0.0)
	await physics_frames(3)


func _line() -> DinerGrillLine:
	return _prop("GrillLine") as DinerGrillLine


func _step_up() -> DinerGrillLine:
	game.player.place(Vector3(10.75, Building.elevation(LEVEL) + 0.02, 6.1), 0.0)
	await physics_frames(3)
	await use(_line().get_node(^"Station") as Interactable, "the station")
	await wait_until(_line().in_use, 2.0, "the cook to step up")
	return _line()


## Moves the hand with the mouse.
func _to(at: Vector3) -> void:
	var line := _line()
	for i: int in 3:
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = (Vector2(at.x, at.z) - line.cursor) / (0.00085 * Settings.mouse_sensitivity)
		motion.relative = motion.screen_relative
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
		await get_tree().process_frame
	check(line.cursor.distance_to(Vector2(at.x, at.z)) < 0.02, "the hand reaches %s" % at)


func _key(number: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = (KEY_0 + number) as Key
		event.physical_keycode = event.keycode
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	for i: int in ceili(seconds / 0.25):
		_line().call(&"_process", 0.25)


func _leave() -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return not _line().in_use(), 2.0, "the cook to step back")


func test_diner_grill_cheeseburger() -> void:
	await _enter()
	var line := await _step_up()
	const STEEL := DinerGrillLine.STEEL
	await _to(STEEL + Vector3(-0.2, 0, -0.05))
	await _key(1)
	equal(line.steel.pieces.size(), 1, "patties on the steel")
	check(line.steel.is_busy(), "it sizzles")
	await _to(STEEL + Vector3(0.12, 0, -0.05))
	await _key(4)
	equal(line.steel.pieces.size(), 3, "a bun beside it")
	_wait(8.0)
	# Buns off first, bottom half to the board
	for x: float in [0.062, 0.178]:
		await _to(STEEL + Vector3(x, 0, -0.05))
		equal(line.target().what, "piece", "a bun under the hand")
	_wait(3.0)
	await _to(STEEL + Vector3(-0.2, 0, -0.05))
	equal(line.target().what, "piece", "the patty under the hand")
	await press(&"fire")
	check(line.steel.pieces[line.steel.under(Vector2(-0.2, -0.05))].over, "flipped")
	await _key(9)
	check(line.steel.has_cheese(line.steel.under(Vector2(-0.2, -0.05))), "cheese on it")
	_wait(3.0)
	check(line.steel.dirt() > 0.0, "grease on the steel")
	var before := line.steel.pieces.size()
	await _to(STEEL + Vector3(0.062, 0, -0.05))
	await press(Hands.USE)
	equal(line.held.get("kind", ""), "bun_bottom", "lifted")
	equal(line.steel.pieces.size(), before - 1, "off the steel")
	await _to(DinerGrillLine.BOARD)
	await press(&"fire")
	_wait(6.0)
	await _to(STEEL + Vector3(-0.2, 0, -0.05))
	await press(Hands.USE)
	equal(line.held.get("kind", ""), "patty", "lifted")
	await _to(DinerGrillLine.BOARD)
	await press(&"fire")
	await _to(STEEL + Vector3(0.178, 0, -0.05))
	await press(Hands.USE)
	await _to(DinerGrillLine.BOARD)
	await press(&"fire")
	equal(DinerGrillBoard.kinds_of(line.board.layers), ["bun_bottom", "patty", "cheese", "bun_top"] as Array[String], "the layers")
	await press(&"fire")
	check(_hands().item is DinerDish, "a dish in hand")
	var data := _hands().item.data
	equal(data.item, "cheeseburger", "what it is")
	check(float(data.quality) > 0.85, "a good one, and it was %s" % data.quality)
	if line.in_use():
		await _leave()
	var ticked: Array = Diner.of(line).memory.get(DinerGrillTest.KEY, [])
	check("flip" in ticked and "melt" in ticked, "Skip's sheet ticks itself: %s" % [ticked])


func test_diner_grill_burnt_is_still_food() -> void:
	await _enter()
	var line := await _step_up()
	await _to(DinerGrillLine.STEEL + Vector3(-0.1, 0, -0.1))
	await _key(1)
	_wait(45.0)
	await press(&"fire")
	_wait(45.0)
	equal(DinerGrillSteel.word_for(float(line.steel.pieces[0].bottom)), "burnt", "the bottom")
	await press(Hands.USE)
	await _to(DinerGrillLine.BOARD)
	line.quick(0) # Lettuce, because
	await press(&"fire")
	await press(&"fire")
	check(_hands().item is DinerDish, "still a dish")
	var quality := float(_hands().item.data.quality)
	check(quality >= 0.2 and quality <= 0.6, "not a good one: %s" % quality)
	check(not String(DinerGrillBoard.judge([{"kind": "patty", "top": 3.0, "bottom": 3.0}], 0.0).remark).is_empty(), "with a remark")


func test_diner_grill_fries() -> void:
	await _enter()
	var line := await _step_up()
	const FRYER := DinerGrillLine.FRYER
	await _to(FRYER + DinerGrillFryer.WELLS[0])
	await _key(1)
	equal(line.fryer.baskets[0].item, "fries", "in the basket")
	await press(&"fire")
	check(line.fryer.baskets[0].down, "lowered")
	_wait(14.0)
	await press(&"fire")
	check(not line.fryer.baskets[0].down, "lifted")
	var golden := float(line.fryer.baskets[0].done)
	check(golden > 0.8 and golden < 1.5, "golden: %s" % golden)
	await press(&"extra")
	check(line.fryer.baskets[0].shaken, "shaken")
	await press(Hands.USE)
	check(not line.fryer.pan.is_empty(), "tipped out")
	await _to(FRYER + DinerGrillFryer.PAN)
	await press(&"extra")
	await press(&"fire")
	check(_hands().item is DinerDish, "in hand")
	equal(_hands().item.data.item, "fries", "what they are")
	check(float(_hands().item.data.quality) > 0.85, "good ones: %s" % _hands().item.data.quality)


## Every item from the grill can be put together from what is there.
func test_diner_grill_makes_the_menu() -> void:
	await _enter()
	for id: String in Diner.menu():
		var about := Diner.item(id)
		if about.from != "grill":
			continue
		var board := DinerGrillBoard.new()
		add_child(board)
		for step: String in about.steps:
			check(step in DinerGrillLine.BINS or step in DinerGrillLine.LARDER or step in ["bun_bottom", "bun_top"], "%s can be had" % step)
			check(board.add({"kind": step, "top": 1.0, "bottom": 1.0, "flips": 1}), "%s fits" % step)
		var made := board.finish()
		equal(made.item, id, "the name of it")
		check(float(made.quality) > 0.9, "%s is good: %s" % [id, made.quality])
		board.queue_free()


func test_diner_grill_ticket_goes_up() -> void:
	await _enter()
	var diner := Diner.of(_line())
	diner.orders().clear()
	diner.changed.emit()
	var items: Array[String] = ["cheeseburger", "fries"]
	var order := diner.order("car:4", items)
	var number := int(order.number)
	await get_tree().process_frame
	var wheel := _prop("GrillWheel")
	await _use_from(Vector2(10.9, 8.2), "GrillWheel", "Take ticket %d" % number)
	equal(_held(), "diner_ticket:%d" % number, "the ticket in hand")
	await _use_from(Vector2(10.9, 8.2), "GrillWheel", "Hang ticket %d" % number)
	equal(_held(), "", "and back up")
	# Both dishes on the pass, and the bell
	for id: String in items:
		_hands().take(DinerDish.new({"item": id, "quality": 0.9}))
		await _use_from(Vector2(11.0, 8.5), "GrillPass", "Set it down here")
		equal(_held(), "", "%s set down" % id)
	var line_pass := _prop("GrillPass") as DinerGrillPass
	equal(int(line_pass.ready_order().get("number", 0)), number, "it is all there")
	await _use_from(Vector2(11.0, 8.4), "GrillPass", "Ring")
	game.player.place(Vector3(2.0, Building.elevation(LEVEL) + 0.02, 8.0), PI / 2.0)
	await wait_until(func() -> bool: return diner.order_at("car:4").is_empty(), 20.0, "somebody to take it")
	await get_tree().process_frame
	check(not (wheel as DinerGrillWheel).clips.has(number), "its ticket comes down")


func test_diner_grill_state_is_kept() -> void:
	await _enter()
	var line := _line()
	line.steel.lay(DinerGrillLine.fresh("patty"), Vector2(0, -0.05))
	line.fryer.fill(1, "onion_rings")
	line.fryer.lower(1, true)
	line.board.add({"kind": "bun_bottom", "top": 1.0, "bottom": 0.0})
	_wait(6.0)
	DinerGrillTest.tick(line, "flip")
	var tray_pass := _prop("GrillPass") as DinerGrillPass
	tray_pass.on[2] = {"dish": {"item": "hot_dog", "quality": 0.7}}
	var washer := _prop("GrillWasher")
	var clock := _prop("GrillClock")
	var states: Dictionary[Prop, Variant] = {}
	for prop: Prop in [line, tray_pass, washer, clock, _prop("GrillTest").get_parent().get_node("GrillHooks") as Prop] as Array[Prop]:
		states[prop] = JSON.parse_string(JSON.stringify(prop.capture()))
	var done := float(line.steel.pieces[0].bottom)
	line.restore({})
	tray_pass.restore({"on": [{}, {}, {}, {}], "lit": true})
	equal(line.steel.pieces.size(), 0, "cleared")
	for prop: Prop in states:
		prop.restore(states[prop])
	equal(line.steel.pieces.size(), 1, "the patty is back")
	check(absf(float(line.steel.pieces[0].bottom) - done) < 0.02, "as brown as it was")
	check(line.fryer.baskets[1].down and line.fryer.baskets[1].item == "onion_rings", "the rings are still frying")
	equal(line.board.layers.size(), 1, "the board")
	equal(tray_pass.on[2].dish.item, "hot_dog", "the pass")
	check("flip" in (Diner.of(line).capture() as Dictionary).get("memory", Diner.of(line).memory).get(DinerGrillTest.KEY, []), "Skip's sheet")


func test_diner_grill_kitchen() -> void:
	await _enter()
	var hooks := _prop("GrillHooks") as Prop
	await _use_from(Vector2(13.4, 10.8), "GrillHooks", "Put on an apron")
	check(hooks.get(&"has_apron"), "the apron is on")
	await _use_from(Vector2(13.4, 12.4), "GrillClock", "Punch")
	await wait_until(func() -> bool: return int(_prop("GrillClock").get(&"punches")) > 0, 4.0, "the clock to punch")
	await _use_from(Vector2(18.9, 12.7), "GrillChipper", "Pull")
	await wait_until(func() -> bool: return int(_prop("GrillChipper").get(&"cut")) > 0, 4.0, "a potato in sticks")
	await _use_from(Vector2(18.6, 7.4), "GrillMilk", "Take a glass")
	check(_hands().item != null, "a glass")
	await _use_from(Vector2(18.6, 7.4), "GrillMilk", "Lift the")
	await wait_until(func() -> bool: return _hands().item != null and String(_hands().item.id).contains("milk") or _hands().item.title.contains("ilk"), 5.0, "a glass of milk")
	_hands().discard()
	await _use_from(Vector2(13.9, 4.0), "GrillWasher", "Push the rack in")
	equal(int(_prop("GrillWasher").get(&"stage")), 1, "the rack goes in")
	await _use_from(Vector2(14.75, 13.6), "GrillTins", String(_prop("GrillTins").get(&"_uses")[2].prompt))
	check(_hands().item != null, "a tin in hand")
	_hands().discard()
	await _use_from(Vector2(18.6, 3.0), "GrillMixer", "Switch the mixer on")
	equal(int(_prop("GrillMixer").get(&"speed")), 1, "round it goes")
	await _use_from(Vector2(18.3, 13.8), "GrillDoor", "Try the back door")
	await _use_from(Vector2(18.6, 2.6), "GrillMop", "Take the mop")
	check(_hands().item != null, "a mop in hand")


func test_diner_grill_cold_room() -> void:
	await _enter()
	var cold := _prop("GrillCold")
	await _use_from(Vector2(18.3, -2.6), "GrillCold", "Look at the frost")
	await _use_from(Vector2(18.2, -2.9), "GrillCold", "Pull the light string")
	check(not cold.get(&"lit"), "dark")
	await _use_from(Vector2(18.2, -2.9), "GrillCold", "Pull the light string")
	check(cold.get(&"lit"), "and light")
