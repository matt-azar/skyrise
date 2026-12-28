class_name LibBinderyFolding
extends LibBinderyBench
## Three printed sheets, folded twice each and creased with a bone. Its origin is the
## long bench's. The rest of the sheets wait under a cloth.

const TOP := 0.914
const AT := Vector3(-0.62, TOP, 0.04)
const SHEETS := 3
const SIZE := Vector2(0.264, 0.4)

var _halves: Array[Node3D] = [] # The part of the sheet that folds over.
var _flat: Array[Node3D] = []
var _done_pile: Node3D
var _bone: Node3D
var _cloth: MeshInstance3D
var _under: MeshInstance3D


func _ready() -> void:
	stage = "fold"
	_cloth = rounded(Vector3(0.36, 0.05, 0.46), 0.02, Vector3(-1.13, TOP + 0.09, -0.02), "#b9b2a0 r1")
	_under = box(Vector3(0.3, 0.05, 0.4), Vector3(-1.13, TOP + 0.05, -0.02), LibBinderyBook.PAPER)
	_bone = pivot(AT)
	var folder := Shapes.prism(PackedVector2Array([Vector2(-0.006, 0.0), Vector2(0.006, 0.0), Vector2(0.011, 0.008),
		Vector2(0.012, 0.11), Vector2(0.008, 0.14), Vector2(0.0, 0.163), Vector2(-0.008, 0.14), Vector2(-0.012, 0.11),
		Vector2(-0.011, 0.008)]), 0.005, Blocks.material("#e9e0c8 r0.35"))
	part(folder, Vector3(0, 0.004, 0.08), _bone).rotation.x = -PI / 2.0
	bench("Fold the sheets", Vector3(1.1, 0.24, 0.56), Vector3(-0.72, TOP + 0.08, 0.02), AT + Vector3(0.0, 0.66, 0.46), AT + Vector3(0, 0, -0.02))
	for i: int in SHEETS:
		steps.append({"say": "Sheet %d of %d. Hold [E]: fold it over" % [i + 1, SHEETS], "seconds": 0.8, "sound": "sheet", "move": _fold.bind(i)})
		steps.append({"say": "Sheet %d of %d. Hold [E]: run the bone down the crease" % [i + 1, SHEETS], "seconds": 0.7, "sound": "crease", "move": _crease.bind(i)})


func idle_name() -> String:
	return "the folding bench"


func _rest(standing: int) -> void:
	for node: Node3D in _flat:
		node.queue_free()
	_flat.clear()
	_halves.clear()
	if _done_pile != null:
		_done_pile.queue_free()
	_done_pile = pivot(AT + Vector3(0.36, 0, 0))
	_cloth.visible = standing == 0
	_under.visible = standing == 0
	_bone.transform = Transform3D(Basis(Vector3.UP, 0.5), AT + Vector3(0.2, 0, 0.16))
	if standing != 0:
		return
	for i: int in SHEETS:
		var sheet := pivot(AT + Vector3(0, 0.002 * (SHEETS - i), 0))
		var half := Ironwork.box(Vector3(SIZE.x / 2.0, 0.0012, SIZE.y / 2.0), 0.0, LibBinderyBook.PAPER)
		part(half, Vector3(-SIZE.x / 4.0, 0.0006, 0), sheet)
		var over := pivot(Vector3(0, 0.0012, 0), sheet)
		part(half, Vector3(SIZE.x / 4.0, -0.0006, 0), over)
		for k: int in 9: # The printing on it, seen from a hand's distance.
			for side: float in [-1.0, 1.0]:
				box(Vector3(0.094 if k % 4 != 3 else 0.05, 0.0002, 0.0035), Vector3(-0.066, 0.0013, -0.066 + k * 0.016) if side < 0.0 else Vector3(0.066, 0.0001, -0.066 + k * 0.016), "#4a443c r1", sheet if side < 0.0 else over)
		_flat.append(sheet)
		_halves.append(over)


func _fold(t: float, i: int) -> void:
	if i < _halves.size():
		_halves[i].rotation.z = PI * smoothstep(0.0, 1.0, t) * 0.965


func _crease(t: float, i: int) -> void:
	if i >= _halves.size():
		return
	_halves[i].rotation.z = PI * lerpf(0.965, 1.0, t)
	if t > 0.0 and t < 1.0:
		_bone.transform = Transform3D(Basis(Vector3.UP, 0.25), AT + Vector3(0.004, 0.008, lerpf(-0.11, 0.2, t)))
	else:
		_bone.transform = Transform3D(Basis(Vector3.UP, 0.5), AT + Vector3(0.2, 0, 0.16))
	if t >= 1.0: # Onto the pile at the right.
		_flat[i].position = AT + Vector3(0.42, 0.004 + i * 0.004, 0)
