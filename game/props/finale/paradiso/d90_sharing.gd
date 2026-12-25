class_name D90Sharing
extends FinaleAct
## One flame burns in the great clock, in the hand of a statue at its middle. The player takes
## the taper and lights any one of the twenty-four lamps. The flame leaps from it to its
## neighbors, both ways round, and across to the other ring. When all burn the clock starts,
## and the wheel before the way on turns until its opening is at the foot.

const HAND := Vector3(-0.27, 2.34, 0.70) ## The statue's, where the taper stands.
const HELD := Vector3(0.27, -0.27, -0.62)
const FLAME_AT := Vector3(0, 0.30, 0)
const SPARKS := 30 ## In each leap.
const LEAPS := 6 ## At once.
const BACK := Vector3(0, 1.85, 36.5) ## Where whoever falls stands again.
const REST := 1.5 ## Seconds between the last lamp and the clock.
const STARTING := 15.0 ## Seconds until the way is open.
const TICKING := -13.0 ## How loud the running clock is.
const STRIKES: Array[float] = [0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0]

const DIM := {"above": [Color("#3a4c8c"), 0.58], "below": [Color("#5a3a20"), 0.36], "key_a": [Color("#ffc983"), 0.31], "key_b": [Color("#ffb45c"), 0.42]}
const BRIGHT := {"above": [Color("#a9a4a8"), 0.42], "below": [Color("#d08a3c"), 0.34], "key_a": [Color("#ffd694"), 0.60], "key_b": [Color("#ffb860"), 0.55]}

var carried := false
var hall: D90Hall

var _taper: Node3D
var _fire: MultiMeshInstance3D
var _halo: FinaleSouls
var _take: Interactable
var _lamps: Array[Interactable] = []
var _sparks: FinaleSouls
var _script: Array[Dictionary] = [] # The leaps to come: from, to, at, takes.
var _time := -1.0 # Since the first lamp was lit.
var _started := -1.0 # Since the clock began.
var _struck := 0
var _flare := PackedFloat32Array()
var _ripple := 0.0
var _from := Vector3.ZERO # Where the ripple began.
var _ticking: AudioStreamPlayer3D


func _build() -> void:
	hall = D90Hall.of(self)
	_flare.resize(24)
	_stand_statue()
	for i: int in 24:
		var lamp_ := handle("Light the lamp", Vector3(2.7, 5.4, 2.7), D90Hall.foot(i) + Vector3.UP * 2.7, func(_player: Player) -> void: light(i))
		lamp_.name = "Lamp%d" % i
		_lamps.append(lamp_)
	_allow_lamps(false)
	var nowhere: Array[Vector3] = []
	nowhere.resize(SPARKS * LEAPS)
	nowhere.fill(Vector3.UP * 3.0)
	_sparks = FinaleSouls.crowd(nowhere, Color("#ffcf80"), 0.3)
	_sparks.value(&"least", 0.0) # Those that rest are not to be seen.
	_sparks.value(&"drift", 0.0)
	_sparks.value(&"rays", 0.0)
	_sparks.value(&"ring", 0.0)
	_sparks.roam(Vector3(0, 5, 0), 26.0)
	add_child(_sparks)
	_clear_sparks()
	add_child(FinaleMotes.new())
	loop("loop_finale_paradiso", Vector3(0, 6, 0), -14.0, 90.0).play()
	_ticking = loop("loop_d90_clock", D90Hall.DOOR, -60.0, 90.0)
	_shine(0.0)


func _show_done() -> void:
	for i: int in 24:
		hall.lit[i] = 1.0
	hall.going = 1.0
	hall.wave = 100.0
	hall.awake = 1.0
	hall.third = 1.0
	hall.crowns.z = D90Hall.RISEN[0]
	hall.crowns.w = D90Hall.RISEN[1]
	hall.turn_door(0.0)
	hall.set_open(true)
	hall.show_all()
	_allow_lamps(false)
	_shine(1.0)
	_started = STARTING + 10.0
	_ticking.volume_db = TICKING
	_ticking.play()


