extends Prop
## Choristers' robes on their pegs, with a ruff over each. One can be worn.

const PEGS: Array[float] = [-1.13, -0.68, -0.23, 0.23, 0.68, 1.13]
const LONG: Array[float] = [1.02, 1.16, 1.3, 0.0, 1.22, 1.08]
const FOLDS := 36

var worn := -1

var _robes: Array[Node3D] = []
var _uses: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in PEGS.size():
		var robe := pivot(Vector3(PEGS[i], 1.77, 0.085))
		if LONG[i] > 0.0:
			part(_cloth(LONG[i], i), Vector3.ZERO, robe)
		part(_ruff(), Vector3(0, -0.085, 0.045) if LONG[i] > 0.0 else Vector3(0, -0.1, 0.0), robe).rotation.x = 1.15
		_robes.append(robe)
		var tall := maxf(LONG[i], 0.3)
		_uses.append(handle("", Vector3(0.38, tall, 0.22), Vector3(PEGS[i], 1.77 - tall / 2.0, 0.1), func(_player: Player) -> void: _wear(i)))
	_name_all()


func _wear(i: int) -> void:
	sound("cathedral_school_cloth", _robes[i].position, -5.0)
	var said: Dictionary = CathedralSchoolKit.words().robes
	if worn == i:
		worn = -1
		Captions.say(self, said.back)
	else:
		Captions.say(self, said.ruff if LONG[i] == 0.0 else (said.robe as Array)[i % (said.robe as Array).size()])
		worn = i
	_name_all()


func _name_all() -> void:
	for i: int in PEGS.size():
		_robes[i].visible = worn != i
		var thing := "ruff" if LONG[i] == 0.0 else "robe"
		_uses[i].prompt = ("Hang the %s up" if worn == i else "Put on the %s") % thing


## Cloth hung from one point: narrow and deep at the shoulders, falling in folds.
static func _cloth(long: float, seed_of: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	tool.set_material(Blocks.material("#1d346e r0.95" if seed_of != 2 else "#6d1f28 r0.95"))
	const ROWS := 9
	var rows: Array[PackedVector3Array] = []
	for row: int in ROWS + 1:
		var t := float(row) / ROWS
		var wide := lerpf(0.045, 0.175, smoothstep(0.0, 0.3, t)) + 0.02 * t
		var deep := lerpf(0.03, 0.062, smoothstep(0.0, 0.4, t))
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


## A pleated collar lying round the peg.
static func _ruff() -> ArrayMesh:
	var path := PackedVector3Array()
	for k: int in 97:
		var angle := TAU * k / 96.0
		var out := 0.074 + 0.022 * cos(k * PI / 2.0)
		path.append(Vector3(sin(angle) * out, 0.012 * sin(k * PI / 2.0), cos(angle) * out))
	return Shapes.tube(path, 0.0042, Blocks.material("#ebe7dc r0.95"), 4)


func capture() -> Variant:
	return worn


func restore(state: Variant) -> void:
	worn = clampi(int(state), -1, PEGS.size() - 1)
	_name_all()
