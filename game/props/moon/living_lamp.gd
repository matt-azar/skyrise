extends Prop
## The desk lamp in the bunk room. The origin is under its foot.

@export var on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	remember()
	part(MoonLivingKit.piece("parts_bunks", "desk_lamp"), Vector3.ZERO)
	_bulb = ball(0.034, Vector3(0.13, 0.35, 0), "#ffe0b0 g3")
	_light = lamp(Vector3(0.14, 0.28, 0.05), Color("ffd29a"), 1.0, 3.2)
	_use = handle("", Vector3(0.28, 0.44, 0.2), Vector3(0.06, 0.22, 0), func(_player: Player) -> void:
		_show(not on)
		sound("click", Vector3.ZERO, -8.0))
	_show(on)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	on = now
	_light.visible = on
	_bulb.visible = on
	_use.prompt = "Turn off the lamp" if on else "Turn on the lamp"
