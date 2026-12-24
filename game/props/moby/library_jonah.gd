class_name MobyLibraryJonah
extends Prop
## "Jonah Historically Regarded", a cabinet with a crank. Each turn shows another
## account of where Jonah was, from the eighty-third chapter.

const STAGE := Vector3(0, 1.06, 0.02)

var shown := 0

var _whale: Node3D
var _jaw: Node3D
var _scenes: Array[Node3D] = []
var _waves: Array[Node3D] = []
var _crank: Node3D
var _title: Label3D
var _tween: Tween


func _ready() -> void:
	remember()
	var sea := "#33545c r0.6"
	for i: int in 2:
		var crest := PackedVector2Array([Vector2(-0.36, -0.12)])
		for k: int in 37:
			crest.append(Vector2(-0.36 + k * 0.02, 0.012 * absf(sin(k * 0.52)) - 0.012))
		crest.append(Vector2(0.36, -0.12))
		_waves.append(pivot(STAGE + Vector3(0, 0.05 - i * 0.03, -0.06 + i * 0.17)))
		part(Shapes.prism(crest, 0.012, Blocks.material(sea if i == 1 else "#2a464e r0.6")), Vector3.ZERO, _waves[i])
	_whale = pivot(STAGE + Vector3(-0.02, 0.1, 0.02))
	part(MobyLibraryShapes.whale(0.5, "right", "#3d3a38 r0.5"), Vector3.ZERO, _whale)
	_jaw = pivot(Vector3(0.08, -0.03, 0), _whale)
	part(Ironwork.join([[MobyLibraryShapes.loft([[0.0, 0, 0.02, 0.05], [0.1, 0, 0.022, 0.05], [0.17, 0.005, 0.012, 0.025]], "#8c7350 r0.6", 12), Vector3.ZERO]]), Vector3(0, -0.03, 0), _jaw)
	for i: int in MobyLibraryShapes.words().jonah.size():
		_scenes.append(pivot(STAGE))
	_furnish()
	_title = words("", 0.032, Vector3(0, 0.915, 0.262), Color("e2c27a"), "serif_bold")
	_title.shaded = true
	_crank = pivot(Vector3(0.455, 0.86, 0.06))
	part(Ironwork.join([
		[Ironwork.rod(Vector3(-0.04, 0, 0), Vector3(0.03, 0, 0), 0.012, "#9a7a3e r0.4 m0.85"), Vector3.ZERO],
		[Ironwork.rod(Vector3(0.026, 0, 0), Vector3(0.026, 0.11, 0), 0.008, "#9a7a3e r0.4 m0.85"), Vector3.ZERO],
		[Ironwork.rod(Vector3(0.026, 0.11, 0), Vector3(0.095, 0.11, 0), 0.014, "#ddd2b8 r0.5", 12), Vector3.ZERO],
	]), Vector3.ZERO, _crank)
	handle("Turn the crank", Vector3(1.0, 0.95, 0.4), Vector3(0.05, 1.15, 0.12), func(_player: Player) -> void: turn())
	_show(false)


func capture() -> Variant:
	return shown


func restore(state: Variant) -> void:
	shown = int(state) % _scenes.size()
	_show(false)


func turn() -> void:
	if _tween != null and _tween.is_running():
		return
	sound("moby_library_crank", _crank.position, -6.0)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_crank, "rotation:x", _crank.rotation.x + TAU, 1.1)
	for i: int in 2:
		var way := 0.02 if i == 0 else -0.025
		_tween.tween_method(func(t: float) -> void: _waves[i].position.x = way * sin(t * TAU * 1.5), 0.0, 1.0, 1.1)
	_tween.tween_property(_whale, "position:y", STAGE.y - 0.17, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_scenes[shown], "position:y", STAGE.y - 0.32, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		shown = (shown + 1) % _scenes.size()
		_show(true)).set_delay(0.5)


