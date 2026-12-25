class_name B16Ledge
extends FinaleAct
## The end of the desert. The dike goes on a little way over the abyss, and the way on is to step off.
## The fall is slow at first, and then Geryon comes up from below, takes the player on his back and flies
## down in wide circles, "the descent be little", to a shelf at the foot of the cliff.
##
## Whoever waits on the last stone for some time falls with it. Virgil holds out a cord, and thrown down
## it brings Geryon near, as in canto 16. Afterward he lies wherever the player is, above or below, and
## carries them either way. Falling over the edge anywhere ends on his back.

enum { WAITING, FALLING, FLYING, LANDING, GONE, RESTING }

const WAITS := 9.0 ## Seconds on the last stone before it goes.
const TILTS := 2.6
const FALLS := 3.6 ## Seconds before he is there.
const DROP := 15.0
const FAST := 14.5 ## Meters a second.
const SLOW := 2.4
const LAPS := 2.0
const WIDE := 33.0 # The circles, from the middle of the abyss.
const BERTH_TOP := Vector3(1.6, -1.35, -69.0) # Where his breast is as he lies beside the ledge, and beside the shelf.
const BERTH_LOW := Vector3(-6.0, -129.0, -78.9)
const STAND_TOP := Vector3(1.0, -0.25, -63.2)
const STAND_LOW := Vector3(-6.0, -127.9, -73.2)
const TIP := Vector3(0.95, -0.3, -66.35) # The hinge of the last stone.
const TURN_LIGHTS := Vector2(-14.0, -30.0) # Between these heights the river's light gives way to that from below.
const CLOUD := Vector2(-44.0, -74.0) ## The smoke he goes down through, and where it ends.
const WAYS: Array[Vector3] = [Vector3(1, 0.8, 18), Vector3(-2.2, 1.2, 1), Vector3(1, 1.0, -12), Vector3(1, 1.0, -36), Vector3(1, 0.8, -62)] # Where to turn on the way here.

var state := WAITING
var geryon: B16Geryon

var _time := 0.0 # In this state.
var _stood := 0.0
var _from: Vector3
var _began: Vector3 # The player's place as the fall began.
var _down := true
var _turned := 0.0 # Which way he flew a step ago.
var _look := Vector2.ZERO # Yaw and pitch that the fall gives, until the player looks for themselves.
var _looks := false
var _roll := 0.0
var _tip: AnimatableBody3D
var _tip_falls := -1.0
var _cord: Node3D
var _throw: Interactable
var _thrown := -1.0
var _climb: Interactable
var _rush: ShaderMaterial
var _wind: AudioStreamPlayer3D
var _lit := INF
var _fov := 0.0


func focus() -> Vector3:
	var at := player_at()
	if state == FALLING or state == FLYING:
		return to_global(at + Vector3.DOWN * 5.0)
	for way: Vector3 in WAYS:
		if at.z > way.z + 2.5:
			return to_global(way)
	return to_global(Vector3(1.0, -9.0, -71.0))


func _build() -> void:
	process_priority = 10 # After the player's own camera.
	geryon = B16Geryon.new()
	add_child(geryon)
	geryon.visible = false
	_lay_tip()
	_hold_cord()
	_climb = handle("Climb on his back", Vector3(2.6, 1.6, 2.6), BERTH_TOP, func(_player: Player) -> void: _mount())
	_climb.enabled = false
	_climb.collision_layer = 0
	_add_rush()
	_wind = loop("loop_b16_flight", Vector3.ZERO, -60.0, 60.0)


func _show_done() -> void:
	_tip.queue_free()
	_tip = null
	_cord.visible = false
	_throw.enabled = false
	state = RESTING
	geryon.visible = true
	_rest(true)


# The last stone, and the cord.

func _lay_tip() -> void:
	_tip = AnimatableBody3D.new()
	_tip.sync_to_physics = false
	_tip.position = TIP
	add_child(_tip)
	var paint: ShaderMaterial = FinaleGround.of(self).material_of("b16").duplicate()
	paint.set_shader_parameter(&"loose", true)
	paint.set_shader_parameter(&"hung", TIP)
	var stone := MeshInstance3D.new()
	stone.mesh = B16Plan.model("tip")
	stone.material_override = B16Scene.of(self).fire(paint)
	_tip.add_child(stone)
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.5, 0.5, 1.6)
	solid.shape = shape
	solid.position = Vector3(0, -0.25, -0.7)
	_tip.add_child(solid)


