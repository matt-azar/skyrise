class_name LabLifeDrawers
extends LabLife
## The specimen cabinet: twelve shallow drawers, one thing in each. Specimen 9 has
## a drawer too, and it is empty, because it is not that sort of place.

const FIRST := Vector3(-0.42, 0.98, 0.215)
const STEP := Vector2(0.42, 0.21)
const FRONT := Vector2(0.4, 0.19)
const OUT := 0.3
## Label, and what the card inside says.
const THINGS: Array[Array] = [
	["1  Bulb", "Specimen 1. A light bulb from the ramp. Fits nothing. Lit."],
	["2  Pebble", "Specimen 2. A pebble. Always the other way up from how you left it."],
	["3  Moss", "Specimen 3. Moss. Grows toward whoever is kindest. Do not take it personally."],
	["4  Returned", "Specimen 4. Returned to its owner, with an apology."],
	["5  A sound", "Specimen 5. A sound. Keep the lid on."],
	["6  Rain", "Specimen 6. The smell of rain, July 1947."],
	["7  Shadow", "Specimen 7. A shadow. We are still looking for what goes with it."],
	["8  Not an egg", "Specimen 8. Not an egg. Kept warm in case."],
	["9", "Specimen 9 does not live in a drawer. See next door, and knock."],
	["Feathers", "Feathers, assorted. Pigeon. We checked twice."],
	["Buttons", "Buttons. Returned by Specimen 9, one at a time, when it was finished with them."],
	["Visitor", "Reserved. We thought you might like somewhere to put something down."],
]

var open: Array[bool] = []

var _drawers: Array[Node3D] = []
var _insides: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _pebble: Node3D


func _ready() -> void:
	remember()
	for i: int in THINGS.size():
		var drawer := pivot(FIRST + Vector3(i % 3 * STEP.x, -floori(i / 3.0) * STEP.y, 0))
		part(_front(), Vector3.ZERO, drawer)
		var label := words(THINGS[i][0], 0.024, Vector3(0, 0.03, 0.0132), INK, "typed", drawer)
		label.visibility_range_end = 6.0
		var inside := pivot(Vector3.ZERO, drawer) # Drawn only while it can be seen.
		_fill(i, inside)
		inside.hide()
		_insides.append(inside)
		_drawers.append(drawer)
		open.append(false)
		_handles.append(handle("Open drawer: " + THINGS[i][0], Vector3(FRONT.x, FRONT.y, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: _slide(i, not open[i]), drawer))


static func _front() -> ArrayMesh:
	const KEY := "lab life drawer"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(FRONT.x, FRONT.y, 0.018), 0.005, "#e4dfcd r0.45"), Vector3.ZERO],
		[Ironwork.box(Vector3(0.2, 0.046, 0.004), 0.0015, "#b9bcbd r0.35 m0.85"), Vector3(0, 0.03, 0.0095)],
		[Ironwork.box(Vector3(0.186, 0.034, 0.004), 0.0, "#e6dfc9 r0.9"), Vector3(0, 0.03, 0.0105)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.05, -0.045, 0.008), Vector3(-0.045, -0.045, 0.03), Vector3(0.045, -0.045, 0.03), Vector3(0.05, -0.045, 0.008)]), 0.005, Blocks.material("#b9bcbd r0.35 m0.85"), 7), Vector3.ZERO],
		[Ironwork.box(Vector3(0.37, 0.006, 0.36), 0.0, "#c9bd9e r0.8"), Vector3(0, -0.075, -0.185)],
		[Ironwork.box(Vector3(0.37, 0.09, 0.006), 0.0, "#c9bd9e r0.8"), Vector3(0, -0.035, -0.363)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(0.006, 0.09, 0.36), 0.0, "#c9bd9e r0.8"), Vector3(side * 0.182, -0.035, -0.185)])
	pieces.append([Ironwork.box(Vector3(0.35, 0.004, 0.34), 0.0, "#5e6b5a r0.95"), Vector3(0, -0.07, -0.185)])
	return Ironwork.join(pieces, KEY)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), open.size()):
		if bool(state[i]):
			_slide(i, true, true)


func _slide(i: int, now: bool, instant := false) -> void:
	open[i] = now
	if now:
		_insides[i].show()
	_handles[i].prompt = ("Close" if now else "Open") + " drawer: " + String(THINGS[i][0])
	var z := FIRST.z + (OUT if now else 0.0)
	if instant:
		_drawers[i].position.z = z
		return
	noise("lab_life_drawer_out" if now else "lab_life_drawer_in", _drawers[i].position, -9.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_drawers[i], ^"position:z", z, 0.55 if now else 0.42).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _insides[i].visible = open[i])
	if now:
		say(THINGS[i][1], 5.0)
		fact("lab_life_specimen:%d" % (i + 1))
		if i == 4:
			after(0.7, func() -> void: sound("lab_life_nine_ask", _drawers[i].position, -6.0, 0.55))
	elif i == 1: # And while nobody could see:
		after(0.5, func() -> void: _pebble.rotation.z += PI)


