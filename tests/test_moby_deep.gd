extends MobySuite
## The sea floor under the Pequod, and the white whale over it.


## Runs something's clock on, without waiting for it.
func _run(thing: Node, seconds: float) -> void:
	for i: int in ceili(seconds * 30.0):
		thing._process(1.0 / 30.0)


func _whale() -> MobyDeepWhale:
	return await enter("DeepWhale") as MobyDeepWhale


func _sea() -> MobyDeepSea:
	return await enter("DeepSea") as MobyDeepSea


## The things to use in a prop whose prompt starts like this.
func _handles(prop: Node, prompt: String) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			found.append(node as Interactable)
	return found


func _handle(prop: Node, prompt: String) -> Interactable:
	var found := _handles(prop, prompt)
	check(not found.is_empty(), "nothing says " + prompt)
	return found[0]


func test_moby_deep_water_comes_and_goes() -> void:
	var sea := await _sea()
	var world := game.get_viewport().find_world_3d().environment
	var before := world.fog_density
	var effects := AudioServer.get_bus_effect_count(AudioServer.get_bus_index(Sounds.ROOM_BUS))
	await stand_on(0, 0, 5)
	await wait_until(func() -> bool: return sea.wet >= 1.0, 3.0, "the water")
	var camera := game.player.camera
	check(camera.environment != null and camera.environment != world, "the camera has no air of its own")
	check(absf(camera.environment.fog_density - MobyDeepSea.THICK) < 0.001, "the water is thin")
	equal(world.fog_density, before, "the building's own fog")
	await stand_on(0, 15.5, -8) # The white room
	await wait_until(func() -> bool: return sea.wet <= 0.0 and camera.environment == null, 3.0, "dry air in the white room")
	await stand_on(0, 0, 5)
	await wait_until(func() -> bool: return sea.wet >= 1.0, 3.0, "the water again")
	await stand_on(1, 0, 5)
	await wait_until(func() -> bool: return camera.environment == null, 3.0, "dry air upstairs")
	await stand_on(0, 0, 5)
	await wait_until(func() -> bool: return camera.environment != null, 3.0, "the water a third time")
	await game.floors.load_floor(1)
	check(camera.environment == null, "the water followed the player to the lobby")
	equal(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(Sounds.ROOM_BUS)), effects, "effects left on the bus")


func test_moby_deep_hides_the_city_only_down_there() -> void:
	await _sea()
	var city := game.get_node(^"City") as Node3D
	await stand_on(0, 15.5, -8)
	await wait_until(func() -> bool: return not city.visible, 3.0, "the city to go")
	await stand_on(1, 0, 5)
	await wait_until(func() -> bool: return city.visible, 3.0, "the city below decks")
	await stand_on(0, 0, 5)
	await wait_until(func() -> bool: return not city.visible, 3.0, "the city to go again")
	await game.floors.load_floor(1)
	check(city.visible, "the lobby has no city")
	await enter("DeepSea")
	await stand_on(0, 0, 5)
	await wait_until(func() -> bool: return not city.visible, 3.0, "the city to go a third time")
	await game.floors.load_floor(-1)
	for i: int in 5:
		await game.get_tree().process_frame
	check(not city.visible, "the city shows in the basement")


func test_moby_deep_stairs_come_out_of_the_water() -> void:
	var sea := await _sea()
	equal(sea.depth_at(sea.to_global(Vector3(9.1, 1.6, 3.5))), 1.0, "at the foot of the stairs")
	equal(sea.depth_at(sea.to_global(Vector3(9.1, 7.4, -4.0))), 0.0, "at the head of the stairs")
	var last := 1.0
	for y: float in [2.0, 3.0, 4.0, 4.5, 5.0, 6.0]:
		var now := sea.depth_at(sea.to_global(Vector3(9.1, y, -1.0)))
		check(now <= last, "the water got deeper on the way up")
		last = now


func _lock(prop: String) -> MobyDeepLock:
	return await enter(prop) as MobyDeepLock


