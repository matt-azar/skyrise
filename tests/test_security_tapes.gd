extends TestSuite
## The tape archive on the security floor.

const PROPS := "Generated/Props/"


func test_security_tapes_play_and_go_home() -> void:
	await _arrive()
	var rack := _prop("TapesRack")
	var floors := SecurityTapes.floors(game)
	check(floors.size() > 10, "only %d tapes" % floors.size())
	var id := "office"
	_stand_by("TapesRack", Vector3(0, 0.05, 0.9))
	await settle()
	await use(rack.get_node(^"HoleOffice") as Interactable, "a tape on the rack")
	equal(SecurityTapes.id_of(Hands.carried(game)), id, "tape in hand")
	check(not rack.call(&"has_reel", id), "the rack still has it")
	var player := _prop("TapesPlayer1")
	_stand_by("TapesPlayer1", Vector3(-0.3, 0.05, 0.95))
	await settle()
	await use(player.get_node(^"Door") as Interactable, "the tape door")
	equal(player.call(&"tape_inside"), id, "tape in the machine")
	equal(Hands.carried(game), null, "in hand after loading")
	await use(player.get_node(^"Station") as Interactable, "the screen")
	var station := player.get_node(^"Station") as PropStation
	check(station.in_use(), "nobody is watching")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return float(player.get(&"at")) > 4000.0, 20.0, "the dial to run the tape")
	Input.action_release(&"right")
	check(String(player.call(&"clock")) > "22:00:00" or float(player.get(&"at")) > 7200.0, "the clock did not run")
	var before: float = player.get(&"at")
	Input.action_press(&"left")
	await wait_until(func() -> bool: return float(player.get(&"at")) < before - 500.0, 20.0, "the tape to run back")
	Input.action_release(&"left")
	station.leave()
	# A saved tape is still in the machine, and off the shelf, next time.
	var state: Variant = JSON.parse_string(JSON.stringify(player.call(&"capture")))
	player.call(&"load_tape", {})
	player.call(&"restore", state)
	equal(player.call(&"tape_inside"), id, "tape after a save")
	check(absf(float(player.get(&"at")) - float(state.tape.at)) < 1.0, "the place on the tape was forgotten")
	(player.get_node(^"Door") as Interactable).use(game.player)
	equal(SecurityTapes.id_of(Hands.carried(game)), id, "tape taken out")
	(rack.get_node(^"HoleOffice") as Interactable).use(game.player)
	check(rack.call(&"has_reel", id), "the tape is not back on the shelf")
	equal(Hands.carried(game), null, "in hand after filing")


func test_security_tapes_odd_things_do_not_stay() -> void:
	await _arrive()
	var player := _prop("TapesPlayer1")
	player.call(&"load_tape", {"tape": "office", "at": 0.0, "erased": false, "label": ""})
	var odds: Array = player.call(&"odds")
	check(odds.size() > 2, "nothing odd on the tape")
	(player.get_node(^"Station") as PropStation).use(game.player)
	player.set(&"at", float(odds[1].start) + 1.0)
	player.set(&"_playing", false)
	await wait_until(func() -> bool: return player.get(&"odd_showing"), 3.0, "the odd thing")
	await wait_until(func() -> bool: return not player.get(&"odd_showing"), 4.0, "the odd thing to go")
	var at: float = player.get(&"at")
	check(at < float(odds[1].start) + 140.0, "the tape ran on by itself")
	await physics_frames(60)
	check(not player.get(&"odd_showing"), "it came back while the tape stood still")


func test_security_tapes_lost_floors_run_backward() -> void:
	await _arrive()
	var shelf := _prop("TapesLost")
	for id: String in ["none_13", "none_82"]:
		check(shelf.call(&"has_reel", id), "no tape " + id)
	(shelf.get_node(^"HoleNone82") as Interactable).use(game.player)
	var player := _prop("TapesPlayer1")
	(player.get_node(^"Door") as Interactable).use(game.player)
	check(player.call(&"is_snow") and player.call(&"is_backward"), "a lost floor has a picture")
	(player.get_node(^"Station") as PropStation).use(game.player)
	var first: String = player.call(&"clock")
	player.set(&"rate", 1000.0)
	player.call(&"advance", 1.0)
	check(String(player.call(&"clock")) < first, "the clock ran forward")
	(player.get_node(^"Station") as PropStation).leave()


