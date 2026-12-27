class_name GymCourt
extends Prop
## The basketball court itself: every ball on it, what keeps them in, the score,
## and the games that can be picked on the scorer's box. The origin is the middle
## of the center circle.

enum Mode { OPEN, FREE_THROWS, MINUTE, HORSE }

const GROUP := &"gym_court"
const TITLES: Array[String] = ["OPEN GYM", "FREE THROWS", "ONE MINUTE", "H-O-R-S-E"]
const RULES: Array[String] = [
	"Open gym. Shoot from anywhere.",
	"Free throws. Stand behind the line and see how many you make in a row.",
	"One minute. The clock starts with your first shot.",
	"H-O-R-S-E. Shoot from anywhere. VISITOR has to match it.",
]
const LOW := AABB(Vector3(-6.85, -0.5, -15.0), Vector3(12.0, 4.35, 30.0)) ## Under the track, from the origin.
const HIGH := AABB(Vector3(-5.05, 3.85, -13.2), Vector3(10.2, 4.1, 26.4)) ## In the open middle.
const FREE_THROW := 4.2 ## From the line to under the middle of the hoop.
const THREE := 6.2 ## Beyond the arc, from under the middle of the hoop.
const CORNER := 3.8 ## Where the arc gives way to a straight line near the sides.
const PERIOD := 480.0
## Where VISITOR likes to shoot from: how far to the side of the hoop, and how far out.
const SPOTS: Array[Vector2] = [Vector2(0, 4.3), Vector2(2.6, 2.6), Vector2(-2.6, 2.6), Vector2(3.3, 0.9), Vector2(-3.3, 0.9), Vector2(1.6, 5.6), Vector2(-3.4, 5.0)]
const LETTERS := "HORSE"

var balls: Array[GymBall] = []
var hoops: Array[GymHoop] = []
var waters: Array[Water] = []
var player: Player
var meter: GymShotMeter
var rack: GymBallRack
var board: GymScoreboard
var feeder: GymBallFeeder

var mode := Mode.OPEN
var home := 64
var visitor := 63
var period := 4
var clock := 0.0
var running := false
var streak := 0
var letters: Array[int] = [0, 0] ## H-O-R-S-E: yours, then VISITOR's.
var mark := Vector3.INF ## Where the next shot has to come from, in the world.

var _over := -1.0 # Seconds left for a ball still in the air at the horn.
var _visitor_turn := false
var _visitor_sets := false
var _visitor_wait := 0.0
var _visitor_spot := Vector2.ZERO
var _visitor_ball: GymBall
var _ring: MeshInstance3D
var _restored: Dictionary = {}


static func of(node: Node) -> GymCourt:
	return node.get_tree().get_first_node_in_group(GROUP) as GymCourt


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	meter = GymShotMeter.new()
	add_child(meter)
	_build_nets()
	_ring = MeshInstance3D.new()
	_ring.mesh = Shapes.tube(GymCourtMeshes.circle(0.55, 0.0, 40), 0.012, Blocks.material("#f2b632 r0.5 g3"), 6)
	_ring.visible = false
	add_child(_ring)
	var watch := Timer.new()
	watch.wait_time = 0.4
	watch.autostart = true
	watch.timeout.connect(_watch.bind(0.4))
	add_child(watch)
	set_physics_process(false)
	FloorManager.when_complete(_paint_floor)
	FloorManager.when_complete(_find_parts)


## Lays the lines, the stain and the badge into the floor's own material, where the floor's
## baked light falls on them. The plain shapes the light was baked with are put away.
func _paint_floor() -> void:
	var generated := get_parent().get_parent()
	var maple := generated.get_node_or_null(^"Rooms/S1Court/Floor") as MeshInstance3D
	if maple == null:
		return
	var plain := maple.get_active_material(0) as StandardMaterial3D
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/gym/court_floor.gdshader") as Shader
	paint.set_shader_parameter(&"wood", plain.albedo_texture)
	paint.set_shader_parameter(&"wood_normal", plain.normal_texture)
	paint.set_shader_parameter(&"wood_tint", plain.albedo_color)
	paint.set_shader_parameter(&"badge", load("res://art/textures/gym_court/court_badge.png"))
	paint.set_shader_parameter(&"name_plate", load("res://art/textures/gym_court/court_name.png"))
	paint.set_shader_parameter(&"middle", Vector2(global_position.x, global_position.z))
	maple.set_surface_override_material(0, paint)
	for old: NodePath in [^"Props/S1CourtMarkings/Model", ^"Props/S1GraphicsCourtBadge/Model"]:
		var shapes := generated.get_node_or_null(old) as MeshInstance3D
		if shapes != null:
			shapes.hide()


