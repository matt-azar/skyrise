extends TestSuite
## The basketball court: how a ball flies and bounces, the games and the furniture.

const TICK := 1.0 / 60.0
const PROPS := "Generated/Props/S1Court"


func test_gym_court_shots_go_in() -> void:
	var court := await _enter()
	for hoop: GymHoop in court.hoops:
		check(absf(hoop.rim().y - court.global_position.y - 3.05) < 0.001, "%s rim is not at 10 feet" % hoop.end)
		for place: Vector2 in [Vector2(0, 4.3), Vector2(3.0, 1.5), Vector2(-2.6, 3.6), Vector2(1.0, 6.4), Vector2(0, 14.0)]:
			var ball := _shoot(court, hoop, place)
			check(ball.scored and not ball.touched, "a perfect shot from %s missed or was not clean" % place)
			court.remove(ball)
	# Off the glass, from the side.
	for place: Vector2 in [Vector2(3.0, 1.5), Vector2(-2.6, 3.6), Vector2(0.0, 4.3)]:
		var hoop := court.hoops[0]
		var start := _start(hoop, place)
		var spot := GymShot.bank_spot(hoop.near_side(start))
		check(spot.is_finite(), "no bank shot from %s" % place)
		var velocity := GymShot.velocity_to(start, hoop.in_world(spot))
		var ball := _fly(court, start, velocity)
		check(ball.scored and ball.touched, "a bank shot from %s did not go in off the glass" % place)
		court.remove(ball)


## The painted lines and what the score calls them.
func test_gym_court_lines() -> void:
	var court := await _enter()
	var hoop := court.hoops[0]
	for spot: Array in [[Vector2(0, 6.4), true], [Vector2(0, 6.0), false], [Vector2(3.6, 1.0), false], [Vector2(4.1, 0.0), true], [Vector2(-4.1, 3.0), true], [Vector2(3.0, 5.6), true]]:
		equal(court.is_three(hoop, hoop.in_world(Vector3(spot[0].x, -hoop.height, spot[0].y))), spot[1], "three points from %s" % spot[0])
	for spot: Vector2 in GymCourt.SPOTS:
		check(absf(spot.x) < 4.45, "VISITOR shoots from outside the lines")
	var maple := game.floors.floor_root.get_node(^"Generated/Rooms/S1Court/Floor") as MeshInstance3D
	var paint := maple.get_surface_override_material(0) as ShaderMaterial
	check(paint != null, "the court is not painted")
	if paint == null:
		return
	var code := paint.shader.code # The shader's own numbers must be the script's.
	check(code.contains("const float THREE = %s;" % GymCourt.THREE) and code.contains("const float CORNER = %s;" % GymCourt.CORNER), "the three-point line is painted elsewhere")
	check(absf(11.215 - 7.0 - GymCourt.FREE_THROW) < 0.03 and code.contains("const float FREE = 7.0;"), "the free throw line is painted elsewhere")
	for end: GymHoop in court.hoops:
		check(absf(absf(court.to_local(end.rim()).z) - 11.215) < 0.01, "the arcs are not round the hoop")
	check(not (game.floors.floor_root.get_node(^"Generated/Props/S1CourtMarkings/Model") as Node3D).visible, "the old lines show through")


func test_gym_court_misses() -> void:
	var court := await _enter()
	var hoop := court.hoops[0]
	var ball := _shoot(court, hoop, Vector2(0, 4.3), 0.0, 1.032) # Into the back of the rim.
	check(ball.touched, "a long shot missed the iron")
	var start := _start(hoop, Vector2(0, 4.3))
	var out := 0
	for i: int in 9:
		var wide := deg_to_rad(3.4 + i * 0.2)
		var side := _fly(court, start, GymShot.velocity_to(start, hoop.rim()).rotated(Vector3.UP, wide))
		out += int(side.touched and not side.scored)
		court.remove(side)
	check(out >= 4, "only %d of 9 shots at the side of the rim came out" % out)
	# From below is no basket.
	var under := _fly(court, hoop.rim() + Vector3.DOWN * 1.2, Vector3.UP * 4.0)
	check(not under.scored, "a ball from below counted")
	# Aim and timing matter, and are forgiven a little.
	seed(5)
	equal(_made(court, hoop, 0.0, 0.0), 20, "good free throws made")
	check(_made(court, hoop, 0.0, 1.0) >= 18, "a small error in aim is not forgiven")
	check(_made(court, hoop, 0.0, 7.0) <= 4, "a big error in aim goes in")
	check(_made(court, hoop, 0.2, 0.0) <= 8, "a late shot goes in")


