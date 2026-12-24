class_name DinerYardDesk
extends Prop
## Mel's desk: a shallow drawer in the middle and three on each side. Each holds
## what `inside` says, by number: a document, or "line:Name:Words" for a thing.
## The drawers open toward +Z, where Mel sits.

const DEEP := 0.42
const SLOTS: Array[Rect2] = [
	Rect2(-0.29, 0.62, 0.58, 0.09), Rect2(-0.74, 0.56, 0.38, 0.13), Rect2(-0.74, 0.39, 0.38, 0.155), Rect2(-0.74, 0.12, 0.38, 0.255),
	Rect2(0.36, 0.56, 0.38, 0.13), Rect2(0.36, 0.39, 0.38, 0.155), Rect2(0.36, 0.12, 0.38, 0.255)]
const PAPERS: Dictionary[int, String] = {0: "diner_yard/open_day", 2: "diner_yard/letter_stars", 3: "diner_yard/payroll", 4: "diner_yard/letter_paint", 6: "diner_yard/letter_answer"}

var _open: Array[bool] = []
var _drawers: Array[Node3D] = []
var _pulls: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in SLOTS.size():
		_build_drawer(i)
	_things()
	Blocks.light_from_probes(self)


func _build_drawer(i: int) -> void:
	var slot := SLOTS[i]
	var middle := slot.get_center()
	var drawer := pivot(Vector3(middle.x, middle.y, 0.372))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(slot.size.x - 0.008, slot.size.y - 0.008, 0.02), 0.006, Vector3(0, 0, 0.01), "#4c9a94 r0.4 m0.2")
	made.rounded(Vector3(minf(slot.size.x * 0.4, 0.17), 0.014, 0.014), 0.005, Vector3(0, slot.size.y * 0.18, 0.036), "chrome")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.012, 0.012, 0.02), Vector3(side * minf(slot.size.x * 0.17, 0.07), slot.size.y * 0.18, 0.026), "chrome")
		made.box(Vector3(0.004, slot.size.y * 0.7, DEEP), Vector3(side * (slot.size.x / 2.0 - 0.014), -slot.size.y * 0.1, -DEEP / 2.0), "#7a8284 r0.6")
	made.box(Vector3(slot.size.x - 0.028, 0.004, DEEP), Vector3(0, -slot.size.y * 0.44, -DEEP / 2.0), "#6d7577 r0.6")
	made.box(Vector3(slot.size.x - 0.028, slot.size.y * 0.7, 0.004), Vector3(0, -slot.size.y * 0.1, -DEEP), "#7a8284 r0.6")
	part(made.build(), Vector3.ZERO, drawer)
	var pull := handle("Open the drawer", Vector3(slot.size.x - 0.01, slot.size.y - 0.01, 0.05), Vector3(0, 0, 0.025), func(_by: Player) -> void: slide(i, not _open[i]), drawer)
	pull.name = "Drawer%d" % (i + 1)
	_open.append(false)
	_drawers.append(drawer)
	_pulls.append(pull)
	if PAPERS.has(i):
		var paper := Document.new()
		paper.name = "Paper"
		paper.text = PAPERS[i]
		paper.position = Vector3(0, -slot.size.y * 0.42 + 0.006, -0.2)
		paper.rotation.y = 0.12 - 0.07 * i
		drawer.add_child(paper)


func _things() -> void:
	# A tin of star stencils, a bottle that turns out to be syrup, and a drawer of birthday candles.
	var tin := pivot(Vector3(0.0, -0.05, -0.16), _drawers[1])
	var box_ := BowlingAssembly.new()
	box_.rounded(Vector3(0.2, 0.03, 0.14), 0.008, Vector3(0, 0.015, 0), "#b8892f r0.4 m0.6")
	for i: int in 3:
		var star := PackedVector2Array()
		for step: int in 10:
			star.append(Vector2.from_angle(TAU * step / 10.0 + PI / 2.0) * (0.022 if step % 2 == 0 else 0.01))
		box_.prism(star, 0.001, Vector3(-0.06 + 0.06 * i, 0.031, 0), "#2a2418 r0.8", Vector3(-90, 0, 0))
	part(box_.build(), Vector3.ZERO, tin)
	handle("Look in the tin", Vector3(0.22, 0.08, 0.16), Vector3(0, 0.02, 0), func(_by: Player) -> void:
		Captions.say(self, "Star stencils, four sizes. All of them round. Real ones are, Mel says."), tin)
	var bottle := pivot(Vector3(0.02, -0.055, -0.17), _drawers[5])
	var glass := BowlingAssembly.new()
	glass.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.006), Vector2(0.032, 0.11), Vector2(0.012, 0.145), Vector2(0.012, 0.18), Vector2(0.015, 0.182), Vector2(0.015, 0.2), Vector2(0, 0.2)], Vector3(0.09, 0.033, 0), "#5a1216 r0.12", Vector3(0, 0, 90), 18)
	glass.cylinder(0.0325, 0.06, Vector3(0.035, 0.033, 0), "#efe4c8 r0.8", Vector3(0, 0, 90), 18)
	part(glass.build(), Vector3.ZERO, bottle)
	handle("Read the bottle", Vector3(0.24, 0.09, 0.12), Vector3(0, 0.03, 0), func(_by: Player) -> void:
		Captions.say(self, "Cherry syrup. In pencil: for Ivy's, if the drum runs out. It never has."), bottle)


func slide(i: int, out: bool, at_once := false) -> void:
	_open[i] = out
	_pulls[i].prompt = "Close the drawer" if out else "Open the drawer"
	var to := 0.372 + (DEEP - 0.08 if out else 0.0)
	if at_once:
		_drawers[i].position.z = to
		return
	sound("drawer_open" if out else "drawer_close", _drawers[i].position, -10.0, randf_range(0.95, 1.05))
	create_tween().tween_property(_drawers[i], ^"position:z", to, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _open.size()):
		slide(i, bool(state[i]), true)
