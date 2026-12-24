extends TestSuite
## The signs of the Comet Diner: the neon and its switches, posters, boards, clocks, the
## restroom and the loose board in the fence.

const LEVEL := 57

var _heard: Array = []


func test_diner_signs_switches_work_the_neon() -> void:
	await _enter()
	_listen()
	var box := _find("signs_switches") as DinerSignsSwitches
	await _stand(Vector3(-1.75, 0, -4.1))
	await use(_part(box, "Open the sign box"), "the sign box")
	await wait_until(func() -> bool: return box.is_open, 1.0, "the box to open")
	await wait_until(func() -> bool: return (box.get(&"_door") as Node3D).rotation.y < -1.9, 2.0, "the door")
	await use(_part(box, "Turn the roof neon off"), "the roof switch")
	var roof := _find("signs_neon_roof") as DinerSignsNeon
	check(not roof.on and not (roof.get(&"_lamp") as Light3D).visible, "the roof sign is still lit")
	check((_find("signs_neon_comet") as DinerSignsNeon).on, "the tower went out with the roof")
	check(_heard.any(func(one: Array) -> bool: return one[0] == &"neon" and one[1].on and not one[1].roof), "nobody heard of it: %s" % [_heard])
	box.throw(0)
	box.throw(2)
	check(_heard.any(func(one: Array) -> bool: return one[0] == &"neon" and not one[1].on), "all is dark, and nobody knows")
	var state := box.capture()
	box.throw(1)
	check(roof.on, "the roof sign stays dark")
	box.restore(JSON.parse_string(JSON.stringify(state)) as Dictionary)
	await settle()
	check(not roof.on and box.is_open, "the switches were not kept")


func test_diner_signs_posters_are_real_and_can_be_seen() -> void:
	await _enter()
	var seen: Array[String] = []
	for node: Node in _all("diner_signs_poster"):
		var poster := node as DinerSignsPoster
		check(not poster.poster in seen, "two copies of " + poster.poster)
		seen.append(poster.poster)
		var facts := DinerSignsPoster.about(poster.poster)
		check(not String(facts.title).is_empty() and String(facts.about).length() < 130, "no good words for " + poster.poster)
	check(seen.size() >= 20, "only %d posters" % seen.size())
	var rows := FileAccess.get_file_as_string("res://docs/assets.csv")
	for id: String in seen:
		check(rows.contains(".webp#%s," % id), "no source on record for " + id)
	var one := _find("signs_poster_dining_north_a") as DinerSignsPoster
	await _stand(one.to_global(Vector3(0, 0, 1.2)) * Vector3(1, 0, 1))
	await use(_part(one, "Look at the poster"), "a poster")
	await settle()
	check(not Captions.showing(one).is_empty(), "the poster has nothing to say")
	await press(&"ui_cancel")


func test_diner_signs_boards_agree_with_the_menu() -> void:
	await _enter()
	var painter := FileAccess.get_file_as_string("res://tools/diner/signs_art.py")
	check(painter.contains("menu.json"), "the prices on the boards are not taken from the menu")
	var specials := _find("signs_specials") as DinerSignsSpecials
	var station := specials.get(&"_station") as PropStation
	await _stand(specials.to_global(Vector3(0, 0, 1.0)) * Vector3(1, 0, 1))
	await use(station, "the specials")
	await settle()
	specials.lines[1] = ""
	for key: Key in [KEY_P, KEY_I, KEY_E]:
		var event := InputEventKey.new()
		event.keycode = key
		event.unicode = key
		event.pressed = true
		station.pressed.emit(event)
	equal(specials.lines[1], "PIE", "the letters")
	await press(&"ui_cancel")
	var kept: Variant = JSON.parse_string(JSON.stringify(specials.capture()))
	specials.lines[1] = "NOTHING"
	specials.restore(kept as Dictionary)
	equal(specials.lines[1], "PIE", "the letters after coming back")
	var pie := _find("signs_pie")
	(_part(pie, "Change today's pie")).use(game.player)
	equal(int(pie.get(&"today")), 1, "today's pie")
	pie.call(&"restore", 2.0)
	equal(int(pie.get(&"today")), 2, "a pie that was kept")


