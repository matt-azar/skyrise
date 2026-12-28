extends TestSuite
## The Empty Sleeve on level 16, and the office and the grotto on level 17.

const DIR := "res://game/props/mall/magic/"


## The generator leaves a script out without a word if it can't load it.
func test_props_have_their_scripts() -> void:
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/mall_magic.json"))
	kinds = kinds.get("props", kinds)
	var count := 0
	for kind: String in kinds:
		var entry: Variant = kinds[kind]
		if entry is Dictionary and (entry as Dictionary).has("script"):
			var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate()
			check(made.get_script() != null, "%s has lost its script" % kind)
			made.free()
			count += 1
	check(count > 30, "only %d scripted props" % count)


func test_cups_follow_the_ball() -> void:
	await _arrive(16)
	var cups := _prop("Cups")
	var station := await _enter("Cups")
	for i: int in 3:
		await _cup_round(cups, true)
		equal(cups.get(&"streak"), i + 1, "cups in a row")
	# The fourth time the ball is under none of them.
	await _until_mode(cups, 0)
	await press(&"fire")
	await _until_mode(cups, 2)
	await _number(1)
	await wait_until(func() -> bool: return not station.in_use(), 10.0, "the gloves to cheat")
	_carries(&"mall_ball")
	equal(cups.get(&"streak"), 4, "in a row after the cheat")
	await _enter("Cups")
	for i: int in 3:
		await _cup_round(cups, true)
	await wait_until(func() -> bool: return Hands.has(self, "mall_wand"), 8.0, "the good wand")
	await _enter("Cups")
	await _until_mode(cups, 0)
	await _cup_round(cups, false)
	equal(cups.get(&"streak"), 0, "in a row after a miss")
	equal(cups.get(&"best"), 7, "best")
	station.leave()


func _until_mode(prop: Prop, mode: int) -> void:
	await wait_until(func() -> bool: return prop.get(&"mode") == mode, 14.0, "%s to reach mode %d" % [prop.name, mode])


func _cup_round(cups: Prop, right: bool) -> void:
	await _until_mode(cups, 0)
	await press(&"fire")
	await _until_mode(cups, 2)
	var place := int(cups.get(&"ball_place"))
	var before := int(cups.get(&"streak"))
	await _number((place if right else (place + 1) % 3) + 1)
	await wait_until(func() -> bool: return cups.get(&"streak") != before, 6.0, "the cup to lift")


func test_the_card_trick_works() -> void:
	# Every card, by arithmetic.
	var gathered: Callable = (load(DIR + "cards.gd") as GDScript).gathered
	for chosen: int in 21:
		var packet: Array[int] = []
		for i: int in 21:
			packet.append(i)
		for time: int in 3:
			packet = gathered.call(packet, packet.find(chosen) % 3)
		equal(packet[10], chosen, "the eleventh card")
	# And once with the real ones.
	await _arrive(16)
	var cards := _prop("Cards")
	var station := await _enter("Cards")
	await press(&"fire")
	await _until_mode(cards, 2)
	var mine: int = (cards.get(&"packet") as Array[int])[17]
	for time: int in 3:
		await _until_mode(cards, 2)
		await _number((cards.get(&"packet") as Array[int]).find(mine) % 3 + 1)
	await wait_until(func() -> bool: return cards.get(&"found") >= 0, 8.0, "the card")
	equal(cards.get(&"found"), mine, "the card it found")
	station.leave()


