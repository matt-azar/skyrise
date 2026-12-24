extends TestSuite
## The break room on level 30: open, take, heat, pour, vend and eat.

const LEVEL := 30


func test_kitchen_cupboards_hold_things_and_remember() -> void:
	await _enter()
	var counter: KitchenProp = _prop("Counter")
	var player := game.player
	await _stand(2.17, -6.4)
	var door: KitchenProp.Leaf = counter.leaves["wall2"]
	await use(door.handle, "a cupboard")
	check(door.open, "the cupboard stayed shut")
	await _seconds(0.5)
	var spot: KitchenProp.Place = door.places[0]
	await use(spot.handle, "a mug")
	var mug := Hands.of(player).item as KitchenCup
	check(mug != null, "no mug in hand")
	check(spot.taken, "the mug is still on the shelf")
	await physics_frames(3)
	await use(spot.handle, "the gap the mug left")
	equal(Hands.of(player).item, null, "in hand after putting it back")
	check(not spot.taken, "the mug did not go back")
	await use(spot.handle, "the mug again")
	var saved: Variant = counter.call(&"capture")
	counter.call(&"restore", {})
	check(not door.open and not spot.taken, "the cupboard did not reset")
	counter.call(&"restore", JSON.parse_string(JSON.stringify(saved)))
	check(door.open and spot.taken, "the cupboard forgot")
	for id: String in counter.leaves:
		counter.set_open(id, true)
		await _seconds(0.05)
		for spot_in: KitchenProp.Place in (counter.leaves[id] as KitchenProp.Leaf).places:
			check(spot_in.taken or spot_in.held != null, "nothing in " + id)
	# An empty shelf is full again the next time.
	for spot_in: KitchenProp.Place in door.places:
		spot_in.taken = true
	counter.set_open("wall2", false, true)
	check(not door.places[1].taken, "the empty shelf stayed empty")


func test_kitchen_tap_fills_a_mug_to_drink() -> void:
	await _enter()
	var player := game.player
	var mug := Kitchen.make("mug:amber") as KitchenCup
	Hands.of(player).take(mug)
	await _stand(2.5, -6.2)
	var tap: Prop = _prop("KitchenTap")
	await use(tap.find_children("*", "Interactable", true, false)[0] as Interactable, "the tap")
	await _seconds(0.1)
	check(mug.is_full(), "the tap left the mug at %s" % mug.level())
	equal(mug.title, "Mug of water", "its name")
	for i: int in 6:
		await press(Hands.USE)
	equal(mug.level(), 0.0, "left after drinking")
	equal(mug.data.water, 0.0, "water left")
	await _seconds(1.6)


func test_kitchen_fridge_food_can_be_heated_and_eaten() -> void:
	await _enter()
	var player := game.player
	var fridge: KitchenProp = _prop("Fridge")
	await _stand(-0.35, -6.7)
	await use((fridge.leaves["fridge"] as KitchenProp.Leaf).handle, "the fridge")
	await _seconds(0.5)
	check((fridge.get(&"_lamp") as Light3D).visible, "the fridge is dark")
	await use((fridge.leaves["fridge"] as KitchenProp.Leaf).places[7].handle, "the curry")
	var curry := Hands.of(player).item as KitchenFood
	check(curry != null and curry.id == &"food:curry", "no curry in hand")
	fridge.set_open("fridge", false, true)
	check(not (fridge.get(&"_lamp") as Light3D).visible, "the light stays on in a shut fridge")

	var oven: KitchenProp = _prop("Microwave")
	await _stand(4.0, -6.2)
	await use((oven.leaves["door"] as KitchenProp.Leaf).handle, "the microwave door")
	await _seconds(0.5)
	await use(oven.get(&"_spot") as Interactable, "the turntable")
	equal(oven.get(&"inside"), curry, "in the microwave")
	await use(oven.get(&"_start") as Interactable, "the start button")
	check(oven.get(&"running") and not (oven.leaves["door"] as KitchenProp.Leaf).open, "it did not start with its door shut")
	oven.set(&"left", 11.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(oven.call(&"capture")))
	equal(saved.inside.id, "food:curry", "saved in the microwave")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not oven.get(&"running"), 10.0, "the ding")
	Engine.time_scale = 1.0
	check(curry.data.hot and curry.has_node(^"Steam"), "the curry is cold")
	oven.set_open("door", true)
	await _seconds(0.5)
	await use(oven.get(&"_spot") as Interactable, "the hot curry")
	equal(Hands.of(player).item, curry, "in hand")
	equal(curry.title, "Hot Dennis's curry", "its name")
	await press(Hands.USE)
	check(curry.data.open, "the lid is still on")
	for i: int in 5:
		await press(Hands.USE)
	equal(curry.data.bites, 0, "bites left")
	equal(curry.title, "Empty tub", "its name when eaten")

	var bin: Prop = _prop("KitchenBin")
	await _stand(-3.15, -6.4)
	await use(bin.find_children("*", "Interactable", true, false)[0] as Interactable, "the bin")
	equal(Hands.of(player).item, null, "in hand after the bin")


func test_kitchen_microwave_refuses_metal() -> void:
	await _enter()
	var oven: KitchenProp = _prop("Microwave")
	oven.call(&"put_in", Kitchen.make("food:plonk"))
	oven.call(&"press_start")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not oven.get(&"running"), 5.0, "it to give up")
	Engine.time_scale = 1.0
	check(not (oven.get(&"inside") as KitchenFood).data.hot, "it heated a can")


