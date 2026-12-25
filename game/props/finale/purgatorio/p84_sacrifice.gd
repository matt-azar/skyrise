class_name P84Sacrifice
extends FinaleAct
## The fifth terrace. The building lies in the dust, and the floors where the player has spent the most time
## have a flame. One of them has to be given up: held under the hand until it is out. Its windows stay
## dark. What is left of it rises, lights the stair and then the lamp over the way on, and the
## mountain shakes, as it does whenever a soul is free to go.

const HOLDS := 4.2 ## Seconds under the hand.
const RETURNS := 1.6 ## And until it has come back, if the player lets go.
const RISES := 2.6
const FLIES := 7.5
const SHAKES := 6.0
const QUIET := 0.62 ## How brightly the others burn from then on.
const START := Vector3(-13.6, 0.4, 0.4)
const ON_STAIR := Vector3(20.0, 1.2, -6.6)

var tower: P84Tower
var flying: MeshInstance3D

var _scenery: P84Scenery
var _hand: Node3D
var _palm: ShaderMaterial
var _held: P84Tower.Lit
var _given: P84Tower.Lit
var _rests := 0.0
var _hiss: AudioStreamPlayer3D
var _shaking := 0.0
var _falls: Array[CPUParticles3D] = []


func focus() -> Vector3:
	if _given != null:
		return flying.global_position if flying != null else to_global(P84Scenery.GREAT)
	var best := Vector3.INF
	for one: P84Tower.Lit in tower.favorites:
		if best == Vector3.INF or to_global(one.at).distance_to(player().global_position) < best.distance_to(player().global_position):
			best = to_global(one.at)
	return best


func _build() -> void:
	_scenery = P84Scenery.of(self)
	tower = P84Tower.new()
	add_child(tower)
	tower.set_up(_scenery, FinaleGround.of(self).material_of("p84_dust"), Finale.given_up())
	for one: P84Tower.Lit in tower.favorites:
		one.reach.began.connect(_kneel.bind(one))
	_make_hand()
	_make_falls()
	_hiss = loop("loop_p84_flame", Vector3.ZERO, -8.0, 8.0)
	if not is_done() and not Finale.given_up().is_empty(): # The game was closed while the light was on its way.
		finish.call_deferred()
		_show_done()


func _show_done() -> void:
	tower.close()
	_scenery.embers = QUIET
	tower.dim(0.75)
	for i: int in P84Scenery.LAMPS.size() + 1:
		_scenery.light_lamp(i, true)
	FloorManager.when_complete(func() -> void: _people().raise())


func _process(delta: float) -> void:
	_name_what_is_near()
	if _shaking > 0.0:
		_shaking = maxf(0.0, _shaking - delta)
		var strength := sin(PI * clampf(1.0 - _shaking / SHAKES, 0.0, 1.0))
		player().rumble = 0.02 * strength
		_scenery.gloria = maxf(_scenery.gloria, strength)
	if _held == null:
		return
	if _given == _held:
		_rests += delta
		_palm.set_shader_parameter(&"healing", clampf(_rests / 1.8, 0.0, 1.0))
		_hold_hand(maxf(0.0, 1.0 - maxf(0.0, _rests - 1.4) * 1.2))
		return
	var pressed := _held.reach.player != null and Input.is_action_pressed(&"interact")
	var share := move_toward(_held.out, 1.0 if pressed else 0.0, delta / (HOLDS if pressed else RETURNS))
	tower.put_out(_held, share)
	_hold_hand(smoothstep(0.0, 0.14, share))
	_hiss.volume_db = linear_to_db(0.12 + 0.6 * share)
	_hiss.pitch_scale = 0.85 + 0.35 * share
	if share >= 1.0:
		_let_go_of(_held)
	elif not pressed:
		if _held.reach.player != null:
			_held.reach.leave()
		if share <= 0.0:
			_hiss.stop()
			_hand.visible = false
			_held = null