func test_moby_deep_lock_lets_the_sea_in_and_out() -> void:
	var lock := await _lock("DeepLock")
	var sea := MobyDeepSea.of(lock)
	var player := game.player
	await stand(lock, Vector3(0, 0.1, -0.9))
	await physics_frames(18)
	check(not player.diving and not sea.dress.on, "the elevator's room is wet")
	check((lock.get_node(^"DryDoor") as Door).is_open == false, "the lock stood open")
	lock.ask(MobyDeepLock.DRY)
	await wait_until(func() -> bool: return (lock.get_node(^"DryDoor") as Door).is_open, 4.0, "the first door")
	await stand(lock, Vector3(0, 0.1, 1.3))
	await wait_until(func() -> bool: return lock.level > 0.6, 5.0, "the water to rise")
	check(not (lock.get_node(^"DryDoor") as Door).is_open, "the sea can get into the elevator")
	await wait_until(func() -> bool: return player.diving and sea.dress.on, 2.0, "the dress")
	await wait_until(func() -> bool: return (lock.get_node(^"SeaDoor") as Door).is_open, 4.0, "the second door")
	await stand(lock, Vector3(0, 0.1, 5.0))
	await wait_until(func() -> bool: return not (lock.get_node(^"SeaDoor") as Door).is_open, 3.0, "the hatch to shut behind")
	check(player.diving, "it is dry outside")
	# And back
	lock.ask(MobyDeepLock.SEA)
	await wait_until(func() -> bool: return (lock.get_node(^"SeaDoor") as Door).is_open, 5.0, "the hatch from outside")
	await stand(lock, Vector3(0, 0.1, 0.5))
	await wait_until(func() -> bool: return lock.level <= 0.0 and (lock.get_node(^"DryDoor") as Door).is_open, 7.0, "the pumps")
	check(not player.diving, "still swimming in an empty lock")
	await stand(lock, Vector3(0, 0.1, -0.9))
	await wait_until(func() -> bool: return not sea.dress.on, 3.0, "the dress to come off")


func test_moby_deep_other_locks_stand_in_their_doorways() -> void:
	for prop: String in ["DeepLockNursery", "DeepLockWhite"]:
		var lock := await _lock(prop)
		var sea := MobyDeepSea.of(lock)
		equal(sea.depth_at(lock.to_global(Vector3(0, 1, 0.9))), 0.0, prop + " starts dry")
		equal(sea.depth_at(lock.to_global(Vector3(0, 1, 2.6))), 1.0, "the sea outside " + prop)
		equal(sea.depth_at(lock.to_global(Vector3(0, 1, -1.0))), 0.0, "the room behind " + prop)


func test_moby_deep_diver_sinks_and_rises() -> void:
	await _sea()
	var player := game.player
	await stand_on(0, 4.5, 7.5)
	await wait_until(func() -> bool: return player.diving, 2.0, "the water")
	await physics_frames(36)
	var bed := player.global_position.y
	Input.action_press(&"rise")
	await physics_frames(120)
	check(player.global_position.y > bed + 0.9, "the air doesn't lift the diver")
	await physics_frames(240)
	Input.action_release(&"rise")
	check(player.global_position.y < bed + 4.95 - MobyDeepHull.HEAD + 0.15, "the diver went up into the hull")
	var top := player.global_position.y
	await physics_frames(48)
	check(player.global_position.y > top - 1.2, "the diver fell as in air")
	await wait_until(func() -> bool: return player.is_on_floor(), 7.0, "the bed")
	Input.action_press(&"forward")
	await physics_frames(12)
	var slow := Vector2(player.velocity.x, player.velocity.z).length()
	await physics_frames(96)
	var fast := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release(&"forward")
	check(slow < 1.2 and fast < Player.DIVE_SPEED + 0.1, "walking %.2f, then %.2f" % [slow, fast])


## On foot: over the step from the elevator, through the lock and out.
func test_moby_deep_walk_from_the_elevator() -> void:
	var lock := await _lock("DeepLock")
	await stand_on(0, 0, 0.3)
	game.elevator.open_doors()
	await wait_until(func() -> bool: return game.elevator.is_open(), 5.0, "the elevator")
	game.player.yaw = PI
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return lock.to_local(game.player.global_position).z > -0.7, 5.0, "the walk to the lock")
	lock.ask(MobyDeepLock.DRY)
	await wait_until(func() -> bool: return lock.to_local(game.player.global_position).z > 1.1, 6.0, "the walk into the lock")
	await wait_until(func() -> bool: return lock.to_local(game.player.global_position).z > 3.0, 9.0, "the walk out")
	Input.action_release(&"forward")
	check(game.player.diving, "it is dry out there")


