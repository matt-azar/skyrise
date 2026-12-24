class_name MoonSuitsToss
extends MoonSuitsProp
## Bean bags at a sixth of the weight. Five bags, three holes, and far more time to think
## than anybody needs. The board leans back 4.4 m away.

signal finished(score: int)

const HOLES: Array[Array] = [[0.0, 0.26, 0.15, 10], [-0.24, 0.55, 0.12, 25], [0.2, 0.80, 0.095, 50]] # Across, up the board, radius, points. As in moon_suits.py
const FOOT := Vector3(0, 0.14, 4.30)
const LEAN := deg_to_rad(30.0)
const HAND := Vector3(0.16, 1.32, 0.75)
const BAGS := 5
const RADIUS := 0.055
const CEILING := 2.86
const DOTS := 14

var best := 0
var score := 0
var left := BAGS

var _post: PropStation
var _bags: Array[Node3D] = []
var _flying := -1
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _sunk := false
var _aim := Vector2(0.0, 0.42) # Across and up
var _power := -1.0
var _dots: MultiMeshInstance3D
var _total: Label3D
var _wait := 0.0
var _hint := "[A] [D]  Aim      [W] [S]  Higher, lower      Hold [Space]  Throw harder      [Esc]  Stop"


func _ready() -> void:
	for i: int in BAGS:
		var bag := pivot(Vector3.ZERO)
		var sack := part(Shapes.sphere(Vector3(0.13, 0.055, 0.12), Blocks.material(ORANGE if i % 2 == 0 else SAGE), 14), Vector3.ZERO, bag)
		sack.name = "Bag%d" % i
		box(Vector3(0.05, 0.002, 0.05), Vector3(0, 0.0275, 0), PANEL, bag)
		_bags.append(bag)
	for i: int in HOLES.size():
		var hole: Array = HOLES[i]
		var label := sign_words(str(hole[3]), 0.07, _on_board(hole[0] + hole[2] + 0.075, hole[1], 0.018), Color("4f6256"))
		label.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -LEAN)
	tape("STAND BEHIND THE LINE. IT IS NOT MUCH OF A HANDICAP.", 0.016, Vector3(0, 0.45, 0.385))
	_post = station("Toss the bags", _hint, Vector3(0.5, 0.35, 0.42), Vector3(0, 0.5, 0.22), Vector3(0, 1.55, 0.35), Vector3(0, 0.80, 4.4))
	_post.began.connect(_begin)
	_post.finished.connect(func() -> void: _dots.hide())
	_total = words("", 0.10, Vector3(0, 1.32, 4.62), PALE, "sign")
	_total.rotation.y = PI
	_total.outline_size = 12
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.009
	dot.height = 0.018
	dot.radial_segments = 8
	dot.rings = 4
	dot.material = Blocks.material("#f6f2e2 g0.8")
	many.mesh = dot
	many.instance_count = DOTS
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = many
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.hide()
	add_child(_dots)
	remember()
	_put_back()
	set_physics_process(false)


func _begin() -> void:
	if left == 0 or _flying < 0:
		_put_back()
	_dots.show()
	set_physics_process(true)


func _put_back() -> void:
	left = BAGS
	score = 0
	_flying = -1
	_total.text = ""
	for i: int in BAGS:
		_bags[i].transform = Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-0.13 + 0.13 * (i % 3), 0.42 + 0.05 * (i / 3), 0.13 + 0.14 * (i % 2)))
		_bags[i].show()


## The way a bag leaves the hand, for an aim across and up and a strength from 0 to 1.
static func throw_speed(aim: Vector2, power: float) -> Vector3:
	return Vector3(-sin(aim.x) * cos(aim.y), sin(aim.y), cos(aim.x) * cos(aim.y)) * lerpf(1.6, 5.4, power)


func toss(aim: Vector2, power: float) -> void:
	if left <= 0 or _flying >= 0:
		return
	_flying = BAGS - left
	left -= 1
	_at = HAND
	_speed = throw_speed(aim, power)
	_sunk = false
	sound("moon_suits_brush", _at, -26.0, 1.8)
	set_physics_process(true)