func test_kitchen_coffee_machine_pours() -> void:
	await _enter()
	var player := game.player
	var machine: Prop = _prop("KitchenCoffee")
	await _stand(1.2, -6.2)
	Hands.of(player).take(Kitchen.make("mug:white"))
	await physics_frames(3)
	await use(machine.get(&"_spot") as Interactable, "the drip tray")
	var mug := machine.get(&"cup") as KitchenCup
	check(mug != null, "no mug under the spout")
	var latte := (machine.get(&"_buttons") as Array)[2] as Interactable
	await use(latte, "the latte button")
	check(machine.get(&"pouring"), "nothing happened")
	Engine.time_scale = 6.0
	await wait_until(func() -> bool: return not machine.get(&"pouring"), 10.0, "the coffee")
	Engine.time_scale = 1.0
	await physics_frames(3)
	check(mug.level() > 0.8 and mug.data.hot, "the mug is not full of something hot")
	await use(machine.get(&"_spot") as Interactable, "the full mug")
	equal(Hands.of(player).item, mug, "in hand")
	equal(mug.title, "Mug of latte", "its name")
	await press(Hands.USE)
	check(mug.level() < 0.75, "nobody drank")
	check(not Captions.showing(player).is_empty(), "it tastes of nothing")
	# Without a cup nothing pours.
	Hands.of(player).discard()
	machine.call(&"choose", 0)
	check(not machine.get(&"pouring"), "it pours without a cup")


func test_kitchen_vending_machine_vends() -> void:
	await _enter()
	var player := game.player
	var machine: Prop = _prop("KitchenVending")
	var tray: Array[Held] = machine.get(&"tray")
	await _stand(-2.15, -6.6)
	await use((machine.get(&"_slots") as Array)[1] as Interactable, "slot 12")
	check(machine.get(&"busy"), "it did not start")
	await wait_until(func() -> bool: return not machine.get(&"busy"), 6.0, "the snack")
	equal(tray.size(), 1, "in the tray")
	var station := machine.get(&"_station") as PropStation
	await use(station, "the keypad")
	equal(player.station, station, "station in use")
	for code: Key in [KEY_3, KEY_1]:
		await _type(code)
	check(machine.get(&"busy"), "typing 31 did nothing")
	await wait_until(func() -> bool: return not machine.get(&"busy"), 6.0, "the bar")
	equal(tray.size(), 2, "in the tray")
	for code: Key in [KEY_9, KEY_9]:
		await _type(code)
	check(not machine.get(&"busy"), "it sold slot 99")
	await press(&"leave")
	await _seconds(0.5)
	var flap := machine.get(&"_tray_handle") as Interactable
	await use(flap, "the flap")
	var bar := Hands.of(player).item as KitchenFood
	check(bar != null and bar.id == &"food:almost_bar", "no bar in hand")
	for i: int in 4:
		await press(Hands.USE)
	equal(bar.title, "Empty wrapper", "its name when eaten")
	Hands.of(player).discard()
	await use(flap, "the flap again")
	equal(Hands.of(player).item.id, &"food:loud_crisps", "the first snack")
	# One that catches on its coil wants a shove.
	machine.set(&"_bought", 5)
	machine.call(&"vend", 0)
	await wait_until(func() -> bool: return machine.get(&"stuck") != null, 4.0, "it to stick")
	await _seconds(0.1)
	await use(machine.get(&"_shove") as Interactable, "the glass")
	await wait_until(func() -> bool: return tray.size() == 1 and not machine.get(&"busy"), 4.0, "it to fall")


func test_kitchen_cooler_fills_a_paper_cup() -> void:
	await _enter()
	var player := game.player
	var cooler: Prop = _prop("KitchenCooler")
	await _stand(-1.25, -6.1)
	var handles := cooler.find_children("*", "Interactable", true, false)
	await use(handles[2] as Interactable, "the paper cups")
	var cup := Hands.of(player).item as KitchenCup
	check(cup != null, "no cup in hand")
	await use(handles[1] as Interactable, "the hot tap")
	await wait_until(func() -> bool: return cooler.get(&"running") == -1, 5.0, "the water")
	equal(Hands.of(player).item, cup, "back in hand")
	equal(cup.title, "Paper cup of hot water", "its name")


func test_kitchen_everything_can_be_made() -> void:
	await _enter()
	var ids: Array[String] = ["glass", "paper_cup", "napkin"]
	for food: String in Kitchen.data().food:
		ids.append("food:" + food)
	for mug: String in Kitchen.data().mugs:
		ids.append("mug:" + mug)
	for odd: String in Kitchen.data().odds:
		ids.append("odd:" + odd)
	for id: String in ids:
		Hands.of(game.player).take(Kitchen.make(id))
		var held := Hands.of(game.player).item
		for i: int in 9:
			if Hands.of(game.player).item == held and held.on_use.is_valid() and not held.verb.is_empty():
				held.on_use.call(game.player)
		if held is KitchenFood and is_instance_valid(held):
			check(held.data.bites == 0 or (held as KitchenFood).spec.get("frozen", false), id + " cannot be finished")
		Hands.of(game.player).discard()
	for id: String in Kitchen.data().vending:
		check(Kitchen.data().food.has(id), "nothing called " + id)
	await _seconds(0.1)


func test_kitchen_rests_when_nobody_is_near() -> void:
	await _enter()
	await _stand(0.0, -9.0)
	game.player.place(Vector3(0, Building.elevation(LEVEL) + 0.02, 4.0))
	await physics_frames(5)
	for id: String in ["Counter", "Fridge", "Microwave", "KitchenCoffee", "KitchenCooler", "KitchenVending"]:
		check(not (_prop(id) as Node).is_processing(), id + " is working for nobody")


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await physics_frames(3)


func _prop(id: String) -> Variant:
	return game.floors.floor_root.get_node("Generated/Props/" + id)


func _stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(LEVEL) + 0.02, z), PI, 0.0)
	await physics_frames(5)


func _seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


func _type(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
