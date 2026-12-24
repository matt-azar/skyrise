class_name LullOfficeDesk
extends Prop
## Gus's desk. The top drawers open.

const FRONT := 0.37
const INSIDE: Array[String] = ["One left shoe, polished. A ticket for the other one, dated March.", "Two hundred and eleven pencils. The last one has never been sharpened, for luck."]

var open: Array[bool] = [false, false]

var _drawers: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _looks: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 2:
		var side := -0.62 if i == 0 else 0.62
		for k: int in 3: # The upper one is real. The others are fronts.
			var y := 0.58 - k * 0.2
			var parent: Node3D = self
			if k == 0:
				var drawer := pivot(Vector3(side, y, FRONT))
				box(Vector3(0.37, 0.012, 0.42), Vector3(0, -0.06, -0.21), "#8a6238 r0.7", drawer)
				for edge: float in [-1.0, 1.0]:
					box(Vector3(0.01, 0.1, 0.42), Vector3(edge * 0.18, -0.02, -0.21), "#8a6238 r0.7", drawer)
				_drawers.append(drawer)
				parent = drawer
			var at := Vector3.ZERO if k == 0 else Vector3(side, y, FRONT)
			rounded(Vector3(0.41, 0.175, 0.02), 0.005, at + Vector3(0, 0, 0.012), "#7a4a28 r0.45", parent)
			for hole: float in [-0.045, 0.045]:
				ball(0.009, at + Vector3(hole, 0.0, 0.024), "#b8924e r0.32 m0.9", parent)
			tube([at + Vector3(-0.045, 0, 0.028), at + Vector3(-0.035, -0.022, 0.034), at + Vector3(0.035, -0.022, 0.034), at + Vector3(0.045, 0, 0.028)], 0.004, "#b8924e r0.32 m0.9", parent)
		_pulls.append(handle("", Vector3(0.4, 0.17, 0.06), Vector3(0, 0, 0.03), func(_by: Player) -> void: slide(i), _drawers[i]))
		_looks.append(handle("Look in the drawer", Vector3(0.34, 0.08, 0.26), Vector3(0, 0.01, -0.16), func(_by: Player) -> void: Captions.say(self, INSIDE[i], 5.0), _drawers[i]))
	_fill()
	for i: int in 2:
		_show(i, true)


func _fill() -> void:
	var shoe := pivot(Vector3(0.02, -0.05, -0.16), _drawers[0])
	shoe.rotation.y = 0.5
	part(Shapes.sphere(Vector3(0.09, 0.075, 0.25), Blocks.material("#1a1210 r0.18"), 18), Vector3(0, 0.025, 0), shoe)
	part(Shapes.sphere(Vector3(0.062, 0.05, 0.1), Blocks.material("#6a4a34 r0.8"), 14), Vector3(0, 0.05, -0.055), shoe)
	box(Vector3(0.082, 0.012, 0.24), Vector3(0, -0.004, 0), "#0c0909 r0.5", shoe)
	var parts: Array = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 211
	for i: int in 60:
		parts.append([Blocks.cylinder_mesh(Vector3(0.007, 0.17, 0.007), ["#c9902f r0.5", "#a03a28 r0.5", "#28443c r0.5"][i % 3]),
				Transform3D(Basis.from_euler(Vector3(PI / 2.0, dice.randf_range(-0.16, 0.16), 0)), Vector3(dice.randf_range(-0.14, 0.14), -0.045 + (i / 20) * 0.008, -0.17 + dice.randf_range(-0.03, 0.03)))])
	part(LullAlley.joined(parts), Vector3.ZERO, _drawers[1])


func slide(which: int) -> void:
	open[which] = not open[which]
	sound("office80_desk_drawer_open" if open[which] else "office80_desk_drawer_close", _drawers[which].position, -8.0)
	_show(which, false)


func _show(which: int, instant: bool) -> void:
	_pulls[which].prompt = "Close the drawer" if open[which] else "Open the drawer"
	LullOffice.allow(_looks[which], open[which])
	var to := FRONT + (0.27 if open[which] else 0.0)
	if instant:
		_drawers[which].position.z = to
	else:
		create_tween().tween_property(_drawers[which], ^"position:z", to, 0.35).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 2:
		open[i] = bool(state[i])
		_show(i, true)