func test_moby_deep_dress_comes_off_the_rack() -> void:
	var rack := await enter("DeepRackUpper", 1) as MobyDeepRack
	var sea := MobyDeepSea.of(rack)
	await stand(rack, Vector3(0, 0, 1.3))
	await use(_handle(rack, "Put on"), "the rack")
	check(sea.dress.on, "the dress stayed on the rack")
	await physics_frames(96)
	check(sea.dress.on, "the dress came off by itself in a dry room")
	await use(_handle(rack, "Take off"), "the rack again")
	check(not sea.dress.on, "the dress won't come off")


func test_moby_deep_diver_rises_beside_the_ship() -> void:
	var sea := await _sea()
	var player := game.player
	await stand_on(0, 4.5, 4.4)
	await wait_until(func() -> bool: return player.diving, 2.0, "the water")
	Input.action_press(&"rise")
	await physics_frames(420)
	var top := player.camera.global_position.y - sea.global_position.y
	check(top > 5.0 and top < 5.45, "the diver's eyes stopped at %.2f" % top)
	# Then in under her: she presses them down, and nothing of them goes into her planks.
	player.yaw = PI
	Input.action_press(&"forward")
	for i: int in 260:
		await physics_frames(1)
		var at := player.global_position
		var head := at.y + 1.8
		if head > 4.5 and not is_inf(MobyDeepHull.room_under(Vector2(at.x, at.z))):
			var space := player.get_world_3d().direct_space_state
			var ask := PhysicsPointQueryParameters3D.new()
			ask.position = player.camera.global_position
			ask.exclude = [player.get_rid()]
			check(space.intersect_point(ask).is_empty(), "eyes inside the hull at %s" % at)
	Input.action_release(&"forward")
	Input.action_release(&"rise")
	check(player.global_position.z > 8.0, "her side stopped the diver at %s" % player.global_position)


func test_moby_deep_hull_is_as_wide_as_the_ship() -> void:
	var hull := await enter("DeepHull") as MobyDeepHull
	var shape := MobyDeep.mesh("hull").get_aabb()
	var ship_side := MobyShipWater.HULL
	check(absf(shape.size.z / 2.0 - ship_side[7].y) < 0.12, "half %.2f m wide" % (shape.size.z / 2.0))
	check(absf(shape.end.x - ship_side[-1].x) < 0.1 and absf(shape.end.y - 9.2) < 0.02, "her stem ends at %s" % shape.end)
	for node: Node in hull.find_children("*", "CollisionShape3D", true, false):
		var solid := node as CollisionShape3D
		if solid.shape is ConvexPolygonShape3D:
			for point: Vector3 in (solid.shape as ConvexPolygonShape3D).points:
				check(point.y < 5.9, "solid in the hold above, at %s" % point)


func test_moby_deep_hull_knocks_back() -> void:
	var hull := await enter("DeepHull") as MobyDeepHull
	await stand_on(0, MobyDeepHull.KNOCKING.x, 7.2)
	game.player.global_position.y += 2.6
	for i: int in 2:
		_handle(hull, "Knock").use(game.player)
	check(not hull.is_answering(), "they didn't wait")
	_run(hull, 3.5)
	check(hull.is_answering(), "nobody answered")
	_handle(hull, "Knock").use(game.player)
	_run(hull, 6.0)
	check(not hull.is_answering(), "they answer every time")


func test_moby_deep_sword_comes_out() -> void:
	var hull := await enter("DeepHull") as MobyDeepHull
	await stand_on(0, MobyDeepHull.SWORD.x, 6.6)
	_handle(hull, "Pull the sword").use(game.player)
	check(Hands.has(hull, "moby_deep_sword") and not hull._sword.visible, "it is still in her planks")
	hull.restore(JSON.parse_string(JSON.stringify(hull.capture())))
	check(hull.sword_out, "it went back by itself")
	_handle(hull, "Put the sword").use(game.player)
	check(not Hands.has(hull, "moby_deep_sword") and hull._sword.visible, "it was not put back")


