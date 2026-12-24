class_name RestCellarLamp
extends Prop
## The lamp over the staff table, on a chain, and the one beside the armchairs.

## How high the shade is over the origin, which may be on the ceiling, and how bright it is.
@export var shade := -1.12
@export var bright := 1.1

var on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _chain: Interactable


func _ready() -> void:
	remember()
	_light = lamp(_at() + Vector3(0, -0.12, 0), Color("ffd49a"), bright, 5.5)
	_bulb = ball(0.05, _at() + Vector3(0, -0.02, 0), "#ffe6b8 r0.4 g2.4")
	tube([_at() + Vector3(0.1, 0.02, 0), _at() + Vector3(0.1, -0.24, 0)] as Array[Vector3], 0.0025, "#b08a45 r0.34 m0.85")
	ball(0.012, _at() + Vector3(0.1, -0.25, 0), "#b08a45 r0.34 m0.85")
	_chain = handle("", Vector3(0.12, 0.3, 0.12), _at() + Vector3(0.1, -0.16, 0), func(_player: Player) -> void:
		sound("bowling_lamp_chain", _at(), -10.0)
		_show(not on))
	_show(true)


func _at() -> Vector3:
	return Vector3(0, shade, 0)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_bulb.material_override = null if now else Blocks.material("#e8dcc4 r0.4")
	_chain.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
