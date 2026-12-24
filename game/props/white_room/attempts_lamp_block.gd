extends Prop
## A gray lamp. Knock on it, and it lights once it has thought about it.

const GRAY := "#8f9295 r0.95"
const LIT := "#ffe9c4 r0.9 g1.6"
const THINKING := 2.4

var is_on := false
var thinking := false

var _head: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	_head = box(Vector3(0.28, 0.2, 0.28), Vector3(0, 0.4, 0), GRAY)
	_light = lamp(Vector3(0, 0.42, 0.05), Color("ffdba6"), 0.8, 3.4)
	handle("Knock on it", Vector3(0.3, 0.52, 0.3), Vector3(0, 0.26, 0), _knock)
	_show()


func _knock(_player: Player) -> void:
	sound("white_room_attempts_knock", Vector3(0, 0.4, 0), -5.0, 1.25)
	if thinking:
		return
	thinking = true
	await get_tree().create_timer(THINKING * 0.35, false).timeout
	Captions.say(self, "It thinks about it." if not is_on else "It had only just started.", 1.8)
	await get_tree().create_timer(THINKING * 0.65, false).timeout
	thinking = false
	is_on = not is_on
	sound("white_room_attempts_think", Vector3(0, 0.4, 0), -8.0, 1.0 if is_on else 0.7)
	_show()


func _show() -> void:
	_head.material_override = Blocks.material(LIT if is_on else GRAY)
	_light.visible = is_on


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()
