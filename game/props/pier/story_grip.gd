extends Prop
## A love tester. Squeeze, and the needle sweeps up and back. Let go at the top.

const DIAL := Vector3(0, 1.92, -0.03)
const LEFT := deg_to_rad(118.0)
const LIT := "#ffb04a r0.3 g3.0"
const DULL := "#5a3a22 r0.3"

var best := -1

var _station: PropStation
var _needle: Node3D
var _lamps: Array[MeshInstance3D] = []
var _mark: MeshInstance3D
var _ranks: Array = []
var _time := 0.0
var _level := 0.0
var _wait := 0.0
var _is_squeezing := false


func _ready() -> void:
	remember()
	_ranks = Building.read_json("res://data/pier_story.json")["grip"]
	var art := BowlingAssembly.new()
	art.cylinder(0.282, 0.01, DIAL, "#e2d2aa r0.6", Vector3(90, 0, 0), 40)
	for i: int in 33:
		var angle := lerpf(LEFT, -LEFT, i / 32.0)
		var long := 0.04 if i % 4 == 0 else 0.02
		art.box(Vector3(0.004, long, 0.001), DIAL + Vector3(-sin(angle), cos(angle), 0) * (0.25 - long / 2.0) + Vector3(0, 0, 0.0055), "#a8503f r0.7" if i >= 26 else "#2a1c12 r0.7", Vector3(0, 0, rad_to_deg(angle)))
	# A heart
	var heart := PackedVector2Array()
	for i: int in 24:
		var t := TAU * i / 24.0
		heart.append(Vector2(-16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * 0.0048)
	art.prism(heart, 0.002, DIAL + Vector3(0, 0.085, 0.0062), "#a8503f r0.6")
	art.text("HOW WARM ARE YOU?", 0.034, DIAL + Vector3(0, -0.12, 0.006), "#2a1c12 r0.7", "sign")
	art.box(Vector3(0.49, 0.56, 0.003), Vector3(0, 1.305, -0.0605), "#e2d2aa r0.75")
	for i: int in 8:
		var y := 1.075 + i * 0.066
		var lamp_ := ball(0.013, Vector3(-0.2, y, -0.052), DULL)
		lamp_.visibility_range_end = 12.0
		_lamps.append(lamp_)
		art.text(String(_ranks[i]), 0.034, Vector3(0.035, y, -0.0585), "#a8503f r0.7" if i > 5 else "#2a3752 r0.7", "sign")
	art.text("SQUEEZE", 0.075, Vector3(0, 0.72, 0.221), "#e2d2aa r0.7", "deco")
	art.text("LET GO WHEN YOU MEAN IT", 0.024, Vector3(0, 0.65, 0.221), "#e2d2aa r0.7", "sign")
	art.prism(heart, 0.004, Vector3(0, 0.44, 0.222), "#c9826f r0.7", Vector3(0, 0, 0))
	part(art.build(), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		cylinder(0.02, 0.15, Vector3(side * 0.13, 1.14, 0.14), "#17130f r0.4").rotation.x = 0.35
	_mark = box(Vector3(0.012, 0.03, 0.002), Vector3.ZERO, "#2a3752 r0.6")
	_mark.hide()
	_needle = pivot(DIAL + Vector3(0, 0, 0.01))
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.009, -0.05), Vector2(0.009, -0.05), Vector2(0.002, 0.22), Vector2(-0.002, 0.22)]), 0.003, Vector3.ZERO, "#17130f r0.4")
	hand.cylinder(0.02, 0.01, Vector3.ZERO, "#a8874a r0.35 m0.85", Vector3(90, 0, 0))
	part(hand.build(), Vector3.ZERO, _needle)
	_station = station("Squeeze the handles", "[Space]  Hold to squeeze, let go to be judged      [Esc]  Leave", Vector3(0.56, 1.2, 0.4), Vector3(0, 1.5, 0.05), Vector3(0, 1.68, 1.02), Vector3(0, 1.56, 0))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: _is_squeezing = false)
	set_process(false)
	_show()
	PierStoryModels.fade(self, 16.0)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)
	_show()


func _show() -> void:
	_mark.visible = best >= 0
	_mark.position = Vector3(-0.235, 1.075 + maxi(best, 0) * 0.066, -0.057)
	_needle.rotation.z = lerpf(LEFT, -LEFT, _level)


func _process(delta: float) -> void:
	_wait -= delta
	if _station.is_held() and _wait <= 0.0:
		if not _is_squeezing:
			_is_squeezing = true
			_time = 0.0
			_light(-1)
			sound("pier_story_squeeze", Vector3(0, 1.1, 0.14), -6.0)
		_time += delta
		# Each sweep is a little quicker than the last.
		_level = pow(sin(_time * (1.1 + _time * 0.09)), 2.0) * (0.97 + 0.03 * sin(_time * 31.0))
	elif _is_squeezing:
		_is_squeezing = false
		_wait = 1.8
		_judge(clampi(int(_level * 8.4), 0, 7))
	elif _wait <= 0.0:
		_level = move_toward(_level, 0.0, delta * 0.7)
		if _level <= 0.0 and not _station.in_use():
			_light(-1)
			set_process(false)
	_needle.rotation.z = lerpf(LEFT, -LEFT, _level)


func _light(to: int) -> void:
	for i: int in 8:
		_lamps[i].material_override = Blocks.material(LIT if i <= to else DULL)


func _judge(rank: int) -> void:
	for i: int in rank + 1:
		_light(i)
		sound("pier_story_lamp_step", Vector3(-0.2, 1.07 + i * 0.066, 0), -10.0, 0.8 + i * 0.09)
		await get_tree().create_timer(0.07, false).timeout
	sound("pier_story_verdict", DIAL, -6.0, 0.8 + rank * 0.06)
	Captions.say(self, String(_ranks[rank]).capitalize() + ("." if rank < 7 else "!"))
	if rank > best:
		best = rank
		_show()
	fact("pier_grip")
