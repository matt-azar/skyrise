extends Prop
## Darts from the brass line on the floor. 301 down to nothing, three at a time.
## The darts, the score and the chalk stay as they were left.

const BULL := Vector3(0, 1.73, 0.105)
const FROM := Vector3(0, 1.7, 2.45)
const ORDER: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Outer edges in meters: inner bull, outer bull, treble and double rings.
const RINGS := {"bull": 0.0065, "outer": 0.016, "treble": Vector2(0.097, 0.108), "double": Vector2(0.159, 0.17)}
const START := 301

var left := START
## Each dart as [x, y, points].
var darts: Array[Array] = []
var visits: Array[int] = []
var wins := 0

var _station: PropStation
var _models: Array[Node3D] = []
var _aim := Vector2.ZERO
var _mark: MeshInstance3D
var _held := false
var _mouse_held := false
var _steady := 0.0
var _clock := 0.0
var _flying := false
var _before := START # The score when this visit began.
var _sum: Label3D
var _chalk: Label3D


func _ready() -> void:
	remember()
	for i: int in 3:
		_models.append(_make_dart())
	_mark = tube(_circle(0.0055), 0.0008, "#ffe2b0 g1.2")
	_mark.hide()
	_station = station("Play darts", "", Vector3(0.6, 0.66, 0.1), BULL, FROM, BULL)
	_station.field_of_view = 26.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_mark.hide()
		if not _flying:
			set_process(false))
	words("A.V.          I.", 0.034, Vector3(-0.47, 1.93, 0.032), Color("d8d4c4"), "hand")
	words("2", 0.07, Vector3(-0.405, 1.86, 0.032), Color("d8d4c4"), "hand") # Ivy has needed 2 for some time.
	_sum = words("", 0.07, Vector3(-0.535, 1.86, 0.032), Color("efeadb"), "hand")
	_chalk = words("", 0.036, Vector3(0.47, 1.95, 0.032), Color("d8d4c4"), "hand")
	_chalk.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	darts = [[-0.031, 0.142, 5], [0.012, 0.081, 20], [0.004, 0.103, 60]]
	visits = [45, 26, 85]
	left = 145
	_before = 230
	_show()
	set_process(false)


func capture() -> Variant:
	return {"left": left, "before": _before, "darts": darts, "visits": visits, "wins": wins}


func restore(state: Variant) -> void:
	left = int((state as Dictionary).left)
	_before = int(state.before)
	darts.assign(state.darts)
	visits.assign((state.visits as Array).map(func(points: Variant) -> int: return int(points)))
	wins = int(state.wins)
	_show()


