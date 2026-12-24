extends PierSuite
## The Topsy-Turvy House and its hall of mirrors, played the way a visitor would.

## The way through the maze, as tools/floors/pier_fun_house.py plans it, then on to the east door.
const ROUTE: Array[Vector2] = [
	Vector2(-9.0, -8.4), Vector2(-7.393, -8.4), Vector2(-6.927, -9.208), Vector2(-7.393, -10.017), Vector2(-6.927, -10.825),
	Vector2(-5.993, -10.825), Vector2(-5.527, -11.633), Vector2(-5.993, -12.441), Vector2(-6.927, -12.441), Vector2(-7.393, -13.25),
	Vector2(-6.927, -14.058), Vector2(-5.993, -14.058), Vector2(-5.527, -13.25), Vector2(-4.593, -13.25), Vector2(-4.127, -14.058),
	Vector2(-3.193, -14.058), Vector2(-2.727, -13.25), Vector2(-1.7, -13.25), Vector2(2.3, -13.25), Vector2(3.0, -12.2), Vector2(2.3, -11.1),
	Vector2(-0.3, -11.1), Vector2(-0.3, -6.55), Vector2(0.8, -6.15), Vector2(2.6, -6.15), Vector2(6.8, -8.3), Vector2(8.7, -8.4),
]


func _deck() -> float:
	return Building.elevation(35) + 8.0


## Puts the player somewhere on level 37 and lets the house notice.
func _arrive(x: float, z: float, height := 0.02) -> void:
	game.player.place(Vector3(x, _deck() + height, z))
	await get_tree().create_timer(0.6).timeout


## Holds the forward key and steers from place to place.
func _walk(route: Array[Vector2]) -> bool:
	var player := game.player
	Input.action_press(&"forward")
	for goal: Vector2 in route:
		var left := 60 * 9
		while Vector2(player.global_position.x, player.global_position.z).distance_to(goal) > 0.17:
			var way := goal - Vector2(player.global_position.x, player.global_position.z)
			player.yaw = atan2(-way.x, -way.y)
			await get_tree().physics_frame
			left -= 1
			if left == 0:
				Input.action_release(&"forward")
				check(false, "stuck at %s on the way to %s" % [player.global_position, goal])
				return false
	Input.action_release(&"forward")
	await physics_frames(20)
	return true


## Aims at something even while the house has turned the player's head, and uses it.
func _use(thing: Interactable, what: String) -> void:
	var guide := get_tree().get_first_node_in_group(PierFunHouseGuide.GROUP) as PierFunHouseGuide
	for i: int in 3:
		var way := (thing.global_position - game.player.camera.global_position).normalized()
		way = guide.turn.inverse() * way
		game.player.yaw = atan2(-way.x, -way.z)
		game.player.pitch = asin(way.y)
		await settle()
	equal(game.player.target, thing, "looking at " + what)
	await press(&"interact")


func _find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "nothing says " + prompt)
	return null


func parts(test: String) -> Array[String]:
	if test == "test_the_whole_way":
		return ["west", "east"]
	return []


func test_the_whole_way(from: String) -> void:
	await enter("FunHouseGuide")
	var route := ROUTE.duplicate()
	if from == "east":
		route.reverse()
	await _arrive(route[0].x, route[0].y)
	check(not pier().has_ridden("fun_house"), "the card was punched already")
	if await _walk(route):
		check(pier().has_ridden("fun_house"), "coming out the other side did not punch the card")
		check(absf(game.player.global_position.y - _deck()) < 0.1, "came out at the wrong height")
	var jets := game.floors.floor_root.get_node(^"Generated/Props/FunHouseJets") as PierFunHouseJets
	check(jets.blown > 0, "no jet went off on the way")


func test_turning_back_earns_nothing() -> void:
	await enter("FunHouseGuide")
	await _arrive(-9.0, -8.4)
	await _walk([Vector2(-7.4, -8.4), Vector2(-9.0, -8.4)] as Array[Vector2])
	check(not pier().has_ridden("fun_house"), "the card was punched for looking in")


