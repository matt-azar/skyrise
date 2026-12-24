class_name DeepBoat
extends Prop
## The rowboat. Sit in it, pull on the oars with the walking keys, look around with
## the mouse, and use whatever is in reach: chains, lamps, mooring rings, bottles.
##
## W and S pull or push both oars. A and D work them against each other, so the
## boat turns. It glides, drifts to a stop and bumps softly. Its place is `at` and
## `heading` on the plan, and DeepWaters knows the banks. The player's body goes
## along without touching anything, so sounds and rooms follow.

const NEAR := 2.7 # How far one can reach from the boat.
const PULL := 1.45 # Meters per second, each second, with both oars.
const TURN := 1.25
const DRAG := 0.42
const SIDE_DRAG := 2.6
const SPIN_DRAG := 1.5
const STROKE := 0.62 # Strokes each second.
const EYE := Vector3(0, 0.98, 0.42)
const DUCKED := 0.5
const CIRCLES: Array[float] = [-1.18, -0.4, 0.4, 1.15]
const RADIUS := 0.56
const SHORES := 24

var at := Vector2.ZERO
## Radians, as a node's rotation.y. 0 points the bow north.
var heading := 0.0
var speed := Vector2.ZERO
var spin := 0.0
var helm: PropStation
## The landing it is tied to, or empty.
var moored := "quay"
var ducking := 0.0

var _waters: DeepWaters
var _body: Node3D
var _oars: Array[Node3D] = []
var _phase: Array[float] = [0.0, 0.5]
var _work: Array[float] = [0.0, 0.0] # How hard each oar pulls, from -1 to 1.
var _wet: Array[bool] = [false, false]
var _yaw := 0.0
var _pitch := -0.08
var _roll := 0.0
var _roll_speed := 0.0
var _clock := 0.0
var _high := DeepWaters.MAIN
var _quiet := 0.0 # Since the last bump.
var _wake := Vector2.INF
var _target: Interactable
var _said := ""
var _light: OmniLight3D
var _ropes: Node3D
var _drip: AudioStreamPlayer3D
var _strain := 0.0


func _ready() -> void:
	remember()
	_waters = DeepWaters.of(self)
	_body = pivot(Vector3.ZERO)
	DeepHull.build(self, _body, "#2c3b34 r0.55")
	_build_gear()
	_build_oars()
	helm = station("Get in the boat", _hint(), Vector3(1.3, 0.6, 3.4), Vector3(0, 0.25, 0), EYE, EYE + Vector3.FORWARD)
	helm.began.connect(_on_began)
	helm.finished.connect(_on_finished)
	helm.pressed.connect(_on_pressed)
	_drip = loop("loop_deep_hull", Vector3.ZERO, -24.0, 12.0)
	_solid()
	_moor_at("quay")


func _build_gear() -> void:
	# A lantern on a crook over the bow.
	tube([Vector3(0, 0.5, -1.62), Vector3(0.03, 1.0, -1.6), Vector3(0.1, 1.22, -1.56), Vector3(0.2, 1.26, -1.51), Vector3(0.28, 1.2, -1.48)] as Array[Vector3], 0.014, "#1c1f20 r0.55 m0.6", _body)
	var lantern := (load("res://art/models/wooden_lantern_01/wooden_lantern_01.gltf") as PackedScene).instantiate() as Node3D
	lantern.position = Vector3(0.28, 0.79, -1.48)
	lantern.scale = Vector3.ONE * 0.95
	_body.add_child(lantern)
	for piece: Node in lantern.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for facing: Array in [[Vector3(0.012, 0.2, 0.13), Vector3(0.082, 0, 0)], [Vector3(0.012, 0.2, 0.13), Vector3(-0.082, 0, 0)], [Vector3(0.13, 0.2, 0.012), Vector3(0, 0, 0.082)], [Vector3(0.13, 0.2, 0.012), Vector3(0, 0, -0.082)]]:
		box(facing[0], lantern.position + Vector3(0, 0.17, 0) + facing[1], "#e0a868 r0.4 g0.9", _body).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball(0.022, Vector3(0.28, 0.86, -1.48), "#ffc070 r1 g7", _body)
	_light = lamp(Vector3(0.28, 0.98, -1.48), DeepWaters.FLAME, 3.0, 13.0, _body)
	_light.shadow_enabled = true
	_light.shadow_bias = 0.06
	_light.omni_attenuation = 0.9
	_light.distance_fade_begin = 34.0
	_light.distance_fade_shadow = 24.0
	for i: int in 4: # Rope in the bow.
		var ring: Array[Vector3] = []
		for j: int in 13:
			ring.append(Vector3(cos(j * TAU / 12.0) * (0.15 - i * 0.012), -0.02 + i * 0.022, -1.12 + sin(j * TAU / 12.0) * (0.15 - i * 0.012)))
		tube(ring, 0.012, "#7d6a48 r0.95", _body)
	_ropes = pivot(Vector3.ZERO, _body)
	Blocks.light_from_probes(self)


