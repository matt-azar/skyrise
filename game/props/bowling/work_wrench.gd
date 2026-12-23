extends Prop
## The 7/16 wrench that never stays on the tool board. Leave it near lane six.

var _node: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_node = part(BowlingTools.make(BowlingTools.MISSING), Vector3(0, 0.006, 0))
	_node.rotation.x = -PI / 2.0
	_handle = handle("Pick up the 7/16 wrench", Vector3(0.1, 0.08, 0.26), Vector3(0, 0.03, 0), func(player: Player) -> void:
		_node.hide()
		_handle.enabled = false
		sound("bowling_tool", Vector3.ZERO, -10.0)
		Hands.of(player).take(BowlingTools.held(BowlingTools.MISSING, "7/16 wrench")))
