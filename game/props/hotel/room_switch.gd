extends Prop
## A light switch by a bathroom door and the lamp it works, which hangs over
## the mirror. The origin is the switch, facing +Z out of the wall.

@export var on := false
## The lamp, from the switch: three numbers, since floor data has no vectors.
@export var lamp_at: Array = [1.36, 0.95, 1.235]

var _toggle: Node3D
var _light: OmniLight3D
var _lit: MeshInstance3D
var _dark: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var lamp_spot := Vector3(lamp_at[0], lamp_at[1], lamp_at[2])
	_toggle = pivot(Vector3(0, 0, 0.012))
	part(HotelParts.shared("switch_toggle", func() -> Array:
		return [HotelParts.box(0.012, 0.012, 0.03, 0, -0.006, 0.012, "hotel_gold", 0.004)]), Vector3.ZERO, _toggle)
	_lit = part(_globe("lit", "hotel_shade"), lamp_spot)
	_dark = part(_globe("dark", "#cfc4ac r0.5"), lamp_spot)
	_light = lamp(lamp_spot + Vector3(0, -0.05, 0), Color(1, 0.86, 0.66), 1.5, 3.2)
	_handle = handle("", Vector3(0.12, 0.16, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		on = not on
		sound("switch", Vector3.ZERO, -8.0)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(saved: Variant) -> void:
	on = bool(saved)
	_show()


func _show() -> void:
	_light.visible = on
	_lit.visible = on
	_dark.visible = not on
	_toggle.rotation.x = -0.5 if on else 0.5
	_handle.prompt = "Turn off the light" if on else "Turn on the light"


func _globe(id: String, material: String) -> ArrayMesh:
	return HotelParts.shared("bath_globe " + id, func() -> Array:
		return [HotelParts.lathe([Vector2(0, -0.09), Vector2(0.05, -0.08), Vector2(0.085, -0.03), Vector2(0.085, 0.02), Vector2(0.05, 0.07), Vector2(0.04, 0.075)], 0, 0, 0, material),
				HotelParts.cylinder(0.09, 0.03, 0, 0.07, 0, "hotel_brass"), HotelParts.cylinder(0.02, 0.1, 0, 0.1, 0, "hotel_brass")])
