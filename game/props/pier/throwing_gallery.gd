class_name PierThrowingGallery
extends PierThrowingGame
## Duck Season: a shooting gallery with two chains of tin ducks, clay pipes, iron stars and a bell.
## There are three air rifles, and what each one does wrong it always does.

const SHOTS := 14
## What is wrong with each rifle: radians to the right and up, and seconds to pump it.
const FAULTS: Array[Vector3] = [Vector3(-0.0135, 0.0, 0.45), Vector3(0.0, -0.012, 0.45), Vector3(0, 0, 0.95)]
const TURN := 2.4 # The ducks go out of sight this far from the middle, and round.
const STARS: Array[Vector3] = [Vector3(-1.5, 2.44, -3.1), Vector3(0, 2.17, -3.1), Vector3(1.5, 2.44, -3.1)]
const STAR := 0.27
const BELL := Vector3(0, 2.62, -3.08)
const PLATE := 0.23
const HOLE := 0.036
const PIPE_SHELF := 1.885
const EARSHOT := 13.0
const PAY: Array[Vector2i] = [Vector2i(31, 15), Vector2i(28, 12), Vector2i(24, 10), Vector2i(20, 8), Vector2i(16, 7), Vector2i(13, 5), Vector2i(9, 3), Vector2i(5, 2)]

var shots_left := SHOTS
var points := 0
var rifle := 0
## Which pipes are still whole, and whether the bell can ring.
var pipes: Array[bool] = []
var bell_open := true
var rows: Array[Row] = []

var _is_near := false
var _pump := 0.0
var _kick := 0.0
var _ending := -1.0
var _pace := 0.0
var _spins: Array[float] = [0.0, 0.0, 0.0]
var _stars: Array[MeshInstance3D] = []
var _pipes: MultiMeshInstance3D
var _splats: MultiMeshInstance3D
var _splat := 0
var _shutter: Node3D
var _gun: Node3D
var _on_counter: Array[MeshInstance3D] = []
var _points_words: Label3D
var _shots_words: Label3D
var _bits: Bits
var _chain: AudioStreamPlayer3D


func _ready() -> void:
	set_up("shooting_gallery", "Shoot ducks", "Mouse  Aim      [Space] or click  Shoot      [Q]  Next rifle      [A] [D]  Lean      [Esc]  Stop",
			Vector3(4.6, 1.0, 0.4), Vector3(0, 1.46, -0.2), Vector3(0, 1.6, 0.3), Vector3(0, 1.62, -3.0), 62.0)
	_aim_most = Vector2(0.78, 0.36)
	_lean_most = 0.9
	rows = [Row.new(self, 11, 0.3, Vector3(0, 1.085, -2.32), -0.34, 1), Row.new(self, 14, 0.215, Vector3(0, 1.475, -2.72), 0.47, 2)]
	var star_dots: Array[Vector2] = []
	for i: int in 10:
		var turn := deg_to_rad(-90.0 + i * 36.0)
		star_dots.append(Vector2(200, 200) + Vector2(cos(turn), sin(turn)) * (199.0 if i % 2 == 0 else 84.0))
	var star_mesh := PierThrowingMesh.new().cut_out("star", star_dots, STAR, Transform3D(Basis.IDENTITY, Vector3(0, -STAR / 2.0, 0))).painted(PierThrowingMesh.sheet())
	for at: Vector3 in STARS:
		_stars.append(part(star_mesh, at))
	_build_bell()
	_build_pipes()
	var dot := PierThrowingMesh.new().rod(0.0065, 0.002, "#c9c7bd", Vector3.ZERO, Vector3(90, 0, 0), 7)
	_splats = PierThrowingMesh.many(self, dot.done(0.35, 0.4), SHOTS)
	_splats.custom_aabb = AABB(Vector3(-2.6, 0.5, -3.4), Vector3(5.2, 2.6, 1.4))
	_bits = Bits.new()
	add_child(_bits)
	var backdrop := MeshInstance3D.new()
	backdrop.mesh = PierThrowingMesh.new().whole(Vector2(5.08, 2.1), Transform3D(Basis.IDENTITY, Vector3(0, 1.94, -3.27))).painted(PierThrowingMesh.sheet("lake", 0.07))
	backdrop.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(backdrop)
	_build_rifles()
	_points_words = words("0", 0.13, Vector3(1.826, 2.46, -2.975), Color("dccfae"), "sign")
	_shots_words = words(str(SHOTS), 0.13, Vector3(2.174, 2.46, -2.975), Color("dccfae"), "sign")
	_chain = loop("loop_pier_throwing_ducks", Vector3(0, 1.1, -2.5), -14.0, EARSHOT)
	slate(Vector3(0.96, 1.035, -0.1), Vector3(-18, 0, 0))
	_reset()
	var watch := Timer.new()
	watch.wait_time = 0.5
	watch.autostart = true
	watch.timeout.connect(_notice)
	add_child(watch)
	set_process(true) # Once, to put the ducks in their places.


