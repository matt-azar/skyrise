extends TestSuite
## High Iron in the arcade's workshop: the repair, and the game.


func _repair() -> HighIronRepair:
	return game.floors.floor_root.get_node(^"Generated/Props/WorkshopHighIron") as HighIronRepair


func _stand() -> void:
	game.player.place(_repair().to_global(Vector3(0.62, 0.02, 1.0)), 0.0, 0.0)
	await settle()


func _seat(index: int) -> GymOffer:
	return _repair().find_children("*", "GymOffer", true, false)[index] as GymOffer


func _hold(knob: Interactable, until: Callable) -> void:
	await look_at_point(knob.global_position)
	equal(game.player.target, knob, "looking at the knob")
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_until(until, 20.0, "the knob to come round")
	var let_go := InputEventAction.new()
	let_go.action = &"interact"
	Input.parse_input_event(let_go)
	Input.flush_buffered_events()
	await settle()


func test_arcade_workshop_high_iron_is_mended() -> void:
	await start_on(12)
	var repair := _repair()
	await _stand()
	check(not repair.is_fixed and not repair.machine.station.enabled, "it works already")
	# The dead chip comes out, and the others go round.
	await use(_seat(1), "the second socket")
	check(Hands.has(self, "high_iron_chip"), "nothing in the hand")
	equal(repair.seats[1], HighIronRepair.NONE, "chip in the second socket")
	await use(_seat(4), "the tray")
	equal(repair.seats[4], HighIronRepair.DEAD, "chip in the tray")
	for step: int in [2, 0, 2, 3, 1, 6, 3]:
		_seat(step).use(game.player)
	if Hands.of(game.player).item != null:
		_seat(5).use(game.player)
	equal(repair.seats.slice(0, 4), [0, 1, 2, 3], "chips in the sockets")
	check(not repair.is_fixed, "it works while the picture rolls")
	for i: int in 2:
		var knob := repair._dial_handles[i]
		await _hold(knob, func() -> bool: return repair.is_right(i) and absf(repair.knobs[i] - HighIronRepair.RIGHT[i]) < 0.02)
	check(repair.is_fixed, "it is not mended: %s %s" % [repair.seats, repair.knobs])
	var state: Dictionary = JSON.parse_string(JSON.stringify(repair.capture()))
	repair.restore(state)
	check(repair.is_fixed, "it forgot that it was mended")
	game.player.place(repair.to_global(Vector3(0, 0.02, 1.0)), 0.0, 0.0)
	await settle()
	await use(repair.machine.station, "the machine")
	equal(game.player.station, repair.machine.station, "station in use")
	await press(&"leave")
	# A chip that was carried off is in the tray again.
	state.seats[2] = -1
	repair.restore(state)
	check(repair.seats.has(2) and not repair.is_fixed, "a chip is lost")


## Somebody who lets go at the right moment builds to the top.
func test_arcade_workshop_high_iron_can_be_topped_out() -> void:
	var iron := ArcadeMachines.make_game("high_iron")
	iron._setup()
	iron.begin()
	var floors: Array = iron.get(&"floors")
	for tick: int in 30000:
		floors = iron.get(&"floors")
		var off: float = float(iron.get(&"beam_x")) - (floors[-1] as Vector2).x
		iron.fire_tapped = absf(off) < 3.0
		iron.step()
		if iron.score > iron.par:
			break
	check(iron.score > iron.par, "a steady hand only made %d" % iron.score)
	equal(iron.table()[0][0], "TKO", "who holds the record")
	iron.free()
