extends Prop
## The song school's stove. Its door opens, coal goes on, and hands can be warmed.

const DOOR := Vector3(0.3, 0.36, 0.03)
const MIDDLE := Vector3(0, 0.55, 0.45)

var is_open := false
## Shovels of coal put on lately, which brighten it.
var coal := 1

var _hinge: Node3D
var _door: Interactable
var _light: OmniLight3D
var _coals: MeshInstance3D
var _fire: AudioStreamPlayer3D
var _warmed := 0


func _ready() -> void:
	remember()
	_coals = part(Ironwork.join([
		[Blocks.box_mesh(Vector3(0.44, 0.05, 0.38), "#2a0f08 r1"), Vector3.ZERO],
		[Shapes.sphere(Vector3(0.16, 0.1, 0.16), Blocks.material("#ff6a1c g2.2"), 8), Vector3(-0.1, 0.05, 0.08)],
		[Shapes.sphere(Vector3(0.18, 0.13, 0.16), Blocks.material("#ff8a30 g2.6"), 8), Vector3(0.07, 0.06, 0.04)],
		[Shapes.sphere(Vector3(0.14, 0.09, 0.14), Blocks.material("#e24a12 g1.8"), 8), Vector3(0.0, 0.05, 0.14)],
		[Shapes.sphere(Vector3(0.13, 0.12, 0.13), Blocks.material("#1a1412 r1"), 8), Vector3(-0.02, 0.09, -0.02)],
	]), Vector3(0, 0.36, 0.45))
	_hinge = pivot(Vector3(-0.155, 0.38, 0.715))
	part(Ironwork.join([
		[Ironwork.box(DOOR, 0.008, "cathedral_iron"), Vector3(0.155, 0.18, 0.005)],
		[Blocks.box_mesh(Vector3(0.2, 0.02, 0.006), "#ff7a26 g1.6"), Vector3(0.155, 0.1, 0.021)],
		[Blocks.box_mesh(Vector3(0.2, 0.02, 0.006), "#ff7a26 g1.6"), Vector3(0.155, 0.15, 0.021)],
		[Ironwork.rod(Vector3(0.27, 0.2, 0.02), Vector3(0.27, 0.2, 0.075), 0.009, "#a8843f r0.32 m0.9"), Vector3.ZERO],
	]), Vector3.ZERO, _hinge)
	_door = handle("Open the stove", DOOR + Vector3(0, 0, 0.05), Vector3(0.155, 0.18, 0.02), func(_player: Player) -> void: _swing(not is_open), _hinge)
	handle("Put coal on", Vector3(0.36, 0.34, 0.36), Vector3(0.48, 0.2, 0.28), func(_player: Player) -> void: _feed())
	handle("Warm your hands", Vector3(0.66, 0.12, 0.6), Vector3(0, 0.92, 0.45), func(_player: Player) -> void:
		var said: Array = CathedralSchoolKit.words().stove
		Captions.say(self, said[_warmed % said.size()])
		_warmed += 1)
	_light = lamp(Vector3(0, 0.7, 1.05), Color("ff9a55"), 0.7, 4.2)
	_fire = loop("loop_cathedral_school_fire", MIDDLE, -14.0, 7.0)
	_fire.autoplay = true
	_swing(false, true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_door.prompt = "Shut the stove" if now else "Open the stove"
	var glow := (1.3 if now else 0.6) + 0.12 * coal
	if instant:
		_hinge.rotation.y = -2.0 if now else 0.0
		_light.light_energy = glow
		return
	sound("cathedral_school_iron", MIDDLE, -7.0, 0.9 if now else 1.1)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hinge, "rotation:y", -2.0 if now else 0.0, 0.4)
	tween.tween_property(_light, "light_energy", glow, 0.5)


func _feed() -> void:
	if not is_open:
		_swing(true)
		return
	coal = mini(coal + 1, 5)
	sound("cathedral_school_coal", MIDDLE, -5.0)
	_light.light_energy = 0.5
	create_tween().tween_property(_light, "light_energy", 1.3 + 0.12 * coal, 2.5)


func capture() -> Dictionary:
	return {"open": is_open, "coal": coal}


func restore(state: Dictionary) -> void:
	coal = int(state.get("coal", 1))
	_swing(bool(state.get("open", false)), true)