func _hold_cord() -> void:
	var guide: Array = (B16Plan.data().crowds as Dictionary).guide[0]
	var hand := Vector3(guide[0], guide[1], guide[2]) + Basis(Vector3.UP, deg_to_rad(guide[3])) * (Vector3(-0.239, 1.36, 0.62) * float(guide[4]))
	_cord = pivot(hand)
	_cord.rotation.y = deg_to_rad(guide[3])
	part(B16Plan.model("cord"), Vector3.ZERO, _cord).material_override = FinaleFigures.stone(Color("#a08a5e"), 0.9, 0.0, 0.0)
	_throw = handle("Throw the cord", Vector3(0.4, 0.8, 0.4), hand + Vector3.DOWN * 0.2, func(_player: Player) -> void: _throw_cord())


func _throw_cord() -> void:
	_throw.enabled = false
	_throw.collision_layer = 0
	_thrown = 0.0
	_from = _cord.position
	sound("b16_throw", _cord.position, -6.0)


func _fly_cord(delta: float) -> void:
	_thrown += delta
	if _cord.visible:
		_cord.position = _from + Vector3(-1.2, 2.6, -6.5) * minf(_thrown, 6.0) + Vector3.DOWN * 4.2 * _thrown * _thrown
		_cord.rotation += Vector3(3.1, 1.3, 2.2) * delta
		_cord.scale = Vector3.ONE * (1.0 + minf(_thrown, 1.0) * 1.6) # It uncoils.
		if _thrown > 4.0:
			_cord.visible = false
	if _thrown > 4.6 and state == WAITING and not geryon.visible: # Something answers: he circles far below.
		var points: Array[Vector3] = [Vector3(-46, -74, -128), Vector3(-34, -58, -104)]
		for i: int in 16:
			var a := PI + PI / 8.0 - i * PI / 5.0
			points.append(Vector3(cos(a) * 24.0, -46.0 + 5.0 * sin(i * 0.8) - (12.0 if i > 13 else 0.0), -94.0 + sin(a) * 15.0))
		points.append(Vector3(30, -90, -110))
		geryon.visible = true
		geryon.lie(B16Geryon.way_through(points), 26.0)
		geryon.speed = 9.5
		sound("b16_rise", Vector3(0, -20, -80), 0.0)


# The fall.

func _physics_process(delta: float) -> void:
	_time += delta
	var at := player_at()
	if _thrown >= 0.0:
		_fly_cord(delta)
	if _tip_falls >= 0.0 and _tip != null:
		_drop_tip(delta)
	match state:
		WAITING:
			if geryon.visible and geryon.left() < 1.0:
				geryon.visible = false
				geryon.speed = 0.0
			var on_tip := at.z < TIP.z + 0.1 and at.y > B16Plan.DIKE - 0.4 and player().is_on_floor()
			_stood = _stood + delta if on_tip else maxf(_stood - delta, 0.0)
			if _stood > WAITS and _tip_falls < 0.0:
				_tip_falls = 0.0
				sound("b16_crack", TIP, 0.0)
			if _is_falling(at):
				_fall()
		RESTING:
			if (at.y > -60.0) != geryon.position_top:
				_rest(at.y > -60.0)
			if _is_falling(at):
				_fall()
			elif at.y < B16Plan.SHELF - 4.0:
				_put_back()
		GONE:
			if geryon.left() < 1.0:
				_come_back()
			if at.y < B16Plan.SHELF - 4.0:
				_put_back()
		FALLING:
			_go_down(delta)
		FLYING:
			_fly(delta)
	if at.y < -9.0 and not B16Plan.is_over(at) and state in [WAITING, RESTING]: # Out of the land.
		player().place(to_global(STAND_TOP), 0.0)
	_guard_river(at)


func _is_falling(at: Vector3) -> bool:
	return at.y < -3.2 and at.y > -100.0 and B16Plan.is_over(at) and not player().frozen


func _put_back() -> void:
	player().place(to_global(STAND_LOW), PI, 0.0)


