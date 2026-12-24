extends Prop
## What she sounds like at the wharf: timber that works, water between her and the piles, wind in
## the shrouds. Quiet, and each from its own place. Now and then one plank speaks up.

const NEAR := 26.0

@onready var _wait := Timer.new()


func _ready() -> void:
	for one: Array in [
		["loop_moby_ship_timber", Vector3(-11.0, 1.0, 0.0), -17.0, 14.0], ["loop_moby_ship_timber", Vector3(9.0, 0.6, 0.0), -18.0, 14.0],
		["loop_moby_ship_water", Vector3(-3.0, -1.1, -4.6), -13.0, 13.0], ["loop_moby_ship_water", Vector3(-18.6, -1.1, 1.0), -13.0, 12.0],
		["loop_moby_ship_water", Vector3(16.5, -1.1, 0.0), -13.0, 12.0], ["loop_moby_ship_wind", Vector3(0.6, 7.4, 0.0), -15.0, 18.0],
	]:
		var speaker := loop(one[0], one[1], one[2], one[3])
		speaker.play.call_deferred(randf_range(0.0, 9.0))
	add_child(_wait)
	_wait.one_shot = true
	_wait.timeout.connect(_creak)
	_wait.start(8.0)


func _creak() -> void:
	_wait.start(randf_range(7.0, 21.0))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > NEAR:
		return
	var at := Vector3(randf_range(-14.0, 12.0), randf_range(-0.6, 5.0), randf_range(-3.5, 3.5))
	sound("moby_ship_creak_%d" % (randi() % 3), at, randf_range(-20.0, -13.0), randf_range(0.8, 1.1))
