extends WhiteRoomBathFitting
## A scale to stand on.

const FULL := 300.0 # Pounds, once round the dial.

var _needle: Node3D
var _on := false
var _shown := 0.0 # Pounds.
var _goal := 0.0
var _swing := 0.0


func _ready() -> void:
	middle = Vector3(0, 0.05, 0)
	var face := pivot(Vector3(0, 0.0632, 0.0))
	face.rotation.x = -PI / 2.0
	for i: int in 30:
		var turn := TAU * i / 30.0
		var long := 0.01 if i % 5 == 0 else 0.005
		box(Vector3(0.0012, long, 0.0004), Vector3(sin(turn), cos(turn), 0) * (0.074 - long / 2.0), "#4a5a62 r0.7", face).rotation.z = -turn
		if i % 5 == 0:
			words(str(i * 10), 0.013, Vector3(sin(turn), cos(turn), 0) * 0.054, Color("4a5a62"), "serif", face)
	_needle = pivot(Vector3(0, 0.0645, 0))
	box(Vector3(0.003, 0.001, 0.08), Vector3(0, 0, -0.03), "#8a4038 r0.5", _needle)
	cylinder(0.008, 0.003, Vector3.ZERO, GOLD, _needle)
	handle("Read the scale", Vector3(0.36, 0.1, 0.36), Vector3(0, 0.04, 0), func(_player: Player) -> void:
		Captions.say(self, "%d pounds." % Player.POUNDS if _on else "Stand on it to read your weight."))
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)
	live()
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
	_goal = float(Player.POUNDS) if now else 0.0
	sound("penthouse_bedroom_scale", Vector3.ZERO, -8.0)
	set_process(true)


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	_swing += ((_goal - _shown) * 60.0 - _swing * 6.0) * step
	_shown += _swing * step
	_needle.rotation.y = -TAU * _shown / FULL
	if absf(_goal - _shown) < 0.1 and absf(_swing) < 0.5:
		set_process(false)
