class_name HauntedMarbleRun
extends HauntedNursery
## Wooden channels on the wall, and a marble. Every third one thinks better of
## it and rolls back up. The origin is on the wall, at the middle of the board.

const WIDE := 1.1
const RUNS := 6
const DROP := 0.2
const FALL := 0.075
const SPEED := 0.42

var sent := 0

var _marble: Node3D
var _path := PackedVector3Array()
var _is_busy := false
var _roll: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	var root := pivot(Vector3.ZERO)
	rounded(Vector3(WIDE + 0.16, 1.4, 0.02), 0.006, Vector3(0, 0, 0.01), "#5a4630 r0.7", root)
	for i: int in RUNS:
		var side := 1.0 if i % 2 == 0 else -1.0
		var high := 0.6 - i * DROP
		var from := Vector3(-side * WIDE * 0.45, high, 0.055)
		var to := Vector3(side * WIDE * 0.36, high - FALL, 0.055)
		_path.append_array(PackedVector3Array([from + Vector3(0, 0.017, 0), to + Vector3(0, 0.017, 0)]))
		var middle := (from + to) / 2.0
		var lean := atan2(to.y - from.y, to.x - from.x)
		var trough := pivot(middle, root)
		trough.rotation.z = lean
		var long := absf(from.distance_to(to)) + 0.04
		rounded(Vector3(long, 0.012, 0.05), 0.004, Vector3(0, -0.002, 0), "haunted_wood", trough)
		for z: float in [-0.024, 0.024]:
			rounded(Vector3(long, 0.026, 0.007), 0.003, Vector3(0, 0.01, z), "haunted_wood", trough)
		rounded(Vector3(0.02, 0.05, 0.05), 0.004, Vector3(side * WIDE * 0.47, high - FALL + 0.0, 0.05), "#7c2622 r0.5", root)
		if i == 2: # A little wheel to pass under.
			for k: int in 4:
				rounded(Vector3(0.09, 0.008, 0.03), 0.003, Vector3(0.18, high + 0.055, 0.055), "haunted_brass", root).rotation.z = k * PI / 4.0
	var bowl := Vector3(-WIDE * 0.42, -0.62, 0.075)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.004), Vector2(0.075, 0.035), Vector2(0.08, 0.05), Vector2(0.074, 0.05), Vector2(0.068, 0.036), Vector2(0.046, 0.012), Vector2(0, 0.009)]), Blocks.material("haunted_brass"), 24), bowl, root)
	fuse(root)
	_path.append(bowl + Vector3(0, 0.024, 0))
	_marble = pivot(bowl + Vector3(0, 0.024, 0))
	ball(0.014, Vector3.ZERO, "#3c6a8c r0.05 a0.8", _marble)
	ball(0.007, Vector3.ZERO, "#d86a2a r0.3 g0.3", _marble)
	_roll = loop("loop_" + N + "marble", Vector3.ZERO, -12.0, 9.0)
	_handle = handle("Drop the marble in the top", Vector3(WIDE + 0.1, 1.3, 0.1), Vector3(0, 0, 0.06), func(_by: Player) -> void: go())


func go() -> void:
	if _is_busy:
		return
	_is_busy = true
	sent += 1
	_marble.position = _path[0]
	sound(N + "clink", _path[0], -12.0, 1.2)
	_roll.play()
	await _travel(range(_path.size()), 1.0)
	if not is_inside_tree():
		return
	_roll.stop()
	sound(N + "clink", _marble.position, -4.0)
	if sent % 3 == 0:
		if not await pause(2.4):
			return
		_roll.play()
		var back := range(_path.size())
		back.reverse()
		await _travel(back, 0.7)
		if not is_inside_tree():
			return
		_roll.stop()
		sound(N + "clink", _marble.position, -8.0, 1.3)
		say("It has gone back to the top. It is waiting its turn.")
	_is_busy = false


func _travel(order: Array, haste: float) -> void:
	for i: int in range(1, order.size()):
		var from := _path[order[i - 1]]
		var to := _path[order[i]]
		var falls := absf(from.x - to.x) < 0.25
		var seconds := 0.24 / haste if falls else from.distance_to(to) / SPEED / haste
		var tween := create_tween()
		tween.tween_property(_marble, ^"position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tween.finished
		if not is_inside_tree():
			return
		if falls:
			sound(N + "block", to, -18.0, 1.6)
