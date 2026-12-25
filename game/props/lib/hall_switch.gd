extends Prop
## Two brass buttons for the chandeliers, one above the other. The one that is pushed in is on.

var on := true

var _buttons: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 2:
		var button := cylinder(0.018, 0.016, Vector3(0, 0.045 - i * 0.09, 0.02), "#e8dcc4 r0.4" if i == 0 else "#1b1a19 r0.4")
		button.rotation.x = PI / 2.0
		_buttons.append(button)
	words("CHANDELIERS", 0.014, Vector3(0, 0.097, 0.0165), Color("1f2a44"), "serif_bold").visibility_range_end = 4.0
	_handle = handle("", Vector3(0.18, 0.26, 0.06), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -6.0, 0.7)
		_show(not on))
	_show(on)


func _show(now: bool) -> void:
	on = now
	_handle.prompt = "Put out the chandeliers" if now else "Light the chandeliers"
	for i: int in 2:
		_buttons[i].position.z = 0.014 if (i == 0) == now else 0.026
	get_tree().call_group(LibHallChandelier.GROUP, &"set_lit", now)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