## The chain only runs while somebody is about.
func _notice() -> void:
	var somebody := get_tree().get_first_node_in_group(&"player") as Node3D
	_is_near = somebody != null and absf(somebody.global_position.y - global_position.y) < 2.5 and somebody.global_position.distance_to(global_position) < EARSHOT
	if _is_near and not _chain.playing:
		_chain.play()
		set_process(true)
	elif not _is_near and _chain.playing:
		_chain.stop()


func _start() -> void:
	_mark.hide()
	_pump = 0.3
	_kick = 0.0
	_show_rifle()


func _stop() -> void:
	_show_rifle()
	if shots_left < SHOTS and _ending < 0.0:
		_end_round()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and _pump <= 0.0:
		rifle = (rifle + 1) % FAULTS.size()
		_pump = 0.4
		sound("pier_throwing_pump", Vector3(0, 1.0, -0.2), -10.0, 0.8)
		_show_rifle()
	else:
		super(event)


func _press() -> void:
	if _pump > 0.0 or _ending >= 0.0:
		if _ending < 0.0 and _pump > 0.12:
			sound("pier_throwing_empty", Vector3(0, 1.4, 0), -16.0)
		return
	var fault := FAULTS[rifle]
	var way := Vector3(fault.x + randfn(0, 0.0012), fault.y + randfn(0, 0.0012), -1)
	var from := to_local(post.view.global_position)
	_pump = fault.z
	_kick = 1.0
	sound("pier_throwing_shot", from + Vector3(0, 0, -0.8), 0.0, randf_range(0.96, 1.04))
	get_tree().create_timer(0.16, false).timeout.connect(sound.bind("pier_throwing_pump", from + Vector3(0, -0.2, -0.4), -8.0, 0.45 / fault.z * 0.4 + 0.6))
	shots_left -= 1
	shoot(from, to_local(post.view.to_global(way)) - from)
	_count()
	if shots_left == 0:
		_end_round()


## Sends a pellet from a place along a way, both from the prop's origin. Says what it hit.
func shoot(from: Vector3, way: Vector3) -> String:
	for i: int in 2:
		var board := _meet(from, way, [-2.2, -2.6][i] as float)
		var top := [1.12, 1.5][i] as float
		if board.y < top or (absf(board.x) > 2.2 and board.y < top + 0.44):
			return _miss(board)
		var place := _meet(from, way, rows[i].place.z)
		var duck := rows[i].struck(place)
		if duck >= 0:
			rows[i].knock(duck)
			points += rows[i].worth
			sound("pier_throwing_tin_%d" % (randi() % 3), place, 0.0, (1.0 if i == 0 else 1.22) * randf_range(0.96, 1.05))
			return "duck"
	var far := _meet(from, way, BELL.z)
	if Vector2(far.x - BELL.x, far.y - BELL.y).length() < PLATE / 2.0:
		if bell_open and Vector2(far.x - BELL.x, far.y - BELL.y).length() < HOLE:
			points += 5
			bell_open = false
			sound("pier_throwing_bell", BELL, 3.0)
			create_tween().tween_property(_shutter, "rotation:z", 0.0, 0.18).set_delay(0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			return "bell"
		sound("pier_throwing_tin_1", far, -3.0, 1.5)
		return _miss(far, false)
	for i: int in STARS.size():
		if Vector2(far.x - STARS[i].x, far.y - STARS[i].y).length() < STAR * 0.36:
			if absf(_spins[i]) < 6.0: # One still whirling is only being shown off to.
				points += 2
			_spins[i] = (24.0 if far.x > STARS[i].x else -24.0) * randf_range(0.8, 1.2)
			sound("pier_throwing_star", far, -1.0, randf_range(0.94, 1.06))
			return "star"
	for i: int in pipes.size():
		var at := _pipe_at(i)
		if pipes[i] and absf(far.x - at.x) < 0.032 and far.y > at.y - 0.01 and far.y < at.y + 0.16:
			pipes[i] = false
			points += 1
			_draw_pipes()
			_bits.burst(at + Vector3(0, 0.08, 0), Color("c9bfa9"), 0.9)
			sound("pier_throwing_pipe", far)
			return "pipe"
	return _miss(_meet(from, way, -3.265))


func _miss(at: Vector3, with_tick := true) -> String:
	if absf(at.x) < 2.55 and at.y < 2.95 and at.y > 0.9:
		_splats.multimesh.set_instance_transform(_splat, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.028)))
		_splat = (_splat + 1) % SHOTS
	if with_tick:
		sound("pier_throwing_tick", at, -2.0, randf_range(0.9, 1.15))
	return ""


