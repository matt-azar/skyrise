class_name RestCellarLamp
extends Prop
## The lamp over the staff table, on a chain.

const SHADE := Vector3(0, -1.12, 0)

var on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _chain: Interactable


func _ready() -> void:
	remember()
	_light = lamp(SHADE + Vector3(0, -0.12, 0), Color("ffd49a"), 1.1, 5.5)
	_bulb = ball(0.05, SHADE + Vector3(0, -0.02, 0), "#ffe6b8 r0.4 g2.4")
	tube([SHADE + Vector3(0.1, 0.02, 0), SHADE + Vector3(0.1, -0.24, 0)] as Array[Vector3], 0.0025, "#b08a45 r0.34 m0.85")
	ball(0.012, SHADE + Vector3(0.1, -0.25, 0), "#b08a45 r0.34 m0.85")
	_chain = handle("", Vector3(0.12, 0.3, 0.12), SHADE + Vector3(0.1, -0.16, 0), func(_player: Player) -> void:
		sound("bowling_lamp_chain", SHADE, -10.0)
		_show(not on))
	_show(true)


func _show(now: bool) -> void:
	on = now
	_light.visible = now
	_bulb.material_override = null if now else Blocks.material("#e8dcc4 r0.4")
	_chain.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_show(bool(state))
