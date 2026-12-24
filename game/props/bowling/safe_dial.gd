extends Prop
## Mr. Pell's safe. Three numbers, turning the other way after each: her lane,
## the frame she stops at, her locker. The ledger, the score sheets and locker 11
## say what they are. A soft hand can feel them too.

const NUMBERS: Array[int] = [4, 9, 11]
const DOOR := Vector3(0.438, 0.618, 0.07)
const HINGE := Vector3(-0.219, 0.47, 0.25)
const DIAL := Vector3(0.219, 0.08, 0.05) # From the hinge.
const SLOW := 9.0 # Numbers a second
const FAST := 60.0

var is_open := false

var _station: PropStation
var _swing: Node3D
var _dial: Node3D
var _spokes: Node3D
var _door_handle: Interactable
var _insides: Array[Interactable] = []
var _at := 0
var _way := 0
var _stops: Array[int] = []
var _held := 0.0
var _part := 0.0


func _ready() -> void:
	remember()
	_swing = pivot(HINGE)
	var door := BowlingAssembly.new()
	var middle := Vector3(DOOR.x / 2.0, 0, 0)
	door.rounded(DOOR, 0.012, middle, "#24382f r0.35")
	door.rounded(DOOR - Vector3(0.06, 0.06, 0.02), 0.012, middle + Vector3(0, 0, -0.032), "#8d9296 r0.35 m0.8")
	for side: float in [-1.0, 1.0]:
		door.box(Vector3(0.36, 0.003, 0.001), middle + Vector3(0, side * 0.27, 0.0352), "#b08a3c r0.28 m1")
		door.box(Vector3(0.003, 0.543, 0.001), middle + Vector3(side * 0.18, 0, 0.0352), "#b08a3c r0.28 m1")
		door.cylinder(0.011, 0.09, Vector3(-0.004, side * 0.2, 0.03), "#8d9296 r0.35 m0.9")
	door.text("L. PELL", 0.052, middle + Vector3(0, 0.215, 0.0356), "#c9a24a r0.35 m0.6", "serif_bold")
	door.text("Tuesday comes round", 0.026, middle + Vector3(0, -0.235, 0.0356), "#c9a24a r0.35 m0.6", "script")
	door.lathe([Vector2(0.072, 0), Vector2(0.07, 0.006), Vector2(0.064, 0.008), Vector2(0, 0.008)], DIAL + Vector3(0, 0, -0.015), "chrome", Vector3(90, 0, 0), 40)
	door.prism(PackedVector2Array([Vector2(-0.005, 0.012), Vector2(0.005, 0.012), Vector2(0, 0)]), 0.004, DIAL + Vector3(0, 0.0655, -0.004), "#b02a22 r0.4")
	door.cylinder(0.03, 0.012, Vector3(DIAL.x, -0.09, 0.04), "chrome", Vector3(90, 0, 0), 28)
	part(door.build(), Vector3.ZERO, _swing)
	_dial = pivot(DIAL, _swing)
	var wheel := BowlingAssembly.new()
	wheel.lathe([Vector2(0.06, 0), Vector2(0.059, 0.01), Vector2(0.034, 0.014), Vector2(0.03, 0.03), Vector2(0.028, 0.034), Vector2(0, 0.034)], Vector3(0, 0, -0.007), "#1c1c1e r0.35", Vector3(90, 0, 0), 40)
	for i: int in 100:
		var way := Vector3(sin(TAU * i / 100.0), cos(TAU * i / 100.0), 0)
		wheel.box(Vector3(0.0009, 0.009 if i % 10 == 0 else 0.006 if i % 5 == 0 else 0.004, 0.0004), way * (0.056 if i % 10 == 0 else 0.0572) + Vector3(0, 0, 0.0036), "#efe2c6 r0.6", Vector3(0, 0, -i * 3.6))
		if i % 10 == 0:
			wheel.text(str(i), 0.0115, way * 0.0455 + Vector3(0, 0, 0.0063), "#efe2c6 r0.6", "bold", Vector3(-10, 0, -i * 3.6))
	for i: int in 16:
		var way := Vector3(sin(TAU * i / 16.0), cos(TAU * i / 16.0), 0)
		wheel.cylinder(0.0026, 0.018, way * 0.0295 + Vector3(0, 0, 0.0165), "#1c1c1e r0.35", Vector3(90, 0, 0), 6)
	part(wheel.build(), Vector3.ZERO, _dial)
	_spokes = pivot(Vector3(DIAL.x, -0.09, 0.052), _swing)
	var grip := BowlingAssembly.new()
	for i: int in 3:
		var way := Basis(Vector3.BACK, TAU * i / 3.0) * Vector3.RIGHT
		grip.tube([Vector3.ZERO, way * 0.075 + Vector3(0, 0, 0.012)], 0.0062, "chrome")
		grip.ball(Vector3.ONE * 0.02, way * 0.077 + Vector3(0, 0, 0.012), "chrome")
	grip.ball(Vector3(0.03, 0.03, 0.026), Vector3(0, 0, 0.004), "chrome")
	part(grip.build(), Vector3.ZERO, _spokes)
	_station = station("Try the safe", "", Vector3(0.42, 0.6, 0.06), Vector3(0, 0.47, 0.32), Vector3(0, 0.66, 0.78), Vector3(0, 0.52, 0.28))
	_station.began.connect(func() -> void:
		_stops.clear()
		_way = 0
		_describe())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			var button := (event as InputEventMouseButton).button_index
			if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
				turn(1 if button == MOUSE_BUTTON_WHEEL_UP else -1)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			_try())
	_door_handle = handle("Close the safe", Vector3(0.42, 0.6, 0.1), middle, func(_player: Player) -> void: _open(false), _swing)
	var slip := Document.new()
	slip.text = "bowling/one_frame"
	add_child(slip)
	slip.position = Vector3(-0.02, 0.458, 0.02)
	slip.rotation.y = -0.05
	_insides.append(slip)
	_insides.append(handle("Look at the jar", Vector3(0.12, 0.16, 0.12), Vector3(0.1, 0.24, 0.0), func(_player: Player) -> void:
		Captions.say(self, "Quarters and dimes. He never took one of them to the bank.")))
	_insides.append(handle("Look at the parcel", Vector3(0.2, 0.26, 0.06), Vector3(-0.1, 0.29, -0.1), func(_player: Player) -> void:
		Captions.say(self, "A CLOSED sign, still in the paper it came in.")))
	_set_reach()
	set_process(true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_swing.rotation.y = -1.85 if is_open else 0.0
	_set_reach()


func _set_reach() -> void:
	_station.enabled = not is_open
	_station.collision_layer = 0 if is_open else Interactable.LAYER
	_door_handle.enabled = is_open
	_door_handle.collision_layer = Interactable.LAYER if is_open else 0
	for thing: Interactable in _insides:
		thing.enabled = is_open


func _describe() -> void:
	_station.say_hint("[A] [D]  Turn the dial: %d      [Space]  Try the handle      [Esc]  Step back" % _at)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := signi(roundi(_station.stick().x))
	if push == 0:
		_held = 0.0
		_part = 0.0
		return
	if _held == 0.0:
		turn(push)
	_held += delta
	if _held > 0.3:
		_part += delta * lerpf(SLOW, FAST, clampf((_held - 0.3) / 1.2, 0.0, 1.0))
		while _part >= 1.0:
			_part -= 1.0
			turn(push)


## Moves the dial one number. Changing direction sets the number it stopped at.
func turn(step: int) -> void:
	if _way != 0 and step != _way:
		_stops.append(_at)
		if _stops.size() > 2:
			_stops.pop_front()
	_way = step
	_at = posmod(_at + step, 100)
	_dial.rotation.z = TAU * _at / 100.0
	sound("bowling_dial_gate" if _feels_right() else "bowling_dial_click", HINGE + DIAL, -5.0 if _feels_right() else -16.0, randf_range(0.97, 1.03))
	_describe()


func _feels_right() -> bool:
	var stage := _stops.size()
	for i: int in stage:
		if _stops[i] != NUMBERS[i]:
			return false
	return _at == NUMBERS[stage]


func _try() -> void:
	var right := _stops.size() == 2 and _at == NUMBERS[2] and _stops[0] == NUMBERS[0] and _stops[1] == NUMBERS[1]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if not right:
		sound("bowling_locked", HINGE + DIAL, -8.0, 0.7)
		tween.tween_property(_spokes, "rotation:z", -0.12, 0.08)
		tween.tween_property(_spokes, "rotation:z", 0.0, 0.15)
		return
	tween.tween_property(_spokes, "rotation:z", -1.6, 0.5)
	await tween.finished
	_station.leave()
	_open(true)
	fact("bowling_safe_opened")


func _open(now: bool) -> void:
	is_open = now
	_set_reach()
	sound("bowling_safe_open" if now else "bowling_locker_close", HINGE, -4.0, 1.0 if now else 0.6)
	create_tween().tween_property(_swing, "rotation:y", -1.85 if now else 0.0, 1.1 if now else 0.7).set_trans(Tween.TRANS_SINE)
	if not now:
		_spokes.rotation.z = 0.0
		_stops.clear()