func _find_parts() -> void:
	player = get_tree().get_first_node_in_group(&"player") as Player
	hoops.assign(get_tree().get_nodes_in_group(GymHoop.GROUP))
	rack = get_tree().get_first_node_in_group(&"gym_court_rack") as GymBallRack
	board = get_tree().get_first_node_in_group(&"gym_scoreboard") as GymScoreboard
	feeder = get_tree().get_first_node_in_group(&"gym_court_feeder") as GymBallFeeder
	if balls.is_empty() and _restored.is_empty():
		_lay_ball(Vector3(1.7, 0, 4.6))
		_lay_ball(Vector3(-4.0, 0, -6.9))
		_lay_ball(Vector3(-3.8, 0, 14.2)).air = 0.55 # The flat one, by the pump.
	for at: Array in _restored.get("balls", []):
		_lay_ball(Vector3(at[0], 0, at[1])).air = at[2]
	show_score()


func _lay_ball(at: Vector3) -> GymBall:
	var ball := _new_ball()
	ball.rest_at(to_global(at + Vector3.UP * (GymBall.RADIUS + 0.001)))
	return ball


func _new_ball() -> GymBall:
	var made := GymBall.new(self)
	add_child(made)
	balls.append(made)
	return made


## What holds a ball in and lets people through: the doorways, and the open sides
## above the track's rails.
func _build_nets() -> void:
	var keep := StaticBody3D.new()
	keep.collision_layer = GymBall.KEEP
	keep.collision_mask = 0
	add_child(keep)
	for net: Array in [
			[Vector3(0.1, 2.8, 2.6), Vector3(5.12, 1.4, 3.9)], [Vector3(0.1, 2.8, 2.4), Vector3(5.12, 1.4, -7.6)],
			[Vector3(0.1, 3.9, 26.6), Vector3(5.1, 5.82, 0)], [Vector3(0.1, 3.9, 26.6), Vector3(-5.1, 5.82, 0)],
			[Vector3(10.3, 3.9, 0.1), Vector3(0, 5.82, 13.25)], [Vector3(10.3, 3.9, 0.1), Vector3(0, 5.82, -13.25)]]:
		Blocks.add_shape(keep, "Net", net[0], net[1])


## True if a ball here is in the court, and the nets should keep it so.
func holds(at: Vector3) -> bool:
	var here := to_local(at)
	return LOW.grow(-GymBall.RADIUS - 0.1).has_point(here) or HIGH.grow(-GymBall.RADIUS - 0.05).has_point(here)


func has_player() -> bool:
	if player == null:
		return false
	var here := to_local(player.global_position)
	return LOW.has_point(here)


## True if the player may be looking at a point in the court.
func is_seen(at: Vector3) -> bool:
	if player == null or not to_local(player.global_position).y > -1.0:
		return false
	var way := at - player.camera.global_position
	if way.length() < 1.5:
		return true
	return (-player.camera.global_basis.z).angle_to(way) < deg_to_rad(62) and to_local(player.global_position).x < 6.5


func middle() -> Vector3:
	return to_global(Vector3(0, 2.0, 0))


func away_from_edges(at: Vector3) -> Vector3:
	return GymShot.flat(middle() - at)


func hoop_near(at: Vector3) -> GymHoop:
	for hoop: GymHoop in hoops:
		if hoop.rim().distance_squared_to(at) < 3.2:
			return hoop
	return null


## Balls

## Puts a loose ball in the player's hands.
func take(ball: GymBall, by: Player) -> void:
	remove(ball)
	give(by, ball.air)


