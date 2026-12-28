extends Prop
## The wind in the shaft, heard faintly from the levels above, and the ice, which gives now and then.

const LEVEL := -18

var _wait := 8.0


func _ready() -> void:
	loop("loop_inferno_b18_wind", Vector3(0, 7.0, 0), -9.0, 30.0)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_second)
	add_child(timer)


func _on_second() -> void:
	_wait -= 1.0
	if _wait > 0.0:
		return
	_wait = randf_range(14.0, 38.0)
	var here := FloorManager.containing(self)
	if here != null and here.level <= LEVEL + 1:
		var turn := randf() * TAU
		sound("inferno_b18_ice_%d" % randi_range(1, 3), Vector3(sin(turn) * 12.0, 0.2, cos(turn) * 11.0), -16.0, randf_range(0.85, 1.1))