func test_the_barrel() -> void:
	var barrel := await enter("FunHouseBarrel") as PierFunHouseBarrel
	await _arrive(-0.3, -13.25, 0.07)
	await get_tree().create_timer(2.0).timeout
	var first := game.player.global_position.z + 13.25
	check(absf(first) > 0.15 and absf(first) < 0.65, "it should carry people up its side, not %s" % first)
	check(absf(game.player.camera.global_basis.x.y) + absf(game.player.camera.global_basis.z.y + 0.0) > 0.05, "their head should tip")
	await _arrive(-1.85, -13.1)
	check(barrel.awake, "it should turn while somebody is near")
	await _use(_find(barrel, "Turn the barrel the other way"), "the lever")
	await get_tree().create_timer(2.0).timeout
	check(barrel.speed < 0.0, "the lever did not turn it")
	await _arrive(-0.3, -13.25, 0.07)
	await get_tree().create_timer(2.0).timeout
	check((game.player.global_position.z + 13.25) * first < 0.0, "it should carry people up the other side")
	await _arrive(0, 3)
	check(not barrel.awake and not barrel.is_processing(), "it should stop with nobody near")
	check(absf(game.player.camera.global_basis.x.y) < 0.01, "their head should be level again")


func test_the_tilted_room() -> void:
	var room := await enter("FunHouseTilted") as PierFunHouseTilted
	await _arrive(6.2, -13.4, 1.0)
	check(game.player.is_on_floor() and game.player.global_position.y > _deck() + 0.6, "its floor should climb")
	check(absf(game.player.camera.global_basis.y.x) > 0.1, "it should tip people's heads")
	await _use(_find(room, "Let a ball roll"), "the basket")
	check(room.rolling, "no ball rolled")
	check(room.global_transform.basis.y.y > 0.99, "the room's origin should stand straight")
	var start := room._room.to_global(room.on_track(PierFunHouseTilted.TOP.x))
	var stop := room._room.to_global(room.on_track(PierFunHouseTilted.TOP.y))
	check(stop.y < start.y - 0.2, "the track should really go down")
	check(room.on_track(PierFunHouseTilted.TOP.y).y > room.on_track(PierFunHouseTilted.TOP.x).y + 0.2, "but look as if it goes up")
	await wait_until(func() -> bool: return not room.rolling, 8.0, "the ball to arrive")
	await _arrive(3.3, -13.6, 0.4)
	await _use(_find(room, "Take a ball"), "the other basket")
	check(Hands.has(room, "fun_house_ball"), "no ball in hand")
	for how: StringName in [Hands.USE, &"extra"] as Array[StringName]: # Rolled, then put down
		await _arrive(5.4, -12.0, 0.8)
		if not Hands.has(room, "fun_house_ball"):
			Hands.of(game.player).take(PierFunHouseBall.to_carry(room.get_parent() as Node3D, PierFunHouseBall.PAINTS[1]))
		game.player.yaw = 0.0
		game.player.pitch = -0.8
		await settle()
		await press(how)
		await physics_frames(3)
		check(not Hands.has(room, "fun_house_ball"), "the ball stuck to their hand")
		var loose := get_tree().get_nodes_in_group(PierFunHouseBall.GROUP)
		check(not loose.is_empty(), "no ball on the floor")
		if loose.is_empty():
			return
		var ball_ := loose[-1] as PierFunHouseBall
		var from := ball_.global_position.x
		await get_tree().create_timer(3.0).timeout
		check(ball_.global_position.x < from - 1.0, "it should roll west, but went from %s to %s" % [from, ball_.global_position.x])
		check(ball_.global_position.x > 2.0, "it rolled out of the room")
	await _arrive(5.2, -11.2, 0.7)
	await _use(_find(room, "Turn on the tap"), "the tap")
	check(room.pouring, "the tap did not run")
	await _arrive(0, 3)
	check(not room.pouring and not room.is_processing(), "the room should rest with nobody near")


func test_the_bridge_carries_people() -> void:
	var bridge := await enter("FunHouseBridge") as PierFunHouseBridge
	await _arrive(-0.3, -8.8, 0.25)
	var low := INF
	var high := -INF
	for i: int in 240:
		await get_tree().physics_frame
		var feet := game.player.global_position.y - _deck()
		low = minf(low, feet)
		high = maxf(high, feet)
		check(absf(feet - bridge.height_at(game.player.global_position.z + 8.8)) < 0.09, "their feet left the planks")
	check(high - low > 0.06, "the bridge should rise and fall, not by %s" % (high - low))
	check(Vector2(game.player.global_position.x + 0.3, game.player.global_position.z + 8.8).length() < 0.5, "it should not throw anybody about")