func give(by: Player, air := 1.0) -> void:
	player = by
	Hands.of(by).take(GymHeldBall.new(self, air))
	Sounds.play(by.camera, "gym_court_catch", Vector3(0, -0.2, -0.4), -9.0, randf_range(0.95, 1.05))
	if not Facts.has("gym_court:told"):
		Facts.put("gym_court:told")
		by.hint_changed.emit("Hold the right mouse button to shoot. Let go at the mark.")
		var fade := create_tween()
		fade.tween_interval(6.0)
		fade.tween_callback(func() -> void:
			if player != null and player.station == null:
				player.hint_changed.emit(""))


func remove(ball: GymBall) -> void:
	balls.erase(ball)
	ball.handle.enabled = false
	ball.queue_free()


## A ball leaves somebody's hands.
func release(at: Vector3, velocity: Vector3, spin: Vector3, by := "", feet := Vector3.INF) -> GymBall:
	if not holds(at):
		waters.assign(get_tree().root.find_children("*", "Water", true, false))
	var ball := _new_ball()
	ball.throw(at, velocity, spin, by, feet)
	if by == "you":
		if mode == Mode.MINUTE and not running and _over < 0.0:
			start_clock()
		if mode == Mode.HORSE and mark.is_finite() and _flat_distance(feet, mark) > 1.0:
			ball.by = ""
			_say("Shoot from the circle on the floor.")
	return ball


func tell_bounce(at: Vector3, into: float, air: float) -> void:
	Sounds.play(self, "gym_court_bounce_%d" % (randi() % 4) if air > 0.8 else "gym_court_pad", to_local(at), remap(into, 0.0, 7.0, -22.0, -3.0), randf_range(0.97, 1.03))


func on_landed(ball: GymBall) -> void:
	if ball.scored or ball.by.is_empty() or ball.by == "machine":
		return
	var by := ball.by
	ball.by = ""
	if mode == Mode.FREE_THROWS and by == "you" and _is_free_throw(ball):
		if streak > 0:
			sound("gym_court_buzz", Vector3(5.0, 5.0, -1.8), -6.0)
			_say("%d in a row. Best %s." % [streak, GymClub.written("free_throws", GymClub.best("free_throws"))])
		streak = 0
		_set_home(0)
	elif mode == Mode.HORSE:
		_horse_judged(by, false)


func on_basket(hoop: GymHoop, ball: GymBall) -> void:
	var by := ball.by
	ball.by = ""
	GymClub.tell(self, &"basket", {"by": by, "clean": not ball.touched})
	if by != "you" and by != "visitor":
		return
	match mode:
		Mode.OPEN:
			_set_home(home + (3 if is_three(hoop, ball.from) else 2) if by == "you" else home)
		Mode.FREE_THROWS:
			if not _is_free_throw(ball):
				_say("Shoot from behind the line.")
				return
			streak += 1
			_set_home(streak)
			GymClub.post(self, "free_throws", streak)
			if streak == int(GymClub.records()["free_throws"].mark) + 1:
				sound("gym_court_horn", Vector3(5.0, 6.0, -1.8), -4.0)
		Mode.MINUTE:
			if running or _over > 0.0:
				_set_home(home + 1)
		Mode.HORSE:
			_horse_judged(by, true)


func on_dunk(_hoop: GymHoop) -> void:
	fact("gym_court:dunk")


## True if somebody standing here is behind the three-point line.
func is_three(hoop: GymHoop, feet: Vector3) -> bool:
	var from := hoop.near_side(feet)
	return absf(from.x) > CORNER or Vector2(from.x, from.z).length() > THREE


func _is_free_throw(ball: GymBall) -> bool:
	for hoop: GymHoop in hoops:
		var from := hoop.near_side(ball.from)
		if from.z > FREE_THROW - 0.3 and from.z < FREE_THROW + 1.6 and absf(from.x) < 1.9:
			return true
	return false


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The score

func _set_home(points: int) -> void:
	home = clampi(points, 0, 199)
	show_score()


func add(to_home: bool, points: int) -> void:
	if to_home:
		home = clampi(home + points, 0, 199)
	else:
		visitor = clampi(visitor + points, 0, 199)
	show_score()


