extends PenthouseRoom
## A bathroom scale. It weighs whoever stands on it, and once, it weighs two.

const ONE := 148.0

var times := 0

var _needle: Node3D
var _on := false
var _shown := 0.0
var _goal := 0.0
var _swing := 0.0


func _ready() -> void:
	remember()
	dial("scale.jpg", 0.067, Vector3(0, 0.0525, -0.095), 0.12).rotation.x = -PI / 2.0
	_needle = pivot(Vector3(0, 0.054, -0.095))
	box(Vector3(0.004, 0.001, 0.056), Vector3(0, 0, -0.018), "pent_rust", _needle)
	cylinder(0.006, 0.003, Vector3.ZERO, "pent_brass", _needle)
	handle("Read the scale", Vector3(0.3, 0.08, 0.34), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		Captions.say(self, "%d pounds." % roundi(_goal) if _on else "Zero. Stand on it."))
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)
	set_process(false)


func more() -> Variant:
	return times


func restore_more(state: Variant) -> void:
	times = int(state)


func _look_about() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var from := player.global_position - global_position
	var now := absf(from.y) < 0.4 and Vector2(from.x, from.z).length() < (0.3 if _on else 0.22)
	if now == _on:
		return
	_on = now
	sound(S + "scale", Vector3.ZERO, -8.0)
	set_process(true)
	_goal = 0.0
	if now:
		times += 1
		# The third time, there are two of you.
		_goal = 291.0 if times == 3 else ONE + (times % 2)
		var said := times
		if await pause(1.3) and _on and times == said:
			Captions.say(self, "291 pounds. For two, that is about right." if said == 3 else "%d pounds." % roundi(_goal))


func _process(delta: float) -> void:
	_swing += ((_goal - _shown) * 70.0 - _swing * 7.0) * delta
	_shown += _swing * delta
	_needle.rotation.y = -TAU * _shown / 320.0
	if absf(_goal - _shown) < 0.05 and absf(_swing) < 0.05:
		set_process(false)