## Waits until the helmet is off, and makes sure that none of it stays before the eyes.
func _wait_for_no_helmet(sea: MobyDeepSea, why: String) -> void:
	await wait_until(func() -> bool: return not sea.dress.on, 4.0, "the dress to come off " + why)
	await wait_until(func() -> bool: return not sea.dress.is_in_sight(), 2.0, "the helmet to go " + why)
	for i: int in 4:
		await game.get_tree().process_frame
	check(not sea.dress.is_in_sight(), "the helmet came back " + why)


func _dive_in(sea: MobyDeepSea) -> void:
	await stand_on(0, 9.1, 4.4)
	await wait_until(func() -> bool: return sea.dress.on and sea.dress.is_in_sight(), 3.0, "the helmet")


func test_moby_deep_helmet_goes_off_upstairs() -> void:
	var sea := await _sea()
	var was := Settings.field_of_view
	for field: float in [60.0, 75.0, 86.0, 100.0]:
		Settings.field_of_view = field
		await _dive_in(sea)
		await wait_until(func() -> bool: return sea.dress._lifted <= 0.0, 2.0, "the helmet to sit")
		await stand_on(1, 9.1, -6.2) # The head of the stairs, by the rack
		await _wait_for_no_helmet(sea, "at %d degrees" % field)
	Settings.field_of_view = was


func test_moby_deep_helmet_goes_off_on_the_stairs() -> void:
	var sea := await _sea()
	await _dive_in(sea)
	await stand_on(0, 9.1, 3.4)
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y > sea.global_position.y + 5.9, 16.0, "the climb")
	Input.action_release(&"forward")
	check(not game.player.diving, "still diving at the head of the stairs")
	await _wait_for_no_helmet(sea, "after the stairs")


func test_moby_deep_helmet_leaves_with_the_floor() -> void:
	var sea := await _sea()
	await _dive_in(sea)
	await game.floors.load_floor(1)
	check(not is_instance_valid(sea) or not sea.is_inside_tree(), "the sea came along")
	check(not game.player.diving, "diving in the lobby")
	for node: Node in game.find_children("*", "MeshInstance3D", true, false):
		check(node.get_parent() is not MobyDeepDress, "the helmet came along")


## Put on in a dry room it stays while they stand at the rack, and no longer.
func test_moby_deep_dress_does_not_outstay() -> void:
	var rack := await enter("DeepRackUpper", 1) as MobyDeepRack
	var sea := MobyDeepSea.of(rack)
	for way: String in ["walks off", "takes it off"]:
		await stand(rack, Vector3(0, 0, 1.3))
		await use(_handle(rack, "Put on"), "the rack")
		await physics_frames(90)
		check(sea.dress.on and sea.dress.is_in_sight(), "it did not stay on at the rack")
		check(not rack._spare[0].visible and not rack._spare[1].visible, "it is still on the rack too")
		if way == "walks off":
			await stand_on(1, 0, 5)
		else:
			await use(_handle(rack, "Take off"), "the rack again")
		await _wait_for_no_helmet(sea, "when someone " + way)
		check(rack._spare[0].visible, "it did not go back on the rack")
	# In the elevator
	var lower := await enter("DeepRack") as MobyDeepRack
	await stand(lower, Vector3(0, 0, 1.2))
	await use(_handle(lower, "Put on"), "the rack below")
	await stand_on(0, 0, 0.2)
	await _wait_for_no_helmet(sea, "in the elevator")
	# And in a chair
	await stand(lower, Vector3(0, 0, 1.2))
	await use(_handle(lower, "Put on"), "the rack below")
	var chair := (await enter("DeepTable")).find_children("*", "Seat", true, false)[0] as Seat
	await stand(lower, Vector3(0, 0, 1.2))
	game.player.sit(chair)
	await _wait_for_no_helmet(sea, "in a chair")
	game.player.stand()


