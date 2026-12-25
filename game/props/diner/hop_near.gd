class_name DinerHopNear
extends Timer
## Calls `action` with the player a few times a second, while they are within reach.
## For prompts that follow what the player carries.

var _prop: Node3D
var _reach := 3.0
var _action: Callable


static func watch(prop: Node3D, reach: float, action: Callable) -> DinerHopNear:
	var made := DinerHopNear.new()
	made._prop = prop
	made._reach = reach
	made._action = action
	made.wait_time = 0.15
	made.autostart = true
	made.timeout.connect(made._look)
	prop.add_child(made)
	return made


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(_prop.global_position) < _reach + 1.0:
		_action.call(player)
