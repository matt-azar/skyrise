extends Prop
## A small table lamp. Its light is the only warm one in the room.

@export var is_on := true

const GLOW := "#ffe2b0 r0.8 g1.4"
const DARK := "#ece6d6 r0.85"

var _shade: MeshInstance3D
var _light: OmniLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	_shade = lathe([Vector2(0.15, 0), Vector2(0.148, 0.004), Vector2(0.086, 0.19), Vector2(0.08, 0.19)], Vector3(0, 0.33, 0), DARK)
	for ring: Vector2 in [Vector2(0.15, 0.33), Vector2(0.087, 0.516)]:
		lathe([Vector2(ring.x, 0), Vector2(ring.x + 0.003, 0.004), Vector2(ring.x, 0.008)], Vector3(0, ring.y, 0), "#c4a866 r0.38 m0.35")
	_light = lamp(Vector3(0, 0.42, 0), Color("ffcf90"), 0.5, 2.6)
	_switch = handle("", Vector3(0.3, 0.54, 0.3), Vector3(0, 0.27, 0), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.3, 0), -16.0, 1.3)
		turn(not is_on))
	turn(is_on)


func turn(now: bool) -> void:
	is_on = now
	_light.visible = now
	_shade.material_override = Blocks.material(GLOW if now else DARK)
	_switch.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	turn(bool(state))
