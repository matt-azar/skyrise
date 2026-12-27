class_name PierThrowingDarts
extends PierThrowingGame
## Balloon darts: five blunt darts, and a board of balloons that have been up too long. The air
## has gone out of some, and those only pop if they are hit square. An old pump fills them again.

const ACROSS := 8
const DOWN := 5
const GAP := 0.24
const ROW := 0.275
const WIDE := 0.108 # Half a full balloon's width.
const BOARD := Vector3(0, 1.6, -2.51) # The middle of the board's face.
const HAND := Vector3(0.18, -0.145, -0.5)
const COLORS: Array[Color] = [Color("a8483a"), Color("3f7f7c"), Color("c79a48"), Color("c9b891"), Color("8c5a6d"), Color("48618a")]
const DARTS := 5
const TICKETS: Array[int] = [1, 2, 3, 4, 6, 8]
const PRIZES: Array[int] = [1, 1, 1, 2, 1, 1, 2, 1, 1, 3]

var darts_left := DARTS
var popped := 0
var points := 0
## How big each balloon is, from 0 to 1. Under 0.72 it is limp. 0 has been popped.
var air: Array[float] = []
var tags: Array[int] = []

var _drawn := -1.0
var _fling := -1.0
var _filling := -1.0 # Seconds the pump has run, or -1.
var _ending := -1.0
var _wobble: Array[float] = []
var _shown: Array[float] = []
var _balloons: MultiMeshInstance3D
var _tags: MeshInstance3D
var _darts: Array[MeshInstance3D] = []
var _flying := -1
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _hand: Node3D
var _dart_in_hand: MeshInstance3D
var _bits: Bits


func _ready() -> void:
	set_up("balloon_darts", "Throw darts", "Mouse  Aim      [A] [D]  Lean      Hold [Space] or click  Steady the dart, let go to throw      [Esc]  Stop",
			Vector3(1.8, 1.0, 0.4), Vector3(0, 1.46, -0.2), Vector3(0, 1.62, 0.45), Vector3(0, 1.6, -2.5), 47.0)
	var skin := PierThrowingMesh.new()
	skin.add(Shapes.lathe(PackedVector2Array([Vector2(0.012, -0.108), Vector2(0.004, -0.092), Vector2(0.012, -0.084), Vector2(0.04, -0.062), Vector2(0.066, -0.03), Vector2(0.075, 0.004),
			Vector2(0.071, 0.034), Vector2(0.054, 0.058), Vector2(0.028, 0.072), Vector2(0, 0.076)]), null, 14), "#ffffff")
	_balloons = PierThrowingMesh.many(self, skin.done(0.34), ACROSS * DOWN, true)
	_tags = MeshInstance3D.new()
	_tags.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_tags)
	var mesh := _dart_mesh()
	for i: int in DARTS:
		_darts.append(part(mesh, Vector3.ZERO))
	_hand = pivot(HAND, post.view)
	part(glove(), Vector3.ZERO, _hand)
	_dart_in_hand = part(mesh, Vector3(-0.008, 0.02, -0.03), _hand)
	_hand.hide()
	_bits = Bits.new()
	add_child(_bits)
	_fill()
	_shown = air.duplicate()
	for i: int in air.size():
		_draw_balloon(i)
	_clear()
	slate(Vector3(-0.09, 1.035, -0.262), Vector3(-18, 0, 0))


func spot(balloon: int) -> Vector3:
	var row := floori(float(balloon) / ACROSS)
	return BOARD + Vector3((balloon % ACROSS - (ACROSS - 1) / 2.0) * GAP + (0.04 if row % 2 == 0 else -0.04), ((DOWN - 1) / 2.0 - row) * ROW - 0.01, 0)


func is_limp(balloon: int) -> bool:
	return air[balloon] < 0.72


## Throws a dart at a point on the board, from the prop's origin.
func throw_at(to: Vector3) -> void:
	if darts_left <= 0 or _flying >= 0 or _filling >= 0.0:
		return
	_flying = DARTS - darts_left
	darts_left -= 1
	_at = to_local(post.view.to_global(Vector3(0.1, -0.06, -0.65)))
	_speed = toss(_at, to, 0.22)
	sound("pier_throwing_whoosh", _at, -12.0, 1.7)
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
	if darts_left < DARTS and _flying < 0 and _filling < 0.0 and _ending < 0.0:
		_end_round()


func _press() -> void:
	if _fling < 0.0 and _flying < 0 and darts_left > 0 and _filling < 0.0 and _ending < 0.0:
		_drawn = 0.0


func _let_go() -> void:
	if _drawn >= 0.0 and _fling < 0.0:
		_fling = 0.0


