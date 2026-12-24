extends Prop
## A wall set tuned to whatever the station has on air.

var on := true

var _screen: TvScreen
var _handle: Interactable


func _ready() -> void:
	remember()
	_screen = TvScreen.make(&"program", Vector2(0.72, 0.405))
	_screen.position = Vector3(-0.09, 0.3, 0.162)
	add_child(_screen)
	_handle = handle("", Vector3(1.0, 0.6, 0.12), Vector3(0, 0.3, 0.14), func(_player: Player) -> void:
		on = not on
		sound("tv_star_key", Vector3(0.38, 0.3, 0.16), -8.0, 1.1)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_screen.on = on
	_handle.prompt = "Turn off the set" if on else "Turn on the set"
