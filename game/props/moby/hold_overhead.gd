class_name MobyHoldOverhead
extends Prop
## The timbers working and water along the planks, heard below decks.

var _timbers: AudioStreamPlayer3D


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
