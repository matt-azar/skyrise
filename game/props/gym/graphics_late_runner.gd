extends Prop
## One of the painted runners upstairs. It is only there from the `comes`th
## visit to the club on, so there is one more each time the player comes back.

@export var comes := 1

var _visits := 1


func _ready() -> void:
	remember()
	_show()


func capture() -> Dictionary:
	return {"visits": _visits}


func restore(state: Dictionary) -> void:
	_visits = int(state.get("visits", 0)) + 1
	_show()


func _show() -> void:
	visible = _visits >= comes