static func _meet(from: Vector3, way: Vector3, z: float) -> Vector3:
	return from + way * ((z - from.z) / minf(way.z, -0.05))


func _is_busy() -> bool:
	return _is_near or _ending >= 0.0


func _sway() -> Vector2:
	return _wander(0.0016)


func _tick(delta: float) -> void:
	_pace = move_toward(_pace, 1.0 if post.in_use() else 0.45, delta * 0.6)
	_chain.pitch_scale = 0.6 + 0.4 * _pace
	_chain.volume_db = lerpf(-20.0, -11.0, _pace)
	for row: Row in rows:
		if row.move(delta, _pace):
			sound("pier_throwing_spring", Vector3(TURN * signf(-row.speed), row.place.y, row.place.z), -16.0, 0.9)
	for i: int in 3:
		if _spins[i] != 0.0:
			_stars[i].rotation.z += _spins[i] * delta
			_spins[i] = move_toward(_spins[i], 0.0, delta * (3.0 + absf(_spins[i]) * 0.8))
	_bits.tick(delta)
	_pump = maxf(_pump - delta, 0.0)
	_kick = maxf(_kick - delta * 5.0, 0.0)
	if _gun.visible:
		var slow := FAULTS[rifle].z
		var work := sin(PI * clampf(_pump / slow, 0.0, 1.0)) if _pump > 0.0 else 0.0
		_gun.position = Vector3(0, -0.0015 - 0.05 * work, -0.27 + 0.035 * _kick)
		_gun.rotation = Vector3(0.03 * _kick - 0.1 * work, 0, -0.16 * work)
	if _ending >= 0.0:
		_ending += delta
		if _ending > 1.8:
			_reset()


func _end_round() -> void:
	if post.in_use() or points > 0:
		var tickets := 1
		for step: Vector2i in PAY:
			if points >= step.x:
				tickets = step.y
				break
		if tickets >= 8:
			sound("pier_bell", Vector3(0, 2.5, -1), -6.0)
		finish(points, tickets)
	_ending = 0.0
	set_process(true)


func _reset() -> void:
	_ending = -1.0
	shots_left = SHOTS
	points = 0
	pipes.resize(8)
	pipes.fill(true)
	_draw_pipes()
	if not bell_open:
		bell_open = true
		create_tween().tween_property(_shutter, "rotation:z", 2.6, 0.4).set_trans(Tween.TRANS_SINE)
	for i: int in SHOTS:
		_splats.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -3.0)))
	_splat = 0
	_count()


func _count() -> void:
	_points_words.text = str(points)
	_shots_words.text = str(shots_left)


func _show_rifle() -> void:
	_gun.visible = post.in_use()
	for i: int in 3:
		_on_counter[i].visible = not post.in_use() or i != rifle


# Building

