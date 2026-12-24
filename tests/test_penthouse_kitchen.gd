extends PenthouseSuite
## The penthouse's kitchen and dining room, used the way a person would.


func _handles(prop: Node3D, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var handle := node as Interactable
		if handle.prompt.begins_with(words) and handle.enabled:
			return handle
	check(false, "%s has nothing to \"%s\"" % [prop.name, words])
	return null


## Uses a part of a prop by its words, without walking there.
func _press(prop: Node3D, words: String) -> void:
	if prop.has_method(&"_refresh"):
		prop.call(&"_refresh")
	var handle := _handles(prop, words)
	if handle != null:
		handle.use(game.player)
	await get_tree().process_frame


func _held() -> Held:
	return Hands.of(game.player).item


## Lets the last sounds stop before the test run ends, or they count as leaks.
func _done() -> void:
	await clean_up()
	await get_tree().create_timer(0.6).timeout


func test_everything_can_be_used() -> void:
	# Opens and presses every single thing once, twice, and looks for errors.
	await enter("KitchenRange")
	var props := game.floors.floor_root.get_node(^"Generated/Props")
	for prop: Node in props.get_children():
		if not (prop.name.begins_with("Kitchen") or prop.name.begins_with("Dining")):
			continue
		for again: int in 2:
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if is_instance_valid(node) and node.is_inside_tree() and not node is ActivityStation and not node is Seat:
					(node as Interactable).use(game.player)
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	Hands.of(game.player).discard()
	# Everything remembered can be given back.
	var level := game.floors.level
	await game.floors.load_floor(1)
	await game.floors.load_floor(level)
	await physics_frames(3)
	await _done()


func test_tea() -> void:
	var stove := await enter("KitchenRange")
	var sink := await enter("KitchenSink")
	var tray := await enter("KitchenTea")
	stand(stove, Vector3(0, 0, 0.9))
	await _press(stove, "Take the kettle")
	equal(_held().id, &"kettle", "in hand")
	await _press(tray, "Pour the tea")
	check(_held().id == &"kettle" and float(_held().data.water) == 0.0, "an empty kettle poured")
	await _press(sink, "Fill the kettle")
	equal(_held().data.water, 1.0, "water in the kettle")
	await _press(stove, "Put the kettle on")
	equal(_held(), null, "in hand after putting the kettle down")
	stove.call(&"_turn_burner", game.player, stove.get(&"kettle_on"))
	stove.call(&"_process", 20.0)
	stove.call(&"_process", 0.1)
	check((stove.get(&"_whistle") as AudioStreamPlayer3D).playing, "the kettle does not whistle")
	await _press(stove, "Take the kettle")
	await _press(tray, "Pour the tea")
	await get_tree().create_timer(2.2).timeout
	Hands.of(game.player).discard()
	await _press(tray, "Take the tea")
	equal(_held().title, "Cup of tea", "in hand")
	for i: int in 6:
		if _held().verb == "Drink":
			_held().on_use.call(game.player)
	equal(_held().title, "Empty cup", "after drinking")
	await _press(sink, "Wash the cup")
	check(not _held().data.has("dirty"), "the cup is still dirty")
	Hands.of(game.player).discard()
	await _done()


func test_breakfast() -> void:
	var stove := await enter("KitchenRange")
	await _press(await enter("KitchenEggs"), "Take the egg")
	await _press(stove, "Crack the egg")
	stove.call(&"_turn_burner", game.player, PenthouseRange.PAN)
	stove.call(&"_process", 14.0)
	await _press(stove, "Lift out the egg")
	equal(_held().title, "Fried egg", "in hand")
	for i: int in 4:
		_held().on_use.call(game.player)
	equal(_held().title, "Used plate", "after eating")
	Hands.of(game.player).discard()
	var bread := await enter("KitchenBread")
	var toaster := await enter("KitchenToaster")
	await _press(bread, "Cut a slice")
	await _press(toaster, "Put the bread in")
	await _press(toaster, "Push down")
	toaster.call(&"_process", 11.0)
	await _press(toaster, "Take the toast")
	await _press(bread, "Butter it")
	equal(_held().title, "Buttered toast", "in hand")
	Hands.of(game.player).discard()
	await _done()


func test_dumbwaiter_brings_something_back() -> void:
	var lift := await enter("KitchenDumbwaiter")
	stand(lift, Vector3(0, 0, 1.0))
	var cup := PenthouseLarder.cup()
	cup.data["dirty"] = true
	Hands.of(game.player).take(cup)
	await _press(lift, "Put the")
	await _press(lift, "Send it down")
	await wait_until(func() -> bool: return not lift.get(&"busy"), 12.0, "the dumbwaiter")
	await _press(lift, "Take the cup")
	check(_held().title.begins_with("Cup, washed"), "the cup came back as " + _held().title)
	Hands.of(game.player).discard()
	await _done()


func test_supper() -> void:
	var candles := await enter("DiningCandelabraA")
	stand(candles, Vector3(1.6, -0.76, 0))
	await _press(candles, "Light the candles")
	await get_tree().create_timer(2.6).timeout
	check(candles.get(&"lit"), "the candles did not light")
	await _press(candles, "Blow out")
	await get_tree().create_timer(0.8).timeout
	check(not candles.get(&"lit"), "the candles still burn")
	var ivy := await enter("DiningSettingIvy")
	var before := ((ivy.get(&"_glass") as Held).data.level) as float
	ivy.call(&"_left_alone")
	check(float((ivy.get(&"_glass") as Held).data.level) < before, "Ivy's glass is as full as ever")
	var chair := await enter("DiningIvysChair")
	stand(chair, Vector3(0, 0, 3.4))
	await _press(await enter("DiningGong"), "Strike the gong")
	game.player.yaw = chair.global_rotation.y + PI
	await wait_until(func() -> bool: return chair.get(&"pulled"), 4.0, "Ivy's chair")
	var wine := await enter("DiningWine")
	await _press(wine, "Pour a glass")
	await wait_until(func() -> bool: return _held() != null and _held().title == "Glass of wine", 4.0, "the wine")
	Hands.of(game.player).discard()
	await _done()