func _build_oars() -> void:
	for side: float in [-1.0, 1.0]:
		var pin := pivot(Vector3(side * (DeepHull.HALF + 0.01), DeepHull.SHEER + 0.06, -0.08), _body)
		cylinder(0.009, 0.1, Vector3(0, -0.02, 0), "#1c1f20 r0.5 m0.7", pin)
		var oar := pivot(Vector3.ZERO, pin)
		tube([Vector3(-side * 0.6, 0, 0), Vector3(side * 1.25, 0, 0)] as Array[Vector3], 0.021, "deep_wood_own", oar)
		tube([Vector3(-side * 0.62, 0, 0), Vector3(-side * 0.46, 0, 0)] as Array[Vector3], 0.026, "#4a3a28 r0.7", oar)
		rounded(Vector3(0.6, 0.012, 0.15), 0.006, Vector3(side * 1.5, 0, 0), "deep_wood_own", oar)
		_oars.append(oar)


## Solid to walkers, but never to the one who is in it.
func _solid() -> void:
	Blocks.add_shape(self, "Hull", Vector3(1.0, 0.5, 2.7), Vector3(0, 0.08, 0.2))


func in_use() -> bool:
	return helm.in_use()


func bow() -> Vector2:
	return Vector2(-sin(heading), -cos(heading))


func _hint() -> String:
	return "[W] [S]  Row      [A] [D]  Turn      [Shift]  Pull hard      [Ctrl]  Duck      [Esc]  Get out"


# ---- Getting in and out

func _on_began() -> void:
	var player := helm.player
	player.collision_layer = 0
	player.collision_mask = 0
	if not moored.is_empty():
		sound("deep_rope", Vector3(0, 0.4, -1.4), -10.0)
	moored = ""
	_show_rope()
	_yaw = 0.0
	_pitch = -0.08
	ducking = 1.0 if absf(at.x + 30.5) < 1.6 and at.y > 15.2 and at.y < 18.6 else 0.0
	_roll_speed += 0.5
	sound("deep_step_in", Vector3.ZERO, -8.0)
	_waters.ripple(at, 1.0)
	fact("rowboat")


func _on_finished() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not is_inside_tree():
		return
	player.collision_layer = 4
	player.collision_mask = 1
	if FloorManager.containing(self) == null or FloorManager.containing(self).floor_root == null or not _waters.is_inside_tree():
		return
	set_ashore(player)


## Puts the player on the nearest bank, or in the water beside the boat.
func set_ashore(player: Player) -> void:
	var spot := _shore()
	player.place(spot + Vector3.UP * 0.03, heading + _yaw, _pitch)
	player.velocity = Vector3.ZERO
	sound("deep_step_in", Vector3.ZERO, -10.0, 0.9)
	_roll_speed += 0.4


func _shore() -> Vector3:
	if not moored.is_empty():
		var out: Array = _waters.landing(moored).out
		var spot := _ground(Vector2(out[0], out[1]))
		if spot.is_finite():
			return spot
	var level := _waters.global_position.y + _high
	for dry: bool in [true, false]:
		for far: float in [1.1, 1.5, 1.9, 2.4, 2.9]:
			for i: int in SHORES:
				var turn := heading + _yaw + PI + i * TAU / SHORES * (1 if i % 2 == 0 else -1)
				var spot := _ground(at + Vector2(sin(turn), cos(turn)) * far)
				if spot.is_finite() and (spot.y > level) == dry and _open(at, Vector2(spot.x, spot.z)):
					return spot
	# In the boat's own place, since nothing keeps waders out of it.
	return Vector3(at.x, level - 0.6, at.y)


