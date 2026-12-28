extends TestSuite
## The three shops on the east side of level 17: Kindly Rewind (video), Elsewhere
## (travel) and The Permanent (hair).

const LEVEL := 17
const Tapes := preload("res://game/props/mall/video/tapes.gd")
const Places := preload("res://game/props/mall/video/travel/places.gd")
const Carts := preload("res://game/props/mall/video/carts.gd")


func test_a_tape_is_rewound_and_returned() -> void:
	await _arrive()
	var player := game.player
	var bin := _prop("VideoReturns")
	_use(bin, "Take a returned")
	var held := _carried()
	check(String(held.id).begins_with("tape:"), "no tape in hand")
	check(float(held.data.at) > 30.0, "somebody rewound it")
	held.on_use.call(player)
	check(held.data.back, "not showing its back")
	_use(bin, "Return a tape")
	equal(_carried(), held, "the slot took a tape that was not rewound")
	var car := _prop("VideoRewinder")
	_use(car, "Rewind")
	await wait_until(func() -> bool: return car.get(&"_running"), 4.0, "the car to start")
	equal(_carried(), null, "in hand while it rewinds")
	await wait_until(func() -> bool: return not car.get(&"_running"), 12.0, "the rewinding")
	_use(car, "Take the rewound")
	await wait_until(func() -> bool: return _carried() != null, 3.0, "the tape back")
	equal(_carried().data.at, 0.0, "where the tape stands")
	_use(bin, "Return a tape")
	equal(_carried(), null, "in hand after returning it")
	equal(int(Facts.value("mall.video.rewound", 0)), 1, "tapes returned")
	for i: int in 4:
		Hands.of(player).take(Tapes.hold("grout"))
		_use(bin, "Return a tape")
	equal(int(Facts.value("mall.video.rewound", 0)), 5, "tapes returned")
	Hands.of(player).discard()


func test_the_recorder_plays_tapes_and_films() -> void:
	await _arrive()
	var player := game.player
	var shelf := _prop("VideoShelfHorror")
	await _face(shelf, Vector3(0, 1.0, 0.1), 0.9)
	_use(shelf, "Take")
	check(_carried() != null and String(_carried().id).begins_with("tape:"), "no tape from the shelf")
	var television := _prop("VideoTv")
	player.place(television.to_global(Vector3(0, 0.02, 1.2)), PI, 0.0)
	for id: String in ["patient_snail", "haunted_house"]:
		Hands.of(player).take(Tapes.hold(id))
		_use(television, "Put")
		equal(_carried(), null, "in hand")
		await wait_until(func() -> bool: return float(television.get(&"trailer").at) > 0.5, 8.0, id + " to play")
		var station := await _enter("VideoTv")
		await press(&"fire")
		var stopped: float = television.get(&"trailer").at
		await get_tree().create_timer(0.4).timeout
		equal(television.get(&"trailer").at, stopped, "it plays while paused")
		await press(&"extra")
		check(not station.in_use(), "still watching")
		equal(String(_carried().id), "tape:" + id, "what comes out")
		check(absf(float(_carried().data.at) - stopped) < 0.1, "the tape lost its place")
	Hands.of(player).discard()


func test_the_tape_with_no_label() -> void:
	await _arrive()
	var player := game.player
	var television := _prop("VideoTv")
	player.place(television.to_global(Vector3(0, 0.02, 1.2)), PI, 0.0)
	Hands.of(player).take(Tapes.hold("tuesday"))
	_use(_prop("VideoReturns"), "Return a tape")
	check(_carried() != null, "the slot took it")
	_use(television, "Put")
	await wait_until(func() -> bool: return television.get(&"_camera") != null, 6.0, "the picture")
	check(television.get(&"_chair") != null, "no chair on the tape")
	_use(television, "Eject")
	Hands.of(player).discard()


func test_membership_and_games() -> void:
	await _arrive()
	await _enter("VideoCardMaker")
	for key: int in [2, 3, 1]:
		await _number(key)
	await wait_until(func() -> bool: return Hands.has(self, "member_card"), 6.0, "the card")
	check(Facts.has("mall.video.member"), "not a member")
	var rack := _prop("VideoCarts")
	var console := _prop("VideoConsole")
	for one: Dictionary in Carts.ALL:
		_use(rack, "Take " + String(one.title))
		_use(console, "")
		check(not console.get(&"clean"), "it was never dusty")
		_use(console, "")
		_carried().on_use.call(game.player)
		_use(console, "")
		var played: ArcadeGame = console.get(&"_screen").game
		check(played != null, "no game: " + String(one.title))
		if played != null:
			played.begin()
			for i: int in 240:
				played.stick = Vector2([-1, 0, 1, 0][i / 20 % 4], [0, -1, 0, 1][i / 20 % 4])
				played.fire_tapped = i % 30 == 0
				played.step()
		_use(console, "")
	Hands.of(game.player).discard()


