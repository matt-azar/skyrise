extends TestSuite
## The lamp deck, on top of the security floor's tower.


func test_security_lamp_aims_and_cells_answer() -> void:
	await _go(Vector3(2.4, 0.02, 2.15))
	var net := SecurityNet.of(game)
	var lamp := _prop("LampLight")
	var station := lamp.get_node(^"Station") as PropStation
	await use(station, "the lamp's desk")
	check(station.in_use(), "nobody is at the lamp")
	var before: float = lamp.get(&"around")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return absf(angle_difference(lamp.get(&"around"), before)) > 0.05, 4.0, "the lamp to turn")
	Input.action_release(&"right")
	await wait_until(func() -> bool: return (lamp.get(&"_speed") as Vector2).length() < 0.001, 3.0, "the lamp to stop")
	# The real light points at the cell.
	var cell: Dictionary = net.cells.filter(func(one: Dictionary) -> bool: return int(one.count) > 0 and int(one.tier) == 2)[0]
	_aim(lamp, cell)
	equal(lamp.call(&"aimed_at").get("number"), cell.number, "the cell in the beam")
	var light := lamp.get(&"_light") as SpotLight3D
	var goal := _floor(net.place_of(cell) * Vector3(0, 1.45, 0), false)
	check((goal - light.global_position).normalized().dot(-light.global_basis.z) > 0.995, "the light points somewhere else")
	check(light.visible and not light.shadow_enabled, "the light is dark, or costs shadows")
	# Two flashes come back.
	for i: int in 2:
		lamp.call(&"_shut", true)
		check(not light.visible, "the shutter leaks")
		lamp.call(&"_shut", false)
	var got: Array = []
	lamp.connect(&"answered", func(number: int, flashes: int) -> void: got.append([number, flashes]))
	await wait_until(func() -> bool: return not got.is_empty(), 12.0, "an answer")
	equal(got, [[int(cell.number), 2]], "the answer")
	# 51 does not wait to be asked.
	got.clear()
	_aim(lamp, net.cells[50])
	await wait_until(func() -> bool: return not got.is_empty(), 12.0, "51")
	equal(got, [[51, 1]], "what 51 says")
	station.leave()
	lamp.call(&"switch_on", false)
	var state: Dictionary = JSON.parse_string(JSON.stringify(lamp.call(&"capture")))
	lamp.call(&"switch_on", true)
	lamp.call(&"restore", state)
	check(not lamp.get(&"is_on") and not light.visible, "the switch was forgotten")
	equal((lamp.get(&"heard") as Array).size(), 2, "cells heard from")


func test_security_lamp_reaches_every_cell() -> void:
	await _go(Vector3(2.4, 0.02, 2.15))
	var lamp := _prop("LampLight")
	for cell: Dictionary in SecurityNet.of(game).cells:
		_aim(lamp, cell)
		equal(lamp.call(&"aimed_at").get("number"), cell.number, "the cell in the beam")


func test_security_lamp_signals_glasses_and_siren() -> void:
	await _go(Vector3(-3.4, 0.02, 0.1))
	var board := _prop("LampBoard")
	await use(board.get_node(^"Lamp1") as Interactable, "the red lamp")
	equal(board.call(&"capture"), [true, false, true], "the lamps")
	await wait_until(func() -> bool: return Captions.showing(board) == "Nobody will say.", 9.0, "an answer")
	await _walk_to(Vector3(3.4, 0.02, 0))
	var glasses := _prop("LampGlasses").get_node(^"Station") as PropStation
	await use(glasses, "the field glasses")
	check(glasses.field_of_view > 20.0, "the glasses start too near")
	await wait_until(func() -> bool: return glasses.hint.begins_with("Cell"), 3.0, "a cell in the glasses")
	await press(&"leave")
	await _walk_to(Vector3(2.3, 0.02, -2.1))
	var siren := _prop("LampSiren")
	var crank := siren.get_node(^"Station") as PropStation
	await use(crank, "the siren")
	await wait_until(func() -> bool: return bool(crank.get(&"_armed")), 2.0, "the button")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return int(siren.get(&"times")) == 1, 9.0, "the siren to get going")
	Input.action_release(&"fire")
	await press(&"leave")
	await wait_until(func() -> bool: return not siren.is_processing(), 9.0, "the siren to run down")
	check(not (siren.get(&"_wail") as AudioStreamPlayer3D).playing, "it still wails")


func _aim(lamp: Prop, cell: Dictionary) -> void:
	var way: Vector2 = lamp.call(&"way_to", cell)
	lamp.call(&"turn_to", way.x, way.y)
	lamp.call(&"_moved")


## Once the eyes are back from whatever was used last.
func _walk_to(at: Vector3) -> void:
	await get_tree().create_timer(0.9).timeout
	game.player.place(_floor(at))
	await settle()


func _go(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(50)
	game.elevator.place_at(50)
	game.player.place(_floor(at))
	await settle()


## A place on the lamp deck, or anywhere from the lowest storey up.
func _floor(at: Vector3, on_deck := true) -> Vector3:
	return game.floors.floor_root.global_transform * (at + (Vector3.UP * Building.lift("security", 3) if on_deck else Vector3.ZERO))


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop
