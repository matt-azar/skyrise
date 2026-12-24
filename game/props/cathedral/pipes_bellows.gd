class_name CathedralPipesBellows
extends Prop
## Three wedge bellows side by side, each with a long lever. Pull one down and its upper board lifts and draws in
## air. Then it sinks by its own weight and sends the wind up. Worked in turn they hold the organ up all day.

const COUNT := 3
const PITCH := 1.3
const LONG := 1.9
const WIDE := 1.0
const HINGE := Vector3(0, 0.62, -1.15)
const OPEN := 0.36 # Radians
const SINKS := 5.5
const GIVES := 0.13

var strokes := 0

var _boards: Array[Node3D] = []
var _levers: Array[Node3D] = []
var _folds: Array[MeshInstance3D] = []
var _up: Array[float] = []
var _tweens: Array[Tween] = []
var _ropes: Array[MeshInstance3D] = []
var _rising: Array[bool] = []


func _ready() -> void:
	remember()
	var fold := _fold_mesh()
	for i: int in COUNT:
		var x := (i - (COUNT - 1) / 2.0) * PITCH
		var board := pivot(HINGE + Vector3(x, 0, 0))
		rounded(Vector3(WIDE, 0.05, LONG), 0.01, Vector3(0, 0.05, LONG / 2.0), "#8a6a45 r0.7", board)
		for rail: float in [0.35, 1.0, 1.65]:
			box(Vector3(WIDE - 0.06, 0.04, 0.09), Vector3(0, 0.095, rail), "#6f5335 r0.7", board)
		rounded(Vector3(0.34, 0.16, 0.24), 0.02, Vector3(0, 0.19, 1.45), "#b9b2a3 r0.9", board) # A stone for a weight
		var number := words(["B 7,411", "B 7,412", "B 7,413"][i], 0.05, Vector3(0, 0.19, 1.572), Color("4a4238"), "hand", board)
		number.rotation_degrees.z = 180.0 if i == 1 else 0.0
		_boards.append(board)
		_folds.append(part(fold, HINGE + Vector3(x, 0.02, 0)))
		var lever := pivot(Vector3(x, 1.62, 0.95))
		box(Vector3(0.06, 0.09, 2.0), Vector3(0, 0, 0.18), "#6f5335 r0.7", lever)
		cylinder(0.022, 0.4, Vector3(0, 0, 1.1), "#8a6a45 r0.5", lever).rotation.z = PI / 2.0
		_levers.append(lever)
		_ropes.append(cylinder(0.014, 1.0, Vector3(x, 0, HINGE.z + 1.28), "#a8926a r0.95"))
		_up.append(0.0)
		_rising.append(false)
		_tweens.append(null)
		var use := handle("Pull down the lever", Vector3(0.6, 1.0, 0.45), Vector3(x, 1.65, 2.02), func(_player: Player) -> void: pump(i))
		use.name = "Lever%d" % (i + 1)
		_show(0.0, i)


func capture() -> Variant:
	return strokes


func restore(state: Variant) -> void:
	strokes = int(state)


func pump(i: int) -> void:
	if _up[i] > 0.12 or _rising[i]:
		Captions.say(self, "It is still full. Try the next one.", 2.5)
		return
	strokes += 1
	_rising[i] = true
	if _tweens[i] != null:
		_tweens[i].kill()
	sound("cathedral_pipes_bellows_rise", Vector3(_boards[i].position.x, 0.8, 0), -6.0, randf_range(0.93, 1.06))
	var move := create_tween()
	_tweens[i] = move
	move.tween_method(_show.bind(i), _up[i], 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	move.tween_callback(func() -> void:
		_rising[i] = false
		sound("cathedral_pipes_bellows", Vector3(_boards[i].position.x, 0.8, 0), -8.0, randf_range(0.93, 1.06)))
	move.tween_method(_show.bind(i), 1.0, 0.0, SINKS)
	var wind := CathedralPipesKit.wind(self)
	if wind == null:
		return
	for k: int in 4: # It gives its wind as it goes down.
		get_tree().create_timer(1.0 + k * 0.8, false).timeout.connect(wind.fill.bind(GIVES / 4.0))
	if wind.blower:
		Captions.say(self, "The blower is doing this already. Stop it, and the organ is yours to hold up.", 4.0)
	elif strokes % 40 == 0:
		Captions.say(self, "That's %d strokes. A Sunday took 1,100." % strokes, 4.0)


func _show(now: float, i: int) -> void:
	_up[i] = now
	_boards[i].rotation.x = -OPEN * now - 0.03
	_folds[i].scale.y = 0.05 + 0.95 * now
	_levers[i].rotation.x = -0.1 + 0.36 * now
	var low := HINGE.y + 0.1 + sin(OPEN * now + 0.03) * 1.28
	var high := 1.6 + sin(_levers[i].rotation.x) * 0.82
	_ropes[i].scale.y = high - low
	_ropes[i].position.y = (high + low) / 2.0


## The leather and ribs between the boards: a wedge that opens toward the front, folded once.
func _fold_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := sin(OPEN) * LONG + 0.05
	var front := cos(OPEN) * LONG
	const STEPS := 6 # Ribs
	for step: int in STEPS:
		var low := float(step) / STEPS
		var top := float(step + 1) / STEPS
		var a_in := 0.0 if step % 2 == 0 else 0.09
		var b_in := 0.09 - a_in
		var half := WIDE / 2.0 - 0.015
		var face: Array[Vector3] = [Vector3(-half + a_in, low * high, LONG - (LONG - front) * low - a_in - 0.02), Vector3(half - a_in, low * high, LONG - (LONG - front) * low - a_in - 0.02),
				Vector3(half - b_in, top * high, LONG - (LONG - front) * top - b_in - 0.02), Vector3(-half + b_in, top * high, LONG - (LONG - front) * top - b_in - 0.02)]
		_quad(tool, face, Vector3(0, 0.5 if b_in > a_in else -0.5, 1).normalized())
		for side: float in [-1.0, 1.0]:
			var flank: Array[Vector3] = [Vector3(side * half, 0.02 * low, 0.02), Vector3(side * (half - a_in), low * high, face[0].z), Vector3(side * (half - b_in), top * high, face[2].z)]
			_corner(tool, flank, Vector3(side, 0.4 if b_in > a_in else -0.4, 0).normalized())
	tool.set_material(Blocks.material("#b89a6c r0.9"))
	return tool.commit()


func _quad(tool: SurfaceTool, at: Array[Vector3], out: Vector3) -> void:
	_corner(tool, [at[0], at[1], at[2]], out)
	_corner(tool, [at[0], at[2], at[3]], out)


func _corner(tool: SurfaceTool, at: Array[Vector3], out: Vector3) -> void:
	var flip := (at[1] - at[0]).cross(at[2] - at[0]).dot(out) > 0.0 # Front faces wind clockwise.
	for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
		tool.set_normal(out)
		tool.add_vertex(at[i])