func _is_busy() -> bool:
	return _flying >= 0 or _filling >= 0.0 or _ending >= 0.0


## Steadiest from half a second to two seconds after raising the dart.
func _unsteady() -> float:
	if _drawn < 0.0:
		return 1.0
	return lerpf(1.0, 0.12, smoothstep(0.0, 0.6, _drawn)) + smoothstep(2.0, 4.0, _drawn) * 1.1


func _sway() -> Vector2:
	return _wander(0.013 * _unsteady(), 1.2)


func _tick(delta: float) -> void:
	_move_hand(delta)
	_bits.tick(delta)
	if _flying >= 0:
		_fly(minf(delta, 0.05))
	for i: int in _wobble.size():
		if _wobble[i] > 0.0:
			_wobble[i] = maxf(_wobble[i] - delta, 0.0)
			_draw_balloon(i)
	if _ending >= 0.0:
		_ending += delta
		if _ending > 1.3:
			_ending = -1.0
			_clear()
			_fill()
			_filling = 0.0
			sound("pier_throwing_blow_up", Vector3(0.6, 1.0, -2.2), -3.0)
	if _filling >= 0.0:
		_filling += delta
		for i: int in air.size():
			_shown[i] = maxf(_shown[i], air[i] * smoothstep(0.0, 1.0, (_filling - 0.02 * i) / 1.2))
			_draw_balloon(i)
		if _filling > 2.1:
			_filling = -1.0


func _move_hand(delta: float) -> void:
	if not post.in_use():
		return
	if _drawn >= 0.0 and _fling < 0.0:
		_drawn += delta
	var ready := _flying < 0 and darts_left > 0 and _filling < 0.0 and _ending < 0.0
	_show_mark(1.0 - _unsteady() * 0.45, 0.55 if ready else 0.0)
	var up := smoothstep(0.0, 0.5, _drawn)
	var place := HAND + Vector3(-0.03, 0.09, 0.1) * up
	var turn := Vector3(0.25 * up, 0.1, 0)
	if _fling >= 0.0:
		_fling += delta / 0.28
		var go := clampf(_fling * 2.4, 0.0, 1.0)
		place = place.lerp(Vector3(0.1, -0.09, -0.66), ease(go, 0.7))
		turn = turn.lerp(Vector3(-0.7, 0, 0), go)
		if go >= 0.7 and _dart_in_hand.visible:
			_dart_in_hand.hide()
			var miss := Vector2(randfn(0, 0.01), randfn(0, 0.01))
			throw_at(aimed_at(Plane(Vector3.BACK, BOARD.z)) + Vector3(miss.x, miss.y, 0))
		if _fling >= 1.0:
			_fling = -1.0
			_drawn = -1.0
	elif not ready:
		place += Vector3(0, -0.3, 0.1)
	else:
		_dart_in_hand.show()
	_hand.position = _hand.position.lerp(place, 1.0 - exp(-(40.0 if _fling >= 0.0 else 13.0) * delta))
	_hand.rotation = _hand.rotation.lerp(turn, 1.0 - exp(-(40.0 if _fling >= 0.0 else 13.0) * delta))


func _fly(delta: float) -> void:
	_speed.y -= FALL * delta
	var next := _at + _speed * delta
	if next.z <= BOARD.z:
		next = _at.lerp(next, (BOARD.z - _at.z) / (next.z - _at.z))
		_hit(next)
		return
	_at = next
	_darts[_flying].position = _at
	_darts[_flying].basis = Basis.looking_at(_speed)


func _hit(at: Vector3) -> void:
	var dart := _darts[_flying]
	dart.position = at + Vector3(0, 0, 0.045)
	dart.basis = Basis.looking_at(_speed + Vector3(randf_range(-0.6, 0.6), randf_range(-1.6, 0.0), 0))
	_flying = -1
	var struck := -1
	for i: int in air.size():
		var away := at - spot(i)
		var wide := WIDE * _shown[i]
		if _shown[i] > 0.0 and Vector2(away.x, away.y * 0.9).length() < wide:
			struck = i
			if is_limp(i) and Vector2(away.x, away.y).length() > wide * 0.72: # It gives, and the dart slides by.
				_wobble[i] = 0.8
				struck = -1
	if struck >= 0:
		_pop(struck)
	elif absf(at.x) > 1.02 or absf(at.y - BOARD.y) > 0.75: # Off the board
		sound("pier_throwing_glance", at)
		dart.hide()
	else:
		sound("pier_throwing_stick", at)
	if darts_left == 0 or not post.in_use():
		_end_round()
	else:
		_say_points(points)


