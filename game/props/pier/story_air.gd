extends Prop
## What this storey sounds like when nobody is doing anything: ironwork settling, a
## calliope a long way off, and gulls that can't be there.

const FAR: Array[String] = ["pier_story_far_0", "pier_story_far_1", "pier_story_far_2"]

var _timer := Timer.new()
var _last := ""


func _ready() -> void:
	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	_timer.start(randf_range(6.0, 14.0))


func _next() -> void:
	_timer.start(randf_range(13.0, 32.0))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or absf(player.global_position.y - global_position.y + 2.5) > 2.0 or player.station != null:
		return
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var luck := randf()
	if luck < 0.55:
		sound("pier_creak_%d" % (randi() % 3), to_local(player.global_position + way * randf_range(6.0, 11.0)) + Vector3.UP * 2.0, -15.0, randf_range(0.7, 0.95))
	elif luck < 0.8:
		var tune: String = FAR.filter(func(id: String) -> bool: return id != _last).pick_random()
		_last = tune
		sound(tune, to_local(player.global_position + way * 16.0), -13.0)
	else:
		sound("pier_story_gull_%d" % (randi() % 2), to_local(player.global_position + way * 13.0) + Vector3.UP * 5.0, -15.0, randf_range(0.92, 1.05))