func test_gym_court_nothing_escapes() -> void:
	var court := await _enter()
	seed(64)
	for i: int in 120:
		var from := court.to_global(Vector3(randf_range(-4.5, 4.5), randf_range(0.3, 6.5), randf_range(-12.5, 12.5)))
		var way := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		var ball := court.release(from, way * randf_range(6, 26), Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))
		ball.set_physics_process(false)
		for tick: int in 420:
			ball._physics_process(TICK)
			var at := court.to_local(ball.global_position)
			if at.y < 0.1 or at.y > 7.7 or at.x < -6.8 or at.x > 5.15 or absf(at.z) > 14.95:
				check(false, "ball %d thrown from %s along %s got to %s" % [i, court.to_local(from), way, at])
				break
		court.remove(ball)


func test_gym_court_balls_come_to_rest() -> void:
	var court := await _enter()
	var ball := court.release(court.to_global(Vector3(1.0, 1.8, 2.0)), Vector3(0.6, 0, 0.4), Vector3.ZERO)
	ball.set_physics_process(false)
	var tops: Array[float] = []
	var rising := false
	for i: int in 1500:
		var before := ball.velocity.y
		ball._physics_process(TICK)
		if before > 0.0 and ball.velocity.y <= 0.0 and rising:
			tops.append(court.to_local(ball.global_position).y - GymBall.RADIUS)
		rising = ball.velocity.y > 0.0
		if ball.resting and ball.velocity.length() < 0.001:
			break
	check(tops.size() > 4 and tops[0] > 0.85 and tops[0] < 1.15, "dropped from 1.68 m it bounced to %s" % [tops])
	check(ball.resting, "the ball never came to rest")
	check(not ball.is_awake(), "a ball at rest still costs something")
	check(absf(court.to_local(ball.global_position).y - GymBall.RADIUS) < 0.003, "it rests at %s" % court.to_local(ball.global_position))
	# From the track into the court: the nets let it in and not out.
	var thrown := court.release(court.to_global(Vector3(-6.0, 5.6, 0)), Vector3(4, 2, 0), Vector3.ZERO)
	check(not thrown.kept, "a ball on the track counts as inside")
	await wait_until(func() -> bool: return thrown.kept, 3.0, "the ball to fall into the court")


func test_gym_court_playing() -> void:
	var court := await _enter()
	var player := game.player
	var rack := _prop("Rack") as GymBallRack
	await _stand(court, Vector3(-5.1, 0, 6.4), Vector3(-6.3, 0.8, 6.4))
	await press(&"interact")
	check(Hands.has(court, "basketball"), "no ball from the rack")
	equal(rack.count, GymBallRack.PLACES - 1, "balls left on the rack")
	# Walking with it dribbles.
	var held := Hands.of(player).item as GymHeldBall
	await _stand(court, Vector3(0, 0, 4.0), Vector3(0, 1.6, -4))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return held._dribble > 0.9 and held._look.global_position.y < court.global_position.y + 0.3, 4.0, "the ball to be dribbled")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return held._dribble == 0.0 and player.velocity.length() < 0.05, 3.0, "the ball back in the hands")
	# A free throw with the right button, let go at the mark.
	var hoop := court.hoops[0] if court.hoops[0].end == "north" else court.hoops[1]
	court.set_mode(GymCourt.Mode.FREE_THROWS)
	court.feeder.switch(false)
	player.place(hoop.in_world(Vector3(0, -hoop.height, 4.3)))
	await look_at_point(hoop.rim())
	var before := court.balls.size()
	await _shoot_held()
	equal(court.balls.size(), before + 1, "balls loose after a shot")
	check(Hands.of(player).item == null, "still holding the ball")
	await wait_until(func() -> bool: return court.streak == 1, 4.0, "the free throw to count")
	equal(GymClub.best("free_throws"), 1.0, "best streak")
	equal(court.visitor, 0, "VISITOR's score")
	# Q puts a real ball on the floor.
	court.give(player)
	Hands.of(player).put_down()
	await physics_frames(3)
	equal(court.balls.size(), before + 2, "balls loose after putting one down")
	var left := game.floors.floor_root.find_children("*", "", true, false).filter(func(node: Node) -> bool:
		return node is Hands.Dropped and (node as Hands.Dropped).item is GymHeldBall)
	equal(left.size(), 0, "boxes left behind")


