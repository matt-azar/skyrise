extends TestSuite
## Marlowe's and The Other Shoe, on level 15.

const Stock := preload("res://game/props/mall/west15/stock.gd")


func test_mall_west15_perfume_and_gifts() -> void:
	await _arrive()
	var counter := _prop("MarlowePerfume")
	var station := await _enter(counter, Vector3(-12.6, 0, 4.8))
	for held: float in [0.6, 1.0, 0.3]:
		await press(&"left")
		await _hold(held)
	check(counter.call(&"is_done"), "three notes did not make a perfume")
	equal(counter.call(&"title"), "Croquet", "the perfume's name")
	var amounts: Array = counter.get(&"amounts")
	check(amounts[1] > amounts[0] and amounts[0] > amounts[2], "holding longer did not pour more: %s" % [amounts])
	check(String(counter.call(&"description")).contains("old roses"), "the description missed the strongest note")
	await _hold(0.1)
	check(not station.in_use(), "still at the counter")
	_carries(&"mall_perfume")
	var held := _hands().item
	held.on_use.call(game.player)
	equal(int(held.data.left), 13, "sprays left")
	# Wrap the perfume, then the gift, and get it all back.
	var desk := _prop("MarloweWrap")
	for layer: int in 2:
		var wrapping := await _enter(desk, Vector3(-17.3, 0, 12.2))
		equal(_hands().item, null, "in hand while wrapping")
		await press(&"right")
		await _hold(0.1)
		await wait_until(func() -> bool: return not wrapping.in_use(), 6.0, "the wrapping")
		_carries(&"mall_gift")
	_hands().item.on_use.call(game.player)
	_carries(&"mall_gift")
	_hands().item.on_use.call(game.player)
	equal(_hands().item, held, "what came out of the gift")
	check(held.is_visible_in_tree(), "the unwrapped perfume cannot be seen")
	# Leaving without wrapping gives it back.
	var again := await _enter(desk, Vector3(-17.3, 0, 12.2))
	again.leave()
	equal(_hands().item, held, "after changing one's mind")
	_hands().discard()
	await _enter(desk, Vector3(-17.3, 0, 12.2))
	await _hold(0.1)
	await wait_until(func() -> bool: return _hands().item != null, 6.0, "a gift of nothing")
	_hands().item.on_use.call(game.player)
	equal(_hands().item, null, "in hand after unwrapping nothing")


func test_mall_west15_mannequins_move_unseen() -> void:
	await _arrive()
	var folk := _prop("MarloweFolk")
	game.player.place(_at(-16.2, 0.02, 2.6), 0.0)
	await look_at_point(_at(-14.4, 1.2, 0.3))
	await get_tree().create_timer(0.8).timeout
	var stage: Array = (folk.get(&"figures") as Array).filter(func(figure: RefCounted) -> bool: return figure.get(&"id") in ["ada", "vera", "hugh"])
	for figure: RefCounted in stage:
		figure.set(&"patience", 0.4)
	var before := stage.map(func(figure: RefCounted) -> Array: return [figure.get(&"pose"), figure.get(&"spot")])
	await get_tree().create_timer(2.0).timeout
	equal(stage.map(func(figure: RefCounted) -> Array: return [figure.get(&"pose"), figure.get(&"spot")]), before, "mannequins being watched")
	await look_at_point(_at(-18.0, 1.2, 8.0))
	await get_tree().create_timer(2.0).timeout
	var after := stage.map(func(figure: RefCounted) -> Array: return [figure.get(&"pose"), figure.get(&"spot")])
	for i: int in stage.size():
		check(after[i] != before[i], "%s did not move" % stage[i].get(&"id"))
	# The bell brings one to the till.
	game.player.place(_at(-15.4, 0.02, 9.6), PI)
	folk.call(&"call_to_till")
	var ada: RefCounted = stage.filter(func(figure: RefCounted) -> bool: return figure.get(&"id") == "ada")[0]
	await wait_until(func() -> bool: return (ada.get(&"spot") as Vector4).x < -18.9 and absf((ada.get(&"spot") as Vector4).z - 4.7) < 0.1, 8.0, "someone at the till")
	# A hat can be given and taken back.
	_hands().take(Stock.hat("fedora"))
	_hands().item.on_use.call(game.player)
	check(_hands().item.data.worn, "the hat is not on")
	var handle := ada.get(&"handle") as Interactable
	handle.use(game.player)
	equal(ada.get(&"hat_id"), "fedora", "the mannequin's hat")
	equal(_hands().item, null, "in hand after giving the hat")
	handle.use(game.player)
	_carries(&"hat:fedora")
	_hands().discard()


func test_mall_west15_hats_and_fitting_room() -> void:
	await _arrive()
	var hats := _prop("MarloweHats")
	var folk := _prop("MarloweFolk")
	var station := await _enter(hats, Vector3(-13.0, 0, -3.6))
	await press(&"right")
	await press(&"right")
	equal(hats.get(&"trying"), 2, "the hat on trial")
	await _hold(0.1)
	check(not station.in_use(), "still at the mirror")
	_carries(&"hat:bowler")
	_hands().discard()
	await _enter(hats, Vector3(-13.0, 0, -3.6))
	station.leave()
	check(folk.call(&"wants_hat", "boater") or folk.call(&"wants_hat", "top"), "nobody wanted the hat that was left")
	var rooms := _prop("MarloweFitting")
	check(rooms.get(&"occupied"), "the third fitting room is free")
	var curtain := (rooms.get(&"_handles") as Array)[2] as Interactable
	curtain.use(game.player)
	check(not (rooms.get(&"open") as Array)[2], "the curtain opened without asking")
	curtain.use(game.player)
	await wait_until(func() -> bool: return (rooms.get(&"open") as Array)[2], 3.0, "the curtain")
	await get_tree().create_timer(0.7).timeout
	check(not (rooms.get(&"_shoes") as Node3D).visible, "the shoes are still there")
	check(folk.get(&"red_shoes"), "nobody wears the red shoes")
	var saved: Variant = rooms.call(&"capture")
	rooms.call(&"restore", JSON.parse_string(JSON.stringify(saved)))
	check((rooms.get(&"open") as Array)[2], "the curtain was forgotten")


