class_name B14Ferry
extends FinaleAct
## The crossing of the Styx. The player lights the two baskets on the tower, a third fire answers
## from the city, and a boat comes out of the mist. It comes only while somebody stands still at the end of the
## jetty, and lies still when they walk about. Then Phlegyas takes them over.
##
## The boat's way is a loop that touches both landings with its side, so it only ever goes forward: the west half
## leads to the near shore and the east half to the city.

enum { DARK, ANSWERING, COMING, MOORED, STEPPING, CROSSING, LANDING }

const LANDINGS: Array[Vector3] = [Vector3(4.0, 0.62, 7.45), Vector3(0.0, 0.6, -67.0)] ## Where somebody stands who comes off the boat.
const FACING: Array[float] = [PI, 0.0]
const FAR_OFF := 0.24 ## How far along the way back the boat is first seen.
const WAITING := 30.0 ## Seconds of standing still that bring it.
const CROSS := 36.0
const HERE := Vector3(1.75, 0, 5.0) ## Half the size of the place to wait in, about LANDINGS[0] and inland.
const DECK := 0.05
const STAND := Vector3(0, 0, -0.3)
const TOWER := Vector2(-9.0, 19.0)
const CORE := 3.6
const STAIR := 5.4
const TOP := 8.0
const START := 95.0
const SPAN := 330.0
const STEPS := 42
const STILL := 0.25 # Meters a second.
const RISES_AT := 0.40 # Of the way over, where somebody takes hold of the boat.
const LETS_GO_AT := 0.62

var state := DARK
var lit := 0
## Seconds that the player has stood still.
var waited := 0.0

var _marsh: B14Marsh
var _lengths := PackedFloat32Array()
var _over := 0.0 # Meters along the loop. 0 is the near landing.
var _city := 0.0 # Where the far one is.
var _speed := 0.0
var _side := 0 # Which landing the boat lies at.
var _wake := 0.0
var _boat: Node3D
var _rower: Node3D
var _oar: Node3D
var _lantern: Node3D
var _board: Interactable
var _solid: CollisionShape3D
var _fires: Array[Interactable] = []
var _grip: Node3D
var _gripped := 0 # 0 not yet, 1 holds on, 2 left behind.
var _time := 0.0
var _heel := 0.0
var _stroke := 0.0
var _dry := Vector3.INF
var _dry_since := 0.0
var _was := 0.0
var _now := 0.0
var _arms: Array[Node3D] = []
var _water: AudioStreamPlayer3D
var _fire: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D


func focus() -> Vector3:
	match state:
		DARK:
			if player_at().y < TOP - 1.0:
				return to_global(Vector3(TOWER.x, 5.0, TOWER.y))
			return _fires[1 if not _fires[0].enabled else 0].global_position
		ANSWERING:
			return to_global(B14Marsh.BEACON)
		COMING:
			var at := player_at()
			return _boat.global_position + Vector3.UP if _is_here(at) else to_global(LANDINGS[0] + Vector3.UP)
		MOORED:
			return _board.global_position
	return to_global(LANDINGS[1] + Vector3(0, 1.5, -6))


