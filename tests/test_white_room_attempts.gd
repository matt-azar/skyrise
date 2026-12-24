extends TestSuite
## The three earlier tries at the white room, used the way a guest would.

const LEVEL := 21
const PROPS := "Generated/Props/"


func _enter(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	await _go(at)


func _go(at: Vector3) -> void:
	game.player.place(Vector3(at.x, Building.elevation(LEVEL) + 0.03 + at.y, at.z))
	await physics_frames(10)


func _height() -> float:
	return game.player.global_position.y - Building.elevation(LEVEL)


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node_or_null(NodePath(PROPS + path))


## The nearest thing in a prop whose prompt starts with some words and can be used.
func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.prompt.begins_with(words) and thing.collision_layer != 0:
			return thing
	check(false, "nothing to use called " + words)
	return null


## Holds the walking key until a place on the plan is near, or time runs out.
func _walk_to(at: Vector2, seconds: float, near := 0.3) -> bool:
	var player := game.player
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	Input.action_press(&"forward")
	while Vector2(player.global_position.x, player.global_position.z).distance_to(at) > near and Time.get_ticks_msec() < deadline:
		player.yaw = atan2(player.global_position.x - at.x, player.global_position.z - at.y)
		await get_tree().physics_frame
	Input.action_release(&"forward")
	await physics_frames(50) # To land, after walking off something.
	return Vector2(player.global_position.x, player.global_position.z).distance_to(at) <= near + 0.15


func test_white_room_attempts_gray_blocks() -> void:
	await _enter(Vector3(-7.0, 0, 13.7))
	var player := game.player
	var lamp := _thing("AttemptsLampWest")
	await use(_find(lamp, "Knock"), "the gray lamp")
	check(not lamp.get("is_on"), "the lamp should think first")
	await wait_until(func() -> bool: return lamp.get("is_on"), 5.0, "the gray lamp")
	await _go(Vector3(-6.0, 0, 5.8))
	var plate := _thing("AttemptsPlate")
	for i: int in 4:
		_find(plate, "Eat").use(player)
	equal(plate.get("eaten"), 4, "cubes eaten")
	var phone := _thing("AttemptsPhone")
	check(phone.get("rung"), "the telephone should have rung for someone this near")
	await use(_find(_thing("AttemptsConsole"), "Read the tag"), "a tag")
	check(Captions.showing(self).begins_with("TABLE?"), "the tag says: " + Captions.showing(self))
	await _go(Vector3(-4.0, 0, 12.4))
	var bed := _find(_thing("AttemptsBed"), "Lie down") as ActivityStation
	bed.use(player)
	equal(player.station, bed, "lying on the block")
	bed.leave()


func test_white_room_attempts_chair_from_parts() -> void:
	await _enter(Vector3(-8.2, 0, 9.4))
	var player := game.player
	var maker := _thing("AttemptsMaker")
	var slots: Array = maker.get("_slots")
	var takers: Array = maker.get("_takers")
	# Wrong first: the spare block for a seat.
	for pair: Array in [[0, 0], [1, 1], [2, 2], [3, 3], [6, 4], [5, 5]]:
		(takers[pair[0]] as Interactable).use(player)
		check(Hands.has(maker, "chair_part"), "no part in hand")
		await physics_frames(2)
		(slots[pair[1]] as Interactable).use(player)
	check(not maker.get("agreed"), "a chair with a cube for a seat")
	check((maker.get("_label") as Label3D).text.begins_with("NOT"), "the label should object")
	(slots[4] as Interactable).use(player) # The spare comes back out.
	Hands.of(player).put_down()
	(takers[4] as Interactable).use(player)
	(slots[4] as Interactable).use(player)
	check(maker.get("agreed"), "the light should agree")
	await physics_frames(5)
	await use(_find(maker, "Sit down"), "the finished chair")
	check(player.seat != null, "nobody sits on the finished chair")
	player.stand()
	var saved: Variant = maker.call("capture")
	_find(maker, "Put all").use(player)
	check(not maker.get("agreed"), "the parts should be back")
	await physics_frames(3)
	equal(game.floors.floor_root.get_children().filter(func(node: Node) -> bool: return node is Hands.Dropped).size(), 0, "parts left lying about")
	maker.call("restore", saved)
	check(maker.get("agreed"), "the chair was forgotten")


func test_white_room_attempts_giant_chair() -> void:
	await _enter(Vector3(-15.55, 0, 8.6))
	var giants := _thing("AttemptsGiants")
	var player := game.player
	check(await _walk_to(Vector2(-15.55, 5.15), 12.0), "the books cannot be climbed, stuck at %s" % player.global_position)
	check(absf(_height() - 1.47) < 0.1, "on the chair at %.2f" % _height())
	var seat := giants.get_node(^"Seat") as Seat
	seat.use(player)
	await wait_until(func() -> bool: return player.camera.global_position.distance_to(seat.eye()) < 0.05, 3.0, "sitting down")
	check(player.camera.global_position.y - Building.elevation(LEVEL) > 2.0, "no view from the chair")
	var pear := _find(giants, "Bite")
	var way := (pear.global_position - seat.eye()).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await settle()
	equal(player.target, pear, "looking at the pear from the chair")
	player.stand()
	await physics_frames(30)
	check(await _walk_to(Vector2(-15.55, 8.4), 12.0), "the books cannot be climbed down")
	check(_height() < 0.05, "not back on the floor")
	# Off the side of the chair, and out from there.
	await _go(Vector3(-15.55, 1.5, 5.0))
	check(await _walk_to(Vector2(-14.0, 4.4), 8.0), "stuck beside the chair at %s" % player.global_position)
	check(_height() < 0.05, "still up there")
	# Under the table, crouching.
	await _go(Vector3(-17.75, 0, 2.7))
	Input.action_press(&"crouch")
	await physics_frames(20)
	await _walk_to(Vector2(-17.75, 5.0), 9.0)
	Input.action_release(&"crouch")
	check(Vector2(player.global_position.x + 17.75, player.global_position.z - 5.0).length() < 0.5, "cannot get under the table, stuck at %s" % player.global_position)
	check(await _walk_to(Vector2(-17.75, 7.4), 9.0), "cannot get out from under the table")


func test_white_room_attempts_giant_bed() -> void:
	await _enter(Vector3(-11.75, 0, 11.7))
	var player := game.player
	var giants := _thing("AttemptsGiants")
	check(await _walk_to(Vector2(-16.0, 11.7), 12.0), "the bed cannot be climbed, stuck at %s" % player.global_position)
	check(absf(_height() - 1.47) < 0.12, "on the bed at %.2f" % _height())
	var lying := _find(giants, "Lie down") as ActivityStation
	lying.use(player)
	equal(player.station, lying, "lying in the giant bed")
	lying.leave()
	await _go(Vector3(-17.0, 1.55, 10.2))
	check(await _walk_to(Vector2(-17.0, 8.6), 6.0), "cannot get over the foot of the bed, at %s" % player.global_position)
	check(_height() < 0.05, "still on the bed")


func test_white_room_attempts_giant_wall() -> void:
	await _enter(Vector3(-12.2, 0, 5.2))
	var player := game.player
	var giants := _thing("AttemptsGiants")
	await use(_find(giants, "Lean"), "the switch")
	check(player.frozen, "it should take all of you")
	await wait_until(func() -> bool: return giants.get("dark"), 5.0, "the switch")
	check(not player.frozen, "the player is stuck to the switch")
	await _go(Vector3(-12.4, 0, 7.2))
	await use(_find(giants, "Turn the handle"), "the handle")
	var small := game.floors.floor_root.get_node(^"Generated/Walls/TwoToOne/OneToTwo") as Door
	await wait_until(func() -> bool: return small.is_open, 4.0, "the small door")
	var ball: WhiteRoomToy = null
	for node: Node in giants.get_children():
		if node is WhiteRoomToy and (node as WhiteRoomToy).kind.ends_with("wool"):
			ball = node as WhiteRoomToy
	var from := ball.global_position
	await _go(Vector3(from.x + 1.2, 0, from.z))
	await _walk_to(Vector2(from.x - 0.8, from.z), 4.0)
	check(ball.global_position.distance_to(from) > 0.5, "the ball did not roll")


func test_white_room_attempts_turned_over() -> void:
	await _enter(Vector3(-18.6, 0, -4.0))
	var player := game.player
	var room := _thing("AttemptsTurned") as WhiteRoomTurned
	var chair := room.find_child("Chair", true, false) as Node3D
	check(chair == null or chair.global_position.y - Building.elevation(LEVEL) > 3.7, "the chair should hang")
	_find(room, "Pour").use(player)
	await wait_until(func() -> bool: return room.wine > 0.99 and not room.pouring, 9.0, "the wine")
	_find(room, "Drink").use(player)
	equal(room.wine, 0.0, "wine left")
	_find(room, "Let the book").use(player)
	_find(room, "Light the candles").use(player)
	_find(room, "Touch the crystals").use(player)
	var plate := _find(room, "Turn it over")
	await use(plate, "the plate")
	await wait_until(func() -> bool: return room.turned and player.station == null, 16.0, "the room to turn")
	await physics_frames(20)
	check(_height() < 0.05 and player.is_on_floor(), "standing at %.2f" % _height())
	var ground := game.floors.floor_root.get_node(^"Generated/Rooms/AttemptThree/Floor") as MeshInstance3D
	equal(ground.material_override, Blocks.material("white_room_floor"), "the floor underfoot")
	if chair != null:
		check(absf(chair.global_position.y - Building.elevation(LEVEL)) < 0.05, "the chair should stand")
		await _go(Vector3(-13.4, 0, -7.9))
		await use(_find(chair, "Sit down"), "the chair")
		check(player.seat != null, "nobody sits at the table")
		player.stand()
	await _go(Vector3(-18.6, 0, -4.0))
	# Leaving early finishes it.
	await get_tree().create_timer(0.6).timeout
	await use(plate, "the plate again")
	await get_tree().create_timer(3.0).timeout
	await press(&"leave")
	await physics_frames(10)
	check(not room.turned, "it should be back")
	equal(player.station, null, "still held")
	await game.floors.load_floor(30)
	await game.floors.load_floor(LEVEL)
	room = _thing("AttemptsTurned") as WhiteRoomTurned
	check(not room.turned and room.lit and room.book_open, "the room forgot")