## Nobody can stay down in the river: its banks are flat enough to walk out. Only a hole would hold somebody.
func _guard_river(at: Vector3) -> void:
	if at.y < -7.0 and at.y > -9.0 and not B16Plan.is_over(at):
		player().place(to_global(Vector3(1, 0.6, 9)), 0.0)


func _drop_tip(delta: float) -> void:
	_tip_falls += delta
	var tilt := minf(_tip_falls / TILTS, 1.0)
	_tip.rotation.x = -1.0 * tilt * tilt
	if _tip_falls > TILTS:
		var since := _tip_falls - TILTS
		_tip.position = TIP + Vector3(0, -5.0 * since * since, -1.6 * since)
		_tip.rotation.x = -1.0 - since * 0.9
		if since > 5.0:
			_tip.queue_free()
			_tip = null


func _fall() -> void:
	state = FALLING
	_time = 0.0
	_climb.enabled = false
	_climb.collision_layer = 0
	if _tip != null and _tip_falls < 0.0: # It goes with whoever stepped off it.
		_tip_falls = TILTS * 0.75
		sound("b16_crack", TIP, -3.0)
	_throw.enabled = false
	var who := player()
	who.stand()
	who.frozen = true
	who.gravity = 0.0
	_began = player_at()
	_looks = true
	_look = Vector2(who.yaw, who.pitch)
	_down = true
	# He meets the player here: away from the cliff, heading east round the abyss.
	var flat := Vector2(_began.x, _began.z - B16Plan.MIDDLE.z)
	var turn := atan2(flat.y, flat.x)
	var low := minf(_began.y, 0.0) - DROP
	var lead: Array[Vector3] = []
	for row: Vector3 in [Vector3(1.75, 14, -64), Vector3(1.25, 24, -46), Vector3(0.8, 31, -29), Vector3(0.45, 35.5, -13), Vector3(0.2, 37.5, -3.5)] as Array[Vector3]: # Ahead in the turn, how far out, how far below.
		lead.append(_round(turn + row.x, row.y, low + row.z))
	var whole := lead.duplicate()
	whole.append(_round(turn, 37.8, low))
	var before := B16Geryon.way_through(whole)
	var meets := (before.size() - 1) * B16Geryon.STEP - B16Geryon.FRONT
	whole.append_array(_circles(turn, low, BERTH_LOW, LAPS))
	geryon.visible = true
	geryon.glance = 0.0
	geryon.swims = 1.0
	geryon.lie(B16Geryon.way_through(whole), 6.0)
	geryon.set_meta(&"meets", meets)
	sound("b16_rise", _began + Vector3.DOWN * 18.0, 3.0)
	_wind.play()


## A place over the abyss, by its turn round the middle.
func _round(turn: float, out: float, y: float) -> Vector3:
	return Vector3(cos(turn) * out, y, B16Plan.MIDDLE.z + sin(turn) * out)


