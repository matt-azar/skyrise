class_name PierThrowingBottles
extends PierThrowingGame
## Milk bottles: three balls, and six bottles to clear off a table. They are real bodies, and one on
## the bottom row is full of lead. A tin hood comes down to stack them again.

const LAYER := 1 << 9
const TABLE := Vector3(0, 1.0, -2.05)
const GAP := 0.09
const TALL := 0.226
const BALL := 0.038
const HAND := Vector3(0.19, -0.155, -0.52)
const PIT := 0.93 # Anything lower has left the table.
const HOOD_UP := 2.02
const ROOF := 2.97
const LINK := 0.032
const TICKETS: Array[int] = [1, 1, 2, 3, 4, 6, 10]
const OUTLINE: Array[Vector2] = [
	Vector2(0, 0), Vector2(0.039, 0), Vector2(0.042, 0.004), Vector2(0.042, 0.118), Vector2(0.038, 0.142), Vector2(0.027, 0.17),
	Vector2(0.0225, 0.188), Vector2(0.0225, 0.212), Vector2(0.026, 0.215), Vector2(0.026, 0.224), Vector2(0.024, 0.226), Vector2(0, 0.226),
]

enum {READY, FLYING, STACKING}

var bottles: Array[RigidBody3D] = []
var balls_left := 3
var heavy := 1

var _state := READY
var _drawn := -1.0 # Seconds the arm has been back, or -1.
var _fling := -1.0
var _wait := 0.0
var _awake := false
var _fine := false
var _knock_at := 0
var _light: Mesh
var _lead: Mesh
var _ball: RigidBody3D
var _hand: Node3D
var _ball_in_hand: MeshInstance3D
var _spare: Array[MeshInstance3D] = []
var _hood: Node3D
var _chain: MultiMeshInstance3D


func _ready() -> void:
	set_up("milk_bottles", "Throw at the bottles", "Mouse  Aim      [A] [D]  Lean      Hold [Space] or click  Draw back, let go when the circle closes      [Esc]  Stop",
			Vector3(1.8, 1.0, 0.4), Vector3(0, 1.46, -0.2), Vector3(0, 1.6, 0.55), Vector3(0, 1.2, -2.05), 47.0)
	_build_walls()
	_light = _bottle_mesh(false)
	_lead = _bottle_mesh(true)
	for i: int in 6:
		bottles.append(_bottle())
	var ball_mesh := _ball_mesh()
	_ball = RigidBody3D.new()
	_ball.mass = 0.2
	_ball.continuous_cd = true
	_ball.collision_layer = LAYER
	_ball.collision_mask = LAYER
	_ball.physics_material_override = _surface(0.6, 0.25)
	var round_shape := SphereShape3D.new()
	round_shape.radius = BALL
	var shape := CollisionShape3D.new()
	shape.shape = round_shape
	_ball.add_child(shape)
	part(ball_mesh, Vector3.ZERO, _ball)
	_ball.contact_monitor = true
	_ball.max_contacts_reported = 2
	_ball.body_entered.connect(_ball_hit)
	add_child(_ball)
	_put_away_ball()
	_hand = pivot(HAND, post.view)
	part(glove(), Vector3.ZERO, _hand)
	_ball_in_hand = part(ball_mesh, Vector3(0, 0.005, -0.012), _hand)
	_hand.hide()
	for i: int in 3:
		_spare.append(part(ball_mesh, Vector3(0.47 + i * 0.13, 0.962 + BALL, -0.17)))
	_build_hood()
	stack()
	slate(Vector3(-0.24, 1.035, -0.262), Vector3(-18, 0, 0))


func _exit_tree() -> void:
	_coarse()


## Stands all six up again, the leaden one somewhere on the bottom row.
func stack() -> void:
	heavy = randi() % 3
	for i: int in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var place := i - [0, 3, 5][row] as int
		var bottle := bottles[i]
		bottle.freeze = true
		bottle.show()
		bottle.transform = Transform3D(Basis(Vector3.UP, randf() * TAU), TABLE + Vector3((place - (2 - row) / 2.0) * GAP, row * TALL, 0))
		var is_heavy := i == heavy
		bottle.mass = 2.4 if is_heavy else 0.3
		bottle.center_of_mass = Vector3.UP * (0.035 if is_heavy else 0.095)
		(bottle.get_child(0) as MeshInstance3D).mesh = _lead if is_heavy else _light


