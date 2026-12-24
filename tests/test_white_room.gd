extends TestSuite
## The white room's own machinery: its ages, the bed, the slabs and the floor.

const HERE := "Generated/Props/"


func _enter(at: Vector3) -> WhiteRoom:
	await start_game()
	await game.floors.load_floor(21)
	game.elevator.place_at(21)
	game.player.place(at + Vector3.UP * (Building.elevation(21) + 0.03), 0.0)
	await physics_frames(5)
	return WhiteRoom.of(game.floors)


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + path))


func test_white_room_sleep_brings_the_next_age() -> void:
	var room := await _enter(Vector3(12.6, 0, 11.4))
	equal(room.age, WhiteRoom.ARRIVED, "age on arrival")
	var bed := _thing("Bed/Station") as WhiteRoomLying
	game.player.yaw = PI
	await physics_frames(2)
	bed.use(game.player)
	await get_tree().create_timer(0.8).timeout
	await press(&"fire")
	await wait_until(func() -> bool: return room.age == WhiteRoom.DINNER, 6.0, "the next age")
	await wait_until(func() -> bool: return not (_thing("Bed").get(&"asleep") as bool), 12.0, "waking")
	equal(game.player.station, bed, "still in bed")
	bed.leave()
	equal(game.player.station, null, "out of bed")


func test_white_room_floor_clears_and_it_begins_again() -> void:
	var before := 0.0
	var room := await _enter(Vector3(12.6, 0, 8.0))
	var air := game.get_world_3d().environment
	before = air.tonemap_exposure
	game.player.yaw = 0.0
	await physics_frames(2)
	room.set_age(WhiteRoom.SLAB)
	var slab := _thing("Slab") as WhiteRoomProp
	check(not slab.here, "the slab should wait until nobody is looking or near")
	game.player.place(Vector3(12.6, Building.elevation(21) + 0.03, 4.2), 0.0)
	await wait_until(func() -> bool: return slab.here, 4.0, "the slab")
	var bed := _thing("Bed/Station") as WhiteRoomLying
	bed.use(game.player)
	await get_tree().create_timer(0.8).timeout
	await press(&"fire")
	await wait_until(func() -> bool: return room.stars > 0.3, 8.0, "the stars")
	check(air.tonemap_exposure < before, "the room should go dark")
	bed.leave()
	await wait_until(func() -> bool: return room.lives == 1, 14.0, "a new life")
	equal(room.age, WhiteRoom.ARRIVED, "age after beginning again")
	game.floors.capture()
	await game.floors.load_floor(30)
	equal(air.tonemap_exposure, before, "light on the next floor")
	await game.floors.load_floor(21)
	equal(WhiteRoom.of(game.floors).lives, 1, "lives after coming back")


func test_white_room_slabs_lead_to_each_other() -> void:
	var room := await _enter(Vector3(-14, 0, -12.8))
	var dark := _thing("DarkSlab")
	var touch := dark.find_children("*", "Interactable", true, false)[0] as Interactable
	await use(touch, "the slab in the dark")
	await wait_until(func() -> bool: return not game.player.frozen, 16.0, "the journey")
	equal(room.player_place(), "suite", "where the slab leads")
	equal(room.age, WhiteRoom.SLAB, "age after the journey")
	var slab := _thing("Slab") as WhiteRoomProp
	check(slab.here, "the other slab should be there")
	await use(slab.find_children("*", "Interactable", true, false)[0] as Interactable, "the slab in the suite")
	await wait_until(func() -> bool: return not game.player.frozen, 16.0, "the journey back")
	equal(room.player_place(), "dark", "where the other slab leads")