func _physics_process(_delta: float) -> void:
	if player_at().y < -2.5: # Over the edge, or out of the land.
		player().place(to_global(START), -PI / 2.0, -0.35)


func _name_what_is_near() -> void:
	var seen: P84Tower.Lit = _held if _given == null else null
	if seen == null and _given == null:
		for one: P84Tower.Lit in tower.favorites:
			if player().target == one.reach:
				seen = one
	tower.show_name(seen, player_at())


func _kneel(one: P84Tower.Lit) -> void:
	if _given != null:
		one.reach.leave()
		return
	if _held != null and _held != one:
		tower.put_out(_held, 0.0)
	_held = one
	_palm.set_shader_parameter(&"marks", Finale.marks())
	_palm.set_shader_parameter(&"healing", 0.0)
	_hiss.position = one.at
	_hiss.play()


## Once out it stays out.
func _let_go_of(one: P84Tower.Lit) -> void:
	_given = one
	_rests = 0.0
	Finale.give_up(one.id)
	Finale.of(self).get_parent().call(&"store")
	tower.close()
	tower.darken(one)
	_hiss.stop()
	sound("p84_out", one.at, 0.0)
	_smoke(one.at)
	create_tween().tween_property(_scenery, "embers", 0.24, 1.6).set_trans(Tween.TRANS_SINE)
	create_tween().tween_method(tower.dim, 1.0, 0.45, 1.6)
	await get_tree().create_timer(2.1, false).timeout
	flying = _scenery.flame(one.at + Vector3.UP * 0.1, 0.34, self)
	var light := lamp(Vector3(0, 0.5, 0), Color("#ffc070"), 1.6, 7.0, flying)
	light.distance_fade_enabled = false
	sound("p84_rise", one.at + Vector3.UP, -3.0)
	var up := create_tween()
	up.tween_property(flying, "position", one.at + Vector3(0, 1.75, 0), RISES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.9, false).timeout
	_hand.visible = false
	one.reach.leave()
	_held = null
	await up.finished
	await _fly()
	_arrive()


