class_name CathedralTranseptClock
extends Prop
## The astronomical clock. Its hands follow the computer's clock. Its crank sends the twelve
## apostles past Christ, and it sends them by itself when the great clock strikes. As at
## Strasbourg, each turns to him and bows, he blesses them, and a rooster crows for Peter.

const FACE := Vector3(0, 2.27, 0.384)
const CORNER := 0.9
const BALCONY := 3.665
const WALK := 0.4 ## How far out from the clock's back they pass.
const EDGE := 1.13 ## Beyond this an apostle is inside a tower.
const APART := 0.32
const FIGURE := 0.185 ## Their size, against the 1.68 m they were carved at.
const LONG := 2.0 * EDGE + APART * 11
const CRANK_SECONDS := 38.0
const HOUR_SECONDS := 50.0
const CARVED: Array[String] = ["peter", "andrew", "james", "john", "philip", "bartholomew", "thomas", "matthew", "james_less", "jude", "simon", "matthias"]
const NAMES: Array[String] = ["Peter, with the keys", "Andrew, with his cross", "James, with a pilgrim's staff", "John, with a chalice", "Philip, with a cross on a staff", "Bartholomew, with a knife",
		"Thomas, with a builder's square", "Matthew, with his Gospel", "James the Less, with a club", "Jude, with a boat", "Simon, with a saw", "Matthias, with an ax"]

## Seconds since 1970 to show instead of the time now. For tests and pictures.
@export var pinned := 0.0

var passed := 0.0 ## 0 to 1: how much of the procession has gone by.
var by_itself := false

var _hands: Dictionary[String, Node3D] = {}
var _moon: Node3D
var _wheels: Array[Node3D] = []
var _apostles: Array[MeshInstance3D] = []
var _christ: MeshInstance3D
var _rooster: Node3D
var _bell: Node3D
var _crank: Node3D
var _turning: PropStation
var _reading: PropStation
var _ratchet: AudioStreamPlayer3D
var _tick: AudioStreamPlayer3D
var _seconds: Timer
var _looking := 0
var _greeted := 0 # How many have stood before Christ.
var _crowing := 0.0 # Seconds left of it.
var _push := 0.0 # How hard the crank is being turned just now.


func _ready() -> void:
	_build_faces()
	_build_works()
	_build_show()
	_tick = loop("loop_cathedral_transept_tick", Vector3(0, 1.6, 0.5), -14.0, 11.0)
	_ratchet = loop("loop_cathedral_transept_crank", Vector3(1.2, 0.6, 0.7), -6.0, 16.0)
	_seconds = Timer.new()
	_seconds.timeout.connect(_show_time)
	add_child(_seconds)
	CathedralTransept.watch(self, 26.0, func(near: bool) -> void:
		if near:
			_show_time()
			_seconds.start()
			_tick.play()
		else:
			_seconds.stop()
			_tick.stop())
	_turning = station("Turn the crank", "Hold [Space], or move the mouse  Turn      [Esc]  Step away",
			Vector3(0.45, 0.6, 0.3), Vector3(1.2, 0.62, 0.72), Vector3(0.2, 2.6, 4.5), Vector3(0, 4.05, 0.3))
	_turning.name = "Crank"
	_turning.field_of_view = 34.0
	_turning.began.connect(func() -> void: set_process(true))
	_turning.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_push = minf(_push + (event as InputEventMouseMotion).screen_relative.length() * 0.004, 1.0))
	_reading = station("Read the clock", "", Vector3(2.3, 2.0, 0.12), Vector3(0, 2.1, 0.5), Vector3(0, 2.05, 2.9), Vector3(0, 2.27, 0.4))
	_reading.began.connect(func() -> void:
		_looking = 0
		_look())
	_reading.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
			_looking = (_looking + 1) % 6
			_look()
		elif event.is_action_pressed(&"left"):
			_looking = (_looking + 5) % 6
			_look())
	_show_time()
	_show_walk()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var here := Cathedral.of(self)
		if here != null:
			here.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"hour" and CathedralTransept.is_near(self, 34.0):
					strike()))


func time() -> float:
	return pinned if pinned > 0.0 else CathedralTranseptSky.now()


## Sends the apostles out without a hand on the crank.
func strike() -> void:
	if _turning.in_use() or by_itself:
		return
	by_itself = true
	set_process(true)


func _corner(x: float, y: float) -> Vector3:
	return FACE + Vector3(x * CORNER, y * CORNER, 0.012)