func test_the_hat_will_not_be_taken() -> void:
	var jets := await enter("FunHouseJets") as PierFunHouseJets
	await _arrive(-1.0, -5.5)
	var before := jets.blown
	await _use(_find(jets, "Take the hat"), "the hat")
	await get_tree().create_timer(0.35).timeout
	check(jets.blown > before and jets.hat.position.y > PierFunHouseJets.HEAD + 0.3, "the hat should jump")
	check(Hands.carried(jets) == null, "somebody took the hat")


func test_the_parlor() -> void:
	var parlor := await enter("FunHouseParlor") as PierFunHouseParlor
	await _arrive(5.7, -7.2)
	await _use(_find(parlor, "Turn off the lights"), "the chandelier")
	check(not parlor.chandelier_on, "the chandelier is still lit")
	await _arrive(4.8, -7.0)
	await _use(parlor.chairs[1], "a chair")
	equal(game.player.seat, parlor.chairs[1], "their seat")
	await get_tree().create_timer(2.0).timeout
	check(game.player.camera.global_basis.y.y < -0.8, "sitting up there should turn them over")
	await _use(_find(parlor, "Play the record"), "the gramophone from the chair")
	check(parlor.playing, "no music")
	await _use(_find(parlor, "Turn off the lamp"), "the lamp from the chair")
	check(not parlor.lamp_on, "the lamp is still lit")
	game.player.stand()
	await get_tree().create_timer(2.0).timeout
	check(game.player.camera.global_basis.y.y > 0.8, "standing up should turn them back")
	await _arrive(3.9, -8.7)
	await _use(_find(parlor, "Open the door"), "the brick door")
	check(parlor.brick_open, "the door is still shut")
	await _arrive(7.1, -9.0)
	await _use(_find(parlor, "Open the very small door"), "the very small door")
	check(parlor.small_open, "the very small door is still shut")
	await game.floors.load_floor(30)
	await game.floors.load_floor(37)
	parlor = game.floors.floor_root.get_node(^"Generated/Props/FunHouseParlor") as PierFunHouseParlor
	check(not parlor.chandelier_on and not parlor.lamp_on and parlor.brick_open, "the parlor forgot how it was left")
	check(not parlor.small_open, "somebody should have closed the very small door")


func test_mirrors_rest_when_nobody_looks() -> void:
	var mirror := await enter("FunHouseMirrorSquat") as PierFunHouseMirror
	var all := get_tree().get_nodes_in_group(PierFunHouseMirror.GROUP)
	equal(all.size(), 5, "mirrors")
	var lit := func() -> int: return all.filter(func(one: PierFunHouseMirror) -> bool: return one.live).size()
	await _arrive(-7.9, 6.6)
	await look_at_point(mirror.middle())
	await physics_frames(5)
	check(mirror.live, "the mirror in front of them should show the pier")
	check(lit.call() <= 2, "%d mirrors at once are too many" % lit.call())
	game.player.yaw += PI
	await settle()
	equal(lit.call(), 0, "mirrors that draw behind somebody's back")
	await _arrive(0, 3)
	equal(lit.call(), 0, "mirrors that draw with nobody near")
	check(not mirror.is_processing(), "the mirror should be asleep")


func test_the_sailor_laughs() -> void:
	var sailor := await enter("FunHouseSailor") as PierFunHouseSailor
	await _arrive(-9.05, 1.7)
	await _use(_find(sailor, "Push the button"), "the button")
	check(sailor.laughing, "he did not laugh")
	check(Captions.showing(sailor).begins_with("Ha"), "nobody wrote it down")
	var open := 0.0
	for i: int in 60:
		await get_tree().process_frame
		open = maxf(open, sailor._jaw.rotation.x)
	check(open > 0.2, "his mouth should open")
	await game.floors.load_floor(30) # Leaving halfway
