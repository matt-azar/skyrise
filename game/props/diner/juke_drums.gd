class_name DinerJukeDrums
extends Prop
## The Tailfins' drums. Sit in with whatever the Stardial is playing.

const HINT := "[Space]  Kick      [A]  Snare      [W]  Hat      [D]  Ride      [S]  Tom      [Q]  Floor tom"
const SOUND := DinerJukeRecords.SOUND
const HAT := Vector3(0.68, 0.875, -0.12)
const RIDE := Vector3(-0.38, 1.05, 0.1)
const BRASS := "#c9a04a r0.28 m1"
## Each key's sound, the spot it hits, the hand and the loudness.
const HITS: Dictionary[StringName, Array] = {
	&"left": ["snare", Vector3(0.34, 0.65, -0.34), 0, -3.0], &"forward": ["hat", Vector3(0.6, 0.9, -0.18), 0, -7.0], &"right": ["ride", Vector3(-0.28, 1.05, 0.0), 1, -8.0],
	&"back": ["tom", Vector3(0.1, 0.85, 0.02), 1, -3.0], &"extra": ["floor_tom", Vector3(-0.5, 0.61, -0.32), 1, -2.0],
}

var _hat: Node3D
var _ride: Node3D
var _sticks: Array[Node3D] = []
var _moves: Array[Tween] = [null, null]
var _station: PropStation


func _ready() -> void:
	var bowl: Array[Vector2] = [Vector2(0.004, 0.012), Vector2(0.03, 0.012), Vector2(0.045, 0.004), Vector2(0.17, -0.012), Vector2(0.17, -0.014), Vector2(0.045, 0.002), Vector2(0.004, 0.009)]
	_hat = pivot(HAT)
	lathe(bowl, Vector3(0, 0.012, 0), BRASS, _hat)
	lathe(bowl, Vector3.ZERO, BRASS, _hat).rotation.x = PI
	_ride = pivot(RIDE)
	_ride.rotation = Vector3(-0.2, 0, -0.16)
	var wide: Array[Vector2] = []
	for point: Vector2 in bowl:
		wide.append(point * Vector2(1.45, 1.3))
	lathe(wide, Vector3.ZERO, BRASS, _ride)
	for hand: int in 2:
		var stick := pivot(Vector3.ZERO)
		tube([Vector3(0, 0, -0.012), Vector3(0, 0, -0.39)], 0.0062, "#d9b27a r0.5", stick)
		ball(0.0075, Vector3(0, 0, -0.004), "#d9b27a r0.5", stick)
		_sticks.append(stick)
	_rest()
	# The bass drum's head. The baked one lies in the plane of its hoop, and the two would flicker.
	cylinder(0.2725, 0.002, Vector3(0, 0.28, 0.2515), "#f1e7d0 r0.6").rotation.x = PI / 2.0
	words("The", 0.075, Vector3(-0.1, 0.38, 0.284), Color("2aa39b"), "script").visibility_range_end = 12.0
	words("Tailfins", 0.15, Vector3(0, 0.275, 0.284), Color("c4202b"), "script").visibility_range_end = 16.0
	_station = station("Sit in", HINT, Vector3(1.3, 0.95, 1.0), Vector3(0, 0.5, -0.1), Vector3(0, 1.4, -0.92), Vector3(0.04, 0.6, 0.16))
	_station.field_of_view = 72.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_rest)


func hit(action: StringName) -> void:
	if action == &"fire":
		sound(SOUND + "kick", Vector3(0, 0.3, 0.1), 0.0, randf_range(0.98, 1.02))
		return
	var what: Array = HITS[action]
	sound(SOUND + String(what[0]), what[1], float(what[3]) + randf_range(-1.5, 0.5), randf_range(0.98, 1.02))
	_strike(int(what[2]), what[1])
	if action == &"right":
		_shake(_ride, -0.12, -0.2)
	elif action == &"forward":
		_shake(_hat, 0.05, 0.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	for action: StringName in [&"fire", &"left", &"right", &"forward", &"back", &"extra"]:
		if event.is_action_pressed(action):
			hit(action)
			return


func _strike(hand: int, at: Vector3) -> void:
	if _moves[hand] != null:
		_moves[hand].kill()
	var stick := _sticks[hand]
	stick.position = at + Vector3(0, 0.12, 0)
	stick.rotation = Vector3(-0.3, 0.35 if hand == 0 else -0.35, 0)
	_moves[hand] = create_tween()
	_moves[hand].tween_property(stick, ^"position", at + Vector3(0, 0.008, 0), 0.035)
	_moves[hand].tween_property(stick, ^"position", at + Vector3(0, 0.09, -0.03), 0.16)


func _shake(node: Node3D, to: float, back: float) -> void:
	var tween := create_tween()
	tween.tween_property(node, ^"rotation:x", to, 0.04)
	tween.tween_property(node, ^"rotation:x", back, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _rest() -> void: # Crossed on the snare, as they were left
	for hand: int in 2:
		if _moves[hand] != null:
			_moves[hand].kill()
		_sticks[hand].position = Vector3(0.34 + (0.05 if hand == 0 else -0.05), 0.652 + hand * 0.012, -0.24)
		_sticks[hand].rotation = Vector3(0, 0.5 if hand == 0 else -0.45, 0)