func test_moby_deep_save_brings_no_helmet() -> void:
	var sea := await _sea()
	await _dive_in(sea)
	await game.floors.load_floor(1) # Which keeps what the floor remembers
	var rack := await enter("DeepRackUpper", 1)
	await stand(rack, Vector3(0, 0, 1.3))
	await physics_frames(12)
	sea = MobyDeepSea.of(game)
	check(not sea.dress.on and not sea.dress.is_in_sight(), "the floor came back with a helmet on")


func test_moby_deep_cameras_hang_from_something() -> void:
	await _sea()
	var space := game.get_world_3d().direct_space_state
	for camera: Dictionary in Cctv.on_floor("moby_dick"):
		if camera.storey != 0:
			continue
		var node := game.floors.find_child("Cameras", true, false).get_node_or_null(String(camera.id).to_pascal_case()) as SecurityCamera
		check(node != null, "no camera " + camera.id)
		# Something is right behind an arm, or right over a dome.
		var back := -node.global_basis.z if camera.get("look", "") == "wall" else Vector3.UP
		var ask := PhysicsRayQueryParameters3D.create(node.global_position - back * 0.02, node.global_position + back * 0.05)
		check(not space.intersect_ray(ask).is_empty(), String(camera.id) + " hangs in the water")


func test_moby_deep_keel_is_logged() -> void:
	await _sea()
	await stand_on(0, -8.5, 9.4)
	await wait_until(func() -> bool: return ship().has_logged("deep"), 2.0, "the log")


func test_moby_deep_feet_and_bell_light_the_bed() -> void:
	var sea := await _sea()
	await stand_on(0, 1, 5)
	await wait_until(func() -> bool:
		return Array(sea._steps).any(func(one: Vector4) -> bool: return one.w > 0.0), 2.0, "a footprint")
	var bell := await enter("DeepBell")
	var rung: Array = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rang":
			rung.append(about.bell))
	await stand(bell, Vector3(0, 0, 1.2))
	await use(_handle(bell, "Ring"), "the bell")
	equal(rung, ["deep"], "news of the bell")
	check(sea._ring_age >= 0.0, "no ring of light")
	_run(sea, 8.0)
	check(sea._ring_age < 0.0, "the ring never ended")


func test_moby_deep_whale_moves_only_unwatched() -> void:
	var whale := await _whale()
	whale._next = ""
	whale.set_process(false)
	await stand_on(0, 0, 5)
	game.player.yaw = PI
	game.player.pitch = 0.0
	await settle()
	equal(whale.pose, "west", "his first place")
	for to: String in MobyDeepWhale.POSES:
		check(to == whale.pose or not whale.slip(to), "he was seen to go to " + to)
	game.player.yaw = 0.0 # Toward the elevator
	await settle()
	var heard: Array = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"whale_moved":
			heard.append(about.to))
	for to: String in MobyDeepWhale.POSES:
		if to != whale.pose:
			check(whale.slip(to), "he would not go to " + to)
			equal(whale.him.visible, to != "gone", "whether he shows")
			await physics_frames(2)
	check(heard.size() >= 5, "nobody was told that he moved")
	var state := whale.capture()
	whale._go("west")
	whale.restore(JSON.parse_string(JSON.stringify(state)))
	equal(whale.pose, heard.back(), "where he is after loading")


func test_moby_deep_whale_never_lands_on_anyone() -> void:
	var whale := await _whale()
	whale.set_process(false)
	whale._go("gone")
	await stand_on(0, 1.2, 12.7)
	game.player.yaw = 0.0
	await settle()
	check(not whale.slip("west"), "he came down on the player")
	check(not whale.slip("near"), "he came down beside the player")
	# The ways through the room stay open wherever he is.
	for to: String in MobyDeepWhale.POSES:
		if to != "gone":
			for spot: Vector3 in [Vector3(0, 0, 2.5), Vector3(-14, 0, 2.5), Vector3(9.1, 0, 4.0), Vector3(-9.0, 0, 5.0), Vector3(12, 0, 6.5), Vector3(3, 0, 5)]:
				check(whale._is_clear(to, spot), "%s blocks %s" % [to, spot])


