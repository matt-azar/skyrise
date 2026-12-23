extends TestSuite
## The greenhouse's water, air and light.

const FOLDER := "res://game/props/generated/greenhouse_"

var _home: Node3D
var _garden: Garden


func test_night_opens_the_flowers_and_ends_on_leaving() -> void:
	await _begin()
	var switch := await _place("moon_switch", Vector3.ZERO)
	var lamp := await _place("shade_lamp", Vector3(2, 3, 0))
	var flowers := await _place("moonflower", Vector3(4, 0, 0))
	var insects := await _place("sound_spot", Vector3(6, 0, 0), {"only": "night", "sound_id": "loop_greenhouse_night"})
	var sky := game.get_node(^"Sky") as WorldEnvironment
	var day := sky.environment
	var exposure := day.tonemap_exposure
	equal(insects.call(&"is_playing"), false, "insects by day")
	_handle(switch, "Bring the night").use(game.player)
	equal(_garden.value(&"night"), true, "night after the switch")
	equal(insects.call(&"is_playing"), true, "insects by night")
	check(sky.environment != day, "the veil works on the game's own environment")
	Engine.time_scale = 12.0
	await wait_until(func() -> bool: return flowers.get(&"openness") == 1.0, 5.0, "the flowers to open")
	Engine.time_scale = 1.0
	check(not (lamp.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D).visible, "the lamp still burns at night")
	check(sky.environment.tonemap_exposure < exposure * 0.6, "the night is not dark")
	equal(day.tonemap_exposure, exposure, "the real exposure")
	await _leave()
	equal(sky.environment, day, "environment after leaving")
	equal(Save.section("stations")["greenhouse"]["night"], false, "night after leaving")
	_garden = null


