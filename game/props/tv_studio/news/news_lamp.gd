extends Prop
## A desk lamp with an enamel shade. Callers to the station count these.

@export var on := true
@export var shade := "#c9652a r0.35"
@export var energy := 1.5

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(NewsDesk.LAMPS)
	lathe([Vector2(0.018, 0.1), Vector2(0.03, 0.095), Vector2(0.095, 0.0), Vector2(0.09, 0.0), Vector2(0.026, 0.088), Vector2(0.0, 0.09)], Vector3(0, 0.33, 0.1), shade)
	_bulb = ball(0.026, Vector3(0, 0.36, 0.1), "#ffe0ae g4")
	_light = lamp(Vector3(0, 0.3, 0.1), Color("ffcf92"), energy, 2.1)
	_handle = handle("", Vector3(0.22, 0.44, 0.3), Vector3(0, 0.22, 0.05), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.1, 0), -10.0, 1.2)
		on = not on
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
	_light.visible = on
	_bulb.mesh.surface_set_material(0, Blocks.material("#ffe0ae g4" if on else "#e8e0cc r0.3"))
