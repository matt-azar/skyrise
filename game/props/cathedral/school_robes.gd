extends Prop
## Choristers' cassocks and white surplices on their pegs. One peg has only a surplice.
## One can be worn.

const PEGS: Array[float] = [-1.13, -0.68, -0.23, 0.23, 0.68, 1.13]
const LONG: Array[float] = [1.02, 1.16, 1.3, 1.12, 1.22, 1.08]
const ALONE := 3
const FOLDS := 36
const CASSOCK := "#1d346e r0.95"
const LEADER := "#6d1f28 r0.95"
const SURPLICE := "#e9e5da r0.95"

var worn := -1

var _robes: Array[Node3D] = []
var _uses: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in PEGS.size():
		var robe := pivot(Vector3(PEGS[i], 1.77, 0.085))
		if i != ALONE: # The surplice hangs over the cassock and ends well above its hem.
			part(_cloth(LONG[i], i, CASSOCK if i != 2 else LEADER), Vector3.ZERO, robe)
		part(_cloth(LONG[i] * 0.66, i, SURPLICE, 1.13), Vector3(0, 0.004, 0.004), robe)
		_robes.append(robe)
		var tall := LONG[i] * (0.66 if i == ALONE else 1.0)
		_uses.append(handle("", Vector3(0.38, tall, 0.22), Vector3(PEGS[i], 1.77 - tall / 2.0, 0.1), func(_player: Player) -> void: _wear(i)))
	_name_all()


func _wear(i: int) -> void:
	sound("cathedral_school_cloth", _robes[i].position, -5.0)
	var said: Dictionary = CathedralSchoolKit.words().robes
	if worn == i:
		worn = -1
	else:
		Captions.say(self, said.surplice if i == ALONE else said.solo if i == 2 else said.robe)
		worn = i
	_name_all()


func _name_all() -> void:
	for i: int in PEGS.size():
		_robes[i].visible = worn != i
		_uses[i].prompt = "Hang the surplice up" if worn == i else "Put on the surplice"


## Cloth hung from one point: narrow and deep at the shoulders, falling in folds.
static func _cloth(long: float, seed_of: int, cloth: String, looser := 1.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	tool.set_material(Blocks.material(cloth))
	const ROWS := 9
	var rows: Array[PackedVector3Array] = []
	for row: int in ROWS + 1:
		var t := float(row) / ROWS
		var wide := (lerpf(0.045, 0.175, smoothstep(0.0, 0.3, t * (long if looser > 1.0 else 1.0))) + 0.02 * t) * looser
		var deep := lerpf(0.03, 0.062, smoothstep(0.0, 0.4, t)) * (looser + 0.12 if looser > 1.0 else 1.0)
		var ring := PackedVector3Array()
		for k: int in FOLDS:
			var angle := TAU * k / FOLDS
			var fold := 1.0 + 0.24 * smoothstep(0.08, 0.6, t) * sin(angle * 9.0 + seed_of * 1.7 + sin(t * 3.0 + seed_of) * 0.7)
			ring.append(Vector3(sin(angle) * wide * (0.85 + 0.15 * fold), -t * long - 0.02 + 0.012 * sin(angle * 9.0) * t, cos(angle) * deep * fold))
		rows.append(ring)
	for row: int in ROWS:
		for k: int in FOLDS:
			var next := (k + 1) % FOLDS
			for corner: Vector3 in [rows[row][k], rows[row][next], rows[row + 1][next], rows[row][k], rows[row + 1][next], rows[row + 1][k]] as Array[Vector3]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func capture() -> Variant:
	return worn


func restore(state: Variant) -> void:
	worn = clampi(int(state), -1, PEGS.size() - 1)
	_name_all()