func test_moby_deep_eye_opens_and_follows() -> void:
	var whale := await _whale()
	check(not whale.is_awake(), "he was already awake")
	var eye := whale.him.to_global(MobyChaseWhale.EYE * MobyDeepWhale.SIZE)
	await stand_on(0, eye.x, eye.z - 2.0)
	await look_at_point(eye)
	await wait_until(whale.is_awake, 5.0, "his eye")
	await wait_until(func() -> bool: return whale.met, 2.0, "him to look")
	check(ship().has_logged("deep"), "the meeting was not kept")
	await wait_until(func() -> bool: return whale._voice.playing, 3.0, "his voice")
	var one := whale._gaze.x
	await stand_on(0, eye.x + 1.6, eye.z - 1.8)
	await wait_until(func() -> bool: return absf(whale._gaze.x - one) > 0.2, 3.0, "his eye to follow")
	await stand_on(0, eye.x, eye.z - 1.5)
	var palm := whale._palms[1]
	await use(palm, "his side")
	check(whale.touched and whale._next == "leaving", "he did not notice")
	await stand_on(0, -14, 3)
	await wait_until(func() -> bool: return game.player.rumble == 0.0 and not whale._voice.playing, 8.0, "quiet")


func test_moby_deep_line_brings_him() -> void:
	var whale := await _whale()
	whale._go("gone")
	var line := await enter("DeepLine") as MobyDeepLine
	await stand_on(0, 6.6, 13.2)
	await use(_handle(line, "Haul"), "the line")
	await wait_until(func() -> bool: return whale._next == "facing" or whale.pose == "facing", 3.0, "him to hear of it")
	equal(line.times, 1, "times hauled")
	await stand(line, MobyDeepLine.TUB + Vector3(1.0, 0, -0.4))
	await use(_handle(line, "Feel"), "the tub")


func test_moby_deep_chain_is_heard_above() -> void:
	var anchor := await enter("DeepAnchor") as MobyDeepAnchor
	var heard: Array = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"chain":
			heard.append(about.hauls))
	await stand(anchor, Vector3(-1.2, 0, -1.2))
	for i: int in 3:
		await use(_handle(anchor, "Haul"), "the chain")
	equal(heard, [1, 2, 3], "hauls heard aboard")


func test_moby_deep_chest_gives_and_takes() -> void:
	var chest := await enter("DeepChest") as MobyDeepChest
	await stand(chest, Vector3(0, 0, 1.1))
	await use(_handle(chest, "Open"), "the chest")
	check(chest.is_open, "it stayed shut")
	await wait_until(func() -> bool: return chest._lid.rotation.x < -1.8, 3.0, "the lid")
	await use(chest._heap, "the hoard")
	check(Hands.has(chest, "moby_deep_find"), "nothing was taken")
	equal(chest.taken.size(), 1, "things taken")
	await use(chest._heap, "the hoard again")
	check(not Hands.has(chest, "moby_deep_find") and chest.taken.is_empty(), "it was not put back")
	for thing: Dictionary in MobyDeepChest.THINGS:
		var held := MobyDeepChest.find(thing)
		check(held.get_child_count() > 0, thing.id + " has no shape")
		held.free()
	var state := chest.capture()
	chest._turn(false)
	chest.restore(JSON.parse_string(JSON.stringify(state)))
	check(chest.is_open, "it forgot that it was open")


func test_moby_deep_irons() -> void:
	var irons := await enter("DeepIrons") as MobyDeepIrons
	await stand(irons, Vector3(0.2, 0, -1.3))
	await use(_handle(irons, "Take"), "a harpoon")
	check(Hands.has(irons, "moby_deep_iron"), "no harpoon in hand")
	equal(irons.left, 1, "harpoons left")
	await use(_handle(irons, "Take"), "the sand")
	equal(irons.left, 2, "harpoons after planting it again")


func test_moby_deep_orb_is_woven() -> void:
	var orb := await enter("DeepCastaway") as MobyDeepCastaway
	await stand(orb, Vector3(0, 0, -1.4))
	await use(_handle(orb, "Set"), "the treadle")
	equal(orb.rows, 1, "rows laid")
	check(orb._row >= 0.0, "no row is being laid")
	_run(orb, MobyDeepCastaway.ROW_SECONDS + 1.0)
	check(orb._row < 0.0, "the row was never finished")
	equal(orb.rows, 1, "rows laid by the player")