## How many bottles are off the table.
func down() -> int:
	return bottles.filter(func(bottle: RigidBody3D) -> bool: return bottle.position.y < PIT).size()


## Throws a ball at a point, from the prop's origin. `power` is 1 for a good arm.
func throw_at(to: Vector3, power := 1.0) -> void:
	if balls_left <= 0 or _state != READY:
		return
	balls_left -= 1
	_state = FLYING
	_wait = 0.0
	if not _fine:
		_fine = true
		BowlingPlay.fine()
	var from := to_local(post.view.to_global(Vector3(0.13, -0.05, -0.62)))
	_ball.freeze = false
	_ball.show()
	_ball.global_position = to_global(from)
	_ball.linear_velocity = global_basis * (toss(from, to, 0.3) * lerpf(0.62, 1.0, power))
	_ball.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), 0)
	sound("pier_throwing_whoosh", from, -8.0, randf_range(0.95, 1.1))
	set_process(true)
	_show_balls()


func _start() -> void:
	_hand.show()
	_mark.show()
	_drawn = -1.0
	_fling = -1.0
	_show_balls()


func _stop() -> void:
	_hand.hide()
	_drawn = -1.0
	_fling = -1.0
	if _state == READY and balls_left < 3: # Walked off halfway: what is down still counts.
		_end_round()


func _press() -> void:
	if _state == READY and balls_left > 0 and _fling < 0.0:
		_drawn = 0.0
	elif _state == FLYING and _wait > 0.9 and _ball.position.y < PIT: # No need to watch it roll.
		_wait = 9.0


func _let_go() -> void:
	if _drawn >= 0.0 and _fling < 0.0:
		_fling = 0.0


func _is_busy() -> bool:
	return _state != READY


func _tick(delta: float) -> void:
	_move_hand(delta)
	if _state == STACKING:
		_show_chain()
	if _state == FLYING:
		_wait += delta
		if not _awake and _ball.position.z < TABLE.z + 0.55:
			_wake(true)
		if _wait > 0.7 and _is_still() or _wait > 4.5:
			_after_ball()


func _move_hand(delta: float) -> void:
	if not post.in_use():
		return
	var power := 0.0
	if _drawn >= 0.0:
		if _fling < 0.0:
			_drawn += delta
		power = strength(_drawn)
	_show_mark(power, 0.55 if _state == READY else 0.0)
	var back := minf(power, 1.1)
	var place := HAND + Vector3(0.015 * back, 0.1 * back, 0.13 * back)
	var turn := Vector3(0.9 * back, 0, -0.25 * back)
	if power > 1.0:
		place += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (power - 1.0) * 0.02
	if _fling >= 0.0:
		_fling += delta / 0.3
		var go := clampf(_fling * 2.4, 0.0, 1.0)
		place = place.lerp(Vector3(0.1, -0.03, -0.7), ease(go, 0.6))
		turn = turn.lerp(Vector3(-1.0, 0, 0.1), go)
		if _state == READY and go >= 0.75 and _ball_in_hand.visible:
			_ball_in_hand.hide()
			var miss := Vector2(randfn(0, 0.012), randfn(0, 0.012))
			throw_at(aimed_at(Plane(Vector3.BACK, TABLE.z)) + Vector3(miss.x, miss.y, 0), power)
		if _fling >= 1.0:
			_fling = -1.0
			_drawn = -1.0
	elif _state != READY or balls_left == 0:
		place += Vector3(0, -0.3, 0.1)
	_hand.position = _hand.position.lerp(place, 1.0 - exp(-(40.0 if _fling >= 0.0 else 14.0) * delta))
	_hand.rotation = _hand.rotation.lerp(turn, 1.0 - exp(-(40.0 if _fling >= 0.0 else 14.0) * delta))


func _wake(now: bool) -> void:
	_awake = now
	for bottle: RigidBody3D in bottles:
		if now and bottle.visible:
			bottle.freeze = false
		elif not now:
			bottle.freeze = true
			bottle.visible = bottle.position.y > PIT


func _is_still() -> bool:
	if _ball.position.y > PIT and _ball.linear_velocity.length() > 0.15:
		return false
	for bottle: RigidBody3D in bottles:
		if bottle.visible and bottle.position.y > 0.3 and (bottle.linear_velocity.length() > 0.04 or bottle.angular_velocity.length() > 0.3):
			return false
	return true


func _after_ball() -> void:
	_wake(false)
	_put_away_ball()
	_coarse()
	if balls_left == 0 or down() == 6:
		_end_round()
	else:
		_state = READY
		_show_balls()
		if not post.in_use():
			_end_round()


