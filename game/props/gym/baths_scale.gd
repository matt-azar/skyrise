extends Prop
## A doctor's scale. Step on and the weights find the balance by themselves.

const BEAM := Vector3(0, 1.42, 0.02)
const OWN := 152.0 # Pounds, dressed.
const IVY := 64.0

var visits := 0

var _station: PropStation
var _big: Node3D
var _small: Node3D
var _beam: Node3D
var _shown := 0.0
var _goal := 0.0
var _said := true
var _time := 0.0


func _ready() -> void:
	remember()
	_beam = pivot(BEAM)
	var bar := BowlingAssembly.new()
	bar.box(Vector3(0.44, 0.03, 0.008), Vector3(0, 0.024, 0), "chrome")
	bar.box(Vector3(0.44, 0.03, 0.008), Vector3(0, -0.024, 0), "chrome")
	bar.box(Vector3(0.018, 0.09, 0.012), Vector3(-0.215, 0, 0), GymClub.INK)
	bar.box(Vector3(0.018, 0.09, 0.012), Vector3(0.215, 0, 0), GymClub.INK)
	for i: int in 6:
		bar.text(str(i * 50), 0.017, Vector3(-0.18 + i * 0.07, -0.024, 0.0045), GymClub.INK, "bold")
	for i: int in 11:
		bar.box(Vector3(0.0015, 0.009, 0.001), Vector3(-0.18 + i * 0.035, 0.014, 0.0045), GymClub.INK)
		if i % 2 == 0:
			bar.text(str(i * 5), 0.012, Vector3(-0.18 + i * 0.035, 0.0265, 0.0045), GymClub.INK, "bold")
	part(bar.build(), Vector3.ZERO, _beam)
	_big = pivot(Vector3(-0.18, -0.024, 0), _beam)
	rounded(Vector3(0.03, 0.05, 0.03), 0.006, Vector3(0, -0.012, 0), GymClub.GREEN, _big)
	_small = pivot(Vector3(-0.18, 0.024, 0), _beam)
	rounded(Vector3(0.018, 0.036, 0.022), 0.005, Vector3(0, 0.012, 0), GymClub.GREEN, _small)
	_beam.rotation.z = -0.07
	_station = station("Step on the scale", "[Esc]  Step off", Vector3(0.5, 1.7, 0.6), Vector3(0, 0.85, 0.12), Vector3(0, 1.6, 0.62), BEAM)
	_station.field_of_view = 52.0
	_station.began.connect(_step_on)
	_station.finished.connect(_step_off)
	set_process(false)


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state)


func _step_on() -> void:
	visits += 1
	var held := Hands.carried(self)
	_goal = OWN + (held.mass * 2.2 if held != null else 0.0)
	_said = false
	_time = 0.0
	sound("hotel_scale", Vector3(0, 0.1, 0.1), -8.0)
	set_process(true)


func _step_off() -> void:
	if not is_inside_tree():
		return
	sound("hotel_scale", Vector3(0, 0.1, 0.1), -14.0, 1.2)
	_goal = 0.0
	_said = true
	if visits != 2:
		return
	# Once, soon after, the weights move again for somebody lighter.
	await get_tree().create_timer(6.0, false).timeout
	if is_inside_tree() and not _station.in_use():
		_goal = IVY
		sound("hotel_scale", Vector3(0, 0.1, 0.1), -10.0, 0.95)
		set_process(true)


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, _goal, delta * 75.0)
	var fifties := floorf(_shown / 50.0)
	_big.position.x = lerpf(_big.position.x, -0.18 + fifties * 0.07, 1.0 - exp(-8.0 * delta))
	_small.position.x = lerpf(_small.position.x, -0.18 + (_shown - fifties * 50.0) * 0.007, 1.0 - exp(-10.0 * delta))
	var balanced := absf(_shown - _goal) < 0.1
	var rest := (-0.07 if _goal <= 0.0 else 0.0) if balanced else (0.05 if _goal > _shown else -0.07)
	_beam.rotation.z = lerpf(_beam.rotation.z, rest + (0.02 * sin(_time * 7.0) * exp(-_time * 0.7) if _goal > 0.0 else 0.0), 1.0 - exp(-7.0 * delta))
	if balanced and absf(_beam.rotation.z - rest) < 0.0015:
		if not _said:
			_said = true
			var lines: Array = GymBaths.data().says.scale
			Captions.say(self, "%d pounds. %s" % [roundi(_goal), lines[(visits - 1) % lines.size()]])
		set_process(false)