## Where someone could stand near the water's height at a point, or infinity.
func _ground(spot: Vector2) -> Vector3:
	var level := _waters.global_position.y + _high
	var query := PhysicsRayQueryParameters3D.create(Vector3(spot.x, level + 1.0, spot.y), Vector3(spot.x, level - 1.5, spot.y), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8 or not _waters.stands(hit.position):
		return Vector3.INF
	return hit.position


## No wall between two points, a little above the bank.
func _open(from: Vector2, to: Vector2) -> bool:
	var high := _waters.global_position.y + _high + 0.9
	var query := PhysicsRayQueryParameters3D.create(Vector3(from.x, high, from.y), Vector3(to.x, high, to.y), 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# ---- Mooring

func _moor_at(id: String) -> void:
	var place := _waters.landing(id)
	moored = id
	at = Vector2(place.at[0], place.at[1])
	heading = deg_to_rad(place.yaw)
	speed = Vector2.ZERO
	spin = 0.0
	var level := _waters.level_at(at)
	_high = level if not is_nan(level) else DeepWaters.MAIN
	_show_rope()
	_place()


## The landing the boat lies at, if it is slow and near enough to tie up.
func landing_near() -> String:
	for place: Dictionary in DeepWaters.data().landings:
		if at.distance_to(Vector2(place.at[0], place.at[1])) < 2.2 and speed.length() < 0.8:
			return place.id
	return ""


func moor(id: String) -> void:
	# Ease in, then get out.
	var place := _waters.landing(id)
	var from := at
	var from_heading := heading
	var to := Vector2(place.at[0], place.at[1])
	# Either way round will do.
	var wanted := deg_to_rad(place.yaw)
	if absf(angle_difference(heading, wanted)) > PI / 2.0:
		wanted += PI
	speed = Vector2.ZERO
	spin = 0.0
	moored = id
	sound("deep_rope", Vector3(0, 0.4, -1.4), -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part: float) -> void:
		at = from.lerp(to, part)
		heading = lerp_angle(from_heading, wanted, part), 0.0, 1.0, 0.9)
	await tween.finished
	_show_rope()
	_waters.note("moored:" + id)
	helm.leave()


## Someone rang for the boat. It is there when they look.
func come_to(id: String) -> void:
	if not in_use():
		_moor_at(id)


func _show_rope() -> void:
	for old: Node in _ropes.get_children():
		old.queue_free()
	if moored.is_empty():
		return
	var place := _waters.landing(moored)
	var out := Vector2(place.out[0], place.out[1])
	var ring := at + (out - at) * 0.72
	var basis_back := Basis(Vector3.UP, -heading)
	var end := basis_back * Vector3(ring.x - at.x, 0, ring.y - at.y) + Vector3(0, 0.4, -0.6)
	var start := Vector3(0, 0.52, -1.7)
	tube([start, start.lerp(end, 0.35) - Vector3.UP * 0.2, start.lerp(end, 0.7) - Vector3.UP * 0.12, end] as Array[Vector3], 0.012, "#7d6a48 r0.95", _ropes)


# ---- Rowing

func _physics_process(delta: float) -> void:
	_quiet += delta
	var using := in_use()
	if not using and speed.length() < 0.004 and absf(spin) < 0.004 and _still():
		return
	var stick := helm.stick() if using and moored.is_empty() else Vector2.ZERO
	var hard := 1.45 if using and Input.is_action_pressed(&"sprint") else 1.0
	_row(stick, hard, delta)
	_glide(delta)
	_duck(using, delta)
	_place()
	if using:
		var player := helm.player
		player.velocity = Vector3.ZERO
		player.global_position = global_position + Vector3.UP * (DeepHull.FLOOR + 0.02)
		_find_target()
	_trail()


## Far away and doing nothing.
func _still() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player == null or player.global_position.distance_squared_to(global_position) > 900.0


func _row(stick: Vector2, hard: float, delta: float) -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		# Turning right pulls the left oar and backs the right one.
		var wanted := clampf(-stick.y - side * stick.x * (0.75 if absf(stick.y) > 0.1 else 1.0), -1.0, 1.0)
		_work[i] = move_toward(_work[i], wanted, delta * 4.0)
		var force := _work[i]
		if absf(force) > 0.05:
			var before := _phase[i]
			_phase[i] = fposmod(_phase[i] + delta * STROKE * hard, 1.0)
			# Both oars keep time when both pull.
			if absf(_work[0]) > 0.3 and absf(_work[1]) > 0.3 and i == 1:
				_phase[1] = fposmod(_phase[1] + angle_difference(_phase[1] * TAU, _phase[0] * TAU) / TAU * minf(delta * 6.0, 1.0), 1.0)
			var dipped := _phase[i] < 0.5
			if dipped and not _wet[i] and (before > _phase[i] or before < 0.25):
				_dip(i, side, force)
			_wet[i] = dipped
			if dipped:
				var push := sin(_phase[i] * TAU) * force * hard
				speed += bow() * push * PULL * 0.78 * delta
				spin += side * push * TURN * 0.62 * delta
				_strain = push
		else:
			# Rest with the blades clear of the water.
			_phase[i] = move_toward(_phase[i], 0.75, delta * 0.8)
			_wet[i] = false


func _dip(i: int, side: float, force: float) -> void:
	var local := Vector3(side * 1.9, 0, -0.1)
	sound("deep_oar", local, -9.0, randf_range(0.9, 1.1))
	var spot := to_global(local)
	_waters.ripple(Vector2(spot.x, spot.z), 0.8 * absf(force))
	if i == 0:
		sound("deep_creak", Vector3(side * 0.6, 0.4, 0), -22.0, randf_range(0.85, 1.2))


func _glide(delta: float) -> void:
	var forward := bow()
	var along := speed.dot(forward)
	var across := speed - forward * along
	along *= exp(-DRAG * delta)
	across *= exp(-SIDE_DRAG * delta)
	speed = forward * along + across
	spin *= exp(-SPIN_DRAG * delta)
	if moored.is_empty():
		at += speed * delta
		heading = wrapf(heading + spin * delta, -PI, PI)
		_bump()
	# The water carries it up and down in the lock.
	var level := _waters.level_at(at)
	if not is_nan(level):
		_high = move_toward(_high, level, delta * 0.9)


## Pushes the boat off whatever it overlaps, and turns it a little.
func _bump() -> void:
	var forward := bow()
	var hardest := 0.0
	for offset: float in CIRCLES:
		var middle := at + forward * -offset
		var push := _waters.push(middle, RADIUS if absf(offset) < 1.0 else RADIUS * 0.72)
		if push == Vector2.ZERO:
			continue
		at += push
		var normal := push.normalized()
		var arm := middle - at
		var turning := Vector2(arm.y, -arm.x) * spin # How fast that end moves sideways.
		var into := (speed + turning).dot(normal)
		if into < 0.0:
			speed -= normal * into * 1.18
			spin += clampf((arm.y * normal.x - arm.x * normal.y) * -into * 0.45, -0.5, 0.5)
			hardest = maxf(hardest, -into)
	if hardest > 0.18 and _quiet > 0.35:
		_quiet = 0.0
		sound("deep_bump", Vector3(0, 0, -1.2), linear_to_db(clampf(hardest * 0.8, 0.1, 1.0)) - 2.0, randf_range(0.85, 1.1))
		_roll_speed += hardest * 0.6
		_waters.ripple(at + forward * 1.4, hardest * 1.5)


## Under the low arch the boat fits, but a sitting person has to bend down.
func _duck(using: bool, delta: float) -> void:
	var wanted := using and Input.is_action_pressed(&"crouch")
	var inside := absf(at.x + 30.5) < 1.6 and at.y > 14.4 and at.y < 19.4
	if inside and at.y > 15.2 and at.y < 18.6 and ducking > 0.4:
		wanted = true # No standing up below it.
	ducking = move_toward(ducking, 1.0 if wanted else 0.0, delta * 2.6)
	var low := not using or ducking > 0.55
	_waters.gates.low_arch = low
	_waters.gates.low_arch_far = low
	if using and inside and not low and _quiet < 0.1:
		Captions.say(self, "The arch is low. Hold Ctrl to duck.", 2.5)


func _place() -> void:
	_clock += get_physics_process_delta_time()
	global_position = Vector3(at.x, _waters.global_position.y + _high, at.y)
	global_rotation.y = heading
	_waters.show_boat(at, bow())


func _trail() -> void:
	var tail := at - bow() * 1.5
	if _wake == Vector2.INF or tail.distance_to(_wake) > 1.1:
		_wake = tail
		if speed.length() > 0.35:
			_waters.ripple(tail, minf(speed.length() * 0.4, 0.7))


# ---- Looking and showing

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_squared_to(global_position) > 1600.0:
		return
	_roll_speed += (-_roll * 9.0 - _roll_speed * 1.6 + (_work[1] - _work[0]) * 0.12) * delta
	_roll += _roll_speed * delta
	var surge := clampf(speed.length() * 0.012, 0.0, 0.03)
	_body.rotation = Vector3(sin(_clock * 0.9) * 0.006 + surge + _strain * 0.01, 0, clampf(_roll, -0.12, 0.12) + sin(_clock * 0.7) * 0.008)
	_body.position.y = sin(_clock * 1.1) * 0.012
	_strain = move_toward(_strain, 0.0, delta)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var phase := _phase[i] * TAU
		var way := signf(_work[i]) if absf(_work[i]) > 0.05 else 1.0
		var busy := clampf(absf(_work[i]) * 2.0, 0.0, 1.0)
		var sweep := -cos(phase) * 0.52 * way * busy
		var lift := (-sin(phase) * 0.17 - 0.19) * busy + 0.02 * (1.0 - busy)
		var feather := (1.0 - clampf(sin(phase) * 3.0, 0.0, 1.0)) * PI / 2.0
		_oars[i].rotation = Vector3(0, side * sweep, side * lift)
		_oars[i].get_child(2).set(&"rotation", Vector3(PI / 2.0 - feather, 0, 0))
	_light.light_energy = 3.0 + sin(_clock * 11.0) * 0.05 + sin(_clock * 17.3) * 0.05
	_waters.show_lamp("boat", _light.global_position, 0.75)
	if not in_use():
		return
	if not _drip.playing:
		_drip.play()
	_drip.volume_db = lerpf(-34.0, -14.0, clampf(speed.length() / 1.6, 0.0, 1.0))
	var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn_head(stick * stick.length() * Player.STICK_RADIANS * delta)
	var eye := _body.global_transform * (EYE + Vector3.DOWN * smoothstep(0.0, 1.0, ducking) * DUCKED + Vector3(0, 0, _strain * 0.05))
	helm.aim(Transform3D(Basis.from_euler(Vector3(_pitch, heading + _yaw, _body.rotation.z * 0.35)), eye))


func _turn_head(amount: Vector2) -> void:
	_yaw = clampf(_yaw + amount.x, -2.7, 2.7)
	_pitch = clampf(_pitch + amount.y, -1.25, 1.2)


## What the player looks at from the boat. The handles are those of walkers.
func _find_target() -> void:
	var eye := helm.view.global_transform
	var query := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * NEAR, 1 | Interactable.LAYER, [get_rid(), helm.get_rid()])
	query.collide_with_areas = true
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	_target = found if found != null and found.enabled and not found is ActivityStation and not found is Seat else null
	var words := ""
	if _target != null:
		words = "[E]  " + _target.prompt
	elif not landing_near().is_empty() and moored.is_empty():
		words = "[E]  Tie up at " + String(_waters.landing(landing_near()).name)
	if words != _said:
		_said = words
		helm.say_hint(words if not words.is_empty() else _hint())


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn_head(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"interact") and moored.is_empty():
		if _target != null:
			_target.use(helm.player)
		elif not landing_near().is_empty():
			moor(landing_near())


# ---- Saving

func capture() -> Dictionary:
	return {"at": [at.x, at.y], "heading": heading, "moored": moored, "rowing": in_use()}


func restore(state: Dictionary) -> void:
	moored = state.moored
	at = Vector2(state.at[0], state.at[1])
	heading = state.heading
	speed = Vector2.ZERO
	# The lock is always full on a return, and never leaves the boat behind it dry.
	var level := _waters.level_at(at)
	_high = DeepWaters.MAIN if is_nan(level) else level
	_place()
	_show_rope()
	if state.get("rowing", false):
		_step_out.call_deferred()


## The game was left while rowing, so the player comes back beside the boat.
func _step_out() -> void:
	var game := FloorManager.containing(self).get_parent() as Game
	while is_inside_tree() and not game.playing:
		await get_tree().process_frame
	if not is_inside_tree() or game.elevator.passenger_in_cab():
		return
	if Vector2(game.player.global_position.x, game.player.global_position.z).distance_to(at) < 1.0:
		await get_tree().physics_frame
		set_ashore(game.player)