func _build() -> void:
	_marsh = B14Marsh.of(self)
	_measure()
	_climb()
	for i: int in 2:
		var basket := B14Marsh.BASKETS[i]
		_fires.append(handle("Light the fire", Vector3(0.75, 0.9, 0.75), basket - Vector3.UP * 0.15, func(_player: Player) -> void: _light(i)))
		var post := CollisionShape3D.new()
		var round_ := CylinderShape3D.new()
		round_.radius = 0.3
		round_.height = 1.5
		post.shape = round_
		post.position = basket - Vector3.UP * 0.7
		add_child(post)
	_build_boat()
	var worn := _marsh.stone(Color("#262622"), Vector3(0.35, 0.8, 0.7))
	worn.set_shader_parameter(&"dirty", 0.0)
	worn.set_shader_parameter(&"slimy", 0.0)
	_marsh.carved("b14_slab", worn, Vector3(4.0, 0.55, 7.35), 0.0, false)
	for spot: Vector3 in [Vector3(1.9, 0, 4.2), Vector3(6.9, 0, 3.4), Vector3(4.9, 0, 1.4), Vector3(0.2, 0, 6.6), Vector3(8.4, 0, 6.9), Vector3(2.8, 0, -1.8)]:
		var arm := _marsh.person("b14_arm", _wet(Color("#66685a")), spot - Vector3.UP, spot.x * 2.0, 1.12)
		_marsh.follow(arm)
		_arms.append(arm)
	_water = loop("loop_b14_marsh", Vector3(2, 0.3, -6), -9.0, 90.0)
	_fire = loop("loop_fire", B14Marsh.BETWEEN, -60.0, 34.0)
	_roar = loop("loop_b14_city", Vector3(0, 9, -78), -8.0, 120.0)
	for speaker: AudioStreamPlayer3D in [_water, _roar]:
		speaker.play()
	_over = _city + (_length() - _city) * FAR_OFF
	_place_boat(_over)
	_board.enabled = false


func _show_done() -> void:
	lit = 2
	for fire: Interactable in _fires:
		_put_away(fire)
	_marsh.burn(B14Marsh.TOWER, 1.0)
	_marsh.burn(B14Marsh.ANSWER, 1.0)
	_marsh.kindled = 1.0
	_marsh.parted = 1.0
	_fire.volume_db = -10.0
	_fire.play()
	_gripped = 2
	_grip.position = Vector3(18.6, -0.45, -31.5)
	_grip.rotation.y = -1.2
	_moor(0)


## 0 to 1, how near the boat that is coming has got.
func nearness() -> float:
	var from := _city + (_length() - _city) * FAR_OFF
	return clampf((_over - from) / (_length() - from), 0.0, 1.0) if state == COMING else 1.0 if state >= MOORED else 0.0


## Goes to a moment of the act, for pictures.
func show_at(moment: String, share := 0.5) -> void:
	if moment != "dark":
		lit = 2
		_marsh.burn(B14Marsh.TOWER, 1.0)
	if moment == "dark" or moment == "lit":
		return
	_marsh.burn(B14Marsh.ANSWER, 1.0)
	if moment == "coming":
		state = COMING
		_over = lerpf(_city + (_length() - _city) * FAR_OFF, _length(), share)
		_speed = 2.2
		_marsh.calm = share
		_marsh.parted = share
	elif moment == "crossing":
		_side = 0
		state = CROSSING
		_over = _city * share
		_speed = 2.0
		_marsh.parted = 1.0
		_marsh.calm = 0.5
		_place_boat(_over)
		_gripped = 1 if share > RISES_AT and share < LETS_GO_AT else 0
		if _gripped == 1:
			_grip.position = _held_at()
			_grip.rotation.y = _boat.rotation.y + PI / 2.0
			_heel = 0.085
	_was = _over
	_now = _over
	set_physics_process(false)


func _measure() -> void:
	var gone := 0.0
	var way := _marsh.way
	for i: int in way.size():
		_lengths.append(gone)
		gone += way[i].distance_to(way[(i + 1) % way.size()])
	_lengths.append(gone)
	_city = _lengths[way.size() / 2]


func _length() -> float:
	return _lengths[_lengths.size() - 1]


## A place on the loop.
func _along(far: float) -> Vector2:
	var at := fposmod(far, _length())
	var i := clampi(_lengths.bsearch(at, false) - 1, 0, _marsh.way.size() - 1)
	return _marsh.way[i].lerp(_marsh.way[(i + 1) % _marsh.way.size()], (at - _lengths[i]) / maxf(_lengths[i + 1] - _lengths[i], 0.001))


func _heading(far: float) -> Vector2:
	return (_along(far + 0.9) - _along(far - 0.9)).normalized()


func _wet(color: Color) -> ShaderMaterial:
	return _marsh.stone(color, Vector3(1, 1, 0.7))


