extends TestSuite
## What the player carries: throwing, looking closely, landing, breaking and rolling.


func _made(title: String, size := Vector3.ONE * 0.08, mass := 0.2) -> Held:
	var held := Held.new(&"test_thing", title, size)
	held.mass = mass
	OfficeItems.add(held, Blocks.box_mesh(size, "#808080"), OfficeItems.at(0, size.y / 2.0, 0))
	Hands.of(game.player).take(held)
	return held


func _stand() -> void:
	await start_on(30)
	game.elevator.open_doors()
	game.player.place(Vector3(0, Building.elevation(30) + 0.02, 2.4), PI, 0.0)
	await settle()


func test_a_tap_puts_down_and_a_hold_throws() -> void:
	await _stand()
	var hands := Hands.of(game.player)
	_made("Wooden block")
	await press(&"extra")
	equal(hands.item, null, "in hand after a tap")
	var lying := get_tree().get_first_node_in_group(Hands.Dropped.GROUP) as Hands.Dropped
	check(lying != null and lying.linear_velocity.length() < 2.0, "a tap threw it")
	lying.queue_free()
	_made("Wooden block")
	Input.action_press(&"extra")
	var down := InputEventAction.new()
	down.action = &"extra"
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().create_timer(1.2).timeout
	check(hands.item != null, "thrown before the key was let go")
	var up := InputEventAction.new()
	up.action = &"extra"
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await get_tree().process_frame
	equal(hands.item, null, "in hand after a throw")
	var flying := get_tree().get_first_node_in_group(Hands.Dropped.GROUP) as Hands.Dropped
	check(flying != null and flying.linear_velocity.length() > 8.0, "a long hold was a weak throw")
	check(Facts.has(Hands.THROWN), "the reminder stays for good")


func test_looking_closely_turns_the_item_and_not_the_player() -> void:
	await _stand()
	var held := _made("Snow globe")
	var yaw := game.player.yaw
	Input.action_press(Hands.EXAMINE)
	await get_tree().create_timer(0.5).timeout
	check(game.player.turning, "not turning it")
	check(absf(held.position.x) < 0.02, "it is not in front of the eyes")
	var before := held.basis
	Hands.of(game.player)._turn(Vector2(0.8, 0.3))
	await settle()
	check(not held.basis.is_equal_approx(before), "it did not turn")
	equal(game.player.yaw, yaw, "the player's yaw")
	Input.action_release(Hands.EXAMINE)
	await get_tree().create_timer(0.5).timeout
	check(not game.player.turning, "still turning it")
	check(held.basis.is_equal_approx(held.pose.basis), "it did not come back as it was")
	# Given away while held up, it goes back to how it was first.
	Input.action_press(Hands.EXAMINE)
	await get_tree().create_timer(0.3).timeout
	Hands.of(game.player).put_down()
	check(not game.player.turning, "the view stays locked with empty hands")
	Input.action_release(Hands.EXAMINE)


func test_a_glass_breaks_only_when_thrown() -> void:
	await _stand()
	_made("Glass")
	var dropped := Hands.of(game.player).put_down()
	await get_tree().create_timer(1.5).timeout
	check(is_instance_valid(dropped), "it broke when put down")
	dropped.queue_free()
	game.player.pitch = -1.0
	await settle()
	_made("Glass")
	var thrown := Hands.of(game.player).throw(1.0)
	var number := thrown.get_instance_id()
	await wait_until(func() -> bool: return not is_instance_id_valid(number), 3.0, "the glass to break")
	_made("Glass").precious = true
	var kept := Hands.of(game.player).throw(1.0)
	await get_tree().create_timer(1.5).timeout
	check(is_instance_valid(kept), "a precious glass broke")


func test_names_say_what_things_are_made_of() -> void:
	for pair: Array in [["Paper cup", &"paper"], ["Teacup", &"glass"], ["Snow globe", &"plain"], ["Key to 2408", &"metal"],
			["Tennis ball", &"rubber"], ["Hand towel", &"soft"], ["Magnifying glass", &"plain"], ["Flat stone", &"stone"], ["Umbrella", &"wood"]]:
		equal(Stuff.kind_of(Held.new(&"", pair[0])), pair[1], pair[0])
	for kind: StringName in Stuff.KINDS:
		check(ResourceLoader.exists("res://art/sounds/%s.ogg" % Stuff.KINDS[kind].sound), "no sound for %s" % kind)
	check(Stuff.is_round(Held.new(&"", "Orange")) and not Stuff.is_round(Held.new(&"", "Ballot")), "what rolls")