## The way round and round, from a turn to a berth. It comes near the cliff and the fall in each lap.
func _circles(turn: float, from: float, berth: Vector3, laps: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var angle := fposmod(turn - PI / 2.0, TAU) + laps * TAU
	var steps := ceili(angle / 0.42)
	for i: int in range(1, steps - 1):
		var t := i / float(steps)
		var a := turn - angle * t
		var near := 0.5 + 0.5 * cos(a - PI / 2.0) # 1 by the fall.
		var out := lerpf(WIDE - 4.0, 37.5, near)
		out = lerpf(out, 31.0, smoothstep(0.86, 1.0, t))
		var share := t if berth.y > from else 0.62 * t + 0.38 * (1.0 - pow(1.0 - t, 3.0)) # Down fast at first.
		if berth.y < from:
			share = lerpf(share, 1.0, smoothstep(0.75, 1.0, t))
		points.append(_round(a, out, lerpf(from, berth.y, share) + (1.2 if t > 0.9 and berth.y < from else 0.0)))
	points.append(berth + Vector3(-13.0, 0.6, -1.6))
	points.append(berth + Vector3(-6.0, 0.05, -0.2))
	points.append(berth)
	return points


func _go_down(delta: float) -> void:
	var t := _time / FALLS
	var meets := float(geryon.get_meta(&"meets"))
	# He comes fast and is at the player's side as the time is up.
	var left_ := maxf(FALLS - _time, delta)
	geryon.speed = clampf((meets - geryon.at) / left_, 0.0, 40.0) if t < 1.0 else FAST
	# Slowly for a moment, then faster.
	var fallen := DROP * (0.10 * t + 0.90 * t * t * t)
	var out := B16Plan.MIDDLE - _began
	out.y = 0.0
	var place := _began + out.normalized() * 8.0 * smoothstep(0.0, 1.0, t) + Vector3.DOWN * fallen
	var held := smoothstep(0.62, 1.0, t)
	_put(place.lerp(_feet(), held))
	var who := player()
	_turn_eyes(who.yaw, -0.85, 1.6 * delta)
	_blow(6.0 + 14.0 * t)
	if t >= 1.0:
		state = FLYING
		_time = 0.0
		_turned = _heading()
		geryon.speed = FAST
		sound("b16_catch", player_at(), -2.0)


## The eyes go where there is most to see, until the player looks elsewhere.
func _turn_eyes(yaw: float, pitch: float, quick: float) -> void:
	var who := player()
	if not _looks:
		return
	if absf(angle_difference(who.yaw, _look.x)) + absf(who.pitch - _look.y) > 0.02:
		_looks = false
		return
	who.yaw = lerp_angle(who.yaw, yaw, 1.0 - exp(-quick))
	who.pitch = lerpf(who.pitch, pitch, 1.0 - exp(-quick))
	_look = Vector2(who.yaw, who.pitch)


# The flight.

## Which way he flies, as the player's yaw would be.
func _heading() -> float:
	var way := geryon.frame(0.0).basis.z
	return atan2(-way.x, -way.z)


## Where the player's feet are for the eyes to be at the seat.
func _feet() -> Vector3:
	return geryon.position + geryon.seat().origin + Vector3.DOWN * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)


func _put(at: Vector3) -> void:
	player().velocity = Vector3.ZERO
	player().global_position = to_global(at)


func _fly(delta: float) -> void:
	var steep := -geryon.frame(0.0).basis.z.y # Faster on the way down, slower at the end.
	var goal := FAST + 9.0 * clampf(steep, -0.5, 0.7)
	goal = minf(goal, sqrt(2.0 * 2.7 * maxf(geryon.left(), 0.0)) + 0.35)
	geryon.speed = move_toward(geryon.speed, goal, delta * (5.0 if _time < 4.0 or geryon.speed > goal else 3.0))
	geryon.swims = clampf(geryon.left() / 14.0, 0.0, 1.0)
	# Now and then the just man's face looks round.
	var turns := smoothstep(6.5, 8.0, _time) * (1.0 - smoothstep(10.5, 12.0, _time)) + smoothstep(23.0, 24.5, _time) * (1.0 - smoothstep(26.5, 28.0, _time))
	geryon.glance = 1.15 * turns
	_put(_feet())
	# The player turns with him, and looks where they like.
	var heading := _heading()
	var turn := angle_difference(_turned, heading)
	player().yaw = wrapf(player().yaw + turn, -PI, PI)
	_look.x += turn
	_turned = heading
	if _time < 5.0: # Ahead over his neck, and a little down into the circle.
		_turn_eyes(heading + 0.30, -0.50, 1.3 * delta)
	else:
		_looks = false
	_blow(geryon.speed)
	if geryon.left() < 0.25:
		_set_down()


func _blow(speed: float) -> void:
	_wind.position = player_at() + Vector3.UP
	_wind.volume_db = lerpf(-26.0, 0.0, clampf(speed / 18.0, 0.0, 1.0))
	_wind.pitch_scale = lerpf(0.75, 1.15, clampf(speed / 20.0, 0.0, 1.0))


func _set_down() -> void:
	state = LANDING
	geryon.speed = 0.0
	geryon.swims = 0.0
	sound("b16_land", geryon.place_at(geryon.at), -4.0)
	var who := player()
	var stand := STAND_LOW if _down else STAND_TOP
	var from := player_at()
	var facing := who.yaw
	var goal := PI
	var steps := ceili(1.7 * Engine.physics_ticks_per_second)
	await get_tree().create_timer(0.7).timeout
	for i: int in steps:
		var t := smoothstep(0.0, 1.0, (i + 1.0) / steps)
		_put(from.lerp(stand, t) + Vector3.UP * 0.25 * sin(t * PI))
		who.yaw = lerp_angle(facing, goal, t)
		who.pitch = lerpf(who.pitch, 0.0, 0.05)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	who.gravity = Player.GRAVITY
	who.frozen = false
	who.place(to_global(stand + Vector3.UP * 0.02), goal)
	create_tween().tween_property(_wind, "volume_db", -60.0, 2.5)
	if _down and not is_done():
		finish()
		_leave()
	else:
		state = RESTING
		_offer(not _down)