func _pop(balloon: int) -> void:
	popped += 1
	points += tags[balloon]
	var at := spot(balloon)
	if is_limp(balloon):
		sound("pier_throwing_fizz", at, -2.0, randf_range(0.9, 1.2))
	else:
		sound("pier_throwing_pop_%d" % (randi() % 2), at, 2.0, randf_range(0.92, 1.12))
	sound("pier_throwing_stick", at, -8.0)
	_bits.burst(at + Vector3(0, 0, 0.06), COLORS[_color(balloon)], 0.8)
	_shown[balloon] = 0.0
	_draw_balloon(balloon)


func _end_round() -> void:
	if post.in_use() or popped > 0:
		if popped == DARTS:
			sound("pier_bell", Vector3(0, 2.4, -0.5), -6.0)
		var tickets := maxi(TICKETS[popped], mini(points, 12))
		finish(points, mini(tickets + 3, 15) if popped == DARTS else tickets)
		_say_points(points)
	_ending = 0.0
	set_process(true)


func _clear() -> void:
	darts_left = DARTS
	popped = 0
	points = 0
	for i: int in DARTS:
		var turn := i * 1.25
		_darts[i].show()
		_darts[i].position = Vector3(0.72 + sin(turn) * 0.022, 1.075, -0.2 + cos(turn) * 0.022)
		_darts[i].basis = Basis.looking_at(Vector3(-sin(turn) * 0.2, -1, -cos(turn) * 0.2), Vector3.FORWARD)


## Chooses what goes up next: how much air is in each balloon, and what is behind it.
func _fill() -> void:
	air.clear()
	tags.clear()
	for i: int in ACROSS * DOWN:
		air.append(randf_range(0.46, 0.68) if randf() < 0.42 else randf_range(0.8, 1.0))
		tags.append(PRIZES.pick_random() as int)
	tags[randi() % tags.size()] = 5
	_wobble.resize(air.size())
	_wobble.fill(0.0)
	if _shown.size() != air.size():
		_shown.resize(air.size())
		_shown.fill(0.0)
	for i: int in air.size(): # Those still up only get topped up.
		air[i] = maxf(air[i], _shown[i])
	var made := PierThrowingMesh.new()
	for i: int in air.size():
		var lean := Basis(Vector3.BACK, sin(i * 5.1) * 0.12)
		made.picture("tag_%d" % tags[i], Vector2.ONE * 0.085, Transform3D(lean, spot(i) + Vector3(0, 0, 0.0035)))
	_tags.mesh = made.painted(PierThrowingMesh.sheet())


static func _color(balloon: int) -> int:
	return (balloon * 5 + floori(balloon / 7.0)) % COLORS.size()


## Limp ones are long, narrow and dull, and hang from their knots.
func _draw_balloon(i: int) -> void:
	var full := _shown[i]
	var limp := 1.0 - smoothstep(0.6, 0.8, full)
	var lean := sin(i * 3.7) * (0.12 + 0.35 * limp) + sin(_wobble[i] * 30.0) * _wobble[i] * 0.4
	var shape := Basis.from_euler(Vector3(0, 0, lean + PI * float(i % 9 == 4))).scaled_local(Vector3(full * (1.0 - 0.1 * limp), full * (1.0 + 0.14 * limp), full * (1.0 - 0.3 * limp)).maxf(0.0001))
	_balloons.multimesh.set_instance_transform(i, Transform3D(shape, spot(i) + Vector3(0, 0, 0.088 * full + 0.004 if full > 0.0 else -0.05)))
	var tint := COLORS[_color(i)]
	_balloons.multimesh.set_instance_color(i, tint.lerp(Color("6b5f50"), 0.12 + 0.34 * limp))


## A wooden dart with worn feathers, its point toward -Z and its middle at the origin.
static func _dart_mesh() -> ArrayMesh:
	var made := PierThrowingMesh.new()
	var along := Vector3(90, 0, 0)
	made.add(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.0035, -0.045), Vector2(0.0062, -0.02), Vector2(0.0062, 0.004), Vector2(0.0036, 0.022), Vector2(0.003, 0.06), Vector2(0, 0.06)]), null, 10), "#a9854f", Vector3.ZERO, along)
	made.rod(0.0066, 0.012, "#7d6a3c", Vector3(0, 0, -0.012), along, 10)
	made.rod(0.0013, 0.026, "#77777a", Vector3(0, 0, -0.058), along, 6)
	for i: int in 3:
		made.box(Vector3(0.0008, 0.018, 0.034), ["#9a4a3c", "#b9ad92", "#9a4a3c"][i] as String, Vector3(sin(TAU * i / 3.0) * -0.01, cos(TAU * i / 3.0) * 0.01, 0.045), Vector3(0, 0, 120.0 * i))
	return made.done(0.7)