## The steps of the tower are too rough to walk on, so there is a ramp over them.
func _climb() -> void:
	var points := PackedVector3Array()
	var count := 66
	var rows: Array[Array] = []
	for i: int in count + 1:
		var share := float(i) / count
		var a := deg_to_rad(START + SPAN * share)
		var high := minf(TOP * share * 1.1 + TOP / STEPS * 0.8, TOP + 0.05)
		rows.append([Vector3(TOWER.x + cos(a) * (CORE - 0.5), high, TOWER.y + sin(a) * (CORE - 0.5)), Vector3(TOWER.x + cos(a) * (STAIR - 0.05), high, TOWER.y + sin(a) * (STAIR - 0.05))])
	for i: int in count:
		for corner: Vector3 in [rows[i][0], rows[i][1], rows[i + 1][1], rows[i][0], rows[i + 1][1], rows[i + 1][0]] as Array[Vector3]:
			points.append(corner)
	var ramp := ConcavePolygonShape3D.new()
	ramp.backface_collision = true
	ramp.set_faces(points)
	var solid := CollisionShape3D.new()
	solid.shape = ramp
	add_child(solid)


func _build_boat() -> void:
	_boat = pivot(Vector3.ZERO)
	var oak := _wet(Color("#2c2822"))
	oak.set_shader_parameter(&"wood", 1.0)
	oak.set_shader_parameter(&"dirty", 0.0)
	oak.set_shader_parameter(&"slimy", 0.22)
	oak.set_shader_parameter(&"afloat", 1.0)
	oak.set_shader_parameter(&"clipped", 0.0) # Its bottom is a little under the water, and no water stands in it.
	_marsh.add_carved("b14_boat", oak, _boat)
	var skin := _wet(Color("#292823"))
	skin.set_shader_parameter(&"afloat", 1.0)
	skin.set_shader_parameter(&"slimy", 1.9)
	skin.set_shader_parameter(&"dirty", 0.4)
	skin.set_shader_parameter(&"seen", Vector3(1, 0.5, 0.6))
	_rower = pivot(Vector3(0, 0.24, -2.05), _boat)
	var body := FinaleFigures.one("b14_phlegyas", skin)
	body.scale = Vector3.ONE * 1.12
	_rower.add_child(body)
	_oar = pivot(Vector3.ZERO, _boat)
	var wood := _wet(Color("#3a342a"))
	wood.set_shader_parameter(&"wood", 1.0)
	wood.set_shader_parameter(&"dirty", 0.0)
	wood.set_shader_parameter(&"afloat", 1.0)
	wood.set_shader_parameter(&"clipped", 0.0)
	_marsh.add_carved("b14_oar", wood, _oar)
	_lantern = pivot(Vector3(0, 1.80, 3.36), _boat)
	_marsh.add_carved("b14_lantern", _marsh.iron(), _lantern)
	_marsh.add_flame(B14Marsh.LAMP, _lantern, Vector3(0, -0.5, 0), 0.27, 2.0)
	_marsh.burn(B14Marsh.LAMP, 0.0)
	_marsh.follow(_boat)
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.7, 2.0, 6.0)
	_solid.shape = shape
	_solid.disabled = true
	add_child(_solid)
	_board = handle("Step into the boat", Vector3(2.6, 2.3, 6.2), Vector3.ZERO, func(_player: Player) -> void: _step_in())
	_grip = _marsh.person("b14_grip", _wet(Color("#47463a")), Vector3(0, -3, -20), 0.0, 1.1)
	_marsh.follow(_grip)


func _put_away(one: Interactable) -> void:
	one.enabled = false
	one.collision_layer = 0