## Whoever gets out of the hall or under its floor is put back before the gate.
func _physics_process(_delta: float) -> void:
	var at := player_at()
	if at.y < -4.0 and not Finale.of(self).crossing:
		player().place(to_global(BACK), 0.0, 0.0)


## Where the player should turn: to the flame, then to the nearest lamp.
func focus() -> Vector3:
	if not carried:
		return _taper.global_position + Vector3.UP * 0.2
	var best := Vector3.ZERO
	var near := 1e9
	for i: int in 24:
		var at := D90Hall.foot(i) + Vector3.UP * 5.6
		if at.distance_to(player_at()) < near:
			near = at.distance_to(player_at())
			best = at
	return to_global(best)


func is_sharing() -> bool:
	return _time >= 0.0


## Lights the first lamp. The rest follow by themselves.
func light(i: int) -> void:
	if not carried or is_sharing() or is_done():
		return
	_allow_lamps(false)
	_dip()
	sound("d90_light", D90Hall.foot(i) + Vector3.UP * 3.0, -4.0)
	_script = leaps(i)
	_time = 0.0
	_flare[i] = 1.0


## When the flame goes where, in order. It runs both ways round the ring, over to the other one, and round that
## the other way, quicker and quicker.
static func leaps(first: int) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var ring := first / 12
	var i := first % 12
	var at := 0.7
	var step := 0.85
	for k: int in 6:
		for way: int in [1, -1]:
			made.append({"from": ring * 12 + posmod(i + way * k, 12), "to": ring * 12 + posmod(i + way * (k + 1), 12), "at": at, "takes": step})
		at += step
		step *= 0.88
	var other := 1 - ring
	var far := posmod(i + 6, 12)
	made.append({"from": ring * 12 + far, "to": other * 12 + far, "at": at, "takes": 0.8})
	at += 0.8
	step = 0.5
	for k: int in 6:
		for way: int in [-1, 1]:
			made.append({"from": other * 12 + posmod(far + way * k, 12), "to": other * 12 + posmod(far + way * (k + 1), 12), "at": at, "takes": step})
		at += step
		step *= 0.84
	return made


func _process(delta: float) -> void:
	_hold_taper(delta)
	if _ripple > 0.0:
		_ripple = maxf(_ripple - delta / 3.5, 0.0)
		hall.tell(&"pale", Vector4(_from.x, _from.y, _from.z, _ripple))
	if _time >= 0.0 and _started < 0.0:
		_time += delta
		_run_flames(delta)
	elif _started >= 0.0 and _started < STARTING + 9.0:
		var before := _started
		_started += delta
		_run_clock(before, _started)


## A ring of light that runs outward from a place in the world.
func ripple(from: Vector3) -> void:
	_from = from
	_ripple = 1.0


func _run_flames(delta: float) -> void:
	_clear_sparks()
	var used := 0
	var last := 0.0
	for leap: Dictionary in _script:
		var start: float = leap.at
		var takes: float = leap.takes
		last = maxf(last, start + takes)
		var part_ := (_time - start) / takes
		if part_ < 0.0 or part_ > 1.35:
			continue
		if used < LEAPS:
			_throw(used, hall.soul_at(leap.from), hall.soul_at(leap.to), part_)
			used += 1
		if part_ >= 1.0 and _flare[leap.to] <= 0.0:
			_flare[leap.to] = 1.0
			sound("d90_catch", hall.soul_at(leap.to), -7.0, 0.84 + 0.05 * _count_lit())
	for i: int in 24:
		if _flare[i] > 0.0:
			var was := _flare[i]
			_flare[i] = move_toward(_flare[i], 3.0, delta * 1.5)
			if was < 3.0:
				# It flares up and settles.
				var t := _flare[i] - 1.0
				hall.burn(i, minf(t * 5.0, 1.0) * (1.0 + 0.7 * sin(minf(t, 1.0) * PI)))
	_shine(0.10 * _count_lit() / 24.0)
	if _time > last + REST:
		_clear_sparks()
		_started = 0.0
		_strike(0)