func show_score() -> void:
	if board != null:
		board.show_state(home, visitor, period, clock, letters if mode == Mode.HORSE else ([] as Array[int]), TITLES[mode])


func set_mode(new_mode: int) -> void:
	mode = new_mode as Mode
	home = 0
	visitor = 0
	streak = 0
	running = false
	clock = [PERIOD, 0.0, 60.0, 0.0][mode]
	period = 1
	letters = [0, 0]
	_set_mark(Vector3.INF)
	_visitor_turn = false
	_over = -1.0
	if feeder != null and mode in [Mode.FREE_THROWS, Mode.MINUTE] and not feeder.on:
		feeder.switch(true)
	_say(RULES[mode])
	show_score()


func toggle_clock() -> void:
	if running:
		running = false
		show_score()
	else:
		start_clock()


func start_clock() -> void:
	if mode in [Mode.FREE_THROWS, Mode.HORSE]:
		return
	if clock <= 0.0:
		clock = 60.0 if mode == Mode.MINUTE else PERIOD
		if mode == Mode.MINUTE:
			home = 0
			visitor = 0
		else:
			period = period % 4 + 1
	running = true
	set_physics_process(true)
	sound("gym_court_beep", Vector3(5.0, 5.0, -1.8), -4.0)
	show_score()


func reset_clock() -> void:
	running = false
	clock = 60.0 if mode == Mode.MINUTE else PERIOD
	if mode == Mode.MINUTE:
		home = 0
		visitor = 0
	show_score()


func horn() -> void:
	sound("gym_court_horn", Vector3(5.0, 6.0, -1.8), 0.0)
	GymClub.tell(self, &"horn")


func _say(text: String) -> void:
	if has_player():
		Captions.say(self, text)


func _physics_process(delta: float) -> void:
	var busy := has_player()
	if busy:
		_meet_player()
	if running:
		busy = true
		var before := ceili(clock)
		clock = maxf(clock - delta, 0.0)
		if ceili(clock) != before:
			show_score()
			if mode == Mode.MINUTE and clock <= 5.0 and clock > 0.0:
				sound("gym_court_beep", Vector3(5.0, 5.0, -1.8), -8.0)
		if clock <= 0.0:
			running = false
			horn()
			_over = 2.2 if mode == Mode.MINUTE else -1.0
	if _over > 0.0:
		busy = true
		_over -= delta
		if _over <= 0.0 or not balls.any(func(ball: GymBall) -> bool: return ball.by == "you"):
			_over = -1.0
			for ball: GymBall in balls: # Too late now.
				ball.by = ""
			GymClub.post(self, "baskets_minute", home)
			_say("%d in a minute. The board says %d." % [home, GymClub.records()["baskets_minute"].mark])
	if mode == Mode.HORSE and _visitor_turn:
		busy = true
		_visitor(delta)
	if not busy:
		set_physics_process(false)


func _meet_player() -> void:
	var feet := player.global_position
	var hands := Hands.of(player)
	var chest := feet + Vector3.UP * 1.25
	for ball: GymBall in balls:
		if ball.by == "machine" and not ball.down and hands.item == null and ball.global_position.distance_to(chest) < 0.8:
			take(ball, player)
			return
		if not ball.is_awake() and absf(ball.global_position.y - feet.y) < 1.0 \
				and _flat_distance(ball.global_position, feet) < Player.RADIUS + GymBall.RADIUS and player.velocity.length() > 0.2:
			ball.wake()
			ball.resting = true


