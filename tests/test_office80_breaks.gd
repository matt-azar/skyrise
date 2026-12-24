extends TestSuite
## The break room: buying, brewing, filling, punching and remembering.

const PROPS := "res://game/props/generated/office80_%s.tscn"


func _stage(kind: String) -> Array:
	Facts.restore({})
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	var prop := (load(PROPS % kind) as PackedScene).instantiate() as Prop
	add_child(prop)
	await get_tree().process_frame
	return [prop, player]


func _clear(stage: Array) -> void:
	for node: Node in stage:
		node.free()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func test_snacks_can_be_bought_and_eaten() -> void:
	var products := Office80Snack.products()
	equal(products.size(), 22, "snacks")
	var stage := await _stage("vending_machine")
	var machine: Prop = stage[0]
	var player: Player = stage[1]
	var slot: Callable = machine.get_script().slot
	for product: Dictionary in products:
		var code := String(product.slot)
		equal(slot.call("ABCDE".find(code[0]), int(code[1]) - 1), products.find(product), "slot " + code)
	equal(slot.call(0, 4), -1, "slot A5")
	var station: PropStation = machine.get(&"_station")
	station.use(player)
	Office80Breaks.add_quarters(3)
	machine.call(&"insert")
	for code: Key in [KEY_A, KEY_3]:
		station._station_input(_key(code))
	equal(machine.get(&"_busy"), false, "sold for one quarter")
	machine.call(&"insert")
	for code: Key in [KEY_A, KEY_3]:
		station._station_input(_key(code))
	equal(machine.get(&"credit"), 0, "credit after buying")
	equal(Office80Breaks.quarters(), 1, "quarters left")
	await wait_until(func() -> bool: return machine.get(&"tray") == 2, 4.0, "the snack to fall")
	var saved: Variant = JSON.parse_string(JSON.stringify(machine.call(&"capture")))
	machine.call(&"restore", saved)
	equal(machine.get(&"tray"), 2, "snack in the tray after a save")
	station.leave()
	machine.call(&"_reach_in", player)
	var hands := Hands.of(player)
	equal(hands.item.title, products[2].name, "in hand")
	for i: int in 5:
		hands.item.on_use.call(player)
	equal(hands.item.id, &"office80_wrapper", "left after eating")
	_clear(stage)


func test_a_stuck_snack_comes_loose() -> void:
	var stage := await _stage("vending_machine")
	var machine: Prop = stage[0]
	machine.call(&"restore", {"hanging": 22.0, "tray": -1.0, "credit": 0.0})
	machine.call(&"bump")
	await wait_until(func() -> bool: return machine.get(&"tray") == 22, 3.0, "the badge to fall")
	machine.call(&"_reach_in", stage[1])
	equal(OfficePaper.sheet_of(Hands.of(stage[1]).item).get("name"), "visitor badge", "in hand")
	_clear(stage)


func test_coffee_goes_into_a_mug() -> void:
	var stage := await _stage("coffee_maker")
	var maker: Prop = stage[0]
	var player: Player = stage[1]
	maker.set(&"level", 0.1)
	maker.call(&"_switch", player)
	equal(maker.get(&"brewing"), 0.0, "brewing without water")
	maker.set(&"water", true)
	maker.set(&"grounds", true)
	maker.call(&"_switch", player)
	check(maker.get(&"brewing") > 0.0, "it does not brew")
	maker.call(&"_process", 20.0)
	equal(maker.get(&"level"), 1.0, "the pot after brewing")
	var mug := Office80Cup.mug(maker, 3)
	Hands.of(player).take(mug)
	maker.call(&"_pour", player, 0)
	await wait_until(func() -> bool: return mug.drink == "coffee" and mug.level >= 1.0, 4.0, "coffee in the mug")
	mug.on_use.call(player)
	check(mug.level < 0.9, "a sip changed nothing")
	mug.data["water"] = 1.0 # What game/props/tap.gd does.
	mug._process(0.0)
	equal(mug.drink, "water", "in the mug after the tap")
	_clear(stage)