func test_every_crumb_can_be_eaten() -> void:
	# A press just before landing still jumps.
	var tape: ArcadeGame = Carts.game("tape_jump")
	add_child(tape)
	tape.begin()
	tape.step()
	tape.set(&"_y", 6.0)
	tape.set(&"_fall", -2.0)
	tape.fire_tapped = true
	tape.step()
	tape.fire_tapped = false
	for tick: int in 4:
		tape.step()
	check(tape.get(&"_fall") > 0.0 and tape.get(&"_y") > 0.0, "the early press was lost")
	tape.free()
	var rat: ArcadeGame = Carts.game("mall_rat")
	add_child(rat)
	if rat.get(&"_floor").is_empty():
		rat._setup()
	rat.begin()
	var seen := {Vector2i(9, 14): true}
	var next: Array[Vector2i] = [Vector2i(9, 14)]
	while not next.is_empty():
		var at: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var to := Vector2i(posmod(at.x + way.x, 19), at.y + way.y)
			if not seen.has(to) and rat.call(&"open_at", to):
				seen[to] = true
				next.append(to)
	for crumb: Vector2i in rat.get(&"_crumbs"):
		check(seen.has(crumb), "nobody can reach the crumb at %s" % crumb)
	check(seen.has(Vector2i(9, 8)), "the guards cannot get out")
	rat.queue_free()


func test_booking_and_flying() -> void:
	await _arrive()
	for far: int in 3:
		for air: int in 3:
			for want: int in 4:
				check(not String(Places.choose(far, air, want).get("id", "")).is_empty(), "nowhere for %d %d %d" % [far, air, want])
	_stand_by(_prop("TravelDesk"))
	await _enter("TravelDesk")
	for key: int in [3, 1, 4]:
		await _number(key)
	await wait_until(func() -> bool: return Hands.has(self, "ticket:skyrise"), 12.0, "the ticket")
	await wait_until(func() -> bool: return "17" in String(_prop("TravelBoard").call(&"row_text", 2)), 20.0, "the board to say so")
	var cabin := _prop("TravelWindowSeat")
	_use(cabin, "Insert")
	check(_carried() != null and _carried().data.flown, "the ticket is not stamped")
	check(float(cabin.get(&"flying")) >= 0.0, "not flying")
	var seat := cabin.find_children("*", "Seat", true, false)[0] as Seat
	seat.use(game.player)
	equal(game.player.seat, seat, "seat")
	for at: float in [5.0, 14.0, 30.0, 50.0]:
		cabin.set(&"flying", at)
		await get_tree().create_timer(0.3).timeout
	cabin.set(&"flying", 59.9)
	await wait_until(func() -> bool: return float(cabin.get(&"flying")) < 0.0, 4.0, "landing")
	equal(game.player.rumble, 0.0, "shaking after landing")
	game.player.stand()
	Hands.of(game.player).discard()


func test_the_rest_of_the_agency() -> void:
	await _arrive()
	var map := _prop("TravelMap")
	_use(map, "Stick")
	equal((map.call(&"capture") as Array).size(), 1, "pins")
	equal(map.call(&"remark", -74.0, 40.7), "You are here.", "about here")
	var viewer := _prop("TravelViewer")
	var station := await _enter("TravelViewer")
	await press(&"fire")
	await get_tree().create_timer(0.8).timeout
	equal(viewer.get(&"slide"), 1, "slide")
	station.leave()
	var belt := _prop("TravelCarousel")
	_use(belt, "Start")
	await get_tree().create_timer(1.0).timeout
	check((belt.get(&"_belt") as Node3D).rotation.y > 0.02, "the belt does not move")
	var phone := _prop("TravelPhone")
	game.player.place(phone.global_position + Vector3(-1.2, -0.72, 0), -PI / 2.0, 0.0)
	_use(phone, "Pick up")
	phone.set(&"_left", 0.1)
	await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).is_speaking(), 4.0, "the recording")
	_use(phone, "Hang up")
	check(not phone.get(&"lifted"), "still off the hook")


