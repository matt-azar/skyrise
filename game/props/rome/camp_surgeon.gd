class_name RomeCampSurgeon
extends Prop
## The field surgeon's leather roll and seven clean tools. Each has its own loop.

const TOP := 0.825
## Name, what is known about it, and its shape.
const TOOLS: Array[Array] = [
	["probe", "The probe. It asks the question.", [[-0.08, 0.003], [0.075, 0.0025]], "bead"],
	["forceps", "The forceps. For arrows, and once, a tooth.", [[-0.08, 0.003], [0.08, 0.003]], "pair"],
	["scalpel", "The scalpel. The blade is steel and the handle is a spoon. Nothing is wasted.", [[-0.07, 0.0045], [0.03, 0.0045]], "blade"],
	["hook", "The hook. It holds the door open, so to speak.", [[-0.08, 0.003], [0.06, 0.0025]], "hook"],
	["cautery", "The iron. It is for afterward. Everybody remembers the iron.", [[-0.09, 0.006], [0.07, 0.005]], "bar"],
	["needle", "The needle. He sews better than anyone's mother.", [[-0.05, 0.0014], [0.05, 0.0014]], "eye"],
	["spoon", "The spoon. For powders. He also eats with it.", [[-0.08, 0.003], [0.05, 0.003]], "bowl"],
]

var packed: Array[bool] = []

var _tools: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	rounded(Vector3(0.88, 0.007, 0.36), 0.003, Vector3(-0.1, TOP + 0.003, 0.03), "#4a2f1e r0.7")
	box(Vector3(0.86, 0.004, 0.028), Vector3(-0.1, TOP + 0.0125, -0.04), "#6a4630 r0.7")
	for i: int in TOOLS.size():
		packed.append(false)
		var made := pivot(Vector3.ZERO)
		_shape(made, TOOLS[i])
		_tools.append(made)
		var held := Interactable.new()
		held.prompt = "Put away the " + String(TOOLS[i][0])
		made.add_child(held)
		Blocks.add_shape(held, "Shape", Vector3(0.2, 0.05, 0.085), Vector3(0, 0.01, 0))
		held.used.connect(func(_player: Player) -> void: _use(i))
		_handles.append(held)
	remember()
	_show(0.0)


func _shape(at: Node3D, tool: Array) -> void:
	var steel := "#b4b8b8 r0.35 m0.45"
	var line: Array = tool[2]
	var from: float = line[0][0]
	var to: float = line[1][0]
	var thick: float = line[0][1]
	if tool[3] == "pair":
		for side: float in [-1.0, 1.0]:
			tube([Vector3(from, 0, 0), Vector3(from + 0.02, 0, side * 0.012), Vector3(0.03, 0, side * 0.011), Vector3(to, 0, side * 0.002)], thick, steel, at)
		return
	tube([Vector3(from, 0, 0), Vector3(to, 0, 0)], thick, steel if tool[3] != "bar" else "#4a4644 r0.5 m0.7", at)
	match String(tool[3]):
		"bead":
			ball(0.006, Vector3(to, 0, 0), steel, at)
		"blade":
			part(Shapes.prism(PackedVector2Array([Vector2(0.03, -0.004), Vector2(0.09, 0.004), Vector2(0.07, 0.013), Vector2(0.03, 0.012)]), 0.002, Blocks.material(steel)), Vector3.ZERO, at).rotation.x = -PI / 2.0
		"hook":
			tube([Vector3(to, 0, 0), Vector3(to + 0.02, 0, 0.002), Vector3(to + 0.026, 0, 0.012), Vector3(to + 0.016, 0, 0.018)], 0.002, steel, at)
		"bar":
			box(Vector3(0.026, 0.01, 0.022), Vector3(to + 0.01, 0, 0), "#4a4644 r0.5 m0.7", at)
			tube([Vector3(from - 0.05, 0, 0), Vector3(from, 0, 0)], 0.01, RomeCampKit.WOOD, at)
		"bowl":
			ball(0.013, Vector3(to + 0.01, 0, 0), steel, at).scale = Vector3(1.5, 0.35, 1)


func _use(i: int) -> void:
	packed[i] = not packed[i]
	sound("rome_camp_leather" if packed[i] else "rome_camp_goblet", _tools[i].position, -10.0, 1.3)
	_show(0.35)
	if not packed.has(false):
		Captions.say(self, "All seven in their loops, and clean. He would like it to stay that way.")
	elif packed[i]:
		Captions.say(self, TOOLS[i][1])


func _show(seconds: float) -> void:
	for i: int in _tools.size():
		var to := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.46 + i * 0.118, TOP + 0.013, 0.02)) if packed[i] \
				else Transform3D(Basis(Vector3.UP, 0.35 * sin(i * 2.1) + (PI if i % 3 == 2 else 0.0)), Vector3(-0.4 + (i % 4) * 0.215, TOP + 0.013, 0.075 if i < 4 else 0.165))
		_handles[i].prompt = ("Take out the " if packed[i] else "Put away the ") + String(TOOLS[i][0])
		if seconds <= 0.0:
			_tools[i].transform = to
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_tools[i], ^"transform", to, seconds)


func capture() -> Dictionary:
	return {"packed": packed}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("packed", [])
	for i: int in mini(saved.size(), packed.size()):
		packed[i] = bool(saved[i])
	_show(0.0)
