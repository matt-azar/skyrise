class_name MobyDeepStreetLamp
extends Prop
## A gas lamp from a corner of Manhattan, still lit, still sure where it is.

const LIGHT := Vector3(0.36, 0.72, 0.42)

@export var street := "COENTIES SLIP"

var lit := true

var _all: Node3D
var _glass: ShaderMaterial
var _tap: Interactable


func _ready() -> void:
	_all = pivot(Vector3.ZERO)
	_all.rotation_degrees = Vector3(3.5, 0, -6.5)
	MobyDeep.add(_all, "street_lamp", MobyDeep.thing(0.12))
	_glass = MobyDeep.water("thing")
	MobyDeep.add(_all, "lamp_glass", _glass)
	var plate := BoxMesh.new()
	plate.size = Vector3(0.72, 0.15, 0.02)
	MobyDeep.show_mesh(_all, plate, MobyDeep.thing(0.1, Vector3(0.05, 0.11, 0.10)), Vector3(0, 2.06, 0.07))
	for side: int in 2:
		var sign_ := words(street, 0.085, Vector3(0, 2.058, 0.0815 if side == 0 else 0.0585), Color(0.62, 0.74, 0.6), "serif_bold", _all)
		sign_.rotation.y = PI * side
		sign_.visibility_range_end = 7.0
		sign_.visibility_range_end_margin = 2.5
		sign_.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_tap = handle("Turn off the gas", Vector3(0.4, 1.5, 0.4), Vector3(0.05, 1.2, 0), func(_player: Player) -> void:
		_show(not lit)
		sound("moby_deep_gas" if lit else "moby_deep_wick", Vector3(0, 2.4, 0), -4.0))
	remember()
	_show(lit)


func _show(now: bool) -> void:
	lit = now
	_tap.prompt = "Turn off the gas" if now else "Light the lamp"
	_glass.set_shader_parameter(&"glow", Vector3(0.85, 1.3, 0.72) if now else Vector3(0.004, 0.008, 0.007))
	MobyDeep.set_lamp(MobyDeep.Lamp.STREET, _all.to_global(Vector3(0, 2.62, 0)), 8.0 if now else 0.0, LIGHT * 1.5)


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("lit", lit)))
