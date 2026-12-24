class_name GymRingBowls
extends GymRingProp
## Five frosted crystal bowls on a low table. A tap strikes one. Held, the mallet
## goes round the rim until it sings.
##
## The origin is on the floor. Whoever plays kneels at +Z.

const NOTES: Array[float] = [0.75, 0.84375, 1.0, 1.125, 1.265625]
const WIDTHS: Array[float] = [0.3, 0.27, 0.24, 0.215, 0.19]
const PLACES: Array[Vector2] = [Vector2(-0.56, -0.02), Vector2(-0.27, 0.05), Vector2(0.0, -0.03), Vector2(0.25, 0.05), Vector2(0.48, -0.01)]
const TABLE := 0.34
const EYE := Vector3(0, 1.0, 0.72)

var chosen := 2

var _bowls: Array[Node3D] = []
var _glass: Array[StandardMaterial3D] = []
var _glow: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _mallet: Node3D
var _hum: AudioStreamPlayer3D
var _held := 0.0
var _rim := 0.0
var _around := 0.0
var _strike := 0.0
var _station: PropStation


func _ready() -> void:
	for i: int in 5:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("eef3f4")
		glass.roughness = 0.32
		glass.emission_enabled = true
		glass.emission = Color("bfe0f2")
		glass.emission_energy_multiplier = 0.06
		_glass.append(glass)
		var bowl := pivot(Vector3(PLACES[i].x, TABLE, PLACES[i].y))
		var wide := WIDTHS[i] / 2.0
		var tall := WIDTHS[i] * 0.78
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(wide * 0.5, 0.013), Vector2(wide * 0.86, 0.05), Vector2(wide, tall * 0.5), Vector2(wide, tall),
				Vector2(wide - 0.008, tall), Vector2(wide - 0.008, tall * 0.5), Vector2(wide * 0.8, 0.06), Vector2(0, 0.022)]), glass, 36), Vector3.ZERO, bowl)
		lathe([Vector2(wide * 0.62, 0), Vector2(wide * 0.68, 0.01), Vector2(wide * 0.62, 0.02), Vector2(0, 0.02)], Vector3.ZERO, "#1f57b8 r0.8", bowl)
		_bowls.append(bowl)
	_mallet = pivot(Vector3(0.72, TABLE + 0.02, 0.1))
	cylinder(0.009, 0.2, Vector3(0, 0.1, 0), "maple", _mallet)
	cylinder(0.02, 0.07, Vector3(0, 0.03, 0), "#1f57b8 r0.9", _mallet)
	_hum = loop("loop_gym_ring_bowl", Vector3(0, TABLE + 0.2, 0), -60.0, 18.0)
	_station = station("Kneel at the singing bowls", "[Space]  Strike, hold to make it sing      [A] [D]  Choose      [Esc]  Stand up",
			Vector3(1.4, 0.4, 0.5), Vector3(0, TABLE + 0.1, 0), EYE, Vector3(0, TABLE + 0.05, -0.05))
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: fact("gym_ring_bowls"))
	_station.pressed.connect(_pressed)
	set_process(false)
	_rest()


func strike(which: int, loud := 1.0) -> void:
	chosen = which
	_glow[which] = 1.0
	_strike = 1.0
	sound(S + "bowl", _bowls[which].position, linear_to_db(loud) - 1.0, NOTES[which])
	set_process(true)


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		chosen = clampi(chosen + (1 if event.is_action_pressed(&"right") else -1), 0, 4)
		_rim = 0.0
		_held = 0.0
	elif event.is_action_pressed(&"fire"):
		strike(chosen)
		_held = 0.0


func _process(delta: float) -> void:
	var holding := _station.is_held()
	_held = _held + delta if holding else 0.0
	_rim = move_toward(_rim, 1.0 if _held > 0.35 else 0.0, delta / (2.6 if holding else 1.4))
	if _rim > 0.0:
		_hum.pitch_scale = NOTES[chosen]
		_hum.volume_db = linear_to_db(_rim) - 1.0
		if not _hum.playing:
			_hum.play()
		_glow[chosen] = maxf(_glow[chosen], _rim)
	elif _hum.playing:
		_hum.stop()
	var lit := 0.0
	for i: int in 5:
		_glow[i] *= exp(-0.55 * delta)
		_glass[i].emission_energy_multiplier = 0.06 + 0.75 * _glow[i]
		lit = maxf(lit, _glow[i])
	_strike = move_toward(_strike, 0.0, delta * 3.0)
	if _station.in_use():
		var wide := WIDTHS[chosen] / 2.0 + 0.022
		_around += delta * (1.5 + 3.0 * _rim)
		var angle := _around if _held > 0.35 else PI / 2.0 - 0.4
		if _held <= 0.35:
			_around = angle
		var goal := _bowls[chosen].position + Vector3(cos(angle) * (wide + 0.05 * (1.0 - _strike) * float(_held <= 0.35)), WIDTHS[chosen] * 0.7, sin(angle) * wide)
		_mallet.position = _mallet.position.lerp(goal, 1.0 - exp(-16.0 * delta))
		_mallet.rotation = Vector3(0.35, 0, -0.4)
	else:
		_rest()
		if lit < 0.01 and _rim <= 0.0:
			set_process(false)


func _rest() -> void:
	_mallet.position = Vector3(0.72, TABLE + 0.012, 0.1)
	_mallet.rotation = Vector3(PI / 2.0, 0.3, 0)