func _count_lit() -> int:
	var count := 0
	for value: float in _flare:
		if value > 0.0:
			count += 1
	return count


## The gold light goes out from the middle, the lights rise and turn, the sun wakes and the door's wheel comes round.
func _run_clock(before: float, now: float) -> void:
	if _struck < STRIKES.size() and now >= STRIKES[_struck]:
		_strike(_struck)
	var ease_ := func(from: float, to: float) -> float: return smoothstep(from, to, now)
	hall.going = ease_.call(0.2, 6.0) * (1.0 + 2.2 * (1.0 - ease_.call(6.0, 16.0)))
	if not _ticking.playing:
		_ticking.play()
	_ticking.volume_db = linear_to_db(maxf(ease_.call(0.5, 6.0), 0.001)) + TICKING
	hall.wave = 70.0 * pow(clampf(now / 9.0, 0.0, 1.0), 1.4) + 30.0 * ease_.call(8.0, 12.0)
	hall.tell(&"wave", hall.wave)
	hall.crowns.z = lerpf(D90Hall.BOWL[0], D90Hall.RISEN[0], ease_.call(0.8, 6.0))
	hall.crowns.w = lerpf(D90Hall.STEPS[1] + D90Hall.BOWL[1], D90Hall.RISEN[1], ease_.call(1.6, 7.0))
	hall.open_eyes(ease_.call(3.0, 5.5))
	hall.show_third(ease_.call(9.0, 17.0))
	if now < 8.0:
		for i: int in 24: # Their flames grow small as the lights leave them.
			hall.burn(i, 1.0)
	_shine(lerpf(0.10, 1.0, ease_.call(1.0, 10.0)))
	# Half a turn in nineteen beats, each a tooth.
	if before < STARTING:
		var beats := clampf((now - 4.0) / (STARTING - 5.0), 0.0, 1.0) * 19.0
		var whole := floorf(beats)
		hall.turn_door(-PI + (whole + smoothstep(0.35, 0.95, beats - whole)) * D90Hall.TOOTH)
		if floorf(clampf((before - 4.0) / (STARTING - 5.0), 0.0, 1.0) * 19.0) < whole:
			sound("d90_tooth", D90Hall.DOOR + Vector3(0, -2, 1), -6.0)
		if now >= STARTING:
			hall.turn_door(0.0)
			hall.set_open(true)
			finish()


func _strike(which: int) -> void:
	_struck = which + 1
	sound("d90_strike_%d" % (which % 4 + 1), Vector3(0, 14, -20), 0.0)
	ripple(to_global(Vector3(0, 6, 0)))


## The light and air of the level, from the half shade (0) to full gold (1).
func _shine(amount: float) -> void:
	var ground := FinaleGround.of(self)
	for which: String in DIM:
		var from: Array = DIM[which]
		var to: Array = BRIGHT[which]
		ground.shine(which, (from[0] as Color).lerp(to[0], amount), lerpf(from[1], to[1], amount))
	if ground.air != null:
		ground.air.fog_light_color = Color("#1a2450").lerp(Color("#b98848"), amount)
		ground.air.fog_light_energy = lerpf(0.5, 0.55, amount)
		ground.air.fog_density = lerpf(0.006, 0.0016, amount)


func _throw(slot: int, from: Vector3, to: Vector3, part_: float) -> void:
	var high := 0.9 + from.distance_to(to) * 0.16
	for k: int in SPARKS:
		var lag := pow(k / float(SPARKS), 1.5) * 0.35
		var t := clampf(part_ - lag, 0.0, 1.0)
		var size := 0.0
		if part_ - lag > 0.0 and part_ - lag < 1.0:
			size = lerpf(0.62, 0.12, k / float(SPARKS))
		var at := from.lerp(to, t) + Vector3.UP * sin(t * PI) * high
		# They part from the first one, more the later they come.
		var off := Vector3(sin(k * 12.9), sin(k * 7.7), sin(k * 23.1)) * 0.5 * lag * sin(t * PI) * 2.0
		_sparks.put(slot * SPARKS + k, at + off, size)


