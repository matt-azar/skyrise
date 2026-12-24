class_name LibBinderyShears
extends LibBinderyBench
## Board shears: a long blade on a hinge at the back, brought down across the edge
## of the table. Two chops make two boards.

const HINGE := Vector3(0.62, 0.9, -0.32)

var _arm: Node3D
var _sheet: MeshInstance3D
var _cut: Array[MeshInstance3D] = []


func _ready() -> void:
	stage = "boards"
	var iron := "#1f2226 r0.42 m0.35"
	_arm = pivot(HINGE)
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0, -0.04), Vector2(0.035, -0.04), Vector2(0.04, 0), Vector2(0.035, 0.04), Vector2(0, 0.04)], iron), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)],
		[Ironwork.box(Vector3(0.024, 0.07, 0.84), 0.006, iron), Vector3(0, 0.02, 0.42)], [Ironwork.box(Vector3(0.006, 0.06, 0.72), 0.0, "#8f9498 r0.32 m0.85"), Vector3(0.014, -0.02, 0.38)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.023, 0.05), Vector2(0.018, 0.14), Vector2(0, 0.15)], "lib_oak_loose", 14), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.02, 0.83))],
		[Ironwork.box(Vector3(0.07, 0.09, 0.1), 0.02, iron), Vector3(0, 0.02, -0.1)],
	] as Array[Array]), Vector3.ZERO, _arm)
	bench("Cut the boards", Vector3(1.2, 0.5, 0.6), Vector3(0.05, 1.05, 0), Vector3(0.12, 1.78, 0.86), Vector3(0.24, 0.9, -0.05))
	for i: int in 2:
		steps.append({"say": "Board %d of 2. Hold [E]: slide it up to the edge" % [i + 1], "seconds": 0.6, "sound": "sheet", "move": _push.bind(i)})
		steps.append({"say": "Board %d of 2. Fingers clear. Hold [E]: bring the blade down" % [i + 1], "seconds": 0.55, "sound": "chop", "move": _chop.bind(i)})


func idle_name() -> String:
	return "the board shears"


func _rest(standing: int) -> void:
	for old: MeshInstance3D in _cut:
		old.queue_free()
	_cut.clear()
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	_arm.rotation.x = -0.85
	if standing != 0:
		return
	_sheet = box(Vector3(0.5, 0.0032, 0.25), Vector3(0.02, 0.8675, 0.08), "#a8916a r1")
	for i: int in 2:
		_cut.append(box(Vector3(0.134, 0.0032, 0.206), Vector3(0.55, 0.8675, 0.08), "#a8916a r1"))
		_cut[i].hide()


func _push(t: float, i: int) -> void:
	if _sheet != null:
		_sheet.position.x = 0.02 + 0.138 * (i + smoothstep(0.0, 1.0, t))
	_arm.rotation.x = -0.85


func _chop(t: float, i: int) -> void:
	var down := smoothstep(0.0, 0.62, t) if t < 0.62 else 1.0
	_arm.rotation.x = lerpf(-0.85, 0.04, down)
	if t >= 1.0:
		_arm.rotation.x = -0.85
	if _sheet == null:
		return
	if t >= 0.6: # What was over the edge has come away.
		var mesh := _sheet.mesh as BoxMesh
		var left := 0.5 - 0.138 * (i + 1)
		mesh.size.x = left
		_sheet.position.x = 0.02 + 0.138 * (i + 1) - 0.069 * (i + 1)
		_cut[i].show()
		_cut[i].position = Vector3(-0.38, 0.8675 + i * 0.0034, 0.08) if t >= 1.0 else Vector3(0.44 + 0.138 / 2.0, 0.83, 0.08)
	else:
		(_sheet.mesh as BoxMesh).size.x = 0.5 - 0.138 * i
		_sheet.position.x = 0.02 + 0.138 * (i + 1) - 0.069 * i