func test_the_cabinet_goes_both_ways() -> void:
	await _arrive(16)
	var here := _prop("Cabinet")
	var there := _prop("CabinetTwin")
	for way: Array in [[here, there, 17], [there, here, 16]]:
		var from := way[0] as Prop
		var to := way[1] as Prop
		var player := game.player
		if way[2] == 17:
			player.place(from.to_global(Vector3(0, 0.1, 0)), from.global_rotation.y, 0.0)
		await physics_frames(10)
		check(from.call(&"holds", player), "not in the cabinet: %s" % from.to_local(player.global_position))
		await wait_until(func() -> bool: return bool(from.get(&"is_open")) and not from.get(&"_busy"), 4.0, "an open door")
		(_handles(from)[1]).use(player)
		check(player.frozen, "not held still")
		await wait_until(func() -> bool: return to.call(&"holds", player), 6.0, "the other cabinet")
		await wait_until(func() -> bool: return bool(to.get(&"is_open")) and not to.get(&"_busy"), 4.0, "the door to open")
		check(not player.frozen, "still frozen")
		await wait_until(func() -> bool: return game.floors.level == way[2], 2.0, "level %d" % way[2])
	# Out by the front.
	var door := here.to_global(Vector3(0, 0, 1.75))
	game.player.yaw = here.global_rotation.y + PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.distance_to(door) < 0.5, 5.0, "walking out")
	Input.action_release(&"forward")
	# The hat goes by itself.
	await wait_until(func() -> bool: return not here.get(&"_busy"), 3.0, "the cabinet to settle")
	var hat := (here.get(&"_hat") as Node3D).visible
	_handles(here)[0].use(game.player)
	await get_tree().create_timer(1.0).timeout
	equal((there.get(&"_hat") as Node3D).visible, hat, "the hat in the other cabinet")
	equal((here.get(&"_hat") as Node3D).visible, not hat, "the hat left behind")


func test_the_hat_and_the_gags() -> void:
	await _arrive(16)
	var hat := _handles(_prop("Hat"))[0]
	var found: Array[String] = []
	for i: int in 8:
		hat.use(game.player)
		await get_tree().create_timer(0.5).timeout
		var held := Hands.of(game.player).item
		check(held != null, "nothing in the hat")
		if held != null:
			found.append(String(held.id))
			if held.on_use.is_valid():
				held.on_use.call(game.player)
	for id: String in ["mall_flowers", "mall_scarf", "mall_chicken", "mall_egg", "mall_hat_note", "mall_clock", "mall_hat", "mall_carrot"]:
		check(found.has(id), "no %s in the hat, only %s" % [id, found])
	# What can be bought can be paid for.
	Hands.of(game.player).take(_novelty("chicken"))
	_handles(_prop("Register"))[0].use(game.player)
	check(bool(Hands.of(game.player).item.data.get("paid", false)), "not paid for")
	await get_tree().create_timer(2.4).timeout
	# The specs show what the mirror does.
	var specs := _novelty("specs")
	Hands.of(game.player).take(specs)
	specs.on_use.call(game.player)
	await settle()
	check(specs.get(&"_worn"), "the specs are not on")
	specs.on_use.call(game.player)
	check(not specs.get(&"_worn"), "the specs are not off")
	var rings := _prop("Rings")
	_handles(rings)[0].use(game.player)
	check(rings.get(&"linked"), "the rings are not linked")
	var button := _prop("Button")
	_handles(button)[0].use(game.player)
	await get_tree().create_timer(0.5).timeout
	equal(button.get(&"pressed"), 1, "presses of the button")


func test_fortune_and_mirror() -> void:
	await _arrive(16)
	var machine := _prop("Fortune")
	var tell := _handles(machine).filter(func(it: Interactable) -> bool: return it != machine.get(&"_take"))[0] as Interactable
	tell.use(game.player)
	var take := machine.get(&"_take") as Interactable
	await wait_until(func() -> bool: return take.enabled, 9.0, "the card")
	take.use(game.player)
	_carries(&"mall_fortune")
	check(String(Hands.of(game.player).item.data.words).length() > 8, "an empty fortune")
	var mirror := _prop("Mirror")
	var before := int(mirror.get(&"which"))
	_handles(mirror)[0].use(game.player)
	check(mirror.get(&"which") != before, "the mirror did not bend")
	# Nothing sees the rabbit directly.
	check(game.player.camera.cull_mask & (1 << (Theater.ONLY_ON_FILM - 1)) == 0, "the rabbit can be seen")


