class_name LibBinderyStove
extends Prop
## An iron stove with a mica door. It warms the room, the glue and the cat's cushion.

const GROUP := &"lib_bindery_stove"
const DOOR := Vector3(-0.09, 0.52, 0.262)

var lit := true

var _door: Node3D
var _glow: MeshInstance3D
var _light: OmniLight3D
var _roar: AudioStreamPlayer3D
var _tap: Interactable


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_door = pivot(DOOR)
	var iron := "#1f2226 r0.42 m0.35"
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.18, 0.02, 0.018), 0.004, iron), Vector3(0.09, 0.07, 0)], [Ironwork.box(Vector3(0.18, 0.02, 0.018), 0.004, iron), Vector3(0.09, -0.07, 0)],
		[Ironwork.box(Vector3(0.02, 0.15, 0.018), 0.004, iron), Vector3(0.01, 0, 0)], [Ironwork.box(Vector3(0.02, 0.15, 0.018), 0.004, iron), Vector3(0.17, 0, 0)], [Ironwork.box(Vector3(0.008, 0.13, 0.012), 0.002, iron), Vector3(0.09, 0, 0)],
		[Ironwork.box(Vector3(0.18, 0.008, 0.012), 0.002, iron), Vector3(0.09, 0, 0)], [Ironwork.rod(Vector3(0.17, 0.0, 0.01), Vector3(0.17, 0.0, 0.04), 0.008, "lib_brass_loose"), Vector3.ZERO],
	] as Array[Array]), Vector3.ZERO, _door)
	_glow = part(Ironwork.box(Vector3(0.15, 0.125, 0.004), 0.0, "#ff8a34 g1.8"), DOOR + Vector3(0.09, 0, -0.004))
	_light = lamp(Vector3(0, 0.5, 0.55), Color("ff9a4a"), 0.7, 3.4)
	_roar = loop("loop_lib_bindery_stove", Vector3(0, 0.5, 0.1), -14.0, 9.0)
	_tap = handle("Bank the fire", Vector3(0.4, 0.5, 0.2), Vector3(0, 0.55, 0.26), func(_player: Player) -> void:
		lit = not lit
		sound("lib_bindery_latch", DOOR, -5.0)
		_show())
	handle("Feel the kettle", Vector3(0.36, 0.2, 0.3), Vector3(0.2, 0.9, 0.0), func(_player: Player) -> void:
		Captions.say(self, "Hot. Somebody meant to come back." if lit else "Lukewarm.", 2.5))
	_show()


func _show() -> void:
	_glow.visible = lit
	_light.visible = lit
	_tap.prompt = "Bank the fire" if lit else "Wake the fire"
	if lit:
		_roar.play()
	else:
		_roar.stop()


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	lit = bool(state.get("lit", true))
	_show()