func _build_faces() -> void:
	part(CathedralTransept.sheet(Vector2(2.4, 2.4), CathedralTransept.picture("clock_face", 0.05)), FACE)
	var stars := pivot(FACE + Vector3(0, 0, 0.006))
	part(CathedralTransept.disc(0.745, CathedralTransept.picture("clock_stars", 0.06)), Vector3.ZERO, stars)
	_hands["stars"] = stars
	var gilt := Blocks.material(CathedralTransept.GILT)
	# The sun's hand, with its rays.
	var sun := pivot(FACE + Vector3(0, 0, 0.05))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.016, -0.2), Vector2(0.016, -0.2), Vector2(0.012, 0.8), Vector2(0.034, 0.8), Vector2(0, 0.93), Vector2(-0.034, 0.8), Vector2(-0.012, 0.8)]), 0.006, gilt), Vector3.ZERO, sun)
	var rays := PackedVector2Array()
	for i: int in 32:
		rays.append(Vector2.from_angle(TAU * i / 32.0) * (0.115 if i % 4 == 0 else 0.095 if i % 4 == 2 else 0.066))
	part(Shapes.prism(rays, 0.008, gilt), Vector3(0, 0.56, 0.004), sun)
	part(Shapes.sphere(Vector3(0.12, 0.12, 0.04), gilt), Vector3(0, 0.56, 0.008), sun)
	_hands["sun"] = sun
	# The moon's, with a globe half dark that turns to show how much is lit.
	var silver := "#b8bcc4 r0.3 m0.85"
	var moon := pivot(FACE + Vector3(0, 0, 0.028))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.012, -0.16), Vector2(0.012, -0.16), Vector2(0.01, 0.62), Vector2(0.026, 0.62), Vector2(0, 0.73), Vector2(-0.026, 0.62), Vector2(-0.01, 0.62)]), 0.006, Blocks.material(silver)), Vector3.ZERO, moon)
	_moon = pivot(Vector3(0, 0.34, 0.02), moon)
	var half := PackedVector2Array()
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		half.append(Vector2(cos(angle), sin(angle)) * 0.062)
	for side: float in [1.0, -1.0]:
		part(Shapes.lathe(half, Blocks.material("#d6d8da r0.45 g0.25" if side > 0.0 else "#0c1226 r0.5"), 20), Vector3.ZERO, _moon).rotation.x = PI / 2.0 * side
	_hands["moon"] = moon
	part(Shapes.sphere(Vector3(0.09, 0.09, 0.05), gilt), FACE + Vector3(0, 0, 0.056))
	# The four corners.
	for q: Array in [["hour", -1, 1, 0.12, 0.012], ["minute", -1, 1, 0.19, 0.008], ["age", 1, 1, 0.19, 0.009], ["date", -1, -1, 0.2, 0.007], ["season", 1, -1, 0.2, 0.008]]:
		var hand := pivot(_corner(q[1], q[2]) + Vector3(0, 0, 0.006 if q[0] == "hour" else 0.012))
		var long: float = q[3]
		var wide: float = q[4]
		part(Shapes.prism(PackedVector2Array([Vector2(-wide * 0.5, -0.04), Vector2(wide * 0.5, -0.04), Vector2(wide, long * 0.6), Vector2(0, long), Vector2(-wide, long * 0.6)]), 0.004, Blocks.material("#15171c r0.4 m0.4" if q[0] != "age" else CathedralTransept.GILT)), Vector3.ZERO, hand)
		cylinder(0.014, 0.012, Vector3.ZERO, CathedralTransept.GILT, hand).rotation.x = PI / 2.0
		_hands[q[0]] = hand


func _build_works() -> void:
	for q: Array in [[Vector3(-0.17, 0.55, 0.586), 0.2, 32], [Vector3(0.105, 0.64, 0.592), 0.082, 13], [Vector3(0.24, 0.5, 0.586), 0.108, 17]]:
		var wheel := pivot(q[0])
		var radius: float = q[1]
		part(Shapes.prism(CathedralTransept.wheel(radius, q[2], 0.014), 0.008, Blocks.material(CathedralTransept.BRASS)), Vector3.ZERO, wheel)
		for i: int in 3:
			var dark := box(Vector3(radius * 0.42, radius * 0.42, 0.002), Vector3.ZERO, "cathedral_transept_void", wheel)
			dark.position = Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0) * radius * 0.56 + Vector3(0, 0, 0.0045)
			dark.rotation.z = TAU * i / 3.0
		cylinder(0.018, 0.02, Vector3(0, 0, 0.004), CathedralTransept.IRON, wheel).rotation.x = PI / 2.0
		_wheels.append(wheel)
	_crank = pivot(Vector3(1.2, 0.62, 0.64))
	cylinder(0.022, 0.12, Vector3(0, 0, 0.03), CathedralTransept.IRON, _crank).rotation.x = PI / 2.0
	tube([Vector3(0, 0, 0.08), Vector3(0, 0.16, 0.09)], 0.012, CathedralTransept.IRON, _crank)
	cylinder(0.019, 0.1, Vector3(0, 0.16, 0.14), CathedralTransept.OAK, _crank).rotation.x = PI / 2.0
	part(Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.008), Vector2(0.03, 0.016), Vector2(0, 0.016)]), Blocks.material(CathedralTransept.BRASS), 24), Vector3(1.2, 0.62, 0.624)).rotation.x = PI / 2.0


