extends Prop
## The one warm lamp in the room, over Gaspard's desk.

var on := true

var _light: OmniLight3D
var _bulb: MeshInstance3D


func _ready() -> void:
	remember()
	_light = lamp(Vector3(0, 0.33, 0.1), Color("ffc27a"), 1.1, 2.6)
	_bulb = lathe([Vector2(0, 0), Vector2(0.016, 0.005), Vector2(0.024, 0.024), Vector2(0.014, 0.046), Vector2(0, 0.05)], Vector3(0, 0.335, 0.085), "#ffd9a0 r0.4 g3")
	handle("Turn the lamp off", Vector3(0.24, 0.42, 0.24), Vector3(0, 0.24, 0.05), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.1, 0), -10.0)
		_show(not on)).name = "Switch"
	_show(on)
	Blocks.light_from_probes(self)


func _show(now: bool) -> void:
	on = now
	_light.visible = on
	_bulb.visible = on
	(get_node(^"Switch") as Interactable).prompt = "Turn the lamp off" if on else "Turn the lamp on"


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("on", true)))
