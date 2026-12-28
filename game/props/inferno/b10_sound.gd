extends Prop
## The quiet of Limbo: the great room, and now and then the glass of the chandelier.

const LEVEL := -10

var _wait := 6.0


func _ready() -> void:
	loop("loop_inferno_b10_room", Vector3(0, 2.5, -8), -17.0, 22.0)
	loop("loop_inferno_b10_room", Vector3(0, 2.5, 10), -17.0, 22.0)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_second)
	add_child(timer)


func _on_second() -> void:
	_wait -= 1.0
	if _wait > 0.0:
		return
	_wait = randf_range(9.0, 26.0)
	var here := FloorManager.containing(self)
	if here != null and here.level >= LEVEL - 1:
		sound("inferno_b10_glass_%d" % randi_range(1, 3), Vector3(0, 3.0, 0), -20.0, randf_range(0.94, 1.05))