func _clear_sparks() -> void:
	for i: int in SPARKS * LEAPS:
		_sparks.put(i, _sparks.places[i], 0.0)


func _allow_lamps(yes: bool) -> void:
	for lamp_: Interactable in _lamps:
		lamp_.enabled = yes
		lamp_.collision_layer = Interactable.LAYER if yes else 0


func _stand_statue() -> void:
	var giver := FinaleFigures.one("d90_giver", hall.person({&"figure_color": Color("#e9dcc4"), &"figure_metal": 0.0, &"veins": 0.4, &"marks": 0.4, &"pits": 0.25}))
	giver.position = Vector3(0, 0.45, 0)
	giver.scale = Vector3.ONE * 1.3
	add_child(giver)
	hall.put("socle", hall.gold(), Vector3(0, 0.45, 0), self)
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 2.3
	solid.shape = shape
	solid.position = Vector3(0, 1.6, 0)
	add_child(solid)
	_taper = Node3D.new()
	_taper.position = HAND
	add_child(_taper)
	var stick := MeshInstance3D.new()
	stick.mesh = D90Hall.thing("taper")
	stick.material_override = hall.gold()
	_taper.add_child(stick)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.1), Vector3.ZERO))
	many.set_instance_custom_data(0, Color(1, 0, 0, 0))
	_fire = MultiMeshInstance3D.new()
	_fire.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = D90Hall.FLAME
	_fire.material_override = paint
	_fire.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	_fire.position = FLAME_AT - Vector3.UP * 0.04
	_taper.add_child(_fire)
	_halo = FinaleSouls.one(FLAME_AT + Vector3.UP * 0.06, Color("#ffb65c"), 1.3)
	_halo.value(&"energy", 1.3)
	_halo.value(&"least", 0.045)
	_halo.value(&"drift", 0.0)
	_halo.value(&"ring", 0.3)
	_taper.add_child(_halo)
	_take = handle("Take the taper", Vector3(0.7, 1.3, 0.8), HAND + Vector3(0, -0.15, 0.05), func(_player: Player) -> void: take())
	_take.name = "Taper"


## Out of the statue's hand, or back into it.
func take() -> void:
	carried = not carried
	_take.prompt = "Put the taper back" if carried else "Take the taper"
	var from := _taper.global_transform
	_taper.get_parent().remove_child(_taper)
	if carried:
		player().camera.add_child(_taper)
		sound("d90_take", HAND, -8.0)
	else:
		add_child(_taper)
	_taper.global_transform = from
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_taper, "position", HELD if carried else HAND, 0.8)
	create_tween().tween_property(_halo, "scale", Vector3.ONE * (0.3 if carried else 1.0), 0.8)
	if not is_sharing() and not is_done():
		_allow_lamps(carried)


## Holds it out to a lamp for a moment.
func _dip() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_taper, "position", Vector3(0.10, 0.02, -0.95), 0.45)
	tween.tween_interval(0.25)
	tween.tween_property(_taper, "position", HELD, 0.8)


func _exit_tree() -> void:
	if carried and is_instance_valid(_taper):
		_taper.queue_free()


func _hold_taper(delta: float) -> void:
	if carried: # Upright, whichever way the player looks.
		var turn := Basis(Vector3.UP, player().camera.global_basis.get_euler().y) * Basis(Vector3.BACK, 0.10)
		_taper.global_basis = Basis(_taper.global_basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), 1.0 - exp(-14.0 * delta)))
	var at := _taper.to_global(FLAME_AT)
	hall.tell(&"taper", Vector4(at.x, at.y, at.z, 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.011)))


## The flame, in the world.
func flame_at() -> Vector3:
	return _taper.to_global(FLAME_AT)

