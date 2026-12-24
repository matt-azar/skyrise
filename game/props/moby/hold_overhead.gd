class_name MobyHoldOverhead
extends Prop
## What can be heard below decks: the timbers working, water along the planks, and now and
## then somebody walking overhead, though nobody is aboard. Once in a while it is a step and
## then a tock.

const ABOVE := 2.95

@export var reach := Vector3(9, 0, 6) ## How far to either side the walks go.

var walks := 0

var _timbers: AudioStreamPlayer3D
var _left := 25.0


func _ready() -> void:
	_timbers = loop("loop_moby_hold_timbers", Vector3(0, 1.0, 6.0), -10.0, 26.0)
	_timbers.unit_size = 12.0
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)


func _tick() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var below := player != null and absf(player.global_position.y - global_position.y) < 2.5 and player.global_position.distance_to(global_position) < 17.0
	if below != _timbers.playing:
		if below:
			_timbers.play()
		else:
			_timbers.stop()
	if not below:
		return
	_left -= 1.0
	if _left <= 0.0:
		_left = randf_range(45.0, 110.0)
		walk()


## Somebody crosses the deck.
func walk() -> void:
	walks += 1
	var captain := walks % 3 == 0
	var from := Vector3(randf_range(-1, 1) * reach.x, ABOVE, randf_range(-1, 1) * reach.z)
	var to := Vector3(randf_range(-1, 1) * reach.x, ABOVE, randf_range(-1, 1) * reach.z)
	var steps := clampi(roundi(from.distance_to(to) / 0.75), 6, 14)
	var steady := create_tween()
	for i: int in steps:
		var here := from.lerp(to, float(i) / steps)
		var id := "moby_hold_ivory" if captain and i % 2 == 1 else "moby_hold_step"
		steady.tween_callback(func() -> void: sound(id, here, -9.0, randf_range(0.94, 1.04)))
		steady.tween_interval(0.62 if captain else 0.5)
