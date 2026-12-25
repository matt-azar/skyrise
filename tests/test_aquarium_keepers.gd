extends TestSuite
## The keepers' rooms: feeding, lights, the glass of Exhibit 9 and the pumps.


## Not typed as Prop: naming both Prop and Tank here makes Godot leak scripts at exit.
func _add(kind: String, at: Vector3, values := {}) -> StaticBody3D:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as StaticBody3D
	for key: String in values:
		prop.set(key, values[key])
	prop.position = at
	game.floors.floor_root.add_child(prop)
	return prop


func _tank(id: String) -> Tank:
	return _add("aq_tank", Vector3(0, 60, 0), {"tank_id": id}) as Tank


func _handle(prop: Node, id: String) -> Interactable:
	return prop.find_child(id, true, false) as Interactable


func test_feeding() -> void:
	await start_game()
	var player := game.player
	var tank := _tank("reef")
	var hatch := _add("aq_feed_chute", Vector3(-16, 62, 1), {"tank_id": "reef"})
	var chart := _add("aq_feeding_chart", Vector3(0, 60, 0))
	var fridge := _add("aq_food_fridge", Vector3(0, 60, 0))
	var held := Hands.of(player)
	_handle(fridge, "Squid").use(player)
	check(Hands.has(player, "aq_food:squid"), "no squid in hand")
	_handle(hatch, "Hatch").use(player)
	equal(tank.morsels.size(), 0, "squid in the reef")
	equal(int(held.item.data.portions), KeepersKit.PORTIONS, "squid after being refused")
	await get_tree().create_timer(0.6).timeout
	_handle(fridge, "Greens").use(player)
	_handle(hatch, "Hatch").use(player)
	await wait_until(func() -> bool: return not tank.morsels.is_empty(), 3.0, "greens to land")
	check(tank.has_water_at(tank.morsels[0].at), "the greens missed the water")
	equal(int(held.item.data.portions), KeepersKit.PORTIONS - 1, "portions left")
	check((chart.get(&"fed") as Dictionary).has("reef"), "the chart was not ticked")
	var day := int(chart.get(&"day"))
	chart.call(&"restore", JSON.parse_string(JSON.stringify(chart.call(&"capture"))))
	equal(int(chart.get(&"day")), day + 1, "the day after everybody was fed")


func test_food_is_prepared() -> void:
	await start_game()
	var kitchen := _add("aq_food_kitchen", game.player.global_position + Vector3(0, 0, -1.2))
	Hands.of(game.player).take(KeepersKit.bucket(&"sardines"))
	var board := _handle(kitchen, "Board") as PropStation
	board.use(game.player)
	for i: int in 8:
		kitchen.call(&"chop")
	var item := Hands.of(game.player).item
	equal(int(item.data.portions), KeepersKit.CHOPPED_PORTIONS, "portions after chopping")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the board to let go")
	_handle(kitchen, "Scale").use(game.player)
	equal(Hands.of(game.player).item, null, "in hand while weighing")
	_handle(kitchen, "Scale").use(game.player)
	equal(Hands.of(game.player).item, item, "in hand after weighing")


func test_lighting_desk() -> void:
	await start_game()
	var desk := _add("aq_light_desk", Vector3(0, 60, 0))
	var reef := _tank("reef")
	var kelp := _tank("kelp")
	desk.call(&"select", "reef")
	desk.call(&"set_mode", &"moon")
	equal(reef.lights, &"moon", "the reef's light")
	equal(kelp.lights, &"day", "the kelp's light")
	desk.call(&"set_scene", "closing")
	equal(kelp.lights, &"dusk", "the kelp's light at closing")
	desk.set(&"hour", 23.0)
	desk.call(&"turn_dial", 13.0)
	equal(reef.lights, &"day", "the reef's light at noon")
	desk.call(&"set_scene", "storm")
	desk.call(&"restore", JSON.parse_string(JSON.stringify(desk.call(&"capture"))))
	check(desk.get(&"storm"), "the storm was forgotten")
	desk.call(&"select", "ten")
	desk.call(&"set_mode", &"off")
	await get_tree().create_timer(2.4).timeout
	check((desk.call(&"find_control", "tank", "ten") as RefCounted).get(&"lit") as float >= 0.0, "10 has no lamp")
	equal(reef.lights, &"moon", "the reef's light after switching 10")
	check((desk.find_child("Desk", true, false) as PropStation).enabled, "the desk is shut")


func test_glass_wipes_clear() -> void:
	await start_game()
	var glass := _add("aq_dirty_glass", Vector3(0, 60, 0))
	var before := float(glass.call(&"amount_clean"))
	glass.call(&"scrape", Vector2(-1, 1.5), Vector2(1, 1.5))
	var after := float(glass.call(&"amount_clean"))
	check(after > before + 0.01, "nothing came off")
	glass.call(&"restore", JSON.parse_string(JSON.stringify(glass.call(&"capture"))))
	var later := float(glass.call(&"amount_clean"))
	check(later <= after and later > before, "the wiped part was not remembered")


func test_pump_room() -> void:
	await start_game()
	var board := _add("aq_valve_board", Vector3(0, 60, 0))
	var pump := _add("aq_pump", Vector3(4, 60, 0), {"waves": true})
	var tank := _tank("reef")
	check(not board.get(&"solved"), "the mains began steady")
	for i: int in 3:
		board.call(&"turn", i, (0.58 - (board.get(&"valves") as Array)[i]) * 2.5)
	check(board.get(&"solved"), "the mains never settled")
	board.call(&"set_waves", false)
	check(not tank.waves and not pump.get(&"running"), "the waves went on")
	board.call(&"restore", JSON.parse_string(JSON.stringify(board.call(&"capture"))))
	check(board.get(&"solved") and not board.get(&"waves_on"), "the board forgot")


func test_microscope() -> void:
	await start_game()
	var scope := _add("aq_microscope", game.player.global_position + Vector3(0, 0, -0.9))
	(_handle(scope, "Eyepiece") as PropStation).use(game.player)
	for i: int in 5:
		scope.call(&"put_in", i)
		await get_tree().process_frame
	await press(&"leave")
	equal(game.player.station, null, "station after looking up")


func test_phone_and_checkers() -> void:
	await start_game()
	var phone := _add("aq_wall_phone", game.player.global_position + Vector3(0, 0, -0.7))
	(_handle(phone, "Station") as PropStation).use(game.player)
	phone.call(&"dial", 0)
	await get_tree().create_timer(1.5).timeout
	check(Captions.showing(phone).begins_with("Busy"), "this phone was not busy")
	await press(&"leave")
	var table := _add("aq_keepers_table", Vector3(0, 60, 0))
	_handle(table, "Checkers").use(game.player)
	equal(int(table.get(&"played")), 1, "moves made")
	table.call(&"restore", 27.0)
	equal(int(table.get(&"played")), 27, "moves remembered")
	_handle(table, "Checkers").use(game.player)
	equal(int(table.get(&"played")), 28, "moves at the end of the game")


func test_every_keepers_prop_stands() -> void:
	await start_game()
	var kinds: Dictionary = Building.read_json("res://data/props/aquarium_keepers.json").props
	for file: String in DirAccess.get_files_at("res://game/props/generated/"):
		if kinds.has(file.get_basename()):
			_add(file.get_basename(), Vector3(randf() * 20.0, 60, 0))
	await physics_frames(20)
