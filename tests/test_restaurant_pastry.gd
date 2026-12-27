extends RestaurantSuite
## Bettine's pastry kitchen, used the way a player would.


## Begins work at a bench, from the floor in front of it.
func _sit_down_to(prop: Node3D) -> RestPastryWork:
	var bench := prop as RestPastryWork
	bench.call(&"restore", {}) # An earlier test may have left something half done.
	await reach(bench, Vector3(0, 0, 1.05), bench.work, String(bench.name))
	check(bench.work.in_use(), "%s was not started" % bench.name)
	await get_tree().create_timer(0.7).timeout # The camera arrives.
	return bench


## A bench nobody has used must not look as if somebody had.
func test_restaurant_pastry_begins_at_the_beginning() -> void:
	var tower: Dictionary = await _fresh("PastryTower")
	check((tower.puffs as Array).is_empty() and tower.veil == 0.0 and tower.lean == 0.0, "the tower is built already: %s" % tower)
	var souffle: Dictionary = await _fresh("PastrySouffle")
	check(souffle.step == 0 and souffle.foam == 0.0, "the whites are whisked already: %s" % souffle)
	var sugar: Dictionary = await _fresh("PastrySugar")
	check(sugar.step == 0 and sugar.shine == 0.0 and (sugar.parts as Array).is_empty(), "the sugar is pulled already: %s" % sugar)
	var chocolate: Dictionary = await _fresh("PastryChocolate")
	check(chocolate.step == 0 and (chocolate.filled as Array).is_empty(), "the chocolate is tempered already: %s" % chocolate)
	var oven: Dictionary = await _fresh("PastryOven")
	check((oven.inside as Dictionary).is_empty() and not oven.lower, "a soufflé is baking already: %s" % oven)
	var shelf: Array = await _fresh("PastryCabinet")
	equal(shelf.filter(func(piece: Dictionary) -> bool: return not piece.is_empty()).size(), 1, "pieces on the shelf")


## The state of another prop like one on the floor, before anybody touches it.
func _fresh(prop: String) -> Variant:
	var there := await enter(prop)
	var made := (load(there.scene_file_path) as PackedScene).instantiate() as Node3D
	made.position = Vector3(0, -40, 0)
	there.get_parent().add_child(made)
	await get_tree().create_timer(1.0).timeout
	var state: Variant = (made.call(&"capture") as Variant).duplicate(true)
	made.free()
	return state