func test_mall_west15_shoes() -> void:
	await _arrive()
	var wall := _prop("ShoeWall")
	var tap := (wall.get(&"_handles") as Array)[0] as Interactable
	tap.use(game.player)
	equal(Stock.worn, "tap", "shoes on")
	var before := _sounds()
	game.player.stepped.emit(2.6)
	await get_tree().process_frame
	check(_sounds() >= before + 2, "tap shoes make no sound of their own")
	var scope := _prop("ShoePedoscope")
	await _enter(scope, Vector3(-13.0, 0, -6.5))
	await _hold(0.1)
	check(scope.call(&"is_on"), "the X-ray is off")
	check(Captions.showing(self).contains("steel"), "the X-ray missed the taps: " + Captions.showing(self))
	game.player.station.leave()
	tap.use(game.player)
	equal(Stock.worn, "", "shoes after changing back")
	# All three feet.
	var device := _prop("ShoeBrannock")
	var station := await _enter(device, Vector3(-17.6, 0, -10.9))
	for foot: int in 3:
		Input.action_press(&"back")
		Input.action_press(&"left")
		await wait_until(func() -> bool: return device.call(&"is_measured"), 6.0, "the bars to touch")
		Input.action_release(&"back")
		Input.action_release(&"left")
		await _hold(0.1)
		equal(device.get(&"foot"), (foot + 1) % 3, "the next foot")
	check(Captions.showing(self).begins_with("Other: 9 1/2 D"), "the odd reading: " + Captions.showing(self))
	station.leave()


func test_mall_west15_box_step() -> void:
	await _arrive()
	var lesson := _prop("ShoeDance")
	for print_: Vector3 in lesson.get(&"PRINTS"):
		game.player.place(lesson.to_global(Vector3(print_.x, 0.04, print_.y)))
		await physics_frames(3)
	equal(lesson.get(&"dances"), 1, "dances finished")


func test_mall_west15_the_other_shoe_drops() -> void:
	await _arrive()
	var ladder := _prop("ShoeLadder")
	var station := ladder.get(&"_station") as PropStation
	game.player.place(_at(-11.9, 0.02, -13.4), -PI / 2.0)
	await physics_frames(3)
	station.use(game.player)
	await settle()
	Input.action_press(&"right")
	await wait_until(func() -> bool: return absf(float(ladder.get(&"place")) - 1.35) < 0.15, 8.0, "the ladder")
	Input.action_release(&"right")
	await get_tree().create_timer(0.5).timeout
	check(ladder.call(&"at_box"), "rolled past the box")
	await press(&"interact")
	check(ladder.get(&"opened"), "the box is shut")
	await press(&"interact")
	_carries(&"mall_warm_shoe")
	await get_tree().create_timer(0.4).timeout
	check(not ladder.get(&"paired"), "it dropped too soon")
	_hands().put_down()
	await wait_until(func() -> bool: return Facts.has("mall_w15.paired"), 6.0, "the other shoe")
	await wait_until(func() -> bool: return _prop("ShoeSign").get(&"paired"), 4.0, "the sign")


## Uses every handle in both shops twice, and lets everything run for a moment.
func test_mall_west15_every_handle() -> void:
	await _arrive()
	game.player.place(_at(-15.0, 0.02, 6.6), 0.0)
	var uses := 0
	for round_number: int in 2:
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not (prop.name.begins_with("Marlowe") or prop.name.begins_with("Shoe")):
				continue
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if is_instance_valid(node) and not node is ActivityStation and not node is Seat:
					(node as Interactable).use(game.player)
					uses += 1
		await get_tree().create_timer(2.5).timeout
	check(uses > 100, "only %d handles" % uses)
	check(_prop("MarloweSnow").call(&"is_snowing"), "no snow")
	_hands().discard()


func _arrive() -> void:
	await start_game()
	await ride_to(15)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _hands() -> Hands:
	return Hands.of(game.player)


func _enter(prop: Prop, from: Vector3) -> PropStation:
	var station := prop.get_node(^"Station") as PropStation
	game.player.place(_at(from.x, 0.02, from.z))
	await physics_frames(3)
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await settle()
	return station


## A point on level 15, with its height from the floor.
func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, Building.elevation(15) + y, z)


func _hold(seconds: float) -> void:
	Input.action_press(&"fire")
	var event := InputEventAction.new()
	event.action = &"fire"
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().create_timer(seconds).timeout
	Input.action_release(&"fire")
	await settle()


func _sounds() -> int:
	return game.player.find_children("*", "AudioStreamPlayer3D", true, false).size()


func _carries(id: StringName) -> void:
	var held := _hands().item
	check(held != null and held.id == id, "not carrying %s but %s" % [id, held.id if held != null else &"nothing"])
