extends WhiteRoomBathFitting
## A scale to stand on. Whoever made it had seen people read one and look
## pleased, or not, and wrote that down.

const WORDS: Array[String] = ["LESS", "ENOUGH", "MORE"]
const POINTS_TO: Array[float] = [0.0, 0.7, -0.72, -1.0] # By age, in radians from ENOUGH.
const LINES: Array[String] = ["Enough.", "A little more than enough.", "Less.", "It has to think about it."]

var _needle: Node3D
var _on := false
var _shown := -1.5
var _goal := -1.5
var _swing := 0.0


func _ready() -> void:
	middle = Vector3(0, 0.05, 0)
	var face := pivot(Vector3(0, 0.0632, 0.0))
	face.rotation.x = -PI / 2.0
	for i: int in 3:
		var angle := (1 - i) * 0.8
		words(WORDS[i], 0.014, Vector3(-sin(angle) * 0.076, cos(angle) * 0.076 - 0.06 + 0.02, 0), Color("4a5a62"), "serif", face).rotation.z = angle
	_needle = pivot(Vector3(0, 0.0645, 0.04))
	box(Vector3(0.004, 0.001, 0.09), Vector3(0, 0, -0.04), "#8a4038 r0.5", _needle)
	cylinder(0.008, 0.003, Vector3.ZERO, GOLD, _needle)
	handle("Read the scale", Vector3(0.36, 0.1, 0.36), Vector3(0, 0.04, 0), func(_player: Player) -> void:
		Captions.say(self, by_age(LINES) if _on else "Nothing, or slightly less. Stand on it."))
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)
	live()
	_needle.rotation.y = -_shown
	set_process(false)


func _look_about() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var from := player.global_position - global_position
	var now := absf(from.y) < 0.4 and Vector2(from.x, from.z).length() < (0.32 if _on else 0.24)
	if now == _on:
		return
	_on = now
	_goal = POINTS_TO[age_now()] if now else -1.5
	sound("penthouse_bedroom_scale", Vector3.ZERO, -8.0)
	set_process(true)
	if now:
		await get_tree().create_timer(1.3, false).timeout
		if is_inside_tree() and _on:
			Captions.say(self, by_age(LINES))


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	_swing += ((_goal - _shown) * 60.0 - _swing * 6.0) * step
	_shown += _swing * step
	_needle.rotation.y = -_shown
	if absf(_goal - _shown) < 0.002 and absf(_swing) < 0.01:
		set_process(false)
