extends TestSuite
## Level 8 without the lanes: shoes, lockers, the scale, the workshop and the
## office, each used the way a player would.

const KINDS := "res://game/props/generated/bowling_%s.tscn"
const SLAB := Vector3(0, -40, 0)


## Puts a prop on a bare slab far from the floor's own furniture, with the player in front of it.
func _place(kind: String, away := 1.5) -> Prop:
	var root := game.floors.floor_root
	if not root.has_node(^"TestSlab"):
		var slab := StaticBody3D.new()
		slab.name = "TestSlab"
		root.add_child(slab)
		slab.position = SLAB
		Blocks.add_shape(slab, "Shape", Vector3(12, 1, 12), Vector3(0, -0.5, 0))
	var prop := (load(KINDS % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.floors.floor_root.global_position + SLAB
	game.player.place(prop.global_position + Vector3(0, 0.02, away), 0.0, 0.0)
	await _settle()
	return prop


## Building a prop takes a moment, and physics then hurries to catch up.
func _settle() -> void:
	await get_tree().create_timer(Player.STATION_SECONDS + 0.1).timeout # The camera may be on its way back.
	for i: int in 6:
		await get_tree().process_frame


func _held() -> Held:
	return Hands.of(game.player).item


func _id() -> String:
	return String(_held().id) if _held() != null else ""


func _find(prop: Node, prompt: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(prompt):
			return thing as Interactable
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frames(2)


func test_bowling_concourse_shoes() -> void:
	await start_game()
	var counter := await _place("shoe_counter")
	var wall := (load(KINDS % "shoe_wall") as PackedScene).instantiate() as BowlingShoeWall
	game.floors.floor_root.add_child(wall)
	wall.position = counter.position + Vector3(0, 0, -2.2)
	await _settle()
	await use(_find(counter, "Find your shoe size"), "the foot gauge")
	await press(&"right")
	await press(&"fire")
	check(wall.wearing > 0, "no shoes were lent")
	equal(BowlingShoeWall.size_of(wall.wearing), 10, "size lent")
	equal(game.player.station, null, "station after asking")
	var first := wall.wearing
	game.player.place(wall.global_position + Vector3(wall._place(first).x, 0.02, 1.1), 0.0)
	await _settle()
	await look_at_point(wall.to_global(wall._place(first) + Vector3(0, 0.1, 0.19)))
	await _settle()
	equal(game.player.target, wall._cubbies, "looking at the cubbies")
	equal(wall._pointed(game.player), first, "cubby in view")
	await get_tree().process_frame
	equal(wall._cubbies.prompt, "Take your own shoes back", "prompt at the player's own shoes")
	wall._cubbies.use(game.player)
	equal(wall.wearing, 0, "cubby after giving the shoes back")
	wall._use(BowlingShoeWall.CLAIMED, game.player)
	equal(_id(), "bowling_key:11", "from the claimed shoes")
	wall._wear(first, game.player)
	var saved: Variant = JSON.parse_string(JSON.stringify(wall.capture()))
	wall.restore({"wearing": 0, "key": false})
	wall.restore(saved)
	check(wall.wearing == first and wall.key_taken, "the wall forgot the shoes")
	for prompt: String in ["Ring for service", "Spray the shoes", "Ring up no sale", "Take a score sheet"]:
		_find(counter, prompt).use(game.player)
	equal(_id(), "scoresheet", "from the counter")


func test_bowling_concourse_lockers() -> void:
	await start_game()
	var lockers := await _place("lockers")
	_find(lockers, "Open locker 11").use(game.player)
	check(not lockers.get(&"is_open")[10], "locker 11 opened without its key")
	Hands.of(game.player).take(Held.new(&"bowling_key:11", "Locker key"))
	for number: int in range(1, 13):
		lockers.call(&"_use", game.player, number - 1)
	await wait_until(func() -> bool: return lockers.get(&"is_open")[10], 3.0, "locker 11")
	equal(_held(), null, "the key stays in the lock")
	_find(lockers, "Read note pinned")
	var saved: Variant = JSON.parse_string(JSON.stringify(lockers.call(&"capture")))
	lockers.call(&"restore", saved)
	check(lockers.get(&"unlocked"), "locker 11 locked itself")


func test_bowling_concourse_league_room() -> void:
	await start_game()
	var board := await _place("standings")
	var week: int = board.get(&"week")
	board.call(&"restore", board.call(&"capture"))
	equal(board.get(&"week"), week + 1, "week after coming back")
	var won := 0
	var lost := 0
	for row: Array in board.call(&"table"):
		won += int(row[1])
		lost += int(row[2])
	equal(won, lost, "games won and lost")
	board.queue_free()
	var case_ := await _place("trophy_case")
	await use(_find(case_, "Slide the glass"), "the glass")
	check(int(case_.get(&"open_side")) > 0, "the glass did not slide")
	_find(case_, "Lift out the trophy").use(game.player)
	equal(_id(), "bowling_trophy", "in hand")
	_find(case_, "Put the trophy back").use(game.player)
	equal(_held(), null, "in hand after putting it back")


func test_bowling_concourse_switches_reach_their_groups() -> void:
	await start_game()
	var listener := GDScript.new()
	listener.source_code = "extends Node\nvar cosmic := false\nfunc set_cosmic(on: bool) -> void:\n\tcosmic = on\n"
	listener.reload()
	var lane := listener.new() as Node
	lane.add_to_group(&"bowling_cosmic")
	add_child(lane)
	var speaker := (load(KINDS % "pa_speaker") as PackedScene).instantiate() as Node3D
	game.floors.floor_root.add_child(speaker)
	speaker.position = SLAB + Vector3(1, 2.5, 0)
	var panel := await _place("light_panel", 0.9)
	_find(panel, "Turn on cosmic bowling").use(game.player)
	check(lane.get(&"cosmic"), "cosmic bowling did not reach the lanes")
	lane.set(&"cosmic", false)
	panel.call(&"restore", JSON.parse_string(JSON.stringify(panel.call(&"capture"))))
	await get_tree().process_frame
	check(lane.get(&"cosmic"), "cosmic bowling was forgotten")
	lane.queue_free()
	panel.call(&"_announce", 0)
	await wait_until(func() -> bool: return Captions.showing(panel) == Voice.text_of("bowling/time_up"), 5.0, "the announcement")


func test_bowling_concourse_scale_and_popcorn() -> void:
	await start_game()
	var scale := await _place("penny_scale", 1.0)
	await use(_find(scale, "Step on the scale"), "the scale")
	await wait_until(func() -> bool: return scale.get(&"_card") != null, 9.0, "the fortune")
	check(absf(float(scale.get(&"_shown")) - Player.POUNDS) < 3.0, "the needle stopped at %s" % scale.get(&"_shown"))
	await press(&"fire")
	equal(_id(), "fortune", "in hand after the scale")
	scale.queue_free()
	var machine := await _place("popcorn")
	var before: int = machine.get(&"pile")
	_find(machine, "Scoop a bag").use(game.player)
	equal(_id(), "popcorn", "in hand after scooping")
	check(int(machine.get(&"pile")) < before, "the heap did not shrink")
	for i: int in 8:
		_held().on_use.call(game.player)
	equal(_held(), null, "in hand after eating it all")
	_find(machine, "Start the kettle").use(game.player)
	machine.set(&"_heat", 9.0)
	var low: int = machine.get(&"pile")
	await get_tree().create_timer(1.5).timeout
	check(int(machine.get(&"pile")) > low, "nothing popped")
	machine.set(&"_heat", 100.0)
	await physics_frames(3)
	check(not machine.get(&"running"), "the kettle never stops")


## On the floor itself, among its neighbors: whoever points at the kettle can start it.
func test_bowling_concourse_popcorn_starts_from_where_one_stands() -> void:
	await start_on(8)
	var machine := game.floors.floor_root.get_node(^"Generated/Props/Popcorn") as Prop
	for at: Vector3 in [Vector3(0, 0.02, 1.0), Vector3(0.35, 0.02, 1.5), Vector3(-0.4, 0.02, 0.8)]:
		game.player.place(machine.to_global(at), 0.0, 0.0)
		await _settle()
		for spot: Array in [[Vector3(0, 1.25, -0.02), "Start the kettle"], [Vector3(0.05, 1.43, 0.25), "Start the kettle"], [Vector3(0, 1.62, 0.23), "Start the kettle"], [Vector3(0, 0.94, 0.05), "Scoop a bag"]]:
			await look_at_point(machine.to_global(spot[0]))
			equal(game.player.target.prompt if game.player.target != null else "", spot[1], "from %s, looking at %s" % [at, spot[0]])
	await look_at_point(machine.to_global(Vector3(0, 1.25, -0.02)))
	await press(&"interact")
	check(machine.get(&"running"), "the kettle did not start")
	check((machine.get(&"_lit") as Node3D).visible, "the switch's lamp is out")
	await physics_frames(2)
	equal(game.player.target.prompt, "Stop the kettle", "looking at the kettle while it runs")
	await press(&"interact")
	check(not machine.get(&"running"), "the kettle did not stop")


func test_bowling_concourse_drills_a_ball() -> void:
	await start_game()
	var press_ := await _place("drill_press", 1.1)
	await use(_find(press_, "Drill a ball"), "the drill press")
	await press(&"right")
	await press(&"fire")
	await press(&"right")
	await press(&"fire")
	for hole: int in 3:
		equal(press_.get(&"_hole"), hole, "hole")
		await physics_frames(3)
		await _hold(&"fire", 1.8)
	equal(press_.get(&"_step"), 3, "step after three holes")
	await press(&"fire")
	equal(_id(), "bowling_ball:14", "in hand")
	equal(int(_held().data.weight), 14, "weight")
	equal(_held().data.span, "large", "span")


func test_bowling_concourse_mends_a_pin() -> void:
	await start_game()
	var bench := await _place("pin_bench", 1.0)
	await use(_find(bench, "Mend a pin"), "the lathe")
	await _hold(&"right", 2.6)
	equal(bench.get(&"_step"), 1, "step after sanding")
	await _hold(&"left", 2.6)
	equal(bench.get(&"_step"), 2, "step after painting")
	for at: float in [0.234, 0.258]:
		bench.set(&"_along", at)
		await physics_frames(2)
		await press(&"fire")
	equal(bench.get(&"_step"), 3, "step after both stripes")
	await press(&"fire")
	equal(_id(), "bowling_pin", "in hand")


func test_bowling_concourse_clock_and_tools() -> void:
	await start_game()
	var clock := await _place("time_clock", 1.0)
	await use(_find(clock, "Punch a card"), "the time clock")
	clock.call(&"_pick", 0)
	await press(&"fire")
	await wait_until(func() -> bool: return not clock.get(&"_busy"), 4.0, "the punch")
	equal(clock.get(&"punches")[0], 1, "punches on Walt's card")
	await press(&"leave")
	clock.call(&"restore", JSON.parse_string(JSON.stringify(clock.call(&"capture"))))
	equal(clock.get(&"punches")[0], 1, "punches on Walt's card after coming back")
	clock.queue_free()
	var board := await _place("tool_board", 0.9)
	board.position.y += 1.0
	_find(board, "Take the hammer").use(game.player)
	equal(_id(), "bowling_tool:hammer", "in hand")
	_find(board, "Hang up the hammer").use(game.player)
	equal(_held(), null, "in hand after hanging it up")
	var wrench := await _place("wrench")
	_find(wrench, "Pick up").use(game.player)
	_find(board, "Hang up the 7/16 wrench").use(game.player)
	check(_held() == null and (board.get(&"_hung")["wrench_7_16"] as Node3D).visible, "the wrench did not go back")


func test_bowling_concourse_office() -> void:
	await start_game()
	var safe := await _place("office_safe", 1.2)
	await use(_find(safe, "Try the safe"), "the safe")
	for turn: Array in [[1, 4], [-1, 9], [1, 11]]:
		while int(safe.get(&"_at")) != int(turn[1]):
			safe.call(&"turn", turn[0])
	await press(&"fire")
	await wait_until(func() -> bool: return safe.get(&"is_open"), 3.0, "the safe")
	equal(game.player.station, null, "station once the safe is open")
	check(_find(safe, "Read slip of paper").enabled, "the slip cannot be read")
	_find(safe, "Close the safe").use(game.player)
	safe.call(&"turn", 1)
	safe.call(&"_try")
	check(not safe.get(&"is_open"), "any number opens the safe")
	safe.queue_free()
	var desk := await _place("office_desk")
	desk.rotation.y = PI
	await _settle()
	await use(_find(desk, "Use the adding machine"), "the adding machine")
	for code: Key in [KEY_2, KEY_0, KEY_5]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		desk.call(&"_on_pressed", event)
	await press(&"fire")
	equal((desk.get(&"tape") as Array)[-1], "2.05 +", "last line of the tape")
	await press(&"extra")
	equal((desk.get(&"tape") as Array)[-1], "3.10 T", "total")
	await press(&"leave")
	_find(desk, "Open the drawer").use(game.player)
	_find(desk, "Pull the lamp chain").use(game.player)
	desk.call(&"restore", JSON.parse_string(JSON.stringify(desk.call(&"capture"))))
	check(desk.get(&"drawer_open") and not desk.get(&"lamp_on"), "the desk forgot its state")


func test_bowling_concourse_settee_seats() -> void:
	await start_game()
	var settee := await _place("settee")
	var seats := settee.find_children("*", "Area3D", true, false).filter(func(node: Node) -> bool: return node is Seat)
	equal(seats.size(), 7, "seats")
	for seat: Seat in seats:
		seat.use(game.player)
		equal(game.player.seat, seat, "seat in use")
		game.player.stand()
	_find(settee, "Take a paper cup").use(game.player)
	equal(_id(), "cup", "in hand")


func test_bowling_concourse_every_kind_opens() -> void:
	await start_game()
	var data := Building.read_json("res://data/props/bowling_concourse.json")
	for kind: String in data.props:
		var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
		game.floors.floor_root.add_child(prop)
		await get_tree().process_frame
		prop.queue_free()