func _fill(i: int, drawer: Node3D) -> void:
	var at := Vector3(0, -0.068, -0.17)
	var tag := box(Vector3(0.09, 0.001, 0.05), at + Vector3(0.115, 0.002, 0.11), "#e6dfc9 r0.9", drawer)
	tag.rotation.y = 0.15
	match i:
		0:
			part(Shapes.sphere(Vector3(0.062, 0.058, 0.062), Blocks.material("#d9ccff g1.6")), at + Vector3(-0.05, 0.03, 0), drawer)
			tube([at + Vector3(-0.02, 0.03, 0), at + Vector3(0.03, 0.026, 0)], 0.013, "#b9bcbd r0.35 m0.85", drawer)
		1:
			_pebble = pivot(at + Vector3(0, 0.02, 0), drawer)
			part(Shapes.sphere(Vector3(0.1, 0.045, 0.07), Blocks.material("#75706a r0.8")), Vector3.ZERO, _pebble)
			part(Shapes.sphere(Vector3(0.05, 0.012, 0.03), Blocks.material("#d8d2c4 r0.8")), Vector3(0.01, 0.018, 0), _pebble)
		2:
			var tuft := Flora.new(5)
			for k: int in 34:
				var spot := Vector3(tuft.vary(0, 0.1), 0, tuft.vary(0, 0.09))
				tuft.leaf(Flora.aim(at + spot, tuft.vary(0, 180), tuft.vary(50, 25)), 0.032, 0.007, 40.0, tuft.shade(Color("6f8a3c"), 0.2), Color("b9c56a"), [0.8, 1.0, 0.6, 0.0], 10.0, 0.0)
			part(tuft.mesh(), Vector3.ZERO, drawer)
		3:
			box(Vector3(0.16, 0.0012, 0.12), at + Vector3(-0.05, 0.002, -0.02), "#d8d0ba r0.95", drawer) # Only the shape it left in the felt
			part(Shapes.sphere(Vector3(0.1, 0.002, 0.07), Blocks.material("#7d8a76 r0.95")), at + Vector3(-0.05, 0.003, -0.02), drawer)
		4:
			lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.043, 0.005), Vector2(0.043, 0.06), Vector2(0.036, 0.066)], at, "#9fb7b4 r0.1", drawer)
			lathe([Vector2(0.044, 0.062), Vector2(0.046, 0.066), Vector2(0.046, 0.08), Vector2(0, 0.082)], at, "#b9bcbd r0.35 m0.85", drawer)
		5:
			for k: int in 3:
				tube([at + Vector3(-0.09 + k * 0.05, 0.012, -0.05), at + Vector3(-0.09 + k * 0.05, 0.012, 0.05)], 0.011, "#a9c4cc r0.08", drawer)
				ball(0.012, at + Vector3(-0.09 + k * 0.05, 0.012, 0.056), "#9a6f48 r0.8", drawer)
		6:
			part(Shapes.sphere(Vector3(0.17, 0.0016, 0.1), Blocks.material("#2c352c r1.0")), at + Vector3(-0.02, 0.001, -0.02), drawer)
			part(Shapes.sphere(Vector3(0.05, 0.0016, 0.05), Blocks.material("#2c352c r1.0")), at + Vector3(0.05, 0.0012, -0.07), drawer)
		7:
			part(Shapes.sphere(Vector3(0.07, 0.055, 0.1), Blocks.material("#cfc4d8 r0.35")), at + Vector3(0, 0.03, 0), drawer)
			var wool := Flora.new(8)
			for k: int in 40:
				wool.leaf(Flora.aim(at + Vector3(cos(k * 0.7) * 0.055, 0.004, sin(k * 0.7) * 0.07), wool.vary(0, 180), wool.vary(30, 25)), 0.05, 0.004, 70.0, wool.shade(Color("e6dcc6")), Color(0, 0, 0, 0), [1.0, 1.0, 0.4], 0.0, 0.0)
			part(wool.mesh(), Vector3.ZERO, drawer)
		9:
			var down := Flora.new(3)
			for k: int in 6:
				down.leaf(Flora.aim(at + Vector3(-0.12 + k * 0.045, 0.004 + k * 0.001, 0.06), down.vary(0, 14)), 0.13, 0.026, -8.0, [Color("8a8f98"), Color("c9c9cc"), Color("5c616c")][k % 3], Color(0, 0, 0, 0), [0.1, 0.9, 1.0, 0.8, 0.1], 8.0, 0.0)
			part(down.mesh(), Vector3.ZERO, drawer)
		10:
			var dice := RandomNumberGenerator.new()
			dice.seed = 4
			for k: int in 14:
				var paint: String = ["brass", "#e6dfc9 r0.4", "#31506b r0.4", "#5a2a22 r0.4", "#1b1b1b r0.4"][k % 5]
				lathe([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.0115, 0.002), Vector2(0.009, 0.004), Vector2(0, 0.0035)], at + Vector3(dice.randf_range(-0.14, 0.06), 0.001 + k % 3 * 0.001, dice.randf_range(-0.1, 0.12)), paint, drawer)