## Low over the terrace, up the stair between its lamps, and to the great one.
func _fly() -> void:
	var from := flying.position
	var way := Curve3D.new()
	way.add_point(from, Vector3.ZERO, Vector3(1.5, 1.2, 0.0))
	way.add_point(from.lerp(ON_STAIR, 0.55) + Vector3(0, 1.4, 1.0), Vector3(-2.5, 0, 0.6), Vector3(2.5, 0, -0.6))
	way.add_point(ON_STAIR, Vector3(-2.0, 0.3, 0.4), Vector3(1.6, 0.8, 0))
	way.add_point(Vector3(28.0, 5.6, -6.6), Vector3(-2.0, -1.2, 0), Vector3(1.4, 1.0, 0))
	way.add_point(P84Scenery.GREAT + Vector3(0, 0.7, 0), Vector3(-0.9, 0.6, 0), Vector3.ZERO)
	var lit: Array[int] = [0]
	var fly := create_tween()
	fly.tween_method(func(share: float) -> void:
		flying.position = way.sample_baked(share * way.get_baked_length(), true)
		while lit[0] < P84Scenery.LAMPS.size() and flying.position.x > P84Scenery.LAMPS[lit[0]].x - 0.4:
			_scenery.light_lamp(lit[0])
			lit[0] += 1, 0.0, 1.0, FLIES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await fly.finished


func _arrive() -> void:
	flying.queue_free()
	flying = null
	_scenery.light_lamp(P84Scenery.LAMPS.size())
	_shaking = SHAKES
	sound("p84_quake", Vector3(10, 2, -8), 2.0)
	sound("p84_gloria", Vector3(18, 6, -4), 1.0)
	for fall: CPUParticles3D in _falls:
		fall.emitting = true
	finish()
	create_tween().tween_property(_scenery, "embers", QUIET, 5.0).set_trans(Tween.TRANS_SINE)
	create_tween().tween_method(tower.dim, 0.45, 0.75, 5.0)
	get_tree().create_timer(SHAKES * 0.45, false).timeout.connect(func() -> void: _people().raise())
	get_tree().create_timer(SHAKES + 0.1, false).timeout.connect(func() -> void:
		player().rumble = 0.0
		create_tween().tween_property(_scenery, "gloria", 0.0, 6.0).set_trans(Tween.TRANS_SINE))


func _exit_tree() -> void:
	if _shaking > 0.0 and player() != null:
		player().rumble = 0.0


func _people() -> P84People:
	return get_parent().get_node(^"People") as P84People


func _make_hand() -> void:
	_hand = pivot(Vector3.ZERO)
	_palm = _scenery.paint("hand")
	_scenery.put("hand", _palm, Vector3.ZERO, _hand).visibility_range_end = 0.0
	_hand.visible = false


## Brings the hand over the flame, and down as the flame gets smaller.
func _hold_hand(share: float) -> void:
	_hand.visible = share > 0.01
	var back := _held.reach.side()
	var out := _held.out
	var right := Vector3.UP.cross(back).normalized()
	# It comes from the right, so that the flame is seen until the palm closes over it.
	var there := _held.at + Vector3.UP * lerpf(0.30, 0.12, out) + back * 0.13 + right * lerpf(0.13, 0.015, smoothstep(0.1, 0.9, out))
	var away := _held.at + back * 0.8 + Vector3.UP * 0.2 + right * 0.25
	_hand.position = away.lerp(there, share) + Vector3(sin(Time.get_ticks_msec() * 0.004), sin(Time.get_ticks_msec() * 0.0053), 0) * 0.002
	_hand.basis = Basis(right, Vector3.UP, back).rotated(right, -0.28).rotated(Vector3.UP, 0.22)
	_palm.set_shader_parameter(&"fire", 1.0 - out)
	_palm.set_shader_parameter(&"flame", to_global(_held.at + Vector3.UP * lerpf(0.2, 0.05, out)))


func _smoke(at: Vector3) -> void:
	var thread := _puffs(18, 2.6, 0.10)
	thread.position = at + Vector3.UP * 0.05
	thread.direction = Vector3.UP
	thread.spread = 5.0
	thread.initial_velocity_min = 0.25
	thread.initial_velocity_max = 0.45
	thread.gravity = Vector3(0.05, 0.05, -0.03)
	thread.explosiveness = 0.15
	thread.emitting = true
	get_tree().create_timer(6.0, false).timeout.connect(thread.queue_free)


## Dust that comes down from the beds of the cliff.
func _make_falls() -> void:
	for i: int in 5:
		var fall := _puffs(64, 5.0, 2.2, 0.85)
		fall.position = Vector3(-8.0 + i * 8.0, 8.4 if i < 4 else 6.5, -10.6 if i < 4 else -3.4)
		fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fall.emission_box_extents = Vector3(4.0, 0.5, 0.5)
		fall.direction = Vector3(0, 0, 1)
		fall.spread = 40.0
		fall.initial_velocity_min = 0.2
		fall.initial_velocity_max = 1.0
		fall.gravity = Vector3(0.1, -1.5, 0.2)
		fall.explosiveness = 0.45
		_falls.append(fall)


func _puffs(count: int, seconds: float, size: float, thick := 0.4) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _scenery.paint("puff", {"thick": thick})
	made.mesh = quad
	made.amount = count
	made.lifetime = seconds
	made.one_shot = true
	made.emitting = false
	made.scale_amount_min = size * 0.5
	made.scale_amount_max = size * 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	made.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(0, 1, 1, 0), Color(0.3, 1, 1, 1), Color(0.6, 1, 1, 0.7), Color(1, 1, 1, 0)])
	made.color_ramp = fade
	add_child(made)
	return made
