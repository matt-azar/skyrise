class_name LibBinderyBook
## The book in hand at each stage: folded sheets, a sewn block, boards. Lying flat,
## with the head toward -Z and the back at -X, its origin the middle of its underside.

const PAPER := "#e0d4b4 r0.95"
const PAGE := Vector2(0.132, 0.2)


static func thickness(job: Dictionary) -> float:
	return float(LibBinderyJob.measure(job)[2]) - 0.006


## Folded sections in a pile, a little uneven until they are sewn.
static func block(parent: Node3D, thick: float, even := false) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var pieces: Array[Array] = []
	var many := 6
	for i: int in many:
		var each := thick / many
		var turn := 0.0 if even else (((i * 5) % 7) - 3) * 0.012
		var at := Vector3(0.0 if even else (((i * 3) % 5) - 2) * 0.0012, each * (i + 0.5), 0)
		pieces.append([Ironwork.box(Vector3(PAGE.x, each * 0.94, PAGE.y), each * 0.3, PAPER), Transform3D(Basis(Vector3.UP, turn), at)])
	_add(root, Ironwork.join(pieces))
	return root


## The three tapes and the thread along the back.
static func tapes(root: Node3D, thick: float, color := "#e8dfc8 r1") -> void:
	var pieces: Array[Array] = []
	for z: float in [-0.055, 0.0, 0.055]:
		pieces.append([Ironwork.box(Vector3(0.0012, thick, 0.012), 0.0, color), Vector3(-PAGE.x / 2.0 - 0.0008, thick / 2.0, z)])
		pieces.append([Ironwork.box(Vector3(0.024, 0.0008, 0.012), 0.0, color), Vector3(-PAGE.x / 2.0 + 0.012, thick + 0.0004, z)])
	for i: int in 6:
		for z: float in [-0.082, -0.028, 0.028, 0.082]:
			pieces.append([Ironwork.box(Vector3(0.0012, 0.0012, 0.018), 0.0, "#e4d9bd r1"), Vector3(-PAGE.x / 2.0 - 0.0008, thick * (i + 0.5) / 6.0, z)])
	_add(root, Ironwork.join(pieces))


static func _add(root: Node3D, mesh: Mesh) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(made)
	return made
