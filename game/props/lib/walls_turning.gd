class_name LibWallsTurning
extends Prop
## The south side of the room of lost books. On a first visit it is a case like the
## others. From the second on there is a way through it, so the passage is longer.

const HOLE := Vector3(0, 1.2, 0.15)

var is_open := false

var _case: Node3D
var _arch: Node3D


func _ready() -> void:
	_case = (load("res://game/props/generated/lib_walls_lost_case.tscn") as PackedScene).instantiate() as Node3D
	add_child(_case)
	var rows: Array = []
	for bay: int in 3:
		for row: int in LibWallsLost.ROWS.size():
			var from := -0.91 + bay * 0.62
			rows.append([LibWallsLost.ROWS[row], from, from + (0.58 if (bay + row) % 3 else 0.3), 0.075, 0.27, 0.14])
	LibWallsKit.fill(_case, rows, 47, LibWallsLost.PALE)
	_arch = (load("res://game/props/generated/lib_walls_arch.tscn") as PackedScene).instantiate() as Node3D
	add_child(_arch)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)
	LibWallsKit.when_restored(self, func() -> void: _show(_visits() >= 2))
	_show(false)


func _visits() -> int:
	return int(LibWallsKit.memory(self).get(LibWallsPassage.VISITS, 0))


func _look() -> void:
	if is_open or _visits() < 2:
		return
	var library := Lanthorn.of(self)
	if library != null and not library.is_any_watched([to_global(HOLE), to_global(HOLE + Vector3(0.7, 0.6, 0)), to_global(HOLE - Vector3(0.7, 0.6, 0))]):
		_show(true)


func _show(now: bool) -> void:
	is_open = now
	_case.visible = not now
	_arch.visible = now
	for shape: Node in _case.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred(&"disabled", now)
