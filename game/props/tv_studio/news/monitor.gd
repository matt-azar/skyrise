extends Prop
## A picture tube in a case, showing one of the station's pictures.

@export var source := "program"
@export var label := ""
@export var size := Vector2(0.56, 0.315)
@export var middle := Vector3(0, 0.3, 0.2)

var _screen: TvScreen
var _on := true


func _ready() -> void:
	remember()
	_screen = TvScreen.make(StringName(source), size)
	_screen.position = middle
	add_child(_screen)
	if not label.is_empty():
		words(label, 0.032, middle + Vector3(0, -size.y / 2.0 - 0.045, 0.012), Color("f3ead3"), "round")
	handle("Turn the set off", Vector3(size.x, size.y, 0.05), middle, func(_player: Player) -> void:
		sound("switch", middle, -8.0)
		_on = not _on
		_show())


func capture() -> Variant:
	return _on


func restore(state: Variant) -> void:
	_on = bool(state)
	_show()


func _show() -> void:
	_screen.on = _on
	(find_children("*", "Interactable", true, false)[0] as Interactable).prompt = "Turn the set %s" % ("off" if _on else "on")