func test_illusions() -> void:
	await _arrive(16)
	var lines := _prop("Lines")
	var station := await _enter("Lines")
	var before := float(lines.get(&"amount"))
	Input.action_press(&"right")
	await get_tree().create_timer(0.8).timeout
	Input.action_release(&"right")
	check(float(lines.get(&"amount")) > before + 0.1, "the line did not grow")
	await press(&"fire")
	check((lines.get(&"_truth") as Label3D).text.contains("OFF BY") or (lines.get(&"_truth") as Label3D).text.contains("RIGHT"), "no answer")
	station.leave()
	var spiral := _prop("Spiral")
	_handles(spiral)[0].use(game.player)
	await get_tree().create_timer(1.0).timeout
	check(float(spiral.get(&"amount")) > 0.2, "the spiral is still")


func test_the_stage() -> void:
	await _arrive(16)
	var stage := _prop("Stage")
	(stage.get(&"_rope") as Interactable).use(game.player)
	check(stage.get(&"is_open"), "the curtain is shut")
	var box := stage.get(&"_box_handle") as Interactable
	for state: int in [1, 2, 0]:
		box.use(game.player)
		await wait_until(func() -> bool: return stage.get(&"box_state") == state and not stage.get(&"_busy"), 9.0, "the box to be %d" % state)
	(stage.get(&"_table_handle") as Interactable).use(game.player)
	await get_tree().create_timer(3.0).timeout
	check((stage.get(&"_table") as Node3D).position.y > 0.7, "the table is on the floor")


func test_the_office() -> void:
	await _arrive(17)
	var cameras := _prop("Cameras")
	var station := await _enter("Cameras")
	for i: int in 9:
		await press(&"right")
		await physics_frames(4)
	equal(cameras.get(&"which"), 0, "back at the first camera")
	await press(&"left")
	equal(cameras.get(&"which"), 8, "the last camera")
	check(cameras.get(&"_upstairs") != null, "nothing upstairs")
	station.leave()
	var microphone := await _enter("Mic")
	await _number(3)
	microphone.leave()
	var phone := _prop("Phone")
	_handles(phone)[0].use(game.player)
	_handles(phone)[0].use(game.player)
	# The locker wants its key.
	var locker := _prop("Locker6")
	_handles(locker)[0].use(game.player)
	check(not locker.get(&"is_open"), "opened without a key")
	var keys := _prop("Keys")
	(keys.get(&"_handles") as Array[Interactable])[2].use(game.player)
	_carries(&"mall_key:2")
	_handles(locker)[0].use(game.player)
	check(locker.get(&"is_open"), "still locked")
	(keys.get(&"_handles") as Array[Interactable])[2].use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after hanging the key up")
	var pour := _handles(_prop("Coffee"))[0]
	pour.use(game.player)
	await get_tree().create_timer(3.5).timeout
	pour.use(game.player)
	_carries(&"mall_coffee")
	for id: String in ["Umbrella", "Bear", "Globe", "Radio"]:
		_handles(_prop(id))[0].use(game.player)
		var held := Hands.of(game.player).item
		check(held != null and held.on_use.is_valid(), "no use for " + id)
		if held != null:
			held.on_use.call(game.player)
			held.on_use.call(game.player)
	var chair := _prop("ChairMic").find_children("*", "Seat", true, false)[0] as Seat
	chair.use(game.player)
	equal(game.player.seat, chair, "seat")
	game.player.stand()