func test_a_throw_works_a_switch() -> void:
	await _stand()
	var bell := Interactable.new()
	bell.prompt = "Ring the bell"
	Blocks.add_shape(bell, "Shape", Vector3(0.6, 0.6, 0.1), Vector3.ZERO)
	game.floors.floor_root.add_child(bell)
	var eye := game.player.camera.global_position
	bell.global_position = eye - game.player.camera.global_basis.z * 2.0
	bell.global_rotation.y = game.player.yaw
	var rung := [0]
	bell.used.connect(func(_by: Player) -> void: rung[0] += 1)
	await settle()
	_made("Tennis ball", Vector3.ONE * 0.066, 0.06)
	Hands.of(game.player).throw(0.8)
	await wait_until(func() -> bool: return rung[0] > 0, 2.0, "the bell")
	await get_tree().create_timer(0.5).timeout
	equal(rung[0], 1, "times the bell rang")


func test_walking_into_a_ball_rolls_it() -> void:
	await _stand()
	_made("Tennis ball", Vector3.ONE * 0.066, 0.06)
	var ball := Hands.of(game.player).put_down()
	ball.linear_velocity = Vector3.ZERO
	ball.global_position = game.player.global_position + Vector3(0, 0.05, 0.8)
	await get_tree().create_timer(0.8).timeout
	var from := ball.global_position
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ball.global_position.distance_to(from) > 0.6, 3.0, "the ball to roll off")
	Input.action_release(&"forward")


func test_things_stack() -> void:
	await _stand()
	var spot := game.player.global_position + Vector3(0, 0, 0.8)
	_made("Wooden box", Vector3(0.3, 0.2, 0.3), 1.0)
	var low := Hands.of(game.player).put_down()
	low.global_position = spot
	low.linear_velocity = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	await look_at_point(low.global_position + Vector3.UP * 0.2)
	_made("Wooden box", Vector3(0.2, 0.2, 0.2), 0.5)
	var high := Hands.of(game.player).put_down()
	await get_tree().create_timer(1.0).timeout
	check(high.global_position.y > low.global_position.y + 0.15, "the second box is not on the first")


func test_what_flies_in_its_own_way_does_so_from_both_keys() -> void:
	await _stand()
	var held := _made("Paper plane")
	var flown := [0]
	held.own_throw = true
	held.on_use = func(who: Player) -> void:
		flown[0] += 1
		Hands.of(who).discard()
	Hands.of(game.player).throw(1.0)
	equal(flown[0], 1, "throws")
	equal(Hands.of(game.player).item, null, "in hand after it")


func test_a_thing_from_a_floor_that_is_gone_is_thrown_like_any_other() -> void:
	await _stand()
	var held := _made("Flat stone")
	var gone := Interactable.new() # Stands for the pile it came from, no longer in the tree.
	held.own_throw = true
	held.on_use = gone.use
	check(Hands.of(game.player).throw(0.5) != null, "it stays in the hand")
	equal(Hands.of(game.player).item, null, "in hand after it")
	gone.free()


func test_a_station_shows_its_keys_again_the_next_time() -> void:
	await _stand()
	var desk := PropStation.new()
	desk.view = Marker3D.new()
	desk.add_child(desk.view)
	desk.hint = "[Space]  Throw"
	game.floors.floor_root.add_child(desk)
	desk.use(game.player)
	desk.say_hint("You missed.")
	desk.leave()
	equal(desk.hint, "[Space]  Throw", "after a passing word")
	desk.use(game.player)
	desk.hint = "[Space]  Next"
	desk.leave()
	equal(desk.hint, "[Space]  Next", "after a script set it for good")
	desk.say_hint("[Space]  Again")
	desk.use(game.player)
	desk.leave()
	equal(desk.hint, "[Space]  Again", "after a word while nobody was there")
	desk.queue_free()