func _end_round() -> void:
	var fell := down()
	var tickets := TICKETS[fell]
	if fell == 6:
		tickets += [0, 2, 5][balls_left] as int
		sound("pier_bell", Vector3(0, 2.4, -0.5), -6.0)
	if post.in_use() or fell > 0:
		finish(fell, tickets)
	_state = STACKING
	set_process(true)
	sound("pier_throwing_hood", TABLE + Vector3.UP * 0.5, -4.0)
	var move := create_tween()
	move.tween_property(_hood, "position:y", TABLE.y, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move.tween_callback(stack)
	move.tween_interval(0.35)
	move.tween_callback(sound.bind("pier_throwing_chain", TABLE + Vector3.UP, -7.0))
	move.tween_property(_hood, "position:y", HOOD_UP, 0.8).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		balls_left = 3
		_state = READY
		_show_balls())


func _show_balls() -> void:
	var in_hand := 1 if post.in_use() and balls_left > 0 else 0
	_ball_in_hand.visible = in_hand > 0 and _state == READY
	for i: int in 3:
		_spare[i].visible = i < balls_left - in_hand


func _put_away_ball() -> void:
	_ball.freeze = true
	_ball.hide()
	_ball.position = Vector3(0, 0.3, -2.4)


func _coarse() -> void:
	if _fine:
		_fine = false
		BowlingPlay.coarse()


func _ball_hit(body: Node) -> void:
	if not body is RigidBody3D and _ball.linear_velocity.length() > 1.0 and Time.get_ticks_msec() > _knock_at:
		_knock_at = Time.get_ticks_msec() + 120
		sound("pier_throwing_canvas" if _ball.position.z < -2.5 else "pier_throwing_tick", _ball.position, -4.0)


func _bottle_hit(body: Node, bottle: RigidBody3D) -> void:
	var speed := bottle.linear_velocity.length()
	if speed < 0.5 or Time.get_ticks_msec() < _knock_at:
		return
	_knock_at = Time.get_ticks_msec() + 55
	var loud := clampf(-16.0 + speed * 3.5, -14.0, 0.0)
	if bottle == bottles[heavy] or body == bottles[heavy]:
		sound("pier_throwing_lead", bottle.position, loud)
	sound("pier_throwing_bottle_%d" % (randi() % 3), bottle.position, loud - 3.0, randf_range(0.92, 1.1))


# Building

static func _surface(friction: float, bounce: float) -> PhysicsMaterial:
	var made := PhysicsMaterial.new()
	made.friction = friction
	made.bounce = bounce
	return made


## Solid only to balls and bottles.
func _build_walls() -> void:
	var walls := StaticBody3D.new()
	walls.collision_layer = LAYER
	walls.collision_mask = 0
	walls.physics_material_override = _surface(0.5, 0.05)
	add_child(walls)
	Blocks.add_shape(walls, "Table", Vector3(0.54, 0.05, 0.3), TABLE + Vector3.DOWN * 0.025)
	Blocks.add_shape(walls, "Front", Vector3(2.3, 0.7, 0.08), Vector3(0, 0.32, -1.55))
	Blocks.add_shape(walls, "Cloth", Vector3(2.3, 3.0, 0.1), Vector3(0, 1.5, -2.85))
	Blocks.add_shape(walls, "West", Vector3(0.1, 3.0, 3.0), Vector3(-1.17, 1.5, -1.5))
	Blocks.add_shape(walls, "East", Vector3(0.1, 3.0, 3.0), Vector3(1.17, 1.5, -1.5))
	Blocks.add_shape(walls, "Floor", Vector3(2.3, 0.2, 3.0), Vector3(0, -0.09, -1.5))
	Blocks.add_shape(walls, "Counter", Vector3(2.3, 3.0, 0.1), Vector3(0, 1.5, 0.12))