func test_the_grotto() -> void:
	await _arrive(17)
	var lights := _prop("Lights")
	var tree := _prop("Tree")
	(lights.get(&"_plug_handle") as Interactable).use(game.player)
	check(not lights.call(&"lit"), "lit with a loose bulb")
	var loose := int(lights.get(&"loose"))
	(lights.get(&"_bulb_handles") as Array[Interactable])[0].use(game.player)
	check(not lights.call(&"lit"), "the wrong bulb was loose")
	(lights.get(&"_bulb_handles") as Array[Interactable])[loose].use(game.player)
	check(lights.call(&"lit") and tree.get(&"_is_lit"), "the grotto is dark")
	var ornaments := _handles(_prop("Ornaments"))[0]
	var hang := tree.get(&"_handle") as Interactable
	while (tree.get(&"hung") as Array).size() < 26:
		var before := (tree.get(&"hung") as Array).size()
		ornaments.use(game.player)
		hang.use(game.player)
		if (tree.get(&"hung") as Array).size() == before:
			check(false, "an ornament did not hang")
			break
	ornaments.use(game.player)
	_carries(&"mall_star")
	hang.use(game.player)
	check(tree.get(&"starred"), "no star on the tree")
	# A photograph of someone on the throne.
	var throne := game.floors.floor_root.get_node(^"Generated/Props/MagicThrone").find_children("*", "Seat", true, false)[0] as Seat
	Hands.of(game.player).take(_novelty("santa_hat"))
	(_prop("Tripod").get(&"_start") as Interactable).use(game.player)
	throne.use(game.player)
	equal(game.player.seat, throne, "seat")
	await wait_until(func() -> bool: return Hands.has(self, "mall_photo"), 16.0, "the photo")
	check((_prop("Tripod").get(&"last") != null) == (DisplayServer.get_name() != "headless"), "no picture")
	game.player.stand()
	var band := _prop("Band")
	for i: int in 4:
		(band.get(&"_switches") as Array[Interactable])[i].use(game.player)
	equal(band.get(&"playing"), [true, true, true, true] as Array[bool], "the band")
	var snow := _prop("SnowMachine")
	(snow.get(&"_handle") as Interactable).use(game.player)
	check(snow.get(&"running"), "no snow")
	var nutcracker := _prop("NutcrackerA")
	_handles(nutcracker)[0].use(game.player)
	var advent := _prop("Advent")
	(advent.get(&"_handles") as Array[Interactable])[9].use(game.player)
	check((advent.get(&"opened") as Array[int]).has(9), "door 1 is shut")


func test_everything_is_remembered() -> void:
	await _arrive(17)
	for id: String in ["Tree", "Lights", "Cups", "Advent", "Keys", "Locker6", "Stage", "Cabinet", "Hat", "Fortune", "Rings", "Mirror", "Button"]:
		var prop := _prop(id)
		var state: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
		prop.call(&"restore", state)
		await get_tree().process_frame
		equal(JSON.stringify(prop.call(&"capture")), JSON.stringify(state).replace(".0", ""), id + " after a save")


## Uses every handle in both places twice, in case one of them has a mistake.
func test_every_handle_can_be_used() -> void:
	await _arrive(16)
	var uses := 0
	for round_number: int in 2:
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not String(prop.name).begins_with("Magic"):
				continue
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if not is_instance_valid(node) or node is ActivityStation or node is Seat:
					continue
				(node as Interactable).use(game.player)
				uses += 1
		await get_tree().create_timer(3.0).timeout
	check(uses > 160, "only %d handles" % uses)
	await get_tree().create_timer(6.0).timeout
	check(not game.player.frozen, "left frozen")


func _arrive(level: int) -> void:
	await start_on(level)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/Magic" + id)) as Prop


func _handles(prop: Prop) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if not node is ActivityStation and not node is Seat:
			found.append(node as Interactable)
	return found


func _novelty(id: String) -> Held:
	return (load(DIR + "novelty.gd") as GDScript).make(id) as Held


func _enter(id: String) -> PropStation:
	var station := _prop(id).get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _carries(id: StringName) -> void:
	var held := Hands.of(game.player).item
	check(held != null and held.id == id, "not carrying %s" % id)


func _number(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = (KEY_0 + key) as Key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_mirror_sees_to_the_end_of_the_shop() -> void:
	await _arrive(16)
	var mirror := _prop("Mirror")
	game.player.place(mirror.global_transform * Vector3(0.2, 0.02, 3.5), mirror.global_rotation.y, 0.0)
	await get_tree().create_timer(0.5).timeout
	var lens := mirror.get(&"_camera") as Camera3D
	var from := mirror.global_transform * Vector3(0, 2.3, 0.2)
	var query := PhysicsRayQueryParameters3D.create(from, from + mirror.global_basis.z * 100.0, 1)
	var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty(), "the shop has no far wall")
	check(lens.global_position.distance_to(mirror.global_position) > 3.0, "the mirror didn't follow the player")
	check(lens.is_position_in_frustum(hit.position), "the far wall, %.1f m away, is out of sight" % from.distance_to(hit.position))
