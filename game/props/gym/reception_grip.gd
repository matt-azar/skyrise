class_name GymGripMachine
extends Prop
## A strength tester. Squeeze as fast as you can while the needle is live.

const DIAL := Vector3(0, 1.65, 0.062)
const SECONDS := 6.0
const FULL := 200.0
const SQUEEZE := 15.0
const RANKS: Array[Array] = [[40.0, "Good with paperwork"], [80.0, "Opens own jars"], [120.0, "Regular member"], [155.0, "Coach would like a word"], [185.0, "Rooster is worried"], [999.0, "Ring the bell"]]

var best := 0.0

var _station: PropStation
var _needle: Node3D
var _force := 0.0
var _peak := 0.0
var _left := 0.0
var _live := false
var _shown: Label3D
var _lamps: Array[MeshInstance3D] = []
var _grip: Node3D


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	for i: int in 41:
		var turn := _angle(i * 5.0)
		var long := 0.03 if i % 4 == 0 else 0.014
		made.box(Vector3(0.004 if i % 4 == 0 else 0.0018, long, 0.001), DIAL + Vector3(-sin(turn), cos(turn), 0) * (0.212 - long / 2.0), GymClub.INK, Vector3(0, 0, rad_to_deg(turn)))
		if i % 8 == 0:
			made.text(str(i * 5), 0.036, DIAL + Vector3(-sin(turn), cos(turn), 0) * 0.158, GymClub.INK, "bold")
	made.text("POUNDS", 0.026, DIAL + Vector3(0, -0.06, 0), GymClub.ORANGE, "round")
	made.text("TEST YOUR GRIP", 0.062, Vector3(0, 1.3, 0.0325), GymClub.INK, "round")
	made.text("One cent. Already paid.", 0.036, Vector3(0, 1.235, 0.0325), GymClub.COBALT, "bold")
	part(made.build(), Vector3.ZERO)
	_needle = pivot(DIAL + Vector3(0, 0, 0.004))
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.006, -0.04), Vector2(0.006, -0.04), Vector2(0.0015, 0.185), Vector2(-0.0015, 0.185)]), 0.002, Vector3.ZERO, GymClub.ORANGE)
	hand.cylinder(0.016, 0.006, Vector3.ZERO, GymClub.INK, Vector3(90, 0, 0))
	part(hand.build(), Vector3.ZERO, _needle)
	for i: int in 6:
		_lamps.append(ball(0.016, Vector3(-0.2 + i * 0.08, 1.12, 0.04), "#5a5046 r0.25"))
	_grip = pivot(Vector3(0, 1.075, 0.14))
	var bars := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		bars.tube([Vector3(-0.11, 0, side * 0.026), Vector3(0.11, 0, side * 0.026)], 0.013, GymClub.ORANGE)
	for x: float in [-0.11, 0.11]:
		bars.box(Vector3(0.022, 0.07, 0.09), Vector3(x, -0.02, 0), GymReception.CHROME)
	part(bars.build(), Vector3.ZERO, _grip)
	_shown = words("", 0.04, Vector3(0, 0.9, 0.2335), Color("f1ece0"), "bold")
	_station = station("Test your grip", "", Vector3(0.64, 1.0, 0.46), Vector3(0, 1.4, 0.05), Vector3(0, 1.52, 0.95), Vector3(0, 1.4, 0))
	_station.began.connect(func() -> void:
		_station.say_hint("[Space]  Squeeze, again and again      [Esc]  Step back"))
	_station.finished.connect(func() -> void: _live = false)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			squeeze())
	_show_best()
	_turn()
	set_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)
	_show_best()


func squeeze() -> void:
	if not _live:
		if _left < 0.0: # Let the last result stand for a moment.
			return
		_live = true
		_left = SECONDS
		_peak = 0.0
		_shown.text = "SQUEEZE"
	_force += SQUEEZE * lerpf(1.0, 0.42, _force / FULL)
	_grip.scale.z = 0.8
	sound("gym_reception_pedal", _grip.position, -10.0, 0.9 + _force / FULL * 0.4)
	set_process(true)


func _process(delta: float) -> void:
	_force = maxf(_force - (18.0 + _force * 0.42) * delta, 0.0)
	_peak = maxf(_peak, _force) if _live else _peak
	_grip.scale.z = move_toward(_grip.scale.z, 1.0, delta * 2.5)
	_turn()
	for i: int in _lamps.size():
		_lamps[i].material_override = Blocks.paint("#ffb040 r0.3 g2.4") if _live and _force > RANKS[i][0] * 0.86 else null
	_left -= delta
	if _live and _left <= 0.0:
		_score()
	elif not _live and _left < -1.5:
		_left = 0.0
	if not _live and _force <= 0.0 and _left >= 0.0:
		set_process(false)


func _score() -> void:
	_live = false
	_left = -0.001
	best = maxf(best, _peak)
	for i: int in RANKS.size():
		if _peak < float(RANKS[i][0]):
			_shown.text = "%d LB\n%s" % [roundi(_peak), RANKS[i][1]]
			if i >= 4:
				sound("gym_reception_bell", DIAL, -4.0)
			break
	fact("gym_grip")


func _show_best() -> void:
	_shown.text = "" if best <= 0.0 else "BEST  %d LB" % roundi(best)


func _angle(pounds: float) -> float:
	return deg_to_rad(120.0 - pounds * 1.2)


func _turn() -> void:
	_needle.rotation.z = _angle(minf(_force, FULL + 6.0))