## Every so often: where everything has got to.
func _watch(seconds: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Player
		return
	if has_player():
		set_physics_process(true)
	for ball: GymBall in balls:
		if ball.is_awake():
			continue
		ball.still += seconds
		var here := to_local(ball.global_position)
		var lost := not LOW.has_point(here) or here.y > 2.2
		if lost and ball.still > (8.0 if LOW.has_point(here) or HIGH.has_point(here) else 45.0) and not is_seen(ball.global_position) \
				and ball.global_position.distance_to(player.global_position) > 5.0:
			remove(ball) # A lost ball goes back to the rack.
			if rack != null:
				rack.put_back()
			break


## H-O-R-S-E

func _set_mark(at: Vector3) -> void:
	mark = at
	_ring.visible = at.is_finite()
	if at.is_finite():
		_ring.global_position = Vector3(at.x, global_position.y + 0.02, at.z)


func _horse_judged(by: String, made: bool) -> void:
	if by == "you" and not _visitor_turn:
		if mark.is_finite(): # Matching VISITOR's shot.
			_set_mark(Vector3.INF)
			if not made:
				_letter(0)
			else:
				_say("Matched. Your shot.")
		elif made:
			_visitor_goes(false)
			_say("VISITOR has to match it.")
		else:
			_visitor_goes(true)
	elif by == "visitor":
		_visitor_turn = false
		var setting := _visitor_sets
		if setting and made:
			_set_mark(_spot_in_world(_visitor_spot))
			_say("VISITOR made it. Shoot from the circle on the floor.")
		elif not setting and not made:
			_letter(1)
		else:
			_say("VISITOR %s. Your shot." % ("matched it" if made else "missed"))
	show_score()


func _letter(whose: int) -> void:
	letters[whose] += 1
	sound("gym_court_letter", Vector3(5.0, 5.0, -1.8), -2.0)
	var word := LETTERS.left(letters[whose])
	if letters[whose] >= LETTERS.length():
		horn()
		_say("VISITOR has all five letters. You win.")
		letters = [0, 0]
	else:
		_say("%s has %s. Your shot." % [["HOME", "VISITOR"][whose], "-".join(word.split(""))])


func _visitor_goes(sets: bool) -> void:
	_visitor_turn = true
	_visitor_sets = sets
	_visitor_wait = 0.0
	_visitor_ball = null
	_visitor_spot = SPOTS[randi() % SPOTS.size()]
	set_physics_process(true)


func _spot_in_world(spot: Vector2) -> Vector3:
	var hoop := _visitor_hoop()
	return hoop.in_world(Vector3(spot.x, -hoop.height, spot.y))


## The basket the player has their back to, or the farther one.
func _visitor_hoop() -> GymHoop:
	return hoops[0] if hoops.size() < 2 or not is_seen(hoops[0].rim()) or is_seen(hoops[1].rim()) else hoops[1]


## VISITOR shoots from out of view if it can, and after a few seconds from anywhere.
func _visitor(delta: float) -> void:
	_visitor_wait += delta
	if _visitor_ball != null:
		if _visitor_wait > 9.0 or not is_instance_valid(_visitor_ball):
			_horse_judged("visitor", false)
		return
	if _visitor_wait < 1.6:
		return
	var at := _spot_in_world(_visitor_spot) + Vector3.UP * 2.0
	if _visitor_wait < 4.0 and (is_seen(at) or player.global_position.distance_to(at) < 3.0):
		return
	var hoop := _visitor_hoop()
	var ball: GymBall = null
	for other: GymBall in balls:
		if not other.is_awake() and not is_seen(other.global_position):
			ball = other
			break
	if ball == null:
		if rack != null:
			rack.lend()
		ball = _new_ball()
	# VISITOR never sets the shot that would end the game.
	var makes := randf() < (0.62 if _visitor_sets else 0.5) and not (_visitor_sets and letters[0] >= LETTERS.length() - 1)
	var velocity := GymShot.velocity_to(at, hoop.rim())
	ball.throw(at, velocity if makes else velocity * 1.055, GymShot.backspin(velocity), "visitor", _spot_in_world(_visitor_spot))
	_visitor_ball = ball
	_visitor_wait = 2.0


## Saving

func capture() -> Variant:
	var laid := []
	for ball: GymBall in balls:
		var at := to_local(ball.global_position)
		if LOW.has_point(at) and at.y < 0.5:
			laid.append([snappedf(at.x, 0.01), snappedf(at.z, 0.01), ball.air])
	return {"balls": laid, "mode": mode, "home": home, "visitor": visitor, "period": period, "clock": clock}


func restore(state: Variant) -> void:
	_restored = state
	mode = clampi(int(state.mode), 0, Mode.size() - 1) as Mode
	home = int(state.home)
	visitor = int(state.visitor)
	period = int(state.period)
	clock = float(state.clock)


