extends Prop
## Four pieces of a drum kit whose drummer did not come back for them.

const HINT := "[Space]  Kick      [A]  Snare      [S]  Rim      [W]  Hat      [Q]  Open hat      [D]  Ride"
const SNARE := Vector3(0.32, 0.645, -0.32)
const HAT := Vector3(0.66, 0.875, -0.12)
const RIDE := Vector3(-0.44, 1.02, 0.03)
const BRASS := "#c09a48 r0.3 m1"
## What each key hits: the sound, where, which hand and how loud.
const HITS: Dictionary[StringName, Array] = {
	&"left": ["snare", SNARE, 0, -5.0],
	&"back": ["rim", SNARE + Vector3(0.12, 0, 0.1), 0, -8.0],
	&"forward": ["hat", HAT + Vector3(-0.1, 0, -0.06), 0, -12.0],
	&"extra": ["hat_open", HAT + Vector3(-0.12, 0, -0.06), 0, -12.0],
	&"right": ["ride", RIDE + Vector3(0.1, 0, -0.1), 1, -10.0],
}

var _station: PropStation
var _hat: Node3D
var _ride: Node3D
var _beater: Node3D
var _sticks: Array[Node3D] = []
var _moves: Array[Tween] = [null, null]
var _shaking: Dictionary[Node3D, Tween] = {}


func _ready() -> void:
	var bowl: Array[Vector2] = [Vector2(0.004, 0.012), Vector2(0.03, 0.012), Vector2(0.045, 0.004), Vector2(0.17, -0.012), Vector2(0.17, -0.014), Vector2(0.045, 0.002), Vector2(0.004, 0.009)]
	_hat = pivot(HAT)
	lathe(bowl, Vector3(0, 0.012, 0), BRASS, _hat)
	lathe(bowl, Vector3.ZERO, BRASS, _hat).rotation.x = PI
	cylinder(0.01, 0.05, Vector3(0, 0.035, 0), "chrome", _hat)
	_ride = pivot(RIDE)
	_ride.rotation = Vector3(-0.22, 0, -0.16)
	var wide: Array[Vector2] = []
	for point: Vector2 in bowl:
		wide.append(point * Vector2(1.5, 1.35))
	lathe(wide, Vector3.ZERO, BRASS, _ride)
	cylinder(0.01, 0.03, Vector3(0, 0.02, 0), "chrome", _ride)
	# The pedal: the beater swings on to the skin at z = -0.14.
	box(Vector3(0.09, 0.012, 0.24), Vector3(0, 0.035, -0.32), "#9a9da0 r0.35 m1").rotation.x = -0.14
	_beater = pivot(Vector3(0, 0.08, -0.23))
	tube([Vector3.ZERO, Vector3(0, 0.17, 0)], 0.004, "chrome", _beater)
	ball(0.026, Vector3(0, 0.18, 0), "#efe2c6 r0.9", _beater)
	_beater.rotation.x = -0.35
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.045, 0.0, -0.23), Vector3(side * 0.045, 0.085, -0.23)], 0.006, "chrome")
	tube([Vector3(-0.045, 0.082, -0.23), Vector3(0.045, 0.082, -0.23)], 0.006, "chrome")
	for hand: int in 2:
		var stick := pivot(Vector3.ZERO)
		# The tip is at the pivot and the hand's end toward the drummer.
		tube([Vector3(0, 0, 0), Vector3(0, 0, -0.012), Vector3(0, 0, -0.05), Vector3(0, 0, -0.39)], 0.006, "#d9b27a r0.5", stick)
		ball(0.0075, Vector3(0, 0, -0.004), "#d9b27a r0.5", stick)
		_sticks.append(stick)
	_rest()
	words("The Splits", 0.09, Vector3(0, 0.28, 0.253), Color("7a2430"), "script")
	_station = station("Sit in", HINT, Vector3(1.3, 0.95, 1.0), Vector3(0, 0.5, -0.1), Vector3(0, 1.36, -0.86), Vector3(0.05, 0.62, 0.16))
	_station.field_of_view = 72.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_pick_up)
	_station.finished.connect(_rest)


func hit(action: StringName) -> void:
	if action == &"fire":
		sound("bowling_music_kick", Vector3(0, 0.3, 0.1), -3.0, randf_range(0.98, 1.02))
		_shake(_beater, 0.33, -0.35, 0.05)
		return
	var what: Array = HITS[action]
	sound("bowling_music_" + String(what[0]), what[1], float(what[3]) + randf_range(-1.5, 0.5), randf_range(0.98, 1.02))
	_strike(int(what[2]), what[1])
	if action == &"right":
		_shake(_ride, -0.14, -0.22, 0.04)
	elif action != &"left" and action != &"back":
		_shake(_hat, 0.05, 0.0, 0.03)


func _on_pressed(event: InputEvent) -> void:
	for action: StringName in [&"fire", &"left", &"right", &"forward", &"back", &"extra"]:
		if event.is_action_pressed(action):
			hit(action)


## The stick comes down on a place and springs back.
func _strike(hand: int, at: Vector3) -> void:
	var stick := _sticks[hand]
	if _moves[hand] != null:
		_moves[hand].kill()
	stick.position = at + Vector3(0, 0.03, 0)
	stick.rotation.x = 0.35
	var move := create_tween()
	_moves[hand] = move
	move.tween_property(stick, ^"position", at + Vector3(0, 0.008, 0), 0.03)
	move.parallel().tween_property(stick, ^"rotation:x", 0.16, 0.03)
	move.tween_property(stick, ^"position", at + Vector3(0, 0.09, 0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	move.parallel().tween_property(stick, ^"rotation:x", 0.0, 0.14)


func _shake(thing: Node3D, to: float, back: float, seconds: float) -> void:
	if _shaking.has(thing):
		_shaking[thing].kill()
	var tween := create_tween()
	_shaking[thing] = tween
	tween.tween_property(thing, ^"rotation:x", to, seconds)
	tween.tween_property(thing, ^"rotation:x", back, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _pick_up() -> void:
	_sticks[0].transform = Transform3D(Basis(Vector3.UP, -0.25), SNARE + Vector3(0, 0.09, 0))
	_sticks[1].transform = Transform3D(Basis(Vector3.UP, 0.4), RIDE + Vector3(0.1, 0.09, -0.1))


## Crossed on the snare, where they were left.
func _rest() -> void:
	for hand: int in 2:
		if _moves[hand] != null:
			_moves[hand].kill()
		_sticks[hand].transform = Transform3D(Basis(Vector3.UP, 0.5 if hand == 0 else -0.35), SNARE + Vector3(0.05 if hand == 0 else -0.06, 0.007 + hand * 0.013, 0.2))