func test_punches_are_kept_and_ivy_is_always_in() -> void:
	var stage := await _stage("time_clock")
	var clock: Prop = stage[0]
	clock.call(&"_stamp_yours")
	clock.call(&"_stamp_yours")
	clock.call(&"_stamp_yours")
	var punches: Array = clock.get(&"punches")
	equal(punches.size(), 2, "lines on your card")
	check(punches[0][2] != "" and punches[1][2] == "", "in and out do not take turns")
	var ivy: int = clock.call(&"_index", "ivy")
	var before: int = (clock.call(&"rows_of", ivy) as Array).size()
	var saved: Variant = JSON.parse_string(JSON.stringify(clock.call(&"capture")))
	clock.call(&"restore", saved)
	equal((clock.call(&"rows_of", ivy) as Array).size(), before + 1, "lines on Ivy's card")
	equal((clock.get(&"punches") as Array).size(), 2, "lines on your card after a save")
	for row: Array in clock.call(&"rows_of", ivy):
		equal(row[2], "", "Ivy's time out")
	equal(clock.get_script().clock_time(0, 5), "12:05 AM", "just after midnight")
	equal(clock.get_script().clock_time(13, 30), "1:30 PM", "after lunch")
	_clear(stage)


func test_cards_and_fortunes_fit() -> void:
	var sheets: Array[Dictionary] = []
	var scale_script := load("res://game/props/office80/candy_scale.gd") as GDScript
	check((scale_script.fortunes() as Array).size() >= 30, "too few fortunes")
	for i: int in scale_script.fortunes().size():
		sheets.append(scale_script.card(163, i, true))
	sheets.append((load("res://game/props/office80/vending_machine.gd") as GDScript).badge_sheet())
	var stage := await _stage("time_clock")
	for i: int in 20:
		stage[0].get(&"ivy").append(["DEC 23", "10:49 PM", ""])
	for i: int in 8:
		sheets.append(stage[0].call(&"card", i))
	for sheet: Dictionary in sheets:
		for number: int in (sheet.pages as Array).size():
			var page := DocumentPage.new(sheet, number)
			add_child(page)
			await get_tree().process_frame
			var used := page.column.get_combined_minimum_size() + Vector2.ONE * DocumentPage.MARGIN
			check(used.y <= page.size.y - 30 and used.x <= page.size.x, "%s needs %s of %s: %s" % [sheet.name, used, page.size, sheet.pages[number]])
			page.free()
	_clear(stage)


func test_blinds_raise_stop_and_shut() -> void:
	var stage := await _stage("blinds")
	var blinds: Prop = stage[0]
	var last: int = blinds.get(&"_count") - 1
	var low: float = blinds.call(&"slat_at", last).origin.y
	blinds.call(&"pull")
	blinds.call(&"_process", 1.0)
	blinds.call(&"pull")
	var part_way: float = blinds.get(&"raised")
	check(part_way > 0.05 and part_way < 0.9, "they did not stop halfway")
	check(blinds.call(&"slat_at", last).origin.y > low + 0.3, "the lowest slat stayed down")
	blinds.call(&"restore", [1.0, 78.0])
	check(blinds.call(&"slat_at", last).origin.y > 2.3, "raised blinds still hide the window")
	blinds.call(&"restore", [0.0, 78.0])
	var one: Transform3D = blinds.call(&"slat_at", 4)
	check(absf((one.basis * Vector3(0, 0, 0.05)).y) > absf(one.origin.y - blinds.call(&"slat_at", 5).origin.y), "shut slats leave gaps")
	_clear(stage)


func test_small_things_work() -> void:
	var stage := await _stage("toaster")
	var hands := Hands.of(stage[1])
	hands.take(Office80Food.bread())
	stage[0].call(&"_use_slots", stage[1])
	equal(hands.item, null, "in hand with bread in the toaster")
	stage[0].call(&"_press")
	stage[0].call(&"_process", 60.0)
	stage[0].call(&"_use_slots", stage[1])
	equal(hands.item.data.shade, 2, "how dark the toast is")
	_clear(stage)
	stage = await _stage("water_cooler")
	hands = Hands.of(stage[1])
	var vase := Held.new(&"vase", "Vase")
	vase.data["water"] = 0.0
	hands.take(vase)
	stage[0].call(&"_run", stage[1], false)
	await wait_until(func() -> bool: return vase.data["water"] >= 1.0, 3.0, "water in the vase")
	await get_tree().create_timer(0.5).timeout
	_clear(stage)
	stage = await _stage("office_fridge")
	check(not stage[0].get(&"is_open"), "the fridge starts open")
	stage[0].call(&"_swing", true)
	check((stage[0].get(&"_inside")[0] as Interactable).collision_layer != 0, "lunches cannot be read")
	_clear(stage)
	for kind: String in ["mug_rack", "candy_scale", "bulletin_board", "floor_fan", "desk_fan", "change_dish"]:
		_clear(await _stage(kind))