func test_security_tapes_bench_work() -> void:
	await _arrive()
	var hands := Hands.of(game.player)
	var labeler := _prop("TapesLabeler")
	(_prop("TapesRack").get_node(^"HoleHotel") as Interactable).use(game.player)
	for letter: String in "mine".split(""):
		labeler.call(&"punch", letter)
	labeler.call(&"stick", game.player)
	equal(hands.item.data.label, "MINE", "label on the tape")
	var machines := _prop("TapesMachines")
	hands.item.data["at"] = 900.0
	(machines.get_node(^"Rewinder") as Interactable).use(game.player)
	equal(machines.call(&"tape_inside"), "hotel", "tape on the rewinder")
	await wait_until(func() -> bool: return (machines.get_node(^"Rewinder") as Interactable).enabled, 8.0, "the rewinder")
	(machines.get_node(^"Rewinder") as Interactable).use(game.player)
	equal(float(hands.item.data.at), 0.0, "tape after rewinding")
	(machines.get_node(^"Eraser") as Interactable).use(game.player)
	check(hands.item.data.erased, "the eraser did nothing")
	var player := _prop("TapesPlayer1")
	(player.get_node(^"Door") as Interactable).use(game.player)
	check(player.call(&"is_snow") and not player.call(&"is_backward"), "an erased tape has a picture")
	(player.get_node(^"Door") as Interactable).use(game.player)
	var rack := _prop("TapesRack")
	(rack.get_node(^"HoleHotel") as Interactable).use(game.player)
	equal(rack.get(&"labels").get("hotel"), "MINE", "label on the shelf")
	rack.call(&"restore", JSON.parse_string(JSON.stringify(rack.call(&"capture"))))
	equal(rack.get(&"labels").get("hotel"), "MINE", "label after a save")
	# Two floors on one reel.
	var splicer := _prop("TapesSplicer")
	(splicer.get_node(^"Station") as PropStation).use(game.player)
	await splicer.call(&"splice", game.player)
	var made := SecurityTapes.id_of(hands.item)
	check(made.begins_with("splice:"), "no splice in hand")
	var both := SecurityTapes.cameras(game, made).size()
	var parts_of := made.trim_prefix("splice:").split("+")
	equal(both, SecurityTapes.cameras(game, parts_of[0]).size() + SecurityTapes.cameras(game, parts_of[1]).size(), "cameras on the splice")


func test_security_tapes_index_and_ladder() -> void:
	await _arrive()
	var index := _prop("TapesIndex")
	for i: int in 6:
		index.call(&"slide", i)
		check(index.get_node("Drawer%d/Card" % i) is Document, "no card in drawer %d" % i)
	index.call(&"slide", -1)
	var ladder := _prop("TapesLadder")
	_stand_by("TapesLadder", Vector3(-0.5, 0.05, 1.3))
	await settle()
	var from := ladder.position
	await use(ladder.get_node(^"Push") as Interactable, "the ladder")
	await wait_until(func() -> bool: return not ladder.is_physics_processing(), 15.0, "the ladder to stop")
	check(ladder.position.distance_to(from) > 1.0, "the ladder hardly moved")
	var kept := ladder.position
	var state: Variant = JSON.parse_string(JSON.stringify(ladder.call(&"capture")))
	ladder.call(&"restore", {"along": 0.0})
	ladder.call(&"restore", state)
	check(ladder.position.distance_to(kept) < 0.01, "the ladder's place was forgotten")


func _arrive() -> void:
	await start_game()
	await game.floors.load_floor(48)
	game.elevator.place_at(48)
	await physics_frames(3)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop


func _stand_by(id: String, at: Vector3) -> void:
	game.player.place(_prop(id).to_global(at), 0.0, 0.0)