func test_gym_court_games() -> void:
	var court := await _enter()
	equal([court.home, court.visitor], [64, 63], "the score nobody cleared")
	await _stand(court, Vector3(0, 0, 0), Vector3(0, 1.6, -4))
	court.set_mode(GymCourt.Mode.OPEN)
	court.on_basket(court.hoops[0], _thrown(court, 4.0))
	equal(court.home, 2, "points for a basket")
	court.on_basket(court.hoops[0], _thrown(court, 8.0))
	equal(court.home, 5, "points for a long one")
	equal(court.visitor, 0, "VISITOR's score")
	# One minute: starts with a shot and ends with the horn.
	court.set_mode(GymCourt.Mode.MINUTE)
	check(not court.running and court.feeder.on, "the minute started by itself, or the machine is off")
	court.release(court.middle(), Vector3.UP, Vector3.ZERO, "you")
	check(court.running, "the clock did not start with a shot")
	court.on_basket(court.hoops[0], _thrown(court, 4.0))
	court.clock = 0.05
	await wait_until(func() -> bool: return not court.running, 2.0, "the horn")
	await wait_until(func() -> bool: return not is_nan(GymClub.best("baskets_minute")), 4.0, "the result")
	equal(GymClub.best("baskets_minute"), 1.0, "baskets in a minute")
	court.feeder.switch(false)
	# H-O-R-S-E: VISITOR takes its turn.
	court.set_mode(GymCourt.Mode.HORSE)
	court.on_basket(court.hoops[0], _thrown(court, 4.0))
	check(court._visitor_turn, "VISITOR has no turn")
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return not court._visitor_turn or court.letters[1] > 0, 14.0, "VISITOR to shoot")
	court.letters = [4, 0]
	court._visitor_goes(true)
	await wait_until(func() -> bool: return not court._visitor_turn, 14.0, "VISITOR to set a shot")
	check(not court.mark.is_finite(), "VISITOR went for the last letter")
	var saved: Variant = JSON.parse_string(JSON.stringify(court.capture()))
	court.restore(saved)
	equal(court.mode, GymCourt.Mode.HORSE, "game after coming back")


func test_gym_court_ball_boy() -> void:
	var court := await _enter()
	var feeder := court.feeder
	await _stand(court, Vector3(0, 0, -6.9), Vector3(0, 3, -11.2))
	feeder.stock = 0
	var ball := court.balls[0]
	ball.rest_at(court.to_global(Vector3(3.0, GymBall.RADIUS, -9.0)))
	feeder.switch(true)
	await wait_until(func() -> bool: return Hands.has(court, "basketball"), 12.0, "the machine to fetch a ball and throw it")


func test_gym_court_furniture() -> void:
	var court := await _enter()
	var hoop := court.hoops[0]
	hoop.set_notch(3)
	await wait_until(func() -> bool: return absf(hoop.height - 2.15) < 0.001, 4.0, "the basket to come down")
	var ball := _shoot(court, hoop, Vector2(0, 4.3))
	check(ball.scored, "a perfect shot at the lowered basket missed")
	# Low enough to dunk.
	await _stand_world(hoop.in_world(Vector3(0.1, -hoop.height, 0.75)), hoop.rim() + Vector3.UP * 0.2)
	court.give(game.player)
	await _shoot_held(0.4)
	var before := court.home
	await wait_until(func() -> bool: return court.home > before, 3.0, "the dunk to count")
	# Bleachers out, with somebody standing in the way, and a seat on them.
	var bleachers := _prop("Bleachers")
	game.player.place(bleachers.to_global(Vector3(1.0, 0.02, 1.0)), 0.0)
	await physics_frames(3)
	bleachers.call(&"_roll", game.player)
	await wait_until(func() -> bool: return bleachers.get(&"out") > 0.99, 5.0, "the bleachers")
	check(bleachers.to_local(game.player.global_position).z > 1.8, "the player is inside the bleachers")
	var seats := bleachers.find_children("*", "Area3D", true, false).filter(func(node: Node) -> bool: return node is Seat)
	equal(seats.size(), 32, "places to sit")
	check(seats.all(func(seat: Seat) -> bool: return seat.enabled), "a place cannot be sat on")
	# The mop cleans and pushes.
	var mop := _prop("Mop") as GymDustMop
	mop.sweep(court.to_global(Vector3.ZERO), Vector3.RIGHT)
	check(mop.swept > 0.0, "the mop does nothing")
	var saved: Variant = JSON.parse_string(JSON.stringify(mop.capture()))
	mop.restore(saved)
	mop.call(&"_take", game.player)
	check(Hands.has(mop, "dust_mop"), "no mop in hand")
	Hands.of(game.player).put_down()
	await physics_frames(3)
	# Lamps go out and strike again.
	var lamps := _prop("Lamps") as GymCourtLamps
	lamps.switch(0)
	await wait_until(func() -> bool: return lamps._level[0] == 0.0 and lamps._level[7] == 1.0, 3.0, "half the lamps to go out")
	lamps.switch(0)
	await wait_until(func() -> bool: return lamps._level[0] > 0.02, 4.0, "a lamp to strike")
	# The flat ball comes back to life.
	court.give(game.player, 0.55)
	var pump := _prop("Pump")
	for i: int in 6:
		pump.set(&"_busy", false)
		pump.call(&"_pump", game.player)
	check((Hands.of(game.player).item as GymHeldBall).air > 1.0, "the ball is still flat")


