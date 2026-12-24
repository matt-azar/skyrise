extends Prop
## A bulletin someone left lying on a desk.

@export var number := 4

var _held: Held
var _handle: Interactable


func _ready() -> void:
	_held = RadioNews.bulletin(number)
	add_child(_held)
	_handle = handle("Take the bulletin", Vector3(0.2, 0.03, 0.25), Vector3(0, 0.01, 0), func(player: Player) -> void:
		_handle.enabled = false
		_handle.collision_layer = 0
		sound("page", Vector3.ZERO, -8.0)
		Hands.of(player).take(_held))