static func _circle(radius: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 17:
		path.append(Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * radius)
	return path


## Points for a dart this far from the middle, and whether it is a double.
static func points_at(at: Vector2) -> int:
	var far := at.length()
	if far <= RINGS.bull:
		return 50
	if far <= RINGS.outer:
		return 25
	if far > (RINGS.double as Vector2).y:
		return 0
	var number := ORDER[posmod(roundi(atan2(at.x, at.y) / (TAU / 20.0)), 20)]
	var treble := RINGS.treble as Vector2
	var twice := RINGS.double as Vector2
	return number * (3 if far >= treble.x and far <= treble.y else (2 if far >= twice.x else 1))


## Its point is at the origin, stuck into -Z.
func _make_dart() -> Node3D:
	var dart := pivot(Vector3.ZERO)
	var body := pivot(Vector3.ZERO, dart)
	body.rotation.x = PI / 2.0
	lathe([Vector2(0, -0.012), Vector2(0.0011, 0), Vector2(0.0012, 0.026), Vector2(0.0034, 0.03), Vector2(0.0038, 0.045), Vector2(0.0034, 0.075), Vector2(0.0022, 0.08), Vector2(0.002, 0.13), Vector2(0, 0.131)], Vector3.ZERO, "pent_brass", body)
	for i: int in 2:
		var flight := box(Vector3(0.034, 0.036, 0.0006), Vector3(0, 0.122, 0), "#8a3820 r0.8", body)
		flight.rotation.y = PI / 4.0 + i * PI / 2.0
	return dart


func _begin() -> void:
	_aim = Vector2(0.0, -0.02)
	_steady = 0.0
	_held = false
	_mouse_held = false
	_mark.show()
	_describe()
	set_process(true)


func _describe() -> void:
	_station.say_hint("%d to go. Mouse or [W] [A] [S] [D]  Aim   hold [Space]  Steady, let go to throw   [Esc]  Leave" % left)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_aim += (event as InputEventMouseMotion).screen_relative * Vector2(1, -1) * 0.0006 * Settings.mouse_sensitivity
		_aim = _aim.limit_length(0.26)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse_held = event.is_pressed()


## How far the hand wanders: least after about a second of holding still.
func _wander() -> float:
	if not _held:
		return 0.03
	return lerpf(0.03, 0.006, smoothstep(0.0, 0.9, _steady)) + maxf(_steady - 1.8, 0.0) * 0.012


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_clock += delta
	var stick := _station.stick()
	_aim = (_aim + Vector2(stick.x, -stick.y) * 0.13 * delta).limit_length(0.26)
	var drift := Vector2(sin(_clock * 1.9) + 0.5 * sin(_clock * 3.1 + 1.0), cos(_clock * 1.5) + 0.5 * sin(_clock * 2.7)) * _wander() * 0.8
	var point := _aim + drift
	_mark.position = BULL + Vector3(point.x, point.y, 0.004)
	_mark.visible = not _flying
	var now := _station.is_held() or _mouse_held
	if now and not _flying:
		if not _held and darts.size() == 3:
			_pull()
		_held = true
		_steady += delta
	elif _held:
		_held = false
		var hurried := lerpf(0.02, 0.0025, smoothstep(0.0, 0.5, _steady))
		_steady = 0.0
		_throw(point + Vector2.from_angle(randf() * TAU) * hurried * sqrt(randf()))


## Takes the last three out of the board.
func _pull() -> void:
	darts.clear()
	_show()
	sound("penthouse_dart_pull", BULL, -14.0)


func _throw(to: Vector2) -> void:
	_flying = true
	var dart := _models[darts.size()]
	var from := FROM + Vector3(0.18, -0.12, -0.35)
	var goal := BULL + Vector3(to.x, to.y, 0.0)
	dart.show()
	sound("penthouse_dart_throw", FROM, -20.0)
	var tween := create_tween()
	tween.tween_method(func(part_way: float) -> void:
		dart.position = from.lerp(goal, part_way) + Vector3(0, 0.11 * sin(part_way * PI), 0)
		dart.rotation = Vector3(lerpf(0.16, -0.12, part_way), 0, part_way * 4.0), 0.0, 1.0, 0.3)
	tween.tween_callback(_land.bind(to))


func _land(to: Vector2) -> void:
	_flying = false
	var points := points_at(to)
	var on_board := to.length() < 0.224
	sound("penthouse_dart", BULL + Vector3(to.x, to.y, 0), -6.0 if on_board else -3.0, 1.0 if on_board else 0.7)
	darts.append([snappedf(to.x, 0.0001), snappedf(to.y, 0.0001), points])
	var words_now := "Bullseye." if points == 50 else str(points)
	left -= points
	if left < 0:
		left = _before
		visits.append(0)
		words_now += ". Too many. Back to %d." % left
		while darts.size() < 3: # The visit is over.
			darts.append([0.0, -9.0, 0])
		_before = left
	elif left == 0:
		wins += 1
		words_now += ". Out. Ivy still needs 2."
		visits.clear()
		left = START
		_before = START
		while darts.size() < 3:
			darts.append([0.0, -9.0, 0])
	elif darts.size() == 3:
		visits.append(_before - left)
		words_now += ". That makes %d." % (_before - left)
		_before = left
	if points == 0 and words_now == "0":
		words_now = "Nothing." if on_board else "The wall."
	Captions.say(self, words_now, 1.8)
	fact("penthouse.darts")
	_show()
	if _station.in_use():
		_describe()
	else:
		set_process(false)


func _show() -> void:
	for i: int in 3:
		var dart := _models[i]
		dart.visible = i < darts.size() and float(darts[i][1]) > -1.0
		if dart.visible:
			dart.position = BULL + Vector3(darts[i][0], darts[i][1], 0.0)
			dart.rotation = Vector3(-0.12 + 0.05 * sin(i * 5.0), 0.06 * cos(i * 3.0), i * 1.3)
	_sum.text = str(left)
	_chalk.text = "\n".join(visits.slice(-5).map(func(points: int) -> String: return str(points)))