func _button(bench: RestPastryWork, at: Vector3, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_camera_3d().unproject_position(bench.to_global(at))
	bench.work._station_input(event)


func _hand_to(bench: RestPastryWork, at: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	event.position = get_viewport().get_camera_3d().unproject_position(bench.to_global(at))
	bench.work._station_input(event)


func _click(bench: RestPastryWork, at: Vector3) -> void:
	_button(bench, at, true)
	await get_tree().process_frame
	_button(bench, at, false)
	await get_tree().process_frame


## Circles with the mouse at so many radians a second until something is true.
func _circle(bench: RestPastryWork, middle: Vector3, radius: float, speed: float, until: Callable, what: String) -> void:
	var way := 0.0
	var began := Engine.get_physics_frames()
	while not until.call():
		if Engine.get_physics_frames() - began > 60 * Engine.physics_ticks_per_second:
			check(false, "circling never finished " + what)
			return
		way += speed * get_process_delta_time()
		_hand_to(bench, Vector3(middle.x + cos(way) * radius, bench.plane, middle.z + sin(way) * radius))
		await get_tree().process_frame


func _space(down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_restaurant_pastry_souffle_rises_and_sinks() -> void:
	var bench := await _sit_down_to(await enter("PastrySouffle")) as RestPastrySouffle
	await _click(bench, RestPastrySouffle.BOWL)
	equal(bench.step, RestPastrySouffle.Step.WHISK, "step with raw whites")
	await _circle(bench, RestPastrySouffle.BOWL, 0.08, 12.0, func() -> bool: return bench.foam > 0.92, "the whites")
	await _click(bench, RestPastrySouffle.BOWL)
	equal(bench.step, RestPastrySouffle.Step.FOLD, "step after whisking")
	await _circle(bench, RestPastrySouffle.BOWL, 0.08, 4.0, func() -> bool: return bench.mixed >= 1.0, "the folding")
	check(bench.air > 0.95, "slow folding let the air out: %s" % bench.air)
	await _click(bench, RestPastrySouffle.BOWL)
	_button(bench, RestPastrySouffle.DISH, true)
	await wait_until(func() -> bool: return bench.step == RestPastrySouffle.Step.RIM, 6.0, "a full dish")
	_button(bench, RestPastrySouffle.DISH, false)
	await _circle(bench, RestPastrySouffle.DISH, 0.06, 4.0, func() -> bool: return bench.step == RestPastrySouffle.Step.READY, "the rim")
	check(bench.quality() > 0.9, "careful work was worth %s" % bench.quality())
	await _click(bench, RestPastrySouffle.DISH)
	var hands := Hands.of(game.player)
	equal(hands.item.id, &"souffle_raw", "in hand")
	# Into the oven.
	var oven := await enter("PastryOven") as RestPastryOven
	oven.restore({})
	await get_tree().create_timer(0.7).timeout # The camera comes back.
	await reach(oven, Vector3(-0.3, 0, 1.5), oven._door_handle, "the oven door")
	await get_tree().create_timer(0.6).timeout
	await use(oven._shelf_handle, "the shelf")
	check(oven.is_baking() and not oven.is_open, "the soufflé is not in a shut oven")
	equal(hands.item, null, "in hand after")
	oven._process(RestPastryOven.READY + 4.0)
	check(oven.rise() > 0.95, "it rose only to %s" % oven.rise())
	await use(oven._door_handle, "the door again")
	await get_tree().create_timer(0.5).timeout
	await use(oven._shelf_handle, "the soufflé")
	equal(hands.item.id, &"dish:souffle", "out of the oven")
	var before := float(hands.item.data.quality)
	check(before > 0.85, "a careful soufflé was worth %s" % before)
	var high := float(hands.item.data.rise)
	await get_tree().create_timer(12.0).timeout
	check(float(hands.item.data.rise) < high - 0.02, "it did not sink")
	check(float(hands.item.data.quality) < before and float(hands.item.data.quality) > before - 0.1, "a walk cost %s" % (before - float(hands.item.data.quality)))
	hands.discard()


func test_restaurant_pastry_haste_and_doors_cost_something() -> void:
	var bench := await enter("PastrySouffle") as RestPastrySouffle
	bench.restore({"step": 1, "foam": 0.95})
	for i: int in 60:
		bench.fold(0.5, 20.0)
	check(bench.air < 0.5, "fast folding kept the air in: %s" % bench.air)
	var kept := saved(bench)
	bench.restore({})
	equal(bench.step, 0, "an empty save")
	bench.restore(kept)
	equal(bench.step, 1, "step after a save")
	check(is_equal_approx(bench.mixed, 1.0), "mixed after a save")
	var oven := await enter("PastryOven") as RestPastryOven
	oven.restore({"inside": {"quality": 1.0, "baked": 20.0, "fallen": 0.0}, "open": true})
	for i: int in 40:
		oven._process(0.1)
	check(float(oven.inside.fallen) > 0.4, "an open door did no harm")
	oven.restore(saved(oven))
	check(oven.is_open and oven.worth() < 0.8, "worth after a save: %s" % oven.worth())
	oven._process(500.0)
	check(oven.worth() > 0.0 and oven.brown() > 0.9, "it should be brown, and still food")
	oven.restore({})


func test_restaurant_pastry_sugar_turns_to_satin() -> void:
	var bench := await _sit_down_to(await enter("PastrySugar")) as RestPastrySugar
	await _space(true) # Space does the pulling.
	await wait_until(func() -> bool: return bench.step == RestPastrySugar.Step.CHOOSE, 30.0, "satin")
	await _space(false)
	await key(KEY_1)
	equal(bench.kind, "rose", "chosen")
	for i: int in 9:
		await _space(true)
		await get_tree().create_timer(0.7 + 0.05 * i).timeout
		await _space(false)
		if i == 3:
			var kept := saved(bench)
			equal((kept.parts as Array).size(), 4, "petals in a save")
	var hands := Hands.of(game.player)
	check(hands.item != null and hands.item.id == &"sugar_piece", "no rose in hand")
	if hands.item == null:
		return
	equal((hands.item.data.parts as Array).size(), 9, "petals")
	var shelf := await enter("PastryCabinet") as RestPastryShelf
	await get_tree().create_timer(0.7).timeout
	shelf.restore([])
	await reach(shelf, Vector3(0.2, 0, 1.0), shelf._handles[5], "the glass shelf")
	equal(shelf.pieces[5].get("kind"), "rose", "on the shelf")
	equal(hands.item, null, "in hand after")
	var stored: Array = JSON.parse_string(JSON.stringify(shelf.capture()))
	shelf.restore([])
	check((shelf.pieces[5] as Dictionary).is_empty(), "the shelf was not cleared")
	shelf.restore(stored)
	equal(shelf.pieces[5].get("kind"), "rose", "after a save")


func test_restaurant_pastry_bubble_bursts_and_forgives() -> void:
	var bench := await _sit_down_to(await enter("PastrySugar")) as RestPastrySugar
	bench.restore({"step": 1, "shine": 1.0})
	bench.choose("bubble")
	_button(bench, RestPastrySugar.MAT, true)
	await get_tree().create_timer(3.0).timeout
	_button(bench, RestPastrySugar.MAT, false)
	check(bench.parts.is_empty() and bench.step == RestPastrySugar.Step.SHAPE, "it did not burst")
	_button(bench, RestPastrySugar.MAT, true)
	await get_tree().create_timer(1.4).timeout
	_button(bench, RestPastrySugar.MAT, false)
	equal(Hands.of(game.player).item.data.kind, "bubble", "in hand")
	Hands.of(game.player).discard()


func test_restaurant_pastry_tower_stands() -> void:
	var tower := await _sit_down_to(await enter("PastryTower")) as RestPastryTower
	_hand_to(tower, Vector3(0, tower.plane, 0))
	for i: int in 3:
		_button(tower, Vector3(0, tower.plane, 0), true)
		await get_tree().create_timer(0.5).timeout
		_button(tower, Vector3(0, tower.plane, 0), false)
		await get_tree().create_timer(0.4).timeout
	equal(tower.puffs.size(), 3, "puffs set by hand")
	check(absf(tower.lean) < 0.02, "a careful tower leans: %s" % tower.lean)
	while not tower.is_built():
		tower.set_puff(0.5, 0.4)
	check(tower.lean > 0.5, "a careless tower does not lean")
	await _circle(tower, Vector3.ZERO, 0.2, 14.0, tower.is_veiled, "the veil")
	var kept := saved(tower)
	tower.work.leave()
	tower.restore({})
	equal(tower.puffs.size(), 0, "puffs in an empty save")
	tower.restore(kept)
	check(tower.is_veiled() and tower.puffs.size() == RestPastryTower.TOTAL, "the tower was not kept")


func test_restaurant_pastry_chocolate_shines() -> void:
	var bench := await _sit_down_to(await enter("PastryChocolate")) as RestPastryChocolate
	var had := bench.tray.size()
	_button(bench, RestPastryChocolate.SLAB, true)
	var way := 0.0
	var tries := 0
	while bench.step == RestPastryChocolate.Step.COOL and tries < 6000:
		way += 6.0 * get_process_delta_time()
		tries += 1
		_hand_to(bench, RestPastryChocolate.SLAB + Vector3(sin(way) * 0.17, 0.02, 0))
		await get_tree().process_frame
	_button(bench, RestPastryChocolate.SLAB, false)
	equal(bench.step, RestPastryChocolate.Step.WARM, "step at 27 degrees")
	_button(bench, RestPastryChocolate.SLAB, true)
	await wait_until(func() -> bool: return bench.degrees >= RestPastryChocolate.WORK, 8.0, "31 degrees")
	_button(bench, RestPastryChocolate.SLAB, false)
	check(bench.gloss > 0.85, "tempered well, but dull: %s" % bench.gloss)
	await key(KEY_4)
	equal(bench.filling, "cherry", "filling")
	for i: int in RestPastryChocolate.CAVITIES:
		await _click(bench, RestPastryChocolate.MOLD)
	var kept := saved(bench)
	bench.restore(kept)
	equal(bench.step, RestPastryChocolate.Step.KNOCK, "step after a save")
	for i: int in RestPastryChocolate.KNOCKS:
		await _click(bench, RestPastryChocolate.MOLD)
	equal(bench.tray.size(), had + 8, "bonbons on the tray")
	bench.work.leave()
	await get_tree().create_timer(0.6).timeout
	await reach(bench, Vector3(0.76, 0, 0.85), bench._tray_handle, "the tray")
	var hands := Hands.of(game.player)
	equal(hands.item.id, &"bonbon:cherry", "in hand")
	hands.item.on_use.call(game.player)
	equal(hands.item, null, "after eating it")


func test_restaurant_pastry_dough_is_cut() -> void:
	var drawers := await enter("PastryIsland") as RestPastryDrawers
	await reach(drawers, Vector3(-0.95, 0, 1.35), find(drawers, "Open the drawer of cutters"), "the drawer")
	await get_tree().create_timer(0.5).timeout
	await use(find(drawers, "Take the heart"), "the heart cutter")
	equal(Hands.of(game.player).item.id, &"cutter:1", "in hand")
	drawers.restore([])
	var dough := await enter("PastryDough") as RestPastryDough
	dough.sift()
	for i: int in 4:
		dough.roll()
		await wait_until(func() -> bool: return not dough._busy, 4.0, "the rolling pin")
		if i == 1:
			dough.sift()
	check(dough.rolled >= 3, "rolled only %d" % dough.rolled)
	await reach(dough, Vector3(0, -0.9, 1.1), dough._handle, "the dough")
	equal(dough.cuts, [1], "cut out")
	equal(Hands.of(game.player).item.id, &"treat:cookie", "a cookie")
	dough.restore(saved(dough))
	equal(dough.cuts.size(), 1, "after a save")
	Hands.of(game.player).discard()


func test_restaurant_pastry_small_things() -> void:
	# The candles: matches from the drawer, and then a breath.
	var cake := await enter("PastryBirthday") as RestPastryBirthday
	var player := game.player
	Hands.of(player).take(Held.new("matches", "Box of matches"))
	await get_tree().process_frame
	await reach(cake, Vector3(0, -0.9, 0.95), cake._handle, "the candles")
	check(cake.lit, "the candles are not lit")
	await use(cake._handle, "the candles again")
	check(not cake.lit, "the candles are still lit")
	Hands.of(player).discard()
	var scale := await enter("PastryScale")
	await reach(scale, Vector3(0, -0.9, 0.95), find(scale, "Add a scoop"), "the flour")
	await use(find(scale, "Put on 125"), "a weight")
	equal(scale.call(&"difference"), 0, "one scoop and 125 grams")
	scale.call(&"restore", saved(scale))
	equal(scale.call(&"difference"), 0, "after a save")
	var icing := await enter("PastryPiping")
	await reach(icing, Vector3(0.1, -0.9, 0.95), find(icing, "Write"), "the piping bag")
	await get_tree().create_timer(3.0).timeout
	equal(icing.get("written"), "Merci", "on the cake")
	await use(find(icing, "Smooth"), "the icing")
	equal(icing.get("written"), "", "after smoothing")
	var stands := await enter("PastryDresser")
	await reach(stands, Vector3(-0.7, 0, 1.0), find(stands, "Take some carrot"), "the carrot cake")
	equal(Hands.of(player).item.id, &"treat:carrot_cake", "in hand")
	Hands.of(player).discard()
	var bird := await enter("PastryBird")
	await reach(bird, Vector3(-0.1, -0.9, 1.0), find(bird, "Wind"), "the bird")
	await get_tree().create_timer(1.0).timeout
	check(bird.is_processing(), "the bird does not sing")
	var icebox := await enter("PastryIcebox")
	await reach(icebox, Vector3(0, 0, 1.3), find(icebox, "Open the icebox"), "the icebox")
	await get_tree().create_timer(0.6).timeout
	await use(find(icebox, "Taste the cream"), "the cream")
	icebox.call(&"restore", [])