func _build_show() -> void:
	part(CathedralTransept.sheet(Vector2(1.98, 0.72), CathedralTransept.picture("clock_heaven", 0.2)), Vector3(0, BALCONY + 0.36, 0.045))
	lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.11, 0.02), Vector2(0.08, 0.035), Vector2(0.075, 0.125), Vector2(0.095, 0.14), Vector2(0.095, 0.155), Vector2(0, 0.155)], Vector3(0, BALCONY, 0.17), CathedralTransept.GILT)
	box(Vector3(2.3, 0.04, 0.26), Vector3(0, BALCONY + 0.02, WALK), CathedralTransept.OAK) # What carries the apostles round
	_christ = part(CathedralTransept.model(CathedralTransept.APOSTLES, "christ"), Vector3(0, BALCONY + 0.155, 0.17))
	_christ.scale = Vector3.ONE * FIGURE * 1.32
	for id: String in CARVED:
		var one := part(CathedralTransept.model(CathedralTransept.APOSTLES, id), Vector3.ZERO)
		one.visible = false
		_apostles.append(one)
	for one: MeshInstance3D in _apostles + [_christ]:
		one.visibility_range_end = 24.0 # Seen from across the transept
	_rooster = pivot(Vector3(0, BALCONY + 0.995, 0.555))
	var bird := part(CathedralTransept.model(CathedralTransept.APOSTLES, "rooster"), Vector3.ZERO, _rooster)
	bird.scale = Vector3.ONE * 0.62
	bird.material_override = Blocks.material(CathedralTransept.GILT)
	_bell = pivot(Vector3(0, BALCONY + 0.94, 0.4))
	lathe([Vector2(0.06, -0.1), Vector2(0.055, -0.09), Vector2(0.042, -0.055), Vector2(0.034, -0.02), Vector2(0.018, -0.003), Vector2(0, 0)], Vector3.ZERO, "#8a6a34 r0.4 m0.85", _bell)


func _process(delta: float) -> void:
	var turning := _turning.in_use()
	var effort := 0.0
	if turning:
		effort = maxf(maxf(1.0 if _turning.is_held() else 0.0, absf(_turning.stick().x)), _push)
		_push = move_toward(_push, 0.0, delta * 2.5)
	elif by_itself:
		effort = CRANK_SECONDS / HOUR_SECONDS
	if effort > 0.05:
		advance(delta * effort / CRANK_SECONDS)
		_crank.rotation.z -= delta * effort * 4.2 if turning else 0.0
		for i: int in _wheels.size():
			_wheels[i].rotation.z += delta * effort * [0.5, -1.22, 0.94][i]
	if turning and effort > 0.05 and not _ratchet.playing:
		_ratchet.play()
	elif _ratchet.playing and (not turning or effort <= 0.05):
		_ratchet.stop()
	_crowing = maxf(_crowing - delta, 0.0)
	_rooster.rotation = Vector3(-0.32 * sin(clampf(_crowing, 0.0, 1.6) / 1.6 * PI), 0, 0)
	if not turning and not by_itself and _crowing == 0.0:
		_push = 0.0
		set_process(false)


## Moves the apostles on. At the end of the round the doors shut and it begins again.
func advance(by: float) -> void:
	if passed == 0.0 and by > 0.0:
		sound("cathedral_transept_doors", Vector3(-1.2, BALCONY, 0.5), -4.0)
	passed += by
	var before := clampi(floori((passed * LONG - EDGE) / APART) + 1, 0, 12) # How many have come to the middle
	if before > _greeted and passed < 1.0:
		_greeted = before
		sound("cathedral_transept_bell", _bell.position, -7.0)
		if before == 1:
			_crowing = 1.6
			sound("cathedral_transept_rooster", _rooster.position, -3.0)
		if _turning.in_use():
			Captions.say(self, NAMES[before - 1] + ".", 2.6)
	if passed >= 1.0:
		_finish_round()
	_show_walk()