func _light(which: int) -> void:
	if not _fires[which].enabled:
		return
	_put_away(_fires[which])
	lit += 1
	sound("penthouse_fire_light", B14Marsh.BASKETS[which], 0.0, 0.8)
	if not _fire.playing:
		_fire.play()
	var from := _marsh.light_of(B14Marsh.TOWER)
	var tween := create_tween().set_parallel()
	if lit == 1: # Only this one is seen to burn.
		_marsh.show_basket(1 - which, false)
	else:
		_marsh.show_basket(which, true)
	tween.tween_method(func(t: float) -> void: _marsh.burn(B14Marsh.TOWER, t), from, 0.6 if lit == 1 else 1.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_fire, "volume_db", -13.0 if lit == 1 else -9.0, 1.2)
	if lit == 2:
		_answer()


func _answer() -> void:
	state = ANSWERING
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	sound("b14_answer", Vector3(5, 14, -30), 0.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _marsh.burn(B14Marsh.ANSWER, t), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	state = COMING


func _is_here(at: Vector3) -> bool:
	return absf(at.x - LANDINGS[0].x) < HERE.x and at.z > LANDINGS[0].z - 1.2 and at.z < LANDINGS[0].z + HERE.z and at.y > 0.2 and at.y < 1.8


func _is_still() -> bool:
	var who := player()
	return Vector2(who.velocity.x, who.velocity.z).length() < STILL


func _physics_process(delta: float) -> void:
	_was = _now
	_time += delta
	var at := player_at()
	match state:
		COMING:
			_come(delta, at)
		CROSSING:
			_cross(delta)
		MOORED:
			_speed = move_toward(_speed, 0.0, delta)
			var side := 0 if at.z > -30.0 else 1
			if is_done() and side != _side: # Whoever is there, the boat is on their side.
				_moor(side)
			_marsh.calm = move_toward(_marsh.calm, 1.0 if _is_here(at) and _is_still() else 0.0, delta / (4.0 if _is_still() else 1.6))
	_now = _over
	if state not in [STEPPING, CROSSING, LANDING]:
		_keep_dry(at, delta)


func _come(delta: float, at: Vector3) -> void:
	var still := _is_here(at) and _is_still()
	var from := _city + (_length() - _city) * FAR_OFF
	var usual := (_length() - from) / WAITING
	var left := _length() - _over
	var wanted := 0.0
	if still:
		waited += delta
		wanted = minf(usual * 1.12, maxf(left * 0.8, 0.12))
	_speed = move_toward(_speed, wanted, delta * (1.1 if still else 2.6))
	_over = minf(_over + _speed * delta, _length())
	_marsh.calm = move_toward(_marsh.calm, 1.0 if still else 0.0, delta / (9.0 if still else 1.4))
	_marsh.parted = move_toward(_marsh.parted, 1.0 if still else minf(_marsh.parted, 0.25), delta / (12.0 if still else 3.0))
	if left < 0.05:
		_moor(0)
		sound("b10_board", _boat.position, -4.0, 0.85)
		_marsh.ring(_boat.position, 1.0)


func _moor(side: int) -> void:
	state = MOORED
	_side = side
	_over = 0.0 if side == 0 else _city
	_was = _over
	_now = _over
	_speed = 0.0
	_place_boat(_over)
	_solid.position = _boat.position + Vector3.UP * 0.5
	_solid.rotation = Vector3(0, _boat.rotation.y, 0)
	_solid.disabled = false
	_board.position = _boat.position + Vector3(0, 0.6, 0) # Larger than the solid boat, or that would hide it.
	_board.rotation = _solid.rotation
	_board.enabled = true


func _place_boat(far: float) -> void:
	var at := _along(far)
	var ahead := _heading(far)
	_boat.position = Vector3(at.x, 0, at.y)
	_boat.rotation = Vector3(0, atan2(ahead.x, ahead.y), 0)


func _aboard(at: Vector3) -> Vector3:
	return _boat.position + Basis(Vector3.UP, _boat.rotation.y) * at


func _step_in() -> void:
	if state != MOORED:
		return
	state = STEPPING
	_board.enabled = false
	_solid.disabled = true
	var who := player()
	who.frozen = true
	who.gravity = 0.0
	await _carry(who, [_aboard(STAND + Vector3.UP * DECK)], _boat.rotation.y + PI)
	sound("b10_board", _boat.position, -4.0)
	_marsh.ring(_boat.position, 1.3)
	state = CROSSING


## Moves the player along some places, turning them the way they go.
func _carry(who: Player, places: Array[Vector3], facing: float) -> void:
	var from := to_local(who.global_position)
	var turn := who.yaw
	var tilt := who.pitch
	for i: int in places.size():
		var to := places[i]
		var steps := ceili(maxf(from.distance_to(to) / 1.6, 0.4) * Engine.physics_ticks_per_second)
		for step: int in steps:
			var t := smoothstep(0.0, 1.0, (step + 1.0) / steps)
			who.velocity = Vector3.ZERO
			who.global_position = to_global(from.lerp(to, t) + Vector3.UP * 0.3 * sin(t * PI))
			who.yaw = lerp_angle(turn, facing, (i + t) / places.size())
			who.pitch = lerpf(tilt, 0.02, (i + t) / places.size())
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		from = to


func _cross(delta: float) -> void:
	var begins := 0.0 if _side == 0 else _city
	var whole := _city if _side == 0 else _length() - _city
	var gone := (_over - begins) / whole
	var left := whole - (_over - begins)
	var wanted := minf(whole / (CROSS - 5.0), maxf(left * 0.55, 0.12))
	if _gripped == 1: # He weighs it down.
		wanted *= 0.62
	_speed = move_toward(_speed, wanted, delta * 0.75)
	var before := _boat.rotation.y
	_over = minf(_over + _speed * delta, begins + whole)
	_place_boat(_over)
	var who := player()
	who.velocity = Vector3.ZERO
	who.global_position = to_global(_aboard(STAND + Vector3.UP * (DECK + _bob())))
	who.yaw += angle_difference(before, _boat.rotation.y)
	_marsh.calm = move_toward(_marsh.calm, 0.55, delta / 4.0)
	_marsh.parted = move_toward(_marsh.parted, 1.0, delta / 6.0)
	if _side == 0:
		_be_gripped(gone, delta)
	_heel = move_toward(_heel, 0.085 if _gripped == 1 else 0.0, delta * 0.09)
	if left < 0.05:
		_land()


func _held_at() -> Vector3:
	return _boat.position + Basis(Vector3.UP, _boat.rotation.y) * Vector3(-1.45, 0.0, 0.85)


## "Then stretched he both his hands unto the boat."
func _be_gripped(gone: float, delta: float) -> void:
	if _gripped == 0 and gone > RISES_AT and not is_done():
		_gripped = 1
		_grip.position = _held_at() - Vector3.UP * 1.3
		sound("b14_rise", _held_at(), 0.0)
		_marsh.ring(_held_at(), 1.6)
	if _gripped == 1:
		var there := _held_at()
		there.y = move_toward(_grip.position.y, 0.03, delta * 1.5)
		_grip.position = there
		_grip.rotation.y = _boat.rotation.y + PI / 2.0
		if gone > LETS_GO_AT:
			_gripped = 2
			sound("b14_sink", there, 0.0)
			_marsh.ring(there, 1.5)
			create_tween().tween_property(_grip, "position:y", -0.45, 2.6).set_trans(Tween.TRANS_SINE)


func _land() -> void:
	state = LANDING
	var side := 1 - _side
	var who := player()
	sound("b10_board", _boat.position, -2.0, 0.8)
	_marsh.ring(_boat.position, 1.2)
	await get_tree().create_timer(0.6).timeout
	await _carry(who, [LANDINGS[side] + Vector3.UP * 0.05], FACING[side] + (PI if side == 0 else 0.0))
	who.gravity = Player.GRAVITY
	who.frozen = false
	_moor(side)
	if side == 1 and not is_done():
		_open_city()
	else:
		_dry = LANDINGS[side]


## The city takes notice: its fires rise, and the gate opens.
func _open_city() -> void:
	_dry = LANDINGS[1]
	finish()
	sound("b14_kindle", Vector3(0, 7, -76), 3.0)
	player().rumble = 0.012
	var tween := create_tween()
	tween.tween_property(_marsh, "kindled", 1.35, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_marsh, "kindled", 1.0, 2.4)
	tween.parallel().tween_property(player(), "rumble", 0.0, 1.5)


## Whoever wades out sinks, and stands where the ground last bore them.
func _keep_dry(at: Vector3, delta: float) -> void:
	if at.y > 0.12 and player().is_on_floor():
		_dry_since += delta
		if _dry_since > 0.4:
			_dry_since = 0.0
			_dry = at
	if at.y < -0.42:
		var back := _dry if _dry != Vector3.INF else LANDINGS[0]
		if at.y > -3.0:
			_marsh.ring(Vector3(at.x, 0, at.z), 1.4)
			sound("b14_sink", Vector3(at.x, 0, at.z), -4.0)
		if at.y < -3.0 or at.distance_to(back) > 9.0: # Far from any ground.
			back = LANDINGS[0 if at.z > -30.0 else 1]
		player().velocity = Vector3.ZERO
		player().place(to_global(back + Vector3.UP * 0.1), player().yaw)


func _bob() -> float:
	return sin(_time * 0.9) * 0.018 + sin(_time * 1.37 + 1.0) * 0.010


func _process(delta: float) -> void:
	_place_boat(lerpf(_was, _now, Engine.get_physics_interpolation_fraction()))
	var moving := clampf(_speed / 2.2, 0.0, 1.0)
	_wake = move_toward(_wake, moving, delta * (0.8 if moving > _wake else 0.4))
	_boat.position.y = _bob()
	_boat.visible = state >= COMING
	_boat.rotation.x = 0.008 * sin(_time * 0.8)
	_boat.rotation.z = 0.022 * sin(_time * 0.72) + 0.012 * sin(_time * 1.21) + _heel
	# He pulls while the boat goes, and leans on the oar while it doesn't.
	_stroke += delta * moving * 1.9
	var pull := sin(_stroke)
	_rower.rotation.x = 0.07 + 0.09 * pull
	var grip := Vector3(0.0, 1.46 - 0.05 * pull, -1.22 + 0.12 * pull)
	var fork := Vector3(0.9, 0.70 + 0.02 * cos(_stroke), -1.28 + 0.02 * pull)
	fork.y += 0.10 * maxf(cos(_stroke), 0.0) * moving
	_oar.transform = Transform3D(Basis.looking_at(grip - fork, Vector3.UP), grip + (grip - fork).normalized() * 0.2)
	_lantern.rotation = Vector3(-_boat.rotation.x + 0.05 * sin(_time * 1.9) * (0.3 + moving), 0, -_boat.rotation.z + 0.06 * sin(_time * 1.6) * (0.3 + moving))
	var ahead := _heading(_over)
	_marsh.boat(_boat.position, ahead, _wake)
	_marsh.carry_lamp(_boat.transform * (_lantern.position + Vector3.DOWN * 0.4))
	# Its lamp says whether it comes: bright while it does.
	var bright := 0.0 if state == DARK or state == ANSWERING else 1.0
	if state == COMING:
		bright = 0.24 + 0.86 * moving
	_marsh.burn(B14Marsh.LAMP, move_toward(_marsh.light_of(B14Marsh.LAMP), bright, delta * 0.9))
	_boat.visible = state != DARK and state != ANSWERING
	for i: int in _arms.size():
		var turn := 0.35 + 0.1 * i
		var up := smoothstep(turn, turn + 0.22, _marsh.calm) * (1.0 if state in [COMING, MOORED] else 0.0)
		var arm := _arms[i]
		arm.position.y = move_toward(arm.position.y, lerpf(-0.55, 0.05 + 0.05 * sin(_time * 0.5 + i), up), delta * 0.28)
		arm.visible = arm.position.y > -0.5
