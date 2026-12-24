class_name HauntedSleepBrush
extends HauntedSleep
## A silver hairbrush. It is never quite where it was left, and it finishes its
## hundred strokes on hair nobody can see.

const LINES: Array[String] = ["One long gray hair. The handle is warm.", "Ninety-eight. Ninety-nine.", "It would like to be put down where it was."]
const PLACES: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-0.17, 0, 0.05), Vector3(0.12, 0, 0.07), Vector3(-0.3, 0, -0.03)]

var place := 0

var _brush: Node3D
var _handle: Interactable
var _strokes := 0
var _tween: Tween


func _ready() -> void:
	_brush = pivot(Vector3.ZERO)
	var made := pivot(Vector3.ZERO, _brush)
	part(HauntedShapes.sphere(Vector3(0.066, 0.02, 0.11), Blocks.material("haunted_silver"), 18), Vector3(0, 0.032, -0.05), made)
	rounded(Vector3(0.052, 0.022, 0.09), 0.005, Vector3(0, 0.013, -0.05), "#2a201a r1", made)
	tube([Vector3(0, 0.031, 0), Vector3(0, 0.028, 0.04), Vector3(0, 0.026, 0.08), Vector3(0, 0.027, 0.115)] as Array[Vector3], 0.007, "haunted_silver", made)
	ball(0.01, Vector3(0, 0.027, 0.12), "haunted_silver", made)
	fuse(made)
	_handle = handle("Take the hairbrush", Vector3(0.1, 0.07, 0.24), Vector3(0, 0.03, 0.02), _on_used, _brush)
	HauntedHouse.behind_back(self, 11.0, Vector3(0, 0.05, 0), _wander)


func _wander() -> void:
	if _tween != null and _tween.is_running():
		return
	place = (place + 1 + randi() % (PLACES.size() - 1)) % PLACES.size()
	_brush.position = PLACES[place]
	_brush.rotation.y = randf_range(-0.9, 0.9)


func _on_used(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	var home := _brush.transform
	sound(S + "hairbrush", _brush.position, -8.0, 0.92)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	var high := Vector3(0.0, 0.62, 0.6) # Where a seated head would be, beside yours.
	_tween.tween_property(_brush, "position", high, 0.6)
	_tween.parallel().tween_property(_brush, "rotation", Vector3(-1.2, 0.0, 0.2), 0.6)
	for i: int in 3:
		_tween.tween_property(_brush, "position", high + Vector3(0, -0.3, 0.03), 0.55)
		_tween.tween_property(_brush, "position", high, 0.35)
	_tween.tween_property(_brush, "transform", home, 0.7)
	_tween.tween_callback(say_next.bind(LINES, _strokes))
	_strokes += 1