static func _bottle_mesh(leaden: bool) -> ArrayMesh:
	var made := PierThrowingMesh.new()
	made.add(Shapes.lathe(PackedVector2Array(OUTLINE), null, 20), "#c4bba6")
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.0426, 0.07), Vector2(0.0426, 0.1)]), null, 20), "#9a4a3c")
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.0262, 0.215), Vector2(0.0262, 0.2245), Vector2(0.0, 0.2264)]), null, 20), "#5b7d78")
	if leaden:
		made.add(Shapes.lathe(PackedVector2Array([Vector2(0.0402, 0.0), Vector2(0.0427, 0.004), Vector2(0.0427, 0.016)]), null, 20), "#6f6f6c")
	for i: int in 5: # Dents, down to the metal
		var turn := i * 2.4 + (0.7 if leaden else 0.0)
		made.box(Vector3(0.012 + 0.004 * (i % 3), 0.007, 0.002), "#77736a", Vector3(sin(turn) * 0.0418, 0.02 + i * 0.022, cos(turn) * 0.0418), Vector3(0, rad_to_deg(turn), i * 31.0))
	return made.done(0.5, 0.15)


func _bottle() -> RigidBody3D:
	var bottle := RigidBody3D.new()
	bottle.collision_layer = LAYER
	bottle.collision_mask = LAYER
	bottle.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	bottle.freeze = true
	bottle.continuous_cd = true
	bottle.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	bottle.physics_material_override = _surface(0.35, 0.12)
	bottle.angular_damp = 0.6
	part(_light, Vector3.ZERO, bottle)
	for piece: Vector3 in [Vector3(0.042, 0.142, 0.071), Vector3(0.026, 0.09, 0.181)]: # Radius, height, middle
		var tin := CylinderShape3D.new()
		tin.radius = piece.x
		tin.height = piece.y
		tin.margin = 0.002
		var shape := CollisionShape3D.new()
		shape.shape = tin
		shape.position.y = piece.z
		bottle.add_child(shape)
	bottle.contact_monitor = true
	bottle.max_contacts_reported = 3
	bottle.body_entered.connect(_bottle_hit.bind(bottle))
	add_child(bottle)
	return bottle


static func _ball_mesh() -> ArrayMesh:
	var made := PierThrowingMesh.new()
	made.ball(Vector3.ONE * BALL * 2.0, "#b8ab8d", Vector3.ZERO, 18)
	for side: float in [-1.0, 1.0]: # Stitching
		var seam := PackedVector3Array()
		for i: int in 13:
			var turn := TAU * i / 12.0
			seam.append(Vector3(cos(turn) * 0.8, sin(turn) * 0.8, side * (0.45 + 0.25 * cos(turn * 2.0))).normalized() * (BALL - 0.0006))
		made.add(Shapes.tube(seam, 0.0014, null, 5), "#7f3a30")
	return made.done(0.9)


func _build_hood() -> void:
	_hood = pivot(Vector3(0, HOOD_UP, TABLE.z))
	var made := PierThrowingMesh.new()
	var side := PackedVector2Array([Vector2(0.315, 0.0), Vector2(0.322, 0.0), Vector2(0.322, 0.02), Vector2(0.305, 0.03), Vector2(0.29, 0.7), Vector2(0.05, 0.78), Vector2(0.03, 0.8), Vector2(0, 0.8)])
	made.add(Shapes.lathe(side, null, 28), "#47736e")
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.76), Vector2(0.05, 0.75), Vector2(0.285, 0.69), Vector2(0.3, 0.03), Vector2(0.315, 0.0)]), null, 28), "#2b2622") # Inside
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.3035, 0.16), Vector2(0.3005, 0.3)]), null, 28), "#c9bb99")
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.2985, 0.4), Vector2(0.2975, 0.44)]), null, 28), "#9a4a3c")
	for i: int in 9:
		var turn := i * 0.9 + 0.2
		made.box(Vector3(0.05 + 0.02 * (i % 3), 0.03 + 0.016 * (i % 2), 0.004), "#6d4a33", Vector3(sin(turn) * 0.302, 0.07 + 0.09 * (i % 7), cos(turn) * 0.302), Vector3(-1, rad_to_deg(turn), i * 13.0))
	var link := PierThrowingMesh.new().box(Vector3(0.012, 0.022, 0.004), "#4a4038").box(Vector3(0.004, 0.022, 0.012), "#4a4038", Vector3(0, 0.016, 0))
	_chain = PierThrowingMesh.many(_hood, link.done(0.7, 0.4), 38)
	for i: int in 38:
		_chain.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.81 + i * LINK, 0)))
	_chain.visibility_range_end = 14.0
	_show_chain()
	var tin := part(made.done(0.6, 0.2), Vector3.ZERO, _hood)
	tin.visibility_range_end = 16.0


## Only as many links as fit under the roof.
func _show_chain() -> void:
	_chain.multimesh.visible_instance_count = clampi(ceili((ROOF - _hood.position.y - 0.8) / LINK), 0, 38)