func test_diner_signs_clocks_stop_at_ten_twenty_six() -> void:
	await _enter()
	var clocks := _all("diner_signs_clock")
	check(clocks.size() >= 5, "too few clocks")
	var clock := _find("signs_clock_dining") as DinerSignsClock
	(_part(clock, "Push the hand on")).use(game.player)
	await wait_until(func() -> bool: return clock.pushed > 6.0, 2.0, "the hand to move")
	game.player.place(Vector3(0, _ground() + 0.05, 4.0), 0.0, 0.0)
	await wait_until(func() -> bool: return clock.pushed == 0.0, 4.0, "the clock to be 10:26 again")


func test_diner_signs_restroom() -> void:
	await _enter()
	var stall := _find("signs_stall_b") as DinerSignsStall
	await _stand(stall.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 1.75))
	await use(_part(stall, "Knock"), "the taken stall")
	await wait_until(func() -> bool: return Captions.showing(stall) in DinerSignsStall.ANSWERS, 4.0, "an answer")
	game.player.place(Vector3(13.4, _ground() + 0.05, -12.0), PI / 2.0, 0.0) # Turned away
	await wait_until(func() -> bool: return stall.is_open and not stall.taken, 5.0, "the stall to be free")
	var free := _find("signs_stall_a") as DinerSignsStall
	var middle := free.global_position * Vector3(1, 0, 1)
	await _stand(middle + Vector3(0, 0, 1.75))
	await use(_part(free, "Open the door"), "the door of the stall")
	await _stand(middle + Vector3(0, 0, 0.35))
	(_part(free, "Close the door")).use(game.player)
	await wait_until(func() -> bool: return absf((free.get(&"_hinge") as Node3D).rotation.y) < 0.02, 2.0, "the door to shut")
	await use(_part(free, "Slide the latch"), "the latch")
	check(free.locked, "it does not lock")
	Input.action_press(&"back")
	game.player.rotation.y = 0.0
	await physics_frames(60)
	Input.action_release(&"back")
	check(game.player.global_position.z < middle.z + 0.9, "walked through a locked door")
	await _stand(Vector3(18.9, 0, -12.2))
	(_find("signs_scale") as Node).call(&"weigh")
	equal(int(_find("signs_scale").get(&"weighed")), 1, "weighed")
	await _stand(Vector3(13.6, 0, -12.1))
	await use(_part(_find("signs_combs"), "Buy a comb, 10¢"), "the comb machine")
	await wait_until(func() -> bool: return Hands.has(game.player, "comb"), 4.0, "a comb")
	await _stand(Vector3(14.5, 0, -13.7))
	await use(_part(_find("signs_mirror"), "Fix your hair"), "the mirror")
	check(Captions.showing(game.player).contains("sharp") or Captions.showing(_find("signs_mirror")).contains("sharp"), "not looking sharp")


func test_diner_signs_loose_board_shows_the_city() -> void:
	await _enter()
	var board := _find("signs_loose_board")
	await _stand(Vector3(-5.2, 0, 13.7))
	await use(_part(board, "Push the loose board aside"), "the loose board")
	check(bool(board.get(&"is_open")), "the board hangs still")
	check(bool(board.call(&"capture")), "the board is not kept")


## Where the bends and bulbs go is worked out in Python, so a sign could come out empty.
func test_diner_signs_neon_is_all_there() -> void:
	await _enter()
	var total := 0
	for node: Node in _all("diner_signs_neon"):
		var many := (node as DinerSignsNeon).triangles()
		check(many > 40, "%s has no tubes" % node.name)
		total += many
		print("%s: %d triangles" % [node.name, many])
	print("neon in all: %d triangles" % total)
	check(total < 120000, "too much glass: %d triangles" % total)


# Helpers --------------------------------------------------------------------------------------


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	game.player.place(Vector3(0, _ground() + 0.05, 4.0), 0.0, 0.0)
	await settle()


func _ground() -> float:
	return Building.elevation(LEVEL)


func _stand(at: Vector3) -> void:
	game.player.place(Vector3(at.x, _ground() + 0.05, at.z), 0.0, 0.0)
	await settle()


func _find(id: String) -> Node3D:
	var found := game.floors.find_child(id.to_pascal_case(), true, false) as Node3D
	check(found != null, "nothing called " + id)
	return found


func _all(kind: String) -> Array[Node]:
	return game.floors.find_children("Signs*", "", true, false).filter(func(node: Node) -> bool: return node.scene_file_path.get_file().get_basename() == kind)


func _part(of: Node, prompt: String) -> Interactable:
	for node: Node in of.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing called %s" % [of.name, prompt])
	return null


func _listen() -> void:
	_heard.clear()
	Diner.of(game.player).news.connect(func(what: StringName, about: Dictionary) -> void: _heard.append([what, about]))