func test_the_salon() -> void:
	await _arrive()
	var player := game.player
	var chair := _prop("SalonChair2")
	player.place(chair.to_global(Vector3(0, 0.02, 0.9)), 0.0, 0.0)
	await get_tree().create_timer(0.3).timeout
	check(_prop("SalonMirror2").get(&"_view") != null, "nothing in the mirror for somebody who stands there")
	check(_prop("SalonMirror1").get(&"_view") == null and _prop("SalonMirror3").get(&"_view") == null, "more than one mirror is drawn")
	var view := _prop("SalonMirror2").get(&"_view") as SubViewport
	var before := Settings.graphics
	Settings.graphics = 2
	Settings.call(&"_apply_graphics")
	equal(view.scaling_3d_scale, game.get_viewport().scaling_3d_scale, "sharpness of the mirror on Low")
	Settings.graphics = before
	Settings.call(&"_apply_graphics")
	equal(view.scaling_3d_scale, game.get_viewport().scaling_3d_scale, "sharpness of the mirror after Low")
	(chair.get(&"_seat") as Seat).use(player)
	for i: int in 4:
		await _key(KEY_SPACE)
	await get_tree().create_timer(1.3).timeout
	check(float(chair.get(&"lift")) > 0.15, "the chair does not go up")
	equal(player.seat, chair.get(&"_seat"), "seat after pumping")
	check(_prop("SalonMirror2").get(&"_view") != null, "nothing in the mirror")
	await _key(KEY_R)
	await get_tree().create_timer(0.3).timeout
	check(absf((chair.get(&"_top") as Node3D).rotation.y) > 0.1, "the chair does not spin")
	await _key(KEY_Q)
	player.stand()
	await wait_until(func() -> bool: return float(chair.get(&"lift")) < 0.01, 5.0, "the chair to come down")
	var head := _prop("SalonHead")
	equal(head.call(&"opinion"), "same", "at first")
	var station := await _enter("SalonHead")
	await _number(2)
	Input.action_press(&"fire")
	await get_tree().create_timer(1.2).timeout
	Input.action_release(&"fire")
	station.leave()
	check(int(head.get(&"cut")) > 0, "nothing was cut")
	var saved: Variant = JSON.parse_string(JSON.stringify(head.call(&"capture")))
	head.call(&"restore", saved)
	_use(head, "Ring")
	var hand := _prop("SalonHand")
	for i: int in 5:
		_use(_prop("SalonPolish"), "")
		check(String(_carried().id).begins_with("polish:"), "no polish in hand")
		(hand.find_children("*", "Interactable", true, false)[i] as Interactable).use(player)
	check(not (hand.call(&"capture") as Array).has(""), "a nail is bare")
	Hands.of(player).discard()


func test_the_hair_is_swept_unseen() -> void:
	await _arrive()
	var pile := _prop("SalonPile")
	var player := game.player
	player.place(pile.global_position + Vector3(0, 0.02, 1.6), 0.0, -0.8)
	await settle()
	pile.call(&"_scatter", Vector2(0, -1))
	check(pile.get(&"scattered"), "not scattered")
	await get_tree().create_timer(2.5).timeout
	check(pile.get(&"scattered"), "swept in plain sight")
	player.yaw = PI
	await wait_until(func() -> bool: return not pile.get(&"scattered"), 12.0, "the sweeping")


func test_every_handle_can_be_used() -> void:
	await _arrive()
	var uses := 0
	for round_number: int in 2:
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not (prop.name.begins_with("Video") or prop.name.begins_with("Travel") or prop.name.begins_with("Salon")):
				continue
			game.player.place((prop as Node3D).global_position * Vector3(1, 0, 1) + Vector3(0, Building.elevation(LEVEL) + 0.02, 0), 0.0, 0.0)
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if not is_instance_valid(node) or node is ActivityStation or node is Seat:
					continue
				(node as Interactable).use(game.player)
				uses += 1
		await get_tree().create_timer(1.5).timeout
	check(uses > 120, "only %d handles" % uses)


func test_the_shops_are_remembered() -> void:
	await _arrive()
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if (prop.name.begins_with("Video") or prop.name.begins_with("Travel") or prop.name.begins_with("Salon")) and prop.has_method(&"capture"):
			prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))
	_prop("VideoConsole").call(&"restore", {"cart": "tape_jump", "clean": true})
	equal(_prop("VideoConsole").call(&"capture").cart, "tape_jump", "the cartridge")
	_prop("TravelMap").call(&"restore", [[0.5, 0.25]])
	equal((_prop("TravelMap").call(&"capture") as Array).size(), 1, "pins")


func _arrive() -> void:
	await start_on(LEVEL)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _carried() -> Held:
	return Hands.of(game.player).item


## Uses the first handle of a prop whose words begin like this.
func _use(prop: Prop, words: String) -> void:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if node is Seat or node is ActivityStation:
			continue
		if (node as Interactable).prompt.begins_with(words):
			(node as Interactable).use(game.player)
			return
	check(false, "%s has nothing that says %s" % [prop.name, words])


func _face(prop: Prop, at: Vector3, away: float) -> void:
	var from := prop.to_global(Vector3(at.x, 0.02, at.z + away))
	game.player.place(from, 0.0, 0.0)
	await look_at_point(prop.to_global(at))


## Puts the player in front of a prop.
func _stand_by(prop: Prop) -> void:
	var at := prop.to_global(Vector3(0, 0, 1.2))
	game.player.place(Vector3(at.x, Building.elevation(LEVEL) + 0.02, at.z), prop.rotation.y, 0.0)


func _enter(id: String) -> ActivityStation:
	var station := _prop(id).get_node(^"Station") as ActivityStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _number(key: int) -> void:
	await _key((KEY_0 + key) as Key)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
