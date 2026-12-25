class_name LullAlleyFireEscape
extends Prop
## A fire escape with a ladder on a counterweight. Pull it down, climb up, and there is a crate to
## sit on, level with the window across the way.

const TOP := 2.6
const LADDER_X := -1.0
const UP := 1.78 # How far the ladder hangs above where it ends.
const FOOT := Vector3(LADDER_X, 0.02, 1.62)
const LANDED := Vector3(-0.8, TOP + 0.02, 0.62)

var is_down := false

var _ladder: Node3D
var _pull: Interactable
var _climb: Interactable
var _weight: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_ladder = pivot(Vector3(LADDER_X, 0, 1.19))
	var iron := Blocks.material("#1f2426 r0.55 m0.5")
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.2, 0.1, 0), Vector3(side * 0.2, 3.3, 0)]), 0.014, iron, 7), Transform3D.IDENTITY])
	for i: int in 11:
		parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.2, 0.28 + i * 0.29, 0), Vector3(0.2, 0.28 + i * 0.29, 0)]), 0.011, iron, 6), Transform3D.IDENTITY])
	part(LullAlley.joined(parts), Vector3.ZERO, _ladder)
	_weight = pivot(Vector3(LADDER_X - 0.42, 0, 1.19))
	cylinder(0.055, 0.34, Vector3.ZERO, "#2b2f33 r0.6 m0.4", _weight)
	tube([Vector3(LADDER_X - 0.42, 3.62, 1.19), Vector3(LADDER_X - 0.3, 3.68, 1.19), Vector3(LADDER_X - 0.2, 3.62, 1.19)], 0.02, "#1f2426 r0.55 m0.5")
	tube([Vector3(LADDER_X - 0.31, 3.5, 1.13), Vector3(LADDER_X - 0.31, 3.66, 1.19)], 0.012, "#1f2426 r0.55 m0.5")
	_pull = handle("", Vector3(0.5, 0.4, 0.24), Vector3(LADDER_X, 2.02, 1.19), func(_by: Player) -> void: slide(not is_down))
	_climb = handle("Climb the ladder", Vector3(0.46, 1.3, 0.22), Vector3(LADDER_X, 1.05, 1.19), func(by: Player) -> void: climb(by, true))
	handle("Climb down", Vector3(0.56, 0.95, 0.2), Vector3(LADDER_X, TOP + 0.62, 1.1), func(by: Player) -> void: climb(by, false))
	_show(true)


func slide(now: bool) -> void:
	if _busy or now == is_down:
		return
	is_down = now
	_show(false)


func _show(instant: bool) -> void:
	_pull.prompt = "Push the ladder up" if is_down else "Pull the ladder down"
	LullAlley.allow(_climb, is_down)
	var at := 0.0 if is_down else UP
	var weight := 3.0 if is_down else 1.5
	if instant:
		_ladder.position.y = at
		_weight.position.y = weight
		return
	_busy = true
	sound("jazz_alley_ladder", Vector3(LADDER_X, 1.5, 1.2), -3.0 if is_down else -9.0, 1.0 if is_down else 1.15)
	var move := create_tween().set_parallel()
	move.tween_property(_ladder, ^"position:y", at, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if is_down else Tween.EASE_OUT)
	move.tween_property(_weight, ^"position:y", weight, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if is_down else Tween.EASE_OUT)
	move.chain().tween_callback(func() -> void: _busy = false)


## Takes the player up or down a rung at a time.
func climb(player: Player, up: bool) -> void:
	if _busy or player.frozen:
		return
	if not is_down:
		slide(true)
		await get_tree().create_timer(1.55, false).timeout
	if not is_inside_tree():
		return
	_busy = true
	player.stand()
	player.frozen = true
	var foot := to_global(FOOT)
	var head := foot + Vector3.UP * (TOP + 0.05)
	var landed := to_global(LANDED)
	var stops: Array[Vector3] = [player.global_position, foot]
	for i: int in 9:
		stops.append(foot.lerp(head, (i + 1) / 9.0))
	stops.append(landed)
	if not up:
		stops.reverse()
		stops[0] = player.global_position
		stops[-1] = foot
		stops.insert(1, landed)
	var way := create_tween()
	for i: int in range(1, stops.size()):
		var from := stops[i - 1]
		var to := stops[i]
		way.tween_method(func(t: float) -> void: player.place(from.lerp(to, t)), 0.0, 1.0, 0.24)
		if absf(to.y - from.y) > 0.1:
			way.tween_callback(func() -> void: sound("jazz_alley_rung", to_local(to), -9.0, randf_range(0.94, 1.08)))
	await way.finished
	player.frozen = false
	_busy = false


func capture() -> Variant:
	return is_down


func restore(state: Variant) -> void:
	is_down = bool(state)
	_show(true)