func _build_bell() -> void:
	var round_dots: Array[Vector2] = []
	for i: int in 28:
		round_dots.append(Vector2(200, 200) + Vector2.from_angle(TAU * i / 28.0) * 199.0)
	var made := PierThrowingMesh.new().cut_out("plate", round_dots, PLATE, Transform3D(Basis.IDENTITY, Vector3(0, -PLATE / 2.0, 0)))
	part(made.painted(PierThrowingMesh.sheet()), BELL)
	_shutter = pivot(BELL + Vector3(0, 0.075, 0.006))
	var lid := PierThrowingMesh.new().rod(0.045, 0.003, "#6b4430", Vector3(0, -0.075, 0), Vector3(90, 0, 0), 18).box(Vector3(0.02, 0.06, 0.003), "#6b4430", Vector3(0, -0.03, 0)).rod(0.008, 0.008, "#8a7446", Vector3.ZERO, Vector3(90, 0, 0), 8)
	part(lid.done(0.8), Vector3.ZERO, _shutter)
	_shutter.rotation.z = 2.6


func _pipe_at(i: int) -> Vector3:
	return Vector3((-0.95 if i < 4 else 0.95) + (i % 4 - 1.5) * 0.2, PIPE_SHELF, -3.1)


func _build_pipes() -> void:
	var made := PierThrowingMesh.new()
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.021, 0.018), Vector2(0.023, 0.036), Vector2(0.02, 0.05), Vector2(0.016, 0.05), Vector2(0.016, 0.03), Vector2(0, 0.024)]), null, 12), "#c9bfa9", Vector3(0.008, 0.004, 0))
	made.add(Shapes.tube(PackedVector3Array([Vector3(-0.006, 0.012, 0), Vector3(-0.018, 0.03, 0), Vector3(-0.02, 0.07, 0), Vector3(-0.01, 0.165, 0)]), 0.0055, null, 7), "#c4b99f")
	_pipes = PierThrowingMesh.many(self, made.done(0.85), 8)


func _draw_pipes() -> void:
	for i: int in 8:
		_pipes.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(i * 2.0) * 0.35) if pipes[i] else Basis.from_scale(Vector3.ONE * 0.0001), _pipe_at(i)))


func _build_rifles() -> void:
	for i: int in 3:
		var lying := part(rifle_mesh(i), Vector3(-1.15 + i * 1.15, 0.992, -0.31))
		lying.rotation = Vector3(0, -PI / 2.0 + [0.07, -0.05, 0.1][i] as float, PI / 2.0)
		_on_counter.append(lying)
	_gun = pivot(Vector3(0, 0, -0.27), post.view)
	part(rifle_mesh(0), Vector3.ZERO, _gun)
	var left := part(glove(), Vector3(-0.002, -0.076, -0.28), _gun)
	left.rotation_degrees = Vector3(26, -40, -12)
	_gun.hide()


## An old lever air rifle, pointing at -Z. The origin is in its rear sight, level with the front bead.
static func rifle_mesh(which: int) -> ArrayMesh:
	var made := PierThrowingMesh.new()
	var wood := ["#4b382a", "#3f3128", "#574232"][which] as String
	var iron := "#33353a"
	var along := Vector3(90, 0, 0)
	made.rod(0.0085, 0.56, iron, Vector3(0, -0.021, -0.3), along, 12)
	made.rod(0.0105, 0.02, "#5e5e5a", Vector3(0, -0.021, -0.572), along, 12)
	made.rod(0.0065, 0.4, "#4c4943", Vector3(0, -0.0385, -0.22), along, 10) # The tube that holds the pellets
	made.box(Vector3(0.0022, 0.011, 0.007), "#8a8f8c", Vector3(0, -0.0065, -0.56)) # Bead
	made.ball(Vector3.ONE * 0.0052, "#e0cd8c", Vector3(0, -0.0015, -0.558), 8)
	for side: float in [-1.0, 1.0]: # Rear notch
		made.box(Vector3(0.0035, 0.007, 0.003), iron, Vector3(side * 0.0062, -0.0042, 0.0))
	made.box(Vector3(0.0159, 0.004, 0.004), iron, Vector3(0, -0.0095, 0.0))
	made.box(Vector3(0.003, 0.012, 0.012), iron, Vector3(0, -0.016, 0.0))
	made.add(Blocks.rounded_mesh(Vector3(0.019, 0.042, 0.17), 0.007, "#ffffff"), iron, Vector3(0, -0.045, 0.045)) # Action
	made.add(Blocks.rounded_mesh(Vector3(0.026, 0.028, 0.19), 0.011, "#ffffff"), wood, Vector3(0, -0.052, -0.16))
	var stock := PackedVector2Array([Vector2(0.115, -0.036), Vector2(0.16, -0.05), Vector2(0.22, -0.068), Vector2(0.42, -0.072), Vector2(0.43, -0.185), Vector2(0.24, -0.112), Vector2(0.17, -0.092), Vector2(0.115, -0.066)])
	made.add(Shapes.prism(stock, 0.026, null), wood, Vector3.ZERO, Vector3(0, -90, 0))
	made.box(Vector3(0.028, 0.116, 0.008), "#1f1c1a", Vector3(0, -0.128, 0.429))
	made.add(Shapes.tube(PackedVector3Array([Vector3(0, -0.063, 0.02), Vector3(0, -0.1, 0.035), Vector3(0, -0.112, 0.08), Vector3(0, -0.105, 0.12), Vector3(0, -0.085, 0.135)]), 0.0035, null, 7), iron)
	made.box(Vector3(0.004, 0.028, 0.006), iron, Vector3(0, -0.08, 0.075), Vector3(18, 0, 0))
	for i: int in which + 1: # Its number in brass tacks
		made.rod(0.0045, 0.0285, "#a8874a", Vector3(0, -0.1, 0.27 + i * 0.018), Vector3(0, 0, 90), 8)
	return made.done(0.6, 0.1)


## Ducks on a chain that goes along behind the waves, round the end and back underneath.
class Row:
	var place: Vector3
	var speed: float
	var worth: int
	var wide: float
	## How far over each duck has gone, from 0 to 1, and whether it was hit.
	var over: Array[float] = []
	var is_down: Array[bool] = []
	var _along := 0.0
	var _outline := PackedVector2Array()
	var _ducks: MultiMeshInstance3D

	func _init(home: PierThrowingGallery, count: int, width: float, at: Vector3, pace: float, points_each: int) -> void:
		place = at
		speed = pace
		worth = points_each
		wide = width
		var foot := 42.0 / 512.0 * width
		var facing := -signf(pace) * width # They are painted looking left.
		for dot: Vector2 in PierThrowingMesh.DUCK:
			_outline.append(Vector2((dot.x - 256.0) / 512.0 * facing, (340.0 - dot.y) / 512.0 * width - foot))
		_ducks = PierThrowingMesh.many(home, PierThrowingMesh.new().cut_out("duck", PierThrowingMesh.DUCK, facing, Transform3D.IDENTITY, 0.005, foot).painted(PierThrowingMesh.sheet()), count)
		_ducks.custom_aabb = AABB(at + Vector3(-TURN - 0.2, -0.1, -0.3), Vector3(TURN * 2.0 + 0.4, 0.5, 0.6))
		over.resize(count)
		over.fill(0.0)
		is_down.resize(count)
		is_down.fill(false)
		move(0.0, 0.0)

	## Where a duck is now, from the gallery's origin.
	func at(duck: int) -> Vector3:
		var x := fposmod(_along + duck * TURN * 2.0 / over.size(), TURN * 2.0) - TURN
		return place + Vector3(x, 0.007 * sin(x * 9.0), 0)

	func struck(point: Vector3) -> int:
		for i: int in over.size():
			var duck := at(i)
			if not is_down[i] and Geometry2D.is_point_in_polygon(Vector2(point.x - duck.x, point.y - duck.y), _outline):
				return i
		return -1

	func knock(duck: int) -> void:
		is_down[duck] = true

	## True if a duck stood up again just now.
	func move(delta: float, pace: float) -> bool:
		var stood := false
		var before := _along
		_along = fposmod(_along + speed * pace * delta, TURN * 2.0)
		for i: int in over.size():
			if is_down[i] and delta > 0.0:
				var was := fposmod(before + i * TURN * 2.0 / over.size(), TURN * 2.0)
				var now := fposmod(_along + i * TURN * 2.0 / over.size(), TURN * 2.0)
				if absf(now - was) > TURN: # Round the end, where a spring stands it up.
					is_down[i] = false
					stood = true
			over[i] = move_toward(over[i], 1.0 if is_down[i] else 0.0, delta * 7.0)
			var fallen := over[i] * over[i]
			var tip := -1.45 * fallen + (0.12 * sin(over[i] * 20.0) if over[i] > 0.0 and over[i] < 1.0 else 0.0)
			_ducks.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, tip), at(i)))
		return stood
