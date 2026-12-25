extends Prop
## What this storey sounds like when nobody is doing anything: ironwork settling, and
## now and then a gull.

var _timer := Timer.new()


func _ready() -> void:
	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	_timer.start(randf_range(20.0, 50.0))


func _next() -> void:
	_timer.start(randf_range(40.0, 110.0))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or absf(player.global_position.y - global_position.y + 2.5) > 2.0 or player.station != null:
		return
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if randf() < 0.75:
		sound("pier_creak_%d" % (randi() % 3), to_local(player.global_position + way * randf_range(6.0, 11.0)) + Vector3.UP * 2.0, -15.0, randf_range(0.7, 0.95))
	else:
		sound("pier_story_gull_%d" % (randi() % 2), to_local(player.global_position + way * 13.0) + Vector3.UP * 5.0, -15.0, randf_range(0.92, 1.05))