func test_coins_stay_in_the_pond() -> void:
	await _begin()
	var pond := await _place("pond", Vector3.ZERO)
	equal(pond.call(&"coins_shown"), 1, "coins before any are thrown")
	_handle(pond, "Take a coin").use(game.player)
	check(Hands.has(self, "greenhouse_coin"), "no coin in hand")
	game.player.place(pond.to_global(Vector3(0, 0.02, -5.0)), PI, deg_to_rad(-25))
	await physics_frames(2)
	Hands.of(game.player).item.on_use.call(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the toss")
	await wait_until(func() -> bool: return pond.call(&"coins_shown") == 2, 5.0, "the coin to land")
	# A throw at the bridge does not count, and the coin can be picked up again.
	pond.call(&"throw", pond.to_global(Vector3(0, 1.2, 3)), Vector3.ZERO)
	await wait_until(func() -> bool: return not _home.find_children("Dropped*", "", false, false).is_empty() \
			or not _home.find_children("*", "RigidBody3D", true, false).is_empty(), 5.0, "the coin on the bridge")
	equal(pond.call(&"coins_shown"), 2, "coins after a miss")
	pond.free()
	var saved: Variant = JSON.parse_string(JSON.stringify(_garden.value(&"pond_coins")))
	_garden.put(&"pond_coins", saved)
	pond = await _place("pond", Vector3.ZERO)
	equal(pond.call(&"coins_shown"), 2, "coins on the next visit")
	_handle(pond, "Touch the water").use(game.player)
	equal(pond.find_children("*", "Seat", true, false).size(), 4, "seats on the rim")
	await _leave()


func test_the_desk_and_valves_agree() -> void:
	await _begin()
	var desk := await _place("climate_desk", Vector3.ZERO)
	var pond := await _place("pond", Vector3(12, 0, 0))
	var fountain := await _place("fountain_valve", Vector3(3, 0, 0))
	var mist := await _place("mist_valve", Vector3(5, 0, 0))
	var mister := await _place("mister", Vector3(5, 3, 0), {"length": 2.0})
	var climate := GreenhouseClimate.of(desk)
	var station := desk.get(&"screen") as ScreenStation
	var panel := station.get(&"panel") as Control
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	for key: Key in [KEY_3, KEY_UP, KEY_ENTER]:
		_type(key)
	equal(_garden.value(&"fountain"), true, "fountain after the keys")
	equal(_handle(fountain, "Turn off the fountain") != null, true, "the valve knows")
	await wait_until(func() -> bool: return pond.get(&"_power") == 1.0, 5.0, "the jets")
	_type(KEY_1)
	await get_tree().process_frame
	await _click(panel, Vector2(420, 350)) # The second lamp color.
	equal(_garden.value(&"lamp"), "red", "lamp after a click")
	for i: int in 6: # Every page draws.
		panel.call(&"show_page", i)
		await get_tree().process_frame
	station.leave()
	_handle(mist, "Turn on the mist").use(game.player)
	equal(mister.call(&"is_misting"), true, "mist after the valve")
	check(climate.wanted_humidity() > 90.0, "mist does not count as damp")
	climate.mist_left = 0.01
	await wait_until(func() -> bool: return not _garden.value(&"mist"), 2.0, "the clockwork")
	equal(mister.call(&"is_dripping"), true, "drips afterward")
	await _leave()


func test_the_watering_log_is_up_to_date() -> void:
	Save.section("stations")["greenhouse"] = {"visits": 2.0, "watered": 9.0, "climate_visits": [4.0, 5.0]}
	await _begin(false)
	var climate := GreenhouseClimate.of(_home)
	_garden.put(&"watered", 12)
	var lines := climate.watering_log()
	equal(lines[0][0] + lines[0][2], "Today\u2014", "newest line")
	equal(Array(lines[1]), ["Visit 3", "3", "you"], "this visit")
	equal(Array(lines[5]), ["Visit 1", "4", "you"], "first visit")
	equal(lines.size(), 7, "lines in the log")
	await _leave()


func test_fans_and_radiators() -> void:
	await _begin()
	var fan := await _place("ceiling_fan", Vector3(0, 3.5, 0))
	_handle(fan, "Stop the fan").use(game.player)
	equal(fan.call(&"capture"), false, "fan after the chain")
	fan.call(&"restore", true)
	equal(fan.get(&"running"), true, "fan restored")
	var radiator := await _place("radiator", Vector3(3, 0, 0))
	_handle(radiator, "Warm your hands").use(game.player)
	check(not Captions.showing(self).is_empty(), "warm hands say nothing")
	_handle(radiator, "Turn off the heat").use(game.player)
	_handle(radiator, "Warm your hands").use(game.player)
	equal(Captions.showing(self), "Stone cold.", "a cold radiator")
	for kind: String in ["glow_moss", "lantern_vine"]:
		var plant := await _place(kind, Vector3(6, 1, 0))
		(plant.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	await _leave()


func test_water_props_are_in_reach() -> void:
	await _begin()
	var x := 0.0
	for spot: Array in [
		["pond", Vector3(1.8, 0, 4.7), "Take a coin"], ["pond", Vector3(-4.6, 0, 0), "Touch the water"],
		["pond", Vector3(0, 0, 3.2), "Touch the water"], ["pond", Vector3(3.4, 0, 3.4), "Sit down"],
		["fountain_valve", Vector3(0, 0, 0.9), "Turn on the fountain"], ["mist_valve", Vector3(0, 0, 0.8), "Turn on the mist"],
		["moon_switch", Vector3(0, 0, 0.9), "Bring the night"], ["climate_desk", Vector3(0, 0, 0.7), "Use the climate desk"],
		["radiator", Vector3(0, 0, 0.8), "Warm your hands"], ["radiator", Vector3(0.5, 0, 0.8), "Turn off the heat"],
		["moonflower", Vector3(0, 0, 1.0), "Smell the flowers"], ["glow_moss", Vector3(0, 0, 0.9), "Touch the moss"],
	]:
		x += 14.0
		var prop := await _place(spot[0], Vector3(x, 0, 0))
		var goals := prop.find_children("*", "Interactable", true, false).filter(
				func(node: Node) -> bool: return (node as Interactable).prompt == spot[2])
		check(not goals.is_empty(), "%s has no \"%s\"" % [spot[0], spot[2]])
		var eye := prop.to_global((spot[1] as Vector3) + Vector3.UP * 1.67)
		var found := false
		for goal: Node in goals:
			for shape: Node in goal.find_children("*", "CollisionShape3D", true, false):
				var way := (shape as Node3D).global_position - eye
				var query := PhysicsRayQueryParameters3D.create(eye, eye + way.normalized() * Player.REACH,
						1 | (goal as Interactable).collision_layer)
				query.collide_with_areas = true
				found = found or prop.get_world_3d().direct_space_state.intersect_ray(query).get("collider") == goal
		check(found, "%s: \"%s\" is hidden or out of reach" % [spot[0], spot[2]])
	await _leave()


## Starts the game with a node that stands for the greenhouse's floor.
func _begin(fresh := true) -> void:
	var kept: Variant = Save.section("stations").get("greenhouse")
	await start_game()
	if not fresh:
		Save.section("stations")["greenhouse"] = kept
	_home = Node3D.new()
	game.floors.floor_root.add_child(_home)
	_home.global_position = game.player.global_position + Vector3(60, 0, 0)
	_garden = Garden.of(_home)
	await get_tree().process_frame


func _leave() -> void:
	game.floors.unload_floor()
	await get_tree().create_timer(0.25).timeout # Lets go of the sounds that were playing.


func _place(kind: String, at: Vector3, values := {}) -> Prop:
	var prop := (load(FOLDER + kind + ".tscn") as PackedScene).instantiate() as Prop
	for key: String in values:
		check(key in prop, "%s has no %s" % [kind, key])
		prop.set(key, values[key])
	prop.position = at
	_home.add_child(prop)
	await physics_frames(2)
	return prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to use called \"%s\"" % [prop.name, prompt])
	return null


func _type(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	game.player.station._station_input(event)


func _click(panel: Control, at: Vector2) -> void:
	await get_tree().process_frame
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	panel._gui_input(event)