func test_moby_deep_adrift() -> void:
	var post := await enter("DeepAdrift") as MobyDeepAdrift
	var sea := await _sea()
	await stand(post, Vector3(0, 0, 1.2))
	await use(post._station, "the boat's stem")
	check(post.is_adrift(), "still holding on")
	_run(post, 12.0)
	check(post._dome.visible, "no day")
	check(post._station.view.position.y > 3.0, "did not rise")
	equal(sea.above, 1.0, "what is heard up there")
	_run(post, 31.0)
	check(not post.is_adrift(), "the sea never took them down")
	check(not post._dome.visible and sea.above == 0.0, "the day stayed")
	await wait_until(func() -> bool: return game.player.station == null, 2.0, "the ground")
	await settle()
	await use(post._station, "the stem again")
	_run(post, 9.0)
	await press(&"leave")
	check(not post.is_adrift() and not post._dome.visible, "could not leave")


func test_moby_deep_pens_answer() -> void:
	var pens := await enter("DeepPens") as MobyDeepPens
	await stand_on(0, -10.2, 3.9)
	await use(_handles(pens, "Touch")[0], "the sea pens")
	await wait_until(func() -> bool: return pens.awake[0] > 0.9, 2.0, "the first bed")
	await wait_until(func() -> bool: return pens.awake[1] > 0.4 and pens.awake[2] > 0.4 and pens.awake[3] > 0.3, 7.0, "the others to answer")


func test_moby_deep_hat_and_lamps() -> void:
	var hat := await enter("DeepHat") as MobyDeepHat
	await stand(hat, Vector3(0, 0, -1.2))
	await use(_handle(hat, "Lift"), "the hat")
	check(hat._crab.visible, "nobody under the hat")
	check(not hat.wander(), "it went while it was watched")
	await wait_until(func() -> bool: return not hat._busy, 5.0, "the hat to come down")
	await stand_on(0, 0, 2.5)
	game.player.yaw = 0.0
	await settle()
	var was := hat.spot
	check(hat.wander() and hat.spot != was, "it will not wander")
	for name_: String in ["DeepTable", "DeepStreetLamp"]:
		var one := await enter(name_)
		await stand(one, Vector3(0.7, 0, 1.0))
		await use(_handle(one, "Turn"), name_)
		check(not one.get(&"lit"), name_ + " still burns")
		one.call(&"restore", {"lit": true})
		check(one.get(&"lit"), name_ + " did not come back")


func test_moby_deep_small_things() -> void:
	var fall := await enter("DeepFall")
	equal(_handles(fall, "Rap").size(), 9, "ribs to rap on")
	await stand(fall, Vector3(-0.7, 0, -0.2))
	await use(_handles(fall, "Rap")[3], "a rib")
	var shell := await enter("DeepShell")
	await stand(shell, Vector3(0, 0, 1.1))
	await use(_handle(shell, "Listen"), "the shell")
	for id: String in ["DeepBottleNursery", "DeepBottleStairs", "DeepBottleSand"]:
		var bottle := await enter(id)
		await stand(bottle, Vector3(0, 0, 0.9))
		await use(bottle.get_node(^"Document") as Interactable, id)
		check(game.player.station != null, "could not read " + id)
		await press(&"leave")
		await wait_until(func() -> bool: return game.player.station == null, 2.0, "the letter put down")


func test_moby_deep_squid_is_seen_once() -> void:
	var sea := await _sea()
	await stand_on(0, 0, 5)
	game.player.yaw = -PI / 2.0 # East
	await settle()
	sea._down_for = MobyDeepSea.SQUID_AFTER + 1.0
	await wait_until(sea.is_squid_up, 2.0, "the squid")
	_run(sea, MobyDeepSea.SQUID_SECONDS + 1.0)
	check(not sea.is_squid_up(), "it never went down")
	_run(sea, 5.0)
	check(not sea.is_squid_up(), "it came back")
	equal(sea.capture(), {"squid": true}, "what is remembered")