## Raises the account now on the stage from the sea.
func _show(slowly: bool) -> void:
	var said: Array = MobyLibraryShapes.words().jonah[shown]
	_title.text = String(said[0]).to_upper()
	for i: int in _scenes.size():
		_scenes[i].visible = i == shown
	_whale.visible = shown in [0, 1, 3, 6]
	_whale.rotation = Vector3(PI if shown == 3 else 0.0, 0, 0.34 if shown in [0, 1] else 0.12 if shown == 6 else 0.0)
	_whale.scale = Vector3.ONE * (0.62 if shown == 6 else 1.0)
	_jaw.rotation.z = -0.75 if shown in [0, 1] else 0.0
	var up := STAGE + Vector3(-0.02 if shown != 6 else -0.16, 0.1 if shown != 6 else 0.13, 0.02)
	if slowly:
		_whale.position = up - Vector3(0, 0.2, 0)
		_scenes[shown].position = STAGE - Vector3(0, 0.3, 0)
		create_tween().tween_property(_whale, "position", up, 0.5).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_scenes[shown], "position", STAGE, 0.5).set_trans(Tween.TRANS_SINE)
		Captions.say(self, "“%s”" % said[1], 6.0)
	else:
		_whale.position = up
		_scenes[shown].position = STAGE


func _furnish() -> void:
	var coat := "#6e2a22 r0.8"
	part(MobyLibraryShapes.peg(0.1, coat), Vector3(0.215, 0.055, 0.02), _scenes[0])
	var whist: Array[Array] = [[Ironwork.box(Vector3(0.055, 0.004, 0.05), 0.0, "#34453f r0.9"), Vector3(0.23, 0.09, 0.02)], [Ironwork.rod(Vector3(0.23, 0.05, 0.02), Vector3(0.23, 0.09, 0.02), 0.004, "#4a3524 r0.7"), Vector3.ZERO]]
	part(Ironwork.join(whist), Vector3.ZERO, _scenes[1])
	for i: int in 3:
		part(MobyLibraryShapes.peg(0.075, [coat, "#26323c r0.8", "#54402c r0.8"][i]), Vector3(0.23, 0.05, 0.02) + Vector3([-0.045, 0.045, 0.0][i], 0, [0.0, 0.0, -0.04][i]), _scenes[1])
	part(MobyLibraryShapes.peg(0.12, coat), Vector3(0, 0.165, 0.02), _scenes[2])
	part(Ironwork.join([[Ironwork.spun([Vector2(0.0, 0.02), Vector2(0.055, 0.0), Vector2(0.08, 0.05), Vector2(0.075, 0.14), Vector2(0.055, 0.2), Vector2(0.045, 0.21), Vector2(0.04, 0.17), Vector2(0.0, 0.16)] as Array[Vector2], "#e8dcc0 r0.3", 20), Vector3(0, 0.02, 0.02)]]), Vector3.ZERO, _scenes[2])
	part(MobyLibraryShapes.peg(0.1, coat), Vector3(0.0, 0.17, 0.02), _scenes[3])
	var boat: Array[Array] = [
		[MobyLibraryShapes.loft([[-0.2, 0.09, 0.035, 0.03], [-0.1, 0.075, 0.05, 0.055, 3.0], [0.1, 0.075, 0.05, 0.055, 3.0], [0.2, 0.095, 0.03, 0.012]], "#54402c r0.7", 16), Vector3.ZERO],
		[Ironwork.rod(Vector3(-0.05, 0.1, 0), Vector3(-0.05, 0.36, 0), 0.006, "#8f7a55 r0.8"), Vector3.ZERO],
		[Ironwork.box(Vector3(0.006, 0.15, 0.2), 0.003, "#d8caa6 r0.9"), Vector3(-0.042, 0.24, 0)],
		[MobyLibraryShapes.whale(0.13, "sperm", "#ddd2b8 r0.5"), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0.235, 0.13, 0))],
	]
	part(Ironwork.join(boat), Vector3(0, 0.02, 0.02), _scenes[4])
	part(MobyLibraryShapes.peg(0.1, coat), Vector3(0.07, 0.135, 0.02), _scenes[4])
	var ring := PackedVector3Array()
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0) * 0.085, 0, sin(TAU * i / 24.0) * 0.085))
	part(Ironwork.join([[Shapes.tube(ring, 0.027, Blocks.material("#d8caa6 r0.8"), 10), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.085, 0.02))]]), Vector3.ZERO, _scenes[5])
	part(MobyLibraryShapes.peg(0.12, coat), Vector3(0, 0.055, 0.02), _scenes[5])
	var world := SphereMesh.new()
	world.radius = 0.1
	world.height = 0.2
	var map := StandardMaterial3D.new()
	map.albedo_texture = load("res://art/textures/moby_library/globe.jpg") as Texture2D
	world.material = map
	var ball := part(world, Vector3(0.12, 0.15, 0.0), _scenes[6])
	ball.rotation = Vector3(-0.45, 1.75, 0)
	part(MobyLibraryShapes.peg(0.075, coat), Vector3(-0.12, 0.2, 0.02), _scenes[6])
