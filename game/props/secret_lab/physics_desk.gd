extends Prop
## Dr. Vail's desk: a lamp, two drawers and a dictating machine with three belts.

const LAMP := Vector3(-0.6, 0.76, -0.2)
const MACHINE := Vector3(0.5, 0.76, -0.12)

var lit := true
var open: Array[bool] = [false, false]
var heard := 0

var _bulb: MeshInstance3D
var _drawers: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _voice: Voice
var _reels: Node3D
var _lamp_use: Interactable


func _ready() -> void:
	remember()
	_bulb = ball(0.03, LAMP + Vector3(0.1, 0.325, 0.09), "#ffd9a0 g3")
	_lamp_use = handle("Switch the lamp off", Vector3(0.24, 0.42, 0.24), LAMP + Vector3(0.05, 0.2, 0.05), func(_by: Player) -> void:
		lit = not lit
		sound("lab_physics_knob", LAMP, -8.0)
		_show())
	_lamp_use.name = "Lamp"
	for i: int in 2:
		var drawer := pivot(Vector3(0.52, 0.55 - 0.19 * i, 0.0))
		LabPhysicsKit.piece(drawer, "lab_physics_drawer_%d" % (i + 1))
		_drawers.append(drawer)
		var pull := handle("Open the drawer", Vector3(0.36, 0.15, 0.08), Vector3(0, 0.08, 0.36), func(_by: Player) -> void: _slide(i, not open[i]), drawer)
		pull.name = "Drawer%d" % (i + 1)
		_pulls.append(pull)
	_reels = pivot(MACHINE + Vector3(-0.05, 0.105, 0))
	cylinder(0.05, 0.012, Vector3.ZERO, "#3c4a5c r0.4", _reels)
	box(Vector3(0.07, 0.004, 0.008), Vector3(0, 0.008, 0), "#e9e4d2 r0.5", _reels)
	_voice = Voice.add_to(self, MACHINE + Vector3(0, 0.1, 0.1))
	_voice.said.connect(func(_id: String) -> void: sound("lab_physics_tape", MACHINE, -10.0, 0.8))
	var player_of := handle("Play Dr. Vail's dictation", Vector3(0.3, 0.2, 0.26), MACHINE + Vector3(0, 0.08, 0), func(_by: Player) -> void:
		sound("lab_physics_tape", MACHINE, -6.0)
		if _voice.is_speaking():
			_voice.quiet()
			return
		heard = heard % 3 + 1
		_voice.speak("lab_physics/tape_%d" % heard))
	player_of.name = "Dictation"
	_show()


func capture() -> Variant:
	return {"lit": lit, "open": open.duplicate(), "heard": heard}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	lit = bool(kept.get("lit", true))
	heard = int(kept.get("heard", 0))
	var were: Array = kept.get("open", [false, false])
	for i: int in 2:
		open[i] = bool(were[i])
		_drawers[i].position.z = 0.3 if open[i] else 0.0
		_pulls[i].prompt = "Close the drawer" if open[i] else "Open the drawer"
	_show()


func _show() -> void:
	_bulb.material_override = null if lit else Blocks.material("#cfc6b0 r0.4")
	_lamp_use.prompt = "Switch the lamp off" if lit else "Switch the lamp on"


func _slide(which: int, now: bool) -> void:
	open[which] = now
	_pulls[which].prompt = "Close the drawer" if now else "Open the drawer"
	sound("lab_physics_slide", _drawers[which].position, -6.0, 0.7)
	create_tween().tween_property(_drawers[which], ^"position:z", 0.3 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		Captions.say(self, ["Pencils, all sharpened. A box marked THE GOOD CHALK.", "A teaspoon, a clean collar, and a mug with a chip in it. It is on the line."][which])


func _process(delta: float) -> void:
	if _voice.is_speaking():
		_reels.rotate_y(delta * 2.4)