## "And, being disencumbered of our persons, he sped away as arrow from the string."
func _leave() -> void:
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	var points: Array[Vector3] = [BERTH_LOW, BERTH_LOW + Vector3(9, -1.5, -2), Vector3(26, -138, -92), Vector3(33, -156, -116), Vector3(12, -182, -138), Vector3(-24, -196, -124), Vector3(-34, -178, -100)]
	geryon.take(B16Geryon.way_through(points))
	state = GONE
	sound("b16_leave", BERTH_LOW, 0.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(geryon, "swims", 1.0, 1.0)
	tween.tween_property(geryon, "speed", 27.0, 2.2).set_trans(Tween.TRANS_QUAD)


## He comes back from the dark, and lies beside the shelf for whoever wants to go up again.
func _come_back() -> void:
	if geryon.has_meta(&"back"):
		geryon.remove_meta(&"back")
		geryon.speed = 0.0
		state = RESTING
		_offer(false)
		return
	geryon.set_meta(&"back", true)
	var points: Array[Vector3] = [Vector3(-34, -178, -100), Vector3(-37, -160, -92), Vector3(-30, -141, -84), BERTH_LOW + Vector3(-13, -1.0, -1.6), BERTH_LOW + Vector3(-6, -0.1, -0.2), BERTH_LOW]
	geryon.take(B16Geryon.way_through(points))
	var tween := create_tween()
	tween.tween_property(geryon, "speed", 11.0, 1.0)
	tween.tween_interval(maxf((geryon.length() - geryon.at - 20.0) / 13.0, 0.1))
	tween.tween_property(geryon, "speed", 3.0, 1.6)
	create_tween().tween_property(geryon, "swims", 0.0, 1.5).set_delay(6.0)


## Lies beside the ledge or the shelf at once.
func _rest(top: bool) -> void:
	var berth := BERTH_TOP if top else BERTH_LOW
	var points: Array[Vector3] = [berth + Vector3(-19, -24, -24), berth + Vector3(-16, -10, -13), berth + Vector3(-11, -2.6, -5), berth + Vector3(-5, -0.1, -0.6), berth]
	var way := B16Geryon.way_through(points)
	geryon.visible = true
	geryon.lie(way, 0.0)
	geryon.at = geryon.length()
	geryon.lie(way, geryon.at)
	geryon.speed = 0.0
	geryon.swims = 0.0
	geryon.glance = 0.0
	state = RESTING
	_offer(top)


func _offer(top: bool) -> void:
	geryon.position_top = top
	_climb.position = (BERTH_TOP if top else BERTH_LOW) + Vector3(-0.6, 0.6, 0.35)
	_climb.enabled = true
	_climb.collision_layer = Interactable.LAYER


func _mount() -> void:
	if state != RESTING:
		return
	state = LANDING
	_climb.enabled = false
	_climb.collision_layer = 0
	_down = geryon.position_top
	var who := player()
	who.frozen = true
	who.gravity = 0.0
	var from := player_at()
	var facing := who.yaw
	_turned = _heading()
	sound("b16_catch", from, -8.0)
	var steps := ceili(1.6 * Engine.physics_ticks_per_second)
	for i: int in steps:
		var t := smoothstep(0.0, 1.0, (i + 1.0) / steps)
		_put(from.lerp(_feet(), t) + Vector3.UP * 0.3 * sin(t * PI))
		who.yaw = lerp_angle(facing, _turned, t)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	var berth := BERTH_TOP if _down else BERTH_LOW
	var points: Array[Vector3] = [berth, berth + Vector3(7, 0.2, -0.8)]
	var a := PI / 2.0 - 0.5
	points.append(_round(a, 37.0 if _down else 31.0, berth.y + (-4.0 if _down else 3.0)))
	points.append_array(_circles(a, points[-1].y, BERTH_LOW if _down else BERTH_TOP, LAPS if _down else 1.0))
	geryon.take(B16Geryon.way_through(points))
	state = FLYING
	_time = 0.0
	_wind.play()


# What the eye sees on the way.

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := to_local(camera.global_position)
	var flying := state in [FALLING, FLYING]
	_lighten(eye.y)
	var who := player()
	var speed := geryon.speed if flying else 0.0
	_fov = lerpf(_fov, 11.0 * smoothstep(7.0, 21.0, speed) if flying else 0.0, 1.0 - exp(-1.8 * delta))
	var lean := 0.0
	if state == FLYING:
		var along := geryon.seen_at()
		var seat := geryon.seat(along)
		# From between two steps, so that he doesn't tremble under the eyes.
		if camera == who.camera:
			who.camera.global_position = to_global(geryon.position + seat.origin)
		var side := seat.basis.x
		lean = asin(clampf(side.y, -1.0, 1.0))
	_roll = lerpf(_roll, lean * 0.62, 1.0 - exp(-4.0 * delta))
	if camera == who.camera and (absf(_roll) > 0.001 or _fov > 0.05):
		var toward := angle_difference(_heading(), who.yaw)
		camera.rotate_object_local(Vector3.BACK, -_roll * cos(toward))
		camera.rotate_object_local(Vector3.RIGHT, _roll * 0.6 * sin(toward))
		camera.fov += _fov
	who.rumble = 0.006 * smoothstep(9.0, 22.0, speed) if flying else (0.0 if state != LANDING else who.rumble * 0.9)
	var going := geryon.frame(0.0).basis.z * speed if state == FLYING else Vector3.DOWN * 7.0 * _time if state == FALLING else Vector3.ZERO
	_rush.set_shader_parameter(&"going", going)
	_rush.set_shader_parameter(&"strength", smoothstep(4.0, 16.0, going.length()))


## Down in the abyss the light comes from below. Between is smoke, in which only he can be seen.
func _lighten(y: float) -> void:
	if absf(y - _lit) < 0.02:
		return
	_lit = y
	var ground := FinaleGround.of(self)
	var look := ground.look
	var up := smoothstep(TURN_LIGHTS.y, TURN_LIGHTS.y + 8.0, y)
	var key: Dictionary = look.key_b
	if y > TURN_LIGHTS.y:
		ground.move("key_b", Vector3(key.at[0], key.at[1], key.at[2]), key.reach)
		ground.shine("key_b", Color(String(key.color)), float(key.energy) * up)
	var under := smoothstep(CLOUD.x - 4.0, CLOUD.y - 4.0, y)
	if y <= TURN_LIGHTS.y:
		var low: Dictionary = look.low
		ground.move("key_b", Vector3(low.at[0], low.at[1], low.at[2]), low.reach)
		ground.shine("key_b", Color(String(low.color)), float(low.energy) * under)
	var a: Dictionary = look.key_a
	ground.shine("key_a", Color(String(a.color)), float(a.energy) * lerpf(1.0, 0.55, under))
	var smoke := smoothstep(CLOUD.x + 6.0, CLOUD.x - 8.0, y) * (1.0 - smoothstep(CLOUD.y + 10.0, CLOUD.y, y))
	var fog: Dictionary = look.fog
	var in_ := smoothstep(-2.0, -34.0, y)
	var tone := Color(String(fog.color)).lerp(Color("#17110e"), in_).lerp(Color("#26180f"), under)
	var bright := lerpf(float(fog.energy), 0.55, in_) + smoke * 0.12
	ground.air.fog_light_color = tone
	ground.air.fog_light_energy = bright
	ground.air.fog_density = lerpf(lerpf(float(fog.density), 0.0085, in_), 0.075, smoke) * lerpf(1.0, 0.62, under)
	B16Scene.of(self).air(tone, bright, in_, smoothstep(-64.0, -84.0, y) + 0.10 * smoothstep(-50.0, -36.0, y))


func _add_rush() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 17
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = 420
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-90, -220, -220), Vector3(180, 260, 260))
	_rush = ShaderMaterial.new()
	_rush.shader = preload("res://game/props/finale/inferno/b16_rush.gdshader")
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _rush
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