func _on_board(across: float, up: float, off := 0.0) -> Vector3:
	return FOOT + Vector3(across, up * cos(LEAN) + off * sin(LEAN), up * sin(LEAN) - off * cos(LEAN))


func _physics_process(delta: float) -> void:
	if _flying >= 0:
		_fly(delta)
	elif _post.in_use():
		if left == 0:
			_wait -= delta
			if _wait <= 0.0:
				_put_back()
			return
		var stick := _post.stick()
		_aim.x = clampf(_aim.x - stick.x * delta * -0.35, -0.3, 0.3)
		_aim.y = clampf(_aim.y - stick.y * delta * 0.7, -0.3, 1.2)
		if _post.is_held():
			_power = minf(maxf(_power, 0.0) + delta * 0.55, 1.0)
		elif _power >= 0.0:
			var strong := _power
			_power = -1.0
			_dots.hide()
			toss(Vector2(_aim.x, _aim.y), strong)
			return
		_show_arc()
		_bags[BAGS - left].position = HAND + Vector3(0, 0, -0.12 * maxf(_power, 0.0))
	else:
		set_physics_process(false)


## The first part of the way, as a good arm would feel it.
func _show_arc() -> void:
	var speed := throw_speed(_aim, maxf(_power, 0.0))
	for i: int in DOTS:
		var t := 0.09 * (i + 1)
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, HAND + speed * t + Vector3.DOWN * 0.5 * MoonBase.GRAVITY * t * t))


func _fly(delta: float) -> void:
	var before := _at
	_speed.y -= MoonBase.GRAVITY * delta
	_at += _speed * delta
	if _at.y > CEILING - RADIUS and _speed.y > 0.0:
		_speed.y *= -0.4
		sound("moon_suits_bag", _at, -12.0, 1.2)
	if _sunk:
		if _at.y < 0.05:
			_land()
	else:
		var normal := Vector3(0, sin(LEAN), -cos(LEAN))
		var off := (_at - FOOT).dot(normal) - 0.035
		var up := (_at - FOOT).dot(Vector3(0, cos(LEAN), sin(LEAN)))
		if off < 0.0 and (before - FOOT).dot(normal) - 0.035 >= -0.03 and up > -0.02 and up < 1.02 and absf(_at.x) < 0.52:
			for hole: Array in HOLES:
				if Vector2(_at.x - hole[0], up - hole[1]).length() < hole[2] - 0.012:
					_sunk = true
					score += hole[3]
					sound("moon_suits_bell" if hole[3] == 50 else "moon_suits_wood", _at, -8.0)
					_total.text = str(score)
					break
			if not _sunk:
				_at -= normal * off
				_speed = _speed.bounce(normal) * 0.12 + Vector3(0, cos(LEAN), sin(LEAN)) * minf(_speed.dot(Vector3(0, cos(LEAN), sin(LEAN))) * 0.3, 0.2)
				sound("moon_suits_bag", _at, -6.0)
				if absf(_speed.length()) < 0.5: # It sticks where it hit, as heavy cloth does, then slides.
					_speed = Vector3(0, -0.25 * cos(LEAN), -0.25 * sin(LEAN)) * 1.2
		elif _at.y < 0.05 or _at.z > 5.35:
			_land()
	_bags[clampi(_flying, 0, BAGS - 1)].transform = Transform3D(Basis(Vector3.UP, _at.z) * Basis(Vector3.RIGHT, 0.25 * sin(_at.z * 3.0)), _at)


func _land() -> void:
	_at.y = 0.03
	sound("moon_suits_bag", _at, -8.0, 0.9)
	_bags[_flying].position = _at
	_flying = -1
	if left == 0:
		_wait = 2.2
		_total.text = str(score)
		if score > best:
			best = score
		finished.emit(score)
		if score >= 100:
			MoonBase.enter(self, "suits_toss")
	elif _post.in_use():
		_dots.show()


func capture() -> int:
	return best


func restore(state: Variant) -> void:
	best = int(state)
	finished.emit(best)