func _finish_round() -> void:
	passed = 0.0
	_greeted = 0
	var by_hand := _turning.in_use()
	by_itself = false
	sound("cathedral_transept_doors", Vector3(1.2, BALCONY, 0.5), -4.0, 0.9)
	if by_hand:
		Cathedral.keep(self, "clock")
		fact("cathedral_clock")


## Where everybody stands. In front of Christ each turns his back to the transept and bows.
func _show_walk() -> void:
	var nearest := 9.0
	for i: int in _apostles.size():
		var x := -EDGE + passed * LONG - i * APART
		var out := absf(x) < EDGE and passed > 0.0
		_apostles[i].visible = out
		if not out:
			continue
		if absf(x) < absf(nearest):
			nearest = x
		var turned := 1.0 - smoothstep(0.05, 0.17, absf(x))
		var bow := 1.0 - smoothstep(0.0, 0.07, absf(x))
		var way := Basis(Vector3.UP, deg_to_rad(lerpf(58.0, 165.0, turned))) * Basis(Vector3.RIGHT, 0.24 * bow)
		_apostles[i].transform = Transform3D(way.scaled(Vector3.ONE * FIGURE), Vector3(x, BALCONY + 0.04, WALK))
	_christ.rotation = Vector3(0.06 * (1.0 - smoothstep(0.0, 0.1, absf(nearest))), clampf(nearest, -0.4, 0.4) * 0.9, 0)
	_christ.scale = Vector3.ONE * FIGURE * 1.32
	_bell.rotation.z = 0.5 * sin(nearest * 40.0) * (1.0 - smoothstep(0.0, 0.15, absf(nearest)))


func _show_time() -> void:
	var at := time()
	var share := CathedralTranseptSky.day_share(at)
	_point("sun", CathedralTranseptSky.sun_angle(at))
	_point("moon", CathedralTranseptSky.moon_angle(at))
	_point("stars", CathedralTranseptSky.star_angle(at))
	_point("hour", share * 720.0)
	_point("minute", share * 8640.0)
	_point("age", CathedralTranseptSky.age(at) / CathedralTranseptSky.MONTH * 360.0)
	_point("date", CathedralTranseptSky.year_angle(at))
	_point("season", CathedralTranseptSky.season_angle(at))
	var full := CathedralTranseptSky.age(at) / CathedralTranseptSky.MONTH * 360.0
	_moon.basis = Basis(Vector3.BACK, deg_to_rad(CathedralTranseptSky.moon_angle(at))) * Basis(Vector3.UP, deg_to_rad(180.0 - full)) # Upright, wherever its hand points
	if passed == 0.0:
		for i: int in _wheels.size():
			_wheels[i].rotation.z += [0.05, -0.122, 0.094][i]


func _point(hand: String, degrees: float) -> void:
	_hands[hand].rotation.z = -deg_to_rad(fposmod(degrees, 360.0))


func _look() -> void:
	var at := time()
	var spots: Array = [
		[Vector3(0, 0, 0), 2.6, CathedralTranseptSky.hour_words(at) + " " + CathedralTranseptSky.date_words(at)],
		[Vector3(-CORNER, CORNER, 0), 0.75, CathedralTranseptSky.hour_words(at)],
		[Vector3(CORNER, CORNER, 0), 0.75, CathedralTranseptSky.moon_words(at)],
		[Vector3(CORNER, -CORNER, 0), 0.75, CathedralTranseptSky.season_words(at)],
		[Vector3(-CORNER, -CORNER, 0), 0.75, CathedralTranseptSky.date_words(at)],
		[Vector3(0, 0, 0), 1.55, CathedralTranseptSky.star_words(at)],
	]
	var spot: Array = spots[_looking]
	var focus: Vector3 = FACE + spot[0]
	var goal := Transform3D(Basis.IDENTITY, focus + Vector3(0, 0, float(spot[1])))
	var from := _reading.view.global_transform
	var to := global_transform * goal
	_reading.say_hint("[A] [D]  Look round the dials      [Esc]  Step away")
	Captions.say(self, spot[2], 5.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(share: float) -> void: _reading.aim(from.interpolate_with(to, share)), 0.0, 1.0, 0.6)