## A ball taken home on the elevator is only a ball there.
func test_gym_court_ball_leaves_the_floor() -> void:
	var court := await _enter()
	court.give(game.player)
	await game.floors.load_floor(30)
	await physics_frames(4)
	Input.action_press(&"forward")
	await physics_frames(20)
	Input.action_release(&"forward")
	await press(Hands.USE)
	check(Hands.of(game.player).item != null, "the ball vanished")
	Hands.of(game.player).put_down()
	await physics_frames(10)
	equal(game.floors.floor_root.find_children("Dropped*", "", true, false).size(), 1, "balls on the office floor")


func _enter() -> GymCourt:
	await start_on(19)
	await physics_frames(4)
	return GymCourt.of(game)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop


func _stand(court: GymCourt, at: Vector3, looking: Vector3) -> void:
	await _stand_world(court.to_global(at), court.to_global(looking))


func _stand_world(at: Vector3, looking: Vector3) -> void:
	game.player.place(at + Vector3.UP * 0.02)
	await physics_frames(3)
	await look_at_point(looking)


func _start(hoop: GymHoop, place: Vector2) -> Vector3:
	return hoop.in_world(Vector3(place.x, 2.0 - hoop.height, place.y))


func _shoot(court: GymCourt, hoop: GymHoop, place: Vector2, wide := 0.0, strength := 1.0) -> GymBall:
	var start := _start(hoop, place)
	return _fly(court, start, GymShot.velocity_to(start, hoop.rim()).rotated(Vector3.UP, deg_to_rad(wide)) * strength)


## Runs a ball until it scores or lands, as the game would, without the wait.
func _fly(court: GymCourt, start: Vector3, velocity: Vector3) -> GymBall:
	var ball := court.release(start, velocity, GymShot.backspin(velocity), "test")
	ball.set_physics_process(false)
	for i: int in 400:
		ball._physics_process(TICK)
		if ball.scored or ball.down:
			break
	return ball


## Free throws made out of twenty with an error in time, and in aim by degrees.
func _made(court: GymCourt, hoop: GymHoop, late: float, wide: float) -> int:
	var made := 0
	for i: int in 20:
		var eye := hoop.in_world(Vector3(0, 1.67 - hoop.height, 4.3))
		var way := (hoop.rim() - eye).normalized().rotated(Vector3.UP, deg_to_rad(wide if i % 2 == 0 else -wide))
		var start := eye + Vector3.UP * 0.24 + GymShot.flat(way) * 0.34
		var ball := _fly(court, start, GymHeldBall.aim(hoop, start, eye, way, GymHeldBall.SET + late))
		made += int(ball.scored)
		court.remove(ball)
	return made


func _thrown(court: GymCourt, away: float) -> GymBall:
	var ball := court.release(court.middle(), Vector3.ZERO, Vector3.ZERO, "test")
	ball.by = "you"
	ball.from = court.hoops[0].in_world(Vector3(0, -3.05, away))
	return ball


## Holds the shot as a finger would, in game time.
func _shoot_held(seconds := GymHeldBall.SET) -> void:
	var held := Hands.of(game.player).item as GymHeldBall
	await wait_until(func() -> bool: return held._armed, 2.0, "the ball to be ready")
	var event := InputEventAction.new()
	event.action = Hands.USE
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	while held._held < seconds - 0.008:
		await get_tree().process_frame
	event = InputEventAction.new()
	event.action = Hands.USE
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame
