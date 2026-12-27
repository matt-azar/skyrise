class_name PierThrowingRings
extends PierThrowingGame
## Ring toss: six wooden rings, forty bottles, and very little room to spare.

const ACROSS := 9
const DEEP := 5
const GAP := Vector2(0.128, 0.142)
const MIDDLE := Vector3(0, 0.715, -1.64) # Under the middle of the bottles.
const TALL := 0.25
const NECK := 0.0145
const HOOP := 0.044 # From a ring's middle to the middle of its cord.
const CORD := 0.0065
const HAND := Vector3(0.17, -0.155, -0.5)
const HOPS := 5
const TICKETS: Array[int] = [1, 2, 4, 6, 8, 10, 12]

var rings_left := 6
var caught := 0
var points := 0
var golden: Array[int] = []

var _drawn := -1.0
var _fling := -1.0
var _rings: Array[MeshInstance3D] = []
var _flying := -1 # Which ring is in the air.
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _tilt := Vector3.ZERO
var _spin := 0.0
var _hops := 0
var _ending := -1.0
var _hand: Node3D
var _ring_in_hand: MeshInstance3D
var _bottles: MultiMeshInstance3D
var _taken: Dictionary[int, int] = {} # Rings already on each bottle.


func _ready() -> void:
	set_up("ring_toss", "Toss rings", "Mouse  Aim      [A] [D]  Lean      Hold [Space] or click  Draw back, let go when the circle closes      [Esc]  Stop",
			Vector3(1.8, 1.0, 0.4), Vector3(0, 1.46, -0.2), Vector3(0, 1.62, 0.5), Vector3(0, 1.0, -1.66), 48.0)
	_aim_most = Vector2(0.34, 0.24)
	var glass := PierThrowingMesh.new()
	glass.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.12), Vector2(0.031, 0.142),
			Vector2(0.0165, 0.168), Vector2(0.0125, 0.19), Vector2(0.0125, 0.232), Vector2(NECK, 0.234), Vector2(NECK, 0.248), Vector2(0.011, TALL), Vector2(0.008, 0.24), Vector2(0, 0.236)]), null, 12), "#ffffff")
	_bottles = PierThrowingMesh.many(self, glass.done(0.16), ACROSS * DEEP, true)
	golden = [13, 24, 31]
	for i: int in ACROSS * DEEP:
		var turn := Basis(Vector3.UP, i * 1.7)
		_bottles.multimesh.set_instance_transform(i, Transform3D(turn, spot(i)))
		var tint := Color("a98a3c") if i in golden else [Color("4d6a48"), Color("5a7352"), Color("6a5a3a"), Color("52696a")][(i * 7 + i / 5) % 4] as Color
		_bottles.multimesh.set_instance_color(i, tint)
	var cord := PierThrowingMesh.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = HOOP - CORD
	hoop.outer_radius = HOOP + CORD
	hoop.rings = 22
	hoop.ring_segments = 7
	cord.add(hoop, "#a4553f")
	cord.box(Vector3(0.016, 0.0145, 0.0155), "#cdbf9c", Vector3(HOOP, 0, 0)) # Tape over the join
	var mesh := cord.done(0.8)
	for i: int in 6:
		_rings.append(part(mesh, Vector3.ZERO))
	_hand = pivot(HAND, post.view)
	part(glove(), Vector3.ZERO, _hand)
	_ring_in_hand = part(mesh, Vector3(0.0, 0.004, -0.075), _hand)
	_ring_in_hand.rotation.z = 0.1
	_hand.hide()
	_clear()
	slate(Vector3(-0.24, 1.035, -0.262), Vector3(-18, 0, 0))


## Where a bottle stands.
func spot(bottle: int) -> Vector3:
	return MIDDLE + Vector3((bottle % ACROSS - (ACROSS - 1) / 2.0) * GAP.x, 0, (floorf(float(bottle) / ACROSS) - (DEEP - 1) / 2.0) * GAP.y)


## Tosses a ring at a point, from the prop's origin. `power` is 1 for a good arm.
func toss_at(to: Vector3, power := 1.0) -> void:
	if rings_left <= 0 or _flying >= 0 or _ending >= 0.0:
		return
	_flying = 6 - rings_left
	rings_left -= 1
	_hops = 0
	_at = to_local(post.view.to_global(Vector3(0.05, -0.12, -0.55)))
	_speed = toss(_at, to, 0.52) * lerpf(0.66, 1.0, power)
	_tilt = Vector3(randf_range(-0.1, 0.1), 0, randf_range(-0.1, 0.1))
	_spin = randf_range(9.0, 13.0)
	sound("pier_throwing_whoosh", _at, -12.0, randf_range(1.25, 1.4))
	set_process(true)


func _start() -> void:
	_hand.show()
	_mark.show()
	_drawn = -1.0
	_fling = -1.0


func _stop() -> void:
	_hand.hide()
	_drawn = -1.0
	_fling = -1.0
	if rings_left < 6 and _flying < 0 and _ending < 0.0:
		_end_round()


func _press() -> void:
	if _fling < 0.0 and _flying < 0 and rings_left > 0 and _ending < 0.0:
		_drawn = 0.0


func _let_go() -> void:
	if _drawn >= 0.0 and _fling < 0.0:
		_fling = 0.0


func _is_busy() -> bool:
	return _flying >= 0 or _ending >= 0.0


func _tick(delta: float) -> void:
	_move_hand(delta)
	var left := minf(delta, 0.1)
	while _flying >= 0 and left > 0.0:
		var step := minf(left, 1.0 / 240.0)
		left -= step
		_fly(step)
	if _ending >= 0.0:
		_ending += delta
		if _ending > 1.6:
			_ending = -1.0
			_clear()


func _move_hand(delta: float) -> void:
	if not post.in_use():
		return
	var power := 0.0
	if _drawn >= 0.0:
		if _fling < 0.0:
			_drawn += delta
		power = strength(_drawn)
	var ready := _flying < 0 and rings_left > 0 and _ending < 0.0
	_show_mark(power, 0.55 if ready else 0.0)
	var back := minf(power, 1.1)
	var place := HAND + Vector3(0.02, -0.05, 0.16) * back
	var turn := Vector3(-0.35 * back, 0.7 * back, 0)
	if _fling >= 0.0:
		_fling += delta / 0.36
		var go := clampf(_fling * 2.2, 0.0, 1.0)
		place = place.lerp(Vector3(0.06, -0.1, -0.68), ease(go, 0.7))
		turn = turn.lerp(Vector3(0.35, -0.3, 0), go)
		if go >= 0.7 and _ring_in_hand.visible:
			_ring_in_hand.hide()
			var miss := Vector2(randfn(0, 0.011), randfn(0, 0.013))
			toss_at(aimed_at(Plane(Vector3.UP, MIDDLE.y + TALL)) + Vector3(miss.x, 0, miss.y), power)
		if _fling >= 1.0:
			_fling = -1.0
			_drawn = -1.0
	elif not ready:
		place += Vector3(0, -0.3, 0.1)
	else:
		_ring_in_hand.show()
	_hand.position = _hand.position.lerp(place, 1.0 - exp(-(40.0 if _fling >= 0.0 else 13.0) * delta))
	_hand.rotation = _hand.rotation.lerp(turn, 1.0 - exp(-(40.0 if _fling >= 0.0 else 13.0) * delta))


func _fly(step: float) -> void:
	var before := _at.y
	_speed.y -= FALL * step
	_at += _speed * step
	var top := MIDDLE.y + TALL
	if before > top and _at.y <= top:
		_meet_bottles()
		if _flying < 0:
			return
	elif _at.y < 0.05 or _at.z < -2.62 and _at.y < 1.3:
		_land(false)
		return
	_at.z = maxf(_at.z, -2.62)
	var ring := _rings[_flying]
	ring.position = _at
	ring.rotation = _tilt
	ring.rotate_object_local(Vector3.UP, _time * _spin)


## The ring has come down level with the tops of the bottles.
func _meet_bottles() -> void:
	var nearest := -1
	var from := 9.0
	for i: int in ACROSS * DEEP:
		var away := Vector2(_at.x - spot(i).x, _at.z - spot(i).z).length()
		if away < from:
			from = away
			nearest = i
	if from > HOOP + CORD + NECK: # Between bottles or off the table: nothing holds it yet.
		return
	var room := HOOP - CORD - NECK
	if from < room and _taken.get(nearest, 0) < 3 and absf(_speed.x) + absf(_speed.z) < 5.5:
		_catch(nearest)
		return
	sound("pier_throwing_clink_%d" % (randi() % 3), _at, -2.0 - _hops * 3.0, randf_range(0.94, 1.08))
	_hops += 1
	if _hops > HOPS:
		_land(false)
		return
	# It rocks on the lip: the nearer it was, the more it wants to drop over.
	var inside := from < HOOP
	var pull := Vector3(spot(nearest).x - _at.x, 0, spot(nearest).z - _at.z)
	_speed = Vector3(_speed.x * 0.42 + randf_range(-0.1, 0.1), absf(_speed.y) * randf_range(0.3, 0.44) + 0.25, _speed.z * 0.42 + randf_range(-0.12, 0.05))
	if inside and _hops == 1:
		_speed = pull * 2.2 + Vector3(_speed.x * 0.35, _speed.y * 0.75, _speed.z * 0.35)
	else:
		_speed -= pull.normalized() * randf_range(0.1, 0.3)
		_speed.z -= 0.25
	_tilt = Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	_at.y = MIDDLE.y + TALL + 0.001


func _catch(bottle: int) -> void:
	var ring := _rings[_flying]
	var under: int = _taken.get(bottle, 0)
	_taken[bottle] = under + 1
	caught += 1
	points += 2 if bottle in golden else 1
	sound("pier_throwing_ringed", spot(bottle) + Vector3.UP * 0.2, -1.0)
	var rest := spot(bottle) + Vector3(randf_range(-0.006, 0.006), 0.152 + under * 0.015, randf_range(-0.006, 0.006))
	ring.position = Vector3(rest.x, MIDDLE.y + TALL, rest.z)
	var drop := create_tween()
	drop.tween_property(ring, "position", rest, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.parallel().tween_property(ring, "rotation", Vector3(randf_range(-0.07, 0.07), ring.rotation.y + 5.0, randf_range(-0.07, 0.07)), 0.6).set_ease(Tween.EASE_OUT)
	_land(true)


func _land(held: bool) -> void:
	if not held:
		_rings[_flying].hide()
		sound("pier_throwing_tick", Vector3(_at.x, 0.2, -2.4), -10.0, 0.8)
	_flying = -1
	if rings_left == 0 or not post.in_use():
		_end_round()
	else:
		_say_points(points)


func _end_round() -> void:
	if post.in_use() or points > 0:
		if points >= 6:
			sound("pier_bell", Vector3(0, 2.4, -0.5), -6.0)
		finish(points, 15 if caught == 6 else TICKETS[mini(points, 6)])
		_say_points(points)
	_ending = 0.0
	set_process(true)


## Takes the rings off the bottles and puts them back on the peg.
func _clear() -> void:
	if caught > 0:
		sound("pier_throwing_clink_1", MIDDLE + Vector3.UP * 0.2, -9.0, 0.8)
	rings_left = 6
	caught = 0
	points = 0
	_taken.clear()
	for i: int in 6:
		_rings[i].show()
		_rings[i].transform = Transform3D(Basis.from_euler(Vector3(0.02 * (i % 3), i * 1.3, 0.03 * (i % 2))), Vector3(-0.72, 0.978 + i * 0.0135, -0.2))
