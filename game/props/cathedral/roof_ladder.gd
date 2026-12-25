class_name CathedralRoofLadder
extends Prop
## The ladder up the scaffold. It leans north, and carries the player up to the planks and back.
## Both ends are given from the prop, whose origin is the ladder's foot.

@export var top := Vector3(0, 2.0, -1.2)
@export var foot := Vector3(0, 0, 0.75)

var _busy := false


func _ready() -> void:
	handle("Climb the ladder", Vector3(0.5, 1.5, 0.3), Vector3(0, 0.95, 0.02), func(player: Player) -> void: _climb(player, top))
	handle("Climb down", Vector3(0.56, 0.7, 0.16), Vector3(0, top.y + 0.62, -0.42), func(player: Player) -> void: _climb(player, foot))


func _climb(player: Player, to: Vector3) -> void:
	if _busy:
		return
	_busy = true
	player.frozen = true
	var from := player.global_position
	var goal := to_global(to)
	var up := goal.y > from.y
	var rung := to_global(Vector3(0, 0, 0.32) if up else Vector3(0, 0, -0.1))
	var over := Vector3(rung.x, goal.y + (0.1 if up else 0.0), rung.z) if up else Vector3(rung.x, from.y + 0.05, to_global(Vector3(0, 0, 0.35)).z)
	var steps := create_tween()
	var tread := func(at: Vector3) -> void: player.place(at)
	if up:
		steps.tween_method(tread, from, Vector3(rung.x, from.y, rung.z), 0.25)
		steps.tween_method(tread, Vector3(rung.x, from.y, rung.z), over, 1.5)
		steps.tween_method(tread, over, goal + Vector3.UP * 0.02, 0.5)
	else:
		steps.tween_method(tread, from, over, 0.5)
		steps.tween_method(tread, over, Vector3(over.x, goal.y + 0.03, over.z), 1.4)
		steps.tween_method(tread, Vector3(over.x, goal.y + 0.03, over.z), goal + Vector3.UP * 0.02, 0.25)
	var rungs := create_tween()
	for i: int in 6:
		rungs.tween_callback(func() -> void: sound("cathedral_roof_tread", Vector3(0, 1.0, 0), -12.0, randf_range(1.1, 1.35)))
		rungs.tween_interval(0.32)
	await steps.finished
	player.frozen = false
	_busy = false
